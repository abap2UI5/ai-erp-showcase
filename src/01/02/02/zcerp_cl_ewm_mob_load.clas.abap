"! Process "Load list" of the scanner app (Ladeliste): the worker scans
"! the transport - or its tour, or one of its deliveries - and then the
"! handling units as they go onto the vehicle. Every handling unit is a
"! posting of its own: it is reported as loaded without a warehouse task
"! (zabaputil_if_bus_ewm_hu=>load). The display shows per delivery what is
"! loaded and what is open; tapping the transport goes on with the next
"! handling unit.
"!
"! A handling unit of another transport, or one loaded already, is refused
"! by the step - the guard against loading the wrong goods. The
"! transport must be loading (Start shipping, zcerp_cl_ewm_mob_shs).
"!
"! The process is the handling unit step itself (z2ui5_if_mob_step), as
"! the step needs the transport the process reads. The backend is reached
"! through zcerp_if_ewm_mob_ship_backend only. Nothing of it has run on an
"! ERP system.
CLASS zcerp_cl_ewm_mob_load DEFINITION
  PUBLIC
  FINAL
  CREATE PUBLIC.

  PUBLIC SECTION.

    INTERFACES z2ui5_if_mob_process.
    INTERFACES z2ui5_if_mob_step.

    CONSTANTS c_id TYPE string VALUE `SHIP_LOAD`.
    CONSTANTS c_step_hu TYPE string VALUE `HU`.

    "! @parameter io_backend | the warehouse - not supplied:
    "!                         zcerp_cl_ewm_mob_ship_backend (business-api)
    METHODS constructor
      IMPORTING
        io_backend TYPE REF TO zcerp_if_ewm_mob_ship_backend OPTIONAL.

    "! What a transport shows after a handling unit: per delivery the
    "! handling units loaded and open, and the transport to tap for the next.
    CLASS-METHODS display
      IMPORTING
        is_transport  TYPE zcerp_if_ewm_mob_ship_backend=>ty_s_transport
      RETURNING
        VALUE(result) TYPE z2ui5_if_mob_types=>ty_t_display.

  PROTECTED SECTION.
  PRIVATE SECTION.

    DATA mo_backend TYPE REF TO zcerp_if_ewm_mob_ship_backend.
    DATA mo_tu      TYPE REF TO zcerp_cl_ewm_mob_ship_tu.
    DATA mt_step    TYPE z2ui5_if_mob_process=>ty_t_step.

    CLASS-METHODS plain
      IMPORTING
        iv_value      TYPE string
      RETURNING
        VALUE(result) TYPE string.

ENDCLASS.


CLASS zcerp_cl_ewm_mob_load IMPLEMENTATION.

  METHOD constructor.

    mo_backend = io_backend.
    IF mo_backend IS NOT BOUND.
      mo_backend = NEW zcerp_cl_ewm_mob_ship_backend( ).
    ENDIF.
    mo_tu = NEW #( iv_mode    = zcerp_cl_ewm_mob_ship_tu=>c_mode-load
                   io_backend = mo_backend ).
    INSERT mo_tu INTO TABLE mt_step.
    INSERT me INTO TABLE mt_step.

  ENDMETHOD.

  METHOD z2ui5_if_mob_process~describe.

    result = VALUE #( id                = c_id
                      area              = zcerp_cl_99_mob_hosts=>cs_module-ewm
                      title             = `Load list`
                      kind              = z2ui5_if_mob_types=>c_process_kind-posting
                      needs_resource    = abap_false
                      sort              = 71
                      s_default_profile = VALUE #(
                          t_object = VALUE #( ( object     = zcerp_cl_ewm_mob_ship_tu=>c_object
                                                verify     = abap_true
                                                changeable = abap_true )
                                              ( object     = z2ui5_if_mob_types=>c_object-source_hu
                                                verify     = abap_true
                                                changeable = abap_true ) ) ) ).

  ENDMETHOD.

  METHOD z2ui5_if_mob_process~get_steps.

    result = mt_step.

  ENDMETHOD.

  METHOD z2ui5_if_mob_process~fetch_work.

    " ad-hoc work: the worker brings the transport
    CLEAR: cs_context-warehouse_order, cs_context-warehouse_task.

  ENDMETHOD.

  METHOD z2ui5_if_mob_step~describe.

    result = VALUE #( id          = c_step_hu
                      object      = z2ui5_if_mob_types=>c_object-source_hu
                      instruction = `Scan the handling unit going onto the vehicle`
                      t_kind      = VALUE #( ( z2ui5_if_mob_types=>c_kind-hu ) ) ).

  ENDMETHOD.

  METHOD z2ui5_if_mob_step~is_needed.

    result = abap_true.

  ENDMETHOD.

  METHOD z2ui5_if_mob_step~on_token.

    DATA(lv_hu) = condense( is_token-value ).
    IF lv_hu IS INITIAL.
      result-status  = z2ui5_if_mob_types=>c_step_status-error.
      result-message = `Nothing was scanned`.
      RETURN.
    ENDIF.

    DATA(ls_transport) = mo_tu->read_collected( is_context ).
    LOOP AT ls_transport-t_hu INTO DATA(ls_hu).
      IF plain( ls_hu-hu ) = plain( lv_hu ).
        DATA(lv_found) = abap_true.
        EXIT.
      ENDIF.
    ENDLOOP.

    IF lv_found = abap_false.
      result-status  = z2ui5_if_mob_types=>c_step_status-error.
      result-message = |Handling unit { lv_hu } does not belong to transport { ls_transport-transport } - do not load it|.
    ELSEIF ls_hu-loaded = abap_true.
      result-status  = z2ui5_if_mob_types=>c_step_status-error.
      result-message = |Handling unit { lv_hu } is loaded already|.
    ELSE.
      result-status = z2ui5_if_mob_types=>c_step_status-done.
      result-value  = ls_hu-hu.
    ENDIF.

  ENDMETHOD.

  METHOD z2ui5_if_mob_process~post.

    DATA lv_is_error TYPE abap_bool.
    DATA lt_message  TYPE string_table.

    DATA(ls_transport) = mo_tu->read_collected( is_context = is_context
                                                iv_fresh   = abap_true ).
    READ TABLE is_context-t_value INTO DATA(ls_value)
         WITH KEY object = z2ui5_if_mob_types=>c_object-source_hu.
    IF sy-subrc <> 0 OR ls_value-value IS INITIAL.
      RAISE EXCEPTION TYPE z2ui5_cx_mob_error
        EXPORTING
          text = `Scan the handling unit first - nothing posted`.
    ENDIF.
    DATA(lv_hu) = ls_value-value.

    " loaded by an earlier attempt: not loaded twice
    IF NOT line_exists( ls_transport-t_hu[ hu = lv_hu loaded = abap_true ] ).
      mo_backend->load_hu( EXPORTING iv_warehouse = is_context-warehouse
                                     is_transport = ls_transport
                                     iv_hu        = lv_hu
                           IMPORTING ev_is_error  = lv_is_error
                                     et_message   = lt_message ).
      IF lv_is_error = abap_true.
        result-is_error  = abap_true.
        result-t_message = lt_message.
        RETURN.
      ENDIF.
      ls_transport = mo_tu->read_collected( is_context = is_context
                                            iv_fresh   = abap_true ).
    ENDIF.

    DATA(lv_open) = lines( zcerp_cl_ewm_mob_ship_tu=>open_hus( ls_transport ) ).
    DATA(lv_all)  = lines( ls_transport-t_hu ).
    INSERT |Handling unit { lv_hu } loaded - { lv_all - lv_open } of { lv_all } on transport { ls_transport-transport }|
           INTO TABLE result-t_message.
    IF lv_open = 0.
      INSERT |Everything is loaded - finish the shipping of transport { ls_transport-transport }| INTO TABLE result-t_message.
    ENDIF.
    result-t_display = display( ls_transport ).

  ENDMETHOD.

  METHOD display.

    DATA(lv_open) = lines( zcerp_cl_ewm_mob_ship_tu=>open_hus( is_transport ) ).
    IF lv_open > 0.
      INSERT VALUE #( group      = |Transport { is_transport-transport }|
                      label      = `Next handling unit`
                      value      = |{ lv_open } open|
                      link_kind  = z2ui5_if_mob_types=>c_kind-unknown
                      link_value = is_transport-transport ) INTO TABLE result.
    ENDIF.

    LOOP AT is_transport-t_hu INTO DATA(ls_hu).
      INSERT VALUE #( group = |Delivery { ls_hu-delivery }|
                      label = ls_hu-hu
                      value = COND #( WHEN ls_hu-loaded = abap_true THEN `loaded` ELSE `open` ) ) INTO TABLE result.
    ENDLOOP.

  ENDMETHOD.

  METHOD plain.

    result = to_upper( condense( iv_value ) ).
    SHIFT result LEFT DELETING LEADING `0`.

  ENDMETHOD.

ENDCLASS.
