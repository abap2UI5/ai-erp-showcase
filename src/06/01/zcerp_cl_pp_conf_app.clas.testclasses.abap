" What the confirmation decides before it posts, under ABAP Unit: the scan,
" the numbers as typed and the checks. The screen itself is run on the test
" backend, not here.

CLASS ltcl_app DEFINITION FINAL FOR TESTING RISK LEVEL HARMLESS DURATION SHORT.

  PRIVATE SECTION.

    METHODS scans            FOR TESTING RAISING cx_static_check.
    METHODS numbers          FOR TESTING RAISING cx_static_check.
    METHODS not_numbers      FOR TESTING RAISING cx_static_check.
    METHODS checks           FOR TESTING RAISING cx_static_check.
    METHODS operation_states FOR TESTING RAISING cx_static_check.

ENDCLASS.


CLASS ltcl_app IMPLEMENTATION.

  METHOD scans.

    zcerp_cl_pp_conf_app=>scan_split( EXPORTING val       = ` 1000101/0020 `
                                      IMPORTING order     = DATA(lv_order)
                                                operation = DATA(lv_operation) ).
    cl_abap_unit_assert=>assert_equals( exp = `1000101`
                                        act = lv_order ).
    cl_abap_unit_assert=>assert_equals( exp = `0020`
                                        act = lv_operation ).

    " leading zeros of the order go, the operation gets its four places
    zcerp_cl_pp_conf_app=>scan_split( EXPORTING val       = `000001000101 20`
                                      IMPORTING order     = lv_order
                                                operation = lv_operation ).
    cl_abap_unit_assert=>assert_equals( exp = `1000101`
                                        act = lv_order ).
    cl_abap_unit_assert=>assert_equals( exp = `0020`
                                        act = lv_operation ).

    zcerp_cl_pp_conf_app=>scan_split( EXPORTING val       = `1000103`
                                      IMPORTING order     = lv_order
                                                operation = lv_operation ).
    cl_abap_unit_assert=>assert_equals( exp = `1000103`
                                        act = lv_order ).
    cl_abap_unit_assert=>assert_initial( lv_operation ).

  ENDMETHOD.

  METHOD numbers.

    DATA lv_number TYPE zcerp_if_pp_conf_source=>ty_quantity.

    zcerp_cl_pp_conf_app=>number_in( EXPORTING val      = `12,5`
                                     IMPORTING result   = lv_number
                                               is_valid = DATA(lv_valid) ).
    cl_abap_unit_assert=>assert_true( lv_valid ).
    cl_abap_unit_assert=>assert_equals( exp = '12.5'
                                        act = lv_number ).

    zcerp_cl_pp_conf_app=>number_in( EXPORTING val      = `1.234,5`
                                     IMPORTING result   = lv_number
                                               is_valid = lv_valid ).
    cl_abap_unit_assert=>assert_equals( exp = '1234.5'
                                        act = lv_number ).

    zcerp_cl_pp_conf_app=>number_in( EXPORTING val      = `7.25`
                                     IMPORTING result   = lv_number
                                               is_valid = lv_valid ).
    cl_abap_unit_assert=>assert_equals( exp = '7.25'
                                        act = lv_number ).

    " nothing typed is 0, and valid
    zcerp_cl_pp_conf_app=>number_in( EXPORTING val      = ``
                                     IMPORTING result   = lv_number
                                               is_valid = lv_valid ).
    cl_abap_unit_assert=>assert_true( lv_valid ).
    cl_abap_unit_assert=>assert_equals( exp = 0
                                        act = lv_number ).

    zcerp_cl_pp_conf_app=>number_in( EXPORTING val      = `-3`
                                     IMPORTING result   = lv_number
                                               is_valid = lv_valid ).
    cl_abap_unit_assert=>assert_true( lv_valid ).
    cl_abap_unit_assert=>assert_equals( exp = -3
                                        act = lv_number ).

  ENDMETHOD.

  METHOD not_numbers.

    zcerp_cl_pp_conf_app=>number_in( EXPORTING val      = `twelve`
                                     IMPORTING result   = DATA(lv_number)
                                               is_valid = DATA(lv_valid) ).
    cl_abap_unit_assert=>assert_false( lv_valid ).
    cl_abap_unit_assert=>assert_equals( exp = 0
                                        act = lv_number ).

    zcerp_cl_pp_conf_app=>number_in( EXPORTING val      = `1,234.5.6`
                                     IMPORTING is_valid = lv_valid ).
    cl_abap_unit_assert=>assert_false( lv_valid ).

  ENDMETHOD.

  METHOD checks.

    cl_abap_unit_assert=>assert_initial(
        zcerp_cl_pp_conf_app=>entry_check( VALUE #( operation = `0010` yield = 5 ) ) ).
    cl_abap_unit_assert=>assert_initial(
        zcerp_cl_pp_conf_app=>entry_check( VALUE #( operation = `0010` scrap = 1 scrap_reason = `0001` ) ) ).

    " nothing to confirm
    cl_abap_unit_assert=>assert_equals(
        exp = 1
        act = lines( zcerp_cl_pp_conf_app=>entry_check( VALUE #( operation = `0010` ) ) ) ).
    " scrap without its reason
    cl_abap_unit_assert=>assert_equals(
        exp = 1
        act = lines( zcerp_cl_pp_conf_app=>entry_check( VALUE #( operation = `0010` yield = 5 scrap = 1 ) ) ) ).
    " negative times, and no operation
    cl_abap_unit_assert=>assert_equals(
        exp = 2
        act = lines( zcerp_cl_pp_conf_app=>entry_check( VALUE #( yield = 5 labor = -1 ) ) ) ).

  ENDMETHOD.

  METHOD operation_states.

    cl_abap_unit_assert=>assert_equals(
        exp = `Open`
        act = zcerp_cl_pp_conf_app=>operation_status( VALUE #( quantity = 50 ) ) ).
    cl_abap_unit_assert=>assert_equals(
        exp = `Partially confirmed`
        act = zcerp_cl_pp_conf_app=>operation_status( VALUE #( quantity = 50 scrap = 1 ) ) ).
    cl_abap_unit_assert=>assert_equals(
        exp = `Finally confirmed`
        act = zcerp_cl_pp_conf_app=>operation_status( VALUE #( quantity = 50 yield = 49 final = abap_true ) ) ).

  ENDMETHOD.

ENDCLASS.
