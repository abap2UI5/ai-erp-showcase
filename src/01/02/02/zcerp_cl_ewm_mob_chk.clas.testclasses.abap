" The process "Forklift check" under ABAP Unit: questions, answers and the
" resource are a test double of zcerp_if_ewm_mob_chk_backend.

CLASS ltd_backend DEFINITION FINAL FOR TESTING.

  PUBLIC SECTION.
    INTERFACES zcerp_if_ewm_mob_chk_backend.

    DATA t_question    TYPE string_table.
    DATA t_saved       TYPE string_table.
    DATA t_answer      TYPE zcerp_if_ewm_mob_chk_backend=>ty_t_answer.
    DATA logoffs       TYPE i.
    DATA logoff_error  TYPE abap_bool.
    DATA question_reads TYPE i.

ENDCLASS.


CLASS ltd_backend IMPLEMENTATION.

  METHOD zcerp_if_ewm_mob_chk_backend~read_resource_type.

    IF iv_resource = `NONE`.
      RAISE EXCEPTION TYPE z2ui5_cx_mob_error
        EXPORTING
          text = `Resource not found`.
    ENDIF.
    result = `FORK`.

  ENDMETHOD.

  METHOD zcerp_if_ewm_mob_chk_backend~read_questions.

    question_reads = question_reads + 1.
    IF iv_resource_type = `FORK`.
      result = t_question.
    ENDIF.

  ENDMETHOD.

  METHOD zcerp_if_ewm_mob_chk_backend~save.

    IF line_exists( t_saved[ table_line = iv_check_id ] ).
      result-is_known = abap_true.
      RETURN.
    ENDIF.
    INSERT iv_check_id INTO TABLE t_saved.
    t_answer = it_answer.

  ENDMETHOD.

  METHOD zcerp_if_ewm_mob_chk_backend~log_off.

    logoffs = logoffs + 1.
    IF logoff_error = abap_true.
      result-is_error = abap_true.
      INSERT `Resource is busy` INTO TABLE result-t_message.
    ENDIF.

  ENDMETHOD.

ENDCLASS.


CLASS ltcl_chk DEFINITION FINAL FOR TESTING
  DURATION SHORT
  RISK LEVEL HARMLESS.

  PRIVATE SECTION.

    DATA mo_backend TYPE REF TO ltd_backend.
    DATA mo_cut     TYPE REF TO zcerp_cl_ewm_mob_chk.

    METHODS setup.

    METHODS context
      IMPORTING
        it_value      TYPE z2ui5_if_mob_types=>ty_t_value OPTIONAL
      RETURNING
        VALUE(result) TYPE z2ui5_if_mob_types=>ty_s_context.

    METHODS answer
      IMPORTING
        iv_value      TYPE string
      RETURNING
        VALUE(result) TYPE z2ui5_if_mob_types=>ty_s_step_result
      RAISING
        z2ui5_cx_mob_error.

    METHODS describes_itself FOR TESTING RAISING z2ui5_cx_mob_error.
    METHODS questions_set_up FOR TESTING RAISING z2ui5_cx_mob_error.
    METHODS questions_built_in FOR TESTING RAISING z2ui5_cx_mob_error.
    METHODS answers_taken FOR TESTING RAISING z2ui5_cx_mob_error.
    METHODS all_ok_no_logoff FOR TESTING RAISING z2ui5_cx_mob_error.
    METHODS defect_logs_off FOR TESTING RAISING z2ui5_cx_mob_error.
    METHODS repeated_post_no_second FOR TESTING RAISING z2ui5_cx_mob_error.
    METHODS logoff_error_reported FOR TESTING RAISING z2ui5_cx_mob_error.
    METHODS missing_answer_raises FOR TESTING.

ENDCLASS.


CLASS ltcl_chk IMPLEMENTATION.

  METHOD setup.

    mo_backend = NEW #( ).
    mo_backend->t_question = VALUE #( ( `Brakes work` ) ( `Horn works` ) ).
    mo_cut = NEW #( mo_backend ).

  ENDMETHOD.

  METHOD context.

    result = VALUE #( warehouse  = `0001`
                      process    = `FORKLIFT_CHECK`
                      resource   = `FORK1`
                      attempt_id = `ATTEMPT1`
                      t_value    = it_value ).

  ENDMETHOD.

  METHOD answer.

    DATA(lt_step) = mo_cut->z2ui5_if_mob_process~get_steps( ).
    result = lt_step[ 1 ]->on_token(
                 is_token   = VALUE #( kind = `UNKNOWN` value = iv_value )
                 is_object  = VALUE #( object = `CHECK_01` )
                 is_context = context( ) ).

  ENDMETHOD.

  METHOD describes_itself.

    DATA(ls_info) = mo_cut->z2ui5_if_mob_process~describe( ).
    cl_abap_unit_assert=>assert_equals( act = ls_info-id
                                        exp = `FORKLIFT_CHECK` ).
    cl_abap_unit_assert=>assert_true( ls_info-needs_resource ).
    cl_abap_unit_assert=>assert_equals( act = lines( mo_cut->z2ui5_if_mob_process~get_steps( ) )
                                        exp = zcerp_cl_ewm_mob_chk=>c_max_questions ).
    DATA(ls_context) = context( ).
    CLEAR ls_context-resource.
    TRY.
        mo_cut->z2ui5_if_mob_process~fetch_work( CHANGING cs_context = ls_context ).
        cl_abap_unit_assert=>fail( `A check without a resource` ).
      CATCH z2ui5_cx_mob_error ##NO_HANDLER.
    ENDTRY.

  ENDMETHOD.

  METHOD questions_set_up.

    DATA(lt_step) = mo_cut->z2ui5_if_mob_process~get_steps( ).
    cl_abap_unit_assert=>assert_true( lt_step[ 2 ]->is_needed( context( ) ) ).
    cl_abap_unit_assert=>assert_false( lt_step[ 3 ]->is_needed( context( ) ) ).
    cl_abap_unit_assert=>assert_char_cp( act = lt_step[ 2 ]->describe( context( ) )-instruction
                                         exp = `2/2 Horn works?*` ).
    " read once per roundtrip
    cl_abap_unit_assert=>assert_equals( act = mo_backend->question_reads
                                        exp = 1 ).

  ENDMETHOD.

  METHOD questions_built_in.

    CLEAR mo_backend->t_question.
    DATA(lt_step) = mo_cut->z2ui5_if_mob_process~get_steps( ).
    DATA(lv_count) = lines( zcerp_cl_ewm_mob_chk=>default_questions( ) ).
    cl_abap_unit_assert=>assert_true( lt_step[ lv_count ]->is_needed( context( ) ) ).
    cl_abap_unit_assert=>assert_false( lt_step[ lv_count + 1 ]->is_needed( context( ) ) ).

  ENDMETHOD.

  METHOD answers_taken.

    cl_abap_unit_assert=>assert_equals( act = answer( `y` )-value
                                        exp = `OK` ).
    cl_abap_unit_assert=>assert_equals( act = answer( `yes` )-value
                                        exp = `OK` ).
    cl_abap_unit_assert=>assert_equals( act = answer( `N` )-status
                                        exp = z2ui5_if_mob_types=>c_step_status-error ).
    cl_abap_unit_assert=>assert_equals( act = answer( ` brake pedal soft ` )-value
                                        exp = `brake pedal soft` ).

  ENDMETHOD.

  METHOD all_ok_no_logoff.

    DATA(ls_result) = mo_cut->z2ui5_if_mob_process~post(
                          context( VALUE #( ( object = `CHECK_01` value = `OK` )
                                            ( object = `CHECK_02` value = `OK` ) ) ) ).
    cl_abap_unit_assert=>assert_false( ls_result-is_error ).
    cl_abap_unit_assert=>assert_equals( act = mo_backend->logoffs
                                        exp = 0 ).
    cl_abap_unit_assert=>assert_equals( act = lines( mo_backend->t_answer )
                                        exp = 2 ).
    cl_abap_unit_assert=>assert_equals( act = lines( ls_result-t_display )
                                        exp = 2 ).

  ENDMETHOD.

  METHOD defect_logs_off.

    DATA(ls_result) = mo_cut->z2ui5_if_mob_process~post(
                          context( VALUE #( ( object = `CHECK_01` value = `OK` )
                                            ( object = `CHECK_02` value = `horn silent` ) ) ) ).
    cl_abap_unit_assert=>assert_false( ls_result-is_error ).
    cl_abap_unit_assert=>assert_equals( act = mo_backend->logoffs
                                        exp = 1 ).
    cl_abap_unit_assert=>assert_equals( act = mo_backend->t_answer[ 2 ]-defect
                                        exp = `horn silent` ).
    cl_abap_unit_assert=>assert_false( mo_backend->t_answer[ 2 ]-is_ok ).

  ENDMETHOD.

  METHOD repeated_post_no_second.

    DATA(ls_context) = context( VALUE #( ( object = `CHECK_01` value = `OK` )
                                         ( object = `CHECK_02` value = `horn silent` ) ) ).
    mo_cut->z2ui5_if_mob_process~post( ls_context ).
    DATA(ls_result) = mo_cut->z2ui5_if_mob_process~post( ls_context ).
    cl_abap_unit_assert=>assert_false( ls_result-is_error ).
    cl_abap_unit_assert=>assert_equals( act = mo_backend->logoffs
                                        exp = 1 ).

  ENDMETHOD.

  METHOD logoff_error_reported.

    mo_backend->logoff_error = abap_true.
    DATA(ls_result) = mo_cut->z2ui5_if_mob_process~post(
                          context( VALUE #( ( object = `CHECK_01` value = `forks bent` )
                                            ( object = `CHECK_02` value = `OK` ) ) ) ).
    cl_abap_unit_assert=>assert_true( ls_result-is_error ).

  ENDMETHOD.

  METHOD missing_answer_raises.

    TRY.
        mo_cut->z2ui5_if_mob_process~post( context( VALUE #( ( object = `CHECK_01` value = `OK` ) ) ) ).
        cl_abap_unit_assert=>fail( `Posted without all answers` ).
      CATCH z2ui5_cx_mob_error ##NO_HANDLER.
    ENDTRY.
    cl_abap_unit_assert=>assert_initial( mo_backend->t_saved ).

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

    METHODS check_in_the_app FOR TESTING RAISING z2ui5_cx_mob_error.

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

  METHOD check_in_the_app.

    open( iv_process  = `FORKLIFT_CHECK`
          iv_resource = `FORK1` ).
    DO lines( zcerp_cl_ewm_mob_chk=>default_questions( ) ) - 1 TIMES.
      scan_ok( iv_kind  = z2ui5_if_mob_types=>c_kind-unknown
               iv_value = `Y` ).
    ENDDO.
    DATA(ls_flow) = scan_ok( iv_kind  = z2ui5_if_mob_types=>c_kind-unknown
                             iv_value = `brake pedal soft` ).
    cl_abap_unit_assert=>assert_true( ls_flow-complete ).
    DATA(ls_post) = post_ok( ).
    cl_abap_unit_assert=>assert_char_cp( exp = `*logged off*`
                                         act = concat_lines_of( table = ls_post-t_message
                                                                sep   = ` ` ) ).

  ENDMETHOD.

ENDCLASS.
