" The live source of the app to report a malfunction against the mock of
" business-api, under ABAP Unit: the scanned equipment, the catalogs, a new
" notification, the open ones and their tasks - by the same calls as on a
" system.

CLASS ltcl_mock DEFINITION FINAL FOR TESTING RISK LEVEL HARMLESS DURATION SHORT.

  PRIVATE SECTION.

    DATA mo_source TYPE REF TO zcerp_if_pm_notif_source.

    METHODS setup.

    METHODS equipment_scanned  FOR TESTING RAISING cx_static_check.
    METHODS equipment_unknown  FOR TESTING RAISING cx_static_check.
    METHODS codes_of_catalogs  FOR TESTING RAISING cx_static_check.
    METHODS notif_created      FOR TESTING RAISING cx_static_check.
    METHODS notif_without_text FOR TESTING RAISING cx_static_check.
    METHODS open_notifs        FOR TESTING RAISING cx_static_check.
    METHODS tasks_and_close    FOR TESTING RAISING cx_static_check.

ENDCLASS.


CLASS ltcl_mock IMPLEMENTATION.

  METHOD setup.

    zabaputil_cl_bus_mock=>reset( ).
    mo_source = NEW zcerp_cl_pm_notif_source_live( ).

  ENDMETHOD.

  METHOD equipment_scanned.

    mo_source->equipment_read( EXPORTING number    = ` 10000101 `
                               IMPORTING equipment = DATA(ls_equipment)
                                         messages  = DATA(lt_message) ).

    cl_abap_unit_assert=>assert_initial( lt_message ).
    cl_abap_unit_assert=>assert_equals( exp = `10000101`
                                        act = ls_equipment-equipment ).
    cl_abap_unit_assert=>assert_equals( exp = `PUMP`
                                        act = ls_equipment-type ).
    cl_abap_unit_assert=>assert_not_initial( ls_equipment-text ).

  ENDMETHOD.

  METHOD equipment_unknown.

    mo_source->equipment_read( EXPORTING number    = `99999999`
                               IMPORTING equipment = DATA(ls_equipment)
                                         messages  = DATA(lt_message) ).
    cl_abap_unit_assert=>assert_initial( ls_equipment ).
    cl_abap_unit_assert=>assert_not_initial( lt_message ).

    mo_source->equipment_read( EXPORTING number    = ``
                               IMPORTING equipment = ls_equipment
                                         messages  = lt_message ).
    cl_abap_unit_assert=>assert_initial( ls_equipment ).
    cl_abap_unit_assert=>assert_not_initial( lt_message ).

  ENDMETHOD.

  METHOD codes_of_catalogs.

    mo_source->codes_read( IMPORTING damages  = DATA(lt_damage)
                                     parts    = DATA(lt_part)
                                     messages = DATA(lt_message) ).

    cl_abap_unit_assert=>assert_initial( lt_message ).
    cl_abap_unit_assert=>assert_equals( exp = `Leakage`
                                        act = lt_damage[ code = `0010` ]-text ).
    cl_abap_unit_assert=>assert_equals( exp = `Impeller`
                                        act = lt_part[ code = `0010` ]-text ).

  ENDMETHOD.

  METHOD notif_created.

    mo_source->notifs_read( IMPORTING notifs = DATA(lt_before) ).

    mo_source->notif_create( EXPORTING new      = VALUE #( equipment = `10000101`
                                                           text      = `Pump drips at the suction nozzle`
                                                           damage    = `0010`
                                                           part      = `0010`
                                                           priority  = `2`
                                                           breakdown = abap_true )
                             IMPORTING notif    = DATA(lv_notif)
                                       is_error = DATA(lv_error)
                                       messages = DATA(lt_message) ).

    cl_abap_unit_assert=>assert_false( lv_error ).
    cl_abap_unit_assert=>assert_not_initial( lt_message ).
    cl_abap_unit_assert=>assert_equals( exp = `10000025`
                                        act = lv_notif ).

    mo_source->notif_read( EXPORTING notif  = lv_notif
                           IMPORTING header = DATA(ls_header)
                                     tasks  = DATA(lt_task) ).
    cl_abap_unit_assert=>assert_equals( exp = `Pump drips at the suction nozzle`
                                        act = ls_header-text ).
    cl_abap_unit_assert=>assert_equals( exp = `10000101`
                                        act = ls_header-equipment ).
    cl_abap_unit_assert=>assert_equals( exp = `Leakage`
                                        act = ls_header-damage ).
    cl_abap_unit_assert=>assert_equals( exp = `Impeller`
                                        act = ls_header-part ).
    cl_abap_unit_assert=>assert_equals( exp = `2`
                                        act = ls_header-priority ).
    cl_abap_unit_assert=>assert_true( ls_header-breakdown ).
    cl_abap_unit_assert=>assert_equals( exp = mo_source->user( )
                                        act = ls_header-reporter ).
    cl_abap_unit_assert=>assert_initial( lt_task ).

    mo_source->notifs_read( IMPORTING notifs = DATA(lt_after) ).
    cl_abap_unit_assert=>assert_equals( exp = lines( lt_before ) + 1
                                        act = lines( lt_after ) ).

    " my notifications: only the new one
    mo_source->notifs_read( EXPORTING reporter = mo_source->user( )
                            IMPORTING notifs   = DATA(lt_mine) ).
    cl_abap_unit_assert=>assert_equals( exp = 1
                                        act = lines( lt_mine ) ).

  ENDMETHOD.

  METHOD notif_without_text.

    mo_source->notif_create( EXPORTING new      = VALUE #( equipment = `10000101` )
                             IMPORTING notif    = DATA(lv_notif)
                                       is_error = DATA(lv_error)
                                       messages = DATA(lt_message) ).
    cl_abap_unit_assert=>assert_true( lv_error ).
    cl_abap_unit_assert=>assert_initial( lv_notif ).
    cl_abap_unit_assert=>assert_not_initial( lt_message ).

    mo_source->notif_create( EXPORTING new      = VALUE #( text = `Without equipment` )
                             IMPORTING is_error = lv_error ).
    cl_abap_unit_assert=>assert_true( lv_error ).

  ENDMETHOD.

  METHOD open_notifs.

    mo_source->notifs_read( IMPORTING notifs   = DATA(lt_notif)
                                      messages = DATA(lt_message) ).

    cl_abap_unit_assert=>assert_initial( lt_message ).
    cl_abap_unit_assert=>assert_equals( exp = 9
                                        act = lines( lt_notif ) ).
    " the newest first
    cl_abap_unit_assert=>assert_equals( exp = `10000006`
                                        act = lt_notif[ 1 ]-notif ).

    DATA(ls_notif) = lt_notif[ notif = `10000002` ].
    cl_abap_unit_assert=>assert_equals( exp = `1`
                                        act = ls_notif-priority ).
    cl_abap_unit_assert=>assert_equals( exp = 2
                                        act = ls_notif-tasks ).
    cl_abap_unit_assert=>assert_equals( exp = 1
                                        act = ls_notif-tasks_open ).
    cl_abap_unit_assert=>assert_not_initial( ls_notif-equipment_text ).

  ENDMETHOD.

  METHOD tasks_and_close.

    mo_source->notif_read( EXPORTING notif  = `10000002`
                           IMPORTING tasks  = DATA(lt_task) ).
    cl_abap_unit_assert=>assert_equals( exp = 2
                                        act = lines( lt_task ) ).
    DATA(ls_open) = lt_task[ status = zcerp_if_pm_notif_source=>c_task_status-outstanding ].

    " successful only once completed
    mo_source->task_set( EXPORTING notif    = `10000002`
                                   task     = ls_open-key
                                   status   = zcerp_if_pm_notif_source=>c_task_status-successful
                         IMPORTING is_error = DATA(lv_error) ).
    cl_abap_unit_assert=>assert_true( lv_error ).

    mo_source->task_set( EXPORTING notif    = `10000002`
                                   task     = ls_open-key
                                   status   = zcerp_if_pm_notif_source=>c_task_status-completed
                         IMPORTING is_error = lv_error ).
    cl_abap_unit_assert=>assert_false( lv_error ).
    mo_source->task_set( EXPORTING notif    = `10000002`
                                   task     = ls_open-key
                                   status   = zcerp_if_pm_notif_source=>c_task_status-successful
                         IMPORTING is_error = lv_error ).
    cl_abap_unit_assert=>assert_false( lv_error ).

    mo_source->notif_read( EXPORTING notif  = `10000002`
                           IMPORTING header = DATA(ls_header)
                                     tasks  = lt_task ).
    cl_abap_unit_assert=>assert_equals( exp = 0
                                        act = ls_header-tasks_open ).
    cl_abap_unit_assert=>assert_equals( exp = zcerp_if_pm_notif_source=>c_task_status-successful
                                        act = lt_task[ key = ls_open-key ]-status ).

    mo_source->task_set( EXPORTING notif    = `10000002`
                                   task     = ls_open-key
                                   status   = `XXXX`
                         IMPORTING is_error = lv_error ).
    cl_abap_unit_assert=>assert_true( lv_error ).

    mo_source->notif_close( EXPORTING notif    = `10000002`
                            IMPORTING is_error = lv_error ).
    cl_abap_unit_assert=>assert_false( lv_error ).
    mo_source->notif_read( EXPORTING notif    = `10000002`
                           IMPORTING header   = ls_header
                                     messages = DATA(lt_message) ).
    cl_abap_unit_assert=>assert_initial( ls_header ).
    cl_abap_unit_assert=>assert_not_initial( lt_message ).

  ENDMETHOD.

ENDCLASS.
