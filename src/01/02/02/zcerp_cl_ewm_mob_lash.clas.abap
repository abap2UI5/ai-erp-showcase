"! Process "Load securing" of the scanner app (Ladungssicherung): the
"! worker scans the transport, then the load securing material - straps,
"! edge protectors, pallets, as scanned or typed - and its quantity. Each
"! line is a posting of its own: it is saved at the transport
"! (zcerp_ewm_lash) and the display shows all lines of the transport;
"! tapping the transport goes on with the next line. Finish shipping
"! (zcerp_cl_ewm_mob_she) asks when a transport has none.
"!
"! Set up per warehouse (z2ui5_if_mob_settings, process SHIP_LASH):
"! PLANT, STGE_LOC and COST_CENTER - with plant and cost center the line
"! is posted as consumption to the cost center (movement type 201) before
"! it is saved; not set up: only saved.
"!
"! Not covered: a photo of the secured load - the scanner app has no step
"! that takes a picture instead of a scan.
"!
"! The backend is reached through zcerp_if_ewm_mob_ship_backend only.
"! Nothing of it has run on an ERP system.
CLASS zcerp_cl_ewm_mob_lash DEFINITION
  PUBLIC
  FINAL
  CREATE PUBLIC.

  PUBLIC SECTION.

    INTERFACES z2ui5_if_mob_process.
    INTERFACES z2ui5_if_mob_proposal.

    CONSTANTS c_id TYPE string VALUE `SHIP_LASH`.
    "! the object of the material
    CONSTANTS c_object_material TYPE string VALUE `LASH_MATERIAL`.
    "! the unit of the quantity when the scan names none
    CONSTANTS c_unit TYPE string VALUE `PC`.

    CONSTANTS:
      "! the parameters of the consumption
      BEGIN OF c_parameter,
        plant       TYPE string VALUE `PLANT`,
        stge_loc    TYPE string VALUE `STGE_LOC`,
        cost_center TYPE string VALUE `COST_CENTER`,
      END OF c_parameter.

    "! @parameter io_backend  | the warehouse - not supplied:
    "!                          zcerp_cl_ewm_mob_ship_backend (business-api)
    "! @parameter io_settings | where the consumption is set up - not
    "!                          supplied: zcerp_cl_ewm_mob_settings
    METHODS constructor
      IMPORTING
        io_backend  TYPE REF TO zcerp_if_ewm_mob_ship_backend OPTIONAL
        io_settings TYPE REF TO z2ui5_if_mob_settings OPTIONAL.

  PROTECTED SECTION.
  PRIVATE SECTION.

    DATA mo_backend  TYPE REF TO zcerp_if_ewm_mob_ship_backend.
    DATA mo_settings TYPE REF TO z2ui5_if_mob_settings.
    DATA mo_tu       TYPE REF TO zcerp_cl_ewm_mob_ship_tu.
    DATA mt_step     TYPE z2ui5_if_mob_process=>ty_t_step.

    METHODS value_get
      IMPORTING
        is_context    TYPE z2ui5_if_mob_types=>ty_s_context
        iv_object     TYPE string
      RETURNING
        VALUE(result) TYPE z2ui5_if_mob_types=>ty_s_value.

    METHODS parameter
      IMPORTING
        iv_warehouse  TYPE string
        iv_name       TYPE string
      RETURNING
        VALUE(result) TYPE string.

ENDCLASS.


CLASS zcerp_cl_ewm_mob_lash IMPLEMENTATION.

  METHOD constructor.

    mo_backend = io_backend.
    IF mo_backend IS NOT BOUND.
      mo_backend = NEW zcerp_cl_ewm_mob_ship_backend( ).
    ENDIF.
    mo_settings = io_settings.
    IF mo_settings IS NOT BOUND.
      mo_settings = NEW zcerp_cl_ewm_mob_settings( ).
    ENDIF.
    mo_tu = NEW #( iv_mode    = zcerp_cl_ewm_mob_ship_tu=>c_mode-lash
                   io_backend = mo_backend ).

    INSERT mo_tu INTO TABLE mt_step.
    INSERT NEW z2ui5_cl_mob_step_verify( iv_id          = c_object_material
                                            iv_object      = c_object_material
                                            it_kind        = VALUE #( ( z2ui5_if_mob_types=>c_kind-unknown ) )
                                            iv_instruction = `Scan or enter the load securing material (straps, edge protectors, pallets)`
                                            iv_label       = `Load securing material`
                                            io_proposal    = me ) INTO TABLE mt_step.
    INSERT NEW z2ui5_cl_mob_step_verify( iv_id          = z2ui5_if_mob_types=>c_object-quantity
                                            iv_object      = z2ui5_if_mob_types=>c_object-quantity
                                            it_kind        = VALUE #( ( z2ui5_if_mob_types=>c_kind-quantity ) )
                                            iv_instruction = `Enter the quantity`
                                            io_proposal    = me
                                            iv_unit        = c_unit ) INTO TABLE mt_step.

  ENDMETHOD.

  METHOD z2ui5_if_mob_process~describe.

    result = VALUE #( id                = c_id
                      area              = zcerp_cl_99_mob_hosts=>cs_module-ewm
                      title             = `Load securing`
                      kind              = z2ui5_if_mob_types=>c_process_kind-posting
                      needs_resource    = abap_false
                      sort              = 72
                      s_default_profile = VALUE #(
                          t_object = VALUE #( ( object     = zcerp_cl_ewm_mob_ship_tu=>c_object
                                                verify     = abap_true
                                                changeable = abap_true )
                                              ( object     = c_object_material
                                                verify     = abap_true
                                                changeable = abap_true )
                                              ( object     = z2ui5_if_mob_types=>c_object-quantity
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

    " nothing to propose: material and quantity are what the worker uses
    result-object = iv_object.

  ENDMETHOD.

  METHOD z2ui5_if_mob_process~post.

    DATA lv_quantity TYPE zcerp_if_ewm_mob_ship_backend=>ty_quantity.
    DATA ls_lash     TYPE zcerp_if_ewm_mob_ship_backend=>ty_s_lash.
    DATA lt_lash     TYPE zcerp_if_ewm_mob_ship_backend=>ty_t_lash.
    DATA lv_is_error TYPE abap_bool.
    DATA lt_message  TYPE string_table.

    DATA(ls_transport) = mo_tu->read_collected( is_context ).
    DATA(lv_material) = to_upper( condense( value_get( is_context = is_context
                                                       iv_object  = c_object_material )-value ) ).
    DATA(ls_quantity) = value_get( is_context = is_context
                                   iv_object  = z2ui5_if_mob_types=>c_object-quantity ).
    IF lv_material IS INITIAL OR ls_quantity-value IS INITIAL.
      RAISE EXCEPTION TYPE z2ui5_cx_mob_error
        EXPORTING
          text = `Not everything is scanned - nothing saved`.
    ENDIF.
    TRY.
        lv_quantity = condense( ls_quantity-value ).
      CATCH cx_sy_conversion_error INTO DATA(lx_conversion).
        RAISE EXCEPTION TYPE z2ui5_cx_mob_error
          EXPORTING
            text     = |{ ls_quantity-value } is not a quantity - nothing saved|
            previous = lx_conversion.
    ENDTRY.
    DATA(lv_unit) = COND string( WHEN ls_quantity-unit IS INITIAL THEN c_unit ELSE to_upper( ls_quantity-unit ) ).

    mo_backend->save_lash( EXPORTING iv_warehouse   = is_context-warehouse
                                     iv_transport   = ls_transport-transport
                                     iv_material    = lv_material
                                     iv_quantity    = lv_quantity
                                     iv_unit        = lv_unit
                                     is_consumption = VALUE #(
                                         plant       = parameter( iv_warehouse = is_context-warehouse
                                                                  iv_name      = c_parameter-plant )
                                         stge_loc    = parameter( iv_warehouse = is_context-warehouse
                                                                  iv_name      = c_parameter-stge_loc )
                                         cost_center = parameter( iv_warehouse = is_context-warehouse
                                                                  iv_name      = c_parameter-cost_center ) )
                           IMPORTING es_lash        = ls_lash
                                     ev_is_error    = lv_is_error
                                     et_message     = lt_message ).
    IF lv_is_error = abap_true.
      result-is_error  = abap_true.
      result-t_message = lt_message.
      RETURN.
    ENDIF.

    DATA(lv_text) = zabaputil_cl_util_util_context=>conv_number_to_string_short( val         = ls_lash-quantity
                                                                                 sep_decimal = '.' ).
    INSERT |{ lv_text } { ls_lash-unit } { ls_lash-material } saved for transport { ls_transport-transport }| &&
           COND #( WHEN ls_lash-document IS NOT INITIAL
                   THEN | - consumption posted (material document { ls_lash-document })| ) INTO TABLE result-t_message.

    " all lines of the transport; the posting is done - a failed read only costs the display
    mo_backend->read_lash( EXPORTING iv_warehouse = is_context-warehouse
                                     iv_transport = ls_transport-transport
                           IMPORTING et_lash      = lt_lash ).
    DATA(lv_group) = |Transport { ls_transport-transport }|.
    INSERT VALUE #( group      = lv_group
                    label      = `Next material`
                    value      = |{ lines( lt_lash ) } lines|
                    link_kind  = z2ui5_if_mob_types=>c_kind-unknown
                    link_value = ls_transport-transport ) INTO TABLE result-t_display.
    LOOP AT lt_lash INTO ls_lash.
      INSERT VALUE #( group = lv_group
                      label = ls_lash-material
                      value = zabaputil_cl_util_util_context=>conv_number_to_string_short( val         = ls_lash-quantity
                                                                                           sep_decimal = '.' )
                      unit  = ls_lash-unit ) INTO TABLE result-t_display.
    ENDLOOP.

  ENDMETHOD.

  METHOD value_get.

    READ TABLE is_context-t_value INTO result WITH KEY object = iv_object.
    IF sy-subrc <> 0.
      CLEAR result.
    ENDIF.

  ENDMETHOD.

  METHOD parameter.

    result = to_upper( condense( mo_settings->get_parameter( iv_warehouse = iv_warehouse
                                                             iv_process   = c_id
                                                             iv_name      = iv_name ) ) ).

  ENDMETHOD.

ENDCLASS.
