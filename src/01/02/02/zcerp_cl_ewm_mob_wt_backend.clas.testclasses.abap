" The backend of "Confirm warehouse task" against the mock of business-api:
" the same class, the same calls as on a system - only the factory of
" business-api returns its mock, so the sample warehouse W100 is read and
" changed and nothing reaches a system. What a confirmation moves is read
" back through the backends of the other processes, as the app would.

CLASS ltcl_mock DEFINITION FINAL FOR TESTING
  DURATION SHORT
  RISK LEVEL HARMLESS.

  PRIVATE SECTION.

    CONSTANTS c_warehouse TYPE string VALUE `W100`.

    DATA mo_backend TYPE REF TO zcerp_cl_ewm_mob_wt_backend.

    METHODS setup.

    "! the quantity of a product in a handling unit - 0: none
    METHODS in_hu
      IMPORTING
        iv_hu         TYPE string
        iv_product    TYPE string
      RETURNING
        VALUE(result) TYPE zcerp_if_ewm_mob_rp_backend=>ty_quantity.

    "! the quantity of a product on a bin - 0: none
    METHODS on_bin
      IMPORTING
        iv_bin        TYPE string
        iv_product    TYPE string
      RETURNING
        VALUE(result) TYPE zcerp_if_ewm_mob_rp_backend=>ty_quantity
      RAISING
        z2ui5_cx_mob_error.

    "! the bin a handling unit is on
    METHODS bin_of
      IMPORTING
        iv_hu         TYPE string
      RETURNING
        VALUE(result) TYPE string.

    "! the id of a product in the warehouse, as business-api reads it
    METHODS product_id
      IMPORTING
        iv_product    TYPE string
      RETURNING
        VALUE(result) TYPE string.

    METHODS order_comes_from_the_queue FOR TESTING RAISING z2ui5_cx_mob_error.
    METHODS no_order_without_a_resource FOR TESTING.
    METHODS task_is_read_as_planned FOR TESTING RAISING z2ui5_cx_mob_error.
    METHODS whole_hu_is_put_away FOR TESTING RAISING z2ui5_cx_mob_error.
    METHODS pick_goes_into_the_pick_hu FOR TESTING RAISING z2ui5_cx_mob_error.
    METHODS less_needs_an_exception_code FOR TESTING RAISING z2ui5_cx_mob_error.
    METHODS simulation_moves_nothing FOR TESTING RAISING z2ui5_cx_mob_error.
    METHODS a_task_is_confirmed_once FOR TESTING RAISING z2ui5_cx_mob_error.
    METHODS done_order_leaves_resource FOR TESTING RAISING z2ui5_cx_mob_error.
    METHODS difference_code_is_maintained FOR TESTING RAISING z2ui5_cx_mob_error.
    METHODS no_quantity_is_not_posted FOR TESTING RAISING z2ui5_cx_mob_error.

ENDCLASS.


CLASS ltcl_mock IMPLEMENTATION.

  METHOD setup.

    zabaputil_cl_bus_mock=>reset( ).
    mo_backend = NEW #( ).

  ENDMETHOD.

  METHOD in_hu.

    NEW zcerp_cl_ewm_mob_rp_backend( )->zcerp_if_ewm_mob_rp_backend~read_items(
      EXPORTING iv_warehouse = c_warehouse
                iv_hu        = iv_hu
      IMPORTING et_item      = DATA(lt_item) ).
    LOOP AT lt_item INTO DATA(ls_item) WHERE product = iv_product.
      result = result + ls_item-quantity.
    ENDLOOP.

  ENDMETHOD.

  METHOD on_bin.

    NEW zcerp_cl_ewm_stk_source_live( )->zcerp_if_ewm_stk_source~bin_read( EXPORTING warehouse = c_warehouse
                                                                                     bin       = iv_bin
                                                                           IMPORTING quants    = DATA(lt_quant) ).
    DATA(lv_product_id) = product_id( iv_product ).
    LOOP AT lt_quant INTO DATA(ls_quant) WHERE product IS NOT INITIAL.
      IF product_id( ls_quant-product ) = lv_product_id.
        result = result + ls_quant-quantity.
      ENDIF.
    ENDLOOP.

  ENDMETHOD.

  METHOD bin_of.

    zabaputil_cl_bus_factory=>ewm_hu( )->read( EXPORTING iv_lgnum   = c_warehouse
                                                         iv_huident = iv_hu
                                               IMPORTING es_header  = DATA(ls_header) ).
    result = condense( ls_header-lgpla ).

  ENDMETHOD.

  METHOD product_id.

    zabaputil_cl_bus_factory=>ewm_stock( )->read_product_id( EXPORTING iv_matnr = iv_product
                                                             IMPORTING ev_matid = DATA(lv_matid) ).
    result = lv_matid.

  ENDMETHOD.

  METHOD order_comes_from_the_queue.

    cl_abap_unit_assert=>assert_initial( mo_backend->read_assigned_order( iv_warehouse = c_warehouse
                                                                         iv_resource  = `HAND1` ) ).

    " the pick order is in the queue of HAND1, the putaway order is not
    cl_abap_unit_assert=>assert_char_cp( exp = `*2000002`
                                         act = mo_backend->select_order( iv_warehouse = c_warehouse
                                                                        iv_resource  = `HAND1` ) ).
    cl_abap_unit_assert=>assert_char_cp( exp = `*2000002`
                                         act = mo_backend->read_assigned_order( iv_warehouse = c_warehouse
                                                                               iv_resource  = `HAND1` ) ).
    " asked again, the resource keeps the order it works on
    cl_abap_unit_assert=>assert_char_cp( exp = `*2000002`
                                         act = mo_backend->select_order( iv_warehouse = c_warehouse
                                                                        iv_resource  = `HAND1` ) ).
    cl_abap_unit_assert=>assert_char_cp( exp = `*3000003`
                                         act = mo_backend->read_first_open_task( iv_warehouse = c_warehouse
                                                                                iv_order     = `2000002` ) ).

  ENDMETHOD.

  METHOD no_order_without_a_resource.

    TRY.
        mo_backend->select_order( iv_warehouse = c_warehouse
                                  iv_resource  = `NOBODY` ).
        cl_abap_unit_assert=>fail( `A resource the warehouse does not have selects no order` ).
      CATCH z2ui5_cx_mob_error INTO DATA(lx_error).
        cl_abap_unit_assert=>assert_not_initial( lx_error->get_text( ) ).
    ENDTRY.

  ENDMETHOD.

  METHOD task_is_read_as_planned.

    DATA(ls_task) = mo_backend->read_task( iv_warehouse = c_warehouse
                                           iv_task      = `3000003` ).

    cl_abap_unit_assert=>assert_true( ls_task-found ).
    cl_abap_unit_assert=>assert_true( ls_task-open ).
    cl_abap_unit_assert=>assert_char_cp( exp = `*2000002`
                                         act = ls_task-order ).
    cl_abap_unit_assert=>assert_equals( exp = `P-100`
                                        act = ls_task-product ).
    cl_abap_unit_assert=>assert_equals( exp = `01-01-01`
                                        act = ls_task-source_bin ).
    cl_abap_unit_assert=>assert_equals( exp = `GI-ZONE`
                                        act = ls_task-dest_bin ).
    " as text the way a quantity step takes it: no chain of decimals
    cl_abap_unit_assert=>assert_equals( exp = `8`
                                        act = ls_task-quantity ).
    cl_abap_unit_assert=>assert_equals( exp = `PC`
                                        act = ls_task-unit ).
    " the handling units as they are stored: with or without leading zeros
    cl_abap_unit_assert=>assert_char_cp( exp = `*800001`
                                         act = ls_task-source_hu ).
    cl_abap_unit_assert=>assert_char_cp( exp = `*800006`
                                         act = ls_task-dest_hu ).

    " the batch of a task for a product handled in batches
    cl_abap_unit_assert=>assert_equals( exp = `B2602`
                                        act = mo_backend->read_task( iv_warehouse = c_warehouse
                                                                     iv_task      = `3000004` )-batch ).
    " a task that does not exist: the sample warehouse says so with an
    " error, which the backend passes on as its text
    TRY.
        cl_abap_unit_assert=>assert_false( mo_backend->read_task( iv_warehouse = c_warehouse
                                                                  iv_task      = `3999999` )-found ).
      CATCH z2ui5_cx_mob_error INTO DATA(lx_error).
        cl_abap_unit_assert=>assert_char_cp( exp = `*3999999*`
                                             act = lx_error->get_text( ) ).
    ENDTRY.

  ENDMETHOD.

  METHOD whole_hu_is_put_away.

    mo_backend->confirm( EXPORTING iv_warehouse = c_warehouse
                                   iv_task      = `3000001`
                         IMPORTING ev_is_error  = DATA(lv_is_error)
                                   et_message   = DATA(lt_message) ).
    cl_abap_unit_assert=>assert_false( act = lv_is_error
                                       msg = concat_lines_of( table = lt_message
                                                              sep   = ` ` ) ).

    " the handling unit is on the destination bin, with its stock
    cl_abap_unit_assert=>assert_equals( exp = `01-01-03`
                                        act = bin_of( `800005` ) ).
    cl_abap_unit_assert=>assert_equals( exp = 12
                                        act = in_hu( iv_hu      = `800005`
                                                     iv_product = `P-100` ) ).
    DATA(ls_task) = mo_backend->read_task( iv_warehouse = c_warehouse
                                           iv_task      = `3000001` ).
    cl_abap_unit_assert=>assert_true( ls_task-found ).
    cl_abap_unit_assert=>assert_false( ls_task-open ).

  ENDMETHOD.

  METHOD pick_goes_into_the_pick_hu.

    mo_backend->confirm( EXPORTING iv_warehouse = c_warehouse
                                   iv_task      = `3000003`
                         IMPORTING ev_is_error  = DATA(lv_is_error) ).
    cl_abap_unit_assert=>assert_false( lv_is_error ).
    cl_abap_unit_assert=>assert_equals( exp = 32
                                        act = in_hu( iv_hu      = `800001`
                                                     iv_product = `P-100` ) ).
    cl_abap_unit_assert=>assert_equals( exp = 8
                                        act = in_hu( iv_hu      = `800006`
                                                     iv_product = `P-100` ) ).

    " loose stock of a batch into the same pick handling unit
    mo_backend->confirm( EXPORTING iv_warehouse = c_warehouse
                                   iv_task      = `3000004`
                         IMPORTING ev_is_error  = lv_is_error ).
    cl_abap_unit_assert=>assert_false( lv_is_error ).
    cl_abap_unit_assert=>assert_equals( exp = 12
                                        act = on_bin( iv_bin     = `02-01-01`
                                                      iv_product = `P-300` ) ).
    cl_abap_unit_assert=>assert_equals( exp = 6
                                        act = in_hu( iv_hu      = `800006`
                                                     iv_product = `P-300` ) ).

  ENDMETHOD.

  METHOD less_needs_an_exception_code.

    mo_backend->confirm_with_changes( EXPORTING iv_warehouse = c_warehouse
                                                iv_task      = `3000002`
                                                iv_quantity  = `25`
                                                iv_unit      = `PC`
                                      IMPORTING ev_is_error  = DATA(lv_is_error)
                                                et_message   = DATA(lt_message) ).
    cl_abap_unit_assert=>assert_true( lv_is_error ).
    cl_abap_unit_assert=>assert_not_initial( lt_message ).
    cl_abap_unit_assert=>assert_true( mo_backend->read_task( iv_warehouse = c_warehouse
                                                             iv_task      = `3000002` )-open ).

    " more than planned is refused whatever the code
    mo_backend->confirm_with_changes( EXPORTING iv_warehouse = c_warehouse
                                                iv_task      = `3000002`
                                                iv_quantity  = `31`
                                                iv_unit      = `PC`
                                                iv_exccode   = `DIFF`
                                      IMPORTING ev_is_error  = lv_is_error ).
    cl_abap_unit_assert=>assert_true( lv_is_error ).

    mo_backend->confirm_with_changes( EXPORTING iv_warehouse = c_warehouse
                                                iv_task      = `3000002`
                                                iv_quantity  = `25,0`
                                                iv_unit      = `PC`
                                                iv_exccode   = `DIFF`
                                                iv_dest_bin  = `01-01-03`
                                      IMPORTING ev_is_error  = lv_is_error
                                                et_message   = lt_message ).
    cl_abap_unit_assert=>assert_false( act = lv_is_error
                                       msg = concat_lines_of( table = lt_message
                                                              sep   = ` ` ) ).
    cl_abap_unit_assert=>assert_equals( exp = 35
                                        act = on_bin( iv_bin     = `01-01-04`
                                                      iv_product = `P-200` ) ).
    " to the bin the worker named, not the planned one
    cl_abap_unit_assert=>assert_equals( exp = 25
                                        act = on_bin( iv_bin     = `01-01-03`
                                                      iv_product = `P-200` ) ).
    cl_abap_unit_assert=>assert_equals( exp = 0
                                        act = on_bin( iv_bin     = `02-01-03`
                                                      iv_product = `P-200` ) ).

  ENDMETHOD.

  METHOD simulation_moves_nothing.

    mo_backend->simulate_with_changes( EXPORTING iv_warehouse = c_warehouse
                                                 iv_task      = `3000002`
                                       IMPORTING ev_is_error  = DATA(lv_is_error)
                                                 et_message   = DATA(lt_message) ).
    cl_abap_unit_assert=>assert_false( act = lv_is_error
                                       msg = concat_lines_of( table = lt_message
                                                              sep   = ` ` ) ).
    cl_abap_unit_assert=>assert_true( mo_backend->read_task( iv_warehouse = c_warehouse
                                                             iv_task      = `3000002` )-open ).
    cl_abap_unit_assert=>assert_equals( exp = 60
                                        act = on_bin( iv_bin     = `01-01-04`
                                                      iv_product = `P-200` ) ).

    " a bin that does not exist is refused by the simulation already
    mo_backend->simulate_with_changes( EXPORTING iv_warehouse = c_warehouse
                                                 iv_task      = `3000002`
                                                 iv_dest_bin  = `09-09-09`
                                       IMPORTING ev_is_error  = lv_is_error
                                                 et_message   = lt_message ).
    cl_abap_unit_assert=>assert_true( lv_is_error ).
    cl_abap_unit_assert=>assert_not_initial( lt_message ).

  ENDMETHOD.

  METHOD a_task_is_confirmed_once.

    mo_backend->confirm( EXPORTING iv_warehouse = c_warehouse
                                   iv_task      = `3000002`
                         IMPORTING ev_is_error  = DATA(lv_is_error) ).
    cl_abap_unit_assert=>assert_false( lv_is_error ).

    mo_backend->confirm( EXPORTING iv_warehouse = c_warehouse
                                   iv_task      = `3000002`
                         IMPORTING ev_is_error  = lv_is_error
                                   et_message   = DATA(lt_message) ).
    cl_abap_unit_assert=>assert_true( lv_is_error ).
    cl_abap_unit_assert=>assert_not_initial( lt_message ).
    " moved once
    cl_abap_unit_assert=>assert_equals( exp = 30
                                        act = on_bin( iv_bin     = `01-01-04`
                                                      iv_product = `P-200` ) ).
    cl_abap_unit_assert=>assert_equals( exp = 30
                                        act = on_bin( iv_bin     = `02-01-03`
                                                      iv_product = `P-200` ) ).

    mo_backend->confirm( EXPORTING iv_warehouse = c_warehouse
                                   iv_task      = `3999999`
                         IMPORTING ev_is_error  = lv_is_error ).
    cl_abap_unit_assert=>assert_true( lv_is_error ).

  ENDMETHOD.

  METHOD done_order_leaves_resource.

    mo_backend->select_order( iv_warehouse = c_warehouse
                              iv_resource  = `FORK1` ).
    mo_backend->confirm( iv_warehouse = c_warehouse
                         iv_task      = `3000001` ).
    " one task is still open
    cl_abap_unit_assert=>assert_char_cp( exp = `*2000001`
                                         act = mo_backend->read_assigned_order( iv_warehouse = c_warehouse
                                                                               iv_resource  = `FORK1` ) ).
    cl_abap_unit_assert=>assert_char_cp( exp = `*3000002`
                                         act = mo_backend->read_first_open_task( iv_warehouse = c_warehouse
                                                                                iv_order     = `2000001` ) ).

    mo_backend->confirm( iv_warehouse = c_warehouse
                         iv_task      = `3000002` ).
    " the order is done: no open task, and nothing else waits in the queue
    cl_abap_unit_assert=>assert_initial( mo_backend->read_first_open_task( iv_warehouse = c_warehouse
                                                                           iv_order     = `2000001` ) ).
    cl_abap_unit_assert=>assert_initial( mo_backend->read_assigned_order( iv_warehouse = c_warehouse
                                                                         iv_resource  = `FORK1` ) ).
    cl_abap_unit_assert=>assert_initial( mo_backend->select_order( iv_warehouse = c_warehouse
                                                                   iv_resource  = `FORK1` ) ).

  ENDMETHOD.

  METHOD difference_code_is_maintained.

    cl_abap_unit_assert=>assert_equals( exp = `DIFF`
                                        act = mo_backend->read_difference_code( c_warehouse ) ).

    " a warehouse without customizing has none - the process cannot post a difference
    TRY.
        mo_backend->read_difference_code( `XXXX` ).
        cl_abap_unit_assert=>fail( `A warehouse without an exception code must raise` ).
      CATCH z2ui5_cx_mob_error INTO DATA(lx_error).
        cl_abap_unit_assert=>assert_not_initial( lx_error->get_text( ) ).
    ENDTRY.

  ENDMETHOD.

  METHOD no_quantity_is_not_posted.

    " what is typed and is no number never reaches business-api
    mo_backend->confirm_with_changes( EXPORTING iv_warehouse = c_warehouse
                                                iv_task      = `3000002`
                                                iv_quantity  = `many`
                                                iv_unit      = `PC`
                                                iv_exccode   = `DIFF`
                                      IMPORTING ev_is_error  = DATA(lv_is_error)
                                                et_message   = DATA(lt_message) ).
    cl_abap_unit_assert=>assert_true( lv_is_error ).
    cl_abap_unit_assert=>assert_char_cp( exp = `*not a quantity*`
                                         act = lt_message[ 1 ] ).
    cl_abap_unit_assert=>assert_true( mo_backend->read_task( iv_warehouse = c_warehouse
                                                             iv_task      = `3000002` )-open ).

  ENDMETHOD.

ENDCLASS.
