" The weight of a delivery under ABAP Unit: goods, packaging and the
" comparison with the header.

CLASS ltcl_weight DEFINITION FINAL FOR TESTING RISK LEVEL HARMLESS DURATION SHORT.

  PRIVATE SECTION.

    METHODS goods_and_packaging FOR TESTING RAISING cx_static_check.
    METHODS header_matches      FOR TESTING RAISING cx_static_check.
    METHODS within_tolerance    FOR TESTING RAISING cx_static_check.
    METHODS unknown_weight      FOR TESTING RAISING cx_static_check.
    METHODS nothing_to_weigh    FOR TESTING RAISING cx_static_check.

ENDCLASS.


CLASS ltcl_weight IMPLEMENTATION.

  METHOD goods_and_packaging.

    DATA(ls_result) = zcerp_cl_sd_dlv_weight=>calculate(
        items          = VALUE #( ( item = `10` quantity = 3 per_unit = '38.5' known = abap_true )
                                  ( item = `20` quantity = 15 per_unit = '4.2' known = abap_true ) )
        hus            = VALUE #( ( tare = '0.8' ) ( tare = '0.8' ) )
        delivery_gross = 140
        delivery_net   = 130 ).

    cl_abap_unit_assert=>assert_equals( exp = '178.5'
                                        act = ls_result-goods ).
    cl_abap_unit_assert=>assert_equals( exp = '1.6'
                                        act = ls_result-packaging ).
    cl_abap_unit_assert=>assert_equals( exp = '180.1'
                                        act = ls_result-gross ).
    cl_abap_unit_assert=>assert_equals( exp = '178.5'
                                        act = ls_result-net ).
    cl_abap_unit_assert=>assert_equals( exp = '40.1'
                                        act = ls_result-difference ).
    cl_abap_unit_assert=>assert_false( ls_result-matches ).

  ENDMETHOD.

  METHOD header_matches.

    DATA(ls_result) = zcerp_cl_sd_dlv_weight=>calculate(
        items          = VALUE #( ( item = `10` quantity = '42.5' per_unit = 1 known = abap_true ) )
        hus            = VALUE #( ( tare = '0.5' ) )
        delivery_gross = 43
        delivery_net   = '42.5' ).

    cl_abap_unit_assert=>assert_true( ls_result-matches ).
    cl_abap_unit_assert=>assert_initial( ls_result-difference ).

  ENDMETHOD.

  METHOD within_tolerance.

    " a header that lies 2 kg off is accepted with a tolerance of 2 kg, the net too
    DATA(ls_result) = zcerp_cl_sd_dlv_weight=>calculate(
        items          = VALUE #( ( item = `10` quantity = 10 per_unit = 10 known = abap_true ) )
        delivery_gross = 98
        delivery_net   = 102
        tolerance      = 2 ).

    cl_abap_unit_assert=>assert_true( ls_result-matches ).
    cl_abap_unit_assert=>assert_equals( exp = 2
                                        act = ls_result-difference ).

  ENDMETHOD.

  METHOD unknown_weight.

    DATA(ls_result) = zcerp_cl_sd_dlv_weight=>calculate(
        items = VALUE #( ( item = `10` quantity = 2 per_unit = 5 known = abap_true )
                         ( item = `20` quantity = 7 per_unit = 99 known = abap_false ) ) ).

    " the item without a weight is counted, not summed
    cl_abap_unit_assert=>assert_equals( exp = 10
                                        act = ls_result-goods ).
    cl_abap_unit_assert=>assert_equals( exp = 1
                                        act = ls_result-unknown ).
    cl_abap_unit_assert=>assert_initial( zcerp_cl_sd_dlv_weight=>item_weight(
                                             VALUE #( quantity = 7 per_unit = 99 known = abap_false ) ) ).

  ENDMETHOD.

  METHOD nothing_to_weigh.

    DATA(ls_result) = zcerp_cl_sd_dlv_weight=>calculate( items = VALUE #( ) ).
    cl_abap_unit_assert=>assert_initial( ls_result-gross ).
    cl_abap_unit_assert=>assert_true( ls_result-matches ).

  ENDMETHOD.

ENDCLASS.
