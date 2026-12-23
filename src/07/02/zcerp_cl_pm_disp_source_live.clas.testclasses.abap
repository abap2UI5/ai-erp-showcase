" The live source of the scheduling against the mock of business-api, under
" ABAP Unit: the operations of the open maintenance orders of plant 1000
" and an operation moved to another day and work center - by the same calls
" as on a system.

CLASS ltcl_mock DEFINITION FINAL FOR TESTING RISK LEVEL HARMLESS DURATION SHORT.

  PRIVATE SECTION.

    DATA mo_source TYPE REF TO zcerp_if_pm_disp_source.

    METHODS setup.
    METHODS operations
      RETURNING
        VALUE(result) TYPE zcerp_if_pm_disp_source=>ty_t_operation.

    METHODS operations_of_plant FOR TESTING RAISING cx_static_check.
    METHODS operations_no_plant FOR TESTING RAISING cx_static_check.
    METHODS reschedule_op       FOR TESTING RAISING cx_static_check.
    METHODS reschedule_refused  FOR TESTING RAISING cx_static_check.

ENDCLASS.


CLASS ltcl_mock IMPLEMENTATION.

  METHOD setup.

    zabaputil_cl_bus_mock=>reset( ).
    mo_source = NEW zcerp_cl_pm_disp_source_live( ).

  ENDMETHOD.

  METHOD operations.

    mo_source->operations_read( EXPORTING filter     = VALUE #( plant = VALUE #( ( sign = `I` option = `EQ` low = `1000` ) )
                                                                from  = '20261201'
                                                                to    = '20261231' )
                                IMPORTING operations = result ).

  ENDMETHOD.

  METHOD operations_of_plant.

    mo_source->operations_read( EXPORTING filter     = VALUE #( plant = VALUE #( ( sign = `I` option = `EQ` low = `1000` ) )
                                                                from  = '20261201'
                                                                to    = '20261231' )
                                IMPORTING operations = DATA(lt_operation)
                                          messages   = DATA(lt_message) ).

    cl_abap_unit_assert=>assert_initial( lt_message ).
    cl_abap_unit_assert=>assert_equals( exp = 11
                                        act = lines( lt_operation ) ).

    DATA(ls_operation) = lt_operation[ order = `4000001` activity = `0010` ].
    cl_abap_unit_assert=>assert_equals( exp = `ELEC`
                                        act = ls_operation-work_center ).
    cl_abap_unit_assert=>assert_equals( exp = '20261208'
                                        act = ls_operation-start_date ).
    cl_abap_unit_assert=>assert_equals( exp = '070000'
                                        act = ls_operation-start_time ).
    cl_abap_unit_assert=>assert_equals( exp = '080000'
                                        act = ls_operation-end_time ).
    cl_abap_unit_assert=>assert_initial( ls_operation-released ).
    cl_abap_unit_assert=>assert_equals( exp = abap_true
                                        act = lt_operation[ order = `4000002` activity = `0010` ]-released ).

    " a day: only what starts on it
    mo_source->operations_read( EXPORTING filter     = VALUE #( plant = VALUE #( ( sign = `I` option = `EQ` low = `1000` ) )
                                                                from  = '20261208'
                                                                to    = '20261208' )
                                IMPORTING operations = lt_operation ).
    cl_abap_unit_assert=>assert_equals( exp = 2
                                        act = lines( lt_operation ) ).

  ENDMETHOD.

  METHOD operations_no_plant.

    mo_source->operations_read( EXPORTING filter     = VALUE #( from = '20261201'
                                                                to   = '20261231' )
                                IMPORTING operations = DATA(lt_operation)
                                          messages   = DATA(lt_message) ).
    cl_abap_unit_assert=>assert_initial( lt_operation ).
    cl_abap_unit_assert=>assert_not_initial( lt_message ).

  ENDMETHOD.

  METHOD reschedule_op.

    DATA(lt_operation) = operations( ).
    DATA(ls_operation) = lt_operation[ order = `4000001` activity = `0020` ].
    ls_operation-work_center = `ELEC`.
    ls_operation-start_date  = '20261209'.
    ls_operation-start_time  = '090000'.
    ls_operation-end_date    = '20261209'.
    ls_operation-end_time    = '130000'.

    mo_source->reschedule( EXPORTING operation = ls_operation
                           IMPORTING messages  = DATA(lt_message)
                                     is_error  = DATA(lv_error) ).

    cl_abap_unit_assert=>assert_false( lv_error ).
    cl_abap_unit_assert=>assert_not_initial( lt_message ).
    lt_operation = operations( ).
    DATA(ls_after) = lt_operation[ order = `4000001` activity = `0020` ].
    cl_abap_unit_assert=>assert_equals( exp = `ELEC`
                                        act = ls_after-work_center ).
    cl_abap_unit_assert=>assert_equals( exp = '20261209'
                                        act = ls_after-start_date ).
    cl_abap_unit_assert=>assert_equals( exp = '090000'
                                        act = ls_after-start_time ).
    cl_abap_unit_assert=>assert_equals( exp = '130000'
                                        act = ls_after-end_time ).

  ENDMETHOD.

  METHOD reschedule_refused.

    " it would end before it starts
    DATA(lt_operation) = operations( ).
    DATA(ls_operation) = lt_operation[ order = `4000001` activity = `0020` ].
    ls_operation-start_date = '20261210'.
    ls_operation-end_date   = '20261209'.

    mo_source->reschedule( EXPORTING operation = ls_operation
                           IMPORTING messages  = DATA(lt_message)
                                     is_error  = DATA(lv_error) ).

    cl_abap_unit_assert=>assert_true( lv_error ).
    cl_abap_unit_assert=>assert_not_initial( lt_message ).
    lt_operation = operations( ).
    cl_abap_unit_assert=>assert_equals( exp = '20261208'
                                        act = lt_operation[ order = `4000001` activity = `0020` ]-start_date ).

  ENDMETHOD.

ENDCLASS.
