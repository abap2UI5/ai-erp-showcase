"! <p class="shorttext synchronized" lang="en">Document flow - the documents of the system</p>
"!
"! Reads the flow around an order or a delivery through business-api: the
"! sales document flow (zabaputil_if_bus_sd_dlv=>read_flow_list) from the
"! order down to the invoices, and the handling units packed for each
"! delivery (read_weights). Started from a delivery of an order, the flow
"! starts at that order and shows its other deliveries as well. With
"! source=demo business-api answers with its mock.
CLASS zcerp_cl_sd_flow_source_live DEFINITION
  PUBLIC
  FINAL
  CREATE PUBLIC.

  PUBLIC SECTION.
    INTERFACES zcerp_if_sd_flow_source.

  PROTECTED SECTION.

    "! The rows of the sales document flow that follow the documents
    METHODS following
      IMPORTING
        documents     TYPE zabaputil_cl_util_util_context=>ty_t_range
      RETURNING
        VALUE(result) TYPE zabaputil_if_bus_sd_dlv=>ty_t_vbfa.

    "! The orders a delivery was created from
    METHODS orders_of
      IMPORTING
        delivery      TYPE string
      RETURNING
        VALUE(result) TYPE string_table.

    "! The handling units packed for a delivery, as links below it
    METHODS hus_add
      IMPORTING
        delivery TYPE string
      CHANGING
        links    TYPE zcerp_if_sd_flow_source=>ty_t_link.

  PRIVATE SECTION.
ENDCLASS.


CLASS zcerp_cl_sd_flow_source_live IMPLEMENTATION.

  METHOD zcerp_if_sd_flow_source~flow_read.

    DATA lt_current TYPE zabaputil_cl_util_util_context=>ty_t_range.
    DATA lt_vbeln   TYPE zabaputil_cl_util_util_context=>ty_t_range.
    DATA lv_error   TYPE abap_bool.

    CLEAR: links, messages.

    IF document IS INITIAL.
      INSERT `Enter a document.` INTO TABLE messages.
      RETURN.
    ENDIF.
    DATA(lv_vbeln) = zabaputil_cl_util_util_context=>conv_alpha_in( iv_value = document iv_length = 10 ).
    DATA(lv_number) = zabaputil_cl_util_util_context=>conv_alpha_out( lv_vbeln ).

    " the root: the order of a delivery, the order itself, or a delivery of no order
    DATA(lt_order) = orders_of( lv_vbeln ).
    IF lt_order IS NOT INITIAL.
      LOOP AT lt_order INTO DATA(lv_order).
        INSERT VALUE #( document = zabaputil_cl_util_util_context=>conv_alpha_out( lv_order )
                        category = zcerp_if_sd_flow_source=>cs_category-order ) INTO TABLE links.
        INSERT VALUE #( sign = `I` option = `EQ` low = lv_order ) INTO TABLE lt_current.
      ENDLOOP.
    ELSE.
      INSERT VALUE #( sign = `I` option = `EQ` low = lv_vbeln ) INTO TABLE lt_current.
      DATA(lt_first) = following( lt_current ).
      IF line_exists( lt_first[ vbtyp_n = zcerp_if_sd_flow_source=>cs_category-delivery
                                vbtyp_v = zcerp_if_sd_flow_source=>cs_category-order ] ).
        INSERT VALUE #( document = lv_number
                        category = zcerp_if_sd_flow_source=>cs_category-order ) INTO TABLE links.
      ELSE.
        zabaputil_cl_bus_factory=>sd_dlv( )->read( EXPORTING iv_vbeln    = lv_vbeln
                                                   IMPORTING es_likp     = DATA(ls_likp)
                                                             ev_is_error = lv_error ).
        IF lv_error = abap_false AND ls_likp IS NOT INITIAL.
          INSERT VALUE #( document   = lv_number
                          category   = zcerp_if_sd_flow_source=>cs_category-delivery
                          created_on = ls_likp-erdat ) INTO TABLE links.
        ELSE.
          " an order without a delivery yet
          lt_vbeln = lt_current.
          zabaputil_cl_bus_factory=>sd_order( )->read_items_list( EXPORTING it_vbeln = lt_vbeln
                                                                  IMPORTING et_vbap  = DATA(lt_vbap) ).
          IF lt_vbap IS INITIAL.
            INSERT |Document { lv_number } does not exist.| INTO TABLE messages.
            RETURN.
          ENDIF.
          INSERT VALUE #( document = lv_number
                          category = zcerp_if_sd_flow_source=>cs_category-order ) INTO TABLE links.
          RETURN.
        ENDIF.
      ENDIF.
    ENDIF.

    " down the flow: what follows the root, then what follows its deliveries -
    " the table has a row per item, the flow one per document
    DO 2 TIMES.
      DATA(lt_vbfa) = following( lt_current ).
      CLEAR lt_current.
      LOOP AT lt_vbfa INTO DATA(ls_vbfa).
        " a picking keeps the number of its delivery: no document of its own
        IF ls_vbfa-vbtyp_n = zcerp_if_sd_flow_source=>cs_category-picking OR ls_vbfa-vbeln = ls_vbfa-vbelv.
          CONTINUE.
        ENDIF.
        DATA(ls_link) = VALUE zcerp_if_sd_flow_source=>ty_s_link(
                                  predecessor = zabaputil_cl_util_util_context=>conv_alpha_out( ls_vbfa-vbelv )
                                  document    = zabaputil_cl_util_util_context=>conv_alpha_out( ls_vbfa-vbeln )
                                  category    = ls_vbfa-vbtyp_n
                                  created_on  = ls_vbfa-erdat ).
        IF line_exists( links[ predecessor = ls_link-predecessor
                               document    = ls_link-document ] ).
          CONTINUE.
        ENDIF.
        INSERT ls_link INTO TABLE links.
        IF ls_vbfa-vbtyp_n = zcerp_if_sd_flow_source=>cs_category-delivery.
          INSERT VALUE #( sign = `I` option = `EQ` low = ls_vbfa-vbeln ) INTO TABLE lt_current.
        ENDIF.
      ENDLOOP.
      IF lt_current IS INITIAL.
        EXIT.
      ENDIF.
    ENDDO.

    " the handling units of every delivery
    LOOP AT links INTO DATA(ls_delivery) WHERE category = zcerp_if_sd_flow_source=>cs_category-delivery.
      hus_add( EXPORTING delivery = ls_delivery-document
               CHANGING  links    = links ).
    ENDLOOP.

  ENDMETHOD.

  METHOD following.

    IF documents IS INITIAL.
      RETURN.
    ENDIF.
    zabaputil_cl_bus_factory=>sd_dlv( )->read_flow_list( EXPORTING it_vbelv = documents
                                                         IMPORTING et_vbfa  = result ).

  ENDMETHOD.

  METHOD orders_of.

    DATA lt_vbeln   TYPE zabaputil_cl_util_util_context=>ty_t_range.
    DATA lt_vbtyp_n TYPE zabaputil_cl_util_util_context=>ty_t_range.

    INSERT VALUE #( sign = `I` option = `EQ` low = delivery ) INTO TABLE lt_vbeln.
    INSERT VALUE #( sign = `I` option = `EQ` low = zcerp_if_sd_flow_source=>cs_category-delivery ) INTO TABLE lt_vbtyp_n.
    zabaputil_cl_bus_factory=>sd_dlv( )->read_flow_list( EXPORTING it_vbeln   = lt_vbeln
                                                                   it_vbtyp_n = lt_vbtyp_n
                                                         IMPORTING et_vbfa    = DATA(lt_vbfa) ).
    LOOP AT lt_vbfa INTO DATA(ls_vbfa) WHERE vbtyp_v = zcerp_if_sd_flow_source=>cs_category-order.
      DATA(lv_order) = CONV string( ls_vbfa-vbelv ).
      IF NOT line_exists( result[ table_line = lv_order ] ).
        INSERT lv_order INTO TABLE result.
      ENDIF.
    ENDLOOP.

  ENDMETHOD.

  METHOD hus_add.

    zabaputil_cl_bus_factory=>sd_dlv( )->read_weights( EXPORTING iv_vbeln = zabaputil_cl_util_util_context=>conv_alpha_in( iv_value = delivery iv_length = 10 )
                                                       IMPORTING et_hu    = DATA(lt_hu) ).
    LOOP AT lt_hu INTO DATA(ls_hu).
      INSERT VALUE #( predecessor = delivery
                      document    = condense( CONV string( ls_hu-exidv ) )
                      category    = zcerp_if_sd_flow_source=>cs_category-hu
                      text        = zabaputil_cl_util_util_context=>conv_alpha_out( ls_hu-vhilm ) ) INTO TABLE links.
    ENDLOOP.

  ENDMETHOD.

ENDCLASS.
