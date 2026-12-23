" The rework app under ABAP Unit: what keeps rework from being recorded and
" the list as the table shows it.

CLASS ltcl_rework DEFINITION FINAL FOR TESTING RISK LEVEL HARMLESS DURATION SHORT.

  PRIVATE SECTION.

    METHODS entry_complete FOR TESTING RAISING cx_static_check.
    METHODS entry_missing  FOR TESTING RAISING cx_static_check.
    METHODS list_rows      FOR TESTING RAISING cx_static_check.

ENDCLASS.


CLASS ltcl_rework IMPLEMENTATION.

  METHOD entry_complete.

    cl_abap_unit_assert=>assert_initial( zcerp_cl_pp_rew_app=>entry_check(
        VALUE #( order = `1000101` operation = `0030` quantity = 2 unit = `PC` reason = `0001`
                 text = `Re-turn the sealing surface` work_center = `TURN-01` ) ) ).

  ENDMETHOD.

  METHOD entry_missing.

    DATA(lt_problem) = zcerp_cl_pp_rew_app=>entry_check( VALUE #( order = `1000101` operation = `0030` ) ).
    " quantity, reason, text and work center
    cl_abap_unit_assert=>assert_equals( exp = 4
                                        act = lines( lt_problem ) ).
    " without an order nothing else counts
    cl_abap_unit_assert=>assert_equals( exp = 1
                                        act = lines( zcerp_cl_pp_rew_app=>entry_check( VALUE #( ) ) ) ).

  ENDMETHOD.

  METHOD list_rows.

    DATA(lt_rework) = zcerp_cl_pp_rew_source_live=>sample_rework( ).
    lt_rework[ 2 ]-done = abap_true.
    DATA(lt_row) = zcerp_cl_pp_rew_app=>rows_map( rework  = lt_rework
                                                  reasons = VALUE #( ( key = `0001` text = `Material defect` ) ) ).
    cl_abap_unit_assert=>assert_equals( exp = 2
                                        act = lines( lt_row ) ).
    cl_abap_unit_assert=>assert_equals( exp = `1000101 / 0030`
                                        act = lt_row[ 1 ]-order ).
    cl_abap_unit_assert=>assert_equals( exp = `Material defect`
                                        act = lt_row[ 1 ]-reason ).
    cl_abap_unit_assert=>assert_equals( exp = `2 PC`
                                        act = lt_row[ 1 ]-quantity ).
    cl_abap_unit_assert=>assert_true( lt_row[ 1 ]-can_close ).
    " a reason without text shows its key; done cannot be closed again
    cl_abap_unit_assert=>assert_equals( exp = `0002`
                                        act = lt_row[ 2 ]-reason ).
    cl_abap_unit_assert=>assert_false( lt_row[ 2 ]-can_close ).
    " the button that closes it is on the open line only, with its id
    cl_abap_unit_assert=>assert_true( lt_row[ 1 ]-close-visible ).
    cl_abap_unit_assert=>assert_equals( exp = lt_rework[ 1 ]-id
                                        act = lt_row[ 1 ]-close-press_value ).
    cl_abap_unit_assert=>assert_false( lt_row[ 2 ]-close-visible ).
    cl_abap_unit_assert=>assert_equals( exp = `Success`
                                        act = lt_row[ 2 ]-status-state ).

  ENDMETHOD.

ENDCLASS.
