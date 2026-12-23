"! <p class="shorttext synchronized" lang="en">Mobile PM - process "Record measurements"</p>
"!
"! The reading round with the phone, a process of the mobile framework
"! (src/99/03, zcerp_cl_99_mob_app) offered by zcerp_cl_pm_mob_host:
"! <ul>
"! <li>scan the equipment - it needs active measuring points</li>
"! <li>choose the measuring point by its number or its text; the
"! instruction lists them with their last reading. An equipment with one
"! point only skips the step</li>
"! <li>enter the value or the counter reading: a counter reading below the
"! last one is refused, a value outside the measurement range is asked
"! for</li>
"! </ul>
"! F4 posts the measurement document. The result lists the points of the
"! equipment with their readings, and a line to tap that starts the next
"! reading on the same equipment.
"!
"! There is no work to fetch: the round is the worker's. A posting that is
"! repeated (the same value by the same user on the same day as the last
"! reading of the point) is not posted twice.
"!
"! The backend is reached through zcerp_if_pm_meas_source only, read once
"! per roundtrip and equipment; the steps are zcerp_cl_pm_mob_meas_step.
CLASS zcerp_cl_pm_mob_meas DEFINITION
  PUBLIC
  FINAL
  CREATE PUBLIC.

  PUBLIC SECTION.
    INTERFACES z2ui5_if_mob_process.

    CONSTANTS c_id TYPE string VALUE `PM_MEAS`.

    CONSTANTS:
      BEGIN OF c_step,
        equipment TYPE string VALUE `EQUIPMENT`,
        point     TYPE string VALUE `POINT`,
        reading   TYPE string VALUE `READING`,
      END OF c_step.

    " The objects the process collects - its own, they are no warehouse
    " objects
    CONSTANTS:
      BEGIN OF c_object,
        equipment TYPE string VALUE `EQUIPMENT`,
        point     TYPE string VALUE `POINT`,
        reading   TYPE string VALUE `READING`,
      END OF c_object.

    "! @parameter io_source | the measuring points - not supplied:
    "!                        zcerp_cl_pm_meas_source_live (business-api)
    METHODS constructor
      IMPORTING
        io_source TYPE REF TO zcerp_if_pm_meas_source OPTIONAL.

    "! The equipment of a number - initial when there is none
    "! @parameter messages | why there is none
    METHODS equipment_get
      IMPORTING
        !number   TYPE string
      EXPORTING
        equipment TYPE zcerp_if_pm_meas_source=>ty_s_equipment
        messages  TYPE string_table.

    "! The measuring points of an equipment, read once per roundtrip
    "! @parameter fresh | read them again, after a posting
    METHODS points_get
      IMPORTING
        equipment     TYPE string
        fresh         TYPE abap_bool DEFAULT abap_false
      RETURNING
        VALUE(result) TYPE zcerp_if_pm_meas_source=>ty_t_point.

    "! The measuring point of the work: the one chosen, or the only one
    "! of the equipment - initial when none is chosen yet
    METHODS point_of
      IMPORTING
        is_context    TYPE z2ui5_if_mob_types=>ty_s_context
      RETURNING
        VALUE(result) TYPE zcerp_if_pm_meas_source=>ty_s_point.

    "! The collected value of an object - initial when there is none
    CLASS-METHODS value_of
      IMPORTING
        is_context    TYPE z2ui5_if_mob_types=>ty_s_context
        iv_object     TYPE string
      RETURNING
        VALUE(result) TYPE string.

    "! A reading as the worker reads it: 12,5 mm/s
    CLASS-METHODS reading_text
      IMPORTING
        !value        TYPE zcerp_if_pm_meas_source=>ty_value
        !unit         TYPE string OPTIONAL
      RETURNING
        VALUE(result) TYPE string.

    "! The last reading of a point for the worker: 12,5 mm/s on 03.11.2026
    CLASS-METHODS last_text
      IMPORTING
        is_point      TYPE zcerp_if_pm_meas_source=>ty_s_point
      RETURNING
        VALUE(result) TYPE string.

  PROTECTED SECTION.
  PRIVATE SECTION.

    TYPES:
      BEGIN OF ty_s_buffer,
        equipment TYPE string,
        t_point   TYPE zcerp_if_pm_meas_source=>ty_t_point,
      END OF ty_s_buffer.
    TYPES ty_t_buffer TYPE STANDARD TABLE OF ty_s_buffer WITH EMPTY KEY.

    DATA mo_source TYPE REF TO zcerp_if_pm_meas_source.
    DATA mt_step   TYPE z2ui5_if_mob_process=>ty_t_step.
    DATA mt_buffer TYPE ty_t_buffer.
    DATA ms_equipment TYPE zcerp_if_pm_meas_source=>ty_s_equipment.

    METHODS display_lines
      IMPORTING
        is_equipment  TYPE zcerp_if_pm_meas_source=>ty_s_equipment
        it_point      TYPE zcerp_if_pm_meas_source=>ty_t_point
      RETURNING
        VALUE(result) TYPE z2ui5_if_mob_types=>ty_t_display.

ENDCLASS.


CLASS zcerp_cl_pm_mob_meas IMPLEMENTATION.

  METHOD constructor.

    mo_source = io_source.
    IF mo_source IS NOT BOUND.
      mo_source = NEW zcerp_cl_pm_meas_source_live( ).
    ENDIF.
    mt_step = VALUE #( ( NEW zcerp_cl_pm_mob_meas_step( iv_id      = c_step-equipment
                                                        io_process = me ) )
                       ( NEW zcerp_cl_pm_mob_meas_step( iv_id      = c_step-point
                                                        io_process = me ) )
                       ( NEW zcerp_cl_pm_mob_meas_step( iv_id      = c_step-reading
                                                        io_process = me ) ) ).

  ENDMETHOD.

  METHOD z2ui5_if_mob_process~describe.

    result = VALUE #( id                = c_id
                      area              = zcerp_cl_99_mob_hosts=>cs_module-pm
                      title             = `Enter measurements`
                      kind              = z2ui5_if_mob_types=>c_process_kind-posting
                      needs_resource    = abap_false
                      sort              = 10
                      s_default_profile = VALUE #( t_object = VALUE #( ( object     = c_object-equipment
                                                                         verify     = abap_true
                                                                         changeable = abap_true )
                                                                       ( object     = c_object-point
                                                                         verify     = abap_true
                                                                         changeable = abap_true )
                                                                       ( object     = c_object-reading
                                                                         verify     = abap_true
                                                                         changeable = abap_true ) ) ) ).

  ENDMETHOD.

  METHOD z2ui5_if_mob_process~get_steps.

    result = mt_step.

  ENDMETHOD.

  METHOD z2ui5_if_mob_process~fetch_work.

    " no queue: the reading round is the worker's - nothing to fetch
    CLEAR: cs_context-warehouse_order, cs_context-warehouse_task.

  ENDMETHOD.

  METHOD z2ui5_if_mob_process~post.

    DATA(lv_equipment) = value_of( is_context = is_context
                                   iv_object  = c_object-equipment ).
    DATA(ls_point) = point_of( is_context ).
    DATA(lv_reading) = value_of( is_context = is_context
                                 iv_object  = c_object-reading ).
    IF lv_equipment IS INITIAL OR ls_point IS INITIAL OR lv_reading IS INITIAL.
      RAISE EXCEPTION TYPE z2ui5_cx_mob_error
        EXPORTING
          text = `Equipment, measuring point or value missing - nothing to post`.
    ENDIF.
    DATA(lv_value) = CONV zcerp_if_pm_meas_source=>ty_value( zabaputil_cl_util_util_context=>conv_string_to_number( lv_reading ) ).

    equipment_get( EXPORTING number    = lv_equipment
                   IMPORTING equipment = DATA(ls_equipment) ).

    " posted before: the same reading of the same user today
    IF ls_point-last_date = zabaputil_cl_util_util_context=>time_get_user_now( )-date
        AND ls_point-last_by = mo_source->user( ) AND ls_point-last_value = lv_value.
      INSERT |{ ls_point-text }: { reading_text( value = lv_value
                                                 unit  = ls_point-unit_text ) } is already recorded.| INTO TABLE result-t_message.
      result-t_display = display_lines( is_equipment = ls_equipment
                                        it_point     = points_get( equipment = lv_equipment ) ).
      RETURN.
    ENDIF.

    mo_source->reading_post( EXPORTING point    = ls_point-point
                                       value    = lv_value
                                       unit     = ls_point-unit
                             IMPORTING document = DATA(lv_document)
                                       is_error = result-is_error
                                       messages = DATA(lt_message) ).
    IF result-is_error = abap_true.
      result-t_message = lt_message.
      RETURN.
    ENDIF.
    INSERT |{ ls_point-text }: { reading_text( value = lv_value
                                               unit  = ls_point-unit_text ) } recorded, measurement document { lv_document }.| INTO TABLE result-t_message.
    result-t_display = display_lines( is_equipment = ls_equipment
                                      it_point     = points_get( equipment = lv_equipment
                                                                 fresh     = abap_true ) ).

  ENDMETHOD.

  METHOD display_lines.

    DATA(lv_group) = |Measuring points { is_equipment-text }|.
    LOOP AT it_point INTO DATA(ls_point).
      INSERT VALUE #( group = lv_group
                      label = |{ ls_point-point } { ls_point-text }|
                      value = COND #( WHEN ls_point-last_date IS INITIAL THEN `not measured yet`
                                      ELSE last_text( ls_point ) ) ) INTO TABLE result.
    ENDLOOP.
    INSERT VALUE #( group      = `Next`
                    label      = `Next measuring point at this equipment`
                    value      = is_equipment-equipment
                    link_kind  = z2ui5_if_mob_types=>c_kind-unknown
                    link_value = is_equipment-equipment ) INTO TABLE result.

  ENDMETHOD.

  METHOD equipment_get.

    CLEAR: equipment, messages.
    DATA(lv_number) = zabaputil_cl_util_util_context=>conv_alpha_out( to_upper( condense( number ) ) ).
    IF lv_number IS NOT INITIAL AND ms_equipment-equipment = lv_number.
      equipment = ms_equipment.
      RETURN.
    ENDIF.
    mo_source->equipment_read( EXPORTING number    = number
                               IMPORTING equipment = equipment
                                         messages  = messages ).
    ms_equipment = equipment.

  ENDMETHOD.

  METHOD points_get.

    DATA(lv_equipment) = zabaputil_cl_util_util_context=>conv_alpha_out( to_upper( condense( equipment ) ) ).
    IF lv_equipment IS INITIAL.
      RETURN.
    ENDIF.
    IF fresh = abap_false.
      READ TABLE mt_buffer INTO DATA(ls_buffer) WITH KEY equipment = lv_equipment.
      IF sy-subrc = 0.
        result = ls_buffer-t_point.
        RETURN.
      ENDIF.
    ENDIF.
    mo_source->points_read( EXPORTING equipment = lv_equipment
                            IMPORTING points    = result ).
    DELETE mt_buffer WHERE equipment = lv_equipment.
    INSERT VALUE #( equipment = lv_equipment
                    t_point   = result ) INTO TABLE mt_buffer.

  ENDMETHOD.

  METHOD point_of.

    DATA(lt_point) = points_get( value_of( is_context = is_context
                                           iv_object  = c_object-equipment ) ).
    DATA(lv_point) = value_of( is_context = is_context
                               iv_object  = c_object-point ).
    IF lv_point IS INITIAL.
      IF lines( lt_point ) = 1.
        result = lt_point[ 1 ].
      ENDIF.
      RETURN.
    ENDIF.
    result = VALUE #( lt_point[ point = lv_point ] OPTIONAL ).

  ENDMETHOD.

  METHOD value_of.

    result = VALUE #( is_context-t_value[ object = iv_object ]-value OPTIONAL ).

  ENDMETHOD.

  METHOD reading_text.

    result = condense( |{ zabaputil_cl_util_util_context=>conv_number_to_string_short( value ) } { unit }| ).

  ENDMETHOD.

  METHOD last_text.

    IF is_point-last_date IS INITIAL.
      RETURN.
    ENDIF.
    result = |{ reading_text( value = is_point-last_value
                              unit  = is_point-unit_text ) } on | &&
             zabaputil_cl_util_util_context=>conv_date_to_string( val    = is_point-last_date
                                                                  format = `DD.MM.YYYY` ).

  ENDMETHOD.

ENDCLASS.
