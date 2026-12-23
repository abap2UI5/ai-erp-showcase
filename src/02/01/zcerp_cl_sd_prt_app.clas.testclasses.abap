" The list of the deliveries under ABAP Unit. The papers are tested with
" zcerp_cl_sd_prt_form; the screen runs on the test backend.

CLASS ltcl_app DEFINITION FINAL FOR TESTING RISK LEVEL HARMLESS DURATION SHORT.

  PRIVATE SECTION.
    METHODS rows FOR TESTING RAISING cx_static_check.

ENDCLASS.


CLASS ltcl_app IMPLEMENTATION.

  METHOD rows.

    DATA(lt_row) = zcerp_cl_sd_prt_app=>rows_of(
        VALUE #( ( delivery = `1` customer_name = `Customer A` issue_date = '20261130' goods_issue = abap_true invoice = `9` )
                 ( delivery = `2` goods_issue = abap_true )
                 ( delivery = `3` ) ) ).

    cl_abap_unit_assert=>assert_equals( exp = `invoiced`
                                        act = lt_row[ 1 ]-status ).
    cl_abap_unit_assert=>assert_equals( exp = `30.11.2026`
                                        act = lt_row[ 1 ]-issue_date ).
    cl_abap_unit_assert=>assert_equals( exp = `goods issue posted`
                                        act = lt_row[ 2 ]-status ).
    cl_abap_unit_assert=>assert_equals( exp = `None`
                                        act = lt_row[ 3 ]-state ).

  ENDMETHOD.

ENDCLASS.
