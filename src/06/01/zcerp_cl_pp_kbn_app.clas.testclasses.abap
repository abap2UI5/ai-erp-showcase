" The decisions of the kanban board: which moves are allowed, the columns
" and the cards - static, without a client.

CLASS ltcl_board DEFINITION FINAL FOR TESTING RISK LEVEL HARMLESS DURATION SHORT.

  PRIVATE SECTION.
    METHODS forward_allowed   FOR TESTING RAISING cx_static_check.
    METHODS backward_refused  FOR TESTING RAISING cx_static_check.
    METHODS in_house_transit  FOR TESTING RAISING cx_static_check.
    METHODS columns_counted   FOR TESTING RAISING cx_static_check.
    METHODS cards_texts       FOR TESTING RAISING cx_static_check.

ENDCLASS.


CLASS ltcl_board IMPLEMENTATION.

  METHOD forward_allowed.

    cl_abap_unit_assert=>assert_initial( zcerp_cl_pp_kbn_app=>move_check( from = `2` to = `3` strategy = `EXTERNAL` ) ).
    cl_abap_unit_assert=>assert_initial( zcerp_cl_pp_kbn_app=>move_check( from = `3` to = `5` strategy = `INHOUSE` ) ).
    cl_abap_unit_assert=>assert_initial( zcerp_cl_pp_kbn_app=>move_check( from = `5` to = `6` strategy = `EXTERNAL` ) ).
    " in use starts again: empty is the signal
    cl_abap_unit_assert=>assert_initial( zcerp_cl_pp_kbn_app=>move_check( from = `6` to = `2` strategy = `EXTERNAL` ) ).
    cl_abap_unit_assert=>assert_initial( zcerp_cl_pp_kbn_app=>move_check( from = `5` to = `2` strategy = `TRANSFER` ) ).

  ENDMETHOD.

  METHOD backward_refused.

    cl_abap_unit_assert=>assert_not_initial( zcerp_cl_pp_kbn_app=>move_check( from = `5` to = `3` strategy = `EXTERNAL` ) ).
    cl_abap_unit_assert=>assert_not_initial( zcerp_cl_pp_kbn_app=>move_check( from = `3` to = `2` strategy = `EXTERNAL` ) ).
    cl_abap_unit_assert=>assert_not_initial( zcerp_cl_pp_kbn_app=>move_check( from = `6` to = `4` strategy = `EXTERNAL` ) ).
    cl_abap_unit_assert=>assert_not_initial( zcerp_cl_pp_kbn_app=>move_check( from = `2` to = `9` strategy = `EXTERNAL` ) ).

  ENDMETHOD.

  METHOD in_house_transit.

    cl_abap_unit_assert=>assert_not_initial( zcerp_cl_pp_kbn_app=>move_check( from = `3` to = `4` strategy = `INHOUSE` ) ).
    cl_abap_unit_assert=>assert_initial( zcerp_cl_pp_kbn_app=>move_check( from = `3` to = `4` strategy = `EXTERNAL` ) ).

  ENDMETHOD.

  METHOD columns_counted.

    DATA(lt_column) = zcerp_cl_pp_kbn_app=>columns_map( VALUE #( ( container = `1` status = `2` )
                                                                ( container = `2` status = `2` )
                                                                ( container = `3` status = `5` ) ) ).
    cl_abap_unit_assert=>assert_equals( exp = 6
                                        act = lines( lt_column ) ).
    cl_abap_unit_assert=>assert_equals( exp = `Empty`
                                        act = lt_column[ 1 ]-title ).
    cl_abap_unit_assert=>assert_equals( exp = `2 containers`
                                        act = lt_column[ key = `2` ]-info ).
    cl_abap_unit_assert=>assert_equals( exp = `Warning`
                                        act = lt_column[ key = `2` ]-state ).
    " nothing waits: folded away
    cl_abap_unit_assert=>assert_true( lt_column[ key = `1` ]-collapsed ).

  ENDMETHOD.

  METHOD cards_texts.

    DATA(lt_card) = zcerp_cl_pp_kbn_app=>cards_map( VALUE #(
        ( container = `10003` cycle = `1` number = `3` material = `R-300` description = `Pipe` status = `2`
          cycle_quantity = 25 unit = `M` supply_area = `PSA-TURN` strategy = `EXTERNAL`
          element_kind = `PO` element = `4500000101` changed_date = '20261203' changed_time = '135000' ) ) ).
    cl_abap_unit_assert=>assert_equals( exp = `R-300 Pipe`
                                        act = lt_card[ 1 ]-title ).
    cl_abap_unit_assert=>assert_equals( exp = `Purchase order 4500000101`
                                        act = lt_card[ 1 ]-text ).
    cl_abap_unit_assert=>assert_equals( exp = `25 M · since 03.12. 13:50`
                                        act = lt_card[ 1 ]-info ).
    cl_abap_unit_assert=>assert_equals( exp = `PSA-TURN, External procurement`
                                        act = lt_card[ 1 ]-tags ).

  ENDMETHOD.

ENDCLASS.
