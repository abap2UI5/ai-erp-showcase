" The live source of the equipment app against the mock of business-api,
" under ABAP Unit: the structure of plant 1000, the pump P-101 with its
" measuring points and notifications, and the readings of a point - by the
" same calls as on a system.

CLASS ltcl_mock DEFINITION FINAL FOR TESTING RISK LEVEL HARMLESS DURATION SHORT.

  PRIVATE SECTION.

    DATA mo_source TYPE REF TO zcerp_if_pm_equi_source.

    METHODS setup.

    METHODS structure_of_plant  FOR TESTING RAISING cx_static_check.
    METHODS structure_no_plant  FOR TESTING RAISING cx_static_check.
    METHODS pump_with_points    FOR TESTING RAISING cx_static_check.
    METHODS unknown_equipment   FOR TESTING RAISING cx_static_check.
    METHODS readings_of_point   FOR TESTING RAISING cx_static_check.
    METHODS readings_of_counter FOR TESTING RAISING cx_static_check.

ENDCLASS.


CLASS ltcl_mock IMPLEMENTATION.

  METHOD setup.

    zabaputil_cl_bus_mock=>reset( ).
    mo_source = NEW zcerp_cl_pm_equi_source_live( ).

  ENDMETHOD.

  METHOD structure_of_plant.

    mo_source->structure_read( EXPORTING plant    = `1000`
                               IMPORTING objects  = DATA(lt_object)
                                         messages = DATA(lt_message) ).

    cl_abap_unit_assert=>assert_initial( lt_message ).
    cl_abap_unit_assert=>assert_equals( exp = 16
                                        act = lines( lt_object ) ).

    DATA(ls_top) = lt_object[ key = `1000` ].
    cl_abap_unit_assert=>assert_equals( exp = zcerp_if_pm_equi_source=>c_kind-funct_loc
                                        act = ls_top-kind ).
    cl_abap_unit_assert=>assert_initial( ls_top-parent ).

    " the pump at its location, the motor below the pump
    DATA(ls_pump) = lt_object[ key = `10000101` ].
    cl_abap_unit_assert=>assert_equals( exp = zcerp_if_pm_equi_source=>c_kind-equipment
                                        act = ls_pump-kind ).
    cl_abap_unit_assert=>assert_equals( exp = `1000-CW-PU1`
                                        act = ls_pump-parent ).
    cl_abap_unit_assert=>assert_equals( exp = `PUMP`
                                        act = ls_pump-type ).
    cl_abap_unit_assert=>assert_equals( exp = `10000101`
                                        act = lt_object[ key = `10000102` ]-parent ).

    " two open notifications, the higher with priority 1
    cl_abap_unit_assert=>assert_equals( exp = 2
                                        act = ls_pump-open_notifs ).
    cl_abap_unit_assert=>assert_equals( exp = `1`
                                        act = ls_pump-priority ).
    cl_abap_unit_assert=>assert_equals( exp = 0
                                        act = lt_object[ key = `10000102` ]-open_notifs ).

  ENDMETHOD.

  METHOD structure_no_plant.

    mo_source->structure_read( EXPORTING plant    = ``
                               IMPORTING objects  = DATA(lt_object)
                                         messages = DATA(lt_message) ).

    cl_abap_unit_assert=>assert_initial( lt_object ).
    cl_abap_unit_assert=>assert_not_initial( lt_message ).

    mo_source->structure_read( EXPORTING plant    = `9999`
                               IMPORTING objects  = lt_object ).
    cl_abap_unit_assert=>assert_initial( lt_object ).

  ENDMETHOD.

  METHOD pump_with_points.

    mo_source->equipment_read( EXPORTING equipment = `10000101`
                               IMPORTING header    = DATA(ls_header)
                                         points    = DATA(lt_point)
                                         notifs    = DATA(lt_notif)
                                         messages  = DATA(lt_message) ).

    cl_abap_unit_assert=>assert_initial( lt_message ).
    cl_abap_unit_assert=>assert_equals( exp = `10000101`
                                        act = ls_header-equipment ).
    cl_abap_unit_assert=>assert_equals( exp = `PUMP`
                                        act = ls_header-type ).
    cl_abap_unit_assert=>assert_equals( exp = `1000-CW-PU1`
                                        act = ls_header-funct_loc ).
    cl_abap_unit_assert=>assert_not_initial( ls_header-text ).

    " vibration with its range, bearing temperature and the operating hours
    " counter, with their last reading
    cl_abap_unit_assert=>assert_equals( exp = 3
                                        act = lines( lt_point ) ).
    DATA(ls_point) = lt_point[ point = `1` ].
    cl_abap_unit_assert=>assert_equals( exp = abap_true
                                        act = ls_point-has_max ).
    cl_abap_unit_assert=>assert_equals( exp = CONV zcerp_if_pm_equi_source=>ty_value( '7.1' )
                                        act = ls_point-max ).
    cl_abap_unit_assert=>assert_equals( exp = CONV zcerp_if_pm_equi_source=>ty_value( '7.6' )
                                        act = ls_point-last_value ).
    cl_abap_unit_assert=>assert_initial( ls_point-is_counter ).

    " the open notification on the pump housing is among them
    DATA(ls_notif) = lt_notif[ notif = `10000002` ].
    cl_abap_unit_assert=>assert_equals( exp = `0020`
                                        act = ls_notif-part_code ).
    cl_abap_unit_assert=>assert_initial( ls_notif-completed ).
    LOOP AT lt_notif INTO ls_notif FROM 2.
      cl_abap_unit_assert=>assert_true( xsdbool( ls_notif-date <= lt_notif[ sy-tabix - 1 ]-date ) ).
    ENDLOOP.

  ENDMETHOD.

  METHOD unknown_equipment.

    mo_source->equipment_read( EXPORTING equipment = `99999999`
                               IMPORTING header    = DATA(ls_header)
                                         messages  = DATA(lt_message) ).

    cl_abap_unit_assert=>assert_initial( ls_header ).
    cl_abap_unit_assert=>assert_not_initial( lt_message ).

  ENDMETHOD.

  METHOD readings_of_point.

    mo_source->readings_read( EXPORTING point    = `1`
                                        from     = '20260101'
                              IMPORTING readings = DATA(lt_reading)
                                        messages = DATA(lt_message) ).

    cl_abap_unit_assert=>assert_initial( lt_message ).
    cl_abap_unit_assert=>assert_equals( exp = 13
                                        act = lines( lt_reading ) ).
    cl_abap_unit_assert=>assert_equals( exp = CONV zcerp_if_pm_equi_source=>ty_value( '7.6' )
                                        act = lt_reading[ lines( lt_reading ) ]-value ).
    LOOP AT lt_reading INTO DATA(ls_reading) FROM 2.
      cl_abap_unit_assert=>assert_true( xsdbool( ls_reading-date > lt_reading[ sy-tabix - 1 ]-date ) ).
    ENDLOOP.

    mo_source->readings_read( EXPORTING point    = `999`
                                        from     = '20260101'
                              IMPORTING readings = lt_reading
                                        messages = lt_message ).
    cl_abap_unit_assert=>assert_initial( lt_reading ).
    cl_abap_unit_assert=>assert_not_initial( lt_message ).

  ENDMETHOD.

  METHOD readings_of_counter.

    " the operating hours: what ran between two readings
    mo_source->readings_read( EXPORTING point    = `6`
                                        from     = '20260101'
                              IMPORTING readings = DATA(lt_reading) ).

    cl_abap_unit_assert=>assert_not_initial( lt_reading ).
    LOOP AT lt_reading INTO DATA(ls_reading).
      cl_abap_unit_assert=>assert_true( xsdbool( ls_reading-value > 0 ) ).
    ENDLOOP.

  ENDMETHOD.

ENDCLASS.
