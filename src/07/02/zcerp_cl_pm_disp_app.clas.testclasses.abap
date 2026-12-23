" What the scheduling board makes of the operations, under ABAP Unit: the
" entries, the work centers as lines and an operation after a move. The
" screen itself is run on the test backend, not here.

CLASS ltcl_app DEFINITION FINAL FOR TESTING RISK LEVEL HARMLESS DURATION SHORT.

  PRIVATE SECTION.

    METHODS operations
      RETURNING
        VALUE(result) TYPE zcerp_if_pm_disp_source=>ty_t_operation.

    METHODS events_of_operations FOR TESTING RAISING cx_static_check.
    METHODS work_centers         FOR TESTING RAISING cx_static_check.
    METHODS moved_operation      FOR TESTING RAISING cx_static_check.
    METHODS week_to_show         FOR TESTING RAISING cx_static_check.

ENDCLASS.


CLASS ltcl_app IMPLEMENTATION.

  METHOD operations.

    result = VALUE #( ( order = `4000001` activity = `0010` order_text = `Replace bearing P-102` text = `Disconnect motor`
                        work_center = `ELEC` person = `1003` priority = `1`
                        start_date = '20261208' start_time = '070000' end_date = '20261208' end_time = '080000' )
                      ( order = `4000002` activity = `0010` order_text = `Fix oil loss` text = `Replace sealing ring`
                        work_center = `MECH` released = abap_true priority = `2`
                        start_date = '20261203' start_time = '130000' end_date = '20261203' end_time = '160000' )
                      ( order = `4000004` activity = `0010` order_text = `Service K-201` text = `Change oil`
                        work_center = `MECH` priority = `3`
                        start_date = '20261209' start_time = '080000' end_date = '20261209' end_time = '110000' ) ).

  ENDMETHOD.

  METHOD events_of_operations.

    DATA(lt_event) = zcerp_cl_pm_disp_app=>events_map( operations( ) ).

    cl_abap_unit_assert=>assert_equals( exp = 3
                                        act = lines( lt_event ) ).
    DATA(ls_event) = lt_event[ key = `4000001/0010` ].
    cl_abap_unit_assert=>assert_equals( exp = `ELEC`
                                        act = ls_event-resource ).
    cl_abap_unit_assert=>assert_equals( exp = z2ui5_cl_cci_gantt=>datetime( date = '20261208'
                                                                            time = '070000' )
                                        act = ls_event-start ).
    cl_abap_unit_assert=>assert_equals( exp = `4000001 Replace bearing P-102`
                                        act = ls_event-title ).
    cl_abap_unit_assert=>assert_equals( exp = `0010 Disconnect motor - 1003`
                                        act = ls_event-text ).
    cl_abap_unit_assert=>assert_equals( exp = z2ui5_cl_cci_scheduler=>cs_state-error
                                        act = ls_event-state ).
    cl_abap_unit_assert=>assert_equals( exp = z2ui5_cl_cci_scheduler=>cs_state-information
                                        act = lt_event[ key = `4000002/0010` ]-state ).
    cl_abap_unit_assert=>assert_equals( exp = z2ui5_cl_cci_scheduler=>cs_state-neutral
                                        act = lt_event[ key = `4000004/0010` ]-state ).

  ENDMETHOD.

  METHOD work_centers.

    DATA(lt_resource) = zcerp_cl_pm_disp_app=>resources_map( operations = operations( )
                                                             plant      = `1000` ).

    cl_abap_unit_assert=>assert_equals( exp = 2
                                        act = lines( lt_resource ) ).
    cl_abap_unit_assert=>assert_equals( exp = `ELEC`
                                        act = lt_resource[ 1 ]-key ).
    cl_abap_unit_assert=>assert_equals( exp = `Work center MECH`
                                        act = lt_resource[ 2 ]-title ).
    cl_abap_unit_assert=>assert_equals( exp = `Plant 1000`
                                        act = lt_resource[ 2 ]-group ).

  ENDMETHOD.

  METHOD week_to_show.

    " from 03.12.: one operation that week, two the week after
    cl_abap_unit_assert=>assert_equals( exp = '20261207'
                                        act = zcerp_cl_pm_disp_app=>busy_week( operations = operations( )
                                                                               today      = '20261203' ) ).
    " after the last operation, still show the busiest week
    cl_abap_unit_assert=>assert_equals( exp = '20261207'
                                        act = zcerp_cl_pm_disp_app=>busy_week( operations = operations( )
                                                                               today      = '20261210' ) ).
    " a tie: the earlier week
    cl_abap_unit_assert=>assert_equals( exp = '20261130'
                                        act = zcerp_cl_pm_disp_app=>busy_week(
                                                  operations = VALUE #( ( start_date = '20261203' ) ( start_date = '20261208' ) )
                                                  today      = '20261201' ) ).

  ENDMETHOD.

  METHOD moved_operation.

    DATA(lt_operation) = operations( ).
    DATA(ls_operation) = lt_operation[ 1 ].

    DATA(ls_moved) = zcerp_cl_pm_disp_app=>moved(
        operation = ls_operation
        event     = VALUE #( key      = `4000001/0010`
                             resource = `MECH`
                             start    = z2ui5_cl_cci_gantt=>datetime( date = '20261210'
                                                                      time = '090000' )
                             end      = z2ui5_cl_cci_gantt=>datetime( date = '20261210'
                                                                      time = '100000' ) ) ).

    cl_abap_unit_assert=>assert_equals( exp = `MECH`
                                        act = ls_moved-work_center ).
    cl_abap_unit_assert=>assert_equals( exp = '20261210'
                                        act = ls_moved-start_date ).
    cl_abap_unit_assert=>assert_equals( exp = '090000'
                                        act = ls_moved-start_time ).
    cl_abap_unit_assert=>assert_equals( exp = '100000'
                                        act = ls_moved-end_time ).
    cl_abap_unit_assert=>assert_equals( exp = ls_operation-text
                                        act = ls_moved-text ).

    " only the time: the work center stays
    ls_moved = zcerp_cl_pm_disp_app=>moved(
        operation = ls_operation
        event     = VALUE #( start = z2ui5_cl_cci_gantt=>datetime( date = '20261211'
                                                                   time = '070000' ) ) ).
    cl_abap_unit_assert=>assert_equals( exp = `ELEC`
                                        act = ls_moved-work_center ).
    cl_abap_unit_assert=>assert_equals( exp = '20261211'
                                        act = ls_moved-start_date ).
    cl_abap_unit_assert=>assert_equals( exp = '20261208'
                                        act = ls_moved-end_date ).

  ENDMETHOD.

ENDCLASS.
