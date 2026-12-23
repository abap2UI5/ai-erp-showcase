" The backend of "Change stock type" against the mock of business-api: the
" same class, the same calls as on a system - only the factory of
" business-api returns its mock, so the sample warehouse W100 is read and
" changed and nothing reaches a system.

CLASS ltcl_mock DEFINITION FINAL FOR TESTING
  DURATION SHORT
  RISK LEVEL HARMLESS.

  PRIVATE SECTION.

    CONSTANTS c_warehouse TYPE string VALUE `W100`.

    DATA mo_backend TYPE REF TO zcerp_if_ewm_mob_chg_backend.

    METHODS setup.

    METHODS changes_part_of_a_quant FOR TESTING RAISING z2ui5_cx_mob_error.
    METHODS too_much_is_refused FOR TESTING RAISING z2ui5_cx_mob_error.
    METHODS hu_bin FOR TESTING RAISING z2ui5_cx_mob_error.

ENDCLASS.


CLASS ltcl_mock IMPLEMENTATION.

  METHOD setup.

    zabaputil_cl_bus_mock=>reset( ).
    mo_backend = NEW zcerp_cl_ewm_mob_chg_backend( ).

  ENDMETHOD.

  METHOD changes_part_of_a_quant.

    DATA(lt_item) = mo_backend->read_items( iv_warehouse = c_warehouse
                                            iv_bin       = `01-01-04`
                                            iv_product   = `P-200` ).
    cl_abap_unit_assert=>assert_equals( act = lines( lt_item )
                                        exp = 1 ).
    cl_abap_unit_assert=>assert_not_initial( lt_item[ 1 ]-guid_stock ).

    DATA(ls_result) = mo_backend->change( iv_warehouse = c_warehouse
                                          is_item      = lt_item[ 1 ]
                                          iv_quantity  = 15
                                          iv_cat       = `B6` ).
    cl_abap_unit_assert=>assert_false( ls_result-is_error ).
    cl_abap_unit_assert=>assert_not_initial( ls_result-document ).

    lt_item = mo_backend->read_items( iv_warehouse = c_warehouse
                                      iv_bin       = `01-01-04`
                                      iv_product   = `P-200` ).
    cl_abap_unit_assert=>assert_equals( act = lines( lt_item )
                                        exp = 2 ).
    cl_abap_unit_assert=>assert_equals( act = lt_item[ cat = `B6` ]-quantity
                                        exp = 15 ).
    cl_abap_unit_assert=>assert_equals( act = lt_item[ cat = `F2` ]-quantity
                                        exp = 45 ).

  ENDMETHOD.

  METHOD too_much_is_refused.

    DATA(lt_item) = mo_backend->read_items( iv_warehouse = c_warehouse
                                            iv_bin       = `01-01-04`
                                            iv_product   = `P-200` ).
    DATA(ls_result) = mo_backend->change( iv_warehouse = c_warehouse
                                          is_item      = lt_item[ 1 ]
                                          iv_quantity  = 61
                                          iv_cat       = `B6` ).
    cl_abap_unit_assert=>assert_true( ls_result-is_error ).
    cl_abap_unit_assert=>assert_initial( ls_result-document ).

  ENDMETHOD.

  METHOD hu_bin.

    cl_abap_unit_assert=>assert_equals( act = mo_backend->read_hu_bin( iv_warehouse = c_warehouse
                                                                       iv_hu        = `800002` )
                                        exp = `01-01-02` ).

  ENDMETHOD.

ENDCLASS.
