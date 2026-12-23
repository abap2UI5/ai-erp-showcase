"! <p class="shorttext synchronized" lang="en">Shift plan - business-api and own table</p>
"!
"! The resources of a warehouse come through business-api
"! (zabaputil_if_bus_ewm_rsrc=>read_list on /SCWM/RSRC), the users who can
"! be planned as well (zabaputil_if_bus_ca_user=>read_list), the plan from the
"! own table zcerp_ewm_shift: one row per day, shift and resource with the
"! user planned on it. Saving replaces the rows of the days shown.
"!
"! The table is read and written through business-api
"! (zabaputil_if_bus_ca_table). Its mock starts with a plan made up from the
"! resources of the warehouse of the user (sample_plan( )), from c_sample_weeks_back
"! weeks before the current week to c_sample_weeks_ahead weeks after it: this class
"! makes it when the mock reads the table first (zabaputil_if_bus_ca_table_smp).
"! Not confirmed on a system.
CLASS zcerp_cl_ewm_shift_source_live DEFINITION
  PUBLIC
  FINAL
  CREATE PUBLIC.

  PUBLIC SECTION.
    INTERFACES zcerp_if_ewm_shift_source.
    INTERFACES zabaputil_if_bus_ca_table_smp.

    "! At most that many resources and users are read
    CONSTANTS c_max_rows TYPE i VALUE 1000.
    "! The table of the plan
    CONSTANTS c_table TYPE string VALUE `ZCERP_EWM_SHIFT`.
    "! The weeks of the plan the mock of the table starts with, around the current one
    CONSTANTS c_sample_weeks_back TYPE i VALUE 4.
    CONSTANTS c_sample_weeks_ahead TYPE i VALUE 12.

    "! The Monday of the week of a day
    CLASS-METHODS monday_of
      IMPORTING
        day           TYPE d
      RETURNING
        VALUE(result) TYPE d.

    "! A plan made up for the days from - to: the resources turn through
    "! the three shifts week by week, Saturday an early shift for those on
    "! the early shift that week, Sunday is free. A resource nobody is logged on to is
    "! planned without a user every other day. On Wednesday a user works a
    "! second shift on a resource without a user - too little rest, on
    "! purpose, to show the check.
    CLASS-METHODS sample_plan
      IMPORTING
        resources     TYPE zcerp_if_ewm_shift_source=>ty_t_resource
        from          TYPE d
        to            TYPE d
      RETURNING
        VALUE(result) TYPE zcerp_if_ewm_shift_source=>ty_t_shift.

  PROTECTED SECTION.
  PRIVATE SECTION.
    TYPES ty_t_row TYPE STANDARD TABLE OF zcerp_ewm_shift WITH EMPTY KEY.

    "! The mock of the table makes its rows with this object
    METHODS sample_register.

    "! The ranges of a warehouse and the days from - to
    CLASS-METHODS selopt_of
      IMPORTING
        lgnum         TYPE clike
        from          TYPE d
        to            TYPE d
      RETURNING
        VALUE(result) TYPE zabaputil_cl_util_util_context=>ty_t_filter_multi.
ENDCLASS.


CLASS zcerp_cl_ewm_shift_source_live IMPLEMENTATION.

  METHOD zcerp_if_ewm_shift_source~resources_read.

    DATA lt_bapiret TYPE zabaputil_cl_util_util_context=>ty_t_bapiret.
    DATA lv_error   TYPE abap_bool.

    CLEAR: resources, messages.

    IF warehouse IS INITIAL.
      INSERT `Please enter a warehouse number.` INTO TABLE messages.
      RETURN.
    ENDIF.

    zabaputil_cl_bus_factory=>ewm_rsrc( )->read_list( EXPORTING iv_lgnum    = to_upper( warehouse )
                                                                iv_max_rows = c_max_rows
                                                      IMPORTING et_data     = DATA(lt_rsrc)
                                                                ev_is_error = lv_error
                                                                et_bapiret  = lt_bapiret ).
    IF lv_error = abap_true.
      messages = zabaputil_cl_util_util_context=>msg_get_texts( lt_bapiret ).
      RETURN.
    ENDIF.

    LOOP AT lt_rsrc INTO DATA(ls_rsrc).
      INSERT VALUE #( resource = condense( ls_rsrc-rsrc )
                      type     = condense( ls_rsrc-rsrc_type )
                      group    = condense( ls_rsrc-rsrc_grp )
                      user     = condense( ls_rsrc-user_name ) ) INTO TABLE resources.
    ENDLOOP.
    SORT resources BY group resource.

  ENDMETHOD.

  METHOD zcerp_if_ewm_shift_source~users_read.

    DATA lt_bapiret TYPE zabaputil_cl_util_util_context=>ty_t_bapiret.
    DATA lv_error   TYPE abap_bool.

    CLEAR: users, messages.

    zabaputil_cl_bus_factory=>ca_user( )->read_list( EXPORTING iv_max_rows = c_max_rows
                                                     IMPORTING et_data     = DATA(lt_user)
                                                               ev_is_error = lv_error
                                                               et_bapiret  = lt_bapiret ).
    IF lv_error = abap_true.
      messages = zabaputil_cl_util_util_context=>msg_get_texts( lt_bapiret ).
      RETURN.
    ENDIF.

    LOOP AT lt_user INTO DATA(ls_user).
      INSERT VALUE #( user = condense( ls_user-user_name )
                      name = condense( ls_user-fullname ) ) INTO TABLE users.
    ENDLOOP.
    SORT users BY user.

  ENDMETHOD.

  METHOD zcerp_if_ewm_shift_source~shifts_read.

    DATA lt_row TYPE ty_t_row.

    CLEAR: shifts, messages.

    sample_register( ).
    zabaputil_cl_bus_factory=>ca_table( )->read( EXPORTING iv_table    = c_table
                                                           it_selopt   = selopt_of( lgnum = to_upper( warehouse )
                                                                                    from  = from
                                                                                    to    = to )
                                                 IMPORTING et_data     = lt_row
                                                           ev_is_error = DATA(lv_error)
                                                           et_bapiret  = DATA(lt_bapiret) ).
    IF lv_error = abap_true.
      messages = zabaputil_cl_util_util_context=>msg_get_texts( lt_bapiret ).
      RETURN.
    ENDIF.
    SORT lt_row BY shift_date shift rsrc.
    LOOP AT lt_row INTO DATA(ls_row).
      INSERT VALUE #( day      = ls_row-shift_date
                      shift    = condense( ls_row-shift )
                      resource = condense( ls_row-rsrc )
                      user     = condense( ls_row-user_name ) ) INTO TABLE shifts.
    ENDLOOP.

  ENDMETHOD.

  METHOD zcerp_if_ewm_shift_source~shifts_save.

    DATA lt_row   TYPE ty_t_row.
    DATA lt_old   TYPE ty_t_row.
    DATA lv_lgnum TYPE c LENGTH 4.

    CLEAR: messages, is_error.

    IF warehouse IS INITIAL.
      INSERT `Please enter a warehouse number.` INTO TABLE messages.
      is_error = abap_true.
      RETURN.
    ENDIF.

    lv_lgnum = to_upper( warehouse ).
    LOOP AT shifts INTO DATA(ls_shift).
      INSERT VALUE #( lgnum      = lv_lgnum
                      shift_date = ls_shift-day
                      shift      = ls_shift-shift
                      rsrc       = to_upper( ls_shift-resource )
                      user_name  = to_upper( ls_shift-user ) ) INTO TABLE lt_row.
    ENDLOOP.
    DATA(lt_unique) = lt_row.
    SORT lt_unique BY lgnum shift_date shift rsrc.
    DELETE ADJACENT DUPLICATES FROM lt_unique COMPARING lgnum shift_date shift rsrc.
    IF lines( lt_unique ) <> lines( lt_row ).
      INSERT `The shift plan contains an entry twice - nothing saved.` INTO TABLE messages.
      is_error = abap_true.
      RETURN.
    ENDIF.

    " the days shown are replaced
    sample_register( ).
    DATA(li_table) = zabaputil_cl_bus_factory=>ca_table( ).
    li_table->read( EXPORTING iv_table  = c_table
                              it_selopt = selopt_of( lgnum = lv_lgnum
                                                     from  = from
                                                     to    = to )
                    IMPORTING et_data   = lt_old ).
    li_table->delete( EXPORTING iv_table    = c_table
                                it_data     = lt_old
                                iv_commit   = xsdbool( lt_row IS INITIAL )
                      IMPORTING ev_is_error = is_error ).
    IF is_error = abap_false AND lt_row IS NOT INITIAL.
      li_table->modify( EXPORTING iv_table    = c_table
                                  it_data     = lt_row
                                  iv_commit   = abap_true
                        IMPORTING ev_is_error = is_error ).
    ENDIF.
    IF is_error = abap_true.
      INSERT `The shift plan could not be saved.` INTO TABLE messages.
      RETURN.
    ENDIF.
    INSERT |{ lines( lt_row ) } entries saved.| INTO TABLE messages.

  ENDMETHOD.

  METHOD sample_plan.

    CONSTANTS lc_monday TYPE d VALUE '19000101'.
    DATA lt_shift TYPE string_table.

    lt_shift = VALUE #( ( zcerp_if_ewm_shift_source=>cs_shift-early )
                        ( zcerp_if_ewm_shift_source=>cs_shift-late )
                        ( zcerp_if_ewm_shift_source=>cs_shift-night ) ).

    DATA(lv_day) = from.
    WHILE lv_day <= to.
      DATA(lv_weekday) = ( lv_day - lc_monday ) MOD 7.
      DATA(lv_week) = ( lv_day - lc_monday ) DIV 7.
      DATA(lv_index) = 0.
      DATA(ls_first) = VALUE zcerp_if_ewm_shift_source=>ty_s_shift( ).
      DATA(lv_free) = ``.

      LOOP AT resources INTO DATA(ls_resource).
        lv_index = lv_index + 1.
        IF lv_weekday = 6.
          EXIT.
        ENDIF.
        " Saturday: only who works the early shift that week - no early
        " shift right after a late or night shift
        IF lv_weekday = 5 AND ( lv_index + lv_week ) MOD 3 <> 0.
          CONTINUE.
        ENDIF.
        IF ls_resource-user IS INITIAL.
          IF lv_free IS INITIAL.
            lv_free = ls_resource-resource.
          ENDIF.
          IF ( lv_weekday + lv_index ) MOD 2 = 1.
            CONTINUE.
          ENDIF.
        ENDIF.
        DATA(ls_shift) = VALUE zcerp_if_ewm_shift_source=>ty_s_shift(
                             day      = lv_day
                             shift    = COND #( WHEN lv_weekday = 5
                                                THEN zcerp_if_ewm_shift_source=>cs_shift-early
                                                ELSE lt_shift[ ( lv_index + lv_week ) MOD 3 + 1 ] )
                             resource = ls_resource-resource
                             user     = ls_resource-user ).
        INSERT ls_shift INTO TABLE result.
        IF ls_first IS INITIAL AND ls_shift-user IS NOT INITIAL.
          ls_first = ls_shift.
        ENDIF.
      ENDLOOP.

      " Wednesday: one user twice, on a resource nobody is logged on to
      IF lv_weekday = 2 AND ls_first IS NOT INITIAL AND lv_free IS NOT INITIAL.
        DELETE result WHERE day = lv_day AND resource = lv_free.
        INSERT VALUE #( day      = lv_day
                        shift    = COND #( WHEN ls_first-shift = zcerp_if_ewm_shift_source=>cs_shift-early
                                           THEN zcerp_if_ewm_shift_source=>cs_shift-late
                                           WHEN ls_first-shift = zcerp_if_ewm_shift_source=>cs_shift-late
                                           THEN zcerp_if_ewm_shift_source=>cs_shift-night
                                           ELSE zcerp_if_ewm_shift_source=>cs_shift-early )
                        resource = lv_free
                        user     = ls_first-user ) INTO TABLE result.
      ENDIF.

      lv_day = lv_day + 1.
    ENDWHILE.

  ENDMETHOD.

  METHOD zabaputil_if_bus_ca_table_smp~rows.

    DATA lr_rows TYPE REF TO ty_t_row.

    " the plan of the mock: made up for the resources of the warehouse of the user
    CREATE DATA lr_rows.
    result = lr_rows.
    DATA(lv_lgnum) = to_upper( zcerp_cl_99_app_source=>user_parameter( `/SCWM/LGN` ) ).
    IF lv_lgnum IS INITIAL.
      RETURN.
    ENDIF.
    me->zcerp_if_ewm_shift_source~resources_read( EXPORTING warehouse = lv_lgnum
                                                  IMPORTING resources = DATA(lt_resource) ).
    DATA(lv_monday) = monday_of( zabaputil_cl_util_util_context=>time_get_user_now( )-date ).
    LOOP AT sample_plan( resources = lt_resource
                         from      = CONV d( lv_monday - 7 * c_sample_weeks_back )
                         to        = CONV d( lv_monday + 7 * c_sample_weeks_ahead + 6 ) ) INTO DATA(ls_shift).
      INSERT VALUE #( lgnum      = lv_lgnum
                      shift_date = ls_shift-day
                      shift      = ls_shift-shift
                      rsrc       = to_upper( ls_shift-resource )
                      user_name  = to_upper( ls_shift-user ) ) INTO TABLE lr_rows->*.
    ENDLOOP.

  ENDMETHOD.

  METHOD sample_register.

    zabaputil_cl_bus_mock=>table_sample_lazy( iv_table  = c_table
                                              it_key    = VALUE #( ( `LGNUM` ) ( `SHIFT_DATE` ) ( `SHIFT` ) ( `RSRC` ) )
                                              io_sample = me ).

  ENDMETHOD.

  METHOD selopt_of.

    result = VALUE #( ( name    = `LGNUM`
                        t_range = VALUE #( ( sign = 'I' option = 'EQ' low = lgnum ) ) )
                      ( name    = `SHIFT_DATE`
                        t_range = VALUE #( ( sign = 'I' option = 'BT' low = from high = to ) ) ) ).

  ENDMETHOD.

  METHOD monday_of.

    " 1900-01-01 was a Monday
    CONSTANTS lc_monday TYPE d VALUE '19000101'.

    result = day - ( day - lc_monday ) MOD 7.

  ENDMETHOD.

ENDCLASS.
