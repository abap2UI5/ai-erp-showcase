" What the overview shows of a stock row, under ABAP Unit. The screen itself
" is run on the test backend, not here.

CLASS ltcl_app DEFINITION FINAL FOR TESTING RISK LEVEL HARMLESS DURATION SHORT.

  PRIVATE SECTION.

    METHODS special_stocks  FOR TESTING RAISING cx_static_check.
    METHODS rows_of_stock   FOR TESTING RAISING cx_static_check.

ENDCLASS.


CLASS ltcl_app IMPLEMENTATION.

  METHOD special_stocks.

    cl_abap_unit_assert=>assert_initial( zcerp_cl_im_stock_app=>special_text( `` ) ).
    cl_abap_unit_assert=>assert_equals( exp = `Sales order stock`
                                        act = zcerp_cl_im_stock_app=>special_text( `e` ) ).
    cl_abap_unit_assert=>assert_equals( exp = `Special stock Z`
                                        act = zcerp_cl_im_stock_app=>special_text( `Z` ) ).

  ENDMETHOD.

  METHOD rows_of_stock.

    DATA(lt_row) = zcerp_cl_im_stock_app=>rows_map( VALUE #(
        ( material = `P-100` description = `Pump` plant = `1000` location = `0002`
          unrestricted = 35 blocked = 5 unit = `ST` warehouse = `W100` )
        ( material = `P-100` plant = `1000` location = `0001` special = `E`
          sales_order = `4711` sales_item = `10` unrestricted = 4 unit = `ST` )
        ( material = `R-300` plant = `1000` special = `O` vendor = `100315` unit = `M` ) ) ).

    cl_abap_unit_assert=>assert_equals( exp = 3
                                        act = lines( lt_row ) ).
    " a storage location in EWM can be tapped
    cl_abap_unit_assert=>assert_equals( exp = `Navigation`
                                        act = lt_row[ 1 ]-row_type ).
    " own stock is posted from, special stock is not
    cl_abap_unit_assert=>assert_equals( exp = `MOVE`
                                        act = lt_row[ 1 ]-move-press ).
    cl_abap_unit_assert=>assert_initial( lt_row[ 2 ]-move-press ).
    cl_abap_unit_assert=>assert_equals( exp = `35`
                                        act = lt_row[ 1 ]-unrestricted ).
    cl_abap_unit_assert=>assert_initial( lt_row[ 1 ]-inspection ).
    cl_abap_unit_assert=>assert_equals( exp = `5`
                                        act = lt_row[ 1 ]-blocked ).
    cl_abap_unit_assert=>assert_equals( exp = `Inactive`
                                        act = lt_row[ 2 ]-row_type ).
    cl_abap_unit_assert=>assert_equals( exp = `Sales order 4711 / 10`
                                        act = lt_row[ 2 ]-owner ).
    cl_abap_unit_assert=>assert_equals( exp = `Supplier 100315`
                                        act = lt_row[ 3 ]-owner ).
    cl_abap_unit_assert=>assert_equals( exp = `0`
                                        act = lt_row[ 3 ]-unrestricted ).
    " every row has an id of its own
    cl_abap_unit_assert=>assert_differs( exp = lt_row[ 1 ]-id
                                         act = lt_row[ 2 ]-id ).

  ENDMETHOD.

ENDCLASS.
