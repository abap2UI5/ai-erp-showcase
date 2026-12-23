" The statistics of the control chart under ABAP Unit: by hand on a few
" values, and on the sample lots of business-api, where the tenth lot of the
" shaft drifts out of the control limits.

CLASS ltcl_spc DEFINITION FINAL FOR TESTING RISK LEVEL HARMLESS DURATION SHORT.

  PRIVATE SECTION.

    METHODS points_by_lot    FOR TESTING RAISING cx_static_check.
    METHODS limits_by_hand   FOR TESTING RAISING cx_static_check.
    METHODS summary_of_lot   FOR TESTING RAISING cx_static_check.
    METHODS sample_lots      FOR TESTING RAISING cx_static_check.
    METHODS stdev_by_lot     FOR TESTING RAISING cx_static_check.
    METHODS s_chart_limits   FOR TESTING RAISING cx_static_check.
    METHODS rule_run_of_8    FOR TESTING RAISING cx_static_check.
    METHODS rule_2_of_3      FOR TESTING RAISING cx_static_check.
    METHODS rule_4_of_5      FOR TESTING RAISING cx_static_check.
    METHODS frozen_limits    FOR TESTING RAISING cx_static_check.
    METHODS frozen_kept      FOR TESTING RAISING cx_static_check.

    "! Points with these means, all decided
    METHODS points_of
      IMPORTING
        means         TYPE z2ui5_cl_cci_chartjs_cfg=>ty_t_value
      RETURNING
        VALUE(result) TYPE zcerp_cl_qm_spc=>ty_t_point.

ENDCLASS.


CLASS ltcl_spc IMPLEMENTATION.

  METHOD points_by_lot.

    DATA(lt_point) = zcerp_cl_qm_spc=>points(
        lots    = VALUE #( ( lot = `2` batch = `B2` created_on = '20261202' )
                           ( lot = `1` batch = `B1` created_on = '20261201' decided = abap_true )
                           ( lot = `3` batch = `B3` created_on = '20261203' ) )
        chars   = VALUE #( ( lot = `1` char = `0010` master = `M` lower = 9 upper = 11 )
                           ( lot = `2` char = `0010` master = `M` lower = 9 upper = 11 )
                           ( lot = `3` char = `0010` master = `M` lower = 9 upper = 11 ) )
        results = VALUE #( ( lot = `1` char = `0010` sample = 1 value = 10 )
                           ( lot = `1` char = `0010` sample = 2 value = 11 )
                           ( lot = `2` char = `0010` sample = 1 value = '11.5' )
                           ( lot = `2` char = `0010` sample = 2 value = '9.5' ) )
        master  = `M` ).

    " lot 3 has nothing measured; the oldest first
    cl_abap_unit_assert=>assert_equals( exp = 2
                                        act = lines( lt_point ) ).
    cl_abap_unit_assert=>assert_equals( exp = `1`
                                        act = lt_point[ 1 ]-lot ).
    cl_abap_unit_assert=>assert_equals( exp = '10.5'
                                        act = lt_point[ 1 ]-mean ).
    cl_abap_unit_assert=>assert_false( lt_point[ 1 ]-out_of_tol ).
    cl_abap_unit_assert=>assert_true( lt_point[ 2 ]-out_of_tol ).
    cl_abap_unit_assert=>assert_equals( exp = '9.5'
                                        act = lt_point[ 2 ]-minimum ).

  ENDMETHOD.

  METHOD limits_by_hand.

    DATA(ls_char) = VALUE zcerp_if_qm_lot_source=>ty_s_char( lot = `1` char = `0010` master = `M` lower = 4 upper = 16 ).
    DATA(lt_point) = VALUE zcerp_cl_qm_spc=>ty_t_point( ( lot = `1` mean = 9 decided = abap_true )
                                                        ( lot = `2` mean = 11 decided = abap_true )
                                                        ( lot = `3` mean = 20 ) ).
    DATA(ls_stats) = zcerp_cl_qm_spc=>evaluate(
        EXPORTING char    = ls_char
                  chars   = VALUE #( ( ls_char )
                                     ( lot = `2` char = `0010` master = `M` ) )
                  results = VALUE #( ( lot = `1` char = `0010` value = 9 )
                                     ( lot = `1` char = `0010` value = 11 )
                                     ( lot = `2` char = `0010` value = 9 )
                                     ( lot = `2` char = `0010` value = 11 )
                                     ( lot = `3` char = `0010` value = 50 ) )
        CHANGING  points  = lt_point ).

    " the limits come from the two decided lots: mean 10, sigma of 9 and 11
    cl_abap_unit_assert=>assert_equals( exp = 2
                                        act = ls_stats-history ).
    cl_abap_unit_assert=>assert_equals( exp = 10
                                        act = ls_stats-center ).
    cl_abap_unit_assert=>assert_true( lt_point[ 3 ]-out_of_ctl ).
    cl_abap_unit_assert=>assert_false( lt_point[ 1 ]-out_of_ctl ).
    cl_abap_unit_assert=>assert_equals( exp = 1
                                        act = ls_stats-out_count ).
    " single values 9, 11, 9, 11: mean 10, s = 1.1547; Cp = 12 / 6.9282
    cl_abap_unit_assert=>assert_equals( exp = 10
                                        act = ls_stats-mean ).
    cl_abap_unit_assert=>assert_number_between( lower  = '1.73'
                                                upper  = '1.74'
                                                number = ls_stats-cp ).
    cl_abap_unit_assert=>assert_equals( exp = ls_stats-cp
                                        act = ls_stats-cpk ).

  ENDMETHOD.

  METHOD summary_of_lot.

    DATA(lt_sum) = zcerp_cl_qm_spc=>summary(
        lot     = `1`
        chars   = VALUE #( ( lot = `1` char = `0010` text = `D` lower = 9 upper = 11 sample_size = 3 )
                           ( lot = `1` char = `0020` text = `L` lower = 0 upper = 1 sample_size = 3 ) )
        results = VALUE #( ( lot = `1` char = `0010` sample = 1 value = 10 )
                           ( lot = `1` char = `0010` sample = 2 value = 12 ) ) ).

    cl_abap_unit_assert=>assert_equals( exp = 2
                                        act = lines( lt_sum ) ).
    cl_abap_unit_assert=>assert_equals( exp = 2
                                        act = lt_sum[ 1 ]-count ).
    cl_abap_unit_assert=>assert_equals( exp = 11
                                        act = lt_sum[ 1 ]-mean ).
    cl_abap_unit_assert=>assert_equals( exp = 1
                                        act = lt_sum[ 1 ]-rejected ).
    cl_abap_unit_assert=>assert_equals( exp = 0
                                        act = lt_sum[ 2 ]-count ).

  ENDMETHOD.

  METHOD sample_lots.

    zabaputil_cl_bus_mock=>reset( ).
    DATA(lo_source) = CAST zcerp_if_qm_lot_source( NEW zcerp_cl_qm_lot_source_live( ) ).
    lo_source->lots_read( EXPORTING filter = VALUE #( material = VALUE #( ( sign = `I` option = `EQ` low = `SHAFT-20` ) ) )
                          IMPORTING lots   = DATA(lt_lot) ).
    lo_source->results_read( EXPORTING lots    = VALUE #( FOR ls_lot IN lt_lot ( ls_lot-lot ) )
                             IMPORTING chars   = DATA(lt_char)
                                       results = DATA(lt_result) ).

    DATA(lt_point) = zcerp_cl_qm_spc=>points( lots    = lt_lot
                                              chars   = lt_char
                                              results = lt_result
                                              master  = `QM-D20` ).
    DATA(ls_stats) = zcerp_cl_qm_spc=>evaluate( EXPORTING char    = lt_char[ master = `QM-D20` ]
                                                          chars   = lt_char
                                                          results = lt_result
                                                CHANGING  points  = lt_point ).

    " eleven lots measured, nine of them decided
    cl_abap_unit_assert=>assert_equals( exp = 11
                                        act = lines( lt_point ) ).
    cl_abap_unit_assert=>assert_equals( exp = 9
                                        act = ls_stats-history ).
    " the tenth drifts out
    cl_abap_unit_assert=>assert_true( lt_point[ 10 ]-out_of_ctl ).
    cl_abap_unit_assert=>assert_equals( exp = 1
                                        act = ls_stats-out_count ).
    cl_abap_unit_assert=>assert_true( xsdbool( ls_stats-cpk > 1 ) ).

  ENDMETHOD.

  METHOD points_of.

    LOOP AT means INTO DATA(lv_mean).
      INSERT VALUE #( lot = |{ sy-tabix }| mean = lv_mean decided = abap_true count = 1 ) INTO TABLE result.
    ENDLOOP.

  ENDMETHOD.

  METHOD stdev_by_lot.

    DATA(lt_point) = zcerp_cl_qm_spc=>points(
        lots    = VALUE #( ( lot = `1` created_on = '20261201' ) )
        chars   = VALUE #( ( lot = `1` char = `0010` master = `M` lower = 0 upper = 100 ) )
        results = VALUE #( ( lot = `1` char = `0010` sample = 1 value = 2 )
                           ( lot = `1` char = `0010` sample = 2 value = 4 )
                           ( lot = `1` char = `0010` sample = 3 value = 6 ) )
        master  = `M` ).

    " mean 4, s = sqrt( ( 4 + 0 + 4 ) / 2 ) = 2
    cl_abap_unit_assert=>assert_equals( exp = 2
                                        act = lt_point[ 1 ]-stdev ).

  ENDMETHOD.

  METHOD s_chart_limits.

    DATA(ls_char) = VALUE zcerp_if_qm_lot_source=>ty_s_char( lot = `1` char = `0010` master = `M` lower = 0 upper = 20 ).
    " samples of five: B3 = 0, B4 = 2.089
    DATA(lt_point) = VALUE zcerp_cl_qm_spc=>ty_t_point( ( lot = `1` mean = 10 count = 5 stdev = 1 decided = abap_true )
                                                        ( lot = `2` mean = 10 count = 5 stdev = 3 decided = abap_true )
                                                        ( lot = `3` mean = 10 count = 5 stdev = 5 ) ).
    DATA(ls_stats) = zcerp_cl_qm_spc=>evaluate( EXPORTING char    = ls_char
                                                          chars   = VALUE #( ( ls_char ) )
                                                          results = VALUE #( )
                                                CHANGING  points  = lt_point ).

    cl_abap_unit_assert=>assert_equals( exp = 2
                                        act = ls_stats-s_center ).
    cl_abap_unit_assert=>assert_equals( exp = 0
                                        act = ls_stats-s_lcl ).
    cl_abap_unit_assert=>assert_true( xsdbool( ls_stats-s_ucl > '4.17' AND ls_stats-s_ucl < '4.18' ) ).
    cl_abap_unit_assert=>assert_true( lt_point[ 3 ]-out_of_s ).
    cl_abap_unit_assert=>assert_equals( exp = 1
                                        act = ls_stats-s_out_count ).

  ENDMETHOD.

  METHOD rule_run_of_8.

    " centre 10, sigma 1: eight in a row above the line, none beyond 3 sigma
    DATA(lt_point) = points_of( VALUE #( ( '10.5' ) ( '10.2' ) ( '10.4' ) ( '10.1' )
                                         ( '10.3' ) ( '10.6' ) ( '10.2' ) ( '10.4' ) ( '9.5' ) ) ).
    DATA(lv_count) = zcerp_cl_qm_spc=>run_rules( EXPORTING center = 10
                                                           sigma  = 1
                                                 CHANGING  points = lt_point ).

    cl_abap_unit_assert=>assert_equals( exp = 1
                                        act = lv_count ).
    cl_abap_unit_assert=>assert_equals( exp = `4`
                                        act = lt_point[ 8 ]-rules ).
    cl_abap_unit_assert=>assert_initial( lt_point[ 7 ]-rules ).

  ENDMETHOD.

  METHOD rule_2_of_3.

    DATA(lt_point) = points_of( VALUE #( ( '7.5' ) ( '10' ) ( '7.8' ) ( '12.5' ) ) ).
    zcerp_cl_qm_spc=>run_rules( EXPORTING center = 10
                                          sigma  = 1
                                CHANGING  points = lt_point ).

    " two of three below two sigma; the fourth is above - another side
    cl_abap_unit_assert=>assert_equals( exp = `2`
                                        act = lt_point[ 3 ]-rules ).
    cl_abap_unit_assert=>assert_initial( lt_point[ 4 ]-rules ).

  ENDMETHOD.

  METHOD rule_4_of_5.

    DATA(lt_point) = points_of( VALUE #( ( '11.5' ) ( '11.2' ) ( '9' ) ( '11.4' ) ( '11.1' ) ) ).
    zcerp_cl_qm_spc=>run_rules( EXPORTING center = 10
                                          sigma  = 1
                                CHANGING  points = lt_point ).

    cl_abap_unit_assert=>assert_equals( exp = `3`
                                        act = lt_point[ 5 ]-rules ).

  ENDMETHOD.

  METHOD frozen_limits.

    DATA(ls_char) = VALUE zcerp_if_qm_lot_source=>ty_s_char( lot = `1` char = `0010` master = `M` lower = 0 upper = 20 ).
    DATA(lt_point) = VALUE zcerp_cl_qm_spc=>ty_t_point( ( lot = `1` mean = 9 decided = abap_true )
                                                        ( lot = `2` mean = 11 decided = abap_true )
                                                        ( lot = `3` mean = '10.8' ) ).
    " computed, 10.8 is inside; frozen narrower, every lot is outside
    DATA(ls_stats) = zcerp_cl_qm_spc=>evaluate( EXPORTING char    = ls_char
                                                          chars   = VALUE #( ( ls_char ) )
                                                          results = VALUE #( )
                                                          frozen  = VALUE #( center = 10 ucl = '10.6' lcl = '9.4'
                                                                             s_center = 1 s_ucl = 2 )
                                                CHANGING  points  = lt_point ).

    cl_abap_unit_assert=>assert_true( ls_stats-frozen ).
    cl_abap_unit_assert=>assert_equals( exp = '10.6'
                                        act = ls_stats-ucl ).
    cl_abap_unit_assert=>assert_true( lt_point[ 3 ]-out_of_ctl ).
    cl_abap_unit_assert=>assert_equals( exp = 3
                                        act = ls_stats-out_count ).

  ENDMETHOD.

  METHOD frozen_kept.

    " on the sample data the frozen limits are kept in the mock
    DATA(lo_source) = CAST zcerp_if_qm_lot_source( NEW zcerp_cl_qm_lot_source_live( ) ).

    lo_source->limits_save( EXPORTING limits   = VALUE #( plant = `1000` material = `shaft-20` master = `QM-D20`
                                                          center = 20 ucl = 21 lcl = 19 )
                            IMPORTING is_error = DATA(lv_error) ).
    cl_abap_unit_assert=>assert_false( lv_error ).
    lo_source->limits_read( EXPORTING plant    = `1000`
                                      material = `SHAFT-20`
                                      master   = `QM-D20`
                            IMPORTING limits   = DATA(ls_limits) ).
    cl_abap_unit_assert=>assert_equals( exp = 21
                                        act = ls_limits-ucl ).
    cl_abap_unit_assert=>assert_not_initial( ls_limits-frozen_on ).

    lo_source->limits_delete( EXPORTING plant    = `1000`
                                        material = `SHAFT-20`
                                        master   = `QM-D20` ).
    lo_source->limits_read( EXPORTING plant    = `1000`
                                      material = `SHAFT-20`
                                      master   = `QM-D20`
                            IMPORTING limits   = ls_limits ).
    cl_abap_unit_assert=>assert_initial( ls_limits ).

    " nothing to freeze without limits
    lo_source->limits_save( EXPORTING limits   = VALUE #( plant = `1000` material = `SHAFT-20` master = `QM-D20` )
                            IMPORTING is_error = lv_error ).
    cl_abap_unit_assert=>assert_true( lv_error ).

  ENDMETHOD.

ENDCLASS.
