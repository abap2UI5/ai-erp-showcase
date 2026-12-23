" The live source of the capacity planning under ABAP Unit: the whole class
" against the mock of business-api - the open sample orders of plant 1000,
" their operations scheduled between the basic dates, and a move posted.

CLASS ltcl_mock DEFINITION FINAL FOR TESTING RISK LEVEL HARMLESS DURATION SHORT.

  PRIVATE SECTION.

    DATA mo_source TYPE REF TO zcerp_if_pp_cap_source.

    METHODS setup.
    METHODS no_plant         FOR TESTING RAISING cx_static_check.
    METHODS plant_plan       FOR TESTING RAISING cx_static_check.
    METHODS one_work_center  FOR TESTING RAISING cx_static_check.
    METHODS move_posted      FOR TESTING RAISING cx_static_check.

ENDCLASS.


CLASS ltcl_mock IMPLEMENTATION.

  METHOD setup.

    zabaputil_cl_bus_mock=>reset( ).
    mo_source = NEW zcerp_cl_pp_cap_source_live( ).

  ENDMETHOD.

  METHOD no_plant.

    mo_source->plan_read( EXPORTING filter   = VALUE #( )
                          IMPORTING messages = DATA(lt_message) ).
    cl_abap_unit_assert=>assert_not_initial( lt_message ).

  ENDMETHOD.

  METHOD plant_plan.

    mo_source->plan_read( EXPORTING filter       = VALUE #( plant = VALUE #( ( sign = `I` option = `EQ` low = `1000` ) ) )
                          IMPORTING work_centers = DATA(lt_work_center)
                                    operations   = DATA(lt_operation)
                                    messages     = DATA(lt_message) ).
    cl_abap_unit_assert=>assert_initial( lt_message ).
    cl_abap_unit_assert=>assert_equals( exp = 5
                                        act = lines( lt_work_center ) ).
    " five open orders with ten operations - 1000105 is completed
    cl_abap_unit_assert=>assert_equals( exp = 10
                                        act = lines( lt_operation ) ).
    cl_abap_unit_assert=>assert_false( xsdbool( line_exists( lt_operation[ order = `1000105` ] ) ) ).
    DATA(ls_test) = lt_operation[ order = `1000101` operation = `0030` ].
    cl_abap_unit_assert=>assert_equals( exp = `TEST-01`
                                        act = ls_test-work_center ).
    cl_abap_unit_assert=>assert_equals( exp = CONV d( '20261203' )
                                        act = ls_test-start_date ).
    cl_abap_unit_assert=>assert_equals( exp = `P-100`
                                        act = ls_test-material ).
    cl_abap_unit_assert=>assert_true( ls_test-released ).
    cl_abap_unit_assert=>assert_false( lt_operation[ order = `1000102` operation = `0010` ]-released ).

  ENDMETHOD.

  METHOD one_work_center.

    mo_source->plan_read( EXPORTING filter       = VALUE #( plant       = VALUE #( ( sign = `I` option = `EQ` low = `1000` ) )
                                                            work_center = VALUE #( ( sign = `I` option = `EQ` low = `TEST-01` ) ) )
                          IMPORTING work_centers = DATA(lt_work_center)
                                    operations   = DATA(lt_operation) ).
    cl_abap_unit_assert=>assert_equals( exp = 1
                                        act = lines( lt_work_center ) ).
    cl_abap_unit_assert=>assert_equals( exp = 2
                                        act = lines( lt_operation ) ).

  ENDMETHOD.

  METHOD move_posted.

    " the pressure test of 1000101 to ASSY-02 on 07.12., and an operation that is not there
    mo_source->operations_move( EXPORTING moves    = VALUE #( ( order = `1000101` operation = `0030` work_center = `ASSY-02`
                                                                start_date = '20261207' start_time = '060000'
                                                                end_date = '20261207' end_time = '100000' ) )
                                IMPORTING is_error = DATA(lv_error) ).
    cl_abap_unit_assert=>assert_false( lv_error ).

    mo_source->plan_read( EXPORTING filter     = VALUE #( plant = VALUE #( ( sign = `I` option = `EQ` low = `1000` ) ) )
                          IMPORTING operations = DATA(lt_operation) ).
    DATA(ls_moved) = lt_operation[ order = `1000101` operation = `0030` ].
    cl_abap_unit_assert=>assert_equals( exp = `ASSY-02`
                                        act = ls_moved-work_center ).
    cl_abap_unit_assert=>assert_equals( exp = CONV t( '100000' )
                                        act = ls_moved-end_time ).

    mo_source->operations_move( EXPORTING moves    = VALUE #( ( order = `1000101` operation = `0099` work_center = `ASSY-02`
                                                                start_date = '20261207' end_date = '20261207' ) )
                                IMPORTING messages = DATA(lt_message)
                                          is_error = lv_error ).
    cl_abap_unit_assert=>assert_true( lv_error ).
    cl_abap_unit_assert=>assert_not_initial( lt_message ).

  ENDMETHOD.

ENDCLASS.
