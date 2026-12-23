" What the notification board makes of the notifications, under ABAP Unit:
" the column of a notification, what a move posts, the cards and the
" columns. The screen itself is run on the test backend, not here.

CLASS ltcl_app DEFINITION FINAL FOR TESTING RISK LEVEL HARMLESS DURATION SHORT.

  PRIVATE SECTION.

    METHODS notifs
      RETURNING
        VALUE(result) TYPE zcerp_if_pm_ntf_source=>ty_t_notif.

    METHODS stage_of_notif FOR TESTING RAISING cx_static_check.
    METHODS moves          FOR TESTING RAISING cx_static_check.
    METHODS cards          FOR TESTING RAISING cx_static_check.
    METHODS columns        FOR TESTING RAISING cx_static_check.

ENDCLASS.


CLASS ltcl_app IMPLEMENTATION.

  METHOD notifs.

    result = VALUE #( ( notif = `1` text = `Coupling running rough` priority = `1` breakdown = abap_true date = '20261201'
                        equipment_text = `Centrifugal pump P-101` damage = `Wear` part = `Coupling` )
                      ( notif = `2` text = `Change filter` priority = `3` funct_loc = `1000-CA-CP` order = `4000001` )
                      ( notif = `3` text = `Replace bearing` priority = `2` breakdown = abap_true order = `4000002`
                        order_released = abap_true )
                      ( notif = `4` text = `Belt replaced` priority = `2` breakdown = abap_true completed = abap_true ) ).

  ENDMETHOD.

  METHOD stage_of_notif.

    DATA(lt_notif) = notifs( ).
    cl_abap_unit_assert=>assert_equals( exp = zcerp_cl_pm_board_app=>c_stage-open
                                        act = zcerp_cl_pm_board_app=>stage_of( lt_notif[ 1 ] ) ).
    cl_abap_unit_assert=>assert_equals( exp = zcerp_cl_pm_board_app=>c_stage-order
                                        act = zcerp_cl_pm_board_app=>stage_of( lt_notif[ 2 ] ) ).
    cl_abap_unit_assert=>assert_equals( exp = zcerp_cl_pm_board_app=>c_stage-work
                                        act = zcerp_cl_pm_board_app=>stage_of( lt_notif[ 3 ] ) ).
    cl_abap_unit_assert=>assert_equals( exp = zcerp_cl_pm_board_app=>c_stage-done
                                        act = zcerp_cl_pm_board_app=>stage_of( lt_notif[ 4 ] ) ).

  ENDMETHOD.

  METHOD moves.

    cl_abap_unit_assert=>assert_equals(
        exp = VALUE string_table( ( zcerp_cl_pm_board_app=>c_action-create ) )
        act = zcerp_cl_pm_board_app=>actions( from = zcerp_cl_pm_board_app=>c_stage-open
                                              to   = zcerp_cl_pm_board_app=>c_stage-order ) ).
    cl_abap_unit_assert=>assert_equals(
        exp = VALUE string_table( ( zcerp_cl_pm_board_app=>c_action-create ) ( zcerp_cl_pm_board_app=>c_action-release ) )
        act = zcerp_cl_pm_board_app=>actions( from = zcerp_cl_pm_board_app=>c_stage-open
                                              to   = zcerp_cl_pm_board_app=>c_stage-work ) ).
    cl_abap_unit_assert=>assert_equals(
        exp = VALUE string_table( ( zcerp_cl_pm_board_app=>c_action-release ) )
        act = zcerp_cl_pm_board_app=>actions( from = zcerp_cl_pm_board_app=>c_stage-order
                                              to   = zcerp_cl_pm_board_app=>c_stage-work ) ).
    cl_abap_unit_assert=>assert_equals(
        exp = VALUE string_table( ( zcerp_cl_pm_board_app=>c_action-close ) )
        act = zcerp_cl_pm_board_app=>actions( from = zcerp_cl_pm_board_app=>c_stage-work
                                              to   = zcerp_cl_pm_board_app=>c_stage-done ) ).

    " back is not possible
    cl_abap_unit_assert=>assert_initial( zcerp_cl_pm_board_app=>actions( from = zcerp_cl_pm_board_app=>c_stage-work
                                                                         to   = zcerp_cl_pm_board_app=>c_stage-open ) ).
    cl_abap_unit_assert=>assert_initial( zcerp_cl_pm_board_app=>actions( from = zcerp_cl_pm_board_app=>c_stage-done
                                                                         to   = zcerp_cl_pm_board_app=>c_stage-work ) ).
    cl_abap_unit_assert=>assert_initial( zcerp_cl_pm_board_app=>actions( from = zcerp_cl_pm_board_app=>c_stage-open
                                                                         to   = zcerp_cl_pm_board_app=>c_stage-open ) ).

  ENDMETHOD.

  METHOD cards.

    DATA(lt_card) = zcerp_cl_pm_board_app=>cards_map( notifs( ) ).

    cl_abap_unit_assert=>assert_equals( exp = 4
                                        act = lines( lt_card ) ).
    DATA(ls_card) = lt_card[ key = `1` ].
    cl_abap_unit_assert=>assert_equals( exp = zcerp_cl_pm_board_app=>c_stage-open
                                        act = ls_card-column ).
    cl_abap_unit_assert=>assert_equals( exp = `Centrifugal pump P-101`
                                        act = ls_card-subtitle ).
    cl_abap_unit_assert=>assert_equals( exp = `Wear - Coupling`
                                        act = ls_card-text ).
    cl_abap_unit_assert=>assert_equals( exp = `1 of 01.12.2026`
                                        act = ls_card-info ).
    cl_abap_unit_assert=>assert_equals( exp = z2ui5_cl_cci_kanban=>cs_state-error
                                        act = ls_card-state ).
    cl_abap_unit_assert=>assert_equals( exp = `Prio 1, Breakdown`
                                        act = ls_card-tags ).

    " no equipment: the functional location
    cl_abap_unit_assert=>assert_equals( exp = `1000-CA-CP`
                                        act = lt_card[ key = `2` ]-subtitle ).
    cl_abap_unit_assert=>assert_equals( exp = `Prio 2, Breakdown, Order 4000002`
                                        act = lt_card[ key = `3` ]-tags ).

    " completed stays completed
    cl_abap_unit_assert=>assert_equals( exp = abap_true
                                        act = lt_card[ key = `4` ]-disabled ).
    cl_abap_unit_assert=>assert_equals( exp = z2ui5_cl_cci_kanban=>cs_state-success
                                        act = lt_card[ key = `4` ]-state ).

  ENDMETHOD.

  METHOD columns.

    DATA(lt_column) = zcerp_cl_pm_board_app=>columns_build( notifs( ) ).

    cl_abap_unit_assert=>assert_equals( exp = 4
                                        act = lines( lt_column ) ).
    cl_abap_unit_assert=>assert_equals( exp = `1 with breakdown`
                                        act = lt_column[ key = zcerp_cl_pm_board_app=>c_stage-open ]-info ).
    cl_abap_unit_assert=>assert_equals( exp = `no breakdown`
                                        act = lt_column[ key = zcerp_cl_pm_board_app=>c_stage-order ]-info ).
    cl_abap_unit_assert=>assert_equals( exp = 4
                                        act = lt_column[ key = zcerp_cl_pm_board_app=>c_stage-work ]-limit ).
    cl_abap_unit_assert=>assert_equals( exp = abap_true
                                        act = lt_column[ key = zcerp_cl_pm_board_app=>c_stage-done ]-collapsed ).

  ENDMETHOD.

ENDCLASS.
