" The check of a goods issue on made-up valuations - no system, no mock.

CLASS ltcl_check DEFINITION FINAL FOR TESTING RISK LEVEL HARMLESS DURATION SHORT.

  PRIVATE SECTION.

    METHODS standard_price    FOR TESTING RAISING cx_static_check.
    METHODS moving_price_off  FOR TESTING RAISING cx_static_check.
    METHODS not_valuated      FOR TESTING RAISING cx_static_check.
    METHODS price_zero        FOR TESTING RAISING cx_static_check.
    METHODS too_little_stock  FOR TESTING RAISING cx_static_check.
    METHODS sales_order_stock FOR TESTING RAISING cx_static_check.
    METHODS so_not_valuated   FOR TESTING RAISING cx_static_check.
    METHODS errors            FOR TESTING RAISING cx_static_check.
    METHODS formula_by_price  FOR TESTING RAISING cx_static_check.
    METHODS formula_so_stock  FOR TESTING RAISING cx_static_check.
    METHODS formula_none      FOR TESTING RAISING cx_static_check.

    "! A material at a standard price of 12.50 per 100, 500 in stock
    METHODS input
      RETURNING
        VALUE(result) TYPE zcerp_cl_co_val_check=>ty_s_input.

ENDCLASS.


CLASS ltcl_check IMPLEMENTATION.

  METHOD input.

    result = VALUE #( material      = `P-200`
                      plant         = `1000`
                      quantity      = 40
                      unit          = `ST`
                      movement_type = `201`
                      unrestricted  = 500
                      valuation     = VALUE #( is_valuated    = abap_true
                                               price_control  = `S`
                                               standard_price = '12.50'
                                               price_unit     = 100
                                               currency       = `EUR` ) ).

  ENDMETHOD.

  METHOD standard_price.

    DATA(ls_result) = zcerp_cl_co_val_check=>check( input( ) ).

    cl_abap_unit_assert=>assert_equals( exp = zcerp_cl_co_val_check=>c_state-success
                                        act = ls_result-state ).
    cl_abap_unit_assert=>assert_equals( exp = '5.00'
                                        act = ls_result-value ).
    cl_abap_unit_assert=>assert_equals( exp = '62.50'
                                        act = ls_result-stock_before ).
    cl_abap_unit_assert=>assert_equals( exp = '57.50'
                                        act = ls_result-stock_after ).
    cl_abap_unit_assert=>assert_char_cp( exp = `*posts 5,00 EUR*`
                                         act = ls_result-messages[ 1 ]-text ).

  ENDMETHOD.

  METHOD moving_price_off.

    DATA(ls_input) = input( ).
    ls_input-valuation-price_control = `V`.
    ls_input-valuation-moving_price  = '15.00'.
    ls_input-valuation-price_unit    = 100.

    DATA(ls_result) = zcerp_cl_co_val_check=>check( ls_input ).

    " the moving average price counts - and it is 20 % off
    cl_abap_unit_assert=>assert_equals( exp = '6.00'
                                        act = ls_result-value ).
    cl_abap_unit_assert=>assert_equals( exp = zcerp_cl_co_val_check=>c_state-warning
                                        act = ls_result-state ).
    cl_abap_unit_assert=>assert_char_cp( exp = `*20,0 %*`
                                         act = ls_result-messages[ 1 ]-text ).

    " within the tolerance: no warning
    ls_input-valuation-moving_price = '13.00'.
    cl_abap_unit_assert=>assert_equals( exp = zcerp_cl_co_val_check=>c_state-success
                                        act = zcerp_cl_co_val_check=>check( ls_input )-state ).

  ENDMETHOD.

  METHOD not_valuated.

    DATA(ls_input) = input( ).
    CLEAR ls_input-valuation.

    DATA(ls_result) = zcerp_cl_co_val_check=>check( ls_input ).

    cl_abap_unit_assert=>assert_equals( exp = zcerp_cl_co_val_check=>c_state-warning
                                        act = ls_result-state ).
    cl_abap_unit_assert=>assert_initial( ls_result-value ).
    cl_abap_unit_assert=>assert_char_cp( exp = `*not valuated*`
                                         act = ls_result-messages[ 1 ]-text ).

  ENDMETHOD.

  METHOD price_zero.

    DATA(ls_input) = input( ).
    ls_input-valuation-standard_price = 0.

    DATA(ls_result) = zcerp_cl_co_val_check=>check( ls_input ).

    cl_abap_unit_assert=>assert_equals( exp = zcerp_cl_co_val_check=>c_state-warning
                                        act = ls_result-state ).
    cl_abap_unit_assert=>assert_char_cp( exp = `*price*zero*`
                                         act = ls_result-messages[ 1 ]-text ).

  ENDMETHOD.

  METHOD too_little_stock.

    DATA(ls_input) = input( ).
    ls_input-unrestricted = 30.

    DATA(ls_result) = zcerp_cl_co_val_check=>check( ls_input ).

    cl_abap_unit_assert=>assert_equals( exp = zcerp_cl_co_val_check=>c_state-warning
                                        act = ls_result-state ).
    cl_abap_unit_assert=>assert_char_cp( exp = `*unrestricted stock*30 ST*`
                                         act = ls_result-messages[ 1 ]-text ).

  ENDMETHOD.

  METHOD sales_order_stock.

    " rented equipment: the stock of the item is valuated at 18.00 per 100
    DATA(ls_input) = input( ).
    ls_input-sales_order  = `4711`.
    ls_input-so_item      = `10`.
    ls_input-so_valuation = VALUE #( is_valuated    = abap_true
                                     price_control  = `S`
                                     standard_price = '18.00'
                                     price_unit     = 100
                                     stock          = 60 ).

    DATA(ls_result) = zcerp_cl_co_val_check=>check( ls_input ).

    cl_abap_unit_assert=>assert_equals( exp = '7.20'
                                        act = ls_result-value ).
    cl_abap_unit_assert=>assert_equals( exp = '5.00'
                                        act = ls_result-plant_value ).
    cl_abap_unit_assert=>assert_equals( exp = '2.20'
                                        act = ls_result-deviation ).
    cl_abap_unit_assert=>assert_equals( exp = zcerp_cl_co_val_check=>c_state-warning
                                        act = ls_result-state ).
    cl_abap_unit_assert=>assert_char_cp( exp = `*deviation 2,20 EUR*`
                                         act = ls_result-messages[ 1 ]-text ).

  ENDMETHOD.

  METHOD so_not_valuated.

    DATA(ls_input) = input( ).
    ls_input-sales_order = `4711`.
    ls_input-so_item     = `10`.

    DATA(ls_result) = zcerp_cl_co_val_check=>check( ls_input ).

    " valuated at the price of the plant
    cl_abap_unit_assert=>assert_equals( exp = '5.00'
                                        act = ls_result-value ).
    cl_abap_unit_assert=>assert_char_cp( exp = `*4711/10*price of the plant*`
                                         act = ls_result-messages[ 1 ]-text ).

  ENDMETHOD.

  METHOD errors.

    DATA(ls_input) = input( ).
    ls_input-quantity      = 0.
    ls_input-movement_type = `311`.

    DATA(ls_result) = zcerp_cl_co_val_check=>check( ls_input ).

    cl_abap_unit_assert=>assert_equals( exp = zcerp_cl_co_val_check=>c_state-error
                                        act = ls_result-state ).
    cl_abap_unit_assert=>assert_equals( exp = 2
                                        act = lines( ls_result-messages ) ).
    cl_abap_unit_assert=>assert_initial( ls_result-value ).

  ENDMETHOD.

  METHOD formula_by_price.

    " price control S: the standard price, with the numbers of the material
    DATA(ls_input) = input( ).
    cl_abap_unit_assert=>assert_equals(
        exp = `\text{value} = \frac{\text{quantity} \times \text{standard price}}{\text{price unit}} = ` &&
              `\frac{40 \times 12{,}50}{100} = 5{,}00\ \text{EUR}`
        act = zcerp_cl_co_val_check=>formula( input = ls_input
                                              check = zcerp_cl_co_val_check=>check( ls_input ) ) ).

    " price control V: the moving average price
    ls_input-valuation-price_control = `V`.
    ls_input-valuation-moving_price  = '15.00'.
    ls_input-quantity                = '12.5'.
    cl_abap_unit_assert=>assert_equals(
        exp = `\text{value} = \frac{\text{quantity} \times \text{moving average price}}{\text{price unit}} = ` &&
              `\frac{12{,}5 \times 15{,}00}{100} = 1{,}88\ \text{EUR}`
        act = zcerp_cl_co_val_check=>formula( input = ls_input
                                              check = zcerp_cl_co_val_check=>check( ls_input ) ) ).

  ENDMETHOD.

  METHOD formula_so_stock.

    " the sales order stock valuated on its own: its price counts
    DATA(ls_input) = input( ).
    ls_input-sales_order  = `4711`.
    ls_input-so_item      = `10`.
    ls_input-so_valuation = VALUE #( is_valuated    = abap_true
                                     price_control  = `S`
                                     standard_price = '18.00'
                                     price_unit     = 100
                                     stock          = 60 ).
    cl_abap_unit_assert=>assert_equals(
        exp = `\text{value} = \frac{\text{quantity} \times \text{standard price of the sales order stock}}{\text{price unit}} = ` &&
              `\frac{40 \times 18{,}00}{100} = 7{,}20\ \text{EUR}`
        act = zcerp_cl_co_val_check=>formula( input = ls_input
                                              check = zcerp_cl_co_val_check=>check( ls_input ) ) ).

  ENDMETHOD.

  METHOD formula_none.

    " nothing valuated: no rule to show
    DATA(ls_input) = input( ).
    CLEAR ls_input-valuation.
    cl_abap_unit_assert=>assert_initial( zcerp_cl_co_val_check=>formula( input = ls_input
                                                                         check = zcerp_cl_co_val_check=>check( ls_input ) ) ).

    " an error
    ls_input = input( ).
    ls_input-quantity = 0.
    cl_abap_unit_assert=>assert_initial( zcerp_cl_co_val_check=>formula( input = ls_input
                                                                         check = zcerp_cl_co_val_check=>check( ls_input ) ) ).

  ENDMETHOD.

ENDCLASS.
