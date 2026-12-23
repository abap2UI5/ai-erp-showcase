" The estimate of a counter reading under ABAP Unit: the use per day of the
" history, the cases without an estimate, and which counters miss their
" reading.

CLASS ltcl_calc DEFINITION FINAL FOR TESTING RISK LEVEL HARMLESS DURATION SHORT.

  PRIVATE SECTION.

    METHODS weekly_readings    FOR TESTING RAISING cx_static_check.
    METHODS rounded_decimals   FOR TESTING RAISING cx_static_check.
    METHODS too_few_readings   FOR TESTING RAISING cx_static_check.
    METHODS counter_went_down  FOR TESTING RAISING cx_static_check.
    METHODS read_on_key_date   FOR TESTING RAISING cx_static_check.
    METHODS missing_readings   FOR TESTING RAISING cx_static_check.

ENDCLASS.


CLASS ltcl_calc IMPLEMENTATION.

  METHOD weekly_readings.

    " 140 hours a week: 20 a day; read last on 03.11., key date 04.12.
    DATA(ls_estimate) = zcerp_cl_pm_est_calc=>estimate(
        readings = VALUE #( ( date = '20261103' value = 32420 )
                            ( date = '20261013' value = 32000 )
                            ( date = '20261020' value = 32140 )
                            ( date = '20261027' value = 32280 )
                            ( date = '20261210' value = 99999 ) )
        date     = '20261204' ).

    cl_abap_unit_assert=>assert_true( ls_estimate-is_possible ).
    cl_abap_unit_assert=>assert_equals( exp = CONV zcerp_cl_pm_est_calc=>ty_value( 20 )
                                        act = ls_estimate-per_day ).
    cl_abap_unit_assert=>assert_equals( exp = 31
                                        act = ls_estimate-days ).
    cl_abap_unit_assert=>assert_equals( exp = CONV zcerp_cl_pm_est_calc=>ty_value( 33040 )
                                        act = ls_estimate-value ).
    " the reading after the key date is not part of the history
    cl_abap_unit_assert=>assert_equals( exp = 4
                                        act = ls_estimate-base_count ).
    cl_abap_unit_assert=>assert_equals( exp = CONV d( '20261013' )
                                        act = ls_estimate-base_from ).
    cl_abap_unit_assert=>assert_equals( exp = CONV d( '20261103' )
                                        act = ls_estimate-base_to ).

  ENDMETHOD.

  METHOD rounded_decimals.

    " 10 in 3 days: 3.3333 a day, 4 days on
    DATA(lt_reading) = VALUE zcerp_cl_pm_est_calc=>ty_t_reading( ( date = '20261101' value = 100 )
                                                                 ( date = '20261104' value = 110 ) ).
    cl_abap_unit_assert=>assert_equals( exp = CONV zcerp_cl_pm_est_calc=>ty_value( 123 )
                                        act = zcerp_cl_pm_est_calc=>estimate( readings = lt_reading
                                                                              date     = '20261108' )-value ).
    cl_abap_unit_assert=>assert_equals( exp = CONV zcerp_cl_pm_est_calc=>ty_value( '123.3' )
                                        act = zcerp_cl_pm_est_calc=>estimate( readings = lt_reading
                                                                              date     = '20261108'
                                                                              decimals = 1 )-value ).

  ENDMETHOD.

  METHOD too_few_readings.

    DATA(ls_estimate) = zcerp_cl_pm_est_calc=>estimate( readings = VALUE #( ( date = '20261101' value = 100 ) )
                                                        date     = '20261204' ).
    cl_abap_unit_assert=>assert_false( ls_estimate-is_possible ).
    cl_abap_unit_assert=>assert_not_initial( ls_estimate-reason ).

    ls_estimate = zcerp_cl_pm_est_calc=>estimate( readings = VALUE #( ( date = '20261101' value = 100 )
                                                                      ( date = '20261101' value = 105 ) )
                                                  date     = '20261204' ).
    cl_abap_unit_assert=>assert_false( ls_estimate-is_possible ).

    ls_estimate = zcerp_cl_pm_est_calc=>estimate( readings = VALUE #( )
                                                  date     = '20261204' ).
    cl_abap_unit_assert=>assert_false( ls_estimate-is_possible ).

  ENDMETHOD.

  METHOD counter_went_down.

    DATA(ls_estimate) = zcerp_cl_pm_est_calc=>estimate( readings = VALUE #( ( date = '20261001' value = 5000 )
                                                                            ( date = '20261008' value = 5100 )
                                                                            ( date = '20261015' value = 20 ) )
                                                        date     = '20261204' ).
    cl_abap_unit_assert=>assert_false( ls_estimate-is_possible ).
    cl_abap_unit_assert=>assert_char_cp( exp = `*went down on 15.10.2026*`
                                         act = ls_estimate-reason ).

  ENDMETHOD.

  METHOD read_on_key_date.

    DATA(ls_estimate) = zcerp_cl_pm_est_calc=>estimate( readings = VALUE #( ( date = '20261101' value = 100 )
                                                                            ( date = '20261204' value = 200 ) )
                                                        date     = '20261204' ).
    cl_abap_unit_assert=>assert_false( ls_estimate-is_possible ).
    cl_abap_unit_assert=>assert_equals( exp = 0
                                        act = ls_estimate-days ).

  ENDMETHOD.

  METHOD missing_readings.

    cl_abap_unit_assert=>assert_true( zcerp_cl_pm_est_calc=>is_missing( last_date = '20261103'
                                                                        date      = '20261204'
                                                                        days      = 14 ) ).
    cl_abap_unit_assert=>assert_false( zcerp_cl_pm_est_calc=>is_missing( last_date = '20261124'
                                                                         date      = '20261204'
                                                                         days      = 14 ) ).
    cl_abap_unit_assert=>assert_true( zcerp_cl_pm_est_calc=>is_missing( last_date = '00000000'
                                                                        date      = '20261204'
                                                                        days      = 14 ) ).
    " exactly 14 days ago: outside the 14 days up to the key date
    cl_abap_unit_assert=>assert_true( zcerp_cl_pm_est_calc=>is_missing( last_date = '20261120'
                                                                        date      = '20261204'
                                                                        days      = 14 ) ).

  ENDMETHOD.

ENDCLASS.
