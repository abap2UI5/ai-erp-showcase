CLASS ltcl_util DEFINITION FINAL
  FOR TESTING RISK LEVEL HARMLESS DURATION SHORT.

  PRIVATE SECTION.

    METHODS setup.
    METHODS bin_alone_finds_its_type FOR TESTING RAISING cx_static_check.
    METHODS bin_with_type FOR TESTING RAISING cx_static_check.
    METHODS bin_unknown FOR TESTING RAISING cx_static_check.
    METHODS quantities FOR TESTING RAISING cx_static_check.

ENDCLASS.


CLASS ltcl_util IMPLEMENTATION.

  METHOD setup.

    zabaputil_cl_bus_mock=>reset( ).

  ENDMETHOD.

  METHOD bin_alone_finds_its_type.

    DATA(ls_bin) = zcerp_cl_wm_mob_util=>bin_find( iv_warehouse = `100`
                                                   iv_bin       = `02-01-04` ).
    cl_abap_unit_assert=>assert_equals( exp = `002`
                                        act = ls_bin-type ).
    cl_abap_unit_assert=>assert_equals( exp = `02-01-04`
                                        act = ls_bin-bin ).

  ENDMETHOD.

  METHOD bin_with_type.

    DATA(ls_bin) = zcerp_cl_wm_mob_util=>bin_find( iv_warehouse = `100`
                                                   iv_bin       = `100/supply-01` ).
    cl_abap_unit_assert=>assert_equals( exp = `100`
                                        act = ls_bin-type ).
    cl_abap_unit_assert=>assert_equals( exp = `SUPPLY-01`
                                        act = ls_bin-bin ).

  ENDMETHOD.

  METHOD bin_unknown.

    TRY.
        zcerp_cl_wm_mob_util=>bin_find( iv_warehouse = `100`
                                        iv_bin       = `001/02-01-04` ).
        cl_abap_unit_assert=>fail( `a bin of another storage type` ).
      CATCH z2ui5_cx_mob_error.
    ENDTRY.

  ENDMETHOD.

  METHOD quantities.

    cl_abap_unit_assert=>assert_equals( exp = `12.5`
                                        act = zcerp_cl_wm_mob_util=>quantity_text( zcerp_cl_wm_mob_util=>quantity( `12,50` ) ) ).
    cl_abap_unit_assert=>assert_equals( exp = `80`
                                        act = zcerp_cl_wm_mob_util=>quantity_text( zcerp_cl_wm_mob_util=>quantity( `80` ) ) ).
    cl_abap_unit_assert=>assert_equals( exp = `00000000001000000003`
                                        act = zcerp_cl_wm_mob_util=>su_number( `1000000003` ) ).
    TRY.
        zcerp_cl_wm_mob_util=>quantity( `ten` ).
        cl_abap_unit_assert=>fail( `not a quantity` ).
      CATCH z2ui5_cx_mob_error.
    ENDTRY.

  ENDMETHOD.

ENDCLASS.
