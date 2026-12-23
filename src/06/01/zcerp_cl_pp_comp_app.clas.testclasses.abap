" The component check under ABAP Unit: the lines of a check from the
" components, the counting of a scan and the outcome of every line.

CLASS ltcl_check DEFINITION FINAL FOR TESTING RISK LEVEL HARMLESS DURATION SHORT.

  PRIVATE SECTION.

    METHODS components
      RETURNING
        VALUE(result) TYPE zcerp_if_pp_comp_source=>ty_t_component.

    METHODS init_adds_up    FOR TESTING RAISING cx_static_check.
    METHODS scan_counts     FOR TESTING RAISING cx_static_check.
    METHODS foreign_scanned FOR TESTING RAISING cx_static_check.

ENDCLASS.


CLASS ltcl_check IMPLEMENTATION.

  METHOD components.

    result = VALUE #( ( material = `R-300` quantity = 16 unit = `M` )
                      ( material = `C-200` quantity = 20 unit = `KG` )
                      ( material = `c-200` quantity = 10 unit = `KG` ) ).

  ENDMETHOD.

  METHOD init_adds_up.

    DATA(lt_result) = zcerp_cl_pp_comp_app=>results_init( components( ) ).
    cl_abap_unit_assert=>assert_equals( exp = 2
                                        act = lines( lt_result ) ).
    cl_abap_unit_assert=>assert_equals( exp = 30
                                        act = lt_result[ material = `C-200` ]-required ).
    cl_abap_unit_assert=>assert_equals( exp = zcerp_if_pp_comp_source=>c_result-open
                                        act = lt_result[ material = `R-300` ]-result ).

  ENDMETHOD.

  METHOD scan_counts.

    DATA(lt_result) = zcerp_cl_pp_comp_app=>results_init( components( ) ).

    zcerp_cl_pp_comp_app=>scan_apply( EXPORTING material     = ` r-300`
                                                quantity     = 10
                                      IMPORTING is_component = DATA(lv_hit)
                                      CHANGING  results      = lt_result ).
    cl_abap_unit_assert=>assert_true( lv_hit ).
    cl_abap_unit_assert=>assert_equals( exp = zcerp_if_pp_comp_source=>c_result-partial
                                        act = lt_result[ material = `R-300` ]-result ).

    zcerp_cl_pp_comp_app=>scan_apply( EXPORTING material = `R-300`
                                                quantity = 6
                                      CHANGING  results  = lt_result ).
    cl_abap_unit_assert=>assert_equals( exp = 16
                                        act = lt_result[ material = `R-300` ]-scanned ).
    cl_abap_unit_assert=>assert_equals( exp = zcerp_if_pp_comp_source=>c_result-complete
                                        act = lt_result[ material = `R-300` ]-result ).

  ENDMETHOD.

  METHOD foreign_scanned.

    DATA(lt_result) = zcerp_cl_pp_comp_app=>results_init( components( ) ).

    zcerp_cl_pp_comp_app=>scan_apply( EXPORTING material     = `P-200`
                                                quantity     = 1
                                      IMPORTING is_component = DATA(lv_hit)
                                      CHANGING  results      = lt_result ).
    cl_abap_unit_assert=>assert_false( lv_hit ).
    zcerp_cl_pp_comp_app=>scan_apply( EXPORTING material     = `P-200`
                                                quantity     = 2
                                      IMPORTING is_component = lv_hit
                                      CHANGING  results      = lt_result ).
    cl_abap_unit_assert=>assert_false( lv_hit ).
    cl_abap_unit_assert=>assert_equals( exp = 3
                                        act = lines( lt_result ) ).
    cl_abap_unit_assert=>assert_equals( exp = 3
                                        act = lt_result[ material = `P-200` ]-scanned ).
    cl_abap_unit_assert=>assert_equals( exp = zcerp_if_pp_comp_source=>c_result-foreign
                                        act = lt_result[ material = `P-200` ]-result ).

  ENDMETHOD.

ENDCLASS.
