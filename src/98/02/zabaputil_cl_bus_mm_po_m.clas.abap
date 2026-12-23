"! Mock of zabaputil_if_bus_mm_po
"!
"! Reads and creates the purchase orders of the purchasing test data of
"! zabaputil_cl_bus_mock (mm_pur_get) - with their schedule lines, texts and
"! history -, sets the deletion indicator and changes the texts. An order
"! created from a requisition marks the requisition as ordered. change( )
"! changes quantity, net price, deletion indicator and acknowledgment number
"! of items and delivery date and quantity of schedule lines - the header
"! stays as it is.
CLASS zabaputil_cl_bus_mm_po_m DEFINITION
  PUBLIC
  FINAL
  CREATE PUBLIC.

  PUBLIC SECTION.

    INTERFACES zabaputil_if_bus_mm_po.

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

    "! The number of a purchase order of the test data, with leading zeros - initial
    "! when there is no such order
    METHODS po_number_get
      IMPORTING
        is_mm_pur     TYPE zabaputil_cl_bus_mock=>ty_s_mm_pur
        iv_ebeln      TYPE clike
      RETURNING
        VALUE(result) TYPE zabaputil_if_bus_mm_po=>ty_s_ekko-ebeln.

ENDCLASS.


CLASS zabaputil_cl_bus_mm_po_m IMPLEMENTATION.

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

  METHOD po_number_get.

    DATA(lv_ebeln) = zabaputil_cl_bus_mock=>plain( iv_ebeln ).
    LOOP AT is_mm_pur-t_ekko INTO DATA(ls_ekko).
      IF zabaputil_cl_bus_mock=>plain( ls_ekko-ebeln ) = lv_ebeln.
        result = ls_ekko-ebeln.
        RETURN.
      ENDIF.
    ENDLOOP.

  ENDMETHOD.

  METHOD zabaputil_if_bus_mm_po~read.

    CLEAR: es_header, et_item, ev_is_error, et_bapiret.

    DATA(ls_mm_pur) = zabaputil_cl_bus_mock=>mm_pur_get( ).
    DATA(lv_ebeln) = zabaputil_cl_bus_mock=>plain( iv_ebeln ).

    LOOP AT ls_mm_pur-t_ekko INTO DATA(ls_ekko).
      IF zabaputil_cl_bus_mock=>plain( ls_ekko-ebeln ) = lv_ebeln.
        es_header = VALUE #( po_number  = ls_ekko-ebeln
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
                             incoterms1 = ls_ekko-inco1
                             incoterms2 = ls_ekko-inco2
                             our_ref    = ls_ekko-unsez ).
        EXIT.
      ENDIF.
    ENDLOOP.

    IF es_header IS INITIAL.
      zabaputil_cl_util_util_context=>bapi_msg_add_text( EXPORTING iv_text    = |Purchase order { lv_ebeln } does not exist|
                                                         CHANGING  ct_bapiret = et_bapiret ).
    ELSE.
      LOOP AT ls_mm_pur-t_ekpo INTO DATA(ls_ekpo) WHERE ebeln = ls_ekko-ebeln.
        INSERT VALUE #( po_item      = ls_ekpo-ebelp
                        delete_ind   = ls_ekpo-loekz
                        short_text   = ls_ekpo-txz01
                        material     = ls_ekpo-matnr
                        material_long = ls_ekpo-matnr
                        plant        = ls_ekpo-werks
                        stge_loc     = ls_ekpo-lgort
                        matl_group   = ls_ekpo-matkl
                        vend_mat     = ls_ekpo-idnlf
                        quantity     = ls_ekpo-menge
                        po_unit      = ls_ekpo-meins
                        orderpr_un   = ls_ekpo-bprme
                        conv_num1    = ls_ekpo-bpumz
                        conv_den1    = ls_ekpo-bpumn
                        net_price    = ls_ekpo-netpr
                        price_unit   = ls_ekpo-peinh
                        gr_pr_time   = ls_ekpo-webaz
                        tax_code     = ls_ekpo-mwskz
                        no_more_gr   = ls_ekpo-elikz
                        final_inv    = ls_ekpo-erekz
                        item_cat     = ls_ekpo-pstyp
                        acctasscat   = ls_ekpo-knttp
                        gr_ind       = ls_ekpo-wepos
                        gr_non_val   = ls_ekpo-weunb
                        ir_ind       = ls_ekpo-repos
                        gr_basediv   = ls_ekpo-webre
                        plan_del     = ls_ekpo-plifz
                        preq_no      = ls_ekpo-banfn
                        preq_item    = ls_ekpo-bnfpo
                        preq_name    = ls_ekpo-afnam ) INTO TABLE et_item.
      ENDLOOP.
    ENDIF.

    zabaputil_cl_util_util_context=>bapi_finish( CHANGING ct_bapiret  = et_bapiret
                                                          cv_is_error = ev_is_error ).

  ENDMETHOD.

  METHOD zabaputil_if_bus_mm_po~change.

    FIELD-SYMBOLS <ls_row>  TYPE any.
    FIELD-SYMBOLS <ls_x>    TYPE any.
    FIELD-SYMBOLS <ls_ekpo> TYPE zabaputil_if_bus_mm_po=>ty_s_ekpo.
    FIELD-SYMBOLS <ls_eket> TYPE zabaputil_if_bus_mm_po=>ty_s_eket.

    CLEAR: ev_is_error, et_bapiret.

    DATA(ls_mm_pur) = zabaputil_cl_bus_mock=>mm_pur_get( ).
    DATA(lv_ebeln) = zabaputil_cl_bus_mock=>plain( iv_ebeln ).
    DATA(lv_number) = po_number_get( is_mm_pur = ls_mm_pur
                                     iv_ebeln  = iv_ebeln ).
    IF lv_number IS INITIAL.
      zabaputil_cl_util_util_context=>bapi_msg_add_text( EXPORTING iv_text    = |Purchase order { lv_ebeln } does not exist|
                                                         CHANGING  ct_bapiret = et_bapiret ).
      zabaputil_cl_util_util_context=>bapi_finish( CHANGING ct_bapiret  = et_bapiret
                                                            cv_is_error = ev_is_error ).
      RETURN.
    ENDIF.

    " the items: the fields their X row flags
    LOOP AT it_item ASSIGNING <ls_row>.
      DATA(lv_item) = zabaputil_cl_bus_mock=>plain( field_get( is_data = <ls_row>
                                                               iv_name = 'PO_ITEM' ) ).
      UNASSIGN <ls_x>.
      LOOP AT it_itemx ASSIGNING FIELD-SYMBOL(<ls_itemx>).
        IF zabaputil_cl_bus_mock=>plain( field_get( is_data = <ls_itemx>
                                                    iv_name = 'PO_ITEM' ) ) = lv_item.
          ASSIGN <ls_itemx> TO <ls_x>.
          EXIT.
        ENDIF.
      ENDLOOP.
      UNASSIGN <ls_ekpo>.
      LOOP AT ls_mm_pur-t_ekpo ASSIGNING FIELD-SYMBOL(<ls_ekpo_hit>) WHERE ebeln = lv_number.
        IF zabaputil_cl_bus_mock=>plain( <ls_ekpo_hit>-ebelp ) = lv_item.
          ASSIGN <ls_ekpo_hit> TO <ls_ekpo>.
          EXIT.
        ENDIF.
      ENDLOOP.
      IF <ls_ekpo> IS NOT ASSIGNED.
        zabaputil_cl_util_util_context=>bapi_msg_add_text( EXPORTING iv_text    = |Item { lv_item } of purchase order { lv_ebeln } does not exist|
                                                           CHANGING  ct_bapiret = et_bapiret ).
        CONTINUE.
      ENDIF.
      IF <ls_x> IS NOT ASSIGNED.
        CONTINUE.
      ENDIF.
      TRY.
          IF field_get( is_data = <ls_x>
                        iv_name = 'QUANTITY' ) = 'X'.
            <ls_ekpo>-menge = field_get( is_data = <ls_row>
                                         iv_name = 'QUANTITY' ).
            IF <ls_ekpo>-menge <= 0.
              zabaputil_cl_util_util_context=>bapi_msg_add_text( EXPORTING iv_text    = |Item { lv_item }: enter a quantity|
                                                                 CHANGING  ct_bapiret = et_bapiret ).
            ENDIF.
          ENDIF.
          IF field_get( is_data = <ls_x>
                        iv_name = 'NET_PRICE' ) = 'X'.
            <ls_ekpo>-netpr = field_get( is_data = <ls_row>
                                         iv_name = 'NET_PRICE' ).
          ENDIF.
        CATCH cx_root.
          zabaputil_cl_util_util_context=>bapi_msg_add_text( EXPORTING iv_text    = |Item { lv_item }: a number is not valid|
                                                             CHANGING  ct_bapiret = et_bapiret ).
      ENDTRY.
      IF field_get( is_data = <ls_x>
                    iv_name = 'DELETE_IND' ) = 'X'.
        <ls_ekpo>-loekz = to_upper( field_get( is_data = <ls_row>
                                               iv_name = 'DELETE_IND' ) ).
      ENDIF.
      IF field_get( is_data = <ls_x>
                    iv_name = 'ACKNOWL_NO' ) = 'X'.
        <ls_ekpo>-labnr = field_get( is_data = <ls_row>
                                     iv_name = 'ACKNOWL_NO' ).
      ENDIF.
      <ls_ekpo>-peinh = COND #( WHEN <ls_ekpo>-peinh IS INITIAL THEN 1 ELSE <ls_ekpo>-peinh ).
      <ls_ekpo>-netwr = <ls_ekpo>-menge * <ls_ekpo>-netpr / <ls_ekpo>-peinh.
      <ls_ekpo>-brtwr = <ls_ekpo>-netwr.
    ENDLOOP.

    " the schedule lines: delivery date and quantity - the date before is kept as the
    " previous delivery date
    LOOP AT it_schedule ASSIGNING <ls_row>.
      lv_item = zabaputil_cl_bus_mock=>plain( field_get( is_data = <ls_row>
                                                         iv_name = 'PO_ITEM' ) ).
      DATA(lv_line) = zabaputil_cl_bus_mock=>plain( field_get( is_data = <ls_row>
                                                               iv_name = 'SCHED_LINE' ) ).
      lv_line = COND #( WHEN lv_line IS INITIAL THEN `1` ELSE lv_line ).
      UNASSIGN <ls_x>.
      LOOP AT it_schedulex ASSIGNING FIELD-SYMBOL(<ls_schedulex>).
        DATA(lv_line_x) = zabaputil_cl_bus_mock=>plain( field_get( is_data = <ls_schedulex>
                                                                   iv_name = 'SCHED_LINE' ) ).
        IF zabaputil_cl_bus_mock=>plain( field_get( is_data = <ls_schedulex>
                                                    iv_name = 'PO_ITEM' ) ) = lv_item
            AND COND string( WHEN lv_line_x IS INITIAL THEN `1` ELSE lv_line_x ) = lv_line.
          ASSIGN <ls_schedulex> TO <ls_x>.
          EXIT.
        ENDIF.
      ENDLOOP.
      UNASSIGN <ls_eket>.
      LOOP AT ls_mm_pur-t_eket ASSIGNING FIELD-SYMBOL(<ls_eket_hit>) WHERE ebeln = lv_number.
        IF zabaputil_cl_bus_mock=>plain( <ls_eket_hit>-ebelp ) = lv_item AND zabaputil_cl_bus_mock=>plain( <ls_eket_hit>-etenr ) = lv_line.
          ASSIGN <ls_eket_hit> TO <ls_eket>.
          EXIT.
        ENDIF.
      ENDLOOP.
      IF <ls_eket> IS NOT ASSIGNED.
        zabaputil_cl_util_util_context=>bapi_msg_add_text( EXPORTING iv_text    = |Schedule line { lv_line } of item { lv_item } does not exist|
                                                           CHANGING  ct_bapiret = et_bapiret ).
        CONTINUE.
      ENDIF.
      IF <ls_x> IS NOT ASSIGNED.
        CONTINUE.
      ENDIF.
      IF field_get( is_data = <ls_x>
                    iv_name = 'DELIVERY_DATE' ) = 'X'.
        DATA(lv_date) = date_get( field_get( is_data = <ls_row>
                                             iv_name = 'DELIVERY_DATE' ) ).
        IF lv_date IS INITIAL.
          zabaputil_cl_util_util_context=>bapi_msg_add_text( EXPORTING iv_text    = |Item { lv_item }: the delivery date is not valid|
                                                             CHANGING  ct_bapiret = et_bapiret ).
        ELSEIF lv_date <> <ls_eket>-eindt.
          IF <ls_eket>-altdt IS INITIAL.
            <ls_eket>-altdt = <ls_eket>-eindt.
          ENDIF.
          <ls_eket>-eindt = lv_date.
          <ls_eket>-slfdt = lv_date.
        ENDIF.
      ENDIF.
      IF field_get( is_data = <ls_x>
                    iv_name = 'QUANTITY' ) = 'X'.
        TRY.
            <ls_eket>-menge = field_get( is_data = <ls_row>
                                         iv_name = 'QUANTITY' ).
          CATCH cx_root.
            zabaputil_cl_util_util_context=>bapi_msg_add_text( EXPORTING iv_text    = |Item { lv_item }: a number is not valid|
                                                               CHANGING  ct_bapiret = et_bapiret ).
        ENDTRY.
      ENDIF.
    ENDLOOP.

    " all or nothing
    IF zabaputil_cl_util_util_context=>bapi_check_is_error( et_bapiret ) = abap_false.
      zabaputil_cl_bus_mock=>mm_pur_set( is_mm_pur = ls_mm_pur
                                         iv_commit = iv_commit ).
      zabaputil_cl_util_util_context=>bapi_msg_add_text( EXPORTING iv_text    = |Standard PO { lv_ebeln } changed|
                                                                   iv_type    = 'S'
                                                         CHANGING  ct_bapiret = et_bapiret ).
    ENDIF.

    zabaputil_cl_util_util_context=>bapi_finish( CHANGING ct_bapiret  = et_bapiret
                                                          cv_is_error = ev_is_error ).

  ENDMETHOD.

  METHOD zabaputil_if_bus_mm_po~set_deletion_flag.

    CLEAR: ev_is_error, et_bapiret.

    DATA(ls_mm_pur) = zabaputil_cl_bus_mock=>mm_pur_get( ).
    DATA(lv_ebeln) = zabaputil_cl_bus_mock=>plain( iv_ebeln ).
    DATA(lv_ebelp) = zabaputil_cl_bus_mock=>plain( iv_ebelp ).

    FIELD-SYMBOLS <ls_ekpo> LIKE LINE OF ls_mm_pur-t_ekpo.
    LOOP AT ls_mm_pur-t_ekpo ASSIGNING FIELD-SYMBOL(<ls_ekpo_hit>).
      IF zabaputil_cl_bus_mock=>plain( <ls_ekpo_hit>-ebeln ) = lv_ebeln AND zabaputil_cl_bus_mock=>plain( <ls_ekpo_hit>-ebelp ) = lv_ebelp.
        ASSIGN <ls_ekpo_hit> TO <ls_ekpo>.
        EXIT.
      ENDIF.
    ENDLOOP.

    IF <ls_ekpo> IS NOT ASSIGNED.
      zabaputil_cl_util_util_context=>bapi_msg_add_text( EXPORTING iv_text    = |Purchase order item { lv_ebeln } { lv_ebelp } does not exist|
                                                         CHANGING  ct_bapiret = et_bapiret ).
    ELSE.
      <ls_ekpo>-loekz = COND #( WHEN iv_flag = abap_true THEN 'L' ).
      zabaputil_cl_bus_mock=>mm_pur_set( is_mm_pur = ls_mm_pur
                                         iv_commit = iv_commit ).
      zabaputil_cl_util_util_context=>bapi_msg_add_text(
        EXPORTING iv_text    = COND #( WHEN iv_flag = abap_true
                                       THEN |Item { lv_ebelp } of purchase order { lv_ebeln } is flagged for deletion|
                                       ELSE |Deletion flag of item { lv_ebelp } of purchase order { lv_ebeln } removed| )
                  iv_type    = 'S'
        CHANGING  ct_bapiret = et_bapiret ).
    ENDIF.

    zabaputil_cl_util_util_context=>bapi_finish( CHANGING ct_bapiret  = et_bapiret
                                                          cv_is_error = ev_is_error ).

  ENDMETHOD.

  METHOD zabaputil_if_bus_mm_po~read_list.

    CLEAR: et_ekko, ev_is_error, et_bapiret.

    LOOP AT zabaputil_cl_bus_mock=>mm_pur_get( )-t_ekko INTO DATA(ls_ekko).
      IF iv_max_rows > 0 AND lines( et_ekko ) >= iv_max_rows.
        EXIT.
      ENDIF.
      IF zabaputil_cl_bus_mock=>range_match( iv_value = ls_ekko-ebeln
                                             it_range = it_ebeln ) = abap_false
          OR zabaputil_cl_bus_mock=>range_match( iv_value = ls_ekko-bsart
                                                 it_range = it_bsart ) = abap_false
          OR zabaputil_cl_bus_mock=>range_match( iv_value = ls_ekko-lifnr
                                                 it_range = it_lifnr ) = abap_false
          OR zabaputil_cl_bus_mock=>range_match( iv_value = ls_ekko-ekorg
                                                 it_range = it_ekorg ) = abap_false
          OR zabaputil_cl_bus_mock=>range_match( iv_value = ls_ekko-bedat
                                                 it_range = it_bedat ) = abap_false
          OR zabaputil_cl_bus_mock=>selopt_match( is_row    = ls_ekko
                                                  it_selopt = it_selopt ) = abap_false.
        CONTINUE.
      ENDIF.
      INSERT ls_ekko INTO TABLE et_ekko.
    ENDLOOP.

    zabaputil_cl_util_util_context=>bapi_finish( CHANGING ct_bapiret  = et_bapiret
                                                          cv_is_error = ev_is_error ).

  ENDMETHOD.

  METHOD zabaputil_if_bus_mm_po~read_items_list.

    CLEAR: et_ekpo, ev_is_error, et_bapiret.

    LOOP AT zabaputil_cl_bus_mock=>mm_pur_get( )-t_ekpo INTO DATA(ls_ekpo).
      IF iv_max_rows > 0 AND lines( et_ekpo ) >= iv_max_rows.
        EXIT.
      ENDIF.
      IF zabaputil_cl_bus_mock=>range_match( iv_value = ls_ekpo-ebeln
                                             it_range = it_ebeln ) = abap_false
          OR zabaputil_cl_bus_mock=>range_match( iv_value = ls_ekpo-ebelp
                                                 it_range = it_ebelp ) = abap_false
          OR zabaputil_cl_bus_mock=>range_match( iv_value = ls_ekpo-matnr
                                                 it_range = it_matnr ) = abap_false
          OR zabaputil_cl_bus_mock=>range_match( iv_value = ls_ekpo-werks
                                                 it_range = it_werks ) = abap_false
          OR zabaputil_cl_bus_mock=>range_match( iv_value = ls_ekpo-lgort
                                                 it_range = it_lgort ) = abap_false
          OR zabaputil_cl_bus_mock=>selopt_match( is_row    = ls_ekpo
                                                  it_selopt = it_selopt ) = abap_false.
        CONTINUE.
      ENDIF.
      INSERT ls_ekpo INTO TABLE et_ekpo.
    ENDLOOP.

    zabaputil_cl_util_util_context=>bapi_finish( CHANGING ct_bapiret  = et_bapiret
                                                          cv_is_error = ev_is_error ).

  ENDMETHOD.

  METHOD zabaputil_if_bus_mm_po~read_schedule_list.

    CLEAR: et_eket, ev_is_error, et_bapiret.

    LOOP AT zabaputil_cl_bus_mock=>mm_pur_get( )-t_eket INTO DATA(ls_eket).
      IF iv_max_rows > 0 AND lines( et_eket ) >= iv_max_rows.
        EXIT.
      ENDIF.
      IF zabaputil_cl_bus_mock=>range_match( iv_value = ls_eket-ebeln
                                             it_range = it_ebeln ) = abap_false
          OR zabaputil_cl_bus_mock=>range_match( iv_value = ls_eket-ebelp
                                                 it_range = it_ebelp ) = abap_false
          OR zabaputil_cl_bus_mock=>selopt_match( is_row    = ls_eket
                                                  it_selopt = it_selopt ) = abap_false.
        CONTINUE.
      ENDIF.
      INSERT ls_eket INTO TABLE et_eket.
    ENDLOOP.

    zabaputil_cl_util_util_context=>bapi_finish( CHANGING ct_bapiret  = et_bapiret
                                                          cv_is_error = ev_is_error ).

  ENDMETHOD.

  METHOD zabaputil_if_bus_mm_po~read_texts.

    CLEAR: et_header_text, et_item_text, ev_is_error, et_bapiret.

    DATA(ls_mm_pur) = zabaputil_cl_bus_mock=>mm_pur_get( ).
    DATA(lv_ebeln) = zabaputil_cl_bus_mock=>plain( iv_ebeln ).

    IF po_number_get( is_mm_pur = ls_mm_pur
                      iv_ebeln  = iv_ebeln ) IS INITIAL.
      zabaputil_cl_util_util_context=>bapi_msg_add_text( EXPORTING iv_text    = |Purchase order { lv_ebeln } does not exist|
                                                         CHANGING  ct_bapiret = et_bapiret ).
    ELSE.
      LOOP AT ls_mm_pur-t_text_header INTO DATA(ls_header).
        IF zabaputil_cl_bus_mock=>plain( ls_header-po_number ) = lv_ebeln.
          INSERT ls_header INTO TABLE et_header_text.
        ENDIF.
      ENDLOOP.
      LOOP AT ls_mm_pur-t_text_item INTO DATA(ls_item).
        IF zabaputil_cl_bus_mock=>plain( ls_item-po_number ) = lv_ebeln.
          INSERT ls_item INTO TABLE et_item_text.
        ENDIF.
      ENDLOOP.
    ENDIF.

    zabaputil_cl_util_util_context=>bapi_finish( CHANGING ct_bapiret  = et_bapiret
                                                          cv_is_error = ev_is_error ).

  ENDMETHOD.

  METHOD zabaputil_if_bus_mm_po~change_texts.

    DATA lt_header TYPE zabaputil_if_bus_mm_po=>ty_t_text_header.
    DATA lt_item   TYPE zabaputil_if_bus_mm_po=>ty_t_text_item.
    FIELD-SYMBOLS <ls_line> TYPE any.

    CLEAR: ev_is_error, et_bapiret.

    DATA(ls_mm_pur) = zabaputil_cl_bus_mock=>mm_pur_get( ).
    DATA(lv_ebeln) = zabaputil_cl_bus_mock=>plain( iv_ebeln ).

    DATA(lv_number) = po_number_get( is_mm_pur = ls_mm_pur
                                     iv_ebeln  = iv_ebeln ).
    IF lv_number IS INITIAL.
      zabaputil_cl_util_util_context=>bapi_msg_add_text( EXPORTING iv_text    = |Purchase order { lv_ebeln } does not exist|
                                                         CHANGING  ct_bapiret = et_bapiret ).
    ELSE.
      LOOP AT it_header_text ASSIGNING <ls_line>.
        INSERT VALUE #( po_number = lv_number
                        text_id   = field_get( is_data = <ls_line>
                                               iv_name = 'TEXT_ID' )
                        text_form = field_get( is_data = <ls_line>
                                               iv_name = 'TEXT_FORM' )
                        text_line = field_get( is_data = <ls_line>
                                               iv_name = 'TEXT_LINE' ) ) INTO TABLE lt_header.
      ENDLOOP.
      LOOP AT it_item_text ASSIGNING <ls_line>.
        INSERT VALUE #( po_number = lv_number
                        po_item   = field_get( is_data = <ls_line>
                                               iv_name = 'PO_ITEM' )
                        text_id   = field_get( is_data = <ls_line>
                                               iv_name = 'TEXT_ID' )
                        text_form = field_get( is_data = <ls_line>
                                               iv_name = 'TEXT_FORM' )
                        text_line = field_get( is_data = <ls_line>
                                               iv_name = 'TEXT_LINE' ) ) INTO TABLE lt_item.
      ENDLOOP.
      " the lines of a text id replace that text, the other ids stay
      LOOP AT lt_header INTO DATA(ls_header).
        DELETE ls_mm_pur-t_text_header WHERE po_number = lv_number AND text_id = ls_header-text_id.
      ENDLOOP.
      LOOP AT lt_item INTO DATA(ls_item).
        DELETE ls_mm_pur-t_text_item WHERE po_number = lv_number AND po_item = ls_item-po_item AND text_id = ls_item-text_id.
      ENDLOOP.
      " a single empty line deletes the text
      DELETE lt_header WHERE text_line IS INITIAL.
      DELETE lt_item WHERE text_line IS INITIAL.
      INSERT LINES OF lt_header INTO TABLE ls_mm_pur-t_text_header.
      INSERT LINES OF lt_item INTO TABLE ls_mm_pur-t_text_item.
      zabaputil_cl_bus_mock=>mm_pur_set( is_mm_pur = ls_mm_pur
                                         iv_commit = iv_commit ).
      zabaputil_cl_util_util_context=>bapi_msg_add_text( EXPORTING iv_text    = |Texts of purchase order { lv_ebeln } changed|
                                                                   iv_type    = 'S'
                                                         CHANGING  ct_bapiret = et_bapiret ).
    ENDIF.

    zabaputil_cl_util_util_context=>bapi_finish( CHANGING ct_bapiret  = et_bapiret
                                                          cv_is_error = ev_is_error ).

  ENDMETHOD.

  METHOD zabaputil_if_bus_mm_po~read_history_list.

    CLEAR: et_ekbe, ev_is_error, et_bapiret.

    LOOP AT zabaputil_cl_bus_mock=>mm_pur_get( )-t_ekbe INTO DATA(ls_ekbe).
      IF iv_max_rows > 0 AND lines( et_ekbe ) >= iv_max_rows.
        EXIT.
      ENDIF.
      IF zabaputil_cl_bus_mock=>range_match( iv_value = ls_ekbe-ebeln
                                             it_range = it_ebeln ) = abap_false
          OR zabaputil_cl_bus_mock=>range_match( iv_value = ls_ekbe-ebelp
                                                 it_range = it_ebelp ) = abap_false
          OR zabaputil_cl_bus_mock=>range_match( iv_value = ls_ekbe-vgabe
                                                 it_range = it_vgabe ) = abap_false
          OR zabaputil_cl_bus_mock=>range_match( iv_value = ls_ekbe-bwart
                                                 it_range = it_bwart ) = abap_false
          OR zabaputil_cl_bus_mock=>range_match( iv_value = ls_ekbe-budat
                                                 it_range = it_budat ) = abap_false
          OR zabaputil_cl_bus_mock=>selopt_match( is_row    = ls_ekbe
                                                  it_selopt = it_selopt ) = abap_false.
        CONTINUE.
      ENDIF.
      INSERT ls_ekbe INTO TABLE et_ekbe.
    ENDLOOP.

    zabaputil_cl_util_util_context=>bapi_finish( CHANGING ct_bapiret  = et_bapiret
                                                          cv_is_error = ev_is_error ).

  ENDMETHOD.

  METHOD zabaputil_if_bus_mm_po~create.

    DATA ls_ekko  TYPE zabaputil_if_bus_mm_po=>ty_s_ekko.
    DATA ls_ekpo  TYPE zabaputil_if_bus_mm_po=>ty_s_ekpo.
    DATA lt_ekpo  TYPE zabaputil_if_bus_mm_po=>ty_t_ekpo.
    DATA lt_eket  TYPE zabaputil_if_bus_mm_po=>ty_t_eket.
    DATA lv_eindt TYPE d.
    FIELD-SYMBOLS <ls_item>     TYPE any.
    FIELD-SYMBOLS <ls_schedule> TYPE any.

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
    ls_ekko-bsart = COND #( WHEN ls_ekko-bsart IS INITIAL THEN 'NB' ELSE ls_ekko-bsart ).
    ls_ekko-bukrs = COND #( WHEN ls_ekko-bukrs IS INITIAL THEN '1000' ELSE ls_ekko-bukrs ).
    ls_ekko-ekorg = COND #( WHEN ls_ekko-ekorg IS INITIAL THEN '1000' ELSE ls_ekko-ekorg ).
    ls_ekko-waers = COND #( WHEN ls_ekko-waers IS INITIAL THEN 'EUR' ELSE ls_ekko-waers ).
    ls_ekko-bstyp = 'F'.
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
    IF it_item IS INITIAL.
      zabaputil_cl_util_util_context=>bapi_msg_add_text( EXPORTING iv_text    = `No item given`
                                                         CHANGING  ct_bapiret = et_bapiret ).
    ENDIF.

    LOOP AT it_item ASSIGNING <ls_item>.
      DATA(lv_tabix) = sy-tabix.
      CLEAR ls_ekpo.
      ls_ekpo-ebelp = field_get( is_data = <ls_item>
                                 iv_name = 'PO_ITEM' ).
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
      ls_ekpo-banfn = zabaputil_cl_util_util_context=>conv_alpha_in( field_get( is_data = <ls_item>
                                                                                iv_name = 'PREQ_NO' ) ).
      ls_ekpo-bnfpo = field_get( is_data = <ls_item>
                                 iv_name = 'PREQ_ITEM' ).
      TRY.
          ls_ekpo-menge = field_get( is_data = <ls_item>
                                     iv_name = 'QUANTITY' ).
          ls_ekpo-netpr = field_get( is_data = <ls_item>
                                     iv_name = 'NET_PRICE' ).
          ls_ekpo-peinh = field_get( is_data = <ls_item>
                                     iv_name = 'PRICE_UNIT' ).
        CATCH cx_root.
          zabaputil_cl_util_util_context=>bapi_msg_add_text( EXPORTING iv_text    = |Item { lv_tabix }: a number is not valid|
                                                             CHANGING  ct_bapiret = et_bapiret ).
      ENDTRY.
      ls_ekpo-peinh = COND #( WHEN ls_ekpo-peinh IS INITIAL THEN 1 ELSE ls_ekpo-peinh ).

      " a material of the test data brings its text and its unit
      DATA(lt_mara) = zabaputil_cl_bus_mock=>mm_get( )-t_mara.
      DATA(ls_mara) = VALUE #( lt_mara[ matnr = ls_ekpo-matnr ] OPTIONAL ).
      IF ls_ekpo-matnr IS NOT INITIAL AND ls_mara IS INITIAL.
        zabaputil_cl_util_util_context=>bapi_msg_add_text( EXPORTING iv_text    = |Material { ls_ekpo-matnr } does not exist|
                                                           CHANGING  ct_bapiret = et_bapiret ).
      ENDIF.
      IF ls_ekpo-meins IS INITIAL.
        ls_ekpo-meins = ls_mara-meins.
      ENDIF.
      IF ls_ekpo-matnr IS INITIAL AND ls_ekpo-txz01 IS INITIAL.
        zabaputil_cl_util_util_context=>bapi_msg_add_text( EXPORTING iv_text    = |Item { ls_ekpo-ebelp }: enter a material or a short text|
                                                           CHANGING  ct_bapiret = et_bapiret ).
      ENDIF.
      IF ls_ekpo-menge <= 0.
        zabaputil_cl_util_util_context=>bapi_msg_add_text( EXPORTING iv_text    = |Item { ls_ekpo-ebelp }: enter a quantity|
                                                           CHANGING  ct_bapiret = et_bapiret ).
      ENDIF.
      IF ls_ekpo-werks IS INITIAL.
        zabaputil_cl_util_util_context=>bapi_msg_add_text( EXPORTING iv_text    = |Item { ls_ekpo-ebelp }: enter a plant|
                                                           CHANGING  ct_bapiret = et_bapiret ).
      ENDIF.

      " the requisition: released, not ordered, not deleted
      IF zabaputil_cl_bus_mock=>plain( ls_ekpo-banfn ) IS NOT INITIAL.
        DATA(lv_preq) = |{ zabaputil_cl_bus_mock=>plain( ls_ekpo-banfn ) } { zabaputil_cl_bus_mock=>plain( ls_ekpo-bnfpo ) }|.
        DATA(ls_eban) = VALUE #( ls_mm_pur-t_eban[ banfn = ls_ekpo-banfn bnfpo = ls_ekpo-bnfpo ] OPTIONAL ).
        IF ls_eban IS INITIAL.
          zabaputil_cl_util_util_context=>bapi_msg_add_text( EXPORTING iv_text    = |Purchase requisition item { lv_preq } does not exist|
                                                             CHANGING  ct_bapiret = et_bapiret ).
        ELSEIF ls_eban-ebeln IS NOT INITIAL.
          zabaputil_cl_util_util_context=>bapi_msg_add_text(
            EXPORTING iv_text    = |Purchase requisition item { lv_preq } is ordered already ({ zabaputil_cl_bus_mock=>plain( ls_eban-ebeln ) })|
            CHANGING  ct_bapiret = et_bapiret ).
        ELSEIF ls_eban-frgkz = 'X'.
          zabaputil_cl_util_util_context=>bapi_msg_add_text( EXPORTING iv_text    = |Purchase requisition item { lv_preq } is not released|
                                                             CHANGING  ct_bapiret = et_bapiret ).
        ELSEIF ls_eban-loekz IS NOT INITIAL.
          zabaputil_cl_util_util_context=>bapi_msg_add_text( EXPORTING iv_text    = |Purchase requisition item { lv_preq } is deleted|
                                                             CHANGING  ct_bapiret = et_bapiret ).
        ENDIF.
        ls_ekpo-afnam = ls_eban-afnam.
        IF ls_ekpo-txz01 IS INITIAL.
          ls_ekpo-txz01 = ls_eban-txz01.
        ENDIF.
      ELSE.
        CLEAR: ls_ekpo-banfn, ls_ekpo-bnfpo.
      ENDIF.

      ls_ekpo-bukrs = ls_ekko-bukrs.
      ls_ekpo-aedat = lv_today.
      ls_ekpo-matkl = ls_mara-matkl.
      ls_ekpo-mtart = ls_mara-mtart.
      ls_ekpo-bprme = ls_ekpo-meins.
      ls_ekpo-bpumz = 1.
      ls_ekpo-bpumn = 1.
      ls_ekpo-umrez = 1.
      ls_ekpo-umren = 1.
      ls_ekpo-netwr = ls_ekpo-menge * ls_ekpo-netpr / ls_ekpo-peinh.
      ls_ekpo-brtwr = ls_ekpo-netwr.
      ls_ekpo-pstyp = '0'.
      ls_ekpo-bstyp = 'F'.
      ls_ekpo-wepos = abap_true.
      ls_ekpo-repos = abap_true.
      ls_ekpo-webre = abap_true.
      INSERT ls_ekpo INTO TABLE lt_ekpo.

      " the schedule line given for the item, else one in two weeks
      lv_eindt = lv_today + 14.
      LOOP AT it_schedule ASSIGNING <ls_schedule>.
        IF zabaputil_cl_bus_mock=>plain( field_get( is_data = <ls_schedule>
                                                    iv_name = 'PO_ITEM' ) ) = zabaputil_cl_bus_mock=>plain( ls_ekpo-ebelp ).
          DATA(lv_given) = date_get( field_get( is_data = <ls_schedule>
                                                iv_name = 'DELIVERY_DATE' ) ).
          IF lv_given IS NOT INITIAL.
            lv_eindt = lv_given.
          ENDIF.
        ENDIF.
      ENDLOOP.
      INSERT VALUE #( ebelp = ls_ekpo-ebelp
                      etenr = '0001'
                      eindt = lv_eindt
                      slfdt = lv_eindt
                      menge = ls_ekpo-menge
                      banfn = ls_ekpo-banfn
                      bnfpo = ls_ekpo-bnfpo
                      bedat = lv_today ) INTO TABLE lt_eket.
    ENDLOOP.

    " all items or no order - a test run only checks
    IF zabaputil_cl_util_util_context=>bapi_check_is_error( et_bapiret ) = abap_false AND iv_testrun = abap_false.
      ls_mm_pur-last_ebeln = ls_mm_pur-last_ebeln + 1.
      ls_ekko-ebeln = ls_mm_pur-last_ebeln.
      INSERT ls_ekko INTO TABLE ls_mm_pur-t_ekko.
      LOOP AT lt_ekpo INTO ls_ekpo.
        ls_ekpo-ebeln = ls_ekko-ebeln.
        INSERT ls_ekpo INTO TABLE ls_mm_pur-t_ekpo.
        LOOP AT ls_mm_pur-t_eban ASSIGNING FIELD-SYMBOL(<ls_eban>)
             WHERE banfn = ls_ekpo-banfn AND bnfpo = ls_ekpo-bnfpo AND banfn IS NOT INITIAL.
          <ls_eban>-ebeln = ls_ekko-ebeln.
          <ls_eban>-ebelp = ls_ekpo-ebelp.
          <ls_eban>-bedat = lv_today.
          <ls_eban>-bsmng = ls_ekpo-menge.
          <ls_eban>-statu = 'B'.
          <ls_eban>-lifnr = ls_ekko-lifnr.
        ENDLOOP.
      ENDLOOP.
      LOOP AT lt_eket INTO DATA(ls_eket).
        ls_eket-ebeln = ls_ekko-ebeln.
        INSERT ls_eket INTO TABLE ls_mm_pur-t_eket.
      ENDLOOP.
      zabaputil_cl_bus_mock=>mm_pur_set( is_mm_pur = ls_mm_pur
                                         iv_commit = iv_commit ).
      ev_ebeln = ls_ekko-ebeln.
      zabaputil_cl_util_util_context=>bapi_msg_add_text( EXPORTING iv_text    = |Standard PO created under the number { ev_ebeln }|
                                                                   iv_type    = 'S'
                                                         CHANGING  ct_bapiret = et_bapiret ).
    ENDIF.

    zabaputil_cl_util_util_context=>bapi_finish( CHANGING ct_bapiret  = et_bapiret
                                                          cv_is_error = ev_is_error ).

  ENDMETHOD.

ENDCLASS.
