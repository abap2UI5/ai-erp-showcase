"! Mock of zabaputil_if_bus_ca_status - the status of the production orders of
"! zabaputil_cl_bus_mock=>pp_get( ). A user status is not mocked.
CLASS zabaputil_cl_bus_ca_status_m DEFINITION
  PUBLIC
  FINAL
  CREATE PUBLIC.

  PUBLIC SECTION.

    INTERFACES zabaputil_if_bus_ca_status.

  PROTECTED SECTION.
  PRIVATE SECTION.

ENDCLASS.


CLASS zabaputil_cl_bus_ca_status_m IMPLEMENTATION.

  METHOD zabaputil_if_bus_ca_status~read.

    CLEAR: et_status, ev_text_system, ev_text_user, ev_is_error, et_bapiret.

    " the statuses of the sample are those of the production orders; their texts
    " in the order of the status numbers, as the system writes them
    DATA(lv_objnr) = to_upper( condense( |{ iv_objnr }| ) ).
    LOOP AT zabaputil_cl_bus_mock=>pp_get( )-t_status INTO DATA(ls_status) WHERE objnr = lv_objnr.
      INSERT VALUE #( stat = ls_status-stat ) INTO TABLE et_status.
      IF ev_text_system IS INITIAL.
        ev_text_system = ls_status-txt04.
      ELSE.
        ev_text_system = |{ ev_text_system }  { ls_status-txt04 }|.
      ENDIF.
    ENDLOOP.

    IF et_status IS INITIAL.
      zabaputil_cl_util_util_context=>bapi_msg_add_text( EXPORTING iv_text    = |Object { lv_objnr } has no status|
                                                         CHANGING  ct_bapiret = et_bapiret ).
    ENDIF.

    zabaputil_cl_util_util_context=>bapi_finish( CHANGING ct_bapiret  = et_bapiret
                                                          cv_is_error = ev_is_error ).

  ENDMETHOD.

  METHOD zabaputil_if_bus_ca_status~check_is_set.

    " by status number (I0002) or by its short text (REL)
    DATA(lv_objnr) = to_upper( condense( |{ iv_objnr }| ) ).
    DATA(lv_stat)  = to_upper( condense( |{ iv_stat }| ) ).
    LOOP AT zabaputil_cl_bus_mock=>pp_get( )-t_status INTO DATA(ls_status) WHERE objnr = lv_objnr.
      IF ls_status-stat = lv_stat OR ls_status-txt04 = lv_stat.
        rv_result = abap_true.
        RETURN.
      ENDIF.
    ENDLOOP.

  ENDMETHOD.

  METHOD zabaputil_if_bus_ca_status~set_user_status.

    CLEAR: ev_is_error, et_bapiret.

    zabaputil_cl_util_util_context=>bapi_msg_add_text( EXPORTING iv_text    = `set_user_status( ) of ca_status is not mocked`
                                                       CHANGING  ct_bapiret = et_bapiret ).
    ev_is_error = abap_true.

  ENDMETHOD.

ENDCLASS.
