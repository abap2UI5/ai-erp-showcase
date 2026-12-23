" The live source of the work queue against the mock of business-api: the
" same class, the same calls as on a system - only the factory of
" business-api returns its mock, the sample warehouse W100.

CLASS ltcl_mock DEFINITION FINAL FOR TESTING RISK LEVEL HARMLESS DURATION SHORT.

  PRIVATE SECTION.

    DATA mo_source TYPE REF TO zcerp_if_ewm_queue_source.

    METHODS setup.

    METHODS work_of_the_warehouse FOR TESTING RAISING cx_static_check.
    METHODS orders_of_the_queues  FOR TESTING RAISING cx_static_check.
    METHODS no_warehouse          FOR TESTING RAISING cx_static_check.
    METHODS unknown_warehouse     FOR TESTING RAISING cx_static_check.
    METHODS tasks_of_an_order     FOR TESTING RAISING cx_static_check.
    METHODS tasks_of_no_order     FOR TESTING RAISING cx_static_check.
    METHODS unassign_once         FOR TESTING RAISING cx_static_check.
    METHODS unassign_free_order   FOR TESTING RAISING cx_static_check.

ENDCLASS.


CLASS ltcl_mock IMPLEMENTATION.

  METHOD setup.

    zabaputil_cl_bus_mock=>reset( ).
    mo_source = NEW zcerp_cl_ewm_queue_source_live( ).

  ENDMETHOD.

  METHOD work_of_the_warehouse.

    mo_source->work_read( EXPORTING warehouse = `W100`
                          IMPORTING orders    = DATA(lt_order)
                                    tasks     = DATA(lt_task)
                                    messages  = DATA(lt_message) ).

    cl_abap_unit_assert=>assert_initial( lt_message ).
    " four of them the orders of the vertical lifts
    cl_abap_unit_assert=>assert_equals( exp = 22
                                        act = lines( lt_order ) ).
    " the open tasks only - what was confirmed in this shift is no work;
    " seven of them the work of the vertical lifts
    cl_abap_unit_assert=>assert_equals( exp = 42
                                        act = lines( lt_task ) ).
    " the overview needs no products
    LOOP AT lt_task INTO DATA(ls_task).
      cl_abap_unit_assert=>assert_initial( ls_task-product ).
    ENDLOOP.

    " a task comes without leading zeros, with its handling unit and its age
    ls_task = lt_task[ task = `100000002004` ].
    cl_abap_unit_assert=>assert_equals( exp = `2000000203`
                                        act = ls_task-warehouse_order ).
    cl_abap_unit_assert=>assert_equals( exp = `OUTBOUND`
                                        act = ls_task-queue ).
    cl_abap_unit_assert=>assert_equals( exp = `B2024001`
                                        act = ls_task-batch ).
    cl_abap_unit_assert=>assert_equals( exp = `05-01-02`
                                        act = ls_task-source_bin ).
    cl_abap_unit_assert=>assert_equals( exp = `112345678000000101`
                                        act = ls_task-source_hu ).
    cl_abap_unit_assert=>assert_equals( exp = `GI-ZONE`
                                        act = ls_task-dest_bin ).
    cl_abap_unit_assert=>assert_true( xsdbool( ls_task-quantity = '2.5' ) ).
    cl_abap_unit_assert=>assert_true( xsdbool( ls_task-age BETWEEN 12 AND 13 ) ).

    " one task waits without an order
    cl_abap_unit_assert=>assert_initial( lt_task[ task = `100000003002` ]-warehouse_order ).

  ENDMETHOD.

  METHOD orders_of_the_queues.

    mo_source->work_read( EXPORTING warehouse = `W100`
                          IMPORTING orders    = DATA(lt_order) ).

    DATA(ls_order) = lt_order[ warehouse_order = `2000000202` ].
    cl_abap_unit_assert=>assert_equals( exp = `OUTBOUND`
                                        act = ls_order-queue ).
    cl_abap_unit_assert=>assert_equals( exp = `RF01`
                                        act = ls_order-resource ).
    cl_abap_unit_assert=>assert_equals( exp = `D`
                                        act = ls_order-status ).
    cl_abap_unit_assert=>assert_equals( exp = `4711`
                                        act = ls_order-wave ).
    cl_abap_unit_assert=>assert_true( xsdbool( ls_order-age BETWEEN 75 AND 76 ) ).

    " an order nobody has
    ls_order = lt_order[ warehouse_order = `2000000101` ].
    cl_abap_unit_assert=>assert_initial( ls_order-resource ).
    cl_abap_unit_assert=>assert_initial( ls_order-status ).

  ENDMETHOD.

  METHOD no_warehouse.

    mo_source->work_read( EXPORTING warehouse = ``
                          IMPORTING orders    = DATA(lt_order)
                                    tasks     = DATA(lt_task)
                                    messages  = DATA(lt_message) ).

    cl_abap_unit_assert=>assert_initial( lt_order ).
    cl_abap_unit_assert=>assert_initial( lt_task ).
    cl_abap_unit_assert=>assert_not_initial( lt_message ).

  ENDMETHOD.

  METHOD unknown_warehouse.

    " a warehouse without work is no error: nothing is open there
    mo_source->work_read( EXPORTING warehouse = `W999`
                          IMPORTING orders    = DATA(lt_order)
                                    tasks     = DATA(lt_task)
                                    messages  = DATA(lt_message) ).

    cl_abap_unit_assert=>assert_initial( lt_order ).
    cl_abap_unit_assert=>assert_initial( lt_task ).
    cl_abap_unit_assert=>assert_initial( lt_message ).

  ENDMETHOD.

  METHOD tasks_of_an_order.

    mo_source->tasks_read( EXPORTING warehouse       = `W100`
                                     warehouse_order = `2000000201`
                           IMPORTING tasks           = DATA(lt_task)
                                     messages        = DATA(lt_message) ).

    cl_abap_unit_assert=>assert_initial( lt_message ).
    cl_abap_unit_assert=>assert_equals( exp = 2
                                        act = lines( lt_task ) ).
    " sorted by task, each with number and text of its product
    cl_abap_unit_assert=>assert_equals( exp = `100000002001`
                                        act = lt_task[ 1 ]-task ).
    cl_abap_unit_assert=>assert_equals( exp = `R-300`
                                        act = lt_task[ 1 ]-product ).
    cl_abap_unit_assert=>assert_equals( exp = `Pipe, 2 m`
                                        act = lt_task[ 1 ]-description ).
    cl_abap_unit_assert=>assert_equals( exp = `M`
                                        act = lt_task[ 1 ]-unit ).
    cl_abap_unit_assert=>assert_equals( exp = `V-500`
                                        act = lt_task[ 2 ]-product ).

  ENDMETHOD.

  METHOD tasks_of_no_order.

    mo_source->tasks_read( EXPORTING warehouse       = `W100`
                                     warehouse_order = `9999999999`
                           IMPORTING tasks           = DATA(lt_task) ).
    cl_abap_unit_assert=>assert_initial( lt_task ).

    mo_source->tasks_read( EXPORTING warehouse       = `W100`
                                     warehouse_order = ``
                           IMPORTING tasks           = lt_task ).
    cl_abap_unit_assert=>assert_initial( lt_task ).

  ENDMETHOD.

  METHOD unassign_once.

    mo_source->unassign( EXPORTING warehouse       = `W100`
                                   warehouse_order = `2000000202`
                         IMPORTING is_error        = DATA(lv_error)
                                   messages        = DATA(lt_message) ).
    cl_abap_unit_assert=>assert_false( lv_error ).
    cl_abap_unit_assert=>assert_not_initial( lt_message ).

    " the next read - by another instance, as in the next roundtrip - has it back in its queue
    mo_source = NEW zcerp_cl_ewm_queue_source_live( ).
    mo_source->work_read( EXPORTING warehouse = `W100`
                          IMPORTING orders    = DATA(lt_order) ).
    cl_abap_unit_assert=>assert_initial( lt_order[ warehouse_order = `2000000202` ]-resource ).
    cl_abap_unit_assert=>assert_initial( lt_order[ warehouse_order = `2000000202` ]-status ).

    " the second time there is no resource left to take it from
    mo_source->unassign( EXPORTING warehouse       = `W100`
                                   warehouse_order = `2000000202`
                         IMPORTING is_error        = lv_error
                                   messages        = lt_message ).
    cl_abap_unit_assert=>assert_true( lv_error ).
    cl_abap_unit_assert=>assert_not_initial( lt_message ).

  ENDMETHOD.

  METHOD unassign_free_order.

    mo_source->unassign( EXPORTING warehouse       = `W100`
                                   warehouse_order = `9999999999`
                         IMPORTING is_error        = DATA(lv_error)
                                   messages        = DATA(lt_message) ).
    cl_abap_unit_assert=>assert_true( lv_error ).
    cl_abap_unit_assert=>assert_not_initial( lt_message ).

  ENDMETHOD.

ENDCLASS.
