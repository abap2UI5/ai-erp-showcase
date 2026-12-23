" The forklifts and the open tasks on the plan: two lanes side by side, a
" wall of a lane between them and the gate below.

CLASS ltcl_traffic DEFINITION FINAL FOR TESTING RISK LEVEL HARMLESS DURATION SHORT.

  PRIVATE SECTION.

    DATA mt_item TYPE z2ui5_cl_cci_floor_plan=>ty_t_item.
    DATA mt_area TYPE z2ui5_cl_cci_floor_plan=>ty_t_area.

    METHODS setup.
    METHODS forklift_on_its_lane FOR TESTING.
    METHODS forklift_at_the_gate FOR TESTING.
    METHODS nobody_logged_on_is_grey FOR TESTING.
    METHODS way_around_the_lanes FOR TESTING.
    METHODS way_of_a_forklift FOR TESTING.
    METHODS many_ways_without_titles FOR TESTING.
    METHODS ways_of_one_forklift FOR TESTING.
    METHODS no_ways_unless_asked FOR TESTING.
    METHODS hall_in_3d FOR TESTING.

ENDCLASS.


CLASS ltcl_traffic IMPLEMENTATION.

  METHOD setup.

    mt_item = VALUE #( ( key = `L1` x = 2  y = 2 width = '2.6' height = 8 )
                       ( key = `L2` x = 5  y = 2 width = '2.6' height = 8 )
                       ( key = `L3` x = 8  y = 2 width = '2.6' height = 8 ) ).
    mt_area = zcerp_cl_ewm_whm_plan=>areas( areas = VALUE #( ( area = `A` title = `Lane A` x = 0 y = 0 width = 13 height = 20 ) )
                                           gates = VALUE #( ( gate = `G1` title = `Door 1` x = 6 y = 17 ) ) ).

  ENDMETHOD.

  METHOD forklift_on_its_lane.

    DATA(ls_traffic) = zcerp_cl_ewm_whm_plan=>traffic(
        items     = mt_item
        areas     = mt_area
        resources = VALUE #( ( resource = `FS01` user = `U1` last_bin = `L2` tasks_hour = 6 ) )
        tasks     = VALUE #( ) ).

    DATA(ls_marker) = ls_traffic-markers[ 1 ].
    cl_abap_unit_assert=>assert_equals( exp = `L2`
                                        act = ls_marker-at ).
    cl_abap_unit_assert=>assert_equals( exp = `01`
                                        act = ls_marker-text ).
    cl_abap_unit_assert=>assert_equals( exp = `FS01 6/h`
                                        act = ls_marker-title ).
    cl_abap_unit_assert=>assert_not_initial( ls_marker-color ).

  ENDMETHOD.

  METHOD forklift_at_the_gate.

    " a gate is no item: the dot sits at the centre of its box
    DATA(ls_traffic) = zcerp_cl_ewm_whm_plan=>traffic(
        items     = mt_item
        areas     = mt_area
        resources = VALUE #( ( resource = `FS01` user = `U1` last_bin = `G1` )
                             ( resource = `FS02` user = `U2` last_bin = `ELSEWHERE` ) )
        tasks     = VALUE #( ) ).

    cl_abap_unit_assert=>assert_equals( exp = 1
                                        act = lines( ls_traffic-markers ) ).
    cl_abap_unit_assert=>assert_equals( exp = CONV z2ui5_cl_cci_floor_plan=>ty_number( 6 )
                                        act = ls_traffic-markers[ 1 ]-x ).
    cl_abap_unit_assert=>assert_equals( exp = CONV z2ui5_cl_cci_floor_plan=>ty_number( 17 )
                                        act = ls_traffic-markers[ 1 ]-y ).

  ENDMETHOD.

  METHOD nobody_logged_on_is_grey.

    DATA(ls_traffic) = zcerp_cl_ewm_whm_plan=>traffic(
        items     = mt_item
        areas     = mt_area
        resources = VALUE #( ( resource = `FS03` last_bin = `L1` ) )
        tasks     = VALUE #( ) ).

    cl_abap_unit_assert=>assert_true( ls_traffic-markers[ 1 ]-disabled ).
    cl_abap_unit_assert=>assert_initial( ls_traffic-markers[ 1 ]-color ).
    cl_abap_unit_assert=>assert_equals( exp = `FS03`
                                        act = ls_traffic-markers[ 1 ]-title ).

  ENDMETHOD.

  METHOD way_around_the_lanes.

    " from the middle lane to the gate: a way of at least two points, as
    " long as it is, with an arrow; a task without a place on the plan is
    " no way
    DATA(ls_traffic) = zcerp_cl_ewm_whm_plan=>traffic(
        items     = mt_item
        areas     = mt_area
        resources = VALUE #( )
        tasks     = VALUE #( ( task = `T1` source_bin = `L2` dest_bin = `G1` )
                             ( task = `T2` source_bin = `L2` dest_bin = `NOWHERE` ) ) ).

    cl_abap_unit_assert=>assert_equals( exp = 1
                                        act = lines( ls_traffic-lines ) ).
    DATA(ls_line) = ls_traffic-lines[ 1 ].
    cl_abap_unit_assert=>assert_true( xsdbool( lines( ls_line-points ) >= 2 ) ).
    cl_abap_unit_assert=>assert_true( ls_line-arrow ).
    cl_abap_unit_assert=>assert_true( ls_line-dashed ).
    cl_abap_unit_assert=>assert_char_cp( exp = `* m`
                                         act = ls_line-title ).

  ENDMETHOD.

  METHOD way_of_a_forklift.

    " the task of an order a forklift has: in the colour of its dot
    DATA(ls_traffic) = zcerp_cl_ewm_whm_plan=>traffic(
        items     = mt_item
        areas     = mt_area
        resources = VALUE #( ( resource = `FS01` user = `U1` last_bin = `L1` ) )
        tasks     = VALUE #( ( task = `T1` warehouse_order = `O1` source_bin = `L3` dest_bin = `G1` ) )
        orders    = VALUE #( ( warehouse_order = `O1` resource = `FS01` ) ) ).

    cl_abap_unit_assert=>assert_equals( exp = ls_traffic-markers[ 1 ]-color
                                        act = ls_traffic-lines[ 1 ]-color ).
    cl_abap_unit_assert=>assert_false( ls_traffic-lines[ 1 ]-dashed ).

  ENDMETHOD.

  METHOD many_ways_without_titles.

    " more ways than fit titles on the plan: no way carries its length, the
    " forklift says how far it goes in all
    DATA(ls_traffic) = zcerp_cl_ewm_whm_plan=>traffic(
        items     = mt_item
        areas     = mt_area
        resources = VALUE #( ( resource = `FS01` user = `U1` tasks_hour = 4 last_bin = `L1` ) )
        tasks     = VALUE #( ( task = `T1` warehouse_order = `O1` source_bin = `L1` dest_bin = `G1` )
                             ( task = `T2` warehouse_order = `O1` source_bin = `L2` dest_bin = `G1` )
                             ( task = `T3` source_bin = `L3` dest_bin = `G1` )
                             ( task = `T4` source_bin = `G1` dest_bin = `L1` ) )
        orders    = VALUE #( ( warehouse_order = `O1` resource = `FS01` ) ) ).

    cl_abap_unit_assert=>assert_equals( exp = 4
                                        act = lines( ls_traffic-lines ) ).
    LOOP AT ls_traffic-lines INTO DATA(ls_line).
      cl_abap_unit_assert=>assert_initial( ls_line-title ).
    ENDLOOP.
    cl_abap_unit_assert=>assert_char_cp( exp = `FS01 *, * m`
                                         act = ls_traffic-markers[ 1 ]-title ).

  ENDMETHOD.

  METHOD ways_of_one_forklift.

    " the forklift chosen: its own ways only, and still its metres in all
    DATA(ls_traffic) = zcerp_cl_ewm_whm_plan=>traffic(
        items     = mt_item
        areas     = mt_area
        resources = VALUE #( ( resource = `FS01` user = `U1` last_bin = `L1` )
                             ( resource = `FS02` user = `U2` last_bin = `L3` ) )
        tasks     = VALUE #( ( task = `T1` warehouse_order = `O1` source_bin = `L1` dest_bin = `G1` )
                             ( task = `T2` warehouse_order = `O2` source_bin = `L3` dest_bin = `G1` )
                             ( task = `T3` source_bin = `L2` dest_bin = `G1` ) )
        orders    = VALUE #( ( warehouse_order = `O1` resource = `FS01` )
                             ( warehouse_order = `O2` resource = `FS02` ) )
        all_ways  = abap_false
        resource  = `FS02` ).

    cl_abap_unit_assert=>assert_equals( exp = 1
                                        act = lines( ls_traffic-lines ) ).
    cl_abap_unit_assert=>assert_equals( exp = `T2`
                                        act = ls_traffic-lines[ 1 ]-key ).
    cl_abap_unit_assert=>assert_char_cp( exp = `FS01*, * m`
                                         act = ls_traffic-markers[ key = `FS01` ]-title ).

  ENDMETHOD.

  METHOD no_ways_unless_asked.

    DATA(ls_traffic) = zcerp_cl_ewm_whm_plan=>traffic(
        items     = mt_item
        areas     = mt_area
        resources = VALUE #( ( resource = `FS01` user = `U1` last_bin = `L1` ) )
        tasks     = VALUE #( ( task = `T1` warehouse_order = `O1` source_bin = `L1` dest_bin = `G1` )
                             ( task = `T3` source_bin = `L2` dest_bin = `G1` ) )
        orders    = VALUE #( ( warehouse_order = `O1` resource = `FS01` ) )
        all_ways  = abap_false ).

    cl_abap_unit_assert=>assert_initial( ls_traffic-lines ).
    cl_abap_unit_assert=>assert_equals( exp = 1
                                        act = lines( ls_traffic-markers ) ).

  ENDMETHOD.

  METHOD hall_in_3d.

    DATA(ls_traffic) = zcerp_cl_ewm_whm_plan=>traffic(
        items     = mt_item
        areas     = mt_area
        resources = VALUE #( ( resource = `FS01` user = `U1` last_bin = `L2` ) )
        tasks     = VALUE #( ( task = `T1` warehouse_order = `O1` source_bin = `L2` dest_bin = `G1` ) )
        orders    = VALUE #( ( warehouse_order = `O1` resource = `FS01` ) ) ).
    mt_item[ key = `L1` ]-fill = '0.5'.

    DATA(ls_hall) = zcerp_cl_ewm_whm_plan=>hall_3d( items   = mt_item
                                                   areas   = mt_area
                                                   traffic = ls_traffic ).

    " a box per lane, as deep as the lane is long, half full
    cl_abap_unit_assert=>assert_equals( exp = 3
                                        act = lines( ls_hall-boxes ) ).
    cl_abap_unit_assert=>assert_equals( exp = '8'
                                        act = ls_hall-boxes[ key = `L1` ]-depth ).
    cl_abap_unit_assert=>assert_equals( exp = '0.5'
                                        act = ls_hall-boxes[ key = `L1` ]-fill ).
    " the gate is a door, the hall is not
    cl_abap_unit_assert=>assert_equals( exp = 1
                                        act = lines( ls_hall-doors ) ).
    cl_abap_unit_assert=>assert_equals( exp = `Door 1`
                                        act = ls_hall-doors[ 1 ]-title ).
    " the forklift in the middle of its lane: x 5 + 2.6 / 2, y 2 + 8 / 2
    cl_abap_unit_assert=>assert_equals( exp = '6.3'
                                        act = ls_hall-markers[ 1 ]-x ).
    cl_abap_unit_assert=>assert_equals( exp = '6'
                                        act = ls_hall-markers[ 1 ]-y ).
    cl_abap_unit_assert=>assert_equals( exp = 1
                                        act = lines( ls_hall-routes ) ).
    " the floor holds the hall: 13 by 20
    cl_abap_unit_assert=>assert_equals( exp = `13`
                                        act = ls_hall-width ).
    cl_abap_unit_assert=>assert_equals( exp = `20`
                                        act = ls_hall-depth ).

  ENDMETHOD.

ENDCLASS.
