" What the board of the quality notifications shows, under ABAP Unit. The
" screen itself is run on the test backend, not here.

CLASS ltcl_app DEFINITION FINAL FOR TESTING RISK LEVEL HARMLESS DURATION SHORT.

  PRIVATE SECTION.

    METHODS board       FOR TESTING RAISING cx_static_check.
    METHODS pareto      FOR TESTING RAISING cx_static_check.
    METHODS moves       FOR TESTING RAISING cx_static_check.

ENDCLASS.


CLASS ltcl_app IMPLEMENTATION.

  METHOD board.

    zcerp_cl_qm_notif_app=>board_build(
      EXPORTING notifs  = VALUE #( ( notif = `1` text = `A` status = `OSNO` priority = `3` due_date = '20261201' quantity = 2 unit = `ST` )
                                   ( notif = `2` text = `B` status = `NOPR` priority = `2` due_date = '20261210' )
                                   ( notif = `3` text = `C` status = `NOCO` priority = `1` ) )
                defects = VALUE #( ( notif = `1` code_text = `Scratch` )
                                   ( notif = `1` code_text = `Scratch` )
                                   ( notif = `2` code_text = `Burr` ) )
                today   = '20261204'
      IMPORTING columns = DATA(lt_column)
                cards   = DATA(lt_card) ).

    cl_abap_unit_assert=>assert_equals( exp = 3
                                        act = lines( lt_column ) ).
    cl_abap_unit_assert=>assert_equals( exp = `1 notifications`
                                        act = lt_column[ 1 ]-info ).
    " overdue
    cl_abap_unit_assert=>assert_equals( exp = z2ui5_cl_cci_kanban=>cs_state-error
                                        act = lt_card[ 1 ]-state ).
    cl_abap_unit_assert=>assert_equals( exp = `P3, Scratch`
                                        act = lt_card[ 1 ]-tags ).
    cl_abap_unit_assert=>assert_equals( exp = `2 defects, 2 ST complained`
                                        act = lt_card[ 1 ]-text ).
    cl_abap_unit_assert=>assert_equals( exp = z2ui5_cl_cci_kanban=>cs_state-warning
                                        act = lt_card[ 2 ]-state ).
    cl_abap_unit_assert=>assert_equals( exp = `due 10.12.2026`
                                        act = lt_card[ 2 ]-info ).
    " completed: fixed
    cl_abap_unit_assert=>assert_true( lt_card[ 3 ]-disabled ).

  ENDMETHOD.

  METHOD pareto.

    DATA(lt_item) = zcerp_cl_qm_notif_app=>pareto_items( VALUE #( ( code_text = `Burr` )
                                                                  ( code_text = `Scratch` )
                                                                  ( code_text = `Burr` )
                                                                  ( code = `F009` ) ) ).
    cl_abap_unit_assert=>assert_equals( exp = 3
                                        act = lines( lt_item ) ).
    cl_abap_unit_assert=>assert_equals( exp = 2
                                        act = lt_item[ label = `Burr` ]-value ).
    cl_abap_unit_assert=>assert_equals( exp = 1
                                        act = lt_item[ label = `F009` ]-value ).

  ENDMETHOD.

  METHOD moves.

    cl_abap_unit_assert=>assert_equals( exp = `NOPR`
                                        act = zcerp_cl_qm_notif_app=>move_status( from = `OSNO` to = `NOPR` ) ).
    cl_abap_unit_assert=>assert_equals( exp = `NOCO`
                                        act = zcerp_cl_qm_notif_app=>move_status( from = `OSNO` to = `NOCO` ) ).
    cl_abap_unit_assert=>assert_initial( zcerp_cl_qm_notif_app=>move_status( from = `NOCO` to = `NOPR` ) ).
    cl_abap_unit_assert=>assert_initial( zcerp_cl_qm_notif_app=>move_status( from = `NOPR` to = `NOPR` ) ).

  ENDMETHOD.

ENDCLASS.
