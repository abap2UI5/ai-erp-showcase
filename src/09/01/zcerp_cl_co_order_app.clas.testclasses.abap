" What the internal orders make of their figures, under ABAP Unit. The
" screen itself is run on the test backend, not here.

CLASS ltcl_app DEFINITION FINAL FOR TESTING RISK LEVEL HARMLESS DURATION SHORT.

  PRIVATE SECTION.

    METHODS figures        FOR TESTING RAISING cx_static_check.
    METHODS states         FOR TESTING RAISING cx_static_check.
    METHODS tasks          FOR TESTING RAISING cx_static_check.
    METHODS tasks_planned  FOR TESTING RAISING cx_static_check.
    METHODS links          FOR TESTING RAISING cx_static_check.
    METHODS task_order     FOR TESTING RAISING cx_static_check.
    METHODS burn           FOR TESTING RAISING cx_static_check.
    METHODS funnel         FOR TESTING RAISING cx_static_check.
    METHODS rows_newest    FOR TESTING RAISING cx_static_check.

    "! A released order in the middle of its work, and one only applied for
    METHODS sample
      RETURNING
        VALUE(result) TYPE zcerp_if_co_order_source=>ty_t_order.

ENDCLASS.


CLASS ltcl_app IMPLEMENTATION.

  METHOD sample.

    result = VALUE #( ( order = `400102` text = `Conversion` entered = '20260301' release_plan = '20260401'
                        release = '20260407' work_begin = '20260415' work_end = '20261130'
                        completion_plan = '20261215' close_plan = '20270131'
                        budget = 1000 plan = 900 actual = 600 commitment = 350 )
                      ( order = `400105` text = `Training` entered = '20261120' release_plan = '20261215'
                        work_begin = '20270101' work_end = '20270630' completion_plan = '20270630'
                        close_plan = '20270731' budget = 500 ) ).

  ENDMETHOD.

  METHOD figures.

    DATA(ls_figures) = zcerp_cl_co_order_app=>figures_of( sample( ) ).

    cl_abap_unit_assert=>assert_equals( exp = CONV zcerp_cl_co_order_app=>ty_amount( 1500 )
                                        act = ls_figures-budget ).
    cl_abap_unit_assert=>assert_equals( exp = CONV zcerp_cl_co_order_app=>ty_amount( 550 )
                                        act = ls_figures-available ).

  ENDMETHOD.

  METHOD states.

    DATA(ls_order) = VALUE zcerp_if_co_order_source=>ty_s_order( budget = 1000 actual = 600 commitment = 350 ).
    cl_abap_unit_assert=>assert_equals( exp = z2ui5_cl_cci_proj_gantt=>cs_state-warning
                                        act = zcerp_cl_co_order_app=>state_of( ls_order ) ).
    ls_order-commitment = 450.
    cl_abap_unit_assert=>assert_equals( exp = z2ui5_cl_cci_proj_gantt=>cs_state-error
                                        act = zcerp_cl_co_order_app=>state_of( ls_order ) ).
    ls_order-commitment = 0.
    cl_abap_unit_assert=>assert_equals( exp = z2ui5_cl_cci_proj_gantt=>cs_state-success
                                        act = zcerp_cl_co_order_app=>state_of( ls_order ) ).

  ENDMETHOD.

  METHOD tasks.

    DATA(lt_task) = zcerp_cl_co_order_app=>tasks_of( orders = sample( )
                                                     opened = `400102` ).

    " a summary and five steps per order
    cl_abap_unit_assert=>assert_equals( exp = 12
                                        act = lines( lt_task ) ).
    DATA(ls_project) = lt_task[ id = `400102` ].
    cl_abap_unit_assert=>assert_equals( exp = abap_false
                                        act = ls_project-closed ).
    cl_abap_unit_assert=>assert_equals( exp = 60
                                        act = ls_project-progress ).
    DATA(ls_release) = lt_task[ id = `400102-2` ].
    cl_abap_unit_assert=>assert_equals( exp = `2026-04-07`
                                        act = ls_release-start ).
    cl_abap_unit_assert=>assert_equals( exp = `Release`
                                        act = ls_release-text ).
    DATA(ls_work) = lt_task[ id = `400102-3` ].
    cl_abap_unit_assert=>assert_equals( exp = `2026-04-15`
                                        act = ls_work-start ).
    cl_abap_unit_assert=>assert_equals( exp = `2026-11-30`
                                        act = ls_work-end ).
    cl_abap_unit_assert=>assert_equals( exp = z2ui5_cl_cci_proj_gantt=>cs_state-warning
                                        act = ls_work-state ).

  ENDMETHOD.

  METHOD tasks_planned.

    " not released yet: the planned dates, said so
    DATA(lt_task) = zcerp_cl_co_order_app=>tasks_of( sample( ) ).

    cl_abap_unit_assert=>assert_equals( exp = abap_true
                                        act = lt_task[ id = `400105` ]-closed ).
    DATA(ls_release) = lt_task[ id = `400105-2` ].
    cl_abap_unit_assert=>assert_equals( exp = `2026-12-15`
                                        act = ls_release-start ).
    cl_abap_unit_assert=>assert_equals( exp = `Release (planned)`
                                        act = ls_release-text ).

  ENDMETHOD.

  METHOD links.

    DATA(lt_link) = zcerp_cl_co_order_app=>links_of( sample( ) ).

    cl_abap_unit_assert=>assert_equals( exp = 8
                                        act = lines( lt_link ) ).
    DATA(ls_first) = lt_link[ 1 ].
    cl_abap_unit_assert=>assert_equals( exp = `400102-1`
                                        act = ls_first-source ).
    cl_abap_unit_assert=>assert_equals( exp = `400102-2`
                                        act = ls_first-target ).

  ENDMETHOD.

  METHOD task_order.

    cl_abap_unit_assert=>assert_equals( exp = `400102`
                                        act = zcerp_cl_co_order_app=>order_of_task( `400102-3` ) ).
    cl_abap_unit_assert=>assert_equals( exp = `400102`
                                        act = zcerp_cl_co_order_app=>order_of_task( `400102` ) ).

  ENDMETHOD.

  METHOD burn.

    DATA(ls_order) = VALUE zcerp_if_co_order_source=>ty_s_order( work_begin = '20260101' work_end = '20260110'
                                                                 budget = 1000 ).
    DATA(ls_chart) = zcerp_cl_co_order_app=>burn_chart(
        order = ls_order
        costs = VALUE #( ( date = '20260103' value = 100 )
                         ( date = '20260103' value = 50 )
                         ( date = '20260105' value = 300 commitment = abap_true )
                         ( date = '20260106' value = 200 ) ) ).

    cl_abap_unit_assert=>assert_equals( exp = 10
                                        act = lines( ls_chart-data-labels ) ).
    DATA(ls_rest) = ls_chart-data-datasets[ 2 ].
    cl_abap_unit_assert=>assert_equals( exp = `Remaining budget`
                                        act = ls_rest-label ).
    " up to the last day with costs; a commitment is no cost
    cl_abap_unit_assert=>assert_equals( exp = 6
                                        act = lines( ls_rest-data ) ).
    cl_abap_unit_assert=>assert_equals( exp = 850
                                        act = CONV i( ls_rest-data[ 3 ] ) ).
    cl_abap_unit_assert=>assert_equals( exp = 650
                                        act = CONV i( ls_rest-data[ 6 ] ) ).

  ENDMETHOD.

  METHOD funnel.

    DATA(lt_order) = sample( ).
    DATA(ls_chart) = zcerp_cl_co_order_app=>funnel_chart( lt_order[ 1 ] ).

    DATA(lt_label) = ls_chart-data-labels.
    cl_abap_unit_assert=>assert_equals( exp = 4
                                        act = lines( lt_label ) ).
    cl_abap_unit_assert=>assert_char_cp( exp = `Budget*`
                                         act = lt_label[ 1 ] ).

  ENDMETHOD.

  METHOD rows_newest.

    DATA(lt_row) = zcerp_cl_co_order_app=>cost_rows( VALUE #( ( date = '20260103' value = 100 cost_element = `417000` )
                                                             ( date = '20260105' value = 300 commitment = abap_true ) ) ).

    cl_abap_unit_assert=>assert_equals( exp = `05.01.2026`
                                        act = lt_row[ 1 ]-date ).
    cl_abap_unit_assert=>assert_equals( exp = `Commitment`
                                        act = lt_row[ 1 ]-kind ).
    cl_abap_unit_assert=>assert_equals( exp = `417000`
                                        act = lt_row[ 2 ]-element ).

  ENDMETHOD.

ENDCLASS.
