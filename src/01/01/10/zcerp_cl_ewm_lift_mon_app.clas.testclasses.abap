" What the lift monitor calculates: the contents of a tray and the trays that
" give room away.

CLASS ltcl_app DEFINITION FINAL FOR TESTING RISK LEVEL HARMLESS DURATION SHORT.

  PRIVATE SECTION.

    METHODS contents_of_a_tray FOR TESTING RAISING cx_static_check.
    METHODS room_given_away    FOR TESTING RAISING cx_static_check.
    METHODS lifts_of_the_demo  FOR TESTING RAISING cx_static_check.

ENDCLASS.


CLASS ltcl_app IMPLEMENTATION.

  METHOD contents_of_a_tray.

    DATA(lt_content) = zcerp_cl_ewm_lift_mon_app=>contents(
        bin          = `T1`
        compartments = VALUE #( ( bin = `T1` id = `A01` x = 0 width = 6 depth = 4 product = `K-150` )
                                ( bin = `T1` id = `A02` x = 6 width = 6 depth = 4 product = `K-140` ) )
        stock        = VALUE #( ( bin = `T1` product = `K-150` description = `Fuse 16 A` quantity = 500 unit = `PC`
                                  weight = '1.5' weight_unit = `KG` age = 3 )
                                ( bin = `T1` product = `K-140` quantity = 300 unit = `PC` )
                                ( bin = `T2` product = `K-110` quantity = 1 unit = `PC` ) ) ).

    " the quants of the tray, by compartment
    cl_abap_unit_assert=>assert_equals( exp = 2
                                        act = lines( lt_content ) ).
    cl_abap_unit_assert=>assert_equals( exp = `A01`
                                        act = lt_content[ 1 ]-compartment ).
    cl_abap_unit_assert=>assert_equals( exp = `K-150`
                                        act = lt_content[ 1 ]-product ).
    cl_abap_unit_assert=>assert_equals( exp = `500 PC`
                                        act = lt_content[ 1 ]-quantity ).
    cl_abap_unit_assert=>assert_equals( exp = `1.5 KG`
                                        act = lt_content[ 1 ]-weight ).
    cl_abap_unit_assert=>assert_equals( exp = `3 days`
                                        act = lt_content[ 1 ]-age ).
    cl_abap_unit_assert=>assert_equals( exp = `A02`
                                        act = lt_content[ 2 ]-compartment ).

  ENDMETHOD.

  METHOD room_given_away.

    " a high tray that holds little, a high one that is full, a low empty one
    DATA(lv_count) = zcerp_cl_ewm_lift_mon_app=>waste_count(
        trays        = VALUE #( ( bin = `T1` height = 300 )
                                ( bin = `T2` height = 300 )
                                ( bin = `T3` height = 75 ) )
        compartments = VALUE #( ( bin = `T1` id = `A01` width = 1 depth = 1 product = `K-110` )
                                ( bin = `T2` id = `A01` width = 12 depth = 4 product = `K-120` ) )
        stock        = VALUE #( ( bin = `T1` product = `K-110` quantity = 1 )
                                ( bin = `T2` product = `K-120` quantity = 1 ) ) ).

    cl_abap_unit_assert=>assert_equals( exp = 1
                                        act = lv_count ).

  ENDMETHOD.

  METHOD lifts_of_the_demo.

    " the sample lifts hold high trays that give room away
    zabaputil_cl_bus_mock=>reset( ).
    DATA(lo_source) = CAST zcerp_if_ewm_lift_source( NEW zcerp_cl_ewm_lift_source_live( ) ).
    lo_source->lifts_read( EXPORTING warehouse    = CONV string( zabaputil_cl_bus_mock=>c_ewm_lgnum )
                                     storage_type = zabaputil_cl_bus_mock=>sample_start( `EWM_LIFT_STORAGE_TYPE` )
                           IMPORTING trays        = DATA(lt_tray)
                                     compartments = DATA(lt_cmp)
                                     stock        = DATA(lt_stock) ).

    cl_abap_unit_assert=>assert_true( xsdbool( zcerp_cl_ewm_lift_mon_app=>waste_count( trays        = lt_tray
                                                                                       compartments = lt_cmp
                                                                                       stock        = lt_stock ) > 0 ) ).
    DATA(lt_content) = zcerp_cl_ewm_lift_mon_app=>contents( bin          = `L1-01-01`
                                                            compartments = lt_cmp
                                                            stock        = lt_stock ).
    cl_abap_unit_assert=>assert_equals( exp = 2
                                        act = lines( lt_content ) ).

  ENDMETHOD.

ENDCLASS.
