" The ABC classes of the vendors and the two charts.

CLASS ltcl_logic DEFINITION FINAL FOR TESTING RISK LEVEL HARMLESS DURATION SHORT.

  PRIVATE SECTION.

    METHODS classes      FOR TESTING RAISING cx_static_check.
    METHODS no_spend     FOR TESTING RAISING cx_static_check.
    METHODS pareto       FOR TESTING RAISING cx_static_check.
    METHODS funnel       FOR TESTING RAISING cx_static_check.

ENDCLASS.


CLASS ltcl_logic IMPLEMENTATION.

  METHOD classes.

    DATA(lt_vendor) = zcerp_cl_mm_ana_app=>vendor_rows( VALUE #(
        ( vendor = `3` name = `C` value = 40 currency = `EUR` )
        ( vendor = `1` name = `A` value = 700 currency = `EUR` )
        ( vendor = `2` name = `B` value = 200 currency = `EUR` )
        ( vendor = `4` name = `D` value = 60 currency = `EUR` ) ) ).

    cl_abap_unit_assert=>assert_equals( exp = `1`
                                        act = lt_vendor[ 1 ]-vendor ).
    cl_abap_unit_assert=>assert_equals( exp = `A`
                                        act = lt_vendor[ 1 ]-class-text ).
    " 70 % before it: still A
    cl_abap_unit_assert=>assert_equals( exp = `A`
                                        act = lt_vendor[ 2 ]-class-text ).
    cl_abap_unit_assert=>assert_equals( exp = `B`
                                        act = lt_vendor[ 3 ]-class-text ).
    cl_abap_unit_assert=>assert_equals( exp = `C`
                                        act = lt_vendor[ 4 ]-class-text ).
    cl_abap_unit_assert=>assert_equals( exp = `70,0 %`
                                        act = lt_vendor[ 1 ]-share ).
    cl_abap_unit_assert=>assert_equals( exp = `96,0 %`
                                        act = lt_vendor[ 3 ]-cumulative ).

  ENDMETHOD.

  METHOD no_spend.

    cl_abap_unit_assert=>assert_initial( zcerp_cl_mm_ana_app=>vendor_rows( VALUE #( ) ) ).

  ENDMETHOD.

  METHOD pareto.

    DATA(ls_chart) = zcerp_cl_mm_ana_app=>pareto_chart( VALUE #(
        ( vendor = `1` name = `Supplier A` value = 700 )
        ( vendor = `2` name = `Supplier B` value = 300 ) ) ).

    cl_abap_unit_assert=>assert_equals( exp = 2
                                        act = lines( ls_chart-data-labels ) ).

  ENDMETHOD.

  METHOD funnel.

    DATA(ls_chart) = zcerp_cl_mm_ana_app=>funnel_chart( VALUE #( requisitions = 19
                                                                 ordered      = 13
                                                                 received     = 8
                                                                 invoiced     = 7 ) ).

    cl_abap_unit_assert=>assert_equals( exp = 4
                                        act = lines( ls_chart-data-labels ) ).

  ENDMETHOD.

ENDCLASS.
