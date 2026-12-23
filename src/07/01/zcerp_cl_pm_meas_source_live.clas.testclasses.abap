" The live source of the reading round against the mock of business-api,
" under ABAP Unit: the equipment, its measuring points with their last
" reading, and a posted reading - by the same calls as on a system.

CLASS ltcl_mock DEFINITION FINAL FOR TESTING RISK LEVEL HARMLESS DURATION SHORT.

  PRIVATE SECTION.

    DATA mo_source TYPE REF TO zcerp_if_pm_meas_source.

    METHODS setup.

    METHODS equipment_scanned FOR TESTING RAISING cx_static_check.
    METHODS points_of_pump    FOR TESTING RAISING cx_static_check.
    METHODS reading_posted    FOR TESTING RAISING cx_static_check.
    METHODS counter_refused   FOR TESTING RAISING cx_static_check.
    METHODS texts_of_values   FOR TESTING RAISING cx_static_check.

ENDCLASS.


CLASS ltcl_mock IMPLEMENTATION.

  METHOD setup.

    zabaputil_cl_bus_mock=>reset( ).
    mo_source = NEW zcerp_cl_pm_meas_source_live( ).

  ENDMETHOD.

  METHOD equipment_scanned.

    mo_source->equipment_read( EXPORTING number    = `000000000010000101`
                               IMPORTING equipment = DATA(ls_equipment)
                                         messages  = DATA(lt_message) ).
    cl_abap_unit_assert=>assert_initial( lt_message ).
    cl_abap_unit_assert=>assert_equals( exp = `10000101`
                                        act = ls_equipment-equipment ).

    mo_source->equipment_read( EXPORTING number    = `4711`
                               IMPORTING equipment = ls_equipment
                                         messages  = lt_message ).
    cl_abap_unit_assert=>assert_initial( ls_equipment ).
    cl_abap_unit_assert=>assert_not_initial( lt_message ).

  ENDMETHOD.

  METHOD points_of_pump.

    mo_source->points_read( EXPORTING equipment = `10000101`
                            IMPORTING points    = DATA(lt_point)
                                      messages  = DATA(lt_message) ).
    cl_abap_unit_assert=>assert_initial( lt_message ).
    cl_abap_unit_assert=>assert_equals( exp = 3
                                        act = lines( lt_point ) ).

    DATA(ls_temp) = lt_point[ point = `2` ].
    cl_abap_unit_assert=>assert_equals( exp = `°C`
                                        act = ls_temp-unit_text ).
    cl_abap_unit_assert=>assert_true( ls_temp-has_max ).
    cl_abap_unit_assert=>assert_equals( exp = CONV zcerp_if_pm_meas_source=>ty_value( 80 )
                                        act = ls_temp-max ).
    cl_abap_unit_assert=>assert_equals( exp = CONV zcerp_if_pm_meas_source=>ty_value( 71 )
                                        act = ls_temp-last_value ).

    DATA(ls_hours) = lt_point[ point = `9` ].
    cl_abap_unit_assert=>assert_true( ls_hours-is_counter ).
    cl_abap_unit_assert=>assert_equals( exp = CONV zcerp_if_pm_meas_source=>ty_value( 32758 )
                                        act = ls_hours-last_value ).
    cl_abap_unit_assert=>assert_not_initial( ls_hours-last_date ).

  ENDMETHOD.

  METHOD reading_posted.

    mo_source->reading_post( EXPORTING point    = `9`
                                       value    = CONV #( '33102.5' )
                                       unit     = `H`
                             IMPORTING document = DATA(lv_document)
                                       is_error = DATA(lv_error)
                                       messages = DATA(lt_message) ).
    cl_abap_unit_assert=>assert_false( act = lv_error
                                       msg = concat_lines_of( lt_message ) ).
    cl_abap_unit_assert=>assert_not_initial( lv_document ).

    mo_source->points_read( EXPORTING equipment = `10000101`
                            IMPORTING points    = DATA(lt_point) ).
    DATA(ls_hours) = lt_point[ point = `9` ].
    cl_abap_unit_assert=>assert_equals( exp = CONV zcerp_if_pm_meas_source=>ty_value( '33102.5' )
                                        act = ls_hours-last_value ).
    cl_abap_unit_assert=>assert_equals( exp = mo_source->user( )
                                        act = ls_hours-last_by ).

  ENDMETHOD.

  METHOD counter_refused.

    mo_source->reading_post( EXPORTING point    = `9`
                                       value    = 100
                             IMPORTING document = DATA(lv_document)
                                       is_error = DATA(lv_error)
                                       messages = DATA(lt_message) ).
    cl_abap_unit_assert=>assert_true( lv_error ).
    cl_abap_unit_assert=>assert_initial( lv_document ).
    cl_abap_unit_assert=>assert_not_initial( lt_message ).

  ENDMETHOD.

  METHOD texts_of_values.

    cl_abap_unit_assert=>assert_equals( exp = `12,5`
                                        act = zcerp_cl_pm_meas_source_live=>value_text( value          = CONV #( '12.5' )
                                                                                        decimal_format = `` ) ).
    cl_abap_unit_assert=>assert_equals( exp = `-3.25`
                                        act = zcerp_cl_pm_meas_source_live=>value_text( value          = CONV #( '-3.25' )
                                                                                        decimal_format = `X` ) ).
    cl_abap_unit_assert=>assert_equals( exp = `mm/s`
                                        act = zcerp_cl_pm_meas_source_live=>unit_text( `MMS` ) ).
    cl_abap_unit_assert=>assert_equals( exp = `KWH`
                                        act = zcerp_cl_pm_meas_source_live=>unit_text( ` KWH ` ) ).

  ENDMETHOD.

ENDCLASS.
