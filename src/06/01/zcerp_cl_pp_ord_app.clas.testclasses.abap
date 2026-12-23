" What the list of orders shows of an order, under ABAP Unit. The screen
" itself is run on the test backend, not here.

CLASS ltcl_app DEFINITION FINAL FOR TESTING RISK LEVEL HARMLESS DURATION SHORT.

  PRIVATE SECTION.

    METHODS status_words   FOR TESTING RAISING cx_static_check.
    METHODS rows_of_orders FOR TESTING RAISING cx_static_check.
    METHODS plan_board     FOR TESTING RAISING cx_static_check.

ENDCLASS.


CLASS ltcl_app IMPLEMENTATION.

  METHOD status_words.

    cl_abap_unit_assert=>assert_equals(
        exp = `Created`
        act = zcerp_cl_pp_ord_app=>status_word( VALUE #( ) ) ).
    cl_abap_unit_assert=>assert_equals(
        exp = `Released, material available`
        act = zcerp_cl_pp_ord_app=>status_word( VALUE #( released     = abap_true
                                                          availability = zcerp_if_pp_ord_source=>c_avail-ok ) ) ).
    cl_abap_unit_assert=>assert_equals(
        exp = `Released, missing parts`
        act = zcerp_cl_pp_ord_app=>status_word( VALUE #( released     = abap_true
                                                          availability = zcerp_if_pp_ord_source=>c_avail-missing ) ) ).
    " what is completed says no more about the material
    cl_abap_unit_assert=>assert_equals(
        exp = `Technically completed`
        act = zcerp_cl_pp_ord_app=>status_word( VALUE #( released     = abap_true
                                                          completed    = abap_true
                                                          availability = zcerp_if_pp_ord_source=>c_avail-ok ) ) ).

    cl_abap_unit_assert=>assert_equals(
        exp = `Error`
        act = zcerp_cl_pp_ord_app=>status_state( VALUE #( availability = zcerp_if_pp_ord_source=>c_avail-missing ) ) ).
    cl_abap_unit_assert=>assert_equals(
        exp = `Success`
        act = zcerp_cl_pp_ord_app=>status_state( VALUE #( released = abap_true ) ) ).
    cl_abap_unit_assert=>assert_equals(
        exp = `None`
        act = zcerp_cl_pp_ord_app=>status_state( VALUE #( released = abap_true completed = abap_true ) ) ).

  ENDMETHOD.

  METHOD rows_of_orders.

    DATA(lt_row) = zcerp_cl_pp_ord_app=>rows_map( VALUE #(
        ( order = `1000101` material = `P-100` quantity = 50 delivered = 20 unit = `ST`
          start_date = '20261130' finish_date = '20261204' released = abap_true )
        ( order = `1000102` material = `P-109` quantity = '20.500' unit = `KG` ) ) ).

    cl_abap_unit_assert=>assert_equals( exp = 2
                                        act = lines( lt_row ) ).
    cl_abap_unit_assert=>assert_equals( exp = `20 / 50`
                                        act = lt_row[ 1 ]-quantity ).
    cl_abap_unit_assert=>assert_equals( exp = `30.11.2026`
                                        act = lt_row[ 1 ]-start_date ).
    cl_abap_unit_assert=>assert_equals( exp = `Released`
                                        act = lt_row[ 1 ]-status-text ).
    cl_abap_unit_assert=>assert_equals( exp = `0 / 20,5`
                                        act = lt_row[ 2 ]-quantity ).
    cl_abap_unit_assert=>assert_initial( lt_row[ 2 ]-finish_date ).

  ENDMETHOD.

  METHOD plan_board.

    zcerp_cl_pp_ord_app=>plan_map(
      EXPORTING orders = VALUE #(
                    ( order = `1000101` material = `P-100` work_center = `MONT1` plant = `1000`
                      quantity = 50 delivered = 20 start_date = '20261130' finish_date = '20261204' released = abap_true )
                    ( order = `1000102` material = `P-109` work_center = `MONT1` plant = `1000`
                      quantity = 20 delivered = 30 start_date = '20261207' finish_date = '20261211'
                      released = abap_true availability = zcerp_if_pp_ord_source=>c_avail-missing )
                    ( order = `1000103` material = `V-500` work_center = `LACK1` plant = `1000`
                      quantity = 200 start_date = '20261128' finish_date = '20261203' )
                    " without dates there is no bar
                    ( order = `1000104` material = `S-400` work_center = `PRUEF` plant = `1000` quantity = 2 ) )
      IMPORTING tasks  = DATA(lt_task)
                rows   = DATA(lt_row) ).

    cl_abap_unit_assert=>assert_equals( exp = 3
                                        act = lines( lt_task ) ).
    cl_abap_unit_assert=>assert_equals( exp = 2
                                        act = lines( lt_row ) ).
    cl_abap_unit_assert=>assert_equals( exp = `LACK1`
                                        act = lt_row[ 1 ]-key ).
    cl_abap_unit_assert=>assert_equals( exp = `Work center MONT1`
                                        act = lt_row[ 2 ]-text ).

    DATA(ls_task) = lt_task[ key = `1000101` ].
    cl_abap_unit_assert=>assert_equals( exp = `MONT1`
                                        act = ls_task-row ).
    cl_abap_unit_assert=>assert_equals( exp = `2026-11-30`
                                        act = ls_task-start ).
    cl_abap_unit_assert=>assert_equals( exp = `2026-12-04`
                                        act = ls_task-end ).
    cl_abap_unit_assert=>assert_equals( exp = 40
                                        act = ls_task-progress ).
    cl_abap_unit_assert=>assert_equals( exp = `Success`
                                        act = ls_task-state ).
    " more delivered than ordered is done, not more
    cl_abap_unit_assert=>assert_equals( exp = 100
                                        act = lt_task[ key = `1000102` ]-progress ).
    cl_abap_unit_assert=>assert_equals( exp = `Error`
                                        act = lt_task[ key = `1000102` ]-state ).
    cl_abap_unit_assert=>assert_initial( lt_task[ key = `1000103` ]-state ).

  ENDMETHOD.

ENDCLASS.
