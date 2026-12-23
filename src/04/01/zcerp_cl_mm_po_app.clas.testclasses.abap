" The purchase order overview: the status of orders and items and the
" form filled from an order - pure logic, no source.

CLASS ltcl_app DEFINITION FINAL FOR TESTING RISK LEVEL HARMLESS DURATION SHORT.

  PRIVATE SECTION.

    METHODS order_status FOR TESTING RAISING cx_static_check.
    METHODS item_status  FOR TESTING RAISING cx_static_check.
    METHODS form         FOR TESTING RAISING cx_static_check.

ENDCLASS.


CLASS ltcl_app IMPLEMENTATION.

  METHOD order_status.

    zcerp_cl_mm_po_app=>status_of( EXPORTING order = VALUE #( value = 100 )
                                   IMPORTING text  = DATA(lv_text)
                                             state = DATA(lv_state) ).
    cl_abap_unit_assert=>assert_equals( exp = `Open`
                                        act = lv_text ).

    zcerp_cl_mm_po_app=>status_of( EXPORTING order = VALUE #( value = 100 received_value = 40 )
                                   IMPORTING text  = lv_text
                                             state = lv_state ).
    cl_abap_unit_assert=>assert_equals( exp = `Warning`
                                        act = lv_state ).

    zcerp_cl_mm_po_app=>status_of( EXPORTING order = VALUE #( value = 100 received_value = 100 )
                                   IMPORTING text  = lv_text ).
    cl_abap_unit_assert=>assert_equals( exp = `Received`
                                        act = lv_text ).

    zcerp_cl_mm_po_app=>status_of( EXPORTING order = VALUE #( value = 100 received_value = 100 invoiced_value = 105 )
                                   IMPORTING text  = lv_text ).
    cl_abap_unit_assert=>assert_equals( exp = `Invoiced`
                                        act = lv_text ).

  ENDMETHOD.

  METHOD item_status.

    zcerp_cl_mm_po_app=>item_status_of( EXPORTING item  = VALUE #( quantity = 10 received = 10 deleted = abap_true )
                                        IMPORTING text  = DATA(lv_text)
                                                  state = DATA(lv_state) ).
    cl_abap_unit_assert=>assert_equals( exp = `Error`
                                        act = lv_state ).

    zcerp_cl_mm_po_app=>item_status_of( EXPORTING item  = VALUE #( quantity = 10 received = 4 )
                                        IMPORTING text  = lv_text ).
    cl_abap_unit_assert=>assert_equals( exp = `Partially received`
                                        act = lv_text ).

  ENDMETHOD.

  METHOD form.

    DATA(lo_form) = zcerp_cl_mm_po_app=>form_of(
        header = VALUE #( order = `4500000109` date = '20261127' currency = `EUR`
                          vendor = VALUE #( vendor = `100040` name = `Supplier 004` postal_code = `86159`
                                            city = `Augsburg` ) )
        items  = VALUE #( ( item = `10` material = `S-400` quantity = 4 price = 2450 value = 9800
                            delivery = '20261211' plant = `1000` )
                          ( item = `20` material = `S-400` quantity = 1 price = 2450 value = 2450 deleted = abap_true ) )
        note   = `Please with inspection report.` ).

    cl_abap_unit_assert=>assert_equals( exp = `27.11.2026`
                                        act = lo_form->order_date ).
    cl_abap_unit_assert=>assert_equals( exp = `86159 Augsburg`
                                        act = lo_form->vendor_city ).
    " the deleted item is not printed
    cl_abap_unit_assert=>assert_equals( exp = 1
                                        act = lines( lo_form->t_items ) ).
    cl_abap_unit_assert=>assert_equals( exp = `9.800,00`
                                        act = lo_form->total ).
    cl_abap_unit_assert=>assert_equals( exp = `11.12.2026`
                                        act = lo_form->t_items[ 1 ]-delivery ).

  ENDMETHOD.

ENDCLASS.
