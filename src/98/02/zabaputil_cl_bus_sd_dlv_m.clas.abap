"! Mock of zabaputil_if_bus_sd_dlv
CLASS zabaputil_cl_bus_sd_dlv_m DEFINITION
  PUBLIC
  FINAL
  CREATE PUBLIC.

  PUBLIC SECTION.

    INTERFACES zabaputil_if_bus_sd_dlv.

  PROTECTED SECTION.
  PRIVATE SECTION.

    "! A delivery that may still be changed: it exists and its goods issue is not posted
    "! @parameter result | initial: it may not - the reason is in ct_bapiret
    METHODS changeable
      IMPORTING
        is_sd         TYPE zabaputil_cl_bus_mock=>ty_s_sd
        iv_vbeln      TYPE clike
      CHANGING
        ct_bapiret    TYPE bapirettab
      RETURNING
        VALUE(result) TYPE zabaputil_if_bus_sd_dlv=>ty_s_likp.

    "! An item of a delivery
    "! @parameter result | initial: no such item - the message is in ct_bapiret
    METHODS item_find
      IMPORTING
        is_sd         TYPE zabaputil_cl_bus_mock=>ty_s_sd
        iv_vbeln      TYPE clike
        iv_posnr      TYPE clike
      CHANGING
        ct_bapiret    TYPE bapirettab
      RETURNING
        VALUE(result) TYPE zabaputil_if_bus_sd_dlv=>ty_s_lips.

    "! A handling unit packed for a delivery
    "! @parameter result | initial: no such handling unit - the message is in ct_bapiret
    METHODS hu_find
      IMPORTING
        is_sd         TYPE zabaputil_cl_bus_mock=>ty_s_sd
        is_likp       TYPE zabaputil_if_bus_sd_dlv=>ty_s_likp
        iv_exidv      TYPE clike
      CHANGING
        ct_bapiret    TYPE bapirettab
      RETURNING
        VALUE(result) TYPE zabaputil_if_bus_sd_hu=>ty_s_vekp.

    "! abap_true when a document category matches a range - case matters: R is a goods
    "! issue, h its reversal
    METHODS category_match
      IMPORTING
        iv_value      TYPE clike
        it_range      TYPE STANDARD TABLE
      RETURNING
        VALUE(result) TYPE abap_bool.

    "! Adds a row per item of a delivery to the flow: a goods issue or its reversal
    "! @parameter iv_vbtyp_n | R goods issue, h its reversal
    METHODS flow_add
      IMPORTING
        iv_vbeln   TYPE clike
        iv_mblnr   TYPE clike
        iv_vbtyp_n TYPE clike
        iv_date    TYPE d
      CHANGING
        cs_sd      TYPE zabaputil_cl_bus_mock=>ty_s_sd.

    "! The serial numbers of a table: a row is the serial number itself or a structure with
    "! the component SERNR; blanks around are removed, empty ones left out
    METHODS sernr_list
      IMPORTING
        it_sernr      TYPE STANDARD TABLE
      RETURNING
        VALUE(result) TYPE string_table.

ENDCLASS.


CLASS zabaputil_cl_bus_sd_dlv_m IMPLEMENTATION.

  METHOD zabaputil_if_bus_sd_dlv~create_from_order.

    DATA lv_number  TYPE n LENGTH 10.
    DATA lv_other   TYPE n LENGTH 10.
    DATA lv_order   TYPE c LENGTH 10.
    DATA lv_posnr   TYPE n LENGTH 6.
    DATA lv_qty     TYPE zabaputil_if_bus_sd_dlv=>ty_s_lips-lfimg.
    DATA lv_open    TYPE zabaputil_if_bus_sd_dlv=>ty_s_lips-lfimg.
    DATA lv_item    TYPE n LENGTH 6.
    DATA ls_likp    TYPE zabaputil_if_bus_sd_dlv=>ty_s_likp.
    DATA ls_lips    TYPE zabaputil_if_bus_sd_dlv=>ty_s_lips.
    FIELD-SYMBOLS <ls_row>   TYPE any.
    FIELD-SYMBOLS <lv_field> TYPE any.

    CLEAR: ev_vbeln, et_vbeln, et_created_items, ev_is_error, et_bapiret.

    DATA(ls_sd) = zabaputil_cl_bus_mock=>sd_get( ).
    DATA(lv_today) = zabaputil_cl_util_util_context=>time_get_utc_now( )-date.

    " the next number after the highest delivery
    LOOP AT ls_sd-t_likp INTO DATA(ls_last).
      IF ls_last-vbeln CO '0123456789 '.
        lv_other = ls_last-vbeln.
        IF lv_other > lv_number.
          lv_number = lv_other.
        ENDIF.
      ENDIF.
    ENDLOOP.
    lv_number = lv_number + 1.

    IF it_item IS INITIAL.
      zabaputil_cl_util_util_context=>bapi_msg_add_text( EXPORTING iv_text    = `No order items given`
                                                         CHANGING  ct_bapiret = et_bapiret ).
    ENDIF.

    LOOP AT it_item ASSIGNING <ls_row>.
      CLEAR: lv_order, lv_posnr, lv_qty.
      ASSIGN COMPONENT `REF_DOC` OF STRUCTURE <ls_row> TO <lv_field>.
      IF sy-subrc = 0.
        lv_order = zabaputil_cl_util_util_context=>conv_alpha_in( iv_value  = condense( CONV string( <lv_field> ) )
                                                                  iv_length = 10 ).
      ENDIF.
      ASSIGN COMPONENT `REF_ITEM` OF STRUCTURE <ls_row> TO <lv_field>.
      IF sy-subrc = 0.
        lv_posnr = <lv_field>.
      ENDIF.
      ASSIGN COMPONENT `DLV_QTY` OF STRUCTURE <ls_row> TO <lv_field>.
      IF sy-subrc = 0.
        lv_qty = <lv_field>.
      ENDIF.

      READ TABLE ls_sd-t_vbak INTO DATA(ls_vbak) WITH KEY vbeln = lv_order.
      READ TABLE ls_sd-t_vbap INTO DATA(ls_vbap) WITH KEY vbeln = lv_order posnr = lv_posnr.
      IF sy-subrc <> 0 OR ls_vbak-vbtyp <> 'C'.
        zabaputil_cl_util_util_context=>bapi_msg_add_text(
          EXPORTING iv_text    = |Order item { zabaputil_cl_bus_mock=>plain( lv_order ) }/{ zabaputil_cl_bus_mock=>plain( lv_posnr ) } does not exist|
          CHANGING  ct_bapiret = et_bapiret ).
        CONTINUE.
      ENDIF.

      " what is still open: the order quantity less what its deliveries hold
      lv_open = ls_vbap-kwmeng.
      LOOP AT ls_sd-t_vbfa INTO DATA(ls_vbfa) WHERE vbelv = ls_vbap-vbeln AND posnv = ls_vbap-posnr AND vbtyp_n = 'J'.
        lv_open = lv_open - ls_vbfa-rfmng.
      ENDLOOP.
      IF lv_qty IS INITIAL.
        lv_qty = lv_open.
      ENDIF.
      IF lv_open <= 0.
        zabaputil_cl_util_util_context=>bapi_msg_add_text(
          EXPORTING iv_text    = |Order item { zabaputil_cl_bus_mock=>plain( lv_order ) }/{ zabaputil_cl_bus_mock=>plain( lv_posnr ) } is delivered in full|
          CHANGING  ct_bapiret = et_bapiret ).
        CONTINUE.
      ELSEIF lv_qty > lv_open.
        zabaputil_cl_util_util_context=>bapi_msg_add_text(
          EXPORTING iv_text    = |Order item { zabaputil_cl_bus_mock=>plain( lv_order ) }/{ zabaputil_cl_bus_mock=>plain( lv_posnr ) }: only { lv_open } { ls_vbap-vrkme } open|
          CHANGING  ct_bapiret = et_bapiret ).
        CONTINUE.
      ENDIF.

      IF ls_likp IS INITIAL.
        ls_likp = VALUE #( vbeln = lv_number
                           lfart = 'LF'
                           vstel = COND #( WHEN iv_ship_point IS NOT INITIAL THEN iv_ship_point ELSE ls_vbap-vstel )
                           vkorg = ls_vbak-vkorg
                           werks = ls_vbap-werks
                           vbtyp = 'J'
                           kunag = ls_vbak-kunnr
                           kunnr = VALUE #( ls_sd-t_vbpa[ vbeln = ls_vbak-vbeln parvw = 'WE' ]-kunnr DEFAULT ls_vbak-kunnr )
                           wadat = iv_due_date
                           lfdat = iv_due_date + 1
                           erdat = lv_today
                           ernam = sy-uname
                           gewei = 'KG'
                           wbstk = 'A' ).
      ENDIF.
      lv_item = lv_item + 10.
      ls_lips = VALUE #( vbeln = ls_likp-vbeln
                         posnr = lv_item
                         pstyv = 'TAN'
                         matnr = ls_vbap-matnr
                         arktx = ls_vbap-arktx
                         werks = ls_vbap-werks
                         lgort = ls_vbap-lgort
                         charg = ls_vbap-charg
                         lfimg = lv_qty
                         lgmng = lv_qty
                         vrkme = ls_vbap-vrkme
                         meins = ls_vbap-meins
                         umvkz = 1
                         umvkn = 1
                         vgbel = ls_vbap-vbeln
                         vgpos = ls_vbap-posnr
                         vgtyp = 'C'
                         erdat = lv_today
                         gewei = 'KG' ).
      LOOP AT ls_sd-t_marm INTO DATA(ls_marm) WHERE matnr = ls_vbap-matnr AND meinh = ls_vbap-vrkme.
        ls_lips-brgew = lv_qty * ls_marm-brgew.
        ls_lips-ntgew = ls_lips-brgew.
      ENDLOOP.
      ls_likp-btgew = ls_likp-btgew + ls_lips-brgew.
      ls_likp-ntgew = ls_likp-ntgew + ls_lips-ntgew.
      INSERT ls_lips INTO TABLE ls_sd-t_lips.
      INSERT VALUE #( vbelv = ls_vbap-vbeln posnv = ls_vbap-posnr vbeln = ls_likp-vbeln posnn = lv_item
                      vbtyp_n = 'J' vbtyp_v = 'C' rfmng = lv_qty meins = ls_vbap-vrkme matnr = ls_vbap-matnr
                      erdat = lv_today ) INTO TABLE ls_sd-t_vbfa.
      INSERT VALUE #( ref_doc    = ls_vbap-vbeln
                      ref_item   = ls_vbap-posnr
                      deliv_numb = ls_likp-vbeln
                      deliv_item = lv_item
                      material   = ls_vbap-matnr
                      dlv_qty    = lv_qty
                      sales_unit = ls_vbap-vrkme ) INTO TABLE et_created_items.
    ENDLOOP.

    IF ls_likp IS NOT INITIAL AND zabaputil_cl_util_util_context=>bapi_check_is_error( et_bapiret ) = abap_false.
      INSERT ls_likp INTO TABLE ls_sd-t_likp.
      " the partners of the order go along: sold-to and ship-to party, the forwarding agent
      LOOP AT ls_sd-t_vbpa INTO DATA(ls_vbpa) WHERE vbeln = ls_vbak-vbeln AND ( parvw = 'AG' OR parvw = 'WE' OR parvw = 'SP' ).
        ls_vbpa-vbeln = ls_likp-vbeln.
        INSERT ls_vbpa INTO TABLE ls_sd-t_vbpa.
      ENDLOOP.
      " the overall status of the orders: delivered in full, else in part
      LOOP AT ls_sd-t_vbak ASSIGNING FIELD-SYMBOL(<ls_vbak>) WHERE vbtyp = 'C'.
        IF NOT line_exists( et_created_items[ ref_doc = <ls_vbak>-vbeln ] ).
          CONTINUE.
        ENDIF.
        <ls_vbak>-gbstk = 'C'.
        LOOP AT ls_sd-t_vbap INTO ls_vbap WHERE vbeln = <ls_vbak>-vbeln.
          lv_open = ls_vbap-kwmeng.
          LOOP AT ls_sd-t_vbfa INTO ls_vbfa WHERE vbelv = ls_vbap-vbeln AND posnv = ls_vbap-posnr AND vbtyp_n = 'J'.
            lv_open = lv_open - ls_vbfa-rfmng.
          ENDLOOP.
          IF lv_open > 0.
            <ls_vbak>-gbstk = 'B'.
          ENDIF.
        ENDLOOP.
      ENDLOOP.
      ev_vbeln = ls_likp-vbeln.
      INSERT VALUE #( vbeln = ls_likp-vbeln ) INTO TABLE et_vbeln.
      zabaputil_cl_bus_mock=>sd_set( is_sd     = ls_sd
                                     iv_commit = iv_commit ).
    ELSE.
      CLEAR et_created_items.
      IF zabaputil_cl_util_util_context=>bapi_check_is_error( et_bapiret ) = abap_false.
        zabaputil_cl_util_util_context=>bapi_msg_add_text( EXPORTING iv_text    = `No delivery created`
                                                           CHANGING  ct_bapiret = et_bapiret ).
      ENDIF.
    ENDIF.

    zabaputil_cl_util_util_context=>bapi_finish( CHANGING ct_bapiret  = et_bapiret
                                                          cv_is_error = ev_is_error ).

  ENDMETHOD.

  METHOD zabaputil_if_bus_sd_dlv~read.

    CLEAR: es_likp, et_lips, ev_is_error, et_bapiret.

    DATA(ls_sd) = zabaputil_cl_bus_mock=>sd_get( ).
    es_likp = zabaputil_cl_bus_mock=>sd_dlv_get( is_sd    = ls_sd
                                                 iv_vbeln = iv_vbeln ).
    IF es_likp IS INITIAL.
      zabaputil_cl_util_util_context=>bapi_msg_add_text(
        EXPORTING iv_text    = |Delivery { zabaputil_cl_bus_mock=>plain( iv_vbeln ) } does not exist|
        CHANGING  ct_bapiret = et_bapiret ).
    ELSE.
      LOOP AT ls_sd-t_lips INTO DATA(ls_lips) WHERE vbeln = es_likp-vbeln.
        INSERT ls_lips INTO TABLE et_lips.
      ENDLOOP.
      SORT et_lips BY posnr.
    ENDIF.

    zabaputil_cl_util_util_context=>bapi_finish( CHANGING ct_bapiret  = et_bapiret
                                                          cv_is_error = ev_is_error ).

  ENDMETHOD.

  METHOD zabaputil_if_bus_sd_dlv~change_quantity.

    CLEAR: ev_is_error, et_bapiret.

    DATA(ls_sd) = zabaputil_cl_bus_mock=>sd_get( ).
    DATA(ls_likp) = changeable( EXPORTING is_sd      = ls_sd
                                          iv_vbeln   = iv_vbeln
                                CHANGING  ct_bapiret = et_bapiret ).
    IF ls_likp IS NOT INITIAL.
      DATA(ls_lips) = item_find( EXPORTING is_sd      = ls_sd
                                           iv_vbeln   = iv_vbeln
                                           iv_posnr   = iv_posnr
                                 CHANGING  ct_bapiret = et_bapiret ).
    ENDIF.
    IF ls_lips IS NOT INITIAL.
      DATA(lv_picked) = zabaputil_cl_bus_mock=>sd_dlv_picked( is_sd   = ls_sd
                                                              is_lips = ls_lips ).
      IF iv_lfimg <= 0.
        zabaputil_cl_util_util_context=>bapi_msg_add_text( EXPORTING iv_text    = `The delivery quantity has to be greater than zero - delete the item instead`
                                                           CHANGING  ct_bapiret = et_bapiret ).
      ELSEIF to_upper( condense( iv_vrkme ) ) <> ls_lips-vrkme.
        zabaputil_cl_util_util_context=>bapi_msg_add_text( EXPORTING iv_text    = |Unit { iv_vrkme } is not the sales unit { ls_lips-vrkme } of the item|
                                                           CHANGING  ct_bapiret = et_bapiret ).
      ELSEIF iv_lfimg < lv_picked.
        zabaputil_cl_util_util_context=>bapi_msg_add_text( EXPORTING iv_text    = |{ lv_picked } { ls_lips-vrkme } are picked already - the delivery quantity cannot be less|
                                                           CHANGING  ct_bapiret = et_bapiret ).
      ENDIF.
    ENDIF.

    IF zabaputil_cl_util_util_context=>bapi_check_is_error( et_bapiret ) = abap_false.
      LOOP AT ls_sd-t_lips ASSIGNING FIELD-SYMBOL(<ls_lips>) WHERE vbeln = ls_lips-vbeln AND posnr = ls_lips-posnr.
        IF <ls_lips>-lfimg > 0.
          <ls_lips>-brgew = <ls_lips>-brgew * iv_lfimg / <ls_lips>-lfimg.
          <ls_lips>-ntgew = <ls_lips>-ntgew * iv_lfimg / <ls_lips>-lfimg.
        ENDIF.
        <ls_lips>-lfimg = iv_lfimg.
        <ls_lips>-lgmng = iv_lfimg * <ls_lips>-umvkz / <ls_lips>-umvkn.
      ENDLOOP.
      zabaputil_cl_bus_mock=>sd_set( is_sd     = ls_sd
                                     iv_commit = iv_commit ).
    ENDIF.

    zabaputil_cl_util_util_context=>bapi_finish( CHANGING ct_bapiret  = et_bapiret
                                                          cv_is_error = ev_is_error ).

  ENDMETHOD.

  METHOD zabaputil_if_bus_sd_dlv~post_goods_issue.

    CLEAR: ev_is_error, et_bapiret.

    DATA(ls_sd) = zabaputil_cl_bus_mock=>sd_get( ).
    DATA(ls_likp) = changeable( EXPORTING is_sd      = ls_sd
                                          iv_vbeln   = iv_vbeln
                                CHANGING  ct_bapiret = et_bapiret ).

    IF ls_likp-vbeln = zabaputil_cl_bus_mock=>active-delivery AND ( zabaputil_cl_bus_mock=>shift_hold = abap_true OR zabaputil_cl_bus_mock=>shift_closed = abap_true ).
      zabaputil_cl_util_util_context=>bapi_msg_add_text(
          EXPORTING iv_text = `W100 dispatch blocked. Release quality and select an open port.` CHANGING ct_bapiret = et_bapiret ).
    ENDIF.
    " every item picked in full, every serial number there
    LOOP AT ls_sd-t_lips INTO DATA(ls_lips) WHERE vbeln = ls_likp-vbeln AND vbeln IS NOT INITIAL.
      DATA(lv_picked) = zabaputil_cl_bus_mock=>sd_dlv_picked( is_sd   = ls_sd
                                                              is_lips = ls_lips ).
      IF lv_picked < ls_lips-lfimg.
        zabaputil_cl_util_util_context=>bapi_msg_add_text(
          EXPORTING iv_text    = |Item { zabaputil_cl_bus_mock=>plain( ls_lips-posnr ) }: { lv_picked } of { ls_lips-lfimg } { ls_lips-vrkme } picked|
          CHANGING  ct_bapiret = et_bapiret ).
      ENDIF.
      IF ls_lips-serail IS NOT INITIAL.
        DATA(lv_serials) = 0.
        LOOP AT ls_sd-t_serial TRANSPORTING NO FIELDS WHERE vbeln = ls_lips-vbeln AND posnr = ls_lips-posnr.
          lv_serials = lv_serials + 1.
        ENDLOOP.
        IF lv_serials < ls_lips-lfimg.
          zabaputil_cl_util_util_context=>bapi_msg_add_text(
            EXPORTING iv_text    = |Item { zabaputil_cl_bus_mock=>plain( ls_lips-posnr ) }: { lv_serials } of { ls_lips-lfimg } serial numbers given|
            CHANGING  ct_bapiret = et_bapiret ).
        ENDIF.
      ENDIF.
    ENDLOOP.

    IF zabaputil_cl_util_util_context=>bapi_check_is_error( et_bapiret ) = abap_false.
      DATA(lv_today) = zabaputil_cl_util_util_context=>time_get_utc_now( )-date.
      ls_sd-last_mblnr = ls_sd-last_mblnr + 1.
      LOOP AT ls_sd-t_likp ASSIGNING FIELD-SYMBOL(<ls_likp>) WHERE vbeln = ls_likp-vbeln.
        <ls_likp>-wbstk     = 'C'.
        <ls_likp>-wadat_ist = lv_today.
      ENDLOOP.
      flow_add( EXPORTING iv_vbeln   = ls_likp-vbeln
                          iv_mblnr   = ls_sd-last_mblnr
                          iv_vbtyp_n = 'R'
                          iv_date    = lv_today
                CHANGING  cs_sd      = ls_sd ).
      zabaputil_cl_bus_mock=>sd_set( is_sd     = ls_sd
                                     iv_commit = iv_commit ).
    ENDIF.

    zabaputil_cl_util_util_context=>bapi_finish( CHANGING ct_bapiret  = et_bapiret
                                                          cv_is_error = ev_is_error ).

  ENDMETHOD.

  METHOD zabaputil_if_bus_sd_dlv~reverse_goods_issue.

    CLEAR: ev_is_error, et_bapiret.

    DATA(ls_sd) = zabaputil_cl_bus_mock=>sd_get( ).
    DATA(ls_likp) = zabaputil_cl_bus_mock=>sd_dlv_get( is_sd    = ls_sd
                                                       iv_vbeln = iv_vbeln ).
    IF ls_likp IS INITIAL.
      zabaputil_cl_util_util_context=>bapi_msg_add_text(
        EXPORTING iv_text    = |Delivery { zabaputil_cl_bus_mock=>plain( iv_vbeln ) } does not exist|
        CHANGING  ct_bapiret = et_bapiret ).
    ELSEIF ls_likp-vbeln <> zabaputil_cl_bus_mock=>active-delivery
        AND line_exists( ls_sd-t_lips[ vbeln = ls_likp-vbeln arktx = 'W100 pump' ] ).
      zabaputil_cl_util_util_context=>bapi_msg_add_text(
        EXPORTING iv_text = `Resume this order in Sales orders before changing its delivery.`
        CHANGING ct_bapiret = et_bapiret ).
      CLEAR ls_likp.
    ELSEIF ls_likp-wbstk <> 'C'.
      zabaputil_cl_util_util_context=>bapi_msg_add_text(
        EXPORTING iv_text    = |Delivery { zabaputil_cl_bus_mock=>plain( iv_vbeln ) }: no goods issue posted to reverse|
        CHANGING  ct_bapiret = et_bapiret ).
    ENDIF.

    IF zabaputil_cl_util_util_context=>bapi_check_is_error( et_bapiret ) = abap_false.
      " the posting date: today, unless one is given
      DATA(lv_budat) = zabaputil_cl_util_util_context=>time_get_utc_now( )-date.
      IF iv_budat IS SUPPLIED AND iv_budat IS NOT INITIAL.
        lv_budat = iv_budat.
      ENDIF.
      ls_sd-last_mblnr = ls_sd-last_mblnr + 1.
      LOOP AT ls_sd-t_likp ASSIGNING FIELD-SYMBOL(<ls_likp>) WHERE vbeln = ls_likp-vbeln.
        <ls_likp>-wbstk = 'A'.
        CLEAR <ls_likp>-wadat_ist.
      ENDLOOP.
      flow_add( EXPORTING iv_vbeln   = ls_likp-vbeln
                          iv_mblnr   = ls_sd-last_mblnr
                          iv_vbtyp_n = 'h'
                          iv_date    = lv_budat
                CHANGING  cs_sd      = ls_sd ).
      zabaputil_cl_bus_mock=>sd_set( is_sd     = ls_sd
                                     iv_commit = iv_commit ).
    ENDIF.

    zabaputil_cl_util_util_context=>bapi_finish( CHANGING ct_bapiret  = et_bapiret
                                                          cv_is_error = ev_is_error ).

  ENDMETHOD.

  METHOD zabaputil_if_bus_sd_dlv~delete_item.

    DATA lt_venum TYPE string_table.

    CLEAR: ev_is_error, et_bapiret.

    DATA(ls_sd) = zabaputil_cl_bus_mock=>sd_get( ).
    DATA(ls_likp) = changeable( EXPORTING is_sd      = ls_sd
                                          iv_vbeln   = iv_vbeln
                                CHANGING  ct_bapiret = et_bapiret ).
    IF ls_likp IS NOT INITIAL.
      DATA(ls_lips) = item_find( EXPORTING is_sd      = ls_sd
                                           iv_vbeln   = iv_vbeln
                                           iv_posnr   = iv_posnr
                                 CHANGING  ct_bapiret = et_bapiret ).
    ENDIF.

    IF zabaputil_cl_util_util_context=>bapi_check_is_error( et_bapiret ) = abap_false.
      DELETE ls_sd-t_lips WHERE vbeln = ls_lips-vbeln AND posnr = ls_lips-posnr.
      " its flow, its serial numbers and what of it is packed go with it
      DELETE ls_sd-t_vbfa WHERE vbelv = ls_lips-vbeln AND posnv = ls_lips-posnr.
      DELETE ls_sd-t_vbfa WHERE vbeln = ls_lips-vbeln AND posnn = ls_lips-posnr.
      DELETE ls_sd-t_serial WHERE vbeln = ls_lips-vbeln AND posnr = ls_lips-posnr.
      LOOP AT ls_sd-t_vepo INTO DATA(ls_vepo) WHERE vbeln = ls_lips-vbeln AND posnr = ls_lips-posnr AND velin = '1'.
        INSERT CONV string( ls_vepo-venum ) INTO TABLE lt_venum.
      ENDLOOP.
      DELETE ls_sd-t_vepo WHERE vbeln = ls_lips-vbeln AND posnr = ls_lips-posnr AND velin = '1'.
      LOOP AT lt_venum INTO DATA(lv_venum).
        zabaputil_cl_bus_mock=>sd_hu_weigh( EXPORTING iv_venum = lv_venum
                                            CHANGING  cs_sd    = ls_sd ).
      ENDLOOP.
      zabaputil_cl_bus_mock=>sd_set( is_sd     = ls_sd
                                     iv_commit = iv_commit ).
    ENDIF.

    zabaputil_cl_util_util_context=>bapi_finish( CHANGING ct_bapiret  = et_bapiret
                                                          cv_is_error = ev_is_error ).

  ENDMETHOD.

  METHOD zabaputil_if_bus_sd_dlv~delete.

    CLEAR: ev_is_error, et_bapiret.

    zabaputil_cl_util_util_context=>bapi_msg_add_text( EXPORTING iv_text    = `delete( ) of sd_dlv is not mocked`
                                                       CHANGING  ct_bapiret = et_bapiret ).
    ev_is_error = abap_true.

  ENDMETHOD.

  METHOD zabaputil_if_bus_sd_dlv~read_open_items.

    DATA lv_werks TYPE c LENGTH 4.
    DATA lv_lgnum TYPE c LENGTH 4.

    CLEAR: et_items, ev_is_error, et_bapiret.

    lv_werks = to_upper( condense( iv_werks ) ).
    lv_lgnum = to_upper( condense( iv_lgnum ) ).
    IF lv_werks IS INITIAL OR lv_lgnum IS INITIAL.
      zabaputil_cl_util_util_context=>bapi_msg_add_text( EXPORTING iv_text    = `Enter a plant and a warehouse number`
                                                         CHANGING  ct_bapiret = et_bapiret ).
    ENDIF.

    " the items not issued yet are kept with the sample warehouse; none in the period is
    " no error
    LOOP AT zabaputil_cl_bus_mock=>ewm_get( )-t_open_item INTO DATA(ls_item)
         WHERE werks = lv_werks AND lgnum = lv_lgnum AND wadat >= iv_date_from AND wadat <= iv_date_to.
      INSERT CORRESPONDING #( ls_item ) INTO TABLE et_items.
    ENDLOOP.
    SORT et_items BY wadat matnr vbeln posnr.

    zabaputil_cl_util_util_context=>bapi_finish( CHANGING ct_bapiret  = et_bapiret
                                                          cv_is_error = ev_is_error ).

  ENDMETHOD.

  METHOD zabaputil_if_bus_sd_dlv~read_list.

    CLEAR: et_likp, ev_is_error, et_bapiret.

    LOOP AT zabaputil_cl_bus_mock=>sd_get( )-t_likp INTO DATA(ls_likp).
      IF iv_max_rows > 0 AND lines( et_likp ) >= iv_max_rows.
        EXIT.
      ENDIF.
      IF zabaputil_cl_bus_mock=>range_match( iv_value = ls_likp-vbeln
                                             it_range = it_vbeln ) = abap_false
          OR zabaputil_cl_bus_mock=>range_match( iv_value = ls_likp-lfart
                                                 it_range = it_lfart ) = abap_false
          OR zabaputil_cl_bus_mock=>range_match( iv_value = ls_likp-vstel
                                                 it_range = it_vstel ) = abap_false
          OR zabaputil_cl_bus_mock=>range_match( iv_value = ls_likp-kunnr
                                                 it_range = it_kunnr ) = abap_false
          OR zabaputil_cl_bus_mock=>range_match( iv_value = ls_likp-kunag
                                                 it_range = it_kunag ) = abap_false
          OR zabaputil_cl_bus_mock=>range_match( iv_value = ls_likp-wadat
                                                 it_range = it_wadat ) = abap_false
          OR zabaputil_cl_bus_mock=>range_match( iv_value = ls_likp-lfdat
                                                 it_range = it_lfdat ) = abap_false
          OR zabaputil_cl_bus_mock=>range_match( iv_value = ls_likp-lgnum
                                                 it_range = it_lgnum ) = abap_false
          OR zabaputil_cl_bus_mock=>range_match( iv_value = ls_likp-erdat
                                                 it_range = it_erdat ) = abap_false
          OR zabaputil_cl_bus_mock=>selopt_match( is_row    = ls_likp
                                                  it_selopt = it_selopt ) = abap_false.
        CONTINUE.
      ENDIF.
      INSERT ls_likp INTO TABLE et_likp.
    ENDLOOP.

    zabaputil_cl_util_util_context=>bapi_finish( CHANGING ct_bapiret  = et_bapiret
                                                          cv_is_error = ev_is_error ).

  ENDMETHOD.

  METHOD zabaputil_if_bus_sd_dlv~read_details.

    CLEAR: et_header, et_items, et_header_status, et_item_status, et_partners, et_flow, et_hu_header, et_serial_numbers, ev_is_error, et_bapiret.

    zabaputil_cl_util_util_context=>bapi_msg_add_text( EXPORTING iv_text    = `read_details( ) of sd_dlv is not mocked`
                                                       CHANGING  ct_bapiret = et_bapiret ).
    ev_is_error = abap_true.

  ENDMETHOD.

  METHOD zabaputil_if_bus_sd_dlv~read_items_list.

    CLEAR: et_lips, ev_is_error, et_bapiret.

    LOOP AT zabaputil_cl_bus_mock=>sd_get( )-t_lips INTO DATA(ls_lips).
      IF iv_max_rows > 0 AND lines( et_lips ) >= iv_max_rows.
        EXIT.
      ENDIF.
      IF zabaputil_cl_bus_mock=>range_match( iv_value = ls_lips-vbeln
                                             it_range = it_vbeln ) = abap_false
          OR zabaputil_cl_bus_mock=>range_match( iv_value = ls_lips-posnr
                                                 it_range = it_posnr ) = abap_false
          OR zabaputil_cl_bus_mock=>range_match( iv_value = ls_lips-matnr
                                                 it_range = it_matnr ) = abap_false
          OR zabaputil_cl_bus_mock=>range_match( iv_value = ls_lips-werks
                                                 it_range = it_werks ) = abap_false
          OR zabaputil_cl_bus_mock=>range_match( iv_value = ls_lips-lgort
                                                 it_range = it_lgort ) = abap_false
          OR zabaputil_cl_bus_mock=>range_match( iv_value = ls_lips-charg
                                                 it_range = it_charg ) = abap_false
          OR zabaputil_cl_bus_mock=>range_match( iv_value = ls_lips-vgbel
                                                 it_range = it_vgbel ) = abap_false
          OR zabaputil_cl_bus_mock=>range_match( iv_value = ls_lips-lgnum
                                                 it_range = it_lgnum ) = abap_false
          OR zabaputil_cl_bus_mock=>selopt_match( is_row    = ls_lips
                                                  it_selopt = it_selopt ) = abap_false.
        CONTINUE.
      ENDIF.
      INSERT ls_lips INTO TABLE et_lips.
    ENDLOOP.

    zabaputil_cl_util_util_context=>bapi_finish( CHANGING ct_bapiret  = et_bapiret
                                                          cv_is_error = ev_is_error ).

  ENDMETHOD.

  METHOD zabaputil_if_bus_sd_dlv~read_flow_list.

    CLEAR: et_vbfa, ev_is_error, et_bapiret.

    LOOP AT zabaputil_cl_bus_mock=>sd_get( )-t_vbfa INTO DATA(ls_vbfa).
      IF iv_max_rows > 0 AND lines( et_vbfa ) >= iv_max_rows.
        EXIT.
      ENDIF.
      IF zabaputil_cl_bus_mock=>range_match( iv_value = ls_vbfa-vbelv
                                             it_range = it_vbelv ) = abap_false
          OR zabaputil_cl_bus_mock=>range_match( iv_value = ls_vbfa-posnv
                                                 it_range = it_posnv ) = abap_false
          OR zabaputil_cl_bus_mock=>range_match( iv_value = ls_vbfa-vbeln
                                                 it_range = it_vbeln ) = abap_false
          OR zabaputil_cl_bus_mock=>range_match( iv_value = ls_vbfa-posnn
                                                 it_range = it_posnn ) = abap_false
          OR category_match( iv_value = ls_vbfa-vbtyp_n
                             it_range = it_vbtyp_n ) = abap_false
          OR category_match( iv_value = ls_vbfa-vbtyp_v
                             it_range = it_vbtyp_v ) = abap_false
          OR zabaputil_cl_bus_mock=>selopt_match( is_row    = ls_vbfa
                                                  it_selopt = it_selopt ) = abap_false.
        CONTINUE.
      ENDIF.
      INSERT ls_vbfa INTO TABLE et_vbfa.
    ENDLOOP.

    zabaputil_cl_util_util_context=>bapi_finish( CHANGING ct_bapiret  = et_bapiret
                                                          cv_is_error = ev_is_error ).

  ENDMETHOD.

  METHOD zabaputil_if_bus_sd_dlv~change_pick_quantity.

    CLEAR: ev_is_error, et_bapiret.

    DATA(ls_sd) = zabaputil_cl_bus_mock=>sd_get( ).
    DATA(ls_likp) = changeable( EXPORTING is_sd      = ls_sd
                                          iv_vbeln   = iv_vbeln
                                CHANGING  ct_bapiret = et_bapiret ).
    IF ls_likp IS NOT INITIAL.
      DATA(ls_lips) = item_find( EXPORTING is_sd      = ls_sd
                                           iv_vbeln   = iv_vbeln
                                           iv_posnr   = iv_posnr
                                 CHANGING  ct_bapiret = et_bapiret ).
    ENDIF.
    IF ls_lips IS NOT INITIAL.
      IF ls_likp-vbeln = zabaputil_cl_bus_mock=>active-delivery AND ( zabaputil_cl_bus_mock=>shift_hold = abap_true
         OR iv_pikmg > zabaputil_cl_bus_mock=>shift_stock( ) + zabaputil_cl_bus_mock=>sd_dlv_picked( is_sd = ls_sd is_lips = ls_lips ) ).
        zabaputil_cl_util_util_context=>bapi_msg_add_text(
            EXPORTING iv_text = `W100 pick blocked. Check available stock and quality release.` CHANGING ct_bapiret = et_bapiret ).
      ELSEIF iv_pikmg < 0 OR iv_pikmg > ls_lips-lfimg.
        zabaputil_cl_util_util_context=>bapi_msg_add_text(
          EXPORTING iv_text    = |The picked quantity has to be between 0 and the delivery quantity { ls_lips-lfimg } { ls_lips-vrkme }|
          CHANGING  ct_bapiret = et_bapiret ).
      ELSEIF iv_vrkme IS NOT INITIAL AND to_upper( condense( iv_vrkme ) ) <> ls_lips-vrkme.
        zabaputil_cl_util_util_context=>bapi_msg_add_text( EXPORTING iv_text    = |Unit { iv_vrkme } is not the sales unit { ls_lips-vrkme } of the item|
                                                           CHANGING  ct_bapiret = et_bapiret ).
      ENDIF.
    ENDIF.

    IF zabaputil_cl_util_util_context=>bapi_check_is_error( et_bapiret ) = abap_false.
      " the picking is kept in the base unit, in one row of the flow
      DELETE ls_sd-t_vbfa WHERE vbelv = ls_lips-vbeln AND posnv = ls_lips-posnr AND vbtyp_n = 'Q'.
      IF iv_pikmg > 0.
        INSERT VALUE #( vbelv   = ls_lips-vbeln
                        posnv   = ls_lips-posnr
                        vbeln   = ls_lips-vbeln
                        posnn   = ls_lips-posnr
                        vbtyp_n = 'Q'
                        vbtyp_v = 'J'
                        rfmng   = iv_pikmg * ls_lips-umvkz / ls_lips-umvkn
                        meins   = ls_lips-meins
                        matnr   = ls_lips-matnr
                        erdat   = zabaputil_cl_util_util_context=>time_get_utc_now( )-date ) INTO TABLE ls_sd-t_vbfa.
      ENDIF.
      zabaputil_cl_bus_mock=>sd_set( is_sd     = ls_sd
                                     iv_commit = iv_commit ).
    ENDIF.

    zabaputil_cl_util_util_context=>bapi_finish( CHANGING ct_bapiret  = et_bapiret
                                                          cv_is_error = ev_is_error ).

  ENDMETHOD.

  METHOD zabaputil_if_bus_sd_dlv~change_partner.

    DATA lv_parvw TYPE zabaputil_if_bus_sd_order=>ty_s_vbpa-parvw.
    DATA lv_parnr TYPE c LENGTH 10.
    DATA lv_posnr TYPE zabaputil_if_bus_sd_order=>ty_s_vbpa-posnr.
    DATA ls_vbpa  TYPE zabaputil_if_bus_sd_order=>ty_s_vbpa.

    CLEAR: ev_is_error, et_bapiret.

    DATA(ls_sd) = zabaputil_cl_bus_mock=>sd_get( ).
    DATA(ls_likp) = changeable( EXPORTING is_sd      = ls_sd
                                          iv_vbeln   = iv_vbeln
                                CHANGING  ct_bapiret = et_bapiret ).
    lv_parvw = to_upper( condense( iv_parvw ) ).
    lv_parnr = condense( iv_parnr ).
    IF iv_posnr IS NOT INITIAL.
      lv_posnr = iv_posnr.
    ENDIF.
    DATA(lv_updkz) = to_upper( condense( iv_updkz ) ).
    DATA(lv_exists) = xsdbool( line_exists( ls_sd-t_vbpa[ vbeln = ls_likp-vbeln
                                                          posnr = lv_posnr
                                                          parvw = lv_parvw ] ) ).

    IF ls_likp IS NOT INITIAL.
      " the partner is a customer or a vendor - a forwarding agent
      IF lv_updkz <> 'D'.
        LOOP AT ls_sd-t_kna1 INTO DATA(ls_kna1).
          IF zabaputil_cl_bus_mock=>plain( ls_kna1-kunnr ) = zabaputil_cl_bus_mock=>plain( lv_parnr ).
            ls_vbpa-kunnr = ls_kna1-kunnr.
            ls_vbpa-adrnr = ls_kna1-adrnr.
            ls_vbpa-land1 = ls_kna1-land1.
            EXIT.
          ENDIF.
        ENDLOOP.
        LOOP AT ls_sd-t_lfa1 INTO DATA(ls_lfa1) WHERE lifnr IS NOT INITIAL.
          IF ls_vbpa-kunnr IS INITIAL AND zabaputil_cl_bus_mock=>plain( ls_lfa1-lifnr ) = zabaputil_cl_bus_mock=>plain( lv_parnr ).
            ls_vbpa-lifnr = ls_lfa1-lifnr.
            ls_vbpa-adrnr = ls_lfa1-adrnr.
            ls_vbpa-land1 = ls_lfa1-land1.
            EXIT.
          ENDIF.
        ENDLOOP.
        IF ls_vbpa-kunnr IS INITIAL AND ls_vbpa-lifnr IS INITIAL.
          zabaputil_cl_util_util_context=>bapi_msg_add_text(
            EXPORTING iv_text    = |Partner { zabaputil_cl_bus_mock=>plain( lv_parnr ) } is neither a customer nor a vendor|
            CHANGING  ct_bapiret = et_bapiret ).
        ENDIF.
      ENDIF.
      CASE lv_updkz.
        WHEN 'U' OR 'D'.
          IF lv_exists = abap_false.
            zabaputil_cl_util_util_context=>bapi_msg_add_text( EXPORTING iv_text    = |Delivery has no partner of function { lv_parvw }|
                                                               CHANGING  ct_bapiret = et_bapiret ).
          ENDIF.
        WHEN 'I'.
          IF lv_exists = abap_true.
            zabaputil_cl_util_util_context=>bapi_msg_add_text( EXPORTING iv_text    = |Delivery has a partner of function { lv_parvw } already|
                                                               CHANGING  ct_bapiret = et_bapiret ).
          ENDIF.
        WHEN OTHERS.
          zabaputil_cl_util_util_context=>bapi_msg_add_text( EXPORTING iv_text    = |Update indicator { lv_updkz } is not U, I or D|
                                                             CHANGING  ct_bapiret = et_bapiret ).
      ENDCASE.
    ENDIF.

    IF zabaputil_cl_util_util_context=>bapi_check_is_error( et_bapiret ) = abap_false.
      DELETE ls_sd-t_vbpa WHERE vbeln = ls_likp-vbeln AND posnr = lv_posnr AND parvw = lv_parvw.
      IF lv_updkz <> 'D'.
        ls_vbpa-vbeln = ls_likp-vbeln.
        ls_vbpa-posnr = lv_posnr.
        ls_vbpa-parvw = lv_parvw.
        INSERT ls_vbpa INTO TABLE ls_sd-t_vbpa.
        " the ship-to party is kept in the header as well
        IF lv_parvw = 'WE' AND lv_posnr IS INITIAL AND ls_vbpa-kunnr IS NOT INITIAL.
          LOOP AT ls_sd-t_likp ASSIGNING FIELD-SYMBOL(<ls_likp>) WHERE vbeln = ls_likp-vbeln.
            <ls_likp>-kunnr = ls_vbpa-kunnr.
          ENDLOOP.
        ENDIF.
      ENDIF.
      zabaputil_cl_bus_mock=>sd_set( is_sd     = ls_sd
                                     iv_commit = iv_commit ).
    ENDIF.

    zabaputil_cl_util_util_context=>bapi_finish( CHANGING ct_bapiret  = et_bapiret
                                                          cv_is_error = ev_is_error ).

  ENDMETHOD.

  METHOD zabaputil_if_bus_sd_dlv~add_serial_numbers.

    DATA lt_sernr TYPE string_table.
    DATA lv_sernr TYPE string.

    CLEAR: ev_is_error, et_bapiret.

    DATA(ls_sd) = zabaputil_cl_bus_mock=>sd_get( ).
    DATA(ls_likp) = changeable( EXPORTING is_sd      = ls_sd
                                          iv_vbeln   = iv_vbeln
                                CHANGING  ct_bapiret = et_bapiret ).
    IF ls_likp IS NOT INITIAL.
      DATA(ls_lips) = item_find( EXPORTING is_sd      = ls_sd
                                           iv_vbeln   = iv_vbeln
                                           iv_posnr   = iv_posnr
                                 CHANGING  ct_bapiret = et_bapiret ).
    ENDIF.

    lt_sernr = sernr_list( it_sernr ).

    IF ls_lips IS NOT INITIAL.
      IF lt_sernr IS INITIAL.
        zabaputil_cl_util_util_context=>bapi_msg_add_text( EXPORTING iv_text    = `No serial number given`
                                                           CHANGING  ct_bapiret = et_bapiret ).
      ELSEIF ls_lips-serail IS INITIAL.
        zabaputil_cl_util_util_context=>bapi_msg_add_text(
          EXPORTING iv_text    = |Material { ls_lips-matnr } of item { zabaputil_cl_bus_mock=>plain( ls_lips-posnr ) } has no serial number profile|
          CHANGING  ct_bapiret = et_bapiret ).
      ELSE.
        LOOP AT lt_sernr INTO lv_sernr.
          IF NOT line_exists( ls_sd-t_equi[ matnr = ls_lips-matnr
                                            sernr = lv_sernr ] ).
            zabaputil_cl_util_util_context=>bapi_msg_add_text( EXPORTING iv_text    = |Serial number { lv_sernr } of material { ls_lips-matnr } does not exist|
                                                               CHANGING  ct_bapiret = et_bapiret ).
          ELSEIF line_exists( ls_sd-t_serial[ matnr = ls_lips-matnr
                                              sernr = lv_sernr ] ).
            zabaputil_cl_util_util_context=>bapi_msg_add_text( EXPORTING iv_text    = |Serial number { lv_sernr } is assigned to a delivery already|
                                                               CHANGING  ct_bapiret = et_bapiret ).
          ENDIF.
        ENDLOOP.
        DATA(lv_count) = lines( lt_sernr ).
        LOOP AT ls_sd-t_serial TRANSPORTING NO FIELDS WHERE vbeln = ls_lips-vbeln AND posnr = ls_lips-posnr.
          lv_count = lv_count + 1.
        ENDLOOP.
        IF lv_count > ls_lips-lfimg.
          zabaputil_cl_util_util_context=>bapi_msg_add_text(
            EXPORTING iv_text    = |{ lv_count } serial numbers for a quantity of { ls_lips-lfimg } { ls_lips-vrkme } are too many|
            CHANGING  ct_bapiret = et_bapiret ).
        ENDIF.
      ENDIF.
    ENDIF.

    IF zabaputil_cl_util_util_context=>bapi_check_is_error( et_bapiret ) = abap_false.
      LOOP AT lt_sernr INTO lv_sernr.
        INSERT VALUE #( vbeln = ls_lips-vbeln
                        posnr = ls_lips-posnr
                        matnr = ls_lips-matnr
                        sernr = lv_sernr ) INTO TABLE ls_sd-t_serial.
      ENDLOOP.
      zabaputil_cl_bus_mock=>sd_set( is_sd     = ls_sd
                                     iv_commit = iv_commit ).
    ENDIF.

    zabaputil_cl_util_util_context=>bapi_finish( CHANGING ct_bapiret  = et_bapiret
                                                          cv_is_error = ev_is_error ).

  ENDMETHOD.

  METHOD zabaputil_if_bus_sd_dlv~change_weight.

    CLEAR: ev_is_error, et_bapiret.

    DATA(ls_sd) = zabaputil_cl_bus_mock=>sd_get( ).
    DATA(ls_likp) = changeable( EXPORTING is_sd      = ls_sd
                                          iv_vbeln   = iv_vbeln
                                CHANGING  ct_bapiret = et_bapiret ).
    IF ls_likp IS NOT INITIAL.
      IF iv_brgew <= 0 OR iv_ntgew < 0.
        zabaputil_cl_util_util_context=>bapi_msg_add_text( EXPORTING iv_text    = `The gross weight has to be greater than zero, the net weight not negative`
                                                           CHANGING  ct_bapiret = et_bapiret ).
      ELSEIF iv_ntgew > iv_brgew.
        zabaputil_cl_util_util_context=>bapi_msg_add_text( EXPORTING iv_text    = `The net weight cannot exceed the gross weight`
                                                           CHANGING  ct_bapiret = et_bapiret ).
      ELSEIF iv_gewei IS INITIAL.
        zabaputil_cl_util_util_context=>bapi_msg_add_text( EXPORTING iv_text    = `No weight unit given`
                                                           CHANGING  ct_bapiret = et_bapiret ).
      ENDIF.
    ENDIF.

    IF zabaputil_cl_util_util_context=>bapi_check_is_error( et_bapiret ) = abap_false.
      LOOP AT ls_sd-t_likp ASSIGNING FIELD-SYMBOL(<ls_likp>) WHERE vbeln = ls_likp-vbeln.
        <ls_likp>-btgew = iv_brgew.
        <ls_likp>-ntgew = iv_ntgew.
        <ls_likp>-gewei = to_upper( condense( iv_gewei ) ).
      ENDLOOP.
      zabaputil_cl_bus_mock=>sd_set( is_sd     = ls_sd
                                     iv_commit = iv_commit ).
    ENDIF.

    zabaputil_cl_util_util_context=>bapi_finish( CHANGING ct_bapiret  = et_bapiret
                                                          cv_is_error = ev_is_error ).

  ENDMETHOD.

  METHOD zabaputil_if_bus_sd_dlv~create_hu.

    DATA ls_vekp  TYPE zabaputil_if_bus_sd_hu=>ty_s_vekp.
    DATA lv_exidv TYPE zabaputil_if_bus_sd_hu=>ty_s_vekp-exidv.

    CLEAR: ev_exidv, ev_venum, ev_is_error, et_bapiret.

    DATA(ls_sd) = zabaputil_cl_bus_mock=>sd_get( ).
    DATA(ls_likp) = changeable( EXPORTING is_sd      = ls_sd
                                          iv_vbeln   = iv_vbeln
                                CHANGING  ct_bapiret = et_bapiret ).
    " the packaging materials are products of the sample warehouse
    DATA(ls_pmat) = zabaputil_cl_bus_mock=>ewm_product_get( is_ewm   = zabaputil_cl_bus_mock=>ewm_get( )
                                                            iv_matnr = iv_vhilm ).
    IF ls_pmat IS INITIAL.
      zabaputil_cl_util_util_context=>bapi_msg_add_text( EXPORTING iv_text    = |Packaging material { iv_vhilm } does not exist|
                                                         CHANGING  ct_bapiret = et_bapiret ).
    ENDIF.
    IF iv_exidv IS NOT INITIAL
        AND zabaputil_cl_bus_mock=>sd_hu_get( is_sd    = ls_sd
                                              iv_exidv = iv_exidv ) IS NOT INITIAL.
      zabaputil_cl_util_util_context=>bapi_msg_add_text(
        EXPORTING iv_text    = |Handling unit { zabaputil_cl_bus_mock=>plain( iv_exidv ) } already exists|
        CHANGING  ct_bapiret = et_bapiret ).
    ENDIF.

    IF zabaputil_cl_util_util_context=>bapi_check_is_error( et_bapiret ) = abap_false.
      IF iv_exidv IS INITIAL.
        " the number range of the company
        ls_sd-last_exidv = ls_sd-last_exidv + 1.
        lv_exidv = |{ zabaputil_cl_bus_mock=>c_sd_exidv_prefix }{ ls_sd-last_exidv }|.
      ELSE.
        lv_exidv = zabaputil_cl_util_util_context=>conv_alpha_in( iv_value  = condense( iv_exidv )
                                                                  iv_length = 20 ).
      ENDIF.
      ls_sd-last_venum = ls_sd-last_venum + 1.
      ls_vekp-venum      = ls_sd-last_venum.
      ls_vekp-exidv      = lv_exidv.
      ls_vekp-vhilm      = ls_pmat-matnr.
      ls_vekp-vstel      = ls_likp-vstel.
      ls_vekp-werks      = ls_likp-werks.
      ls_vekp-lgort      = '0001'.
      ls_vekp-vpobj      = '01'.
      ls_vekp-vpobjkey   = ls_likp-vbeln.
      ls_vekp-gewei      = 'KG'.
      ls_vekp-gewei_tare = 'KG'.
      ls_vekp-ernam      = zabaputil_cl_util_util_context=>context_get_user_tech( ).
      ls_vekp-erdat      = zabaputil_cl_util_util_context=>time_get_utc_now( )-date.
      LOOP AT ls_sd-t_marm INTO DATA(ls_marm) WHERE matnr = ls_pmat-matnr.
        ls_vekp-tarag = ls_marm-brgew.
        EXIT.
      ENDLOOP.
      ls_vekp-brgew = ls_vekp-tarag.
      INSERT ls_vekp INTO TABLE ls_sd-t_vekp.
      zabaputil_cl_bus_mock=>sd_set( is_sd     = ls_sd
                                     iv_commit = iv_commit ).
      ev_exidv = ls_vekp-exidv.
      ev_venum = ls_vekp-venum.
    ENDIF.

    zabaputil_cl_util_util_context=>bapi_finish( CHANGING ct_bapiret  = et_bapiret
                                                          cv_is_error = ev_is_error ).

  ENDMETHOD.

  METHOD zabaputil_if_bus_sd_dlv~pack_item.

    DATA ls_vepo TYPE zabaputil_if_bus_sd_hu=>ty_s_vepo.

    CLEAR: ev_is_error, et_bapiret.

    DATA(ls_sd) = zabaputil_cl_bus_mock=>sd_get( ).
    DATA(ls_likp) = changeable( EXPORTING is_sd      = ls_sd
                                          iv_vbeln   = iv_vbeln
                                CHANGING  ct_bapiret = et_bapiret ).
    IF ls_likp IS NOT INITIAL.
      DATA(ls_lips) = item_find( EXPORTING is_sd      = ls_sd
                                           iv_vbeln   = iv_vbeln
                                           iv_posnr   = iv_posnr
                                 CHANGING  ct_bapiret = et_bapiret ).
      DATA(ls_vekp) = hu_find( EXPORTING is_sd      = ls_sd
                                         is_likp    = ls_likp
                                         iv_exidv   = iv_exidv
                               CHANGING  ct_bapiret = et_bapiret ).
    ENDIF.
    IF ls_lips IS NOT INITIAL AND ls_vekp IS NOT INITIAL.
      DATA(lv_packed) = zabaputil_cl_bus_mock=>sd_dlv_packed( is_sd   = ls_sd
                                                              is_lips = ls_lips ).
      IF iv_tmeng <= 0.
        zabaputil_cl_util_util_context=>bapi_msg_add_text( EXPORTING iv_text    = `The quantity to pack has to be greater than zero`
                                                           CHANGING  ct_bapiret = et_bapiret ).
      ELSEIF iv_vrkme IS NOT INITIAL AND to_upper( condense( iv_vrkme ) ) <> ls_lips-vrkme.
        zabaputil_cl_util_util_context=>bapi_msg_add_text( EXPORTING iv_text    = |Unit { iv_vrkme } is not the sales unit { ls_lips-vrkme } of the item|
                                                           CHANGING  ct_bapiret = et_bapiret ).
      ELSEIF lv_packed + iv_tmeng > ls_lips-lfimg.
        zabaputil_cl_util_util_context=>bapi_msg_add_text(
          EXPORTING iv_text    = |Item { zabaputil_cl_bus_mock=>plain( ls_lips-posnr ) }: { lv_packed } of { ls_lips-lfimg } { ls_lips-vrkme } are packed - { iv_tmeng } more is too much|
          CHANGING  ct_bapiret = et_bapiret ).
      ENDIF.
    ENDIF.

    IF zabaputil_cl_util_util_context=>bapi_check_is_error( et_bapiret ) = abap_false.
      LOOP AT ls_sd-t_vepo ASSIGNING FIELD-SYMBOL(<ls_vepo>)
           WHERE venum = ls_vekp-venum AND velin = '1' AND vbeln = ls_lips-vbeln AND posnr = ls_lips-posnr.
        <ls_vepo>-vemng = <ls_vepo>-vemng + iv_tmeng.
        EXIT.
      ENDLOOP.
      IF sy-subrc <> 0.
        LOOP AT ls_sd-t_vepo INTO DATA(ls_last) WHERE venum = ls_vekp-venum.
          IF ls_last-vepos > ls_vepo-vepos.
            ls_vepo-vepos = ls_last-vepos.
          ENDIF.
        ENDLOOP.
        ls_vepo-venum = ls_vekp-venum.
        ls_vepo-vepos = ls_vepo-vepos + 1.
        ls_vepo-velin = '1'.
        ls_vepo-vbeln = ls_lips-vbeln.
        ls_vepo-posnr = ls_lips-posnr.
        ls_vepo-matnr = ls_lips-matnr.
        ls_vepo-charg = ls_lips-charg.
        ls_vepo-werks = ls_lips-werks.
        ls_vepo-lgort = ls_lips-lgort.
        ls_vepo-vemng = iv_tmeng.
        ls_vepo-vemeh = ls_lips-vrkme.
        INSERT ls_vepo INTO TABLE ls_sd-t_vepo.
      ENDIF.
      zabaputil_cl_bus_mock=>sd_hu_weigh( EXPORTING iv_venum = ls_vekp-venum
                                          CHANGING  cs_sd    = ls_sd ).
      zabaputil_cl_bus_mock=>sd_set( is_sd     = ls_sd
                                     iv_commit = iv_commit ).
    ENDIF.

    zabaputil_cl_util_util_context=>bapi_finish( CHANGING ct_bapiret  = et_bapiret
                                                          cv_is_error = ev_is_error ).

  ENDMETHOD.

  METHOD zabaputil_if_bus_sd_dlv~unpack_item.

    CLEAR: ev_is_error, et_bapiret.

    DATA(ls_sd) = zabaputil_cl_bus_mock=>sd_get( ).
    DATA(ls_likp) = changeable( EXPORTING is_sd      = ls_sd
                                          iv_vbeln   = iv_vbeln
                                CHANGING  ct_bapiret = et_bapiret ).
    IF ls_likp IS NOT INITIAL.
      DATA(ls_lips) = item_find( EXPORTING is_sd      = ls_sd
                                           iv_vbeln   = iv_vbeln
                                           iv_posnr   = iv_posnr
                                 CHANGING  ct_bapiret = et_bapiret ).
      DATA(ls_vekp) = hu_find( EXPORTING is_sd      = ls_sd
                                         is_likp    = ls_likp
                                         iv_exidv   = iv_exidv
                               CHANGING  ct_bapiret = et_bapiret ).
    ENDIF.
    IF ls_lips IS NOT INITIAL AND ls_vekp IS NOT INITIAL.
      DATA(lv_held) = zabaputil_cl_bus_mock=>sd_dlv_packed( is_sd    = ls_sd
                                                            is_lips  = ls_lips
                                                            iv_venum = ls_vekp-venum ).
      IF iv_tmeng <= 0.
        zabaputil_cl_util_util_context=>bapi_msg_add_text( EXPORTING iv_text    = `The quantity to unpack has to be greater than zero`
                                                           CHANGING  ct_bapiret = et_bapiret ).
      ELSEIF iv_vrkme IS NOT INITIAL AND to_upper( condense( iv_vrkme ) ) <> ls_lips-vrkme.
        zabaputil_cl_util_util_context=>bapi_msg_add_text( EXPORTING iv_text    = |Unit { iv_vrkme } is not the sales unit { ls_lips-vrkme } of the item|
                                                           CHANGING  ct_bapiret = et_bapiret ).
      ELSEIF iv_tmeng > lv_held.
        zabaputil_cl_util_util_context=>bapi_msg_add_text(
          EXPORTING iv_text    = |Handling unit { zabaputil_cl_bus_mock=>plain( ls_vekp-exidv ) } holds { lv_held } { ls_lips-vrkme } of item { zabaputil_cl_bus_mock=>plain( ls_lips-posnr ) } only|
          CHANGING  ct_bapiret = et_bapiret ).
      ENDIF.
    ENDIF.

    IF zabaputil_cl_util_util_context=>bapi_check_is_error( et_bapiret ) = abap_false.
      LOOP AT ls_sd-t_vepo ASSIGNING FIELD-SYMBOL(<ls_vepo>)
           WHERE venum = ls_vekp-venum AND velin = '1' AND vbeln = ls_lips-vbeln AND posnr = ls_lips-posnr.
        <ls_vepo>-vemng = <ls_vepo>-vemng - iv_tmeng.
      ENDLOOP.
      DELETE ls_sd-t_vepo WHERE venum = ls_vekp-venum AND velin = '1' AND vemng <= 0.
      zabaputil_cl_bus_mock=>sd_hu_weigh( EXPORTING iv_venum = ls_vekp-venum
                                          CHANGING  cs_sd    = ls_sd ).
      zabaputil_cl_bus_mock=>sd_set( is_sd     = ls_sd
                                     iv_commit = iv_commit ).
    ENDIF.

    zabaputil_cl_util_util_context=>bapi_finish( CHANGING ct_bapiret  = et_bapiret
                                                          cv_is_error = ev_is_error ).

  ENDMETHOD.

  METHOD zabaputil_if_bus_sd_dlv~change_bill_of_lading.

    CLEAR: ev_is_error, et_bapiret.

    DATA(ls_sd) = zabaputil_cl_bus_mock=>sd_get( ).
    " the bill of lading may be changed after the goods issue as well
    DATA(ls_likp) = zabaputil_cl_bus_mock=>sd_dlv_get( is_sd    = ls_sd
                                                       iv_vbeln = iv_vbeln ).
    IF ls_likp IS INITIAL.
      zabaputil_cl_util_util_context=>bapi_msg_add_text(
        EXPORTING iv_text    = |Delivery { zabaputil_cl_bus_mock=>plain( iv_vbeln ) } does not exist|
        CHANGING  ct_bapiret = et_bapiret ).
    ENDIF.

    IF zabaputil_cl_util_util_context=>bapi_check_is_error( et_bapiret ) = abap_false.
      LOOP AT ls_sd-t_likp ASSIGNING FIELD-SYMBOL(<ls_likp>) WHERE vbeln = ls_likp-vbeln.
        <ls_likp>-bolnr = iv_bolnr.
      ENDLOOP.
      zabaputil_cl_bus_mock=>sd_set( is_sd     = ls_sd
                                     iv_commit = iv_commit ).
    ENDIF.

    zabaputil_cl_util_util_context=>bapi_finish( CHANGING ct_bapiret  = et_bapiret
                                                          cv_is_error = ev_is_error ).

  ENDMETHOD.

  METHOD zabaputil_if_bus_sd_dlv~read_goods_issue_status.

    DATA lv_vbeln   TYPE string.
    DATA lv_balance TYPE i.
    FIELD-SYMBOLS <ls_row>   TYPE any.
    FIELD-SYMBOLS <lv_vbeln> TYPE any.

    CLEAR: et_status, ev_is_error, et_bapiret.

    DATA(ls_sd) = zabaputil_cl_bus_mock=>sd_get( ).
    " a row is the delivery number itself or a structure with the component VBELN or LOW
    LOOP AT it_vbeln ASSIGNING <ls_row>.
      IF cl_abap_typedescr=>describe_by_data( <ls_row> )->kind = cl_abap_typedescr=>kind_struct.
        ASSIGN COMPONENT 'VBELN' OF STRUCTURE <ls_row> TO <lv_vbeln>.
        IF sy-subrc <> 0.
          ASSIGN COMPONENT 'LOW' OF STRUCTURE <ls_row> TO <lv_vbeln>.
        ENDIF.
        IF sy-subrc <> 0.
          CONTINUE.
        ENDIF.
        lv_vbeln = |{ <lv_vbeln> }|.
      ELSE.
        lv_vbeln = |{ <ls_row> }|.
      ENDIF.
      DATA(ls_likp) = zabaputil_cl_bus_mock=>sd_dlv_get( is_sd    = ls_sd
                                                         iv_vbeln = lv_vbeln ).
      IF ls_likp IS INITIAL.
        zabaputil_cl_util_util_context=>bapi_msg_add_text(
          EXPORTING iv_text    = |Delivery { zabaputil_cl_bus_mock=>plain( lv_vbeln ) } does not exist|
                    iv_type    = 'W'
          CHANGING  ct_bapiret = et_bapiret ).
        CONTINUE.
      ENDIF.
      IF line_exists( et_status[ vbeln = ls_likp-vbeln ] ).
        CONTINUE.
      ENDIF.
      IF ls_likp-wbstk IS NOT INITIAL.
        INSERT VALUE #( vbeln = ls_likp-vbeln
                        wbstk = ls_likp-wbstk ) INTO TABLE et_status.
        CONTINUE.
      ENDIF.
      " case matters: R is the goods issue, h its reversal
      lv_balance = 0.
      LOOP AT ls_sd-t_vbfa INTO DATA(ls_vbfa) WHERE vbelv = ls_likp-vbeln.
        IF ls_vbfa-vbtyp_n = 'R'.
          lv_balance = lv_balance + 1.
        ELSEIF ls_vbfa-vbtyp_n = 'h'.
          lv_balance = lv_balance - 1.
        ENDIF.
      ENDLOOP.
      INSERT VALUE #( vbeln = ls_likp-vbeln
                      wbstk = COND #( WHEN lv_balance > 0 THEN 'C' ELSE 'A' ) ) INTO TABLE et_status.
    ENDLOOP.

    zabaputil_cl_util_util_context=>bapi_finish( CHANGING ct_bapiret  = et_bapiret
                                                          cv_is_error = ev_is_error ).

  ENDMETHOD.

  METHOD zabaputil_if_bus_sd_dlv~read_weights.

    DATA ls_item   TYPE zabaputil_if_bus_sd_dlv=>ty_s_item_weight.
    DATA ls_hu     TYPE zabaputil_if_bus_sd_dlv=>ty_s_hu_weight.
    DATA lv_gewei  TYPE c LENGTH 3.
    DATA lv_weight TYPE decfloat34.
    DATA lv_known  TYPE abap_bool.

    CLEAR: et_item, et_hu, ev_ntgew, ev_brgew, ev_is_error, et_bapiret.

    lv_gewei = to_upper( condense( iv_gewei ) ).
    IF lv_gewei IS INITIAL.
      lv_gewei = 'KG'.
    ENDIF.

    DATA(ls_sd) = zabaputil_cl_bus_mock=>sd_get( ).
    DATA(ls_likp) = zabaputil_cl_bus_mock=>sd_dlv_get( is_sd    = ls_sd
                                                       iv_vbeln = iv_vbeln ).
    IF ls_likp IS INITIAL.
      zabaputil_cl_util_util_context=>bapi_msg_add_text(
        EXPORTING iv_text    = |Delivery { zabaputil_cl_bus_mock=>plain( iv_vbeln ) } does not exist|
        CHANGING  ct_bapiret = et_bapiret ).
    ELSE.
      " the items by the gross weight of one sales unit
      LOOP AT ls_sd-t_lips INTO DATA(ls_lips) WHERE vbeln = ls_likp-vbeln.
        CLEAR ls_item.
        MOVE-CORRESPONDING ls_lips TO ls_item.
        CLEAR: ls_item-brgew, ls_item-gewei.
        ls_item-gewei = lv_gewei.
        LOOP AT ls_sd-t_marm INTO DATA(ls_marm) WHERE matnr = ls_lips-matnr AND meinh = ls_lips-vrkme AND brgew > 0.
          zabaputil_cl_bus_mock=>weight_convert( EXPORTING iv_weight = ls_marm-brgew
                                                           iv_from   = ls_marm-gewei
                                                           iv_to     = lv_gewei
                                                 IMPORTING ev_weight = lv_weight
                                                           ev_known  = lv_known ).
          IF lv_known = abap_true.
            ls_item-brgew_unit = lv_weight.
            ls_item-brgew      = lv_weight * ls_lips-lfimg.
            ls_item-known      = abap_true.
            ev_ntgew = ev_ntgew + ls_item-brgew.
          ENDIF.
          EXIT.
        ENDLOOP.
        INSERT ls_item INTO TABLE et_item.
      ENDLOOP.
      SORT et_item BY posnr.

      " the handling units packed for the delivery by their tare
      LOOP AT ls_sd-t_vekp INTO DATA(ls_vekp) WHERE vpobj = '01' AND vpobjkey = ls_likp-vbeln.
        CLEAR ls_hu.
        ls_hu-venum = ls_vekp-venum.
        ls_hu-exidv = ls_vekp-exidv.
        ls_hu-vhilm = ls_vekp-vhilm.
        ls_hu-gewei = lv_gewei.
        IF ls_vekp-tarag > 0.
          zabaputil_cl_bus_mock=>weight_convert( EXPORTING iv_weight = ls_vekp-tarag
                                                           iv_from   = COND string( WHEN ls_vekp-gewei_tare IS INITIAL
                                                                                    THEN ls_vekp-gewei
                                                                                    ELSE ls_vekp-gewei_tare )
                                                           iv_to     = lv_gewei
                                                 IMPORTING ev_weight = lv_weight
                                                           ev_known  = lv_known ).
          IF lv_known = abap_true.
            ls_hu-tarag = lv_weight.
          ENDIF.
        ENDIF.
        ev_brgew = ev_brgew + ls_hu-tarag.
        INSERT ls_hu INTO TABLE et_hu.
      ENDLOOP.
      ev_brgew = ev_brgew + ev_ntgew.
    ENDIF.

    zabaputil_cl_util_util_context=>bapi_finish( CHANGING ct_bapiret  = et_bapiret
                                                          cv_is_error = ev_is_error ).

  ENDMETHOD.

  METHOD zabaputil_if_bus_sd_dlv~assign_serial_numbers.

    DATA ls_equi    TYPE zabaputil_if_bus_sd_serial=>ty_s_equi.
    DATA lt_bapiret TYPE bapirettab.

    CLEAR: et_created, ev_is_error, et_bapiret.

    DATA(ls_sd) = zabaputil_cl_bus_mock=>sd_get( ).
    DATA(lt_sernr) = sernr_list( it_sernr ).
    DATA(ls_likp) = changeable( EXPORTING is_sd      = ls_sd
                                          iv_vbeln   = iv_vbeln
                                CHANGING  ct_bapiret = et_bapiret ).
    IF ls_likp IS NOT INITIAL.
      DATA(ls_lips) = item_find( EXPORTING is_sd      = ls_sd
                                           iv_vbeln   = iv_vbeln
                                           iv_posnr   = iv_posnr
                                 CHANGING  ct_bapiret = et_bapiret ).
    ENDIF.
    IF ls_lips IS NOT INITIAL AND ls_lips-serail IS INITIAL.
      zabaputil_cl_util_util_context=>bapi_msg_add_text(
        EXPORTING iv_text    = |Material { ls_lips-matnr } of item { zabaputil_cl_bus_mock=>plain( ls_lips-posnr ) } has no serial number profile|
        CHANGING  ct_bapiret = et_bapiret ).
    ENDIF.
    IF ls_lips IS NOT INITIAL AND condense( iv_eqtyp ) = ``.
      zabaputil_cl_util_util_context=>bapi_msg_add_text( EXPORTING iv_text    = `No equipment category given`
                                                         CHANGING  ct_bapiret = et_bapiret ).
    ENDIF.

    IF zabaputil_cl_util_util_context=>bapi_check_is_error( et_bapiret ) = abap_false.
      " the master records that are missing first
      LOOP AT lt_sernr INTO DATA(lv_sernr).
        IF line_exists( ls_sd-t_equi[ matnr = ls_lips-matnr
                                      sernr = lv_sernr ] ).
          CONTINUE.
        ENDIF.
        CLEAR ls_equi.
        ls_sd-last_equnr = ls_sd-last_equnr + 1.
        ls_equi-equnr = ls_sd-last_equnr.
        ls_equi-matnr = ls_lips-matnr.
        ls_equi-sernr = lv_sernr.
        ls_equi-eqtyp = to_upper( condense( iv_eqtyp ) ).
        ls_equi-werk  = ls_lips-werks.
        ls_equi-lager = ls_lips-lgort.
        ls_equi-erdat = COND #( WHEN iv_date IS INITIAL
                                THEN zabaputil_cl_util_util_context=>time_get_utc_now( )-date
                                ELSE iv_date ).
        ls_equi-ernam = zabaputil_cl_util_util_context=>context_get_user_tech( ).
        INSERT ls_equi INTO TABLE ls_sd-t_equi.
        INSERT lv_sernr INTO TABLE et_created.
        zabaputil_cl_util_util_context=>bapi_msg_add_text( EXPORTING iv_text    = |Master record of serial number { lv_sernr } created|
                                                                     iv_type    = 'S'
                                                           CHANGING  ct_bapiret = et_bapiret ).
      ENDLOOP.
      IF et_created IS NOT INITIAL.
        zabaputil_cl_bus_mock=>sd_set( is_sd     = ls_sd
                                       iv_commit = iv_commit ).
      ENDIF.

      zabaputil_if_bus_sd_dlv~add_serial_numbers( EXPORTING iv_vbeln   = iv_vbeln
                                                            iv_posnr   = iv_posnr
                                                            it_sernr   = lt_sernr
                                                            iv_commit  = iv_commit
                                                  IMPORTING et_bapiret = lt_bapiret ).
      INSERT LINES OF lt_bapiret INTO TABLE et_bapiret.
    ENDIF.

    zabaputil_cl_util_util_context=>bapi_finish( CHANGING ct_bapiret  = et_bapiret
                                                          cv_is_error = ev_is_error ).

  ENDMETHOD.

  METHOD sernr_list.

    FIELD-SYMBOLS <ls_row>   TYPE any.
    FIELD-SYMBOLS <lv_sernr> TYPE any.

    LOOP AT it_sernr ASSIGNING <ls_row>.
      IF cl_abap_typedescr=>describe_by_data( <ls_row> )->kind = cl_abap_typedescr=>kind_struct.
        ASSIGN COMPONENT 'SERNR' OF STRUCTURE <ls_row> TO <lv_sernr>.
        IF sy-subrc <> 0.
          CONTINUE.
        ENDIF.
        DATA(lv_sernr) = condense( |{ <lv_sernr> }| ).
      ELSE.
        lv_sernr = condense( |{ <ls_row> }| ).
      ENDIF.
      IF lv_sernr IS NOT INITIAL.
        INSERT lv_sernr INTO TABLE result.
      ENDIF.
    ENDLOOP.

  ENDMETHOD.

  METHOD changeable.

    result = zabaputil_cl_bus_mock=>sd_dlv_get( is_sd    = is_sd
                                                iv_vbeln = iv_vbeln ).
    IF result IS INITIAL.
      zabaputil_cl_util_util_context=>bapi_msg_add_text(
        EXPORTING iv_text    = |Delivery { zabaputil_cl_bus_mock=>plain( iv_vbeln ) } does not exist|
        CHANGING  ct_bapiret = ct_bapiret ).
    ELSEIF result-vbeln <> zabaputil_cl_bus_mock=>active-delivery
        AND line_exists( is_sd-t_lips[ vbeln = result-vbeln arktx = 'W100 pump' ] ).
      zabaputil_cl_util_util_context=>bapi_msg_add_text(
        EXPORTING iv_text = `Resume this order in Sales orders before changing its delivery.`
        CHANGING ct_bapiret = ct_bapiret ).
      CLEAR result.
    ELSEIF result-wbstk = 'C'.
      zabaputil_cl_util_util_context=>bapi_msg_add_text(
        EXPORTING iv_text    = |Delivery { zabaputil_cl_bus_mock=>plain( iv_vbeln ) }: the goods issue is posted - reverse it first|
        CHANGING  ct_bapiret = ct_bapiret ).
      CLEAR result.
    ENDIF.

  ENDMETHOD.

  METHOD item_find.

    result = zabaputil_cl_bus_mock=>sd_dlv_item_get( is_sd    = is_sd
                                                     iv_vbeln = iv_vbeln
                                                     iv_posnr = iv_posnr ).
    IF result IS INITIAL.
      zabaputil_cl_util_util_context=>bapi_msg_add_text(
        EXPORTING iv_text    = |Item { zabaputil_cl_bus_mock=>plain( iv_posnr ) } does not exist in delivery { zabaputil_cl_bus_mock=>plain( iv_vbeln ) }|
        CHANGING  ct_bapiret = ct_bapiret ).
    ENDIF.

  ENDMETHOD.

  METHOD hu_find.

    result = zabaputil_cl_bus_mock=>sd_hu_get( is_sd    = is_sd
                                               iv_exidv = iv_exidv ).
    IF result IS INITIAL OR result-vpobj <> '01' OR result-vpobjkey <> is_likp-vbeln.
      zabaputil_cl_util_util_context=>bapi_msg_add_text(
        EXPORTING iv_text    = |Handling unit { zabaputil_cl_bus_mock=>plain( iv_exidv ) } does not belong to delivery { zabaputil_cl_bus_mock=>plain( is_likp-vbeln ) }|
        CHANGING  ct_bapiret = ct_bapiret ).
      CLEAR result.
    ENDIF.

  ENDMETHOD.

  METHOD category_match.

    FIELD-SYMBOLS <ls_row>    TYPE any.
    FIELD-SYMBOLS <lv_sign>   TYPE any.
    FIELD-SYMBOLS <lv_option> TYPE any.
    FIELD-SYMBOLS <lv_low>    TYPE any.

    result = abap_true.
    IF it_range IS INITIAL.
      RETURN.
    ENDIF.
    " single values are compared as they are, anything else as any other range
    LOOP AT it_range ASSIGNING <ls_row>.
      ASSIGN COMPONENT 'SIGN' OF STRUCTURE <ls_row> TO <lv_sign>.
      ASSIGN COMPONENT 'OPTION' OF STRUCTURE <ls_row> TO <lv_option>.
      IF sy-subrc <> 0 OR <lv_sign> <> 'I' OR ( <lv_option> <> 'EQ' AND <lv_option> IS NOT INITIAL ).
        result = zabaputil_cl_bus_mock=>range_match( iv_value = iv_value
                                                     it_range = it_range ).
        RETURN.
      ENDIF.
    ENDLOOP.
    result = abap_false.
    LOOP AT it_range ASSIGNING <ls_row>.
      ASSIGN COMPONENT 'LOW' OF STRUCTURE <ls_row> TO <lv_low>.
      IF sy-subrc = 0 AND condense( |{ <lv_low> }| ) = condense( |{ iv_value }| ).
        result = abap_true.
        RETURN.
      ENDIF.
    ENDLOOP.

  ENDMETHOD.

  METHOD flow_add.

    LOOP AT cs_sd-t_lips INTO DATA(ls_lips) WHERE vbeln = iv_vbeln.
      INSERT VALUE #( vbelv   = ls_lips-vbeln
                      posnv   = ls_lips-posnr
                      vbeln   = iv_mblnr
                      posnn   = ls_lips-posnr
                      vbtyp_n = iv_vbtyp_n
                      vbtyp_v = 'J'
                      rfmng   = ls_lips-lgmng
                      meins   = ls_lips-meins
                      matnr   = ls_lips-matnr
                      erdat   = iv_date
                      bwart   = COND #( WHEN iv_vbtyp_n = 'R' THEN '601' ELSE '602' )
                      mjahr   = iv_date(4) ) INTO TABLE cs_sd-t_vbfa.
    ENDLOOP.

  ENDMETHOD.

ENDCLASS.
