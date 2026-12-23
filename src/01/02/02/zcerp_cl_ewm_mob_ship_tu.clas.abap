"! The first step of the four shipping processes: the transport. It takes
"! what the worker scans or types - the number of the transportation
"! unit, its tour (external number) or the number of one of its
"! deliveries - and keeps the number of the transportation unit. What it
"! refuses depends on the process (c_mode):
"! <ul>
"! <li>START (Start shipping): a transport that is loading or further</li>
"! <li>LOAD (Load list): a transport that is not loading</li>
"! <li>LASH (Load securing): a transport that is neither loading nor loaded</li>
"! <li>FINISH (Finish shipping): a transport that is not loading or
"! loaded, has no deliveries or handling units not loaded yet. Missing
"! load securing material or a delivery note not known to be signed is
"! asked - the worker may finish all the same</li>
"! </ul>
"! A value that is no transport is refused with the open transports of
"! the warehouse, so the worker sees what there is. The transport is read
"! once per value and instance (read( )); the processes read it through
"! the step as well.
CLASS zcerp_cl_ewm_mob_ship_tu DEFINITION
  PUBLIC
  FINAL
  CREATE PUBLIC.

  PUBLIC SECTION.

    INTERFACES z2ui5_if_mob_step.

    "! the object the step collects: the number of the transportation unit
    CONSTANTS c_object TYPE string VALUE `TRANSPORT`.

    CONSTANTS:
      BEGIN OF c_mode,
        start  TYPE string VALUE `START`,
        load   TYPE string VALUE `LOAD`,
        lash   TYPE string VALUE `LASH`,
        finish TYPE string VALUE `FINISH`,
      END OF c_mode.

    CONSTANTS:
      BEGIN OF c_question,
        finish_anyway TYPE string VALUE `FINISH_ANYWAY`,
      END OF c_question.

    "! @parameter iv_mode    | a value of c_mode
    "! @parameter io_backend | the warehouse of the process
    METHODS constructor
      IMPORTING
        iv_mode    TYPE string
        io_backend TYPE REF TO zcerp_if_ewm_mob_ship_backend.

    "! The transport of a value as scanned.
    "! @parameter iv_fresh | abap_true: read again, not from the buffer
    "! @parameter result   | initial: there is no such transport
    "! @raising z2ui5_cx_mob_error | the warehouse could not be read
    METHODS read
      IMPORTING
        iv_warehouse  TYPE string
        iv_value      TYPE string
        iv_fresh      TYPE abap_bool DEFAULT abap_false
      RETURNING
        VALUE(result) TYPE zcerp_if_ewm_mob_ship_backend=>ty_s_transport
      RAISING
        z2ui5_cx_mob_error.

    "! The transport the step collected in the context.
    "! @raising z2ui5_cx_mob_error | none collected, or it cannot be read
    METHODS read_collected
      IMPORTING
        is_context    TYPE z2ui5_if_mob_types=>ty_s_context
        iv_fresh      TYPE abap_bool DEFAULT abap_false
      RETURNING
        VALUE(result) TYPE zcerp_if_ewm_mob_ship_backend=>ty_s_transport
      RAISING
        z2ui5_cx_mob_error.

    "! The status of a transport as a word for the worker.
    CLASS-METHODS status_text
      IMPORTING
        iv_status     TYPE string
      RETURNING
        VALUE(result) TYPE string.

    "! The position of a status in the order it is reached - 0: unknown.
    CLASS-METHODS status_rank
      IMPORTING
        iv_status     TYPE string
      RETURNING
        VALUE(result) TYPE i.

    "! The handling units of a transport not loaded yet.
    CLASS-METHODS open_hus
      IMPORTING
        is_transport  TYPE zcerp_if_ewm_mob_ship_backend=>ty_s_transport
      RETURNING
        VALUE(result) TYPE zcerp_if_ewm_mob_ship_backend=>ty_t_hu.

    "! The delivery notes not known to be signed.
    CLASS-METHODS unsigned
      IMPORTING
        is_transport  TYPE zcerp_if_ewm_mob_ship_backend=>ty_s_transport
      RETURNING
        VALUE(result) TYPE string_table.

  PROTECTED SECTION.
  PRIVATE SECTION.

    TYPES:
      BEGIN OF ty_s_buffer,
        warehouse   TYPE string,
        value       TYPE string,
        s_transport TYPE zcerp_if_ewm_mob_ship_backend=>ty_s_transport,
      END OF ty_s_buffer.
    TYPES ty_t_buffer TYPE STANDARD TABLE OF ty_s_buffer WITH EMPTY KEY.

    DATA mv_mode    TYPE string.
    DATA mo_backend TYPE REF TO zcerp_if_ewm_mob_ship_backend.
    DATA mt_buffer  TYPE ty_t_buffer.

    " the refusal of a value that is no transport, with the open ones
    METHODS unknown_text
      IMPORTING
        iv_warehouse  TYPE string
        iv_value      TYPE string
      RETURNING
        VALUE(result) TYPE string
      RAISING
        z2ui5_cx_mob_error.

    " what the mode refuses - initial: nothing
    METHODS refusal
      IMPORTING
        is_transport  TYPE zcerp_if_ewm_mob_ship_backend=>ty_s_transport
      RETURNING
        VALUE(result) TYPE string.

    " what finishing asks about - initial: nothing
    METHODS finish_question
      IMPORTING
        iv_warehouse  TYPE string
        is_transport  TYPE zcerp_if_ewm_mob_ship_backend=>ty_s_transport
      RETURNING
        VALUE(result) TYPE string
      RAISING
        z2ui5_cx_mob_error.

ENDCLASS.


CLASS zcerp_cl_ewm_mob_ship_tu IMPLEMENTATION.

  METHOD constructor.

    mv_mode    = to_upper( iv_mode ).
    mo_backend = io_backend.

  ENDMETHOD.

  METHOD z2ui5_if_mob_step~describe.

    result = VALUE #( id          = c_object
                      object      = c_object
                      instruction = SWITCH #( mv_mode
                                              WHEN c_mode-start  THEN `Scan the transport or tour to load`
                                              WHEN c_mode-load   THEN `Scan the transport, tour or delivery being loaded`
                                              WHEN c_mode-lash   THEN `Scan the transport to secure`
                                              ELSE                    `Scan the transport to finish` )
                      t_kind      = VALUE #( ( z2ui5_if_mob_types=>c_kind-unknown ) ) ).

  ENDMETHOD.

  METHOD z2ui5_if_mob_step~is_needed.

    result = abap_true.

  ENDMETHOD.

  METHOD z2ui5_if_mob_step~on_token.

    DATA(lv_value) = condense( is_token-value ).
    IF lv_value IS INITIAL.
      result-status  = z2ui5_if_mob_types=>c_step_status-error.
      result-message = `Nothing was scanned`.
      RETURN.
    ENDIF.

    DATA(ls_transport) = read( iv_warehouse = is_context-warehouse
                               iv_value     = lv_value ).
    IF ls_transport IS INITIAL.
      result-status  = z2ui5_if_mob_types=>c_step_status-error.
      result-message = unknown_text( iv_warehouse = is_context-warehouse
                                     iv_value     = lv_value ).
      RETURN.
    ENDIF.

    result-message = refusal( ls_transport ).
    IF result-message IS NOT INITIAL.
      result-status = z2ui5_if_mob_types=>c_step_status-error.
      RETURN.
    ENDIF.

    IF mv_mode = c_mode-finish.
      DATA(lv_question) = finish_question( iv_warehouse = is_context-warehouse
                                           is_transport = ls_transport ).
      IF lv_question IS NOT INITIAL.
        " yes: finished all the same
        CASE iv_answer.
          WHEN z2ui5_if_mob_types=>c_answer-yes.
            result-message = lv_question.
          WHEN z2ui5_if_mob_types=>c_answer-no.
            result-status  = z2ui5_if_mob_types=>c_step_status-error.
            result-message = |Transport { ls_transport-transport } is not finished|.
            RETURN.
          WHEN OTHERS.
            result-status     = z2ui5_if_mob_types=>c_step_status-question.
            result-s_question = VALUE #( id   = c_question-finish_anyway
                                         text = lv_question ).
            RETURN.
        ENDCASE.
      ENDIF.
    ENDIF.

    result-status = z2ui5_if_mob_types=>c_step_status-done.
    result-value  = ls_transport-transport.

  ENDMETHOD.

  METHOD read.

    DATA lv_is_error TYPE abap_bool.
    DATA lt_message  TYPE string_table.

    DATA(lv_value) = to_upper( condense( iv_value ) ).
    IF iv_fresh = abap_false.
      READ TABLE mt_buffer INTO DATA(ls_buffer) WITH KEY warehouse = iv_warehouse
                                                         value     = lv_value.
      IF sy-subrc = 0.
        result = ls_buffer-s_transport.
        RETURN.
      ENDIF.
    ENDIF.

    mo_backend->read_transport( EXPORTING iv_warehouse = iv_warehouse
                                          iv_value     = lv_value
                                IMPORTING es_transport = result
                                          ev_is_error  = lv_is_error
                                          et_message   = lt_message ).
    IF lv_is_error = abap_true.
      RAISE EXCEPTION TYPE z2ui5_cx_mob_error
        EXPORTING
          text = COND #( WHEN lt_message IS NOT INITIAL
                         THEN lt_message[ 1 ]
                         ELSE |Transport { lv_value } could not be read| ).
    ENDIF.

    DELETE mt_buffer WHERE warehouse = iv_warehouse AND value = lv_value.
    INSERT VALUE #( warehouse   = iv_warehouse
                    value       = lv_value
                    s_transport = result ) INTO TABLE mt_buffer.

  ENDMETHOD.

  METHOD read_collected.

    READ TABLE is_context-t_value INTO DATA(ls_value) WITH KEY object = c_object.
    IF sy-subrc <> 0 OR ls_value-value IS INITIAL.
      RAISE EXCEPTION TYPE z2ui5_cx_mob_error
        EXPORTING
          text = `Scan the transport first`.
    ENDIF.

    result = read( iv_warehouse = is_context-warehouse
                   iv_value     = ls_value-value
                   iv_fresh     = iv_fresh ).
    IF result IS INITIAL.
      RAISE EXCEPTION TYPE z2ui5_cx_mob_error
        EXPORTING
          text = |Transport { ls_value-value } is gone - it may have departed|.
    ENDIF.

  ENDMETHOD.

  METHOD status_text.

    result = SWITCH #( iv_status
                       WHEN zcerp_if_ewm_mob_ship_backend=>c_status-planned  THEN `planned`
                       WHEN zcerp_if_ewm_mob_ship_backend=>c_status-arrived  THEN `arrived`
                       WHEN zcerp_if_ewm_mob_ship_backend=>c_status-docked   THEN `docked`
                       WHEN zcerp_if_ewm_mob_ship_backend=>c_status-loading  THEN `loading`
                       WHEN zcerp_if_ewm_mob_ship_backend=>c_status-loaded   THEN `loaded`
                       WHEN zcerp_if_ewm_mob_ship_backend=>c_status-departed THEN `departed`
                       ELSE                                                       iv_status ).

  ENDMETHOD.

  METHOD status_rank.

    result = SWITCH #( iv_status
                       WHEN zcerp_if_ewm_mob_ship_backend=>c_status-planned  THEN 1
                       WHEN zcerp_if_ewm_mob_ship_backend=>c_status-arrived  THEN 2
                       WHEN zcerp_if_ewm_mob_ship_backend=>c_status-docked   THEN 3
                       WHEN zcerp_if_ewm_mob_ship_backend=>c_status-loading  THEN 4
                       WHEN zcerp_if_ewm_mob_ship_backend=>c_status-loaded   THEN 5
                       WHEN zcerp_if_ewm_mob_ship_backend=>c_status-departed THEN 6
                       ELSE                                                       0 ).

  ENDMETHOD.

  METHOD open_hus.

    result = VALUE #( FOR ls_hu IN is_transport-t_hu WHERE ( loaded = abap_false ) ( ls_hu ) ).

  ENDMETHOD.

  METHOD unsigned.

    LOOP AT is_transport-t_delivery INTO DATA(ls_delivery) WHERE signed = abap_false.
      INSERT ls_delivery-delivery INTO TABLE result.
    ENDLOOP.

  ENDMETHOD.

  METHOD unknown_text.

    DATA lt_transport TYPE zcerp_if_ewm_mob_ship_backend=>ty_t_transport.
    DATA lv_is_error  TYPE abap_bool.
    DATA lt_part      TYPE string_table.

    result = |{ iv_value } is no open transport, tour or delivery of one|.
    mo_backend->read_open( EXPORTING iv_warehouse = iv_warehouse
                           IMPORTING et_transport = lt_transport
                                     ev_is_error  = lv_is_error ).
    IF lv_is_error = abap_true OR lt_transport IS INITIAL.
      RETURN.
    ENDIF.

    LOOP AT lt_transport INTO DATA(ls_transport) TO 5.
      INSERT |{ ls_transport-transport } ({ ls_transport-external }, { status_text( ls_transport-status ) })|
             INTO TABLE lt_part.
    ENDLOOP.
    result = |{ result }. Open: { concat_lines_of( table = lt_part
                                                   sep   = `, ` ) }|.

  ENDMETHOD.

  METHOD refusal.

    DATA(lv_rank) = status_rank( is_transport-status ).
    DATA(lv_text) = |Transport { is_transport-transport } is { status_text( is_transport-status ) }|.

    CASE mv_mode.
      WHEN c_mode-start.
        IF lv_rank >= status_rank( zcerp_if_ewm_mob_ship_backend=>c_status-loading ).
          result = |{ lv_text } already|.
        ENDIF.
      WHEN c_mode-load.
        IF lv_rank < status_rank( zcerp_if_ewm_mob_ship_backend=>c_status-loading ).
          result = |{ lv_text } - start shipping first|.
        ELSEIF lv_rank > status_rank( zcerp_if_ewm_mob_ship_backend=>c_status-loading ).
          result = |{ lv_text } - nothing more to load|.
        ENDIF.
      WHEN c_mode-lash.
        IF lv_rank < status_rank( zcerp_if_ewm_mob_ship_backend=>c_status-loading ).
          result = |{ lv_text } - start shipping first|.
        ELSEIF lv_rank > status_rank( zcerp_if_ewm_mob_ship_backend=>c_status-loaded ).
          result = |{ lv_text } already|.
        ENDIF.
      WHEN OTHERS.
        IF lv_rank < status_rank( zcerp_if_ewm_mob_ship_backend=>c_status-loading ).
          result = |{ lv_text } - start shipping first|.
        ELSEIF lv_rank > status_rank( zcerp_if_ewm_mob_ship_backend=>c_status-loaded ).
          result = |{ lv_text } already|.
        ELSEIF is_transport-t_delivery IS INITIAL.
          result = |Transport { is_transport-transport } has no deliveries|.
        ELSE.
          DATA(lt_open) = open_hus( is_transport ).
          IF lt_open IS NOT INITIAL.
            result = |{ lines( lt_open ) } of { lines( is_transport-t_hu ) } handling units are not loaded, | &&
                     |e.g. { lt_open[ 1 ]-hu } of delivery { lt_open[ 1 ]-delivery } - use the load list|.
          ENDIF.
        ENDIF.
    ENDCASE.

  ENDMETHOD.

  METHOD finish_question.

    DATA lt_lash     TYPE zcerp_if_ewm_mob_ship_backend=>ty_t_lash.
    DATA lv_is_error TYPE abap_bool.
    DATA lt_message  TYPE string_table.
    DATA lt_part     TYPE string_table.

    mo_backend->read_lash( EXPORTING iv_warehouse = iv_warehouse
                                     iv_transport = is_transport-transport
                           IMPORTING et_lash      = lt_lash
                                     ev_is_error  = lv_is_error
                                     et_message   = lt_message ).
    IF lv_is_error = abap_true.
      RAISE EXCEPTION TYPE z2ui5_cx_mob_error
        EXPORTING
          text = COND #( WHEN lt_message IS NOT INITIAL
                         THEN lt_message[ 1 ]
                         ELSE `The load securing material could not be read` ).
    ENDIF.
    IF lt_lash IS INITIAL.
      INSERT `no load securing material captured` INTO TABLE lt_part.
    ENDIF.

    " where it cannot be told, nobody is asked
    DATA(lt_unsigned) = VALUE string_table( FOR ls_delivery IN is_transport-t_delivery
                                            WHERE ( signed = abap_false AND signed_known = abap_true )
                                            ( ls_delivery-delivery ) ).
    IF lt_unsigned IS NOT INITIAL.
      INSERT |delivery note of { concat_lines_of( table = lt_unsigned
                                                  sep   = `, ` ) } not signed| INTO TABLE lt_part.
    ENDIF.

    IF lt_part IS INITIAL.
      RETURN.
    ENDIF.
    result = |Transport { is_transport-transport }: { concat_lines_of( table = lt_part
                                                                       sep   = `; ` ) }. Finish all the same?|.

  ENDMETHOD.

ENDCLASS.
