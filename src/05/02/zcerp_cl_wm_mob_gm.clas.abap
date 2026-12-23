"! Process "Goods receipt and goods issue" (WM-04) in three variants (c_id),
"! three entries of the menu:
"!
"! <ul>
"! <li><strong>Goods receipt for purchase order</strong>: purchase order,
"! material, quantity. post( ) posts the goods receipt (101) into the
"! storage location of the warehouse and creates the transfer order of the
"! putaway from the goods receipt area (902, the material document as bin);
"! the putaway strategy of LE-WM finds the bin, the worker confirms it with
"! "Confirm transfer order".</li>
"! <li><strong>Goods issue for delivery</strong>: the delivery. post( )
"! creates the picking transfer order of the delivery, confirmed with
"! "Confirm transfer order" as well.</li>
"! <li><strong>Goods issue to cost center</strong>: cost center, material,
"! quantity, source bin (the oldest stock proposed). post( ) posts the
"! goods issue (201) and moves the stock from the bin to the goods issue
"! area (911) with a transfer order confirmed at once.</li>
"! </ul>
"!
"! Movement types are values of the setup (IM_MOVEMENT_TYPE,
"! MOVEMENT_TYPE) with the standard as default; plant and storage location
"! of the warehouse are values of the setup (PLANT, STORAGE_LOCATION). The
"! goods movement and the transfer order are two postings: when the
"! transfer order fails, the goods movement stays posted and the worker is
"! told what is left to do - it is not an error, posting again would post
"! the goods twice. Nothing of it has run on an ERP system.
CLASS zcerp_cl_wm_mob_gm DEFINITION
  PUBLIC
  FINAL
  CREATE PUBLIC.

  PUBLIC SECTION.

    INTERFACES z2ui5_if_mob_process.
    INTERFACES z2ui5_if_mob_proposal.
    INTERFACES z2ui5_if_mob_step.
    INTERFACES z2ui5_if_mob_step_hint.

    CONSTANTS:
      "! the ids of the variants
      BEGIN OF c_id,
        goods_receipt TYPE string VALUE `WM_GR_PO`,
        delivery      TYPE string VALUE `WM_GI_DLV`,
        cost_center   TYPE string VALUE `WM_GI_CC`,
      END OF c_id.

    CONSTANTS:
      BEGIN OF c_step,
        document   TYPE string VALUE `DOCUMENT`,
        account    TYPE string VALUE `ACCOUNT`,
        product    TYPE string VALUE `PRODUCT`,
        quantity   TYPE string VALUE `QUANTITY`,
        source_bin TYPE string VALUE `SOURCE_BIN`,
      END OF c_step.

    "! @parameter iv_id       | a value of c_id - initial: c_id-goods_receipt
    "! @parameter io_backend  | not supplied: zcerp_cl_wm_mob_gm_backend
    "! @parameter io_settings | not supplied: zcerp_cl_wm_mob_settings
    METHODS constructor
      IMPORTING
        iv_id       TYPE string OPTIONAL
        io_backend  TYPE REF TO zcerp_if_wm_mob_gm_backend OPTIONAL
        io_settings TYPE REF TO z2ui5_if_mob_settings OPTIONAL.

  PROTECTED SECTION.
  PRIVATE SECTION.

    DATA mv_id       TYPE string.
    DATA mo_backend  TYPE REF TO zcerp_if_wm_mob_gm_backend.
    DATA mo_settings TYPE REF TO z2ui5_if_mob_settings.
    DATA mt_step     TYPE z2ui5_if_mob_process=>ty_t_step.
    " the cache of one roundtrip, each by its key
    DATA mv_doc_key  TYPE string.
    DATA ms_document TYPE zcerp_if_wm_mob_gm_backend=>ty_s_document.
    DATA mv_unit_key TYPE string.
    DATA mv_unit     TYPE string.
    DATA mv_stk_key  TYPE string.
    DATA mt_stock    TYPE zcerp_if_wm_mob_gm_backend=>ty_t_stock.

    " the purchase order or delivery, from the cache or read once
    METHODS document_get
      IMPORTING
        iv_document   TYPE string
      RETURNING
        VALUE(result) TYPE zcerp_if_wm_mob_gm_backend=>ty_s_document.

    " the base unit of a material, from the cache or read once
    METHODS unit_get
      IMPORTING
        iv_material   TYPE string
      RETURNING
        VALUE(result) TYPE string.

    " the stock of a material, from the cache or read once
    METHODS stock_get
      IMPORTING
        iv_warehouse  TYPE string
        iv_material   TYPE string
      RETURNING
        VALUE(result) TYPE zcerp_if_wm_mob_gm_backend=>ty_t_stock.

    " the open purchase order item of the material - initial: none
    METHODS po_item
      IMPORTING
        is_document   TYPE zcerp_if_wm_mob_gm_backend=>ty_s_document
        iv_material   TYPE string
      RETURNING
        VALUE(result) TYPE zcerp_if_wm_mob_gm_backend=>ty_s_item.

    " the items of a document in one line: `10 P-109 8 PC, 20 P-100 5 PC`
    CLASS-METHODS items_text
      IMPORTING
        is_document   TYPE zcerp_if_wm_mob_gm_backend=>ty_s_document
      RETURNING
        VALUE(result) TYPE string.

    CLASS-METHODS collected
      IMPORTING
        is_context    TYPE z2ui5_if_mob_types=>ty_s_context
        iv_object     TYPE string
      RETURNING
        VALUE(result) TYPE z2ui5_if_mob_types=>ty_s_value.

    " the collected value of an object; raises when it is missing
    CLASS-METHODS value_get
      IMPORTING
        is_context    TYPE z2ui5_if_mob_types=>ty_s_context
        iv_object     TYPE string
      RETURNING
        VALUE(result) TYPE z2ui5_if_mob_types=>ty_s_value
      RAISING
        z2ui5_cx_mob_error.

    " a value of the setup: initial is replaced by iv_default, and without
    " a default it raises
    METHODS parameter
      IMPORTING
        iv_warehouse  TYPE string
        iv_name       TYPE string
        iv_default    TYPE string OPTIONAL
      RETURNING
        VALUE(result) TYPE string
      RAISING
        z2ui5_cx_mob_error.

    METHODS post_goods_receipt
      IMPORTING
        is_context    TYPE z2ui5_if_mob_types=>ty_s_context
      RETURNING
        VALUE(result) TYPE z2ui5_if_mob_types=>ty_s_post_result
      RAISING
        z2ui5_cx_mob_error.

    METHODS post_delivery
      IMPORTING
        is_context    TYPE z2ui5_if_mob_types=>ty_s_context
      RETURNING
        VALUE(result) TYPE z2ui5_if_mob_types=>ty_s_post_result
      RAISING
        z2ui5_cx_mob_error.

    METHODS post_cost_center
      IMPORTING
        is_context    TYPE z2ui5_if_mob_types=>ty_s_context
      RETURNING
        VALUE(result) TYPE z2ui5_if_mob_types=>ty_s_post_result
      RAISING
        z2ui5_cx_mob_error.

ENDCLASS.


CLASS zcerp_cl_wm_mob_gm IMPLEMENTATION.

  METHOD constructor.

    mv_id = SWITCH #( iv_id
                      WHEN c_id-delivery    THEN c_id-delivery
                      WHEN c_id-cost_center THEN c_id-cost_center
                      ELSE c_id-goods_receipt ).
    mo_backend = COND #( WHEN io_backend IS BOUND THEN io_backend ELSE NEW zcerp_cl_wm_mob_gm_backend( ) ).
    mo_settings = COND #( WHEN io_settings IS BOUND THEN io_settings ELSE NEW zcerp_cl_wm_mob_settings( ) ).

    CASE mv_id.
      WHEN c_id-goods_receipt.
        mt_step = VALUE #(
            ( me )
            ( NEW z2ui5_cl_mob_step_verify( iv_id          = c_step-product
                                            iv_object      = z2ui5_if_mob_types=>c_object-product
                                            it_kind        = VALUE #( ( z2ui5_if_mob_types=>c_kind-product ) )
                                            iv_instruction = `Scan material`
                                            iv_label       = `Material`
                                            io_proposal    = me
                                            io_hint        = me ) )
            ( NEW z2ui5_cl_mob_step_verify( iv_id          = c_step-quantity
                                               iv_object      = z2ui5_if_mob_types=>c_object-quantity
                                               it_kind        = VALUE #( ( z2ui5_if_mob_types=>c_kind-quantity ) )
                                               iv_instruction = `Enter quantity, &1 are ordered`
                                               io_proposal    = me ) ) ).
      WHEN c_id-delivery.
        mt_step = VALUE #( ( me ) ).
      WHEN OTHERS.
        mt_step = VALUE #(
            ( NEW z2ui5_cl_mob_step_verify( iv_id          = c_step-account
                                               iv_object      = z2ui5_if_mob_types=>c_object-account
                                               it_kind        = VALUE #( ( z2ui5_if_mob_types=>c_kind-account ) )
                                               iv_instruction = `Scan cost center`
                                               iv_label       = `Cost center`
                                               io_proposal    = me ) )
            ( NEW z2ui5_cl_mob_step_verify( iv_id          = c_step-product
                                               iv_object      = z2ui5_if_mob_types=>c_object-product
                                               it_kind        = VALUE #( ( z2ui5_if_mob_types=>c_kind-product ) )
                                               iv_instruction = `Scan material`
                                               iv_label       = `Material`
                                               io_proposal    = me ) )
            ( NEW z2ui5_cl_mob_step_verify( iv_id          = c_step-quantity
                                            iv_object      = z2ui5_if_mob_types=>c_object-quantity
                                            it_kind        = VALUE #( ( z2ui5_if_mob_types=>c_kind-quantity ) )
                                            iv_instruction = `Enter quantity`
                                            io_proposal    = me
                                            io_hint        = me ) )
            ( NEW z2ui5_cl_mob_step_verify( iv_id          = c_step-source_bin
                                               iv_object      = z2ui5_if_mob_types=>c_object-source_bin
                                               it_kind        = VALUE #( ( z2ui5_if_mob_types=>c_kind-bin ) )
                                               iv_instruction = `Take from bin &1`
                                               io_proposal    = me ) ) ).
    ENDCASE.

  ENDMETHOD.

  METHOD z2ui5_if_mob_process~describe.

    result = VALUE #(
        id             = mv_id
        area           = zcerp_cl_99_mob_hosts=>cs_module-wm
        title          = SWITCH #( mv_id
                                   WHEN c_id-delivery    THEN `Goods issue for delivery`
                                   WHEN c_id-cost_center THEN `Goods issue to cost center`
                                   ELSE `Goods receipt for purchase order` )
        kind           = z2ui5_if_mob_types=>c_process_kind-posting
        needs_resource = abap_false
        sort           = SWITCH #( mv_id
                                   WHEN c_id-delivery    THEN 41
                                   WHEN c_id-cost_center THEN 42
                                   ELSE 40 ) ).
    result-s_default_profile-t_object = VALUE #(
        ( object = z2ui5_if_mob_types=>c_object-document   verify = abap_true changeable = abap_true )
        ( object = z2ui5_if_mob_types=>c_object-account    verify = abap_true changeable = abap_true )
        ( object = z2ui5_if_mob_types=>c_object-product    verify = abap_true changeable = abap_true )
        ( object = z2ui5_if_mob_types=>c_object-quantity   verify = abap_true changeable = abap_true )
        ( object = z2ui5_if_mob_types=>c_object-source_bin verify = abap_true changeable = abap_true ) ).

  ENDMETHOD.

  METHOD z2ui5_if_mob_process~get_steps.

    result = mt_step.

  ENDMETHOD.

  METHOD z2ui5_if_mob_process~fetch_work.

    " ad-hoc work: the worker brings the document
    CLEAR: cs_context-warehouse_order, cs_context-warehouse_task.

  ENDMETHOD.

  METHOD z2ui5_if_mob_step~describe.

    " the document step: purchase order or delivery
    result = VALUE #( id          = c_step-document
                      object      = z2ui5_if_mob_types=>c_object-document
                      t_kind      = VALUE #( ( z2ui5_if_mob_types=>c_kind-document ) )
                      instruction = COND #( WHEN mv_id = c_id-delivery THEN `Scan delivery` ELSE `Scan purchase order` ) ).

  ENDMETHOD.

  METHOD z2ui5_if_mob_step~is_needed.

    result = abap_true.

  ENDMETHOD.

  METHOD z2ui5_if_mob_step~on_token.

    DATA lv_open TYPE abap_bool.

    DATA(lv_number) = zabaputil_cl_util_util_context=>conv_alpha_out( condense( is_token-value ) ).
    DATA(lv_what) = COND string( WHEN mv_id = c_id-delivery THEN `Delivery` ELSE `Purchase order` ).
    DATA(ls_document) = document_get( lv_number ).
    IF ls_document-found = abap_false.
      result = VALUE #( status  = z2ui5_if_mob_types=>c_step_status-error
                        message = |{ lv_what } { lv_number } does not exist| ).
      RETURN.
    ENDIF.

    " an item of the plant of the warehouse that is still open
    DATA(lv_plant) = parameter( iv_warehouse = is_context-warehouse
                                iv_name      = zcerp_cl_wm_mob_settings=>c_parameter-plant ).
    LOOP AT ls_document-t_item TRANSPORTING NO FIELDS WHERE plant = lv_plant AND closed = abap_false.
      lv_open = abap_true.
      EXIT.
    ENDLOOP.
    IF lv_open = abap_false.
      result = VALUE #( status  = z2ui5_if_mob_types=>c_step_status-error
                        message = |{ lv_what } { lv_number } has nothing open for plant { lv_plant }| ).
      RETURN.
    ENDIF.

    result = VALUE #( status = z2ui5_if_mob_types=>c_step_status-done
                      value  = ls_document-document ).

  ENDMETHOD.

  METHOD z2ui5_if_mob_proposal~get_proposal.

    result-object = iv_object.
    DATA(lv_material) = to_upper( condense( collected( is_context = is_context
                                                       iv_object  = z2ui5_if_mob_types=>c_object-product )-value ) ).

    CASE iv_object.
      WHEN z2ui5_if_mob_types=>c_object-quantity.
        IF lv_material IS INITIAL.
          RETURN.
        ENDIF.
        IF mv_id = c_id-goods_receipt.
          " the ordered quantity: less is a partial receipt, more is refused
          DATA(ls_item) = po_item( is_document = document_get( collected( is_context = is_context
                                                                          iv_object  = z2ui5_if_mob_types=>c_object-document )-value )
                                   iv_material = lv_material ).
          result-value = ls_item-quantity.
          result-unit  = ls_item-unit.
        ELSE.
          result-unit = unit_get( lv_material ).
        ENDIF.
      WHEN z2ui5_if_mob_types=>c_object-source_bin.
        " the oldest stock with enough quantity, else the oldest stock
        IF lv_material IS INITIAL.
          RETURN.
        ENDIF.
        DATA(lt_stock) = stock_get( iv_warehouse = is_context-warehouse
                                    iv_material  = lv_material ).
        DATA(lv_quantity) = collected( is_context = is_context
                                       iv_object  = z2ui5_if_mob_types=>c_object-quantity )-value.
        LOOP AT lt_stock INTO DATA(ls_stock).
          IF lv_quantity IS INITIAL
              OR zcerp_cl_wm_mob_util=>quantity( ls_stock-quantity ) >= zcerp_cl_wm_mob_util=>quantity( lv_quantity ).
            result-value = ls_stock-bin.
            RETURN.
          ENDIF.
        ENDLOOP.
        IF lt_stock IS NOT INITIAL.
          result-value = lt_stock[ 1 ]-bin.
        ENDIF.
    ENDCASE.

  ENDMETHOD.

  METHOD z2ui5_if_mob_step_hint~get_hint.

    CASE iv_step.
      WHEN c_step-product.
        DATA(ls_document) = document_get( collected( is_context = is_context
                                                     iv_object  = z2ui5_if_mob_types=>c_object-document )-value ).
        IF ls_document-found = abap_true.
          result = |Items: { items_text( ls_document ) }|.
        ENDIF.
      WHEN c_step-quantity.
        DATA(lv_material) = to_upper( condense( collected( is_context = is_context
                                                           iv_object  = z2ui5_if_mob_types=>c_object-product )-value ) ).
        IF lv_material IS INITIAL.
          RETURN.
        ENDIF.
        DATA(lv_unit) = unit_get( lv_material ).
        DATA(lv_stock) = REDUCE zcerp_cl_wm_mob_util=>ty_quantity(
                             INIT lv_sum = CONV zcerp_cl_wm_mob_util=>ty_quantity( 0 )
                             FOR ls_stock IN stock_get( iv_warehouse = is_context-warehouse
                                                        iv_material  = lv_material )
                             NEXT lv_sum = lv_sum + zcerp_cl_wm_mob_util=>quantity( ls_stock-quantity ) ).
        result = |in { lv_unit }, in the warehouse { zcerp_cl_wm_mob_util=>quantity_text( lv_stock ) }|.
    ENDCASE.

  ENDMETHOD.

  METHOD z2ui5_if_mob_process~post.

    CLEAR: mv_doc_key, ms_document, mv_stk_key, mt_stock.
    result = SWITCH #( mv_id
                       WHEN c_id-delivery    THEN post_delivery( is_context )
                       WHEN c_id-cost_center THEN post_cost_center( is_context )
                       ELSE post_goods_receipt( is_context ) ).

  ENDMETHOD.

  METHOD post_goods_receipt.

    DATA lv_document TYPE string.
    DATA lv_order    TYPE string.
    DATA lv_dest     TYPE string.
    DATA lv_is_error TYPE abap_bool.
    DATA lt_message  TYPE string_table.

    DATA(lv_po) = value_get( is_context = is_context
                             iv_object  = z2ui5_if_mob_types=>c_object-document )-value.
    DATA(lv_material) = to_upper( value_get( is_context = is_context
                                             iv_object  = z2ui5_if_mob_types=>c_object-product )-value ).
    DATA(ls_quantity) = value_get( is_context = is_context
                                   iv_object  = z2ui5_if_mob_types=>c_object-quantity ).
    DATA(lv_plant) = parameter( iv_warehouse = is_context-warehouse
                                iv_name      = zcerp_cl_wm_mob_settings=>c_parameter-plant ).
    DATA(lv_storage_location) = parameter( iv_warehouse = is_context-warehouse
                                           iv_name      = zcerp_cl_wm_mob_settings=>c_parameter-storage_location ).

    DATA(ls_item) = po_item( is_document = document_get( lv_po )
                             iv_material = lv_material ).
    IF ls_item IS INITIAL OR ls_item-plant <> lv_plant.
      result-is_error = abap_true.
      INSERT |{ lv_material } is not an open item of purchase order { lv_po } for plant { lv_plant } - nothing posted|
             INTO TABLE result-t_message.
      RETURN.
    ENDIF.
    DATA(lv_unit) = COND string( WHEN ls_quantity-unit IS INITIAL THEN ls_item-unit ELSE to_upper( ls_quantity-unit ) ).
    IF lv_unit <> ls_item-unit.
      result-is_error = abap_true.
      INSERT |Unit { lv_unit } is not the order unit { ls_item-unit } - nothing posted| INTO TABLE result-t_message.
      RETURN.
    ENDIF.
    DATA(lv_quantity) = zcerp_cl_wm_mob_util=>quantity( ls_quantity-value ).
    DATA(lv_text) = zcerp_cl_wm_mob_util=>quantity_text( lv_quantity ).

    mo_backend->post_goods_receipt( EXPORTING iv_order            = lv_po
                                              iv_item             = ls_item-item
                                              iv_material         = lv_material
                                              iv_plant            = lv_plant
                                              iv_storage_location = lv_storage_location
                                              iv_quantity         = lv_quantity
                                              iv_unit             = lv_unit
                                    IMPORTING ev_document         = lv_document
                                              ev_is_error         = lv_is_error
                                              et_message          = lt_message ).
    IF lv_is_error = abap_true.
      result-is_error = abap_true.
      INSERT |Goods receipt not posted| INTO TABLE result-t_message.
      INSERT LINES OF lt_message INTO TABLE result-t_message.
      RETURN.
    ENDIF.
    INSERT |Goods receipt { lv_text } { lv_unit } { lv_material } for purchase order { lv_po } posted, material document { lv_document }|
           INTO TABLE result-t_message.
    result-t_display = VALUE #( ( group = `Goods receipt` label = `Purchase order`   value = |{ lv_po } / { ls_item-item }| )
                                ( group = `Goods receipt` label = `Material`     value = lv_material )
                                ( group = `Goods receipt` label = `Quantity`        value = lv_text unit = lv_unit )
                                ( group = `Goods receipt` label = `Material document` value = lv_document ) ).

    " the putaway from the goods receipt area: the strategy finds the bin
    mo_backend->create_order( EXPORTING iv_warehouse = is_context-warehouse
                                        is_order     = VALUE #( movement_type    = parameter( iv_warehouse = is_context-warehouse
                                                                                              iv_name      = zcerp_cl_wm_mob_settings=>c_parameter-movement_type
                                                                                              iv_default   = `101` )
                                                                plant            = lv_plant
                                                                storage_location = lv_storage_location
                                                                material         = lv_material
                                                                quantity         = lv_quantity
                                                                unit             = lv_unit
                                                                source_type      = `902`
                                                                source_bin       = lv_document )
                              IMPORTING ev_order     = lv_order
                                        ev_dest      = lv_dest
                                        ev_is_error  = lv_is_error
                                        et_message   = lt_message ).
    IF lv_is_error = abap_true.
      INSERT |No transfer order for the putaway - the goods receipt is in 902/{ lv_document }| INTO TABLE result-t_message.
      INSERT LINES OF lt_message INTO TABLE result-t_message.
      RETURN.
    ENDIF.
    INSERT |Transfer order { lv_order } puts away to { lv_dest } - put away with "Confirm transfer order"| INTO TABLE result-t_message.
    INSERT VALUE #( group = `Putaway` label = `Transfer order` value = lv_order ) INTO TABLE result-t_display.
    INSERT VALUE #( group = `Putaway` label = `Dest. bin`       value = lv_dest ) INTO TABLE result-t_display.

  ENDMETHOD.

  METHOD post_delivery.

    DATA lv_order    TYPE string.
    DATA lv_is_error TYPE abap_bool.
    DATA lt_message  TYPE string_table.

    DATA(lv_delivery) = value_get( is_context = is_context
                                   iv_object  = z2ui5_if_mob_types=>c_object-document )-value.
    DATA(ls_document) = document_get( lv_delivery ).

    mo_backend->create_delivery_order( EXPORTING iv_warehouse = is_context-warehouse
                                                 iv_delivery  = lv_delivery
                                       IMPORTING ev_order     = lv_order
                                                 ev_is_error  = lv_is_error
                                                 et_message   = lt_message ).
    IF lv_is_error = abap_true.
      result-is_error = abap_true.
      INSERT |No transfer order for delivery { lv_delivery } - nothing posted| INTO TABLE result-t_message.
      INSERT LINES OF lt_message INTO TABLE result-t_message.
      RETURN.
    ENDIF.

    INSERT |Transfer order { lv_order } for delivery { lv_delivery } created - pick with "Confirm transfer order"|
           INTO TABLE result-t_message.
    result-t_display = VALUE #( ( group = `Goods issue` label = `Delivery`        value = lv_delivery )
                                ( group = `Goods issue` label = `Transfer order` value = lv_order ) ).
    LOOP AT ls_document-t_item INTO DATA(ls_item).
      INSERT VALUE #( group = `Delivery`
                      label = |{ ls_item-item } { ls_item-material }|
                      value = ls_item-quantity
                      unit  = ls_item-unit ) INTO TABLE result-t_display.
    ENDLOOP.

  ENDMETHOD.

  METHOD post_cost_center.

    DATA lv_document TYPE string.
    DATA lv_order    TYPE string.
    DATA lv_dest     TYPE string.
    DATA lv_is_error TYPE abap_bool.
    DATA lt_message  TYPE string_table.
    DATA ls_stock    TYPE zcerp_if_wm_mob_gm_backend=>ty_s_stock.

    DATA(lv_cost_center) = to_upper( value_get( is_context = is_context
                                                iv_object  = z2ui5_if_mob_types=>c_object-account )-value ).
    DATA(lv_material) = to_upper( value_get( is_context = is_context
                                             iv_object  = z2ui5_if_mob_types=>c_object-product )-value ).
    DATA(ls_quantity) = value_get( is_context = is_context
                                   iv_object  = z2ui5_if_mob_types=>c_object-quantity ).
    DATA(ls_bin) = zcerp_cl_wm_mob_util=>bin_find( iv_warehouse = is_context-warehouse
                                                   iv_bin       = value_get( is_context = is_context
                                                                             iv_object  = z2ui5_if_mob_types=>c_object-source_bin )-value ).
    DATA(lv_plant) = parameter( iv_warehouse = is_context-warehouse
                                iv_name      = zcerp_cl_wm_mob_settings=>c_parameter-plant ).
    DATA(lv_storage_location) = parameter( iv_warehouse = is_context-warehouse
                                           iv_name      = zcerp_cl_wm_mob_settings=>c_parameter-storage_location ).
    DATA(lv_unit) = unit_get( lv_material ).
    IF ls_quantity-unit IS NOT INITIAL AND to_upper( ls_quantity-unit ) <> lv_unit.
      result-is_error = abap_true.
      INSERT |Unit { ls_quantity-unit } is not the base unit { lv_unit } - nothing posted| INTO TABLE result-t_message.
      RETURN.
    ENDIF.
    DATA(lv_quantity) = zcerp_cl_wm_mob_util=>quantity( ls_quantity-value ).
    DATA(lv_text) = zcerp_cl_wm_mob_util=>quantity_text( lv_quantity ).

    " the stock on the bin: enough of it, and its batch
    DATA(lt_stock) = stock_get( iv_warehouse = is_context-warehouse
                                iv_material  = lv_material ).
    LOOP AT lt_stock INTO DATA(ls_on_bin)
         WHERE type = ls_bin-type AND bin = ls_bin-bin.
      IF zcerp_cl_wm_mob_util=>quantity( ls_on_bin-quantity ) >= lv_quantity.
        ls_stock = ls_on_bin.
        EXIT.
      ENDIF.
    ENDLOOP.
    IF ls_stock IS INITIAL.
      result-is_error = abap_true.
      INSERT |{ lv_text } { lv_unit } { lv_material } are not available on { ls_bin-type }/{ ls_bin-bin } - nothing posted|
             INTO TABLE result-t_message.
      RETURN.
    ENDIF.

    mo_backend->post_goods_issue( EXPORTING iv_cost_center      = lv_cost_center
                                            iv_material         = lv_material
                                            iv_plant            = lv_plant
                                            iv_storage_location = lv_storage_location
                                            iv_batch            = ls_stock-batch
                                            iv_quantity         = lv_quantity
                                            iv_unit             = lv_unit
                                  IMPORTING ev_document         = lv_document
                                            ev_is_error         = lv_is_error
                                            et_message          = lt_message ).
    IF lv_is_error = abap_true.
      result-is_error = abap_true.
      INSERT |Goods issue not posted| INTO TABLE result-t_message.
      INSERT LINES OF lt_message INTO TABLE result-t_message.
      RETURN.
    ENDIF.
    INSERT |Goods issue { lv_text } { lv_unit } { lv_material } to cost center { lv_cost_center } posted, material document { lv_document }|
           INTO TABLE result-t_message.
    result-t_display = VALUE #( ( group = `Goods issue` label = `Cost center`  value = lv_cost_center )
                                ( group = `Goods issue` label = `Material`      value = lv_material )
                                ( group = `Goods issue` label = `Quantity`         value = lv_text unit = lv_unit )
                                ( group = `Goods issue` label = `Source bin`     value = |{ ls_bin-type }/{ ls_bin-bin }| )
                                ( group = `Goods issue` label = `Material document` value = lv_document ) ).
    IF ls_stock-batch IS NOT INITIAL.
      INSERT VALUE #( group = `Goods issue` label = `Batch` value = ls_stock-batch ) INTO result-t_display INDEX 3.
    ENDIF.

    " the stock leaves the bin for the goods issue area, confirmed at once
    mo_backend->create_order( EXPORTING iv_warehouse = is_context-warehouse
                                        is_order     = VALUE #( movement_type    = parameter( iv_warehouse = is_context-warehouse
                                                                                              iv_name      = zcerp_cl_wm_mob_settings=>c_parameter-movement_type
                                                                                              iv_default   = `201` )
                                                                plant            = lv_plant
                                                                storage_location = lv_storage_location
                                                                material         = lv_material
                                                                batch            = ls_stock-batch
                                                                quantity         = lv_quantity
                                                                unit             = lv_unit
                                                                source_type      = ls_bin-type
                                                                source_bin       = ls_bin-bin
                                                                dest_type        = `911`
                                                                dest_bin         = lv_document
                                                                confirm          = abap_true )
                              IMPORTING ev_order     = lv_order
                                        ev_dest      = lv_dest
                                        ev_is_error  = lv_is_error
                                        et_message   = lt_message ).
    IF lv_is_error = abap_true.
      INSERT |No transfer order from the bin - the goods issue is in 911/{ lv_document } and still has to be taken from the bin|
             INTO TABLE result-t_message.
      INSERT LINES OF lt_message INTO TABLE result-t_message.
      RETURN.
    ENDIF.
    INSERT |Transfer order { lv_order } to { lv_dest } confirmed| INTO TABLE result-t_message.
    INSERT VALUE #( group = `Goods issue` label = `Transfer order` value = lv_order ) INTO TABLE result-t_display.

  ENDMETHOD.

  METHOD document_get.

    DATA(lv_key) = to_upper( condense( iv_document ) ).
    IF lv_key IS INITIAL.
      CLEAR result.
      RETURN.
    ENDIF.
    IF lv_key <> mv_doc_key.
      ms_document = COND #( WHEN mv_id = c_id-delivery
                            THEN mo_backend->read_delivery( lv_key )
                            ELSE mo_backend->read_purchase_order( lv_key ) ).
      mv_doc_key = lv_key.
    ENDIF.
    result = ms_document.

  ENDMETHOD.

  METHOD unit_get.

    IF iv_material <> mv_unit_key.
      mv_unit     = to_upper( mo_backend->read_unit( iv_material ) ).
      mv_unit_key = iv_material.
    ENDIF.
    result = mv_unit.

  ENDMETHOD.

  METHOD stock_get.

    DATA(lv_key) = |{ iv_warehouse }/{ iv_material }|.
    IF lv_key <> mv_stk_key.
      mt_stock   = mo_backend->read_stock( iv_warehouse = iv_warehouse
                                           iv_material  = iv_material ).
      mv_stk_key = lv_key.
    ENDIF.
    result = mt_stock.

  ENDMETHOD.

  METHOD po_item.

    LOOP AT is_document-t_item INTO result WHERE closed = abap_false.
      IF to_upper( result-material ) = iv_material.
        RETURN.
      ENDIF.
    ENDLOOP.
    CLEAR result.

  ENDMETHOD.

  METHOD items_text.

    LOOP AT is_document-t_item INTO DATA(ls_item) WHERE closed = abap_false.
      result = COND #( WHEN result IS INITIAL THEN `` ELSE |{ result }, | ) &&
               |{ ls_item-item } { ls_item-material } { ls_item-quantity } { ls_item-unit }|.
    ENDLOOP.

  ENDMETHOD.

  METHOD collected.

    result = VALUE #( is_context-t_value[ object = iv_object ] OPTIONAL ).

  ENDMETHOD.

  METHOD value_get.

    result = collected( is_context = is_context
                        iv_object  = iv_object ).
    IF result-value IS INITIAL.
      RAISE EXCEPTION TYPE z2ui5_cx_mob_error
        EXPORTING
          text = |{ iv_object } is not scanned - nothing posted|.
    ENDIF.
    result-value = condense( result-value ).

  ENDMETHOD.

  METHOD parameter.

    result = mo_settings->get_parameter( iv_warehouse = iv_warehouse
                                         iv_process   = mv_id
                                         iv_name      = iv_name ).
    IF result IS NOT INITIAL.
      RETURN.
    ENDIF.
    result = iv_default.
    IF result IS INITIAL.
      RAISE EXCEPTION TYPE z2ui5_cx_mob_error
        EXPORTING
          text = |{ iv_name } is not set up for warehouse number { iv_warehouse } - nothing posted|.
    ENDIF.

  ENDMETHOD.

ENDCLASS.
