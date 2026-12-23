" The live source of the purchase orders against the mock of business-api:
" the orders of plant 1000 of the last two months.

CLASS ltcl_mock DEFINITION FINAL FOR TESTING RISK LEVEL HARMLESS DURATION SHORT.

  PRIVATE SECTION.

    DATA mo_source TYPE REF TO zcerp_if_mm_po_source.

    METHODS setup.
    METHODS orders           FOR TESTING RAISING cx_static_check.
    METHODS orders_material  FOR TESTING RAISING cx_static_check.
    METHODS orders_mat_range FOR TESTING RAISING cx_static_check.
    METHODS order            FOR TESTING RAISING cx_static_check.
    METHODS order_unknown    FOR TESTING RAISING cx_static_check.
    METHODS deletion_flag    FOR TESTING RAISING cx_static_check.
    METHODS text             FOR TESTING RAISING cx_static_check.
    METHODS values           FOR TESTING RAISING cx_static_check.

ENDCLASS.


CLASS ltcl_mock IMPLEMENTATION.

  METHOD setup.

    zabaputil_cl_bus_mock=>reset( ).
    mo_source = NEW zcerp_cl_mm_po_source_live( ).

  ENDMETHOD.

  METHOD orders.

    mo_source->orders_read( EXPORTING vendor    = VALUE #( ( sign = `I` option = `EQ` low = `100010` ) )
                                      material  = VALUE #( )
                                      date_from = '19000101'
                                      date_to   = '99991231'
                            IMPORTING orders    = DATA(lt_order)
                                      messages  = DATA(lt_message) ).

    cl_abap_unit_assert=>assert_initial( lt_message ).
    cl_abap_unit_assert=>assert_equals( exp = 3
                                        act = lines( lt_order ) ).
    DATA(ls_first) = lt_order[ order = `4500000101` ].
    cl_abap_unit_assert=>assert_equals( exp = `Supplier 001`
                                        act = ls_first-vendor_name ).
    cl_abap_unit_assert=>assert_equals( exp = 16200
                                        act = ls_first-value ).
    cl_abap_unit_assert=>assert_equals( exp = 16200
                                        act = ls_first-invoiced_value ).

  ENDMETHOD.

  METHOD orders_material.

    mo_source->orders_read( EXPORTING vendor    = VALUE #( )
                                      material  = VALUE #( ( sign = `I` option = `EQ` low = `s-400` ) )
                                      date_from = '19000101'
                                      date_to   = '99991231'
                            IMPORTING orders    = DATA(lt_order) ).

    cl_abap_unit_assert=>assert_equals( exp = 2
                                        act = lines( lt_order ) ).

  ENDMETHOD.

  METHOD orders_mat_range.

    " a pattern: the orders with P-100 or P-109 - 4500000101, 103 and 110
    mo_source->orders_read( EXPORTING vendor    = VALUE #( )
                                      material  = VALUE #( ( sign = `I` option = `CP` low = `p-1*` ) )
                                      date_from = '19000101'
                                      date_to   = '99991231'
                            IMPORTING orders    = DATA(lt_order) ).

    cl_abap_unit_assert=>assert_equals( exp = 3
                                        act = lines( lt_order ) ).

    " an interval: P-100 to P-200 adds 4500000108 (P-200), not P-300
    mo_source->orders_read( EXPORTING vendor    = VALUE #( )
                                      material  = VALUE #( ( sign = `I` option = `BT` low = `P-100` high = `P-200` ) )
                                      date_from = '19000101'
                                      date_to   = '99991231'
                            IMPORTING orders    = lt_order ).

    cl_abap_unit_assert=>assert_equals( exp = 4
                                        act = lines( lt_order ) ).
    cl_abap_unit_assert=>assert_true( xsdbool( line_exists( lt_order[ order = `4500000108` ] ) ) ).

  ENDMETHOD.

  METHOD order.

    mo_source->order_read( EXPORTING order    = `4500000109`
                           IMPORTING header   = DATA(ls_header)
                                     items    = DATA(lt_item)
                                     text     = DATA(lv_text)
                                     messages = DATA(lt_message) ).

    cl_abap_unit_assert=>assert_initial( lt_message ).
    cl_abap_unit_assert=>assert_equals( exp = `Supplier 004`
                                        act = ls_header-vendor-name ).
    cl_abap_unit_assert=>assert_equals( exp = `Augsburg`
                                        act = ls_header-vendor-city ).
    cl_abap_unit_assert=>assert_equals( exp = 1
                                        act = lines( lt_item ) ).
    cl_abap_unit_assert=>assert_equals( exp = 9800
                                        act = lt_item[ 1 ]-value ).
    cl_abap_unit_assert=>assert_not_initial( lt_item[ 1 ]-delivery ).
    cl_abap_unit_assert=>assert_equals( exp = `10000098/10`
                                        act = lt_item[ 1 ]-requisition ).
    " two lines of the header text
    cl_abap_unit_assert=>assert_char_cp( act = lv_text
                                         exp = |*binding*\n*| ).

  ENDMETHOD.

  METHOD order_unknown.

    mo_source->order_read( EXPORTING order    = `4500009999`
                           IMPORTING header   = DATA(ls_header)
                                     messages = DATA(lt_message) ).

    cl_abap_unit_assert=>assert_not_initial( lt_message ).
    cl_abap_unit_assert=>assert_initial( ls_header ).

  ENDMETHOD.

  METHOD deletion_flag.

    mo_source->deletion_flag_set( EXPORTING order    = `4500000111`
                                            item     = `10`
                                            flag     = abap_true
                                  IMPORTING is_error = DATA(lv_error) ).
    cl_abap_unit_assert=>assert_false( lv_error ).

    mo_source->order_read( EXPORTING order = `4500000111`
                           IMPORTING items = DATA(lt_item) ).
    cl_abap_unit_assert=>assert_true( lt_item[ 1 ]-deleted ).

  ENDMETHOD.

  METHOD text.

    mo_source->text_change( EXPORTING order    = `4500000107`
                                      text     = |Line 1\nLine 2|
                            IMPORTING is_error = DATA(lv_error) ).
    cl_abap_unit_assert=>assert_false( lv_error ).

    mo_source->order_read( EXPORTING order = `4500000107`
                           IMPORTING text  = DATA(lv_text) ).
    cl_abap_unit_assert=>assert_equals( exp = |Line 1\nLine 2|
                                        act = lv_text ).

  ENDMETHOD.

  METHOD values.

    DATA(lt_order) = zcerp_cl_mm_po_source_live=>orders_of(
        headers = VALUE #( ( ebeln = '4500000001' lifnr = '0000000001' ) )
        items   = VALUE #( ( ebeln = '4500000001' ebelp = '00010' netwr = 100 )
                           ( ebeln = '4500000001' ebelp = '00020' netwr = 50 loekz = 'L' ) )
        history = VALUE #( ( ebeln = '4500000001' vgabe = '1' wrbtr = 100 shkzg = 'S' )
                           ( ebeln = '4500000001' vgabe = '1' wrbtr = 30 shkzg = 'H' )
                           ( ebeln = '4500000001' vgabe = '2' wrbtr = 70 shkzg = 'S' ) )
        vendors = VALUE #( ( lifnr = '0000000001' name1 = 'Supplier' ) ) ).

    cl_abap_unit_assert=>assert_equals( exp = 100
                                        act = lt_order[ 1 ]-value ).
    cl_abap_unit_assert=>assert_equals( exp = 70
                                        act = lt_order[ 1 ]-received_value ).
    cl_abap_unit_assert=>assert_equals( exp = `1`
                                        act = lt_order[ 1 ]-vendor ).

  ENDMETHOD.

ENDCLASS.
