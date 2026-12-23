"! Mock of zabaputil_if_bus_sd_order
CLASS zabaputil_cl_bus_sd_order_m DEFINITION
  PUBLIC
  FINAL
  CREATE PUBLIC.

  PUBLIC SECTION.

    INTERFACES zabaputil_if_bus_sd_order.

  PROTECTED SECTION.
  PRIVATE SECTION.

ENDCLASS.


CLASS zabaputil_cl_bus_sd_order_m IMPLEMENTATION.

  METHOD zabaputil_if_bus_sd_order~create.

    CLEAR: ev_vbeln, ev_is_error, et_bapiret.

    zabaputil_cl_util_util_context=>bapi_msg_add_text( EXPORTING iv_text    = `create( ) of sd_order is not mocked`
                                                       CHANGING  ct_bapiret = et_bapiret ).
    ev_is_error = abap_true.

  ENDMETHOD.

  METHOD zabaputil_if_bus_sd_order~read.

    CLEAR: es_vbak, et_vbap, ev_is_error, et_bapiret.

    zabaputil_cl_util_util_context=>bapi_msg_add_text( EXPORTING iv_text    = `read( ) of sd_order is not mocked`
                                                       CHANGING  ct_bapiret = et_bapiret ).
    ev_is_error = abap_true.

  ENDMETHOD.

  METHOD zabaputil_if_bus_sd_order~change.

    CLEAR: ev_is_error, et_bapiret.

    zabaputil_cl_util_util_context=>bapi_msg_add_text( EXPORTING iv_text    = `change( ) of sd_order is not mocked`
                                                       CHANGING  ct_bapiret = et_bapiret ).
    ev_is_error = abap_true.

  ENDMETHOD.

  METHOD zabaputil_if_bus_sd_order~change_quantity.

    CLEAR: ev_is_error, et_bapiret.

    zabaputil_cl_util_util_context=>bapi_msg_add_text( EXPORTING iv_text    = `change_quantity( ) of sd_order is not mocked`
                                                       CHANGING  ct_bapiret = et_bapiret ).
    ev_is_error = abap_true.

  ENDMETHOD.

  METHOD zabaputil_if_bus_sd_order~delete_item.

    CLEAR: ev_is_error, et_bapiret.

    zabaputil_cl_util_util_context=>bapi_msg_add_text( EXPORTING iv_text    = `delete_item( ) of sd_order is not mocked`
                                                       CHANGING  ct_bapiret = et_bapiret ).
    ev_is_error = abap_true.

  ENDMETHOD.

  METHOD zabaputil_if_bus_sd_order~delete.

    CLEAR: ev_is_error, et_bapiret.

    zabaputil_cl_util_util_context=>bapi_msg_add_text( EXPORTING iv_text    = `delete( ) of sd_order is not mocked`
                                                       CHANGING  ct_bapiret = et_bapiret ).
    ev_is_error = abap_true.

  ENDMETHOD.

  METHOD zabaputil_if_bus_sd_order~read_list.

    CLEAR: et_vbak, ev_is_error, et_bapiret.

    LOOP AT zabaputil_cl_bus_mock=>sd_get( )-t_vbak INTO DATA(ls_vbak).
      IF iv_max_rows > 0 AND lines( et_vbak ) >= iv_max_rows.
        EXIT.
      ENDIF.
      IF zabaputil_cl_bus_mock=>range_match( iv_value = ls_vbak-vbeln
                                             it_range = it_vbeln ) = abap_false
          OR zabaputil_cl_bus_mock=>range_match( iv_value = ls_vbak-auart
                                                 it_range = it_auart ) = abap_false
          OR zabaputil_cl_bus_mock=>range_match( iv_value = ls_vbak-vkorg
                                                 it_range = it_vkorg ) = abap_false
          OR zabaputil_cl_bus_mock=>range_match( iv_value = ls_vbak-vtweg
                                                 it_range = it_vtweg ) = abap_false
          OR zabaputil_cl_bus_mock=>range_match( iv_value = ls_vbak-kunnr
                                                 it_range = it_kunnr ) = abap_false
          OR zabaputil_cl_bus_mock=>range_match( iv_value = ls_vbak-erdat
                                                 it_range = it_erdat ) = abap_false
          OR zabaputil_cl_bus_mock=>range_match( iv_value = ls_vbak-audat
                                                 it_range = it_audat ) = abap_false
          OR zabaputil_cl_bus_mock=>selopt_match( is_row    = ls_vbak
                                                  it_selopt = it_selopt ) = abap_false.
        CONTINUE.
      ENDIF.
      INSERT ls_vbak INTO TABLE et_vbak.
    ENDLOOP.

    zabaputil_cl_util_util_context=>bapi_finish( CHANGING ct_bapiret  = et_bapiret
                                                          cv_is_error = ev_is_error ).

  ENDMETHOD.

  METHOD zabaputil_if_bus_sd_order~read_items_list.

    CLEAR: et_vbap, ev_is_error, et_bapiret.

    LOOP AT zabaputil_cl_bus_mock=>sd_get( )-t_vbap INTO DATA(ls_vbap).
      IF iv_max_rows > 0 AND lines( et_vbap ) >= iv_max_rows.
        EXIT.
      ENDIF.
      IF zabaputil_cl_bus_mock=>range_match( iv_value = ls_vbap-vbeln
                                             it_range = it_vbeln ) = abap_false
          OR zabaputil_cl_bus_mock=>range_match( iv_value = ls_vbap-posnr
                                                 it_range = it_posnr ) = abap_false
          OR zabaputil_cl_bus_mock=>range_match( iv_value = ls_vbap-matnr
                                                 it_range = it_matnr ) = abap_false
          OR zabaputil_cl_bus_mock=>range_match( iv_value = ls_vbap-werks
                                                 it_range = it_werks ) = abap_false
          OR zabaputil_cl_bus_mock=>selopt_match( is_row    = ls_vbap
                                                  it_selopt = it_selopt ) = abap_false.
        CONTINUE.
      ENDIF.
      INSERT ls_vbap INTO TABLE et_vbap.
    ENDLOOP.

    zabaputil_cl_util_util_context=>bapi_finish( CHANGING ct_bapiret  = et_bapiret
                                                          cv_is_error = ev_is_error ).

  ENDMETHOD.

  METHOD zabaputil_if_bus_sd_order~read_partners_list.

    CLEAR: et_vbpa, ev_is_error, et_bapiret.

    " the partners of orders and of deliveries
    LOOP AT zabaputil_cl_bus_mock=>sd_get( )-t_vbpa INTO DATA(ls_vbpa).
      IF iv_max_rows > 0 AND lines( et_vbpa ) >= iv_max_rows.
        EXIT.
      ENDIF.
      IF zabaputil_cl_bus_mock=>range_match( iv_value = ls_vbpa-vbeln
                                             it_range = it_vbeln ) = abap_false
          OR zabaputil_cl_bus_mock=>range_match( iv_value = ls_vbpa-posnr
                                                 it_range = it_posnr ) = abap_false
          OR zabaputil_cl_bus_mock=>range_match( iv_value = ls_vbpa-parvw
                                                 it_range = it_parvw ) = abap_false
          OR zabaputil_cl_bus_mock=>range_match( iv_value = ls_vbpa-kunnr
                                                 it_range = it_kunnr ) = abap_false
          OR zabaputil_cl_bus_mock=>selopt_match( is_row    = ls_vbpa
                                                  it_selopt = it_selopt ) = abap_false.
        CONTINUE.
      ENDIF.
      INSERT ls_vbpa INTO TABLE et_vbpa.
    ENDLOOP.

    zabaputil_cl_util_util_context=>bapi_finish( CHANGING ct_bapiret  = et_bapiret
                                                          cv_is_error = ev_is_error ).

  ENDMETHOD.

  METHOD zabaputil_if_bus_sd_order~read_business_list.

    CLEAR: et_vbkd, ev_is_error, et_bapiret.

    zabaputil_cl_util_util_context=>bapi_msg_add_text( EXPORTING iv_text    = `read_business_list( ) of sd_order is not mocked`
                                                       CHANGING  ct_bapiret = et_bapiret ).
    ev_is_error = abap_true.

  ENDMETHOD.

  METHOD zabaputil_if_bus_sd_order~add_serial_numbers.

    CLEAR: ev_is_error, et_bapiret.

    zabaputil_cl_util_util_context=>bapi_msg_add_text( EXPORTING iv_text    = `add_serial_numbers( ) of sd_order is not mocked`
                                                       CHANGING  ct_bapiret = et_bapiret ).
    ev_is_error = abap_true.

  ENDMETHOD.

  METHOD zabaputil_if_bus_sd_order~read_partners_with_names.

    DATA ls_partner TYPE zabaputil_if_bus_sd_order=>ty_s_partner_name.

    CLEAR: et_partner, ev_is_error, et_bapiret.

    IF it_vbeln IS INITIAL.
      zabaputil_cl_util_util_context=>bapi_msg_add_text( EXPORTING iv_text    = `No document number given`
                                                         CHANGING  ct_bapiret = et_bapiret ).
    ELSE.
      DATA(ls_sd) = zabaputil_cl_bus_mock=>sd_get( ).
      LOOP AT ls_sd-t_vbpa INTO DATA(ls_vbpa).
        IF ( iv_header = abap_true AND ls_vbpa-posnr IS NOT INITIAL )
            OR zabaputil_cl_bus_mock=>range_match( iv_value = ls_vbpa-vbeln
                                                   it_range = it_vbeln ) = abap_false
            OR zabaputil_cl_bus_mock=>range_match( iv_value = ls_vbpa-parvw
                                                   it_range = it_parvw ) = abap_false.
          CONTINUE.
        ENDIF.
        CLEAR ls_partner.
        MOVE-CORRESPONDING ls_vbpa TO ls_partner.
        IF ls_vbpa-kunnr IS NOT INITIAL.
          LOOP AT ls_sd-t_kna1 INTO DATA(ls_kna1) WHERE kunnr = ls_vbpa-kunnr.
            ls_partner-name1 = ls_kna1-name1.
            ls_partner-name2 = ls_kna1-name2.
            IF ls_partner-adrnr IS INITIAL.
              ls_partner-adrnr = ls_kna1-adrnr.
            ENDIF.
            EXIT.
          ENDLOOP.
        ELSEIF ls_vbpa-lifnr IS NOT INITIAL.
          LOOP AT ls_sd-t_lfa1 INTO DATA(ls_lfa1) WHERE lifnr = ls_vbpa-lifnr.
            ls_partner-name1 = ls_lfa1-name1.
            ls_partner-name2 = ls_lfa1-name2.
            IF ls_partner-adrnr IS INITIAL.
              ls_partner-adrnr = ls_lfa1-adrnr.
            ENDIF.
            EXIT.
          ENDLOOP.
        ENDIF.
        INSERT ls_partner INTO TABLE et_partner.
      ENDLOOP.
    ENDIF.

    zabaputil_cl_util_util_context=>bapi_finish( CHANGING ct_bapiret  = et_bapiret
                                                          cv_is_error = ev_is_error ).

  ENDMETHOD.

ENDCLASS.
