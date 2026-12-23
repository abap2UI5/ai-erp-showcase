"! Process "Forklift check" (build plan EWM-14): the check before the first
"! drive of a shift. After the logon to the resource the worker answers a
"! list of questions - brakes, forks, lights ... - each with Y when all is
"! well, else with a few words on what is wrong (a bare N is not taken:
"! the defect has to be described). The posting saves the answers
"! (zcerp_ewm_chk_r); when one of them names a defect, the resource is
"! logged off, so no work is assigned to it until it is repaired.
"!
"! The questions are set up per warehouse and resource type in the table
"! zcerp_ewm_chk_q (maintained in "Setup"); nothing set up: the
"! questions built in here (c_max_questions at most). The backend is reached through
"! zcerp_if_ewm_mob_chk_backend only. Nothing of it has run on an ERP
"! system.
CLASS zcerp_cl_ewm_mob_chk DEFINITION
  PUBLIC
  FINAL
  CREATE PUBLIC.

  PUBLIC SECTION.

    INTERFACES z2ui5_if_mob_process.
    INTERFACES z2ui5_if_mob_step_logic.

    "! the id of the process
    CONSTANTS c_id TYPE string VALUE `FORKLIFT_CHECK`.
    "! the most questions a check asks - one step each
    CONSTANTS c_max_questions TYPE i VALUE 12.
    "! the steps and objects are CHECK_01, CHECK_02, ...
    CONSTANTS c_step_prefix TYPE string VALUE `CHECK_`.

    "! @parameter io_backend | questions, answers, resource - not supplied:
    "!                         zcerp_cl_ewm_mob_chk_backend
    METHODS constructor
      IMPORTING
        io_backend TYPE REF TO zcerp_if_ewm_mob_chk_backend OPTIONAL.

    "! The questions when nothing is set up.
    CLASS-METHODS default_questions
      RETURNING
        VALUE(result) TYPE string_table.

  PROTECTED SECTION.
  PRIVATE SECTION.

    TYPES:
      BEGIN OF ty_s_buffer,
        warehouse     TYPE string,
        resource      TYPE string,
        resource_type TYPE string,
        t_question    TYPE string_table,
      END OF ty_s_buffer.

    DATA mo_backend TYPE REF TO zcerp_if_ewm_mob_chk_backend.
    DATA mt_step    TYPE z2ui5_if_mob_process=>ty_t_step.
    DATA ms_buffer  TYPE ty_s_buffer.

    " the questions for the resource of the work, read once per roundtrip
    METHODS questions
      IMPORTING
        is_context    TYPE z2ui5_if_mob_types=>ty_s_context
      RETURNING
        VALUE(result) TYPE string_table
      RAISING
        z2ui5_cx_mob_error.

    " the number of a step: CHECK_03 - 3
    METHODS number_of
      IMPORTING
        iv_step       TYPE string
      RETURNING
        VALUE(result) TYPE i.

    " the step id of a number: 3 - CHECK_03
    METHODS step_of
      IMPORTING
        iv_number     TYPE i
      RETURNING
        VALUE(result) TYPE string.

    METHODS is_yes
      IMPORTING
        iv_value      TYPE string
      RETURNING
        VALUE(result) TYPE abap_bool.

ENDCLASS.


CLASS zcerp_cl_ewm_mob_chk IMPLEMENTATION.

  METHOD constructor.

    mo_backend = io_backend.
    IF mo_backend IS NOT BOUND.
      mo_backend = NEW zcerp_cl_ewm_mob_chk_backend( ).
    ENDIF.

    DO c_max_questions TIMES.
      DATA(lv_step) = step_of( sy-index ).
      " no label: each question names its step (step_instruction)
      INSERT NEW z2ui5_cl_mob_step_deleg( iv_id          = lv_step
                                          iv_object      = lv_step
                                          it_kind        = VALUE #( ( z2ui5_if_mob_types=>c_kind-unknown ) )
                                          iv_instruction = `Y when all is well - else what is wrong`
                                          io_logic       = me ) INTO TABLE mt_step.
    ENDDO.

  ENDMETHOD.

  METHOD default_questions.

    result = VALUE #( ( `Brakes and parking brake work` )
                      ( `Forks, chains and mast without damage` )
                      ( `Lights, horn and warning signals work` )
                      ( `Tyres and wheels without damage` )
                      ( `No leaks of hydraulic oil` )
                      ( `Battery charged, plug and cable without damage` )
                      ( `Steering works without play` )
                      ( `Seat belt and driver protection in place` ) ).

  ENDMETHOD.

  METHOD z2ui5_if_mob_process~describe.

    result = VALUE #( id             = c_id
                      area           = zcerp_cl_99_mob_hosts=>cs_module-ewm
                      title          = `Forklift check`
                      kind           = z2ui5_if_mob_types=>c_process_kind-posting
                      needs_resource = abap_true
                      sort           = 5 ).
    " every answer is taken as typed: changeable, nothing to verify against
    DO c_max_questions TIMES.
      INSERT VALUE #( object     = step_of( sy-index )
                      verify     = abap_true
                      changeable = abap_true ) INTO TABLE result-s_default_profile-t_object.
    ENDDO.

  ENDMETHOD.

  METHOD z2ui5_if_mob_process~get_steps.

    result = mt_step.

  ENDMETHOD.

  METHOD z2ui5_if_mob_process~fetch_work.

    CLEAR: cs_context-warehouse_order, cs_context-warehouse_task.
    IF cs_context-resource IS INITIAL.
      RAISE EXCEPTION TYPE z2ui5_cx_mob_error
        EXPORTING
          text = `Log on to the resource you check first`.
    ENDIF.

  ENDMETHOD.

  METHOD z2ui5_if_mob_step_logic~step_instruction.

    DATA(lt_question) = questions( is_context ).
    DATA(lv_number) = number_of( iv_step ).
    IF lv_number BETWEEN 1 AND lines( lt_question ).
      result = |{ lv_number }/{ lines( lt_question ) } { lt_question[ lv_number ] }? Y = yes, else what is wrong|.
    ENDIF.

  ENDMETHOD.

  METHOD z2ui5_if_mob_step_logic~step_is_needed.

    result = xsdbool( number_of( iv_step ) <= lines( questions( is_context ) ) ).

  ENDMETHOD.

  METHOD z2ui5_if_mob_step_logic~step_on_token.

    DATA(lv_value) = condense( is_token-value ).
    result-status = z2ui5_if_mob_types=>c_step_status-error.
    IF lv_value IS INITIAL.
      result-message = `Nothing was entered`.
      RETURN.
    ENDIF.
    IF is_yes( lv_value ) = abap_true.
      result-status = z2ui5_if_mob_types=>c_step_status-done.
      result-value  = `OK`.
      RETURN.
    ENDIF.
    DATA(lv_upper) = to_upper( lv_value ).
    IF lv_upper = `N` OR lv_upper = `NO`.
      result-message = `Describe in a few words what is wrong`.
      RETURN.
    ENDIF.
    result-status = z2ui5_if_mob_types=>c_step_status-done.
    result-value  = substring( val = lv_value
                               len = nmin( val1 = strlen( lv_value )
                                           val2 = 132 ) ).

  ENDMETHOD.

  METHOD z2ui5_if_mob_process~post.

    DATA lt_answer TYPE zcerp_if_ewm_mob_chk_backend=>ty_t_answer.

    IF is_context-resource IS INITIAL.
      RAISE EXCEPTION TYPE z2ui5_cx_mob_error
        EXPORTING
          text = `No resource - nothing saved`.
    ENDIF.
    DATA(lt_question) = questions( is_context ).
    LOOP AT lt_question INTO DATA(lv_question).
      DATA(lv_number) = sy-tabix.
      READ TABLE is_context-t_value INTO DATA(ls_value) WITH KEY object = step_of( lv_number ).
      IF sy-subrc <> 0 OR ls_value-value IS INITIAL.
        RAISE EXCEPTION TYPE z2ui5_cx_mob_error
          EXPORTING
            text = |Question { lv_number } is not answered - nothing saved|.
      ENDIF.
      DATA(lv_ok) = xsdbool( ls_value-value = `OK` ).
      INSERT VALUE #( question_no = lv_number
                      question    = lv_question
                      is_ok       = lv_ok
                      defect      = COND #( WHEN lv_ok = abap_false THEN ls_value-value ) ) INTO TABLE lt_answer.
    ENDLOOP.
    DATA(lv_defects) = REDUCE i( INIT n = 0 FOR ls_answer IN lt_answer WHERE ( is_ok = abap_false ) NEXT n = n + 1 ).

    DATA(ls_save) = mo_backend->save( iv_warehouse     = is_context-warehouse
                                      iv_resource      = is_context-resource
                                      iv_resource_type = ms_buffer-resource_type
                                      iv_check_id      = is_context-attempt_id
                                      it_answer        = lt_answer ).
    result-is_error  = ls_save-is_error.
    result-t_message = ls_save-t_message.
    IF ls_save-is_error = abap_true.
      RETURN.
    ENDIF.

    result-t_display = VALUE #( FOR ls_line IN lt_answer
                                ( group = |Resource { is_context-resource }|
                                  label = ls_line-question
                                  value = COND #( WHEN ls_line-is_ok = abap_true THEN `OK` ELSE ls_line-defect ) ) ).

    IF ls_save-is_known = abap_true.
      INSERT |The check of resource { is_context-resource } is saved already - nothing saved again| INTO TABLE result-t_message.
      RETURN.
    ENDIF.

    IF lv_defects = 0.
      INSERT |Resource { is_context-resource } checked - all { lines( lt_answer ) } points OK| INTO TABLE result-t_message.
      RETURN.
    ENDIF.

    " a defect: no work for the resource until it is repaired
    LOOP AT lt_answer INTO DATA(ls_defect) WHERE is_ok = abap_false.
      INSERT |Defect: { ls_defect-question } - { ls_defect-defect }| INTO TABLE result-t_message.
    ENDLOOP.
    DATA(ls_off) = mo_backend->log_off( iv_warehouse = is_context-warehouse
                                        iv_resource  = is_context-resource ).
    INSERT LINES OF ls_off-t_message INTO TABLE result-t_message.
    IF ls_off-is_error = abap_true.
      result-is_error = abap_true.
      INSERT |{ lv_defects } defect(s) saved, but resource { is_context-resource } could not be logged off - | &&
             |do not drive it, tell the supervisor| INTO TABLE result-t_message.
      RETURN.
    ENDIF.
    INSERT |{ lv_defects } defect(s): resource { is_context-resource } is logged off - do not drive it, tell the supervisor|
           INTO TABLE result-t_message.

  ENDMETHOD.

  METHOD questions.

    IF ms_buffer-warehouse = is_context-warehouse AND ms_buffer-resource = is_context-resource
        AND ms_buffer-t_question IS NOT INITIAL.
      result = ms_buffer-t_question.
      RETURN.
    ENDIF.
    ms_buffer = VALUE #( warehouse = is_context-warehouse
                         resource  = is_context-resource ).
    IF is_context-resource IS NOT INITIAL.
      ms_buffer-resource_type = mo_backend->read_resource_type( iv_warehouse = is_context-warehouse
                                                                iv_resource  = is_context-resource ).
      ms_buffer-t_question = mo_backend->read_questions( iv_warehouse     = is_context-warehouse
                                                         iv_resource_type = ms_buffer-resource_type ).
    ENDIF.
    IF ms_buffer-t_question IS INITIAL.
      ms_buffer-t_question = default_questions( ).
    ENDIF.
    DELETE ms_buffer-t_question FROM c_max_questions + 1.
    result = ms_buffer-t_question.

  ENDMETHOD.

  METHOD number_of.

    DATA(lv_digits) = substring_after( val = iv_step
                                       sub = c_step_prefix ).
    IF lv_digits CO `0123456789` AND lv_digits IS NOT INITIAL.
      result = lv_digits.
    ENDIF.

  ENDMETHOD.

  METHOD step_of.

    DATA lv_number TYPE n LENGTH 2.

    lv_number = iv_number.
    result = |{ c_step_prefix }{ lv_number }|.

  ENDMETHOD.

  METHOD is_yes.

    DATA(lv_upper) = to_upper( iv_value ).
    result = xsdbool( lv_upper = `Y` OR lv_upper = `YES` OR lv_upper = `OK` ).

  ENDMETHOD.

ENDCLASS.
