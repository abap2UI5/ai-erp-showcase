" What the lift workplace calculates itself: the quantity typed.

CLASS ltcl_app DEFINITION FINAL FOR TESTING RISK LEVEL HARMLESS DURATION SHORT.

  PRIVATE SECTION.

    METHODS quantities FOR TESTING RAISING cx_static_check.

ENDCLASS.


CLASS ltcl_app IMPLEMENTATION.

  METHOD quantities.

    zcerp_cl_ewm_lift_app=>quantity_of( EXPORTING text     = ` 12 `
                                        IMPORTING quantity = DATA(lv_quantity)
                                                  valid    = DATA(lv_valid) ).
    cl_abap_unit_assert=>assert_true( lv_valid ).
    cl_abap_unit_assert=>assert_equals( exp = 12
                                        act = lv_quantity ).

    zcerp_cl_ewm_lift_app=>quantity_of( EXPORTING text     = `2.5`
                                        IMPORTING quantity = lv_quantity
                                                  valid    = lv_valid ).
    cl_abap_unit_assert=>assert_true( lv_valid ).
    cl_abap_unit_assert=>assert_true( xsdbool( lv_quantity = '2.5' ) ).

    " nothing typed, or not a number: no quantity
    zcerp_cl_ewm_lift_app=>quantity_of( EXPORTING text     = ``
                                        IMPORTING quantity = lv_quantity
                                                  valid    = lv_valid ).
    cl_abap_unit_assert=>assert_false( lv_valid ).
    zcerp_cl_ewm_lift_app=>quantity_of( EXPORTING text     = `12x`
                                        IMPORTING quantity = lv_quantity
                                                  valid    = lv_valid ).
    cl_abap_unit_assert=>assert_false( lv_valid ).
    cl_abap_unit_assert=>assert_initial( lv_quantity ).

  ENDMETHOD.

ENDCLASS.
