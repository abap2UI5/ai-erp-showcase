" The deliveries of the system under ABAP Unit: business-api in mock mode
" answers with the sample deliveries of plant 1000 (zabaputil_cl_bus_mock,
" area SD), the issuer is the sample one.

CLASS ltcl_live DEFINITION FINAL FOR TESTING RISK LEVEL HARMLESS DURATION SHORT.

  PRIVATE SECTION.
    DATA mo_source TYPE REF TO zcerp_if_sd_prt_source.

    METHODS setup.
    METHODS list     FOR TESTING RAISING cx_static_check.
    METHODS detail   FOR TESTING RAISING cx_static_check.
    METHODS unknown  FOR TESTING RAISING cx_static_check.
    METHODS invoice  FOR TESTING RAISING cx_static_check.

ENDCLASS.


CLASS ltcl_live IMPLEMENTATION.

  METHOD setup.

    zabaputil_cl_bus_mock=>reset( ).
    mo_source = NEW zcerp_cl_sd_prt_source_live( ).

  ENDMETHOD.

  METHOD list.

    DATA(lv_today) = zabaputil_cl_util_util_context=>time_get_utc_now( )-date.
    mo_source->deliveries_read( EXPORTING date_from  = CONV d( lv_today - 30 )
                                          date_to    = CONV d( lv_today + 7 )
                                IMPORTING deliveries = DATA(lt_delivery)
                                          messages   = DATA(lt_message) ).
    cl_abap_unit_assert=>assert_initial( lt_message ).
    cl_abap_unit_assert=>assert_not_initial( lt_delivery ).
    DATA(ls_delivery) = lt_delivery[ delivery = `80012001` ].
    cl_abap_unit_assert=>assert_equals( exp = `90007701`
                                        act = ls_delivery-invoice ).
    cl_abap_unit_assert=>assert_true( ls_delivery-goods_issue ).
    cl_abap_unit_assert=>assert_equals( exp = `Customer 001`
                                        act = ls_delivery-customer_name ).
    cl_abap_unit_assert=>assert_false( lt_delivery[ delivery = `80012007` ]-goods_issue ).

  ENDMETHOD.

  METHOD detail.

    mo_source->delivery_read( EXPORTING delivery = `80012001`
                              IMPORTING header   = DATA(ls_header)
                                        items    = DATA(lt_item)
                                        messages = DATA(lt_message) ).
    cl_abap_unit_assert=>assert_initial( lt_message ).
    cl_abap_unit_assert=>assert_equals( exp = `10004711`
                                        act = ls_header-sales_order ).
    cl_abap_unit_assert=>assert_equals( exp = `90007701`
                                        act = ls_header-invoice ).
    cl_abap_unit_assert=>assert_equals( exp = `Kassel`
                                        act = ls_header-sold_to-city ).
    cl_abap_unit_assert=>assert_equals( exp = 19
                                        act = ls_header-issuer-tax_rate ).
    " priced with the order items: 9600 for 8 pumps
    cl_abap_unit_assert=>assert_equals( exp = CONV zcerp_if_sd_prt_source=>ty_amount( 1200 )
                                        act = lt_item[ item = `10` ]-price ).
    cl_abap_unit_assert=>assert_equals( exp = CONV zcerp_if_sd_prt_source=>ty_amount( 9600 )
                                        act = lt_item[ item = `10` ]-net_value ).
    " the amounts of the billing document
    cl_abap_unit_assert=>assert_true( ls_header-billed ).
    cl_abap_unit_assert=>assert_equals( exp = CONV zcerp_if_sd_prt_source=>ty_amount( '2371.20' )
                                        act = ls_header-tax_amount ).

  ENDMETHOD.

  METHOD invoice.

    " shipped, not invoiced: invoiced now
    mo_source->invoice_create( EXPORTING delivery = `80012002`
                               IMPORTING invoice  = DATA(lv_invoice)
                                         error    = DATA(lv_error) ).
    cl_abap_unit_assert=>assert_false( lv_error ).
    mo_source->delivery_read( EXPORTING delivery = `80012002`
                              IMPORTING header   = DATA(ls_header) ).
    cl_abap_unit_assert=>assert_equals( exp = lv_invoice
                                        act = ls_header-invoice ).
    cl_abap_unit_assert=>assert_true( ls_header-billed ).

    " twice: refused
    mo_source->invoice_create( EXPORTING delivery = `80012002`
                               IMPORTING messages = DATA(lt_message)
                                         error    = lv_error ).
    cl_abap_unit_assert=>assert_true( lv_error ).
    cl_abap_unit_assert=>assert_not_initial( lt_message ).

    " cancelled: not invoiced any more
    mo_source->invoice_cancel( EXPORTING invoice      = lv_invoice
                               IMPORTING cancellation = DATA(lv_cancel)
                                         error        = lv_error ).
    cl_abap_unit_assert=>assert_false( lv_error ).
    cl_abap_unit_assert=>assert_not_initial( lv_cancel ).
    mo_source->delivery_read( EXPORTING delivery = `80012002`
                              IMPORTING header   = ls_header ).
    cl_abap_unit_assert=>assert_initial( ls_header-invoice ).
    cl_abap_unit_assert=>assert_false( ls_header-billed ).

  ENDMETHOD.

  METHOD unknown.

    mo_source->delivery_read( EXPORTING delivery = `80099999`
                              IMPORTING header   = DATA(ls_header)
                                        messages = DATA(lt_message) ).
    cl_abap_unit_assert=>assert_initial( ls_header ).
    cl_abap_unit_assert=>assert_not_initial( lt_message ).

  ENDMETHOD.

ENDCLASS.
