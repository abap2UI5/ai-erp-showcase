" The live source of the invoice verification against the mock of
" business-api: the invoices of the purchase orders of plant 1000.

CLASS ltcl_mock DEFINITION FINAL FOR TESTING RISK LEVEL HARMLESS DURATION SHORT.

  PRIVATE SECTION.

    DATA mo_source TYPE REF TO zcerp_if_mm_iv_source.

    METHODS setup.
    METHODS invoices        FOR TESTING RAISING cx_static_check.
    METHODS invoices_vendor FOR TESTING RAISING cx_static_check.
    METHODS bank            FOR TESTING RAISING cx_static_check.
    METHODS bank_none       FOR TESTING RAISING cx_static_check.

ENDCLASS.


CLASS ltcl_mock IMPLEMENTATION.

  METHOD setup.

    zabaputil_cl_bus_mock=>reset( ).
    mo_source = NEW zcerp_cl_mm_iv_source_live( ).

  ENDMETHOD.

  METHOD invoices.

    mo_source->invoices_read( EXPORTING vendor    = VALUE #( )
                                        date_from = '19000101'
                              IMPORTING invoices  = DATA(lt_line)
                                        messages  = DATA(lt_message) ).

    cl_abap_unit_assert=>assert_initial( lt_message ).
    cl_abap_unit_assert=>assert_equals( exp = 7
                                        act = lines( lt_line ) ).
    " the cabinets: invoiced at a higher price than ordered
    DATA(ls_cabinet) = lt_line[ order = `4500000102` ].
    cl_abap_unit_assert=>assert_equals( exp = 2450
                                        act = ls_cabinet-price ).
    cl_abap_unit_assert=>assert_equals( exp = 15120
                                        act = ls_cabinet-amount ).
    cl_abap_unit_assert=>assert_equals( exp = 6
                                        act = ls_cabinet-received ).
    cl_abap_unit_assert=>assert_equals( exp = `Supplier 004`
                                        act = ls_cabinet-vendor_name ).

  ENDMETHOD.

  METHOD invoices_vendor.

    mo_source->invoices_read( EXPORTING vendor    = VALUE #( ( sign = `I` option = `EQ` low = `100060` ) )
                                        date_from = '19000101'
                              IMPORTING invoices  = DATA(lt_line) ).

    cl_abap_unit_assert=>assert_equals( exp = 1
                                        act = lines( lt_line ) ).
    cl_abap_unit_assert=>assert_equals( exp = 520
                                        act = lt_line[ 1 ]-invoiced ).
    cl_abap_unit_assert=>assert_equals( exp = 500
                                        act = lt_line[ 1 ]-received ).

  ENDMETHOD.

  METHOD bank.

    mo_source->bank_read( EXPORTING vendor   = `100040`
                          IMPORTING bank     = DATA(ls_bank)
                                    messages = DATA(lt_message) ).

    cl_abap_unit_assert=>assert_initial( lt_message ).
    cl_abap_unit_assert=>assert_equals( exp = `DE25000000000000000004`
                                        act = ls_bank-iban ).
    cl_abap_unit_assert=>assert_not_initial( ls_bank-bic ).

  ENDMETHOD.

  METHOD bank_none.

    mo_source->bank_read( EXPORTING vendor = `500100`
                          IMPORTING bank   = DATA(ls_bank) ).

    cl_abap_unit_assert=>assert_initial( ls_bank ).

  ENDMETHOD.

ENDCLASS.
