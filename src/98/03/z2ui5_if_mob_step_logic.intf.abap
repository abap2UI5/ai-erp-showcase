"! The logic of a step a process writes itself, for a step that is more than
"! the verification of a value (z2ui5_cl_mob_step_verify): a step that is only
"! needed when another one is not done, or that takes a value no lookup knows
"! (a stock type, a reason, an answer), or that checks a scan against what the
"! process has read. The process implements it once for all such steps; each
"! step is an instance of z2ui5_cl_mob_step_deleg and is told apart by its id.
"! The rules of z2ui5_if_mob_step hold: no state, the context is never
"! changed, step_instruction( ) reads nothing it would not read anyway.
INTERFACE z2ui5_if_mob_step_logic
  PUBLIC.

  "! What the worker is asked to do in the step.
  "! @parameter iv_step    | the id of the step
  "! @parameter is_context | the work so far
  "! @parameter result     | initial: the instruction the step was created with
  METHODS step_instruction
    IMPORTING
      iv_step       TYPE string
      is_context    TYPE z2ui5_if_mob_types=>ty_s_context
    RETURNING
      VALUE(result) TYPE string
    RAISING
      z2ui5_cx_mob_error.

  "! Whether the step belongs to this piece of work - see
  "! z2ui5_if_mob_step~is_needed.
  "! @parameter iv_step    | the id of the step
  "! @parameter is_context | the work so far
  METHODS step_is_needed
    IMPORTING
      iv_step       TYPE string
      is_context    TYPE z2ui5_if_mob_types=>ty_s_context
    RETURNING
      VALUE(result) TYPE abap_bool
    RAISING
      z2ui5_cx_mob_error.

  "! Takes or refuses a token - see z2ui5_if_mob_step~on_token.
  "! @parameter iv_step | the id of the step
  "! @parameter result  | status is never initial
  METHODS step_on_token
    IMPORTING
      iv_step       TYPE string
      is_token      TYPE z2ui5_if_mob_types=>ty_s_token
      is_object     TYPE z2ui5_if_mob_types=>ty_s_profile_object
      iv_answer     TYPE string OPTIONAL
      is_context    TYPE z2ui5_if_mob_types=>ty_s_context
    RETURNING
      VALUE(result) TYPE z2ui5_if_mob_types=>ty_s_step_result
    RAISING
      z2ui5_cx_mob_error.

ENDINTERFACE.
