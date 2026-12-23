"! <p class="shorttext synchronized" lang="en">Document flow - nodes and arrows</p>
"!
"! Turns the links of a sales process (zcerp_if_sd_flow_source) into what
"! z2ui5_cl_cci_doc_flow draws: one node per document, an arrow from each
"! document to the one that follows it - order, delivery, handling unit,
"! goods issue, invoice. A delivery whose goods issue is not posted gets a
"! pale node for it with a dashed arrow: what is still to come.
CLASS zcerp_cl_sd_flow DEFINITION
  PUBLIC
  FINAL
  CREATE PUBLIC.

  PUBLIC SECTION.

    "! The key of a node: category and number, e.g. J:80012001
    CLASS-METHODS key_of
      IMPORTING
        category      TYPE string
        document      TYPE string
      RETURNING
        VALUE(result) TYPE string.

    "! The category and number a key of key_of( ) names
    CLASS-METHODS key_split
      IMPORTING
        key      TYPE string
      EXPORTING
        category TYPE string
        document TYPE string.

    "! The category of a document in words
    CLASS-METHODS category_text
      IMPORTING
        category      TYPE string
      RETURNING
        VALUE(result) TYPE string.

    "! The nodes and arrows of the flow
    "! @parameter links | the links of zcerp_if_sd_flow_source=>flow_read
    "! @parameter nodes | a node per document, in the order of the links
    "! @parameter edges | the arrows: a goods issue follows the handling units
    "!                    of its delivery, an invoice its goods issue
    CLASS-METHODS graph
      IMPORTING
        links TYPE zcerp_if_sd_flow_source=>ty_t_link
      EXPORTING
        nodes TYPE z2ui5_cl_cci_doc_flow=>ty_t_node
        edges TYPE z2ui5_cl_cci_doc_flow=>ty_t_edge.

  PROTECTED SECTION.
  PRIVATE SECTION.

    CLASS-METHODS node_of
      IMPORTING
        link          TYPE zcerp_if_sd_flow_source=>ty_s_link
        reversed      TYPE abap_bool
      RETURNING
        VALUE(result) TYPE z2ui5_cl_cci_doc_flow=>ty_s_node.

    CLASS-METHODS edge_add
      IMPORTING
        from  TYPE string
        to    TYPE string
        state TYPE string OPTIONAL
        dashed TYPE abap_bool DEFAULT abap_false
      CHANGING
        edges TYPE z2ui5_cl_cci_doc_flow=>ty_t_edge.

ENDCLASS.


CLASS zcerp_cl_sd_flow IMPLEMENTATION.

  METHOD key_of.

    result = |{ category }:{ document }|.

  ENDMETHOD.

  METHOD key_split.

    CLEAR: category, document.
    SPLIT key AT `:` INTO category document.

  ENDMETHOD.

  METHOD category_text.

    result = SWITCH #( category
                       WHEN zcerp_if_sd_flow_source=>cs_category-order       THEN `Sales order`
                       WHEN zcerp_if_sd_flow_source=>cs_category-delivery    THEN `Delivery`
                       WHEN zcerp_if_sd_flow_source=>cs_category-picking     THEN `Picking`
                       WHEN zcerp_if_sd_flow_source=>cs_category-goods_issue THEN `Goods issue`
                       WHEN zcerp_if_sd_flow_source=>cs_category-gi_reversal THEN `Goods issue reversal`
                       WHEN zcerp_if_sd_flow_source=>cs_category-shipment    THEN `Shipment`
                       WHEN zcerp_if_sd_flow_source=>cs_category-invoice     THEN `Invoice`
                       WHEN zcerp_if_sd_flow_source=>cs_category-hu          THEN `Handling unit`
                       ELSE |Document ({ category })| ).

  ENDMETHOD.

  METHOD graph.

    CLEAR: nodes, edges.

    LOOP AT links INTO DATA(ls_link).
      DATA(lv_key) = key_of( category = ls_link-category
                             document = ls_link-document ).
      IF NOT line_exists( nodes[ key = lv_key ] ).
        " a delivery whose goods issue was reversed as often as posted is open again
        DATA(lv_posted) = 0.
        LOOP AT links INTO DATA(ls_follower) WHERE predecessor = ls_link-document.
          CASE ls_follower-category.
            WHEN zcerp_if_sd_flow_source=>cs_category-goods_issue.
              lv_posted = lv_posted + 1.
            WHEN zcerp_if_sd_flow_source=>cs_category-gi_reversal.
              lv_posted = lv_posted - 1.
          ENDCASE.
        ENDLOOP.
        INSERT node_of( link     = ls_link
                        reversed = xsdbool( lv_posted <= 0 ) ) INTO TABLE nodes.
      ENDIF.
    ENDLOOP.

    " the arrows, from the documents of a delivery down the process
    LOOP AT links INTO ls_link WHERE predecessor IS NOT INITIAL.
      lv_key = key_of( category = ls_link-category
                       document = ls_link-document ).
      DATA(lv_from) = VALUE string( ).
      LOOP AT links INTO DATA(ls_before) WHERE document = ls_link-predecessor
                                           AND category <> zcerp_if_sd_flow_source=>cs_category-hu.
        lv_from = key_of( category = ls_before-category
                          document = ls_before-document ).
        EXIT.
      ENDLOOP.
      IF lv_from IS INITIAL.
        CONTINUE.
      ENDIF.
      DATA(lv_hus) = REDUCE i( INIT n = 0
                               FOR h IN links WHERE ( predecessor = ls_link-predecessor
                                                      AND category = zcerp_if_sd_flow_source=>cs_category-hu )
                               NEXT n = n + 1 ).
      CASE ls_link-category.
        WHEN zcerp_if_sd_flow_source=>cs_category-goods_issue OR zcerp_if_sd_flow_source=>cs_category-gi_reversal.
          IF lv_hus > 0.
            " the goods leave packed: from each handling unit
            LOOP AT links INTO DATA(ls_hu) WHERE predecessor = ls_link-predecessor
                                             AND category = zcerp_if_sd_flow_source=>cs_category-hu.
              edge_add( EXPORTING from  = key_of( category = ls_hu-category
                                                  document = ls_hu-document )
                                  to    = lv_key
                                  state = COND #( WHEN ls_link-category = zcerp_if_sd_flow_source=>cs_category-gi_reversal
                                                  THEN z2ui5_cl_cci_doc_flow=>cs_state-error )
                        CHANGING  edges = edges ).
            ENDLOOP.
            CONTINUE.
          ENDIF.
        WHEN zcerp_if_sd_flow_source=>cs_category-invoice.
          " billed after the goods left
          LOOP AT links INTO DATA(ls_gi) WHERE predecessor = ls_link-predecessor
                                           AND category = zcerp_if_sd_flow_source=>cs_category-goods_issue.
            lv_from = key_of( category = ls_gi-category
                              document = ls_gi-document ).
            EXIT.
          ENDLOOP.
      ENDCASE.
      edge_add( EXPORTING from  = lv_from
                          to    = lv_key
                CHANGING  edges = edges ).
    ENDLOOP.

    " what is still to come: the goods issue of a delivery that has none in force
    LOOP AT nodes INTO DATA(ls_node) WHERE icon = `DL` AND state = z2ui5_cl_cci_doc_flow=>cs_state-warning.
      key_split( EXPORTING key      = ls_node-key
                 IMPORTING document = DATA(lv_delivery) ).
      DATA(lv_plan) = key_of( category = `GI_PLAN`
                              document = lv_delivery ).
      INSERT VALUE #( key      = lv_plan
                      type     = category_text( zcerp_if_sd_flow_source=>cs_category-goods_issue )
                      icon     = `GI`
                      title    = `-`
                      subtitle = `not posted yet`
                      disabled = abap_true ) INTO TABLE nodes.
      DATA(lv_packed) = abap_false.
      LOOP AT links INTO ls_hu WHERE predecessor = lv_delivery
                                 AND category = zcerp_if_sd_flow_source=>cs_category-hu.
        lv_packed = abap_true.
        edge_add( EXPORTING from   = key_of( category = ls_hu-category
                                             document = ls_hu-document )
                            to     = lv_plan
                            dashed = abap_true
                  CHANGING  edges  = edges ).
      ENDLOOP.
      IF lv_packed = abap_false.
        edge_add( EXPORTING from   = ls_node-key
                            to     = lv_plan
                            dashed = abap_true
                  CHANGING  edges  = edges ).
      ENDIF.
    ENDLOOP.

  ENDMETHOD.

  METHOD node_of.

    result = VALUE #( key      = key_of( category = link-category
                                         document = link-document )
                      type     = category_text( link-category )
                      title    = link-document
                      subtitle = COND #( WHEN link-text IS NOT INITIAL THEN link-text
                                         WHEN link-created_on IS NOT INITIAL
                                         THEN zabaputil_cl_util_util_context=>conv_date_to_string( val    = link-created_on
                                                                                                    format = `DD.MM.YYYY` ) ) ).

    CASE link-category.
      WHEN zcerp_if_sd_flow_source=>cs_category-order.
        result-icon  = `SO`.
        result-state = z2ui5_cl_cci_doc_flow=>cs_state-success.
      WHEN zcerp_if_sd_flow_source=>cs_category-delivery.
        result-icon  = `DL`.
        result-state = COND #( WHEN reversed = abap_true
                               THEN z2ui5_cl_cci_doc_flow=>cs_state-warning
                               ELSE z2ui5_cl_cci_doc_flow=>cs_state-success ).
        IF result-subtitle IS INITIAL.
          result-subtitle = COND #( WHEN reversed = abap_true THEN `goods issue open` ELSE `goods issue posted` ).
        ENDIF.
      WHEN zcerp_if_sd_flow_source=>cs_category-hu.
        result-icon  = `HU`.
        result-state = z2ui5_cl_cci_doc_flow=>cs_state-information.
      WHEN zcerp_if_sd_flow_source=>cs_category-goods_issue.
        result-icon  = `GI`.
        result-state = z2ui5_cl_cci_doc_flow=>cs_state-success.
      WHEN zcerp_if_sd_flow_source=>cs_category-gi_reversal.
        result-icon  = `RV`.
        result-state = z2ui5_cl_cci_doc_flow=>cs_state-error.
      WHEN zcerp_if_sd_flow_source=>cs_category-shipment.
        result-icon  = `SH`.
        result-state = z2ui5_cl_cci_doc_flow=>cs_state-information.
      WHEN zcerp_if_sd_flow_source=>cs_category-invoice.
        result-icon  = `IN`.
        result-state = z2ui5_cl_cci_doc_flow=>cs_state-success.
      WHEN OTHERS.
        result-icon  = `DC`.
        result-state = z2ui5_cl_cci_doc_flow=>cs_state-none.
    ENDCASE.

  ENDMETHOD.

  METHOD edge_add.

    IF from IS INITIAL OR line_exists( edges[ from = from to = to ] ).
      RETURN.
    ENDIF.
    INSERT VALUE #( from   = from
                    to     = to
                    state  = state
                    dashed = dashed ) INTO TABLE edges.

  ENDMETHOD.

ENDCLASS.
