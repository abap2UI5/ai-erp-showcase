" The delivery note and the invoice under ABAP Unit: what the forms print,
" the VAT, the payment QR code, and one invoice printed to a PDF.

CLASS ltcl_form DEFINITION FINAL FOR TESTING RISK LEVEL HARMLESS DURATION SHORT.

  PRIVATE SECTION.
    METHODS header
      RETURNING
        VALUE(result) TYPE zcerp_if_sd_prt_source=>ty_s_header.
    METHODS items
      RETURNING
        VALUE(result) TYPE zcerp_if_sd_prt_source=>ty_t_item.

    METHODS tax       FOR TESTING RAISING cx_static_check.
    METHODS invoice   FOR TESTING RAISING cx_static_check.
    METHODS proforma  FOR TESTING RAISING cx_static_check.
    METHODS billed    FOR TESTING RAISING cx_static_check.
    METHODS note      FOR TESTING RAISING cx_static_check.
    METHODS printed   FOR TESTING RAISING cx_static_check.

ENDCLASS.


CLASS ltcl_form IMPLEMENTATION.

  METHOD header.

    result = VALUE #( delivery     = `80012001`
                      sales_order  = `10004711`
                      sold_to      = VALUE #( partner = `300010` name = `Customer A` street = `Street 016 1` zip = `34117` city = `Kassel`
                                              country = `DE` )
                      created_on   = '20261124'
                      issue_date   = '20261126'
                      goods_issue  = abap_true
                      invoice      = `90007701`
                      invoice_date = '20261127'
                      currency     = `EUR`
                      issuer       = zcerp_cl_sd_prt_source_live=>sample_issuer( `1000` ) ).

  ENDMETHOD.

  METHOD items.

    result = VALUE #( ( item = `10` material = `P-100` description = `Pump` quantity = 8 unit = `PC`
                        price = 1200 net_value = 9600 )
                      ( item = `20` material = `V-500` description = `Valve` quantity = 24 unit = `PC`
                        price = 120 net_value = 2880 ) ).

  ENDMETHOD.

  METHOD tax.

    cl_abap_unit_assert=>assert_equals( exp = CONV zcerp_if_sd_prt_source=>ty_amount( '2371.20' )
                                        act = zcerp_cl_sd_prt_form=>tax_of( net  = 12480
                                                                            rate = 19 ) ).
    cl_abap_unit_assert=>assert_equals( exp = CONV zcerp_if_sd_prt_source=>ty_amount( '0.19' )
                                        act = zcerp_cl_sd_prt_form=>tax_of( net  = '0.99'
                                                                            rate = 19 ) ).

  ENDMETHOD.

  METHOD invoice.

    DATA(lo_form) = zcerp_cl_sd_prt_form=>create( kind   = zcerp_cl_sd_prt_form=>cs_kind-invoice
                                                  header = header( )
                                                  items  = items( )
                                                  today  = '20261204' ).

    cl_abap_unit_assert=>assert_equals( exp = `Invoice`
                                        act = lo_form->title ).
    cl_abap_unit_assert=>assert_equals( exp = `90007701`
                                        act = lo_form->number ).
    cl_abap_unit_assert=>assert_equals( exp = `14.851,20 EUR`
                                        act = lo_form->gross ).
    cl_abap_unit_assert=>assert_equals( exp = `27.11.2026`
                                        act = lo_form->doc_date ).
    cl_abap_unit_assert=>assert_true( xsdbool( lo_form->payment CS `11.12.2026` ) ).
    " the payment QR code: the service tag, the IBAN without blanks, the amount
    cl_abap_unit_assert=>assert_initial( lo_form->messages ).
    cl_abap_unit_assert=>assert_true( xsdbool( lo_form->payload CS `BCD` ) ).
    cl_abap_unit_assert=>assert_true( xsdbool( lo_form->payload CS `DE14000000000000000008` ) ).
    cl_abap_unit_assert=>assert_true( xsdbool( lo_form->payload CS `EUR14851.20` ) ).
    cl_abap_unit_assert=>assert_equals( exp = `9.600,00`
                                        act = lo_form->t_items[ 1 ]-value ).

  ENDMETHOD.

  METHOD proforma.

    DATA(ls_header) = header( ).
    CLEAR: ls_header-invoice, ls_header-invoice_date.
    DATA(lo_form) = zcerp_cl_sd_prt_form=>create( kind   = zcerp_cl_sd_prt_form=>cs_kind-invoice
                                                  header = ls_header
                                                  items  = items( )
                                                  today  = '20261204' ).

    cl_abap_unit_assert=>assert_equals( exp = `Pro forma invoice`
                                        act = lo_form->title ).
    cl_abap_unit_assert=>assert_initial( lo_form->payload ).

  ENDMETHOD.

  METHOD billed.

    " the billing document says 10 % less net and its own VAT
    DATA(ls_header) = header( ).
    ls_header-billed     = abap_true.
    ls_header-net_amount = 11232.
    ls_header-tax_amount = '2134.08'.
    DATA(lo_form) = zcerp_cl_sd_prt_form=>create( kind   = zcerp_cl_sd_prt_form=>cs_kind-invoice
                                                  header = ls_header
                                                  items  = items( )
                                                  today  = '20261204' ).

    cl_abap_unit_assert=>assert_equals( exp = `Invoice`
                                        act = lo_form->title ).
    cl_abap_unit_assert=>assert_equals( exp = `13.366,08 EUR`
                                        act = lo_form->gross ).
    cl_abap_unit_assert=>assert_equals( exp = `2.134,08 EUR`
                                        act = lo_form->tax ).
    cl_abap_unit_assert=>assert_true( xsdbool( lo_form->payload CS `EUR13366.08` ) ).

  ENDMETHOD.

  METHOD note.

    DATA(lo_form) = zcerp_cl_sd_prt_form=>create( kind   = zcerp_cl_sd_prt_form=>cs_kind-note
                                                  header = header( )
                                                  items  = items( )
                                                  today  = '20261204' ).

    cl_abap_unit_assert=>assert_equals( exp = `Delivery note`
                                        act = lo_form->title ).
    cl_abap_unit_assert=>assert_equals( exp = `80012001`
                                        act = lo_form->number ).
    cl_abap_unit_assert=>assert_equals( exp = |Customer A\nStreet 016 1\n34117 Kassel|
                                        act = lo_form->address ).
    cl_abap_unit_assert=>assert_initial( lo_form->payload ).
    cl_abap_unit_assert=>assert_equals( exp = `Delivery_Note_80012001.pdf`
                                        act = zcerp_cl_sd_prt_form=>file_name( kind   = lo_form->kind
                                                                               number = lo_form->number ) ).

  ENDMETHOD.

  METHOD printed.

    DATA(lo_form) = zcerp_cl_sd_prt_form=>create( kind   = zcerp_cl_sd_prt_form=>cs_kind-invoice
                                                  header = header( )
                                                  items  = items( )
                                                  today  = '20261204' ).
    DATA(lv_pdf) = zabapdoc_cl_adoc_pdf_form=>print( lo_form ).

    " %PDF, base64
    cl_abap_unit_assert=>assert_equals( exp = `JVBERi`
                                        act = substring( val = zabaputil_cl_util_util_context=>conv_encode_x_base64( lv_pdf )
                                                         len = 6 ) ).

  ENDMETHOD.

ENDCLASS.
