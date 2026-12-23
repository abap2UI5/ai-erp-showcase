" The live source of the production orders under ABAP Unit: the whole class
" against the mock of business-api - the same calls as on a system,
" answered by the six sample orders of plant 1000 (ltcl_mock).

CLASS ltcl_mock DEFINITION FINAL FOR TESTING RISK LEVEL HARMLESS DURATION SHORT.

  PRIVATE SECTION.

    DATA mo_source TYPE REF TO zcerp_if_pp_ord_source.

    "! a range of one value, or of a pattern with *
    METHODS eq
      IMPORTING
        val           TYPE string
      RETURNING
        VALUE(result) TYPE zabaputil_cl_util_util_context=>ty_t_range.
    METHODS setup.
    METHODS read
      IMPORTING
        filter        TYPE zcerp_if_pp_ord_source=>ty_s_filter
      RETURNING
        VALUE(result) TYPE zcerp_if_pp_ord_source=>ty_t_order.

    METHODS no_filter           FOR TESTING RAISING cx_static_check.
    METHODS open_orders         FOR TESTING RAISING cx_static_check.
    METHODS by_status           FOR TESTING RAISING cx_static_check.
    METHODS by_work_center      FOR TESTING RAISING cx_static_check.
    METHODS by_scheduler_date   FOR TESTING RAISING cx_static_check.
    METHODS one_order           FOR TESTING RAISING cx_static_check.
    METHODS release_once        FOR TESTING RAISING cx_static_check.
    METHODS missing_parts       FOR TESTING RAISING cx_static_check.
    METHODS complete_released   FOR TESTING RAISING cx_static_check.

ENDCLASS.


CLASS ltcl_mock IMPLEMENTATION.

  METHOD eq.

    result = VALUE #( ( sign   = `I`
                        option = COND #( WHEN val CA `*` THEN `CP` ELSE `EQ` )
                        low    = val ) ).

  ENDMETHOD.

  METHOD setup.

    zabaputil_cl_bus_mock=>reset( ).
    mo_source = NEW zcerp_cl_pp_ord_source_live( ).

  ENDMETHOD.

  METHOD read.

    mo_source->orders_read( EXPORTING filter = filter
                            IMPORTING orders = result ).

  ENDMETHOD.

  METHOD no_filter.

    " the system is not read without a plant, an order, a scheduler or a work center
    mo_source->orders_read( EXPORTING filter   = VALUE #( status = zcerp_if_pp_ord_source=>c_status-open )
                            IMPORTING orders   = DATA(lt_order)
                                      messages = DATA(lt_message) ).
    cl_abap_unit_assert=>assert_initial( lt_order ).
    cl_abap_unit_assert=>assert_equals( exp = 1
                                        act = lines( lt_message ) ).

  ENDMETHOD.

  METHOD open_orders.

    mo_source->orders_read( EXPORTING filter   = VALUE #( plant  = eq( `1000` )
                                                          status = zcerp_if_pp_ord_source=>c_status-open )
                            IMPORTING orders   = DATA(lt_order)
                                      messages = DATA(lt_message) ).
    cl_abap_unit_assert=>assert_initial( lt_message ).
    " the completed order is left out, the rest by finish date
    cl_abap_unit_assert=>assert_equals( exp = 5
                                        act = lines( lt_order ) ).
    cl_abap_unit_assert=>assert_equals( exp = `1000103`
                                        act = lt_order[ 1 ]-order ).
    cl_abap_unit_assert=>assert_false( xsdbool( line_exists( lt_order[ order = `1000105` ] ) ) ).

    " what the list shows of an order: from the item, the header, the first
    " operation, the status and the material text
    DATA(ls_order) = lt_order[ order = `1000101` ].
    cl_abap_unit_assert=>assert_equals( exp = `P-100`
                                        act = ls_order-material ).
    cl_abap_unit_assert=>assert_equals( exp = `Pump, cast iron`
                                        act = ls_order-description ).
    cl_abap_unit_assert=>assert_equals( exp = 50
                                        act = ls_order-quantity ).
    cl_abap_unit_assert=>assert_equals( exp = 20
                                        act = ls_order-delivered ).
    cl_abap_unit_assert=>assert_equals( exp = `101`
                                        act = ls_order-scheduler ).
    cl_abap_unit_assert=>assert_equals( exp = `TURN-01`
                                        act = ls_order-work_center ).
    cl_abap_unit_assert=>assert_equals( exp = CONV d( '20261130' )
                                        act = ls_order-start_date ).
    cl_abap_unit_assert=>assert_true( ls_order-released ).
    cl_abap_unit_assert=>assert_equals( exp = zcerp_if_pp_ord_source=>c_avail-ok
                                        act = ls_order-availability ).

    cl_abap_unit_assert=>assert_equals( exp = 6
                                        act = lines( read( VALUE #( plant = eq( `1000` ) ) ) ) ).

  ENDMETHOD.

  METHOD by_status.

    DATA(lt_order) = read( VALUE #( plant  = eq( `1000` )
                                    status = zcerp_if_pp_ord_source=>c_status-created ) ).
    cl_abap_unit_assert=>assert_equals( exp = 2
                                        act = lines( lt_order ) ).
    LOOP AT lt_order INTO DATA(ls_order).
      cl_abap_unit_assert=>assert_false( ls_order-released ).
    ENDLOOP.

    lt_order = read( VALUE #( plant  = eq( `1000` )
                              status = zcerp_if_pp_ord_source=>c_status-released ) ).
    cl_abap_unit_assert=>assert_equals( exp = 3
                                        act = lines( lt_order ) ).

  ENDMETHOD.

  METHOD by_work_center.

    " an order is at a work center when one of its operations is there
    DATA(lt_order) = read( VALUE #( work_center = eq( `ASSY-01` )
                                    status      = zcerp_if_pp_ord_source=>c_status-open ) ).
    cl_abap_unit_assert=>assert_equals( exp = 3
                                        act = lines( lt_order ) ).

    lt_order = read( VALUE #( work_center = eq( `TEST*` ) ) ).
    cl_abap_unit_assert=>assert_equals( exp = 2
                                        act = lines( lt_order ) ).

    cl_abap_unit_assert=>assert_initial( read( VALUE #( work_center = eq( `NO-SUCH` ) ) ) ).

  ENDMETHOD.

  METHOD by_scheduler_date.

    DATA(lt_order) = read( VALUE #( scheduler = eq( `101` )
                                    finish_to = '20261205' ) ).
    cl_abap_unit_assert=>assert_equals( exp = 2
                                        act = lines( lt_order ) ).

    " the order range and the scheduler together
    lt_order = read( VALUE #( scheduler = eq( `101` )
                              order     = eq( `1000102` ) ) ).
    cl_abap_unit_assert=>assert_equals( exp = 1
                                        act = lines( lt_order ) ).

    cl_abap_unit_assert=>assert_initial( read( VALUE #( plant = eq( `2000` ) ) ) ).

  ENDMETHOD.

  METHOD one_order.

    mo_source->order_read( EXPORTING order      = `0001000101`
                           IMPORTING header     = DATA(ls_order)
                                     operations = DATA(lt_operation)
                                     components = DATA(lt_component)
                                     messages   = DATA(lt_message) ).
    cl_abap_unit_assert=>assert_initial( lt_message ).
    cl_abap_unit_assert=>assert_equals( exp = `P-100`
                                        act = ls_order-material ).
    cl_abap_unit_assert=>assert_equals( exp = `TURN-01`
                                        act = ls_order-work_center ).
    cl_abap_unit_assert=>assert_equals( exp = 3
                                        act = lines( lt_operation ) ).
    " the yield of the confirmations that count - 5 of 0030 were cancelled
    cl_abap_unit_assert=>assert_equals( exp = 35
                                        act = lt_operation[ 1 ]-yield ).
    cl_abap_unit_assert=>assert_equals( exp = 20
                                        act = lt_operation[ 3 ]-yield ).
    cl_abap_unit_assert=>assert_equals( exp = `Pressure test`
                                        act = lt_operation[ 3 ]-description ).
    cl_abap_unit_assert=>assert_equals( exp = 2
                                        act = lines( lt_component ) ).
    cl_abap_unit_assert=>assert_equals( exp = `C-200`
                                        act = lt_component[ 2 ]-material ).
    cl_abap_unit_assert=>assert_equals( exp = `Sealant, 5 kg bucket`
                                        act = lt_component[ 2 ]-description ).
    cl_abap_unit_assert=>assert_equals( exp = `B2024001`
                                        act = lt_component[ 2 ]-batch ).

    mo_source->order_read( EXPORTING order    = `4711`
                           IMPORTING header   = ls_order
                                     messages = lt_message ).
    cl_abap_unit_assert=>assert_not_initial( lt_message ).
    cl_abap_unit_assert=>assert_initial( ls_order ).

  ENDMETHOD.

  METHOD release_once.

    mo_source->release( EXPORTING order    = `1000102`
                        IMPORTING messages = DATA(lt_message)
                                  is_error = DATA(lv_error) ).
    cl_abap_unit_assert=>assert_false( lv_error ).
    cl_abap_unit_assert=>assert_not_initial( lt_message ).

    mo_source->order_read( EXPORTING order  = `1000102`
                           IMPORTING header = DATA(ls_order) ).
    cl_abap_unit_assert=>assert_true( ls_order-released ).
    cl_abap_unit_assert=>assert_equals( exp = `REL`
                                        act = ls_order-status ).

    " a second time is refused
    mo_source->release( EXPORTING order    = `1000102`
                        IMPORTING is_error = lv_error ).
    cl_abap_unit_assert=>assert_true( lv_error ).

  ENDMETHOD.

  METHOD missing_parts.

    mo_source->availability_check( EXPORTING order    = `1000102`
                                   IMPORTING messages = DATA(lt_message)
                                             is_error = DATA(lv_error) ).
    " missing parts are what the check found, not a failure of it
    cl_abap_unit_assert=>assert_false( lv_error ).
    cl_abap_unit_assert=>assert_equals( exp = 1
                                        act = lines( lt_message ) ).
    mo_source->order_read( EXPORTING order  = `1000102`
                           IMPORTING header = DATA(ls_order) ).
    cl_abap_unit_assert=>assert_equals( exp = zcerp_if_pp_ord_source=>c_avail-missing
                                        act = ls_order-availability ).
    cl_abap_unit_assert=>assert_equals( exp = `CRTD MSPT`
                                        act = ls_order-status ).

    mo_source->availability_check( EXPORTING order = `1000104` ).
    mo_source->order_read( EXPORTING order  = `1000104`
                           IMPORTING header = ls_order ).
    cl_abap_unit_assert=>assert_equals( exp = zcerp_if_pp_ord_source=>c_avail-ok
                                        act = ls_order-availability ).

  ENDMETHOD.

  METHOD complete_released.

    " only a released order can be completed
    mo_source->complete( EXPORTING order    = `1000102`
                         IMPORTING is_error = DATA(lv_error) ).
    cl_abap_unit_assert=>assert_true( lv_error ).

    mo_source->complete( EXPORTING order    = `1000104`
                         IMPORTING is_error = lv_error ).
    cl_abap_unit_assert=>assert_false( lv_error ).
    DATA(lt_open) = read( VALUE #( plant  = eq( `1000` )
                                   status = zcerp_if_pp_ord_source=>c_status-open ) ).
    cl_abap_unit_assert=>assert_false( xsdbool( line_exists( lt_open[ order = `1000104` ] ) ) ).

    " and nothing is released after that
    mo_source->release( EXPORTING order    = `1000104`
                        IMPORTING is_error = lv_error ).
    cl_abap_unit_assert=>assert_true( lv_error ).

  ENDMETHOD.

ENDCLASS.
