" The live source of the component check under ABAP Unit, against the mock
" of business-api: the sample order 1000104 of plant 1000 with its
" components, an unknown order, and a check kept in the mock.

CLASS ltcl_mock DEFINITION FINAL FOR TESTING RISK LEVEL HARMLESS DURATION SHORT.

  PRIVATE SECTION.

    DATA mo_source TYPE REF TO zcerp_if_pp_comp_source.

    METHODS setup.
    METHODS order_with_components FOR TESTING RAISING cx_static_check.
    METHODS order_unknown         FOR TESTING RAISING cx_static_check.
    METHODS check_kept            FOR TESTING RAISING cx_static_check.

ENDCLASS.


CLASS ltcl_mock IMPLEMENTATION.

  METHOD setup.

    zabaputil_cl_bus_mock=>reset( ).
    mo_source = NEW zcerp_cl_pp_comp_source_live( ).

  ENDMETHOD.

  METHOD order_with_components.

    mo_source->order_read( EXPORTING order      = `1000104`
                           IMPORTING header     = DATA(ls_header)
                                     components = DATA(lt_component)
                                     messages   = DATA(lt_message) ).
    cl_abap_unit_assert=>assert_initial( lt_message ).
    cl_abap_unit_assert=>assert_equals( exp = `1000104`
                                        act = ls_header-order ).
    cl_abap_unit_assert=>assert_equals( exp = `S-400`
                                        act = ls_header-material ).
    cl_abap_unit_assert=>assert_equals( exp = 2
                                        act = lines( lt_component ) ).
    cl_abap_unit_assert=>assert_equals( exp = `C-200`
                                        act = lt_component[ 2 ]-material ).
    cl_abap_unit_assert=>assert_equals( exp = 30
                                        act = lt_component[ 2 ]-quantity ).
    cl_abap_unit_assert=>assert_not_initial( lt_component[ 2 ]-description ).

  ENDMETHOD.

  METHOD order_unknown.

    mo_source->order_read( EXPORTING order    = `4711`
                           IMPORTING messages = DATA(lt_message) ).
    cl_abap_unit_assert=>assert_not_initial( lt_message ).

  ENDMETHOD.

  METHOD check_kept.

    mo_source->check_save( EXPORTING order    = `1000104`
                                     results  = VALUE #( ( material = `R-300` required = 16 scanned = 16 unit = `M`
                                                           result = zcerp_if_pp_comp_source=>c_result-complete )
                                                         ( material = `P-200` scanned = 1
                                                           result = zcerp_if_pp_comp_source=>c_result-foreign ) )
                           IMPORTING is_error = DATA(lv_error) ).
    cl_abap_unit_assert=>assert_false( lv_error ).

    DATA(lt_check) = mo_source->checks_read( `1000104` ).
    cl_abap_unit_assert=>assert_equals( exp = 1
                                        act = lines( lt_check ) ).
    cl_abap_unit_assert=>assert_equals( exp = 2
                                        act = lines( lt_check[ 1 ]-results ) ).
    cl_abap_unit_assert=>assert_initial( mo_source->checks_read( `1000101` ) ).

    " nothing to keep
    mo_source->check_save( EXPORTING order    = `1000104`
                                     results  = VALUE #( )
                           IMPORTING is_error = lv_error ).
    cl_abap_unit_assert=>assert_true( lv_error ).

  ENDMETHOD.

ENDCLASS.
