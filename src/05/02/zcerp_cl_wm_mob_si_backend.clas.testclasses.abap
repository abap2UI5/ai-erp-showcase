" The backend of "Stock overview" against the mock of business-api: the
" sample warehouse 100.

CLASS ltcl_mock DEFINITION FINAL FOR TESTING
  DURATION SHORT
  RISK LEVEL HARMLESS.

  PRIVATE SECTION.

    CONSTANTS c_warehouse TYPE string VALUE `100`.

    DATA mo_backend TYPE REF TO zcerp_if_wm_mob_si_backend.

    METHODS setup.

    METHODS stock_of_a_bin FOR TESTING.
    METHODS stock_of_a_material FOR TESTING.
    METHODS stock_of_a_su FOR TESTING.

ENDCLASS.


CLASS ltcl_mock IMPLEMENTATION.

  METHOD setup.

    zabaputil_cl_bus_mock=>reset( ).
    mo_backend = NEW zcerp_cl_wm_mob_si_backend( ).

  ENDMETHOD.

  METHOD stock_of_a_bin.

    mo_backend->read_bin_types( EXPORTING iv_warehouse = c_warehouse
                                          iv_bin       = `02-01-03`
                                IMPORTING et_type      = DATA(lt_type) ).
    cl_abap_unit_assert=>assert_equals( exp = 1
                                        act = lines( lt_type ) ).

    mo_backend->read_quants( EXPORTING iv_warehouse = c_warehouse
                                       iv_bin       = `02-01-03`
                             IMPORTING et_quant     = DATA(lt_quant)
                                       ev_is_error  = DATA(lv_is_error) ).
    cl_abap_unit_assert=>assert_false( lv_is_error ).
    cl_abap_unit_assert=>assert_equals( exp = 2
                                        act = lines( lt_quant ) ).

  ENDMETHOD.

  METHOD stock_of_a_material.

    mo_backend->read_quants( EXPORTING iv_warehouse = c_warehouse
                                       iv_material  = `V-500`
                             IMPORTING et_quant     = DATA(lt_quant) ).
    " the high rack and the shelves
    cl_abap_unit_assert=>assert_true( xsdbool( lines( lt_quant ) >= 3 ) ).
    cl_abap_unit_assert=>assert_false( xsdbool( line_exists( lt_quant[ material = `P-100` ] ) ) ).

  ENDMETHOD.

  METHOD stock_of_a_su.

    mo_backend->read_su( EXPORTING iv_warehouse = c_warehouse
                                   iv_su        = `1000000001`
                         IMPORTING ev_found     = DATA(lv_found)
                                   et_quant     = DATA(lt_quant) ).
    cl_abap_unit_assert=>assert_true( lv_found ).
    cl_abap_unit_assert=>assert_not_initial( lt_quant ).

    mo_backend->read_su( EXPORTING iv_warehouse = c_warehouse
                                   iv_su        = `999`
                         IMPORTING ev_found     = lv_found ).
    cl_abap_unit_assert=>assert_false( lv_found ).

  ENDMETHOD.

ENDCLASS.
