"! Mock of zabaputil_if_bus_ca_partner
CLASS zabaputil_cl_bus_ca_partner_m DEFINITION
  PUBLIC
  FINAL
  CREATE PUBLIC.

  PUBLIC SECTION.

    INTERFACES zabaputil_if_bus_ca_partner.

  PROTECTED SECTION.
  PRIVATE SECTION.

ENDCLASS.


CLASS zabaputil_cl_bus_ca_partner_m IMPLEMENTATION.

  METHOD zabaputil_if_bus_ca_partner~read_customers_list.

    CLEAR: et_kna1, ev_is_error, et_bapiret.

    " the customers of sales and distribution
    LOOP AT zabaputil_cl_bus_mock=>sd_get( )-t_kna1 INTO DATA(ls_kna1).
      IF iv_max_rows > 0 AND lines( et_kna1 ) >= iv_max_rows.
        EXIT.
      ENDIF.
      IF zabaputil_cl_bus_mock=>range_match( iv_value = ls_kna1-kunnr
                                             it_range = it_kunnr ) = abap_false
          OR zabaputil_cl_bus_mock=>range_match( iv_value = ls_kna1-land1
                                                 it_range = it_land1 ) = abap_false
          OR zabaputil_cl_bus_mock=>range_match( iv_value = ls_kna1-ktokd
                                                 it_range = it_ktokd ) = abap_false
          OR zabaputil_cl_bus_mock=>range_match( iv_value = ls_kna1-ort01
                                                 it_range = it_ort01 ) = abap_false
          OR zabaputil_cl_bus_mock=>range_match( iv_value = ls_kna1-pstlz
                                                 it_range = it_pstlz ) = abap_false
          OR zabaputil_cl_bus_mock=>selopt_match( is_row    = ls_kna1
                                                  it_selopt = it_selopt ) = abap_false.
        CONTINUE.
      ENDIF.
      INSERT ls_kna1 INTO TABLE et_kna1.
    ENDLOOP.

    zabaputil_cl_util_util_context=>bapi_finish( CHANGING ct_bapiret  = et_bapiret
                                                          cv_is_error = ev_is_error ).

  ENDMETHOD.

  METHOD zabaputil_if_bus_ca_partner~read_addresses_list.

    CLEAR: et_adrc, ev_is_error, et_bapiret.

    " the addresses of the customers and vendors of sales and distribution
    LOOP AT zabaputil_cl_bus_mock=>sd_get( )-t_adrc INTO DATA(ls_adrc).
      IF iv_max_rows > 0 AND lines( et_adrc ) >= iv_max_rows.
        EXIT.
      ENDIF.
      IF zabaputil_cl_bus_mock=>range_match( iv_value = ls_adrc-addrnumber
                                             it_range = it_addrnumber ) = abap_false
          OR zabaputil_cl_bus_mock=>range_match( iv_value = ls_adrc-country
                                                 it_range = it_country ) = abap_false
          OR zabaputil_cl_bus_mock=>range_match( iv_value = ls_adrc-post_code1
                                                 it_range = it_post_code1 ) = abap_false
          OR zabaputil_cl_bus_mock=>range_match( iv_value = ls_adrc-city1
                                                 it_range = it_city1 ) = abap_false
          OR zabaputil_cl_bus_mock=>selopt_match( is_row    = ls_adrc
                                                  it_selopt = it_selopt ) = abap_false.
        CONTINUE.
      ENDIF.
      INSERT ls_adrc INTO TABLE et_adrc.
    ENDLOOP.

    zabaputil_cl_util_util_context=>bapi_finish( CHANGING ct_bapiret  = et_bapiret
                                                          cv_is_error = ev_is_error ).

  ENDMETHOD.

  METHOD zabaputil_if_bus_ca_partner~read_partners_list.

    CLEAR: et_but000, ev_is_error, et_bapiret.

    zabaputil_cl_util_util_context=>bapi_msg_add_text( EXPORTING iv_text    = `read_partners_list( ) of ca_partner is not mocked`
                                                       CHANGING  ct_bapiret = et_bapiret ).
    ev_is_error = abap_true.

  ENDMETHOD.

  METHOD zabaputil_if_bus_ca_partner~read_vendors_list.

    CLEAR: et_lfa1, ev_is_error, et_bapiret.

    " the forwarding agents of sales and distribution
    LOOP AT zabaputil_cl_bus_mock=>sd_get( )-t_lfa1 INTO DATA(ls_lfa1).
      IF iv_max_rows > 0 AND lines( et_lfa1 ) >= iv_max_rows.
        EXIT.
      ENDIF.
      IF zabaputil_cl_bus_mock=>range_match( iv_value = ls_lfa1-lifnr
                                             it_range = it_lifnr ) = abap_false
          OR zabaputil_cl_bus_mock=>range_match( iv_value = ls_lfa1-land1
                                                 it_range = it_land1 ) = abap_false
          OR zabaputil_cl_bus_mock=>range_match( iv_value = ls_lfa1-ktokk
                                                 it_range = it_ktokk ) = abap_false
          OR zabaputil_cl_bus_mock=>range_match( iv_value = ls_lfa1-ort01
                                                 it_range = it_ort01 ) = abap_false
          OR zabaputil_cl_bus_mock=>range_match( iv_value = ls_lfa1-pstlz
                                                 it_range = it_pstlz ) = abap_false
          OR zabaputil_cl_bus_mock=>selopt_match( is_row    = ls_lfa1
                                                  it_selopt = it_selopt ) = abap_false.
        CONTINUE.
      ENDIF.
      INSERT ls_lfa1 INTO TABLE et_lfa1.
    ENDLOOP.

    zabaputil_cl_util_util_context=>bapi_finish( CHANGING ct_bapiret  = et_bapiret
                                                          cv_is_error = ev_is_error ).

  ENDMETHOD.

  METHOD zabaputil_if_bus_ca_partner~read_vendor_banks_list.

    CLEAR: et_lfbk, ev_is_error, et_bapiret.

    " the bank details of the vendors of purchasing
    LOOP AT zabaputil_cl_bus_mock=>mm_pur_get( )-t_lfbk INTO DATA(ls_lfbk).
      IF iv_max_rows > 0 AND lines( et_lfbk ) >= iv_max_rows.
        EXIT.
      ENDIF.
      IF zabaputil_cl_bus_mock=>range_match( iv_value = ls_lfbk-lifnr
                                             it_range = it_lifnr ) = abap_false
          OR zabaputil_cl_bus_mock=>range_match( iv_value = ls_lfbk-banks
                                                 it_range = it_banks ) = abap_false
          OR zabaputil_cl_bus_mock=>selopt_match( is_row    = ls_lfbk
                                                  it_selopt = it_selopt ) = abap_false.
        CONTINUE.
      ENDIF.
      INSERT ls_lfbk INTO TABLE et_lfbk.
    ENDLOOP.

    zabaputil_cl_util_util_context=>bapi_finish( CHANGING ct_bapiret  = et_bapiret
                                                          cv_is_error = ev_is_error ).

  ENDMETHOD.

  METHOD zabaputil_if_bus_ca_partner~read_object_partners_list.

    CLEAR: et_ihpa, ev_is_error, et_bapiret.

    zabaputil_cl_util_util_context=>bapi_msg_add_text( EXPORTING iv_text    = `read_object_partners_list( ) of ca_partner is not mocked`
                                                       CHANGING  ct_bapiret = et_bapiret ).
    ev_is_error = abap_true.

  ENDMETHOD.

ENDCLASS.
