"! Mock of zabaputil_if_bus_sd_bill: the invoices of the deliveries of the sample data
"! (zabaputil_cl_bus_mock, area SD). An invoice is priced like the sample invoice -
"! the net price of the order item, 19 % VAT - and leaves the flow M from its delivery;
"! a cancellation is a billing document S1 that leaves the flow N from the invoice.
CLASS zabaputil_cl_bus_sd_bill_m DEFINITION
  PUBLIC
  FINAL
  CREATE PUBLIC.

  PUBLIC SECTION.

    INTERFACES zabaputil_if_bus_sd_bill.

  PROTECTED SECTION.
  PRIVATE SECTION.

    "! The header of a billing document, found with or without its leading zeros - adds
    "! a message when there is none
    METHODS bill_find
      IMPORTING
        is_sd         TYPE zabaputil_cl_bus_mock=>ty_s_sd
        iv_vbeln      TYPE clike
      CHANGING
        ct_bapiret    TYPE bapirettab
      RETURNING
        VALUE(result) TYPE zabaputil_if_bus_sd_bill=>ty_s_vbrk.

    "! One row of the document flow per item of a billing document
    METHODS flow_add
      IMPORTING
        iv_vbelv   TYPE clike
        iv_vbtyp_v TYPE clike
        iv_vbeln   TYPE clike
        iv_vbtyp_n TYPE clike
        it_vbrp    TYPE zabaputil_if_bus_sd_bill=>ty_t_vbrp
        iv_date    TYPE d
      CHANGING
        cs_sd      TYPE zabaputil_cl_bus_mock=>ty_s_sd.

ENDCLASS.


CLASS zabaputil_cl_bus_sd_bill_m IMPLEMENTATION.

  METHOD bill_find.

    DATA(lv_vbeln) = zabaputil_cl_bus_mock=>plain( iv_vbeln ).
    LOOP AT is_sd-t_vbrk INTO DATA(ls_vbrk).
      IF zabaputil_cl_bus_mock=>plain( ls_vbrk-vbeln ) = lv_vbeln.
        result = ls_vbrk.
        RETURN.
      ENDIF.
    ENDLOOP.
    zabaputil_cl_util_util_context=>bapi_msg_add_text( EXPORTING iv_text    = |Billing document { lv_vbeln } does not exist|
                                                       CHANGING  ct_bapiret = ct_bapiret ).

  ENDMETHOD.

  METHOD flow_add.

    LOOP AT it_vbrp INTO DATA(ls_vbrp).
      INSERT VALUE #( vbelv   = iv_vbelv
                      posnv   = COND #( WHEN iv_vbtyp_v = 'J' THEN ls_vbrp-vgpos ELSE ls_vbrp-posnr )
                      vbeln   = iv_vbeln
                      posnn   = ls_vbrp-posnr
                      vbtyp_n = iv_vbtyp_n
                      vbtyp_v = iv_vbtyp_v
                      rfmng   = ls_vbrp-fklmg
                      meins   = ls_vbrp-meins
                      rfwrt   = ls_vbrp-netwr
                      waers   = 'EUR'
                      plmin   = COND #( WHEN iv_vbtyp_n = 'N' THEN '-' ELSE '+' )
                      matnr   = ls_vbrp-matnr
                      erdat   = iv_date ) INTO TABLE cs_sd-t_vbfa.
    ENDLOOP.

  ENDMETHOD.

  METHOD zabaputil_if_bus_sd_bill~create_from_delivery.

    CLEAR: ev_vbeln, ev_is_error, et_bapiret.

    DATA(ls_sd) = zabaputil_cl_bus_mock=>sd_get( ).
    DATA(ls_likp) = zabaputil_cl_bus_mock=>sd_dlv_get( is_sd    = ls_sd
                                                       iv_vbeln = iv_vbeln_vl ).
    DATA(lv_fkdat) = iv_fkdat.
    IF lv_fkdat IS INITIAL.
      lv_fkdat = zabaputil_cl_util_util_context=>time_get_utc_now( )-date.
    ENDIF.
    DATA(lv_fkart) = COND string( WHEN iv_fkart IS INITIAL THEN `F2` ELSE to_upper( condense( iv_fkart ) ) ).

    IF ls_likp IS INITIAL.
      zabaputil_cl_util_util_context=>bapi_msg_add_text(
        EXPORTING iv_text    = |Delivery { zabaputil_cl_bus_mock=>plain( iv_vbeln_vl ) } does not exist|
        CHANGING  ct_bapiret = et_bapiret ).
    ELSEIF ls_likp-wbstk <> 'C'.
      zabaputil_cl_util_util_context=>bapi_msg_add_text(
        EXPORTING iv_text    = |Delivery { zabaputil_cl_bus_mock=>plain( iv_vbeln_vl ) }: post the goods issue first|
        CHANGING  ct_bapiret = et_bapiret ).
    ELSEIF lv_fkart <> `F2`.
      zabaputil_cl_util_util_context=>bapi_msg_add_text( EXPORTING iv_text    = |Billing type { lv_fkart } is not mocked|
                                                         CHANGING  ct_bapiret = et_bapiret ).
    ELSE.
      " billed once: an invoice of the delivery that is not cancelled
      LOOP AT ls_sd-t_vbrp INTO DATA(ls_billed) WHERE vgbel = ls_likp-vbeln.
        READ TABLE ls_sd-t_vbrk INTO DATA(ls_head) WITH KEY vbeln = ls_billed-vbeln.
        IF sy-subrc = 0 AND ls_head-vbtyp = 'M' AND ls_head-fksto IS INITIAL.
          zabaputil_cl_util_util_context=>bapi_msg_add_text(
            EXPORTING iv_text    = |Delivery { zabaputil_cl_bus_mock=>plain( iv_vbeln_vl ) } is billed already | &&
                                   |(billing document { zabaputil_cl_bus_mock=>plain( ls_head-vbeln ) })|
            CHANGING  ct_bapiret = et_bapiret ).
          EXIT.
        ENDIF.
      ENDLOOP.
    ENDIF.

    IF zabaputil_cl_util_util_context=>bapi_check_is_error( et_bapiret ) = abap_false.
      ls_sd-last_fkbeln = ls_sd-last_fkbeln + 1.
      DATA(ls_vbrk) = zabaputil_cl_bus_mock=>sd_bill_add( EXPORTING iv_vbeln_vl = ls_likp-vbeln
                                                                    iv_vbeln    = ls_sd-last_fkbeln
                                                                    iv_fkdat    = lv_fkdat
                                                          CHANGING  cs_sd       = ls_sd ).
      DATA(lt_vbrp) = VALUE zabaputil_if_bus_sd_bill=>ty_t_vbrp( ).
      LOOP AT ls_sd-t_vbrp INTO DATA(ls_vbrp) WHERE vbeln = ls_vbrk-vbeln.
        INSERT ls_vbrp INTO TABLE lt_vbrp.
      ENDLOOP.
      IF lt_vbrp IS INITIAL.
        zabaputil_cl_util_util_context=>bapi_msg_add_text(
          EXPORTING iv_text    = |Delivery { zabaputil_cl_bus_mock=>plain( iv_vbeln_vl ) } has no item to bill|
          CHANGING  ct_bapiret = et_bapiret ).
      ELSE.
        flow_add( EXPORTING iv_vbelv   = ls_likp-vbeln
                            iv_vbtyp_v = 'J'
                            iv_vbeln   = ls_vbrk-vbeln
                            iv_vbtyp_n = 'M'
                            it_vbrp    = lt_vbrp
                            iv_date    = lv_fkdat
                  CHANGING  cs_sd      = ls_sd ).
        zabaputil_cl_bus_mock=>sd_set( is_sd     = ls_sd
                                       iv_commit = iv_commit ).
        ev_vbeln = ls_vbrk-vbeln.
        zabaputil_cl_util_util_context=>bapi_msg_add_text(
          EXPORTING iv_text    = |Billing document { zabaputil_cl_bus_mock=>plain( ls_vbrk-vbeln ) } created|
                    iv_type    = 'S'
          CHANGING  ct_bapiret = et_bapiret ).
      ENDIF.
    ENDIF.

    zabaputil_cl_util_util_context=>bapi_finish( CHANGING ct_bapiret  = et_bapiret
                                                          cv_is_error = ev_is_error ).

  ENDMETHOD.

  METHOD zabaputil_if_bus_sd_bill~read.

    CLEAR: es_vbrk, et_vbrp, ev_is_error, et_bapiret.

    DATA(ls_sd) = zabaputil_cl_bus_mock=>sd_get( ).
    es_vbrk = bill_find( EXPORTING is_sd      = ls_sd
                                   iv_vbeln   = iv_vbeln
                         CHANGING  ct_bapiret = et_bapiret ).
    IF es_vbrk IS NOT INITIAL.
      LOOP AT ls_sd-t_vbrp INTO DATA(ls_vbrp) WHERE vbeln = es_vbrk-vbeln.
        INSERT ls_vbrp INTO TABLE et_vbrp.
      ENDLOOP.
      SORT et_vbrp BY posnr.
    ENDIF.

    zabaputil_cl_util_util_context=>bapi_finish( CHANGING ct_bapiret  = et_bapiret
                                                          cv_is_error = ev_is_error ).

  ENDMETHOD.

  METHOD zabaputil_if_bus_sd_bill~read_list.

    CLEAR: et_vbrk, ev_is_error, et_bapiret.

    LOOP AT zabaputil_cl_bus_mock=>sd_get( )-t_vbrk INTO DATA(ls_vbrk).
      IF iv_max_rows > 0 AND lines( et_vbrk ) >= iv_max_rows.
        EXIT.
      ENDIF.
      IF zabaputil_cl_bus_mock=>range_match( iv_value = ls_vbrk-vbeln
                                             it_range = it_vbeln ) = abap_false
          OR zabaputil_cl_bus_mock=>range_match( iv_value = ls_vbrk-fkart
                                                 it_range = it_fkart ) = abap_false
          OR zabaputil_cl_bus_mock=>range_match( iv_value = ls_vbrk-vkorg
                                                 it_range = it_vkorg ) = abap_false
          OR zabaputil_cl_bus_mock=>range_match( iv_value = ls_vbrk-kunag
                                                 it_range = it_kunag ) = abap_false
          OR zabaputil_cl_bus_mock=>range_match( iv_value = ls_vbrk-fkdat
                                                 it_range = it_fkdat ) = abap_false
          OR zabaputil_cl_bus_mock=>range_match( iv_value = ls_vbrk-fksto
                                                 it_range = it_fksto ) = abap_false
          OR zabaputil_cl_bus_mock=>selopt_match( is_row    = ls_vbrk
                                                  it_selopt = it_selopt ) = abap_false.
        CONTINUE.
      ENDIF.
      INSERT ls_vbrk INTO TABLE et_vbrk.
    ENDLOOP.

    zabaputil_cl_util_util_context=>bapi_finish( CHANGING ct_bapiret  = et_bapiret
                                                          cv_is_error = ev_is_error ).

  ENDMETHOD.

  METHOD zabaputil_if_bus_sd_bill~read_items_list.

    CLEAR: et_vbrp, ev_is_error, et_bapiret.

    LOOP AT zabaputil_cl_bus_mock=>sd_get( )-t_vbrp INTO DATA(ls_vbrp).
      IF iv_max_rows > 0 AND lines( et_vbrp ) >= iv_max_rows.
        EXIT.
      ENDIF.
      IF zabaputil_cl_bus_mock=>range_match( iv_value = ls_vbrp-vbeln
                                             it_range = it_vbeln ) = abap_false
          OR zabaputil_cl_bus_mock=>range_match( iv_value = ls_vbrp-vgbel
                                                 it_range = it_vgbel ) = abap_false
          OR zabaputil_cl_bus_mock=>range_match( iv_value = ls_vbrp-aubel
                                                 it_range = it_aubel ) = abap_false
          OR zabaputil_cl_bus_mock=>range_match( iv_value = ls_vbrp-matnr
                                                 it_range = it_matnr ) = abap_false
          OR zabaputil_cl_bus_mock=>selopt_match( is_row    = ls_vbrp
                                                  it_selopt = it_selopt ) = abap_false.
        CONTINUE.
      ENDIF.
      INSERT ls_vbrp INTO TABLE et_vbrp.
    ENDLOOP.

    zabaputil_cl_util_util_context=>bapi_finish( CHANGING ct_bapiret  = et_bapiret
                                                          cv_is_error = ev_is_error ).

  ENDMETHOD.

  METHOD zabaputil_if_bus_sd_bill~cancel.

    DATA ls_cancel TYPE zabaputil_if_bus_sd_bill=>ty_s_vbrk.
    DATA lt_vbrp   TYPE zabaputil_if_bus_sd_bill=>ty_t_vbrp.

    CLEAR: ev_vbeln, ev_is_error, et_bapiret.

    DATA(ls_sd) = zabaputil_cl_bus_mock=>sd_get( ).
    DATA(ls_vbrk) = bill_find( EXPORTING is_sd      = ls_sd
                                         iv_vbeln   = iv_vbeln
                               CHANGING  ct_bapiret = et_bapiret ).
    IF ls_vbrk IS NOT INITIAL AND ls_vbrk-vbtyp <> 'M'.
      zabaputil_cl_util_util_context=>bapi_msg_add_text(
        EXPORTING iv_text    = |Billing document { zabaputil_cl_bus_mock=>plain( iv_vbeln ) } is no invoice|
        CHANGING  ct_bapiret = et_bapiret ).
    ELSEIF ls_vbrk-fksto IS NOT INITIAL.
      zabaputil_cl_util_util_context=>bapi_msg_add_text(
        EXPORTING iv_text    = |Billing document { zabaputil_cl_bus_mock=>plain( iv_vbeln ) } is cancelled already|
        CHANGING  ct_bapiret = et_bapiret ).
    ENDIF.

    IF zabaputil_cl_util_util_context=>bapi_check_is_error( et_bapiret ) = abap_false.
      DATA(ls_now) = zabaputil_cl_util_util_context=>time_get_utc_now( ).
      DATA(lv_fkdat) = COND d( WHEN iv_fkdat IS INITIAL THEN ls_now-date ELSE iv_fkdat ).
      ls_sd-last_fkbeln = ls_sd-last_fkbeln + 1.
      ls_cancel = ls_vbrk.
      ls_cancel-vbeln = ls_sd-last_fkbeln.
      ls_cancel-fkart = 'S1'.
      ls_cancel-vbtyp = 'N'.
      ls_cancel-fkdat = lv_fkdat.
      ls_cancel-sfakn = ls_vbrk-vbeln.
      ls_cancel-xblnr = ls_cancel-vbeln.
      ls_cancel-ernam = zabaputil_cl_util_util_context=>context_get_user_tech( ).
      ls_cancel-erdat = ls_now-date.
      ls_cancel-erzet = ls_now-time.
      CLEAR ls_cancel-aedat.
      INSERT ls_cancel INTO TABLE ls_sd-t_vbrk.
      LOOP AT ls_sd-t_vbrp INTO DATA(ls_vbrp) WHERE vbeln = ls_vbrk-vbeln.
        ls_vbrp-vbeln = ls_cancel-vbeln.
        ls_vbrp-erdat = ls_now-date.
        ls_vbrp-ernam = ls_cancel-ernam.
        INSERT ls_vbrp INTO TABLE lt_vbrp.
      ENDLOOP.
      INSERT LINES OF lt_vbrp INTO TABLE ls_sd-t_vbrp.
      LOOP AT ls_sd-t_vbrk ASSIGNING FIELD-SYMBOL(<ls_vbrk>) WHERE vbeln = ls_vbrk-vbeln.
        <ls_vbrk>-fksto = abap_true.
        <ls_vbrk>-aedat = ls_now-date.
      ENDLOOP.
      flow_add( EXPORTING iv_vbelv   = ls_vbrk-vbeln
                          iv_vbtyp_v = 'M'
                          iv_vbeln   = ls_cancel-vbeln
                          iv_vbtyp_n = 'N'
                          it_vbrp    = lt_vbrp
                          iv_date    = lv_fkdat
                CHANGING  cs_sd      = ls_sd ).
      zabaputil_cl_bus_mock=>sd_set( is_sd     = ls_sd
                                     iv_commit = iv_commit ).
      ev_vbeln = ls_cancel-vbeln.
      zabaputil_cl_util_util_context=>bapi_msg_add_text(
        EXPORTING iv_text    = |Billing document { zabaputil_cl_bus_mock=>plain( ls_vbrk-vbeln ) } cancelled by | &&
                               |{ zabaputil_cl_bus_mock=>plain( ls_cancel-vbeln ) }|
                  iv_type    = 'S'
        CHANGING  ct_bapiret = et_bapiret ).
    ENDIF.

    zabaputil_cl_util_util_context=>bapi_finish( CHANGING ct_bapiret  = et_bapiret
                                                          cv_is_error = ev_is_error ).

  ENDMETHOD.

ENDCLASS.
