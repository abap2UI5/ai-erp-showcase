" The goods issue valuation: what the app works out from the check.

CLASS ltcl_app DEFINITION FINAL FOR TESTING RISK LEVEL HARMLESS DURATION SHORT.

  PRIVATE SECTION.

    METHODS quantity      FOR TESTING RAISING cx_static_check.
    METHODS messages      FOR TESTING RAISING cx_static_check.
    METHODS bridge        FOR TESTING RAISING cx_static_check.

ENDCLASS.


CLASS ltcl_app IMPLEMENTATION.

  METHOD quantity.

    cl_abap_unit_assert=>assert_equals( exp = '12.5'
                                        act = zcerp_cl_co_val_app=>quantity_of( ` 12,5 ` ) ).
    cl_abap_unit_assert=>assert_equals( exp = 40
                                        act = zcerp_cl_co_val_app=>quantity_of( `40` ) ).
    cl_abap_unit_assert=>assert_equals( exp = -1
                                        act = zcerp_cl_co_val_app=>quantity_of( `much` ) ).

  ENDMETHOD.

  METHOD messages.

    DATA(lt_row) = zcerp_cl_co_val_app=>message_rows( VALUE #( ( state = zcerp_cl_co_val_check=>c_state-warning text = `W` )
                                                               ( state = zcerp_cl_co_val_check=>c_state-success text = `S` ) ) ).

    cl_abap_unit_assert=>assert_equals( exp = `sap-icon://alert`
                                        act = lt_row[ 1 ]-icon ).
    cl_abap_unit_assert=>assert_equals( exp = `Success`
                                        act = lt_row[ 2 ]-state ).

  ENDMETHOD.

  METHOD bridge.

    DATA(ls_chart) = zcerp_cl_co_val_app=>bridge_chart( check    = VALUE #( stock_before = 1000
                                                                            plant_value  = 250 )
                                                        currency = `EUR` ).

    " before, the goods issue, after
    cl_abap_unit_assert=>assert_equals( exp = 3
                                        act = lines( ls_chart-data-labels ) ).

  ENDMETHOD.

ENDCLASS.
