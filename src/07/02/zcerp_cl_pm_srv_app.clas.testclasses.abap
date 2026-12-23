" What the service order app makes of the items and service orders of a
" sales order, under ABAP Unit: the rows of the table, the checks before
" saving, the status texts. The screen itself is run on the test backend,
" not here.

CLASS ltcl_app DEFINITION FINAL FOR TESTING RISK LEVEL HARMLESS DURATION SHORT.

  PRIVATE SECTION.

    METHODS rows_of_items FOR TESTING RAISING cx_static_check.
    METHODS checks        FOR TESTING RAISING cx_static_check.
    METHODS status_texts  FOR TESTING RAISING cx_static_check.

ENDCLASS.


CLASS ltcl_app IMPLEMENTATION.

  METHOD rows_of_items.

    DATA(lt_row) = zcerp_cl_pm_srv_app=>rows_map(
        items    = VALUE #( ( item = `10` material = `P-109` text = `Pump, stainless steel` quantity = 3 unit = `PC` plant = `1000` )
                            ( item = `20` material = `V-500` text = `Valve, DN 50` quantity = 15 unit = `PC` plant = `1000` ) )
        services = VALUE #( ( service = `4000008` item = `10` text = `Assembly P-109` equipment = `10000103`
                              start = '20261210' finish = '20261211' status = `REL` ) )
        date     = '20261204' ).

    cl_abap_unit_assert=>assert_equals( exp = 2
                                        act = lines( lt_row ) ).
    " the item with its service order
    cl_abap_unit_assert=>assert_equals( exp = `10/4000008`
                                        act = lt_row[ 1 ]-key ).
    cl_abap_unit_assert=>assert_equals( exp = `Released`
                                        act = lt_row[ 1 ]-status ).
    cl_abap_unit_assert=>assert_equals( exp = `20261211`
                                        act = lt_row[ 1 ]-finish ).
    cl_abap_unit_assert=>assert_equals( exp = `Update`
                                        act = lt_row[ 1 ]-action ).
    cl_abap_unit_assert=>assert_equals( exp = `3 PC`
                                        act = lt_row[ 1 ]-quantity ).
    " the item without one: proposed from the item, today
    cl_abap_unit_assert=>assert_equals( exp = `20`
                                        act = lt_row[ 2 ]-key ).
    cl_abap_unit_assert=>assert_equals( exp = `Service Valve, DN 50`
                                        act = lt_row[ 2 ]-text ).
    cl_abap_unit_assert=>assert_equals( exp = `20261204`
                                        act = lt_row[ 2 ]-start ).
    cl_abap_unit_assert=>assert_equals( exp = `Create`
                                        act = lt_row[ 2 ]-action ).
    cl_abap_unit_assert=>assert_initial( lt_row[ 2 ]-service ).

  ENDMETHOD.

  METHOD checks.

    cl_abap_unit_assert=>assert_initial(
        zcerp_cl_pm_srv_app=>row_check( VALUE #( text = `Assembly` start = `20261210` finish = `20261210` ) ) ).
    cl_abap_unit_assert=>assert_not_initial(
        zcerp_cl_pm_srv_app=>row_check( VALUE #( text = ` ` start = `20261210` ) ) ).
    cl_abap_unit_assert=>assert_not_initial(
        zcerp_cl_pm_srv_app=>row_check( VALUE #( text = `Assembly` ) ) ).
    cl_abap_unit_assert=>assert_not_initial(
        zcerp_cl_pm_srv_app=>row_check( VALUE #( text = `Assembly` start = `20261210` finish = `20261209` ) ) ).

  ENDMETHOD.

  METHOD status_texts.

    cl_abap_unit_assert=>assert_equals( exp = `Created`
                                        act = zcerp_cl_pm_srv_app=>status_text( `CRTD` ) ).
    cl_abap_unit_assert=>assert_equals( exp = `Technically completed`
                                        act = zcerp_cl_pm_srv_app=>status_text( `REL TECO` ) ).
    cl_abap_unit_assert=>assert_equals( exp = `XYZ`
                                        act = zcerp_cl_pm_srv_app=>status_text( `XYZ` ) ).

  ENDMETHOD.

ENDCLASS.
