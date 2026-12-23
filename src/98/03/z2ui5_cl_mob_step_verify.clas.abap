"! The standard step of every process: verifies a scanned value against the
"! value the work proposes, or captures it when nothing is proposed. A
"! process configures one instance per object instead of writing a step.
"! Holds nothing but its configuration: the proposed value is read through
"! z2ui5_if_mob_proposal on every call, the step never reads the backend itself
"! and never changes the context. A proposal that cannot be read raises
"! z2ui5_cx_mob_error through describe( ) (when the instruction shows the value),
"! is_needed( ) (when the step is optional) and on_token( ). What only the
"! system can check about a value is asked through z2ui5_if_mob_check, where
"! the process hands one in.
CLASS z2ui5_cl_mob_step_verify DEFINITION
  PUBLIC
  FINAL
  CREATE PUBLIC.

  PUBLIC SECTION.

    INTERFACES z2ui5_if_mob_step.
    INTERFACES z2ui5_if_mob_step_proposal.

    "! @parameter iv_id          | id of the step, unique within the process
    "! @parameter iv_object      | a value of z2ui5_if_mob_types=>c_object
    "! @parameter it_kind        | the token kinds the step takes
    "! @parameter iv_instruction | what the worker is asked to do; `&1` is
    "!                             replaced by the proposed value
    "! @parameter io_proposal    | where the proposed value comes from - the
    "!                             process
    "! @parameter iv_optional    | abap_true: the step is not needed when
    "!                             nothing is proposed
    "! @parameter iv_unit        | QUANTITY only: the unit of a quantity
    "!                             scanned without one, before the unit of
    "!                             the proposal
    "! @parameter iv_item        | abap_true: the step belongs to the item
    "!                             of the work
    "!                             (z2ui5_if_mob_types=>ty_s_step_info-item)
    "! @parameter io_check       | asked before a value is taken - not
    "!                             supplied: nothing but the proposal decides
    "! @parameter iv_label       | what the step collects, as the screen
    "!                             names it: `Destination bin` - not
    "!                             supplied: derived from object or
    "!                             instruction (z2ui5_cl_mob_flow=>label_of)
    "! @parameter io_hint        | what is said after the instruction - the
    "!                             content of the unit just scanned, say; not
    "!                             supplied: the instruction alone
    METHODS constructor
      IMPORTING
        iv_id          TYPE string
        iv_object      TYPE string
        it_kind        TYPE z2ui5_if_mob_types=>ty_t_kind
        iv_instruction TYPE string
        io_proposal    TYPE REF TO z2ui5_if_mob_proposal
        iv_optional    TYPE abap_bool OPTIONAL
        iv_unit        TYPE string OPTIONAL
        iv_item        TYPE abap_bool OPTIONAL
        io_check       TYPE REF TO z2ui5_if_mob_check OPTIONAL
        iv_label       TYPE string OPTIONAL
        io_hint        TYPE REF TO z2ui5_if_mob_step_hint OPTIONAL.

  PROTECTED SECTION.
  PRIVATE SECTION.

    " a quantity: up to 15 digits before and 6 after the decimal point
    TYPES ty_quantity TYPE p LENGTH 16 DECIMALS 6.

    CONSTANTS:
      BEGIN OF c_question,
        different TYPE string VALUE `DIFFERENT`,
        partial   TYPE string VALUE `PARTIAL`,
      END OF c_question.

    DATA ms_info     TYPE z2ui5_if_mob_types=>ty_s_step_info.
    DATA mo_proposal TYPE REF TO z2ui5_if_mob_proposal.
    DATA mv_optional TYPE abap_bool.
    DATA mv_unit     TYPE string.
    DATA mo_check    TYPE REF TO z2ui5_if_mob_check.
    DATA mo_hint     TYPE REF TO z2ui5_if_mob_step_hint.

    METHODS on_value
      IMPORTING
        is_token      TYPE z2ui5_if_mob_types=>ty_s_token
        is_object     TYPE z2ui5_if_mob_types=>ty_s_profile_object
        iv_answer     TYPE string
        is_proposal   TYPE z2ui5_if_mob_types=>ty_s_value
      RETURNING
        VALUE(result) TYPE z2ui5_if_mob_types=>ty_s_step_result.

    METHODS on_quantity
      IMPORTING
        is_token      TYPE z2ui5_if_mob_types=>ty_s_token
        is_object     TYPE z2ui5_if_mob_types=>ty_s_profile_object
        iv_answer     TYPE string
        is_proposal   TYPE z2ui5_if_mob_types=>ty_s_value
      RETURNING
        VALUE(result) TYPE z2ui5_if_mob_types=>ty_s_step_result
      RAISING
        z2ui5_cx_mob_error.

    " whether the value is a quantity in plain notation: digits, at most
    " one decimal point, an optional leading minus sign
    METHODS is_quantity
      IMPORTING
        iv_value      TYPE string
      RETURNING
        VALUE(result) TYPE abap_bool.

ENDCLASS.


CLASS z2ui5_cl_mob_step_verify IMPLEMENTATION.

  METHOD constructor.

    ms_info = VALUE #( id          = iv_id
                       object      = iv_object
                       instruction = iv_instruction
                       label       = iv_label
                       t_kind      = it_kind
                       item        = iv_item ).
    " derived from the instruction as written - describe( ) puts the
    " proposed value into it
    ms_info-label = z2ui5_cl_mob_flow=>label_of( ms_info ).
    mo_proposal = io_proposal.
    mo_check    = io_check.
    mo_hint     = io_hint.
    mv_optional = iv_optional.
    mv_unit     = to_upper( condense( iv_unit ) ).

  ENDMETHOD.

  METHOD z2ui5_if_mob_step~describe.

    DATA ls_proposal TYPE z2ui5_if_mob_types=>ty_s_value.

    result = ms_info.
    IF find( val = result-instruction
             sub = `&1` ) >= 0.
      " only read when the instruction shows it; a proposal that cannot be
      " read raises through - an instruction without its value is no help
      ls_proposal = mo_proposal->get_proposal( iv_object  = ms_info-object
                                               is_context = is_context ).

      DATA(lv_text) = ls_proposal-value.
      IF ls_proposal-unit IS NOT INITIAL AND ls_proposal-value IS NOT INITIAL.
        lv_text = |{ ls_proposal-value } { ls_proposal-unit }|.
      ENDIF.
      result-instruction = condense( replace( val  = result-instruction
                                              sub  = `&1`
                                              with = lv_text
                                              occ  = 0 ) ).
    ENDIF.

    IF mo_hint IS NOT BOUND.
      RETURN.
    ENDIF.
    DATA(lv_hint) = mo_hint->get_hint( iv_step    = ms_info-id
                                       is_context = is_context ).
    IF lv_hint IS NOT INITIAL.
      result-instruction = |{ result-instruction } - { lv_hint }|.
    ENDIF.

  ENDMETHOD.

  METHOD z2ui5_if_mob_step_proposal~get_proposed.

    result = mo_proposal->get_proposal( iv_object  = ms_info-object
                                        is_context = is_context ).
    result-object = ms_info-object.

  ENDMETHOD.

  METHOD z2ui5_if_mob_step~is_needed.

    result = abap_true.
    IF mv_optional = abap_false.
      RETURN.
    ENDIF.

    DATA(ls_proposal) = mo_proposal->get_proposal( iv_object  = ms_info-object
                                                   is_context = is_context ).
    result = xsdbool( ls_proposal-value IS NOT INITIAL ).

  ENDMETHOD.

  METHOD z2ui5_if_mob_step~on_token.

    DATA(ls_proposal) = mo_proposal->get_proposal( iv_object  = ms_info-object
                                                   is_context = is_context ).

    IF ms_info-object = z2ui5_if_mob_types=>c_object-quantity.
      result = on_quantity( is_token    = is_token
                            is_object   = is_object
                            iv_answer   = iv_answer
                            is_proposal = ls_proposal ).
    ELSE.
      result = on_value( is_token    = is_token
                         is_object   = is_object
                         iv_answer   = iv_answer
                         is_proposal = ls_proposal ).
    ENDIF.

    " what only the system can say: asked once the step would take the value
    IF result-status <> z2ui5_if_mob_types=>c_step_status-done OR mo_check IS NOT BOUND.
      RETURN.
    ENDIF.
    DATA(ls_check) = mo_check->check_value( iv_object  = ms_info-object
                                            is_value   = VALUE #( object = ms_info-object
                                                                  value  = result-value
                                                                  unit   = result-unit )
                                            is_context = is_context ).
    IF ls_check-refused = abap_true.
      result = VALUE #( status  = z2ui5_if_mob_types=>c_step_status-error
                        message = ls_check-message ).
      IF result-message IS INITIAL.
        result-message = |{ is_token-value } was refused|.
      ENDIF.
      RETURN.
    ENDIF.
    result-message = ls_check-message.
    IF ls_check-value IS NOT INITIAL.
      result-value = ls_check-value.
    ENDIF.
    IF ls_check-unit IS NOT INITIAL.
      result-unit = ls_check-unit.
    ENDIF.

  ENDMETHOD.

  METHOD on_value.

    DATA(lv_scanned) = condense( is_token-value ).

    IF lv_scanned IS INITIAL.
      result-status  = z2ui5_if_mob_types=>c_step_status-error.
      result-message = `Nothing was scanned`.
      RETURN.
    ENDIF.

    " nothing proposed, or the proposal scanned: take it
    IF is_proposal-value IS INITIAL
        OR to_upper( zabaputil_cl_util_util_context=>conv_alpha_out( lv_scanned ) ) = to_upper( zabaputil_cl_util_util_context=>conv_alpha_out( is_proposal-value ) ).
      result-status = z2ui5_if_mob_types=>c_step_status-done.
      result-value  = lv_scanned.
      result-unit   = is_token-unit.
      RETURN.
    ENDIF.

    IF is_object-changeable = abap_false.
      result-status  = z2ui5_if_mob_types=>c_step_status-error.
      result-message = |Expected { is_proposal-value }, scanned { lv_scanned }|.
      RETURN.
    ENDIF.

    CASE iv_answer.
      WHEN z2ui5_if_mob_types=>c_answer-yes.
        result-status = z2ui5_if_mob_types=>c_step_status-done.
        result-value  = lv_scanned.
        result-unit   = is_token-unit.
      WHEN z2ui5_if_mob_types=>c_answer-no.
        result-status  = z2ui5_if_mob_types=>c_step_status-error.
        result-message = |Scan { is_proposal-value }|.
      WHEN OTHERS.
        result-status     = z2ui5_if_mob_types=>c_step_status-question.
        result-s_question = VALUE #( id   = c_question-different
                                     text = |{ lv_scanned } instead of { is_proposal-value }?| ).
    ENDCASE.

  ENDMETHOD.

  METHOD on_quantity.

    DATA lv_scanned  TYPE ty_quantity.
    DATA lv_proposed TYPE ty_quantity.

    DATA(lv_value) = condense( is_token-value ).
    IF is_quantity( lv_value ) = abap_false.
      result-status  = z2ui5_if_mob_types=>c_step_status-error.
      result-message = |{ lv_value } is not a quantity|.
      RETURN.
    ENDIF.
    lv_scanned = lv_value.

    " the unit: from the scan, else the default of the step, else the one
    " of the proposal
    DATA(lv_unit) = to_upper( condense( is_token-unit ) ).
    IF lv_unit IS INITIAL.
      lv_unit = mv_unit.
    ENDIF.
    DATA(lv_proposed_unit) = to_upper( condense( is_proposal-unit ) ).
    IF lv_unit IS INITIAL.
      lv_unit = lv_proposed_unit.
    ENDIF.

    IF lv_scanned <= 0.
      result-status  = z2ui5_if_mob_types=>c_step_status-error.
      result-message = |The quantity must be greater than zero, entered { lv_value }|.
      RETURN.
    ENDIF.

    IF is_proposal-value IS INITIAL.
      result-status = z2ui5_if_mob_types=>c_step_status-done.
      result-value  = lv_value.
      result-unit   = lv_unit.
      RETURN.
    ENDIF.

    " the step converts no units: that needs the product master, i.e. the
    " backend, which is the business of the process
    IF lv_proposed_unit IS NOT INITIAL AND lv_unit <> lv_proposed_unit.
      result-status  = z2ui5_if_mob_types=>c_step_status-error.
      result-message = |Unit { lv_unit } is not the proposed unit { lv_proposed_unit } - units are not converted|.
      RETURN.
    ENDIF.

    DATA(lv_proposal) = condense( is_proposal-value ).
    IF is_quantity( lv_proposal ) = abap_false.
      RAISE EXCEPTION TYPE z2ui5_cx_mob_error
        EXPORTING
          text = |Step { ms_info-id }: the proposed quantity { lv_proposal } is not a number|.
    ENDIF.
    lv_proposed = lv_proposal.

    IF lv_scanned = lv_proposed.
      result-status = z2ui5_if_mob_types=>c_step_status-done.
      result-value  = lv_value.
      result-unit   = lv_unit.
      RETURN.
    ENDIF.

    IF lv_scanned > lv_proposed.
      result-status  = z2ui5_if_mob_types=>c_step_status-error.
      result-message = |{ lv_value } is more than the proposed { lv_proposal } { lv_unit }|.
      RETURN.
    ENDIF.

    " less than proposed: a partial quantity
    IF is_object-changeable = abap_false.
      result-status  = z2ui5_if_mob_types=>c_step_status-error.
      result-message = |Expected { lv_proposal } { lv_unit }, entered { lv_value }|.
      RETURN.
    ENDIF.

    CASE iv_answer.
      WHEN z2ui5_if_mob_types=>c_answer-yes.
        result-status = z2ui5_if_mob_types=>c_step_status-done.
        result-value  = lv_value.
        result-unit   = lv_unit.
      WHEN z2ui5_if_mob_types=>c_answer-no.
        result-status  = z2ui5_if_mob_types=>c_step_status-error.
        result-message = |Enter { lv_proposal } { lv_unit }|.
      WHEN OTHERS.
        result-status     = z2ui5_if_mob_types=>c_step_status-question.
        result-s_question = VALUE #( id   = c_question-partial
                                     text = |Confirm { lv_value } instead of { lv_proposal } { lv_unit }?| ).
    ENDCASE.

  ENDMETHOD.

  METHOD is_quantity.

    DATA lv_whole    TYPE string.
    DATA lv_fraction TYPE string.

    DATA(lv_value) = iv_value.
    IF strlen( lv_value ) > 1 AND lv_value(1) = `-`.
      lv_value = lv_value+1.
    ENDIF.
    IF lv_value IS INITIAL.
      RETURN.
    ENDIF.

    SPLIT lv_value AT `.` INTO lv_whole lv_fraction.
    IF lv_whole IS INITIAL
        OR strlen( lv_whole ) > 15
        OR strlen( lv_fraction ) > 6
        OR lv_whole CN `0123456789`
        OR ( lv_fraction IS NOT INITIAL AND lv_fraction CN `0123456789` ).
      RETURN.
    ENDIF.
    " a second decimal point ends up in the fraction and is refused there;
    " a trailing point alone is accepted as `12.`
    result = abap_true.

  ENDMETHOD.

ENDCLASS.
