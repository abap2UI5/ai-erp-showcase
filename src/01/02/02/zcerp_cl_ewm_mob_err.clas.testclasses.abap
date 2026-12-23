" The process "Faulty handling unit" under ABAP Unit: the warehouse is a
" test double of zcerp_if_ewm_mob_err_backend, business-api is never
" called.

CLASS ltd_backend DEFINITION FINAL FOR TESTING.

  PUBLIC SECTION.
    INTERFACES zcerp_if_ewm_mob_err_backend.

    DATA bin          TYPE string VALUE `A-01`.
    DATA t_task       TYPE string_table.
    DATA move_error   TYPE abap_bool.
    DATA moves        TYPE i.
    DATA process_type TYPE string.

ENDCLASS.


CLASS ltd_backend IMPLEMENTATION.

  METHOD zcerp_if_ewm_mob_err_backend~read_hu_bin.

    IF iv_hu <> `800001`.
      RAISE EXCEPTION TYPE z2ui5_cx_mob_error
        EXPORTING
          text = |Handling unit { iv_hu } not found|.
    ENDIF.
    result = bin.

  ENDMETHOD.

  METHOD zcerp_if_ewm_mob_err_backend~read_open_tasks.

    result = t_task.

  ENDMETHOD.

  METHOD zcerp_if_ewm_mob_err_backend~move.

    moves = moves + 1.
    process_type = iv_process_type.
    IF move_error = abap_true.
      result-is_error = abap_true.
      INSERT `Handling unit is locked` INTO TABLE result-t_message.
      RETURN.
    ENDIF.
    bin = iv_dest_bin.
    result-task = `100000009`.

  ENDMETHOD.

ENDCLASS.


CLASS ltd_settings DEFINITION FINAL FOR TESTING.

  PUBLIC SECTION.
    INTERFACES z2ui5_if_mob_settings.

    DATA clarification_bin TYPE string VALUE `KLAER-01`.
    DATA reasons           TYPE string.

ENDCLASS.


CLASS ltd_settings IMPLEMENTATION.

  METHOD z2ui5_if_mob_settings~get_profile.

    CLEAR result.

  ENDMETHOD.

  METHOD z2ui5_if_mob_settings~get_scan_config.

    CLEAR result.

  ENDMETHOD.

  METHOD z2ui5_if_mob_settings~get_parameter.

    IF iv_process <> `HU_FAULT`.
      RETURN.
    ENDIF.
    result = SWITCH #( iv_name
                       WHEN `CLARIFICATION_BIN` THEN clarification_bin
                       WHEN `REASONS`           THEN reasons
                       WHEN `PROCESS_TYPE`      THEN `9999` ).

  ENDMETHOD.

ENDCLASS.


CLASS ltcl_err DEFINITION FINAL FOR TESTING
  DURATION SHORT
  RISK LEVEL HARMLESS.

  PRIVATE SECTION.

    DATA mo_backend  TYPE REF TO ltd_backend.
    DATA mo_settings TYPE REF TO ltd_settings.
    DATA mo_fault    TYPE REF TO zcerp_cl_ewm_mob_err.
    DATA mo_clear    TYPE REF TO zcerp_cl_ewm_mob_err.

    METHODS setup.

    METHODS token
      IMPORTING
        io_cut        TYPE REF TO zcerp_cl_ewm_mob_err
        iv_index      TYPE i
        iv_value      TYPE string
        iv_kind       TYPE string DEFAULT `UNKNOWN`
      RETURNING
        VALUE(result) TYPE z2ui5_if_mob_types=>ty_s_step_result
      RAISING
        z2ui5_cx_mob_error.

    METHODS context
      IMPORTING
        it_value      TYPE z2ui5_if_mob_types=>ty_t_value
      RETURNING
        VALUE(result) TYPE z2ui5_if_mob_types=>ty_s_context.

    METHODS describes_both FOR TESTING.
    METHODS hu_checked FOR TESTING RAISING z2ui5_cx_mob_error.
    METHODS reason_checked FOR TESTING RAISING z2ui5_cx_mob_error.
    METHODS reports_the_hu FOR TESTING RAISING z2ui5_cx_mob_error.
    METHODS clears_the_hu FOR TESTING RAISING z2ui5_cx_mob_error.
    METHODS repeated_post_no_second FOR TESTING RAISING z2ui5_cx_mob_error.
    METHODS open_task_no_move FOR TESTING RAISING z2ui5_cx_mob_error.
    METHODS no_bin_set_up_no_post FOR TESTING RAISING z2ui5_cx_mob_error.
    METHODS backend_error_reported FOR TESTING RAISING z2ui5_cx_mob_error.

ENDCLASS.


CLASS ltcl_err IMPLEMENTATION.

  METHOD setup.

    mo_backend = NEW #( ).
    mo_settings = NEW #( ).
    mo_fault = NEW #( iv_id       = zcerp_cl_ewm_mob_err=>c_id-fault
                      io_backend  = mo_backend
                      io_settings = mo_settings ).
    mo_clear = NEW #( iv_id       = zcerp_cl_ewm_mob_err=>c_id-clear
                      io_backend  = mo_backend
                      io_settings = mo_settings ).

  ENDMETHOD.

  METHOD token.

    DATA(lt_step) = io_cut->z2ui5_if_mob_process~get_steps( ).
    result = lt_step[ iv_index ]->on_token( is_token   = VALUE #( kind = iv_kind value = iv_value )
                                            is_object  = VALUE #( object = `X` )
                                            is_context = context( VALUE #( ) ) ).

  ENDMETHOD.

  METHOD context.

    result = VALUE #( warehouse  = `0001`
                      process    = `HU_FAULT`
                      attempt_id = `ATTEMPT1`
                      t_value    = it_value ).

  ENDMETHOD.

  METHOD describes_both.

    cl_abap_unit_assert=>assert_equals( act = mo_fault->z2ui5_if_mob_process~describe( )-id
                                        exp = `HU_FAULT` ).
    cl_abap_unit_assert=>assert_equals( act = lines( mo_fault->z2ui5_if_mob_process~get_steps( ) )
                                        exp = 3 ).
    cl_abap_unit_assert=>assert_equals( act = mo_clear->z2ui5_if_mob_process~describe( )-id
                                        exp = `HU_CLEAR` ).
    cl_abap_unit_assert=>assert_equals( act = lines( mo_clear->z2ui5_if_mob_process~get_steps( ) )
                                        exp = 2 ).

  ENDMETHOD.

  METHOD hu_checked.

    cl_abap_unit_assert=>assert_equals( act = token( io_cut   = mo_fault
                                                     iv_index = 1
                                                     iv_kind  = `HU`
                                                     iv_value = `800001` )-status
                                        exp = z2ui5_if_mob_types=>c_step_status-done ).
    " not on the clarification bin: nothing to clear
    cl_abap_unit_assert=>assert_equals( act = token( io_cut   = mo_clear
                                                     iv_index = 1
                                                     iv_kind  = `HU`
                                                     iv_value = `800001` )-status
                                        exp = z2ui5_if_mob_types=>c_step_status-error ).
    mo_backend->bin = `KLAER-01`.
    cl_abap_unit_assert=>assert_equals( act = token( io_cut   = mo_fault
                                                     iv_index = 1
                                                     iv_kind  = `HU`
                                                     iv_value = `800001` )-status
                                        exp = z2ui5_if_mob_types=>c_step_status-error ).
    cl_abap_unit_assert=>assert_equals( act = token( io_cut   = mo_fault
                                                     iv_index = 1
                                                     iv_kind  = `HU`
                                                     iv_value = `999` )-status
                                        exp = z2ui5_if_mob_types=>c_step_status-error ).

  ENDMETHOD.

  METHOD reason_checked.

    cl_abap_unit_assert=>assert_equals( act = token( io_cut   = mo_fault
                                                     iv_index = 2
                                                     iv_value = `damg` )-value
                                        exp = `DAMG` ).
    cl_abap_unit_assert=>assert_equals( act = token( io_cut   = mo_fault
                                                     iv_index = 2
                                                     iv_value = `XXXX` )-status
                                        exp = z2ui5_if_mob_types=>c_step_status-error ).
    mo_settings->reasons = `XXXX, YYYY`.
    cl_abap_unit_assert=>assert_equals( act = token( io_cut   = mo_fault
                                                     iv_index = 2
                                                     iv_value = `XXXX` )-status
                                        exp = z2ui5_if_mob_types=>c_step_status-done ).
    DATA(lt_step) = mo_fault->z2ui5_if_mob_process~get_steps( ).
    cl_abap_unit_assert=>assert_char_cp( act = lt_step[ 2 ]->describe( context( VALUE #( ) ) )-instruction
                                         exp = `*XXXX, YYYY` ).

  ENDMETHOD.

  METHOD reports_the_hu.

    DATA(ls_result) = mo_fault->z2ui5_if_mob_process~post(
                          context( VALUE #( ( object = `SOURCE_HU` value = `800001` )
                                            ( object = `REASON` value = `DAMG` )
                                            ( object = `TEXT` value = `corner crushed` ) ) ) ).
    cl_abap_unit_assert=>assert_false( ls_result-is_error ).
    cl_abap_unit_assert=>assert_equals( act = mo_backend->bin
                                        exp = `KLAER-01` ).
    cl_abap_unit_assert=>assert_equals( act = mo_backend->process_type
                                        exp = `9999` ).
    cl_abap_unit_assert=>assert_true( xsdbool( line_exists( ls_result-t_message[ table_line = `Reason: DAMG damaged - corner crushed` ] ) ) ).

  ENDMETHOD.

  METHOD clears_the_hu.

    mo_backend->bin = `KLAER-01`.
    DATA(ls_result) = mo_clear->z2ui5_if_mob_process~post(
                          context( VALUE #( ( object = `SOURCE_HU` value = `800001` )
                                            ( object = `DEST_BIN` value = `B-02` ) ) ) ).
    cl_abap_unit_assert=>assert_false( ls_result-is_error ).
    cl_abap_unit_assert=>assert_equals( act = mo_backend->bin
                                        exp = `B-02` ).
    " back to the clarification bin is no clearing
    mo_backend->bin = `KLAER-01`.
    ls_result = mo_clear->z2ui5_if_mob_process~post(
                    context( VALUE #( ( object = `SOURCE_HU` value = `800001` )
                                      ( object = `DEST_BIN` value = `klaer-01` ) ) ) ).
    cl_abap_unit_assert=>assert_true( ls_result-is_error ).

  ENDMETHOD.

  METHOD repeated_post_no_second.

    DATA(ls_context) = context( VALUE #( ( object = `SOURCE_HU` value = `800001` )
                                         ( object = `REASON` value = `LABL` )
                                         ( object = `TEXT` value = `-` ) ) ).
    mo_fault->z2ui5_if_mob_process~post( ls_context ).
    DATA(ls_result) = mo_fault->z2ui5_if_mob_process~post( ls_context ).
    cl_abap_unit_assert=>assert_false( ls_result-is_error ).
    cl_abap_unit_assert=>assert_equals( act = mo_backend->moves
                                        exp = 1 ).

  ENDMETHOD.

  METHOD open_task_no_move.

    mo_backend->t_task = VALUE #( ( `4711` ) ).
    DATA(ls_result) = mo_fault->z2ui5_if_mob_process~post(
                          context( VALUE #( ( object = `SOURCE_HU` value = `800001` )
                                            ( object = `REASON` value = `DAMG` ) ) ) ).
    cl_abap_unit_assert=>assert_true( ls_result-is_error ).
    cl_abap_unit_assert=>assert_equals( act = mo_backend->moves
                                        exp = 0 ).

  ENDMETHOD.

  METHOD no_bin_set_up_no_post.

    CLEAR mo_settings->clarification_bin.
    DATA(ls_result) = mo_fault->z2ui5_if_mob_process~post(
                          context( VALUE #( ( object = `SOURCE_HU` value = `800001` )
                                            ( object = `REASON` value = `DAMG` ) ) ) ).
    cl_abap_unit_assert=>assert_true( ls_result-is_error ).
    cl_abap_unit_assert=>assert_equals( act = mo_backend->moves
                                        exp = 0 ).

  ENDMETHOD.

  METHOD backend_error_reported.

    mo_backend->move_error = abap_true.
    DATA(ls_result) = mo_fault->z2ui5_if_mob_process~post(
                          context( VALUE #( ( object = `SOURCE_HU` value = `800001` )
                                            ( object = `REASON` value = `DAMG` ) ) ) ).
    cl_abap_unit_assert=>assert_true( ls_result-is_error ).
    cl_abap_unit_assert=>assert_initial( ls_result-t_display ).

  ENDMETHOD.

ENDCLASS.


" One roundtrip after the other on the sample warehouse, as the worker goes
" through it in the app: the process as the host names it, driven by the
" flow with what is scanned, posting against the mock of business-api.
CLASS ltcl_session DEFINITION FINAL FOR TESTING
  DURATION SHORT
  RISK LEVEL HARMLESS.

  PRIVATE SECTION.

    DATA mi_process TYPE REF TO z2ui5_if_mob_process.
    DATA mo_flow    TYPE REF TO z2ui5_cl_mob_flow.
    DATA ms_context TYPE z2ui5_if_mob_types=>ty_s_context.

    METHODS setup.
    METHODS teardown.

    METHODS open
      IMPORTING
        iv_process  TYPE string
        iv_resource TYPE string OPTIONAL
      RAISING
        z2ui5_cx_mob_error.

    METHODS scan_ok
      IMPORTING
        iv_kind       TYPE string
        iv_value      TYPE string
      RETURNING
        VALUE(result) TYPE z2ui5_if_mob_types=>ty_s_flow_result
      RAISING
        z2ui5_cx_mob_error.

    METHODS post_ok
      RETURNING
        VALUE(result) TYPE z2ui5_if_mob_types=>ty_s_post_result
      RAISING
        z2ui5_cx_mob_error.

    METHODS reported_and_cleared_in_app FOR TESTING RAISING z2ui5_cx_mob_error.

ENDCLASS.


CLASS ltcl_session IMPLEMENTATION.

  METHOD teardown.

    z2ui5_cl_mob_exit=>reset( ).

  ENDMETHOD.

  METHOD setup.

    zabaputil_cl_bus_mock=>reset( ).

  ENDMETHOD.

  METHOD open.

    DATA(li_host) = zcerp_cl_99_mob_hosts=>get( ).
    DATA(lo_registry) = NEW z2ui5_cl_mob_registry( li_host->get_processes( ) ).
    mi_process = lo_registry->get_process( iv_process ).
    mo_flow = NEW #( io_exit    = z2ui5_cl_mob_exit=>set_instance( )
                     io_process = mi_process
                     is_profile = lo_registry->get_info( iv_process )-s_default_profile ).
    ms_context = VALUE #( warehouse  = li_host->get_warehouse( )
                          process    = iv_process
                          resource   = iv_resource
                          attempt_id = iv_process ).
    mi_process->fetch_work( CHANGING cs_context = ms_context ).

  ENDMETHOD.

  METHOD scan_ok.

    result = mo_flow->scan( EXPORTING it_token   = VALUE #( ( element = 1
                                                              kind    = iv_kind
                                                              value   = iv_value
                                                              raw     = iv_value ) )
                            CHANGING  cs_context = ms_context ).
    cl_abap_unit_assert=>assert_equals( exp = z2ui5_if_mob_types=>c_flow_status-accepted
                                        act = result-status
                                        msg = |{ iv_value }: { result-message }| ).

  ENDMETHOD.

  METHOD post_ok.

    result = mi_process->post( ms_context ).
    cl_abap_unit_assert=>assert_false( act = result-is_error
                                       msg = concat_lines_of( table = result-t_message
                                                              sep   = ` ` ) ).

  ENDMETHOD.

  METHOD reported_and_cleared_in_app.

    open( `HU_FAULT` ).
    scan_ok( iv_kind  = z2ui5_if_mob_types=>c_kind-hu
             iv_value = `800002` ).
    scan_ok( iv_kind  = z2ui5_if_mob_types=>c_kind-unknown
             iv_value = `DAMG` ).
    DATA(ls_flow) = scan_ok( iv_kind  = z2ui5_if_mob_types=>c_kind-unknown
                             iv_value = `corner crushed` ).
    cl_abap_unit_assert=>assert_true( ls_flow-complete ).
    post_ok( ).

    open( `HU_CLEAR` ).
    scan_ok( iv_kind  = z2ui5_if_mob_types=>c_kind-hu
             iv_value = `800002` ).
    ls_flow = scan_ok( iv_kind  = z2ui5_if_mob_types=>c_kind-bin
                       iv_value = `02-01-03` ).
    cl_abap_unit_assert=>assert_true( ls_flow-complete ).
    post_ok( ).

  ENDMETHOD.

ENDCLASS.
