" What the key figures make of confirmed tasks, under ABAP Unit. The screen
" itself is run on the test backend, not here.

CLASS ltcl_app DEFINITION FINAL FOR TESTING RISK LEVEL HARMLESS DURATION SHORT.

  PRIVATE SECTION.

    METHODS figures       FOR TESTING RAISING cx_static_check.
    METHODS no_tasks      FOR TESTING RAISING cx_static_check.
    METHODS hours         FOR TESTING RAISING cx_static_check.
    METHODS charts        FOR TESTING RAISING cx_static_check.
    METHODS rows_filtered FOR TESTING RAISING cx_static_check.
    METHODS pareto        FOR TESTING RAISING cx_static_check.
    METHODS load          FOR TESTING RAISING cx_static_check.
    METHODS rows_of_cell  FOR TESTING RAISING cx_static_check.
    METHODS performance   FOR TESTING RAISING cx_static_check.

    METHODS tasks
      RETURNING
        VALUE(result) TYPE zcerp_if_ewm_kpi_source=>ty_t_task.

ENDCLASS.


CLASS ltcl_app IMPLEMENTATION.

  METHOD tasks.

    result = VALUE #( confirmed_on = '20261204'
                      ( task = `1` resource = `FS01` process_type = `3010` confirmed_hour = 8
                        from_type = `0010` to_type = `0020` wait_minutes = 10 )
                      ( task = `2` resource = `FS01` process_type = `3010` confirmed_hour = 8
                        from_type = `0010` to_type = `0020` wait_minutes = 20 )
                      ( task = `3` resource = `FS01` process_type = `2010` confirmed_hour = 9
                        from_type = `0020` to_type = `0020` wait_minutes = 30 difference = abap_true )
                      ( task = `4` resource = `RF01` process_type = `2010` confirmed_hour = 9
                        from_type = `0020` to_type = `9010` wait_minutes = 60 ) ).

  ENDMETHOD.

  METHOD figures.

    DATA(ls_figures) = zcerp_cl_ewm_kpi_app=>figures_of( tasks( ) ).

    cl_abap_unit_assert=>assert_equals( exp = 4
                                        act = ls_figures-tasks ).
    " FS01 in two hours, RF01 in one
    cl_abap_unit_assert=>assert_equals( exp = 3
                                        act = ls_figures-rsrc_hours ).
    cl_abap_unit_assert=>assert_equals( exp = CONV z2ui5_cl_cci_band=>ty_number( '1.3' )
                                        act = ls_figures-rate ).
    cl_abap_unit_assert=>assert_equals( exp = 1
                                        act = ls_figures-diff_tasks ).
    cl_abap_unit_assert=>assert_equals( exp = CONV z2ui5_cl_cci_band=>ty_number( 25 )
                                        act = ls_figures-diff_share ).
    cl_abap_unit_assert=>assert_equals( exp = 30
                                        act = ls_figures-wait_avg ).

  ENDMETHOD.

  METHOD no_tasks.

    cl_abap_unit_assert=>assert_initial( zcerp_cl_ewm_kpi_app=>figures_of( VALUE #( ) ) ).
    cl_abap_unit_assert=>assert_initial( zcerp_cl_ewm_kpi_app=>hourly_of( VALUE #( ) ) ).

  ENDMETHOD.

  METHOD hours.

    DATA(lt_hourly) = zcerp_cl_ewm_kpi_app=>hourly_of( tasks( ) ).

    cl_abap_unit_assert=>assert_equals( exp = 2
                                        act = lines( lt_hourly ) ).
    cl_abap_unit_assert=>assert_equals( exp = `04.12. 08:00`
                                        act = lt_hourly[ 1 ]-label ).
    cl_abap_unit_assert=>assert_equals( exp = CONV z2ui5_cl_cci_micro_chart=>ty_value( 2 )
                                        act = lt_hourly[ 2 ]-value ).

  ENDMETHOD.

  METHOD charts.

    DATA(ls_resource) = zcerp_cl_ewm_kpi_app=>resource_chart( tasks( ) ).
    cl_abap_unit_assert=>assert_equals( exp = VALUE string_table( ( `FS01` ) ( `RF01` ) )
                                        act = ls_resource-data-labels ).
    " a stack per process type
    cl_abap_unit_assert=>assert_equals( exp = 2
                                        act = lines( ls_resource-data-datasets ) ).

    " from 0020 to 0020 is no flow between types
    DATA(ls_flow) = zcerp_cl_ewm_kpi_app=>flow_chart( tasks( ) ).
    cl_abap_unit_assert=>assert_equals( exp = z2ui5_cl_cci_chartjs=>cs_type-sankey
                                        act = ls_flow-type ).

    DATA(ls_days) = zcerp_cl_ewm_kpi_app=>day_chart( tasks( ) ).
    cl_abap_unit_assert=>assert_equals( exp = z2ui5_cl_cci_chartjs=>cs_type-matrix
                                        act = ls_days-type ).

  ENDMETHOD.

  METHOD rows_filtered.

    cl_abap_unit_assert=>assert_equals( exp = 4
                                        act = lines( zcerp_cl_ewm_kpi_app=>rows_map( tasks( ) ) ) ).

    DATA(lt_row) = zcerp_cl_ewm_kpi_app=>rows_map( tasks    = tasks( )
                                                   resource = `RF01` ).
    cl_abap_unit_assert=>assert_equals( exp = 1
                                        act = lines( lt_row ) ).
    cl_abap_unit_assert=>assert_equals( exp = `04.12.2026 09:00`
                                        act = lt_row[ 1 ]-confirmed ).

    lt_row = zcerp_cl_ewm_kpi_app=>rows_map( tasks    = tasks( )
                                             resource = `FS01` ).
    cl_abap_unit_assert=>assert_equals( exp = `Warning`
                                        act = lt_row[ 1 ]-difference-state ).

  ENDMETHOD.

  METHOD load.

    DATA(ls_load) = zcerp_cl_ewm_kpi_app=>load_of( tasks( ) ).

    " a row per storage type the tasks came from
    cl_abap_unit_assert=>assert_equals( exp = VALUE z2ui5_cl_cci_heatmap=>ty_t_axis( ( key = `0010` ) ( key = `0020` ) )
                                        act = ls_load-rows ).
    " a column per hour from the first to the last
    cl_abap_unit_assert=>assert_equals( exp = VALUE z2ui5_cl_cci_heatmap=>ty_t_axis( ( key = `8` text = `08` )
                                                                                    ( key = `9` text = `09` ) )
                                        act = ls_load-columns ).
    cl_abap_unit_assert=>assert_equals( exp = 2
                                        act = lines( ls_load-cells ) ).
    cl_abap_unit_assert=>assert_equals( exp = CONV z2ui5_cl_cci_heatmap=>ty_value( 2 )
                                        act = ls_load-cells[ row = `0010` column = `8` ]-value ).
    cl_abap_unit_assert=>assert_equals( exp = CONV z2ui5_cl_cci_heatmap=>ty_value( 2 )
                                        act = ls_load-cells[ row = `0020` column = `9` ]-value ).

    " the hours between are columns without cells; a task without a source counts at its destination
    ls_load = zcerp_cl_ewm_kpi_app=>load_of( VALUE #( ( task = `1` from_type = `0010` confirmed_hour = 6 )
                                                      ( task = `2` to_type = `9010` confirmed_hour = 9 ) ) ).
    cl_abap_unit_assert=>assert_equals( exp = 4
                                        act = lines( ls_load-columns ) ).
    cl_abap_unit_assert=>assert_true( xsdbool( line_exists( ls_load-cells[ row = `9010` column = `9` ] ) ) ).

    cl_abap_unit_assert=>assert_initial( zcerp_cl_ewm_kpi_app=>load_of( VALUE #( ) ) ).

  ENDMETHOD.

  METHOD rows_of_cell.

    DATA(lt_row) = zcerp_cl_ewm_kpi_app=>rows_map( tasks        = tasks( )
                                                   storage_type = `0020`
                                                   hour         = `9` ).
    cl_abap_unit_assert=>assert_equals( exp = 2
                                        act = lines( lt_row ) ).

    lt_row = zcerp_cl_ewm_kpi_app=>rows_map( tasks        = tasks( )
                                             storage_type = `0010`
                                             hour         = `9` ).
    cl_abap_unit_assert=>assert_initial( lt_row ).

  ENDMETHOD.

  METHOD performance.

    " 12 tasks per resource and hour are the target
    cl_abap_unit_assert=>assert_equals( exp = CONV z2ui5_cl_cci_gauge=>ty_number( 100 )
                                        act = zcerp_cl_ewm_kpi_app=>performance_of( CONV #( zcerp_cl_ewm_kpi_app=>c_target_rate ) ) ).
    cl_abap_unit_assert=>assert_equals( exp = CONV z2ui5_cl_cci_gauge=>ty_number( '10.8' )
                                        act = zcerp_cl_ewm_kpi_app=>performance_of( CONV #( '1.3' ) ) ).

    " red up to the bound of the rate band Error, orange up to the target, green above
    DATA(lt_zone) = zcerp_cl_ewm_kpi_app=>performance_zones( ).
    cl_abap_unit_assert=>assert_equals( exp = 3
                                        act = lines( lt_zone ) ).
    cl_abap_unit_assert=>assert_equals( exp = CONV z2ui5_cl_cci_gauge=>ty_number( '66.7' )
                                        act = lt_zone[ 1 ]-high ).
    cl_abap_unit_assert=>assert_equals( exp = lt_zone[ 1 ]-high
                                        act = lt_zone[ 2 ]-low ).
    cl_abap_unit_assert=>assert_equals( exp = CONV z2ui5_cl_cci_gauge=>ty_number( zcerp_cl_ewm_kpi_app=>c_perf_max )
                                        act = lt_zone[ 3 ]-high ).

  ENDMETHOD.

  METHOD pareto.

    DATA lt_task TYPE zcerp_if_ewm_kpi_source=>ty_t_task.

    " no difference, no chart
    cl_abap_unit_assert=>assert_initial( zcerp_cl_ewm_kpi_app=>pareto_chart( VALUE #( ( task = `1` from_bin = `A` ) ) ) ).

    " bin B twice, A once - a task without a source bin counts at its destination
    lt_task = VALUE #( ( task = `1` from_bin = `A` difference = abap_true )
                       ( task = `2` from_bin = `B` difference = abap_true )
                       ( task = `3` to_bin = `B` difference = abap_true )
                       ( task = `4` from_bin = `C` ) ).
    DATA(ls_chart) = zcerp_cl_ewm_kpi_app=>pareto_chart( lt_task ).
    cl_abap_unit_assert=>assert_equals( exp = VALUE string_table( ( `B` ) ( `A` ) )
                                        act = ls_chart-data-labels ).

    " more bins than bars: the rest is one bar
    CLEAR lt_task.
    DO zcerp_cl_ewm_kpi_app=>c_pareto_bars + 3 TIMES.
      INSERT VALUE #( task = |{ sy-index }| from_bin = |BIN{ sy-index }| difference = abap_true ) INTO TABLE lt_task.
    ENDDO.
    ls_chart = zcerp_cl_ewm_kpi_app=>pareto_chart( lt_task ).
    cl_abap_unit_assert=>assert_equals( exp = zcerp_cl_ewm_kpi_app=>c_pareto_bars
                                        act = lines( ls_chart-data-labels ) ).
    cl_abap_unit_assert=>assert_true( xsdbool( line_exists( ls_chart-data-labels[ table_line = `other` ] ) ) ).

  ENDMETHOD.

ENDCLASS.
