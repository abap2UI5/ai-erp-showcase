"! Mock of zabaputil_if_bus_ca_output - the output messages and output devices of the sales
"! and distribution data (zabaputil_cl_bus_mock=>sd_get( ))
CLASS zabaputil_cl_bus_ca_output_m DEFINITION
  PUBLIC
  FINAL
  CREATE PUBLIC.

  PUBLIC SECTION.

    INTERFACES zabaputil_if_bus_ca_output.

  PROTECTED SECTION.
  PRIVATE SECTION.

    "! Processes a message of the test data: a print needs an output device that exists and
    "! is not locked; then the message is processed (status 1, date and time of processing),
    "! else it is incorrect (status 2) and ev_rcode is 4
    METHODS process
      IMPORTING
        iv_index   TYPE i
      EXPORTING
        ev_rcode   TYPE i
      CHANGING
        cs_sd      TYPE zabaputil_cl_bus_mock=>ty_s_sd
        ct_bapiret TYPE bapirettab.

    "! The row of a message in the test data, found by its key (KAPPL, OBJKY, KSCHL, SPRAS,
    "! PARNR, PARVW, ERDAT, ERUHR)
    "! @parameter result | 0: no such message - the message is in ct_bapiret
    METHODS find
      IMPORTING
        is_sd         TYPE zabaputil_cl_bus_mock=>ty_s_sd
        is_nast       TYPE zabaputil_if_bus_ca_output=>ty_s_nast
      CHANGING
        ct_bapiret    TYPE bapirettab
      RETURNING
        VALUE(result) TYPE i.

ENDCLASS.


CLASS zabaputil_cl_bus_ca_output_m IMPLEMENTATION.

  METHOD find.

    LOOP AT is_sd-t_nast INTO DATA(ls_nast).
      IF ls_nast-kappl = is_nast-kappl
          AND zabaputil_cl_bus_mock=>plain( ls_nast-objky ) = zabaputil_cl_bus_mock=>plain( is_nast-objky )
          AND ls_nast-kschl = is_nast-kschl
          AND ls_nast-spras = is_nast-spras
          AND zabaputil_cl_bus_mock=>plain( ls_nast-parnr ) = zabaputil_cl_bus_mock=>plain( is_nast-parnr )
          AND ls_nast-parvw = is_nast-parvw
          AND ls_nast-erdat = is_nast-erdat
          AND ls_nast-eruhr = is_nast-eruhr.
        result = sy-tabix.
        RETURN.
      ENDIF.
    ENDLOOP.
    zabaputil_cl_util_util_context=>bapi_msg_add_text(
      EXPORTING iv_text    = |Output { is_nast-kschl } of { zabaputil_cl_bus_mock=>plain( is_nast-objky ) } does not exist|
      CHANGING  ct_bapiret = ct_bapiret ).

  ENDMETHOD.

  METHOD process.

    FIELD-SYMBOLS <ls_nast> TYPE zabaputil_if_bus_ca_output=>ty_s_nast.

    CLEAR ev_rcode.
    DATA(ls_now) = zabaputil_cl_util_util_context=>time_get_utc_now( ).

    READ TABLE cs_sd-t_nast ASSIGNING <ls_nast> INDEX iv_index.
    IF <ls_nast>-nacha = '1'.
      READ TABLE cs_sd-t_tsp03 INTO DATA(ls_tsp03) WITH KEY padest = <ls_nast>-ldest.
      IF <ls_nast>-ldest IS INITIAL OR sy-subrc <> 0.
        ev_rcode = 4.
        zabaputil_cl_util_util_context=>bapi_msg_add_text(
          EXPORTING iv_text    = |Output { <ls_nast>-kschl } of { zabaputil_cl_bus_mock=>plain( <ls_nast>-objky ) }: no valid output device|
          CHANGING  ct_bapiret = ct_bapiret ).
      ELSEIF ls_tsp03-padisabled = abap_true.
        ev_rcode = 4.
        zabaputil_cl_util_util_context=>bapi_msg_add_text(
          EXPORTING iv_text    = |Output device { ls_tsp03-padest } is locked|
          CHANGING  ct_bapiret = ct_bapiret ).
      ENDIF.
    ENDIF.

    <ls_nast>-datvr = ls_now-date.
    <ls_nast>-uhrvr = ls_now-time.
    <ls_nast>-vstat = COND #( WHEN ev_rcode = 0 THEN '1' ELSE '2' ).

  ENDMETHOD.

  METHOD zabaputil_if_bus_ca_output~process_message.

    DATA ls_nast TYPE zabaputil_if_bus_ca_output=>ty_s_nast.

    CLEAR: ev_rcode, ev_is_error, et_bapiret.

    MOVE-CORRESPONDING is_nast TO ls_nast.
    DATA(ls_sd) = zabaputil_cl_bus_mock=>sd_get( ).
    DATA(lv_index) = find( EXPORTING is_sd      = ls_sd
                                     is_nast    = ls_nast
                           CHANGING  ct_bapiret = et_bapiret ).
    IF lv_index > 0.
      process( EXPORTING iv_index   = lv_index
               IMPORTING ev_rcode   = DATA(lv_rcode)
               CHANGING  cs_sd      = ls_sd
                         ct_bapiret = et_bapiret ).
      ev_rcode = lv_rcode.
      " the status of an incorrect processing is kept, as the module keeps it
      zabaputil_cl_bus_mock=>sd_set( is_sd     = ls_sd
                                     iv_commit = iv_commit ).
    ENDIF.

    zabaputil_cl_util_util_context=>bapi_finish( CHANGING ct_bapiret  = et_bapiret
                                                          cv_is_error = ev_is_error ).

  ENDMETHOD.

  METHOD zabaputil_if_bus_ca_output~repeat_message.

    DATA ls_nast TYPE zabaputil_if_bus_ca_output=>ty_s_nast.

    CLEAR: es_nast, ev_rcode, ev_is_error, et_bapiret.

    MOVE-CORRESPONDING is_nast TO ls_nast.
    DATA(ls_sd) = zabaputil_cl_bus_mock=>sd_get( ).
    DATA(ls_now) = zabaputil_cl_util_util_context=>time_get_utc_now( ).
    DATA(lv_index) = find( EXPORTING is_sd      = ls_sd
                                     is_nast    = ls_nast
                           CHANGING  ct_bapiret = et_bapiret ).

    IF lv_index > 0.
      READ TABLE ls_sd-t_nast INTO ls_nast INDEX lv_index.
      ls_nast-erdat = ls_now-date.
      ls_nast-eruhr = ls_now-time.
      ls_nast-usnam = zabaputil_cl_util_util_context=>context_get_user_tech( ).
      ls_nast-manue = abap_true.
      ls_nast-vstat = '0'.
      ls_nast-vsztp = '4'.
      CLEAR: ls_nast-datvr, ls_nast-uhrvr, ls_nast-cmfpnr.
      IF iv_ldest IS NOT INITIAL.
        ls_nast-ldest = to_upper( condense( iv_ldest ) ).
      ENDIF.
      INSERT ls_nast INTO TABLE ls_sd-t_nast.
      process( EXPORTING iv_index   = lines( ls_sd-t_nast )
               IMPORTING ev_rcode   = DATA(lv_rcode)
               CHANGING  cs_sd      = ls_sd
                         ct_bapiret = et_bapiret ).
      ev_rcode = lv_rcode.
      READ TABLE ls_sd-t_nast INTO es_nast INDEX lines( ls_sd-t_nast ).
      zabaputil_cl_bus_mock=>sd_set( is_sd     = ls_sd
                                     iv_commit = iv_commit ).
    ENDIF.

    zabaputil_cl_util_util_context=>bapi_finish( CHANGING ct_bapiret  = et_bapiret
                                                          cv_is_error = ev_is_error ).

  ENDMETHOD.

  METHOD zabaputil_if_bus_ca_output~read_list.

    CLEAR: et_nast, ev_is_error, et_bapiret.

    LOOP AT zabaputil_cl_bus_mock=>sd_get( )-t_nast INTO DATA(ls_nast).
      IF iv_max_rows > 0 AND lines( et_nast ) >= iv_max_rows.
        EXIT.
      ENDIF.
      IF zabaputil_cl_bus_mock=>range_match( iv_value = ls_nast-kappl
                                             it_range = it_kappl ) = abap_false
          OR zabaputil_cl_bus_mock=>range_match( iv_value = ls_nast-objky
                                                 it_range = it_objky ) = abap_false
          OR zabaputil_cl_bus_mock=>range_match( iv_value = ls_nast-kschl
                                                 it_range = it_kschl ) = abap_false
          OR zabaputil_cl_bus_mock=>range_match( iv_value = ls_nast-vstat
                                                 it_range = it_vstat ) = abap_false
          OR zabaputil_cl_bus_mock=>selopt_match( is_row    = ls_nast
                                                  it_selopt = it_selopt ) = abap_false.
        CONTINUE.
      ENDIF.
      INSERT ls_nast INTO TABLE et_nast.
    ENDLOOP.

    zabaputil_cl_util_util_context=>bapi_finish( CHANGING ct_bapiret  = et_bapiret
                                                          cv_is_error = ev_is_error ).

  ENDMETHOD.

  METHOD zabaputil_if_bus_ca_output~read_printers_list.

    CLEAR: et_tsp03, ev_is_error, et_bapiret.

    LOOP AT zabaputil_cl_bus_mock=>sd_get( )-t_tsp03 INTO DATA(ls_tsp03).
      IF iv_max_rows > 0 AND lines( et_tsp03 ) >= iv_max_rows.
        EXIT.
      ENDIF.
      IF zabaputil_cl_bus_mock=>range_match( iv_value = ls_tsp03-padest
                                             it_range = it_padest ) = abap_false
          OR zabaputil_cl_bus_mock=>range_match( iv_value = ls_tsp03-patype
                                                 it_range = it_patype ) = abap_false
          OR zabaputil_cl_bus_mock=>selopt_match( is_row    = ls_tsp03
                                                  it_selopt = it_selopt ) = abap_false.
        CONTINUE.
      ENDIF.
      INSERT ls_tsp03 INTO TABLE et_tsp03.
    ENDLOOP.

    zabaputil_cl_util_util_context=>bapi_finish( CHANGING ct_bapiret  = et_bapiret
                                                          cv_is_error = ev_is_error ).

  ENDMETHOD.

  METHOD zabaputil_if_bus_ca_output~read_printer_names_list.

    CLEAR: et_tsp03l, ev_is_error, et_bapiret.

    LOOP AT zabaputil_cl_bus_mock=>sd_get( )-t_tsp03l INTO DATA(ls_tsp03l).
      IF iv_max_rows > 0 AND lines( et_tsp03l ) >= iv_max_rows.
        EXIT.
      ENDIF.
      IF zabaputil_cl_bus_mock=>range_match( iv_value = ls_tsp03l-padest
                                             it_range = it_padest ) = abap_false
          OR zabaputil_cl_bus_mock=>range_match( iv_value = ls_tsp03l-lname
                                                 it_range = it_lname ) = abap_false
          OR zabaputil_cl_bus_mock=>selopt_match( is_row    = ls_tsp03l
                                                  it_selopt = it_selopt ) = abap_false.
        CONTINUE.
      ENDIF.
      INSERT ls_tsp03l INTO TABLE et_tsp03l.
    ENDLOOP.

    zabaputil_cl_util_util_context=>bapi_finish( CHANGING ct_bapiret  = et_bapiret
                                                          cv_is_error = ev_is_error ).

  ENDMETHOD.

ENDCLASS.
