"! <p class="shorttext synchronized" lang="en">Performance and key figures - confirmed tasks</p>
"!
"! Reads the warehouse tasks confirmed since a point in time through
"! business-api (zabaputil_if_bus_ewm_wt=>read_confirmed_list on
"! /SCWM/ORDIM_C, by CONFIRMED_AT). How long a task waited is the time
"! from CREATED_AT to CONFIRMED_AT; a difference is a difference quantity
"! (NDIFA) that is not zero. Wrong scans are not read: they are only in
"! the log of the scanner app, not in EWM. Not confirmed on a system.
CLASS zcerp_cl_ewm_kpi_source_live DEFINITION
  PUBLIC
  FINAL
  CREATE PUBLIC.

  PUBLIC SECTION.
    INTERFACES zcerp_if_ewm_kpi_source.

    "! At most that many tasks are read
    CONSTANTS c_max_rows TYPE i VALUE 20000.

    "! A confirmed task as the key figures read it
    CLASS-METHODS task_of
      IMPORTING
        row           TYPE zabaputil_if_bus_ewm_wt=>ty_s_ordim_c
      RETURNING
        VALUE(result) TYPE zcerp_if_ewm_kpi_source=>ty_s_task.

  PROTECTED SECTION.
  PRIVATE SECTION.
ENDCLASS.


CLASS zcerp_cl_ewm_kpi_source_live IMPLEMENTATION.

  METHOD zcerp_if_ewm_kpi_source~tasks_read.

    DATA lt_bapiret TYPE zabaputil_cl_util_util_context=>ty_t_bapiret.
    DATA lv_error   TYPE abap_bool.
    DATA lv_since   TYPE timestamp.

    CLEAR: tasks, messages.

    IF warehouse IS INITIAL.
      INSERT `Please enter a warehouse number.` INTO TABLE messages.
      RETURN.
    ENDIF.

    lv_since = trunc( zabaputil_cl_util_util_context=>time_subtract_seconds(
                          time    = zabaputil_cl_util_util_context=>time_get_timestampl( )
                          seconds = nmax( val1 = 1
                                          val2 = hours ) * 3600 ) ).
    DATA(lt_selopt) = VALUE zabaputil_cl_util_util_context=>ty_t_filter_multi(
        ( name = `CONFIRMED_AT` t_range = VALUE #( ( sign = `I` option = `GE` low = |{ lv_since }| ) ) ) ).
    zabaputil_cl_bus_factory=>ewm_wt( )->read_confirmed_list( EXPORTING iv_lgnum    = to_upper( warehouse )
                                                                        it_selopt   = lt_selopt
                                                                        iv_max_rows = c_max_rows
                                                              IMPORTING et_data     = DATA(lt_wt)
                                                                        ev_is_error = lv_error
                                                                        et_bapiret  = lt_bapiret ).
    IF lv_error = abap_true.
      messages = zabaputil_cl_util_util_context=>msg_get_texts( lt_bapiret ).
      RETURN.
    ENDIF.

    LOOP AT lt_wt INTO DATA(ls_wt) WHERE confirmed_at IS NOT INITIAL.
      INSERT task_of( ls_wt ) INTO TABLE tasks.
    ENDLOOP.

  ENDMETHOD.

  METHOD task_of.

    DATA lv_confirmed TYPE timestampl.
    DATA lv_created   TYPE timestampl.

    lv_confirmed = row-confirmed_at.
    lv_created   = row-created_at.

    result = VALUE #( task           = zabaputil_cl_util_util_context=>conv_alpha_out( row-tanum )
                      process_type   = condense( row-procty )
                      queue          = condense( row-queue )
                      resource       = condense( row-rsrc )
                      user           = condense( row-confirmed_by )
                      from_type      = condense( row-vltyp )
                      from_bin       = condense( row-vlpla )
                      to_type        = condense( row-nltyp )
                      to_bin         = condense( row-nlpla )
                      confirmed_on   = zabaputil_cl_util_util_context=>time_get_date_by_stampl( lv_confirmed )
                      confirmed_hour = zabaputil_cl_util_util_context=>time_get_time_by_stampl( lv_confirmed ) DIV 3600
                      wait_minutes   = COND #( WHEN row-created_at IS NOT INITIAL
                                               THEN nmax( val1 = 0
                                                          val2 = zabaputil_cl_util_util_context=>time_diff_seconds(
                                                                     time_from = lv_created
                                                                     time_to   = lv_confirmed ) DIV 60 ) )
                      difference     = xsdbool( row-ndifa <> 0 ) ).

  ENDMETHOD.

ENDCLASS.
