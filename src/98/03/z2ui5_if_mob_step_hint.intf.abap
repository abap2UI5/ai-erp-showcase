"! What a process tells the worker beside the instruction of a standard step
"! (z2ui5_cl_mob_step_verify): the content of the unit just scanned, the open
"! quantity of an order item - read from the work so far. The step asks it on
"! every describe( ), so an implementation keeps what it reads for the
"! roundtrip.
INTERFACE z2ui5_if_mob_step_hint
  PUBLIC.

  "! The text shown after the instruction of a step.
  "! @parameter iv_step    | the id of the step
  "! @parameter is_context | the work so far
  "! @parameter result     | initial: nothing to tell
  "! @raising z2ui5_cx_mob_error | the system could not be asked
  METHODS get_hint
    IMPORTING
      iv_step       TYPE string
      is_context    TYPE z2ui5_if_mob_types=>ty_s_context
    RETURNING
      VALUE(result) TYPE string
    RAISING
      z2ui5_cx_mob_error.

ENDINTERFACE.
