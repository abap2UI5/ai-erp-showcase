"! <p class="shorttext synchronized" lang="en">Warehouse analysis - stock, bins, accesses</p>
"!
"! Reads through business-api:
"! <ul>
"! <li>the physical stock of the warehouse, quant by quant, with the day of
"! its goods receipt (zabaputil_if_bus_ewm_stock=>read_physical)</li>
"! <li>the storage bins with their empty indicator and their blocks
"! (zabaputil_if_bus_ewm_bin=>read_list)</li>
"! <li>the warehouse tasks confirmed in the period
"! (zabaputil_if_bus_ewm_wt=>read_confirmed_list) - each one access to its
"! source bin and one to its destination bin, and one move at the day and
"! hour of its confirmation (CONFIRMED_AT)</li>
"! </ul>
"! Not confirmed on a system.
CLASS zcerp_cl_ewm_ana_source_live DEFINITION
  PUBLIC
  FINAL
  CREATE PUBLIC.

  PUBLIC SECTION.
    INTERFACES zcerp_if_ewm_ana_source.

    "! At most that many bins and tasks are read
    CONSTANTS c_max_rows TYPE i VALUE 20000.

    "! The accesses of confirmed tasks: one to the source, one to the
    "! destination bin of each
    CLASS-METHODS accesses_of
      IMPORTING
        tasks         TYPE zabaputil_if_bus_ewm_wt=>ty_t_ordim_c
      RETURNING
        VALUE(result) TYPE zcerp_if_ewm_ana_source=>ty_t_access.

    "! The day and hour each confirmed task was confirmed at; a task
    "! without a confirmation time is left out
    CLASS-METHODS moves_of
      IMPORTING
        tasks         TYPE zabaputil_if_bus_ewm_wt=>ty_t_ordim_c
      RETURNING
        VALUE(result) TYPE zcerp_if_ewm_ana_source=>ty_t_move.

  PROTECTED SECTION.
  PRIVATE SECTION.
ENDCLASS.


CLASS zcerp_cl_ewm_ana_source_live IMPLEMENTATION.

  METHOD zcerp_if_ewm_ana_source~analysis_read.

    DATA lt_bapiret TYPE zabaputil_cl_util_util_context=>ty_t_bapiret.
    DATA lv_error   TYPE abap_bool.
    DATA lv_since   TYPE timestamp.
    DATA lv_stamp   TYPE timestampl.

    CLEAR: quants, bins, accesses, moves, messages.

    IF warehouse IS INITIAL.
      INSERT `Please enter a warehouse number.` INTO TABLE messages.
      RETURN.
    ENDIF.
    DATA(lv_warehouse) = to_upper( warehouse ).
    DATA(lv_now)       = zabaputil_cl_util_util_context=>time_get_timestampl( ).
    DATA(lv_today)     = zabaputil_cl_util_util_context=>time_get_date_by_stampl( lv_now ).

    zabaputil_cl_bus_factory=>ewm_stock( )->read_physical( EXPORTING iv_lgnum    = lv_warehouse
                                                           IMPORTING et_stock    = DATA(lt_stock)
                                                                     ev_is_error = lv_error
                                                                     et_bapiret  = lt_bapiret ).
    IF lv_error = abap_true.
      messages = zabaputil_cl_util_util_context=>msg_get_texts( lt_bapiret ).
      RETURN.
    ENDIF.
    LOOP AT lt_stock INTO DATA(ls_stock).
      DATA(lv_received) = ls_stock-ui_wdatu.
      IF lv_received IS INITIAL AND ls_stock-wdatu IS NOT INITIAL.
        lv_stamp    = ls_stock-wdatu.
        lv_received = zabaputil_cl_util_util_context=>time_get_date_by_stampl( lv_stamp ).
      ENDIF.
      INSERT VALUE #( bin           = condense( ls_stock-lgpla )
                      storage_type  = condense( ls_stock-lgtyp )
                      product       = condense( ls_stock-matnr )
                      description   = condense( ls_stock-maktx )
                      quantity      = ls_stock-quan
                      unit          = condense( ls_stock-meins )
                      handling_unit = condense( ls_stock-huident )
                      received      = lv_received
                      age_days      = COND #( WHEN lv_received IS NOT INITIAL AND lv_received <= lv_today
                                              THEN lv_today - lv_received ) ) INTO TABLE quants.
    ENDLOOP.

    zabaputil_cl_bus_factory=>ewm_bin( )->read_list( EXPORTING iv_lgnum    = lv_warehouse
                                                               iv_max_rows = c_max_rows
                                                     IMPORTING et_data     = DATA(lt_lagp)
                                                               ev_is_error = lv_error
                                                               et_bapiret  = lt_bapiret ).
    IF lv_error = abap_true.
      messages = zabaputil_cl_util_util_context=>msg_get_texts( lt_bapiret ).
      RETURN.
    ENDIF.
    LOOP AT lt_lagp INTO DATA(ls_lagp).
      INSERT VALUE #( bin          = condense( ls_lagp-lgpla )
                      storage_type = condense( ls_lagp-lgtyp )
                      section      = condense( ls_lagp-lgber )
                      empty        = xsdbool( ls_lagp-kzler IS NOT INITIAL )
                      blocked      = xsdbool( ls_lagp-skzua IS NOT INITIAL OR ls_lagp-skzue IS NOT INITIAL ) )
             INTO TABLE bins.
    ENDLOOP.

    lv_since = trunc( zabaputil_cl_util_util_context=>time_subtract_seconds( time    = lv_now
                                                                            seconds = nmax( val1 = 1
                                                                                            val2 = days ) * 86400 ) ).
    DATA(lt_selopt) = VALUE zabaputil_cl_util_util_context=>ty_t_filter_multi(
        ( name = `CONFIRMED_AT` t_range = VALUE #( ( sign = `I` option = `GE` low = |{ lv_since }| ) ) ) ).
    zabaputil_cl_bus_factory=>ewm_wt( )->read_confirmed_list( EXPORTING iv_lgnum    = lv_warehouse
                                                                        it_selopt   = lt_selopt
                                                                        iv_max_rows = c_max_rows
                                                              IMPORTING et_data     = DATA(lt_wt)
                                                                        ev_is_error = lv_error
                                                                        et_bapiret  = lt_bapiret ).
    IF lv_error = abap_true.
      messages = zabaputil_cl_util_util_context=>msg_get_texts( lt_bapiret ).
      RETURN.
    ENDIF.
    accesses = accesses_of( lt_wt ).
    moves    = moves_of( lt_wt ).

  ENDMETHOD.

  METHOD moves_of.

    DATA lv_confirmed TYPE timestampl.

    LOOP AT tasks INTO DATA(ls_task) WHERE confirmed_at IS NOT INITIAL.
      lv_confirmed = ls_task-confirmed_at.
      INSERT VALUE #( confirmed_on   = zabaputil_cl_util_util_context=>time_get_date_by_stampl( lv_confirmed )
                      confirmed_hour = zabaputil_cl_util_util_context=>time_get_time_by_stampl( lv_confirmed ) DIV 3600 )
             INTO TABLE result.
    ENDLOOP.

  ENDMETHOD.

  METHOD accesses_of.

    DATA lt_access TYPE SORTED TABLE OF zcerp_if_ewm_ana_source=>ty_s_access WITH UNIQUE KEY bin storage_type.

    LOOP AT tasks INTO DATA(ls_task).
      DO 2 TIMES.
        DATA(lv_bin)  = condense( COND #( WHEN sy-index = 1 THEN ls_task-vlpla ELSE ls_task-nlpla ) ).
        DATA(lv_type) = condense( COND #( WHEN sy-index = 1 THEN ls_task-vltyp ELSE ls_task-nltyp ) ).
        IF lv_bin IS INITIAL.
          CONTINUE.
        ENDIF.
        READ TABLE lt_access ASSIGNING FIELD-SYMBOL(<ls_access>)
             WITH TABLE KEY bin = lv_bin storage_type = lv_type.
        IF sy-subrc <> 0.
          INSERT VALUE #( bin          = lv_bin
                          storage_type = lv_type ) INTO TABLE lt_access ASSIGNING <ls_access>.
        ENDIF.
        <ls_access>-tasks = <ls_access>-tasks + 1.
      ENDDO.
    ENDLOOP.

    result = lt_access.
    SORT result BY tasks DESCENDING bin.

  ENDMETHOD.

ENDCLASS.
