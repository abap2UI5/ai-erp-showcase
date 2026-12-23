"! <p class="shorttext synchronized" lang="en">Exceptions - the warehouse of the system</p>
"!
"! Reads what went wrong in an EWM warehouse:
"! <ul>
"! <li>the warehouse tasks confirmed with a difference (NDIFA not zero)
"! since a point in time (zabaputil_if_bus_ewm_wt=>read_confirmed_list on
"! /SCWM/ORDIM_C, by CONFIRMED_AT), with the number and text of their
"! products (zabaputil_if_bus_ewm_stock=>read_products)</li>
"! <li>the open warehouse tasks, which tell the queues that hang - read as
"! the work queue reads them (zcerp_cl_ewm_queue_source_live)</li>
"! <li>the postings of the scanner app that failed: the logs of the
"! application log object of the EWM host with an error
"! (zabaputil_if_bus_ca_log of business-api - its mock holds failed postings
"! of the sample warehouse)</li>
"! </ul>
"! The exception code of a task is not read: business-api has no reader for
"! the exceptions of a task (/SCWM/ORDIM_E). Not confirmed on a system.
CLASS zcerp_cl_ewm_exc_source_live DEFINITION
  PUBLIC
  CREATE PUBLIC.

  PUBLIC SECTION.
    INTERFACES zcerp_if_ewm_exc_source.

    "! At most that many tasks are read
    CONSTANTS c_max_rows TYPE i VALUE 5000.

  PROTECTED SECTION.

    "! The logs of the scanner app of one day in the application log
    "! @parameter messages | why they cannot be read
    METHODS logs_search
      IMPORTING
        day      TYPE d
      EXPORTING
        logs     TYPE zabaputil_if_bus_ca_log=>ty_t_balhdr
        messages TYPE string_table.

    "! The messages of one log, in the order they were written
    "! @parameter messages | why they cannot be read
    METHODS log_messages
      IMPORTING
        handle   TYPE string
      EXPORTING
        log      TYPE zabaputil_if_bus_ca_log=>ty_t_balm
        messages TYPE string_table.

  PRIVATE SECTION.
    DATA mv_now      TYPE timestampl.

ENDCLASS.


CLASS zcerp_cl_ewm_exc_source_live IMPLEMENTATION.

  METHOD zcerp_if_ewm_exc_source~differences_read.

    DATA lt_product TYPE HASHED TABLE OF zabaputil_if_bus_ewm_stock=>ty_s_product WITH UNIQUE KEY matid.
    DATA lt_bapiret TYPE zabaputil_cl_util_util_context=>ty_t_bapiret.
    DATA lv_error   TYPE abap_bool.
    DATA lv_since   TYPE timestamp.

    CLEAR: differences, messages.

    IF warehouse IS INITIAL.
      INSERT `Please enter a warehouse number.` INTO TABLE messages.
      RETURN.
    ENDIF.
    mv_now = zabaputil_cl_util_util_context=>time_get_timestampl( ).
    lv_since = trunc( zabaputil_cl_util_util_context=>time_subtract_seconds( time    = mv_now
                                                                            seconds = hours * 3600 ) ).

    DATA(lt_selopt) = VALUE zabaputil_cl_util_util_context=>ty_t_filter_multi(
        ( name = `CONFIRMED_AT` t_range = VALUE #( ( sign = `I` option = `GE` low = |{ lv_since }| ) ) ) ).
    zabaputil_cl_bus_factory=>ewm_wt( )->read_confirmed_list( EXPORTING iv_lgnum    = warehouse
                                                                        it_selopt   = lt_selopt
                                                                        iv_max_rows = c_max_rows
                                                              IMPORTING et_data     = DATA(lt_wt)
                                                                        ev_is_error = lv_error
                                                                        et_bapiret  = lt_bapiret ).
    IF lv_error = abap_true.
      messages = zabaputil_cl_util_util_context=>msg_get_texts( lt_bapiret ).
      RETURN.
    ENDIF.

    DELETE lt_wt WHERE ndifa = 0.

    " number and text of the products, in one call - a product not found
    " stays without them
    DATA(lt_matid) = lt_wt.
    DELETE lt_matid WHERE matid IS INITIAL.
    IF lt_matid IS NOT INITIAL.
      zabaputil_cl_bus_factory=>ewm_stock( )->read_products( EXPORTING it_matid   = lt_matid
                                                             IMPORTING et_product = DATA(lt_found) ).
      LOOP AT lt_found INTO DATA(ls_found).
        INSERT ls_found INTO TABLE lt_product.
      ENDLOOP.
    ENDIF.

    LOOP AT lt_wt INTO DATA(ls_wt).
      DATA(ls_difference) = VALUE zcerp_if_ewm_exc_source=>ty_s_difference(
          task       = zabaputil_cl_util_util_context=>conv_alpha_out( ls_wt-tanum )
          queue      = condense( ls_wt-queue )
          source_bin = condense( ls_wt-vlpla )
          planned    = ls_wt-vsola
          confirmed  = ls_wt-nista
          difference = ls_wt-ndifa
          unit       = condense( ls_wt-altme )
          resource   = condense( ls_wt-rsrc )
          user       = condense( ls_wt-confirmed_by )
          age        = zcerp_cl_ewm_queue_source_live=>age_of( stamp = ls_wt-confirmed_at
                                                               now   = mv_now ) ).

      READ TABLE lt_product INTO DATA(ls_product) WITH TABLE KEY matid = ls_wt-matid.
      IF sy-subrc = 0.
        ls_difference-product     = ls_product-matnr.
        ls_difference-description = ls_product-maktx.
      ENDIF.

      INSERT ls_difference INTO TABLE differences.
    ENDLOOP.

    SORT differences BY age task.
    IF lines( lt_wt ) >= c_max_rows.
      INSERT |More than { c_max_rows } tasks are confirmed - the list is incomplete.| INTO TABLE messages.
    ENDIF.

  ENDMETHOD.

  METHOD zcerp_if_ewm_exc_source~open_read.

    CLEAR: tasks, messages.

    IF warehouse IS INITIAL.
      INSERT `Please enter a warehouse number.` INTO TABLE messages.
      RETURN.
    ENDIF.

    NEW zcerp_cl_ewm_queue_source_live( )->open_tasks_read( EXPORTING warehouse = warehouse
                                                            IMPORTING tasks     = DATA(lt_task)
                                                                      messages  = messages ).
    tasks = CORRESPONDING #( lt_task ).

    IF lines( tasks ) >= zcerp_cl_ewm_queue_source_live=>c_max_rows.
      INSERT |More than { zcerp_cl_ewm_queue_source_live=>c_max_rows } tasks are open - the figures are incomplete.|
             INTO TABLE messages.
    ENDIF.

  ENDMETHOD.

  METHOD zcerp_if_ewm_exc_source~errors_read.

    CLEAR: errors, messages.

    logs_search( EXPORTING day      = day
                 IMPORTING logs     = DATA(lt_log)
                           messages = DATA(lt_failure) ).
    LOOP AT lt_log INTO DATA(ls_log).
      IF lt_failure IS NOT INITIAL.
        EXIT.
      ENDIF.
      log_messages( EXPORTING handle   = ls_log-log_handle
                    IMPORTING log      = DATA(lt_message)
                              messages = lt_failure ).
      DATA(ls_message) = VALUE #( lt_message[ msgty = 'E' ] OPTIONAL ).
      IF ls_message IS INITIAL.
        ls_message = VALUE #( lt_message[ msgty = 'A' ] OPTIONAL ).
      ENDIF.
      " only the postings that failed
      IF ls_message IS INITIAL.
        CONTINUE.
      ENDIF.
      INSERT VALUE #( log_date  = ls_log-aldate
                      log_time  = ls_log-altime
                      process   = condense( ls_log-subobject )
                      reference = condense( ls_log-extnumber )
                      user      = condense( ls_log-aluser )
                      text      = ls_message-text ) INTO TABLE errors.
    ENDLOOP.
    IF lt_failure IS NOT INITIAL.
      CLEAR errors.
      INSERT |The application log cannot be read: { concat_lines_of( table = lt_failure
                                                                      sep   = ` ` ) }| INTO TABLE messages.
    ENDIF.

    SORT errors BY log_date DESCENDING log_time DESCENDING.

  ENDMETHOD.

  METHOD logs_search.

    CLEAR: logs, messages.
    zabaputil_cl_bus_factory=>ca_log( )->search( EXPORTING iv_object    = zcerp_cl_ewm_mob_host=>c_log_object
                                                           iv_date_from = day
                                                           iv_date_to   = day
                                                 IMPORTING et_log       = logs
                                                           ev_is_error  = DATA(lv_error)
                                                           et_bapiret   = DATA(lt_bapiret) ).
    IF lv_error = abap_true.
      CLEAR logs.
      messages = zabaputil_cl_util_util_context=>msg_get_texts( lt_bapiret ).
    ENDIF.

  ENDMETHOD.

  METHOD log_messages.

    CLEAR: log, messages.
    zabaputil_cl_bus_factory=>ca_log( )->read_messages( EXPORTING iv_log_handle = handle
                                                        IMPORTING et_message    = log
                                                                  ev_is_error   = DATA(lv_error)
                                                                  et_bapiret    = DATA(lt_bapiret) ).
    IF lv_error = abap_true.
      CLEAR log.
      messages = zabaputil_cl_util_util_context=>msg_get_texts( lt_bapiret ).
    ENDIF.

  ENDMETHOD.

ENDCLASS.
