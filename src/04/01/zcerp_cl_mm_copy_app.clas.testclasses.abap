" The rows of the copy and the items of the new order.

CLASS ltcl_logic DEFINITION FINAL FOR TESTING RISK LEVEL HARMLESS DURATION SHORT.

  PRIVATE SECTION.

    METHODS rows  FOR TESTING RAISING cx_static_check.
    METHODS items FOR TESTING RAISING cx_static_check.

ENDCLASS.


CLASS ltcl_logic IMPLEMENTATION.

  METHOD rows.

    DATA(lt_row) = zcerp_cl_mm_copy_app=>rows_of(
        items      = VALUE #( ( item = `10` material = `P-109` quantity = 8 price = 780 delivery = '20261115' )
                              ( item = `20` material = `P-100` quantity = 5 price = 420 ) )
        order_date = '20261101'
        today      = '20261204' ).

    cl_abap_unit_assert=>assert_equals( exp = 2
                                        act = lines( lt_row ) ).
    cl_abap_unit_assert=>assert_true( lt_row[ 1 ]-selected ).
    cl_abap_unit_assert=>assert_equals( exp = 6240
                                        act = lt_row[ 1 ]-value ).
    " the lead time of 14 days from today
    cl_abap_unit_assert=>assert_equals( exp = '20261218'
                                        act = lt_row[ 1 ]-delivery ).
    " without a date: tomorrow
    cl_abap_unit_assert=>assert_equals( exp = '20261205'
                                        act = lt_row[ 2 ]-delivery ).

  ENDMETHOD.

  METHOD items.

    zcerp_cl_mm_copy_app=>items_of(
      EXPORTING rows     = VALUE #( ( selected = abap_true item = `10` quantity = 8 price = 780 delivery = '20261218' )
                                    ( selected = abap_false item = `20` quantity = 5 price = 420 delivery = '20261218' )
                                    ( selected = abap_true item = `30` quantity = 0 price = 420 delivery = '20261218' )
                                    ( selected = abap_true item = `40` quantity = 1 price = 10 delivery = '20261201' ) )
                today    = '20261204'
      IMPORTING items    = DATA(lt_item)
                messages = DATA(lt_message) ).

    cl_abap_unit_assert=>assert_equals( exp = 1
                                        act = lines( lt_item ) ).
    cl_abap_unit_assert=>assert_equals( exp = `10`
                                        act = lt_item[ 1 ]-item ).
    cl_abap_unit_assert=>assert_equals( exp = 2
                                        act = lines( lt_message ) ).

  ENDMETHOD.

ENDCLASS.
