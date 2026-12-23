" The live source of the internal orders against the mock of business-api:
" the sample controlling area 1000.

CLASS ltcl_mock DEFINITION FINAL FOR TESTING RISK LEVEL HARMLESS DURATION SHORT.

  PRIVATE SECTION.

    METHODS setup.

    METHODS orders        FOR TESTING RAISING cx_static_check.
    METHODS costs         FOR TESTING RAISING cx_static_check.
    METHODS cost_centers  FOR TESTING RAISING cx_static_check.
    METHODS created       FOR TESTING RAISING cx_static_check.
    METHODS testrun_only  FOR TESTING RAISING cx_static_check.
    METHODS wrong_type    FOR TESTING RAISING cx_static_check.

    METHODS source
      RETURNING
        VALUE(result) TYPE REF TO zcerp_if_co_order_source.

ENDCLASS.


CLASS ltcl_mock IMPLEMENTATION.

  METHOD setup.

    zabaputil_cl_bus_mock=>reset( ).

  ENDMETHOD.

  METHOD source.

    result = NEW zcerp_cl_co_order_source_live( ).

  ENDMETHOD.

  METHOD orders.

    source( )->orders_read( EXPORTING area     = `1000`
                            IMPORTING orders   = DATA(lt_order)
                                      messages = DATA(lt_message) ).

    cl_abap_unit_assert=>assert_initial( lt_message ).
    cl_abap_unit_assert=>assert_equals( exp = 6
                                        act = lines( lt_order ) ).
    DATA(ls_order) = lt_order[ order = `400102` ].
    cl_abap_unit_assert=>assert_equals( exp = CONV zcerp_if_co_order_source=>ty_amount( 450000 )
                                        act = ls_order-budget ).
    cl_abap_unit_assert=>assert_equals( exp = CONV zcerp_if_co_order_source=>ty_amount( 431500 )
                                        act = ls_order-actual ).
    cl_abap_unit_assert=>assert_equals( exp = CONV zcerp_if_co_order_source=>ty_amount( 35000 )
                                        act = ls_order-commitment ).
    cl_abap_unit_assert=>assert_equals( exp = `REL`
                                        act = ls_order-status ).
    cl_abap_unit_assert=>assert_equals( exp = CONV d( '20260415' )
                                        act = ls_order-work_begin ).
    cl_abap_unit_assert=>assert_equals( exp = `4400`
                                        act = ls_order-cost_center ).
    cl_abap_unit_assert=>assert_equals( exp = `CLSD`
                                        act = lt_order[ order = `400106` ]-status ).

  ENDMETHOD.

  METHOD costs.

    source( )->costs_read( EXPORTING area     = `1000`
                                     order    = `400102`
                           IMPORTING costs    = DATA(lt_cost)
                                     messages = DATA(lt_message) ).

    cl_abap_unit_assert=>assert_initial( lt_message ).
    cl_abap_unit_assert=>assert_equals( exp = CONV zcerp_if_co_order_source=>ty_amount( 431500 )
                                        act = REDUCE zcerp_if_co_order_source=>ty_amount(
                                                  INIT sum = CONV zcerp_if_co_order_source=>ty_amount( 0 )
                                                  FOR ls_cost IN lt_cost WHERE ( commitment = abap_false )
                                                  NEXT sum = sum + ls_cost-value ) ).
    cl_abap_unit_assert=>assert_equals( exp = abap_true
                                        act = xsdbool( line_exists( lt_cost[ commitment = abap_true ] ) ) ).
    " the oldest first
    cl_abap_unit_assert=>assert_equals( exp = abap_true
                                        act = xsdbool( lt_cost[ 1 ]-date <= lt_cost[ lines( lt_cost ) ]-date ) ).

  ENDMETHOD.

  METHOD cost_centers.

    source( )->cost_centers_read( EXPORTING area         = `1000`
                                  IMPORTING cost_centers = DATA(lt_center)
                                            messages     = DATA(lt_message) ).

    cl_abap_unit_assert=>assert_initial( lt_message ).
    cl_abap_unit_assert=>assert_equals( exp = 7
                                        act = lines( lt_center ) ).

  ENDMETHOD.

  METHOD created.

    source( )->create( EXPORTING area     = `1000`
                                 new      = VALUE #( order_type = `0100` text = `Test` cost_center = `4500`
                                                     work_begin = '20270101' work_end = '20270331' estimated = 5000 )
                       IMPORTING order    = DATA(lv_order)
                                 is_error = DATA(lv_error) ).

    cl_abap_unit_assert=>assert_equals( exp = abap_false
                                        act = lv_error ).
    cl_abap_unit_assert=>assert_equals( exp = `400107`
                                        act = lv_order ).
    source( )->orders_read( EXPORTING area   = `1000`
                            IMPORTING orders = DATA(lt_order) ).
    cl_abap_unit_assert=>assert_equals( exp = `CRTD`
                                        act = lt_order[ order = `400107` ]-status ).

  ENDMETHOD.

  METHOD testrun_only.

    source( )->create( EXPORTING area     = `1000`
                                 new      = VALUE #( order_type = `0600` text = `Test` )
                                 testrun  = abap_true
                       IMPORTING order    = DATA(lv_order)
                                 messages = DATA(lt_message)
                                 is_error = DATA(lv_error) ).

    cl_abap_unit_assert=>assert_equals( exp = abap_false
                                        act = lv_error ).
    cl_abap_unit_assert=>assert_initial( lv_order ).
    cl_abap_unit_assert=>assert_not_initial( lt_message ).

  ENDMETHOD.

  METHOD wrong_type.

    source( )->create( EXPORTING area     = `1000`
                                 new      = VALUE #( order_type = `9999` text = `Test` )
                       IMPORTING order    = DATA(lv_order)
                                 is_error = DATA(lv_error) ).

    cl_abap_unit_assert=>assert_equals( exp = abap_true
                                        act = lv_error ).
    cl_abap_unit_assert=>assert_initial( lv_order ).

  ENDMETHOD.

ENDCLASS.
