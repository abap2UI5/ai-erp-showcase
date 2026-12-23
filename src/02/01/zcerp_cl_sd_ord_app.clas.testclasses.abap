" What the order overview shows of an order and its flow, under ABAP Unit.
" The screen itself is run on the test backend, not here.

CLASS ltcl_app DEFINITION FINAL FOR TESTING RISK LEVEL HARMLESS DURATION SHORT.

  PRIVATE SECTION.

    METHODS words          FOR TESTING RAISING cx_static_check.
    METHODS rows_of_orders FOR TESTING RAISING cx_static_check.
    METHODS flow_as_tree   FOR TESTING RAISING cx_static_check.
    METHODS flow_of_demo   FOR TESTING RAISING cx_static_check.

ENDCLASS.


CLASS ltcl_app IMPLEMENTATION.

  METHOD words.

    cl_abap_unit_assert=>assert_equals( exp = `completed`
                                        act = zcerp_cl_sd_ord_app=>status_text( `c` ) ).
    cl_abap_unit_assert=>assert_initial( zcerp_cl_sd_ord_app=>status_text( `` ) ).
    cl_abap_unit_assert=>assert_equals( exp = `Delivery`
                                        act = zcerp_cl_sd_ord_app=>category_text( `J` ) ).
    " h is not H: the reversal of a goods issue
    cl_abap_unit_assert=>assert_equals( exp = `Goods issue reversal`
                                        act = zcerp_cl_sd_ord_app=>category_text( `h` ) ).
    cl_abap_unit_assert=>assert_equals( exp = `Document H`
                                        act = zcerp_cl_sd_ord_app=>category_text( `H` ) ).
    cl_abap_unit_assert=>assert_equals( exp = `Ship-to party`
                                        act = zcerp_cl_sd_ord_app=>partner_text( `we` ) ).
    cl_abap_unit_assert=>assert_equals( exp = `Partner function ZZ`
                                        act = zcerp_cl_sd_ord_app=>partner_text( `ZZ` ) ).

  ENDMETHOD.

  METHOD rows_of_orders.

    DATA(lt_row) = zcerp_cl_sd_ord_app=>orders_map( VALUE #(
        ( sales_order = `4711` customer = `300010` customer_name = `Sample` order_date = '20261124'
          net_value = '12480' currency = `EUR` status = `C` )
        ( sales_order = `4712` net_value = '960.5' status = `B` )
        ( sales_order = `4713` ) ) ).

    cl_abap_unit_assert=>assert_equals( exp = 3
                                        act = lines( lt_row ) ).
    cl_abap_unit_assert=>assert_equals( exp = `12480,00`
                                        act = lt_row[ 1 ]-net_value-number ).
    cl_abap_unit_assert=>assert_equals( exp = `960,50`
                                        act = lt_row[ 2 ]-net_value-number ).
    cl_abap_unit_assert=>assert_equals( exp = `24.11.2026`
                                        act = lt_row[ 1 ]-order_date ).
    cl_abap_unit_assert=>assert_equals( exp = `Success`
                                        act = lt_row[ 1 ]-status-state ).
    cl_abap_unit_assert=>assert_equals( exp = `Warning`
                                        act = lt_row[ 2 ]-status-state ).
    cl_abap_unit_assert=>assert_equals( exp = `None`
                                        act = lt_row[ 3 ]-status-state ).
    cl_abap_unit_assert=>assert_initial( lt_row[ 3 ]-status-text ).

  ENDMETHOD.

  METHOD flow_as_tree.

    " two deliveries; the first one has a picking of its own number, a goods
    " issue and an invoice; the invoice names the order as well
    DATA(lt_row) = zcerp_cl_sd_ord_app=>flow_rows(
        sales_order = `100`
        links       = VALUE #( ( predecessor = `100` document = `800` category = `J` )
                               ( predecessor = `100` document = `801` category = `J` )
                               ( predecessor = `100` document = `900` category = `M` )
                               ( predecessor = `800` document = `800` category = `Q` )
                               ( predecessor = `800` document = `490` category = `R` )
                               ( predecessor = `800` document = `900` category = `M` ) ) ).

    " each document right under the one it follows, once - where it is first reached
    cl_abap_unit_assert=>assert_equals( exp = 5
                                        act = lines( lt_row ) ).
    cl_abap_unit_assert=>assert_equals( exp = `800`
                                        act = lt_row[ 1 ]-document ).
    cl_abap_unit_assert=>assert_equals( exp = 1
                                        act = lt_row[ 1 ]-level ).
    cl_abap_unit_assert=>assert_equals( exp = `Picking`
                                        act = condense( lt_row[ 2 ]-label ) ).
    cl_abap_unit_assert=>assert_equals( exp = 2
                                        act = lt_row[ 2 ]-level ).
    cl_abap_unit_assert=>assert_equals( exp = `    Picking`
                                        act = lt_row[ 2 ]-label ).
    cl_abap_unit_assert=>assert_equals( exp = `490`
                                        act = lt_row[ 3 ]-document ).
    " the invoice under the delivery, not once more under the order
    cl_abap_unit_assert=>assert_equals( exp = `900`
                                        act = lt_row[ 4 ]-document ).
    cl_abap_unit_assert=>assert_equals( exp = 2
                                        act = lt_row[ 4 ]-level ).
    cl_abap_unit_assert=>assert_equals( exp = `801`
                                        act = lt_row[ 5 ]-document ).

  ENDMETHOD.

  METHOD flow_of_demo.

    " the source of the app in demo mode: the system source on the sample data
    zabaputil_cl_bus_mock=>reset( ).
    DATA(lo_source) = CAST zcerp_if_sd_ord_source( NEW zcerp_cl_sd_ord_source_live( ) ).
    lo_source->order_read( EXPORTING sales_order = `10004711`
                           IMPORTING flow        = DATA(lt_link) ).

    DATA(lt_row) = zcerp_cl_sd_ord_app=>flow_rows( sales_order = `10004711`
                                                   links       = lt_link ).
    " delivery, picking, goods issue, shipment, invoice
    cl_abap_unit_assert=>assert_equals( exp = 5
                                        act = lines( lt_row ) ).
    cl_abap_unit_assert=>assert_equals( exp = `Delivery`
                                        act = lt_row[ 1 ]-label ).
    cl_abap_unit_assert=>assert_equals( exp = `    Invoice`
                                        act = lt_row[ 5 ]-label ).

  ENDMETHOD.

ENDCLASS.
