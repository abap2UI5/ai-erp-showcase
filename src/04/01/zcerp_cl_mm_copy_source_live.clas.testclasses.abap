" The live source of the copy of a purchase order against the mock of
" business-api: the standard orders of plant 1000.

CLASS ltcl_mock DEFINITION FINAL FOR TESTING RISK LEVEL HARMLESS DURATION SHORT.

  PRIVATE SECTION.

    DATA mo_source TYPE REF TO zcerp_if_mm_copy_source.

    METHODS setup.
    METHODS orders       FOR TESTING RAISING cx_static_check.
    METHODS order        FOR TESTING RAISING cx_static_check.
    METHODS vendors      FOR TESTING RAISING cx_static_check.
    METHODS create       FOR TESTING RAISING cx_static_check.
    METHODS create_error FOR TESTING RAISING cx_static_check.

ENDCLASS.


CLASS ltcl_mock IMPLEMENTATION.

  METHOD setup.

    zabaputil_cl_bus_mock=>reset( ).
    mo_source = NEW zcerp_cl_mm_copy_source_live( ).

  ENDMETHOD.

  METHOD orders.

    mo_source->orders_read( EXPORTING vendor   = VALUE #( )
                            IMPORTING orders   = DATA(lt_order)
                                      messages = DATA(lt_message) ).

    cl_abap_unit_assert=>assert_initial( lt_message ).
    " the standard orders, no scheduling agreement - the newest first
    cl_abap_unit_assert=>assert_equals( exp = 11
                                        act = lines( lt_order ) ).
    cl_abap_unit_assert=>assert_equals( exp = `4500000111`
                                        act = lt_order[ 1 ]-order ).
    DATA(ls_two) = lt_order[ order = `4500000110` ].
    cl_abap_unit_assert=>assert_equals( exp = 2
                                        act = ls_two-items ).
    cl_abap_unit_assert=>assert_equals( exp = 8340
                                        act = ls_two-value ).

  ENDMETHOD.

  METHOD order.

    mo_source->order_read( EXPORTING order    = `4500000110`
                           IMPORTING header   = DATA(ls_header)
                                     items    = DATA(lt_item)
                                     messages = DATA(lt_message) ).

    cl_abap_unit_assert=>assert_initial( lt_message ).
    cl_abap_unit_assert=>assert_equals( exp = `100010`
                                        act = ls_header-vendor ).
    cl_abap_unit_assert=>assert_equals( exp = 2
                                        act = lines( lt_item ) ).
    cl_abap_unit_assert=>assert_equals( exp = `P-109`
                                        act = lt_item[ 1 ]-material ).
    cl_abap_unit_assert=>assert_equals( exp = 780
                                        act = lt_item[ 1 ]-price ).
    cl_abap_unit_assert=>assert_equals( exp = CONV d( ls_header-order_date + 14 )
                                        act = lt_item[ 1 ]-delivery ).

  ENDMETHOD.

  METHOD vendors.

    mo_source->vendors_read( IMPORTING vendors  = DATA(lt_vendor)
                                       messages = DATA(lt_message) ).

    cl_abap_unit_assert=>assert_initial( lt_message ).
    cl_abap_unit_assert=>assert_true( xsdbool( line_exists( lt_vendor[ vendor = `100040` ] ) ) ).

  ENDMETHOD.

  METHOD create.

    mo_source->order_read( EXPORTING order  = `4500000110`
                           IMPORTING header = DATA(ls_header)
                                     items  = DATA(lt_item) ).
    ls_header-vendor = `100020`.

    mo_source->order_create( EXPORTING header   = ls_header
                                       items    = lt_item
                             IMPORTING order    = DATA(lv_order)
                                       is_error = DATA(lv_error) ).

    cl_abap_unit_assert=>assert_false( lv_error ).
    cl_abap_unit_assert=>assert_not_initial( lv_order ).
    mo_source->order_read( EXPORTING order  = lv_order
                           IMPORTING header = DATA(ls_new)
                                     items  = DATA(lt_new) ).
    cl_abap_unit_assert=>assert_equals( exp = `100020`
                                        act = ls_new-vendor ).
    cl_abap_unit_assert=>assert_equals( exp = 2
                                        act = lines( lt_new ) ).

  ENDMETHOD.

  METHOD create_error.

    mo_source->order_create( EXPORTING header   = VALUE #( vendor = `999999` )
                                       items    = VALUE #( ( material = `P-100` quantity = 1 price = 1 unit = `PC` ) )
                             IMPORTING messages = DATA(lt_message)
                                       is_error = DATA(lv_error) ).

    cl_abap_unit_assert=>assert_true( lv_error ).
    cl_abap_unit_assert=>assert_not_initial( lt_message ).

    mo_source->order_create( EXPORTING header   = VALUE #( vendor = `100010` )
                                       items    = VALUE #( )
                             IMPORTING is_error = lv_error ).

    cl_abap_unit_assert=>assert_true( lv_error ).

  ENDMETHOD.

ENDCLASS.
