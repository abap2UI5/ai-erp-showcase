"! <p class="shorttext synchronized" lang="en">Delivery note and invoice - the deliveries of the system</p>
"!
"! Reads through business-api: the deliveries of a period
"! (zabaputil_if_bus_sd_dlv=>read_list by the planned goods issue) with
"! the names of their customers (zabaputil_if_bus_ca_partner=>read_customers_list),
"! their goods issue (read_goods_issue_status) and the invoices that follow
"! them (read_flow_list, category M) without the cancelled ones
"! (zabaputil_if_bus_sd_bill=>read_list, VBRK-FKSTO); one delivery with its
"! items (zabaputil_if_bus_sd_dlv=>read), the order of its first item with
"! the company code, the purchase order number and the prices of the order
"! items (zabaputil_if_bus_sd_order=>read_list, read_items_list). An
"! invoiced delivery takes its amounts from the billing document
"! (zabaputil_if_bus_sd_bill=>read): net value and VAT of the header, the
"! net value of each item.
"!
"! Posts through business-api, each with its commit: the invoice of a
"! delivery (zabaputil_if_bus_sd_bill=>create_from_delivery) and its
"! cancellation (cancel).
"!
"! Who issues the invoice comes from the table zcerp_sd_inv, one row per
"! company code, read through
"! business-api (zabaputil_if_bus_ca_table). Its mock answers for the
"! company codes of the sample data with a sample issuer with the example
"! IBAN of the EPC standard (sample_issuer). Not confirmed on a system.
CLASS zcerp_cl_sd_prt_source_live DEFINITION
  PUBLIC
  FINAL
  CREATE PUBLIC.

  PUBLIC SECTION.
    INTERFACES zcerp_if_sd_prt_source.

    "! At most that many deliveries are listed
    CONSTANTS c_max_rows TYPE i VALUE 500.

    "! The table of the issuers
    CONSTANTS c_table_issuer TYPE string VALUE `ZCERP_SD_INV`.

    "! The issuer of the sample data
    CLASS-METHODS sample_issuer
      IMPORTING
        company_code  TYPE string
      RETURNING
        VALUE(result) TYPE zcerp_if_sd_prt_source=>ty_s_issuer.

  PROTECTED SECTION.
  PRIVATE SECTION.
    "! The rows of sample_issuer for the mock of the table: the company codes
    "! of the sample data
    CLASS-METHODS sample_register.

    "! The issuer of a company code - initial: none set up
    METHODS issuer_read
      IMPORTING
        company_code  TYPE string
      RETURNING
        VALUE(result) TYPE zcerp_if_sd_prt_source=>ty_s_issuer.

    "! The flow rows of category M of invoices that are not cancelled
    METHODS invoices_active
      IMPORTING
        flow          TYPE zabaputil_if_bus_sd_dlv=>ty_t_vbfa
      RETURNING
        VALUE(result) TYPE zabaputil_if_bus_sd_dlv=>ty_t_vbfa.

    "! The address of a customer
    CLASS-METHODS address_of
      IMPORTING
        customer      TYPE zabaputil_if_bus_ca_partner=>ty_s_kna1
      RETURNING
        VALUE(result) TYPE zcerp_if_sd_prt_source=>ty_s_address.
ENDCLASS.


CLASS zcerp_cl_sd_prt_source_live IMPLEMENTATION.

  METHOD zcerp_if_sd_prt_source~deliveries_read.

    DATA lt_wadat TYPE zabaputil_cl_util_util_context=>ty_t_range.
    DATA lt_vbeln TYPE zabaputil_cl_util_util_context=>ty_t_range.
    DATA lt_cust  TYPE zabaputil_cl_util_util_context=>ty_t_range.
    DATA lt_m     TYPE zabaputil_cl_util_util_context=>ty_t_range.
    DATA lv_error TYPE abap_bool.

    CLEAR: deliveries, messages.

    INSERT VALUE #( sign   = `I`
                    option = `BT`
                    low    = date_from
                    high   = COND #( WHEN date_to IS INITIAL THEN '99991231' ELSE date_to ) ) INTO TABLE lt_wadat.
    zabaputil_cl_bus_factory=>sd_dlv( )->read_list( EXPORTING it_wadat    = lt_wadat
                                                              iv_max_rows = c_max_rows
                                                    IMPORTING et_likp     = DATA(lt_likp)
                                                              ev_is_error = lv_error
                                                              et_bapiret  = DATA(lt_bapiret) ).
    IF lv_error = abap_true.
      messages = zabaputil_cl_util_util_context=>msg_get_texts( lt_bapiret ).
      RETURN.
    ENDIF.
    IF lt_likp IS INITIAL.
      RETURN.
    ENDIF.

    LOOP AT lt_likp INTO DATA(ls_likp).
      INSERT VALUE #( sign = `I` option = `EQ` low = ls_likp-vbeln ) INTO TABLE lt_vbeln.
      IF NOT line_exists( lt_cust[ low = ls_likp-kunag ] ).
        INSERT VALUE #( sign = `I` option = `EQ` low = ls_likp-kunag ) INTO TABLE lt_cust.
      ENDIF.
    ENDLOOP.
    zabaputil_cl_bus_factory=>ca_partner( )->read_customers_list( EXPORTING it_kunnr = lt_cust
                                                                  IMPORTING et_kna1  = DATA(lt_kna1) ).
    zabaputil_cl_bus_factory=>sd_dlv( )->read_goods_issue_status( EXPORTING it_vbeln  = lt_vbeln
                                                                  IMPORTING et_status = DATA(lt_status) ).
    INSERT VALUE #( sign = `I` option = `EQ` low = `M` ) INTO TABLE lt_m.
    zabaputil_cl_bus_factory=>sd_dlv( )->read_flow_list( EXPORTING it_vbelv   = lt_vbeln
                                                                   it_vbtyp_n = lt_m
                                                         IMPORTING et_vbfa    = DATA(lt_flow) ).
    DATA(lt_vbfa) = invoices_active( lt_flow ).

    LOOP AT lt_likp INTO ls_likp.
      INSERT VALUE #( delivery      = zabaputil_cl_util_util_context=>conv_alpha_out( ls_likp-vbeln )
                      customer      = zabaputil_cl_util_util_context=>conv_alpha_out( ls_likp-kunag )
                      customer_name = VALUE #( lt_kna1[ kunnr = ls_likp-kunag ]-name1 OPTIONAL )
                      issue_date    = ls_likp-wadat
                      goods_issue   = xsdbool( VALUE #( lt_status[ vbeln = ls_likp-vbeln ]-wbstk OPTIONAL ) = `C` )
                      invoice       = COND #( WHEN line_exists( lt_vbfa[ vbelv = ls_likp-vbeln ] )
                                              THEN zabaputil_cl_util_util_context=>conv_alpha_out( lt_vbfa[ vbelv = ls_likp-vbeln ]-vbeln ) ) )
             INTO TABLE deliveries.
    ENDLOOP.
    SORT deliveries BY issue_date DESCENDING delivery DESCENDING.

  ENDMETHOD.

  METHOD zcerp_if_sd_prt_source~delivery_read.

    DATA lt_cust  TYPE zabaputil_cl_util_util_context=>ty_t_range.
    DATA lt_vbeln TYPE zabaputil_cl_util_util_context=>ty_t_range.
    DATA lt_m     TYPE zabaputil_cl_util_util_context=>ty_t_range.
    DATA lv_error TYPE abap_bool.

    CLEAR: header, items, messages.

    DATA(lv_vbeln) = zabaputil_cl_util_util_context=>conv_alpha_in( iv_value  = delivery
                                                                     iv_length = 10 ).
    zabaputil_cl_bus_factory=>sd_dlv( )->read( EXPORTING iv_vbeln    = lv_vbeln
                                               IMPORTING es_likp     = DATA(ls_likp)
                                                         et_lips     = DATA(lt_lips)
                                                         ev_is_error = lv_error
                                                         et_bapiret  = DATA(lt_bapiret) ).
    IF lv_error = abap_true OR ls_likp IS INITIAL.
      messages = zabaputil_cl_util_util_context=>msg_get_texts( lt_bapiret ).
      IF messages IS INITIAL.
        INSERT |Delivery { delivery } does not exist.| INTO TABLE messages.
      ENDIF.
      RETURN.
    ENDIF.

    header-delivery     = zabaputil_cl_util_util_context=>conv_alpha_out( ls_likp-vbeln ).
    header-created_on   = ls_likp-erdat.
    header-issue_date   = COND #( WHEN ls_likp-wadat_ist IS NOT INITIAL THEN ls_likp-wadat_ist ELSE ls_likp-wadat ).
    header-gross_weight = ls_likp-btgew.
    header-weight_unit  = ls_likp-gewei.

    INSERT VALUE #( sign = `I` option = `EQ` low = ls_likp-vbeln ) INTO TABLE lt_vbeln.
    zabaputil_cl_bus_factory=>sd_dlv( )->read_goods_issue_status( EXPORTING it_vbeln  = lt_vbeln
                                                                  IMPORTING et_status = DATA(lt_status) ).
    header-goods_issue = xsdbool( VALUE #( lt_status[ 1 ]-wbstk OPTIONAL ) = `C` ).
    INSERT VALUE #( sign = `I` option = `EQ` low = `M` ) INTO TABLE lt_m.
    zabaputil_cl_bus_factory=>sd_dlv( )->read_flow_list( EXPORTING it_vbelv   = lt_vbeln
                                                                   it_vbtyp_n = lt_m
                                                         IMPORTING et_vbfa    = DATA(lt_flow) ).
    DATA(lt_vbfa) = invoices_active( lt_flow ).
    IF lt_vbfa IS NOT INITIAL.
      header-invoice      = zabaputil_cl_util_util_context=>conv_alpha_out( lt_vbfa[ 1 ]-vbeln ).
      header-invoice_date = lt_vbfa[ 1 ]-erdat.
      zabaputil_cl_bus_factory=>sd_bill( )->read( EXPORTING iv_vbeln    = lt_vbfa[ 1 ]-vbeln
                                                  IMPORTING es_vbrk     = DATA(ls_vbrk)
                                                            et_vbrp     = DATA(lt_vbrp)
                                                            ev_is_error = lv_error
                                                            et_bapiret  = lt_bapiret ).
      IF lv_error = abap_true.
        INSERT LINES OF zabaputil_cl_util_util_context=>msg_get_texts( lt_bapiret ) INTO TABLE messages.
      ELSE.
        header-billed       = abap_true.
        header-invoice_date = ls_vbrk-fkdat.
        header-net_amount   = ls_vbrk-netwr.
        header-tax_amount   = ls_vbrk-mwsbk.
      ENDIF.
    ENDIF.

    " sold-to and ship-to party
    lt_cust = VALUE #( sign = `I` option = `EQ` ( low = ls_likp-kunag ) ( low = ls_likp-kunnr ) ).
    zabaputil_cl_bus_factory=>ca_partner( )->read_customers_list( EXPORTING it_kunnr = lt_cust
                                                                  IMPORTING et_kna1  = DATA(lt_kna1) ).
    header-sold_to = address_of( VALUE #( lt_kna1[ kunnr = ls_likp-kunag ] OPTIONAL ) ).
    header-ship_to = address_of( VALUE #( lt_kna1[ kunnr = ls_likp-kunnr ] OPTIONAL ) ).
    IF header-sold_to-partner IS INITIAL.
      header-sold_to-partner = zabaputil_cl_util_util_context=>conv_alpha_out( ls_likp-kunag ).
    ENDIF.

    " the order of the items: its company code, the customer's purchase order and the prices
    DATA(lv_order) = VALUE #( lt_lips[ 1 ]-vgbel OPTIONAL ).
    IF lv_order IS NOT INITIAL.
      DATA(lt_order) = VALUE zabaputil_cl_util_util_context=>ty_t_range( ( sign = `I` option = `EQ` low = lv_order ) ).
      zabaputil_cl_bus_factory=>sd_order( )->read_list( EXPORTING it_vbeln = lt_order
                                                        IMPORTING et_vbak  = DATA(lt_vbak) ).
      DATA(ls_vbak) = VALUE #( lt_vbak[ 1 ] OPTIONAL ).
      zabaputil_cl_bus_factory=>sd_order( )->read_items_list( EXPORTING it_vbeln = lt_order
                                                              IMPORTING et_vbap  = DATA(lt_vbap) ).
      header-sales_order = zabaputil_cl_util_util_context=>conv_alpha_out( lv_order ).
      header-reference   = condense( ls_vbak-bstnk ).
      header-currency    = ls_vbak-waerk.
    ENDIF.
    IF header-billed = abap_true AND ls_vbrk-waerk IS NOT INITIAL.
      header-currency = ls_vbrk-waerk.
    ENDIF.
    IF header-currency IS INITIAL.
      header-currency = `EUR`.
    ENDIF.
    DATA(lv_company) = COND string( WHEN ls_vbak-bukrs_vf IS NOT INITIAL THEN ls_vbak-bukrs_vf ELSE ls_likp-vkorg ).
    header-issuer = issuer_read( lv_company ).
    IF header-issuer IS INITIAL.
      INSERT |No invoice issuer is set up for company code { lv_company } (table ZCERP_SD_INV).|
             INTO TABLE messages.
    ENDIF.

    LOOP AT lt_lips INTO DATA(ls_lips) WHERE lfimg > 0.
      DATA(ls_item) = VALUE zcerp_if_sd_prt_source=>ty_s_item(
          item        = zabaputil_cl_util_util_context=>conv_alpha_out( ls_lips-posnr )
          material    = zabaputil_cl_util_util_context=>conv_alpha_out( ls_lips-matnr )
          description = ls_lips-arktx
          batch       = ls_lips-charg
          quantity    = ls_lips-lfimg
          unit        = ls_lips-vrkme ).
      DATA(ls_vbap) = VALUE #( lt_vbap[ vbeln = ls_lips-vgbel posnr = ls_lips-vgpos ] OPTIONAL ).
      IF ls_vbap-kwmeng > 0.
        ls_item-price     = ls_vbap-netwr / ls_vbap-kwmeng.
        ls_item-net_value = ls_vbap-netwr * ls_lips-lfimg / ls_vbap-kwmeng.
      ENDIF.
      " invoiced: the value the billing document has for the item
      DATA(ls_vbrp) = VALUE #( lt_vbrp[ vgpos = ls_lips-posnr ] OPTIONAL ).
      IF header-billed = abap_true AND ls_vbrp IS NOT INITIAL.
        ls_item-net_value = ls_vbrp-netwr.
        IF ls_vbrp-fkimg > 0.
          ls_item-price = ls_vbrp-netwr / ls_vbrp-fkimg.
        ENDIF.
      ENDIF.
      INSERT ls_item INTO TABLE items.
    ENDLOOP.

  ENDMETHOD.

  METHOD zcerp_if_sd_prt_source~invoice_create.

    CLEAR: invoice, messages, error.

    DATA(lv_vbeln) = zabaputil_cl_util_util_context=>conv_alpha_in( iv_value  = delivery
                                                                     iv_length = 10 ).
    zabaputil_cl_bus_factory=>sd_bill( )->create_from_delivery( EXPORTING iv_vbeln_vl = lv_vbeln
                                                                          iv_commit   = abap_true
                                                                IMPORTING ev_vbeln    = DATA(lv_invoice)
                                                                          ev_is_error = error
                                                                          et_bapiret  = DATA(lt_bapiret) ).
    IF error = abap_true.
      messages = zabaputil_cl_util_util_context=>msg_get_texts( lt_bapiret ).
      RETURN.
    ENDIF.
    invoice = zabaputil_cl_util_util_context=>conv_alpha_out( lv_invoice ).

  ENDMETHOD.

  METHOD zcerp_if_sd_prt_source~invoice_cancel.

    CLEAR: cancellation, messages, error.

    DATA(lv_vbeln) = zabaputil_cl_util_util_context=>conv_alpha_in( iv_value  = invoice
                                                                     iv_length = 10 ).
    zabaputil_cl_bus_factory=>sd_bill( )->cancel( EXPORTING iv_vbeln    = lv_vbeln
                                                            iv_commit   = abap_true
                                                  IMPORTING ev_vbeln    = DATA(lv_cancel)
                                                            ev_is_error = error
                                                            et_bapiret  = DATA(lt_bapiret) ).
    IF error = abap_true.
      messages = zabaputil_cl_util_util_context=>msg_get_texts( lt_bapiret ).
      RETURN.
    ENDIF.
    cancellation = zabaputil_cl_util_util_context=>conv_alpha_out( lv_cancel ).

  ENDMETHOD.

  METHOD invoices_active.

    DATA lt_inv TYPE zabaputil_cl_util_util_context=>ty_t_range.
    DATA lt_x   TYPE zabaputil_cl_util_util_context=>ty_t_range.

    LOOP AT flow INTO DATA(ls_flow).
      IF NOT line_exists( lt_inv[ low = ls_flow-vbeln ] ).
        INSERT VALUE #( sign = `I` option = `EQ` low = ls_flow-vbeln ) INTO TABLE lt_inv.
      ENDIF.
    ENDLOOP.
    IF lt_inv IS INITIAL.
      RETURN.
    ENDIF.
    INSERT VALUE #( sign = `I` option = `EQ` low = `X` ) INTO TABLE lt_x.
    zabaputil_cl_bus_factory=>sd_bill( )->read_list( EXPORTING it_vbeln = lt_inv
                                                               it_fksto = lt_x
                                                     IMPORTING et_vbrk  = DATA(lt_cancelled) ).
    LOOP AT flow INTO ls_flow.
      IF NOT line_exists( lt_cancelled[ vbeln = ls_flow-vbeln ] ).
        INSERT ls_flow INTO TABLE result.
      ENDIF.
    ENDLOOP.

  ENDMETHOD.

  METHOD issuer_read.

    DATA lt_row TYPE STANDARD TABLE OF zcerp_sd_inv WITH EMPTY KEY.

    sample_register( ).
    zabaputil_cl_bus_factory=>ca_table( )->read(
      EXPORTING iv_table    = c_table_issuer
                it_selopt   = VALUE #( ( name    = `BUKRS`
                                         t_range = VALUE #( ( sign = 'I' option = 'EQ' low = company_code ) ) ) )
                iv_max_rows = 1
      IMPORTING et_data     = lt_row
                ev_is_error = DATA(lv_error) ).
    IF lv_error = abap_true OR lt_row IS INITIAL.
      RETURN.
    ENDIF.
    DATA(ls_row) = lt_row[ 1 ].
    result = VALUE #( company_code = condense( ls_row-bukrs )
                      name         = condense( ls_row-name )
                      street       = condense( ls_row-street )
                      zip          = condense( ls_row-zip )
                      city         = condense( ls_row-city )
                      country      = condense( ls_row-country )
                      iban         = condense( ls_row-iban )
                      bic          = condense( ls_row-bic )
                      vat_id       = condense( ls_row-vat_id )
                      tax_rate     = ls_row-tax_rate
                      pay_days     = ls_row-pay_days ).

  ENDMETHOD.

  METHOD sample_register.

    DATA lt_row TYPE STANDARD TABLE OF zcerp_sd_inv WITH EMPTY KEY.

    LOOP AT VALUE string_table( ( `1000` ) ( `2000` ) ) INTO DATA(lv_company_code).
      DATA(ls_issuer) = sample_issuer( lv_company_code ).
      INSERT VALUE #( bukrs    = ls_issuer-company_code
                      name     = ls_issuer-name
                      street   = ls_issuer-street
                      zip      = ls_issuer-zip
                      city     = ls_issuer-city
                      country  = ls_issuer-country
                      iban     = ls_issuer-iban
                      bic      = ls_issuer-bic
                      vat_id   = ls_issuer-vat_id
                      tax_rate = ls_issuer-tax_rate
                      pay_days = ls_issuer-pay_days ) INTO TABLE lt_row.
    ENDLOOP.
    zabaputil_cl_bus_mock=>table_sample_set( iv_table = c_table_issuer
                                             it_key   = VALUE #( ( `BUKRS` ) )
                                             it_data  = lt_row ).

  ENDMETHOD.

  METHOD sample_issuer.

    " Synthetic account with an unassigned routing number for QR tests
    result = VALUE #( company_code = company_code
                      name         = `Entity 003`
                      street       = `Street 001 12`
                      zip          = `34123`
                      city         = `Kassel`
                      country      = `DE`
                      iban         = `DE14 0000 0000 0000 0000 08`
                      bic          = `TESTDE00XXX`
                      vat_id       = `DE123456789`
                      tax_rate     = 19
                      pay_days     = 14 ).

  ENDMETHOD.

  METHOD address_of.

    IF customer IS INITIAL.
      RETURN.
    ENDIF.
    result = VALUE #( partner = zabaputil_cl_util_util_context=>conv_alpha_out( customer-kunnr )
                      name    = condense( customer-name1 )
                      name2   = condense( customer-name2 )
                      street  = condense( customer-stras )
                      zip     = condense( customer-pstlz )
                      city    = condense( customer-ort01 )
                      country = condense( customer-land1 ) ).

  ENDMETHOD.

ENDCLASS.
