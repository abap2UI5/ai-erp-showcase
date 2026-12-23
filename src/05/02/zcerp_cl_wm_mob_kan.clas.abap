"! Process "Kanban" - the worker reports a kanban container empty or full,
"! in two variants, each a process of its own in the menu; the menu is
"! where the status is chosen:
"! <ul>
"! <li>KANBAN_EMPTY: scan the card of the container - it goes to empty, and
"! the control cycle triggers its replenishment (purchase order, planned
"! order or reservation, by its strategy)</li>
"! <li>KANBAN_FULL: scan the card, confirm the quantity - the kanban
"! quantity of the control cycle is proposed, less is asked for and posted
"! as the actual quantity</li>
"! </ul>
"! A container that has the status already is refused at the scan; a full
"! container that is in use has to be reported empty first. The kanban id
"! is a number nobody else knows: the container step takes the scan as it
"! comes (kind UNKNOWN), and the process reads the container itself.
"!
"! The posting reads the container again and sets the status only when it
"! does not have it yet - a repeated posting of the same work changes
"! nothing. The backend is reached through zcerp_if_wm_mob_kan_backend
"! only; the process is the container step itself (z2ui5_if_mob_step).
"! Nothing of it has run on an ERP system.
CLASS zcerp_cl_wm_mob_kan DEFINITION
  PUBLIC
  FINAL
  CREATE PUBLIC.

  PUBLIC SECTION.

    INTERFACES z2ui5_if_mob_process.
    INTERFACES z2ui5_if_mob_proposal.
    INTERFACES z2ui5_if_mob_step.

    CONSTANTS:
      "! the ids of the variants - each a process of its own
      BEGIN OF c_id,
        empty TYPE string VALUE `WM_KANBAN_EMPTY`,
        full  TYPE string VALUE `WM_KANBAN_FULL`,
      END OF c_id.

    "! the object the container step collects: the kanban id
    CONSTANTS c_object_kanban TYPE string VALUE `KANBAN`.

    CONSTANTS:
      BEGIN OF c_step,
        kanban   TYPE string VALUE `KANBAN`,
        quantity TYPE string VALUE `QUANTITY`,
      END OF c_step.

    "! @parameter iv_id      | a value of c_id
    "! @parameter io_backend | the system - not supplied:
    "!                         zcerp_cl_wm_mob_kan_backend (business-api)
    METHODS constructor
      IMPORTING
        iv_id      TYPE string
        io_backend TYPE REF TO zcerp_if_wm_mob_kan_backend OPTIONAL.

    "! The status as the worker reads it.
    "! @parameter iv_status | a value of zcerp_if_wm_mob_kan_backend=>c_status
    CLASS-METHODS status_text
      IMPORTING
        iv_status     TYPE string
      RETURNING
        VALUE(result) TYPE string.

  PROTECTED SECTION.
  PRIVATE SECTION.

    TYPES:
      " the containers read in this roundtrip
      BEGIN OF ty_s_buffer,
        kanban      TYPE string,
        found       TYPE abap_bool,
        s_container TYPE zcerp_if_wm_mob_kan_backend=>ty_s_container,
      END OF ty_s_buffer.
    TYPES ty_t_buffer TYPE STANDARD TABLE OF ty_s_buffer WITH EMPTY KEY.

    DATA mv_id      TYPE string.
    DATA mo_backend TYPE REF TO zcerp_if_wm_mob_kan_backend.
    DATA mt_step    TYPE z2ui5_if_mob_process=>ty_t_step.
    DATA mt_buffer  TYPE ty_t_buffer.

    " the container; raises when it cannot be read
    METHODS container_get
      IMPORTING
        iv_kanban    TYPE string
        iv_fresh     TYPE abap_bool DEFAULT abap_false
      EXPORTING
        ev_found     TYPE abap_bool
        es_container TYPE zcerp_if_wm_mob_kan_backend=>ty_s_container
      RAISING
        z2ui5_cx_mob_error.

    " why the container cannot get the status of the variant - initial: it can
    METHODS refusal
      IMPORTING
        is_container  TYPE zcerp_if_wm_mob_kan_backend=>ty_s_container
      RETURNING
        VALUE(result) TYPE string.

    " the status the variant sets
    METHODS target_status
      RETURNING
        VALUE(result) TYPE string.

    METHODS value_get
      IMPORTING
        is_context    TYPE z2ui5_if_mob_types=>ty_s_context
        iv_object     TYPE string
      RETURNING
        VALUE(result) TYPE z2ui5_if_mob_types=>ty_s_value.

    METHODS quantity_text
      IMPORTING
        iv_quantity   TYPE zcerp_if_wm_mob_kan_backend=>ty_quantity
      RETURNING
        VALUE(result) TYPE string.

ENDCLASS.


CLASS zcerp_cl_wm_mob_kan IMPLEMENTATION.

  METHOD constructor.

    mv_id = to_upper( iv_id ).
    IF mv_id <> c_id-empty AND mv_id <> c_id-full.
      mv_id = c_id-empty.
    ENDIF.
    mo_backend = io_backend.
    IF mo_backend IS NOT BOUND.
      mo_backend = NEW zcerp_cl_wm_mob_kan_backend( ).
    ENDIF.

    INSERT me INTO TABLE mt_step.
    IF mv_id = c_id-full.
      INSERT NEW z2ui5_cl_mob_step_verify( iv_id          = c_step-quantity
                                              iv_object      = z2ui5_if_mob_types=>c_object-quantity
                                              it_kind        = VALUE #( ( z2ui5_if_mob_types=>c_kind-quantity ) )
                                              iv_instruction = `Confirm the quantity in the container (kanban quantity &1)`
                                              io_proposal    = me ) INTO TABLE mt_step.
    ENDIF.

  ENDMETHOD.

  METHOD z2ui5_if_mob_process~describe.

    DATA(lt_object) = VALUE z2ui5_if_mob_types=>ty_t_profile_object(
        ( object     = c_object_kanban
          verify     = abap_true
          changeable = abap_true ) ).
    IF mv_id = c_id-full.
      INSERT VALUE #( object     = z2ui5_if_mob_types=>c_object-quantity
                      verify     = abap_true
                      changeable = abap_true ) INTO TABLE lt_object.
    ENDIF.

    result = VALUE #( id                = mv_id
                      area              = zcerp_cl_99_mob_hosts=>cs_module-wm
                      title             = COND #( WHEN mv_id = c_id-full
                                                  THEN `Report kanban full`
                                                  ELSE `Report kanban empty` )
                      kind              = z2ui5_if_mob_types=>c_process_kind-posting
                      needs_resource    = abap_false
                      sort              = COND #( WHEN mv_id = c_id-full THEN 61 ELSE 60 )
                      s_default_profile = VALUE #( t_object = lt_object ) ).

  ENDMETHOD.

  METHOD z2ui5_if_mob_process~get_steps.

    result = mt_step.

  ENDMETHOD.

  METHOD z2ui5_if_mob_process~fetch_work.

    " the worker brings the work: the card in the hand
    CLEAR: cs_context-warehouse_order, cs_context-warehouse_task.

  ENDMETHOD.

  METHOD z2ui5_if_mob_proposal~get_proposal.

    result-object = iv_object.
    IF iv_object <> z2ui5_if_mob_types=>c_object-quantity.
      RETURN.
    ENDIF.

    DATA(lv_kanban) = value_get( is_context = is_context
                                 iv_object  = c_object_kanban )-value.
    IF lv_kanban IS INITIAL.
      RETURN.
    ENDIF.
    container_get( EXPORTING iv_kanban    = lv_kanban
                   IMPORTING ev_found     = DATA(lv_found)
                             es_container = DATA(ls_container) ).
    IF lv_found = abap_false OR ls_container-quantity <= 0.
      RETURN.
    ENDIF.
    result-value = quantity_text( ls_container-quantity ).
    result-unit  = ls_container-unit.

  ENDMETHOD.

  METHOD z2ui5_if_mob_step~describe.

    result = VALUE #( id          = c_step-kanban
                      object      = c_object_kanban
                      instruction = `Scan the kanban card of the container`
                      t_kind      = VALUE #( ( z2ui5_if_mob_types=>c_kind-unknown ) ) ).

  ENDMETHOD.

  METHOD z2ui5_if_mob_step~is_needed.

    result = abap_true.

  ENDMETHOD.

  METHOD z2ui5_if_mob_step~on_token.

    DATA(lv_kanban) = condense( is_token-value ).
    IF lv_kanban IS INITIAL.
      result-status  = z2ui5_if_mob_types=>c_step_status-error.
      result-message = `Nothing was scanned`.
      RETURN.
    ENDIF.

    container_get( EXPORTING iv_kanban    = lv_kanban
                   IMPORTING ev_found     = DATA(lv_found)
                             es_container = DATA(ls_container) ).
    IF lv_found = abap_false.
      result-status  = z2ui5_if_mob_types=>c_step_status-error.
      result-message = |Kanban { lv_kanban } is not known|.
      RETURN.
    ENDIF.

    DATA(lv_refusal) = refusal( ls_container ).
    IF lv_refusal IS NOT INITIAL.
      result-status  = z2ui5_if_mob_types=>c_step_status-error.
      result-message = lv_refusal.
      RETURN.
    ENDIF.

    result-status = z2ui5_if_mob_types=>c_step_status-done.
    result-value  = ls_container-kanban.

  ENDMETHOD.

  METHOD z2ui5_if_mob_process~post.

    DATA ls_result   TYPE zcerp_if_wm_mob_kan_backend=>ty_s_result.
    DATA lv_is_error TYPE abap_bool.
    DATA lt_message  TYPE string_table.
    DATA lv_quantity TYPE zcerp_if_wm_mob_kan_backend=>ty_quantity.

    DATA(lv_kanban) = condense( value_get( is_context = is_context
                                           iv_object  = c_object_kanban )-value ).
    DATA(ls_quantity) = value_get( is_context = is_context
                                   iv_object  = z2ui5_if_mob_types=>c_object-quantity ).
    IF lv_kanban IS INITIAL OR ( mv_id = c_id-full AND ls_quantity-value IS INITIAL ).
      RAISE EXCEPTION TYPE z2ui5_cx_mob_error
        EXPORTING
          text = `Not everything is scanned - nothing posted`.
    ENDIF.
    IF mv_id = c_id-full.
      TRY.
          lv_quantity = condense( ls_quantity-value ).
        CATCH cx_sy_conversion_error INTO DATA(lx_conversion).
          RAISE EXCEPTION TYPE z2ui5_cx_mob_error
            EXPORTING
              text     = |{ ls_quantity-value } is not a quantity - nothing posted|
              previous = lx_conversion.
      ENDTRY.
    ENDIF.

    " read again: a container a repeated attempt already reported is refused
    container_get( EXPORTING iv_kanban    = lv_kanban
                             iv_fresh     = abap_true
                   IMPORTING ev_found     = DATA(lv_found)
                             es_container = DATA(ls_container) ).
    IF lv_found = abap_false.
      result-is_error = abap_true.
      INSERT |Kanban { lv_kanban } is not known - nothing posted| INTO TABLE result-t_message.
      RETURN.
    ENDIF.
    DATA(lv_refusal) = refusal( ls_container ).
    IF lv_refusal IS NOT INITIAL.
      result-is_error = abap_true.
      INSERT |{ lv_refusal } - nothing posted| INTO TABLE result-t_message.
      RETURN.
    ENDIF.

    " the kanban quantity needs no actual quantity
    IF lv_quantity = ls_container-quantity.
      CLEAR lv_quantity.
    ENDIF.
    mo_backend->set_status( EXPORTING iv_kanban   = ls_container-kanban
                                      iv_status   = target_status( )
                                      iv_quantity = lv_quantity
                                      iv_unit     = COND #( WHEN ls_quantity-unit IS NOT INITIAL
                                                            THEN to_upper( ls_quantity-unit )
                                                            ELSE ls_container-unit )
                            IMPORTING es_result   = ls_result
                                      ev_is_error = lv_is_error
                                      et_message  = lt_message ).
    result-is_error = lv_is_error.
    IF lv_is_error = abap_true.
      result-t_message = lt_message.
      RETURN.
    ENDIF.

    INSERT |Kanban { ls_container-kanban } is { status_text( ls_result-status ) }| INTO TABLE result-t_message.
    IF ls_result-replenishment IS NOT INITIAL.
      INSERT |Replenishment triggered: { ls_result-replenishment }| INTO TABLE result-t_message.
    ENDIF.

    DATA(lv_group) = |Kanban { ls_container-kanban }|.
    result-t_display = VALUE #( ( group = lv_group
                                  label = `Control cycle`
                                  value = |{ ls_container-control_cycle } / container { ls_container-position }| )
                                ( group = lv_group
                                  label = `Material`
                                  value = ls_container-material )
                                ( group = lv_group
                                  label = `Supply area`
                                  value = |{ ls_container-supply_area } (plant { ls_container-plant })| )
                                ( group = lv_group
                                  label = `Status`
                                  value = |from { status_text( ls_container-status ) } to { status_text( ls_result-status ) }| ) ).
    IF mv_id = c_id-full.
      INSERT VALUE #( group = lv_group
                      label = `Quantity`
                      value = quantity_text( COND #( WHEN lv_quantity > 0 THEN lv_quantity ELSE ls_container-quantity ) )
                      unit  = ls_container-unit ) INTO TABLE result-t_display.
    ENDIF.
    IF ls_result-replenishment IS NOT INITIAL.
      INSERT VALUE #( group = lv_group
                      label = `Replenishment`
                      value = ls_result-replenishment ) INTO TABLE result-t_display.
    ENDIF.

  ENDMETHOD.

  METHOD container_get.

    DATA lv_is_error TYPE abap_bool.
    DATA lt_message  TYPE string_table.

    CLEAR: ev_found, es_container.
    DATA(lv_key) = zabaputil_cl_util_util_context=>conv_alpha_out( condense( iv_kanban ) ).

    IF iv_fresh = abap_false.
      READ TABLE mt_buffer INTO DATA(ls_buffer) WITH KEY kanban = lv_key.
      IF sy-subrc = 0.
        ev_found     = ls_buffer-found.
        es_container = ls_buffer-s_container.
        RETURN.
      ENDIF.
    ENDIF.

    mo_backend->read_container( EXPORTING iv_kanban    = lv_key
                                IMPORTING ev_found     = ev_found
                                          es_container = es_container
                                          ev_is_error  = lv_is_error
                                          et_message   = lt_message ).
    IF lv_is_error = abap_true.
      RAISE EXCEPTION TYPE z2ui5_cx_mob_error
        EXPORTING
          text = COND #( WHEN lt_message IS NOT INITIAL
                         THEN lt_message[ 1 ]
                         ELSE |Kanban { lv_key } could not be read| ).
    ENDIF.

    DELETE mt_buffer WHERE kanban = lv_key.
    INSERT VALUE #( kanban      = lv_key
                    found       = ev_found
                    s_container = es_container ) INTO TABLE mt_buffer.

  ENDMETHOD.

  METHOD refusal.

    DATA(lv_text) = |Kanban { is_container-kanban } ({ is_container-material })|.
    IF is_container-status = target_status( ).
      result = |{ lv_text } is already { status_text( is_container-status ) }|.
      RETURN.
    ENDIF.
    IF mv_id = c_id-full.
      CASE is_container-status.
        WHEN zcerp_if_wm_mob_kan_backend=>c_status-in_use.
          result = |{ lv_text } is in use - report it empty first|.
        WHEN zcerp_if_wm_mob_kan_backend=>c_status-waiting.
          result = |{ lv_text } is waiting - not in circulation|.
      ENDCASE.
    ENDIF.

  ENDMETHOD.

  METHOD target_status.

    result = COND #( WHEN mv_id = c_id-full
                     THEN zcerp_if_wm_mob_kan_backend=>c_status-full
                     ELSE zcerp_if_wm_mob_kan_backend=>c_status-empty ).

  ENDMETHOD.

  METHOD status_text.

    result = SWITCH #( iv_status
                       WHEN zcerp_if_wm_mob_kan_backend=>c_status-waiting    THEN `waiting`
                       WHEN zcerp_if_wm_mob_kan_backend=>c_status-empty      THEN `empty`
                       WHEN zcerp_if_wm_mob_kan_backend=>c_status-in_process THEN `in process`
                       WHEN zcerp_if_wm_mob_kan_backend=>c_status-in_transit THEN `in transit`
                       WHEN zcerp_if_wm_mob_kan_backend=>c_status-full       THEN `full`
                       WHEN zcerp_if_wm_mob_kan_backend=>c_status-in_use     THEN `in use`
                       ELSE |Status { iv_status }| ).

  ENDMETHOD.

  METHOD value_get.

    READ TABLE is_context-t_value INTO result WITH KEY object = iv_object.
    IF sy-subrc <> 0.
      CLEAR result.
    ENDIF.

  ENDMETHOD.

  METHOD quantity_text.

    result = zabaputil_cl_util_util_context=>conv_number_to_string_short( val         = iv_quantity
                                                                          sep_decimal = '.' ).

  ENDMETHOD.

ENDCLASS.
