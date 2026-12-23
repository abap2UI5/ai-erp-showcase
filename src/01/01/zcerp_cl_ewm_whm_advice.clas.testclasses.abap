" The proposals and the outlook under ABAP Unit, with the storage of the
" calculation's own tests: lanes of 2.7 m x 12 m side by side, 3 m from one
" to the next, and packages of 1.58 m3 of which 85 fit into a lane.

CLASS ltd_source DEFINITION FINAL FOR TESTING.

  PUBLIC SECTION.
    INTERFACES zcerp_if_ewm_whm_source.

    DATA t_lane     TYPE zcerp_if_ewm_whm_source=>ty_t_lane.
    DATA t_material TYPE zcerp_if_ewm_whm_source=>ty_t_material.
    DATA t_stock    TYPE zcerp_if_ewm_whm_source=>ty_t_stock.
    DATA t_plan     TYPE zcerp_if_ewm_whm_source=>ty_t_plan.
    DATA t_gate     TYPE zcerp_if_ewm_whm_source=>ty_t_gate.
    DATA t_activity TYPE zcerp_if_ewm_whm_source=>ty_t_activity.
    DATA t_history  TYPE zcerp_if_ewm_whm_source=>ty_t_history.

    METHODS lane_add
      IMPORTING
        lane       TYPE string
        locked     TYPE abap_bool DEFAULT abap_false
        target     TYPE string OPTIONAL
        last_count TYPE d OPTIONAL.
    METHODS stock_add
      IMPORTING
        lane     TYPE string
        material TYPE string
        count    TYPE i
        gr_date  TYPE d.

ENDCLASS.


CLASS ltd_source IMPLEMENTATION.

  METHOD zcerp_if_ewm_whm_source~read_areas.
    CLEAR result.
  ENDMETHOD.

  METHOD zcerp_if_ewm_whm_source~read_lanes.
    result = t_lane.
  ENDMETHOD.

  METHOD zcerp_if_ewm_whm_source~read_materials.
    result = t_material.
  ENDMETHOD.

  METHOD zcerp_if_ewm_whm_source~read_stock.
    result = t_stock.
  ENDMETHOD.

  METHOD zcerp_if_ewm_whm_source~read_plan.
    result = t_plan.
  ENDMETHOD.

  METHOD zcerp_if_ewm_whm_source~read_currency.
    result = `EUR`.
  ENDMETHOD.

  METHOD zcerp_if_ewm_whm_source~read_gates.
    result = t_gate.
  ENDMETHOD.

  METHOD zcerp_if_ewm_whm_source~read_activity.
    result = t_activity.
  ENDMETHOD.

  METHOD zcerp_if_ewm_whm_source~read_history.
    result = t_history.
  ENDMETHOD.

  METHOD zcerp_if_ewm_whm_source~read_cost_rate.
    result = 2.
  ENDMETHOD.

  METHOD zcerp_if_ewm_whm_source~read_demand.
    CLEAR result.
  ENDMETHOD.

  METHOD lane_add.

    INSERT VALUE #( lane       = lane
                    area       = `A`
                    x          = lines( t_lane ) * 3
                    width      = '2.7'
                    height     = 12
                    locked     = locked
                    target     = target
                    last_count = last_count )
           INTO TABLE t_lane.

  ENDMETHOD.

  METHOD stock_add.

    " put in front of what stands in the lane already
    DATA(lv_seq) = REDUCE i( INIT n = 0
                             FOR ls_stock IN t_stock WHERE ( lane = lane )
                             NEXT n = n + 1 ).

    DO count TIMES.
      INSERT VALUE #( lane     = lane
                      material = material
                      hu       = |{ lines( t_stock ) + 1 }|
                      seq      = lv_seq + sy-index
                      gr_date  = gr_date
                      volume   = '1.58'
                      value    = 100 )
             INTO TABLE t_stock.
    ENDDO.

  ENDMETHOD.

ENDCLASS.


CLASS ltcl_advice DEFINITION FINAL FOR TESTING RISK LEVEL HARMLESS DURATION SHORT.

  PRIVATE SECTION.

    CONSTANTS c_today TYPE d VALUE '20260601'.
    CONSTANTS c_new   TYPE d VALUE '20260520'.
    " 151 days before today
    CONSTANTS c_old   TYPE d VALUE '20260101'.
    " 200 days before today
    CONSTANTS c_older TYPE d VALUE '20251113'.

    DATA mo_source TYPE REF TO ltd_source.
    DATA mo_advice TYPE REF TO zcerp_cl_ewm_whm_advice.

    METHODS setup.
    METHODS run.

    METHODS small_lot_moves_to_fuller_lane FOR TESTING.
    METHODS no_move_without_room FOR TESTING.
    METHODS locked_lane_takes_nothing FOR TESTING.
    METHODS old_behind_young_is_blocked FOR TESTING.
    METHODS old_in_front_is_not_blocked FOR TESTING.
    METHODS empty_lanes_are_counted_first FOR TESTING.
    METHODS wrong_material_in_a_lane FOR TESTING.
    METHODS gaps_in_the_data FOR TESTING.
    METHODS range_of_a_material FOR TESTING.
    METHODS day_the_storage_is_full FOR TESTING.
    METHODS space_for_production FOR TESTING.
    METHODS trend_from_the_history FOR TESTING.
    METHODS lanes_nothing_moved_in FOR TESTING.
    METHODS capital_in_very_old_stock FOR TESTING.
    METHODS fast_material_far_from_gate FOR TESTING.
    METHODS busy_lanes FOR TESTING.
    METHODS putaway_prefers_started_lane FOR TESTING.
    METHODS price_of_unused_space FOR TESTING.

ENDCLASS.


CLASS ltcl_advice IMPLEMENTATION.

  METHOD setup.

    mo_source = NEW #( ).
    mo_source->t_material = VALUE #(
      ( material = `M1` name = `Product 12` length_mm = 2500 width_mm = 675 thickness = 12 pieces = 78 stack = 5 sales = 80 )
      ( material = `M2` name = `Product 15` length_mm = 2500 width_mm = 675 thickness = 15 pieces = 60 stack = 5 sales = 15 )
      ( material = `M3` name = `Product 18` length_mm = 2500 width_mm = 675 thickness = 18 pieces = 50 stack = 5 sales = 5 ) ).

  ENDMETHOD.

  METHOD run.

    DATA(lo_calc) = NEW zcerp_cl_ewm_whm_calc( mo_source ).
    lo_calc->run( key_date = c_today
                  old_days = 90 ).

    mo_advice = NEW #( source = mo_source
                       calc   = lo_calc ).
    mo_advice->run( key_date = c_today
                    old_days = 90 ).

  ENDMETHOD.

  METHOD small_lot_moves_to_fuller_lane.

    " 10, 40 and 60 packages of one material: the ten go where most lies
    mo_source->lane_add( `L1` ).
    mo_source->lane_add( `L2` ).
    mo_source->lane_add( `L3` ).
    mo_source->stock_add( lane     = `L1`
                          material = `M1`
                          count    = 10
                          gr_date  = c_new ).
    mo_source->stock_add( lane     = `L2`
                          material = `M1`
                          count    = 40
                          gr_date  = c_new ).
    mo_source->stock_add( lane     = `L3`
                          material = `M1`
                          count    = 60
                          gr_date  = c_new ).

    run( ).

    DATA(ls_first) = mo_advice->t_move[ 1 ].
    cl_abap_unit_assert=>assert_equals( exp = `L1`
                                        act = ls_first-source ).
    cl_abap_unit_assert=>assert_equals( exp = VALUE string_table( ( `L3` ) )
                                        act = ls_first-targets ).
    cl_abap_unit_assert=>assert_equals( exp = 10
                                        act = ls_first-hus ).
    " the whole lane is free afterwards
    cl_abap_unit_assert=>assert_equals( exp = CONV zcerp_cl_ewm_whm_advice=>ty_number( '134.3' )
                                        act = ls_first-gain ).

    " L2 could go into L3 as well - but L3 has only 15 places left now, and
    " into L1 it cannot go: that lane was just emptied
    cl_abap_unit_assert=>assert_equals( exp = 1
                                        act = lines( mo_advice->t_move ) ).
    cl_abap_unit_assert=>assert_equals( exp = CONV zcerp_cl_ewm_whm_advice=>ty_number( '134.3' )
                                        act = mo_advice->move_gain ).

  ENDMETHOD.

  METHOD no_move_without_room.

    " two lanes of 80: neither fits into the five places of the other
    mo_source->lane_add( `L1` ).
    mo_source->lane_add( `L2` ).
    mo_source->stock_add( lane     = `L1`
                          material = `M1`
                          count    = 80
                          gr_date  = c_new ).
    mo_source->stock_add( lane     = `L2`
                          material = `M1`
                          count    = 80
                          gr_date  = c_new ).

    run( ).

    cl_abap_unit_assert=>assert_initial( mo_advice->t_move ).

  ENDMETHOD.

  METHOD locked_lane_takes_nothing.

    mo_source->lane_add( `L1` ).
    mo_source->lane_add( lane   = `L2`
                         locked = abap_true ).
    mo_source->stock_add( lane     = `L1`
                          material = `M1`
                          count    = 10
                          gr_date  = c_new ).
    mo_source->stock_add( lane     = `L2`
                          material = `M1`
                          count    = 40
                          gr_date  = c_new ).

    run( ).

    cl_abap_unit_assert=>assert_initial( mo_advice->t_move ).

  ENDMETHOD.

  METHOD old_behind_young_is_blocked.

    " three old packages at the back, two young ones in front of them
    mo_source->lane_add( `L1` ).
    mo_source->stock_add( lane     = `L1`
                          material = `M1`
                          count    = 3
                          gr_date  = c_old ).
    mo_source->stock_add( lane     = `L1`
                          material = `M1`
                          count    = 2
                          gr_date  = c_new ).

    run( ).

    DATA(ls_fifo) = mo_advice->t_fifo[ 1 ].
    cl_abap_unit_assert=>assert_equals( exp = `L1`
                                        act = ls_fifo-lane ).
    cl_abap_unit_assert=>assert_equals( exp = 2
                                        act = ls_fifo-in_front ).
    cl_abap_unit_assert=>assert_equals( exp = 151
                                        act = ls_fifo-oldest ).
    cl_abap_unit_assert=>assert_equals( exp = CONV zcerp_cl_ewm_whm_advice=>ty_number( '4.74' )
                                        act = ls_fifo-quantity ).

  ENDMETHOD.

  METHOD old_in_front_is_not_blocked.

    " the other way round: the old ones can be taken first
    mo_source->lane_add( `L1` ).
    mo_source->stock_add( lane     = `L1`
                          material = `M1`
                          count    = 2
                          gr_date  = c_new ).
    mo_source->stock_add( lane     = `L1`
                          material = `M1`
                          count    = 3
                          gr_date  = c_old ).

    run( ).

    cl_abap_unit_assert=>assert_initial( mo_advice->t_fifo ).

  ENDMETHOD.

  METHOD empty_lanes_are_counted_first.

    mo_source->lane_add( `L1` ).
    mo_source->lane_add( `L2` ).
    mo_source->lane_add( lane       = `L3`
                         last_count = '20260301' ).
    mo_source->stock_add( lane     = `L1`
                          material = `M1`
                          count    = 5
                          gr_date  = c_new ).

    run( ).

    " L3 was counted this year; of the other two the empty one is quicker
    cl_abap_unit_assert=>assert_equals( exp = 2
                                        act = lines( mo_advice->t_count ) ).
    cl_abap_unit_assert=>assert_equals( exp = `L2`
                                        act = mo_advice->t_count[ 1 ]-lane ).
    cl_abap_unit_assert=>assert_equals( exp = `L1`
                                        act = mo_advice->t_count[ 2 ]-lane ).

  ENDMETHOD.

  METHOD wrong_material_in_a_lane.

    mo_source->lane_add( lane   = `L1`
                         target = `M2` ).
    mo_source->lane_add( lane   = `L2`
                         target = `M1` ).
    mo_source->lane_add( lane   = `L3`
                         target = `M3` ).
    mo_source->stock_add( lane     = `L1`
                          material = `M1`
                          count    = 5
                          gr_date  = c_new ).
    mo_source->stock_add( lane     = `L2`
                          material = `M1`
                          count    = 5
                          gr_date  = c_new ).

    run( ).

    " L2 holds what it is meant for, and an empty lane holds nothing wrong
    cl_abap_unit_assert=>assert_equals( exp = 1
                                        act = lines( mo_advice->t_target ) ).
    cl_abap_unit_assert=>assert_equals( exp = `L1`
                                        act = mo_advice->t_target[ 1 ]-lane ).
    cl_abap_unit_assert=>assert_equals( exp = `Product 15`
                                        act = mo_advice->t_target[ 1 ]-target_name ).

  ENDMETHOD.

  METHOD gaps_in_the_data.

    mo_source->lane_add( `L1` ).
    mo_source->stock_add( lane     = `L1`
                          material = `M1`
                          count    = 2
                          gr_date  = c_new ).
    " no goods receipt date, an unknown lane, an unknown material
    mo_source->stock_add( lane     = `L1`
                          material = `M1`
                          count    = 1
                          gr_date  = '00000000' ).
    mo_source->stock_add( lane     = `NOWHERE`
                          material = `M1`
                          count    = 2
                          gr_date  = c_new ).
    mo_source->stock_add( lane     = `L1`
                          material = `UNKNOWN`
                          count    = 1
                          gr_date  = c_new ).

    run( ).

    cl_abap_unit_assert=>assert_equals( exp = 1
                                        act = mo_advice->t_quality[ key = zcerp_cl_ewm_whm_advice=>cs_quality-no_date ]-count ).
    cl_abap_unit_assert=>assert_equals( exp = `3`
                                        act = mo_advice->t_quality[ key = zcerp_cl_ewm_whm_advice=>cs_quality-no_date ]-sample ).
    cl_abap_unit_assert=>assert_equals( exp = 2
                                        act = mo_advice->t_quality[ key = zcerp_cl_ewm_whm_advice=>cs_quality-no_lane ]-count ).
    cl_abap_unit_assert=>assert_equals( exp = 1
                                        act = mo_advice->t_quality[ key = zcerp_cl_ewm_whm_advice=>cs_quality-no_material ]-count ).
    " what does not occur is listed with a zero
    cl_abap_unit_assert=>assert_equals( exp = 0
                                        act = mo_advice->t_quality[ key = zcerp_cl_ewm_whm_advice=>cs_quality-no_geometry ]-count ).
    " and a handling unit without a date is not old stock
    cl_abap_unit_assert=>assert_initial( mo_advice->t_capital ).

  ENDMETHOD.

  METHOD range_of_a_material.

    " 10 packages = 15.8 m3 of each; M1 loses 7.9 m3 in the week, M2 79 m3,
    " M3 nothing
    mo_source->lane_add( `L1` ).
    mo_source->lane_add( `L2` ).
    mo_source->lane_add( `L3` ).
    mo_source->stock_add( lane     = `L1`
                          material = `M1`
                          count    = 10
                          gr_date  = c_new ).
    mo_source->stock_add( lane     = `L2`
                          material = `M2`
                          count    = 10
                          gr_date  = c_new ).
    mo_source->stock_add( lane     = `L3`
                          material = `M3`
                          count    = 10
                          gr_date  = c_new ).
    mo_source->t_plan = VALUE #(
      ( direction = zcerp_if_ewm_whm_source=>cs_direction-out material = `M1` plan_date = '20260603' volume = '7.9' )
      ( direction = zcerp_if_ewm_whm_source=>cs_direction-out material = `M1` plan_date = '20260608' volume = 500 )
      ( direction = zcerp_if_ewm_whm_source=>cs_direction-out material = `M2` plan_date = '20260601' volume = 79 )
      ( direction = zcerp_if_ewm_whm_source=>cs_direction-in  material = `M3` plan_date = '20260601' volume = 79 ) ).

    run( ).

    " the eighth day is not part of the week
    DATA(ls_m1) = mo_advice->t_range[ material = `M1` ].
    DATA(ls_m2) = mo_advice->t_range[ material = `M2` ].
    DATA(ls_m3) = mo_advice->t_range[ material = `M3` ].

    cl_abap_unit_assert=>assert_equals( exp = 14
                                        act = ls_m1-days ).
    cl_abap_unit_assert=>assert_equals( exp = zcerp_cl_ewm_whm_advice=>cs_range-ok
                                        act = ls_m1-status ).
    cl_abap_unit_assert=>assert_equals( exp = 1
                                        act = ls_m2-days ).
    cl_abap_unit_assert=>assert_equals( exp = zcerp_cl_ewm_whm_advice=>cs_range-short
                                        act = ls_m2-status ).
    cl_abap_unit_assert=>assert_equals( exp = zcerp_cl_ewm_whm_advice=>cs_range-none
                                        act = ls_m3-status ).

    " what runs out first is on top, what does not go out at the bottom
    cl_abap_unit_assert=>assert_equals( exp = `M2`
                                        act = mo_advice->t_range[ 1 ]-material ).
    cl_abap_unit_assert=>assert_equals( exp = `M3`
                                        act = mo_advice->t_range[ 3 ]-material ).

  ENDMETHOD.

  METHOD day_the_storage_is_full.

    " one lane of 134.3 m3 with 126.4 m3 in it; 5 m3 come every day
    mo_source->lane_add( `L1` ).
    mo_source->stock_add( lane     = `L1`
                          material = `M1`
                          count    = 80
                          gr_date  = c_new ).
    mo_source->t_plan = VALUE #(
      ( direction = zcerp_if_ewm_whm_source=>cs_direction-in  material = `M1` plan_date = '20260601' volume = 5 )
      ( direction = zcerp_if_ewm_whm_source=>cs_direction-in  material = `M1` plan_date = '20260602' volume = 5 )
      ( direction = zcerp_if_ewm_whm_source=>cs_direction-out material = `M1` plan_date = '20260602' volume = 3 )
      ( direction = zcerp_if_ewm_whm_source=>cs_direction-in  material = `M1` plan_date = '20260603' volume = 5 ) ).

    run( ).

    cl_abap_unit_assert=>assert_equals( exp = zcerp_cl_ewm_whm_advice=>cs_limit-curve_days
                                        act = lines( mo_advice->t_day ) ).
    cl_abap_unit_assert=>assert_equals( exp = CONV zcerp_cl_ewm_whm_advice=>ty_number( '131.4' )
                                        act = mo_advice->t_day[ 1 ]-quantity ).
    cl_abap_unit_assert=>assert_equals( exp = CONV zcerp_cl_ewm_whm_advice=>ty_number( '133.4' )
                                        act = mo_advice->t_day[ 2 ]-quantity ).
    " 138.4 m3 on the third day is more than fits
    cl_abap_unit_assert=>assert_equals( exp = CONV d( '20260603' )
                                        act = mo_advice->full_day ).
    " and it stays there: nothing more is planned
    cl_abap_unit_assert=>assert_equals( exp = CONV zcerp_cl_ewm_whm_advice=>ty_number( '138.4' )
                                        act = mo_advice->t_day[ 14 ]-quantity ).

  ENDMETHOD.

  METHOD space_for_production.

    " M1 has 75 places = 118.5 m3 in its lane, M2 lies nowhere but one lane
    " is empty; the day after tomorrow does not count
    mo_source->lane_add( `L1` ).
    mo_source->lane_add( `L2` ).
    mo_source->stock_add( lane     = `L1`
                          material = `M1`
                          count    = 10
                          gr_date  = c_new ).
    mo_source->t_plan = VALUE #(
      ( direction = zcerp_if_ewm_whm_source=>cs_direction-in material = `M1` plan_date = '20260601' volume = 100 )
      ( direction = zcerp_if_ewm_whm_source=>cs_direction-in material = `M2` plan_date = '20260602' volume = 50 )
      ( direction = zcerp_if_ewm_whm_source=>cs_direction-in material = `M3` plan_date = '20260603' volume = 50 ) ).

    run( ).

    cl_abap_unit_assert=>assert_equals( exp = 2
                                        act = lines( mo_advice->t_space ) ).
    cl_abap_unit_assert=>assert_equals( exp = zcerp_cl_ewm_whm_advice=>cs_space-own
                                        act = mo_advice->t_space[ material = `M1` ]-status ).
    cl_abap_unit_assert=>assert_equals( exp = zcerp_cl_ewm_whm_advice=>cs_space-free
                                        act = mo_advice->t_space[ material = `M2` ]-status ).
    cl_abap_unit_assert=>assert_equals( exp = 1
                                        act = mo_advice->t_space[ material = `M2` ]-free_lanes ).

  ENDMETHOD.

  METHOD trend_from_the_history.

    mo_source->lane_add( `L1` ).
    mo_source->stock_add( lane     = `L1`
                          material = `M1`
                          count    = 85
                          gr_date  = c_new ).
    " today, a week ago and a day nobody asks for
    mo_source->t_history = VALUE #(
      ( hist_date = '20260601' lane = `L1` quantity = '134.3' old_quantity = 0 )
      ( hist_date = '20260525' lane = `L1` quantity = '67.15' old_quantity = '13.43' )
      ( hist_date = '20260527' lane = `L1` quantity = 1 ) ).

    run( ).

    " the oldest first; weeks without a row are left out
    cl_abap_unit_assert=>assert_equals( exp = 2
                                        act = lines( mo_advice->t_trend ) ).
    cl_abap_unit_assert=>assert_equals( exp = CONV d( '20260525' )
                                        act = mo_advice->t_trend[ 1 ]-day ).
    cl_abap_unit_assert=>assert_equals( exp = CONV zcerp_cl_ewm_whm_advice=>ty_number( '0.5' )
                                        act = mo_advice->t_trend[ 1 ]-fill ).
    cl_abap_unit_assert=>assert_equals( exp = CONV zcerp_cl_ewm_whm_advice=>ty_number( '0.2' )
                                        act = mo_advice->t_trend[ 1 ]-old_share ).
    cl_abap_unit_assert=>assert_equals( exp = CONV zcerp_cl_ewm_whm_advice=>ty_number( 1 )
                                        act = mo_advice->t_trend[ 2 ]-fill ).

    " and the plan of a day in the past
    DATA(lt_past) = mo_advice->past( 7 ).
    cl_abap_unit_assert=>assert_equals( exp = CONV zcerp_cl_ewm_whm_advice=>ty_number( '67.15' )
                                        act = lt_past[ lane = `L1` ]-quantity ).

  ENDMETHOD.

  METHOD lanes_nothing_moved_in.

    mo_source->lane_add( `L1` ).
    mo_source->lane_add( `L2` ).
    mo_source->lane_add( `L3` ).
    mo_source->stock_add( lane     = `L1`
                          material = `M1`
                          count    = 5
                          gr_date  = c_new ).
    mo_source->stock_add( lane     = `L2`
                          material = `M1`
                          count    = 5
                          gr_date  = c_new ).
    " 40 days, 10 days, and an empty lane nobody misses anything in
    mo_source->t_activity = VALUE #(
      ( lane = `L1` moves = 2  last_move = '20260422' )
      ( lane = `L2` moves = 30 last_move = '20260522' )
      ( lane = `L3` moves = 0  last_move = '20260101' ) ).

    run( ).

    cl_abap_unit_assert=>assert_equals( exp = 1
                                        act = lines( mo_advice->t_slow ) ).
    cl_abap_unit_assert=>assert_equals( exp = `L1`
                                        act = mo_advice->t_slow[ 1 ]-lane ).
    cl_abap_unit_assert=>assert_equals( exp = 40
                                        act = mo_advice->t_slow[ 1 ]-days ).

  ENDMETHOD.

  METHOD capital_in_very_old_stock.

    " 151 days are old, but only 200 days tie capital up
    mo_source->lane_add( `L1` ).
    mo_source->stock_add( lane     = `L1`
                          material = `M1`
                          count    = 4
                          gr_date  = c_older ).
    mo_source->stock_add( lane     = `L1`
                          material = `M1`
                          count    = 3
                          gr_date  = c_old ).

    run( ).

    cl_abap_unit_assert=>assert_equals( exp = 1
                                        act = lines( mo_advice->t_capital ) ).
    cl_abap_unit_assert=>assert_equals( exp = CONV zcerp_cl_ewm_whm_advice=>ty_amount( 400 )
                                        act = mo_advice->t_capital[ 1 ]-value ).
    cl_abap_unit_assert=>assert_equals( exp = 200
                                        act = mo_advice->t_capital[ 1 ]-oldest ).
    cl_abap_unit_assert=>assert_equals( exp = CONV zcerp_cl_ewm_whm_advice=>ty_amount( 400 )
                                        act = mo_advice->capital_value ).

  ENDMETHOD.

  METHOD fast_material_far_from_gate.

    " three lanes in a row and the gate at the first: M1 is A and lies at
    " the far end, M3 is C and lies at the gate
    mo_source->lane_add( `L1` ).
    mo_source->lane_add( `L2` ).
    mo_source->lane_add( `L3` ).
    mo_source->t_gate = VALUE #( ( gate = `G1` x = 0 y = 6 ) ).
    mo_source->stock_add( lane     = `L1`
                          material = `M3`
                          count    = 5
                          gr_date  = c_new ).
    mo_source->stock_add( lane     = `L2`
                          material = `M2`
                          count    = 5
                          gr_date  = c_new ).
    mo_source->stock_add( lane     = `L3`
                          material = `M1`
                          count    = 5
                          gr_date  = c_new ).

    run( ).

    cl_abap_unit_assert=>assert_equals( exp = 1
                                        act = mo_advice->t_zone[ lane = `L1` ]-zone ).
    cl_abap_unit_assert=>assert_equals( exp = 3
                                        act = mo_advice->t_zone[ lane = `L3` ]-zone ).
    " the middle of L1 is 1.35 m from the gate
    cl_abap_unit_assert=>assert_equals( exp = CONV zcerp_cl_ewm_whm_advice=>ty_number( '1.35' )
                                        act = mo_advice->t_zone[ lane = `L1` ]-distance ).
    cl_abap_unit_assert=>assert_equals( exp = zcerp_cl_ewm_whm_advice=>cs_zone-c_near
                                        act = mo_advice->t_zone[ lane = `L1` ]-status ).
    cl_abap_unit_assert=>assert_equals( exp = zcerp_cl_ewm_whm_advice=>cs_zone-ok
                                        act = mo_advice->t_zone[ lane = `L2` ]-status ).
    cl_abap_unit_assert=>assert_equals( exp = zcerp_cl_ewm_whm_advice=>cs_zone-a_far
                                        act = mo_advice->t_zone[ lane = `L3` ]-status ).
    cl_abap_unit_assert=>assert_equals( exp = 1
                                        act = mo_advice->a_lanes ).
    cl_abap_unit_assert=>assert_equals( exp = 0
                                        act = mo_advice->a_lanes_near ).

  ENDMETHOD.

  METHOD busy_lanes.

    mo_source->lane_add( `L1` ).
    mo_source->lane_add( `L2` ).
    mo_source->lane_add( `L3` ).
    mo_source->lane_add( `L4` ).
    mo_source->t_activity = VALUE #(
      ( lane = `L1` moves = 40 )
      ( lane = `L2` moves = 3 )
      ( lane = `L3` moves = 12 )
      ( lane = `L4` moves = 0 ) ).

    run( ).

    " three lanes moved: one in each third. The fourth is not rated
    cl_abap_unit_assert=>assert_equals( exp = 3
                                        act = lines( mo_advice->t_heat ) ).
    cl_abap_unit_assert=>assert_equals( exp = 3
                                        act = mo_advice->t_heat[ lane = `L1` ]-level ).
    cl_abap_unit_assert=>assert_equals( exp = 1
                                        act = mo_advice->t_heat[ lane = `L2` ]-level ).
    cl_abap_unit_assert=>assert_equals( exp = 2
                                        act = mo_advice->t_heat[ lane = `L3` ]-level ).

  ENDMETHOD.

  METHOD putaway_prefers_started_lane.

    " M1 lies in L1 (10) and L2 (60); L3 and L4 are empty, L4 nearer the gate
    mo_source->lane_add( `L1` ).
    mo_source->lane_add( `L2` ).
    mo_source->lane_add( `L3` ).
    mo_source->lane_add( `L4` ).
    mo_source->t_gate = VALUE #( ( gate = `G1` x = 12 y = 6 ) ).
    mo_source->stock_add( lane     = `L1`
                          material = `M1`
                          count    = 10
                          gr_date  = c_new ).
    mo_source->stock_add( lane     = `L2`
                          material = `M1`
                          count    = 60
                          gr_date  = c_new ).

    run( ).

    " the fuller lane of the material, then the other, then an empty one
    DATA(lt_place) = mo_advice->putaway( `M1` ).
    cl_abap_unit_assert=>assert_equals( exp = 3
                                        act = lines( lt_place ) ).
    cl_abap_unit_assert=>assert_equals( exp = `L2`
                                        act = lt_place[ 1 ]-lane ).
    cl_abap_unit_assert=>assert_equals( exp = zcerp_cl_ewm_whm_advice=>cs_putaway-same
                                        act = lt_place[ 1 ]-reason ).
    cl_abap_unit_assert=>assert_equals( exp = `L1`
                                        act = lt_place[ 2 ]-lane ).
    cl_abap_unit_assert=>assert_equals( exp = `L4`
                                        act = lt_place[ 3 ]-lane ).
    cl_abap_unit_assert=>assert_equals( exp = zcerp_cl_ewm_whm_advice=>cs_putaway-free
                                        act = lt_place[ 3 ]-reason ).

    " a material that lies nowhere gets the empty lane at the gate
    DATA(lt_new) = mo_advice->putaway( `M2` ).
    cl_abap_unit_assert=>assert_equals( exp = `L4`
                                        act = lt_new[ 1 ]-lane ).

    " and one nobody knows gets nothing
    cl_abap_unit_assert=>assert_initial( mo_advice->putaway( `UNKNOWN` ) ).

  ENDMETHOD.

  METHOD price_of_unused_space.

    " 10 of 85 places are taken: 118.5 m3 of air at 2 EUR a month
    mo_source->lane_add( `L1` ).
    mo_source->stock_add( lane     = `L1`
                          material = `M1`
                          count    = 10
                          gr_date  = c_new ).

    run( ).

    cl_abap_unit_assert=>assert_equals( exp = CONV zcerp_cl_ewm_whm_advice=>ty_number( '118.5' )
                                        act = mo_advice->air_quantity ).
    cl_abap_unit_assert=>assert_equals( exp = CONV zcerp_cl_ewm_whm_advice=>ty_amount( 237 )
                                        act = mo_advice->air_cost ).

  ENDMETHOD.

ENDCLASS.
