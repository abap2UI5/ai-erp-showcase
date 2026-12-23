"! A companion of z2ui5_if_mob_step: a step that verifies a proposed value
"! says which, so the process screen shows it before the scan - "A-01",
"! large, above the scan field. A step without it shows no proposal.
"! z2ui5_cl_mob_step_verify implements it; z2ui5_cl_mob_flow->current_proposal
"! asks the current step only, once per screen.
INTERFACE z2ui5_if_mob_step_proposal
  PUBLIC.

  "! The value the step expects to be scanned.
  "! @parameter is_context | the work so far
  "! @parameter result     | value initial: nothing proposed, the step takes
  "!                         what is scanned
  "! @raising z2ui5_cx_mob_error | the proposal could not be read
  METHODS get_proposed
    IMPORTING
      is_context    TYPE z2ui5_if_mob_types=>ty_s_context
    RETURNING
      VALUE(result) TYPE z2ui5_if_mob_types=>ty_s_value
    RAISING
      z2ui5_cx_mob_error.

ENDINTERFACE.
