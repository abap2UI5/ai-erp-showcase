" The order list of the sales analysis under ABAP Unit. The figures and
" charts are made by zcerp_cl_sd_pipe and tested there; the screen runs on
" the test backend.

CLASS ltcl_app DEFINITION FINAL FOR TESTING RISK LEVEL HARMLESS DURATION SHORT.

  PRIVATE SECTION.
    METHODS orders FOR TESTING RAISING cx_static_check.

ENDCLASS.


CLASS ltcl_app IMPLEMENTATION.

  METHOD orders.

    DATA(lt_row) = zcerp_cl_sd_ana_app=>order_rows(
        documents = VALUE #( currency = `EUR`
                             ( document = `1` kind = `C` net_value = 1000 created_on = '20261201' )
                             ( document = `2` kind = `C` net_value = 50 created_on = '20261202' reference = `20` )
                             ( document = `20` kind = `B` net_value = 60 ) )
        items     = VALUE #( ( document = `1` item = `10` quantity = 1 net_value = 1000 delivered = 1 issued = 1 invoiced = 1 )
                             ( document = `2` item = `10` quantity = 1 net_value = 50 ) ) ).

    " the quotation is no order
    cl_abap_unit_assert=>assert_equals( exp = 2
                                        act = lines( lt_row ) ).
    cl_abap_unit_assert=>assert_equals( exp = `Billed`
                                        act = lt_row[ document = `1` ]-stage-text ).
    cl_abap_unit_assert=>assert_equals( exp = `Success`
                                        act = lt_row[ document = `1` ]-stage-state ).
    cl_abap_unit_assert=>assert_equals( exp = `Open`
                                        act = lt_row[ document = `2` ]-stage-text ).
    cl_abap_unit_assert=>assert_equals( exp = `01.12.2026`
                                        act = lt_row[ document = `1` ]-created_on ).

  ENDMETHOD.

ENDCLASS.
