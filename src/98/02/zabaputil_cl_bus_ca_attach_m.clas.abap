"! Mock of zabaputil_if_bus_ca_attach - the attachments are kept in
"! zabaputil_cl_bus_mock=>ca_get( )-t_attach, per user; every object starts without one.
"! The content of a file is not kept, only its size.
CLASS zabaputil_cl_bus_ca_attach_m DEFINITION
  PUBLIC
  FINAL
  CREATE PUBLIC.

  PUBLIC SECTION.

    INTERFACES zabaputil_if_bus_ca_attach.

  PROTECTED SECTION.
  PRIVATE SECTION.

ENDCLASS.


CLASS zabaputil_cl_bus_ca_attach_m IMPLEMENTATION.

  METHOD zabaputil_if_bus_ca_attach~read_list.

    CLEAR: et_data, ev_is_error, et_bapiret.

    DATA(lv_type) = to_upper( condense( |{ iv_object_type }| ) ).
    DATA(lv_key) = condense( |{ iv_object_key }| ).
    LOOP AT zabaputil_cl_bus_mock=>ca_get( )-t_attach INTO DATA(ls_attach)
         WHERE object_type = lv_type AND object_key = lv_key.
      INSERT CORRESPONDING #( ls_attach ) INTO TABLE et_data.
    ENDLOOP.

    zabaputil_cl_util_util_context=>bapi_finish( CHANGING ct_bapiret  = et_bapiret
                                                          cv_is_error = ev_is_error ).

  ENDMETHOD.

  METHOD zabaputil_if_bus_ca_attach~create.

    CLEAR: ev_doc_id, ev_is_error, et_bapiret.

    DATA(lv_type) = to_upper( condense( |{ iv_object_type }| ) ).
    DATA(lv_key) = condense( |{ iv_object_key }| ).
    DATA(lv_file) = condense( |{ iv_file_name }| ).
    IF lv_type IS INITIAL OR lv_key IS INITIAL OR lv_file IS INITIAL.
      zabaputil_cl_util_util_context=>bapi_msg_add_text( EXPORTING iv_text    = `Enter an object type, an object key and a file name`
                                                         CHANGING  ct_bapiret = et_bapiret ).
    ELSE.
      DATA(ls_ca) = zabaputil_cl_bus_mock=>ca_get( ).
      ev_doc_id = |ATTACH{ lines( ls_ca-t_attach ) + 1 }|.
      DATA(lv_description) = condense( |{ iv_description }| ).
      IF lv_description IS INITIAL.
        lv_description = lv_file.
      ENDIF.
      DATA(lv_ext) = ``.
      FIND REGEX `\.([^.]+)$` IN lv_file SUBMATCHES lv_ext ##REGEX_POSIX.
      INSERT VALUE #( object_type = lv_type
                      object_key  = lv_key
                      doc_id      = ev_doc_id
                      file_name   = lv_file
                      description = lv_description
                      file_ext    = to_upper( lv_ext )
                      size        = xstrlen( iv_content )
                      created_by  = zabaputil_cl_util_util_context=>context_get_user_tech( )
                      created_on  = zabaputil_cl_util_util_context=>time_get_date_by_stampl(
                                        zabaputil_cl_util_util_context=>time_get_timestampl( ) ) )
             INTO TABLE ls_ca-t_attach.
      zabaputil_cl_bus_mock=>ca_set( is_ca     = ls_ca
                                     iv_commit = iv_commit ).
    ENDIF.

    zabaputil_cl_util_util_context=>bapi_finish( CHANGING ct_bapiret  = et_bapiret
                                                          cv_is_error = ev_is_error ).

  ENDMETHOD.

ENDCLASS.
