" What the transfer posting decides before it posts, under ABAP Unit. The
" screen itself is run on the test backend, not here.

CLASS ltcl_app DEFINITION FINAL FOR TESTING RISK LEVEL HARMLESS DURATION SHORT.

  PRIVATE SECTION.

    METHODS stock
      RETURNING
        VALUE(result) TYPE zcerp_if_im_move_source=>ty_s_stock.

    METHODS movement_types      FOR TESTING RAISING cx_static_check.
    METHODS available_by_type   FOR TESTING RAISING cx_static_check.
    METHODS quantities_typed    FOR TESTING RAISING cx_static_check.
    METHODS check_ok            FOR TESTING RAISING cx_static_check.
    METHODS check_quantity      FOR TESTING RAISING cx_static_check.
    METHODS check_location      FOR TESTING RAISING cx_static_check.
    METHODS check_plant         FOR TESTING RAISING cx_static_check.
    METHODS check_issue         FOR TESTING RAISING cx_static_check.
    METHODS check_nothing_chosen FOR TESTING RAISING cx_static_check.
    METHODS check_reservation   FOR TESTING RAISING cx_static_check.
    METHODS check_serials       FOR TESTING RAISING cx_static_check.

ENDCLASS.


CLASS ltcl_app IMPLEMENTATION.

  METHOD stock.

    result = VALUE #( material = `P-100` plant = `1000` location = `0001`
                      unrestricted = 120 inspection = 10 blocked = 5 unit = `ST` ).

  ENDMETHOD.

  METHOD movement_types.

    cl_abap_unit_assert=>assert_equals(
        exp = `311`
        act = zcerp_cl_im_move_app=>movement_of( zcerp_cl_im_move_app=>cs_kind-location ) ).
    cl_abap_unit_assert=>assert_equals(
        exp = `301`
        act = zcerp_cl_im_move_app=>movement_of( zcerp_cl_im_move_app=>cs_kind-plant ) ).
    cl_abap_unit_assert=>assert_equals(
        exp = `343`
        act = zcerp_cl_im_move_app=>movement_of( kind       = zcerp_cl_im_move_app=>cs_kind-stock_type
                                                 stock_move = `343` ) ).
    " a stock type change takes only the four movement types it knows
    cl_abap_unit_assert=>assert_initial(
        zcerp_cl_im_move_app=>movement_of( kind       = zcerp_cl_im_move_app=>cs_kind-stock_type
                                           stock_move = `311` ) ).
    cl_abap_unit_assert=>assert_equals(
        exp = `201`
        act = zcerp_cl_im_move_app=>movement_of( kind     = zcerp_cl_im_move_app=>cs_kind-issue
                                                 receiver = zcerp_cl_im_move_app=>cs_receiver-cost_center ) ).
    cl_abap_unit_assert=>assert_equals(
        exp = `261`
        act = zcerp_cl_im_move_app=>movement_of( kind     = zcerp_cl_im_move_app=>cs_kind-issue
                                                 receiver = zcerp_cl_im_move_app=>cs_receiver-order ) ).
    cl_abap_unit_assert=>assert_equals(
        exp = zcerp_if_im_move_source=>cs_movement-reservation
        act = zcerp_cl_im_move_app=>movement_of( kind     = zcerp_cl_im_move_app=>cs_kind-issue
                                                 receiver = zcerp_cl_im_move_app=>cs_receiver-reservation ) ).
    cl_abap_unit_assert=>assert_initial( zcerp_cl_im_move_app=>movement_of( `NONSENSE` ) ).

  ENDMETHOD.

  METHOD available_by_type.

    cl_abap_unit_assert=>assert_equals( exp = 120
                                        act = zcerp_cl_im_move_app=>available_of( stock         = stock( )
                                                                                  movement_type = `311` ) ).
    cl_abap_unit_assert=>assert_equals( exp = 10
                                        act = zcerp_cl_im_move_app=>available_of( stock         = stock( )
                                                                                  movement_type = `321` ) ).
    cl_abap_unit_assert=>assert_equals( exp = 5
                                        act = zcerp_cl_im_move_app=>available_of( stock         = stock( )
                                                                                  movement_type = `343` ) ).
    " back into quality or blocked takes from the unrestricted stock
    cl_abap_unit_assert=>assert_equals( exp = 120
                                        act = zcerp_cl_im_move_app=>available_of( stock         = stock( )
                                                                                  movement_type = `344` ) ).

  ENDMETHOD.

  METHOD quantities_typed.

    cl_abap_unit_assert=>assert_equals( exp = 12
                                        act = zcerp_cl_im_move_app=>quantity_of( `12` ) ).
    cl_abap_unit_assert=>assert_equals( exp = '12.5'
                                        act = zcerp_cl_im_move_app=>quantity_of( ` 12,5 ` ) ).
    cl_abap_unit_assert=>assert_equals( exp = '0.25'
                                        act = zcerp_cl_im_move_app=>quantity_of( `0.25` ) ).
    cl_abap_unit_assert=>assert_equals( exp = -1
                                        act = zcerp_cl_im_move_app=>quantity_of( `` ) ).
    cl_abap_unit_assert=>assert_equals( exp = -1
                                        act = zcerp_cl_im_move_app=>quantity_of( `twelve` ) ).
    cl_abap_unit_assert=>assert_equals( exp = '1000.5'
                                        act = zcerp_cl_im_move_app=>quantity_of( `1.000,5` ) ).
    cl_abap_unit_assert=>assert_equals( exp = '1000.5'
                                        act = zcerp_cl_im_move_app=>quantity_of( `1000.5` ) ).
    cl_abap_unit_assert=>assert_equals( exp = -1
                                        act = zcerp_cl_im_move_app=>quantity_of( `1,2.3.4` ) ).
    cl_abap_unit_assert=>assert_equals( exp = -1
                                        act = zcerp_cl_im_move_app=>quantity_of( `-3` ) ).

  ENDMETHOD.

  METHOD check_ok.

    cl_abap_unit_assert=>assert_initial( zcerp_cl_im_move_app=>posting_check(
        posting = VALUE #( movement_type = `311` material = `P-100` plant = `1000` location = `0001`
                           quantity = 120 unit = `ST` to_plant = `1000` to_location = `0002` )
        stock   = stock( ) ) ).

  ENDMETHOD.

  METHOD check_quantity.

    DATA(lt_message) = zcerp_cl_im_move_app=>posting_check(
        posting = VALUE #( movement_type = `311` location = `0001` quantity = 0 to_location = `0002` )
        stock   = stock( ) ).
    cl_abap_unit_assert=>assert_equals( exp = 1
                                        act = lines( lt_message ) ).

    " more than the quality inspection stock has
    lt_message = zcerp_cl_im_move_app=>posting_check(
        posting = VALUE #( movement_type = `321` location = `0001` quantity = 11 )
        stock   = stock( ) ).
    cl_abap_unit_assert=>assert_equals( exp = `Only 10 ST available.`
                                        act = lt_message[ 1 ] ).

  ENDMETHOD.

  METHOD check_location.

    cl_abap_unit_assert=>assert_not_initial( zcerp_cl_im_move_app=>posting_check(
        posting = VALUE #( movement_type = `311` location = `0001` quantity = 1 )
        stock   = stock( ) ) ).
    cl_abap_unit_assert=>assert_not_initial( zcerp_cl_im_move_app=>posting_check(
        posting = VALUE #( movement_type = `311` location = `0001` quantity = 1 to_location = `0001` )
        stock   = stock( ) ) ).

  ENDMETHOD.

  METHOD check_plant.

    cl_abap_unit_assert=>assert_equals( exp = 2
                                        act = lines( zcerp_cl_im_move_app=>posting_check(
                                            posting = VALUE #( movement_type = `301` plant = `1000`
                                                               location = `0001` quantity = 1 )
                                            stock   = stock( ) ) ) ).
    cl_abap_unit_assert=>assert_not_initial( zcerp_cl_im_move_app=>posting_check(
        posting = VALUE #( movement_type = `301` plant = `1000` location = `0001` quantity = 1
                           to_plant = `1000` to_location = `0002` )
        stock   = stock( ) ) ).
    cl_abap_unit_assert=>assert_initial( zcerp_cl_im_move_app=>posting_check(
        posting = VALUE #( movement_type = `301` plant = `1000` location = `0001` quantity = 1
                           to_plant = `2000` to_location = `0001` )
        stock   = stock( ) ) ).

  ENDMETHOD.

  METHOD check_issue.

    DATA(lt_message) = zcerp_cl_im_move_app=>posting_check(
        posting = VALUE #( movement_type = `201` quantity = 1 )
        stock   = stock( ) ).
    cl_abap_unit_assert=>assert_equals( exp = `Enter the cost center.`
                                        act = lt_message[ 1 ] ).
    lt_message = zcerp_cl_im_move_app=>posting_check(
        posting = VALUE #( movement_type = `261` quantity = 1 )
        stock   = stock( ) ).
    cl_abap_unit_assert=>assert_equals( exp = `Enter the order.`
                                        act = lt_message[ 1 ] ).
    cl_abap_unit_assert=>assert_initial( zcerp_cl_im_move_app=>posting_check(
        posting = VALUE #( movement_type = `261` quantity = 1 order_id = `1000123` )
        stock   = stock( ) ) ).

  ENDMETHOD.

  METHOD check_nothing_chosen.

    cl_abap_unit_assert=>assert_equals( exp = 1
                                        act = lines( zcerp_cl_im_move_app=>posting_check(
                                            posting = VALUE #( quantity = 1 )
                                            stock   = stock( ) ) ) ).

  ENDMETHOD.

  METHOD check_reservation.

    DATA(lt_message) = zcerp_cl_im_move_app=>posting_check(
        posting = VALUE #( movement_type = zcerp_if_im_move_source=>cs_movement-reservation
                           quantity      = 1
                           reservation   = `4711` )
        stock   = stock( ) ).
    cl_abap_unit_assert=>assert_equals( exp = `Enter the reservation and the item.`
                                        act = lt_message[ 1 ] ).
    cl_abap_unit_assert=>assert_initial( zcerp_cl_im_move_app=>posting_check(
        posting = VALUE #( movement_type    = zcerp_if_im_move_source=>cs_movement-reservation
                           quantity         = 1
                           reservation      = `4711`
                           reservation_item = `1` )
        stock   = stock( ) ) ).

  ENDMETHOD.

  METHOD check_serials.

    " two pieces, one serial number
    cl_abap_unit_assert=>assert_not_initial( zcerp_cl_im_move_app=>posting_check(
        posting = VALUE #( movement_type = `201` quantity = 2 cost_center = `4711`
                           serials       = VALUE #( ( `SN-1` ) ) )
        stock   = stock( ) ) ).
    cl_abap_unit_assert=>assert_initial( zcerp_cl_im_move_app=>posting_check(
        posting = VALUE #( movement_type = `201` quantity = 2 cost_center = `4711`
                           serials       = VALUE #( ( `SN-1` ) ( `SN-2` ) ) )
        stock   = stock( ) ) ).

  ENDMETHOD.

ENDCLASS.
