" The backend of "Faulty handling unit" against the mock of business-api:
" the same class, the same calls as on a system - only the factory of
" business-api returns its mock, so the sample warehouse W100 is read and
" changed and nothing reaches a system.

CLASS ltcl_mock DEFINITION FINAL FOR TESTING
  DURATION SHORT
  RISK LEVEL HARMLESS.

  PRIVATE SECTION.

    CONSTANTS c_warehouse TYPE string VALUE `W100`.

    DATA mo_backend TYPE REF TO zcerp_if_ewm_mob_err_backend.

    METHODS setup.

    METHODS moves_to_clarification FOR TESTING RAISING z2ui5_cx_mob_error.
    METHODS open_tasks FOR TESTING RAISING z2ui5_cx_mob_error.
    METHODS locked_hu_not_moved FOR TESTING RAISING z2ui5_cx_mob_error.

ENDCLASS.


CLASS ltcl_mock IMPLEMENTATION.

  METHOD setup.

    zabaputil_cl_bus_mock=>reset( ).
    mo_backend = NEW zcerp_cl_ewm_mob_err_backend( ).

  ENDMETHOD.

  METHOD moves_to_clarification.

    DATA(ls_result) = mo_backend->move( iv_warehouse    = c_warehouse
                                        iv_hu           = `800002`
                                        iv_process_type = `9999`
                                        iv_dest_bin     = `BLOCK-01` ).
    cl_abap_unit_assert=>assert_false( ls_result-is_error ).
    cl_abap_unit_assert=>assert_not_initial( ls_result-task ).
    cl_abap_unit_assert=>assert_equals( act = mo_backend->read_hu_bin( iv_warehouse = c_warehouse
                                                                       iv_hu        = `800002` )
                                        exp = `BLOCK-01` ).

  ENDMETHOD.

  METHOD open_tasks.

    cl_abap_unit_assert=>assert_initial( mo_backend->read_open_tasks( iv_warehouse = c_warehouse
                                                                      iv_hu        = `800002` ) ).
    " 800001 is the source of a pick task
    cl_abap_unit_assert=>assert_not_initial( mo_backend->read_open_tasks( iv_warehouse = c_warehouse
                                                                          iv_hu        = `800001` ) ).

  ENDMETHOD.

  METHOD locked_hu_not_moved.

    " the handling unit of the Q4 stock is locked by another user
    DATA(ls_result) = mo_backend->move( iv_warehouse    = c_warehouse
                                        iv_hu           = `112345678000000118`
                                        iv_process_type = `9999`
                                        iv_dest_bin     = `BLOCK-01` ).
    cl_abap_unit_assert=>assert_true( ls_result-is_error ).

  ENDMETHOD.

ENDCLASS.
