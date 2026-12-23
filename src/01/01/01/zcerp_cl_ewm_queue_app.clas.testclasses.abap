" What the work queue monitor counts and shows of the open work, under ABAP
" Unit - against the sample warehouse of business-api's mock. The screen
" itself is run on the test backend, not here.

CLASS ltcl_app DEFINITION FINAL FOR TESTING RISK LEVEL HARMLESS DURATION SHORT.

  PRIVATE SECTION.

    METHODS queues_of_the_demo   FOR TESTING RAISING cx_static_check.
    METHODS task_without_queue   FOR TESTING RAISING cx_static_check.
    METHODS tiles                FOR TESTING RAISING cx_static_check.
    METHODS ages                 FOR TESTING RAISING cx_static_check.
    METHODS colors               FOR TESTING RAISING cx_static_check.
    METHODS statuses             FOR TESTING RAISING cx_static_check.

ENDCLASS.


CLASS ltcl_app IMPLEMENTATION.

  METHOD queues_of_the_demo.

    zabaputil_cl_bus_mock=>reset( ).
    DATA(lo_source) = CAST zcerp_if_ewm_queue_source( NEW zcerp_cl_ewm_queue_source_live( ) ).
    lo_source->work_read( EXPORTING warehouse = CONV string( zabaputil_cl_bus_mock=>c_ewm_lgnum )
                          IMPORTING orders    = DATA(lt_order)
                                    tasks     = DATA(lt_task) ).

    DATA(lt_queue) = zcerp_cl_ewm_queue_app=>queues_count( orders = lt_order
                                                           tasks  = lt_task ).

    " one of them the queue of the vertical lifts
    cl_abap_unit_assert=>assert_equals( exp = 7
                                        act = lines( lt_queue ) ).
    " in alphabetical order
    cl_abap_unit_assert=>assert_equals( exp = `BLOCK`
                                        act = lt_queue[ 1 ]-queue ).
    cl_abap_unit_assert=>assert_equals( exp = `REPLEN`
                                        act = lt_queue[ 7 ]-queue ).

    DATA(ls_out) = lt_queue[ queue = `OUTBOUND` ].
    cl_abap_unit_assert=>assert_equals( exp = 3
                                        act = ls_out-orders ).
    cl_abap_unit_assert=>assert_equals( exp = 1
                                        act = ls_out-assigned ).
    cl_abap_unit_assert=>assert_equals( exp = 4
                                        act = ls_out-tasks ).
    " the oldest order is 190 minutes old - a minute may pass while the test runs
    cl_abap_unit_assert=>assert_true( xsdbool( ls_out-oldest BETWEEN 190 AND 191 ) ).

    " a task without an order counts for its queue
    DATA(ls_replen) = lt_queue[ queue = `REPLEN` ].
    cl_abap_unit_assert=>assert_equals( exp = 1
                                        act = ls_replen-orders ).
    cl_abap_unit_assert=>assert_equals( exp = 2
                                        act = ls_replen-tasks ).

  ENDMETHOD.

  METHOD task_without_queue.

    " a task that names no queue counts for the queue of its order
    DATA(lt_queue) = zcerp_cl_ewm_queue_app=>queues_count(
        orders = VALUE #( ( warehouse_order = `1` queue = `Q1` age = 5 ) )
        tasks  = VALUE #( ( task = `10` warehouse_order = `1` age = 7 )
                          ( task = `11` age = 3 ) ) ).

    cl_abap_unit_assert=>assert_equals( exp = 2
                                        act = lines( lt_queue ) ).
    cl_abap_unit_assert=>assert_equals( exp = 1
                                        act = lt_queue[ queue = `Q1` ]-tasks ).
    cl_abap_unit_assert=>assert_equals( exp = 7
                                        act = lt_queue[ queue = `Q1` ]-oldest ).
    " and one with neither has a queue without a name
    cl_abap_unit_assert=>assert_equals( exp = 1
                                        act = lt_queue[ queue = `` ]-tasks ).

  ENDMETHOD.

  METHOD tiles.

    DATA(lt_tile) = zcerp_cl_ewm_queue_app=>tiles_map( VALUE #(
        ( queue = `OUTBOUND` orders = 3 assigned = 1 tasks = 4 oldest = 190 )
        ( queue = `` tasks = 1 oldest = 5 ) ) ).

    cl_abap_unit_assert=>assert_equals( exp = `3 orders, 1 in process`
                                        act = lt_tile[ 1 ]-subheader ).
    cl_abap_unit_assert=>assert_equals( exp = `4`
                                        act = lt_tile[ 1 ]-tasks ).
    cl_abap_unit_assert=>assert_equals( exp = `oldest 3 h 10 min`
                                        act = lt_tile[ 1 ]-footer ).
    cl_abap_unit_assert=>assert_equals( exp = `Critical`
                                        act = lt_tile[ 1 ]-color ).
    cl_abap_unit_assert=>assert_equals( exp = `without queue`
                                        act = lt_tile[ 2 ]-title ).

  ENDMETHOD.

  METHOD ages.

    cl_abap_unit_assert=>assert_equals( exp = `0 min`
                                        act = zcerp_cl_ewm_queue_app=>age_text( 0 ) ).
    cl_abap_unit_assert=>assert_equals( exp = `45 min`
                                        act = zcerp_cl_ewm_queue_app=>age_text( 45 ) ).
    cl_abap_unit_assert=>assert_equals( exp = `2 h 05 min`
                                        act = zcerp_cl_ewm_queue_app=>age_text( 125 ) ).
    cl_abap_unit_assert=>assert_equals( exp = `1 d 1 h`
                                        act = zcerp_cl_ewm_queue_app=>age_text( 1510 ) ).

  ENDMETHOD.

  METHOD colors.

    cl_abap_unit_assert=>assert_equals( exp = `Neutral`
                                        act = zcerp_cl_ewm_queue_app=>color_of( 60 ) ).
    cl_abap_unit_assert=>assert_equals( exp = `Critical`
                                        act = zcerp_cl_ewm_queue_app=>color_of( 61 ) ).
    cl_abap_unit_assert=>assert_equals( exp = `Error`
                                        act = zcerp_cl_ewm_queue_app=>color_of( 241 ) ).

  ENDMETHOD.

  METHOD statuses.

    cl_abap_unit_assert=>assert_equals( exp = `open`
                                        act = zcerp_cl_ewm_queue_app=>status_text( `` ) ).
    cl_abap_unit_assert=>assert_equals( exp = `in process`
                                        act = zcerp_cl_ewm_queue_app=>status_text( `d` ) ).
    cl_abap_unit_assert=>assert_equals( exp = `Status X`
                                        act = zcerp_cl_ewm_queue_app=>status_text( `X` ) ).

  ENDMETHOD.

ENDCLASS.
