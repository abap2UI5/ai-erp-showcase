"! Mock of zabaputil_if_bus_ca_log - the test data hold the logs of three postings of the
"! scanner in the sample warehouse that failed, one that went through, and they answer
"! for every log object: the object is the one asked for. Two of the logs are from today,
"! two from yesterday, so that the day a person looks at has something.
CLASS zabaputil_cl_bus_ca_log_m DEFINITION
  PUBLIC
  FINAL
  CREATE PUBLIC.

  PUBLIC SECTION.

    INTERFACES zabaputil_if_bus_ca_log.

  PROTECTED SECTION.
  PRIVATE SECTION.

    TYPES:
      BEGIN OF ty_s_log,
        handle    TYPE string,
        subobject TYPE string,
        extnumber TYPE string,
        "! 0 today, 1 yesterday
        days_back TYPE i,
        altime    TYPE t,
        aluser    TYPE string,
        "! E the posting failed, S it went through
        msgty     TYPE zabaputil_if_bus_ca_log=>ty_msgty,
        text      TYPE string,
      END OF ty_s_log.
    TYPES ty_t_log TYPE STANDARD TABLE OF ty_s_log WITH EMPTY KEY.

    "! The logs of the test data
    METHODS logs
      RETURNING
        VALUE(result) TYPE ty_t_log.

ENDCLASS.


CLASS zabaputil_cl_bus_ca_log_m IMPLEMENTATION.

  METHOD logs.

    result = VALUE #(
      ( handle = `MOCKLOG1` subobject = `PICK` extnumber = `2000000101` days_back = 0 altime = '073512'
        aluser = `WORKER01` msgty = 'E' text = `Storage bin 01-02-03 is blocked for removals` )
      ( handle = `MOCKLOG2` subobject = `PUTAWAY` extnumber = `2000000102` days_back = 0 altime = '091047'
        aluser = `WORKER02` msgty = 'E' text = `Handling unit 1000000012 is not in the resource` )
      ( handle = `MOCKLOG3` subobject = `PICK` extnumber = `2000000103` days_back = 0 altime = '101530'
        aluser = `WORKER01` msgty = 'S' text = `Warehouse task confirmed` )
      ( handle = `MOCKLOG4` subobject = `PI_COUNT` extnumber = `100000101` days_back = 1 altime = '143002'
        aluser = `WORKER03` msgty = 'E' text = `Physical inventory document 100000101 is already counted` ) ).

  ENDMETHOD.

  METHOD zabaputil_if_bus_ca_log~search.

    CLEAR: et_log, ev_is_error, et_bapiret.

    DATA(lv_object) = to_upper( condense( |{ iv_object }| ) ).
    IF lv_object IS INITIAL.
      zabaputil_cl_util_util_context=>bapi_msg_add_text( EXPORTING iv_text    = `Enter a log object`
                                                         CHANGING  ct_bapiret = et_bapiret ).
    ELSE.
      DATA(lv_subobject) = to_upper( condense( |{ iv_subobject }| ) ).
      DATA(lv_extnumber) = condense( |{ iv_extnumber }| ).
      LOOP AT logs( ) INTO DATA(ls_log).
        DATA(lv_date) = CONV d( sy-datum - ls_log-days_back ).
        IF ( lv_subobject IS NOT INITIAL AND lv_subobject <> ls_log-subobject )
            OR ( lv_extnumber IS NOT INITIAL AND lv_extnumber <> ls_log-extnumber )
            OR ( iv_date_from IS NOT INITIAL AND lv_date < iv_date_from )
            OR ( iv_date_to IS NOT INITIAL AND lv_date > iv_date_to ).
          CONTINUE.
        ENDIF.
        INSERT VALUE #( log_handle = ls_log-handle
                        object     = lv_object
                        subobject  = ls_log-subobject
                        extnumber  = ls_log-extnumber
                        aldate     = lv_date
                        altime     = ls_log-altime
                        aluser     = ls_log-aluser ) INTO TABLE et_log.
      ENDLOOP.
      SORT et_log BY aldate DESCENDING altime DESCENDING.
    ENDIF.

    zabaputil_cl_util_util_context=>bapi_finish( CHANGING ct_bapiret  = et_bapiret
                                                          cv_is_error = ev_is_error ).

  ENDMETHOD.

  METHOD zabaputil_if_bus_ca_log~read_messages.

    CLEAR: et_message, ev_is_error, et_bapiret.

    DATA(lv_handle) = condense( |{ iv_log_handle }| ).
    DATA(lt_log) = logs( ).
    READ TABLE lt_log INTO DATA(ls_log) WITH KEY handle = lv_handle.
    IF sy-subrc <> 0.
      zabaputil_cl_util_util_context=>bapi_msg_add_text( EXPORTING iv_text    = |Log { lv_handle } does not exist in the test data|
                                                         CHANGING  ct_bapiret = et_bapiret ).
    ELSE.
      et_message = VALUE #( ( msgty = 'I' text = |Warehouse: { zabaputil_cl_bus_mock=>c_ewm_lgnum }| )
                            ( msgty = 'I' text = |Resource: { ls_log-aluser }| )
                            ( msgty = ls_log-msgty text = ls_log-text ) ).
    ENDIF.

    zabaputil_cl_util_util_context=>bapi_finish( CHANGING ct_bapiret  = et_bapiret
                                                          cv_is_error = ev_is_error ).

  ENDMETHOD.

ENDCLASS.
