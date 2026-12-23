" The quotations and orders of the system under ABAP Unit: business-api in
" mock mode answers with the sample orders of plant 1000
" (zabaputil_cl_bus_mock, area SD).

CLASS ltcl_live DEFINITION FINAL FOR TESTING RISK LEVEL HARMLESS DURATION SHORT.

  PRIVATE SECTION.
    DATA mo_source TYPE REF TO zcerp_if_sd_pipe_source.

    METHODS setup.
    METHODS read
      EXPORTING
        documents  TYPE zcerp_if_sd_pipe_source=>ty_t_document
        items      TYPE zcerp_if_sd_pipe_source=>ty_t_item
        deliveries TYPE zcerp_if_sd_pipe_source=>ty_t_delivery.

    METHODS documents     FOR TESTING RAISING cx_static_check.
    METHODS delivery      FOR TESTING RAISING cx_static_check.
    METHODS goods_issue   FOR TESTING RAISING cx_static_check.
    METHODS invoice       FOR TESTING RAISING cx_static_check.

ENDCLASS.


CLASS ltcl_live IMPLEMENTATION.

  METHOD setup.

    zabaputil_cl_bus_mock=>reset( ).
    mo_source = NEW zcerp_cl_sd_pipe_source_live( ).

  ENDMETHOD.

  METHOD read.

    DATA(lv_today) = zabaputil_cl_util_util_context=>time_get_utc_now( )-date.
    mo_source->documents_read( EXPORTING date_from  = CONV d( lv_today - 30 )
                                         date_to    = lv_today
                               IMPORTING documents  = documents
                                         items      = items
                                         deliveries = deliveries ).

  ENDMETHOD.

  METHOD documents.

    read( IMPORTING documents  = DATA(lt_document)
                    items      = DATA(lt_item)
                    deliveries = DATA(lt_delivery) ).

    cl_abap_unit_assert=>assert_equals( exp = 11
                                        act = lines( lt_document ) ).
    cl_abap_unit_assert=>assert_equals( exp = `B`
                                        act = lt_document[ document = `20000301` ]-kind ).
    cl_abap_unit_assert=>assert_equals( exp = `20000301`
                                        act = lt_document[ document = `10004711` ]-reference ).
    cl_abap_unit_assert=>assert_equals( exp = `Customer 003`
                                        act = lt_document[ document = `10004714` ]-customer_name ).
    " the items of the orders only
    cl_abap_unit_assert=>assert_equals( exp = 9
                                        act = lines( lt_item ) ).
    DATA(ls_item) = lt_item[ document = `10004711` item = `10` ].
    cl_abap_unit_assert=>assert_equals( exp = ls_item-quantity
                                        act = ls_item-invoiced ).
    ls_item = lt_item[ document = `10004712` item = `10` ].
    cl_abap_unit_assert=>assert_equals( exp = 3
                                        act = ls_item-delivered ).
    cl_abap_unit_assert=>assert_equals( exp = 2
                                        act = ls_item-issued ).
    cl_abap_unit_assert=>assert_equals( exp = `90007701`
                                        act = lt_delivery[ delivery = `80012001` ]-invoice ).

    cl_abap_unit_assert=>assert_equals( exp = zcerp_cl_sd_pipe=>cs_stage-billed
                                        act = zcerp_cl_sd_pipe=>stage_of( document = `10004711` items = lt_item ) ).
    cl_abap_unit_assert=>assert_equals( exp = zcerp_cl_sd_pipe=>cs_stage-open
                                        act = zcerp_cl_sd_pipe=>stage_of( document = `10004715` items = lt_item ) ).

  ENDMETHOD.

  METHOD delivery.

    mo_source->delivery_create( EXPORTING sales_order = `10004715`
                                IMPORTING delivery    = DATA(lv_delivery)
                                          error       = DATA(lv_error) ).
    cl_abap_unit_assert=>assert_false( lv_error ).
    cl_abap_unit_assert=>assert_not_initial( lv_delivery ).
    read( IMPORTING items = DATA(lt_item) ).
    cl_abap_unit_assert=>assert_equals( exp = zcerp_cl_sd_pipe=>cs_stage-picking
                                        act = zcerp_cl_sd_pipe=>stage_of( document = `10004715` items = lt_item ) ).

    " nothing open any more
    mo_source->delivery_create( EXPORTING sales_order = `10004715`
                                IMPORTING messages    = DATA(lt_message)
                                          error       = lv_error ).
    cl_abap_unit_assert=>assert_true( lv_error ).
    cl_abap_unit_assert=>assert_not_initial( lt_message ).

  ENDMETHOD.

  METHOD goods_issue.

    " the sealant: picked in full, its goods issue reversed - posted again
    mo_source->goods_issue_post( EXPORTING sales_order = `10004713`
                                 IMPORTING posted      = DATA(lt_posted)
                                           error       = DATA(lv_error) ).
    cl_abap_unit_assert=>assert_false( lv_error ).
    cl_abap_unit_assert=>assert_equals( exp = `80012004`
                                        act = VALUE #( lt_posted[ 1 ] OPTIONAL ) ).
    read( IMPORTING items = DATA(lt_item) ).
    cl_abap_unit_assert=>assert_equals( exp = zcerp_cl_sd_pipe=>cs_stage-shipped
                                        act = zcerp_cl_sd_pipe=>stage_of( document = `10004713` items = lt_item ) ).

    " picked in part: refused, with the reason
    mo_source->goods_issue_post( EXPORTING sales_order = `10004714`
                                 IMPORTING messages    = DATA(lt_message)
                                           error       = lv_error ).
    cl_abap_unit_assert=>assert_true( lv_error ).
    cl_abap_unit_assert=>assert_not_initial( lt_message ).

  ENDMETHOD.

  METHOD invoice.

    " the sealant: its goods issue posted again, then invoiced
    mo_source->goods_issue_post( EXPORTING sales_order = `10004713` ).
    mo_source->invoice_create( EXPORTING sales_order = `10004713`
                               IMPORTING invoices    = DATA(lt_invoice)
                                         error       = DATA(lv_error) ).
    cl_abap_unit_assert=>assert_false( lv_error ).
    cl_abap_unit_assert=>assert_equals( exp = 1
                                        act = lines( lt_invoice ) ).
    read( IMPORTING items = DATA(lt_item) ).
    cl_abap_unit_assert=>assert_equals( exp = zcerp_cl_sd_pipe=>cs_stage-billed
                                        act = zcerp_cl_sd_pipe=>stage_of( document = `10004713` items = lt_item ) ).

    " a cancelled invoice does not count: the order is delivered again
    zabaputil_cl_bus_factory=>sd_bill( )->cancel( iv_vbeln  = lt_invoice[ 1 ]
                                                  iv_commit = abap_true ).
    read( IMPORTING items = lt_item ).
    cl_abap_unit_assert=>assert_equals( exp = zcerp_cl_sd_pipe=>cs_stage-shipped
                                        act = zcerp_cl_sd_pipe=>stage_of( document = `10004713` items = lt_item ) ).

    " no goods issue yet: refused, with the reason
    mo_source->invoice_create( EXPORTING sales_order = `10004715`
                               IMPORTING messages    = DATA(lt_message)
                                         error       = lv_error ).
    cl_abap_unit_assert=>assert_true( lv_error ).
    cl_abap_unit_assert=>assert_not_initial( lt_message ).

  ENDMETHOD.

ENDCLASS.
