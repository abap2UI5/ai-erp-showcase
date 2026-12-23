"! A step of the process "Physical inventory count" that is one of two
"! alternatives: it wraps another step and is not needed once the context
"! holds a value for the other object - a counted handling unit makes the
"! product and the quantity unnecessary, a counted product the handling
"! unit. Describes itself and takes tokens exactly as the wrapped step.
CLASS zcerp_cl_ewm_mob_pi_step_or DEFINITION
  PUBLIC
  FINAL
  CREATE PUBLIC.

  PUBLIC SECTION.

    INTERFACES z2ui5_if_mob_step.

    "! @parameter io_step   | the step that does the work
    "! @parameter iv_unless | a value of z2ui5_if_mob_types=>c_object: the step is
    "!                        not needed when the context has a value for it
    "! @parameter iv_after  | a value of z2ui5_if_mob_types=>c_object: the step is
    "!                        only needed once the context has a value for
    "!                        it - initial: no such condition
    METHODS constructor
      IMPORTING
        io_step   TYPE REF TO z2ui5_if_mob_step
        iv_unless TYPE string
        iv_after  TYPE string OPTIONAL.

  PROTECTED SECTION.
  PRIVATE SECTION.

    DATA mo_step   TYPE REF TO z2ui5_if_mob_step.
    DATA mv_unless TYPE string.
    DATA mv_after  TYPE string.

ENDCLASS.


CLASS zcerp_cl_ewm_mob_pi_step_or IMPLEMENTATION.

  METHOD constructor.

    mo_step   = io_step.
    mv_unless = iv_unless.
    mv_after  = iv_after.

  ENDMETHOD.

  METHOD z2ui5_if_mob_step~describe.

    result = mo_step->describe( is_context ).

  ENDMETHOD.

  METHOD z2ui5_if_mob_step~is_needed.

    IF line_exists( is_context-t_value[ object = mv_unless ] ).
      RETURN.
    ENDIF.
    IF mv_after IS NOT INITIAL AND NOT line_exists( is_context-t_value[ object = mv_after ] ).
      RETURN.
    ENDIF.
    result = mo_step->is_needed( is_context ).

  ENDMETHOD.

  METHOD z2ui5_if_mob_step~on_token.

    result = mo_step->on_token( is_token   = is_token
                                is_object  = is_object
                                iv_answer  = iv_answer
                                is_context = is_context ).

  ENDMETHOD.

ENDCLASS.
