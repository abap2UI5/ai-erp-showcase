" The rows of the order clicked on the board under ABAP Unit. The board
" itself is made by zcerp_cl_sd_pipe and tested there; the screen runs on
" the test backend.

CLASS ltcl_app DEFINITION FINAL FOR TESTING RISK LEVEL HARMLESS DURATION SHORT.

  PRIVATE SECTION.
    METHODS items FOR TESTING RAISING cx_static_check.

ENDCLASS.


CLASS ltcl_app IMPLEMENTATION.

  METHOD items.

    DATA(lt_row) = zcerp_cl_sd_kan_app=>item_rows(
        items    = VALUE #( unit = `ST`
                            ( document = `1` item = `10` material = `P-100` quantity = 8 net_value = '9600'
                              delivered = 8 issued = 8 invoiced = 8 )
                            ( document = `1` item = `20` material = `V-500` quantity = 24 net_value = '2880'
                              delivered = 10 )
                            ( document = `2` item = `10` material = `R-300` quantity = 1 ) )
        document = `1` ).

    cl_abap_unit_assert=>assert_equals( exp = 2
                                        act = lines( lt_row ) ).
    cl_abap_unit_assert=>assert_equals( exp = `Success`
                                        act = lt_row[ 1 ]-state ).
    cl_abap_unit_assert=>assert_equals( exp = `Warning`
                                        act = lt_row[ 2 ]-state ).
    cl_abap_unit_assert=>assert_equals( exp = `24 ST`
                                        act = lt_row[ 2 ]-quantity ).
    cl_abap_unit_assert=>assert_equals( exp = `9.600,00`
                                        act = lt_row[ 1 ]-value ).

  ENDMETHOD.

ENDCLASS.
