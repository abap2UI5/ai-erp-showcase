" The live source under ABAP Unit: the half that does not touch the system,
" with bins and rows shaped like bins_read and rows_read build them handed in
" (ltcl_live), and the whole class against the mock of business-api - the
" same calls as on a system, answered by the block storage hall of the
" sample warehouse W100 (ltcl_mock).

CLASS ltcl_live DEFINITION FINAL FOR TESTING RISK LEVEL HARMLESS DURATION SHORT.

  PRIVATE SECTION.

    METHODS bins
      RETURNING
        VALUE(result) TYPE zcerp_cl_ewm_whm_live_source=>ty_t_bin.
    METHODS rows
      RETURNING
        VALUE(result) TYPE zcerp_cl_ewm_whm_live_source=>ty_t_row.
    METHODS source
      RETURNING
        VALUE(result) TYPE REF TO zcerp_if_ewm_whm_source.

    METHODS only_stock_on_a_lane FOR TESTING.
    METHODS bin_numbers_lose_their_zeros FOR TESTING.
    METHODS oldest_stands_at_the_back FOR TESTING.
    METHODS blocked_stock_by_stock_type FOR TESTING.
    METHODS pallet_of_the_material FOR TESTING.
    METHODS lanes_placed_by_the_bins FOR TESTING.
    METHODS lanes_without_place_below FOR TESTING.
    METHODS lane_without_size FOR TESTING.
    METHODS moves_in_and_out_added FOR TESTING.
    METHODS gates_as_handed_in FOR TESTING.
    METHODS open_tasks_on_the_lanes FOR TESTING.
    METHODS demand_by_month FOR TESTING.

ENDCLASS.


CLASS ltcl_live IMPLEMENTATION.

  METHOD bins.

    result = VALUE #(
      ( lane = `L-01` type = `0040` aisle = `A` x = 10 y = 5 width = '2.6' depth = '6.25' )
      ( lane = `L-02` type = `0040` aisle = `A` x = 13 y = 5 width = '2.6' depth = '6.25' locked = abap_true )
      ( lane = `00002000` type = `0041` width = '3.3' depth = '8.75' )
      ( lane = `2001` type = `0041` width = '3.3' depth = '8.75' )
      ( lane = `X-99` type = `` ) ).

  ENDMETHOD.

  METHOD rows.

    result = VALUE #(
      ( bin = `L-01` storage_type = `0040` hu = `H2` material = `M-1` name = `Tile adhesive`
        gr_date = '20260520' volume = '1.056' value = '392.00' cat = `F1`
        length_mm = 1200 width_mm = 800 height_mm = 1100 pieces = 40 )
      ( bin = `L-01` storage_type = `0040` hu = `H1` material = `M-1` name = `Tile adhesive`
        gr_date = '20260101' volume = '1.056' value = '392.00' cat = `B6`
        length_mm = 1200 width_mm = 800 height_mm = 1100 pieces = 40 )
      " a bin with leading zeros is the lane without them
      ( bin = `00002000` storage_type = `0041` hu = `H3` material = `M2`
        gr_date = '20260301' volume = '2.4' value = '830.55' cat = `F1` )
      " not a lane
      ( bin = `GR-ZONE` hu = `H4` material = `M-1` gr_date = '20260520' volume = '1.056' ) ).

  ENDMETHOD.

  METHOD source.

    DATA(lo_live) = NEW zcerp_cl_ewm_whm_live_source( key_date = '20260601' ).
    lo_live->rows_take( rows  = rows( )
                        bins  = bins( )
                        gates = VALUE #( ( gate = `DOOR-01` title = `DOOR-01` x = 12 y = 20 ) ) ).
    result = lo_live.

  ENDMETHOD.

  METHOD only_stock_on_a_lane.

    DATA(lt_stock) = source( )->read_stock( ).

    cl_abap_unit_assert=>assert_equals( exp = 3
                                        act = lines( lt_stock ) ).
    cl_abap_unit_assert=>assert_false( xsdbool( line_exists( lt_stock[ hu = `H4` ] ) ) ).

  ENDMETHOD.

  METHOD bin_numbers_lose_their_zeros.

    DATA(lt_stock) = source( )->read_stock( ).

    cl_abap_unit_assert=>assert_equals( exp = `2000`
                                        act = lt_stock[ hu = `H3` ]-lane ).

  ENDMETHOD.

  METHOD oldest_stands_at_the_back.

    DATA(lt_stock) = source( )->read_stock( ).

    cl_abap_unit_assert=>assert_equals( exp = 1
                                        act = lt_stock[ hu = `H1` ]-seq ).
    cl_abap_unit_assert=>assert_equals( exp = 2
                                        act = lt_stock[ hu = `H2` ]-seq ).

  ENDMETHOD.

  METHOD blocked_stock_by_stock_type.

    DATA(lt_stock) = source( )->read_stock( ).

    cl_abap_unit_assert=>assert_equals( exp = zcerp_if_ewm_whm_source=>cs_category-blocked
                                        act = lt_stock[ hu = `H1` ]-category ).
    cl_abap_unit_assert=>assert_initial( lt_stock[ hu = `H2` ]-category ).

  ENDMETHOD.

  METHOD pallet_of_the_material.

    " the pallet from the unit PAL: its sides, the height a piece adds
    DATA(lt_material) = source( )->read_materials( ).
    DATA(ls_material) = lt_material[ material = `M-1` ].

    cl_abap_unit_assert=>assert_equals( exp = 2
                                        act = lines( lt_material ) ).
    cl_abap_unit_assert=>assert_equals( exp = 1200
                                        act = ls_material-length_mm ).
    cl_abap_unit_assert=>assert_equals( exp = 800
                                        act = ls_material-width_mm ).
    cl_abap_unit_assert=>assert_equals( exp = CONV zcerp_if_ewm_whm_source=>ty_s_material-thickness( '27.5' )
                                        act = ls_material-thickness ).
    cl_abap_unit_assert=>assert_equals( exp = 40
                                        act = ls_material-pieces ).
    cl_abap_unit_assert=>assert_equals( exp = `M`
                                        act = ls_material-prodgroup ).
    cl_abap_unit_assert=>assert_equals( exp = `Tile adhesive`
                                        act = ls_material-name ).
    " no name: the number
    cl_abap_unit_assert=>assert_equals( exp = `M2`
                                        act = lt_material[ material = `M2` ]-name ).

  ENDMETHOD.

  METHOD lanes_placed_by_the_bins.

    DATA(li_source) = source( ).
    DATA(lt_lane) = li_source->read_lanes( ).
    DATA(ls_lane) = lt_lane[ lane = `L-01` ].

    cl_abap_unit_assert=>assert_equals( exp = 5
                                        act = lines( lt_lane ) ).
    cl_abap_unit_assert=>assert_equals( exp = `Lane A`
                                        act = ls_lane-area ).
    cl_abap_unit_assert=>assert_equals( exp = CONV zcerp_if_ewm_whm_source=>ty_number( 10 )
                                        act = ls_lane-x ).
    cl_abap_unit_assert=>assert_equals( exp = CONV zcerp_if_ewm_whm_source=>ty_number( '6.25' )
                                        act = ls_lane-height ).
    cl_abap_unit_assert=>assert_equals( exp = `up`
                                        act = ls_lane-dir ).
    cl_abap_unit_assert=>assert_true( lt_lane[ lane = `L-02` ]-locked ).
    cl_abap_unit_assert=>assert_false( ls_lane-locked ).

  ENDMETHOD.

  METHOD lanes_without_place_below.

    " one block of rows per storage type below the hall, one outline each
    DATA(li_source) = source( ).
    DATA(lt_lane) = li_source->read_lanes( ).
    DATA(lt_area) = li_source->read_areas( ).

    cl_abap_unit_assert=>assert_equals( exp = 3
                                        act = lines( lt_area ) ).
    cl_abap_unit_assert=>assert_equals( exp = `Lane A`
                                        act = lt_area[ 1 ]-title ).
    cl_abap_unit_assert=>assert_equals( exp = `Storage type 0041`
                                        act = lt_area[ 2 ]-area ).
    cl_abap_unit_assert=>assert_equals( exp = `Without storage type`
                                        act = lt_area[ 3 ]-title ).
    cl_abap_unit_assert=>assert_equals( exp = `Storage type 0041`
                                        act = lt_lane[ lane = `2000` ]-area ).
    cl_abap_unit_assert=>assert_true( xsdbool( lt_lane[ lane = `2000` ]-y > CONV decfloat34( '11.25' ) ) ).
    " side by side
    cl_abap_unit_assert=>assert_equals( exp = lt_lane[ lane = `2000` ]-y
                                        act = lt_lane[ lane = `2001` ]-y ).
    cl_abap_unit_assert=>assert_true( xsdbool( lt_lane[ lane = `2001` ]-x > lt_lane[ lane = `2000` ]-x ) ).

  ENDMETHOD.

  METHOD lane_without_size.

    " placed like a common lane, but with no size the calculation could use
    DATA(lt_lane) = source( )->read_lanes( ).
    DATA(ls_lane) = lt_lane[ lane = `X-99` ].

    cl_abap_unit_assert=>assert_initial( ls_lane-width ).
    cl_abap_unit_assert=>assert_initial( ls_lane-height ).
    cl_abap_unit_assert=>assert_equals( exp = `Without storage type`
                                        act = ls_lane-area ).

  ENDMETHOD.

  METHOD moves_in_and_out_added.

    DATA(lt_moves) = zcerp_cl_ewm_whm_live_source=>moves_merge(
                                 moves_in  = VALUE #( ( bin = `L-01`     moves = 3 last_at = '20260510120000' )
                                                      ( bin = `00002000` moves = 1 last_at = '20260401080000' ) )
                                 moves_out = VALUE #( ( bin = `L-01`     moves = 2 last_at = '20260520090000' )
                                                      ( bin = ``         moves = 9 ) ) ).

    " a task without a bin is not a move of a lane
    cl_abap_unit_assert=>assert_equals( exp = 2
                                        act = lines( lt_moves ) ).
    cl_abap_unit_assert=>assert_equals( exp = 5
                                        act = lt_moves[ bin = `L-01` ]-moves ).
    cl_abap_unit_assert=>assert_equals( exp = CONV timestamp( '20260520090000' )
                                        act = lt_moves[ bin = `L-01` ]-last_at ).
    cl_abap_unit_assert=>assert_equals( exp = 1
                                        act = lt_moves[ bin = `2000` ]-moves ).

  ENDMETHOD.

  METHOD gates_as_handed_in.

    DATA(lt_gate) = source( )->read_gates( ).

    cl_abap_unit_assert=>assert_equals( exp = `DOOR-01`
                                        act = lt_gate[ 1 ]-title ).

  ENDMETHOD.

  METHOD open_tasks_on_the_lanes.

    DATA(lt_activity) = zcerp_cl_ewm_whm_live_source=>tasks_take(
        activity = VALUE #( ( lane = `L-01` moves = 4 ) )
        tasks    = zcerp_cl_ewm_whm_live_source=>moves_merge(
                               moves_in  = VALUE #( ( bin = `L-01` moves = 1 ) ( bin = `00002000` moves = 2 ) )
                               moves_out = VALUE #( ( bin = `L-01` moves = 1 ) ) ) ).

    cl_abap_unit_assert=>assert_equals( exp = 2
                                        act = lt_activity[ lane = `L-01` ]-open_tasks ).
    cl_abap_unit_assert=>assert_equals( exp = 4
                                        act = lt_activity[ lane = `L-01` ]-moves ).
    " a lane without a row of the snapshot gets one
    cl_abap_unit_assert=>assert_equals( exp = 2
                                        act = lt_activity[ lane = `2000` ]-open_tasks ).

  ENDMETHOD.

  METHOD demand_by_month.

    " m3 as it went out; 100 pieces of 1200 x 800 x 27.5 mm are 2.64 m3; a
    " material without sizes and without m3 is left out
    DATA(lt_demand) = zcerp_cl_ewm_whm_live_source=>demand_of(
      issues    = VALUE #( ( material = `M-1` period = `202601` quantity = 3 m3 = 3 )
                           ( material = `M-1` period = `202601` quantity = 100 )
                           ( material = `M-1` period = `202602` quantity = 2 m3 = 2 )
                           ( material = `M9`  period = `202602` quantity = 5 ) )
      materials = VALUE #( ( material = `M-1` length_mm = 1200 width_mm = 800 thickness = '27.5' ) ) ).

    cl_abap_unit_assert=>assert_equals( exp = 2
                                        act = lines( lt_demand ) ).
    cl_abap_unit_assert=>assert_equals( exp = CONV zcerp_if_ewm_whm_source=>ty_number( '5.64' )
                                        act = lt_demand[ material = `M-1` period = `202601` ]-quantity ).
    cl_abap_unit_assert=>assert_equals( exp = CONV zcerp_if_ewm_whm_source=>ty_number( 2 )
                                        act = lt_demand[ material = `M-1` period = `202602` ]-quantity ).

  ENDMETHOD.

ENDCLASS.


CLASS ltcl_mock DEFINITION FINAL FOR TESTING RISK LEVEL HARMLESS DURATION SHORT.

  PRIVATE SECTION.

    DATA mv_today TYPE d.
    DATA mo_source TYPE REF TO zcerp_if_ewm_whm_source.

    METHODS setup.

    METHODS lanes_of_the_hall       FOR TESTING RAISING cx_static_check.
    METHODS dock_doors              FOR TESTING RAISING cx_static_check.
    METHODS stock_on_the_lanes      FOR TESTING RAISING cx_static_check.
    METHODS pallet_at_the_back      FOR TESTING RAISING cx_static_check.
    METHODS oldest_at_the_back      FOR TESTING RAISING cx_static_check.
    METHODS blocked_pallets         FOR TESTING RAISING cx_static_check.
    METHODS two_products_in_a_lane  FOR TESTING RAISING cx_static_check.
    METHODS value_per_price_unit    FOR TESTING RAISING cx_static_check.
    METHODS pallets_of_the_master   FOR TESTING RAISING cx_static_check.
    METHODS planned_goods_issues    FOR TESTING RAISING cx_static_check.
    METHODS demand_of_the_year      FOR TESTING RAISING cx_static_check.
    METHODS history_of_today_only   FOR TESTING RAISING cx_static_check.
    METHODS moves_of_the_tasks      FOR TESTING RAISING cx_static_check.
    METHODS moved_pallet            FOR TESTING RAISING cx_static_check.
    METHODS monitor_on_the_sample   FOR TESTING RAISING cx_static_check.

ENDCLASS.


CLASS ltcl_mock IMPLEMENTATION.

  METHOD setup.

    zabaputil_cl_bus_mock=>reset( ).
    " the mock dates its stock and deliveries from today in UTC
    mv_today  = zabaputil_cl_util_util_context=>time_get_utc_now( )-date.
    mo_source = NEW zcerp_cl_ewm_whm_live_source( key_date = mv_today ).

  ENDMETHOD.

  METHOD lanes_of_the_hall.

    " ten rows of 24 lanes, 240 in all, with their place, 2.6 m wide, as
    " deep as their pallet places
    DATA(lt_lane) = mo_source->read_lanes( ).
    DATA(ls_lane) = lt_lane[ lane = `4103` ].

    cl_abap_unit_assert=>assert_equals( exp = 240
                                        act = lines( lt_lane ) ).
    cl_abap_unit_assert=>assert_equals( exp = `Lane B`
                                        act = ls_lane-area ).
    cl_abap_unit_assert=>assert_equals( exp = CONV zcerp_if_ewm_whm_source=>ty_number( 24 )
                                        act = ls_lane-x ).
    cl_abap_unit_assert=>assert_equals( exp = CONV zcerp_if_ewm_whm_source=>ty_number( 19 )
                                        act = ls_lane-y ).
    cl_abap_unit_assert=>assert_equals( exp = CONV zcerp_if_ewm_whm_source=>ty_number( '2.6' )
                                        act = ls_lane-width ).
    cl_abap_unit_assert=>assert_equals( exp = CONV zcerp_if_ewm_whm_source=>ty_number( 5 )
                                        act = ls_lane-height ).
    cl_abap_unit_assert=>assert_true( lt_lane[ lane = `4307` ]-locked ).
    cl_abap_unit_assert=>assert_equals( exp = 10
                                        act = lines( mo_source->read_areas( ) ) ).

  ENDMETHOD.

  METHOD dock_doors.

    DATA(lt_gate) = mo_source->read_gates( ).

    " the goods receipt doors on the left wall, the goods issue doors on
    " the right one
    cl_abap_unit_assert=>assert_equals( exp = 12
                                        act = lines( lt_gate ) ).
    cl_abap_unit_assert=>assert_equals( exp = CONV zcerp_if_ewm_whm_source=>ty_number( 3 )
                                        act = lt_gate[ gate = `DOOR-02` ]-x ).
    cl_abap_unit_assert=>assert_equals( exp = CONV zcerp_if_ewm_whm_source=>ty_number( 195 )
                                        act = lt_gate[ gate = `DOOR-08` ]-x ).

  ENDMETHOD.

  METHOD stock_on_the_lanes.

    DATA(lt_stock) = mo_source->read_stock( ).

    cl_abap_unit_assert=>assert_equals( exp = 3346
                                        act = lines( lt_stock ) ).
    cl_abap_unit_assert=>assert_equals( exp = 15
                                        act = REDUCE i( INIT n = 0 FOR s IN lt_stock WHERE ( lane = `4001` ) NEXT n = n + 1 ) ).
    cl_abap_unit_assert=>assert_false( xsdbool( line_exists( lt_stock[ lane = `4006` ] ) ) ).

  ENDMETHOD.

  METHOD pallet_at_the_back.

    " the pallet at the back of lane 4001: its volume from the handling
    " unit, its value from the price of the valuation, its age from the
    " goods receipt
    DATA(lt_stock) = mo_source->read_stock( ).
    DATA(ls_stock) = lt_stock[ lane = `4001` seq = 1 ].

    cl_abap_unit_assert=>assert_equals( exp = `B-1001`
                                        act = ls_stock-material ).
    cl_abap_unit_assert=>assert_equals( exp = CONV zcerp_if_ewm_whm_source=>ty_number( '1.056' )
                                        act = ls_stock-volume ).
    cl_abap_unit_assert=>assert_equals( exp = CONV zcerp_if_ewm_whm_source=>ty_amount( '392.00' )
                                        act = ls_stock-value ).
    cl_abap_unit_assert=>assert_equals( exp = CONV d( mv_today - 15 )
                                        act = ls_stock-gr_date ).
    cl_abap_unit_assert=>assert_initial( ls_stock-category ).
    cl_abap_unit_assert=>assert_equals( exp = `EUR`
                                        act = mo_source->read_currency( ) ).

  ENDMETHOD.

  METHOD oldest_at_the_back.

    DATA(lt_stock) = mo_source->read_stock( ).

    LOOP AT lt_stock INTO DATA(ls_stock) WHERE lane = `4105` AND seq > 1.
      DATA(ls_behind) = lt_stock[ lane = `4105` seq = ls_stock-seq - 1 ].
      cl_abap_unit_assert=>assert_true( xsdbool( ls_behind-gr_date < ls_stock-gr_date ) ).
    ENDLOOP.
    cl_abap_unit_assert=>assert_equals( exp = 14
                                        act = ls_stock-seq ).

  ENDMETHOD.

  METHOD blocked_pallets.

    " the stock type B6 of the sample is blocked stock
    DATA(lt_stock) = mo_source->read_stock( ).

    cl_abap_unit_assert=>assert_equals( exp = zcerp_if_ewm_whm_source=>cs_category-blocked
                                        act = lt_stock[ lane = `4015` seq = 2 ]-category ).
    cl_abap_unit_assert=>assert_equals( exp = zcerp_if_ewm_whm_source=>cs_category-blocked
                                        act = lt_stock[ lane = `4120` seq = 2 ]-category ).
    cl_abap_unit_assert=>assert_initial( lt_stock[ lane = `4015` seq = 1 ]-category ).

  ENDMETHOD.

  METHOD two_products_in_a_lane.

    " three pallets of dry concrete were put in front of the plaster
    DATA(lt_stock) = mo_source->read_stock( ).

    cl_abap_unit_assert=>assert_equals( exp = `B-1015`
                                        act = lt_stock[ lane = `4022` seq = 16 ]-material ).
    cl_abap_unit_assert=>assert_equals( exp = `B-1016`
                                        act = lt_stock[ lane = `4022` seq = 17 ]-material ).
    cl_abap_unit_assert=>assert_equals( exp = `B-1016`
                                        act = lt_stock[ lane = `4022` seq = 19 ]-material ).

  ENDMETHOD.

  METHOD value_per_price_unit.

    " 16 packs of bricks at 3,400.00 per 100 packs
    DATA(lt_stock) = mo_source->read_stock( ).

    cl_abap_unit_assert=>assert_equals( exp = CONV zcerp_if_ewm_whm_source=>ty_amount( '544.00' )
                                        act = lt_stock[ lane = `4419` seq = 1 ]-value ).

  ENDMETHOD.

  METHOD pallets_of_the_master.

    DATA(lt_material) = mo_source->read_materials( ).
    DATA(ls_material) = lt_material[ material = `B-2004` ].

    cl_abap_unit_assert=>assert_equals( exp = 80
                                        act = lines( lt_material ) ).
    cl_abap_unit_assert=>assert_equals( exp = `Mineral wool 100 mm, roll`
                                        act = ls_material-name ).
    cl_abap_unit_assert=>assert_equals( exp = `B`
                                        act = ls_material-prodgroup ).
    cl_abap_unit_assert=>assert_equals( exp = 1200
                                        act = ls_material-length_mm ).
    cl_abap_unit_assert=>assert_equals( exp = 1000
                                        act = ls_material-width_mm ).
    cl_abap_unit_assert=>assert_equals( exp = CONV zcerp_if_ewm_whm_source=>ty_s_material-thickness( 80 )
                                        act = ls_material-thickness ).
    cl_abap_unit_assert=>assert_equals( exp = 24
                                        act = ls_material-pieces ).

  ENDMETHOD.

  METHOD planned_goods_issues.

    " the delivery items of the next two weeks with a volume
    DATA(lt_plan) = mo_source->read_plan( ).
    DATA(lv_until) = CONV d( mv_today + 14 ).

    cl_abap_unit_assert=>assert_not_initial( lt_plan ).
    LOOP AT lt_plan INTO DATA(ls_plan).
      cl_abap_unit_assert=>assert_equals( exp = zcerp_if_ewm_whm_source=>cs_direction-out
                                          act = ls_plan-direction ).
      cl_abap_unit_assert=>assert_true( xsdbool( ls_plan-plan_date >= mv_today AND ls_plan-plan_date <= lv_until ) ).
    ENDLOOP.

  ENDMETHOD.

  METHOD demand_of_the_year.

    " the bags of tile adhesive that went out, month by month, as m3 of
    " their pallet
    DATA(lt_demand) = mo_source->read_demand( ).

    cl_abap_unit_assert=>assert_equals( exp = 12
                                        act = REDUCE i( INIT n = 0 FOR d IN lt_demand WHERE ( material = `B-1001` ) NEXT n = n + 1 ) ).
    LOOP AT lt_demand INTO DATA(ls_demand) WHERE material = `B-1001`.
      cl_abap_unit_assert=>assert_true( xsdbool( ls_demand-quantity > 0 ) ).
    ENDLOOP.

  ENDMETHOD.

  METHOD history_of_today_only.

    " the sample is no history: today's snapshot, kept in memory
    DATA(lt_history) = mo_source->read_history( ).

    cl_abap_unit_assert=>assert_equals( exp = lines( mo_source->read_lanes( ) )
                                        act = lines( lt_history ) ).
    LOOP AT lt_history INTO DATA(ls_history).
      cl_abap_unit_assert=>assert_equals( exp = mv_today
                                          act = ls_history-hist_date ).
    ENDLOOP.
    " 15 pallets of 1.056 m3
    cl_abap_unit_assert=>assert_equals( exp = CONV zcerp_if_ewm_whm_source=>ty_number( '15.840' )
                                        act = lt_history[ lane = `4001` ]-quantity ).
    " a lane of last season's stock: older than 90 days
    cl_abap_unit_assert=>assert_not_initial( lt_history[ lane = `4008` ]-old_quantity ).

  ENDMETHOD.

  METHOD moves_of_the_tasks.

    " the lanes the forklifts served today have moves, the empty lane 4006
    " has an open task for the next pallet
    DATA(lt_activity) = mo_source->read_activity( ).

    cl_abap_unit_assert=>assert_true( xsdbool( lt_activity[ lane = `4001` ]-moves > 0 ) ).
    cl_abap_unit_assert=>assert_equals( exp = 1
                                        act = lt_activity[ lane = `4006` ]-open_tasks ).
    cl_abap_unit_assert=>assert_equals( exp = CONV d( mv_today - 90 )
                                        act = lt_activity[ lane = `4209` ]-last_move ).

  ENDMETHOD.

  METHOD moved_pallet.

    " a pallet moved into an empty lane of its row is read there
    DATA(ls_ewm) = zabaputil_cl_bus_mock=>ewm_get( ).
    zabaputil_cl_bus_mock=>ewm_hu_move( EXPORTING iv_lgnum   = `W100`
                                                  iv_huident = `900000001`
                                                  iv_lgpla   = `4006`
                                        CHANGING  cs_ewm     = ls_ewm ).
    zabaputil_cl_bus_mock=>ewm_set( ls_ewm ).

    DATA(lt_stock) = NEW zcerp_cl_ewm_whm_live_source( key_date = mv_today )->zcerp_if_ewm_whm_source~read_stock( ).

    cl_abap_unit_assert=>assert_equals( exp = `900000001`
                                        act = zabaputil_cl_bus_mock=>plain( lt_stock[ lane = `4006` ]-hu ) ).
    cl_abap_unit_assert=>assert_equals( exp = 14
                                        act = REDUCE i( INIT n = 0 FOR s IN lt_stock WHERE ( lane = `4001` ) NEXT n = n + 1 ) ).

  ENDMETHOD.

  METHOD monitor_on_the_sample.

    " what the apps do with ?source=demo: the source of the monitor, the
    " calculation and the proposals on the sample data
    DATA(lo_source) = zcerp_cl_ewm_whm_sources=>get( ).
    DATA(lo_calc) = NEW zcerp_cl_ewm_whm_calc( lo_source ).
    lo_calc->run( key_date = mv_today
                  old_days = 90 ).
    DATA(lo_advice) = NEW zcerp_cl_ewm_whm_advice( source = lo_source
                                                  calc   = lo_calc ).
    lo_advice->run( key_date = mv_today
                    old_days = 90 ).

    " 217 lanes with stock, 80 products
    cl_abap_unit_assert=>assert_equals( exp = 217
                                        act = lo_calc->s_total-lanes_used ).
    cl_abap_unit_assert=>assert_equals( exp = `EUR`
                                        act = lo_calc->s_total-currency ).
    cl_abap_unit_assert=>assert_equals( exp = 80
                                        act = lo_calc->s_total-materials ).
    cl_abap_unit_assert=>assert_true( xsdbool( lo_calc->s_total-quantity > 500 ) ).

  ENDMETHOD.

ENDCLASS.
