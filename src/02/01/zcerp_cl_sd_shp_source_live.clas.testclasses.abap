" The shipments of the system under ABAP Unit: business-api in mock mode
" answers with the sample shipments of planning point 1000
" (zabaputil_cl_bus_mock, area SD) - 1122 is checked in today with two
" deliveries, 1123 is planned for tomorrow without any.

CLASS ltcl_live DEFINITION FINAL FOR TESTING RISK LEVEL HARMLESS DURATION SHORT.

  PRIVATE SECTION.
    DATA mo_source TYPE REF TO zcerp_if_sd_shp_source.
    DATA mv_today  TYPE d.

    METHODS setup.
    METHODS shipment
      IMPORTING
        shipment      TYPE string
      RETURNING
        VALUE(result) TYPE zcerp_if_sd_shp_source=>ty_s_shipment.

    METHODS points     FOR TESTING RAISING cx_static_check.
    METHODS list       FOR TESTING RAISING cx_static_check.
    METHODS status     FOR TESTING RAISING cx_static_check.
    METHODS detail     FOR TESTING RAISING cx_static_check.
    METHODS reprint    FOR TESTING RAISING cx_static_check.
    METHODS deliveries FOR TESTING RAISING cx_static_check.
    METHODS carrier    FOR TESTING RAISING cx_static_check.
    METHODS header     FOR TESTING RAISING cx_static_check.
    METHODS key        FOR TESTING RAISING cx_static_check.

ENDCLASS.


CLASS ltcl_live IMPLEMENTATION.

  METHOD setup.

    zabaputil_cl_bus_mock=>reset( ).
    mo_source = NEW zcerp_cl_sd_shp_source_live( ).
    mv_today = zabaputil_cl_util_util_context=>time_get_utc_now( )-date.

  ENDMETHOD.

  METHOD shipment.

    mo_source->shipments_read( EXPORTING planning_point = `1000`
                                         date_from      = mv_today
                                         date_to        = CONV d( mv_today + 7 )
                               IMPORTING shipments      = DATA(lt_shipment) ).
    result = VALUE #( lt_shipment[ shipment = shipment ] OPTIONAL ).

  ENDMETHOD.

  METHOD points.

    mo_source->planning_points_read( IMPORTING points   = DATA(lt_point)
                                               messages = DATA(lt_message) ).
    cl_abap_unit_assert=>assert_initial( lt_message ).
    cl_abap_unit_assert=>assert_equals( exp = `Shipping Kassel`
                                        act = lt_point[ key = `1000` ]-text ).

  ENDMETHOD.

  METHOD list.

    mo_source->shipments_read( EXPORTING planning_point = `1000`
                                         date_from      = mv_today
                                         date_to        = CONV d( mv_today + 7 )
                               IMPORTING shipments      = DATA(lt_shipment)
                                         deliveries     = DATA(lt_delivery)
                                         messages       = DATA(lt_message) ).
    cl_abap_unit_assert=>assert_initial( lt_message ).
    " today's and tomorrow's - the older ones are completed
    cl_abap_unit_assert=>assert_equals( exp = 2
                                        act = lines( lt_shipment ) ).
    DATA(ls_shipment) = lt_shipment[ shipment = `1122` ].
    cl_abap_unit_assert=>assert_equals( exp = 2
                                        act = ls_shipment-stage ).
    cl_abap_unit_assert=>assert_equals( exp = `Carrier 001`
                                        act = ls_shipment-carrier_name ).
    cl_abap_unit_assert=>assert_equals( exp = `KS-EF 9012`
                                        act = ls_shipment-plate ).
    cl_abap_unit_assert=>assert_equals( exp = `Single transport`
                                        act = ls_shipment-shipment_type_text ).

    cl_abap_unit_assert=>assert_equals( exp = 2
                                        act = lines( lt_delivery ) ).
    DATA(ls_delivery) = lt_delivery[ delivery = `80012008` ].
    cl_abap_unit_assert=>assert_equals( exp = `1122`
                                        act = ls_delivery-shipment ).
    cl_abap_unit_assert=>assert_equals( exp = 2
                                        act = ls_delivery-hus ).
    cl_abap_unit_assert=>assert_equals( exp = CONV zcerp_if_sd_shp_source=>ty_quantity( 18 )
                                        act = ls_delivery-quantity ).
    cl_abap_unit_assert=>assert_equals( exp = CONV zcerp_if_sd_shp_source=>ty_quantity( 13 )
                                        act = ls_delivery-picked ).
    cl_abap_unit_assert=>assert_false( ls_delivery-goods_issue ).
    cl_abap_unit_assert=>assert_equals( exp = `10004714`
                                        act = ls_delivery-sales_order ).

    " a week back: the completed ones of last week as well
    mo_source->shipments_read( EXPORTING planning_point = `1000`
                                         date_from      = CONV d( mv_today - 10 )
                                         date_to        = mv_today
                               IMPORTING shipments      = lt_shipment ).
    cl_abap_unit_assert=>assert_equals( exp = 3
                                        act = lines( lt_shipment ) ).

  ENDMETHOD.

  METHOD status.

    mo_source->status_change( EXPORTING shipment = `1122`
                                        status   = zabaputil_if_bus_sd_ship=>cs_status-loading_start
                              IMPORTING messages = DATA(lt_message)
                                        error    = DATA(lv_error) ).
    cl_abap_unit_assert=>assert_false( lv_error ).
    cl_abap_unit_assert=>assert_initial( lt_message ).
    cl_abap_unit_assert=>assert_equals( exp = 3
                                        act = shipment( `1122` )-stage ).

    mo_source->status_change( EXPORTING shipment = `1122`
                                        status   = zabaputil_if_bus_sd_ship=>cs_status-loading_start
                                        reset    = abap_true
                              IMPORTING error    = lv_error ).
    cl_abap_unit_assert=>assert_false( lv_error ).
    cl_abap_unit_assert=>assert_equals( exp = 2
                                        act = shipment( `1122` )-stage ).

    mo_source->status_change( EXPORTING shipment = `4711`
                                        status   = zabaputil_if_bus_sd_ship=>cs_status-loading_start
                              IMPORTING messages = lt_message
                                        error    = lv_error ).
    cl_abap_unit_assert=>assert_true( lv_error ).
    cl_abap_unit_assert=>assert_not_initial( lt_message ).

  ENDMETHOD.

  METHOD detail.

    mo_source->detail_read( EXPORTING shipment = `1122`
                            IMPORTING outputs  = DATA(lt_output)
                                      messages = DATA(lt_message) ).
    cl_abap_unit_assert=>assert_initial( lt_message ).
    " the loading list, two delivery notes and the copy that failed
    cl_abap_unit_assert=>assert_equals( exp = 4
                                        act = lines( lt_output ) ).
    cl_abap_unit_assert=>assert_true( xsdbool( line_exists( lt_output[ output_type = `ALTR` object = `1122` ] ) ) ).
    cl_abap_unit_assert=>assert_true( xsdbool( line_exists( lt_output[ object = `80012008` status = `2` ] ) ) ).

  ENDMETHOD.

  METHOD reprint.

    mo_source->printers_read( IMPORTING printers        = DATA(lt_printer)
                                        default_printer = DATA(lv_default) ).
    cl_abap_unit_assert=>assert_equals( exp = 2
                                        act = lines( lt_printer ) ).
    cl_abap_unit_assert=>assert_false( xsdbool( line_exists( lt_printer[ key = `LOCL` ] ) ) ).
    cl_abap_unit_assert=>assert_equals( exp = `PR01`
                                        act = lv_default ).

    mo_source->detail_read( EXPORTING shipment = `1122`
                            IMPORTING outputs  = DATA(lt_output) ).
    DATA(lv_key) = lt_output[ object = `80012008` status = `2` ]-key.
    mo_source->outputs_repeat( EXPORTING keys     = VALUE #( ( lv_key ) )
                                         printer  = `PR02`
                               IMPORTING messages = DATA(lt_message)
                                         error    = DATA(lv_error) ).
    cl_abap_unit_assert=>assert_false( lv_error ).
    cl_abap_unit_assert=>assert_initial( lt_message ).
    mo_source->detail_read( EXPORTING shipment = `1122`
                            IMPORTING outputs  = lt_output ).
    cl_abap_unit_assert=>assert_equals( exp = 5
                                        act = lines( lt_output ) ).
    cl_abap_unit_assert=>assert_true( xsdbool( line_exists( lt_output[ printer = `PR02` status = `1` ] ) ) ).

  ENDMETHOD.

  METHOD deliveries.

    mo_source->open_deliveries_read( EXPORTING planning_point = `1000`
                                     IMPORTING deliveries     = DATA(lt_open)
                                               messages       = DATA(lt_message) ).
    cl_abap_unit_assert=>assert_initial( lt_message ).
    cl_abap_unit_assert=>assert_false( xsdbool( line_exists( lt_open[ delivery = `80012007` ] ) ) ).
    LOOP AT lt_open INTO DATA(ls_open).
      cl_abap_unit_assert=>assert_initial( ls_open-shipment ).
      cl_abap_unit_assert=>assert_false( ls_open-goods_issue ).
    ENDLOOP.

    " 80012008 moves from today's shipment to tomorrow's
    mo_source->deliveries_change( EXPORTING shipment   = `1122`
                                            deliveries = VALUE #( ( `80012008` ) )
                                            remove     = abap_true
                                  IMPORTING error      = DATA(lv_error) ).
    cl_abap_unit_assert=>assert_false( lv_error ).
    mo_source->deliveries_change( EXPORTING shipment   = `1123`
                                            deliveries = VALUE #( ( `80012008` ) )
                                  IMPORTING messages   = lt_message
                                            error      = lv_error ).
    cl_abap_unit_assert=>assert_false( lv_error ).
    mo_source->shipments_read( EXPORTING planning_point = `1000`
                                         date_from      = mv_today
                                         date_to        = CONV d( mv_today + 7 )
                               IMPORTING deliveries     = DATA(lt_delivery) ).
    cl_abap_unit_assert=>assert_equals( exp = `1123`
                                        act = lt_delivery[ delivery = `80012008` ]-shipment ).

    " twice: refused
    mo_source->deliveries_change( EXPORTING shipment   = `1122`
                                            deliveries = VALUE #( ( `80012008` ) )
                                  IMPORTING messages   = lt_message
                                            error      = lv_error ).
    cl_abap_unit_assert=>assert_true( lv_error ).
    cl_abap_unit_assert=>assert_not_initial( lt_message ).

  ENDMETHOD.

  METHOD carrier.

    mo_source->carriers_read( IMPORTING carriers = DATA(lt_carrier) ).
    cl_abap_unit_assert=>assert_equals( exp = 2
                                        act = lines( lt_carrier ) ).

    mo_source->carrier_change( EXPORTING shipment = `1123`
                                         carrier  = `500200`
                               IMPORTING error    = DATA(lv_error) ).
    cl_abap_unit_assert=>assert_false( lv_error ).
    cl_abap_unit_assert=>assert_equals( exp = `Carrier 002`
                                        act = shipment( `1123` )-carrier_name ).

  ENDMETHOD.

  METHOD header.

    mo_source->header_change( EXPORTING shipment = `1123`
                                        header   = VALUE #( plate       = `KS-XY 42`
                                                            description = `North route` )
                              IMPORTING error    = DATA(lv_error) ).
    cl_abap_unit_assert=>assert_false( lv_error ).
    DATA(ls_shipment) = shipment( `1123` ).
    cl_abap_unit_assert=>assert_equals( exp = `KS-XY 42`
                                        act = ls_shipment-plate ).
    cl_abap_unit_assert=>assert_equals( exp = `North route`
                                        act = ls_shipment-description ).

    mo_source->header_change( EXPORTING shipment = `1123`
                                        header   = VALUE #( )
                              IMPORTING error    = lv_error ).
    cl_abap_unit_assert=>assert_true( lv_error ).

  ENDMETHOD.

  METHOD key.

    DATA(ls_nast) = VALUE zabaputil_if_bus_ca_output=>ty_s_nast( kappl = 'V2'
                                                                 objky = '0080012008'
                                                                 kschl = 'LD00'
                                                                 spras = 'E'
                                                                 parvw = 'WE'
                                                                 parnr = '0000300030'
                                                                 erdat = '20261204'
                                                                 eruhr = '070000' ).
    cl_abap_unit_assert=>assert_equals(
        exp = ls_nast
        act = zcerp_cl_sd_shp_source_live=>nast_of_key( zcerp_cl_sd_shp_source_live=>output_key( ls_nast ) ) ).

  ENDMETHOD.

ENDCLASS.
