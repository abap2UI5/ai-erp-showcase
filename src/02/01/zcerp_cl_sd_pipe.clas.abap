"! <p class="shorttext synchronized" lang="en">Order processing - stages, values, board and charts</p>
"!
"! What the order board (zcerp_cl_sd_kan_app) and the sales analysis
"! (zcerp_cl_sd_ana_app) make of the quotations, orders and deliveries a
"! zcerp_if_sd_pipe_source reads - without reading anything itself:
"! <ul>
"! <li>the stage of an order: open (nothing delivered), in picking (a
"! delivery without its goods issue, or quantity still open), delivered
"! (everything issued), invoiced (everything invoiced)</li>
"! <li>the columns and cards of the Kanban board (z2ui5_cl_cci_kanban)</li>
"! <li>the value of the orders by how far they are - the items are valued
"! by their share of the quantity - as the funnel quotation, order,
"! delivery, invoice and as the bridge from the order intake to the
"! invoiced revenue (z2ui5_cl_cci_chartjs_cfg)</li>
"! <li>the order intake by customer and by material for a Pareto chart</li>
"! </ul>
CLASS zcerp_cl_sd_pipe DEFINITION
  PUBLIC
  FINAL
  CREATE PUBLIC.

  PUBLIC SECTION.

    CONSTANTS:
      "! The stages of an order - the keys of the columns of the board
      BEGIN OF cs_stage,
        open    TYPE string VALUE `OPEN`,
        picking TYPE string VALUE `PICK`,
        shipped TYPE string VALUE `SHIP`,
        billed  TYPE string VALUE `BILL`,
      END OF cs_stage.

    "! An order open or in picking longer than that many days is late
    CONSTANTS c_late_days TYPE i VALUE 5.

    TYPES ty_amount TYPE zcerp_if_sd_pipe_source=>ty_amount.

    TYPES:
      "! The value of orders by how far they are
      BEGIN OF ty_s_values,
        " the order intake
        ordered  TYPE ty_amount,
        " in no delivery yet
        open     TYPE ty_amount,
        " in a delivery without its goods issue
        picking  TYPE ty_amount,
        " issued, not invoiced
        shipped  TYPE ty_amount,
        invoiced TYPE ty_amount,
      END OF ty_s_values.

    "! The stage of an order (cs_stage) by its items
    CLASS-METHODS stage_of
      IMPORTING
        document      TYPE string
        items         TYPE zcerp_if_sd_pipe_source=>ty_t_item
      RETURNING
        VALUE(result) TYPE string.

    "! The value of items by how far they are - an item by its share of the
    "! quantity
    CLASS-METHODS values_of
      IMPORTING
        items         TYPE zcerp_if_sd_pipe_source=>ty_t_item
      RETURNING
        VALUE(result) TYPE ty_s_values.

    "! The four columns of the board, each with the number and value of its
    "! orders
    "! @parameter limit | the WIP limit of the column in picking
    CLASS-METHODS columns
      IMPORTING
        cards         TYPE z2ui5_cl_cci_kanban=>ty_t_card
        documents     TYPE zcerp_if_sd_pipe_source=>ty_t_document
        limit         TYPE i DEFAULT 4
      RETURNING
        VALUE(result) TYPE z2ui5_cl_cci_kanban=>ty_t_column.

    "! A card per order, in the column of its stage, the oldest first; a late
    "! one is orange, an invoiced one cannot be moved
    CLASS-METHODS cards
      IMPORTING
        documents     TYPE zcerp_if_sd_pipe_source=>ty_t_document
        items         TYPE zcerp_if_sd_pipe_source=>ty_t_item
        deliveries    TYPE zcerp_if_sd_pipe_source=>ty_t_delivery
        today         TYPE d
      RETURNING
        VALUE(result) TYPE z2ui5_cl_cci_kanban=>ty_t_card.

    "! What a move of a card from a stage to another one posts
    "! @parameter result | DELIVERY, GOODS_ISSUE, INVOICE, or empty - then message says why not
    CLASS-METHODS move_action
      IMPORTING
        from          TYPE string
        to            TYPE string
      EXPORTING
        message       TYPE string
      RETURNING
        VALUE(result) TYPE string.

    "! The funnel: quotations, orders, delivered, invoiced - by value
    CLASS-METHODS funnel_steps
      IMPORTING
        documents     TYPE zcerp_if_sd_pipe_source=>ty_t_document
        values        TYPE ty_s_values
      RETURNING
        VALUE(result) TYPE z2ui5_cl_cci_chartjs_cfg=>ty_t_category.

    "! The bridge from the order intake down to the invoiced revenue
    CLASS-METHODS bridge_steps
      IMPORTING
        values        TYPE ty_s_values
      RETURNING
        VALUE(result) TYPE z2ui5_cl_cci_chartjs_cfg=>ty_t_step.

    "! The order intake by customer
    CLASS-METHODS by_customer
      IMPORTING
        documents     TYPE zcerp_if_sd_pipe_source=>ty_t_document
      RETURNING
        VALUE(result) TYPE z2ui5_cl_cci_chartjs_cfg=>ty_t_category.

    "! The order intake by material
    CLASS-METHODS by_material
      IMPORTING
        items         TYPE zcerp_if_sd_pipe_source=>ty_t_item
      RETURNING
        VALUE(result) TYPE z2ui5_cl_cci_chartjs_cfg=>ty_t_category.

    "! The share of the quotations that became an order, in percent
    CLASS-METHODS quote_rate
      IMPORTING
        documents     TYPE zcerp_if_sd_pipe_source=>ty_t_document
      RETURNING
        VALUE(result) TYPE i.

    "! The stage in words
    CLASS-METHODS stage_text
      IMPORTING
        stage         TYPE string
      RETURNING
        VALUE(result) TYPE string.

    "! An amount in German: 12.480,00
    CLASS-METHODS amount_text
      IMPORTING
        amount        TYPE ty_amount
      RETURNING
        VALUE(result) TYPE string.

  PROTECTED SECTION.
  PRIVATE SECTION.
    "! The value of a quantity of an item
    CLASS-METHODS share
      IMPORTING
        item          TYPE zcerp_if_sd_pipe_source=>ty_s_item
        quantity      TYPE zcerp_if_sd_pipe_source=>ty_quantity
      RETURNING
        VALUE(result) TYPE ty_amount.
ENDCLASS.


CLASS zcerp_cl_sd_pipe IMPLEMENTATION.

  METHOD stage_of.

    DATA lv_any      TYPE abap_bool.
    DATA lv_issued   TYPE abap_bool VALUE abap_true.
    DATA lv_invoiced TYPE abap_bool VALUE abap_true.

    LOOP AT items INTO DATA(ls_item) WHERE document = document.
      IF ls_item-delivered > 0.
        lv_any = abap_true.
      ENDIF.
      IF ls_item-issued < ls_item-quantity.
        lv_issued = abap_false.
      ENDIF.
      IF ls_item-invoiced < ls_item-quantity.
        lv_invoiced = abap_false.
      ENDIF.
    ENDLOOP.

    result = COND #( WHEN lv_any = abap_false THEN cs_stage-open
                     WHEN lv_invoiced = abap_true THEN cs_stage-billed
                     WHEN lv_issued = abap_true THEN cs_stage-shipped
                     ELSE cs_stage-picking ).

  ENDMETHOD.

  METHOD share.

    IF item-quantity <= 0.
      RETURN.
    ENDIF.
    result = item-net_value * nmin( val1 = quantity
                                    val2 = item-quantity ) / item-quantity.

  ENDMETHOD.

  METHOD values_of.

    LOOP AT items INTO DATA(ls_item).
      DATA(lv_invoiced) = share( item     = ls_item
                                 quantity = ls_item-invoiced ).
      DATA(lv_issued)   = share( item     = ls_item
                                 quantity = ls_item-issued ).
      DATA(lv_delivered) = share( item     = ls_item
                                  quantity = ls_item-delivered ).
      result-ordered  = result-ordered + ls_item-net_value.
      result-invoiced = result-invoiced + lv_invoiced.
      result-shipped  = result-shipped + nmax( val1 = 0
                                               val2 = lv_issued - lv_invoiced ).
      result-picking  = result-picking + nmax( val1 = 0
                                               val2 = lv_delivered - lv_issued ).
      result-open     = result-open + nmax( val1 = 0
                                            val2 = ls_item-net_value - lv_delivered ).
    ENDLOOP.

  ENDMETHOD.

  METHOD columns.

    result = VALUE #(
      ( key = cs_stage-open    title = stage_text( cs_stage-open )    state = z2ui5_cl_cci_kanban=>cs_state-none )
      ( key = cs_stage-picking title = stage_text( cs_stage-picking ) state = z2ui5_cl_cci_kanban=>cs_state-warning
        limit = limit )
      ( key = cs_stage-shipped title = stage_text( cs_stage-shipped ) state = z2ui5_cl_cci_kanban=>cs_state-information )
      ( key = cs_stage-billed  title = stage_text( cs_stage-billed )  state = z2ui5_cl_cci_kanban=>cs_state-success ) ).

    LOOP AT result ASSIGNING FIELD-SYMBOL(<ls_column>).
      DATA(lv_sum)   = CONV ty_amount( 0 ).
      DATA(lv_count) = 0.
      DATA(lv_currency) = `EUR`.
      LOOP AT cards INTO DATA(ls_card) WHERE column = <ls_column>-key.
        DATA(ls_document) = VALUE #( documents[ document = ls_card-key ] OPTIONAL ).
        lv_sum   = lv_sum + ls_document-net_value.
        lv_count = lv_count + 1.
        IF ls_document-currency IS NOT INITIAL.
          lv_currency = ls_document-currency.
        ENDIF.
      ENDLOOP.
      <ls_column>-info = |{ lv_count } { COND #( WHEN lv_count = 1 THEN `order` ELSE `orders` ) }, | &&
                         |{ amount_text( lv_sum ) } { lv_currency }|.
    ENDLOOP.

  ENDMETHOD.

  METHOD cards.

    DATA(lt_document) = documents.
    SORT lt_document BY created_on document.

    LOOP AT lt_document INTO DATA(ls_document) WHERE kind = zcerp_if_sd_pipe_source=>cs_kind-order.
      DATA(lv_stage) = stage_of( document = ls_document-document
                                 items    = items ).
      DATA(lv_age)   = today - ls_document-created_on.
      DATA(lt_text)  = VALUE string_table( ).
      LOOP AT items INTO DATA(ls_item) WHERE document = ls_document-document.
        INSERT |{ ls_item-description }| INTO TABLE lt_text.
      ENDLOOP.
      DATA(lt_dlv) = VALUE string_table( ).
      LOOP AT deliveries INTO DATA(ls_delivery) WHERE document = ls_document-document.
        INSERT |{ ls_delivery-delivery }{ COND #( WHEN ls_delivery-goods_issue = abap_true THEN ` GI` ) }| &&
               |{ COND #( WHEN ls_delivery-invoice IS NOT INITIAL THEN | Inv. { ls_delivery-invoice }| ) }|
               INTO TABLE lt_dlv.
      ENDLOOP.
      DATA(lv_late) = xsdbool( lv_age > c_late_days
                               AND ( lv_stage = cs_stage-open OR lv_stage = cs_stage-picking ) ).
      INSERT VALUE #( key      = ls_document-document
                      column   = lv_stage
                      title    = |Sales order { ls_document-document }|
                      subtitle = ls_document-customer_name
                      text     = concat_lines_of( table = lt_text
                                                  sep   = `, ` ) &&
                                 COND #( WHEN lt_dlv IS NOT INITIAL
                                         THEN | · Delivery { concat_lines_of( table = lt_dlv
                                                                             sep   = `, ` ) }| )
                      info     = |{ amount_text( ls_document-net_value ) } { ls_document-currency } · | &&
                                 |for { lv_age } { COND #( WHEN lv_age = 1 THEN `day` ELSE `days` ) }|
                      state    = COND #( WHEN lv_late = abap_true THEN z2ui5_cl_cci_kanban=>cs_state-warning
                                         WHEN lv_stage = cs_stage-billed THEN z2ui5_cl_cci_kanban=>cs_state-success )
                      tags     = ls_document-doc_type &&
                                 COND #( WHEN lv_late = abap_true THEN `, overdue` ) &&
                                 COND #( WHEN ls_document-reference IS NOT INITIAL THEN `, from quotation` )
                      disabled = xsdbool( lv_stage = cs_stage-billed ) ) INTO TABLE result.
    ENDLOOP.

  ENDMETHOD.

  METHOD move_action.

    CLEAR message.
    IF from = to.
      RETURN.
    ENDIF.
    IF from = cs_stage-open AND to = cs_stage-picking.
      result = `DELIVERY`.
    ELSEIF from = cs_stage-picking AND to = cs_stage-shipped.
      result = `GOODS_ISSUE`.
    ELSEIF from = cs_stage-shipped AND to = cs_stage-billed.
      result = `INVOICE`.
    ELSEIF to = cs_stage-billed.
      message = `Post the goods issue first: drag the order to "Delivered", then to "Billed".`.
    ELSEIF from = cs_stage-open AND to = cs_stage-shipped.
      message = `Deliver first: drag the order to "In picking", then to "Delivered".`.
    ELSE.
      message = `The board does not go back - "Rework delivery" reverses the goods issue.`.
    ENDIF.

  ENDMETHOD.

  METHOD funnel_steps.

    DATA lv_quoted  TYPE ty_amount.

    LOOP AT documents INTO DATA(ls_document) WHERE kind = zcerp_if_sd_pipe_source=>cs_kind-quotation.
      lv_quoted = lv_quoted + ls_document-net_value.
    ENDLOOP.

    result = VALUE #( ( label = `Quotations`  value = lv_quoted          color = `#5899DA` )
                      ( label = `Orders`  value = values-ordered     color = `#3F7FBF` )
                      ( label = `Delivered` value = values-shipped + values-invoiced
                                                                       color = `#2B6CA8` )
                      ( label = `Billed` value = values-invoiced   color = `#19A979` ) ).

  ENDMETHOD.

  METHOD bridge_steps.

    result = VALUE #( ( label = `not delivered yet`          value = - values-open )
                      ( label = `in picking`                 value = - values-picking )
                      ( label = `delivered, not billed`       value = - values-shipped ) ).

  ENDMETHOD.

  METHOD by_customer.

    LOOP AT documents INTO DATA(ls_document) WHERE kind = zcerp_if_sd_pipe_source=>cs_kind-order.
      READ TABLE result ASSIGNING FIELD-SYMBOL(<ls_category>) WITH KEY label = ls_document-customer_name.
      IF sy-subrc <> 0.
        INSERT VALUE #( label = ls_document-customer_name ) INTO TABLE result ASSIGNING <ls_category>.
      ENDIF.
      <ls_category>-value = <ls_category>-value + ls_document-net_value.
    ENDLOOP.
    SORT result BY value DESCENDING label.

  ENDMETHOD.

  METHOD by_material.

    LOOP AT items INTO DATA(ls_item).
      DATA(lv_label) = |{ ls_item-material } { ls_item-description }|.
      READ TABLE result ASSIGNING FIELD-SYMBOL(<ls_category>) WITH KEY label = lv_label.
      IF sy-subrc <> 0.
        INSERT VALUE #( label = lv_label ) INTO TABLE result ASSIGNING <ls_category>.
      ENDIF.
      <ls_category>-value = <ls_category>-value + ls_item-net_value.
    ENDLOOP.
    SORT result BY value DESCENDING label.

  ENDMETHOD.

  METHOD quote_rate.

    DATA lv_all  TYPE i.
    DATA lv_done TYPE i.

    LOOP AT documents INTO DATA(ls_document) WHERE kind = zcerp_if_sd_pipe_source=>cs_kind-quotation.
      lv_all = lv_all + 1.
      IF ls_document-status = `C`.
        lv_done = lv_done + 1.
      ENDIF.
    ENDLOOP.
    IF lv_all > 0.
      result = lv_done * 100 / lv_all.
    ENDIF.

  ENDMETHOD.

  METHOD stage_text.

    result = SWITCH #( stage
                       WHEN cs_stage-open    THEN `Open`
                       WHEN cs_stage-picking THEN `In picking`
                       WHEN cs_stage-shipped THEN `Delivered`
                       WHEN cs_stage-billed  THEN `Billed` ).

  ENDMETHOD.

  METHOD amount_text.

    result = zabaputil_cl_util_util_context=>conv_number_to_string( val           = amount
                                                                    decimals      = 2
                                                                    sep_thousands = '.'
                                                                    sep_decimal   = ',' ).

  ENDMETHOD.

ENDCLASS.
