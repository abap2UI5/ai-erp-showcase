" What the board of the inbound monitor shows, under ABAP Unit. The screen
" itself is run on the test backend, not here.

CLASS ltcl_app DEFINITION FINAL FOR TESTING RISK LEVEL HARMLESS DURATION SHORT.

  PRIVATE SECTION.

    METHODS stages FOR TESTING RAISING cx_static_check.
    METHODS board  FOR TESTING RAISING cx_static_check.
    METHODS funnel FOR TESTING RAISING cx_static_check.

    METHODS deliveries
      RETURNING
        VALUE(result) TYPE zcerp_if_ewm_inb_source=>ty_t_delivery.

    METHODS items
      RETURNING
        VALUE(result) TYPE zcerp_if_ewm_inb_source=>ty_t_item.

ENDCLASS.


CLASS ltcl_app IMPLEMENTATION.

  METHOD deliveries.

    " overdue, due soon, arrived, in putaway, put away
    result = VALUE #( ( delivery = `1` supplier = `A` door = `D01` stage_bin = `GR-01` planned_minutes = -75
                        planned_text = `04.12. 09:00` status_gr = `1` status_putaway = `1` )
                      ( delivery = `2` supplier = `B` planned_minutes = 45 planned_text = `04.12. 11:00`
                        status_gr = `1` status_putaway = `1` )
                      ( delivery = `3` supplier = `C` planned_minutes = -40 arrived = abap_true arrived_text = `04.12. 09:50`
                        status_gr = `1` status_putaway = `1` )
                      ( delivery = `4` supplier = `D` planned_minutes = -150 arrived = abap_true
                        status_gr = `9` status_putaway = `2` )
                      ( delivery = `5` supplier = `E` planned_minutes = -1500 arrived = abap_true
                        status_gr = `9` status_putaway = `9` ) ).

  ENDMETHOD.

  METHOD items.

    result = VALUE #( ( delivery = `1` item = `10` product = `R-300` status_gr = `1` status_putaway = `1` )
                      ( delivery = `2` item = `10` product = `P-200` status_gr = `1` status_putaway = `1` )
                      ( delivery = `3` item = `10` product = `P-200` status_gr = `1` status_putaway = `1` )
                      ( delivery = `3` item = `20` product = `V-500` status_gr = `1` status_putaway = `1` )
                      ( delivery = `4` item = `10` product = `C-200` status_gr = `9` status_putaway = `1` )
                      ( delivery = `4` item = `20` product = `P-100` status_gr = `9` status_putaway = `9` )
                      ( delivery = `5` item = `10` product = `V-500` status_gr = `9` status_putaway = `9` ) ).

  ENDMETHOD.

  METHOD stages.

    DATA(lt_delivery) = deliveries( ).

    cl_abap_unit_assert=>assert_equals( exp = zcerp_cl_ewm_inb_app=>c_stage-expected
                                        act = zcerp_cl_ewm_inb_app=>stage_of( lt_delivery[ 1 ] ) ).
    cl_abap_unit_assert=>assert_equals( exp = zcerp_cl_ewm_inb_app=>c_stage-arrived
                                        act = zcerp_cl_ewm_inb_app=>stage_of( lt_delivery[ 3 ] ) ).
    cl_abap_unit_assert=>assert_equals( exp = zcerp_cl_ewm_inb_app=>c_stage-putaway
                                        act = zcerp_cl_ewm_inb_app=>stage_of( lt_delivery[ 4 ] ) ).
    cl_abap_unit_assert=>assert_equals( exp = zcerp_cl_ewm_inb_app=>c_stage-done
                                        act = zcerp_cl_ewm_inb_app=>stage_of( lt_delivery[ 5 ] ) ).
    " received in part: in putaway as well
    cl_abap_unit_assert=>assert_equals( exp = zcerp_cl_ewm_inb_app=>c_stage-putaway
                                        act = zcerp_cl_ewm_inb_app=>stage_of( VALUE #( arrived   = abap_true
                                                                                      status_gr = `2` ) ) ).

  ENDMETHOD.

  METHOD board.

    zcerp_cl_ewm_inb_app=>board_build( EXPORTING deliveries = deliveries( )
                                                 items      = items( )
                                       IMPORTING columns    = DATA(lt_column)
                                                 cards      = DATA(lt_card) ).

    cl_abap_unit_assert=>assert_equals( exp = 4
                                        act = lines( lt_column ) ).
    cl_abap_unit_assert=>assert_equals( exp = `2 inbound deliveries`
                                        act = lt_column[ 1 ]-info ).
    cl_abap_unit_assert=>assert_equals( exp = 5
                                        act = lines( lt_card ) ).

    " overdue
    cl_abap_unit_assert=>assert_equals( exp = z2ui5_cl_cci_kanban=>cs_state-error
                                        act = lt_card[ 1 ]-state ).
    cl_abap_unit_assert=>assert_equals( exp = `overdue since 04.12. 09:00`
                                        act = lt_card[ 1 ]-info ).
    cl_abap_unit_assert=>assert_equals( exp = `Door D01 - GR-01`
                                        act = lt_card[ 1 ]-subtitle ).
    cl_abap_unit_assert=>assert_equals( exp = `1 item`
                                        act = lt_card[ 1 ]-text ).
    cl_abap_unit_assert=>assert_equals( exp = `1 inbound delivery`
                                        act = lt_column[ 2 ]-info ).
    " due within the hour
    cl_abap_unit_assert=>assert_equals( exp = z2ui5_cl_cci_kanban=>cs_state-warning
                                        act = lt_card[ 2 ]-state ).
    cl_abap_unit_assert=>assert_equals( exp = `planned 04.12. 11:00`
                                        act = lt_card[ 2 ]-info ).
    " arrived, two products
    cl_abap_unit_assert=>assert_equals( exp = `P-200, V-500`
                                        act = lt_card[ 3 ]-tags ).
    cl_abap_unit_assert=>assert_equals( exp = `2 items`
                                        act = lt_card[ 3 ]-text ).
    " in putaway
    cl_abap_unit_assert=>assert_equals( exp = `2 items, 2 received, 1 put away`
                                        act = lt_card[ 4 ]-text ).
    cl_abap_unit_assert=>assert_equals( exp = z2ui5_cl_cci_kanban=>cs_state-success
                                        act = lt_card[ 5 ]-state ).
    " the board only shows
    LOOP AT lt_card INTO DATA(ls_card).
      cl_abap_unit_assert=>assert_true( ls_card-disabled ).
    ENDLOOP.

  ENDMETHOD.

  METHOD funnel.

    DATA(lt_step) = zcerp_cl_ewm_inb_app=>funnel_steps( deliveries = deliveries( )
                                                        items      = items( ) ).

    cl_abap_unit_assert=>assert_equals( exp = 4
                                        act = lines( lt_step ) ).
    cl_abap_unit_assert=>assert_equals( exp = `Notified`
                                        act = lt_step[ 1 ]-label ).
    cl_abap_unit_assert=>assert_equals( exp = 7
                                        act = lt_step[ 1 ]-value ).
    cl_abap_unit_assert=>assert_equals( exp = 5
                                        act = lt_step[ 2 ]-value ).
    cl_abap_unit_assert=>assert_equals( exp = 3
                                        act = lt_step[ 3 ]-value ).
    cl_abap_unit_assert=>assert_equals( exp = 2
                                        act = lt_step[ 4 ]-value ).

  ENDMETHOD.

ENDCLASS.
