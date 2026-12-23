" What the apps of the vertical lifts calculate: the tray from above, the
" stops, the combined label, where goods go, the rating of the trays, the
" lifts from the side, the orders, templates and the check of a layout.

CLASS ltcl_model DEFINITION FINAL FOR TESTING RISK LEVEL HARMLESS DURATION SHORT.

  PRIVATE SECTION.

    DATA mt_tray  TYPE zcerp_if_ewm_lift_source=>ty_t_tray.
    DATA mt_cmp   TYPE zcerp_if_ewm_lift_source=>ty_t_compartment.
    DATA mt_stock TYPE zcerp_if_ewm_lift_source=>ty_t_stock.
    DATA mt_task  TYPE zcerp_if_ewm_lift_source=>ty_t_task.

    METHODS setup.

    METHODS tray_from_above         FOR TESTING RAISING cx_static_check.
    METHODS stops_serve_all_orders  FOR TESTING RAISING cx_static_check.
    METHODS label_is_split          FOR TESTING RAISING cx_static_check.
    METHODS label_errors            FOR TESTING RAISING cx_static_check.
    METHODS putaway_where_product   FOR TESTING RAISING cx_static_check.
    METHODS putaway_into_free       FOR TESTING RAISING cx_static_check.
    METHODS trays_rated             FOR TESTING RAISING cx_static_check.
    METHODS share_and_waste         FOR TESTING RAISING cx_static_check.
    METHODS lifts_from_the_side     FOR TESTING RAISING cx_static_check.
    METHODS orders_of_the_lifts     FOR TESTING RAISING cx_static_check.
    METHODS template_keeps_locked   FOR TESTING RAISING cx_static_check.
    METHODS layout_checked          FOR TESTING RAISING cx_static_check.
    METHODS amounts                 FOR TESTING RAISING cx_static_check.

ENDCLASS.


CLASS ltcl_model IMPLEMENTATION.

  METHOD setup.

    " two lifts: L1 with a low tray that holds two products, a high tray that
    " holds little and an empty tray; L2 with one tray, blocked for putaway
    mt_tray = VALUE #( max_weight = 250 weight_unit = `KG`
      ( bin = `L1-01-01` lift = `L1` column = `01` tray = `01` height = 75 weight = 10 )
      ( bin = `L1-01-02` lift = `L1` column = `01` tray = `02` height = 300 weight = 240 )
      ( bin = `L1-01-03` lift = `L1` column = `01` tray = `03` height = 150 )
      ( bin = `L1-02-01` lift = `L1` column = `02` tray = `01` height = 75 )
      ( bin = `L2-01-01` lift = `L2` column = `01` tray = `01` height = 300 putaway_block = abap_true ) ).

    mt_cmp = VALUE #(
      ( bin = `L1-01-01` id = `A01` x = 0 y = 0 width = 6 depth = 4 product = `K-110` )
      ( bin = `L1-01-01` id = `A02` x = 6 y = 0 width = 6 depth = 4 product = `K-120` locked = abap_true )
      ( bin = `L1-01-02` id = `A01` x = 0 y = 0 width = 3 depth = 4 product = `K-130` )
      ( bin = `L1-01-02` id = `A02` x = 3 y = 0 width = 9 depth = 4 )
      ( bin = `L1-01-03` id = `A01` x = 0 y = 0 width = 6 depth = 4 )
      ( bin = `L1-01-03` id = `A02` x = 6 y = 0 width = 6 depth = 4 )
      ( bin = `L2-01-01` id = `A01` x = 0 y = 0 width = 12 depth = 4 ) ).

    mt_stock = VALUE #( unit = `PC`
      ( bin = `L1-01-01` product = `K-110` quantity = 40 )
      ( bin = `L1-01-01` product = `K-120` quantity = 25 )
      ( bin = `L1-01-02` product = `K-130` quantity = 6 ) ).

    mt_task = VALUE #( unit = `PC`
      ( task = `1` warehouse_order = `401` kind = `PICK` product = `K-110` quantity = 4 tray = `L1-01-01` lift = `L1`
        dest_hu = `800201` age = 25 )
      ( task = `2` warehouse_order = `401` kind = `PICK` product = `K-130` quantity = 2 tray = `L1-01-02` lift = `L1`
        dest_hu = `800201` age = 25 )
      ( task = `3` warehouse_order = `402` kind = `PICK` product = `K-110` quantity = 6 tray = `L1-01-01` lift = `L1`
        dest_hu = `800202` age = 20 )
      ( task = `4` warehouse_order = `404` kind = `MOVE` product = `K-130` quantity = 1 tray = `L1-01-02` lift = `L1`
        dest_bin = `PICK-02` age = 70 )
      ( task = `5` warehouse_order = `403` kind = `PICK` product = `K-110` quantity = 10 tray = `L2-01-01` lift = `L2`
        age = 15 )
      ( task = `6` kind = `PUTAWAY` product = `K-120` quantity = 12 tray = `L1-01-03` lift = `L1` age = 5 ) ).

  ENDMETHOD.

  METHOD tray_from_above.

    DATA(lt_item) = zcerp_cl_ewm_lift_model=>tray_items( bin          = `L1-01-01`
                                                         compartments = mt_cmp
                                                         stock        = mt_stock
                                                         target       = `A01` ).
    cl_abap_unit_assert=>assert_equals( exp = 2
                                        act = lines( lt_item ) ).
    " a cell is 100 mm: the second half starts at 600
    cl_abap_unit_assert=>assert_equals( exp = 600
                                        act = lt_item[ 2 ]-x ).
    cl_abap_unit_assert=>assert_equals( exp = 400
                                        act = lt_item[ 2 ]-height ).
    " the compartment to reach into is pointed out, the locked one hatched
    cl_abap_unit_assert=>assert_equals( exp = z2ui5_cl_cci_floor_plan=>cs_state-information
                                        act = lt_item[ 1 ]-state ).
    cl_abap_unit_assert=>assert_equals( exp = `40 PC`
                                        act = lt_item[ 1 ]-info ).
    cl_abap_unit_assert=>assert_true( lt_item[ 2 ]-blocked ).
    cl_abap_unit_assert=>assert_equals( exp = z2ui5_cl_cci_floor_plan=>cs_state-success
                                        act = lt_item[ 2 ]-state ).

    " a free compartment says so
    lt_item = zcerp_cl_ewm_lift_model=>tray_items( bin          = `L1-01-03`
                                                   compartments = mt_cmp
                                                   stock        = mt_stock ).
    cl_abap_unit_assert=>assert_equals( exp = `free`
                                        act = lt_item[ 1 ]-text ).

    DATA(lt_area) = zcerp_cl_ewm_lift_model=>tray_areas( ).
    cl_abap_unit_assert=>assert_equals( exp = 1200
                                        act = lt_area[ 1 ]-width ).

  ENDMETHOD.

  METHOD stops_serve_all_orders.

    DATA(lt_stop) = zcerp_cl_ewm_lift_model=>stops( tasks = mt_task
                                                    lift  = `L1` ).
    " two trays of L1; the putaway is no stop
    cl_abap_unit_assert=>assert_equals( exp = 2
                                        act = lines( lt_stop ) ).
    " the oldest work first: the replenishment of 70 minutes on L1-01-02
    cl_abap_unit_assert=>assert_equals( exp = `L1-01-02`
                                        act = lt_stop[ 1 ]-tray ).
    cl_abap_unit_assert=>assert_equals( exp = 70
                                        act = lt_stop[ 1 ]-age ).
    " one stop at L1-01-01 serves both orders
    cl_abap_unit_assert=>assert_equals( exp = `L1-01-01`
                                        act = lt_stop[ 2 ]-tray ).
    cl_abap_unit_assert=>assert_equals( exp = 2
                                        act = lines( lt_stop[ 2 ]-tasks ) ).
    cl_abap_unit_assert=>assert_equals( exp = `401, 402`
                                        act = lt_stop[ 2 ]-orders ).

    " every lift
    cl_abap_unit_assert=>assert_equals( exp = 3
                                        act = lines( zcerp_cl_ewm_lift_model=>stops( mt_task ) ) ).

  ENDMETHOD.

  METHOD label_is_split.

    DATA(ls_label) = zcerp_cl_ewm_lift_model=>label_split( ` k-120|l2301|12 ` ).
    cl_abap_unit_assert=>assert_initial( ls_label-error ).
    cl_abap_unit_assert=>assert_equals( exp = `K-120`
                                        act = ls_label-product ).
    cl_abap_unit_assert=>assert_equals( exp = `L2301`
                                        act = ls_label-batch ).
    cl_abap_unit_assert=>assert_equals( exp = 12
                                        act = ls_label-quantity ).

    " without a batch
    ls_label = zcerp_cl_ewm_lift_model=>label_split( `K-150||2.5` ).
    cl_abap_unit_assert=>assert_initial( ls_label-error ).
    cl_abap_unit_assert=>assert_initial( ls_label-batch ).
    cl_abap_unit_assert=>assert_equals( exp = '2.5'
                                        act = ls_label-quantity ).

  ENDMETHOD.

  METHOD label_errors.

    cl_abap_unit_assert=>assert_not_initial( zcerp_cl_ewm_lift_model=>label_split( `` )-error ).
    cl_abap_unit_assert=>assert_not_initial( zcerp_cl_ewm_lift_model=>label_split( `K-120` )-error ).
    cl_abap_unit_assert=>assert_not_initial( zcerp_cl_ewm_lift_model=>label_split( `|L2301|12` )-error ).
    cl_abap_unit_assert=>assert_not_initial( zcerp_cl_ewm_lift_model=>label_split( `K-120|L2301|twelve` )-error ).
    cl_abap_unit_assert=>assert_not_initial( zcerp_cl_ewm_lift_model=>label_split( `K-120|L2301|0` )-error ).

  ENDMETHOD.

  METHOD putaway_where_product.

    " the compartment that holds the product already
    DATA(ls_place) = zcerp_cl_ewm_lift_model=>putaway_place( product      = `K-130`
                                                             trays        = mt_tray
                                                             compartments = mt_cmp
                                                             stock        = mt_stock ).
    cl_abap_unit_assert=>assert_equals( exp = `L1-01-02`
                                        act = ls_place-bin ).
    cl_abap_unit_assert=>assert_equals( exp = `A01`
                                        act = ls_place-id ).

  ENDMETHOD.

  METHOD putaway_into_free.

    " a new product goes into the first free compartment
    DATA(ls_place) = zcerp_cl_ewm_lift_model=>putaway_place( product      = `K-999`
                                                             lift         = `L1`
                                                             trays        = mt_tray
                                                             compartments = mt_cmp
                                                             stock        = mt_stock ).
    cl_abap_unit_assert=>assert_equals( exp = `L1-01-02`
                                        act = ls_place-bin ).
    cl_abap_unit_assert=>assert_equals( exp = `A02`
                                        act = ls_place-id ).

    " the only tray of L2 is blocked for putaway
    ls_place = zcerp_cl_ewm_lift_model=>putaway_place( product      = `K-999`
                                                       lift         = `L2`
                                                       trays        = mt_tray
                                                       compartments = mt_cmp
                                                       stock        = mt_stock ).
    cl_abap_unit_assert=>assert_initial( ls_place ).

    cl_abap_unit_assert=>assert_equals(
        exp = 2
        act = lines( zcerp_cl_ewm_lift_model=>free_compartments( bin          = `L1-01-03`
                                                                 compartments = mt_cmp
                                                                 stock        = mt_stock ) ) ).

  ENDMETHOD.

  METHOD trays_rated.

    " goods of 120 mm and 20 kg
    DATA(lt_rating) = zcerp_cl_ewm_lift_model=>ratings( trays        = mt_tray
                                                        compartments = mt_cmp
                                                        stock        = mt_stock
                                                        height       = 120
                                                        weight       = 20 ).
    cl_abap_unit_assert=>assert_equals( exp = 5
                                        act = lines( lt_rating ) ).
    " the best: high enough with the least height given away
    cl_abap_unit_assert=>assert_equals( exp = `L1-01-03`
                                        act = lt_rating[ 1 ]-bin ).
    cl_abap_unit_assert=>assert_true( lt_rating[ 1 ]-fits ).
    cl_abap_unit_assert=>assert_equals( exp = 2
                                        act = lt_rating[ 1 ]-free ).
    " and why the others do not fit
    cl_abap_unit_assert=>assert_equals( exp = `Too heavy: 10 KG left`
                                        act = lt_rating[ bin = `L1-01-02` ]-reason ).
    cl_abap_unit_assert=>assert_equals( exp = `Too low: 75 mm for 120 mm`
                                        act = lt_rating[ bin = `L1-01-01` ]-reason ).
    cl_abap_unit_assert=>assert_equals( exp = `Blocked for putaway`
                                        act = lt_rating[ bin = `L2-01-01` ]-reason ).
    cl_abap_unit_assert=>assert_false( lt_rating[ bin = `L1-02-01` ]-fits ).

  ENDMETHOD.

  METHOD share_and_waste.

    " the low tray is full, the high one holds little in a quarter of it
    cl_abap_unit_assert=>assert_equals( exp = 1
                                        act = zcerp_cl_ewm_lift_model=>used_share( bin          = `L1-01-01`
                                                                                   compartments = mt_cmp
                                                                                   stock        = mt_stock ) ).
    DATA(lv_share) = zcerp_cl_ewm_lift_model=>used_share( bin          = `L1-01-02`
                                                          compartments = mt_cmp
                                                          stock        = mt_stock ).
    cl_abap_unit_assert=>assert_equals( exp = '0.25'
                                        act = lv_share ).
    cl_abap_unit_assert=>assert_true( zcerp_cl_ewm_lift_model=>gives_room_away( tray  = mt_tray[ 2 ]
                                                                                share = lv_share ) ).
    cl_abap_unit_assert=>assert_false( zcerp_cl_ewm_lift_model=>gives_room_away( tray  = mt_tray[ 1 ]
                                                                                 share = 0 ) ).

  ENDMETHOD.

  METHOD lifts_from_the_side.

    DATA(lt_item) = zcerp_cl_ewm_lift_model=>side_items( trays        = mt_tray
                                                         compartments = mt_cmp
                                                         stock        = mt_stock ).
    " the front column of both lifts
    cl_abap_unit_assert=>assert_equals( exp = 4
                                        act = lines( lt_item ) ).
    " one above the other, each with its rails
    cl_abap_unit_assert=>assert_equals( exp = 100
                                        act = lt_item[ key = `L1-01-02` ]-y ).
    cl_abap_unit_assert=>assert_equals( exp = 300
                                        act = lt_item[ key = `L1-01-02` ]-height ).
    cl_abap_unit_assert=>assert_equals( exp = z2ui5_cl_cci_floor_plan=>cs_state-warning
                                        act = lt_item[ key = `L1-01-02` ]-state ).
    cl_abap_unit_assert=>assert_equals( exp = z2ui5_cl_cci_floor_plan=>cs_state-success
                                        act = lt_item[ key = `L1-01-01` ]-state ).
    " the second lift beside the first
    cl_abap_unit_assert=>assert_equals( exp = 1600
                                        act = lt_item[ key = `L2-01-01` ]-x ).
    cl_abap_unit_assert=>assert_true( lt_item[ key = `L2-01-01` ]-blocked ).

    DATA(lt_area) = zcerp_cl_ewm_lift_model=>side_areas( mt_tray ).
    cl_abap_unit_assert=>assert_equals( exp = 2
                                        act = lines( lt_area ) ).
    cl_abap_unit_assert=>assert_equals( exp = `Lift L1`
                                        act = lt_area[ 1 ]-title ).

  ENDMETHOD.

  METHOD orders_of_the_lifts.

    DATA(lt_order) = zcerp_cl_ewm_lift_model=>orders( mt_task ).
    cl_abap_unit_assert=>assert_equals( exp = 5
                                        act = lines( lt_order ) ).
    " the oldest first
    cl_abap_unit_assert=>assert_equals( exp = `404`
                                        act = lt_order[ 1 ]-warehouse_order ).
    cl_abap_unit_assert=>assert_equals( exp = 2
                                        act = lt_order[ warehouse_order = `401` ]-lines ).
    cl_abap_unit_assert=>assert_equals( exp = 2
                                        act = lt_order[ warehouse_order = `401` ]-trays ).
    cl_abap_unit_assert=>assert_equals( exp = `L2`
                                        act = lt_order[ warehouse_order = `403` ]-lifts ).
    " a task without an order
    cl_abap_unit_assert=>assert_equals( exp = `PUTAWAY`
                                        act = lt_order[ warehouse_order = `-` ]-kind ).

  ENDMETHOD.

  METHOD template_keeps_locked.

    DATA(lt_template) = VALUE zcerp_if_ewm_lift_source=>ty_t_template( template = `QUARTER`
      ( id = `A01` x = 0 y = 0 width = 3 depth = 4 )
      ( id = `A02` x = 3 y = 0 width = 3 depth = 4 )
      ( id = `A03` x = 6 y = 0 width = 3 depth = 4 )
      ( id = `A04` x = 9 y = 0 width = 3 depth = 4 ) ).

    DATA(lt_cmp) = zcerp_cl_ewm_lift_model=>template_apply( bin          = `L1-01-01`
                                                            template     = lt_template
                                                            compartments = mt_cmp ).
    " the locked half stays, the two quarters under it are left out
    cl_abap_unit_assert=>assert_equals( exp = 3
                                        act = lines( lt_cmp ) ).
    cl_abap_unit_assert=>assert_true( lt_cmp[ id = `A02` ]-locked ).
    cl_abap_unit_assert=>assert_equals( exp = 6
                                        act = lt_cmp[ id = `A02` ]-width ).
    " the second quarter is free, but its name is the locked one's: it gets another
    cl_abap_unit_assert=>assert_equals( exp = 3
                                        act = lt_cmp[ id = `A05` ]-x ).
    " the quarter where the product lay keeps it
    cl_abap_unit_assert=>assert_equals( exp = `K-110`
                                        act = lt_cmp[ id = `A01` ]-product ).
    cl_abap_unit_assert=>assert_initial( zcerp_cl_ewm_lift_model=>layout_check( lt_cmp ) ).

  ENDMETHOD.

  METHOD layout_checked.

    " the compartments of a tray as laid out
    cl_abap_unit_assert=>assert_initial( zcerp_cl_ewm_lift_model=>layout_check(
        VALUE #( FOR ls_cmp IN mt_cmp WHERE ( bin = `L1-01-01` ) ( ls_cmp ) ) ) ).
    cl_abap_unit_assert=>assert_equals(
        exp = `Compartments A01 and A02 overlap.`
        act = zcerp_cl_ewm_lift_model=>layout_check( VALUE #( ( id = `A01` x = 0 y = 0 width = 6 depth = 4 )
                                                              ( id = `A02` x = 5 y = 0 width = 6 depth = 4 ) ) ) ).
    cl_abap_unit_assert=>assert_equals(
        exp = `Compartment A01 does not lie on the tray.`
        act = zcerp_cl_ewm_lift_model=>layout_check( VALUE #( ( id = `A01` x = 8 y = 0 width = 6 depth = 4 ) ) ) ).
    cl_abap_unit_assert=>assert_equals(
        exp = `The name A01 is taken twice.`
        act = zcerp_cl_ewm_lift_model=>layout_check( VALUE #( ( id = `A01` x = 0 y = 0 width = 1 depth = 1 )
                                                              ( id = `A01` x = 1 y = 0 width = 1 depth = 1 ) ) ) ).
    cl_abap_unit_assert=>assert_equals(
        exp = `Every compartment needs a name.`
        act = zcerp_cl_ewm_lift_model=>layout_check( VALUE #( ( x = 0 y = 0 width = 1 depth = 1 ) ) ) ).

  ENDMETHOD.

  METHOD amounts.

    cl_abap_unit_assert=>assert_equals( exp = `12 PC`
                                        act = zcerp_cl_ewm_lift_model=>amount_text( amount = 12
                                                                                    unit   = `PC` ) ).
    cl_abap_unit_assert=>assert_equals( exp = `2.5`
                                        act = zcerp_cl_ewm_lift_model=>amount_text( '2.500' ) ).
    cl_abap_unit_assert=>assert_equals( exp = `0`
                                        act = zcerp_cl_ewm_lift_model=>amount_text( 0 ) ).

  ENDMETHOD.

ENDCLASS.
