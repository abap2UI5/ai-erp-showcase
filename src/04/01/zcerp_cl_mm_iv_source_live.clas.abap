"! <p class="shorttext synchronized" lang="en">Invoice verification - live source</p>
"!
"! Reads through business-api: the invoices of the period from the purchase
"! order history (zabaputil_if_bus_mm_po=>read_history_list, transaction 2),
"! their order items and headers (read_items_list, read_list), the goods
"! receipts of those items (read_history_list, transaction 1) and the names
"! of the vendors (zabaputil_if_bus_ca_partner=>read_vendors_list); the bank
"! account of a vendor (zabaputil_if_bus_ca_partner=>read_vendor_banks_list).
"! Not confirmed on a system.
CLASS zcerp_cl_mm_iv_source_live DEFINITION
  PUBLIC
  FINAL
  CREATE PUBLIC.

  PUBLIC SECTION.
    INTERFACES zcerp_if_mm_iv_source.

    "! At most that many history rows, items and orders are read
    CONSTANTS c_max_rows TYPE i VALUE 5000.

    "! The invoice items with their order items and goods receipts
    CLASS-METHODS lines_of
      IMPORTING
        history       TYPE zabaputil_if_bus_mm_po=>ty_t_ekbe
        receipts      TYPE zabaputil_if_bus_mm_po=>ty_t_ekbe
        items         TYPE zabaputil_if_bus_mm_po=>ty_t_ekpo
        headers       TYPE zabaputil_if_bus_mm_po=>ty_t_ekko
        vendors       TYPE zabaputil_if_bus_ca_partner=>ty_t_lfa1
      RETURNING
        VALUE(result) TYPE zcerp_if_mm_iv_source=>ty_t_line.

  PROTECTED SECTION.
  PRIVATE SECTION.
ENDCLASS.


CLASS zcerp_cl_mm_iv_source_live IMPLEMENTATION.

  METHOD lines_of.

    LOOP AT history INTO DATA(ls_invoice) WHERE vgabe = '2'.
      DATA(ls_ekpo) = VALUE #( items[ ebeln = ls_invoice-ebeln ebelp = ls_invoice-ebelp ] OPTIONAL ).
      DATA(ls_ekko) = VALUE #( headers[ ebeln = ls_invoice-ebeln ] OPTIONAL ).
      DATA(lv_sign) = COND i( WHEN ls_invoice-shkzg = 'H' THEN -1 ELSE 1 ).
      DATA(ls_line) = VALUE zcerp_if_mm_iv_source=>ty_s_line(
          invoice     = zabaputil_cl_util_util_context=>conv_alpha_out( ls_invoice-belnr )
          year        = ls_invoice-gjahr
          reference   = condense( ls_invoice-xblnr )
          posted      = ls_invoice-budat
          order       = zabaputil_cl_util_util_context=>conv_alpha_out( ls_invoice-ebeln )
          item        = zabaputil_cl_util_util_context=>conv_alpha_out( ls_invoice-ebelp )
          vendor      = zabaputil_cl_util_util_context=>conv_alpha_out( ls_ekko-lifnr )
          vendor_name = condense( VALUE #( vendors[ lifnr = ls_ekko-lifnr ]-name1 OPTIONAL ) )
          material    = condense( ls_ekpo-matnr )
          text        = condense( ls_ekpo-txz01 )
          unit        = condense( ls_ekpo-meins )
          price       = COND #( WHEN ls_ekpo-peinh > 1 THEN ls_ekpo-netpr / ls_ekpo-peinh ELSE ls_ekpo-netpr )
          ordered     = ls_ekpo-menge
          invoiced    = lv_sign * ls_invoice-menge
          amount      = lv_sign * ls_invoice-wrbtr
          currency    = condense( ls_invoice-waers ) ).
      LOOP AT receipts INTO DATA(ls_receipt) WHERE ebeln = ls_invoice-ebeln AND ebelp = ls_invoice-ebelp AND vgabe = '1'.
        ls_line-received = ls_line-received + COND zcerp_if_mm_iv_source=>ty_quantity(
                                                  WHEN ls_receipt-shkzg = 'H' THEN 0 - ls_receipt-menge
                                                  ELSE ls_receipt-menge ).
      ENDLOOP.
      INSERT ls_line INTO TABLE result.
    ENDLOOP.
    SORT result BY posted DESCENDING invoice DESCENDING item.

  ENDMETHOD.

  METHOD zcerp_if_mm_iv_source~invoices_read.

    DATA lt_ebeln TYPE zabaputil_cl_util_util_context=>ty_t_range.
    DATA lt_lifnr TYPE zabaputil_cl_util_util_context=>ty_t_range.

    CLEAR: invoices, messages.

    DATA(lo_po) = zabaputil_cl_bus_factory=>mm_po( ).
    lo_po->read_history_list( EXPORTING it_vgabe    = VALUE zabaputil_cl_util_util_context=>ty_t_range(
                                                          ( sign = `I` option = `EQ` low = `2` ) )
                                        it_budat    = VALUE zabaputil_cl_util_util_context=>ty_t_range(
                                                          ( sign = `I` option = `GE` low = CONV string( date_from ) ) )
                                        iv_max_rows = c_max_rows
                              IMPORTING et_ekbe     = DATA(lt_invoice)
                                        ev_is_error = DATA(lv_error)
                                        et_bapiret  = DATA(lt_bapiret) ).
    IF lv_error = abap_true.
      messages = zabaputil_cl_util_util_context=>msg_get_texts( lt_bapiret ).
      RETURN.
    ENDIF.
    IF lt_invoice IS INITIAL.
      RETURN.
    ENDIF.

    LOOP AT lt_invoice INTO DATA(ls_invoice).
      IF NOT line_exists( lt_ebeln[ low = ls_invoice-ebeln ] ).
        INSERT VALUE #( sign = `I` option = `EQ` low = ls_invoice-ebeln ) INTO TABLE lt_ebeln.
      ENDIF.
    ENDLOOP.
    " the vendors with their leading zeros - a pattern as it is
    lo_po->read_list( EXPORTING it_ebeln    = lt_ebeln
                                it_lifnr    = zabaputil_cl_util_util_context=>range_alpha_in( vendor )
                                iv_max_rows = c_max_rows
                      IMPORTING et_ekko     = DATA(lt_ekko)
                                ev_is_error = lv_error
                                et_bapiret  = lt_bapiret ).
    IF lv_error = abap_true.
      messages = zabaputil_cl_util_util_context=>msg_get_texts( lt_bapiret ).
      RETURN.
    ENDIF.
    " the invoices of the orders of the vendors only
    CLEAR lt_ebeln.
    LOOP AT lt_ekko INTO DATA(ls_ekko).
      INSERT VALUE #( sign = `I` option = `EQ` low = ls_ekko-ebeln ) INTO TABLE lt_ebeln.
      IF NOT line_exists( lt_lifnr[ low = ls_ekko-lifnr ] ).
        INSERT VALUE #( sign = `I` option = `EQ` low = ls_ekko-lifnr ) INTO TABLE lt_lifnr.
      ENDIF.
    ENDLOOP.
    DELETE lt_invoice WHERE ebeln NOT IN lt_ebeln.
    IF lt_invoice IS INITIAL.
      RETURN.
    ENDIF.

    lo_po->read_items_list( EXPORTING it_ebeln    = lt_ebeln
                                      iv_max_rows = c_max_rows
                            IMPORTING et_ekpo     = DATA(lt_ekpo)
                                      ev_is_error = lv_error
                                      et_bapiret  = lt_bapiret ).
    IF lv_error = abap_true.
      messages = zabaputil_cl_util_util_context=>msg_get_texts( lt_bapiret ).
      RETURN.
    ENDIF.
    lo_po->read_history_list( EXPORTING it_ebeln    = lt_ebeln
                                        it_vgabe    = VALUE zabaputil_cl_util_util_context=>ty_t_range(
                                                          ( sign = `I` option = `EQ` low = `1` ) )
                                        iv_max_rows = c_max_rows
                              IMPORTING et_ekbe     = DATA(lt_receipt)
                                        ev_is_error = lv_error
                                        et_bapiret  = lt_bapiret ).
    IF lv_error = abap_true.
      messages = zabaputil_cl_util_util_context=>msg_get_texts( lt_bapiret ).
      RETURN.
    ENDIF.
    zabaputil_cl_bus_factory=>ca_partner( )->read_vendors_list( EXPORTING it_lifnr    = lt_lifnr
                                                                IMPORTING et_lfa1     = DATA(lt_lfa1)
                                                                          ev_is_error = lv_error
                                                                          et_bapiret  = lt_bapiret ).
    IF lv_error = abap_true.
      messages = zabaputil_cl_util_util_context=>msg_get_texts( lt_bapiret ).
      RETURN.
    ENDIF.

    invoices = lines_of( history  = lt_invoice
                         receipts = lt_receipt
                         items    = lt_ekpo
                         headers  = lt_ekko
                         vendors  = lt_lfa1 ).

  ENDMETHOD.

  METHOD zcerp_if_mm_iv_source~bank_read.

    CLEAR: bank, messages.

    zabaputil_cl_bus_factory=>ca_partner( )->read_vendor_banks_list(
      EXPORTING it_lifnr    = VALUE zabaputil_cl_util_util_context=>ty_t_range(
                                  ( sign = `I` option = `EQ` low = zabaputil_cl_util_util_context=>conv_alpha_in( vendor ) ) )
      IMPORTING et_lfbk     = DATA(lt_lfbk)
                ev_is_error = DATA(lv_error)
                et_bapiret  = DATA(lt_bapiret) ).
    IF lv_error = abap_true.
      messages = zabaputil_cl_util_util_context=>msg_get_texts( lt_bapiret ).
      RETURN.
    ENDIF.

    LOOP AT lt_lfbk INTO DATA(ls_lfbk) WHERE iban IS NOT INITIAL.
      bank = VALUE #( iban   = condense( ls_lfbk-iban )
                      bic    = condense( ls_lfbk-swift )
                      holder = condense( ls_lfbk-koinh )
                      bank   = condense( ls_lfbk-banka ) ).
      RETURN.
    ENDLOOP.

  ENDMETHOD.

ENDCLASS.
