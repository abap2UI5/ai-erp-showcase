" The backend of "Create pick handling unit" against the mock of
" business-api: the same class, the same calls as on a system - only the
" factory of business-api returns its mock, so the sample warehouse W100
" is read and changed and nothing reaches a system.

CLASS ltcl_mock DEFINITION FINAL FOR TESTING
  DURATION SHORT
  RISK LEVEL HARMLESS.

  PRIVATE SECTION.

    CONSTANTS c_warehouse TYPE string VALUE `W100`.

    DATA mo_backend TYPE REF TO zcerp_if_ewm_mob_phu_backend.

    METHODS setup.

    METHODS order_with_pick_hu FOR TESTING RAISING z2ui5_cx_mob_error.
    METHODS unknown_order_raises FOR TESTING.
    METHODS pick_hu_created FOR TESTING RAISING z2ui5_cx_mob_error.
    METHODS unknown_packaging FOR TESTING RAISING z2ui5_cx_mob_error.

ENDCLASS.


CLASS ltcl_mock IMPLEMENTATION.

  METHOD setup.

    zabaputil_cl_bus_mock=>reset( ).
    mo_backend = NEW zcerp_cl_ewm_mob_phu_backend( ).

  ENDMETHOD.

  METHOD order_with_pick_hu.

    DATA(ls_order) = mo_backend->read_order( iv_warehouse = c_warehouse
                                             iv_order     = `2000002` ).
    cl_abap_unit_assert=>assert_not_initial( ls_order-t_task ).
    cl_abap_unit_assert=>assert_equals( act = ls_order-t_task[ 1 ]-dest_hu
                                        exp = `800006` ).

  ENDMETHOD.

  METHOD unknown_order_raises.

    TRY.
        mo_backend->read_order( iv_warehouse = c_warehouse
                                iv_order     = `9999999` ).
        cl_abap_unit_assert=>fail( `An unknown order was found` ).
      CATCH z2ui5_cx_mob_error ##NO_HANDLER.
    ENDTRY.

  ENDMETHOD.

  METHOD pick_hu_created.

    DATA(ls_order) = mo_backend->read_order( iv_warehouse = c_warehouse
                                             iv_order     = `2000000201` ).
    cl_abap_unit_assert=>assert_true( xsdbool( line_exists( ls_order-t_task[ dest_hu = `` ] ) ) ).

    DATA(ls_result) = mo_backend->create_pick_hu( iv_warehouse = c_warehouse
                                                  iv_order     = `2000000201`
                                                  iv_packaging = `PK-TOTE`
                                                  iv_bin       = ls_order-t_task[ 1 ]-source_bin ).
    cl_abap_unit_assert=>assert_false( ls_result-is_error ).
    cl_abap_unit_assert=>assert_not_initial( ls_result-hu ).

    ls_order = mo_backend->read_order( iv_warehouse = c_warehouse
                                       iv_order     = `2000000201` ).
    cl_abap_unit_assert=>assert_false( xsdbool( line_exists( ls_order-t_task[ dest_hu = `` ] ) ) ).
    cl_abap_unit_assert=>assert_true( xsdbool( line_exists( ls_order-t_hu[ table_line = ls_result-hu ] ) ) ).

  ENDMETHOD.

  METHOD unknown_packaging.

    DATA(ls_result) = mo_backend->create_pick_hu( iv_warehouse = c_warehouse
                                                  iv_order     = `2000000201`
                                                  iv_packaging = `NO-SUCH`
                                                  iv_bin       = `01-01-01` ).
    cl_abap_unit_assert=>assert_true( ls_result-is_error ).

  ENDMETHOD.

ENDCLASS.
