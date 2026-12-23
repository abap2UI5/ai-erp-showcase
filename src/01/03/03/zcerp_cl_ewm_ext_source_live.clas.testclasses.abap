" The live source of the external warehouse against the mock of
" business-api: the sample provider at shipping point 2000.

CLASS ltcl_mock DEFINITION FINAL FOR TESTING RISK LEVEL HARMLESS DURATION SHORT.

  PRIVATE SECTION.

    DATA mo_source TYPE REF TO zcerp_if_ewm_ext_source.

    METHODS setup.
    METHODS provider_of_the_sample FOR TESTING RAISING cx_static_check.
    METHODS deliveries_of_2000     FOR TESTING RAISING cx_static_check.
    METHODS items_and_goods_issue  FOR TESTING RAISING cx_static_check.
    METHODS no_shipping_point      FOR TESTING RAISING cx_static_check.

ENDCLASS.


CLASS ltcl_mock IMPLEMENTATION.

  METHOD setup.

    zabaputil_cl_bus_mock=>reset( ).
    mo_source = NEW zcerp_cl_ewm_ext_source_live( ).

  ENDMETHOD.

  METHOD provider_of_the_sample.

    mo_source->provider_read( IMPORTING provider = DATA(ls_provider)
                                        messages = DATA(lt_message) ).
    cl_abap_unit_assert=>assert_initial( lt_message ).
    cl_abap_unit_assert=>assert_equals( exp = `2000`
                                        act = ls_provider-shipping_point ).

  ENDMETHOD.

  METHOD deliveries_of_2000.

    mo_source->deliveries_read( EXPORTING shipping_point = `2000`
                                IMPORTING deliveries     = DATA(lt_delivery)
                                          messages       = DATA(lt_message) ).
    cl_abap_unit_assert=>assert_initial( lt_message ).
    " only the deliveries of the shipping point, both outbound
    cl_abap_unit_assert=>assert_equals( exp = 2
                                        act = lines( lt_delivery ) ).
    DATA(ls_delivery) = lt_delivery[ delivery = `80013007` ].
    cl_abap_unit_assert=>assert_equals( exp = zcerp_if_ewm_ext_source=>cs_direction-outbound
                                        act = ls_delivery-direction ).
    cl_abap_unit_assert=>assert_equals( exp = `300030`
                                        act = ls_delivery-partner ).
    cl_abap_unit_assert=>assert_equals( exp = zcerp_if_sd_dlv_source=>cs_gi_status-none
                                        act = ls_delivery-gi_status ).

  ENDMETHOD.

  METHOD items_and_goods_issue.

    mo_source->items_read( EXPORTING delivery = `80013007`
                           IMPORTING items    = DATA(lt_item)
                                     messages = DATA(lt_read) ).
    cl_abap_unit_assert=>assert_initial( lt_read ).
    cl_abap_unit_assert=>assert_equals( exp = 3
                                        act = lines( lt_item ) ).

    " one item picked short: no goods issue
    mo_source->pick_confirm( EXPORTING delivery = `80013007`
                                       item     = `30`
                                       picked   = 40
                                       unit     = lt_item[ 3 ]-unit
                             IMPORTING error    = DATA(lv_error) ).
    cl_abap_unit_assert=>assert_false( lv_error ).
    mo_source->goods_issue_post( EXPORTING delivery = `80013007`
                                 IMPORTING error    = lv_error ).
    cl_abap_unit_assert=>assert_true( lv_error ).

    " picked in full: the goods issue is posted
    mo_source->pick_confirm( EXPORTING delivery = `80013007`
                                       item     = `30`
                                       picked   = 50
                                       unit     = lt_item[ 3 ]-unit
                             IMPORTING error    = lv_error ).
    mo_source->goods_issue_post( EXPORTING delivery = `80013007`
                                 IMPORTING error    = lv_error ).
    cl_abap_unit_assert=>assert_false( lv_error ).
    mo_source->deliveries_read( EXPORTING shipping_point = `2000`
                                IMPORTING deliveries     = DATA(lt_delivery) ).
    cl_abap_unit_assert=>assert_equals( exp = zcerp_if_sd_dlv_source=>cs_gi_status-done
                                        act = lt_delivery[ delivery = `80013007` ]-gi_status ).

  ENDMETHOD.

  METHOD no_shipping_point.

    mo_source->deliveries_read( EXPORTING shipping_point = ``
                                IMPORTING deliveries     = DATA(lt_delivery)
                                          messages       = DATA(lt_message) ).
    cl_abap_unit_assert=>assert_initial( lt_delivery ).
    cl_abap_unit_assert=>assert_not_initial( lt_message ).

  ENDMETHOD.

ENDCLASS.
