"! Mock of zabaputil_if_bus_ca_user
CLASS zabaputil_cl_bus_ca_user_m DEFINITION
  PUBLIC
  FINAL
  CREATE PUBLIC.

  PUBLIC SECTION.

    INTERFACES zabaputil_if_bus_ca_user.

  PROTECTED SECTION.
  PRIVATE SECTION.

    "! The users of the test data: the warehouse workers of the resources in W100,
    "! the clerks who create and count documents, and some who are logged on nowhere
    CLASS-METHODS users
      RETURNING
        VALUE(result) TYPE zabaputil_if_bus_ca_user=>ty_t_user.

ENDCLASS.


CLASS zabaputil_cl_bus_ca_user_m IMPLEMENTATION.

  METHOD zabaputil_if_bus_ca_user~read_parameters.

    " a user whose parameters were never changed - one of the test data or the one logged
    " on to a test backend - has those of the sample: the organizational units of the test
    " data
    CLEAR: et_parameter, ev_is_error, et_bapiret.

    DATA(lv_bname) = to_upper( condense( CONV string( iv_bname ) ) ).
    IF lv_bname IS INITIAL.
      zabaputil_cl_util_util_context=>bapi_msg_add_text( EXPORTING iv_text    = `Enter a user`
                                                         CHANGING  ct_bapiret = et_bapiret ).
    ELSE.
      DATA(ls_ca) = zabaputil_cl_bus_mock=>ca_get( ).
      DATA(lt_sample) = zabaputil_cl_bus_mock=>ca_param_sample( ).
      IF line_exists( ls_ca-t_own[ table_line = lv_bname ] ).
        LOOP AT ls_ca-t_param INTO DATA(ls_param) WHERE bname = lv_bname.
          DATA(ls_parameter) = VALUE zabaputil_if_bus_ca_user=>ty_s_parameter( parid = ls_param-parid
                                                                               parva = ls_param-parva ).
          READ TABLE lt_sample INTO DATA(ls_sample) WITH KEY parid = ls_param-parid.
          IF sy-subrc = 0.
            ls_parameter-partxt = ls_sample-partxt.
          ENDIF.
          INSERT ls_parameter INTO TABLE et_parameter.
        ENDLOOP.
      ELSE.
        et_parameter = lt_sample.
      ENDIF.
    ENDIF.

    zabaputil_cl_util_util_context=>bapi_finish( CHANGING ct_bapiret  = et_bapiret
                                                          cv_is_error = ev_is_error ).

  ENDMETHOD.

  METHOD zabaputil_if_bus_ca_user~read_defaults.

    " every user of the test data prints on the first output device of the shipping office
    CLEAR: es_defaults, ev_is_error, et_bapiret.

    IF iv_bname IS INITIAL.
      zabaputil_cl_util_util_context=>bapi_msg_add_text( EXPORTING iv_text    = `Enter a user`
                                                         CHANGING  ct_bapiret = et_bapiret ).
    ELSE.
      es_defaults-spld  = 'PR01'.
      es_defaults-spdb  = abap_true.
      es_defaults-datfm = '1'.
      es_defaults-langu = 'E'.
    ENDIF.

    zabaputil_cl_util_util_context=>bapi_finish( CHANGING ct_bapiret  = et_bapiret
                                                          cv_is_error = ev_is_error ).

  ENDMETHOD.

  METHOD zabaputil_if_bus_ca_user~read_roles.

    " every user of the test data has the role of the sample warehouse
    CLEAR: et_role, ev_is_error, et_bapiret.

    IF iv_bname IS INITIAL.
      zabaputil_cl_util_util_context=>bapi_msg_add_text( EXPORTING iv_text    = `Enter a user`
                                                         CHANGING  ct_bapiret = et_bapiret ).
    ELSE.
      et_role = VALUE #( ( agr_name = zabaputil_cl_bus_mock=>c_ca_role
                           from_dat = '20240101'
                           to_dat   = '99991231'
                           agr_text = 'Warehouse - control center and scanner' ) ).
    ENDIF.

    zabaputil_cl_util_util_context=>bapi_finish( CHANGING ct_bapiret  = et_bapiret
                                                          cv_is_error = ev_is_error ).

  ENDMETHOD.

  METHOD zabaputil_if_bus_ca_user~change_parameters.

    " the table replaces what the user has, as the BAPI does
    DATA lt_parameter TYPE zabaputil_if_bus_ca_user=>ty_t_parameter.

    CLEAR: ev_is_error, et_bapiret.

    DATA(lv_bname) = to_upper( condense( CONV string( iv_bname ) ) ).
    IF lv_bname IS INITIAL.
      zabaputil_cl_util_util_context=>bapi_msg_add_text( EXPORTING iv_text    = `Enter a user`
                                                         CHANGING  ct_bapiret = et_bapiret ).
    ELSE.
      LOOP AT it_parameter ASSIGNING FIELD-SYMBOL(<ls_row>).
        DATA(ls_row) = VALUE zabaputil_if_bus_ca_user=>ty_s_parameter( ).
        MOVE-CORRESPONDING <ls_row> TO ls_row.
        INSERT ls_row INTO TABLE lt_parameter.
      ENDLOOP.
      LOOP AT lt_parameter INTO DATA(ls_parameter) WHERE parid IS INITIAL.
        zabaputil_cl_util_util_context=>bapi_msg_add_text( EXPORTING iv_text    = `A parameter has no ID`
                                                           CHANGING  ct_bapiret = et_bapiret ).
        EXIT.
      ENDLOOP.
    ENDIF.

    IF et_bapiret IS INITIAL.
      DATA(ls_ca) = zabaputil_cl_bus_mock=>ca_get( ).
      DELETE ls_ca-t_param WHERE bname = lv_bname.
      LOOP AT lt_parameter INTO ls_parameter.
        INSERT VALUE #( bname = lv_bname
                        parid = to_upper( ls_parameter-parid )
                        parva = ls_parameter-parva ) INTO TABLE ls_ca-t_param.
      ENDLOOP.
      IF NOT line_exists( ls_ca-t_own[ table_line = lv_bname ] ).
        INSERT lv_bname INTO TABLE ls_ca-t_own.
      ENDIF.
      zabaputil_cl_bus_mock=>ca_set( is_ca     = ls_ca
                                     iv_commit = iv_commit ).
    ENDIF.

    zabaputil_cl_util_util_context=>bapi_finish( CHANGING ct_bapiret  = et_bapiret
                                                          cv_is_error = ev_is_error ).

  ENDMETHOD.

  METHOD zabaputil_if_bus_ca_user~read_list.

    CLEAR: et_data, ev_is_error, et_bapiret.

    LOOP AT users( ) INTO DATA(ls_user).
      IF iv_max_rows > 0 AND lines( et_data ) >= iv_max_rows.
        EXIT.
      ENDIF.
      IF zabaputil_cl_bus_mock=>range_match( iv_value = ls_user-user_name
                                             it_range = it_user_name ) = abap_false
          OR zabaputil_cl_bus_mock=>selopt_match( is_row    = ls_user
                                                  it_selopt = it_selopt ) = abap_false.
        CONTINUE.
      ENDIF.
      INSERT ls_user INTO TABLE et_data.
    ENDLOOP.

    zabaputil_cl_util_util_context=>bapi_finish( CHANGING ct_bapiret  = et_bapiret
                                                          cv_is_error = ev_is_error ).

  ENDMETHOD.

  METHOD users.

    result = VALUE #(
      ( user_name = 'CLERK01'  firstname = 'User'  lastname = '01'  fullname = 'User 01' )
      ( user_name = 'CLERK02'  firstname = 'User'  lastname = '02'    fullname = 'User 02' )
      ( user_name = 'USER99'   firstname = 'User'   lastname = '99'  fullname = 'User 99' )
      ( user_name = 'SHIFT01'  firstname = 'User'   lastname = '04'   fullname = 'User 04' )
      ( user_name = 'WORKER01' firstname = 'User'   lastname = '05'  fullname = 'User 05' )
      ( user_name = 'WORKER02' firstname = 'User'    lastname = '06' fullname = 'User 06' )
      ( user_name = 'WORKER03' firstname = 'User'   lastname = '07'   fullname = 'User 07' )
      ( user_name = 'WORKER04' firstname = 'User'   lastname = '08'   fullname = 'User 08' )
      ( user_name = 'WORKER05' firstname = 'User'   lastname = '09'   fullname = 'User 09' )
      ( user_name = 'WORKER06' firstname = 'User'    lastname = '10'    fullname = 'User 10' )
      ( user_name = 'WORKER07' firstname = 'User'   lastname = '11'   fullname = 'User 11' )
      ( user_name = 'WORKER08' firstname = 'User'     lastname = '12' fullname = 'User 12' ) ).

  ENDMETHOD.

  METHOD zabaputil_if_bus_ca_user~check_authority.

    " the users of the test data may do everything
    CLEAR: ev_allowed, ev_is_error, et_bapiret.

    IF condense( |{ iv_object }| ) = `` OR condense( |{ iv_field }| ) = ``.
      zabaputil_cl_util_util_context=>bapi_msg_add_text( EXPORTING iv_text    = `Enter an authorization object and a field`
                                                         CHANGING  ct_bapiret = et_bapiret ).
    ELSE.
      ev_allowed = abap_true.
    ENDIF.

    zabaputil_cl_util_util_context=>bapi_finish( CHANGING ct_bapiret  = et_bapiret
                                                          cv_is_error = ev_is_error ).

  ENDMETHOD.

ENDCLASS.
