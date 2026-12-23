" The backend of "Count bin" against the mock of business-api: the same
" class, the same calls as on a system - only the factory of business-api
" returns its mock, so the sample warehouse W100 is read and changed and
" nothing reaches a system.

CLASS ltcl_mock DEFINITION FINAL FOR TESTING
  DURATION SHORT
  RISK LEVEL HARMLESS.

  PRIVATE SECTION.

    CONSTANTS c_warehouse TYPE string VALUE `W100`.

    DATA mo_backend TYPE REF TO zcerp_if_ewm_mob_low_backend.

    METHODS setup.

    METHODS book_stock_of_a_bin FOR TESTING RAISING z2ui5_cx_mob_error.
    METHODS new_document_counted FOR TESTING RAISING z2ui5_cx_mob_error.
    METHODS zero_count_whole_bin FOR TESTING RAISING z2ui5_cx_mob_error.
    METHODS no_procedure_nothing FOR TESTING RAISING z2ui5_cx_mob_error.

ENDCLASS.


CLASS ltcl_mock IMPLEMENTATION.

  METHOD setup.

    zabaputil_cl_bus_mock=>reset( ).
    mo_backend = NEW zcerp_cl_ewm_mob_low_backend( ).

  ENDMETHOD.

  METHOD book_stock_of_a_bin.

    DATA(lt_stock) = mo_backend->read_stock( iv_warehouse = c_warehouse
                                             iv_bin       = `01-01-02` ).
    cl_abap_unit_assert=>assert_equals( act = lt_stock[ product = `P-200` ]-quantity
                                        exp = 120 ).
    cl_abap_unit_assert=>assert_equals( act = lt_stock[ product = `P-100` ]-quantity
                                        exp = 10 ).

  ENDMETHOD.

  METHOD new_document_counted.

    DATA(ls_result) = mo_backend->count( iv_warehouse = c_warehouse
                                         is_count     = VALUE #( bin       = `01-01-01`
                                                                 product   = `P-100`
                                                                 quantity  = 38
                                                                 procedure = `HL` ) ).
    cl_abap_unit_assert=>assert_false( ls_result-is_error ).
    cl_abap_unit_assert=>assert_not_initial( ls_result-document ).
    DATA(lt_item) = mo_backend->read_items( iv_warehouse = c_warehouse
                                            iv_bin       = `01-01-01` ).
    cl_abap_unit_assert=>assert_equals( act = lt_item[ doc_number = ls_result-document ]-status
                                        exp = zcerp_if_ewm_mob_pi_backend=>c_status-counted ).

  ENDMETHOD.

  METHOD zero_count_whole_bin.

    DATA(ls_result) = mo_backend->count( iv_warehouse = c_warehouse
                                         is_count     = VALUE #( bin       = `01-01-03`
                                                                 zero      = abap_true
                                                                 procedure = `HL` ) ).
    cl_abap_unit_assert=>assert_false( ls_result-is_error ).

  ENDMETHOD.

  METHOD no_procedure_nothing.

    DATA(ls_result) = mo_backend->count( iv_warehouse = c_warehouse
                                         is_count     = VALUE #( bin     = `01-01-01`
                                                                 product = `P-100`
                                                                 zero    = abap_true ) ).
    cl_abap_unit_assert=>assert_true( ls_result-is_error ).
    cl_abap_unit_assert=>assert_initial( mo_backend->read_items( iv_warehouse = c_warehouse
                                                                 iv_bin       = `01-01-01` ) ).

  ENDMETHOD.

ENDCLASS.
