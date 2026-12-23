"! Mock of zabaputil_if_bus_co_order - the internal orders of controlling area 1000 in
"! zabaputil_cl_bus_mock=>co_get( ): creating, reading with the status that follows from
"! their dates (created, released, completed technically, closed), the headers, the budget
"! and the line items of plan, actual and commitments.
CLASS zabaputil_cl_bus_co_order_m DEFINITION
  PUBLIC
  FINAL
  CREATE PUBLIC.

  PUBLIC SECTION.

    INTERFACES zabaputil_if_bus_co_order.

  PROTECTED SECTION.
  PRIVATE SECTION.

    "! The order types of the sample data: overhead and investment
    CONSTANTS c_order_types TYPE string VALUE `0100 0600`.

    "! The master data of an order, found with or without its leading zeros
    "! @parameter result | initial: no such order
    METHODS order_get
      IMPORTING
        is_co         TYPE zabaputil_cl_bus_mock=>ty_s_co
        iv_aufnr      TYPE clike
      RETURNING
        VALUE(result) TYPE zabaputil_if_bus_co_order=>ty_s_master_data.

    "! The header of an order as AUFK holds it
    METHODS aufk_of
      IMPORTING
        is_order      TYPE zabaputil_if_bus_co_order=>ty_s_master_data
      RETURNING
        VALUE(result) TYPE zabaputil_if_bus_co_order=>ty_s_aufk.

    "! The order number of an object number OR + order number
    METHODS aufnr_of
      IMPORTING
        iv_objnr      TYPE clike
      RETURNING
        VALUE(result) TYPE string.

ENDCLASS.


CLASS zabaputil_cl_bus_co_order_m IMPLEMENTATION.

  METHOD order_get.

    DATA(lv_aufnr) = zabaputil_cl_bus_mock=>plain( iv_aufnr ).
    IF lv_aufnr IS INITIAL.
      RETURN.
    ENDIF.
    LOOP AT is_co-t_order INTO DATA(ls_order).
      IF zabaputil_cl_bus_mock=>plain( ls_order-order ) = lv_aufnr.
        result = ls_order.
        RETURN.
      ENDIF.
    ENDLOOP.

  ENDMETHOD.

  METHOD aufk_of.

    result = VALUE #( aufnr = is_order-order
                      auart = is_order-order_type
                      autyp = '01'
                      ernam = is_order-entered_by
                      erdat = is_order-enter_date
                      aenam = is_order-changed_by
                      aedat = is_order-change_date
                      ktext = is_order-order_name
                      bukrs = is_order-comp_code
                      werks = is_order-plant
                      gsber = is_order-bus_area
                      kokrs = is_order-co_area
                      kostv = is_order-respcctr
                      waers = is_order-currency
                      phas0 = xsdbool( is_order-date_release IS INITIAL )
                      phas1 = xsdbool( is_order-date_release IS NOT INITIAL )
                      phas2 = xsdbool( is_order-date_completion IS NOT INITIAL )
                      phas3 = xsdbool( is_order-date_close IS NOT INITIAL )
                      pdat1 = is_order-pln_release
                      pdat2 = is_order-pln_completion
                      pdat3 = is_order-pln_close
                      idat1 = is_order-date_release
                      idat2 = is_order-date_completion
                      idat3 = is_order-date_close
                      objnr = |OR{ is_order-order }|
                      prctr = is_order-profit_ctr
                      kostl = is_order-cctr_posted
                      func_area = is_order-func_area_long ).

  ENDMETHOD.

  METHOD aufnr_of.

    IF strlen( iv_objnr ) > 2 AND iv_objnr(2) = 'OR'.
      result = substring( val = iv_objnr
                          off = 2 ).
    ENDIF.

  ENDMETHOD.

  METHOD zabaputil_if_bus_co_order~create.

    DATA ls_input TYPE zabaputil_if_bus_co_order=>ty_s_master_data.
    DATA lv_last  TYPE i.

    CLEAR: ev_aufnr, es_master_data, ev_is_error, et_bapiret.

    MOVE-CORRESPONDING is_master_data TO ls_input.
    DATA(ls_co) = zabaputil_cl_bus_mock=>co_get( ).
    IF ls_input-co_area IS INITIAL.
      ls_input-co_area = zabaputil_cl_bus_mock=>c_co_kokrs.
    ENDIF.
    ls_input-order_type = to_upper( condense( ls_input-order_type ) ).

    IF ls_input-order_type IS INITIAL.
      zabaputil_cl_util_util_context=>bapi_msg_add_text( EXPORTING iv_text    = `Enter an order type`
                                                         CHANGING  ct_bapiret = et_bapiret ).
    ELSEIF NOT c_order_types CS ls_input-order_type OR strlen( ls_input-order_type ) <> 4.
      zabaputil_cl_util_util_context=>bapi_msg_add_text( EXPORTING iv_text    = |Order type { ls_input-order_type } does not exist|
                                                         CHANGING  ct_bapiret = et_bapiret ).
    ENDIF.
    IF ls_input-order_name IS INITIAL.
      zabaputil_cl_util_util_context=>bapi_msg_add_text( EXPORTING iv_text    = `Enter a description of the order`
                                                         CHANGING  ct_bapiret = et_bapiret ).
    ENDIF.
    IF ls_input-co_area <> zabaputil_cl_bus_mock=>c_co_kokrs.
      zabaputil_cl_util_util_context=>bapi_msg_add_text( EXPORTING iv_text    = |Controlling area { ls_input-co_area } does not exist|
                                                         CHANGING  ct_bapiret = et_bapiret ).
    ENDIF.
    IF ls_input-comp_code IS INITIAL.
      ls_input-comp_code = '1000'.
    ELSEIF NOT line_exists( ls_co-t_csks[ bukrs = ls_input-comp_code ] ).
      zabaputil_cl_util_util_context=>bapi_msg_add_text( EXPORTING iv_text    = |Company code { ls_input-comp_code } is not assigned to { ls_input-co_area }|
                                                         CHANGING  ct_bapiret = et_bapiret ).
    ENDIF.
    IF ls_input-respcctr IS NOT INITIAL.
      DATA(lv_cctr) = zabaputil_cl_bus_mock=>plain( ls_input-respcctr ).
      CLEAR ls_input-respcctr.
      LOOP AT ls_co-t_csks INTO DATA(ls_csks).
        IF zabaputil_cl_bus_mock=>plain( ls_csks-kostl ) = lv_cctr.
          ls_input-respcctr   = ls_csks-kostl.
          ls_input-profit_ctr = COND #( WHEN ls_input-profit_ctr IS INITIAL THEN ls_csks-prctr ELSE ls_input-profit_ctr ).
        ENDIF.
      ENDLOOP.
      IF ls_input-respcctr IS INITIAL.
        zabaputil_cl_util_util_context=>bapi_msg_add_text( EXPORTING iv_text    = |Cost center { lv_cctr } does not exist|
                                                           CHANGING  ct_bapiret = et_bapiret ).
      ENDIF.
    ENDIF.
    IF ls_input-date_work_begins IS NOT INITIAL AND ls_input-date_work_ends IS NOT INITIAL
        AND ls_input-date_work_ends < ls_input-date_work_begins.
      zabaputil_cl_util_util_context=>bapi_msg_add_text( EXPORTING iv_text    = `The work ends before it begins`
                                                         CHANGING  ct_bapiret = et_bapiret ).
    ENDIF.

    IF zabaputil_cl_util_util_context=>bapi_check_is_error( et_bapiret ) = abap_false.
      LOOP AT ls_co-t_order INTO DATA(ls_order).
        lv_last = nmax( val1 = lv_last
                        val2 = CONV i( ls_order-order ) ).
      ENDLOOP.
      ls_input-order = |{ lv_last + 1 WIDTH = 12 ALIGN = RIGHT PAD = `0` }|.
      ls_input-currency    = 'EUR'.
      ls_input-plant       = COND #( WHEN ls_input-plant IS INITIAL THEN '1000' ELSE ls_input-plant ).
      ls_input-objectclass = 'OC'.
      ls_input-entered_by  = sy-uname.
      ls_input-enter_date  = zabaputil_cl_util_util_context=>time_get_utc_now( )-date.
      CLEAR: ls_input-date_release, ls_input-date_completion, ls_input-date_close.
      es_master_data = ls_input.
      IF iv_testrun = abap_false.
        ev_aufnr = ls_input-order.
        INSERT ls_input INTO TABLE ls_co-t_order.
        zabaputil_cl_bus_mock=>co_set( is_co     = ls_co
                                       iv_commit = iv_commit ).
        zabaputil_cl_util_util_context=>bapi_msg_add_text(
          EXPORTING iv_text    = |Order { zabaputil_cl_bus_mock=>plain( ev_aufnr ) } created|
                    iv_type    = 'S'
          CHANGING  ct_bapiret = et_bapiret ).
      ELSE.
        zabaputil_cl_util_util_context=>bapi_msg_add_text( EXPORTING iv_text    = `The order can be created`
                                                                     iv_type    = 'S'
                                                           CHANGING  ct_bapiret = et_bapiret ).
      ENDIF.
    ENDIF.

    zabaputil_cl_util_util_context=>bapi_finish( CHANGING ct_bapiret  = et_bapiret
                                                          cv_is_error = ev_is_error ).

  ENDMETHOD.

  METHOD zabaputil_if_bus_co_order~read.

    CLEAR: es_master_data, et_system_status, et_user_status, ev_is_error, et_bapiret.

    es_master_data = order_get( is_co    = zabaputil_cl_bus_mock=>co_get( )
                                iv_aufnr = iv_aufnr ).
    IF es_master_data IS INITIAL.
      zabaputil_cl_util_util_context=>bapi_msg_add_text(
        EXPORTING iv_text    = |Order { zabaputil_cl_bus_mock=>plain( iv_aufnr ) } does not exist|
        CHANGING  ct_bapiret = et_bapiret ).
    ELSEIF es_master_data-date_close IS NOT INITIAL.
      et_system_status = VALUE #( ( sys_status = 'I0046' sy_st_text = 'CLSD' sy_st_dscr = 'Closed' ) ).
    ELSEIF es_master_data-date_completion IS NOT INITIAL.
      et_system_status = VALUE #( ( sys_status = 'I0045' sy_st_text = 'TECO' sy_st_dscr = 'Technically completed' ) ).
    ELSEIF es_master_data-date_release IS NOT INITIAL.
      et_system_status = VALUE #( ( sys_status = 'I0002' sy_st_text = 'REL' sy_st_dscr = 'Released' ) ).
    ELSE.
      et_system_status = VALUE #( ( sys_status = 'I0001' sy_st_text = 'CRTD' sy_st_dscr = 'Created' ) ).
    ENDIF.

    zabaputil_cl_util_util_context=>bapi_finish( CHANGING ct_bapiret  = et_bapiret
                                                          cv_is_error = ev_is_error ).

  ENDMETHOD.

  METHOD zabaputil_if_bus_co_order~read_list.

    CLEAR: et_aufk, ev_is_error, et_bapiret.

    LOOP AT zabaputil_cl_bus_mock=>co_get( )-t_order INTO DATA(ls_order).
      DATA(ls_aufk) = aufk_of( ls_order ).
      IF zabaputil_cl_bus_mock=>range_match( iv_value = ls_aufk-aufnr it_range = it_aufnr ) = abap_false
          OR zabaputil_cl_bus_mock=>range_match( iv_value = ls_aufk-auart it_range = it_auart ) = abap_false
          OR zabaputil_cl_bus_mock=>range_match( iv_value = ls_aufk-autyp it_range = it_autyp ) = abap_false
          OR zabaputil_cl_bus_mock=>range_match( iv_value = ls_aufk-bukrs it_range = it_bukrs ) = abap_false
          OR zabaputil_cl_bus_mock=>range_match( iv_value = ls_aufk-kokrs it_range = it_kokrs ) = abap_false
          OR zabaputil_cl_bus_mock=>range_match( iv_value = ls_aufk-erdat it_range = it_erdat ) = abap_false
          OR zabaputil_cl_bus_mock=>selopt_match( is_row = ls_aufk it_selopt = it_selopt ) = abap_false.
        CONTINUE.
      ENDIF.
      INSERT ls_aufk INTO TABLE et_aufk.
      IF iv_max_rows > 0 AND lines( et_aufk ) >= iv_max_rows.
        EXIT.
      ENDIF.
    ENDLOOP.

    zabaputil_cl_util_util_context=>bapi_finish( CHANGING ct_bapiret  = et_bapiret
                                                          cv_is_error = ev_is_error ).

  ENDMETHOD.

  METHOD zabaputil_if_bus_co_order~read_budget.

    CLEAR: et_bpge, ev_is_error, et_bapiret.

    IF it_aufnr IS INITIAL.
      zabaputil_cl_util_util_context=>bapi_msg_add_text( EXPORTING iv_text    = `Give at least one order`
                                                         CHANGING  ct_bapiret = et_bapiret ).
    ELSE.
      LOOP AT zabaputil_cl_bus_mock=>co_get( )-t_bpge INTO DATA(ls_bpge).
        IF zabaputil_cl_bus_mock=>range_match( iv_value = aufnr_of( ls_bpge-objnr ) it_range = it_aufnr ) = abap_true.
          INSERT ls_bpge INTO TABLE et_bpge.
        ENDIF.
      ENDLOOP.
    ENDIF.

    zabaputil_cl_util_util_context=>bapi_finish( CHANGING ct_bapiret  = et_bapiret
                                                          cv_is_error = ev_is_error ).

  ENDMETHOD.

  METHOD zabaputil_if_bus_co_order~read_costs.

    CLEAR: et_coep, ev_is_error, et_bapiret.

    IF it_aufnr IS INITIAL.
      zabaputil_cl_util_util_context=>bapi_msg_add_text( EXPORTING iv_text    = `Give at least one order`
                                                         CHANGING  ct_bapiret = et_bapiret ).
    ELSE.
      LOOP AT zabaputil_cl_bus_mock=>co_get( )-t_coep INTO DATA(ls_coep).
        IF zabaputil_cl_bus_mock=>range_match( iv_value = aufnr_of( ls_coep-objnr ) it_range = it_aufnr ) = abap_false
            OR zabaputil_cl_bus_mock=>range_match( iv_value = ls_coep-wrttp it_range = it_wrttp ) = abap_false
            OR zabaputil_cl_bus_mock=>range_match( iv_value = ls_coep-budat it_range = it_budat ) = abap_false.
          CONTINUE.
        ENDIF.
        INSERT ls_coep INTO TABLE et_coep.
      ENDLOOP.
      SORT et_coep BY budat belnr buzei.
    ENDIF.

    zabaputil_cl_util_util_context=>bapi_finish( CHANGING ct_bapiret  = et_bapiret
                                                          cv_is_error = ev_is_error ).

  ENDMETHOD.

ENDCLASS.
