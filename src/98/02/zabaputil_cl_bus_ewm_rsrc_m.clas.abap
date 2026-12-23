"! Mock of zabaputil_if_bus_ewm_rsrc
CLASS zabaputil_cl_bus_ewm_rsrc_m DEFINITION
  PUBLIC
  FINAL
  CREATE PUBLIC.

  PUBLIC SECTION.

    INTERFACES zabaputil_if_bus_ewm_rsrc.

  PROTECTED SECTION.
  PRIVATE SECTION.

    "! The user a caller names, upper case - the current one when it names none
    METHODS user_get
      IMPORTING
        iv_uname      TYPE clike
      RETURNING
        VALUE(result) TYPE zabaputil_if_bus_ewm_rsrc=>ty_s_rsrc-user_name.

ENDCLASS.


CLASS zabaputil_cl_bus_ewm_rsrc_m IMPLEMENTATION.

  METHOD user_get.

    result = to_upper( condense( iv_uname ) ).
    IF result IS INITIAL.
      result = zabaputil_cl_util_util_context=>context_get_user_tech( ).
    ENDIF.

  ENDMETHOD.

  METHOD zabaputil_if_bus_ewm_rsrc~read.

    DATA lv_lgnum TYPE c LENGTH 4.
    DATA lv_rsrc  TYPE c LENGTH 18.

    CLEAR: es_resource, ev_is_error, et_bapiret.

    lv_lgnum = iv_lgnum.
    lv_rsrc  = to_upper( condense( iv_rsrc ) ).
    LOOP AT zabaputil_cl_bus_mock=>ewm_get( )-t_rsrc INTO DATA(ls_rsrc) WHERE lgnum = lv_lgnum AND rsrc = lv_rsrc.
      es_resource = ls_rsrc.
    ENDLOOP.
    IF es_resource IS INITIAL.
      zabaputil_cl_util_util_context=>bapi_msg_add_text( EXPORTING iv_text    = |Resource { lv_rsrc } does not exist in warehouse { lv_lgnum }|
                                                         CHANGING  ct_bapiret = et_bapiret ).
    ENDIF.

    zabaputil_cl_util_util_context=>bapi_finish( CHANGING ct_bapiret  = et_bapiret
                                                          cv_is_error = ev_is_error ).

  ENDMETHOD.

  METHOD zabaputil_if_bus_ewm_rsrc~set.

    CLEAR: ev_is_error, et_bapiret.

    zabaputil_cl_util_util_context=>bapi_msg_add_text( EXPORTING iv_text    = `set( ) of ewm_rsrc is not mocked`
                                                       CHANGING  ct_bapiret = et_bapiret ).
    ev_is_error = abap_true.

  ENDMETHOD.

  METHOD zabaputil_if_bus_ewm_rsrc~set_user_log.

    CLEAR: ev_is_error, et_bapiret.

    zabaputil_cl_util_util_context=>bapi_msg_add_text( EXPORTING iv_text    = `set_user_log( ) of ewm_rsrc is not mocked`
                                                       CHANGING  ct_bapiret = et_bapiret ).
    ev_is_error = abap_true.

  ENDMETHOD.

  METHOD zabaputil_if_bus_ewm_rsrc~logoff.

    DATA lv_lgnum TYPE c LENGTH 4.
    DATA lv_rsrc  TYPE c LENGTH 18.
    FIELD-SYMBOLS <ls_data>  TYPE any.
    FIELD-SYMBOLS <lv_rsrc>  TYPE any.
    FIELD-SYMBOLS <ls_rsrc>  TYPE zabaputil_if_bus_ewm_rsrc=>ty_s_rsrc.

    CLEAR: ev_is_error, et_bapiret.

    DATA(ls_ewm) = zabaputil_cl_bus_mock=>ewm_get( ).
    lv_lgnum = iv_lgnum.
    IF it_data IS INITIAL.
      zabaputil_cl_util_util_context=>bapi_msg_add_text( EXPORTING iv_text    = `No resource given`
                                                         CHANGING  ct_bapiret = et_bapiret ).
    ENDIF.
    LOOP AT it_data ASSIGNING <ls_data>.
      CLEAR lv_rsrc.
      ASSIGN COMPONENT 'RSRC' OF STRUCTURE <ls_data> TO <lv_rsrc>.
      IF sy-subrc = 0.
        lv_rsrc = to_upper( condense( <lv_rsrc> ) ).
      ENDIF.
      LOOP AT ls_ewm-t_rsrc ASSIGNING <ls_rsrc> WHERE lgnum = lv_lgnum AND rsrc = lv_rsrc.
        CLEAR: <ls_rsrc>-user_name, <ls_rsrc>-actual_queue.
      ENDLOOP.
      IF sy-subrc <> 0.
        zabaputil_cl_util_util_context=>bapi_msg_add_text( EXPORTING iv_text    = |Resource { lv_rsrc } does not exist in warehouse { lv_lgnum }|
                                                           CHANGING  ct_bapiret = et_bapiret ).
      ENDIF.
    ENDLOOP.

    " all resources or none
    IF zabaputil_cl_util_util_context=>bapi_check_is_error( et_bapiret ) = abap_false.
      zabaputil_cl_bus_mock=>ewm_set( is_ewm    = ls_ewm
                                      iv_commit = iv_commit ).
    ENDIF.

    zabaputil_cl_util_util_context=>bapi_finish( CHANGING ct_bapiret  = et_bapiret
                                                          cv_is_error = ev_is_error ).

  ENDMETHOD.

  METHOD zabaputil_if_bus_ewm_rsrc~read_assigned_who.

    DATA ls_row   TYPE zabaputil_if_bus_ewm_rsrc=>ty_s_rsrc_who.
    DATA lt_idle  TYPE zabaputil_if_bus_ewm_rsrc=>ty_t_rsrc_who.
    DATA lv_lgnum TYPE c LENGTH 4.
    DATA lv_rsrc  TYPE c LENGTH 18.
    DATA lv_open  TYPE abap_bool.

    CLEAR: et_rsrc_who, ev_is_error, et_bapiret.

    DATA(ls_ewm) = zabaputil_cl_bus_mock=>ewm_get( ).
    lv_lgnum = iv_lgnum.
    lv_rsrc  = to_upper( condense( iv_rsrc ) ).
    LOOP AT ls_ewm-t_who INTO DATA(ls_who) WHERE lgnum = lv_lgnum AND rsrc = lv_rsrc AND status <> 'C' AND status <> 'A'.
      ls_row-lgnum = ls_who-lgnum.
      ls_row-rsrc  = ls_who-rsrc.
      ls_row-who   = ls_who-who.
      lv_open = abap_false.
      LOOP AT ls_ewm-t_task TRANSPORTING NO FIELDS WHERE lgnum = ls_who-lgnum AND who = ls_who-who AND tostat <> 'C'.
        lv_open = abap_true.
        EXIT.
      ENDLOOP.
      " the orders there is something to do for come first
      IF lv_open = abap_true.
        INSERT ls_row INTO TABLE et_rsrc_who.
      ELSE.
        INSERT ls_row INTO TABLE lt_idle.
      ENDIF.
    ENDLOOP.
    INSERT LINES OF lt_idle INTO TABLE et_rsrc_who.

    zabaputil_cl_util_util_context=>bapi_finish( CHANGING ct_bapiret  = et_bapiret
                                                          cv_is_error = ev_is_error ).

  ENDMETHOD.

  METHOD zabaputil_if_bus_ewm_rsrc~logon.

    DATA ls_rsrc  TYPE zabaputil_if_bus_ewm_rsrc=>ty_s_rsrc.
    DATA lv_lgnum TYPE c LENGTH 4.
    DATA lv_rsrc  TYPE c LENGTH 18.
    FIELD-SYMBOLS <ls_rsrc> TYPE zabaputil_if_bus_ewm_rsrc=>ty_s_rsrc.

    CLEAR: ev_is_error, et_bapiret.

    DATA(ls_ewm) = zabaputil_cl_bus_mock=>ewm_get( ).
    lv_lgnum = iv_lgnum.
    lv_rsrc  = to_upper( condense( iv_rsrc ) ).
    DATA(lv_user) = user_get( iv_uname ).
    LOOP AT ls_ewm-t_rsrc INTO ls_rsrc WHERE lgnum = lv_lgnum AND rsrc = lv_rsrc.
      EXIT.
    ENDLOOP.
    IF sy-subrc <> 0.
      CLEAR ls_rsrc.
      zabaputil_cl_util_util_context=>bapi_msg_add_text( EXPORTING iv_text    = |Resource { lv_rsrc } does not exist in warehouse { lv_lgnum }|
                                                         CHANGING  ct_bapiret = et_bapiret ).
    ELSEIF ls_rsrc-user_name = lv_user.
      " left as it is
      zabaputil_cl_util_util_context=>bapi_msg_add_text( EXPORTING iv_text    = |User { lv_user } is logged on to resource { lv_rsrc } already|
                                                                   iv_type    = 'S'
                                                         CHANGING  ct_bapiret = et_bapiret ).
    ELSE.
      LOOP AT ls_ewm-t_rsrc INTO DATA(ls_other) WHERE lgnum = lv_lgnum AND user_name = lv_user.
        zabaputil_cl_util_util_context=>bapi_msg_add_text(
          EXPORTING iv_text    = |User { lv_user } is logged on to resource { condense( ls_other-rsrc ) } of warehouse { lv_lgnum }|
          CHANGING  ct_bapiret = et_bapiret ).
      ENDLOOP.
      IF ls_rsrc-user_name IS NOT INITIAL AND iv_force = abap_false.
        zabaputil_cl_util_util_context=>bapi_msg_add_text(
          EXPORTING iv_text    = |User { condense( ls_rsrc-user_name ) } is logged on to resource { lv_rsrc }|
          CHANGING  ct_bapiret = et_bapiret ).
      ENDIF.
      IF zabaputil_cl_util_util_context=>bapi_check_is_error( et_bapiret ) = abap_false.
        " with iv_force the user logged on before is logged off by this
        LOOP AT ls_ewm-t_rsrc ASSIGNING <ls_rsrc> WHERE lgnum = lv_lgnum AND rsrc = lv_rsrc.
          <ls_rsrc>-user_name    = lv_user.
          <ls_rsrc>-actual_queue = <ls_rsrc>-queue.
        ENDLOOP.
        zabaputil_cl_bus_mock=>ewm_set( is_ewm    = ls_ewm
                                        iv_commit = iv_commit ).
      ENDIF.
    ENDIF.

    zabaputil_cl_util_util_context=>bapi_finish( CHANGING ct_bapiret  = et_bapiret
                                                          cv_is_error = ev_is_error ).

  ENDMETHOD.

  METHOD zabaputil_if_bus_ewm_rsrc~read_by_user.

    DATA lv_lgnum TYPE c LENGTH 4.

    CLEAR: es_resource, ev_is_error, et_bapiret.

    lv_lgnum = iv_lgnum.
    DATA(lv_user) = user_get( iv_uname ).
    LOOP AT zabaputil_cl_bus_mock=>ewm_get( )-t_rsrc INTO DATA(ls_rsrc) WHERE lgnum = lv_lgnum AND user_name = lv_user.
      es_resource = ls_rsrc.
      EXIT.
    ENDLOOP.
    IF es_resource IS INITIAL.
      zabaputil_cl_util_util_context=>bapi_msg_add_text( EXPORTING iv_text    = |User { lv_user } is not logged on to a resource of warehouse { lv_lgnum }|
                                                         CHANGING  ct_bapiret = et_bapiret ).
    ENDIF.

    zabaputil_cl_util_util_context=>bapi_finish( CHANGING ct_bapiret  = et_bapiret
                                                          cv_is_error = ev_is_error ).

  ENDMETHOD.

  METHOD zabaputil_if_bus_ewm_rsrc~read_list.

    DATA lv_lgnum TYPE c LENGTH 4.

    CLEAR: et_data, ev_is_error, et_bapiret.

    lv_lgnum = iv_lgnum.
    LOOP AT zabaputil_cl_bus_mock=>ewm_get( )-t_rsrc INTO DATA(ls_rsrc) WHERE lgnum = lv_lgnum.
      IF iv_max_rows > 0 AND lines( et_data ) >= iv_max_rows.
        EXIT.
      ENDIF.
      IF zabaputil_cl_bus_mock=>range_match( iv_value = ls_rsrc-rsrc
                                             it_range = it_rsrc ) = abap_false
          OR zabaputil_cl_bus_mock=>range_match( iv_value = ls_rsrc-rsrc_type
                                                 it_range = it_rsrc_type ) = abap_false
          OR zabaputil_cl_bus_mock=>range_match( iv_value = ls_rsrc-rsrc_grp
                                                 it_range = it_rsrc_grp ) = abap_false
          OR zabaputil_cl_bus_mock=>range_match( iv_value = ls_rsrc-user_name
                                                 it_range = it_uname ) = abap_false
          OR zabaputil_cl_bus_mock=>selopt_match( is_row    = ls_rsrc
                                                  it_selopt = it_selopt ) = abap_false.
        CONTINUE.
      ENDIF.
      INSERT ls_rsrc INTO TABLE et_data.
    ENDLOOP.

    zabaputil_cl_util_util_context=>bapi_finish( CHANGING ct_bapiret  = et_bapiret
                                                          cv_is_error = ev_is_error ).

  ENDMETHOD.

  METHOD zabaputil_if_bus_ewm_rsrc~read_memory.

    CLEAR: es_resource, ev_is_error, et_bapiret.

    zabaputil_cl_util_util_context=>bapi_msg_add_text( EXPORTING iv_text    = `read_memory( ) of ewm_rsrc is not mocked`
                                                       CHANGING  ct_bapiret = et_bapiret ).
    ev_is_error = abap_true.

  ENDMETHOD.

  METHOD zabaputil_if_bus_ewm_rsrc~read_activity.

    DATA lv_lgnum TYPE c LENGTH 4.
    DATA lv_since TYPE zabaputil_if_bus_ewm_rsrc=>ty_timestamp.
    DATA lv_hour  TYPE zabaputil_if_bus_ewm_rsrc=>ty_timestamp.
    DATA lv_rsrc  TYPE zabaputil_if_bus_ewm_rsrc=>ty_s_rsrc-rsrc.
    DATA lv_read  TYPE i.

    CLEAR: et_activity, ev_is_error, et_bapiret.

    DATA(ls_ewm) = zabaputil_cl_bus_mock=>ewm_get( ).
    lv_lgnum = to_upper( condense( iv_lgnum ) ).
    lv_since = iv_since.
    IF lv_since IS INITIAL.
      lv_since = zabaputil_cl_bus_mock=>ewm_time( 8 * 60 ).
    ENDIF.
    lv_hour = zabaputil_cl_bus_mock=>ewm_time( 60 ).
    IF lv_lgnum IS INITIAL.
      zabaputil_cl_util_util_context=>bapi_msg_add_text( EXPORTING iv_text    = `No warehouse number given`
                                                         CHANGING  ct_bapiret = et_bapiret ).
    ENDIF.

    LOOP AT ls_ewm-t_task INTO DATA(ls_task) WHERE lgnum = lv_lgnum AND tostat = 'C'.
      IF ls_task-confirmed_at < lv_since.
        CONTINUE.
      ENDIF.
      IF iv_max_rows > 0 AND lv_read >= iv_max_rows.
        EXIT.
      ENDIF.
      lv_read = lv_read + 1.

      " the resource the task names, else the one its user is logged on to
      lv_rsrc = ls_task-rsrc.
      IF lv_rsrc IS INITIAL AND ls_task-confirmed_by IS NOT INITIAL.
        LOOP AT ls_ewm-t_rsrc INTO DATA(ls_rsrc) WHERE lgnum = lv_lgnum AND user_name = ls_task-confirmed_by.
          lv_rsrc = ls_rsrc-rsrc.
          EXIT.
        ENDLOOP.
      ENDIF.
      IF lv_rsrc IS INITIAL.
        CONTINUE.
      ENDIF.

      ASSIGN et_activity[ rsrc = lv_rsrc ] TO FIELD-SYMBOL(<ls_activity>).
      IF sy-subrc <> 0.
        INSERT VALUE #( lgnum = lv_lgnum
                        rsrc  = lv_rsrc ) INTO TABLE et_activity ASSIGNING <ls_activity>.
        LOOP AT ls_ewm-t_rsrc INTO ls_rsrc WHERE lgnum = lv_lgnum AND rsrc = lv_rsrc.
          <ls_activity>-user_name = ls_rsrc-user_name.
          EXIT.
        ENDLOOP.
      ENDIF.
      <ls_activity>-tasks = <ls_activity>-tasks + 1.
      IF ls_task-confirmed_at >= lv_hour.
        <ls_activity>-tasks_hour = <ls_activity>-tasks_hour + 1.
      ENDIF.
      " where the task ended - a task to a resource has no destination bin
      IF ls_task-confirmed_at > <ls_activity>-confirmed_at
          AND ( ls_task-nlpla IS NOT INITIAL OR ls_task-vlpla IS NOT INITIAL ).
        <ls_activity>-confirmed_at = ls_task-confirmed_at.
        IF ls_task-nlpla IS NOT INITIAL.
          <ls_activity>-lgpla = ls_task-nlpla.
          <ls_activity>-lgtyp = ls_task-nltyp.
        ELSE.
          <ls_activity>-lgpla = ls_task-vlpla.
          <ls_activity>-lgtyp = ls_task-vltyp.
        ENDIF.
      ENDIF.
    ENDLOOP.
    SORT et_activity BY rsrc.

    zabaputil_cl_util_util_context=>bapi_finish( CHANGING ct_bapiret  = et_bapiret
                                                          cv_is_error = ev_is_error ).

  ENDMETHOD.

ENDCLASS.
