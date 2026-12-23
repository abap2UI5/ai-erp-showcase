" What was maintained lies on top of the source underneath - checked without
" the database: the maintained rows are handed in.

CLASS ltd_source DEFINITION FINAL FOR TESTING.

  PUBLIC SECTION.
    INTERFACES zcerp_if_ewm_whm_source.

ENDCLASS.


CLASS ltd_source IMPLEMENTATION.

  METHOD zcerp_if_ewm_whm_source~read_areas.
    result = VALUE #( ( area = `A` title = `Hall A` ) ).
  ENDMETHOD.

  METHOD zcerp_if_ewm_whm_source~read_lanes.
    result = VALUE #( ( lane = `L1` locked = abap_true remark = `from the source` )
                      ( lane = `L2` remark = `from the source` )
                      ( lane = `L3` area = `A` x = 10 y = 5 width = '2.6' height = '6.25' dir = `up` ) ).
  ENDMETHOD.

  METHOD zcerp_if_ewm_whm_source~read_materials.
    result = VALUE #( ( material = `M1` stack = 5 )
                      ( material = `M2` stack = 0 ) ).
  ENDMETHOD.

  METHOD zcerp_if_ewm_whm_source~read_stock.
    result = VALUE #( ( lane = `L1` material = `M1` hu = `1` ) ).
  ENDMETHOD.

  METHOD zcerp_if_ewm_whm_source~read_plan.
    result = VALUE #( ( material = `M1` volume = 10 ) ).
  ENDMETHOD.

  METHOD zcerp_if_ewm_whm_source~read_currency.
    result = `EUR`.
  ENDMETHOD.

  METHOD zcerp_if_ewm_whm_source~read_gates.
    result = VALUE #( ( gate = `G1` ) ).
  ENDMETHOD.

  METHOD zcerp_if_ewm_whm_source~read_activity.
    result = VALUE #( ( lane = `L1` moves = 3 ) ).
  ENDMETHOD.

  METHOD zcerp_if_ewm_whm_source~read_history.
    result = VALUE #( ( lane = `L1` quantity = 5 ) ).
  ENDMETHOD.

  METHOD zcerp_if_ewm_whm_source~read_cost_rate.
    result = 4.
  ENDMETHOD.

  METHOD zcerp_if_ewm_whm_source~read_demand.
    CLEAR result.
  ENDMETHOD.

ENDCLASS.


CLASS ltcl_master DEFINITION FINAL FOR TESTING RISK LEVEL HARMLESS DURATION SHORT.

  PRIVATE SECTION.

    METHODS maintained_lane_wins FOR TESTING.
    METHODS other_lane_stays FOR TESTING.
    METHODS maintained_stack_wins FOR TESTING.
    METHODS the_rest_passes_through FOR TESTING.
    METHODS maintained_size_and_direction FOR TESTING.

    METHODS master
      RETURNING
        VALUE(result) TYPE REF TO zcerp_if_ewm_whm_source.

ENDCLASS.


CLASS ltcl_master IMPLEMENTATION.

  METHOD master.

    result = NEW zcerp_cl_ewm_whm_source_master(
        source    = NEW ltd_source( )
        from_db   = abap_false
        lanes     = VALUE #( ( lane = `L1` inactive = abap_true last_count = '20260115' remark = `maintained` target = `M2` )
                              ( lane = `L3` depth = 10 dir = `right` ) )
        materials = VALUE #( ( material = `M1` stack = 7 )
                                      ( material = `M2` stack = 0 ) ) ).

  ENDMETHOD.

  METHOD maintained_lane_wins.

    DATA(lt_lane) = master( )->read_lanes( ).
    DATA(ls_lane) = lt_lane[ lane = `L1` ].

    cl_abap_unit_assert=>assert_true( ls_lane-inactive ).
    " maintained as a whole: the lock of the source is gone with it
    cl_abap_unit_assert=>assert_false( ls_lane-locked ).
    cl_abap_unit_assert=>assert_equals( exp = CONV d( '20260115' )
                                        act = ls_lane-last_count ).
    cl_abap_unit_assert=>assert_equals( exp = `maintained`
                                        act = ls_lane-remark ).
    cl_abap_unit_assert=>assert_equals( exp = `M2`
                                        act = ls_lane-target ).

  ENDMETHOD.

  METHOD other_lane_stays.

    DATA(lt_lane) = master( )->read_lanes( ).

    cl_abap_unit_assert=>assert_equals( exp = `from the source`
                                        act = lt_lane[ lane = `L2` ]-remark ).

  ENDMETHOD.

  METHOD maintained_stack_wins.

    DATA(lt_material) = master( )->read_materials( ).

    cl_abap_unit_assert=>assert_equals( exp = 7
                                        act = lt_material[ material = `M1` ]-stack ).
    " a stack height of 0 is "not maintained"
    cl_abap_unit_assert=>assert_equals( exp = 0
                                        act = lt_material[ material = `M2` ]-stack ).

  ENDMETHOD.

  METHOD maintained_size_and_direction.

    " lane L3 is deeper than its bin says and fills up to the right: lying
    " across the plan, as wide as it is deep; the width stays the bin's
    DATA(lo_master) = master( ).
    DATA(lt_lane) = lo_master->read_lanes( ).
    DATA(ls_lane) = lt_lane[ lane = `L3` ].

    cl_abap_unit_assert=>assert_equals( exp = `right`
                                        act = ls_lane-dir ).
    cl_abap_unit_assert=>assert_equals( exp = CONV zcerp_if_ewm_whm_source=>ty_number( 10 )
                                        act = ls_lane-width ).
    cl_abap_unit_assert=>assert_equals( exp = CONV zcerp_if_ewm_whm_source=>ty_number( '2.6' )
                                        act = ls_lane-height ).
    " the outline of its area follows
    DATA(lt_area) = lo_master->read_areas( ).
    cl_abap_unit_assert=>assert_equals( exp = CONV zcerp_if_ewm_whm_source=>ty_number( 12 )
                                        act = lt_area[ area = `A` ]-width ).

  ENDMETHOD.

  METHOD the_rest_passes_through.

    DATA(lo_master) = master( ).

    cl_abap_unit_assert=>assert_equals( exp = 1
                                        act = lines( lo_master->read_stock( ) ) ).
    cl_abap_unit_assert=>assert_equals( exp = 1
                                        act = lines( lo_master->read_plan( ) ) ).
    cl_abap_unit_assert=>assert_equals( exp = `EUR`
                                        act = lo_master->read_currency( ) ).
    cl_abap_unit_assert=>assert_equals( exp = 1
                                        act = lines( lo_master->read_gates( ) ) ).
    cl_abap_unit_assert=>assert_equals( exp = 1
                                        act = lines( lo_master->read_activity( ) ) ).
    cl_abap_unit_assert=>assert_equals( exp = 1
                                        act = lines( lo_master->read_history( ) ) ).
    cl_abap_unit_assert=>assert_equals( exp = CONV zcerp_if_ewm_whm_source=>ty_amount( 4 )
                                        act = lo_master->read_cost_rate( ) ).

  ENDMETHOD.

ENDCLASS.
