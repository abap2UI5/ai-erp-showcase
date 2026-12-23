" The live source of the purchase requisitions against the mock of
" business-api: the purchasing data of plant 1000.

CLASS ltcl_mock DEFINITION FINAL FOR TESTING RISK LEVEL HARMLESS DURATION SHORT.

  PRIVATE SECTION.

    DATA mo_source TYPE REF TO zcerp_if_mm_preq_source.

    METHODS setup.
    METHODS requisitions       FOR TESTING RAISING cx_static_check.
    METHODS vendors            FOR TESTING RAISING cx_static_check.
    METHODS release_and_reset  FOR TESTING RAISING cx_static_check.
    METHODS order              FOR TESTING RAISING cx_static_check.
    METHODS order_not_released FOR TESTING RAISING cx_static_check.
    METHODS change             FOR TESTING RAISING cx_static_check.
    METHODS change_ordered     FOR TESTING RAISING cx_static_check.

ENDCLASS.


CLASS ltcl_mock IMPLEMENTATION.

  METHOD setup.

    zabaputil_cl_bus_mock=>reset( ).
    mo_source = NEW zcerp_cl_mm_preq_source_live( ).

  ENDMETHOD.

  METHOD requisitions.

    mo_source->requisitions_read( EXPORTING plant        = VALUE #( ( sign = `I` option = `EQ` low = `1000` ) )
                                  IMPORTING requisitions = DATA(lt_requisition)
                                            messages     = DATA(lt_message) ).

    cl_abap_unit_assert=>assert_initial( lt_message ).
    cl_abap_unit_assert=>assert_not_initial( lt_requisition ).
    DATA(ls_first) = lt_requisition[ requisition = `10000101` item = `10` ].
    cl_abap_unit_assert=>assert_true( ls_first-to_release ).
    cl_abap_unit_assert=>assert_initial( ls_first-order ).
    cl_abap_unit_assert=>assert_equals( exp = `P-100`
                                        act = ls_first-material ).

  ENDMETHOD.

  METHOD vendors.

    mo_source->vendors_read( EXPORTING requisitions = VALUE #( ( vendor = `100050` ) )
                             IMPORTING vendors      = DATA(lt_vendor)
                                       messages     = DATA(lt_message) ).

    cl_abap_unit_assert=>assert_initial( lt_message ).
    " the vendors of the orders of the last year
    cl_abap_unit_assert=>assert_equals( exp = 7
                                        act = lines( lt_vendor ) ).
    cl_abap_unit_assert=>assert_not_initial( lt_vendor[ vendor = `100040` ]-name ).

  ENDMETHOD.

  METHOD release_and_reset.

    mo_source->release( EXPORTING requisition = `10000102`
                                  item        = `10`
                                  code        = `01`
                        IMPORTING is_error    = DATA(lv_error) ).
    cl_abap_unit_assert=>assert_false( lv_error ).
    mo_source->requisitions_read( EXPORTING plant        = VALUE #( ( sign = `I` option = `EQ` low = `1000` ) )
                                  IMPORTING requisitions = DATA(lt_requisition) ).
    cl_abap_unit_assert=>assert_false( lt_requisition[ requisition = `10000102` item = `10` ]-to_release ).

    mo_source->release_reset( EXPORTING requisition = `10000102`
                                        item        = `10`
                                        code        = `01`
                              IMPORTING is_error    = lv_error ).
    cl_abap_unit_assert=>assert_false( lv_error ).
    mo_source->requisitions_read( EXPORTING plant        = VALUE #( ( sign = `I` option = `EQ` low = `1000` ) )
                                  IMPORTING requisitions = lt_requisition ).
    cl_abap_unit_assert=>assert_true( lt_requisition[ requisition = `10000102` item = `10` ]-to_release ).

  ENDMETHOD.

  METHOD order.

    mo_source->order_create( EXPORTING vendor   = `100050`
                                       items    = VALUE #( ( requisition = `10000105` item = `10` material = `C-200`
                                                             quantity = 180 unit = `KG` price = '18.10'
                                                             delivery = '20261230' plant = `1000` stge_loc = `0001`
                                                             purch_org = `1000` purch_group = `001` ) )
                             IMPORTING order    = DATA(lv_order)
                                       messages = DATA(lt_message)
                                       is_error = DATA(lv_error) ).

    cl_abap_unit_assert=>assert_false( lv_error ).
    cl_abap_unit_assert=>assert_equals( exp = `4500000201`
                                        act = lv_order ).
    cl_abap_unit_assert=>assert_equals( exp = `Success`
                                        act = lt_message[ 1 ]-type ).
    mo_source->requisitions_read( EXPORTING plant        = VALUE #( ( sign = `I` option = `EQ` low = `1000` ) )
                                  IMPORTING requisitions = DATA(lt_requisition) ).
    cl_abap_unit_assert=>assert_equals( exp = lv_order
                                        act = lt_requisition[ requisition = `10000105` item = `10` ]-order ).

  ENDMETHOD.

  METHOD order_not_released.

    mo_source->order_create( EXPORTING vendor   = `100010`
                                       items    = VALUE #( ( requisition = `10000101` item = `10` material = `P-100`
                                                             quantity = 12 unit = `PC` price = 420 plant = `1000` ) )
                             IMPORTING order    = DATA(lv_order)
                                       is_error = DATA(lv_error) ).

    cl_abap_unit_assert=>assert_true( lv_error ).
    cl_abap_unit_assert=>assert_initial( lv_order ).

  ENDMETHOD.

  METHOD change.

    mo_source->requisitions_read( EXPORTING plant        = VALUE #( ( sign = `I` option = `EQ` low = `1000` ) )
                                  IMPORTING requisitions = DATA(lt_requisition) ).
    DATA(ls_requisition) = lt_requisition[ requisition = `10000101` item = `10` ].
    ls_requisition-quantity = 15.
    ls_requisition-price    = 399.
    ls_requisition-delivery = '20300115'.
    ls_requisition-vendor   = `100010`.

    mo_source->requisition_change( EXPORTING requisition = ls_requisition
                                   IMPORTING messages    = DATA(lt_message)
                                             is_error    = DATA(lv_error) ).

    cl_abap_unit_assert=>assert_false( lv_error ).
    cl_abap_unit_assert=>assert_not_initial( lt_message ).
    mo_source->requisitions_read( EXPORTING plant        = VALUE #( ( sign = `I` option = `EQ` low = `1000` ) )
                                  IMPORTING requisitions = lt_requisition ).
    DATA(ls_after) = lt_requisition[ requisition = `10000101` item = `10` ].
    cl_abap_unit_assert=>assert_equals( exp = 15
                                        act = ls_after-quantity ).
    cl_abap_unit_assert=>assert_equals( exp = 399
                                        act = ls_after-price ).
    cl_abap_unit_assert=>assert_equals( exp = '20300115'
                                        act = ls_after-delivery ).
    cl_abap_unit_assert=>assert_equals( exp = `100010`
                                        act = ls_after-vendor ).

  ENDMETHOD.

  METHOD change_ordered.

    mo_source->requisitions_read( EXPORTING plant        = VALUE #( ( sign = `I` option = `EQ` low = `1000` ) )
                                  IMPORTING requisitions = DATA(lt_requisition) ).
    LOOP AT lt_requisition INTO DATA(ls_requisition) WHERE order IS NOT INITIAL.
      EXIT.
    ENDLOOP.
    cl_abap_unit_assert=>assert_not_initial( ls_requisition-order ).
    ls_requisition-quantity = ls_requisition-quantity + 1.

    mo_source->requisition_change( EXPORTING requisition = ls_requisition
                                   IMPORTING is_error    = DATA(lv_error) ).

    cl_abap_unit_assert=>assert_true( lv_error ).

  ENDMETHOD.

ENDCLASS.
