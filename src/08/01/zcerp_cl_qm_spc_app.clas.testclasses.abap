" What the control chart shows, under ABAP Unit. The screen itself is run on
" the test backend, not here.

CLASS ltcl_app DEFINITION FINAL FOR TESTING RISK LEVEL HARMLESS DURATION SHORT.

  PRIVATE SECTION.

    METHODS rows   FOR TESTING RAISING cx_static_check.
    METHODS charts FOR TESTING RAISING cx_static_check.

ENDCLASS.


CLASS ltcl_app IMPLEMENTATION.

  METHOD rows.

    DATA(lt_row) = zcerp_cl_qm_spc_app=>point_rows(
        points   = VALUE #( ( lot = `1` created_on = '20261201' count = 5 mean = '19.9944' minimum = '19.993'
                              maximum = '19.996' decided = abap_true )
                            ( lot = `2` created_on = '20261208' count = 5 mean = '19.999' out_of_ctl = abap_true )
                            ( lot = `3` created_on = '20261215' count = 5 mean = '19.995' stdev = '0.0012'
                              rules = `2, 4` decided = abap_true ) )
        decimals = 3 ).

    cl_abap_unit_assert=>assert_equals( exp = `19,9944`
                                        act = lt_row[ 1 ]-mean ).
    cl_abap_unit_assert=>assert_equals( exp = `19,993 - 19,996`
                                        act = lt_row[ 1 ]-range ).
    cl_abap_unit_assert=>assert_equals( exp = `Success`
                                        act = lt_row[ 1 ]-status-state ).
    cl_abap_unit_assert=>assert_equals( exp = `Error`
                                        act = lt_row[ 2 ]-status-state ).
    cl_abap_unit_assert=>assert_equals( exp = `Warning`
                                        act = lt_row[ 3 ]-status-state ).
    cl_abap_unit_assert=>assert_equals( exp = `run after rule 2, 4`
                                        act = lt_row[ 3 ]-status-text ).
    cl_abap_unit_assert=>assert_equals( exp = `0,0012`
                                        act = lt_row[ 3 ]-stdev ).

  ENDMETHOD.

  METHOD charts.

    zcerp_cl_qm_spc_app=>charts_build(
      EXPORTING points  = VALUE #( ( lot = `1` batch = `B1` mean = 10 stdev = 1 )
                                   ( lot = `2` batch = `B2` mean = 12 stdev = 2 rules = `4` ) )
                stats   = VALUE #( center = 11 ucl = 14 lcl = 8 s_center = '1.5' s_ucl = 3 s_lcl = 0 )
                char    = VALUE #( master = `M` text = `D` unit = `MM` )
                chars   = VALUE #( ( lot = `1` char = `0010` master = `M` )
                                   ( lot = `2` char = `0010` master = `M` ) )
                results = VALUE #( ( lot = `1` char = `0010` value = 10 )
                                   ( lot = `2` char = `0010` value = 11 )
                                   ( lot = `2` char = `0010` value = 13 ) )
      IMPORTING control = DATA(ls_control)
                spread  = DATA(ls_spread)
                schart  = DATA(ls_schart) ).

    cl_abap_unit_assert=>assert_not_initial( ls_control ).
    cl_abap_unit_assert=>assert_not_initial( ls_spread ).
    cl_abap_unit_assert=>assert_equals( exp = 2
                                        act = lines( ls_schart-data-labels ) ).
    " the limits with the decimals of the characteristic, not rounded to two
    cl_abap_unit_assert=>assert_equals( exp = `UCL 3,00`
                                        act = ls_schart-options-plugins-annotation-annotations-shape2-label-content ).
    " the mean that breaks a run rule is orange
    cl_abap_unit_assert=>assert_equals( exp = zcerp_cl_qm_spc_app=>c_rule_color
                                        act = ls_control-data-datasets[ 1 ]-point_background_color_t[ 2 ] ).

  ENDMETHOD.

ENDCLASS.
