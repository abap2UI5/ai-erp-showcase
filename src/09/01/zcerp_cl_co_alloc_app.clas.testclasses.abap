" What the activity allocation makes of its lines, under ABAP Unit. The
" screen itself is run on the test backend, not here.

CLASS ltcl_app DEFINITION FINAL FOR TESTING RISK LEVEL HARMLESS DURATION SHORT.

  PRIVATE SECTION.

    METHODS empty_rows_skipped FOR TESTING RAISING cx_static_check.
    METHODS valued             FOR TESTING RAISING cx_static_check.
    METHODS unknown_not_valued FOR TESTING RAISING cx_static_check.
    METHODS flow_summed        FOR TESTING RAISING cx_static_check.
    METHODS no_flow            FOR TESTING RAISING cx_static_check.
    METHODS messages_ordered   FOR TESTING RAISING cx_static_check.
    METHODS column_options     FOR TESTING RAISING cx_static_check.

    "! An IT service center that sends hours, a production cost center
    METHODS activities
      RETURNING
        VALUE(result) TYPE zcerp_if_co_alloc_source=>ty_t_activity.

ENDCLASS.


CLASS ltcl_app IMPLEMENTATION.

  METHOD activities.

    result = VALUE #( ( cost_center = `4500` activity_type = `ITSTD` unit = `H`   price = 85 price_unit = 1 )
                      ( cost_center = `4600` activity_type = `POWER` unit = `KWH` price = 21 price_unit = 100 ) ).

  ENDMETHOD.

  METHOD empty_rows_skipped.

    DATA(lt_item) = zcerp_cl_co_alloc_app=>items_of( VALUE #( ( )
                                                              ( sender = ` 4500 ` activity_type = `itstd` quantity = 2
                                                                rec_cost_center = `4100` )
                                                              ( text = `text only` ) ) ).

    " a text alone is no line either
    cl_abap_unit_assert=>assert_equals( exp = 1
                                        act = lines( lt_item ) ).
    cl_abap_unit_assert=>assert_equals( exp = `4500`
                                        act = lt_item[ 1 ]-sender ).
    cl_abap_unit_assert=>assert_equals( exp = `ITSTD`
                                        act = lt_item[ 1 ]-activity_type ).

  ENDMETHOD.

  METHOD valued.

    DATA(lt_row) = zcerp_cl_co_alloc_app=>rows_valued(
        rows       = VALUE #( ( sender = `4500` activity_type = `ITSTD` quantity = 42 )
                              ( sender = `4600` activity_type = `power` quantity = 58000 ) )
        activities = activities( ) ).

    cl_abap_unit_assert=>assert_equals( exp = CONV zcerp_cl_co_alloc_app=>ty_amount( 3570 )
                                        act = lt_row[ 1 ]-value ).
    cl_abap_unit_assert=>assert_equals( exp = `H`
                                        act = lt_row[ 1 ]-unit ).
    " 58000 kWh at 21 EUR per 100 kWh
    cl_abap_unit_assert=>assert_equals( exp = CONV zcerp_cl_co_alloc_app=>ty_amount( 12180 )
                                        act = lt_row[ 2 ]-value ).

  ENDMETHOD.

  METHOD unknown_not_valued.

    " the activity type is not sent by that cost center - no value, no unit
    DATA(lt_row) = zcerp_cl_co_alloc_app=>rows_valued(
        rows       = VALUE #( ( sender = `4600` activity_type = `ITSTD` quantity = 5 unit = `H` value = 1 ) )
        activities = activities( ) ).

    cl_abap_unit_assert=>assert_initial( lt_row[ 1 ]-value ).
    cl_abap_unit_assert=>assert_initial( lt_row[ 1 ]-unit ).

  ENDMETHOD.

  METHOD flow_summed.

    DATA(ls_chart) = zcerp_cl_co_alloc_app=>flow_chart(
        rows         = VALUE #( ( sender = `4500` rec_cost_center = `4100` value = 100 )
                                ( sender = `4500` rec_cost_center = `4100` value = 50 )
                                ( sender = `4500` rec_order = `400103` value = 300 )
                                ( sender = `4500` value = 70 ) )
        cost_centers = VALUE #( ( cost_center = `4100` text = `Production` )
                                ( cost_center = `4500` text = `IT service` ) )
        orders       = VALUE #( ( order = `400103` text = `Shift planning` ) ) ).

    DATA(lt_flow) = ls_chart-data-datasets[ 1 ]-data_flow.
    cl_abap_unit_assert=>assert_equals( exp = 2
                                        act = lines( lt_flow ) ).
    " the bigger flow first
    DATA(ls_first) = lt_flow[ 1 ].
    cl_abap_unit_assert=>assert_equals( exp = `4500 IT service`
                                        act = ls_first-from ).
    cl_abap_unit_assert=>assert_equals( exp = `→ Order 400103 Shift planning`
                                        act = ls_first-to ).
    DATA(ls_second) = lt_flow[ 2 ].
    cl_abap_unit_assert=>assert_equals( exp = `→ 4100 Production`
                                        act = ls_second-to ).
    cl_abap_unit_assert=>assert_equals( exp = 150
                                        act = CONV i( ls_second-flow ) ).

  ENDMETHOD.

  METHOD no_flow.

    DATA(ls_chart) = zcerp_cl_co_alloc_app=>flow_chart( rows         = VALUE #( ( sender = `4500` ) )
                                                        cost_centers = VALUE #( )
                                                        orders       = VALUE #( ) ).

    cl_abap_unit_assert=>assert_initial( ls_chart-data-datasets ).

  ENDMETHOD.

  METHOD messages_ordered.

    DATA(lt_message) = zcerp_cl_co_alloc_app=>messages_of( VALUE #( ( text = `ok`      type = `S` )
                                                                    ( text = `caution` type = `W` )
                                                                    ( text = `wrong`   type = `E` ) ) ).

    cl_abap_unit_assert=>assert_equals( exp = 3
                                        act = lines( lt_message ) ).
    cl_abap_unit_assert=>assert_equals( exp = `wrong`
                                        act = lt_message[ 1 ]-text ).
    cl_abap_unit_assert=>assert_equals( exp = `Error`
                                        act = lt_message[ 1 ]-type ).
    cl_abap_unit_assert=>assert_equals( exp = `caution`
                                        act = lt_message[ 2 ]-text ).
    cl_abap_unit_assert=>assert_equals( exp = `ok`
                                        act = lt_message[ 3 ]-text ).

  ENDMETHOD.

  METHOD column_options.

    DATA(lt_column) = zcerp_cl_co_alloc_app=>columns(
        cost_centers = VALUE #( ( cost_center = `4100` ) ( cost_center = `4500` ) )
        activities   = VALUE #( ( cost_center = `4500` activity_type = `ITSTD` )
                                ( cost_center = `4500` activity_type = `ITPRJ` )
                                ( cost_center = `4600` activity_type = `POWER` ) )
        orders       = VALUE #( ( order = `400101` ) ) ).

    cl_abap_unit_assert=>assert_equals( exp = `4500,4600`
                                        act = lt_column[ field = `SENDER` ]-options ).
    cl_abap_unit_assert=>assert_equals( exp = `ITSTD,ITPRJ,POWER`
                                        act = lt_column[ field = `ACTIVITY_TYPE` ]-options ).
    cl_abap_unit_assert=>assert_equals( exp = `4100,4500`
                                        act = lt_column[ field = `REC_COST_CENTER` ]-options ).
    cl_abap_unit_assert=>assert_equals( exp = `400101`
                                        act = lt_column[ field = `REC_ORDER` ]-options ).

  ENDMETHOD.

ENDCLASS.
