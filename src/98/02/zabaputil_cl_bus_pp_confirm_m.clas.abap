"! Mock of zabaputil_if_bus_pp_confirm - the confirmations of the production
"! orders in zabaputil_cl_bus_mock=>pp_get( ): the proposal, posting and
"! cancelling a time ticket (yield, scrap and rework), the confirmations and the
"! reasons for scrap. Every operation of the sample has the same standard
"! values: set-up once, machine and labour time per piece. No goods movement is proposed or posted.
CLASS zabaputil_cl_bus_pp_confirm_m DEFINITION
  PUBLIC
  FINAL
  CREATE PUBLIC.

  PUBLIC SECTION.

    INTERFACES zabaputil_if_bus_pp_confirm.

    "! Set-up time of an operation, once - minutes
    CONSTANTS c_setup TYPE p LENGTH 13 DECIMALS 3 VALUE 30.
    "! Machine time per piece - minutes
    CONSTANTS c_machine TYPE p LENGTH 13 DECIMALS 3 VALUE 2.
    "! Labour time per piece - minutes
    CONSTANTS c_labor TYPE p LENGTH 13 DECIMALS 3 VALUE 3.

  PROTECTED SECTION.
  PRIVATE SECTION.

    TYPES ty_quan TYPE p LENGTH 13 DECIMALS 3.

    "! A field of a structure by its name, as text - initial when it has no such field
    METHODS field_get
      IMPORTING
        is_data       TYPE any
        iv_name       TYPE clike
      RETURNING
        VALUE(result) TYPE string.

    "! A quantity field of a structure by its name - 0 when it has no such field
    METHODS quan_get
      IMPORTING
        is_data       TYPE any
        iv_name       TYPE clike
      RETURNING
        VALUE(result) TYPE ty_quan.

    "! The order and the operation a time ticket is for
    "! @parameter es_aufk | initial: no such order
    "! @parameter es_afvc | initial: no such operation
    METHODS operation_get
      IMPORTING
        is_pp     TYPE zabaputil_cl_bus_mock=>ty_s_pp
        iv_aufnr  TYPE clike
        iv_vornr  TYPE clike
      EXPORTING
        es_aufk   TYPE zabaputil_if_bus_pp_order=>ty_s_aufk
        es_afko   TYPE zabaputil_if_bus_pp_order=>ty_s_afko
        es_afvc   TYPE zabaputil_if_bus_pp_order=>ty_s_afvc.

    "! What counts on an operation so far: neither a cancelled confirmation nor
    "! the cancellation itself
    METHODS confirmed_get
      IMPORTING
        is_pp      TYPE zabaputil_cl_bus_mock=>ty_s_pp
        iv_rueck   TYPE clike
      EXPORTING
        ev_yield   TYPE ty_quan
        ev_scrap   TYPE ty_quan
        ev_is_final TYPE abap_bool.

    "! The status of an order after a confirmation or a cancellation: CNF when
    "! every operation is finally confirmed, PCNF when anything counts
    METHODS status_update
      IMPORTING
        is_aufk TYPE zabaputil_if_bus_pp_order=>ty_s_aufk
        is_afko TYPE zabaputil_if_bus_pp_order=>ty_s_afko
      CHANGING
        cs_pp   TYPE zabaputil_cl_bus_mock=>ty_s_pp.

ENDCLASS.


CLASS zabaputil_cl_bus_pp_confirm_m IMPLEMENTATION.

  METHOD field_get.

    FIELD-SYMBOLS <lv_field> TYPE any.

    ASSIGN COMPONENT iv_name OF STRUCTURE is_data TO <lv_field>.
    IF sy-subrc = 0.
      result = condense( |{ <lv_field> }| ).
    ENDIF.

  ENDMETHOD.

  METHOD quan_get.

    FIELD-SYMBOLS <lv_field> TYPE any.

    ASSIGN COMPONENT iv_name OF STRUCTURE is_data TO <lv_field>.
    IF sy-subrc = 0.
      TRY.
          result = <lv_field>.
        CATCH cx_root.
          result = 0.
      ENDTRY.
    ENDIF.

  ENDMETHOD.

  METHOD operation_get.

    CLEAR: es_aufk, es_afko, es_afvc.

    DATA(lv_aufnr) = zabaputil_cl_bus_mock=>plain( iv_aufnr ).
    DATA(lv_vornr) = zabaputil_cl_bus_mock=>plain( iv_vornr ).
    IF lv_aufnr IS INITIAL.
      RETURN.
    ENDIF.

    LOOP AT is_pp-t_aufk INTO DATA(ls_aufk).
      IF zabaputil_cl_bus_mock=>plain( ls_aufk-aufnr ) = lv_aufnr.
        es_aufk = ls_aufk.
        EXIT.
      ENDIF.
    ENDLOOP.
    IF es_aufk IS INITIAL.
      RETURN.
    ENDIF.

    READ TABLE is_pp-t_afko INTO es_afko WITH KEY aufnr = es_aufk-aufnr.
    LOOP AT is_pp-t_afvc INTO DATA(ls_afvc) WHERE aufpl = es_afko-aufpl.
      IF zabaputil_cl_bus_mock=>plain( ls_afvc-vornr ) = lv_vornr.
        es_afvc = ls_afvc.
        EXIT.
      ENDIF.
    ENDLOOP.

  ENDMETHOD.

  METHOD confirmed_get.

    CLEAR: ev_yield, ev_scrap, ev_is_final.

    LOOP AT is_pp-t_afru INTO DATA(ls_afru) WHERE rueck = iv_rueck AND stokz IS INITIAL AND stzhl IS INITIAL.
      ev_yield = ev_yield + ls_afru-lmnga.
      ev_scrap = ev_scrap + ls_afru-xmnga.
      IF ls_afru-aueru = abap_true.
        ev_is_final = abap_true.
      ENDIF.
    ENDLOOP.

  ENDMETHOD.

  METHOD status_update.

    DATA lv_any TYPE abap_bool.
    DATA lv_all TYPE abap_bool VALUE abap_true.

    LOOP AT cs_pp-t_afvc INTO DATA(ls_afvc) WHERE aufpl = is_afko-aufpl.
      confirmed_get( EXPORTING is_pp       = cs_pp
                               iv_rueck    = ls_afvc-rueck
                     IMPORTING ev_yield    = DATA(lv_yield)
                               ev_scrap    = DATA(lv_scrap)
                               ev_is_final = DATA(lv_final) ).
      IF lv_yield + lv_scrap > 0 OR lv_final = abap_true.
        lv_any = abap_true.
      ENDIF.
      IF lv_final = abap_false.
        lv_all = abap_false.
      ENDIF.
    ENDLOOP.

    zabaputil_cl_bus_mock=>pp_status_set( EXPORTING iv_objnr    = is_aufk-objnr
                                                    iv_stat     = 'I0009'
                                                    iv_txt04    = 'CNF'
                                                    iv_inactive = xsdbool( lv_all = abap_false )
                                          CHANGING  cs_pp       = cs_pp ).
    zabaputil_cl_bus_mock=>pp_status_set( EXPORTING iv_objnr    = is_aufk-objnr
                                                    iv_stat     = 'I0010'
                                                    iv_txt04    = 'PCNF'
                                                    iv_inactive = xsdbool( lv_any = abap_false OR lv_all = abap_true )
                                          CHANGING  cs_pp       = cs_pp ).

  ENDMETHOD.

  METHOD zabaputil_if_bus_pp_confirm~read_proposal.

    DATA ls_ticket TYPE zabaputil_if_bus_pp_confirm=>ty_s_timeticket.
    FIELD-SYMBOLS <ls_in> TYPE any.

    CLEAR: et_timeticket, et_goodsmovement, et_link, ev_is_error, et_bapiret.

    DATA(ls_pp) = zabaputil_cl_bus_mock=>pp_get( ).

    LOOP AT it_timeticket ASSIGNING <ls_in>.
      DATA(lv_order)     = field_get( is_data = <ls_in>
                                      iv_name = 'ORDERID' ).
      DATA(lv_operation) = field_get( is_data = <ls_in>
                                      iv_name = 'OPERATION' ).
      operation_get( EXPORTING is_pp    = ls_pp
                               iv_aufnr = lv_order
                               iv_vornr = lv_operation
                     IMPORTING es_aufk  = DATA(ls_aufk)
                               es_afko  = DATA(ls_afko)
                               es_afvc  = DATA(ls_afvc) ).
      IF ls_aufk IS INITIAL.
        zabaputil_cl_util_util_context=>bapi_msg_add_text(
          EXPORTING iv_text    = |Production order { zabaputil_cl_bus_mock=>plain( lv_order ) } does not exist|
          CHANGING  ct_bapiret = et_bapiret ).
        CONTINUE.
      ENDIF.
      IF ls_afvc IS INITIAL.
        zabaputil_cl_util_util_context=>bapi_msg_add_text(
          EXPORTING iv_text    = |Operation { lv_operation } does not exist in order { zabaputil_cl_bus_mock=>plain( lv_order ) }|
          CHANGING  ct_bapiret = et_bapiret ).
        CONTINUE.
      ENDIF.

      confirmed_get( EXPORTING is_pp    = ls_pp
                               iv_rueck = ls_afvc-rueck
                     IMPORTING ev_yield = DATA(lv_yield)
                               ev_scrap = DATA(lv_scrap) ).

      CLEAR ls_ticket.
      ls_ticket-conf_no        = ls_afvc-rueck.
      ls_ticket-orderid        = ls_aufk-aufnr.
      ls_ticket-operation      = ls_afvc-vornr.
      ls_ticket-plant          = ls_afvc-werks.
      ls_ticket-postg_date     = zabaputil_cl_util_util_context=>time_get_utc_now( )-date.
      ls_ticket-conf_quan_unit = ls_afko-gmein.
      ls_ticket-scrap          = quan_get( is_data = <ls_in>
                                           iv_name = 'SCRAP' ).
      LOOP AT ls_pp-t_crhd INTO DATA(ls_crhd) WHERE objid = ls_afvc-arbid.
        ls_ticket-work_cntr = ls_crhd-arbpl.
        EXIT.
      ENDLOOP.

      " the yield given, else what is open - never below zero
      ls_ticket-yield = quan_get( is_data = <ls_in>
                                  iv_name = 'YIELD' ).
      IF ls_ticket-yield <= 0.
        ls_ticket-yield = nmax( val1 = 0
                                val2 = ls_afko-gamng - lv_yield - lv_scrap ).
      ENDIF.
      IF ls_ticket-yield > 0 AND lv_yield + lv_scrap + ls_ticket-yield >= ls_afko-gamng.
        ls_ticket-fin_conf = abap_true.
      ENDIF.

      " the activities: set-up once - not again once something was confirmed
      ls_ticket-conf_acti_unit1 = 'MIN'.
      ls_ticket-conf_acti_unit2 = 'MIN'.
      ls_ticket-conf_acti_unit3 = 'MIN'.
      IF lv_yield + lv_scrap = 0.
        ls_ticket-conf_activity1 = c_setup.
      ENDIF.
      ls_ticket-conf_activity2 = ls_ticket-yield * c_machine.
      ls_ticket-conf_activity3 = ls_ticket-yield * c_labor.
      INSERT ls_ticket INTO TABLE et_timeticket.
    ENDLOOP.

    zabaputil_cl_util_util_context=>bapi_finish( CHANGING ct_bapiret  = et_bapiret
                                                          cv_is_error = ev_is_error ).

  ENDMETHOD.

  METHOD zabaputil_if_bus_pp_confirm~create.

    DATA ls_afru   TYPE zabaputil_if_bus_pp_confirm=>ty_s_afru.
    DATA lt_afru   TYPE zabaputil_if_bus_pp_confirm=>ty_t_afru.
    DATA lv_date   TYPE string.
    DATA lv_rmzhl  TYPE i.
    DATA lv_row    TYPE i.
    FIELD-SYMBOLS <ls_in> TYPE any.

    CLEAR: et_detail_return, ev_is_error, et_bapiret.

    DATA(ls_pp) = zabaputil_cl_bus_mock=>pp_get( ).
    DATA(lv_today) = zabaputil_cl_util_util_context=>time_get_utc_now( )-date.

    IF it_timeticket IS INITIAL.
      zabaputil_cl_util_util_context=>bapi_msg_add_text( EXPORTING iv_text    = `No time ticket given`
                                                         CHANGING  ct_bapiret = et_bapiret ).
    ENDIF.

    LOOP AT it_timeticket ASSIGNING <ls_in>.
      DATA(lv_order)     = field_get( is_data = <ls_in>
                                      iv_name = 'ORDERID' ).
      DATA(lv_operation) = field_get( is_data = <ls_in>
                                      iv_name = 'OPERATION' ).
      DATA(lv_plain)     = zabaputil_cl_bus_mock=>plain( lv_order ).
      operation_get( EXPORTING is_pp    = ls_pp
                               iv_aufnr = lv_order
                               iv_vornr = lv_operation
                     IMPORTING es_aufk  = DATA(ls_aufk)
                               es_afvc  = DATA(ls_afvc) ).

      CLEAR ls_afru.
      ls_afru-lmnga = quan_get( is_data = <ls_in>
                                iv_name = 'YIELD' ).
      ls_afru-xmnga = quan_get( is_data = <ls_in>
                                iv_name = 'SCRAP' ).
      ls_afru-rmnga = quan_get( is_data = <ls_in>
                                iv_name = 'REWORK' ).

      IF ls_aufk IS INITIAL.
        zabaputil_cl_util_util_context=>bapi_msg_add_text( EXPORTING iv_text    = |Production order { lv_plain } does not exist|
                                                           CHANGING  ct_bapiret = et_bapiret ).
        CONTINUE.
      ELSEIF ls_aufk-phas2 = abap_true OR ls_aufk-phas3 = abap_true.
        zabaputil_cl_util_util_context=>bapi_msg_add_text( EXPORTING iv_text    = |Order { lv_plain } is completed technically - no confirmation|
                                                           CHANGING  ct_bapiret = et_bapiret ).
        CONTINUE.
      ELSEIF ls_aufk-phas1 = abap_false.
        zabaputil_cl_util_util_context=>bapi_msg_add_text( EXPORTING iv_text    = |Order { lv_plain } is not released|
                                                           CHANGING  ct_bapiret = et_bapiret ).
        CONTINUE.
      ELSEIF ls_afvc IS INITIAL.
        zabaputil_cl_util_util_context=>bapi_msg_add_text( EXPORTING iv_text    = |Operation { lv_operation } does not exist in order { lv_plain }|
                                                           CHANGING  ct_bapiret = et_bapiret ).
        CONTINUE.
      ENDIF.

      confirmed_get( EXPORTING is_pp       = ls_pp
                               iv_rueck    = ls_afvc-rueck
                     IMPORTING ev_is_final = DATA(lv_final) ).
      IF lv_final = abap_true.
        zabaputil_cl_util_util_context=>bapi_msg_add_text( EXPORTING iv_text    = |Operation { ls_afvc-vornr } is finally confirmed|
                                                           CHANGING  ct_bapiret = et_bapiret ).
        CONTINUE.
      ENDIF.
      IF ls_afru-lmnga < 0 OR ls_afru-xmnga < 0 OR ls_afru-rmnga < 0
          OR ( ls_afru-lmnga = 0 AND ls_afru-xmnga = 0 AND ls_afru-rmnga = 0 ).
        zabaputil_cl_util_util_context=>bapi_msg_add_text( EXPORTING iv_text    = `Enter a yield, a scrap or a rework quantity`
                                                           CHANGING  ct_bapiret = et_bapiret ).
        CONTINUE.
      ENDIF.

      " the next counter of the confirmation number - also past the tickets of this call
      lv_rmzhl = 0.
      LOOP AT ls_pp-t_afru INTO DATA(ls_previous) WHERE rueck = ls_afvc-rueck.
        lv_rmzhl = nmax( val1 = lv_rmzhl
                         val2 = CONV i( ls_previous-rmzhl ) ).
      ENDLOOP.
      LOOP AT lt_afru INTO ls_previous WHERE rueck = ls_afvc-rueck.
        lv_rmzhl = nmax( val1 = lv_rmzhl
                         val2 = CONV i( ls_previous-rmzhl ) ).
      ENDLOOP.

      ls_afru-rueck = ls_afvc-rueck.
      ls_afru-rmzhl = lv_rmzhl + 1.
      ls_afru-aufnr = ls_aufk-aufnr.
      ls_afru-aufpl = ls_afvc-aufpl.
      ls_afru-aplzl = ls_afvc-aplzl.
      ls_afru-vornr = ls_afvc-vornr.
      ls_afru-arbid = ls_afvc-arbid.
      ls_afru-werks = ls_afvc-werks.
      ls_afru-ersda = lv_today.
      ls_afru-ernam = zabaputil_cl_util_util_context=>context_get_user_tech( ).
      ls_afru-budat = lv_today.
      lv_date = field_get( is_data = <ls_in>
                           iv_name = 'POSTG_DATE' ).
      IF strlen( lv_date ) = 8 AND lv_date CO '0123456789' AND lv_date <> '00000000'.
        ls_afru-budat = lv_date.
      ENDIF.
      ls_afru-aueru = xsdbool( field_get( is_data = <ls_in>
                                          iv_name = 'FIN_CONF' ) IS NOT INITIAL ).
      ls_afru-grund = to_upper( field_get( is_data = <ls_in>
                                           iv_name = 'DEV_REASON' ) ).
      ls_afru-ltxa1 = field_get( is_data = <ls_in>
                                 iv_name = 'CONF_TEXT' ).
      ls_afru-meinh = to_upper( field_get( is_data = <ls_in>
                                           iv_name = 'CONF_QUAN_UNIT' ) ).
      ls_afru-ism01 = quan_get( is_data = <ls_in>
                                iv_name = 'CONF_ACTIVITY1' ).
      ls_afru-ism02 = quan_get( is_data = <ls_in>
                                iv_name = 'CONF_ACTIVITY2' ).
      ls_afru-ism03 = quan_get( is_data = <ls_in>
                                iv_name = 'CONF_ACTIVITY3' ).
      ls_afru-ile01 = to_upper( field_get( is_data = <ls_in>
                                           iv_name = 'CONF_ACTI_UNIT1' ) ).
      ls_afru-ile02 = to_upper( field_get( is_data = <ls_in>
                                           iv_name = 'CONF_ACTI_UNIT2' ) ).
      ls_afru-ile03 = to_upper( field_get( is_data = <ls_in>
                                           iv_name = 'CONF_ACTI_UNIT3' ) ).
      READ TABLE ls_pp-t_afko INTO DATA(ls_afko) WITH KEY aufnr = ls_aufk-aufnr.
      IF ls_afru-meinh IS INITIAL.
        ls_afru-meinh = ls_afko-gmein.
      ENDIF.
      ls_afru-gmein = ls_afko-gmein.
      INSERT ls_afru INTO TABLE lt_afru.
    ENDLOOP.

    " all time tickets or none
    IF zabaputil_cl_util_util_context=>bapi_check_is_error( et_bapiret ) = abap_false.
      LOOP AT lt_afru INTO ls_afru.
        INSERT ls_afru INTO TABLE ls_pp-t_afru.
        lv_row = lv_row + 1.
        INSERT VALUE #( type     = 'S'
                        message  = |Confirmation { zabaputil_cl_bus_mock=>plain( ls_afru-rueck ) }/{ zabaputil_cl_bus_mock=>plain( ls_afru-rmzhl ) } saved|
                        row      = lv_row
                        conf_no  = ls_afru-rueck
                        conf_cnt = ls_afru-rmzhl ) INTO TABLE et_detail_return.
      ENDLOOP.
      LOOP AT lt_afru INTO ls_afru.
        READ TABLE ls_pp-t_aufk INTO ls_aufk WITH KEY aufnr = ls_afru-aufnr.
        READ TABLE ls_pp-t_afko INTO ls_afko WITH KEY aufnr = ls_afru-aufnr.
        status_update( EXPORTING is_aufk = ls_aufk
                                 is_afko = ls_afko
                       CHANGING  cs_pp   = ls_pp ).
      ENDLOOP.
      zabaputil_cl_bus_mock=>pp_set( is_pp     = ls_pp
                                     iv_commit = iv_commit ).
    ENDIF.

    zabaputil_cl_util_util_context=>bapi_finish( CHANGING ct_bapiret  = et_bapiret
                                                          cv_is_error = ev_is_error ).

  ENDMETHOD.

  METHOD zabaputil_if_bus_pp_confirm~cancel.

    DATA lv_rmzhl TYPE i.
    DATA lv_index TYPE i.

    CLEAR: ev_is_error, et_bapiret.

    DATA(ls_pp) = zabaputil_cl_bus_mock=>pp_get( ).
    DATA(lv_rueck) = zabaputil_cl_bus_mock=>plain( iv_rueck ).
    DATA(lv_count) = zabaputil_cl_bus_mock=>plain( iv_rmzhl ).

    LOOP AT ls_pp-t_afru INTO DATA(ls_afru) WHERE stzhl IS INITIAL.
      IF zabaputil_cl_bus_mock=>plain( ls_afru-rueck ) = lv_rueck AND zabaputil_cl_bus_mock=>plain( ls_afru-rmzhl ) = lv_count.
        lv_index = sy-tabix.
        EXIT.
      ENDIF.
    ENDLOOP.

    IF lv_index = 0 OR lv_rueck IS INITIAL.
      zabaputil_cl_util_util_context=>bapi_msg_add_text( EXPORTING iv_text    = |Confirmation { lv_rueck }/{ lv_count } does not exist|
                                                         CHANGING  ct_bapiret = et_bapiret ).
    ELSEIF ls_afru-stokz = abap_true.
      zabaputil_cl_util_util_context=>bapi_msg_add_text( EXPORTING iv_text    = |Confirmation { lv_rueck }/{ lv_count } is already cancelled|
                                                         CHANGING  ct_bapiret = et_bapiret ).
    ELSE.
      " the confirmation carries the flag, the cancellation is a row of its own
      ls_pp-t_afru[ lv_index ]-stokz = abap_true.
      LOOP AT ls_pp-t_afru INTO DATA(ls_previous) WHERE rueck = ls_afru-rueck.
        lv_rmzhl = nmax( val1 = lv_rmzhl
                         val2 = CONV i( ls_previous-rmzhl ) ).
      ENDLOOP.
      DATA(ls_cancel) = ls_afru.
      ls_cancel-rmzhl = lv_rmzhl + 1.
      ls_cancel-stzhl = ls_afru-rmzhl.
      ls_cancel-budat = iv_budat.
      ls_cancel-ersda = zabaputil_cl_util_util_context=>time_get_utc_now( )-date.
      ls_cancel-ernam = zabaputil_cl_util_util_context=>context_get_user_tech( ).
      CLEAR ls_cancel-aueru.
      INSERT ls_cancel INTO TABLE ls_pp-t_afru.

      READ TABLE ls_pp-t_aufk INTO DATA(ls_aufk) WITH KEY aufnr = ls_afru-aufnr.
      READ TABLE ls_pp-t_afko INTO DATA(ls_afko) WITH KEY aufnr = ls_afru-aufnr.
      status_update( EXPORTING is_aufk = ls_aufk
                               is_afko = ls_afko
                     CHANGING  cs_pp   = ls_pp ).
      zabaputil_cl_bus_mock=>pp_set( is_pp     = ls_pp
                                     iv_commit = iv_commit ).
    ENDIF.

    zabaputil_cl_util_util_context=>bapi_finish( CHANGING ct_bapiret  = et_bapiret
                                                          cv_is_error = ev_is_error ).

  ENDMETHOD.

  METHOD zabaputil_if_bus_pp_confirm~read_list.

    CLEAR: et_afru, ev_is_error, et_bapiret.

    LOOP AT zabaputil_cl_bus_mock=>pp_get( )-t_afru INTO DATA(ls_afru).
      IF zabaputil_cl_bus_mock=>range_match( iv_value = ls_afru-rueck it_range = it_rueck ) = abap_false
          OR zabaputil_cl_bus_mock=>range_match( iv_value = ls_afru-rmzhl it_range = it_rmzhl ) = abap_false
          OR zabaputil_cl_bus_mock=>range_match( iv_value = ls_afru-aufnr it_range = it_aufnr ) = abap_false
          OR zabaputil_cl_bus_mock=>range_match( iv_value = ls_afru-budat it_range = it_budat ) = abap_false
          OR zabaputil_cl_bus_mock=>selopt_match( is_row = ls_afru it_selopt = it_selopt ) = abap_false.
        CONTINUE.
      ENDIF.
      INSERT ls_afru INTO TABLE et_afru.
      IF iv_max_rows > 0 AND lines( et_afru ) >= iv_max_rows.
        EXIT.
      ENDIF.
    ENDLOOP.

    zabaputil_cl_util_util_context=>bapi_finish( CHANGING ct_bapiret  = et_bapiret
                                                          cv_is_error = ev_is_error ).

  ENDMETHOD.

  METHOD zabaputil_if_bus_pp_confirm~read_reasons_list.

    CLEAR: et_trugt, ev_is_error, et_bapiret.

    " the reasons of the sample have one text, whatever the language: it_spras
    " restricts nothing
    LOOP AT zabaputil_cl_bus_mock=>pp_get( )-t_trugt INTO DATA(ls_trugt).
      IF zabaputil_cl_bus_mock=>range_match( iv_value = ls_trugt-werks it_range = it_werks ) = abap_false
          OR zabaputil_cl_bus_mock=>range_match( iv_value = ls_trugt-grund it_range = it_grund ) = abap_false
          OR zabaputil_cl_bus_mock=>selopt_match( is_row = ls_trugt it_selopt = it_selopt ) = abap_false.
        CONTINUE.
      ENDIF.
      INSERT ls_trugt INTO TABLE et_trugt.
      IF iv_max_rows > 0 AND lines( et_trugt ) >= iv_max_rows.
        EXIT.
      ENDIF.
    ENDLOOP.

    zabaputil_cl_util_util_context=>bapi_finish( CHANGING ct_bapiret  = et_bapiret
                                                          cv_is_error = ev_is_error ).

  ENDMETHOD.

ENDCLASS.
