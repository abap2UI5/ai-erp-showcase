" What the shift plan works out, under ABAP Unit. The calendar itself is
" run on the test backend, not here.

CLASS ltcl_app DEFINITION FINAL FOR TESTING RISK LEVEL HARMLESS DURATION SHORT.

  PRIVATE SECTION.

    METHODS monday_of_a_day     FOR TESTING RAISING cx_static_check.
    METHODS shift_of_a_moment   FOR TESTING RAISING cx_static_check.
    METHODS times_of_the_night  FOR TESTING RAISING cx_static_check.
    METHODS rest_too_short      FOR TESTING RAISING cx_static_check.
    METHODS rest_long_enough    FOR TESTING RAISING cx_static_check.
    METHODS events_and_states   FOR TESTING RAISING cx_static_check.
    METHODS cover_of_the_week   FOR TESTING RAISING cx_static_check.

ENDCLASS.


CLASS ltcl_app IMPLEMENTATION.

  METHOD monday_of_a_day.

    " 2026-12-04 is a Friday, 2026-11-30 the Monday before
    cl_abap_unit_assert=>assert_equals( exp = CONV d( '20261130' )
                                        act = zcerp_cl_ewm_shift_app=>monday_of( '20261204' ) ).
    cl_abap_unit_assert=>assert_equals( exp = CONV d( '20261130' )
                                        act = zcerp_cl_ewm_shift_app=>monday_of( '20261130' ) ).
    cl_abap_unit_assert=>assert_equals( exp = CONV d( '20261130' )
                                        act = zcerp_cl_ewm_shift_app=>monday_of( '20261206' ) ).

  ENDMETHOD.

  METHOD shift_of_a_moment.

    zcerp_cl_ewm_shift_app=>shift_of( EXPORTING date  = '20261202'
                                                time  = '063000'
                                      IMPORTING day   = DATA(lv_day)
                                                shift = DATA(lv_shift) ).
    cl_abap_unit_assert=>assert_equals( exp = zcerp_if_ewm_shift_source=>cs_shift-early
                                        act = lv_shift ).
    zcerp_cl_ewm_shift_app=>shift_of( EXPORTING date  = '20261202'
                                                time  = '120000'
                                      IMPORTING shift = lv_shift ).
    cl_abap_unit_assert=>assert_equals( exp = zcerp_if_ewm_shift_source=>cs_shift-late
                                        act = lv_shift ).
    " after midnight it is still the night of the day before
    zcerp_cl_ewm_shift_app=>shift_of( EXPORTING date  = '20261202'
                                                time  = '010000'
                                      IMPORTING day   = lv_day
                                                shift = lv_shift ).
    cl_abap_unit_assert=>assert_equals( exp = zcerp_if_ewm_shift_source=>cs_shift-night
                                        act = lv_shift ).
    cl_abap_unit_assert=>assert_equals( exp = CONV d( '20261201' )
                                        act = lv_day ).

  ENDMETHOD.

  METHOD times_of_the_night.

    zcerp_cl_ewm_shift_app=>times_of( EXPORTING day   = '20261231'
                                                shift = zcerp_if_ewm_shift_source=>cs_shift-night
                                      IMPORTING start = DATA(lv_start)
                                                end   = DATA(lv_end) ).
    cl_abap_unit_assert=>assert_equals( exp = `2026-12-31 22:00`
                                        act = lv_start ).
    cl_abap_unit_assert=>assert_equals( exp = `2027-01-01 06:00`
                                        act = lv_end ).

  ENDMETHOD.

  METHOD rest_too_short.

    " a night, then the early shift of the next day: no rest at all
    DATA(lt_conflict) = zcerp_cl_ewm_shift_app=>conflicts_of( VALUE #(
        ( key = `E1` day = '20261201' shift = `N` resource = `FS01` user = `WORKER01` )
        ( key = `E2` day = '20261202' shift = `F` resource = `FS02` user = `WORKER01` )
        ( key = `E3` day = '20261202' shift = `F` resource = `FS03` user = `WORKER02` ) ) ).
    cl_abap_unit_assert=>assert_equals( exp = 2
                                        act = lines( lt_conflict ) ).
    cl_abap_unit_assert=>assert_true( xsdbool( line_exists( lt_conflict[ key = `E1` ] ) ) ).
    cl_abap_unit_assert=>assert_true( xsdbool( lt_conflict[ key = `E2` ]-text CS `0 hours` ) ).

    " early and late shift of one day
    lt_conflict = zcerp_cl_ewm_shift_app=>conflicts_of( VALUE #(
        ( key = `E1` day = '20261202' shift = `F` resource = `FS01` user = `WORKER01` )
        ( key = `E2` day = '20261202' shift = `S` resource = `FS02` user = `WORKER01` ) ) ).
    cl_abap_unit_assert=>assert_equals( exp = 2
                                        act = lines( lt_conflict ) ).

  ENDMETHOD.

  METHOD rest_long_enough.

    " early, then early of the next day: 16 hours - fine; entries without a
    " user count not
    DATA(lt_conflict) = zcerp_cl_ewm_shift_app=>conflicts_of( VALUE #(
        ( key = `E1` day = '20261201' shift = `F` resource = `FS01` user = `WORKER01` )
        ( key = `E2` day = '20261202' shift = `F` resource = `FS01` user = `WORKER01` )
        ( key = `E3` day = '20261202' shift = `S` resource = `FS02` )
        ( key = `E4` day = '20261202' shift = `F` resource = `FS03` ) ) ).
    cl_abap_unit_assert=>assert_initial( lt_conflict ).

  ENDMETHOD.

  METHOD events_and_states.

    DATA(lt_event) = zcerp_cl_ewm_shift_app=>events_of(
        plan      = VALUE #( ( key = `E1` day = '20261201' shift = `F` resource = `FS01` user = `WORKER01` )
                             ( key = `E2` day = '20261201' shift = `S` resource = `FS02` )
                             ( key = `E3` day = '20261201' shift = `N` resource = `FS03` user = `WORKER03` ) )
        conflicts = VALUE #( ( key = `E3` text = `x` ) ) ).
    cl_abap_unit_assert=>assert_equals( exp = 3
                                        act = lines( lt_event ) ).
    cl_abap_unit_assert=>assert_equals( exp = `2026-12-01 06:00`
                                        act = lt_event[ key = `E1` ]-start ).
    cl_abap_unit_assert=>assert_equals( exp = z2ui5_cl_cci_scheduler=>cs_state-information
                                        act = lt_event[ key = `E1` ]-state ).
    cl_abap_unit_assert=>assert_equals( exp = `open`
                                        act = lt_event[ key = `E2` ]-title ).
    cl_abap_unit_assert=>assert_equals( exp = z2ui5_cl_cci_scheduler=>cs_state-warning
                                        act = lt_event[ key = `E2` ]-state ).
    cl_abap_unit_assert=>assert_equals( exp = z2ui5_cl_cci_scheduler=>cs_state-error
                                        act = lt_event[ key = `E3` ]-state ).

  ENDMETHOD.

  METHOD cover_of_the_week.

    DATA(lt_cover) = zcerp_cl_ewm_shift_app=>cover_of(
        plan   = VALUE #( ( key = `E1` day = '20261201' shift = `F` resource = `FS01` user = `WORKER01` )
                          ( key = `E2` day = '20261201' shift = `F` resource = `FS02` )
                          ( key = `E3` day = '20261206' shift = `N` resource = `FS03` user = `WORKER03` ) )
        monday = '20261130' ).
    cl_abap_unit_assert=>assert_equals( exp = 7
                                        act = lines( lt_cover ) ).
    cl_abap_unit_assert=>assert_equals( exp = `Tue 01.12.`
                                        act = lt_cover[ 2 ]-day ).
    cl_abap_unit_assert=>assert_equals( exp = 2
                                        act = lt_cover[ 2 ]-early ).
    cl_abap_unit_assert=>assert_equals( exp = 1
                                        act = lt_cover[ 2 ]-open ).
    cl_abap_unit_assert=>assert_equals( exp = 1
                                        act = lt_cover[ 7 ]-night ).

  ENDMETHOD.

ENDCLASS.
