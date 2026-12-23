" What the app to report a malfunction makes of the notifications and their
" tasks, under ABAP Unit: the rows of the list, the next steps of a task and
" the sample photo. The screen itself is run on the test backend, not here.

CLASS ltcl_app DEFINITION FINAL FOR TESTING RISK LEVEL HARMLESS DURATION SHORT.

  PRIVATE SECTION.

    METHODS rows_of_notifs  FOR TESTING RAISING cx_static_check.
    METHODS rows_of_tasks   FOR TESTING RAISING cx_static_check.
    METHODS priority_words  FOR TESTING RAISING cx_static_check.
    METHODS photo_of_sample FOR TESTING RAISING cx_static_check.

ENDCLASS.


CLASS ltcl_app IMPLEMENTATION.

  METHOD rows_of_notifs.

    DATA(lt_row) = zcerp_cl_pm_notif_app=>rows_map(
        VALUE #( ( notif = `10000002` text = `Mechanical seal leaking` equipment_text = `Centrifugal pump P-101`
                   date = '20261202' priority = `1` breakdown = abap_true tasks = 2 tasks_open = 1 )
                 ( notif = `10000006` text = `Condensate drain clogged` equipment_text = `Refrigeration dryer`
                   date = '20261204' priority = `4` )
                 ( notif = `10000008` text = `Oil loss` equipment_text = `Geared motor`
                   date = '20261126' priority = `3` order = `4000001` ) ) ).

    cl_abap_unit_assert=>assert_equals( exp = 3
                                        act = lines( lt_row ) ).
    DATA(ls_row) = lt_row[ notif = `10000002` ].
    cl_abap_unit_assert=>assert_equals( exp = `Very high, breakdown`
                                        act = ls_row-info ).
    cl_abap_unit_assert=>assert_equals( exp = `Error`
                                        act = ls_row-state ).
    cl_abap_unit_assert=>assert_equals( exp = `Centrifugal pump P-101, 02.12.2026`
                                        act = ls_row-intro ).
    cl_abap_unit_assert=>assert_equals( exp = `Tasks: 1 of 2 completed`
                                        act = ls_row-tasks ).

    cl_abap_unit_assert=>assert_equals( exp = `None`
                                        act = lt_row[ notif = `10000006` ]-state ).
    cl_abap_unit_assert=>assert_equals( exp = `No tasks`
                                        act = lt_row[ notif = `10000006` ]-tasks ).
    cl_abap_unit_assert=>assert_equals( exp = `Warning`
                                        act = lt_row[ notif = `10000008` ]-state ).
    cl_abap_unit_assert=>assert_equals( exp = `Order 4000001`
                                        act = lt_row[ notif = `10000008` ]-tasks ).

  ENDMETHOD.

  METHOD rows_of_tasks.

    DATA(lt_row) = zcerp_cl_pm_notif_app=>task_rows_map(
        VALUE #( ( key = `0001` text = `Check seal` kind = `Inspect` planned = '20261203'
                   status = zcerp_if_pm_notif_source=>c_task_status-outstanding )
                 ( key = `0002` text = `Replace seal` kind = `Replace` planned = '20261204'
                   status = zcerp_if_pm_notif_source=>c_task_status-completed done_by = `REPORTER` done_on = '20261204' )
                 ( key = `0003` text = `Test run` kind = `Inspect` planned = '20261205'
                   status = zcerp_if_pm_notif_source=>c_task_status-successful ) ) ).

    DATA(ls_open) = lt_row[ key = `0001` ].
    cl_abap_unit_assert=>assert_true( ls_open-can_complete ).
    cl_abap_unit_assert=>assert_false( ls_open-can_succeed ).
    cl_abap_unit_assert=>assert_equals( exp = `Inspect, planned 03.12.2026`
                                        act = ls_open-info ).

    DATA(ls_done) = lt_row[ key = `0002` ].
    cl_abap_unit_assert=>assert_false( ls_done-can_complete ).
    cl_abap_unit_assert=>assert_true( ls_done-can_succeed ).
    cl_abap_unit_assert=>assert_equals( exp = `completed 04.12.2026 by REPORTER`
                                        act = ls_done-status ).

    DATA(ls_success) = lt_row[ key = `0003` ].
    cl_abap_unit_assert=>assert_false( ls_success-can_complete ).
    cl_abap_unit_assert=>assert_false( ls_success-can_succeed ).
    cl_abap_unit_assert=>assert_equals( exp = `Success`
                                        act = ls_success-state ).

  ENDMETHOD.

  METHOD priority_words.

    cl_abap_unit_assert=>assert_equals( exp = `High`
                                        act = zcerp_cl_pm_notif_app=>priority_text( `2` ) ).
    cl_abap_unit_assert=>assert_equals( exp = `no priority`
                                        act = zcerp_cl_pm_notif_app=>priority_text( `` ) ).

  ENDMETHOD.

  METHOD photo_of_sample.

    " the photo of the sample data comes from the mock of business-api
    DATA(lv_photo) = zabaputil_cl_bus_mock=>sample_start( `PM_PHOTO` ).
    " a PNG: the image crop shows and cuts it like a photo taken
    cl_abap_unit_assert=>assert_char_cp( exp = `data:image/png;base64,*`
                                         act = lv_photo ).

  ENDMETHOD.

ENDCLASS.
