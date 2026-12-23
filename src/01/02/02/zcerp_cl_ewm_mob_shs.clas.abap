"! Process "Start shipping" of the scanner app: the
"! worker scans the transport or its tour, the door it is loaded at and
"! enters the license plate of the vehicle. The posting assigns the door,
"! notes the vehicle and sets the transport to loading - then the load
"! list (zcerp_cl_ewm_mob_load) takes the handling units.
"!
"! Door and vehicle are proposed from the transport; the worker may scan
"! another door - a door another transport is docked at is refused by the
"! posting. A transport that is loading already is refused by the first
"! step (zcerp_cl_ewm_mob_ship_tu).
"!
"! The backend is reached through zcerp_if_ewm_mob_ship_backend only.
"! Nothing of it has run on an ERP system.
CLASS zcerp_cl_ewm_mob_shs DEFINITION
  PUBLIC
  FINAL
  CREATE PUBLIC.

  PUBLIC SECTION.

    INTERFACES z2ui5_if_mob_process.
    INTERFACES z2ui5_if_mob_proposal.

    CONSTANTS c_id TYPE string VALUE `SHIP_START`.

    CONSTANTS:
      "! the objects of the process besides the transport
      BEGIN OF c_object,
        door    TYPE string VALUE `DOOR`,
        vehicle TYPE string VALUE `VEHICLE`,
      END OF c_object.

    "! @parameter io_backend | the warehouse - not supplied:
    "!                         zcerp_cl_ewm_mob_ship_backend (business-api)
    METHODS constructor
      IMPORTING
        io_backend TYPE REF TO zcerp_if_ewm_mob_ship_backend OPTIONAL.

  PROTECTED SECTION.
  PRIVATE SECTION.

    DATA mo_backend TYPE REF TO zcerp_if_ewm_mob_ship_backend.
    DATA mo_tu      TYPE REF TO zcerp_cl_ewm_mob_ship_tu.
    DATA mt_step    TYPE z2ui5_if_mob_process=>ty_t_step.

    METHODS value_get
      IMPORTING
        is_context    TYPE z2ui5_if_mob_types=>ty_s_context
        iv_object     TYPE string
      RETURNING
        VALUE(result) TYPE string.

ENDCLASS.


CLASS zcerp_cl_ewm_mob_shs IMPLEMENTATION.

  METHOD constructor.

    mo_backend = io_backend.
    IF mo_backend IS NOT BOUND.
      mo_backend = NEW zcerp_cl_ewm_mob_ship_backend( ).
    ENDIF.
    mo_tu = NEW #( iv_mode    = zcerp_cl_ewm_mob_ship_tu=>c_mode-start
                   io_backend = mo_backend ).

    INSERT mo_tu INTO TABLE mt_step.
    INSERT NEW z2ui5_cl_mob_step_verify( iv_id          = c_object-door
                                            iv_object      = c_object-door
                                            it_kind        = VALUE #( ( z2ui5_if_mob_types=>c_kind-unknown ) )
                                            iv_instruction = `Scan the door &1`
                                            io_proposal    = me ) INTO TABLE mt_step.
    INSERT NEW z2ui5_cl_mob_step_verify( iv_id          = c_object-vehicle
                                            iv_object      = c_object-vehicle
                                            it_kind        = VALUE #( ( z2ui5_if_mob_types=>c_kind-unknown ) )
                                            iv_instruction = `Enter the license plate of the vehicle &1`
                                            io_proposal    = me ) INTO TABLE mt_step.

  ENDMETHOD.

  METHOD z2ui5_if_mob_process~describe.

    " another door or vehicle than the transport has is asked, not refused
    result = VALUE #( id                = c_id
                      area              = zcerp_cl_99_mob_hosts=>cs_module-ewm
                      title             = `Start shipping`
                      kind              = z2ui5_if_mob_types=>c_process_kind-posting
                      needs_resource    = abap_false
                      sort              = 70
                      s_default_profile = VALUE #(
                          t_object = VALUE #( ( object     = zcerp_cl_ewm_mob_ship_tu=>c_object
                                                verify     = abap_true
                                                changeable = abap_true )
                                              ( object     = c_object-door
                                                verify     = abap_true
                                                changeable = abap_true )
                                              ( object     = c_object-vehicle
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

  METHOD z2ui5_if_mob_proposal~get_proposal.

    result-object = iv_object.
    IF value_get( is_context = is_context
                  iv_object  = zcerp_cl_ewm_mob_ship_tu=>c_object ) IS INITIAL.
      RETURN.
    ENDIF.

    DATA(ls_transport) = mo_tu->read_collected( is_context ).
    result-value = SWITCH #( iv_object
                             WHEN c_object-door    THEN ls_transport-door
                             WHEN c_object-vehicle THEN ls_transport-vehicle ).

  ENDMETHOD.

  METHOD z2ui5_if_mob_process~post.

    DATA lv_is_error TYPE abap_bool.
    DATA lt_message  TYPE string_table.

    DATA(ls_transport) = mo_tu->read_collected( is_context = is_context
                                                iv_fresh   = abap_true ).
    DATA(lv_door)    = to_upper( condense( value_get( is_context = is_context
                                                      iv_object  = c_object-door ) ) ).
    DATA(lv_vehicle) = to_upper( condense( value_get( is_context = is_context
                                                      iv_object  = c_object-vehicle ) ) ).
    IF lv_door IS INITIAL.
      RAISE EXCEPTION TYPE z2ui5_cx_mob_error
        EXPORTING
          text = `Scan the door first - nothing posted`.
    ENDIF.

    " started already, e.g. by an earlier attempt: nothing to do twice
    IF zcerp_cl_ewm_mob_ship_tu=>status_rank( ls_transport-status )
        < zcerp_cl_ewm_mob_ship_tu=>status_rank( zcerp_if_ewm_mob_ship_backend=>c_status-loading ).
      mo_backend->start_loading( EXPORTING iv_warehouse = is_context-warehouse
                                           is_transport = ls_transport
                                           iv_door      = lv_door
                                           iv_vehicle   = lv_vehicle
                                 IMPORTING ev_is_error  = lv_is_error
                                           et_message   = lt_message ).
      IF lv_is_error = abap_true.
        result-is_error  = abap_true.
        result-t_message = lt_message.
        RETURN.
      ENDIF.
    ENDIF.

    ls_transport = mo_tu->read_collected( is_context = is_context
                                          iv_fresh   = abap_true ).
    INSERT |Loading of transport { ls_transport-transport } started at door { ls_transport-door } - | &&
           |continue with the load list| INTO TABLE result-t_message.

    DATA(lv_group) = |Transport { ls_transport-transport }|.
    result-t_display = VALUE #( ( group = lv_group
                                  label = `Tour`
                                  value = ls_transport-external )
                                ( group = lv_group
                                  label = `Door`
                                  value = ls_transport-door )
                                ( group = lv_group
                                  label = `Vehicle`
                                  value = ls_transport-vehicle )
                                ( group = lv_group
                                  label = `Status`
                                  value = zcerp_cl_ewm_mob_ship_tu=>status_text( ls_transport-status ) )
                                ( group = lv_group
                                  label = `Deliveries`
                                  value = |{ lines( ls_transport-t_delivery ) }| )
                                ( group = lv_group
                                  label = `Handling units to load`
                                  value = |{ lines( zcerp_cl_ewm_mob_ship_tu=>open_hus( ls_transport ) ) }| ) ).

  ENDMETHOD.

  METHOD value_get.

    READ TABLE is_context-t_value INTO DATA(ls_value) WITH KEY object = iv_object.
    IF sy-subrc = 0.
      result = ls_value-value.
    ENDIF.

  ENDMETHOD.

ENDCLASS.
