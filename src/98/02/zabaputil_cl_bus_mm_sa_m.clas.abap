"! Mock of zabaputil_if_bus_mm_sa
"!
"! Reads the scheduling agreements of the purchasing test data of
"! zabaputil_cl_bus_mock (mm_pur_get: the purchasing documents of category L),
"! creates them and maintains their schedule lines. change( ) is not mocked.
CLASS zabaputil_cl_bus_mm_sa_m DEFINITION
  PUBLIC
  FINAL
  CREATE PUBLIC.

  PUBLIC SECTION.

    INTERFACES zabaputil_if_bus_mm_sa.

  PROTECTED SECTION.
  PRIVATE SECTION.

    "! A field of a structure by its name, as text - initial when it has no such field
    METHODS field_get
      IMPORTING
        is_data       TYPE any
        iv_name       TYPE clike
      RETURNING
        VALUE(result) TYPE string.

    "! A date as a BAPI takes it, YYYYMMDD or DD.MM.YYYY - initial when it is neither
    METHODS date_get
      IMPORTING
        iv_value      TYPE clike
      RETURNING
        VALUE(result) TYPE d.

    "! The number of a scheduling agreement of the test data, with leading zeros -
    "! initial when there is no such agreement
    METHODS sa_number_get
      IMPORTING
        is_mm_pur     TYPE zabaputil_cl_bus_mock=>ty_s_mm_pur
        iv_ebeln      TYPE clike
      RETURNING
        VALUE(result) TYPE zabaputil_if_bus_mm_po=>ty_s_ekko-ebeln.

ENDCLASS.


CLASS zabaputil_cl_bus_mm_sa_m IMPLEMENTATION.

  METHOD field_get.

    FIELD-SYMBOLS <lv_field> TYPE any.

    ASSIGN COMPONENT iv_name OF STRUCTURE is_data TO <lv_field>.
    IF sy-subrc = 0.
      result = condense( |{ <lv_field> }| ).
    ENDIF.

  ENDMETHOD.

  METHOD date_get.

    DATA(lv_value) = condense( iv_value ).
    IF strlen( lv_value ) = 8 AND lv_value CO '0123456789' AND lv_value <> '00000000'.
      result = lv_value.
    ELSEIF strlen( lv_value ) = 10 AND lv_value+2(1) = '.' AND lv_value+5(1) = '.'.
      DATA(lv_date) = |{ lv_value+6(4) }{ lv_value+3(2) }{ lv_value(2) }|.
      IF lv_date CO '0123456789'.
        result = lv_date.
      ENDIF.
    ENDIF.

  ENDMETHOD.

  METHOD sa_number_get.

    DATA(lv_ebeln) = zabaputil_cl_bus_mock=>plain( iv_ebeln ).
    LOOP AT is_mm_pur-t_ekko INTO DATA(ls_ekko) WHERE bstyp = 'L'.
      IF zabaputil_cl_bus_mock=>plain( ls_ekko-ebeln ) = lv_ebeln.
        result = ls_ekko-ebeln.
        RETURN.
      ENDIF.
    ENDLOOP.

  ENDMETHOD.

  METHOD zabaputil_if_bus_mm_sa~read.

    CLEAR: es_header, et_item, et_schedule, ev_is_error, et_bapiret.

    DATA(ls_mm_pur) = zabaputil_cl_bus_mock=>mm_pur_get( ).
    DATA(lv_number) = sa_number_get( is_mm_pur = ls_mm_pur
                                     iv_ebeln  = iv_ebeln ).

    IF lv_number IS INITIAL.
      zabaputil_cl_util_util_context=>bapi_msg_add_text(
        EXPORTING iv_text    = |Scheduling agreement { zabaputil_cl_bus_mock=>plain( iv_ebeln ) } does not exist|
        CHANGING  ct_bapiret = et_bapiret ).
    ELSE.
      DATA(ls_ekko) = ls_mm_pur-t_ekko[ ebeln = lv_number ].
      es_header = VALUE #( number     = ls_ekko-ebeln
                           comp_code  = ls_ekko-bukrs
                           doc_type   = ls_ekko-bsart
                           delete_ind = ls_ekko-loekz
                           status     = ls_ekko-statu
                           creat_date = ls_ekko-aedat
                           created_by = ls_ekko-ernam
                           item_intvl = ls_ekko-pincr
                           vendor     = ls_ekko-lifnr
                           langu      = ls_ekko-spras
                           pmnttrms   = ls_ekko-zterm
                           purch_org  = ls_ekko-ekorg
                           pur_group  = ls_ekko-ekgrp
                           currency   = ls_ekko-waers
                           exch_rate  = ls_ekko-wkurs
                           doc_date   = ls_ekko-bedat
                           vper_start = ls_ekko-kdatb
                           vper_end   = ls_ekko-kdate
                           incoterms1 = ls_ekko-inco1
                           incoterms2 = ls_ekko-inco2
                           our_ref    = ls_ekko-unsez ).
      LOOP AT ls_mm_pur-t_ekpo INTO DATA(ls_ekpo) WHERE ebeln = lv_number.
        INSERT VALUE #( item_no       = ls_ekpo-ebelp
                        delete_ind    = ls_ekpo-loekz
                        short_text    = ls_ekpo-txz01
                        material      = ls_ekpo-matnr
                        material_long = ls_ekpo-matnr
                        plant         = ls_ekpo-werks
                        stge_loc      = ls_ekpo-lgort
                        matl_group    = ls_ekpo-matkl
                        vend_mat      = ls_ekpo-idnlf
                        target_qty    = ls_ekpo-ktmng
                        po_unit       = ls_ekpo-meins
                        orderpr_un    = ls_ekpo-bprme
                        conv_num1     = ls_ekpo-bpumz
                        conv_den1     = ls_ekpo-bpumn
                        net_price     = ls_ekpo-netpr
                        price_unit    = ls_ekpo-peinh
                        gr_pr_time    = ls_ekpo-webaz
                        tax_code      = ls_ekpo-mwskz
                        no_more_gr    = ls_ekpo-elikz
                        final_inv     = ls_ekpo-erekz
                        item_cat      = ls_ekpo-pstyp
                        acctasscat    = ls_ekpo-knttp
                        gr_ind        = ls_ekpo-wepos
                        gr_non_val    = ls_ekpo-weunb
                        ir_ind        = ls_ekpo-repos
                        gr_basediv    = ls_ekpo-webre
                        acknowl_no    = ls_ekpo-labnr
                        plan_del      = ls_ekpo-plifz ) INTO TABLE et_item.
      ENDLOOP.
      " the dates in the external format, as the BAPI gives them
      LOOP AT ls_mm_pur-t_eket INTO DATA(ls_eket) WHERE ebeln = lv_number.
        INSERT VALUE #( item_no        = ls_eket-ebelp
                        sched_line     = ls_eket-etenr
                        del_datcat_ext = 'D'
                        delivery_date  = |{ ls_eket-eindt+6(2) }.{ ls_eket-eindt+4(2) }.{ ls_eket-eindt(4) }|
                        quantity       = ls_eket-menge
                        deliv_time     = ls_eket-uzeit
                        stat_date      = ls_eket-slfdt
                        preq_no        = ls_eket-banfn
                        preq_item      = ls_eket-bnfpo
                        po_date        = ls_eket-bedat
                        batch          = ls_eket-charg
                        vend_batch     = ls_eket-licha ) INTO TABLE et_schedule.
      ENDLOOP.
      SORT et_schedule BY item_no sched_line.
    ENDIF.

    zabaputil_cl_util_util_context=>bapi_finish( CHANGING ct_bapiret  = et_bapiret
                                                          cv_is_error = ev_is_error ).

  ENDMETHOD.

  METHOD zabaputil_if_bus_mm_sa~create.

    DATA ls_ekko   TYPE zabaputil_if_bus_mm_po=>ty_s_ekko.
    DATA ls_ekpo   TYPE zabaputil_if_bus_mm_po=>ty_s_ekpo.
    DATA lt_ekpo   TYPE zabaputil_if_bus_mm_po=>ty_t_ekpo.
    DATA lv_number TYPE n LENGTH 10 VALUE '5500000000'.
    FIELD-SYMBOLS <ls_item> TYPE any.

    CLEAR: ev_ebeln, ev_is_error, et_bapiret.

    DATA(ls_mm_pur) = zabaputil_cl_bus_mock=>mm_pur_get( ).
    DATA(lv_today) = zabaputil_cl_util_util_context=>time_get_utc_now( )-date.

    ls_ekko-lifnr = zabaputil_cl_util_util_context=>conv_alpha_in( to_upper( field_get( is_data = is_header
                                                                                         iv_name = 'VENDOR' ) ) ).
    ls_ekko-bsart = to_upper( field_get( is_data = is_header
                                         iv_name = 'DOC_TYPE' ) ).
    ls_ekko-bukrs = field_get( is_data = is_header
                               iv_name = 'COMP_CODE' ).
    ls_ekko-ekorg = field_get( is_data = is_header
                               iv_name = 'PURCH_ORG' ).
    ls_ekko-ekgrp = field_get( is_data = is_header
                               iv_name = 'PUR_GROUP' ).
    ls_ekko-waers = to_upper( field_get( is_data = is_header
                                         iv_name = 'CURRENCY' ) ).
    ls_ekko-kdatb = date_get( field_get( is_data = is_header
                                         iv_name = 'VPER_START' ) ).
    ls_ekko-kdate = date_get( field_get( is_data = is_header
                                         iv_name = 'VPER_END' ) ).
    ls_ekko-bsart = COND #( WHEN ls_ekko-bsart IS INITIAL THEN 'LP' ELSE ls_ekko-bsart ).
    ls_ekko-bukrs = COND #( WHEN ls_ekko-bukrs IS INITIAL THEN '1000' ELSE ls_ekko-bukrs ).
    ls_ekko-ekorg = COND #( WHEN ls_ekko-ekorg IS INITIAL THEN '1000' ELSE ls_ekko-ekorg ).
    ls_ekko-ekgrp = COND #( WHEN ls_ekko-ekgrp IS INITIAL THEN '001' ELSE ls_ekko-ekgrp ).
    ls_ekko-waers = COND #( WHEN ls_ekko-waers IS INITIAL THEN 'EUR' ELSE ls_ekko-waers ).
    ls_ekko-kdatb = COND #( WHEN ls_ekko-kdatb IS INITIAL THEN lv_today ELSE ls_ekko-kdatb ).
    ls_ekko-kdate = COND #( WHEN ls_ekko-kdate IS INITIAL THEN ls_ekko-kdatb + 365 ELSE ls_ekko-kdate ).
    ls_ekko-bstyp = 'L'.
    ls_ekko-pincr = '00010'.
    ls_ekko-spras = 'E'.
    ls_ekko-zterm = '0001'.
    ls_ekko-wkurs = 1.
    ls_ekko-aedat = lv_today.
    ls_ekko-bedat = lv_today.
    ls_ekko-ernam = zabaputil_cl_util_util_context=>context_get_user_tech( ).

    DATA(lt_lfa1) = zabaputil_cl_bus_mock=>sd_get( )-t_lfa1.
    IF zabaputil_cl_bus_mock=>plain( ls_ekko-lifnr ) IS INITIAL.
      zabaputil_cl_util_util_context=>bapi_msg_add_text( EXPORTING iv_text    = `Enter a vendor`
                                                         CHANGING  ct_bapiret = et_bapiret ).
    ELSEIF NOT line_exists( lt_lfa1[ lifnr = ls_ekko-lifnr ] ).
      zabaputil_cl_util_util_context=>bapi_msg_add_text(
        EXPORTING iv_text    = |Vendor { zabaputil_cl_bus_mock=>plain( ls_ekko-lifnr ) } does not exist|
        CHANGING  ct_bapiret = et_bapiret ).
    ENDIF.
    IF ls_ekko-kdate < ls_ekko-kdatb.
      zabaputil_cl_util_util_context=>bapi_msg_add_text( EXPORTING iv_text    = `The validity ends before it starts`
                                                         CHANGING  ct_bapiret = et_bapiret ).
    ENDIF.
    IF it_item IS INITIAL.
      zabaputil_cl_util_util_context=>bapi_msg_add_text( EXPORTING iv_text    = `No item given`
                                                         CHANGING  ct_bapiret = et_bapiret ).
    ENDIF.

    DATA(lt_mara) = zabaputil_cl_bus_mock=>mm_get( )-t_mara.
    LOOP AT it_item ASSIGNING <ls_item>.
      DATA(lv_tabix) = sy-tabix.
      CLEAR ls_ekpo.
      ls_ekpo-ebelp = field_get( is_data = <ls_item>
                                 iv_name = 'ITEM_NO' ).
      IF ls_ekpo-ebelp IS INITIAL.
        ls_ekpo-ebelp = lv_tabix * 10.
      ENDIF.
      ls_ekpo-matnr = to_upper( field_get( is_data = <ls_item>
                                           iv_name = 'MATERIAL' ) ).
      ls_ekpo-ematn = ls_ekpo-matnr.
      ls_ekpo-txz01 = field_get( is_data = <ls_item>
                                 iv_name = 'SHORT_TEXT' ).
      ls_ekpo-werks = to_upper( field_get( is_data = <ls_item>
                                           iv_name = 'PLANT' ) ).
      ls_ekpo-lgort = to_upper( field_get( is_data = <ls_item>
                                           iv_name = 'STGE_LOC' ) ).
      ls_ekpo-meins = to_upper( field_get( is_data = <ls_item>
                                           iv_name = 'PO_UNIT' ) ).
      TRY.
          ls_ekpo-ktmng = field_get( is_data = <ls_item>
                                     iv_name = 'TARGET_QTY' ).
          ls_ekpo-netpr = field_get( is_data = <ls_item>
                                     iv_name = 'NET_PRICE' ).
          ls_ekpo-peinh = field_get( is_data = <ls_item>
                                     iv_name = 'PRICE_UNIT' ).
        CATCH cx_root.
          zabaputil_cl_util_util_context=>bapi_msg_add_text( EXPORTING iv_text    = |Item { lv_tabix }: a number is not valid|
                                                             CHANGING  ct_bapiret = et_bapiret ).
      ENDTRY.
      ls_ekpo-peinh = COND #( WHEN ls_ekpo-peinh IS INITIAL THEN 1 ELSE ls_ekpo-peinh ).

      DATA(ls_mara) = VALUE #( lt_mara[ matnr = ls_ekpo-matnr ] OPTIONAL ).
      IF ls_ekpo-matnr IS INITIAL.
        zabaputil_cl_util_util_context=>bapi_msg_add_text( EXPORTING iv_text    = |Item { ls_ekpo-ebelp }: enter a material|
                                                           CHANGING  ct_bapiret = et_bapiret ).
      ELSEIF ls_mara IS INITIAL.
        zabaputil_cl_util_util_context=>bapi_msg_add_text( EXPORTING iv_text    = |Material { ls_ekpo-matnr } does not exist|
                                                           CHANGING  ct_bapiret = et_bapiret ).
      ENDIF.
      IF ls_ekpo-ktmng <= 0.
        zabaputil_cl_util_util_context=>bapi_msg_add_text( EXPORTING iv_text    = |Item { ls_ekpo-ebelp }: enter a target quantity|
                                                           CHANGING  ct_bapiret = et_bapiret ).
      ENDIF.
      IF ls_ekpo-werks IS INITIAL.
        zabaputil_cl_util_util_context=>bapi_msg_add_text( EXPORTING iv_text    = |Item { ls_ekpo-ebelp }: enter a plant|
                                                           CHANGING  ct_bapiret = et_bapiret ).
      ENDIF.
      IF ls_ekpo-meins IS INITIAL.
        ls_ekpo-meins = ls_mara-meins.
      ENDIF.

      ls_ekpo-menge = ls_ekpo-ktmng.
      ls_ekpo-bukrs = ls_ekko-bukrs.
      ls_ekpo-aedat = lv_today.
      ls_ekpo-matkl = ls_mara-matkl.
      ls_ekpo-mtart = ls_mara-mtart.
      ls_ekpo-bprme = ls_ekpo-meins.
      ls_ekpo-bpumz = 1.
      ls_ekpo-bpumn = 1.
      ls_ekpo-umrez = 1.
      ls_ekpo-umren = 1.
      ls_ekpo-netwr = ls_ekpo-ktmng * ls_ekpo-netpr / ls_ekpo-peinh.
      ls_ekpo-brtwr = ls_ekpo-netwr.
      ls_ekpo-pstyp = '0'.
      ls_ekpo-bstyp = 'L'.
      ls_ekpo-wepos = abap_true.
      ls_ekpo-repos = abap_true.
      ls_ekpo-webre = abap_true.
      INSERT ls_ekpo INTO TABLE lt_ekpo.
    ENDLOOP.

    " all items or no agreement - a test run only checks; the number follows the
    " highest of the agreements
    IF zabaputil_cl_util_util_context=>bapi_check_is_error( et_bapiret ) = abap_false AND iv_testrun = abap_false.
      LOOP AT ls_mm_pur-t_ekko INTO DATA(ls_existing) WHERE bstyp = 'L'.
        IF ls_existing-ebeln > lv_number.
          lv_number = ls_existing-ebeln.
        ENDIF.
      ENDLOOP.
      lv_number = lv_number + 1.
      ls_ekko-ebeln = lv_number.
      INSERT ls_ekko INTO TABLE ls_mm_pur-t_ekko.
      LOOP AT lt_ekpo INTO ls_ekpo.
        ls_ekpo-ebeln = ls_ekko-ebeln.
        INSERT ls_ekpo INTO TABLE ls_mm_pur-t_ekpo.
      ENDLOOP.
      zabaputil_cl_bus_mock=>mm_pur_set( is_mm_pur = ls_mm_pur
                                         iv_commit = iv_commit ).
      ev_ebeln = ls_ekko-ebeln.
      zabaputil_cl_util_util_context=>bapi_msg_add_text( EXPORTING iv_text    = |Scheduling agreement created under the number { ev_ebeln }|
                                                                   iv_type    = 'S'
                                                         CHANGING  ct_bapiret = et_bapiret ).
    ENDIF.

    zabaputil_cl_util_util_context=>bapi_finish( CHANGING ct_bapiret  = et_bapiret
                                                          cv_is_error = ev_is_error ).

  ENDMETHOD.

  METHOD zabaputil_if_bus_mm_sa~change.

    CLEAR: ev_is_error, et_bapiret.

    zabaputil_cl_util_util_context=>bapi_msg_add_text( EXPORTING iv_text    = `change( ) of mm_sa is not mocked`
                                                       CHANGING  ct_bapiret = et_bapiret ).
    ev_is_error = abap_true.

  ENDMETHOD.

  METHOD zabaputil_if_bus_mm_sa~maintain_schedule.

    DATA ls_eket    TYPE zabaputil_if_bus_mm_po=>ty_s_eket.
    DATA lt_deleted TYPE zabaputil_if_bus_mm_po=>ty_t_eket.
    FIELD-SYMBOLS <ls_row>  TYPE any.
    FIELD-SYMBOLS <ls_x>    TYPE any.
    FIELD-SYMBOLS <ls_eket> TYPE zabaputil_if_bus_mm_po=>ty_s_eket.

    CLEAR: ev_is_error, et_bapiret.

    DATA(ls_mm_pur) = zabaputil_cl_bus_mock=>mm_pur_get( ).
    DATA(lv_ebeln) = zabaputil_cl_bus_mock=>plain( iv_ebeln ).
    DATA(lv_number) = sa_number_get( is_mm_pur = ls_mm_pur
                                     iv_ebeln  = iv_ebeln ).
    IF lv_number IS INITIAL.
      zabaputil_cl_util_util_context=>bapi_msg_add_text( EXPORTING iv_text    = |Scheduling agreement { lv_ebeln } does not exist|
                                                         CHANGING  ct_bapiret = et_bapiret ).
      zabaputil_cl_util_util_context=>bapi_finish( CHANGING ct_bapiret  = et_bapiret
                                                            cv_is_error = ev_is_error ).
      RETURN.
    ENDIF.
    DATA(ls_ekko) = ls_mm_pur-t_ekko[ ebeln = lv_number ].
    DATA(lv_today) = zabaputil_cl_util_util_context=>time_get_utc_now( )-date.
    DATA(lv_changed) = 0.

    LOOP AT it_schedule ASSIGNING <ls_row>.
      DATA(lv_item) = zabaputil_cl_bus_mock=>plain( field_get( is_data = <ls_row>
                                                               iv_name = 'ITEM_NO' ) ).
      DATA(lv_line) = zabaputil_cl_bus_mock=>plain( field_get( is_data = <ls_row>
                                                               iv_name = 'SCHED_LINE' ) ).
      UNASSIGN <ls_x>.
      LOOP AT it_schedulex ASSIGNING FIELD-SYMBOL(<ls_schedulex>).
        IF zabaputil_cl_bus_mock=>plain( field_get( is_data = <ls_schedulex>
                                                    iv_name = 'ITEM_NO' ) ) = lv_item
            AND zabaputil_cl_bus_mock=>plain( field_get( is_data = <ls_schedulex>
                                                         iv_name = 'SCHED_LINE' ) ) = lv_line.
          ASSIGN <ls_schedulex> TO <ls_x>.
          EXIT.
        ENDIF.
      ENDLOOP.

      DATA(ls_ekpo) = VALUE zabaputil_if_bus_mm_po=>ty_s_ekpo( ).
      LOOP AT ls_mm_pur-t_ekpo INTO DATA(ls_item) WHERE ebeln = lv_number.
        IF zabaputil_cl_bus_mock=>plain( ls_item-ebelp ) = lv_item.
          ls_ekpo = ls_item.
          EXIT.
        ENDIF.
      ENDLOOP.
      IF ls_ekpo IS INITIAL.
        zabaputil_cl_util_util_context=>bapi_msg_add_text( EXPORTING iv_text    = |Item { lv_item } of scheduling agreement { lv_ebeln } does not exist|
                                                           CHANGING  ct_bapiret = et_bapiret ).
        CONTINUE.
      ENDIF.

      UNASSIGN <ls_eket>.
      IF lv_line IS NOT INITIAL.
        LOOP AT ls_mm_pur-t_eket ASSIGNING FIELD-SYMBOL(<ls_eket_hit>) WHERE ebeln = lv_number AND ebelp = ls_ekpo-ebelp.
          IF zabaputil_cl_bus_mock=>plain( <ls_eket_hit>-etenr ) = lv_line.
            ASSIGN <ls_eket_hit> TO <ls_eket>.
            EXIT.
          ENDIF.
        ENDLOOP.
      ENDIF.

      DATA(lv_date) = date_get( field_get( is_data = <ls_row>
                                           iv_name = 'DELIVERY_DATE' ) ).
      DATA(lv_quantity) = field_get( is_data = <ls_row>
                                     iv_name = 'QUANTITY' ).
      DATA(lv_delete) = xsdbool( field_get( is_data = <ls_row>
                                            iv_name = 'DELETE_IND' ) IS NOT INITIAL ).

      IF <ls_eket> IS ASSIGNED.
        " an existing line: deleted, or the fields the X row flags
        IF lv_delete = abap_true.
          IF <ls_eket>-wemng > 0.
            zabaputil_cl_util_util_context=>bapi_msg_add_text( EXPORTING iv_text    = |Schedule line { lv_line } of item { lv_item } is received already|
                                                               CHANGING  ct_bapiret = et_bapiret ).
            CONTINUE.
          ENDIF.
          INSERT <ls_eket> INTO TABLE lt_deleted.
          lv_changed = lv_changed + 1.
          CONTINUE.
        ENDIF.
        IF <ls_x> IS NOT ASSIGNED.
          CONTINUE.
        ENDIF.
        IF field_get( is_data = <ls_x>
                      iv_name = 'DELIVERY_DATE' ) = 'X'.
          IF lv_date IS INITIAL.
            zabaputil_cl_util_util_context=>bapi_msg_add_text( EXPORTING iv_text    = |Item { lv_item }: the delivery date is not valid|
                                                               CHANGING  ct_bapiret = et_bapiret ).
          ELSE.
            <ls_eket>-eindt = lv_date.
            <ls_eket>-slfdt = lv_date.
          ENDIF.
        ENDIF.
        IF field_get( is_data = <ls_x>
                      iv_name = 'QUANTITY' ) = 'X'.
          TRY.
              <ls_eket>-menge = lv_quantity.
            CATCH cx_root.
              zabaputil_cl_util_util_context=>bapi_msg_add_text( EXPORTING iv_text    = |Item { lv_item }: a number is not valid|
                                                                 CHANGING  ct_bapiret = et_bapiret ).
          ENDTRY.
        ENDIF.
        lv_changed = lv_changed + 1.
      ELSEIF lv_delete = abap_true.
        zabaputil_cl_util_util_context=>bapi_msg_add_text( EXPORTING iv_text    = |Schedule line { lv_line } of item { lv_item } does not exist|
                                                           CHANGING  ct_bapiret = et_bapiret ).
      ELSE.
        " a new line: date and quantity, the number after the last of the item
        CLEAR ls_eket.
        ls_eket-ebeln = lv_number.
        ls_eket-ebelp = ls_ekpo-ebelp.
        LOOP AT ls_mm_pur-t_eket INTO DATA(ls_last) WHERE ebeln = lv_number AND ebelp = ls_ekpo-ebelp.
          IF ls_last-etenr > ls_eket-etenr.
            ls_eket-etenr = ls_last-etenr.
          ENDIF.
        ENDLOOP.
        ls_eket-etenr = ls_eket-etenr + 1.
        ls_eket-eindt = lv_date.
        ls_eket-slfdt = lv_date.
        ls_eket-lpein = '1'.
        ls_eket-bedat = lv_today.
        TRY.
            ls_eket-menge = lv_quantity.
          CATCH cx_root.
            CLEAR ls_eket-menge.
        ENDTRY.
        IF lv_date IS INITIAL.
          zabaputil_cl_util_util_context=>bapi_msg_add_text( EXPORTING iv_text    = |Item { lv_item }: the delivery date is not valid|
                                                             CHANGING  ct_bapiret = et_bapiret ).
        ELSEIF lv_date < ls_ekko-kdatb OR lv_date > ls_ekko-kdate.
          zabaputil_cl_util_util_context=>bapi_msg_add_text( EXPORTING iv_text    = |Item { lv_item }: the delivery date is outside the validity|
                                                             CHANGING  ct_bapiret = et_bapiret ).
        ENDIF.
        IF ls_eket-menge <= 0.
          zabaputil_cl_util_util_context=>bapi_msg_add_text( EXPORTING iv_text    = |Item { lv_item }: enter a quantity|
                                                             CHANGING  ct_bapiret = et_bapiret ).
        ENDIF.
        INSERT ls_eket INTO TABLE ls_mm_pur-t_eket.
        lv_changed = lv_changed + 1.
      ENDIF.
    ENDLOOP.

    " all lines or none
    IF zabaputil_cl_util_util_context=>bapi_check_is_error( et_bapiret ) = abap_false.
      LOOP AT lt_deleted INTO DATA(ls_deleted).
        DELETE ls_mm_pur-t_eket WHERE ebeln = ls_deleted-ebeln AND ebelp = ls_deleted-ebelp AND etenr = ls_deleted-etenr.
      ENDLOOP.
      zabaputil_cl_bus_mock=>mm_pur_set( is_mm_pur = ls_mm_pur
                                         iv_commit = iv_commit ).
      zabaputil_cl_util_util_context=>bapi_msg_add_text( EXPORTING iv_text    = |Schedule of agreement { lv_ebeln } changed ({ lv_changed } lines)|
                                                                   iv_type    = 'S'
                                                         CHANGING  ct_bapiret = et_bapiret ).
    ENDIF.

    zabaputil_cl_util_util_context=>bapi_finish( CHANGING ct_bapiret  = et_bapiret
                                                          cv_is_error = ev_is_error ).

  ENDMETHOD.

ENDCLASS.
