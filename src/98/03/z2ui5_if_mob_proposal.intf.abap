"! Where a step finds the value it proposes: the source bin of the
"! warehouse task, the quantity to pick ... Implemented by the process,
"! which knows its work; the step stays free of state and of the backend.
INTERFACE z2ui5_if_mob_proposal
  PUBLIC.

  "! The value the work proposes for an object.
  "! @parameter iv_object  | a value of z2ui5_if_mob_types=>c_object
  "! @parameter is_context | the work so far
  "! @parameter result     | value initial: nothing proposed, the step
  "!                         captures what is scanned
  "! @raising z2ui5_cx_mob_error | the backend could not be asked
  METHODS get_proposal
    IMPORTING
      iv_object     TYPE string
      is_context    TYPE z2ui5_if_mob_types=>ty_s_context
    RETURNING
      VALUE(result) TYPE z2ui5_if_mob_types=>ty_s_value
    RAISING
      z2ui5_cx_mob_error.

ENDINTERFACE.
