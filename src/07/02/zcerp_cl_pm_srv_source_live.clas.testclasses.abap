" The live source of the service order app against the mock of
" business-api, under ABAP Unit: the sales orders, one with its items, a
" service order created for an item and changed again.

CLASS ltcl_mock DEFINITION FINAL FOR TESTING RISK LEVEL HARMLESS DURATION SHORT.

  PRIVATE SECTION.

    DATA mo_source TYPE REF TO zcerp_if_pm_srv_source.

    METHODS setup.

    METHODS orders_newest_first FOR TESTING RAISING cx_static_check.
    METHODS order_with_items    FOR TESTING RAISING cx_static_check.
    METHODS order_unknown       FOR TESTING RAISING cx_static_check.
    METHODS create_and_change   FOR TESTING RAISING cx_static_check.
    METHODS equipment_unknown   FOR TESTING RAISING cx_static_check.

ENDCLASS.


CLASS ltcl_mock IMPLEMENTATION.

  METHOD setup.

    zabaputil_cl_bus_mock=>reset( ).
    mo_source = NEW zcerp_cl_pm_srv_source_live( ).

  ENDMETHOD.

  METHOD orders_newest_first.

    DATA(lv_from) = CONV d( zabaputil_cl_util_util_context=>time_get_utc_now( )-date - 30 ).
    mo_source->orders_read( EXPORTING from     = lv_from
                            IMPORTING orders   = DATA(lt_order)
                                      messages = DATA(lt_message) ).
    cl_abap_unit_assert=>assert_initial( lt_message ).
    " the five orders, not the quotations
    cl_abap_unit_assert=>assert_equals( exp = 5
                                        act = lines( lt_order ) ).
    cl_abap_unit_assert=>assert_equals( exp = `10004715`
                                        act = lt_order[ 1 ]-order ).
    cl_abap_unit_assert=>assert_equals( exp = `Customer 003`
                                        act = lt_order[ 1 ]-customer_name ).

  ENDMETHOD.

  METHOD order_with_items.

    mo_source->order_read( EXPORTING order    = `10004714`
                           IMPORTING header   = DATA(ls_header)
                                     items    = DATA(lt_item)
                                     messages = DATA(lt_message) ).
    cl_abap_unit_assert=>assert_initial( lt_message ).
    cl_abap_unit_assert=>assert_equals( exp = `300030`
                                        act = ls_header-customer ).
    cl_abap_unit_assert=>assert_equals( exp = 2
                                        act = lines( lt_item ) ).
    cl_abap_unit_assert=>assert_equals( exp = `10`
                                        act = lt_item[ 1 ]-item ).
    cl_abap_unit_assert=>assert_equals( exp = `P-109`
                                        act = lt_item[ 1 ]-material ).
    cl_abap_unit_assert=>assert_equals( exp = `1000`
                                        act = lt_item[ 1 ]-plant ).

  ENDMETHOD.

  METHOD order_unknown.

    mo_source->order_read( EXPORTING order    = `4711`
                           IMPORTING header   = DATA(ls_header)
                                     messages = DATA(lt_message) ).
    cl_abap_unit_assert=>assert_initial( ls_header ).
    cl_abap_unit_assert=>assert_not_initial( lt_message ).

  ENDMETHOD.

  METHOD create_and_change.

    mo_source->services_read( EXPORTING order    = `10004714`
                              IMPORTING services = DATA(lt_service) ).
    cl_abap_unit_assert=>assert_initial( lt_service ).

    mo_source->service_create( EXPORTING order    = `10004714`
                                         new      = VALUE #( item      = `10`
                                                             plant     = `1000`
                                                             text      = `Assembly pump P-109`
                                                             equipment = `10000103`
                                                             start     = '20261210'
                                                             finish    = '20261211' )
                               IMPORTING service  = DATA(lv_service)
                                         is_error = DATA(lv_error) ).
    cl_abap_unit_assert=>assert_false( lv_error ).
    cl_abap_unit_assert=>assert_equals( exp = `4000008`
                                        act = lv_service ).

    mo_source->services_read( EXPORTING order    = `10004714`
                              IMPORTING services = lt_service ).
    cl_abap_unit_assert=>assert_equals( exp = 1
                                        act = lines( lt_service ) ).
    cl_abap_unit_assert=>assert_equals( exp = `10`
                                        act = lt_service[ 1 ]-item ).
    cl_abap_unit_assert=>assert_equals( exp = `SM01`
                                        act = lt_service[ 1 ]-order_type ).
    cl_abap_unit_assert=>assert_equals( exp = `10000103`
                                        act = lt_service[ 1 ]-equipment ).
    cl_abap_unit_assert=>assert_equals( exp = `CRTD`
                                        act = lt_service[ 1 ]-status ).

    " later: another equipment, a day later
    DATA(ls_changed) = lt_service[ 1 ].
    ls_changed-equipment = `10000101`.
    ls_changed-start     = '20261211'.
    ls_changed-finish    = '20261212'.
    mo_source->service_change( EXPORTING changed  = ls_changed
                               IMPORTING is_error = lv_error ).
    cl_abap_unit_assert=>assert_false( lv_error ).
    mo_source->services_read( EXPORTING order    = `10004714`
                              IMPORTING services = lt_service ).
    cl_abap_unit_assert=>assert_equals( exp = `10000101`
                                        act = lt_service[ 1 ]-equipment ).
    cl_abap_unit_assert=>assert_equals( exp = CONV d( '20261212' )
                                        act = lt_service[ 1 ]-finish ).

  ENDMETHOD.

  METHOD equipment_unknown.

    mo_source->service_create( EXPORTING order    = `10004714`
                                         new      = VALUE #( item      = `10`
                                                             plant     = `1000`
                                                             text      = `Assembly`
                                                             equipment = `4711` )
                               IMPORTING service  = DATA(lv_service)
                                         is_error = DATA(lv_error)
                                         messages = DATA(lt_message) ).
    cl_abap_unit_assert=>assert_true( lv_error ).
    cl_abap_unit_assert=>assert_initial( lv_service ).
    cl_abap_unit_assert=>assert_not_initial( lt_message ).

  ENDMETHOD.

ENDCLASS.
