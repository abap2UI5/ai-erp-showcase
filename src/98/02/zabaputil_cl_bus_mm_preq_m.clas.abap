"! Mock of zabaputil_if_bus_mm_preq
"!
"! Reads, releases and resets the requisitions of the purchasing test data of
"! zabaputil_cl_bus_mock (mm_pur_get) - an order of mm_po marks the requisition
"! it comes from as ordered. change( ) changes quantity, price, delivery date
"! and fixed vendor of items that are not ordered. create( ) checks material, plant and quantity of every
"! item against the test data of inventory management and adds the requisition, to be
"! released (FRGKZ X); with a cost center in it_account the item is account assigned to
"! it (KNTTP K).
CLASS zabaputil_cl_bus_mm_preq_m DEFINITION
  PUBLIC
  FINAL
  CREATE PUBLIC.

  PUBLIC SECTION.

    INTERFACES zabaputil_if_bus_mm_preq.

  PROTECTED SECTION.
  PRIVATE SECTION.

    "! The item of a requisition in the test data - initial when there is none
    METHODS item_find
      IMPORTING
        is_mm_pur     TYPE zabaputil_cl_bus_mock=>ty_s_mm_pur
        iv_banfn      TYPE clike
        iv_bnfpo      TYPE clike
      RETURNING
        VALUE(result) TYPE i.

    "! A field of a structure by its name, as text - initial when it has no such field
    METHODS field_get
      IMPORTING
        is_data       TYPE any
        iv_name       TYPE clike
      RETURNING
        VALUE(result) TYPE string.

ENDCLASS.


CLASS zabaputil_cl_bus_mm_preq_m IMPLEMENTATION.

  METHOD item_find.

    DATA(lv_banfn) = zabaputil_cl_bus_mock=>plain( iv_banfn ).
    DATA(lv_bnfpo) = zabaputil_cl_bus_mock=>plain( iv_bnfpo ).
    LOOP AT is_mm_pur-t_eban INTO DATA(ls_eban).
      IF zabaputil_cl_bus_mock=>plain( ls_eban-banfn ) = lv_banfn AND zabaputil_cl_bus_mock=>plain( ls_eban-bnfpo ) = lv_bnfpo.
        result = sy-tabix.
        RETURN.
      ENDIF.
    ENDLOOP.

  ENDMETHOD.

  METHOD zabaputil_if_bus_mm_preq~release.

    CLEAR: ev_rel_status_new, ev_is_error, et_bapiret.

    DATA(ls_mm_pur) = zabaputil_cl_bus_mock=>mm_pur_get( ).
    DATA(lv_index) = item_find( is_mm_pur = ls_mm_pur
                                iv_banfn  = iv_banfn
                                iv_bnfpo  = iv_bnfpo ).
    DATA(lv_text) = |{ zabaputil_cl_bus_mock=>plain( iv_banfn ) } { zabaputil_cl_bus_mock=>plain( iv_bnfpo ) }|.

    IF lv_index = 0.
      zabaputil_cl_util_util_context=>bapi_msg_add_text( EXPORTING iv_text    = |Purchase requisition item { lv_text } does not exist|
                                                         CHANGING  ct_bapiret = et_bapiret ).
    ELSEIF condense( iv_rel_code ) = ``.
      zabaputil_cl_util_util_context=>bapi_msg_add_text( EXPORTING iv_text    = `No release code given`
                                                         CHANGING  ct_bapiret = et_bapiret ).
    ELSE.
      ASSIGN ls_mm_pur-t_eban[ lv_index ] TO FIELD-SYMBOL(<ls_eban>).
      IF <ls_eban>-loekz IS NOT INITIAL.
        zabaputil_cl_util_util_context=>bapi_msg_add_text( EXPORTING iv_text    = |Purchase requisition item { lv_text } is deleted|
                                                           CHANGING  ct_bapiret = et_bapiret ).
      ELSEIF <ls_eban>-frgkz <> 'X'.
        zabaputil_cl_util_util_context=>bapi_msg_add_text( EXPORTING iv_text    = |Purchase requisition item { lv_text } is released already|
                                                           CHANGING  ct_bapiret = et_bapiret ).
      ELSE.
        <ls_eban>-frgkz = '2'.
        <ls_eban>-frgzu = 'X'.
        <ls_eban>-frgdt = zabaputil_cl_util_util_context=>time_get_utc_now( )-date.
        ev_rel_status_new = <ls_eban>-frgzu.
        zabaputil_cl_bus_mock=>mm_pur_set( is_mm_pur = ls_mm_pur
                                           iv_commit = iv_commit ).
        zabaputil_cl_util_util_context=>bapi_msg_add_text( EXPORTING iv_text    = |Purchase requisition item { lv_text } released|
                                                                     iv_type    = 'S'
                                                           CHANGING  ct_bapiret = et_bapiret ).
      ENDIF.
    ENDIF.

    zabaputil_cl_util_util_context=>bapi_finish( CHANGING ct_bapiret  = et_bapiret
                                                          cv_is_error = ev_is_error ).

  ENDMETHOD.

  METHOD zabaputil_if_bus_mm_preq~reset_release.

    CLEAR: ev_rel_status_new, ev_is_error, et_bapiret.

    DATA(ls_mm_pur) = zabaputil_cl_bus_mock=>mm_pur_get( ).
    DATA(lv_index) = item_find( is_mm_pur = ls_mm_pur
                                iv_banfn  = iv_banfn
                                iv_bnfpo  = iv_bnfpo ).
    DATA(lv_text) = |{ zabaputil_cl_bus_mock=>plain( iv_banfn ) } { zabaputil_cl_bus_mock=>plain( iv_bnfpo ) }|.

    IF lv_index = 0.
      zabaputil_cl_util_util_context=>bapi_msg_add_text( EXPORTING iv_text    = |Purchase requisition item { lv_text } does not exist|
                                                         CHANGING  ct_bapiret = et_bapiret ).
    ELSEIF condense( iv_rel_code ) = ``.
      zabaputil_cl_util_util_context=>bapi_msg_add_text( EXPORTING iv_text    = `No release code given`
                                                         CHANGING  ct_bapiret = et_bapiret ).
    ELSE.
      ASSIGN ls_mm_pur-t_eban[ lv_index ] TO FIELD-SYMBOL(<ls_eban>).
      IF <ls_eban>-ebeln IS NOT INITIAL.
        zabaputil_cl_util_util_context=>bapi_msg_add_text(
          EXPORTING iv_text    = |Purchase requisition item { lv_text } is ordered already ({ zabaputil_cl_bus_mock=>plain( <ls_eban>-ebeln ) })|
          CHANGING  ct_bapiret = et_bapiret ).
      ELSEIF <ls_eban>-frgkz <> '2'.
        zabaputil_cl_util_util_context=>bapi_msg_add_text( EXPORTING iv_text    = |Purchase requisition item { lv_text } is not released|
                                                           CHANGING  ct_bapiret = et_bapiret ).
      ELSE.
        <ls_eban>-frgkz = 'X'.
        CLEAR: <ls_eban>-frgzu, <ls_eban>-frgdt.
        zabaputil_cl_bus_mock=>mm_pur_set( is_mm_pur = ls_mm_pur
                                           iv_commit = iv_commit ).
        zabaputil_cl_util_util_context=>bapi_msg_add_text( EXPORTING iv_text    = |Release of purchase requisition item { lv_text } reset|
                                                                     iv_type    = 'S'
                                                           CHANGING  ct_bapiret = et_bapiret ).
      ENDIF.
    ENDIF.

    zabaputil_cl_util_util_context=>bapi_finish( CHANGING ct_bapiret  = et_bapiret
                                                          cv_is_error = ev_is_error ).

  ENDMETHOD.

  METHOD field_get.

    FIELD-SYMBOLS <lv_field> TYPE any.

    ASSIGN COMPONENT iv_name OF STRUCTURE is_data TO <lv_field>.
    IF sy-subrc = 0.
      result = condense( |{ <lv_field> }| ).
    ENDIF.

  ENDMETHOD.

  METHOD zabaputil_if_bus_mm_preq~change.

    DATA lv_date TYPE d.
    FIELD-SYMBOLS <ls_item>  TYPE any.
    FIELD-SYMBOLS <ls_itemx> TYPE any.

    CLEAR: ev_is_error, et_bapiret.

    DATA(ls_mm_pur) = zabaputil_cl_bus_mock=>mm_pur_get( ).
    DATA(lt_lfa1) = zabaputil_cl_bus_mock=>sd_get( )-t_lfa1.
    DATA(lv_banfn) = zabaputil_cl_bus_mock=>plain( iv_banfn ).
    DATA(lv_changed) = 0.

    IF it_item IS INITIAL.
      zabaputil_cl_util_util_context=>bapi_msg_add_text( EXPORTING iv_text    = `No item given`
                                                         CHANGING  ct_bapiret = et_bapiret ).
    ENDIF.

    LOOP AT it_item ASSIGNING <ls_item>.
      DATA(lv_bnfpo) = field_get( is_data = <ls_item>
                                  iv_name = 'PREQ_ITEM' ).
      DATA(lv_text) = |{ lv_banfn } { zabaputil_cl_bus_mock=>plain( lv_bnfpo ) }|.
      DATA(lv_index) = item_find( is_mm_pur = ls_mm_pur
                                  iv_banfn  = iv_banfn
                                  iv_bnfpo  = lv_bnfpo ).
      IF lv_index = 0.
        zabaputil_cl_util_util_context=>bapi_msg_add_text( EXPORTING iv_text    = |Purchase requisition item { lv_text } does not exist|
                                                           CHANGING  ct_bapiret = et_bapiret ).
        CONTINUE.
      ENDIF.
      ASSIGN ls_mm_pur-t_eban[ lv_index ] TO FIELD-SYMBOL(<ls_eban>).
      IF <ls_eban>-ebeln IS NOT INITIAL.
        zabaputil_cl_util_util_context=>bapi_msg_add_text(
          EXPORTING iv_text    = |Purchase requisition item { lv_text } is ordered already ({ zabaputil_cl_bus_mock=>plain( <ls_eban>-ebeln ) })|
          CHANGING  ct_bapiret = et_bapiret ).
        CONTINUE.
      ELSEIF <ls_eban>-loekz IS NOT INITIAL.
        zabaputil_cl_util_util_context=>bapi_msg_add_text( EXPORTING iv_text    = |Purchase requisition item { lv_text } is deleted|
                                                           CHANGING  ct_bapiret = et_bapiret ).
        CONTINUE.
      ENDIF.

      " the X row of the item says which fields change
      UNASSIGN <ls_itemx>.
      LOOP AT it_itemx ASSIGNING FIELD-SYMBOL(<ls_x>).
        IF zabaputil_cl_bus_mock=>plain( field_get( is_data = <ls_x>
                                                    iv_name = 'PREQ_ITEM' ) ) = zabaputil_cl_bus_mock=>plain( lv_bnfpo ).
          ASSIGN <ls_x> TO <ls_itemx>.
          EXIT.
        ENDIF.
      ENDLOOP.
      IF <ls_itemx> IS NOT ASSIGNED.
        CONTINUE.
      ENDIF.

      TRY.
          IF field_get( is_data = <ls_itemx>
                        iv_name = 'QUANTITY' ) = 'X'.
            <ls_eban>-menge = field_get( is_data = <ls_item>
                                         iv_name = 'QUANTITY' ).
            IF <ls_eban>-menge <= 0.
              zabaputil_cl_util_util_context=>bapi_msg_add_text( EXPORTING iv_text    = |Item { lv_text }: enter a quantity|
                                                                 CHANGING  ct_bapiret = et_bapiret ).
            ENDIF.
          ENDIF.
          IF field_get( is_data = <ls_itemx>
                        iv_name = 'PREQ_PRICE' ) = 'X'.
            <ls_eban>-preis = field_get( is_data = <ls_item>
                                         iv_name = 'PREQ_PRICE' ).
          ENDIF.
          IF field_get( is_data = <ls_itemx>
                        iv_name = 'PRICE_UNIT' ) = 'X'.
            <ls_eban>-peinh = field_get( is_data = <ls_item>
                                         iv_name = 'PRICE_UNIT' ).
          ENDIF.
        CATCH cx_root.
          zabaputil_cl_util_util_context=>bapi_msg_add_text( EXPORTING iv_text    = |Item { lv_text }: a number is not valid|
                                                             CHANGING  ct_bapiret = et_bapiret ).
      ENDTRY.
      IF field_get( is_data = <ls_itemx>
                    iv_name = 'DELIV_DATE' ) = 'X'.
        DATA(lv_value) = field_get( is_data = <ls_item>
                                    iv_name = 'DELIV_DATE' ).
        CLEAR lv_date.
        IF strlen( lv_value ) = 8 AND lv_value CO '0123456789' AND lv_value <> '00000000'.
          lv_date = lv_value.
        ELSEIF strlen( lv_value ) = 10 AND lv_value+2(1) = '.' AND lv_value+5(1) = '.'.
          lv_date = |{ lv_value+6(4) }{ lv_value+3(2) }{ lv_value(2) }|.
        ENDIF.
        IF lv_date IS INITIAL.
          zabaputil_cl_util_util_context=>bapi_msg_add_text( EXPORTING iv_text    = |Item { lv_text }: the delivery date is not valid|
                                                             CHANGING  ct_bapiret = et_bapiret ).
        ELSE.
          <ls_eban>-lfdat = lv_date.
        ENDIF.
      ENDIF.
      IF field_get( is_data = <ls_itemx>
                    iv_name = 'FIXED_VEND' ) = 'X'.
        DATA(lv_lifnr) = field_get( is_data = <ls_item>
                                    iv_name = 'FIXED_VEND' ).
        IF lv_lifnr IS INITIAL.
          CLEAR <ls_eban>-flief.
        ELSE.
          <ls_eban>-flief = zabaputil_cl_util_util_context=>conv_alpha_in( to_upper( lv_lifnr ) ).
          IF NOT line_exists( lt_lfa1[ lifnr = <ls_eban>-flief ] ).
            zabaputil_cl_util_util_context=>bapi_msg_add_text( EXPORTING iv_text    = |Vendor { zabaputil_cl_bus_mock=>plain( lv_lifnr ) } does not exist|
                                                               CHANGING  ct_bapiret = et_bapiret ).
          ENDIF.
        ENDIF.
      ENDIF.
      <ls_eban>-peinh = COND #( WHEN <ls_eban>-peinh IS INITIAL THEN 1 ELSE <ls_eban>-peinh ).
      <ls_eban>-rlwrt = <ls_eban>-menge * <ls_eban>-preis / <ls_eban>-peinh.
      lv_changed = lv_changed + 1.
    ENDLOOP.

    " all items or none
    IF zabaputil_cl_util_util_context=>bapi_check_is_error( et_bapiret ) = abap_false.
      zabaputil_cl_bus_mock=>mm_pur_set( is_mm_pur = ls_mm_pur
                                         iv_commit = iv_commit ).
      zabaputil_cl_util_util_context=>bapi_msg_add_text( EXPORTING iv_text    = |Purchase requisition { lv_banfn } changed ({ lv_changed } items)|
                                                                   iv_type    = 'S'
                                                         CHANGING  ct_bapiret = et_bapiret ).
    ENDIF.

    zabaputil_cl_util_util_context=>bapi_finish( CHANGING ct_bapiret  = et_bapiret
                                                          cv_is_error = ev_is_error ).

  ENDMETHOD.

  METHOD zabaputil_if_bus_mm_preq~read_list.

    CLEAR: et_eban, ev_is_error, et_bapiret.

    LOOP AT zabaputil_cl_bus_mock=>mm_pur_get( )-t_eban INTO DATA(ls_eban).
      IF iv_max_rows > 0 AND lines( et_eban ) >= iv_max_rows.
        EXIT.
      ENDIF.
      IF zabaputil_cl_bus_mock=>range_match( iv_value = ls_eban-banfn
                                             it_range = it_banfn ) = abap_false
          OR zabaputil_cl_bus_mock=>range_match( iv_value = ls_eban-bnfpo
                                                 it_range = it_bnfpo ) = abap_false
          OR zabaputil_cl_bus_mock=>range_match( iv_value = ls_eban-bsart
                                                 it_range = it_bsart ) = abap_false
          OR zabaputil_cl_bus_mock=>range_match( iv_value = ls_eban-matnr
                                                 it_range = it_matnr ) = abap_false
          OR zabaputil_cl_bus_mock=>range_match( iv_value = ls_eban-werks
                                                 it_range = it_werks ) = abap_false
          OR zabaputil_cl_bus_mock=>range_match( iv_value = ls_eban-frgkz
                                                 it_range = it_frgkz ) = abap_false
          OR zabaputil_cl_bus_mock=>selopt_match( is_row    = ls_eban
                                                  it_selopt = it_selopt ) = abap_false.
        CONTINUE.
      ENDIF.
      INSERT ls_eban INTO TABLE et_eban.
    ENDLOOP.

    zabaputil_cl_util_util_context=>bapi_finish( CHANGING ct_bapiret  = et_bapiret
                                                          cv_is_error = ev_is_error ).

  ENDMETHOD.

  METHOD zabaputil_if_bus_mm_preq~create.

    DATA ls_eban  TYPE zabaputil_if_bus_mm_preq=>ty_s_eban.
    DATA lt_eban  TYPE zabaputil_if_bus_mm_preq=>ty_t_eban.
    DATA lv_date  TYPE string.
    DATA lv_banfn TYPE n LENGTH 10.
    FIELD-SYMBOLS <ls_item>    TYPE any.
    FIELD-SYMBOLS <ls_account> TYPE any.

    CLEAR: ev_banfn, ev_is_error, et_bapiret.

    DATA(ls_mm_pur) = zabaputil_cl_bus_mock=>mm_pur_get( ).
    DATA(ls_mm) = zabaputil_cl_bus_mock=>mm_get( ).
    DATA(lv_today) = zabaputil_cl_util_util_context=>time_get_utc_now( )-date.
    DATA(lv_bsart) = to_upper( field_get( is_data = is_header
                                          iv_name = 'PR_TYPE' ) ).

    IF it_item IS INITIAL.
      zabaputil_cl_util_util_context=>bapi_msg_add_text( EXPORTING iv_text    = `No item given`
                                                         CHANGING  ct_bapiret = et_bapiret ).
    ENDIF.

    LOOP AT it_item ASSIGNING <ls_item>.
      DATA(lv_index) = sy-tabix.
      CLEAR ls_eban.
      ls_eban-bnfpo = field_get( is_data = <ls_item>
                                 iv_name = 'PREQ_ITEM' ).
      IF ls_eban-bnfpo IS INITIAL.
        ls_eban-bnfpo = lv_index * 10.
      ENDIF.
      ls_eban-bsart = COND #( WHEN lv_bsart IS INITIAL THEN 'NB' ELSE lv_bsart ).
      ls_eban-bstyp = 'B'.
      ls_eban-statu = 'N'.
      ls_eban-frgkz = 'X'.
      ls_eban-frggr = '01'.
      ls_eban-ernam = zabaputil_cl_util_util_context=>context_get_user_tech( ).
      ls_eban-erdat = lv_today.
      ls_eban-badat = lv_today.
      ls_eban-matnr = to_upper( field_get( is_data = <ls_item>
                                           iv_name = 'MATERIAL' ) ).
      ls_eban-ematn = ls_eban-matnr.
      ls_eban-werks = to_upper( field_get( is_data = <ls_item>
                                           iv_name = 'PLANT' ) ).
      ls_eban-lgort = to_upper( field_get( is_data = <ls_item>
                                           iv_name = 'STORE_LOC' ) ).
      ls_eban-meins = to_upper( field_get( is_data = <ls_item>
                                           iv_name = 'UNIT' ) ).
      ls_eban-afnam = field_get( is_data = <ls_item>
                                 iv_name = 'PREQ_NAME' ).
      ls_eban-bednr = field_get( is_data = <ls_item>
                                 iv_name = 'TRACKINGNO' ).
      ls_eban-txz01 = field_get( is_data = <ls_item>
                                 iv_name = 'SHORT_TEXT' ).
      ls_eban-ekgrp = field_get( is_data = <ls_item>
                                 iv_name = 'PUR_GROUP' ).
      ls_eban-reswk = to_upper( field_get( is_data = <ls_item>
                                           iv_name = 'SUPPL_PLNT' ) ).
      TRY.
          ls_eban-menge = field_get( is_data = <ls_item>
                                     iv_name = 'QUANTITY' ).
        CATCH cx_root.
          CLEAR ls_eban-menge.
      ENDTRY.
      lv_date = field_get( is_data = <ls_item>
                           iv_name = 'DELIV_DATE' ).
      ls_eban-lfdat = COND #( WHEN strlen( lv_date ) = 8 AND lv_date CO '0123456789' AND lv_date <> '00000000'
                              THEN lv_date ELSE lv_today + 14 ).
      LOOP AT it_account ASSIGNING <ls_account>.
        IF zabaputil_cl_bus_mock=>plain( field_get( is_data = <ls_account>
                                                    iv_name = 'PREQ_ITEM' ) ) = zabaputil_cl_bus_mock=>plain( ls_eban-bnfpo )
            AND field_get( is_data = <ls_account>
                           iv_name = 'COSTCENTER' ) IS NOT INITIAL.
          ls_eban-knttp = 'K'.
        ENDIF.
      ENDLOOP.

      " what the module checks first: the material in the plant, the unit, the quantity
      DATA(lv_item) = zabaputil_cl_bus_mock=>plain( ls_eban-bnfpo ).
      DATA(lv_known) = abap_false.
      LOOP AT ls_mm-t_mara INTO DATA(ls_mara).
        IF zabaputil_cl_bus_mock=>plain( ls_mara-matnr ) = zabaputil_cl_bus_mock=>plain( ls_eban-matnr ).
          lv_known = abap_true.
          IF ls_eban-meins IS INITIAL.
            ls_eban-meins = ls_mara-meins.
          ELSEIF ls_eban-meins <> ls_mara-meins.
            zabaputil_cl_util_util_context=>bapi_msg_add_text(
              EXPORTING iv_text    = |Item { lv_item }: unit { ls_eban-meins } is not the base unit { ls_mara-meins }|
              CHANGING  ct_bapiret = et_bapiret ).
          ENDIF.
          EXIT.
        ENDIF.
      ENDLOOP.
      IF lv_known = abap_false.
        zabaputil_cl_util_util_context=>bapi_msg_add_text(
          EXPORTING iv_text    = |Item { lv_item }: material { zabaputil_cl_bus_mock=>plain( ls_eban-matnr ) } does not exist|
          CHANGING  ct_bapiret = et_bapiret ).
      ELSEIF NOT line_exists( ls_mm-t_marc[ matnr = ls_mara-matnr werks = ls_eban-werks ] ).
        zabaputil_cl_util_util_context=>bapi_msg_add_text(
          EXPORTING iv_text    = |Item { lv_item }: material { zabaputil_cl_bus_mock=>plain( ls_eban-matnr ) } is not maintained in plant { ls_eban-werks }|
          CHANGING  ct_bapiret = et_bapiret ).
      ENDIF.
      IF ls_eban-menge <= 0.
        zabaputil_cl_util_util_context=>bapi_msg_add_text( EXPORTING iv_text    = |Item { lv_item }: enter a quantity greater than zero|
                                                           CHANGING  ct_bapiret = et_bapiret ).
      ENDIF.
      INSERT ls_eban INTO TABLE lt_eban.
    ENDLOOP.

    IF zabaputil_cl_util_util_context=>bapi_check_is_error( et_bapiret ) = abap_false.
      IF iv_testrun = abap_true.
        zabaputil_cl_util_util_context=>bapi_msg_add_text( EXPORTING iv_text    = `Purchase requisition checked, nothing posted`
                                                                     iv_type    = 'S'
                                                           CHANGING  ct_bapiret = et_bapiret ).
      ELSE.
        ls_mm_pur-last_banfn = ls_mm_pur-last_banfn + 1.
        lv_banfn = ls_mm_pur-last_banfn.
        LOOP AT lt_eban INTO ls_eban.
          ls_eban-banfn = lv_banfn.
          INSERT ls_eban INTO TABLE ls_mm_pur-t_eban.
        ENDLOOP.
        zabaputil_cl_bus_mock=>mm_pur_set( is_mm_pur = ls_mm_pur
                                           iv_commit = iv_commit ).
        ev_banfn = lv_banfn.
        zabaputil_cl_util_util_context=>bapi_msg_add_text(
          EXPORTING iv_text    = |Purchase requisition { zabaputil_cl_bus_mock=>plain( lv_banfn ) } created|
                    iv_type    = 'S'
          CHANGING  ct_bapiret = et_bapiret ).
      ENDIF.
    ENDIF.

    zabaputil_cl_util_util_context=>bapi_finish( CHANGING ct_bapiret  = et_bapiret
                                                          cv_is_error = ev_is_error ).

  ENDMETHOD.

ENDCLASS.
