" The backend of "Create warehouse task" against the mock of business-api:
" the same class, the same calls as on a system - only the factory of
" business-api returns its mock, so the sample warehouse W100 is read and
" changed and nothing reaches a system.

CLASS ltcl_mock DEFINITION FINAL FOR TESTING
  DURATION SHORT
  RISK LEVEL HARMLESS.

  PRIVATE SECTION.

    CONSTANTS c_warehouse TYPE string VALUE `W100`.
    CONSTANTS c_process_type TYPE string VALUE `9999`.

    DATA mo_backend TYPE REF TO zcerp_if_ewm_mob_wtc_backend.

    METHODS setup.

    METHODS items_of_a_bin FOR TESTING RAISING z2ui5_cx_mob_error.
    METHODS hu_bin FOR TESTING RAISING z2ui5_cx_mob_error.
    METHODS unknown_hu_raises FOR TESTING.
    METHODS product_moves FOR TESTING RAISING z2ui5_cx_mob_error.
    METHODS too_much_is_refused FOR TESTING RAISING z2ui5_cx_mob_error.
    METHODS hu_moves FOR TESTING RAISING z2ui5_cx_mob_error.

ENDCLASS.


CLASS ltcl_mock IMPLEMENTATION.

  METHOD setup.

    zabaputil_cl_bus_mock=>reset( ).
    mo_backend = NEW zcerp_cl_ewm_mob_wtc_backend( ).

  ENDMETHOD.

  METHOD items_of_a_bin.

    " loose on 01-01-04
    DATA(lt_item) = mo_backend->read_items( iv_warehouse = c_warehouse
                                            iv_bin       = `01-01-04`
                                            iv_product   = `p-200` ).
    cl_abap_unit_assert=>assert_equals( act = lines( lt_item )
                                        exp = 1 ).
    cl_abap_unit_assert=>assert_initial( lt_item[ 1 ]-hu ).
    cl_abap_unit_assert=>assert_equals( act = lt_item[ 1 ]-quantity
                                        exp = 60 ).
    " in a handling unit on 01-01-02
    lt_item = mo_backend->read_items( iv_warehouse = c_warehouse
                                      iv_bin       = `01-01-02`
                                      iv_product   = `P-200` ).
    cl_abap_unit_assert=>assert_equals( act = lt_item[ 1 ]-hu
                                        exp = `800002` ).

  ENDMETHOD.

  METHOD hu_bin.

    cl_abap_unit_assert=>assert_equals( act = mo_backend->read_hu_bin( iv_warehouse = c_warehouse
                                                                       iv_hu        = `800001` )
                                        exp = `01-01-01` ).

  ENDMETHOD.

  METHOD unknown_hu_raises.

    TRY.
        mo_backend->read_hu_bin( iv_warehouse = c_warehouse
                                 iv_hu        = `900000` ).
        cl_abap_unit_assert=>fail( `An unknown handling unit was found` ).
      CATCH z2ui5_cx_mob_error ##NO_HANDLER.
    ENDTRY.

  ENDMETHOD.

  METHOD product_moves.

    DATA(ls_result) = mo_backend->move_product( iv_warehouse = c_warehouse
                                                is_move      = VALUE #( process_type = c_process_type
                                                                        product      = `P-200`
                                                                        quantity     = 20
                                                                        unit         = `PC`
                                                                        source_bin   = `01-01-04`
                                                                        dest_bin     = `02-01-03` ) ).
    cl_abap_unit_assert=>assert_false( ls_result-is_error ).
    cl_abap_unit_assert=>assert_not_initial( ls_result-task ).
    DATA(lt_source) = mo_backend->read_items( iv_warehouse = c_warehouse
                                              iv_bin       = `01-01-04`
                                              iv_product   = `P-200` ).
    DATA(lt_dest) = mo_backend->read_items( iv_warehouse = c_warehouse
                                            iv_bin       = `02-01-03`
                                            iv_product   = `P-200` ).
    cl_abap_unit_assert=>assert_equals( act = lt_source[ 1 ]-quantity
                                        exp = 40 ).
    cl_abap_unit_assert=>assert_equals( act = lt_dest[ 1 ]-quantity
                                        exp = 20 ).

  ENDMETHOD.

  METHOD too_much_is_refused.

    DATA(ls_result) = mo_backend->move_product( iv_warehouse = c_warehouse
                                                is_move      = VALUE #( process_type = c_process_type
                                                                        product      = `P-200`
                                                                        quantity     = 61
                                                                        unit         = `PC`
                                                                        source_bin   = `01-01-04`
                                                                        dest_bin     = `02-01-03` ) ).
    cl_abap_unit_assert=>assert_true( ls_result-is_error ).
    cl_abap_unit_assert=>assert_initial( ls_result-task ).
    cl_abap_unit_assert=>assert_not_initial( ls_result-t_message ).

  ENDMETHOD.

  METHOD hu_moves.

    DATA(ls_result) = mo_backend->move_hu( iv_warehouse    = c_warehouse
                                           iv_hu           = `800001`
                                           iv_process_type = c_process_type
                                           iv_dest_bin     = `02-01-03` ).
    cl_abap_unit_assert=>assert_false( ls_result-is_error ).
    cl_abap_unit_assert=>assert_equals( act = mo_backend->read_hu_bin( iv_warehouse = c_warehouse
                                                                       iv_hu        = `800001` )
                                        exp = `02-01-03` ).

  ENDMETHOD.

ENDCLASS.
