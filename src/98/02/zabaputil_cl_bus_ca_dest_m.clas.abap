"! Mock of zabaputil_if_bus_ca_dest - the test data have no RFC destination: every
"! ping fails.
CLASS zabaputil_cl_bus_ca_dest_m DEFINITION
  PUBLIC
  FINAL
  CREATE PUBLIC.

  PUBLIC SECTION.

    INTERFACES zabaputil_if_bus_ca_dest.

  PROTECTED SECTION.
  PRIVATE SECTION.

ENDCLASS.


CLASS zabaputil_cl_bus_ca_dest_m IMPLEMENTATION.

  METHOD zabaputil_if_bus_ca_dest~ping.

    CLEAR: ev_is_error, et_bapiret.

    DATA(lv_destination) = condense( |{ iv_destination }| ).
    IF lv_destination IS INITIAL.
      zabaputil_cl_util_util_context=>bapi_msg_add_text( EXPORTING iv_text    = `Enter a destination`
                                                         CHANGING  ct_bapiret = et_bapiret ).
    ELSE.
      zabaputil_cl_util_util_context=>bapi_msg_add_text( EXPORTING iv_text    = |Destination { lv_destination } does not exist in the test data|
                                                         CHANGING  ct_bapiret = et_bapiret ).
    ENDIF.

    zabaputil_cl_util_util_context=>bapi_finish( CHANGING ct_bapiret  = et_bapiret
                                                          cv_is_error = ev_is_error ).

  ENDMETHOD.

ENDCLASS.
