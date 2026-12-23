" What the stock monitor computes from stock and movements, under ABAP
" Unit. The screen itself is run on the test backend, not here.

CLASS ltcl_app DEFINITION FINAL FOR TESTING RISK LEVEL HARMLESS DURATION SHORT.

  PRIVATE SECTION.

    METHODS stock
      RETURNING
        VALUE(result) TYPE zcerp_if_im_mon_source=>ty_t_stock.
    METHODS movements
      RETURNING
        VALUE(result) TYPE zcerp_if_im_mon_source=>ty_t_movement.

    METHODS kpis        FOR TESTING RAISING cx_static_check.
    METHODS stock_rows  FOR TESTING RAISING cx_static_check.
    METHODS move_rows   FOR TESTING RAISING cx_static_check.
    METHODS chart_value FOR TESTING RAISING cx_static_check.
    METHODS chart_flow  FOR TESTING RAISING cx_static_check.
    METHODS no_stock    FOR TESTING RAISING cx_static_check.

ENDCLASS.


CLASS ltcl_app IMPLEMENTATION.

  METHOD stock.

    result = VALUE #(
      ( material = `P-100` unrestricted = 120 inspection = 10 unit = `PC` price = 185 currency = `EUR` )
      ( material = `C-200` batch = `B1` unrestricted = 100 unit = `KG` price = '8.4' currency = `EUR` )
      ( material = `C-200` batch = `B2` blocked = 10 unit = `KG` price = '8.4' currency = `EUR` )
      ( material = `Z-000` unit = `PC` ) ).

  ENDMETHOD.

  METHOD movements.

    DATA(lv_day) = CONV d( '20261201' ).
    result = VALUE #(
      ( document = `1` posting_date = lv_day material = `P-100` quantity = 5 unit = `PC`
        direction = zcerp_if_im_mon_source=>cs_direction-in movement_type = `501` movement_text = `WE` )
      ( document = `2` posting_date = lv_day material = `P-100` quantity = 2 unit = `PC` entry_time = '093000'
        direction = zcerp_if_im_mon_source=>cs_direction-out movement_type = `201` )
      ( document = `3` posting_date = CONV d( lv_day + 2 ) material = `C-200` quantity = 1 unit = `KG`
        direction = zcerp_if_im_mon_source=>cs_direction-out )
      ( document = `4` posting_date = CONV d( lv_day + 2 ) material = `C-200` quantity = 1 unit = `KG`
        direction = zcerp_if_im_mon_source=>cs_direction-stock_type ) ).

  ENDMETHOD.

  METHOD kpis.

    DATA(ls_kpi) = zcerp_cl_im_mon_app=>kpis_compute( stock     = stock( )
                                                      movements = movements( ) ).
    " Z-000 has no stock
    cl_abap_unit_assert=>assert_equals( exp = 2
                                        act = ls_kpi-materials ).
    cl_abap_unit_assert=>assert_equals( exp = '24974.00'
                                        act = ls_kpi-value ).
    cl_abap_unit_assert=>assert_equals( exp = '1850.00'
                                        act = ls_kpi-inspection ).
    cl_abap_unit_assert=>assert_equals( exp = '84.00'
                                        act = ls_kpi-blocked ).
    cl_abap_unit_assert=>assert_equals( exp = `EUR`
                                        act = ls_kpi-currency ).
    cl_abap_unit_assert=>assert_equals( exp = 1
                                        act = ls_kpi-receipts ).
    cl_abap_unit_assert=>assert_equals( exp = 2
                                        act = ls_kpi-issues ).
    cl_abap_unit_assert=>assert_equals( exp = 1
                                        act = ls_kpi-stock_types ).

  ENDMETHOD.

  METHOD stock_rows.

    DATA(lt_row) = zcerp_cl_im_mon_app=>stock_rows( stock( ) ).
    cl_abap_unit_assert=>assert_equals( exp = 4
                                        act = lines( lt_row ) ).
    " the largest value first
    cl_abap_unit_assert=>assert_equals( exp = `P-100`
                                        act = lt_row[ 1 ]-material ).
    cl_abap_unit_assert=>assert_equals( exp = '24050.00'
                                        act = lt_row[ 1 ]-value ).
    cl_abap_unit_assert=>assert_equals( exp = `B1`
                                        act = lt_row[ 2 ]-batch ).

  ENDMETHOD.

  METHOD move_rows.

    DATA(lt_row) = zcerp_cl_im_mon_app=>move_rows( movements( ) ).
    cl_abap_unit_assert=>assert_equals( exp = `Success`
                                        act = lt_row[ 1 ]-quantity-state ).
    cl_abap_unit_assert=>assert_char_cp( act = lt_row[ 1 ]-quantity-number
                                         exp = `+5*` ).
    cl_abap_unit_assert=>assert_equals( exp = `501 WE`
                                        act = lt_row[ 1 ]-movement ).
    cl_abap_unit_assert=>assert_equals( exp = `01.12.2026 09:30`
                                        act = lt_row[ 2 ]-posted ).
    cl_abap_unit_assert=>assert_char_cp( act = lt_row[ 2 ]-quantity-number
                                         exp = `-2*` ).
    cl_abap_unit_assert=>assert_equals( exp = `None`
                                        act = lt_row[ 4 ]-quantity-state ).

  ENDMETHOD.

  METHOD chart_value.

    DATA(ls_chart) = zcerp_cl_im_mon_app=>chart_value( zcerp_cl_im_mon_app=>stock_rows( stock( ) ) ).
    cl_abap_unit_assert=>assert_equals( exp = `bar`
                                        act = ls_chart-type ).
    " the batches of a material are one bar
    cl_abap_unit_assert=>assert_equals( exp = 3
                                        act = lines( ls_chart-data-labels ) ).
    cl_abap_unit_assert=>assert_equals( exp = 3
                                        act = lines( ls_chart-data-datasets ) ).

    DATA(ls_abc) = zcerp_cl_im_mon_app=>chart_abc( zcerp_cl_im_mon_app=>stock_rows( stock( ) ) ).
    " what has no value is left out
    cl_abap_unit_assert=>assert_equals( exp = 2
                                        act = lines( ls_abc-data-labels ) ).

  ENDMETHOD.

  METHOD chart_flow.

    DATA(ls_chart) = zcerp_cl_im_mon_app=>chart_flow( movements = movements( )
                                                      date_from = '20261201'
                                                      date_to   = '20261207' ).
    cl_abap_unit_assert=>assert_equals( exp = 7
                                        act = lines( ls_chart-data-labels ) ).
    cl_abap_unit_assert=>assert_equals( exp = `01.12.`
                                        act = ls_chart-data-labels[ 1 ] ).
    cl_abap_unit_assert=>assert_equals( exp = 2
                                        act = lines( ls_chart-data-datasets ) ).

  ENDMETHOD.

  METHOD no_stock.

    cl_abap_unit_assert=>assert_initial( zcerp_cl_im_mon_app=>chart_value( VALUE #( ) ) ).
    cl_abap_unit_assert=>assert_initial( zcerp_cl_im_mon_app=>chart_abc( VALUE #( ) ) ).
    DATA(ls_kpi) = zcerp_cl_im_mon_app=>kpis_compute( stock     = VALUE #( )
                                                      movements = VALUE #( ) ).
    cl_abap_unit_assert=>assert_initial( ls_kpi ).

  ENDMETHOD.

ENDCLASS.
