"! Process "Confirm transfer order" (WM-01): the worker confirms the
"! items of open transfer orders one after the other. fetch_work( ) takes
"! the oldest open order; its number is the first step - confirmed by a
"! scan, or replaced by scanning another open order (the process itself is
"! that step and checks the order). Then source bin, storage unit, material,
"! batch, quantity and destination bin of the first open item - every one a
"! z2ui5_cl_mob_step_verify against the item. A bin of an interim storage
"! type (9xx: goods receipt, goods issue, differences) is a document
"! number, not a place: its step is left out.
"!
"! post( ) confirms the item (zabaputil_if_bus_wm_to=>confirm_item); less
"! than planned is confirmed with the rest as difference, another bin of
"! the destination storage type is taken as the destination. The next
"! roundtrip fetches the next open item.
"!
"! <strong>Cache.</strong> The order is read once per roundtrip and key and
"! kept in this instance; post( ) never trusts it and reads again - an item
"! confirmed in between is not confirmed twice. Nothing of it has run on an
"! ERP system.
CLASS zcerp_cl_wm_mob_to DEFINITION
  PUBLIC
  FINAL
  CREATE PUBLIC.

  PUBLIC SECTION.

    INTERFACES z2ui5_if_mob_process.
    INTERFACES z2ui5_if_mob_proposal.
    INTERFACES z2ui5_if_mob_step.

    "! the id of the process
    CONSTANTS c_id TYPE string VALUE `WM_TO_CONFIRM`.

    CONSTANTS:
      "! the ids of the steps, in their order
      BEGIN OF c_step,
        document   TYPE string VALUE `DOCUMENT`,
        source_bin TYPE string VALUE `SOURCE_BIN`,
        source_hu  TYPE string VALUE `SOURCE_HU`,
        product    TYPE string VALUE `PRODUCT`,
        batch      TYPE string VALUE `BATCH`,
        quantity   TYPE string VALUE `QUANTITY`,
        dest_bin   TYPE string VALUE `DEST_BIN`,
      END OF c_step.

    "! @parameter io_backend | LE-WM - not supplied: zcerp_cl_wm_mob_to_backend
    METHODS constructor
      IMPORTING
        io_backend TYPE REF TO zcerp_if_wm_mob_to_backend OPTIONAL.

  PROTECTED SECTION.
  PRIVATE SECTION.

    DATA mo_backend   TYPE REF TO zcerp_if_wm_mob_to_backend.
    DATA mt_step      TYPE z2ui5_if_mob_process=>ty_t_step.
    " the cache of one roundtrip: the order of the key mv_order_key
    DATA mv_order_key TYPE string.
    DATA ms_order     TYPE zcerp_if_wm_mob_to_backend=>ty_s_order.

    " the order the work is about: the one scanned, else the one fetched
    METHODS order_of
      IMPORTING
        is_context    TYPE z2ui5_if_mob_types=>ty_s_context
      RETURNING
        VALUE(result) TYPE string.

    " the order, from the cache or read once
    METHODS order_get
      IMPORTING
        iv_warehouse  TYPE string
        iv_order      TYPE string
      RETURNING
        VALUE(result) TYPE zcerp_if_wm_mob_to_backend=>ty_s_order.

    " the first open item of an order - initial: none
    CLASS-METHODS first_open
      IMPORTING
        is_order      TYPE zcerp_if_wm_mob_to_backend=>ty_s_order
      RETURNING
        VALUE(result) TYPE zcerp_if_wm_mob_to_backend=>ty_s_item.

    " a storage type of interim storage: its bin is a document number
    CLASS-METHODS is_interim
      IMPORTING
        iv_type       TYPE string
      RETURNING
        VALUE(result) TYPE abap_bool.

    " the collected value of an object - initial: none collected
    CLASS-METHODS collected
      IMPORTING
        is_context    TYPE z2ui5_if_mob_types=>ty_s_context
        iv_object     TYPE string
      RETURNING
        VALUE(result) TYPE z2ui5_if_mob_types=>ty_s_value.

    " the lines that report an item
    CLASS-METHODS display
      IMPORTING
        iv_order      TYPE string
        is_item       TYPE zcerp_if_wm_mob_to_backend=>ty_s_item
        iv_group      TYPE string
        iv_quantity   TYPE string
      RETURNING
        VALUE(result) TYPE z2ui5_if_mob_types=>ty_t_display.

ENDCLASS.


CLASS zcerp_cl_wm_mob_to IMPLEMENTATION.

  METHOD constructor.

    mo_backend = COND #( WHEN io_backend IS BOUND THEN io_backend ELSE NEW zcerp_cl_wm_mob_to_backend( ) ).

    mt_step = VALUE #(
        ( me )
        ( NEW z2ui5_cl_mob_step_verify( iv_id          = c_step-source_bin
                                           iv_object      = z2ui5_if_mob_types=>c_object-source_bin
                                           it_kind        = VALUE #( ( z2ui5_if_mob_types=>c_kind-bin ) )
                                           iv_instruction = `To source bin &1`
                                           io_proposal    = me
                                           iv_optional    = abap_true ) )
        ( NEW z2ui5_cl_mob_step_verify( iv_id          = c_step-source_hu
                                           iv_object      = z2ui5_if_mob_types=>c_object-source_hu
                                           it_kind        = VALUE #( ( z2ui5_if_mob_types=>c_kind-hu ) )
                                           iv_instruction = `Scan storage unit &1`
                                           iv_label       = `Storage unit`
                                           io_proposal    = me
                                           iv_optional    = abap_true ) )
        ( NEW z2ui5_cl_mob_step_verify( iv_id          = c_step-product
                                           iv_object      = z2ui5_if_mob_types=>c_object-product
                                           it_kind        = VALUE #( ( z2ui5_if_mob_types=>c_kind-product ) )
                                           iv_instruction = `Scan material &1`
                                           iv_label       = `Material`
                                           io_proposal    = me ) )
        ( NEW z2ui5_cl_mob_step_verify( iv_id          = c_step-batch
                                           iv_object      = z2ui5_if_mob_types=>c_object-batch
                                           it_kind        = VALUE #( ( z2ui5_if_mob_types=>c_kind-batch ) )
                                           iv_instruction = `Scan batch &1`
                                           io_proposal    = me
                                           iv_optional    = abap_true ) )
        ( NEW z2ui5_cl_mob_step_verify( iv_id          = c_step-quantity
                                           iv_object      = z2ui5_if_mob_types=>c_object-quantity
                                           it_kind        = VALUE #( ( z2ui5_if_mob_types=>c_kind-quantity ) )
                                           iv_instruction = `Take &1`
                                           io_proposal    = me ) )
        ( NEW z2ui5_cl_mob_step_verify( iv_id          = c_step-dest_bin
                                           iv_object      = z2ui5_if_mob_types=>c_object-dest_bin
                                           it_kind        = VALUE #( ( z2ui5_if_mob_types=>c_kind-bin ) )
                                           iv_instruction = `Put on destination bin &1`
                                           io_proposal    = me
                                           iv_optional    = abap_true ) ) ).

  ENDMETHOD.

  METHOD z2ui5_if_mob_process~describe.

    " source bin, storage unit, material and batch are verified but not
    " changeable: the confirmation of LE-WM takes none of them (L_TO_CONFIRM
    " confirms the item as created) - that needs another transfer order
    result = VALUE #(
        id                = c_id
        area              = zcerp_cl_99_mob_hosts=>cs_module-wm
        title             = `Confirm transfer order`
        kind              = z2ui5_if_mob_types=>c_process_kind-posting
        needs_resource    = abap_false
        sort              = 10
        s_default_profile = VALUE #(
            t_object = VALUE #(
                ( object = z2ui5_if_mob_types=>c_object-document   verify = abap_true changeable = abap_true )
                ( object = z2ui5_if_mob_types=>c_object-source_bin verify = abap_true changeable = abap_false )
                ( object = z2ui5_if_mob_types=>c_object-source_hu  verify = abap_true changeable = abap_false )
                ( object = z2ui5_if_mob_types=>c_object-product    verify = abap_true changeable = abap_false )
                ( object = z2ui5_if_mob_types=>c_object-batch      verify = abap_true changeable = abap_false )
                ( object = z2ui5_if_mob_types=>c_object-quantity   verify = abap_true changeable = abap_true )
                ( object = z2ui5_if_mob_types=>c_object-dest_bin   verify = abap_true changeable = abap_true ) )
            " the quantity is counted at the bin, never scanned ahead
            t_step   = VALUE #(
                ( step = c_step-product  ahead = abap_true )
                ( step = c_step-batch    ahead = abap_true )
                ( step = c_step-quantity ahead = abap_false ) ) ) ).

  ENDMETHOD.

  METHOD z2ui5_if_mob_process~get_steps.

    result = mt_step.

  ENDMETHOD.

  METHOD z2ui5_if_mob_process~fetch_work.

    DATA lt_order    TYPE string_table.
    DATA lv_is_error TYPE abap_bool.
    DATA lt_message  TYPE string_table.

    CLEAR: cs_context-warehouse_order, cs_context-warehouse_task.

    mo_backend->read_open_orders( EXPORTING iv_warehouse = cs_context-warehouse
                                  IMPORTING et_order     = lt_order
                                            ev_is_error  = lv_is_error
                                            et_message   = lt_message ).
    IF lv_is_error = abap_true.
      RAISE EXCEPTION TYPE z2ui5_cx_mob_error
        EXPORTING
          text = concat_lines_of( table = lt_message
                                  sep   = ` ` ).
    ENDIF.

    LOOP AT lt_order INTO DATA(lv_order).
      IF first_open( order_get( iv_warehouse = cs_context-warehouse
                                iv_order     = lv_order ) ) IS NOT INITIAL.
        cs_context-warehouse_order = lv_order.
        RETURN.
      ENDIF.
    ENDLOOP.

    RAISE EXCEPTION TYPE z2ui5_cx_mob_error
      EXPORTING
        text = |No open transfer order in warehouse number { cs_context-warehouse }|.

  ENDMETHOD.

  METHOD z2ui5_if_mob_step~describe.

    result = VALUE #( id     = c_step-document
                      object = z2ui5_if_mob_types=>c_object-document
                      t_kind = VALUE #( ( z2ui5_if_mob_types=>c_kind-document ) ) ).
    result-instruction = COND #( WHEN is_context-warehouse_order IS INITIAL
                                 THEN `Scan transfer order`
                                 ELSE |Scan transfer order { is_context-warehouse_order } or another one| ).

  ENDMETHOD.

  METHOD z2ui5_if_mob_step~is_needed.

    result = abap_true.

  ENDMETHOD.

  METHOD z2ui5_if_mob_step~on_token.

    DATA(lv_order) = zabaputil_cl_util_util_context=>conv_alpha_out( condense( is_token-value ) ).
    DATA(ls_order) = order_get( iv_warehouse = is_context-warehouse
                                iv_order     = lv_order ).
    IF ls_order-found = abap_false.
      result = VALUE #( status  = z2ui5_if_mob_types=>c_step_status-error
                        message = |Transfer order { lv_order } does not exist in warehouse number { is_context-warehouse }| ).
      RETURN.
    ENDIF.
    IF first_open( ls_order ) IS INITIAL.
      result = VALUE #( status  = z2ui5_if_mob_types=>c_step_status-error
                        message = |Transfer order { lv_order } is already confirmed| ).
      RETURN.
    ENDIF.

    " another open order than the fetched one is simply worked instead
    result = VALUE #( status = z2ui5_if_mob_types=>c_step_status-done
                      value  = ls_order-order ).

  ENDMETHOD.

  METHOD z2ui5_if_mob_proposal~get_proposal.

    result-object = iv_object.
    DATA(lv_order) = order_of( is_context ).
    IF lv_order IS INITIAL.
      RETURN.
    ENDIF.

    DATA(ls_item) = first_open( order_get( iv_warehouse = is_context-warehouse
                                           iv_order     = lv_order ) ).
    CASE iv_object.
      WHEN z2ui5_if_mob_types=>c_object-document.
        result-value = lv_order.
      WHEN z2ui5_if_mob_types=>c_object-source_bin.
        result-value = COND #( WHEN is_interim( ls_item-source_type ) = abap_false THEN ls_item-source_bin ).
      WHEN z2ui5_if_mob_types=>c_object-source_hu.
        result-value = ls_item-source_su.
      WHEN z2ui5_if_mob_types=>c_object-product.
        result-value = ls_item-material.
      WHEN z2ui5_if_mob_types=>c_object-batch.
        result-value = ls_item-batch.
      WHEN z2ui5_if_mob_types=>c_object-quantity.
        result-value = ls_item-quantity.
        result-unit  = ls_item-unit.
      WHEN z2ui5_if_mob_types=>c_object-dest_bin.
        result-value = COND #( WHEN is_interim( ls_item-dest_type ) = abap_false THEN ls_item-dest_bin ).
    ENDCASE.

  ENDMETHOD.

  METHOD z2ui5_if_mob_process~post.

    DATA lv_is_error TYPE abap_bool.
    DATA lt_message  TYPE string_table.
    DATA lv_dest_bin TYPE string.

    " the posting changes the order: whatever happens, the cache is stale
    CLEAR: mv_order_key, ms_order.

    DATA(lv_order) = order_of( is_context ).
    IF lv_order IS INITIAL.
      RAISE EXCEPTION TYPE z2ui5_cx_mob_error
        EXPORTING
          text = `No transfer order - nothing posted`.
    ENDIF.

    " read again, never from the cache: the confirmation flag of the item is
    " what protects against confirming it twice
    DATA(ls_order) = mo_backend->read_order( iv_warehouse = is_context-warehouse
                                             iv_order     = lv_order ).
    DATA(ls_item) = first_open( ls_order ).
    IF ls_item IS INITIAL.
      INSERT |Transfer order { lv_order } is already confirmed - nothing posted| INTO TABLE result-t_message.
      RETURN.
    ENDIF.

    " the quantity: as collected, else as planned
    DATA(ls_quantity) = collected( is_context = is_context
                                   iv_object  = z2ui5_if_mob_types=>c_object-quantity ).
    DATA(lv_quantity_text) = COND string( WHEN ls_quantity-value IS NOT INITIAL
                                          THEN condense( ls_quantity-value )
                                          ELSE ls_item-quantity ).
    IF ls_quantity-unit IS NOT INITIAL AND to_upper( ls_quantity-unit ) <> to_upper( ls_item-unit ).
      result-is_error = abap_true.
      INSERT |Unit { ls_quantity-unit } is not the unit { ls_item-unit } of the item - nothing posted| INTO TABLE result-t_message.
      RETURN.
    ENDIF.
    DATA(lv_quantity) = zcerp_cl_wm_mob_util=>quantity( lv_quantity_text ).
    DATA(lv_planned)  = zcerp_cl_wm_mob_util=>quantity( ls_item-quantity ).
    IF lv_quantity <= 0 OR lv_quantity > lv_planned.
      result-is_error = abap_true.
      INSERT |{ lv_quantity_text } { ls_item-unit } cannot be confirmed, { ls_item-quantity } are planned - nothing posted|
             INTO TABLE result-t_message.
      RETURN.
    ENDIF.

    " another destination bin: only one of the planned storage type
    DATA(lv_scanned_bin) = condense( collected( is_context = is_context
                                                iv_object  = z2ui5_if_mob_types=>c_object-dest_bin )-value ).
    IF lv_scanned_bin IS NOT INITIAL AND to_upper( lv_scanned_bin ) <> to_upper( ls_item-dest_bin ).
      DATA(ls_bin) = zcerp_cl_wm_mob_util=>bin_find( iv_warehouse = is_context-warehouse
                                                     iv_bin       = lv_scanned_bin ).
      IF ls_bin-type <> ls_item-dest_type.
        result-is_error = abap_true.
        INSERT |{ ls_bin-type }/{ ls_bin-bin } is not in storage type { ls_item-dest_type } of the item - nothing posted|
               INTO TABLE result-t_message.
        RETURN.
      ENDIF.
      lv_dest_bin = ls_bin-bin.
    ENDIF.

    mo_backend->confirm_item( EXPORTING iv_warehouse = is_context-warehouse
                                        iv_order     = lv_order
                                        iv_item      = ls_item-item
                                        iv_quantity  = lv_quantity
                                        iv_dest_bin  = lv_dest_bin
                              IMPORTING ev_is_error  = lv_is_error
                                        et_message   = lt_message ).
    result-is_error = lv_is_error.
    IF lv_is_error = abap_true.
      INSERT |Transfer order { lv_order } item { ls_item-item } not confirmed - nothing posted| INTO TABLE result-t_message.
      INSERT LINES OF lt_message INTO TABLE result-t_message.
      RETURN.
    ENDIF.

    IF lv_dest_bin IS NOT INITIAL.
      ls_item-dest_bin = lv_dest_bin.
    ENDIF.
    INSERT COND #( WHEN lv_quantity < lv_planned
                   THEN |Transfer order { lv_order } item { ls_item-item } confirmed with { lv_quantity_text } of { ls_item-quantity } { ls_item-unit }, difference { zcerp_cl_wm_mob_util=>quantity_text( lv_planned - lv_quantity ) }|
                   ELSE |Transfer order { lv_order } item { ls_item-item } confirmed| ) INTO TABLE result-t_message.
    result-t_display = display( iv_order    = lv_order
                                is_item     = ls_item
                                iv_group    = `Confirmed`
                                iv_quantity = lv_quantity_text ).

  ENDMETHOD.

  METHOD order_of.

    result = condense( collected( is_context = is_context
                                  iv_object  = z2ui5_if_mob_types=>c_object-document )-value ).
    IF result IS INITIAL.
      result = is_context-warehouse_order.
    ENDIF.

  ENDMETHOD.

  METHOD order_get.

    DATA(lv_key) = |{ iv_warehouse }/{ iv_order }|.
    IF lv_key <> mv_order_key.
      ms_order = mo_backend->read_order( iv_warehouse = iv_warehouse
                                         iv_order     = iv_order ).
      mv_order_key = lv_key.
    ENDIF.
    result = ms_order.

  ENDMETHOD.

  METHOD first_open.

    LOOP AT is_order-t_item INTO result WHERE open = abap_true.
      RETURN.
    ENDLOOP.
    CLEAR result.

  ENDMETHOD.

  METHOD is_interim.

    result = xsdbool( strlen( iv_type ) = 3 AND iv_type(1) = `9` ).

  ENDMETHOD.

  METHOD collected.

    result = VALUE #( is_context-t_value[ object = iv_object ] OPTIONAL ).

  ENDMETHOD.

  METHOD display.

    " plain lines without a link: a tap would scan the value into the next
    " piece of work, which the app fetches right after the posting
    result = VALUE #(
        ( group = iv_group label = `Transfer order` value = |{ iv_order } / { is_item-item }| )
        ( group = iv_group label = `Material`         value = is_item-material )
        ( group = iv_group label = `Quantity`            value = iv_quantity unit = is_item-unit )
        ( group = iv_group label = `Source bin`        value = |{ is_item-source_type }/{ is_item-source_bin }| )
        ( group = iv_group label = `Dest. bin`       value = |{ is_item-dest_type }/{ is_item-dest_bin }| ) ).
    IF is_item-batch IS NOT INITIAL.
      INSERT VALUE #( group = iv_group label = `Batch` value = is_item-batch ) INTO result INDEX 3.
    ENDIF.

  ENDMETHOD.

ENDCLASS.
