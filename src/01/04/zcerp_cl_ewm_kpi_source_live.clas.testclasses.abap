" The live source of the key figures against the mock of business-api: the
" shift of confirmed tasks in the sample warehouse W100.

CLASS ltcl_mock DEFINITION FINAL FOR TESTING RISK LEVEL HARMLESS DURATION SHORT.

  PRIVATE SECTION.

    CLASS-METHODS class_setup.

    METHODS shift_of_w100   FOR TESTING RAISING cx_static_check.
    METHODS no_warehouse    FOR TESTING RAISING cx_static_check.
    METHODS one_task        FOR TESTING RAISING cx_static_check.

ENDCLASS.


CLASS ltcl_mock IMPLEMENTATION.

  METHOD class_setup.

    " the sample hall is built once for the class, not for every test
    zabaputil_cl_bus_mock=>reset( ).

  ENDMETHOD.

  METHOD shift_of_w100.

    CAST zcerp_if_ewm_kpi_source( NEW zcerp_cl_ewm_kpi_source_live( ) )->tasks_read(
        EXPORTING warehouse = `W100`
                  hours     = 24
        IMPORTING tasks     = DATA(lt_task)
                  messages  = DATA(lt_message) ).

    cl_abap_unit_assert=>assert_initial( lt_message ).
    cl_abap_unit_assert=>assert_not_initial( lt_task ).
    " the tasks were confirmed by resources, from one bin to another
    LOOP AT lt_task INTO DATA(ls_task).
      cl_abap_unit_assert=>assert_not_initial( act = ls_task-resource
                                               msg = ls_task-task ).
      cl_abap_unit_assert=>assert_not_initial( act = ls_task-confirmed_on
                                               msg = ls_task-task ).
    ENDLOOP.

  ENDMETHOD.

  METHOD no_warehouse.

    CAST zcerp_if_ewm_kpi_source( NEW zcerp_cl_ewm_kpi_source_live( ) )->tasks_read(
        EXPORTING warehouse = ``
                  hours     = 24
        IMPORTING tasks     = DATA(lt_task)
                  messages  = DATA(lt_message) ).

    cl_abap_unit_assert=>assert_initial( lt_task ).
    cl_abap_unit_assert=>assert_not_initial( lt_message ).

  ENDMETHOD.

  METHOD one_task.

    DATA lv_created   TYPE timestamp VALUE '20261204080000'.
    DATA lv_confirmed TYPE timestamp VALUE '20261204083000'.

    DATA(ls_task) = zcerp_cl_ewm_kpi_source_live=>task_of( VALUE #( tanum        = '000000004711'
                                                                    procty       = '3010'
                                                                    rsrc         = 'FS01'
                                                                    vltyp        = '0010'
                                                                    nltyp        = '0020'
                                                                    created_at   = lv_created
                                                                    confirmed_at = lv_confirmed
                                                                    ndifa        = 1 ) ).

    cl_abap_unit_assert=>assert_equals( exp = `4711`
                                        act = ls_task-task ).
    cl_abap_unit_assert=>assert_equals( exp = 30
                                        act = ls_task-wait_minutes ).
    cl_abap_unit_assert=>assert_true( ls_task-difference ).
    cl_abap_unit_assert=>assert_equals( exp = `0020`
                                        act = ls_task-to_type ).

  ENDMETHOD.

ENDCLASS.
