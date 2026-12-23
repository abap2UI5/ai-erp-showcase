"! The controller of a process: knows which step is next, hands the tokens
"! of a scan to the steps and keeps the progress in the work context. It
"! holds no state of its own between two calls - everything is in the
"! context the caller hands in, so the caller may create it anew on every
"! roundtrip. It reads nothing from the backend and it never posts: when
"! nothing is open it says so, and the caller posts.
"!
"! A work of several items - a goods movement of three materials - marks
"! the steps that are scanned per item (ty_s_step_info-item). Once every
"! item step is done the flow keeps their values as one item
"! (ty_s_context-t_item) and opens them again; the work is complete between
"! two items, as soon as there is one.
CLASS z2ui5_cl_mob_flow DEFINITION
  PUBLIC
  FINAL
  CREATE PUBLIC.

  PUBLIC SECTION.

    "! @parameter io_process  | the process whose steps are worked through
    "! @parameter is_profile  | the verification profile of the warehouse
    "!                          and warehouse process type
    "! @parameter io_exit     | the customer exit - not supplied:
    "!                          z2ui5_cl_mob_exit=>get_instance( )
    "! @raising z2ui5_cx_mob_error | the customer exit cannot be used
    METHODS constructor
      IMPORTING
        io_process TYPE REF TO z2ui5_if_mob_process
        is_profile TYPE z2ui5_if_mob_types=>ty_s_profile
        io_exit    TYPE REF TO z2ui5_cl_mob_exit OPTIONAL
      RAISING
        z2ui5_cx_mob_error.

    "! Begins a new piece of work: progress, collected values, items and an
    "! open question are dropped, a new attempt id is drawn and the process
    "! fetches its work. When the process raises, the context is unchanged.
    "! @parameter cs_context  | warehouse and resource are given
    "! @raising z2ui5_cx_mob_error | the process found no work
    METHODS start
      CHANGING
        cs_context TYPE z2ui5_if_mob_types=>ty_s_context
      RAISING
        z2ui5_cx_mob_error.

    "! The step whose turn it is: the first one that is needed, to be
    "! verified by the profile and not done.
    "! @parameter result | initial when nothing is open
    METHODS current_step
      IMPORTING
        is_context    TYPE z2ui5_if_mob_types=>ty_s_context
      RETURNING
        VALUE(result) TYPE z2ui5_if_mob_types=>ty_s_step_info
      RAISING
        z2ui5_cx_mob_error.

    "! The token kinds a scan may hold now: those of the current step and
    "! of every open step the profile allows to scan ahead. What the
    "! classifier is handed, so the warehouse is asked for nothing else.
    "! @parameter result | each kind once; empty when nothing is open
    METHODS expected_kinds
      IMPORTING
        is_context    TYPE z2ui5_if_mob_types=>ty_s_context
      RETURNING
        VALUE(result) TYPE z2ui5_if_mob_types=>ty_t_kind
      RAISING
        z2ui5_cx_mob_error.

    "! Whether nothing is open and nothing is asked - the caller may post.
    "! With item steps: every other step is done, at least one item is
    "! finished and none is begun.
    METHODS is_complete
      IMPORTING
        is_context    TYPE z2ui5_if_mob_types=>ty_s_context
      RETURNING
        VALUE(result) TYPE abap_bool
      RAISING
        z2ui5_cx_mob_error.

    "! Hands the token candidates of ONE scan to the steps. Guarantees:
    "! <ul>
    "! <li>the current step is offered every token first; a later step
    "! only when the profile allows to scan it ahead</li>
    "! <li>one scan may fulfil several steps: after every token that was
    "! taken the current step is determined anew, whatever the order of
    "! the elements in the label</li>
    "! <li>the item step that completes an item closes it: the values of
    "! the item steps move to ty_s_context-t_item and the item steps are
    "! open again</li>
    "! <li>of the candidates of one element at most one is used; an
    "! element no step takes is ignored as long as another one was taken</li>
    "! <li>REJECTED - no token taken, a step refused one, a question is
    "! still open, or the customer exit said no - leaves the context
    "! exactly as it was, and the message says what is expected</li>
    "! <li>the customer exit is called once for every scan that is not
    "! rejected, before the context is changed</li>
    "! <li>nothing is posted and nothing is read from the backend</li>
    "! </ul>
    "! @parameter it_token    | the result of z2ui5_cl_mob_scan_classify->classify
    "! @parameter cs_context  | the work so far; changed only when the
    "!                          result is not REJECTED
    "! @raising z2ui5_cx_mob_error | a step failed technically - the context is
    "!                          unchanged
    METHODS scan
      IMPORTING
        it_token      TYPE z2ui5_if_mob_types=>ty_t_token
      CHANGING
        cs_context    TYPE z2ui5_if_mob_types=>ty_s_context
      RETURNING
        VALUE(result) TYPE z2ui5_if_mob_types=>ty_s_flow_result
      RAISING
        z2ui5_cx_mob_error.

    "! Answers the question of the last scan: the step that asked gets the
    "! same token again, with the answer. The question is closed whatever
    "! the step makes of it, unless the customer exit rejects the result.
    "! @parameter iv_confirmed | abap_true: yes
    "! @parameter cs_context   | the work so far
    "! @parameter result       | REJECTED when no question is open or the
    "!                           step refuses the token after the answer
    "! @raising z2ui5_cx_mob_error  | a step failed technically, or the step
    "!                           that asked is no longer open
    METHODS answer
      IMPORTING
        iv_confirmed  TYPE abap_bool
      CHANGING
        cs_context    TYPE z2ui5_if_mob_types=>ty_s_context
      RETURNING
        VALUE(result) TYPE z2ui5_if_mob_types=>ty_s_flow_result
      RAISING
        z2ui5_cx_mob_error.

    "! The steps of the work as the process screen lists them, in the order
    "! of the process: done (with the value taken), the current one, and
    "! the open ones. A step that is not needed or not to be verified is
    "! left out; the item steps stand for the item that is being collected.
    "! @parameter is_context | the work so far
    METHODS step_states
      IMPORTING
        is_context    TYPE z2ui5_if_mob_types=>ty_s_context
      RETURNING
        VALUE(result) TYPE z2ui5_if_mob_types=>ty_t_step_state
      RAISING
        z2ui5_cx_mob_error.

    "! The value the current step expects, where the step says so
    "! (z2ui5_if_mob_step_proposal) - what the screen shows before the scan.
    "! @parameter is_context | the work so far
    "! @parameter result     | initial: nothing open, a step that proposes
    "!                         nothing, or one that does not say
    METHODS current_proposal
      IMPORTING
        is_context    TYPE z2ui5_if_mob_types=>ty_s_context
      RETURNING
        VALUE(result) TYPE z2ui5_if_mob_types=>ty_s_value
      RAISING
        z2ui5_cx_mob_error.

    "! What a step collects, readable: its label, else the name of a known
    "! object (`Destination bin`), else the object of its instruction
    "! (`Scan the receiving storage location` - `Receiving storage
    "! location`). Never initial, never a technical id.
    CLASS-METHODS label_of
      IMPORTING
        is_info       TYPE z2ui5_if_mob_types=>ty_s_step_info
      RETURNING
        VALUE(result) TYPE string.

    "! What a value of a kind is, for a sentence: `a bin`, `a handling
    "! unit` - initial for a kind the framework does not know
    CLASS-METHODS kind_text
      IMPORTING
        iv_kind       TYPE clike
      RETURNING
        VALUE(result) TYPE string.

  PROTECTED SECTION.
  PRIVATE SECTION.

    TYPES:
      " a step that is needed and not done
      BEGIN OF ty_s_open,
        step     TYPE REF TO z2ui5_if_mob_step,
        s_info   TYPE z2ui5_if_mob_types=>ty_s_step_info,
        s_object TYPE z2ui5_if_mob_types=>ty_s_profile_object,
        " may take a token now: the current step, or one to scan ahead
        takes    TYPE abap_bool,
      END OF ty_s_open.
    TYPES ty_t_open TYPE STANDARD TABLE OF ty_s_open WITH EMPTY KEY.

    DATA mt_step    TYPE z2ui5_if_mob_process=>ty_t_step.
    DATA mo_process TYPE REF TO z2ui5_if_mob_process.
    DATA ms_profile TYPE z2ui5_if_mob_types=>ty_s_profile.
    DATA mo_exit    TYPE REF TO z2ui5_cl_mob_exit.

    " the open steps in the order of the process - the first is the
    " current step
    METHODS open_steps
      IMPORTING
        is_context    TYPE z2ui5_if_mob_types=>ty_s_context
      RETURNING
        VALUE(result) TYPE ty_t_open
      RAISING
        z2ui5_cx_mob_error.

    " one token to one step, and what the step answered into the context
    METHODS hand_over
      IMPORTING
        is_open       TYPE ty_s_open
        is_token      TYPE z2ui5_if_mob_types=>ty_s_token
        iv_answer     TYPE string OPTIONAL
      CHANGING
        cs_context    TYPE z2ui5_if_mob_types=>ty_s_context
      RETURNING
        VALUE(result) TYPE z2ui5_if_mob_types=>ty_s_step_result
      RAISING
        z2ui5_cx_mob_error.

    " keeps the values of the item steps as one item once none of them is
    " open, and opens them again
    METHODS item_close
      CHANGING
        cs_context TYPE z2ui5_if_mob_types=>ty_s_context
      RAISING
        z2ui5_cx_mob_error.

    " whether the caller may post: it_open are the open steps of is_context
    METHODS nothing_missing
      IMPORTING
        is_context    TYPE z2ui5_if_mob_types=>ty_s_context
        it_open       TYPE ty_t_open
      RETURNING
        VALUE(result) TYPE abap_bool
      RAISING
        z2ui5_cx_mob_error.

    " asks the customer exit and, unless it rejects, makes the working
    " copy the context
    METHODS finish
      IMPORTING
        it_token      TYPE z2ui5_if_mob_types=>ty_t_token
        is_work       TYPE z2ui5_if_mob_types=>ty_s_context
        " what the steps said about the values they took
        iv_note       TYPE string OPTIONAL
        " the values the steps took
        iv_taken      TYPE string OPTIONAL
      CHANGING
        cs_context    TYPE z2ui5_if_mob_types=>ty_s_context
      RETURNING
        VALUE(result) TYPE z2ui5_if_mob_types=>ty_s_flow_result
      RAISING
        z2ui5_cx_mob_error.

    " why nothing of a scan was taken, and what is expected instead
    METHODS refusal
      IMPORTING
        it_token      TYPE z2ui5_if_mob_types=>ty_t_token
        it_open       TYPE ty_t_open
      RETURNING
        VALUE(result) TYPE string.

    " what a step expects, for a sentence: `a destination bin`
    CLASS-METHODS expected_text
      IMPORTING
        is_info       TYPE z2ui5_if_mob_types=>ty_s_step_info
      RETURNING
        VALUE(result) TYPE string.

    " `a` or `an` before the text
    CLASS-METHODS with_article
      IMPORTING
        iv_text       TYPE string
      RETURNING
        VALUE(result) TYPE string.

    " what a token is, for a sentence: the text of its kind, or the label
    " of an open step that takes a kind of the process itself
    METHODS token_text
      IMPORTING
        is_token      TYPE z2ui5_if_mob_types=>ty_s_token
        it_open       TYPE ty_t_open
      RETURNING
        VALUE(result) TYPE string.

    " a value as the screen shows it: with its unit
    CLASS-METHODS value_text
      IMPORTING
        iv_value      TYPE string
        iv_unit       TYPE string
      RETURNING
        VALUE(result) TYPE string.

ENDCLASS.


CLASS z2ui5_cl_mob_flow IMPLEMENTATION.

  METHOD constructor.

    mo_process = io_process.
    mt_step    = io_process->get_steps( ).
    ms_profile = is_profile.
    mo_exit    = io_exit.
    IF mo_exit IS NOT BOUND.
      mo_exit = z2ui5_cl_mob_exit=>get_instance( ).
    ENDIF.

  ENDMETHOD.

  METHOD start.

    DATA(ls_work) = cs_context.
    CLEAR: ls_work-t_step, ls_work-t_value, ls_work-t_item, ls_work-s_pending,
           ls_work-warehouse_order, ls_work-warehouse_task, ls_work-process_type.
    ls_work-attempt_id = zabaputil_cl_util_util_context=>uuid_get_c32( ).
    mo_process->fetch_work( CHANGING cs_context = ls_work ).
    cs_context = ls_work.

  ENDMETHOD.

  METHOD open_steps.

    LOOP AT mt_step INTO DATA(lo_step).

      DATA(ls_open) = VALUE ty_s_open( step   = lo_step
                                       s_info = lo_step->describe( is_context ) ).
      IF line_exists( is_context-t_step[ step = ls_open-s_info-id
                                         done = abap_true ] ).
        CONTINUE.
      ENDIF.

      " an object without a row in the profile is verified and fixed: a
      " missing setting must not switch a check off
      ls_open-s_object = VALUE #( ms_profile-t_object[ object = ls_open-s_info-object ]
                                  DEFAULT VALUE #( object = ls_open-s_info-object
                                                   verify = abap_true ) ).
      IF ls_open-s_info-object IS NOT INITIAL AND ls_open-s_object-verify = abap_false.
        CONTINUE.
      ENDIF.
      IF lo_step->is_needed( is_context ) = abap_false.
        CONTINUE.
      ENDIF.

      ls_open-takes = xsdbool( result IS INITIAL
                            OR line_exists( ms_profile-t_step[ step  = ls_open-s_info-id
                                                               ahead = abap_true ] ) ).
      INSERT ls_open INTO TABLE result.

    ENDLOOP.

  ENDMETHOD.

  METHOD current_step.

    DATA(lt_open) = open_steps( is_context ).
    result = VALUE #( lt_open[ 1 ]-s_info OPTIONAL ).

  ENDMETHOD.

  METHOD expected_kinds.

    LOOP AT open_steps( is_context ) INTO DATA(ls_open) WHERE takes = abap_true.
      LOOP AT ls_open-s_info-t_kind INTO DATA(lv_kind).
        IF NOT line_exists( result[ table_line = lv_kind ] ).
          INSERT lv_kind INTO TABLE result.
        ENDIF.
      ENDLOOP.
    ENDLOOP.

  ENDMETHOD.

  METHOD is_complete.

    IF is_context-s_pending-step IS NOT INITIAL.
      RETURN.
    ENDIF.
    result = nothing_missing( is_context = is_context
                              it_open    = open_steps( is_context ) ).

  ENDMETHOD.

  METHOD nothing_missing.

    LOOP AT it_open TRANSPORTING NO FIELDS WHERE s_info-item = abap_false.
      RETURN.
    ENDLOOP.
    IF it_open IS INITIAL.
      result = abap_true.
      RETURN.
    ENDIF.

    " only item steps are open: complete between two items
    IF is_context-t_item IS INITIAL.
      RETURN.
    ENDIF.
    LOOP AT mt_step INTO DATA(lo_step).
      DATA(ls_info) = lo_step->describe( is_context ).
      IF ls_info-item = abap_true AND line_exists( is_context-t_step[ step = ls_info-id
                                                                      done = abap_true ] ).
        " an item is begun
        RETURN.
      ENDIF.
    ENDLOOP.
    result = abap_true.

  ENDMETHOD.

  METHOD item_close.

    DATA lt_done TYPE STANDARD TABLE OF z2ui5_if_mob_types=>ty_s_step_info WITH EMPTY KEY.

    LOOP AT mt_step INTO DATA(lo_step).
      DATA(ls_info) = lo_step->describe( cs_context ).
      IF ls_info-item = abap_true AND line_exists( cs_context-t_step[ step = ls_info-id
                                                                      done = abap_true ] ).
        INSERT ls_info INTO TABLE lt_done.
      ENDIF.
    ENDLOOP.
    IF lt_done IS INITIAL.
      RETURN.
    ENDIF.
    LOOP AT open_steps( cs_context ) TRANSPORTING NO FIELDS WHERE s_info-item = abap_true.
      " the item waits for more
      RETURN.
    ENDLOOP.

    DATA(ls_item) = VALUE z2ui5_if_mob_types=>ty_s_item( item = lines( cs_context-t_item ) + 1 ).
    LOOP AT lt_done INTO ls_info.
      LOOP AT cs_context-t_value INTO DATA(ls_value) WHERE object = ls_info-object.
        INSERT ls_value INTO TABLE ls_item-t_value.
      ENDLOOP.
      DELETE cs_context-t_value WHERE object = ls_info-object.
      DELETE cs_context-t_step WHERE step = ls_info-id.
    ENDLOOP.
    INSERT ls_item INTO TABLE cs_context-t_item.

  ENDMETHOD.

  METHOD scan.

    DATA lv_taken    TYPE abap_bool.
    DATA lv_progress TYPE abap_bool.
    DATA lv_note     TYPE string.
    DATA lt_taken    TYPE string_table.

    result-status = z2ui5_if_mob_types=>c_flow_status-rejected.

    IF cs_context-s_pending-step IS NOT INITIAL.
      result-s_question = cs_context-s_pending-s_question.
      result-message    = |Answer the question first: { cs_context-s_pending-s_question-text }|.
      RETURN.
    ENDIF.

    " everything happens on a copy: a rejected scan leaves no trace
    DATA(ls_work) = cs_context.
    DATA(lt_todo) = it_token.
    DATA(lt_open) = open_steps( ls_work ).
    result-s_step = VALUE #( lt_open[ 1 ]-s_info OPTIONAL ).

    IF lt_open IS INITIAL.
      result-complete = abap_true.
      result-message  = `All steps are done - nothing is left to scan`.
      RETURN.
    ENDIF.
    IF it_token IS INITIAL.
      result-message = |Nothing was scanned - { expected_text( result-s_step ) } is expected|.
      RETURN.
    ENDIF.

    DO.
      lv_progress = abap_false.

      LOOP AT lt_open INTO DATA(ls_open) WHERE takes = abap_true.
        LOOP AT lt_todo INTO DATA(ls_token).
          IF NOT line_exists( ls_open-s_info-t_kind[ table_line = ls_token-kind ] ).
            CONTINUE.
          ENDIF.

          DATA(ls_step) = hand_over( EXPORTING is_open    = ls_open
                                               is_token   = ls_token
                                     CHANGING  cs_context = ls_work ).
          IF ls_step-status = z2ui5_if_mob_types=>c_step_status-error.
            " a step that is asked and says no settles the whole scan: a
            " label with a wrong product is not half right
            result-message = ls_step-message.
            IF result-message IS INITIAL.
              result-message = |{ ls_token-value } was refused - { expected_text( ls_open-s_info ) } is expected|.
            ENDIF.
            RETURN.
          ENDIF.

          IF ls_step-message IS NOT INITIAL.
            lv_note = ls_step-message.
          ENDIF.
          IF ls_step-status <> z2ui5_if_mob_types=>c_step_status-question.
            INSERT COND #( WHEN ls_step-value IS NOT INITIAL
                           THEN value_text( iv_value = ls_step-value
                                            iv_unit  = ls_step-unit )
                           ELSE value_text( iv_value = ls_token-value
                                            iv_unit  = ls_token-unit ) ) INTO TABLE lt_taken.
          ENDIF.
          IF ls_step-status = z2ui5_if_mob_types=>c_step_status-done.
            item_close( CHANGING cs_context = ls_work ).
          ENDIF.

          " the other readings of the same element are off the table
          DELETE lt_todo WHERE element = ls_token-element.
          lv_taken    = abap_true.
          lv_progress = abap_true.
          EXIT.
        ENDLOOP.
        IF lv_progress = abap_true.
          EXIT.
        ENDIF.
      ENDLOOP.

      IF lv_progress = abap_false OR lt_todo IS INITIAL OR ls_work-s_pending-step IS NOT INITIAL.
        EXIT.
      ENDIF.
      " a step is done: which step is current, and which steps are
      " needed at all, may have changed
      lt_open = open_steps( ls_work ).
    ENDDO.

    IF lv_taken = abap_false.
      result-message = refusal( it_token = it_token
                                it_open  = lt_open ).
      RETURN.
    ENDIF.

    result = finish( EXPORTING it_token   = it_token
                               is_work    = ls_work
                               iv_note    = lv_note
                               iv_taken   = concat_lines_of( table = lt_taken
                                                             sep   = ` / ` )
                     CHANGING  cs_context = cs_context ).

  ENDMETHOD.

  METHOD answer.

    result-status = z2ui5_if_mob_types=>c_flow_status-rejected.

    DATA(ls_pending) = cs_context-s_pending.
    IF ls_pending-step IS INITIAL.
      result-s_step  = current_step( cs_context ).
      result-message = `There is no open question`.
      RETURN.
    ENDIF.

    DATA(ls_work) = cs_context.
    CLEAR ls_work-s_pending.

    DATA(lt_open) = open_steps( ls_work ).
    LOOP AT lt_open INTO DATA(ls_open) WHERE s_info-id = ls_pending-step.
      EXIT.
    ENDLOOP.
    IF sy-subrc <> 0.
      RAISE EXCEPTION TYPE z2ui5_cx_mob_error
        EXPORTING
          text = |Step { ls_pending-step } asked a question and is no longer open|.
    ENDIF.

    DATA(ls_step) = hand_over( EXPORTING is_open    = ls_open
                                         is_token   = ls_pending-s_token
                                         iv_answer  = COND #( WHEN iv_confirmed = abap_true
                                                              THEN z2ui5_if_mob_types=>c_answer-yes
                                                              ELSE z2ui5_if_mob_types=>c_answer-no )
                               CHANGING  cs_context = ls_work ).
    IF ls_step-status = z2ui5_if_mob_types=>c_step_status-error.
      " the answer was given and the token is refused: the question is
      " closed, everything else stays
      CLEAR cs_context-s_pending.
      result-s_step  = current_step( cs_context ).
      result-message = ls_step-message.
      RETURN.
    ENDIF.

    IF ls_step-status = z2ui5_if_mob_types=>c_step_status-done.
      item_close( CHANGING cs_context = ls_work ).
    ENDIF.

    result = finish( EXPORTING it_token   = VALUE #( ( ls_pending-s_token ) )
                               is_work    = ls_work
                               iv_note    = ls_step-message
                               iv_taken   = COND #( WHEN ls_step-value IS NOT INITIAL
                                                    THEN value_text( iv_value = ls_step-value
                                                                     iv_unit  = ls_step-unit )
                                                    ELSE value_text( iv_value = ls_pending-s_token-value
                                                                     iv_unit  = ls_pending-s_token-unit ) )
                     CHANGING  cs_context = cs_context ).

  ENDMETHOD.

  METHOD hand_over.

    result = is_open-step->on_token( is_token   = is_token
                                     is_object  = is_open-s_object
                                     iv_answer  = iv_answer
                                     is_context = cs_context ).

    IF result-status = z2ui5_if_mob_types=>c_step_status-error.
      " the caller rejects; nothing to record
      RETURN.
    ENDIF.

    CASE result-status.

      WHEN z2ui5_if_mob_types=>c_step_status-done OR z2ui5_if_mob_types=>c_step_status-stay.

        IF result-status = z2ui5_if_mob_types=>c_step_status-done.
          DELETE cs_context-t_step WHERE step = is_open-s_info-id.
          INSERT VALUE #( step = is_open-s_info-id
                          done = abap_true ) INTO TABLE cs_context-t_step.
        ENDIF.

        " the value of the object: a finished step always leaves one, a
        " step that waits for more only when it names one itself
        IF is_open-s_info-object IS INITIAL
            OR ( result-status = z2ui5_if_mob_types=>c_step_status-stay AND result-value IS INITIAL ).
          RETURN.
        ENDIF.
        DATA(ls_value) = VALUE z2ui5_if_mob_types=>ty_s_value( object = is_open-s_info-object
                                                                  value  = is_token-value
                                                                  unit   = is_token-unit ).
        IF result-value IS NOT INITIAL.
          ls_value-value = result-value.
          ls_value-unit  = result-unit.
        ENDIF.
        DELETE cs_context-t_value WHERE object = ls_value-object.
        INSERT ls_value INTO TABLE cs_context-t_value.

      WHEN z2ui5_if_mob_types=>c_step_status-question.

        cs_context-s_pending = VALUE #( step       = is_open-s_info-id
                                        s_token    = is_token
                                        s_question = result-s_question ).

      WHEN OTHERS.

        RAISE EXCEPTION TYPE z2ui5_cx_mob_error
          EXPORTING
            text = |Step { is_open-s_info-id } answered with the unknown status { result-status }|.

    ENDCASE.

  ENDMETHOD.

  METHOD finish.

    DATA ls_change TYPE z2ui5_if_mob_types=>ty_s_exit_scan.

    mo_exit->after_scan( EXPORTING is_context = is_work
                                   it_token   = it_token
                         CHANGING  cs_change  = ls_change ).
    IF ls_change-reject = abap_true.
      result-status  = z2ui5_if_mob_types=>c_flow_status-rejected.
      result-s_step  = current_step( cs_context ).
      result-message = ls_change-message.
      IF result-message IS INITIAL.
        result-message = `The scan was rejected by the customer exit`.
      ENDIF.
      RETURN.
    ENDIF.

    cs_context = is_work.

    DATA(lt_open) = open_steps( cs_context ).
    result-s_step = VALUE #( lt_open[ 1 ]-s_info OPTIONAL ).

    IF cs_context-s_pending-step IS NOT INITIAL.
      result-status     = z2ui5_if_mob_types=>c_flow_status-question.
      result-s_question = cs_context-s_pending-s_question.
      result-message    = result-s_question-text.
    ELSEIF lt_open IS INITIAL.
      result-status   = z2ui5_if_mob_types=>c_flow_status-accepted.
      result-complete = abap_true.
      result-message  = `All steps are done - ready to post`.
    ELSEIF nothing_missing( is_context = cs_context
                            it_open    = lt_open ) = abap_true.
      " between two items
      result-status   = z2ui5_if_mob_types=>c_flow_status-accepted.
      result-complete = abap_true.
      result-message  = |Item { lines( cs_context-t_item ) } taken. { result-s_step-instruction } - or post|.
    ELSE.
      result-status  = z2ui5_if_mob_types=>c_flow_status-accepted.
      result-message = result-s_step-instruction.
    ENDIF.
    IF iv_note IS NOT INITIAL AND result-status = z2ui5_if_mob_types=>c_flow_status-accepted.
      result-message = |{ iv_note } - { result-message }|.
    ENDIF.
    IF result-status = z2ui5_if_mob_types=>c_flow_status-accepted.
      result-note  = iv_note.
      result-taken = iv_taken.
    ENDIF.

    IF ls_change-message IS NOT INITIAL.
      result-message = ls_change-message.
    ENDIF.

  ENDMETHOD.

  METHOD refusal.

    DATA(lv_expected) = expected_text( VALUE #( it_open[ 1 ]-s_info OPTIONAL ) ).

    " a value the warehouse does not know at all
    DATA(ls_token) = VALUE #( it_token[ 1 ] OPTIONAL ).
    LOOP AT it_token INTO DATA(ls_known) WHERE kind <> z2ui5_if_mob_types=>c_kind-unknown.
      EXIT.
    ENDLOOP.
    IF sy-subrc <> 0.
      result = |{ ls_token-value } is not known - { lv_expected } is expected|.
      RETURN.
    ENDIF.

    " a value for a later step that may not be scanned ahead
    LOOP AT it_open INTO DATA(ls_open) WHERE takes = abap_false.
      LOOP AT it_token INTO ls_token.
        IF line_exists( ls_open-s_info-t_kind[ table_line = ls_token-kind ] ).
          result = |{ ls_token-value } is { token_text( is_token = ls_token
                                                         it_open  = it_open ) } - not yet, { lv_expected } is expected first|.
          RETURN.
        ENDIF.
      ENDLOOP.
    ENDLOOP.

    " a value of a kind no open step takes: a bin where a handling unit is
    " asked for
    result = |{ ls_known-value } is { token_text( is_token = ls_known
                                                  it_open  = it_open ) } - { lv_expected } is expected|.

  ENDMETHOD.

  METHOD token_text.

    result = kind_text( is_token-kind ).
    IF result IS NOT INITIAL.
      RETURN.
    ENDIF.
    " a kind of the process itself: the step that takes it names it
    LOOP AT it_open INTO DATA(ls_open).
      IF line_exists( ls_open-s_info-t_kind[ table_line = is_token-kind ] ).
        result = expected_text( ls_open-s_info ).
        RETURN.
      ENDIF.
    ENDLOOP.
    result = with_article( to_lower( is_token-kind ) ).

  ENDMETHOD.

  METHOD kind_text.

    result = SWITCH #( iv_kind
                       WHEN z2ui5_if_mob_types=>c_kind-bin      THEN `a bin`
                       WHEN z2ui5_if_mob_types=>c_kind-hu       THEN `a handling unit`
                       WHEN z2ui5_if_mob_types=>c_kind-product  THEN `a product`
                       WHEN z2ui5_if_mob_types=>c_kind-batch    THEN `a batch`
                       WHEN z2ui5_if_mob_types=>c_kind-quantity THEN `a quantity`
                       WHEN z2ui5_if_mob_types=>c_kind-serial   THEN `a serial number`
                       WHEN z2ui5_if_mob_types=>c_kind-account  THEN `an account assignment`
                       WHEN z2ui5_if_mob_types=>c_kind-document THEN `a document` ).

  ENDMETHOD.

  METHOD expected_text.

    IF is_info IS INITIAL.
      result = `nothing more`.
      RETURN.
    ENDIF.
    DATA(lv_label) = label_of( is_info ).
    " lower case at the start only: an abbreviation in it stays as it is
    result = with_article( to_lower( lv_label(1) ) && substring( val = lv_label
                                                              off = 1 ) ).

  ENDMETHOD.

  METHOD with_article.

    IF iv_text IS INITIAL.
      RETURN.
    ENDIF.
    result = COND #( WHEN to_lower( iv_text(1) ) CA `aeiou`
                     THEN |an { iv_text }|
                     ELSE |a { iv_text }| ).

  ENDMETHOD.

  METHOD label_of.

    result = condense( is_info-label ).
    IF result IS NOT INITIAL.
      RETURN.
    ENDIF.

    result = SWITCH #( is_info-object
                       WHEN z2ui5_if_mob_types=>c_object-product    THEN `Product`
                       WHEN z2ui5_if_mob_types=>c_object-batch      THEN `Batch`
                       WHEN z2ui5_if_mob_types=>c_object-serial     THEN `Serial number`
                       WHEN z2ui5_if_mob_types=>c_object-source_bin THEN `Source bin`
                       WHEN z2ui5_if_mob_types=>c_object-dest_bin   THEN `Destination bin`
                       WHEN z2ui5_if_mob_types=>c_object-source_hu  THEN `Handling unit`
                       WHEN z2ui5_if_mob_types=>c_object-dest_hu    THEN `Destination handling unit`
                       WHEN z2ui5_if_mob_types=>c_object-quantity   THEN `Quantity`
                       WHEN z2ui5_if_mob_types=>c_object-account    THEN `Account assignment`
                       WHEN z2ui5_if_mob_types=>c_object-document   THEN `Document` ).
    IF result IS NOT INITIAL.
      RETURN.
    ENDIF.

    " the object of the instruction, without a proposed value (&1)
    result = is_info-instruction.
    DATA(lv_value_at) = find( val = result
                              sub = `&1` ).
    IF lv_value_at >= 0.
      result = substring( val = result
                          len = lv_value_at ).
    ENDIF.
    result = condense( result ).
    DATA(lt_verb) = VALUE string_table( ( `scan the ` ) ( `scan an ` ) ( `scan a ` ) ( `enter the ` )
                                        ( `enter an ` ) ( `enter a ` ) ( `scan ` ) ( `enter ` ) ).
    LOOP AT lt_verb INTO DATA(lv_verb).
      IF strlen( result ) > strlen( lv_verb )
          AND to_lower( substring( val = result
                                   len = strlen( lv_verb ) ) ) = lv_verb.
        result = substring( val = result
                            off = strlen( lv_verb ) ).
        EXIT.
      ENDIF.
    ENDLOOP.
    IF result IS INITIAL.
      result = `Value`.
      RETURN.
    ENDIF.
    result = to_upper( result(1) ) && substring( val = result
                                                 off = 1 ).

  ENDMETHOD.

  METHOD value_text.

    result = condense( |{ iv_value } { iv_unit }| ).

  ENDMETHOD.

  METHOD step_states.

    DATA lv_current TYPE abap_bool.

    LOOP AT mt_step INTO DATA(lo_step).

      DATA(ls_info) = lo_step->describe( is_context ).
      DATA(ls_object) = VALUE #( ms_profile-t_object[ object = ls_info-object ]
                                 DEFAULT VALUE #( object = ls_info-object
                                                  verify = abap_true ) ).
      IF ls_info-object IS NOT INITIAL AND ls_object-verify = abap_false.
        CONTINUE.
      ENDIF.

      DATA(ls_state) = VALUE z2ui5_if_mob_types=>ty_s_step_state( id     = ls_info-id
                                                                  label  = label_of( ls_info )
                                                                  object = ls_info-object
                                                                  item   = ls_info-item ).
      IF line_exists( is_context-t_step[ step = ls_info-id
                                         done = abap_true ] ).
        ls_state-state = z2ui5_if_mob_types=>c_step_state-done.
        DATA(ls_value) = VALUE #( is_context-t_value[ object = ls_info-object ] OPTIONAL ).
        ls_state-value = value_text( iv_value = ls_value-value
                                     iv_unit  = ls_value-unit ).
      ELSEIF lo_step->is_needed( is_context ) = abap_false.
        CONTINUE.
      ELSEIF lv_current = abap_false.
        ls_state-state = z2ui5_if_mob_types=>c_step_state-current.
        lv_current     = abap_true.
      ELSE.
        ls_state-state = z2ui5_if_mob_types=>c_step_state-open.
      ENDIF.
      INSERT ls_state INTO TABLE result.

    ENDLOOP.

  ENDMETHOD.

  METHOD current_proposal.

    DATA(lt_open) = open_steps( is_context ).
    IF lt_open IS INITIAL.
      RETURN.
    ENDIF.
    DATA(lo_step) = lt_open[ 1 ]-step.
    IF lo_step IS INSTANCE OF z2ui5_if_mob_step_proposal.
      result = CAST z2ui5_if_mob_step_proposal( lo_step )->get_proposed( is_context ).
    ENDIF.

  ENDMETHOD.

ENDCLASS.
