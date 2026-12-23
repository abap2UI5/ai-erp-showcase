" The three-way match, what is paid and the credit transfer of the QR code.

CLASS ltcl_logic DEFINITION FINAL FOR TESTING RISK LEVEL HARMLESS DURATION SHORT.

  PRIVATE SECTION.

    METHODS status_checked   FOR TESTING RAISING cx_static_check.
    METHODS status_quantity  FOR TESTING RAISING cx_static_check.
    METHODS status_price     FOR TESTING RAISING cx_static_check.
    METHODS payable          FOR TESTING RAISING cx_static_check.
    METHODS invoices         FOR TESTING RAISING cx_static_check.
    METHODS transfer         FOR TESTING RAISING cx_static_check.
    METHODS transfer_no_iban FOR TESTING RAISING cx_static_check.

ENDCLASS.


CLASS ltcl_logic IMPLEMENTATION.

  METHOD status_checked.

    zcerp_cl_mm_iv_app=>status_of( EXPORTING line  = VALUE #( price    = 420
                                                              received = 20
                                                              invoiced = 20
                                                              amount   = 8400 )
                                   IMPORTING state = DATA(lv_state) ).

    cl_abap_unit_assert=>assert_equals( exp = `Success`
                                        act = lv_state ).

  ENDMETHOD.

  METHOD status_quantity.

    zcerp_cl_mm_iv_app=>status_of( EXPORTING line  = VALUE #( price    = '12.40'
                                                              received = 500
                                                              invoiced = 520
                                                              amount   = '6448.00' )
                                   IMPORTING text  = DATA(lv_text)
                                             state = DATA(lv_state) ).

    cl_abap_unit_assert=>assert_equals( exp = `Error`
                                        act = lv_state ).
    cl_abap_unit_assert=>assert_equals( exp = `Quantity above goods receipt`
                                        act = lv_text ).

  ENDMETHOD.

  METHOD status_price.

    zcerp_cl_mm_iv_app=>status_of( EXPORTING line  = VALUE #( price    = 2450
                                                              received = 6
                                                              invoiced = 6
                                                              amount   = 15120 )
                                   IMPORTING state = DATA(lv_state) ).

    cl_abap_unit_assert=>assert_equals( exp = `Warning`
                                        act = lv_state ).

  ENDMETHOD.

  METHOD payable.

    " 520 m invoiced, 500 m received: 500 at the order price
    cl_abap_unit_assert=>assert_equals( exp = 6200
                                        act = zcerp_cl_mm_iv_app=>payable_of(
                                                  VALUE #( price    = '12.40'
                                                           received = 500
                                                           invoiced = 520
                                                           amount   = '6448.00' ) ) ).
    " the higher price is not paid
    cl_abap_unit_assert=>assert_equals( exp = 14700
                                        act = zcerp_cl_mm_iv_app=>payable_of(
                                                  VALUE #( price    = 2450
                                                           received = 6
                                                           invoiced = 6
                                                           amount   = 15120 ) ) ).
    " nothing received, nothing paid
    cl_abap_unit_assert=>assert_initial( zcerp_cl_mm_iv_app=>payable_of(
                                             VALUE #( price    = 10
                                                      invoiced = 5
                                                      amount   = 50 ) ) ).

  ENDMETHOD.

  METHOD invoices.

    DATA(lt_invoice) = zcerp_cl_mm_iv_app=>invoices_of( VALUE #(
        ( invoice = `5105600002` year = `2026` price = 420 received = 20 invoiced = 20 amount = 8400 currency = `EUR` )
        ( invoice = `5105600002` year = `2026` price = 780 received = 10 invoiced = 12 amount = 9360 currency = `EUR` )
        ( invoice = `5105600003` year = `2026` price = 10 received = 5 invoiced = 5 amount = 50 currency = `EUR` ) ) ).

    cl_abap_unit_assert=>assert_equals( exp = 2
                                        act = lines( lt_invoice ) ).
    cl_abap_unit_assert=>assert_equals( exp = 2
                                        act = lt_invoice[ 1 ]-items ).
    cl_abap_unit_assert=>assert_equals( exp = `Error`
                                        act = lt_invoice[ 1 ]-status-state ).
    cl_abap_unit_assert=>assert_equals( exp = `17.760,00`
                                        act = lt_invoice[ 1 ]-amount ).
    cl_abap_unit_assert=>assert_equals( exp = `16.200,00`
                                        act = lt_invoice[ 1 ]-payable ).
    cl_abap_unit_assert=>assert_equals( exp = `Success`
                                        act = lt_invoice[ 2 ]-status-state ).
    " each invoice with its own header
    cl_abap_unit_assert=>assert_equals( exp = `5105600003`
                                        act = lt_invoice[ 2 ]-invoice ).

  ENDMETHOD.

  METHOD transfer.

    DATA(ls_result) = z2ui5_cl_cci_payment_qr=>epc_payload( zcerp_cl_mm_iv_app=>transfer_of(
                                                                name   = `Supplier 001`
                                                                iban   = `de14 0000 0000 0000 0000 08`
                                                                bic    = ``
                                                                amount = '8400.00'
                                                                text   = `Invoice RE-10110` ) ).

    cl_abap_unit_assert=>assert_initial( ls_result-messages ).
    cl_abap_unit_assert=>assert_true( xsdbool( contains( val = ls_result-payload
                                                         sub = |\nDE14000000000000000008\nEUR8400.00\n| ) ) ).

  ENDMETHOD.

  METHOD transfer_no_iban.

    DATA(ls_result) = z2ui5_cl_cci_payment_qr=>epc_payload( zcerp_cl_mm_iv_app=>transfer_of(
                                                                name   = `Supplier 001`
                                                                iban   = ``
                                                                bic    = ``
                                                                amount = '8400.00'
                                                                text   = `Invoice RE-10110` ) ).

    cl_abap_unit_assert=>assert_initial( ls_result-payload ).
    cl_abap_unit_assert=>assert_not_initial( ls_result-messages ).

  ENDMETHOD.

ENDCLASS.
