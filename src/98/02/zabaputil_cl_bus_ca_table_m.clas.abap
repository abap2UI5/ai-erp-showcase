"! Mock of zabaputil_if_bus_ca_table: the tables an application registered with
"! zabaputil_cl_bus_mock=>table_sample_set( ), as the test data hold them
CLASS zabaputil_cl_bus_ca_table_m DEFINITION
  PUBLIC
  FINAL
  CREATE PUBLIC.

  PUBLIC SECTION.

    INTERFACES zabaputil_if_bus_ca_table.

  PROTECTED SECTION.
  PRIVATE SECTION.

    "! The message for a table name that is not one of the customer namespace, or is no
    "! name at all - empty for a good one
    CLASS-METHODS name_check
      IMPORTING
        iv_table      TYPE clike
      RETURNING
        VALUE(result) TYPE string.

    CLASS-METHODS unknown_text
      IMPORTING
        iv_table      TYPE clike
      RETURNING
        VALUE(result) TYPE string.

ENDCLASS.


CLASS zabaputil_cl_bus_ca_table_m IMPLEMENTATION.

  METHOD name_check.

    DATA(lv_name) = to_upper( condense( CONV string( iv_table ) ) ).
    IF lv_name IS INITIAL.
      result = `Enter a table`.
    ELSEIF strlen( lv_name ) > 30
        OR NOT matches( val   = lv_name
                        regex = `[ZY][A-Z0-9_]*|/[A-Z0-9_]+/[A-Z0-9_]+` ) ##REGEX_POSIX.
      result = |{ lv_name } is no table of the customer namespace (Z, Y or /.../)|.
    ENDIF.

  ENDMETHOD.

  METHOD unknown_text.

    result = |Table { to_upper( condense( CONV string( iv_table ) ) ) } has no test data - register them with zabaputil_cl_bus_mock=>table_sample_set( )|.

  ENDMETHOD.

  METHOD zabaputil_if_bus_ca_table~read.

    DATA lr_all TYPE REF TO data.
    DATA lv_known TYPE abap_bool.
    FIELD-SYMBOLS <lt_all> TYPE STANDARD TABLE.

    CLEAR: et_data, ev_is_error, et_bapiret.

    DATA(lv_error) = name_check( iv_table ).
    IF lv_error IS INITIAL.
      CREATE DATA lr_all LIKE et_data.
      ASSIGN lr_all->* TO <lt_all>.
      zabaputil_cl_bus_mock=>table_get( EXPORTING iv_table = iv_table
                                        IMPORTING et_data  = <lt_all>
                                                  ev_known = lv_known ).
      IF lv_known = abap_false.
        lv_error = unknown_text( iv_table ).
      ENDIF.
    ENDIF.

    IF lv_error IS NOT INITIAL.
      zabaputil_cl_util_util_context=>bapi_msg_add_text( EXPORTING iv_text    = lv_error
                                                         CHANGING  ct_bapiret = et_bapiret ).
    ELSE.
      LOOP AT <lt_all> ASSIGNING FIELD-SYMBOL(<ls_row>).
        IF iv_max_rows > 0 AND lines( et_data ) >= iv_max_rows.
          EXIT.
        ENDIF.
        IF zabaputil_cl_bus_mock=>selopt_match( is_row    = <ls_row>
                                                it_selopt = it_selopt ) = abap_true.
          APPEND <ls_row> TO et_data.
        ENDIF.
      ENDLOOP.
    ENDIF.

    zabaputil_cl_util_util_context=>bapi_finish( CHANGING ct_bapiret  = et_bapiret
                                                          cv_is_error = ev_is_error ).

  ENDMETHOD.

  METHOD zabaputil_if_bus_ca_table~modify.

    DATA lv_known TYPE abap_bool.

    CLEAR: ev_is_error, et_bapiret.

    DATA(lv_error) = name_check( iv_table ).
    IF lv_error IS INITIAL.
      zabaputil_cl_bus_mock=>table_modify( EXPORTING iv_table  = iv_table
                                                     it_data   = it_data
                                                     iv_commit = iv_commit
                                           IMPORTING ev_known  = lv_known ).
      IF lv_known = abap_false.
        lv_error = unknown_text( iv_table ).
      ENDIF.
    ENDIF.
    IF lv_error IS NOT INITIAL.
      zabaputil_cl_util_util_context=>bapi_msg_add_text( EXPORTING iv_text    = lv_error
                                                         CHANGING  ct_bapiret = et_bapiret ).
    ENDIF.

    zabaputil_cl_util_util_context=>bapi_finish( CHANGING ct_bapiret  = et_bapiret
                                                          cv_is_error = ev_is_error ).

  ENDMETHOD.

  METHOD zabaputil_if_bus_ca_table~delete.

    DATA lv_known TYPE abap_bool.

    CLEAR: ev_is_error, et_bapiret.

    DATA(lv_error) = name_check( iv_table ).
    IF lv_error IS INITIAL.
      zabaputil_cl_bus_mock=>table_delete( EXPORTING iv_table  = iv_table
                                                     it_data   = it_data
                                                     iv_commit = iv_commit
                                           IMPORTING ev_known  = lv_known ).
      IF lv_known = abap_false.
        lv_error = unknown_text( iv_table ).
      ENDIF.
    ENDIF.
    IF lv_error IS NOT INITIAL.
      zabaputil_cl_util_util_context=>bapi_msg_add_text( EXPORTING iv_text    = lv_error
                                                         CHANGING  ct_bapiret = et_bapiret ).
    ENDIF.

    zabaputil_cl_util_util_context=>bapi_finish( CHANGING ct_bapiret  = et_bapiret
                                                          cv_is_error = ev_is_error ).

  ENDMETHOD.

ENDCLASS.
