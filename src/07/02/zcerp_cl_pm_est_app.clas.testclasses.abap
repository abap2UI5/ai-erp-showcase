" What the app to estimate counter readings makes of its counters, under
" ABAP Unit: the rows of the table and the chart of the history with the
" estimate. The screen itself is run on the test backend, not here.

CLASS ltcl_app DEFINITION FINAL FOR TESTING RISK LEVEL HARMLESS DURATION SHORT.

  PRIVATE SECTION.

    METHODS item
      RETURNING
        VALUE(result) TYPE zcerp_cl_pm_est_app=>ty_s_item.

    METHODS rows_of_items  FOR TESTING RAISING cx_static_check.
    METHODS chart_of_item  FOR TESTING RAISING cx_static_check.

ENDCLASS.


CLASS ltcl_app IMPLEMENTATION.

  METHOD item.

    result-s_counter = VALUE #( point = `9` text = `Operating hours` equipment = `10000101` equipment_text = `Centrifugal pump P-101`
                                unit = `H` unit_text = `h` last_date = '20261103' last_value = 32420 ).
    result-t_reading = VALUE #( ( date = '20261103' value = 32420 )
                                ( date = '20261013' value = 32000 )
                                ( date = '20261020' value = 32140 )
                                ( date = '20261027' value = 32280 ) ).
    result-s_estimate = zcerp_cl_pm_est_calc=>estimate( readings = result-t_reading
                                                        date     = '20261204' ).

  ENDMETHOD.

  METHOD rows_of_items.

    DATA(ls_item) = item( ).
    DATA(lt_row) = zcerp_cl_pm_est_app=>rows_map(
        VALUE #( ( ls_item )
                 ( s_counter  = VALUE #( point = `11` text = `Belt running distance` unit_text = `km` )
                   s_estimate = VALUE #( reason = `Too few readings for a history` ) ) ) ).

    cl_abap_unit_assert=>assert_equals( exp = 2
                                        act = lines( lt_row ) ).
    DATA(ls_row) = lt_row[ point = `9` ].
    cl_abap_unit_assert=>assert_true( ls_row-possible ).
    cl_abap_unit_assert=>assert_true( ls_row-selected ).
    cl_abap_unit_assert=>assert_equals( exp = `33040`
                                        act = ls_row-estimate ).
    cl_abap_unit_assert=>assert_equals( exp = `20 h`
                                        act = ls_row-per_day ).
    cl_abap_unit_assert=>assert_equals( exp = `31`
                                        act = ls_row-days ).
    cl_abap_unit_assert=>assert_equals( exp = `Centrifugal pump P-101 10000101`
                                        act = ls_row-equipment ).
    cl_abap_unit_assert=>assert_equals( exp = `4 readings 13.10.2026 to 03.11.2026`
                                        act = ls_row-base ).
    cl_abap_unit_assert=>assert_equals( exp = `+ 620 h`
                                        act = ls_row-status ).

    DATA(ls_never) = lt_row[ point = `11` ].
    cl_abap_unit_assert=>assert_false( ls_never-possible ).
    cl_abap_unit_assert=>assert_false( ls_never-selected ).
    cl_abap_unit_assert=>assert_equals( exp = `never read`
                                        act = ls_never-last ).
    cl_abap_unit_assert=>assert_equals( exp = `Warning`
                                        act = ls_never-state ).

  ENDMETHOD.

  METHOD chart_of_item.

    DATA(ls_chart) = zcerp_cl_pm_est_app=>chart_of( item = item( )
                                                    date = '20261204' ).

    cl_abap_unit_assert=>assert_equals( exp = `line`
                                        act = ls_chart-type ).
    " four readings and the key date
    cl_abap_unit_assert=>assert_equals( exp = 5
                                        act = lines( ls_chart-data-labels ) ).
    cl_abap_unit_assert=>assert_equals( exp = `04.12. estimated`
                                        act = ls_chart-data-labels[ 5 ] ).
    cl_abap_unit_assert=>assert_equals( exp = 2
                                        act = lines( ls_chart-data-datasets ) ).
    " the estimate only from the last reading on
    DATA(lt_data) = ls_chart-data-datasets[ 2 ]-data.
    cl_abap_unit_assert=>assert_equals( exp = `NaN`
                                        act = lt_data[ 1 ] ).
    cl_abap_unit_assert=>assert_equals( exp = `32420`
                                        act = lt_data[ 4 ] ).
    cl_abap_unit_assert=>assert_equals( exp = `33040`
                                        act = lt_data[ 5 ] ).

  ENDMETHOD.

ENDCLASS.
