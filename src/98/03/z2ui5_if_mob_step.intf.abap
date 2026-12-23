"! One step of a process: source bin, product, quantity ... A step holds no
"! state of its own - everything it knows comes from the work context, so
"! the same instance serves every roundtrip. It never changes the context:
"! z2ui5_cl_mob_flow records what the step answers.
INTERFACE z2ui5_if_mob_step
  PUBLIC.

  "! What the step is: its id, the object it collects, the instruction for
  "! the worker and the token kinds it takes. No backend call - the flow
  "! asks every step on every scan.
  "! @parameter is_context | the work so far
  "! @parameter result     | id unique within the process, never initial
  METHODS describe
    IMPORTING
      is_context    TYPE z2ui5_if_mob_types=>ty_s_context
    RETURNING
      VALUE(result) TYPE z2ui5_if_mob_types=>ty_s_step_info
    RAISING
      z2ui5_cx_mob_error.

  "! Whether the step belongs to this piece of work at all - a batch step
  "! for a product without batches does not. The verification profile is
  "! not the step's business: the flow leaves out a step whose object is
  "! not to be verified.
  "! @parameter is_context | the work so far
  METHODS is_needed
    IMPORTING
      is_context    TYPE z2ui5_if_mob_types=>ty_s_context
    RETURNING
      VALUE(result) TYPE abap_bool
    RAISING
      z2ui5_cx_mob_error.

  "! Takes or refuses a token of a kind the step named in describe( ).
  "! The answer is final for this token: DONE and STAY take it, ERROR
  "! refuses it with a message, QUESTION asks before deciding - the same
  "! token then comes again with the answer.
  "! @parameter is_token   | the scanned value
  "! @parameter is_object  | the profile of the object of the step:
  "!                         whether another value than the proposed one
  "!                         may be taken
  "! @parameter iv_answer  | a value of z2ui5_if_mob_types=>c_answer when the
  "!                         token comes back after a question, else initial
  "! @parameter is_context | the work so far
  "! @parameter result     | status is never initial
  METHODS on_token
    IMPORTING
      is_token      TYPE z2ui5_if_mob_types=>ty_s_token
      is_object     TYPE z2ui5_if_mob_types=>ty_s_profile_object
      iv_answer     TYPE string OPTIONAL
      is_context    TYPE z2ui5_if_mob_types=>ty_s_context
    RETURNING
      VALUE(result) TYPE z2ui5_if_mob_types=>ty_s_step_result
    RAISING
      z2ui5_cx_mob_error.

ENDINTERFACE.
