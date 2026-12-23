"! Process "Goods receipt" - an inbound delivery received at the scanner
"! and put away at once: the worker scans the delivery, a product of it,
"! its batch where the item is notified with one, the quantity, the label
"! of the handling unit the quantity goes into and the bin it is put on.
"!
"! The delivery step takes a delivery of the warehouse that still has
"! something to receive. The product step takes a product of an item with
"! an open quantity - the first such item, when the delivery has several of
"! the product. The quantity proposed is the open quantity of that item;
"! less is a partial receipt and asked for, more is refused. The label of
"! the handling unit is a new number (pallet label, SSCC) or a handling
"! unit that exists already; the destination bin is captured as scanned.
"!
"! The posting reads the delivery again, then
"! <ol><li>creates the handling unit on the staging bay of the delivery
"! when it does not exist yet (packaging material: the value
"! PACKAGING_MATERIAL of the process, else c_packaging_material),</li>
"! <li>posts the goods receipt of the quantity into it,</li>
"! <li>puts it away with a warehouse task confirmed at once (warehouse
"! process type: the value PROCESS_TYPE of the process, else
"! c_process_type).</li></ol>
"! Each is a posting of its own. When the putaway fails the goods receipt
"! stays posted and the worker is told that the handling unit waits on the
"! staging bay. Not covered: a repeated posting while the item still has
"! enough open - that needs a record of the attempt ids; serial numbers and
"! a best-before date of a new batch.
"!
"! The backend is reached through zcerp_if_ewm_mob_gr_backend only; the
"! process is the product step itself. Nothing of it has run on an ERP
"! system.
CLASS zcerp_cl_ewm_mob_gr DEFINITION
  PUBLIC
  FINAL
  CREATE PUBLIC.

  PUBLIC SECTION.

    INTERFACES z2ui5_if_mob_process.
    INTERFACES z2ui5_if_mob_proposal.
    INTERFACES z2ui5_if_mob_step.

    "! the id of the process
    CONSTANTS c_id TYPE string VALUE `GOODS_RECEIPT`.

    "! the object the delivery step collects - the inbound delivery
    CONSTANTS c_object_delivery TYPE string VALUE `DELIVERY`.

    "! the name of the value that sets up the packaging material of a new
    "! handling unit (z2ui5_if_mob_settings->get_parameter)
    CONSTANTS c_parameter_packaging TYPE string VALUE `PACKAGING_MATERIAL`.

    "! the packaging material when none is set up - the pallet of the
    "! sample warehouse
    CONSTANTS c_packaging_material TYPE string VALUE `PK-PALLET`.

    "! the warehouse process type of the putaway when none is set up
    CONSTANTS c_process_type TYPE string VALUE `1010`.

    CONSTANTS:
      BEGIN OF c_step,
        delivery TYPE string VALUE `DELIVERY`,
        product  TYPE string VALUE `PRODUCT`,
        batch    TYPE string VALUE `BATCH`,
        quantity TYPE string VALUE `QUANTITY`,
        dest_hu  TYPE string VALUE `DEST_HU`,
        dest_bin TYPE string VALUE `DEST_BIN`,
      END OF c_step.

    "! @parameter io_backend  | the warehouse - not supplied:
    "!                          zcerp_cl_ewm_mob_gr_backend (business-api)
    "! @parameter io_settings | where process type and packaging material
    "!                          are set up - not supplied:
    "!                          zcerp_cl_ewm_mob_settings (the tables of the setup)
    METHODS constructor
      IMPORTING
        io_backend  TYPE REF TO zcerp_if_ewm_mob_gr_backend OPTIONAL
        io_settings TYPE REF TO z2ui5_if_mob_settings OPTIONAL.

    "! An inbound delivery with its items, read once per roundtrip.
    "! @parameter iv_fresh    | abap_true: read again from the database
    "! @parameter es_delivery | initial: the warehouse has no such delivery
    "! @raising z2ui5_cx_mob_error | it could not be read
    METHODS delivery_get
      IMPORTING
        iv_warehouse TYPE string
        iv_delivery  TYPE string
        iv_fresh     TYPE abap_bool DEFAULT abap_false
      EXPORTING
        es_delivery  TYPE zcerp_if_ewm_mob_gr_backend=>ty_s_delivery
        et_item      TYPE zcerp_if_ewm_mob_gr_backend=>ty_t_item
      RAISING
        z2ui5_cx_mob_error.

    "! The item a product is received for: the first item of the product
    "! with an open quantity - and with the batch, when one is given and the
    "! item is notified with one. Initial: none.
    CLASS-METHODS item_find
      IMPORTING
        it_item       TYPE zcerp_if_ewm_mob_gr_backend=>ty_t_item
        iv_product    TYPE string
        iv_batch      TYPE string OPTIONAL
      RETURNING
        VALUE(result) TYPE zcerp_if_ewm_mob_gr_backend=>ty_s_item.

  PROTECTED SECTION.
  PRIVATE SECTION.

    TYPES:
      " what the context holds for the posting
      BEGIN OF ty_s_work,
        warehouse TYPE string,
        delivery  TYPE string,
        product   TYPE string,
        batch     TYPE string,
        quantity  TYPE zcerp_if_ewm_mob_gr_backend=>ty_quantity,
        unit      TYPE string,
        hu        TYPE string,
        bin       TYPE string,
      END OF ty_s_work.

    TYPES:
      BEGIN OF ty_s_buffer,
        warehouse  TYPE string,
        delivery   TYPE string,
        s_delivery TYPE zcerp_if_ewm_mob_gr_backend=>ty_s_delivery,
        t_item     TYPE zcerp_if_ewm_mob_gr_backend=>ty_t_item,
      END OF ty_s_buffer.
    TYPES ty_t_buffer TYPE STANDARD TABLE OF ty_s_buffer WITH EMPTY KEY.

    DATA mo_backend  TYPE REF TO zcerp_if_ewm_mob_gr_backend.
    DATA mo_settings TYPE REF TO z2ui5_if_mob_settings.
    DATA mt_step     TYPE z2ui5_if_mob_process=>ty_t_step.
    DATA mt_buffer   TYPE ty_t_buffer.

    " the item of the product of the context - initial when there is none
    METHODS item_of_context
      IMPORTING
        is_context    TYPE z2ui5_if_mob_types=>ty_s_context
      RETURNING
        VALUE(result) TYPE zcerp_if_ewm_mob_gr_backend=>ty_s_item
      RAISING
        z2ui5_cx_mob_error.

    " the collected values; raises when one is missing or not a quantity
    METHODS work_get
      IMPORTING
        is_context    TYPE z2ui5_if_mob_types=>ty_s_context
      RETURNING
        VALUE(result) TYPE ty_s_work
      RAISING
        z2ui5_cx_mob_error.

    METHODS value_get
      IMPORTING
        is_context    TYPE z2ui5_if_mob_types=>ty_s_context
        iv_object     TYPE string
      RETURNING
        VALUE(result) TYPE z2ui5_if_mob_types=>ty_s_value.

    METHODS parameter_get
      IMPORTING
        iv_warehouse  TYPE string
        iv_name       TYPE string
        iv_default    TYPE string
      RETURNING
        VALUE(result) TYPE string.

    CLASS-METHODS quantity_text
      IMPORTING
        iv_quantity   TYPE zcerp_if_ewm_mob_gr_backend=>ty_quantity
      RETURNING
        VALUE(result) TYPE string.

ENDCLASS.


CLASS zcerp_cl_ewm_mob_gr IMPLEMENTATION.

  METHOD constructor.

    mo_backend = io_backend.
    IF mo_backend IS NOT BOUND.
      mo_backend = NEW zcerp_cl_ewm_mob_gr_backend( ).
    ENDIF.
    mo_settings = io_settings.
    IF mo_settings IS NOT BOUND.
      mo_settings = NEW zcerp_cl_ewm_mob_settings( ).
    ENDIF.

    INSERT NEW zcerp_cl_ewm_mob_gr_step_dlv( iv_id      = c_step-delivery
                                             io_process = me ) INTO TABLE mt_step.
    INSERT me INTO TABLE mt_step.
    " only for an item notified with a batch: nothing proposed, not needed
    INSERT NEW z2ui5_cl_mob_step_verify( iv_id          = c_step-batch
                                            iv_object      = z2ui5_if_mob_types=>c_object-batch
                                            it_kind        = VALUE #( ( z2ui5_if_mob_types=>c_kind-batch ) )
                                            iv_instruction = `Scan the batch &1`
                                            io_proposal    = me
                                            iv_optional    = abap_true ) INTO TABLE mt_step.
    INSERT NEW z2ui5_cl_mob_step_verify( iv_id          = c_step-quantity
                                            iv_object      = z2ui5_if_mob_types=>c_object-quantity
                                            it_kind        = VALUE #( ( z2ui5_if_mob_types=>c_kind-quantity ) )
                                            iv_instruction = `Enter the quantity (&1 open)`
                                            io_proposal    = me ) INTO TABLE mt_step.
    " a new label is no handling unit yet: the warehouse does not know it
    INSERT NEW z2ui5_cl_mob_step_verify( iv_id          = c_step-dest_hu
                                            iv_object      = z2ui5_if_mob_types=>c_object-dest_hu
                                            it_kind        = VALUE #( ( z2ui5_if_mob_types=>c_kind-hu )
                                                                      ( z2ui5_if_mob_types=>c_kind-unknown ) )
                                            iv_instruction = `Scan the label of the handling unit (pallet)`
                                            io_proposal    = me ) INTO TABLE mt_step.
    INSERT NEW z2ui5_cl_mob_step_verify( iv_id          = c_step-dest_bin
                                            iv_object      = z2ui5_if_mob_types=>c_object-dest_bin
                                            it_kind        = VALUE #( ( z2ui5_if_mob_types=>c_kind-bin ) )
                                            iv_instruction = `Scan the bin to put the handling unit on`
                                            io_proposal    = me ) INTO TABLE mt_step.

  ENDMETHOD.

  METHOD z2ui5_if_mob_process~describe.

    DATA(lt_object) = VALUE z2ui5_if_mob_types=>ty_t_profile_object(
        ( object     = c_object_delivery
          verify     = abap_true
          changeable = abap_true )
        ( object     = z2ui5_if_mob_types=>c_object-product
          verify     = abap_true
          changeable = abap_true )
        ( object     = z2ui5_if_mob_types=>c_object-batch
          verify     = abap_true
          changeable = abap_false )
        ( object     = z2ui5_if_mob_types=>c_object-quantity
          verify     = abap_true
          changeable = abap_true )
        ( object     = z2ui5_if_mob_types=>c_object-dest_hu
          verify     = abap_true
          changeable = abap_true )
        ( object     = z2ui5_if_mob_types=>c_object-dest_bin
          verify     = abap_true
          changeable = abap_true ) ).

    " the quantity may be less than open: a partial receipt
    result = VALUE #( id                = c_id
                      area              = zcerp_cl_99_mob_hosts=>cs_module-ewm
                      title             = `Goods receipt`
                      kind              = z2ui5_if_mob_types=>c_process_kind-posting
                      needs_resource    = abap_false
                      sort              = 15
                      s_default_profile = VALUE #( t_object = lt_object ) ).

  ENDMETHOD.

  METHOD z2ui5_if_mob_process~get_steps.

    result = mt_step.

  ENDMETHOD.

  METHOD z2ui5_if_mob_process~fetch_work.

    " ad-hoc work: the truck brings it
    CLEAR: cs_context-warehouse_order, cs_context-warehouse_task.

  ENDMETHOD.

  METHOD z2ui5_if_mob_proposal~get_proposal.

    result-object = iv_object.
    CASE iv_object.
      WHEN z2ui5_if_mob_types=>c_object-batch.
        result-value = item_of_context( is_context )-batch.
      WHEN z2ui5_if_mob_types=>c_object-quantity.
        DATA(ls_item) = item_of_context( is_context ).
        IF ls_item IS NOT INITIAL.
          result-value = quantity_text( ls_item-quantity - ls_item-received ).
          result-unit  = ls_item-unit.
        ENDIF.
    ENDCASE.

  ENDMETHOD.

  METHOD z2ui5_if_mob_step~describe.

    result = VALUE #( id          = c_step-product
                      object      = z2ui5_if_mob_types=>c_object-product
                      instruction = `Scan the product`
                      t_kind      = VALUE #( ( z2ui5_if_mob_types=>c_kind-product ) ) ).

  ENDMETHOD.

  METHOD z2ui5_if_mob_step~is_needed.

    result = abap_true.

  ENDMETHOD.

  METHOD z2ui5_if_mob_step~on_token.

    " DONE with the product number as the delivery has it when an item of
    " the product has an open quantity; ERROR when the delivery is not
    " scanned yet, has no such item, or it is received completely

    DATA lt_item TYPE zcerp_if_ewm_mob_gr_backend=>ty_t_item.

    DATA(lv_product) = to_upper( zabaputil_cl_util_util_context=>conv_alpha_out( condense( is_token-value ) ) ).
    IF lv_product IS INITIAL.
      result-status  = z2ui5_if_mob_types=>c_step_status-error.
      result-message = `Nothing was scanned`.
      RETURN.
    ENDIF.

    DATA(lv_delivery) = value_get( is_context = is_context
                                   iv_object  = c_object_delivery )-value.
    IF lv_delivery IS INITIAL.
      result-status  = z2ui5_if_mob_types=>c_step_status-error.
      result-message = `Scan the inbound delivery first`.
      RETURN.
    ENDIF.

    delivery_get( EXPORTING iv_warehouse = is_context-warehouse
                            iv_delivery  = lv_delivery
                  IMPORTING et_item      = lt_item ).
    IF NOT line_exists( lt_item[ product = lv_product ] ).
      result-status  = z2ui5_if_mob_types=>c_step_status-error.
      result-message = |Product { lv_product } is not in inbound delivery { lv_delivery }|.
      RETURN.
    ENDIF.
    DATA(ls_item) = item_find( it_item    = lt_item
                               iv_product = lv_product ).
    IF ls_item IS INITIAL.
      result-status  = z2ui5_if_mob_types=>c_step_status-error.
      result-message = |Product { lv_product } of inbound delivery { lv_delivery } is received completely|.
      RETURN.
    ENDIF.

    result-status = z2ui5_if_mob_types=>c_step_status-done.
    result-value  = ls_item-product.

  ENDMETHOD.

  METHOD z2ui5_if_mob_process~post.

    DATA ls_delivery TYPE zcerp_if_ewm_mob_gr_backend=>ty_s_delivery.
    DATA lt_item     TYPE zcerp_if_ewm_mob_gr_backend=>ty_t_item.
    DATA lv_exists   TYPE abap_bool.
    DATA lv_hu_bin   TYPE string.
    DATA lv_task     TYPE string.
    DATA lv_is_error TYPE abap_bool.
    DATA lt_message  TYPE string_table.

    DATA(ls_work) = work_get( is_context ).
    DATA(lv_quantity) = quantity_text( ls_work-quantity ).

    " read again: what an earlier attempt received is no longer open
    delivery_get( EXPORTING iv_warehouse = ls_work-warehouse
                            iv_delivery  = ls_work-delivery
                            iv_fresh     = abap_true
                  IMPORTING es_delivery  = ls_delivery
                            et_item      = lt_item ).
    IF ls_delivery IS INITIAL.
      result-is_error = abap_true.
      INSERT |Inbound delivery { ls_work-delivery } does not exist in warehouse { ls_work-warehouse } - nothing posted|
             INTO TABLE result-t_message.
      RETURN.
    ENDIF.
    DATA(ls_item) = item_find( it_item    = lt_item
                               iv_product = ls_work-product
                               iv_batch   = ls_work-batch ).
    IF ls_item IS INITIAL.
      result-is_error = abap_true.
      INSERT |Product { ls_work-product } of inbound delivery { ls_work-delivery } has nothing open any more - | &&
             |the goods receipt may be posted already. Nothing posted| INTO TABLE result-t_message.
      RETURN.
    ENDIF.
    DATA(lv_unit) = COND string( WHEN ls_work-unit IS INITIAL THEN ls_item-unit ELSE ls_work-unit ).
    IF to_upper( lv_unit ) <> to_upper( ls_item-unit ).
      result-is_error = abap_true.
      INSERT |Unit { lv_unit } is not the unit { ls_item-unit } of the item - units are not converted. Nothing posted|
             INTO TABLE result-t_message.
      RETURN.
    ENDIF.
    IF ls_work-quantity > ls_item-quantity - ls_item-received.
      result-is_error = abap_true.
      INSERT |Only { quantity_text( ls_item-quantity - ls_item-received ) } { ls_item-unit } of product { ls_work-product } | &&
             |are open, { lv_quantity } were to be received - the goods receipt may be posted already. Nothing posted|
             INTO TABLE result-t_message.
      RETURN.
    ENDIF.

    " 1. the handling unit: a new label becomes one on the staging bay
    mo_backend->read_hu( EXPORTING iv_warehouse = ls_work-warehouse
                                   iv_hu        = ls_work-hu
                         IMPORTING ev_exists    = lv_exists
                                   ev_bin       = lv_hu_bin
                                   ev_is_error  = lv_is_error
                                   et_message   = lt_message ).
    IF lv_is_error = abap_true.
      result-is_error  = abap_true.
      result-t_message = lt_message.
      RETURN.
    ENDIF.
    IF lv_exists = abap_false.
      IF ls_delivery-stage_bin IS INITIAL.
        result-is_error = abap_true.
        INSERT |Inbound delivery { ls_work-delivery } has no staging bay to create handling unit { ls_work-hu } on - nothing posted|
               INTO TABLE result-t_message.
        RETURN.
      ENDIF.
      mo_backend->create_hu( EXPORTING iv_warehouse          = ls_work-warehouse
                                       iv_hu                 = ls_work-hu
                                       iv_packaging_material = parameter_get( iv_warehouse = ls_work-warehouse
                                                                              iv_name      = c_parameter_packaging
                                                                              iv_default   = c_packaging_material )
                                       iv_bin                = ls_delivery-stage_bin
                             IMPORTING ev_is_error           = lv_is_error
                                       et_message            = lt_message ).
      IF lv_is_error = abap_true.
        result-is_error  = abap_true.
        result-t_message = lt_message.
        RETURN.
      ENDIF.
      lv_hu_bin = ls_delivery-stage_bin.
    ENDIF.

    " 2. the goods receipt into it
    mo_backend->receive( EXPORTING iv_warehouse = ls_work-warehouse
                                   iv_delivery  = ls_delivery-delivery
                                   is_receipt   = VALUE #( item     = ls_item-item
                                                           quantity = ls_work-quantity
                                                           unit     = ls_item-unit
                                                           batch    = COND #( WHEN ls_work-batch IS INITIAL
                                                                              THEN ls_item-batch
                                                                              ELSE ls_work-batch )
                                                           hu       = ls_work-hu )
                         IMPORTING ev_is_error  = lv_is_error
                                   et_message   = lt_message ).
    IF lv_is_error = abap_true.
      result-is_error  = abap_true.
      result-t_message = lt_message.
      RETURN.
    ENDIF.

    DATA(lv_group) = |Inbound delivery { ls_delivery-delivery }|.
    INSERT |{ lv_quantity } { ls_item-unit } of product { ls_work-product } received into handling unit { ls_work-hu } | &&
           |(inbound delivery { ls_delivery-delivery }, item { ls_item-item })| INTO TABLE result-t_message.
    result-t_display = VALUE #( ( group = lv_group
                                  label = `Item`
                                  value = |{ ls_item-item } - { ls_work-product }| )
                                ( group = lv_group
                                  label = `Received`
                                  value = lv_quantity
                                  unit  = ls_item-unit )
                                ( group = lv_group
                                  label = `Still open`
                                  value = quantity_text( ls_item-quantity - ls_item-received - ls_work-quantity )
                                  unit  = ls_item-unit )
                                ( group = lv_group
                                  label = `Handling unit`
                                  value = ls_work-hu ) ).

    " 3. the putaway - the goods receipt stays posted when it fails
    mo_backend->put_away( EXPORTING iv_warehouse    = ls_work-warehouse
                                    iv_hu           = ls_work-hu
                                    iv_process_type = parameter_get( iv_warehouse = ls_work-warehouse
                                                                     iv_name      = z2ui5_if_mob_settings=>c_parameter-process_type
                                                                     iv_default   = c_process_type )
                                    iv_bin          = ls_work-bin
                          IMPORTING ev_task         = lv_task
                                    ev_is_error     = lv_is_error
                                    et_message      = lt_message ).
    IF lv_is_error = abap_true.
      INSERT LINES OF lt_message INTO TABLE result-t_message.
      INSERT |Not put away: handling unit { ls_work-hu } waits on { lv_hu_bin } for its putaway| INTO TABLE result-t_message.
      INSERT VALUE #( group = lv_group
                      label = `Waits on`
                      value = lv_hu_bin ) INTO TABLE result-t_display.
      RETURN.
    ENDIF.

    INSERT |Handling unit { ls_work-hu } put away to bin { ls_work-bin } (warehouse task { lv_task })| INTO TABLE result-t_message.
    INSERT VALUE #( group = lv_group
                    label = `Put away to`
                    value = ls_work-bin ) INTO TABLE result-t_display.
    INSERT VALUE #( group = lv_group
                    label = `Warehouse task`
                    value = lv_task ) INTO TABLE result-t_display.

  ENDMETHOD.

  METHOD delivery_get.

    DATA lv_is_error TYPE abap_bool.
    DATA lt_message  TYPE string_table.

    CLEAR: es_delivery, et_item.
    DATA(lv_delivery) = to_upper( zabaputil_cl_util_util_context=>conv_alpha_out( condense( iv_delivery ) ) ).

    IF iv_fresh = abap_false.
      READ TABLE mt_buffer INTO DATA(ls_buffer)
           WITH KEY warehouse = iv_warehouse
                    delivery  = lv_delivery.
      IF sy-subrc = 0.
        es_delivery = ls_buffer-s_delivery.
        et_item     = ls_buffer-t_item.
        RETURN.
      ENDIF.
    ENDIF.

    mo_backend->read_delivery( EXPORTING iv_warehouse = iv_warehouse
                                         iv_delivery  = lv_delivery
                               IMPORTING es_delivery  = es_delivery
                                         et_item      = et_item
                                         ev_is_error  = lv_is_error
                                         et_message   = lt_message ).
    IF lv_is_error = abap_true.
      RAISE EXCEPTION TYPE z2ui5_cx_mob_error
        EXPORTING
          text = COND #( WHEN lt_message IS NOT INITIAL
                         THEN lt_message[ 1 ]
                         ELSE |Inbound delivery { lv_delivery } could not be read| ).
    ENDIF.

    DELETE mt_buffer WHERE warehouse = iv_warehouse AND delivery = lv_delivery.
    INSERT VALUE #( warehouse  = iv_warehouse
                    delivery   = lv_delivery
                    s_delivery = es_delivery
                    t_item     = et_item ) INTO TABLE mt_buffer.

  ENDMETHOD.

  METHOD item_find.

    DATA(lv_product) = to_upper( condense( iv_product ) ).
    DATA(lv_batch)   = to_upper( condense( iv_batch ) ).
    LOOP AT it_item INTO DATA(ls_item) WHERE product = lv_product.
      IF ls_item-received >= ls_item-quantity.
        CONTINUE.
      ENDIF.
      IF lv_batch IS NOT INITIAL AND ls_item-batch IS NOT INITIAL AND to_upper( ls_item-batch ) <> lv_batch.
        CONTINUE.
      ENDIF.
      result = ls_item.
      RETURN.
    ENDLOOP.

  ENDMETHOD.

  METHOD item_of_context.

    DATA lt_item TYPE zcerp_if_ewm_mob_gr_backend=>ty_t_item.

    DATA(lv_delivery) = value_get( is_context = is_context
                                   iv_object  = c_object_delivery )-value.
    DATA(lv_product) = value_get( is_context = is_context
                                  iv_object  = z2ui5_if_mob_types=>c_object-product )-value.
    IF lv_delivery IS INITIAL OR lv_product IS INITIAL.
      RETURN.
    ENDIF.
    delivery_get( EXPORTING iv_warehouse = is_context-warehouse
                            iv_delivery  = lv_delivery
                  IMPORTING et_item      = lt_item ).
    result = item_find( it_item    = lt_item
                        iv_product = lv_product ).

  ENDMETHOD.

  METHOD work_get.

    DATA(ls_quantity) = value_get( is_context = is_context
                                   iv_object  = z2ui5_if_mob_types=>c_object-quantity ).
    result = VALUE #( warehouse = is_context-warehouse
                      delivery  = condense( value_get( is_context = is_context
                                                       iv_object  = c_object_delivery )-value )
                      product   = to_upper( condense( value_get( is_context = is_context
                                                                 iv_object  = z2ui5_if_mob_types=>c_object-product )-value ) )
                      batch     = to_upper( condense( value_get( is_context = is_context
                                                                 iv_object  = z2ui5_if_mob_types=>c_object-batch )-value ) )
                      unit      = to_upper( condense( ls_quantity-unit ) )
                      hu        = condense( value_get( is_context = is_context
                                                       iv_object  = z2ui5_if_mob_types=>c_object-dest_hu )-value )
                      bin       = to_upper( condense( value_get( is_context = is_context
                                                                 iv_object  = z2ui5_if_mob_types=>c_object-dest_bin )-value ) ) ).

    IF result-delivery IS INITIAL OR result-product IS INITIAL OR ls_quantity-value IS INITIAL
        OR result-hu IS INITIAL OR result-bin IS INITIAL.
      RAISE EXCEPTION TYPE z2ui5_cx_mob_error
        EXPORTING
          text = `Not everything is scanned - nothing posted`.
    ENDIF.

    TRY.
        result-quantity = condense( ls_quantity-value ).
      CATCH cx_sy_conversion_error INTO DATA(lx_conversion).
        RAISE EXCEPTION TYPE z2ui5_cx_mob_error
          EXPORTING
            text     = |{ ls_quantity-value } is not a quantity - nothing posted|
            previous = lx_conversion.
    ENDTRY.
    IF result-quantity <= 0.
      RAISE EXCEPTION TYPE z2ui5_cx_mob_error
        EXPORTING
          text = |The quantity must be greater than zero - nothing posted|.
    ENDIF.

  ENDMETHOD.

  METHOD value_get.

    READ TABLE is_context-t_value INTO result WITH KEY object = iv_object.
    IF sy-subrc <> 0.
      CLEAR result.
    ENDIF.

  ENDMETHOD.

  METHOD parameter_get.

    result = condense( mo_settings->get_parameter( iv_warehouse = iv_warehouse
                                                   iv_process   = c_id
                                                   iv_name      = iv_name ) ).
    IF result IS INITIAL.
      result = iv_default.
    ENDIF.

  ENDMETHOD.

  METHOD quantity_text.

    result = zabaputil_cl_util_util_context=>conv_number_to_string_short( val         = iv_quantity
                                                                          sep_decimal = '.' ).

  ENDMETHOD.

ENDCLASS.
