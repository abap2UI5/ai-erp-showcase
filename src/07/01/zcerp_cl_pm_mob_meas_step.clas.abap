"! <p class="shorttext synchronized" lang="en">Mobile PM - a step of "Record measurements"</p>
"!
"! One of the three steps of zcerp_cl_pm_mob_meas, by its id:
"! <ul>
"! <li>EQUIPMENT: the scanned equipment, which needs active measuring
"! points</li>
"! <li>POINT: the measuring point by its number or text - only needed
"! when the equipment has more than one</li>
"! <li>READING: the value. A counter reading below the last one is
"! refused, a value outside the measurement range is asked for</li>
"! </ul>
"! Every token kind the scan engine cannot identify arrives as UNKNOWN; a
"! number while the reading is expected as QUANTITY. The step holds no
"! state - what it knows comes from the context and the process.
CLASS zcerp_cl_pm_mob_meas_step DEFINITION
  PUBLIC
  FINAL
  CREATE PUBLIC.

  PUBLIC SECTION.
    INTERFACES z2ui5_if_mob_step.

    "! The question a value outside the measurement range asks
    CONSTANTS c_question_range TYPE string VALUE `RANGE`.

    "! @parameter iv_id      | a value of zcerp_cl_pm_mob_meas=>c_step
    "! @parameter io_process | the process: the equipment and its points
    METHODS constructor
      IMPORTING
        iv_id      TYPE string
        io_process TYPE REF TO zcerp_cl_pm_mob_meas.

    "! The point a worker means: its number, or its text or a unique part
    "! of it, in any case
    "! @parameter result | initial: none or more than one
    CLASS-METHODS point_find
      IMPORTING
        it_point      TYPE zcerp_if_pm_meas_source=>ty_t_point
        iv_value      TYPE string
      RETURNING
        VALUE(result) TYPE zcerp_if_pm_meas_source=>ty_s_point.

    "! What a reading means for its point
    "! @parameter result | initial: fine; else why it is refused (status
    "!                     ERROR) or asked for (status QUESTION)
    CLASS-METHODS reading_check
      IMPORTING
        is_point      TYPE zcerp_if_pm_meas_source=>ty_s_point
        iv_value      TYPE zcerp_if_pm_meas_source=>ty_value
      RETURNING
        VALUE(result) TYPE z2ui5_if_mob_types=>ty_s_step_result.

  PROTECTED SECTION.
  PRIVATE SECTION.

    DATA mv_id      TYPE string.
    DATA mo_process TYPE REF TO zcerp_cl_pm_mob_meas.

    METHODS on_equipment
      IMPORTING
        is_token      TYPE z2ui5_if_mob_types=>ty_s_token
      RETURNING
        VALUE(result) TYPE z2ui5_if_mob_types=>ty_s_step_result.

    METHODS on_point
      IMPORTING
        is_token      TYPE z2ui5_if_mob_types=>ty_s_token
        is_context    TYPE z2ui5_if_mob_types=>ty_s_context
      RETURNING
        VALUE(result) TYPE z2ui5_if_mob_types=>ty_s_step_result.

    METHODS on_reading
      IMPORTING
        is_token      TYPE z2ui5_if_mob_types=>ty_s_token
        iv_answer     TYPE string
        is_context    TYPE z2ui5_if_mob_types=>ty_s_context
      RETURNING
        VALUE(result) TYPE z2ui5_if_mob_types=>ty_s_step_result.

    " the points as a choice: 9 Operating hours, 2 Bearing temperature
    CLASS-METHODS points_text
      IMPORTING
        it_point      TYPE zcerp_if_pm_meas_source=>ty_t_point
      RETURNING
        VALUE(result) TYPE string.

ENDCLASS.


CLASS zcerp_cl_pm_mob_meas_step IMPLEMENTATION.

  METHOD constructor.

    mv_id      = iv_id.
    mo_process = io_process.

  ENDMETHOD.

  METHOD z2ui5_if_mob_step~describe.

    result-id = mv_id.
    CASE mv_id.
      WHEN zcerp_cl_pm_mob_meas=>c_step-equipment.
        result-object      = zcerp_cl_pm_mob_meas=>c_object-equipment.
        result-instruction = `Scan equipment`.
        result-t_kind      = VALUE #( ( z2ui5_if_mob_types=>c_kind-unknown ) ).

      WHEN zcerp_cl_pm_mob_meas=>c_step-point.
        result-object      = zcerp_cl_pm_mob_meas=>c_object-point.
        result-t_kind      = VALUE #( ( z2ui5_if_mob_types=>c_kind-unknown ) ).
        DATA(lt_point) = mo_process->points_get( zcerp_cl_pm_mob_meas=>value_of( is_context = is_context
                                                                                 iv_object  = zcerp_cl_pm_mob_meas=>c_object-equipment ) ).
        result-instruction = COND #( WHEN lt_point IS INITIAL THEN `Select measuring point`
                                     ELSE |Select measuring point: { points_text( lt_point ) }| ).

      WHEN OTHERS.
        result-object = zcerp_cl_pm_mob_meas=>c_object-reading.
        result-t_kind = VALUE #( ( z2ui5_if_mob_types=>c_kind-quantity )
                                 ( z2ui5_if_mob_types=>c_kind-unknown ) ).
        DATA(ls_point) = mo_process->point_of( is_context ).
        IF ls_point IS INITIAL.
          result-instruction = `Enter value`.
          RETURN.
        ENDIF.
        result-instruction = COND #( WHEN ls_point-is_counter = abap_true THEN `Counter reading` ELSE `Measurement` ) &&
                             | { ls_point-text }| &&
                             COND #( WHEN ls_point-unit_text IS NOT INITIAL THEN | in { ls_point-unit_text }| ) &&
                             COND #( WHEN ls_point-has_min = abap_true AND ls_point-has_max = abap_true
                                     THEN |, range { zcerp_cl_pm_mob_meas=>reading_text( ls_point-min ) } to { zcerp_cl_pm_mob_meas=>reading_text( ls_point-max ) }| ) &&
                             COND #( WHEN ls_point-last_date IS NOT INITIAL
                                     THEN |, last { zcerp_cl_pm_mob_meas=>last_text( ls_point ) }| ).
    ENDCASE.

  ENDMETHOD.

  METHOD z2ui5_if_mob_step~is_needed.

    result = abap_true.
    IF mv_id <> zcerp_cl_pm_mob_meas=>c_step-point.
      RETURN.
    ENDIF.
    DATA(lv_equipment) = zcerp_cl_pm_mob_meas=>value_of( is_context = is_context
                                                         iv_object  = zcerp_cl_pm_mob_meas=>c_object-equipment ).
    IF lv_equipment IS INITIAL.
      RETURN.
    ENDIF.
    " one point only: nothing to choose
    result = xsdbool( lines( mo_process->points_get( lv_equipment ) ) > 1 ).

  ENDMETHOD.

  METHOD z2ui5_if_mob_step~on_token.

    IF condense( is_token-value ) = ``.
      result = VALUE #( status  = z2ui5_if_mob_types=>c_step_status-error
                        message = `Nothing scanned` ).
      RETURN.
    ENDIF.
    CASE mv_id.
      WHEN zcerp_cl_pm_mob_meas=>c_step-equipment.
        result = on_equipment( is_token ).
      WHEN zcerp_cl_pm_mob_meas=>c_step-point.
        result = on_point( is_token   = is_token
                           is_context = is_context ).
      WHEN OTHERS.
        result = on_reading( is_token   = is_token
                             iv_answer  = iv_answer
                             is_context = is_context ).
    ENDCASE.

  ENDMETHOD.

  METHOD on_equipment.

    mo_process->equipment_get( EXPORTING number    = is_token-value
                               IMPORTING equipment = DATA(ls_equipment)
                                         messages  = DATA(lt_message) ).
    IF ls_equipment IS INITIAL.
      result = VALUE #( status  = z2ui5_if_mob_types=>c_step_status-error
                        message = COND #( WHEN lt_message IS INITIAL THEN |Equipment { is_token-value } does not exist|
                                          ELSE concat_lines_of( table = lt_message
                                                                sep   = ` ` ) ) ).
      RETURN.
    ENDIF.
    IF mo_process->points_get( ls_equipment-equipment ) IS INITIAL.
      result = VALUE #( status  = z2ui5_if_mob_types=>c_step_status-error
                        message = |{ ls_equipment-text } ({ ls_equipment-equipment }) has no active measuring points| ).
      RETURN.
    ENDIF.
    result = VALUE #( status = z2ui5_if_mob_types=>c_step_status-done
                      value  = ls_equipment-equipment ).

  ENDMETHOD.

  METHOD on_point.

    DATA(lv_equipment) = zcerp_cl_pm_mob_meas=>value_of( is_context = is_context
                                                         iv_object  = zcerp_cl_pm_mob_meas=>c_object-equipment ).
    DATA(lt_point) = mo_process->points_get( lv_equipment ).
    DATA(ls_point) = point_find( it_point = lt_point
                                 iv_value = is_token-value ).
    IF ls_point IS INITIAL.
      result = VALUE #( status  = z2ui5_if_mob_types=>c_step_status-error
                        message = |Measuring point { is_token-value } not unique at equipment { lv_equipment }. Possible: { points_text( lt_point ) }| ).
      RETURN.
    ENDIF.
    result = VALUE #( status = z2ui5_if_mob_types=>c_step_status-done
                      value  = ls_point-point ).

  ENDMETHOD.

  METHOD on_reading.

    DATA(ls_point) = mo_process->point_of( is_context ).
    IF ls_point IS INITIAL.
      result = VALUE #( status  = z2ui5_if_mob_types=>c_step_status-error
                        message = `Select the measuring point first` ).
      RETURN.
    ENDIF.
    DATA(lv_text) = condense( is_token-value ).
    IF zabaputil_cl_util_util_context=>check_is_number_text( lv_text ) = abap_false.
      result = VALUE #( status  = z2ui5_if_mob_types=>c_step_status-error
                        message = |{ lv_text } is not a number| ).
      RETURN.
    ENDIF.
    DATA(lv_value) = CONV zcerp_if_pm_meas_source=>ty_value( zabaputil_cl_util_util_context=>conv_string_to_number( lv_text ) ).

    result = reading_check( is_point = ls_point
                            iv_value = lv_value ).
    IF result-status = z2ui5_if_mob_types=>c_step_status-question.
      CASE iv_answer.
        WHEN z2ui5_if_mob_types=>c_answer-yes.
          CLEAR result.
        WHEN z2ui5_if_mob_types=>c_answer-no.
          result = VALUE #( status  = z2ui5_if_mob_types=>c_step_status-error
                            message = `Value not taken - please measure again` ).
          RETURN.
        WHEN OTHERS.
          RETURN.
      ENDCASE.
    ENDIF.
    IF result IS NOT INITIAL.
      RETURN.
    ENDIF.
    " plain notation, as the framework keeps quantities
    result = VALUE #( status = z2ui5_if_mob_types=>c_step_status-done
                      value  = zabaputil_cl_util_util_context=>conv_number_to_string_short( val         = lv_value
                                                                                            sep_decimal = '.' )
                      unit   = ls_point-unit_text ).

  ENDMETHOD.

  METHOD reading_check.

    IF is_point-is_counter = abap_true.
      IF is_point-last_date IS NOT INITIAL AND iv_value < is_point-last_value.
        result = VALUE #( status  = z2ui5_if_mob_types=>c_step_status-error
                          message = |Counter reading { zcerp_cl_pm_mob_meas=>reading_text( iv_value ) } is lower than the last one: | &&
                                    zcerp_cl_pm_mob_meas=>last_text( is_point ) ).
      ENDIF.
      RETURN.
    ENDIF.
    IF ( is_point-has_min = abap_true AND iv_value < is_point-min )
        OR ( is_point-has_max = abap_true AND iv_value > is_point-max ).
      DATA(lv_text) = |{ zcerp_cl_pm_mob_meas=>reading_text( value = iv_value
                                                             unit  = is_point-unit_text ) } is outside the range | &&
                      |{ zcerp_cl_pm_mob_meas=>reading_text( is_point-min ) } to { zcerp_cl_pm_mob_meas=>reading_text( value = is_point-max
                                                                                                                       unit  = is_point-unit_text ) } - record it anyway?|.
      result = VALUE #( status     = z2ui5_if_mob_types=>c_step_status-question
                        message    = lv_text
                        s_question = VALUE #( id   = c_question_range
                                              text = lv_text ) ).
    ENDIF.

  ENDMETHOD.

  METHOD point_find.

    DATA(lv_value) = to_upper( condense( iv_value ) ).
    IF lv_value IS INITIAL.
      RETURN.
    ENDIF.
    DATA(lv_number) = zabaputil_cl_util_util_context=>conv_alpha_out( lv_value ).
    READ TABLE it_point INTO result WITH KEY point = lv_number.
    IF sy-subrc = 0.
      RETURN.
    ENDIF.
    DATA(lv_hits) = 0.
    LOOP AT it_point INTO DATA(ls_point).
      DATA(lv_text) = to_upper( ls_point-text ).
      IF lv_text = lv_value.
        result = ls_point.
        RETURN.
      ENDIF.
      IF lv_text CS lv_value.
        lv_hits = lv_hits + 1.
        result = ls_point.
      ENDIF.
    ENDLOOP.
    IF lv_hits <> 1.
      CLEAR result.
    ENDIF.

  ENDMETHOD.

  METHOD points_text.

    DATA lt_text TYPE string_table.
    LOOP AT it_point INTO DATA(ls_point).
      INSERT |{ ls_point-point } { ls_point-text }| &&
             COND #( WHEN ls_point-last_date IS NOT INITIAL
                     THEN | ({ zcerp_cl_pm_mob_meas=>reading_text( value = ls_point-last_value
                                                                   unit  = ls_point-unit_text ) })| ) INTO TABLE lt_text.
    ENDLOOP.
    result = concat_lines_of( table = lt_text
                              sep   = `, ` ).

  ENDMETHOD.

ENDCLASS.
