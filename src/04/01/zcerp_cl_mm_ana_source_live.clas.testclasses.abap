" The live source of the purchasing analysis against the mock of
" business-api: the purchasing data of plant 1000.

CLASS ltcl_mock DEFINITION FINAL FOR TESTING RISK LEVEL HARMLESS DURATION SHORT.

  PRIVATE SECTION.

    DATA mo_source TYPE REF TO zcerp_if_mm_ana_source.

    METHODS setup.
    METHODS figures FOR TESTING RAISING cx_static_check.
    METHODS later   FOR TESTING RAISING cx_static_check.

ENDCLASS.


CLASS ltcl_mock IMPLEMENTATION.

  METHOD setup.

    zabaputil_cl_bus_mock=>reset( ).
    mo_source = NEW zcerp_cl_mm_ana_source_live( ).

  ENDMETHOD.

  METHOD figures.

    mo_source->figures_read( EXPORTING date_from = '19000101'
                             IMPORTING spend     = DATA(lt_spend)
                                       flow      = DATA(ls_flow)
                                       messages  = DATA(lt_message) ).

    cl_abap_unit_assert=>assert_initial( lt_message ).
    cl_abap_unit_assert=>assert_equals( exp = 7
                                        act = lines( lt_spend ) ).
    " the pumps first: three orders, 16.200 + 6.300 + 8.340 EUR
    cl_abap_unit_assert=>assert_equals( exp = `100010`
                                        act = lt_spend[ 1 ]-vendor ).
    cl_abap_unit_assert=>assert_equals( exp = 30840
                                        act = lt_spend[ 1 ]-value ).
    cl_abap_unit_assert=>assert_equals( exp = 3
                                        act = lt_spend[ 1 ]-orders ).
    " the switch cabinets second: 6 and 4 at 2.450 EUR
    cl_abap_unit_assert=>assert_equals( exp = 24500
                                        act = lt_spend[ 2 ]-value ).
    cl_abap_unit_assert=>assert_equals( exp = 19
                                        act = ls_flow-requisitions ).
    cl_abap_unit_assert=>assert_equals( exp = 13
                                        act = ls_flow-ordered ).
    cl_abap_unit_assert=>assert_equals( exp = 8
                                        act = ls_flow-received ).
    cl_abap_unit_assert=>assert_equals( exp = 7
                                        act = ls_flow-invoiced ).

  ENDMETHOD.

  METHOD later.

    " no order in the future
    DATA(lv_today) = zabaputil_cl_util_util_context=>time_get_utc_now( )-date.
    mo_source->figures_read( EXPORTING date_from = CONV d( lv_today + 1 )
                             IMPORTING spend     = DATA(lt_spend)
                                       flow      = DATA(ls_flow) ).

    cl_abap_unit_assert=>assert_initial( lt_spend ).
    cl_abap_unit_assert=>assert_initial( ls_flow-ordered ).

  ENDMETHOD.

ENDCLASS.
