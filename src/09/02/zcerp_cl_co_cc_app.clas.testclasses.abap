" What the plan and actual of a cost center makes of its lines, under ABAP
" Unit. The screen itself is run on the test backend, not here.

CLASS ltcl_app DEFINITION FINAL FOR TESTING RISK LEVEL HARMLESS DURATION SHORT.

  PRIVATE SECTION.

    METHODS figures        FOR TESTING RAISING cx_static_check.
    METHODS no_actual      FOR TESTING RAISING cx_static_check.
    METHODS bridge         FOR TESTING RAISING cx_static_check.
    METHODS bridge_rest    FOR TESTING RAISING cx_static_check.
    METHODS months         FOR TESTING RAISING cx_static_check.
    METHODS grid_roundtrip FOR TESTING RAISING cx_static_check.
    METHODS grid_columns   FOR TESTING RAISING cx_static_check.

    "! Twelve amounts: value in each of the first periods, 0 after them
    METHODS amounts
      IMPORTING
        value         TYPE i
        periods       TYPE i DEFAULT 12
      RETURNING
        VALUE(result) TYPE zcerp_if_co_cc_source=>ty_t_amount.

    "! Two primary cost elements and an allocation, actual up to March
    METHODS sample
      RETURNING
        VALUE(result) TYPE zcerp_if_co_cc_source=>ty_t_line.

ENDCLASS.


CLASS ltcl_app IMPLEMENTATION.

  METHOD amounts.

    DO 12 TIMES.
      INSERT CONV zcerp_if_co_cc_source=>ty_amount( COND i( WHEN sy-index <= periods THEN value ELSE 0 ) )
             INTO TABLE result.
    ENDDO.

  ENDMETHOD.

  METHOD sample.

    result = VALUE #( ( cost_element = `420000` text = `Wages` primary = abap_true
                        plan = amounts( 1000 ) actual = amounts( value = 1100 periods = 3 ) )
                      ( cost_element = `471000` text = `Energy` primary = abap_true
                        plan = amounts( 500 ) actual = amounts( value = 350 periods = 3 ) )
                      ( cost_element = `940000` text = `Alloc. IT hours` primary = abap_false
                        plan = amounts( 0 ) actual = amounts( value = 100 periods = 2 ) ) ).

  ENDMETHOD.

  METHOD figures.

    DATA(ls_figures) = zcerp_cl_co_cc_app=>figures_of( sample( ) ).

    cl_abap_unit_assert=>assert_equals( exp = 3
                                        act = ls_figures-upto ).
    " January to March
    cl_abap_unit_assert=>assert_equals( exp = CONV zcerp_cl_co_cc_app=>ty_amount( 4500 )
                                        act = ls_figures-plan ).
    cl_abap_unit_assert=>assert_equals( exp = CONV zcerp_cl_co_cc_app=>ty_amount( 4550 )
                                        act = ls_figures-actual ).
    cl_abap_unit_assert=>assert_equals( exp = CONV zcerp_cl_co_cc_app=>ty_amount( 50 )
                                        act = ls_figures-dev ).
    cl_abap_unit_assert=>assert_equals( exp = CONV zcerp_cl_co_cc_app=>ty_s_figures-dev_pc( '1.1' )
                                        act = ls_figures-dev_pc ).
    cl_abap_unit_assert=>assert_equals( exp = CONV zcerp_cl_co_cc_app=>ty_amount( 18000 )
                                        act = ls_figures-year ).

  ENDMETHOD.

  METHOD no_actual.

    DATA(ls_figures) = zcerp_cl_co_cc_app=>figures_of(
        VALUE #( ( cost_element = `420000` primary = abap_true plan = amounts( 1000 ) actual = amounts( 0 ) ) ) ).

    cl_abap_unit_assert=>assert_equals( exp = 0
                                        act = ls_figures-upto ).
    cl_abap_unit_assert=>assert_initial( ls_figures-plan ).
    cl_abap_unit_assert=>assert_initial( ls_figures-dev_pc ).

  ENDMETHOD.

  METHOD bridge.

    DATA(ls_chart) = zcerp_cl_co_cc_app=>bridge_chart( lines = sample( )
                                                       upto  = 3 ).

    " plan, three variances, actual - the largest first
    cl_abap_unit_assert=>assert_equals(
        exp = VALUE string_table( ( `Plan Jan-Mar` ) ( `Energy` ) ( `Wages` ) ( `Alloc. IT hours` ) ( `Actual Jan-Mar` ) )
        act = ls_chart-data-labels ).
    " the axis starts below the lowest running total, in tens of thousands
    cl_abap_unit_assert=>assert_equals( exp = `0`
                                        act = condense( ls_chart-options-scales-y-min ) ).

  ENDMETHOD.

  METHOD bridge_rest.

    DATA lt_line TYPE zcerp_if_co_cc_source=>ty_t_line.

    DO 9 TIMES.
      INSERT VALUE #( cost_element = |{ 400000 + sy-index }|
                      text         = |Cost element { sy-index }|
                      primary      = abap_true
                      plan         = amounts( 100 )
                      actual       = amounts( value = 100 + sy-index * 10
                                              periods = 1 ) ) INTO TABLE lt_line.
    ENDDO.

    DATA(ls_chart) = zcerp_cl_co_cc_app=>bridge_chart( lines = lt_line
                                                       upto  = 1 ).

    " plan, six cost elements, the other three together, actual
    cl_abap_unit_assert=>assert_equals( exp = 9
                                        act = lines( ls_chart-data-labels ) ).
    cl_abap_unit_assert=>assert_equals( exp = `Cost element 9`
                                        act = ls_chart-data-labels[ 2 ] ).
    cl_abap_unit_assert=>assert_equals( exp = `Others`
                                        act = ls_chart-data-labels[ 8 ] ).
    " 900 thousand planned: the axis from 810 thousand
    lt_line[ 1 ]-plan = amounts( 900000 ).
    lt_line[ 1 ]-actual = amounts( value = 900000
                                   periods = 1 ).
    ls_chart = zcerp_cl_co_cc_app=>bridge_chart( lines = lt_line
                                                 upto  = 1 ).
    cl_abap_unit_assert=>assert_equals( exp = `810`
                                        act = condense( ls_chart-options-scales-y-min ) ).

  ENDMETHOD.

  METHOD months.

    DATA(ls_chart) = zcerp_cl_co_cc_app=>months_chart( sample( ) ).

    cl_abap_unit_assert=>assert_equals( exp = 12
                                        act = lines( ls_chart-data-labels ) ).
    cl_abap_unit_assert=>assert_equals( exp = 2
                                        act = lines( ls_chart-data-datasets ) ).
    " the actual stops at March
    cl_abap_unit_assert=>assert_equals( exp = 3
                                        act = lines( ls_chart-data-datasets[ 2 ]-data ) ).

  ENDMETHOD.

  METHOD grid_roundtrip.

    DATA(lt_row) = zcerp_cl_co_cc_app=>rows_of( sample( ) ).

    " only the primary cost elements are planned here
    cl_abap_unit_assert=>assert_equals( exp = 2
                                        act = lines( lt_row ) ).
    cl_abap_unit_assert=>assert_equals( exp = CONV zcerp_cl_co_cc_app=>ty_amount( 12000 )
                                        act = lt_row[ 1 ]-total ).

    lt_row[ 2 ]-m12 = 900.
    DATA(lt_line) = zcerp_cl_co_cc_app=>lines_with_rows( lines = sample( )
                                                        rows  = lt_row ).
    cl_abap_unit_assert=>assert_equals( exp = CONV zcerp_cl_co_cc_app=>ty_amount( 900 )
                                        act = lt_line[ 2 ]-plan[ 12 ] ).
    cl_abap_unit_assert=>assert_equals( exp = CONV zcerp_cl_co_cc_app=>ty_amount( 500 )
                                        act = lt_line[ 2 ]-plan[ 11 ] ).
    " the allocation keeps what it had
    DATA(lt_sample) = sample( ).
    cl_abap_unit_assert=>assert_equals( exp = lt_sample[ 3 ]
                                        act = lt_line[ 3 ] ).

  ENDMETHOD.

  METHOD grid_columns.

    DATA(lt_column) = zcerp_cl_co_cc_app=>columns( ).

    cl_abap_unit_assert=>assert_equals( exp = 15
                                        act = lines( lt_column ) ).
    cl_abap_unit_assert=>assert_equals( exp = `M01,M02,M03,M04,M05,M06,M07,M08,M09,M10,M11,M12`
                                        act = lt_column[ 15 ]-sum_of ).
    cl_abap_unit_assert=>assert_true( lt_column[ 3 ]-editable ).

  ENDMETHOD.

ENDCLASS.
