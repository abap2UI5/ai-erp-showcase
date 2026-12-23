" The live source with a made-up application log: two postings of the
" scanner app failed, one went through
CLASS ltd_source DEFINITION FINAL FOR TESTING
  INHERITING FROM zcerp_cl_ewm_exc_source_live.

  PUBLIC SECTION.
    DATA day TYPE d.

  PROTECTED SECTION.
    METHODS logs_search REDEFINITION.
    METHODS log_messages REDEFINITION.

ENDCLASS.


CLASS ltd_source IMPLEMENTATION.

  METHOD logs_search.

    CLEAR messages.
    me->day = day.
    logs = VALUE #( ( log_handle = `L1` object = `ZCERP_EWM_MOB` subobject = `MOVE_HU` extnumber = `880000001`
                      aldate = '20261204' altime = '081500' aluser = `WORKER01` )
                    ( log_handle = `L2` object = `ZCERP_EWM_MOB` subobject = `WT_CONFIRM` extnumber = `3000001`
                      aldate = '20261204' altime = '093000' aluser = `WORKER02` )
                    ( log_handle = `L3` object = `ZCERP_EWM_MOB` subobject = `WT_CONFIRM` extnumber = `3000002`
                      aldate = '20261204' altime = '100000' aluser = `WORKER02` ) ).

  ENDMETHOD.

  METHOD log_messages.

    CLEAR messages.
    log = SWITCH #( handle
      WHEN `L1` THEN VALUE #( ( msgty = 'I' text = `HU 880000001 to 1002` )
                              ( msgty = 'E' text = `Bin 1002 is blocked` ) )
      WHEN `L2` THEN VALUE #( ( msgty = 'A' text = `Warehouse task is blocked` ) )
      WHEN `L3` THEN VALUE #( ( msgty = 'S' text = `Warehouse task confirmed` ) ) ).

  ENDMETHOD.

ENDCLASS.


" The source as it reads the sample warehouse W100 of the mock of business-api
CLASS ltcl_mock DEFINITION FINAL FOR TESTING RISK LEVEL HARMLESS DURATION SHORT.

  PRIVATE SECTION.
    DATA mo_source TYPE REF TO zcerp_if_ewm_exc_source.

    METHODS setup.
    METHODS difference_of_a_task FOR TESTING.
    METHODS difference_after_confirming FOR TESTING.
    METHODS open_tasks_with_age FOR TESTING.
    METHODS no_warehouse FOR TESTING.
    METHODS errors_of_the_sample FOR TESTING.
    METHODS errors_from_the_log FOR TESTING.

ENDCLASS.


CLASS ltcl_mock IMPLEMENTATION.

  METHOD setup.

    zabaputil_cl_bus_mock=>reset( ).
    mo_source = NEW zcerp_cl_ewm_exc_source_live( ).

  ENDMETHOD.

  METHOD difference_of_a_task.

    " three pallets of the forklifts in the block storage hall came short
    " by two pieces each - nothing went wrong reading them
    mo_source->differences_read( EXPORTING warehouse   = `W100`
                                           hours       = 24
                                 IMPORTING differences = DATA(lt_difference)
                                           messages    = DATA(lt_message) ).

    cl_abap_unit_assert=>assert_initial( lt_message ).
    cl_abap_unit_assert=>assert_equals( exp = 3
                                        act = lines( lt_difference ) ).
    LOOP AT lt_difference INTO DATA(ls_difference).
      cl_abap_unit_assert=>assert_equals( exp = 2
                                          act = ls_difference-difference ).
    ENDLOOP.

  ENDMETHOD.

  METHOD difference_after_confirming.

    " a task confirmed now with less than planned is a difference as well
    " (5 of the 8 pumps)
    zabaputil_cl_bus_factory=>ewm_wt( )->confirm_with_changes( EXPORTING iv_lgnum    = `W100`
                                                                         iv_tanum    = `3000003`
                                                                         iv_quantity = 5
                                                                         iv_unit     = `PC`
                                                                         iv_exccode  = `DIFF`
                                                               IMPORTING ev_is_error = DATA(lv_error) ).
    cl_abap_unit_assert=>assert_false( lv_error ).

    mo_source->differences_read( EXPORTING warehouse   = `W100`
                                           hours       = 24
                                 IMPORTING differences = DATA(lt_difference) ).

    cl_abap_unit_assert=>assert_equals( exp = 4
                                        act = lines( lt_difference ) ).
    DATA(ls_difference) = lt_difference[ task = `3000003` ].
    cl_abap_unit_assert=>assert_equals( exp = `3000003`
                                        act = ls_difference-task ).
    cl_abap_unit_assert=>assert_equals( exp = 8
                                        act = ls_difference-planned ).
    cl_abap_unit_assert=>assert_equals( exp = 5
                                        act = ls_difference-confirmed ).
    cl_abap_unit_assert=>assert_equals( exp = 3
                                        act = ls_difference-difference ).

  ENDMETHOD.

  METHOD open_tasks_with_age.

    mo_source->open_read( EXPORTING warehouse = `W100`
                          IMPORTING tasks     = DATA(lt_task)
                                    messages  = DATA(lt_message) ).

    cl_abap_unit_assert=>assert_initial( lt_message ).
    cl_abap_unit_assert=>assert_not_initial( lt_task ).
    " the queues the monitor judges: one waits for more than a day
    DATA(lt_state) = zcerp_cl_ewm_exc_app=>queues_judge( lt_task ).
    cl_abap_unit_assert=>assert_true( lt_state[ 1 ]-stuck ).

  ENDMETHOD.

  METHOD no_warehouse.

    mo_source->differences_read( EXPORTING warehouse   = ``
                                           hours       = 24
                                 IMPORTING differences = DATA(lt_difference)
                                           messages    = DATA(lt_message) ).
    cl_abap_unit_assert=>assert_initial( lt_difference ).
    cl_abap_unit_assert=>assert_not_initial( lt_message ).

    mo_source->open_read( EXPORTING warehouse = ``
                          IMPORTING tasks     = DATA(lt_task)
                                    messages  = lt_message ).
    cl_abap_unit_assert=>assert_initial( lt_task ).
    cl_abap_unit_assert=>assert_not_initial( lt_message ).

  ENDMETHOD.

  METHOD errors_of_the_sample.

    " the log of the mock of business-api: on the day of its newest log two
    " postings failed, one went through; another day has none of them
    zabaputil_cl_bus_factory=>ca_log( )->search( EXPORTING iv_object = zcerp_cl_ewm_mob_host=>c_log_object
                                                 IMPORTING et_log    = DATA(lt_log) ).
    mo_source->errors_read( EXPORTING day      = lt_log[ 1 ]-aldate
                            IMPORTING errors   = DATA(lt_error)
                                      messages = DATA(lt_message) ).
    cl_abap_unit_assert=>assert_initial( lt_message ).
    cl_abap_unit_assert=>assert_equals( exp = 2
                                        act = lines( lt_error ) ).
    cl_abap_unit_assert=>assert_not_initial( lt_error[ 1 ]-text ).

    mo_source->errors_read( EXPORTING day      = '20000101'
                            IMPORTING errors   = lt_error
                                      messages = lt_message ).
    cl_abap_unit_assert=>assert_initial( lt_message ).
    cl_abap_unit_assert=>assert_initial( lt_error ).

  ENDMETHOD.

  METHOD errors_from_the_log.

    DATA(lo_source) = NEW ltd_source( ).

    lo_source->zcerp_if_ewm_exc_source~errors_read( EXPORTING day      = '20261204'
                                                    IMPORTING errors   = DATA(lt_error)
                                                              messages = DATA(lt_message) ).

    cl_abap_unit_assert=>assert_initial( lt_message ).
    cl_abap_unit_assert=>assert_equals( exp = '20261204'
                                        act = lo_source->day ).
    " only the logs with an error, the newest first, with its first error message
    cl_abap_unit_assert=>assert_equals( exp = 2
                                        act = lines( lt_error ) ).
    cl_abap_unit_assert=>assert_equals( exp = `WT_CONFIRM`
                                        act = lt_error[ 1 ]-process ).
    cl_abap_unit_assert=>assert_equals( exp = `Warehouse task is blocked`
                                        act = lt_error[ 1 ]-text ).
    cl_abap_unit_assert=>assert_equals( exp = `Bin 1002 is blocked`
                                        act = lt_error[ 2 ]-text ).

  ENDMETHOD.

ENDCLASS.
