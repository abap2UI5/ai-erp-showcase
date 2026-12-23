"! A step whose logic is the process's own (z2ui5_if_mob_step_logic): id,
"! object, token kinds, label and the default instruction are configured
"! here; whether it is needed, what it asks and what it makes of a token come
"! from the logic - usually the process itself. Holds nothing but its
"! configuration, like z2ui5_cl_mob_step_verify.
CLASS z2ui5_cl_mob_step_deleg DEFINITION
  PUBLIC
  FINAL
  CREATE PUBLIC.

  PUBLIC SECTION.

    INTERFACES z2ui5_if_mob_step.

    "! @parameter iv_id          | id of the step, unique within the process
    "! @parameter iv_object      | the object whose value the step keeps - a
    "!                             value of z2ui5_if_mob_types=>c_object or a
    "!                             name of the process; initial: the step
    "!                             keeps no value
    "! @parameter it_kind        | the token kinds the step takes
    "! @parameter iv_instruction | what the worker is asked to do, unless the
    "!                             logic says something else
    "! @parameter io_logic       | needed, token, instruction - the process
    "! @parameter iv_label       | what the step collects, as the screen names
    "!                             it - not supplied: derived from object or
    "!                             instruction (z2ui5_cl_mob_flow=>label_of)
    "! @parameter iv_item        | abap_true: the step belongs to the item of
    "!                             the work (ty_s_step_info-item)
    "! @parameter iv_count       | abap_true: the step takes a code identical
    "!                             labels carry - the camera counts them
    "!                             (ty_s_step_info-count)
    METHODS constructor
      IMPORTING
        iv_id          TYPE string
        iv_object      TYPE string OPTIONAL
        it_kind        TYPE z2ui5_if_mob_types=>ty_t_kind
        iv_instruction TYPE string
        io_logic       TYPE REF TO z2ui5_if_mob_step_logic
        iv_label       TYPE string OPTIONAL
        iv_item        TYPE abap_bool OPTIONAL
        iv_count       TYPE abap_bool OPTIONAL.

  PROTECTED SECTION.
  PRIVATE SECTION.

    DATA ms_info  TYPE z2ui5_if_mob_types=>ty_s_step_info.
    DATA mo_logic TYPE REF TO z2ui5_if_mob_step_logic.
    " the label was given: it stays, whatever the logic says
    DATA mv_label_fixed TYPE abap_bool.

ENDCLASS.


CLASS z2ui5_cl_mob_step_deleg IMPLEMENTATION.

  METHOD constructor.

    ms_info = VALUE #( id          = iv_id
                       object      = iv_object
                       instruction = iv_instruction
                       label       = iv_label
                       t_kind      = it_kind
                       item        = iv_item
                       count       = iv_count ).
    ms_info-label = z2ui5_cl_mob_flow=>label_of( ms_info ).
    mv_label_fixed = xsdbool( iv_label IS NOT INITIAL ).
    mo_logic = io_logic.

  ENDMETHOD.

  METHOD z2ui5_if_mob_step~describe.

    result = ms_info.
    DATA(lv_instruction) = mo_logic->step_instruction( iv_step    = ms_info-id
                                                       is_context = is_context ).
    IF lv_instruction IS NOT INITIAL.
      result-instruction = lv_instruction.
      IF mv_label_fixed = abap_false.
        " no label given: it follows the instruction the logic says - steps
        " of one configuration that ask different things are told apart
        result-label = z2ui5_cl_mob_flow=>label_of( VALUE #( BASE result label = `` ) ).
      ENDIF.
    ENDIF.

  ENDMETHOD.

  METHOD z2ui5_if_mob_step~is_needed.

    result = mo_logic->step_is_needed( iv_step    = ms_info-id
                                       is_context = is_context ).

  ENDMETHOD.

  METHOD z2ui5_if_mob_step~on_token.

    result = mo_logic->step_on_token( iv_step    = ms_info-id
                                      is_token   = is_token
                                      is_object  = is_object
                                      iv_answer  = iv_answer
                                      is_context = is_context ).
    IF result-status IS INITIAL.
      RAISE EXCEPTION TYPE z2ui5_cx_mob_error
        EXPORTING
          text = |Step { ms_info-id } answered without a status|.
    ENDIF.

  ENDMETHOD.

ENDCLASS.
