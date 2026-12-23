" The document flow under ABAP Unit: business-api in mock mode answers with
" the sample orders and deliveries of plant 1000 (zabaputil_cl_bus_mock).

CLASS ltcl_live DEFINITION FINAL FOR TESTING RISK LEVEL HARMLESS DURATION SHORT.

  PRIVATE SECTION.
    DATA mo_source TYPE REF TO zcerp_if_sd_flow_source.

    METHODS setup.
    METHODS read
      IMPORTING
        document      TYPE string
      RETURNING
        VALUE(result) TYPE zcerp_if_sd_flow_source=>ty_t_link.

    METHODS order_invoiced      FOR TESTING RAISING cx_static_check.
    METHODS delivery_to_order   FOR TESTING RAISING cx_static_check.
    METHODS delivery_of_no_order FOR TESTING RAISING cx_static_check.
    METHODS order_not_delivered FOR TESTING RAISING cx_static_check.
    METHODS unknown             FOR TESTING RAISING cx_static_check.

ENDCLASS.


CLASS ltcl_live IMPLEMENTATION.

  METHOD setup.

    zabaputil_cl_bus_mock=>reset( ).
    mo_source = NEW zcerp_cl_sd_flow_source_live( ).

  ENDMETHOD.

  METHOD read.

    mo_source->flow_read( EXPORTING document = document
                          IMPORTING links    = result
                                    messages = DATA(lt_message) ).
    cl_abap_unit_assert=>assert_initial( lt_message ).

  ENDMETHOD.

  METHOD order_invoiced.

    DATA(lt_link) = read( `10004711` ).

    " the order, its delivery, goods issue, shipment, invoice and the pallet
    cl_abap_unit_assert=>assert_equals( exp = `10004711`
                                        act = lt_link[ 1 ]-document ).
    cl_abap_unit_assert=>assert_initial( lt_link[ 1 ]-predecessor ).
    cl_abap_unit_assert=>assert_true( xsdbool( line_exists( lt_link[ predecessor = `10004711` document = `80012001` category = `J` ] ) ) ).
    cl_abap_unit_assert=>assert_true( xsdbool( line_exists( lt_link[ predecessor = `80012001` document = `4900031501` category = `R` ] ) ) ).
    cl_abap_unit_assert=>assert_true( xsdbool( line_exists( lt_link[ predecessor = `80012001` document = `1120` category = `8` ] ) ) ).
    cl_abap_unit_assert=>assert_true( xsdbool( line_exists( lt_link[ predecessor = `80012001` document = `90007701` category = `M` ] ) ) ).
    cl_abap_unit_assert=>assert_true( xsdbool( line_exists( lt_link[ predecessor = `80012001`
                                                                     document    = `00112345678000000248`
                                                                     category    = `X` ] ) ) ).
    " no picking: it keeps the number of its delivery
    cl_abap_unit_assert=>assert_false( xsdbool( line_exists( lt_link[ category = `Q` ] ) ) ).
    cl_abap_unit_assert=>assert_equals( exp = 6
                                        act = lines( lt_link ) ).

  ENDMETHOD.

  METHOD delivery_to_order.

    " the second delivery of the building site's order: the flow starts at the order
    DATA(lt_link) = read( `80012007` ).

    cl_abap_unit_assert=>assert_equals( exp = `10004712`
                                        act = lt_link[ 1 ]-document ).
    cl_abap_unit_assert=>assert_true( xsdbool( line_exists( lt_link[ document = `80012002` category = `J` ] ) ) ).
    cl_abap_unit_assert=>assert_true( xsdbool( line_exists( lt_link[ document = `80012007` category = `J` ] ) ) ).
    cl_abap_unit_assert=>assert_true( xsdbool( line_exists( lt_link[ predecessor = `80012007` category = `X` ] ) ) ).

  ENDMETHOD.

  METHOD delivery_of_no_order.

    " a parcel delivery without an order, packed into two cartons
    DATA(lt_link) = read( `80013001` ).

    cl_abap_unit_assert=>assert_equals( exp = `J`
                                        act = lt_link[ 1 ]-category ).
    cl_abap_unit_assert=>assert_equals( exp = 3
                                        act = lines( lt_link ) ).

  ENDMETHOD.

  METHOD order_not_delivered.

    DATA(lt_link) = read( `10004715` ).

    cl_abap_unit_assert=>assert_equals( exp = 1
                                        act = lines( lt_link ) ).
    cl_abap_unit_assert=>assert_equals( exp = `C`
                                        act = lt_link[ 1 ]-category ).

  ENDMETHOD.

  METHOD unknown.

    mo_source->flow_read( EXPORTING document = `4711`
                          IMPORTING links    = DATA(lt_link)
                                    messages = DATA(lt_message) ).
    cl_abap_unit_assert=>assert_initial( lt_link ).
    cl_abap_unit_assert=>assert_not_initial( lt_message ).

  ENDMETHOD.

ENDCLASS.
