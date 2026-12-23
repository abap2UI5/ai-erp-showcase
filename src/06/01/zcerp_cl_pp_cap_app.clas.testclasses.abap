" The decisions of the capacity planning: the load per work center and
" day, the colour of the bars and the list of changes - static, without a
" client.

CLASS ltcl_plan DEFINITION FINAL FOR TESTING RISK LEVEL HARMLESS DURATION SHORT.

  PRIVATE SECTION.
    "! two operations on TEST-01 that meet on 03.12., one on ASSY-01
    METHODS operations
      RETURNING
        VALUE(result) TYPE zcerp_if_pp_cap_source=>ty_t_operation.

    METHODS events_from_operations FOR TESTING RAISING cx_static_check.
    METHODS load_per_day          FOR TESTING RAISING cx_static_check.
    METHODS overload_red          FOR TESTING RAISING cx_static_check.
    METHODS moved_resolves        FOR TESTING RAISING cx_static_check.

ENDCLASS.


CLASS ltcl_plan IMPLEMENTATION.

  METHOD operations.

    result = VALUE #(
      ( order = `1000101` operation = `0030` description = `Pressure test` work_center = `TEST-01` material = `P-100`
        quantity = 50 unit = `PC` start_date = '20261203' start_time = '060000' end_date = '20261204' end_time = '140000'
        released = abap_true )
      ( order = `1000103` operation = `0020` description = `Check for leaks` work_center = `TEST-01` material = `V-500`
        quantity = 200 unit = `PC` start_date = '20261201' start_time = '060000' end_date = '20261203' end_time = '140000'
        released = abap_true )
      ( order = `1000102` operation = `0020` description = `Assemble pump` work_center = `ASSY-01` material = `P-109`
        quantity = 20 unit = `PC` start_date = '20261209' start_time = '100000' end_date = '20261209' end_time = '140000' ) ).

  ENDMETHOD.

  METHOD events_from_operations.

    DATA(lt_event) = zcerp_cl_pp_cap_app=>events_map( operations( ) ).
    cl_abap_unit_assert=>assert_equals( exp = 3
                                        act = lines( lt_event ) ).
    cl_abap_unit_assert=>assert_equals( exp = `1000101/0030`
                                        act = lt_event[ 1 ]-key ).
    cl_abap_unit_assert=>assert_equals( exp = `2026-12-03 06:00`
                                        act = lt_event[ 1 ]-start ).
    cl_abap_unit_assert=>assert_equals( exp = `TEST-01`
                                        act = lt_event[ 1 ]-resource ).

  ENDMETHOD.

  METHOD load_per_day.

    DATA(lt_load) = zcerp_cl_pp_cap_app=>load_compute( zcerp_cl_pp_cap_app=>events_map( operations( ) ) ).
    " TEST-01: 01., 02. one shift, 03. two, 04. one; ASSY-01: 4 hours on 09.
    cl_abap_unit_assert=>assert_equals( exp = 5
                                        act = lines( lt_load ) ).
    cl_abap_unit_assert=>assert_equals( exp = 16
                                        act = lt_load[ work_center = `TEST-01` day = '20261203' ]-hours ).
    cl_abap_unit_assert=>assert_equals( exp = 8
                                        act = lt_load[ work_center = `TEST-01` day = '20261201' ]-hours ).
    cl_abap_unit_assert=>assert_equals( exp = 4
                                        act = lt_load[ work_center = `ASSY-01` day = '20261209' ]-hours ).

  ENDMETHOD.

  METHOD overload_red.

    DATA(lt_operation) = operations( ).
    DATA(lt_event) = zcerp_cl_pp_cap_app=>events_map( lt_operation ).
    zcerp_cl_pp_cap_app=>states_apply( EXPORTING operations = lt_operation
                                                 load       = zcerp_cl_pp_cap_app=>load_compute( lt_event )
                                       CHANGING  events     = lt_event ).
    cl_abap_unit_assert=>assert_equals( exp = z2ui5_cl_cci_scheduler=>cs_state-error
                                        act = lt_event[ key = `1000101/0030` ]-state ).
    cl_abap_unit_assert=>assert_equals( exp = z2ui5_cl_cci_scheduler=>cs_state-error
                                        act = lt_event[ key = `1000103/0020` ]-state ).
    " created, not released
    cl_abap_unit_assert=>assert_equals( exp = z2ui5_cl_cci_scheduler=>cs_state-neutral
                                        act = lt_event[ key = `1000102/0020` ]-state ).
    cl_abap_unit_assert=>assert_initial( zcerp_cl_pp_cap_app=>changes_map( operations = lt_operation
                                                                           events     = lt_event ) ).

  ENDMETHOD.

  METHOD moved_resolves.

    DATA(lt_operation) = operations( ).
    DATA(lt_event) = zcerp_cl_pp_cap_app=>events_map( lt_operation ).
    " the pressure test a day later - as the board writes it back
    lt_event[ key = `1000101/0030` ]-start = `2026-12-04 06:00`.
    lt_event[ key = `1000101/0030` ]-end   = `2026-12-05 14:00`.
    zcerp_cl_pp_cap_app=>states_apply( EXPORTING operations = lt_operation
                                                 load       = zcerp_cl_pp_cap_app=>load_compute( lt_event )
                                       CHANGING  events     = lt_event ).
    cl_abap_unit_assert=>assert_equals( exp = z2ui5_cl_cci_scheduler=>cs_state-information
                                        act = lt_event[ key = `1000101/0030` ]-state ).

    DATA(lt_change) = zcerp_cl_pp_cap_app=>changes_map( operations = lt_operation
                                                        events     = lt_event ).
    cl_abap_unit_assert=>assert_equals( exp = 1
                                        act = lines( lt_change ) ).
    cl_abap_unit_assert=>assert_equals( exp = `from TEST-01, 03.12. 06:00 to 04.12. 14:00 to TEST-01, 04.12. 06:00 to 05.12. 14:00`
                                        act = lt_change[ 1 ]-text ).

    " what is posted: the new dates of the bar
    DATA(lt_move) = zcerp_cl_pp_cap_app=>moves_map( operations = lt_operation
                                                    events     = lt_event ).
    cl_abap_unit_assert=>assert_equals( exp = 1
                                        act = lines( lt_move ) ).
    cl_abap_unit_assert=>assert_equals( exp = `0030`
                                        act = lt_move[ 1 ]-operation ).
    cl_abap_unit_assert=>assert_equals( exp = `TEST-01`
                                        act = lt_move[ 1 ]-work_center ).
    cl_abap_unit_assert=>assert_equals( exp = CONV d( '20261205' )
                                        act = lt_move[ 1 ]-end_date ).
    cl_abap_unit_assert=>assert_equals( exp = CONV t( '140000' )
                                        act = lt_move[ 1 ]-end_time ).

  ENDMETHOD.

ENDCLASS.
