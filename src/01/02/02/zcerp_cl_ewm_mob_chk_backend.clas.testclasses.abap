" The backend of "Forklift check" against the mock of business-api, the
" way the sample warehouse runs it: the resource is read and logged off in
" the mock, the questions and answers are the mock's rows of the tables.

CLASS ltcl_mock DEFINITION FINAL FOR TESTING
  DURATION SHORT
  RISK LEVEL HARMLESS.

  PRIVATE SECTION.

    CONSTANTS c_warehouse TYPE string VALUE `W100`.

    DATA mo_backend TYPE REF TO zcerp_if_ewm_mob_chk_backend.

    METHODS setup.

    METHODS resource_type FOR TESTING RAISING z2ui5_cx_mob_error.
    METHODS unknown_resource_raises FOR TESTING.
    METHODS saves_once FOR TESTING.
    METHODS logs_off FOR TESTING.

ENDCLASS.


CLASS ltcl_mock IMPLEMENTATION.

  METHOD setup.

    zabaputil_cl_bus_mock=>reset( ).
    mo_backend = NEW zcerp_cl_ewm_mob_chk_backend( ).

  ENDMETHOD.

  METHOD resource_type.

    cl_abap_unit_assert=>assert_equals( act = mo_backend->read_resource_type( iv_warehouse = c_warehouse
                                                                              iv_resource  = `FORK1` )
                                        exp = `FORK` ).

  ENDMETHOD.

  METHOD unknown_resource_raises.

    TRY.
        mo_backend->read_resource_type( iv_warehouse = c_warehouse
                                        iv_resource  = `NO-SUCH` ).
        cl_abap_unit_assert=>fail( `An unknown resource was found` ).
      CATCH z2ui5_cx_mob_error ##NO_HANDLER.
    ENDTRY.

  ENDMETHOD.

  METHOD saves_once.

    cl_abap_unit_assert=>assert_initial( mo_backend->read_questions( iv_warehouse     = c_warehouse
                                                                     iv_resource_type = `FORK` ) ).
    DATA(ls_result) = mo_backend->save( iv_warehouse     = c_warehouse
                                        iv_resource      = `FORK1`
                                        iv_resource_type = `FORK`
                                        iv_check_id      = `ATTEMPT1`
                                        it_answer        = VALUE #( ( question_no = 1 question = `Brakes` is_ok = abap_true ) ) ).
    cl_abap_unit_assert=>assert_false( ls_result-is_error ).
    cl_abap_unit_assert=>assert_false( ls_result-is_known ).
    ls_result = mo_backend->save( iv_warehouse     = c_warehouse
                                  iv_resource      = `FORK1`
                                  iv_resource_type = `FORK`
                                  iv_check_id      = `ATTEMPT1`
                                  it_answer        = VALUE #( ( question_no = 1 question = `Brakes` is_ok = abap_true ) ) ).
    cl_abap_unit_assert=>assert_true( ls_result-is_known ).

  ENDMETHOD.

  METHOD logs_off.

    DATA(ls_result) = mo_backend->log_off( iv_warehouse = c_warehouse
                                           iv_resource  = `FORK2` ).
    cl_abap_unit_assert=>assert_false( ls_result-is_error ).

  ENDMETHOD.

ENDCLASS.
