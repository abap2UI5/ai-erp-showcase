" The key figures under ABAP Unit, with a storage small enough to work out by
" hand: lanes of 2.7 m x 12 m and packages of 2500 x 675 x 12 mm with 78
" pieces - 1.580 m3 each, 17 behind each other, 5 on top, 85 in a lane.

CLASS ltd_source DEFINITION FINAL FOR TESTING.

  PUBLIC SECTION.
    INTERFACES zcerp_if_ewm_whm_source.

    DATA t_lane     TYPE zcerp_if_ewm_whm_source=>ty_t_lane.
    DATA t_material TYPE zcerp_if_ewm_whm_source=>ty_t_material.
    DATA t_stock    TYPE zcerp_if_ewm_whm_source=>ty_t_stock.
    DATA t_plan     TYPE zcerp_if_ewm_whm_source=>ty_t_plan.
    DATA t_activity TYPE zcerp_if_ewm_whm_source=>ty_t_activity.
    DATA t_demand   TYPE zcerp_if_ewm_whm_source=>ty_t_demand.

    METHODS lane_add
      IMPORTING
        lane       TYPE string
        inactive   TYPE abap_bool DEFAULT abap_false
        width      TYPE zcerp_if_ewm_whm_source=>ty_number DEFAULT '2.7'
        last_count TYPE d OPTIONAL.
    METHODS stock_add
      IMPORTING
        lane     TYPE string
        material TYPE string
        count    TYPE i
        gr_date  TYPE d
        category TYPE string OPTIONAL.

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
    CLEAR result.
  ENDMETHOD.

  METHOD zcerp_if_ewm_whm_source~read_activity.
    result = t_activity.
  ENDMETHOD.

  METHOD zcerp_if_ewm_whm_source~read_history.
    CLEAR result.
  ENDMETHOD.

  METHOD zcerp_if_ewm_whm_source~read_cost_rate.
    CLEAR result.
  ENDMETHOD.

  METHOD zcerp_if_ewm_whm_source~read_demand.
    result = t_demand.
  ENDMETHOD.

  METHOD lane_add.

    " side by side, 3 m from one to the next
    INSERT VALUE #( lane       = lane
                    area       = `A`
                    x          = lines( t_lane ) * 3
                    width      = width
                    height     = 12
                    inactive   = inactive
                    last_count = last_count )
           INTO TABLE t_lane.

  ENDMETHOD.

  METHOD stock_add.

    DO count TIMES.
      INSERT VALUE #( lane     = lane
                      material = material
                      hu       = |{ lines( t_stock ) + 1 }|
                      gr_date  = gr_date
                      volume   = '1.58'
                      category = category
                      value    = 100 )
             INTO TABLE t_stock.
    ENDDO.

  ENDMETHOD.

ENDCLASS.


CLASS ltcl_calc DEFINITION FINAL FOR TESTING RISK LEVEL HARMLESS DURATION SHORT.

  PRIVATE SECTION.

    CONSTANTS c_today TYPE d VALUE '20260601'.
    CONSTANTS c_new   TYPE d VALUE '20260520'.
    CONSTANTS c_old   TYPE d VALUE '20260101'.

    DATA mo_source TYPE REF TO ltd_source.
    DATA mo_calc   TYPE REF TO zcerp_cl_ewm_whm_calc.

    METHODS setup.

    METHODS capacity_with_given_stack FOR TESTING.
    METHODS capacity_with_worked_out_stack FOR TESTING.
    METHODS capacity_of_too_narrow_lane FOR TESTING.
    METHODS capacity_of_empty_lane FOR TESTING.
    METHODS fill_and_old_stock FOR TESTING.
    METHODS lane_is_sized_by_main_material FOR TESTING.
    METHODS inactive_lane_has_no_capacity FOR TESTING.
    METHODS nearly_empty_lane_is_quick_win FOR TESTING.
    METHODS single_lane_is_not_compressed FOR TESTING.
    METHODS abc_by_cumulated_sales FOR TESTING.
    METHODS totals FOR TESTING.
    METHODS handling_units_oldest_first FOR TESTING.
    METHODS wide_packages_take_neighbour FOR TESTING.
    METHODS two_free_neighbours_stay_open FOR TESTING.
    METHODS stock_by_product_group FOR TESTING.
    METHODS stock_by_age FOR TESTING.
    METHODS stock_by_abc_class FOR TESTING.
    METHODS special_stock FOR TESTING.
    METHODS planned_movements FOR TESTING.
    METHODS counted_this_year FOR TESTING.
    METHODS given_stack_is_reported FOR TESTING.
    METHODS age_tasks_and_length FOR TESTING.
    METHODS variation_of_a_demand FOR TESTING.
    METHODS xyz_by_variation FOR TESTING.
    METHODS safety_stock_formula FOR TESTING.
    METHODS twelve_months_before_key_date FOR TESTING.
    METHODS xyz_and_safety_per_material FOR TESTING.

ENDCLASS.


CLASS ltcl_calc IMPLEMENTATION.

  METHOD setup.

    mo_source = NEW #( ).
    mo_source->t_material = VALUE #(
      ( material = `M1` name = `Product 12` prodgroup = `G1` length_mm = 2500 width_mm = 675  thickness = 12 pieces = 78 stack = 5 sales = 80 )
      ( material = `M2` name = `Product 9`  prodgroup = `G2` length_mm = 2500 width_mm = 1250 thickness = 9  pieces = 80 stack = 0 sales = 15 )
      ( material = `M3` name = `Product 15` prodgroup = `G1` length_mm = 2500 width_mm = 675  thickness = 15 pieces = 60 stack = 5 sales = 5 ) ).

    mo_calc = NEW #( mo_source ).

  ENDMETHOD.

  METHOD capacity_with_given_stack.

    DATA(ls_capacity) = zcerp_cl_ewm_whm_calc=>capacity( lane     = VALUE #( width = '2.7' height = 12 )
                                                        material = mo_source->t_material[ 1 ] ).

    cl_abap_unit_assert=>assert_equals( exp = 1
                                        act = ls_capacity-across ).
    cl_abap_unit_assert=>assert_equals( exp = 17
                                        act = ls_capacity-deep ).
    cl_abap_unit_assert=>assert_equals( exp = 5
                                        act = ls_capacity-stack ).
    cl_abap_unit_assert=>assert_equals( exp = 85
                                        act = ls_capacity-packages ).
    cl_abap_unit_assert=>assert_equals( exp = CONV zcerp_cl_ewm_whm_calc=>ty_number( '1.58' )
                                        act = ls_capacity-package_volume ).
    cl_abap_unit_assert=>assert_equals( exp = CONV zcerp_cl_ewm_whm_calc=>ty_number( '134.3' )
                                        act = ls_capacity-volume ).
    cl_abap_unit_assert=>assert_false( ls_capacity-overwidth ).

  ENDMETHOD.

  METHOD capacity_with_worked_out_stack.

    " 80 pieces of 9 mm on a pallet: 0.87 m. A package 1.25 m wide may be
    " stacked three times as high, 3.8 m - five of them
    DATA(ls_capacity) = zcerp_cl_ewm_whm_calc=>capacity( lane     = VALUE #( width = 12 height = '2.7' )
                                                        material = mo_source->t_material[ 2 ] ).

    cl_abap_unit_assert=>assert_equals( exp = 5
                                        act = ls_capacity-stack ).
    " and the lane is the same lane lying on its side
    cl_abap_unit_assert=>assert_equals( exp = 9
                                        act = ls_capacity-deep ).
    cl_abap_unit_assert=>assert_equals( exp = 45
                                        act = ls_capacity-packages ).

  ENDMETHOD.

  METHOD capacity_of_too_narrow_lane.

    DATA(ls_capacity) = zcerp_cl_ewm_whm_calc=>capacity( lane     = VALUE #( width = '2.2' height = 12 )
                                                        material = mo_source->t_material[ 1 ] ).

    cl_abap_unit_assert=>assert_true( ls_capacity-overwidth ).
    cl_abap_unit_assert=>assert_equals( exp = 1
                                        act = ls_capacity-across ).

  ENDMETHOD.

  METHOD capacity_of_empty_lane.

    cl_abap_unit_assert=>assert_equals(
        exp = CONV zcerp_cl_ewm_whm_calc=>ty_number( '127.5' )
        act = zcerp_cl_ewm_whm_calc=>capacity_empty( VALUE #( width = '2.7' height = 12 ) ) ).

  ENDMETHOD.

  METHOD fill_and_old_stock.

    mo_source->lane_add( `L1` ).
    mo_source->stock_add( lane     = `L1`
                          material = `M1`
                          count    = 34
                          gr_date  = c_new ).
    mo_source->stock_add( lane     = `L1`
                          material = `M1`
                          count    = 17
                          gr_date  = c_old ).

    mo_calc->run( key_date = c_today
                  old_days = 90 ).

    DATA(ls_lane) = mo_calc->t_lane[ 1 ].
    cl_abap_unit_assert=>assert_equals( exp = 51
                                        act = ls_lane-hu_count ).
    cl_abap_unit_assert=>assert_equals( exp = CONV zcerp_cl_ewm_whm_calc=>ty_number( '80.58' )
                                        act = ls_lane-quantity ).
    " 51 of 85 packages
    cl_abap_unit_assert=>assert_equals( exp = CONV zcerp_cl_ewm_whm_calc=>ty_number( '0.6' )
                                        act = ls_lane-fill ).
    cl_abap_unit_assert=>assert_equals( exp = CONV zcerp_cl_ewm_whm_calc=>ty_number( '26.86' )
                                        act = ls_lane-old_quantity ).
    cl_abap_unit_assert=>assert_equals( exp = CONV zcerp_cl_ewm_whm_calc=>ty_number( '0.333' )
                                        act = ls_lane-old_share ).

  ENDMETHOD.

  METHOD lane_is_sized_by_main_material.

    mo_source->lane_add( `L1` ).
    mo_source->stock_add( lane     = `L1`
                          material = `M3`
                          count    = 2
                          gr_date  = c_new ).
    mo_source->stock_add( lane     = `L1`
                          material = `M1`
                          count    = 10
                          gr_date  = c_new ).

    mo_calc->run( key_date = c_today
                  old_days = 90 ).

    DATA(ls_lane) = mo_calc->t_lane[ 1 ].
    cl_abap_unit_assert=>assert_equals( exp = `M1`
                                        act = ls_lane-material ).
    cl_abap_unit_assert=>assert_equals( exp = `Product 12`
                                        act = ls_lane-material_name ).
    cl_abap_unit_assert=>assert_true( ls_lane-mixed ).

  ENDMETHOD.

  METHOD inactive_lane_has_no_capacity.

    mo_source->lane_add( lane     = `L1`
                         inactive = abap_true ).
    mo_source->lane_add( `L2` ).

    mo_calc->run( key_date = c_today
                  old_days = 90 ).

    cl_abap_unit_assert=>assert_initial( mo_calc->t_lane[ 1 ]-capacity ).
    cl_abap_unit_assert=>assert_equals( exp = 1
                                        act = mo_calc->s_total-lanes_inactive ).
    " the other one is empty and counts with the capacity of an empty lane
    cl_abap_unit_assert=>assert_equals( exp = CONV zcerp_cl_ewm_whm_calc=>ty_number( '127.5' )
                                        act = mo_calc->s_total-free_capacity ).

  ENDMETHOD.

  METHOD nearly_empty_lane_is_quick_win.

    " 10 and 60 packages of one material in two lanes of 85. Each lot fits
    " into what is free in the other lane (25 and 75 places), so both lanes
    " could be emptied - but only the one with ten packages is a quick win,
    " the other is filled above a quarter
    mo_source->lane_add( `L1` ).
    mo_source->lane_add( `L2` ).
    mo_source->stock_add( lane     = `L1`
                          material = `M1`
                          count    = 10
                          gr_date  = c_new ).
    mo_source->stock_add( lane     = `L2`
                          material = `M1`
                          count    = 60
                          gr_date  = c_new ).

    mo_calc->run( key_date = c_today
                  old_days = 90 ).

    DATA(ls_small) = mo_calc->t_lane[ lane = `L1` ].
    DATA(ls_large) = mo_calc->t_lane[ lane = `L2` ].

    cl_abap_unit_assert=>assert_equals( exp = 2
                                        act = ls_small-mat_lanes ).
    cl_abap_unit_assert=>assert_true( ls_small-compress ).
    cl_abap_unit_assert=>assert_true( ls_small-quick_win ).
    cl_abap_unit_assert=>assert_true( ls_large-compress ).
    cl_abap_unit_assert=>assert_false( ls_large-quick_win ).
    cl_abap_unit_assert=>assert_equals( exp = 1
                                        act = mo_calc->s_total-quick_wins ).

  ENDMETHOD.

  METHOD single_lane_is_not_compressed.

    mo_source->lane_add( `L1` ).
    mo_source->stock_add( lane     = `L1`
                          material = `M1`
                          count    = 3
                          gr_date  = c_new ).

    mo_calc->run( key_date = c_today
                  old_days = 90 ).

    DATA(ls_lane) = mo_calc->t_lane[ 1 ].
    cl_abap_unit_assert=>assert_true( ls_lane-single_lane ).
    cl_abap_unit_assert=>assert_false( ls_lane-compress ).
    cl_abap_unit_assert=>assert_false( ls_lane-quick_win ).

  ENDMETHOD.

  METHOD abc_by_cumulated_sales.

    " sales of 80, 15 and 5: the first 80 % are A, up to 95 % B, the rest C
    mo_source->lane_add( `L1` ).
    mo_source->lane_add( `L2` ).
    mo_source->lane_add( `L3` ).
    mo_source->stock_add( lane     = `L1`
                          material = `M1`
                          count    = 1
                          gr_date  = c_new ).
    mo_source->stock_add( lane     = `L2`
                          material = `M2`
                          count    = 1
                          gr_date  = c_new ).
    mo_source->stock_add( lane     = `L3`
                          material = `M3`
                          count    = 1
                          gr_date  = c_new ).

    mo_calc->run( key_date = c_today
                  old_days = 90 ).

    cl_abap_unit_assert=>assert_equals( exp = `A`
                                        act = mo_calc->t_lane[ lane = `L1` ]-abc ).
    cl_abap_unit_assert=>assert_equals( exp = `B`
                                        act = mo_calc->t_lane[ lane = `L2` ]-abc ).
    cl_abap_unit_assert=>assert_equals( exp = `C`
                                        act = mo_calc->t_material[ material = `M3` ]-abc ).

  ENDMETHOD.

  METHOD totals.

    mo_source->lane_add( `L1` ).
    mo_source->lane_add( `L2` ).
    mo_source->lane_add( `L3` ).
    mo_source->stock_add( lane     = `L1`
                          material = `M1`
                          count    = 85
                          gr_date  = c_old ).
    mo_source->stock_add( lane     = `L2`
                          material = `M1`
                          count    = 17
                          gr_date  = c_new ).

    mo_calc->run( key_date = c_today
                  old_days = 90 ).

    DATA(ls_total) = mo_calc->s_total.
    cl_abap_unit_assert=>assert_equals( exp = 3
                                        act = ls_total-lanes ).
    cl_abap_unit_assert=>assert_equals( exp = 2
                                        act = ls_total-lanes_used ).
    cl_abap_unit_assert=>assert_equals( exp = 1
                                        act = ls_total-lanes_free ).
    cl_abap_unit_assert=>assert_equals( exp = 1
                                        act = ls_total-materials ).
    " 102 packages of 1.58 m3
    cl_abap_unit_assert=>assert_equals( exp = CONV zcerp_cl_ewm_whm_calc=>ty_number( '161.16' )
                                        act = ls_total-quantity ).
    " two lanes of 134.3 m3 and an empty one of 127.5 m3
    cl_abap_unit_assert=>assert_equals( exp = CONV zcerp_cl_ewm_whm_calc=>ty_number( '396.1' )
                                        act = ls_total-capacity ).
    " one lane full, one at a fifth
    cl_abap_unit_assert=>assert_equals( exp = CONV zcerp_cl_ewm_whm_calc=>ty_number( '0.6' )
                                        act = ls_total-fill_used ).
    cl_abap_unit_assert=>assert_equals( exp = CONV zcerp_cl_ewm_whm_calc=>ty_number( '134.3' )
                                        act = ls_total-old_quantity ).

  ENDMETHOD.

  METHOD handling_units_oldest_first.

    mo_source->lane_add( `L1` ).
    mo_source->stock_add( lane     = `L1`
                          material = `M1`
                          count    = 1
                          gr_date  = c_new ).
    mo_source->stock_add( lane     = `L1`
                          material = `M1`
                          count    = 1
                          gr_date  = c_old ).

    mo_calc->run( key_date = c_today
                  old_days = 90 ).

    DATA(lt_hu) = mo_calc->hus( `L1` ).
    cl_abap_unit_assert=>assert_equals( exp = 2
                                        act = lines( lt_hu ) ).
    cl_abap_unit_assert=>assert_equals( exp = c_old
                                        act = lt_hu[ 1 ]-gr_date ).
    cl_abap_unit_assert=>assert_equals( exp = 151
                                        act = lt_hu[ 1 ]-age ).
    cl_abap_unit_assert=>assert_true( lt_hu[ 1 ]-old ).
    cl_abap_unit_assert=>assert_false( lt_hu[ 2 ]-old ).

  ENDMETHOD.

  METHOD wide_packages_take_neighbour.

    " packages of 2.5 m in a lane of 2.2 m, and the lane next to it empty
    mo_source->lane_add( lane  = `L1`
                         width = '2.2' ).
    mo_source->lane_add( lane  = `L2`
                         width = '2.2' ).
    mo_source->lane_add( lane  = `L3`
                         width = '2.2' ).
    mo_source->stock_add( lane     = `L1`
                          material = `M1`
                          count    = 5
                          gr_date  = c_new ).
    mo_source->stock_add( lane     = `L3`
                          material = `M3`
                          count    = 5
                          gr_date  = c_new ).

    mo_calc->run( key_date = c_today
                  old_days = 90 ).

    " L2 is the one free neighbour of L1 - and of L3, which comes too late
    DATA(ls_wide)  = mo_calc->t_lane[ lane = `L1` ].
    DATA(ls_taken) = mo_calc->t_lane[ lane = `L2` ].
    DATA(ls_late)  = mo_calc->t_lane[ lane = `L3` ].

    cl_abap_unit_assert=>assert_true( ls_wide-overwidth ).
    cl_abap_unit_assert=>assert_equals( exp = `L2`
                                        act = ls_wide-takes ).
    cl_abap_unit_assert=>assert_equals( exp = `L1`
                                        act = ls_taken-taken_by ).
    cl_abap_unit_assert=>assert_initial( ls_taken-capacity ).
    cl_abap_unit_assert=>assert_true( ls_late-neighbour_open ).

    " a lane that is used up is neither free nor in use
    cl_abap_unit_assert=>assert_equals( exp = 1
                                        act = mo_calc->s_total-lanes_taken ).
    cl_abap_unit_assert=>assert_equals( exp = 0
                                        act = mo_calc->s_total-lanes_free ).
    cl_abap_unit_assert=>assert_equals( exp = 2
                                        act = mo_calc->s_total-lanes_used ).

  ENDMETHOD.

  METHOD two_free_neighbours_stay_open.

    mo_source->lane_add( lane  = `L1`
                         width = '2.2' ).
    mo_source->lane_add( lane  = `L2`
                         width = '2.2' ).
    mo_source->lane_add( lane  = `L3`
                         width = '2.2' ).
    mo_source->stock_add( lane     = `L2`
                          material = `M1`
                          count    = 5
                          gr_date  = c_new ).

    mo_calc->run( key_date = c_today
                  old_days = 90 ).

    " left or right - nobody but the people on the floor can say
    cl_abap_unit_assert=>assert_true( mo_calc->t_lane[ lane = `L2` ]-neighbour_open ).
    cl_abap_unit_assert=>assert_initial( mo_calc->t_lane[ lane = `L2` ]-takes ).
    cl_abap_unit_assert=>assert_equals( exp = 2
                                        act = mo_calc->s_total-lanes_free ).

  ENDMETHOD.

  METHOD stock_by_product_group.

    mo_source->lane_add( `L1` ).
    mo_source->lane_add( `L2` ).
    mo_source->lane_add( `L3` ).
    mo_source->stock_add( lane     = `L1`
                          material = `M1`
                          count    = 5
                          gr_date  = c_new ).
    mo_source->stock_add( lane     = `L2`
                          material = `M2`
                          count    = 4
                          gr_date  = c_new ).
    mo_source->stock_add( lane     = `L3`
                          material = `M3`
                          count    = 1
                          gr_date  = c_new ).

    mo_calc->run( key_date = c_today
                  old_days = 90 ).

    " M1 and M3 are group G1: six packages of ten
    cl_abap_unit_assert=>assert_equals( exp = 2
                                        act = lines( mo_calc->t_group ) ).
    cl_abap_unit_assert=>assert_equals( exp = `G1`
                                        act = mo_calc->t_group[ 1 ]-key ).
    cl_abap_unit_assert=>assert_equals( exp = 2
                                        act = mo_calc->t_group[ 1 ]-count ).
    cl_abap_unit_assert=>assert_equals( exp = CONV zcerp_cl_ewm_whm_calc=>ty_number( '0.6' )
                                        act = mo_calc->t_group[ 1 ]-share ).
    cl_abap_unit_assert=>assert_equals( exp = CONV zcerp_cl_ewm_whm_calc=>ty_number( '0.4' )
                                        act = mo_calc->t_group[ 2 ]-share ).

  ENDMETHOD.

  METHOD stock_by_age.

    " 12 days, 70 days, 151 days and 200 days old
    mo_source->lane_add( `L1` ).
    mo_source->stock_add( lane     = `L1`
                          material = `M1`
                          count    = 4
                          gr_date  = c_new ).
    mo_source->stock_add( lane     = `L1`
                          material = `M1`
                          count    = 3
                          gr_date  = '20260323' ).
    mo_source->stock_add( lane     = `L1`
                          material = `M1`
                          count    = 2
                          gr_date  = c_old ).
    mo_source->stock_add( lane     = `L1`
                          material = `M1`
                          count    = 1
                          gr_date  = '20251113' ).

    mo_calc->run( key_date = c_today
                  old_days = 90 ).

    " every class is there, youngest first
    cl_abap_unit_assert=>assert_equals( exp = 4
                                        act = lines( mo_calc->t_age ) ).
    cl_abap_unit_assert=>assert_equals( exp = 4
                                        act = mo_calc->t_age[ key = zcerp_cl_ewm_whm_calc=>cs_age-key_0 ]-count ).
    cl_abap_unit_assert=>assert_equals( exp = 3
                                        act = mo_calc->t_age[ key = zcerp_cl_ewm_whm_calc=>cs_age-key_1 ]-count ).
    cl_abap_unit_assert=>assert_equals( exp = 2
                                        act = mo_calc->t_age[ key = zcerp_cl_ewm_whm_calc=>cs_age-key_2 ]-count ).
    cl_abap_unit_assert=>assert_equals( exp = 1
                                        act = mo_calc->t_age[ key = zcerp_cl_ewm_whm_calc=>cs_age-key_3 ]-count ).
    cl_abap_unit_assert=>assert_equals( exp = CONV zcerp_cl_ewm_whm_calc=>ty_number( '0.4' )
                                        act = mo_calc->t_age[ 1 ]-share ).

  ENDMETHOD.

  METHOD stock_by_abc_class.

    mo_source->lane_add( `L1` ).
    mo_source->lane_add( `L2` ).
    mo_source->stock_add( lane     = `L1`
                          material = `M1`
                          count    = 3
                          gr_date  = c_new ).
    mo_source->stock_add( lane     = `L2`
                          material = `M3`
                          count    = 1
                          gr_date  = c_new ).

    mo_calc->run( key_date = c_today
                  old_days = 90 ).

    " A, B and C are always there - B with nothing in it
    cl_abap_unit_assert=>assert_equals( exp = 3
                                        act = lines( mo_calc->t_abc ) ).
    cl_abap_unit_assert=>assert_equals( exp = 1
                                        act = mo_calc->t_abc[ key = `A` ]-count ).
    cl_abap_unit_assert=>assert_equals( exp = 0
                                        act = mo_calc->t_abc[ key = `B` ]-count ).
    cl_abap_unit_assert=>assert_equals( exp = CONV zcerp_cl_ewm_whm_calc=>ty_number( '0.25' )
                                        act = mo_calc->t_abc[ key = `C` ]-share ).

  ENDMETHOD.

  METHOD special_stock.

    mo_source->lane_add( `L1` ).
    mo_source->stock_add( lane     = `L1`
                          material = `M1`
                          count    = 7
                          gr_date  = c_new ).
    mo_source->stock_add( lane     = `L1`
                          material = `M1`
                          count    = 2
                          gr_date  = c_new
                          category = zcerp_if_ewm_whm_source=>cs_category-blocked ).
    mo_source->stock_add( lane     = `L1`
                          material = `M1`
                          count    = 1
                          gr_date  = c_new
                          category = zcerp_if_ewm_whm_source=>cs_category-remnant ).

    mo_calc->run( key_date = c_today
                  old_days = 90 ).

    " normal stock is no special stock; the largest comes first
    cl_abap_unit_assert=>assert_equals( exp = 2
                                        act = lines( mo_calc->t_special ) ).
    cl_abap_unit_assert=>assert_equals( exp = zcerp_if_ewm_whm_source=>cs_category-blocked
                                        act = mo_calc->t_special[ 1 ]-key ).
    cl_abap_unit_assert=>assert_equals( exp = 2
                                        act = mo_calc->t_special[ 1 ]-count ).
    cl_abap_unit_assert=>assert_equals( exp = CONV zcerp_cl_ewm_whm_calc=>ty_number( '0.2' )
                                        act = mo_calc->t_special[ 1 ]-share ).
    " and the value of the lane is the value of its handling units
    cl_abap_unit_assert=>assert_equals( exp = CONV zcerp_cl_ewm_whm_calc=>ty_amount( 1000 )
                                        act = mo_calc->s_total-value ).

  ENDMETHOD.

  METHOD planned_movements.

    mo_source->t_plan = VALUE #(
      ( direction = zcerp_if_ewm_whm_source=>cs_direction-in  plan_date = '20260531' volume = 999 )
      ( direction = zcerp_if_ewm_whm_source=>cs_direction-in  plan_date = '20260601' volume = 10 )
      ( direction = zcerp_if_ewm_whm_source=>cs_direction-out plan_date = '20260602' volume = 4 )
      ( direction = zcerp_if_ewm_whm_source=>cs_direction-in  plan_date = '20260604' volume = 20 )
      ( direction = zcerp_if_ewm_whm_source=>cs_direction-out plan_date = '20260608' volume = 50 )
      ( direction = zcerp_if_ewm_whm_source=>cs_direction-out plan_date = '20260609' volume = 999 ) ).

    mo_calc->run( key_date = c_today
                  old_days = 90 ).

    " yesterday is over, and the ninth is beyond the week
    DATA(ls_two)   = mo_calc->t_plan[ days = 1 ].
    DATA(ls_three) = mo_calc->t_plan[ days = 3 ].
    DATA(ls_week)  = mo_calc->t_plan[ days = 7 ].

    cl_abap_unit_assert=>assert_equals( exp = CONV zcerp_cl_ewm_whm_calc=>ty_number( 10 )
                                        act = ls_two-quantity_in ).
    cl_abap_unit_assert=>assert_equals( exp = CONV zcerp_cl_ewm_whm_calc=>ty_number( 6 )
                                        act = ls_two-net ).
    cl_abap_unit_assert=>assert_equals( exp = CONV zcerp_cl_ewm_whm_calc=>ty_number( 30 )
                                        act = ls_three-quantity_in ).
    cl_abap_unit_assert=>assert_equals( exp = CONV zcerp_cl_ewm_whm_calc=>ty_number( 54 )
                                        act = ls_week-quantity_out ).
    cl_abap_unit_assert=>assert_equals( exp = CONV zcerp_cl_ewm_whm_calc=>ty_number( -24 )
                                        act = ls_week-net ).

  ENDMETHOD.

  METHOD counted_this_year.

    mo_source->lane_add( lane       = `L1`
                         last_count = '20260115' ).
    mo_source->lane_add( lane       = `L2`
                         last_count = '20251230' ).
    mo_source->lane_add( `L3` ).

    mo_calc->run( key_date = c_today
                  old_days = 90 ).

    cl_abap_unit_assert=>assert_true( mo_calc->t_lane[ lane = `L1` ]-counted ).
    cl_abap_unit_assert=>assert_false( mo_calc->t_lane[ lane = `L2` ]-counted ).
    cl_abap_unit_assert=>assert_false( mo_calc->t_lane[ lane = `L3` ]-counted ).
    cl_abap_unit_assert=>assert_equals( exp = 1
                                        act = mo_calc->s_total-lanes_counted ).

  ENDMETHOD.

  METHOD given_stack_is_reported.

    mo_source->lane_add( `L1` ).
    mo_source->lane_add( `L2` ).
    mo_source->stock_add( lane     = `L1`
                          material = `M1`
                          count    = 1
                          gr_date  = c_new ).
    mo_source->stock_add( lane     = `L2`
                          material = `M2`
                          count    = 1
                          gr_date  = c_new ).

    mo_calc->run( key_date = c_today
                  old_days = 90 ).

    DATA(ls_given)  = mo_calc->t_material[ material = `M1` ].
    DATA(ls_worked) = mo_calc->t_material[ material = `M2` ].

    cl_abap_unit_assert=>assert_equals( exp = 5
                                        act = ls_given-stack ).
    cl_abap_unit_assert=>assert_true( ls_given-stack_given ).
    " 3 x 1.25 m = 3.8 m / ( 9 x 80 mm + 0.15 m pallet ) = 4.4 -> 5
    cl_abap_unit_assert=>assert_equals( exp = 5
                                        act = ls_worked-stack ).
    cl_abap_unit_assert=>assert_false( ls_worked-stack_given ).

  ENDMETHOD.

  METHOD age_tasks_and_length.

    mo_source->lane_add( `L1` ).
    mo_source->lane_add( `L2` ).
    mo_source->lane_add( `L3` ).
    mo_source->stock_add( lane     = `L1`
                          material = `M1`
                          count    = 85
                          gr_date  = c_old ).
    mo_source->stock_add( lane     = `L2`
                          material = `M1`
                          count    = 17
                          gr_date  = c_new ).
    mo_source->t_activity = VALUE #( ( lane = `L2` open_tasks = 2 ) ).

    mo_calc->run( key_date = c_today
                  old_days = 90 ).

    DATA(ls_l1) = mo_calc->t_lane[ lane = `L1` ].
    cl_abap_unit_assert=>assert_equals( exp = c_old
                                        act = ls_l1-oldest ).
    " 1 January to 1 June
    cl_abap_unit_assert=>assert_equals( exp = 151
                                        act = ls_l1-avg_age ).
    cl_abap_unit_assert=>assert_initial( mo_calc->t_lane[ lane = `L3` ]-oldest ).
    cl_abap_unit_assert=>assert_equals( exp = 2
                                        act = mo_calc->t_lane[ lane = `L2` ]-open_tasks ).

    DATA(ls_total) = mo_calc->s_total.
    cl_abap_unit_assert=>assert_equals( exp = 2
                                        act = ls_total-open_tasks ).
    cl_abap_unit_assert=>assert_equals( exp = 1
                                        act = ls_total-lanes_tasks ).
    " L1 full: 12 m; L2 a fifth: 2.4 m; L3 empty
    cl_abap_unit_assert=>assert_equals( exp = CONV zcerp_cl_ewm_whm_calc=>ty_number( '14.4' )
                                        act = ls_total-length_used ).
    cl_abap_unit_assert=>assert_equals( exp = CONV zcerp_cl_ewm_whm_calc=>ty_number( '21.6' )
                                        act = ls_total-length_free ).

  ENDMETHOD.

  METHOD variation_of_a_demand.

    " 2, 4, 4, 4, 5, 5, 7, 9: mean 5, standard deviation 2, variation 0.4
    DATA(ls_variation) = zcerp_cl_ewm_whm_calc=>variation_of( VALUE #( ( CONV zcerp_cl_ewm_whm_calc=>ty_number( 2 ) )
                                                                       ( CONV zcerp_cl_ewm_whm_calc=>ty_number( 4 ) )
                                                                       ( CONV zcerp_cl_ewm_whm_calc=>ty_number( 4 ) )
                                                                       ( CONV zcerp_cl_ewm_whm_calc=>ty_number( 4 ) )
                                                                       ( CONV zcerp_cl_ewm_whm_calc=>ty_number( 5 ) )
                                                                       ( CONV zcerp_cl_ewm_whm_calc=>ty_number( 5 ) )
                                                                       ( CONV zcerp_cl_ewm_whm_calc=>ty_number( 7 ) )
                                                                       ( CONV zcerp_cl_ewm_whm_calc=>ty_number( 9 ) ) ) ).

    cl_abap_unit_assert=>assert_equals( exp = '5'
                                        act = ls_variation-mean ).
    cl_abap_unit_assert=>assert_equals( exp = '2'
                                        act = ls_variation-deviation ).
    cl_abap_unit_assert=>assert_equals( exp = '0.4'
                                        act = ls_variation-variation ).

  ENDMETHOD.

  METHOD xyz_by_variation.

    cl_abap_unit_assert=>assert_equals( exp = `X`
                                        act = zcerp_cl_ewm_whm_calc=>xyz_of( VALUE #( mean = 10 variation = '0.25' ) ) ).
    cl_abap_unit_assert=>assert_equals( exp = `Y`
                                        act = zcerp_cl_ewm_whm_calc=>xyz_of( VALUE #( mean = 10 variation = '0.4' ) ) ).
    cl_abap_unit_assert=>assert_equals( exp = `Z`
                                        act = zcerp_cl_ewm_whm_calc=>xyz_of( VALUE #( mean = 10 variation = '0.8' ) ) ).
    " nothing went out at all
    cl_abap_unit_assert=>assert_equals( exp = `Z`
                                        act = zcerp_cl_ewm_whm_calc=>xyz_of( VALUE #( ) ) ).

  ENDMETHOD.

  METHOD safety_stock_formula.

    " 1.65 * 2 * sqrt( 120 / 30 ) = 6.6
    cl_abap_unit_assert=>assert_equals( exp = '6.6'
                                        act = zcerp_cl_ewm_whm_calc=>safety_of( demand    = VALUE #( mean = 5 deviation = 2 )
                                                                               lead_days = 120 ) ).
    " a steady demand needs none
    cl_abap_unit_assert=>assert_initial( zcerp_cl_ewm_whm_calc=>safety_of( demand    = VALUE #( mean = 5 )
                                                                          lead_days = 30 ) ).

  ENDMETHOD.

  METHOD twelve_months_before_key_date.

    DATA(lt_period) = zcerp_cl_ewm_whm_calc=>periods_of( '20260315' ).

    cl_abap_unit_assert=>assert_equals( exp = 12
                                        act = lines( lt_period ) ).
    cl_abap_unit_assert=>assert_equals( exp = `202503`
                                        act = lt_period[ 1 ] ).
    cl_abap_unit_assert=>assert_equals( exp = `202602`
                                        act = lt_period[ 12 ] ).

  ENDMETHOD.

  METHOD xyz_and_safety_per_material.

    " M1 goes out steadily, M2 only every other month; M1 has a lead time
    " of 120 days, M2 none - it is counted with the default
    mo_source->t_material[ material = `M1` ]-lead_days = 120.
    mo_source->lane_add( `L1` ).
    mo_source->lane_add( `L2` ).
    mo_source->stock_add( lane     = `L1`
                          material = `M1`
                          count    = 1
                          gr_date  = c_new ).
    mo_source->stock_add( lane     = `L2`
                          material = `M2`
                          count    = 10
                          gr_date  = c_new ).
    DATA(lt_period) = zcerp_cl_ewm_whm_calc=>periods_of( c_today ).
    LOOP AT lt_period INTO DATA(lv_period).
      DATA(lv_even) = xsdbool( sy-tabix MOD 2 = 0 ).
      INSERT VALUE #( material = `M1`
                      period   = lv_period
                      quantity = COND #( WHEN lv_even = abap_true THEN 9 ELSE 11 ) ) INTO TABLE mo_source->t_demand.
      IF lv_even = abap_true.
        INSERT VALUE #( material = `M2`
                        period   = lv_period
                        quantity = 4 ) INTO TABLE mo_source->t_demand.
      ENDIF.
    ENDLOOP.

    mo_calc->run( key_date = c_today
                  old_days = 90 ).

    DATA(ls_m1) = mo_calc->t_material[ material = `M1` ].
    DATA(ls_m2) = mo_calc->t_material[ material = `M2` ].
    cl_abap_unit_assert=>assert_equals( exp = `X`
                                        act = ls_m1-xyz ).
    cl_abap_unit_assert=>assert_equals( exp = `10`
                                        act = ls_m1-demand_avg ).
    " 1.65 * 1 * sqrt( 4 ) = 3.3 - more than the 1.58 m3 in stock
    cl_abap_unit_assert=>assert_equals( exp = '3.3'
                                        act = ls_m1-safety ).
    cl_abap_unit_assert=>assert_true( ls_m1-below_safety ).
    cl_abap_unit_assert=>assert_false( ls_m1-lead_default ).

    " mean 2, deviation 2: variation 1 - Z; 1.65 * 2 * sqrt( 1 ) = 3.3
    cl_abap_unit_assert=>assert_equals( exp = `Z`
                                        act = ls_m2-xyz ).
    cl_abap_unit_assert=>assert_true( ls_m2-lead_default ).
    cl_abap_unit_assert=>assert_equals( exp = '3.3'
                                        act = ls_m2-safety ).
    cl_abap_unit_assert=>assert_false( ls_m2-below_safety ).
    cl_abap_unit_assert=>assert_equals( exp = 1
                                        act = mo_calc->s_total-below_safety ).
    cl_abap_unit_assert=>assert_equals( exp = 1
                                        act = mo_calc->t_xyz[ key = `X` ]-count ).

  ENDMETHOD.

ENDCLASS.
