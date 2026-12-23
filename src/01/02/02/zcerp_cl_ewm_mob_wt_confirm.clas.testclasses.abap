" The process "Confirm warehouse task" under ABAP Unit: a backend double
" stands in for business-api and counts what it is asked.

CLASS ltd_backend DEFINITION FINAL FOR TESTING
  INHERITING FROM zcerp_cl_ewm_mob_wt_backend.

  PUBLIC SECTION.

    " the order assigned to the resource - initial: none
    DATA assigned_order TYPE string.
    " the order EWM selects - initial: none
    DATA selected_order TYPE string.
    " the first open task per order: order and task
    DATA t_order_task TYPE string_table.
    " the task read_task( ) returns
    DATA s_task TYPE ty_s_task.
    DATA difference_code TYPE string VALUE `DIFF`.
    " the posting fails
    DATA post_fails TYPE abap_bool.
    " the simulation refuses the changes
    DATA simulation_fails TYPE abap_bool.

    " what was asked
    DATA reads TYPE i.
    DATA selects TYPE i.
    DATA confirms TYPE i.
    DATA simulations TYPE i.
    DATA change_confirms TYPE i.
    DATA posted_quantity TYPE string.
    DATA posted_exccode TYPE string.
    DATA posted_dest_hu TYPE string.
    DATA posted_dest_bin TYPE string.
    DATA posted_source_hu TYPE string.
    DATA posted_batch TYPE string.

    METHODS read_assigned_order REDEFINITION.
    METHODS select_order REDEFINITION.
    METHODS read_first_open_task REDEFINITION.
    METHODS read_task REDEFINITION.
    METHODS read_difference_code REDEFINITION.
    METHODS confirm REDEFINITION.
    METHODS simulate_with_changes REDEFINITION.
    METHODS confirm_with_changes REDEFINITION.

ENDCLASS.


CLASS ltd_backend IMPLEMENTATION.

  METHOD read_assigned_order.
    result = assigned_order.
  ENDMETHOD.

  METHOD select_order.
    selects = selects + 1.
    result = selected_order.
  ENDMETHOD.

  METHOD read_first_open_task.
    " rows of the form `ORDER:TASK`
    LOOP AT t_order_task INTO DATA(lv_row).
      SPLIT lv_row AT `:` INTO DATA(lv_order) DATA(lv_task).
      IF lv_order = iv_order.
        result = lv_task.
        RETURN.
      ENDIF.
    ENDLOOP.
  ENDMETHOD.

  METHOD read_task.
    reads = reads + 1.
    result = s_task.
  ENDMETHOD.

  METHOD read_difference_code.
    IF difference_code IS INITIAL.
      RAISE EXCEPTION TYPE z2ui5_cx_mob_error
        EXPORTING
          text = `No exception code`.
    ENDIF.
    result = difference_code.
  ENDMETHOD.

  METHOD confirm.
    confirms = confirms + 1.
    ev_is_error = post_fails.
    et_message = COND #( WHEN post_fails = abap_true THEN VALUE #( ( `Task is locked` ) ) ).
  ENDMETHOD.

  METHOD simulate_with_changes.
    simulations = simulations + 1.
    ev_is_error = simulation_fails.
    et_message = COND #( WHEN simulation_fails = abap_true THEN VALUE #( ( `Bin 09-09-09 is blocked` ) ) ).
  ENDMETHOD.

  METHOD confirm_with_changes.
    change_confirms = change_confirms + 1.
    posted_quantity  = iv_quantity.
    posted_exccode   = iv_exccode.
    posted_dest_hu   = iv_dest_hu.
    posted_dest_bin  = iv_dest_bin.
    posted_source_hu = iv_source_hu.
    posted_batch     = iv_batch.
    ev_is_error = post_fails.
    CLEAR et_message.
  ENDMETHOD.

ENDCLASS.


CLASS ltcl_wt_confirm DEFINITION FINAL FOR TESTING
  DURATION SHORT
  RISK LEVEL HARMLESS.

  PRIVATE SECTION.

    DATA mo_backend TYPE REF TO ltd_backend.
    DATA mo_cut     TYPE REF TO zcerp_cl_ewm_mob_wt_confirm.
    DATA ms_context TYPE z2ui5_if_mob_types=>ty_s_context.

    METHODS setup.

    " the step of an id
    METHODS step
      IMPORTING
        iv_id         TYPE string
      RETURNING
        VALUE(result) TYPE REF TO z2ui5_if_mob_step.

    METHODS describe_profile FOR TESTING.
    METHODS steps_in_order FOR TESTING.
    METHODS fetch_no_work FOR TESTING.
    METHODS fetch_assigned_order FOR TESTING.
    METHODS fetch_selects_order FOR TESTING.
    METHODS fetch_assigned_done FOR TESTING.
    METHODS batch_step_skipped FOR TESTING RAISING z2ui5_cx_mob_error.
    METHODS batch_step_needed FOR TESTING RAISING z2ui5_cx_mob_error.
    METHODS proposal_values FOR TESTING RAISING z2ui5_cx_mob_error.
    METHODS proposal_cached FOR TESTING RAISING z2ui5_cx_mob_error.
    METHODS proposal_not_found FOR TESTING.
    METHODS post_full FOR TESTING RAISING z2ui5_cx_mob_error.
    METHODS post_partial FOR TESTING RAISING z2ui5_cx_mob_error.
    METHODS post_partial_no_code FOR TESTING.
    METHODS post_dest_hu_changed FOR TESTING RAISING z2ui5_cx_mob_error.
    METHODS post_dest_bin_changed FOR TESTING RAISING z2ui5_cx_mob_error.
    METHODS post_batch_changed FOR TESTING RAISING z2ui5_cx_mob_error.
    METHODS post_source_hu_changed FOR TESTING RAISING z2ui5_cx_mob_error.
    METHODS post_simulation_error FOR TESTING RAISING z2ui5_cx_mob_error.
    METHODS post_source_bin_changed FOR TESTING RAISING z2ui5_cx_mob_error.
    METHODS post_product_changed FOR TESTING RAISING z2ui5_cx_mob_error.
    METHODS post_already_confirmed FOR TESTING RAISING z2ui5_cx_mob_error.
    METHODS post_rereads_task FOR TESTING RAISING z2ui5_cx_mob_error.
    METHODS post_changes_twice FOR TESTING RAISING z2ui5_cx_mob_error.
    METHODS post_error FOR TESTING RAISING z2ui5_cx_mob_error.
    METHODS post_more_than_planned FOR TESTING RAISING z2ui5_cx_mob_error.

ENDCLASS.


CLASS ltcl_wt_confirm IMPLEMENTATION.

  METHOD setup.

    mo_backend = NEW #( ).
    mo_backend->s_task = VALUE #( warehouse  = `0001`
                                  task       = `100001`
                                  order      = `2000`
                                  found      = abap_true
                                  open       = abap_true
                                  source_bin = `01-01-01`
                                  product    = `4711`
                                  quantity   = `10.000`
                                  unit       = `ST`
                                  dest_bin   = `02-02-02` ).
    mo_cut = NEW #( mo_backend ).
    ms_context = VALUE #( warehouse       = `0001`
                          process         = zcerp_cl_ewm_mob_wt_confirm=>c_id
                          resource        = `RES1`
                          warehouse_order = `2000`
                          warehouse_task  = `100001` ).

  ENDMETHOD.

  METHOD step.

    LOOP AT CAST z2ui5_if_mob_process( mo_cut )->get_steps( ) INTO result.
      TRY.
          IF result->describe( VALUE #( ) )-id = iv_id.
            RETURN.
          ENDIF.
        CATCH z2ui5_cx_mob_error.
          CONTINUE.
      ENDTRY.
    ENDLOOP.
    CLEAR result.

  ENDMETHOD.

  METHOD describe_profile.

    DATA(ls_info) = CAST z2ui5_if_mob_process( mo_cut )->describe( ).

    cl_abap_unit_assert=>assert_equals( exp = `WT_CONFIRM`
                                        act = ls_info-id ).
    cl_abap_unit_assert=>assert_equals( exp = z2ui5_if_mob_types=>c_process_kind-posting
                                        act = ls_info-kind ).
    cl_abap_unit_assert=>assert_true( ls_info-needs_resource ).
    DATA(lt_object) = ls_info-s_default_profile-t_object.
    cl_abap_unit_assert=>assert_true( lt_object[ object = z2ui5_if_mob_types=>c_object-quantity ]-changeable ).
    cl_abap_unit_assert=>assert_true( lt_object[ object = z2ui5_if_mob_types=>c_object-dest_hu ]-changeable ).
    cl_abap_unit_assert=>assert_true( lt_object[ object = z2ui5_if_mob_types=>c_object-dest_bin ]-changeable ).
    cl_abap_unit_assert=>assert_true( lt_object[ object = z2ui5_if_mob_types=>c_object-batch ]-changeable ).
    cl_abap_unit_assert=>assert_true( lt_object[ object = z2ui5_if_mob_types=>c_object-source_hu ]-changeable ).
    cl_abap_unit_assert=>assert_false( lt_object[ object = z2ui5_if_mob_types=>c_object-product ]-changeable ).
    cl_abap_unit_assert=>assert_false( lt_object[ object = z2ui5_if_mob_types=>c_object-source_bin ]-changeable ).
    cl_abap_unit_assert=>assert_false( ls_info-s_default_profile-t_step[ step = `QUANTITY` ]-ahead ).
    cl_abap_unit_assert=>assert_true( ls_info-s_default_profile-t_step[ step = `PRODUCT` ]-ahead ).
    cl_abap_unit_assert=>assert_true( ls_info-s_default_profile-t_step[ step = `BATCH` ]-ahead ).

  ENDMETHOD.

  METHOD steps_in_order.

    DATA lt_id TYPE string_table.

    DATA(lt_step) = CAST z2ui5_if_mob_process( mo_cut )->get_steps( ).
    LOOP AT lt_step INTO DATA(lo_step).
      TRY.
          INSERT lo_step->describe( VALUE #( ) )-id INTO TABLE lt_id.
        CATCH z2ui5_cx_mob_error.
          cl_abap_unit_assert=>fail( `describe without work must not read` ).
      ENDTRY.
    ENDLOOP.

    cl_abap_unit_assert=>assert_equals(
        exp = VALUE string_table( ( `SOURCE_BIN` ) ( `SOURCE_HU` ) ( `PRODUCT` ) ( `BATCH` )
                                  ( `QUANTITY` ) ( `DEST_HU` ) ( `DEST_BIN` ) )
        act = lt_id ).
    " the same instances on every call
    cl_abap_unit_assert=>assert_equals( exp = lt_step
                                        act = CAST z2ui5_if_mob_process( mo_cut )->get_steps( ) ).

  ENDMETHOD.

  METHOD fetch_no_work.

    DATA(ls_context) = VALUE z2ui5_if_mob_types=>ty_s_context( warehouse = `0001`
                                                                  resource  = `RES1` ).
    TRY.
        CAST z2ui5_if_mob_process( mo_cut )->fetch_work( CHANGING cs_context = ls_context ).
        cl_abap_unit_assert=>fail( `no work must raise` ).
      CATCH z2ui5_cx_mob_error INTO DATA(lx_error).
        cl_abap_unit_assert=>assert_equals( exp = `No work for this resource`
                                            act = lx_error->get_text( ) ).
    ENDTRY.
    cl_abap_unit_assert=>assert_initial( ls_context-warehouse_task ).

  ENDMETHOD.

  METHOD fetch_assigned_order.

    DATA(ls_context) = VALUE z2ui5_if_mob_types=>ty_s_context( warehouse = `0001`
                                                                  resource  = `RES1` ).
    mo_backend->assigned_order = `2000`.
    mo_backend->t_order_task   = VALUE #( ( `2000:100001` ) ).
    mo_backend->s_task-process_type = `3010`.

    TRY.
        CAST z2ui5_if_mob_process( mo_cut )->fetch_work( CHANGING cs_context = ls_context ).
      CATCH z2ui5_cx_mob_error.
        cl_abap_unit_assert=>fail( `work is there` ).
    ENDTRY.

    cl_abap_unit_assert=>assert_equals( exp = `2000`
                                        act = ls_context-warehouse_order ).
    cl_abap_unit_assert=>assert_equals( exp = `100001`
                                        act = ls_context-warehouse_task ).
    " the profile of the warehouse process type of the task applies
    cl_abap_unit_assert=>assert_equals( exp = `3010`
                                        act = ls_context-process_type ).
    cl_abap_unit_assert=>assert_equals( exp = 0
                                        act = mo_backend->selects ).

  ENDMETHOD.

  METHOD fetch_selects_order.

    DATA(ls_context) = VALUE z2ui5_if_mob_types=>ty_s_context( warehouse = `0001`
                                                                  resource  = `RES1` ).
    mo_backend->selected_order = `3000`.
    mo_backend->t_order_task   = VALUE #( ( `3000:300001` ) ).

    TRY.
        CAST z2ui5_if_mob_process( mo_cut )->fetch_work( CHANGING cs_context = ls_context ).
      CATCH z2ui5_cx_mob_error.
        cl_abap_unit_assert=>fail( `work is there` ).
    ENDTRY.

    cl_abap_unit_assert=>assert_equals( exp = `3000`
                                        act = ls_context-warehouse_order ).
    cl_abap_unit_assert=>assert_equals( exp = `300001`
                                        act = ls_context-warehouse_task ).
    cl_abap_unit_assert=>assert_equals( exp = 1
                                        act = mo_backend->selects ).

  ENDMETHOD.

  METHOD fetch_assigned_done.

    " the assigned order has nothing open any more: the next one is selected
    DATA(ls_context) = VALUE z2ui5_if_mob_types=>ty_s_context( warehouse = `0001`
                                                                  resource  = `RES1` ).
    mo_backend->assigned_order = `2000`.
    mo_backend->selected_order = `3000`.
    mo_backend->t_order_task   = VALUE #( ( `3000:300001` ) ).

    TRY.
        CAST z2ui5_if_mob_process( mo_cut )->fetch_work( CHANGING cs_context = ls_context ).
      CATCH z2ui5_cx_mob_error.
        cl_abap_unit_assert=>fail( `work is there` ).
    ENDTRY.

    cl_abap_unit_assert=>assert_equals( exp = `300001`
                                        act = ls_context-warehouse_task ).

  ENDMETHOD.

  METHOD batch_step_skipped.

    cl_abap_unit_assert=>assert_false( step( `BATCH` )->is_needed( ms_context ) ).
    cl_abap_unit_assert=>assert_false( step( `SOURCE_HU` )->is_needed( ms_context ) ).
    cl_abap_unit_assert=>assert_false( step( `DEST_HU` )->is_needed( ms_context ) ).
    cl_abap_unit_assert=>assert_true( step( `PRODUCT` )->is_needed( ms_context ) ).

  ENDMETHOD.

  METHOD batch_step_needed.

    mo_backend->s_task-batch     = `B001`.
    mo_backend->s_task-source_hu = `HU1`.

    cl_abap_unit_assert=>assert_true( step( `BATCH` )->is_needed( ms_context ) ).
    cl_abap_unit_assert=>assert_true( step( `SOURCE_HU` )->is_needed( ms_context ) ).

  ENDMETHOD.

  METHOD proposal_values.

    DATA(li_proposal) = CAST z2ui5_if_mob_proposal( mo_cut ).

    cl_abap_unit_assert=>assert_equals(
        exp = `01-01-01`
        act = li_proposal->get_proposal( iv_object  = z2ui5_if_mob_types=>c_object-source_bin
                                         is_context = ms_context )-value ).
    DATA(ls_quantity) = li_proposal->get_proposal( iv_object  = z2ui5_if_mob_types=>c_object-quantity
                                                   is_context = ms_context ).
    cl_abap_unit_assert=>assert_equals( exp = `10.000`
                                        act = ls_quantity-value ).
    cl_abap_unit_assert=>assert_equals( exp = `ST`
                                        act = ls_quantity-unit ).
    cl_abap_unit_assert=>assert_equals(
        exp = `Put to bin 02-02-02`
        act = step( `DEST_BIN` )->describe( ms_context )-instruction ).

  ENDMETHOD.

  METHOD proposal_cached.

    DATA(li_proposal) = CAST z2ui5_if_mob_proposal( mo_cut ).
    DO 5 TIMES.
      li_proposal->get_proposal( iv_object  = z2ui5_if_mob_types=>c_object-product
                                 is_context = ms_context ).
    ENDDO.
    LOOP AT CAST z2ui5_if_mob_process( mo_cut )->get_steps( ) INTO DATA(lo_step).
      lo_step->is_needed( ms_context ).
      lo_step->describe( ms_context ).
    ENDLOOP.

    cl_abap_unit_assert=>assert_equals( exp = 1
                                        act = mo_backend->reads ).

    " another task is another key
    ms_context-warehouse_task = `100002`.
    li_proposal->get_proposal( iv_object  = z2ui5_if_mob_types=>c_object-product
                               is_context = ms_context ).
    cl_abap_unit_assert=>assert_equals( exp = 2
                                        act = mo_backend->reads ).

  ENDMETHOD.

  METHOD proposal_not_found.

    mo_backend->s_task-found = abap_false.
    TRY.
        CAST z2ui5_if_mob_proposal( mo_cut )->get_proposal( iv_object  = z2ui5_if_mob_types=>c_object-product
                                                               is_context = ms_context ).
        cl_abap_unit_assert=>fail( `a missing task must raise` ).
      CATCH z2ui5_cx_mob_error ##NO_HANDLER.
    ENDTRY.

  ENDMETHOD.

  METHOD post_full.

    ms_context-t_value = VALUE #( ( object = z2ui5_if_mob_types=>c_object-source_bin value = `01-01-01` )
                                  ( object = z2ui5_if_mob_types=>c_object-product    value = `4711` )
                                  ( object = z2ui5_if_mob_types=>c_object-quantity   value = `10` unit = `ST` )
                                  ( object = z2ui5_if_mob_types=>c_object-dest_bin   value = `02-02-02` ) ).

    DATA(ls_result) = CAST z2ui5_if_mob_process( mo_cut )->post( ms_context ).

    cl_abap_unit_assert=>assert_false( ls_result-is_error ).
    cl_abap_unit_assert=>assert_equals( exp = 1
                                        act = mo_backend->confirms ).
    cl_abap_unit_assert=>assert_equals( exp = 0
                                        act = mo_backend->change_confirms ).
    cl_abap_unit_assert=>assert_equals( exp = 0
                                        act = mo_backend->simulations ).
    cl_abap_unit_assert=>assert_equals( exp = `100001`
                                        act = ls_result-t_display[ label = `Warehouse task` ]-value ).
    cl_abap_unit_assert=>assert_equals( exp = `Warehouse task 100001 confirmed`
                                        act = ls_result-t_message[ 1 ] ).

  ENDMETHOD.

  METHOD post_partial.

    ms_context-t_value = VALUE #( ( object = z2ui5_if_mob_types=>c_object-quantity value = `4` unit = `ST` ) ).

    DATA(ls_result) = CAST z2ui5_if_mob_process( mo_cut )->post( ms_context ).

    cl_abap_unit_assert=>assert_false( ls_result-is_error ).
    cl_abap_unit_assert=>assert_equals( exp = 0
                                        act = mo_backend->confirms ).
    cl_abap_unit_assert=>assert_equals( exp = 1
                                        act = mo_backend->change_confirms ).
    cl_abap_unit_assert=>assert_equals( exp = `4`
                                        act = mo_backend->posted_quantity ).
    cl_abap_unit_assert=>assert_equals( exp = `DIFF`
                                        act = mo_backend->posted_exccode ).
    cl_abap_unit_assert=>assert_initial( mo_backend->posted_dest_hu ).
    cl_abap_unit_assert=>assert_initial( mo_backend->posted_dest_bin ).
    cl_abap_unit_assert=>assert_equals( exp = 1
                                        act = mo_backend->simulations ).
    cl_abap_unit_assert=>assert_equals( exp = `4`
                                        act = ls_result-t_display[ label = `Quantity` ]-value ).

  ENDMETHOD.

  METHOD post_partial_no_code.

    mo_backend->difference_code = ``.
    ms_context-t_value = VALUE #( ( object = z2ui5_if_mob_types=>c_object-quantity value = `4` unit = `ST` ) ).

    TRY.
        CAST z2ui5_if_mob_process( mo_cut )->post( ms_context ).
        cl_abap_unit_assert=>fail( `without an exception code nothing can be posted` ).
      CATCH z2ui5_cx_mob_error ##NO_HANDLER.
    ENDTRY.
    cl_abap_unit_assert=>assert_equals( exp = 0
                                        act = mo_backend->change_confirms ).

  ENDMETHOD.

  METHOD post_dest_hu_changed.

    ms_context-t_value = VALUE #( ( object = z2ui5_if_mob_types=>c_object-dest_hu value = `HU9` ) ).

    DATA(ls_result) = CAST z2ui5_if_mob_process( mo_cut )->post( ms_context ).

    cl_abap_unit_assert=>assert_false( ls_result-is_error ).
    cl_abap_unit_assert=>assert_equals( exp = 1
                                        act = mo_backend->change_confirms ).
    " the quantity as planned is not handed over
    cl_abap_unit_assert=>assert_initial( mo_backend->posted_quantity ).
    cl_abap_unit_assert=>assert_initial( mo_backend->posted_exccode ).
    cl_abap_unit_assert=>assert_equals( exp = `HU9`
                                        act = mo_backend->posted_dest_hu ).

  ENDMETHOD.

  METHOD post_dest_bin_changed.

    ms_context-t_value = VALUE #( ( object = z2ui5_if_mob_types=>c_object-dest_bin value = ` 09-09-09 ` ) ).

    DATA(ls_result) = CAST z2ui5_if_mob_process( mo_cut )->post( ms_context ).

    cl_abap_unit_assert=>assert_false( ls_result-is_error ).
    cl_abap_unit_assert=>assert_equals( exp = 0
                                        act = mo_backend->confirms ).
    cl_abap_unit_assert=>assert_equals( exp = 1
                                        act = mo_backend->simulations ).
    cl_abap_unit_assert=>assert_equals( exp = 1
                                        act = mo_backend->change_confirms ).
    cl_abap_unit_assert=>assert_equals( exp = `09-09-09`
                                        act = mo_backend->posted_dest_bin ).
    cl_abap_unit_assert=>assert_initial( mo_backend->posted_quantity ).
    cl_abap_unit_assert=>assert_initial( mo_backend->posted_batch ).
    cl_abap_unit_assert=>assert_equals( exp = `09-09-09`
                                        act = ls_result-t_display[ label = `To bin` ]-value ).

  ENDMETHOD.

  METHOD post_batch_changed.

    mo_backend->s_task-batch = `B001`.
    ms_context-t_value = VALUE #( ( object = z2ui5_if_mob_types=>c_object-batch    value = `B002` )
                                  ( object = z2ui5_if_mob_types=>c_object-dest_bin value = `02-02-02` ) ).

    DATA(ls_result) = CAST z2ui5_if_mob_process( mo_cut )->post( ms_context ).

    cl_abap_unit_assert=>assert_false( ls_result-is_error ).
    cl_abap_unit_assert=>assert_equals( exp = 1
                                        act = mo_backend->change_confirms ).
    cl_abap_unit_assert=>assert_equals( exp = `B002`
                                        act = mo_backend->posted_batch ).
    " the destination bin is the planned one: not handed over
    cl_abap_unit_assert=>assert_initial( mo_backend->posted_dest_bin ).
    cl_abap_unit_assert=>assert_equals( exp = `B002`
                                        act = ls_result-t_display[ label = `Batch` ]-value ).

  ENDMETHOD.

  METHOD post_source_hu_changed.

    mo_backend->s_task-source_hu = `HU1`.
    ms_context-t_value = VALUE #( ( object = z2ui5_if_mob_types=>c_object-source_hu value = `HU2` ) ).

    DATA(ls_result) = CAST z2ui5_if_mob_process( mo_cut )->post( ms_context ).

    cl_abap_unit_assert=>assert_false( ls_result-is_error ).
    cl_abap_unit_assert=>assert_equals( exp = 1
                                        act = mo_backend->change_confirms ).
    cl_abap_unit_assert=>assert_equals( exp = `HU2`
                                        act = mo_backend->posted_source_hu ).

  ENDMETHOD.

  METHOD post_simulation_error.

    mo_backend->simulation_fails = abap_true.
    ms_context-t_value = VALUE #( ( object = z2ui5_if_mob_types=>c_object-dest_bin value = `09-09-09` ) ).

    DATA(ls_result) = CAST z2ui5_if_mob_process( mo_cut )->post( ms_context ).

    cl_abap_unit_assert=>assert_true( ls_result-is_error ).
    cl_abap_unit_assert=>assert_equals( exp = 1
                                        act = mo_backend->simulations ).
    cl_abap_unit_assert=>assert_equals( exp = 0
                                        act = mo_backend->confirms + mo_backend->change_confirms ).
    cl_abap_unit_assert=>assert_initial( ls_result-t_display ).
    cl_abap_unit_assert=>assert_true( xsdbool( line_exists( ls_result-t_message[ table_line = `Bin 09-09-09 is blocked` ] ) ) ).

  ENDMETHOD.

  METHOD post_source_bin_changed.

    ms_context-t_value = VALUE #( ( object = z2ui5_if_mob_types=>c_object-source_bin value = `09-09-09` )
                                  ( object = z2ui5_if_mob_types=>c_object-dest_bin   value = `08-08-08` ) ).

    DATA(ls_result) = CAST z2ui5_if_mob_process( mo_cut )->post( ms_context ).

    cl_abap_unit_assert=>assert_true( ls_result-is_error ).
    cl_abap_unit_assert=>assert_equals( exp = 0
                                        act = mo_backend->simulations ).
    cl_abap_unit_assert=>assert_equals( exp = 0
                                        act = mo_backend->confirms + mo_backend->change_confirms ).
    cl_abap_unit_assert=>assert_not_initial( ls_result-t_message ).

  ENDMETHOD.

  METHOD post_product_changed.

    ms_context-t_value = VALUE #( ( object = z2ui5_if_mob_types=>c_object-product value = `4712` ) ).

    DATA(ls_result) = CAST z2ui5_if_mob_process( mo_cut )->post( ms_context ).

    cl_abap_unit_assert=>assert_true( ls_result-is_error ).
    cl_abap_unit_assert=>assert_equals( exp = 0
                                        act = mo_backend->confirms + mo_backend->change_confirms ).

  ENDMETHOD.

  METHOD post_already_confirmed.

    mo_backend->s_task-open = abap_false.

    DATA(ls_result) = CAST z2ui5_if_mob_process( mo_cut )->post( ms_context ).

    cl_abap_unit_assert=>assert_false( ls_result-is_error ).
    cl_abap_unit_assert=>assert_equals( exp = 0
                                        act = mo_backend->confirms + mo_backend->change_confirms ).
    cl_abap_unit_assert=>assert_equals( exp = `Warehouse task 100001 is already confirmed - not posted again`
                                        act = ls_result-t_message[ 1 ] ).
    cl_abap_unit_assert=>assert_not_initial( ls_result-t_display ).

  ENDMETHOD.

  METHOD post_rereads_task.

    " the proposal is cached, the posting reads again and finds it confirmed
    CAST z2ui5_if_mob_proposal( mo_cut )->get_proposal( iv_object  = z2ui5_if_mob_types=>c_object-product
                                                           is_context = ms_context ).
    mo_backend->s_task-open = abap_false.

    CAST z2ui5_if_mob_process( mo_cut )->post( ms_context ).

    cl_abap_unit_assert=>assert_equals( exp = 2
                                        act = mo_backend->reads ).
    cl_abap_unit_assert=>assert_equals( exp = 0
                                        act = mo_backend->confirms ).

  ENDMETHOD.

  METHOD post_changes_twice.

    " a second posting of the same work with changes finds the task confirmed
    ms_context-t_value = VALUE #( ( object = z2ui5_if_mob_types=>c_object-dest_bin value = `09-09-09` ) ).
    CAST z2ui5_if_mob_process( mo_cut )->post( ms_context ).
    mo_backend->s_task-open = abap_false.

    DATA(ls_result) = CAST z2ui5_if_mob_process( mo_cut )->post( ms_context ).

    cl_abap_unit_assert=>assert_false( ls_result-is_error ).
    cl_abap_unit_assert=>assert_equals( exp = 1
                                        act = mo_backend->change_confirms ).
    cl_abap_unit_assert=>assert_equals( exp = 1
                                        act = mo_backend->simulations ).
    cl_abap_unit_assert=>assert_equals( exp = `Warehouse task 100001 is already confirmed - not posted again`
                                        act = ls_result-t_message[ 1 ] ).

  ENDMETHOD.

  METHOD post_error.

    mo_backend->post_fails = abap_true.

    DATA(ls_result) = CAST z2ui5_if_mob_process( mo_cut )->post( ms_context ).

    cl_abap_unit_assert=>assert_true( ls_result-is_error ).
    cl_abap_unit_assert=>assert_initial( ls_result-t_display ).
    cl_abap_unit_assert=>assert_equals( exp = `Task is locked`
                                        act = ls_result-t_message[ 1 ] ).

  ENDMETHOD.

  METHOD post_more_than_planned.

    ms_context-t_value = VALUE #( ( object = z2ui5_if_mob_types=>c_object-quantity value = `11` unit = `ST` ) ).

    DATA(ls_result) = CAST z2ui5_if_mob_process( mo_cut )->post( ms_context ).

    cl_abap_unit_assert=>assert_true( ls_result-is_error ).
    cl_abap_unit_assert=>assert_equals( exp = 0
                                        act = mo_backend->confirms + mo_backend->change_confirms ).

  ENDMETHOD.

ENDCLASS.
