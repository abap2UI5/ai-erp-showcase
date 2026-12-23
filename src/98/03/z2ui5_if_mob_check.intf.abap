"! What a value has to pass before the standard step takes it: the checks
"! only the system can make - the handling unit belongs to an order, the
"! material is kept in the plant, the quantity is in stock. Implemented by
"! the process, which asks its system; the step
"! (z2ui5_cl_mob_step_verify) stays free of state and of the backend.
INTERFACE z2ui5_if_mob_check
  PUBLIC.

  TYPES:
    BEGIN OF ty_s_result,
      "! the value is not taken - message says why
      refused TYPE abap_bool,
      "! refused: why. Taken: what there is to say about the value - the
      "! product and quantity of a handling unit, for example
      message TYPE string,
      "! the value to keep instead of the scanned one - initial: as scanned
      value   TYPE string,
      "! the unit to keep - initial: the one the step found
      unit    TYPE string,
    END OF ty_s_result.

  "! Checks a value the step is about to take. Asked once the step itself
  "! has nothing against the value, and not before a question is answered.
  "! @parameter iv_object  | the object of the step
  "! @parameter is_value   | the value and unit as the step would keep them
  "! @parameter is_context | the work so far - the values of the steps
  "!                         done before, and the finished items
  "! @parameter result     | initial: taken as it is
  "! @raising z2ui5_cx_mob_error | the system could not be asked
  METHODS check_value
    IMPORTING
      iv_object     TYPE string
      is_value      TYPE z2ui5_if_mob_types=>ty_s_value
      is_context    TYPE z2ui5_if_mob_types=>ty_s_context
    RETURNING
      VALUE(result) TYPE ty_s_result
    RAISING
      z2ui5_cx_mob_error.

ENDINTERFACE.
