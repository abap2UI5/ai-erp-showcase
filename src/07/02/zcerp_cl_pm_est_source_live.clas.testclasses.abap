" The live source of the counter estimates against the mock of
" business-api, under ABAP Unit: the counters of plant 1000 with their last
" reading, the history of one, and a posted estimate that is no base for
" the next one.

CLASS ltcl_mock DEFINITION FINAL FOR TESTING RISK LEVEL HARMLESS DURATION SHORT.

  PRIVATE SECTION.

    DATA mo_source TYPE REF TO zcerp_if_pm_est_source.

    METHODS setup.

    METHODS counters_of_plant FOR TESTING RAISING cx_static_check.
    METHODS history_of_pump   FOR TESTING RAISING cx_static_check.
    METHODS estimate_posted   FOR TESTING RAISING cx_static_check.

ENDCLASS.


CLASS ltcl_mock IMPLEMENTATION.

  METHOD setup.

    zabaputil_cl_bus_mock=>reset( ).
    mo_source = NEW zcerp_cl_pm_est_source_live( ).

  ENDMETHOD.

  METHOD counters_of_plant.

    mo_source->counters_read( IMPORTING counters = DATA(lt_counter)
                                        messages = DATA(lt_message) ).

    cl_abap_unit_assert=>assert_initial( lt_message ).
    " operating hours of K-201, P-101, P-102 and the belt of F-301
    cl_abap_unit_assert=>assert_equals( exp = 4
                                        act = lines( lt_counter ) ).
    DATA(ls_pump) = lt_counter[ point = `9` ].
    cl_abap_unit_assert=>assert_equals( exp = `10000101`
                                        act = ls_pump-equipment ).
    cl_abap_unit_assert=>assert_equals( exp = `Centrifugal pump P-101`
                                        act = ls_pump-equipment_text ).
    cl_abap_unit_assert=>assert_equals( exp = `h`
                                        act = ls_pump-unit_text ).
    cl_abap_unit_assert=>assert_equals( exp = CONV d( '20261103' )
                                        act = ls_pump-last_date ).
    cl_abap_unit_assert=>assert_equals( exp = CONV zcerp_cl_pm_est_calc=>ty_value( 32758 )
                                        act = ls_pump-last_value ).

  ENDMETHOD.

  METHOD history_of_pump.

    mo_source->readings_read( EXPORTING point    = `9`
                                        from     = '20261001'
                              IMPORTING readings = DATA(lt_reading)
                                        messages = DATA(lt_message) ).
    cl_abap_unit_assert=>assert_initial( lt_message ).
    " weekly from 06.10. to 03.11.
    cl_abap_unit_assert=>assert_equals( exp = 5
                                        act = lines( lt_reading ) ).
    cl_abap_unit_assert=>assert_equals( exp = CONV d( '20261006' )
                                        act = lt_reading[ 1 ]-date ).
    cl_abap_unit_assert=>assert_equals( exp = CONV zcerp_cl_pm_est_calc=>ty_value( 32758 )
                                        act = lt_reading[ 5 ]-value ).

  ENDMETHOD.

  METHOD estimate_posted.

    mo_source->estimate_post( EXPORTING point    = `9`
                                        value    = 33500
                                        unit     = `H`
                                        date     = '20261204'
                              IMPORTING document = DATA(lv_document)
                                        is_error = DATA(lv_error)
                                        messages = DATA(lt_message) ).
    cl_abap_unit_assert=>assert_false( act = lv_error
                                       msg = concat_lines_of( lt_message ) ).
    cl_abap_unit_assert=>assert_not_initial( lv_document ).

    " the last reading now, but no base of the history
    mo_source->counters_read( IMPORTING counters = DATA(lt_counter) ).
    cl_abap_unit_assert=>assert_equals( exp = CONV d( '20261204' )
                                        act = lt_counter[ point = `9` ]-last_date ).
    mo_source->readings_read( EXPORTING point    = `9`
                                        from     = '20261001'
                              IMPORTING readings = DATA(lt_reading) ).
    cl_abap_unit_assert=>assert_equals( exp = 5
                                        act = lines( lt_reading ) ).

  ENDMETHOD.

ENDCLASS.
