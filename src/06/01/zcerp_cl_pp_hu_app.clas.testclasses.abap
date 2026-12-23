" The HU confirmation app under ABAP Unit: what keeps a handling unit from
" being reported, what is open of the order and the list of receipts.

CLASS ltcl_hu DEFINITION FINAL FOR TESTING RISK LEVEL HARMLESS DURATION SHORT.

  PRIVATE SECTION.

    METHODS entry_complete FOR TESTING RAISING cx_static_check.
    METHODS entry_missing  FOR TESTING RAISING cx_static_check.
    METHODS open_quantity  FOR TESTING RAISING cx_static_check.
    METHODS list_rows      FOR TESTING RAISING cx_static_check.

ENDCLASS.


CLASS ltcl_hu IMPLEMENTATION.

  METHOD entry_complete.

    cl_abap_unit_assert=>assert_initial( zcerp_cl_pp_hu_app=>entry_check(
        entry = VALUE #( order = `1000101` operation = `0030` hu = `800100` quantity = 10 unit = `PC` )
        open  = 30 ) ).

  ENDMETHOD.

  METHOD entry_missing.

    " handling unit and quantity
    cl_abap_unit_assert=>assert_equals(
        exp = 2
        act = lines( zcerp_cl_pp_hu_app=>entry_check( entry = VALUE #( order = `1000101` operation = `0030` )
                                                      open  = 30 ) ) ).
    " more than is open
    DATA(lt_problem) = zcerp_cl_pp_hu_app=>entry_check(
        entry = VALUE #( order = `1000101` operation = `0030` hu = `800100` quantity = 31 unit = `PC` )
        open  = 30 ).
    cl_abap_unit_assert=>assert_equals( exp = `Only 30 PC are still open.`
                                        act = VALUE #( lt_problem[ 1 ] OPTIONAL ) ).
    " without an order nothing else counts
    cl_abap_unit_assert=>assert_equals( exp = 1
                                        act = lines( zcerp_cl_pp_hu_app=>entry_check( entry = VALUE #( )
                                                                                      open  = 0 ) ) ).

  ENDMETHOD.

  METHOD open_quantity.

    cl_abap_unit_assert=>assert_equals( exp = 30
                                        act = zcerp_cl_pp_hu_app=>open_get( VALUE #( quantity = 50 delivered = 20 ) ) ).
    " overdelivered: nothing open, never below 0
    cl_abap_unit_assert=>assert_equals( exp = 0
                                        act = zcerp_cl_pp_hu_app=>open_get( VALUE #( quantity = 50 delivered = 52 ) ) ).

  ENDMETHOD.

  METHOD list_rows.

    DATA(lt_row) = zcerp_cl_pp_hu_app=>rows_map(
        VALUE #( ( hu = `340063810000006026` quantity = 12 unit = `KG` storage_location = `0001`
                   posting_date = '20261202' user_name = `MEIER` ) ) ).
    cl_abap_unit_assert=>assert_equals( exp = 1
                                        act = lines( lt_row ) ).
    cl_abap_unit_assert=>assert_equals( exp = `12 KG`
                                        act = lt_row[ 1 ]-quantity ).
    cl_abap_unit_assert=>assert_equals( exp = `02.12.2026, MEIER`
                                        act = lt_row[ 1 ]-posted ).

  ENDMETHOD.

ENDCLASS.
