"! Process "Confirm warehouse task": system-guided work for a resource
"! (putaway, picking by queue). The resource gets its warehouse order from
"! EWM, the worker confirms its open warehouse tasks one after the other:
"! source bin, source HU, product, batch, quantity, destination HU,
"! destination bin - every step a z2ui5_cl_mob_step_verify that verifies against
"! the open task.
"!
"! Every backend call goes through zcerp_cl_ewm_mob_wt_backend, handed in to the
"! constructor - a unit test hands in a double.
"!
"! <strong>Cache.</strong> The flow asks every step on every scan, and every
"! step asks get_proposal( ). The task row is therefore read once per work
"! context key (warehouse and warehouse task) and kept in this instance. The
"! app creates the process anew on every roundtrip, so the cache lives one
"! roundtrip only and the backend is read at most once per roundtrip; post( )
"! never trusts it and reads the task again.
"!
"! <strong>Changes.</strong> post( ) confirms as planned when every collected
"! value is the planned one, and else with what was done differently:
"! destination bin, destination HU, source HU, batch and quantity
"! (zcerp_cl_ewm_mob_wt_backend=>confirm_with_changes), after EWM was asked by a
"! simulation whether it accepts them. Another source bin and another
"! product are refused before posting: neither can be confirmed on the task
"! (business-api's confirmation does not take them), they need a new task.
"!
"! Nothing of it has run on an ERP system.
CLASS zcerp_cl_ewm_mob_wt_confirm DEFINITION
  PUBLIC
  FINAL
  CREATE PUBLIC.

  PUBLIC SECTION.

    INTERFACES z2ui5_if_mob_process.
    INTERFACES z2ui5_if_mob_proposal.

    CONSTANTS c_id TYPE string VALUE `WT_CONFIRM`.

    CONSTANTS:
      "! the ids of the steps, in their order
      BEGIN OF c_step,
        source_bin TYPE string VALUE `SOURCE_BIN`,
        source_hu  TYPE string VALUE `SOURCE_HU`,
        product    TYPE string VALUE `PRODUCT`,
        batch      TYPE string VALUE `BATCH`,
        quantity   TYPE string VALUE `QUANTITY`,
        dest_hu    TYPE string VALUE `DEST_HU`,
        dest_bin   TYPE string VALUE `DEST_BIN`,
      END OF c_step.

    "! Creates the steps once; get_steps( ) returns the same instances.
    "! @parameter io_backend | the business-api calls - not supplied: the
    "!                         real ones (zcerp_cl_ewm_mob_wt_backend)
    METHODS constructor
      IMPORTING
        io_backend TYPE REF TO zcerp_cl_ewm_mob_wt_backend OPTIONAL.

  PROTECTED SECTION.
  PRIVATE SECTION.

    " a quantity: up to 15 digits before and 6 after the decimal point
    TYPES ty_quantity TYPE p LENGTH 16 DECIMALS 6.

    DATA mo_backend  TYPE REF TO zcerp_cl_ewm_mob_wt_backend.
    DATA mt_step     TYPE z2ui5_if_mob_process=>ty_t_step.
    " the cache of one roundtrip: the task of the key mv_task_key
    DATA mv_task_key TYPE string.
    DATA ms_task     TYPE zcerp_cl_ewm_mob_wt_backend=>ty_s_task.

    " the task of the context, from the cache or read once
    METHODS task_get
      IMPORTING
        is_context    TYPE z2ui5_if_mob_types=>ty_s_context
      RETURNING
        VALUE(result) TYPE zcerp_cl_ewm_mob_wt_backend=>ty_s_task
      RAISING
        z2ui5_cx_mob_error.

    " the first open task of the order - initial: none
    METHODS task_of_order
      IMPORTING
        iv_warehouse  TYPE string
        iv_order      TYPE string
      RETURNING
        VALUE(result) TYPE string
      RAISING
        z2ui5_cx_mob_error.

    " the collected value of an object - initial: none collected
    METHODS collected
      IMPORTING
        is_context    TYPE z2ui5_if_mob_types=>ty_s_context
        iv_object     TYPE string
      RETURNING
        VALUE(result) TYPE z2ui5_if_mob_types=>ty_s_value.

    " a value was collected for the object and it is not the planned one
    METHODS is_changed
      IMPORTING
        is_context    TYPE z2ui5_if_mob_types=>ty_s_context
        iv_object     TYPE string
        iv_planned    TYPE string
      RETURNING
        VALUE(result) TYPE abap_bool.

    " the collected value, condensed, where it is not the planned one -
    " initial: as planned or none collected
    METHODS changed
      IMPORTING
        is_context    TYPE z2ui5_if_mob_types=>ty_s_context
        iv_object     TYPE string
        iv_planned    TYPE string
      RETURNING
        VALUE(result) TYPE string.

    METHODS to_quantity
      IMPORTING
        iv_value      TYPE string
      RETURNING
        VALUE(result) TYPE ty_quantity
      RAISING
        z2ui5_cx_mob_error.

    " the lines that report a task
    METHODS display
      IMPORTING
        is_task       TYPE zcerp_cl_ewm_mob_wt_backend=>ty_s_task
        iv_group      TYPE string
        iv_quantity   TYPE string
        iv_dest_hu    TYPE string
      RETURNING
        VALUE(result) TYPE z2ui5_if_mob_types=>ty_t_display.

ENDCLASS.


CLASS zcerp_cl_ewm_mob_wt_confirm IMPLEMENTATION.

  METHOD constructor.

    mo_backend = COND #( WHEN io_backend IS BOUND THEN io_backend ELSE NEW #( ) ).

    mt_step = VALUE #(
        ( NEW z2ui5_cl_mob_step_verify( iv_id          = c_step-source_bin
                                           iv_object      = z2ui5_if_mob_types=>c_object-source_bin
                                           it_kind        = VALUE #( ( z2ui5_if_mob_types=>c_kind-bin ) )
                                           iv_instruction = `Go to bin &1`
                                           io_proposal    = me ) )
        ( NEW z2ui5_cl_mob_step_verify( iv_id          = c_step-source_hu
                                                    iv_object      = z2ui5_if_mob_types=>c_object-source_hu
                                                    it_kind        = VALUE #( ( z2ui5_if_mob_types=>c_kind-hu ) )
                                                    iv_instruction = `Scan source HU &1`
                                                    io_proposal    = me
                                                    iv_optional    = abap_true ) )
        ( NEW z2ui5_cl_mob_step_verify( iv_id          = c_step-product
                                                             iv_object      = z2ui5_if_mob_types=>c_object-product
                                                             it_kind        = VALUE #( ( z2ui5_if_mob_types=>c_kind-product ) )
                                                             iv_instruction = `Scan product &1`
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
        ( NEW z2ui5_cl_mob_step_verify( iv_id          = c_step-dest_hu
                                                                                        iv_object      = z2ui5_if_mob_types=>c_object-dest_hu
                                                                                        it_kind        = VALUE #( ( z2ui5_if_mob_types=>c_kind-hu ) )
                                                                                        iv_instruction = `Scan destination HU &1`
                                                                                        io_proposal    = me
                                                                                        iv_optional    = abap_true ) )
        ( NEW z2ui5_cl_mob_step_verify( iv_id          = c_step-dest_bin
                                                                                                 iv_object      = z2ui5_if_mob_types=>c_object-dest_bin
                                                                                                 it_kind        = VALUE #( ( z2ui5_if_mob_types=>c_kind-bin ) )
                                                                                                 iv_instruction = `Put to bin &1`
                                                                                                 io_proposal    = me ) ) ).

  ENDMETHOD.

  METHOD z2ui5_if_mob_process~describe.

    " source bin and product are verified but not changeable: post( )
    " refuses another one (see the class documentation). Serial numbers have
    " no step yet.
    result = VALUE #(
        id                = c_id
        area              = zcerp_cl_99_mob_hosts=>cs_module-ewm
        title             = `Confirm warehouse task`
        kind              = z2ui5_if_mob_types=>c_process_kind-posting
        needs_resource    = abap_true
        sort              = 10
        s_default_profile = VALUE #(
            t_object = VALUE #(
                ( object = z2ui5_if_mob_types=>c_object-source_bin verify = abap_true changeable = abap_false )
                ( object = z2ui5_if_mob_types=>c_object-source_hu  verify = abap_true changeable = abap_true )
                ( object = z2ui5_if_mob_types=>c_object-product    verify = abap_true changeable = abap_false )
                ( object = z2ui5_if_mob_types=>c_object-batch      verify = abap_true changeable = abap_true )
                ( object = z2ui5_if_mob_types=>c_object-quantity   verify = abap_true changeable = abap_true )
                ( object = z2ui5_if_mob_types=>c_object-dest_hu    verify = abap_true changeable = abap_true )
                ( object = z2ui5_if_mob_types=>c_object-dest_bin   verify = abap_true changeable = abap_true )
                ( object = z2ui5_if_mob_types=>c_object-serial     verify = abap_false changeable = abap_false ) )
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

    DATA lv_task TYPE string.

    " an order already assigned to the resource is finished first
    DATA(lv_order) = mo_backend->read_assigned_order( iv_warehouse = cs_context-warehouse
                                                      iv_resource  = cs_context-resource ).
    IF lv_order IS NOT INITIAL.
      lv_task = task_of_order( iv_warehouse = cs_context-warehouse
                               iv_order     = lv_order ).
    ENDIF.

    " none, or nothing open in it: EWM selects the next one by the queues
    IF lv_task IS INITIAL.
      lv_order = mo_backend->select_order( iv_warehouse = cs_context-warehouse
                                           iv_resource  = cs_context-resource ).
      IF lv_order IS NOT INITIAL.
        lv_task = task_of_order( iv_warehouse = cs_context-warehouse
                                 iv_order     = lv_order ).
      ENDIF.
    ENDIF.

    IF lv_task IS INITIAL.
      RAISE EXCEPTION TYPE z2ui5_cx_mob_error
        EXPORTING
          text = `No work for this resource`.
    ENDIF.

    cs_context-warehouse_order = lv_order.
    cs_context-warehouse_task  = lv_task.
    " the verification profile of the warehouse process type of the task applies
    cs_context-process_type    = mo_backend->read_task( iv_warehouse = cs_context-warehouse
                                                        iv_task      = lv_task )-process_type.

  ENDMETHOD.

  METHOD task_of_order.

    result = mo_backend->read_first_open_task( iv_warehouse = iv_warehouse
                                               iv_order     = iv_order ).

  ENDMETHOD.

  METHOD z2ui5_if_mob_proposal~get_proposal.

    result-object = iv_object.
    IF is_context-warehouse_task IS INITIAL.
      RETURN.
    ENDIF.

    DATA(ls_task) = task_get( is_context ).
    CASE iv_object.
      WHEN z2ui5_if_mob_types=>c_object-source_bin.
        result-value = ls_task-source_bin.
      WHEN z2ui5_if_mob_types=>c_object-source_hu.
        result-value = ls_task-source_hu.
      WHEN z2ui5_if_mob_types=>c_object-product.
        result-value = ls_task-product.
      WHEN z2ui5_if_mob_types=>c_object-batch.
        result-value = ls_task-batch.
      WHEN z2ui5_if_mob_types=>c_object-quantity.
        result-value = ls_task-quantity.
        result-unit  = ls_task-unit.
      WHEN z2ui5_if_mob_types=>c_object-dest_hu.
        result-value = ls_task-dest_hu.
      WHEN z2ui5_if_mob_types=>c_object-dest_bin.
        result-value = ls_task-dest_bin.
    ENDCASE.

  ENDMETHOD.

  METHOD task_get.

    DATA(lv_key) = |{ is_context-warehouse }/{ is_context-warehouse_task }|.
    IF lv_key = mv_task_key.
      result = ms_task.
      RETURN.
    ENDIF.

    result = mo_backend->read_task( iv_warehouse = is_context-warehouse
                                    iv_task      = is_context-warehouse_task ).
    IF result-found = abap_false.
      RAISE EXCEPTION TYPE z2ui5_cx_mob_error
        EXPORTING
          text = |Warehouse task { is_context-warehouse_task } not found|.
    ENDIF.
    mv_task_key = lv_key.
    ms_task     = result.

  ENDMETHOD.

  METHOD z2ui5_if_mob_process~post.

    DATA lv_is_error TYPE abap_bool.
    DATA lt_message  TYPE string_table.
    DATA lv_exccode  TYPE string.

    " the posting changes the task: whatever happens, the cache is stale
    CLEAR: mv_task_key, ms_task.

    " read again, never from the cache: the status of the task is what
    " protects against a second posting of the same work
    DATA(ls_task) = mo_backend->read_task( iv_warehouse = is_context-warehouse
                                           iv_task      = is_context-warehouse_task ).
    IF ls_task-found = abap_false.
      result-is_error = abap_true.
      INSERT |Warehouse task { is_context-warehouse_task } not found - nothing posted| INTO TABLE result-t_message.
      RETURN.
    ENDIF.
    IF ls_task-open = abap_false.
      INSERT |Warehouse task { ls_task-task } is already confirmed - not posted again| INTO TABLE result-t_message.
      result-t_display = display( is_task     = ls_task
                                  iv_group    = `Already confirmed`
                                  iv_quantity = ls_task-quantity
                                  iv_dest_hu  = ls_task-dest_hu ).
      RETURN.
    ENDIF.

    " another source bin cannot be confirmed: the confirmation of business-api
    " (IT_CONF of /SCWM/TO_CONFIRM) does not take it - the stock would have to
    " leave another bin than the task's, which needs another task. The same
    " holds for another product. Refused, not posted as planned.
    LOOP AT VALUE string_table( ( z2ui5_if_mob_types=>c_object-source_bin )
                                ( z2ui5_if_mob_types=>c_object-product ) ) INTO DATA(lv_object).
      DATA(lv_planned) = SWITCH string( lv_object
                                        WHEN z2ui5_if_mob_types=>c_object-source_bin THEN ls_task-source_bin
                                        WHEN z2ui5_if_mob_types=>c_object-product    THEN ls_task-product ).
      IF is_changed( is_context = is_context
                     iv_object  = lv_object
                     iv_planned = lv_planned ) = abap_true.
        result-is_error = abap_true.
        INSERT |{ lv_object } { collected( is_context = is_context
                                           iv_object  = lv_object )-value } instead of { lv_planned }: | &&
               |confirming another value is not possible on this task - nothing posted| INTO TABLE result-t_message.
      ENDIF.
    ENDLOOP.
    IF result-is_error = abap_true.
      RETURN.
    ENDIF.

    " the quantity: as collected, else (not verified) as planned
    DATA(ls_quantity) = collected( is_context = is_context
                                   iv_object  = z2ui5_if_mob_types=>c_object-quantity ).
    DATA(lv_quantity) = COND string( WHEN ls_quantity-value IS NOT INITIAL
                                     THEN condense( ls_quantity-value )
                                     ELSE ls_task-quantity ).
    IF ls_quantity-unit IS NOT INITIAL AND to_upper( zabaputil_cl_util_util_context=>conv_alpha_out( ls_quantity-unit ) ) <> to_upper( zabaputil_cl_util_util_context=>conv_alpha_out( ls_task-unit ) ).
      result-is_error = abap_true.
      INSERT |Unit { ls_quantity-unit } is not the unit { ls_task-unit } of the task - nothing posted| INTO TABLE result-t_message.
      RETURN.
    ENDIF.
    DATA(lv_moved)       = to_quantity( lv_quantity ).
    DATA(lv_planned_qty) = to_quantity( ls_task-quantity ).
    IF lv_moved <= 0 OR lv_moved > lv_planned_qty.
      result-is_error = abap_true.
      INSERT |{ lv_quantity } { ls_task-unit } cannot be confirmed, planned are { ls_task-quantity } - nothing posted|
             INTO TABLE result-t_message.
      RETURN.
    ENDIF.

    " what was done differently: initial where it is as planned
    DATA(ls_change) = VALUE zcerp_cl_ewm_mob_wt_backend=>ty_s_task(
        dest_bin  = changed( is_context = is_context
                                 iv_object  = z2ui5_if_mob_types=>c_object-dest_bin
                                 iv_planned = ls_task-dest_bin )
        dest_hu   = changed( is_context = is_context
                                 iv_object  = z2ui5_if_mob_types=>c_object-dest_hu
                                 iv_planned = ls_task-dest_hu )
        source_hu = changed( is_context = is_context
                                 iv_object  = z2ui5_if_mob_types=>c_object-source_hu
                                 iv_planned = ls_task-source_hu )
        batch     = changed( is_context = is_context
                                 iv_object  = z2ui5_if_mob_types=>c_object-batch
                                 iv_planned = ls_task-batch )
        quantity  = COND #( WHEN lv_moved <> lv_planned_qty THEN lv_quantity ) ).

    " what is reported: the task as it was done
    DATA(ls_done) = ls_task.
    ls_done-quantity = lv_quantity.
    IF ls_change-dest_bin IS NOT INITIAL.
      ls_done-dest_bin = ls_change-dest_bin.
    ENDIF.
    IF ls_change-dest_hu IS NOT INITIAL.
      ls_done-dest_hu = ls_change-dest_hu.
    ENDIF.
    IF ls_change-source_hu IS NOT INITIAL.
      ls_done-source_hu = ls_change-source_hu.
    ENDIF.
    IF ls_change-batch IS NOT INITIAL.
      ls_done-batch = ls_change-batch.
    ENDIF.

    " one posting = one business-api call that commits. No own lock: the
    " confirmation locks the task itself, and a task confirmed in between
    " is refused by it as not open.
    " The low stock check (confirm or count the rest at the source bin,
    " plan section 2) belongs before this call - left out for now.
    IF ls_change IS INITIAL.
      mo_backend->confirm( EXPORTING iv_warehouse = ls_task-warehouse
                                     iv_task      = ls_task-task
                           IMPORTING ev_is_error  = lv_is_error
                                     et_message   = lt_message ).
    ELSE.
      IF lv_moved < lv_planned_qty.
        lv_exccode = mo_backend->read_difference_code( ls_task-warehouse ).
      ENDIF.
      " whether a change is accepted - and whether it needs an exception
      " code - is the warehouse's configuration: EWM is asked first, and a
      " refusal posts nothing
      mo_backend->simulate_with_changes( EXPORTING iv_warehouse = ls_task-warehouse
                                                   iv_task      = ls_task-task
                                                   iv_dest_bin  = ls_change-dest_bin
                                                   iv_dest_hu   = ls_change-dest_hu
                                                   iv_source_hu = ls_change-source_hu
                                                   iv_batch     = ls_change-batch
                                                   iv_quantity  = ls_change-quantity
                                                   iv_unit      = ls_task-unit
                                                   iv_exccode   = lv_exccode
                                         IMPORTING ev_is_error  = lv_is_error
                                                   et_message   = lt_message ).
      IF lv_is_error = abap_true.
        result-is_error = abap_true.
        INSERT |Warehouse task { ls_task-task } not confirmed - EWM does not accept the changes, nothing posted|
               INTO TABLE result-t_message.
        INSERT LINES OF lt_message INTO TABLE result-t_message.
        RETURN.
      ENDIF.
      mo_backend->confirm_with_changes( EXPORTING iv_warehouse = ls_task-warehouse
                                                  iv_task      = ls_task-task
                                                  iv_dest_bin  = ls_change-dest_bin
                                                  iv_dest_hu   = ls_change-dest_hu
                                                  iv_source_hu = ls_change-source_hu
                                                  iv_batch     = ls_change-batch
                                                  iv_quantity  = ls_change-quantity
                                                  iv_unit      = ls_task-unit
                                                  iv_exccode   = lv_exccode
                                        IMPORTING ev_is_error  = lv_is_error
                                                  et_message   = lt_message ).
    ENDIF.

    result-is_error = lv_is_error.
    IF lv_is_error = abap_false.
      INSERT COND #( WHEN lv_moved < lv_planned_qty
                     THEN |Warehouse task { ls_task-task } confirmed with { lv_quantity } of { ls_task-quantity } { ls_task-unit }|
                     ELSE |Warehouse task { ls_task-task } confirmed| ) INTO TABLE result-t_message.
      result-t_display = display( is_task     = ls_done
                                  iv_group    = `Confirmed`
                                  iv_quantity = lv_quantity
                                  iv_dest_hu  = ls_done-dest_hu ).
    ENDIF.
    INSERT LINES OF lt_message INTO TABLE result-t_message.

  ENDMETHOD.

  METHOD collected.

    result = VALUE #( is_context-t_value[ object = iv_object ] OPTIONAL ).

  ENDMETHOD.

  METHOD is_changed.

    DATA(lv_value) = collected( is_context = is_context
                                iv_object  = iv_object )-value.
    result = xsdbool( lv_value IS NOT INITIAL AND to_upper( zabaputil_cl_util_util_context=>conv_alpha_out( lv_value ) ) <> to_upper( zabaputil_cl_util_util_context=>conv_alpha_out( iv_planned ) ) ).

  ENDMETHOD.

  METHOD changed.

    IF is_changed( is_context = is_context
                   iv_object  = iv_object
                   iv_planned = iv_planned ) = abap_true.
      result = condense( collected( is_context = is_context
                                    iv_object  = iv_object )-value ).
    ENDIF.

  ENDMETHOD.

  METHOD to_quantity.

    TRY.
        result = iv_value.
      CATCH cx_sy_conversion_error INTO DATA(lx_error).
        RAISE EXCEPTION TYPE z2ui5_cx_mob_error
          EXPORTING
            text     = |{ iv_value } is not a quantity|
            previous = lx_error.
    ENDTRY.

  ENDMETHOD.

  METHOD display.

    " plain lines without a link: a tap would scan the value into the next
    " piece of work, which the app fetches right after the posting
    result = VALUE #(
        ( group = iv_group label = `Warehouse task`  value = is_task-task )
        ( group = iv_group label = `Warehouse order` value = is_task-order )
        ( group = iv_group label = `Product`         value = is_task-product )
        ( group = iv_group label = `Quantity`        value = iv_quantity unit = is_task-unit )
        ( group = iv_group label = `From bin`        value = is_task-source_bin )
        ( group = iv_group label = `To bin`          value = is_task-dest_bin ) ).
    IF is_task-batch IS NOT INITIAL.
      INSERT VALUE #( group = iv_group label = `Batch` value = is_task-batch ) INTO result INDEX 4.
    ENDIF.
    IF iv_dest_hu IS NOT INITIAL.
      INSERT VALUE #( group = iv_group label = `To HU` value = iv_dest_hu ) INTO TABLE result.
    ENDIF.

  ENDMETHOD.

ENDCLASS.
