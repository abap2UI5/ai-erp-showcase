"! Mock of zabaputil_if_bus_pp_kanban - the kanban control cycles of plant 1000 and
"! their containers in zabaputil_cl_bus_mock=>pp_get( ): reading, and the status of
"! a container set as BAPI_KANBAN_CHANGESTATUS would - an empty container gets its
"! replenishment element (a purchase order, a planned order or a reservation, by the
"! strategy of its control cycle).
CLASS zabaputil_cl_bus_pp_kanban_m DEFINITION
  PUBLIC
  FINAL
  CREATE PUBLIC.

  PUBLIC SECTION.

    INTERFACES zabaputil_if_bus_pp_kanban.

  PROTECTED SECTION.
  PRIVATE SECTION.

    "! The status that follows a status in the cycle of a container: waiting and in
    "! use go to empty, empty to in process, in process to in transit when the
    "! material comes from outside (iv_moved) and to full when it is made in-house
    "! @parameter result | initial: no such status
    CLASS-METHODS status_next
      IMPORTING
        iv_pkbst      TYPE clike
        iv_moved      TYPE abap_bool
      RETURNING
        VALUE(result) TYPE string.

    "! The short text of a status (BAPI1075_3-STATUSTEXT)
    CLASS-METHODS status_text
      IMPORTING
        iv_pkbst      TYPE clike
      RETURNING
        VALUE(result) TYPE string.

ENDCLASS.


CLASS zabaputil_cl_bus_pp_kanban_m IMPLEMENTATION.

  METHOD zabaputil_if_bus_pp_kanban~read_cycles_list.

    CLEAR: et_pkhd, ev_is_error, et_bapiret.

    LOOP AT zabaputil_cl_bus_mock=>pp_get( )-t_pkhd INTO DATA(ls_pkhd).
      IF zabaputil_cl_bus_mock=>range_match( iv_value = ls_pkhd-pknum it_range = it_pknum ) = abap_false
          OR zabaputil_cl_bus_mock=>range_match( iv_value = ls_pkhd-matnr it_range = it_matnr ) = abap_false
          OR zabaputil_cl_bus_mock=>range_match( iv_value = ls_pkhd-werks it_range = it_werks ) = abap_false
          OR zabaputil_cl_bus_mock=>range_match( iv_value = ls_pkhd-prvbe it_range = it_prvbe ) = abap_false
          OR zabaputil_cl_bus_mock=>selopt_match( is_row = ls_pkhd it_selopt = it_selopt ) = abap_false.
        CONTINUE.
      ENDIF.
      INSERT ls_pkhd INTO TABLE et_pkhd.
      IF iv_max_rows > 0 AND lines( et_pkhd ) >= iv_max_rows.
        EXIT.
      ENDIF.
    ENDLOOP.

    zabaputil_cl_util_util_context=>bapi_finish( CHANGING ct_bapiret  = et_bapiret
                                                          cv_is_error = ev_is_error ).

  ENDMETHOD.

  METHOD zabaputil_if_bus_pp_kanban~read_list.

    CLEAR: et_pkps, ev_is_error, et_bapiret.

    LOOP AT zabaputil_cl_bus_mock=>pp_get( )-t_pkps INTO DATA(ls_pkps).
      IF zabaputil_cl_bus_mock=>range_match( iv_value = ls_pkps-pkkey it_range = it_pkkey ) = abap_false
          OR zabaputil_cl_bus_mock=>range_match( iv_value = ls_pkps-pknum it_range = it_pknum ) = abap_false
          OR zabaputil_cl_bus_mock=>range_match( iv_value = ls_pkps-pkbst it_range = it_pkbst ) = abap_false
          OR zabaputil_cl_bus_mock=>selopt_match( is_row = ls_pkps it_selopt = it_selopt ) = abap_false.
        CONTINUE.
      ENDIF.
      INSERT ls_pkps INTO TABLE et_pkps.
      IF iv_max_rows > 0 AND lines( et_pkps ) >= iv_max_rows.
        EXIT.
      ENDIF.
    ENDLOOP.

    zabaputil_cl_util_util_context=>bapi_finish( CHANGING ct_bapiret  = et_bapiret
                                                          cv_is_error = ev_is_error ).

  ENDMETHOD.

  METHOD zabaputil_if_bus_pp_kanban~set_status.

    DATA ls_pkhd   TYPE zabaputil_if_bus_pp_kanban=>ty_s_pkhd.
    DATA lv_status TYPE string.
    DATA lv_number TYPE n LENGTH 10.
    DATA lv_po     TYPE n LENGTH 8.
    DATA lv_index  TYPE i.

    CLEAR: et_result, ev_is_error, et_bapiret.

    DATA(ls_pp) = zabaputil_cl_bus_mock=>pp_get( ).
    DATA(lv_key) = zabaputil_cl_bus_mock=>plain( iv_pkkey ).
    DATA(ls_now) = zabaputil_cl_util_util_context=>time_get_utc_now( ).

    LOOP AT ls_pp-t_pkps INTO DATA(ls_found).
      IF zabaputil_cl_bus_mock=>plain( ls_found-pkkey ) = lv_key.
        lv_index = sy-tabix.
        EXIT.
      ENDIF.
    ENDLOOP.
    IF lv_index = 0 OR lv_key IS INITIAL.
      zabaputil_cl_util_util_context=>bapi_msg_add_text( EXPORTING iv_text    = |Kanban { lv_key } does not exist|
                                                         CHANGING  ct_bapiret = et_bapiret ).
      zabaputil_cl_util_util_context=>bapi_finish( CHANGING ct_bapiret  = et_bapiret
                                                            cv_is_error = ev_is_error ).
      RETURN.
    ENDIF.
    ASSIGN ls_pp-t_pkps[ lv_index ] TO FIELD-SYMBOL(<ls_pkps>).

    READ TABLE ls_pp-t_pkhd INTO ls_pkhd WITH KEY pknum = <ls_pkps>-pknum.
    lv_status = condense( CONV string( iv_pkbst ) ).
    IF lv_status IS INITIAL.
      lv_status = status_next( iv_pkbst = <ls_pkps>-pkbst
                               iv_moved = xsdbool( ls_pkhd-pkste IS INITIAL ) ).
    ENDIF.

    IF status_text( lv_status ) IS INITIAL.
      zabaputil_cl_util_util_context=>bapi_msg_add_text( EXPORTING iv_text    = |Status { lv_status } is not a kanban status|
                                                         CHANGING  ct_bapiret = et_bapiret ).
    ELSEIF lv_status = <ls_pkps>-pkbst.
      zabaputil_cl_util_util_context=>bapi_msg_add_text(
        EXPORTING iv_text    = |Kanban { lv_key } already has the status { status_text( lv_status ) }|
        CHANGING  ct_bapiret = et_bapiret ).
    ELSEIF lv_status = '4' AND ls_pkhd-pkste IS NOT INITIAL.
      zabaputil_cl_util_util_context=>bapi_msg_add_text(
        EXPORTING iv_text    = |Control cycle { zabaputil_cl_bus_mock=>plain( ls_pkhd-pknum ) } is replenished in-house - no transit|
        CHANGING  ct_bapiret = et_bapiret ).
    ELSE.
      <ls_pkps>-pkbst = lv_status.
      <ls_pkps>-saedt = ls_now-date.
      <ls_pkps>-saeuz = ls_now-time.
      CASE lv_status.
        WHEN '2'.
          " empty: the signal - a new replenishment element, the quantity is gone
          CLEAR: <ls_pkps>-pkimg, <ls_pkps>-ebeln, <ls_pkps>-ebelp, <ls_pkps>-plnum,
                 <ls_pkps>-rsnum, <ls_pkps>-rspos.
          lv_number = 20000 + lines( ls_pp-t_pkps ) * 10 + <ls_pkps>-pkpos.
          IF ls_pkhd-pkste IS NOT INITIAL.
            <ls_pkps>-plnum = lv_number.
          ELSEIF ls_pkhd-pkstu IS NOT INITIAL.
            <ls_pkps>-rsnum = lv_number.
            <ls_pkps>-rspos = '0001'.
          ELSE.
            lv_po = lv_number.
            <ls_pkps>-ebeln = |45{ lv_po }|.
            <ls_pkps>-ebelp = '00010'.
          ENDIF.
        WHEN '5'.
          " full: the actual quantity, else the quantity of the control cycle
          <ls_pkps>-pkimg = COND #( WHEN iv_pkimg IS SUPPLIED AND iv_pkimg > 0 THEN iv_pkimg ELSE ls_pkhd-behmg ).
      ENDCASE.

      INSERT VALUE #( kanban_id        = <ls_pkps>-pkkey
                      ctrlcyc_no       = <ls_pkps>-pknum
                      kanban_no        = <ls_pkps>-pkpos
                      material         = ls_pkhd-matnr
                      material_long    = ls_pkhd-matnr
                      plant            = ls_pkhd-werks
                      supplyarea       = ls_pkhd-prvbe
                      status           = <ls_pkps>-pkbst
                      statustext       = status_text( <ls_pkps>-pkbst )
                      kanban_qty       = ls_pkhd-behmg
                      base_uom         = ls_pkhd-meins
                      statusdate       = <ls_pkps>-saedt
                      statustime       = <ls_pkps>-saeuz
                      plannedorder_num = <ls_pkps>-plnum
                      purch_no         = <ls_pkps>-ebeln
                      reserv_no        = <ls_pkps>-rsnum
                      type             = 'S'
                      message          = |Kanban { lv_key } set to { status_text( <ls_pkps>-pkbst ) }| ) INTO TABLE et_result.
      zabaputil_cl_util_util_context=>bapi_msg_add_text(
        EXPORTING iv_text    = |Kanban { lv_key } set to { status_text( <ls_pkps>-pkbst ) }|
                  iv_type    = 'S'
        CHANGING  ct_bapiret = et_bapiret ).
      zabaputil_cl_bus_mock=>pp_set( is_pp     = ls_pp
                                     iv_commit = iv_commit ).
    ENDIF.

    zabaputil_cl_util_util_context=>bapi_finish( CHANGING ct_bapiret  = et_bapiret
                                                          cv_is_error = ev_is_error ).

  ENDMETHOD.

  METHOD status_next.

    CASE iv_pkbst.
      WHEN '1' OR '6'.
        result = `2`.
      WHEN '2'.
        result = `3`.
      WHEN '3'.
        result = COND #( WHEN iv_moved = abap_true THEN `4` ELSE `5` ).
      WHEN '4'.
        result = `5`.
      WHEN '5'.
        result = `6`.
    ENDCASE.

  ENDMETHOD.

  METHOD status_text.

    CASE iv_pkbst.
      WHEN '1'.
        result = `WAIT`.
      WHEN '2'.
        result = `EMPTY`.
      WHEN '3'.
        result = `INPROC`.
      WHEN '4'.
        result = `TRANS`.
      WHEN '5'.
        result = `FULL`.
      WHEN '6'.
        result = `IN USE`.
    ENDCASE.

  ENDMETHOD.

ENDCLASS.
