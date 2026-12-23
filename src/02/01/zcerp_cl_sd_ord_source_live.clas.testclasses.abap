" The orders of the system under ABAP Unit: business-api in mock mode answers
" with the sample orders of plant 1000 (zabaputil_cl_bus_mock, area SD).

CLASS ltcl_live DEFINITION FINAL FOR TESTING RISK LEVEL HARMLESS DURATION SHORT.

  PRIVATE SECTION.
    "! a range of one value, or of a pattern with *
    METHODS eq
      IMPORTING
        val           TYPE string
      RETURNING
        VALUE(result) TYPE zabaputil_cl_util_util_context=>ty_t_range.

    "! today minus some days
    METHODS day
      IMPORTING
        offset        TYPE i
      RETURNING
        VALUE(result) TYPE d.

    DATA mo_source TYPE REF TO zcerp_if_sd_ord_source.

    METHODS setup.
    METHODS read
      IMPORTING
        filter        TYPE zcerp_if_sd_ord_source=>ty_s_filter
      RETURNING
        VALUE(result) TYPE zcerp_if_sd_ord_source=>ty_t_order.

    METHODS all_newest_first  FOR TESTING RAISING cx_static_check.
    METHODS no_filter         FOR TESTING RAISING cx_static_check.
    METHODS by_customer       FOR TESTING RAISING cx_static_check.
    METHODS by_pattern        FOR TESTING RAISING cx_static_check.
    METHODS by_date           FOR TESTING RAISING cx_static_check.
    METHODS open_only         FOR TESTING RAISING cx_static_check.
    METHODS detail            FOR TESTING RAISING cx_static_check.
    METHODS detail_unknown    FOR TESTING RAISING cx_static_check.

ENDCLASS.


CLASS ltcl_live IMPLEMENTATION.

  METHOD eq.

    result = VALUE #( ( sign   = `I`
                        option = COND #( WHEN val CA `*` THEN `CP` ELSE `EQ` )
                        low    = val ) ).

  ENDMETHOD.

  METHOD day.

    result = zabaputil_cl_util_util_context=>time_get_utc_now( )-date + offset.

  ENDMETHOD.

  METHOD setup.

    zabaputil_cl_bus_mock=>reset( ).
    mo_source = NEW zcerp_cl_sd_ord_source_live( ).

  ENDMETHOD.

  METHOD read.

    mo_source->orders_read( EXPORTING filter = filter
                            IMPORTING orders = result ).

  ENDMETHOD.

  METHOD all_newest_first.

    DATA(lt_order) = read( VALUE #( date_from = day( -30 ) ) ).
    cl_abap_unit_assert=>assert_equals( exp = 5
                                        act = lines( lt_order ) ).
    cl_abap_unit_assert=>assert_equals( exp = `10004715`
                                        act = lt_order[ 1 ]-sales_order ).
    cl_abap_unit_assert=>assert_equals( exp = `Customer 003`
                                        act = lt_order[ 1 ]-customer_name ).
    cl_abap_unit_assert=>assert_equals( exp = `EUR`
                                        act = lt_order[ 1 ]-currency ).

  ENDMETHOD.

  METHOD no_filter.

    " the system is not read without an order, a customer or a date
    mo_source->orders_read( EXPORTING filter   = VALUE #( )
                            IMPORTING orders   = DATA(lt_order)
                                      messages = DATA(lt_message) ).
    cl_abap_unit_assert=>assert_initial( lt_order ).
    cl_abap_unit_assert=>assert_not_initial( lt_message ).

  ENDMETHOD.

  METHOD by_customer.

    cl_abap_unit_assert=>assert_equals( exp = 2
                                        act = lines( read( VALUE #( customer = eq( `300010` ) ) ) ) ).

  ENDMETHOD.

  METHOD by_pattern.

    cl_abap_unit_assert=>assert_equals( exp = 1
                                        act = lines( read( VALUE #( order_type = eq( `SO` )
                                                                    date_from  = day( -30 ) ) ) ) ).
    cl_abap_unit_assert=>assert_equals( exp = 1
                                        act = lines( read( VALUE #( sales_order = eq( `*13` ) ) ) ) ).

  ENDMETHOD.

  METHOD by_date.

    DATA(lt_order) = read( VALUE #( date_from = day( -8 )
                                    date_to   = day( -4 ) ) ).
    cl_abap_unit_assert=>assert_equals( exp = 3
                                        act = lines( lt_order ) ).

  ENDMETHOD.

  METHOD open_only.

    DATA(lt_order) = read( VALUE #( date_from = day( -30 )
                                    open_only = abap_true ) ).
    cl_abap_unit_assert=>assert_equals( exp = 4
                                        act = lines( lt_order ) ).
    cl_abap_unit_assert=>assert_false( xsdbool( line_exists( lt_order[ sales_order = `10004711` ] ) ) ).

  ENDMETHOD.

  METHOD detail.

    mo_source->order_read( EXPORTING sales_order = `10004712`
                           IMPORTING items       = DATA(lt_item)
                                     partners    = DATA(lt_partner)
                                     flow        = DATA(lt_flow)
                                     messages    = DATA(lt_message) ).

    cl_abap_unit_assert=>assert_initial( lt_message ).
    cl_abap_unit_assert=>assert_equals( exp = 2
                                        act = lines( lt_item ) ).
    cl_abap_unit_assert=>assert_equals( exp = `10`
                                        act = lt_item[ 1 ]-item ).
    cl_abap_unit_assert=>assert_equals( exp = `M`
                                        act = lt_item[ 2 ]-unit ).
    cl_abap_unit_assert=>assert_equals( exp = `300021`
                                        act = lt_partner[ function = `WE` ]-partner ).
    cl_abap_unit_assert=>assert_equals( exp = `Carrier 001`
                                        act = lt_partner[ function = `SP` ]-name ).
    " two deliveries, the picking, goods issue and shipment of the first, the
    " picking and shipment of the second
    cl_abap_unit_assert=>assert_equals( exp = 7
                                        act = lines( lt_flow ) ).
    cl_abap_unit_assert=>assert_true( xsdbool( line_exists( lt_flow[ predecessor = `10004712`
                                                                      document    = `80012007`
                                                                      category    = `J` ] ) ) ).
    cl_abap_unit_assert=>assert_true( xsdbool( line_exists( lt_flow[ predecessor = `80012007`
                                                                      document    = `1122`
                                                                      category    = `8` ] ) ) ).

  ENDMETHOD.

  METHOD detail_unknown.

    mo_source->order_read( EXPORTING sales_order = `1`
                           IMPORTING items       = DATA(lt_item)
                                     messages    = DATA(lt_message) ).
    cl_abap_unit_assert=>assert_initial( lt_item ).
    cl_abap_unit_assert=>assert_not_initial( lt_message ).

  ENDMETHOD.

ENDCLASS.
