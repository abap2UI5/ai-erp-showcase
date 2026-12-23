"! <p class="shorttext synchronized" lang="en">Load shipment - the scanner process</p>
"!
"! Process "Load shipment" of the scanner app with the module SD:
"! the worker on the ramp scans the shipment, then every handling unit -
"! or every delivery without one - he puts on the truck. The step says how
"! much is loaded and what is still open. When everything is loaded, the
"! posting sets the status "loading end" of the shipment.
"!
"! Protection against a repeated posting: before the status is set, the
"! shipment is read again - when its loading end is set already, nothing is
"! posted and the worker is told so. The steps are
"! zcerp_cl_sd_mob_load_step, the system is reached through
"! zcerp_if_sd_mob_load_backend only. Nothing of it has run on an ERP
"! system.
CLASS zcerp_cl_sd_mob_load DEFINITION
  PUBLIC
  FINAL
  CREATE PUBLIC.

  PUBLIC SECTION.
    INTERFACES z2ui5_if_mob_process.

    "! the id of the process - SHIP_LOAD is the load list of EWM: one
    "! scanner app holds the processes of every module
    CONSTANTS c_id TYPE string VALUE `SD_SHIP_LOAD`.

    "! @parameter io_backend | the shipments - not supplied:
    "!                         zcerp_cl_sd_mob_load_backend (business-api)
    METHODS constructor
      IMPORTING
        io_backend TYPE REF TO zcerp_if_sd_mob_load_backend OPTIONAL.

  PROTECTED SECTION.
  PRIVATE SECTION.
    DATA mo_backend TYPE REF TO zcerp_if_sd_mob_load_backend.
    DATA mt_step    TYPE z2ui5_if_mob_process=>ty_t_step.

ENDCLASS.


CLASS zcerp_cl_sd_mob_load IMPLEMENTATION.

  METHOD constructor.

    mo_backend = io_backend.
    IF mo_backend IS NOT BOUND.
      mo_backend = NEW zcerp_cl_sd_mob_load_backend( ).
    ENDIF.

    mt_step = VALUE #( ( NEW zcerp_cl_sd_mob_load_step( iv_id      = zcerp_cl_sd_mob_load_step=>c_id-shipment
                                                        io_backend = mo_backend ) )
                       ( NEW zcerp_cl_sd_mob_load_step( iv_id      = zcerp_cl_sd_mob_load_step=>c_id-loaded
                                                        io_backend = mo_backend ) ) ).

  ENDMETHOD.

  METHOD z2ui5_if_mob_process~describe.

    result = VALUE #( id                = c_id
                      area              = zcerp_cl_99_mob_hosts=>cs_module-sd
                      title             = `Load shipment`
                      kind              = z2ui5_if_mob_types=>c_process_kind-posting
                      needs_resource    = abap_false
                      sort              = 10
                      s_default_profile = VALUE #(
                          t_object = VALUE #( ( object = zcerp_cl_sd_mob_load_step=>c_object-shipment
                                                verify = abap_true )
                                              ( object = zcerp_cl_sd_mob_load_step=>c_object-loaded
                                                verify = abap_true ) ) ) ).

  ENDMETHOD.

  METHOD z2ui5_if_mob_process~get_steps.

    result = mt_step.

  ENDMETHOD.

  METHOD z2ui5_if_mob_process~fetch_work.

    " the worker brings the shipment
    CLEAR: cs_context-warehouse_order, cs_context-warehouse_task.

  ENDMETHOD.

  METHOD z2ui5_if_mob_process~post.

    DATA(lv_shipment) = VALUE #( is_context-t_value[ object = zcerp_cl_sd_mob_load_step=>c_object-shipment ]-value OPTIONAL ).
    IF lv_shipment IS INITIAL.
      RAISE EXCEPTION TYPE z2ui5_cx_mob_error
        EXPORTING
          text = `The shipment is not scanned - nothing posted`.
    ENDIF.

    " read again: someone else may have finished it meanwhile
    mo_backend->read_shipment( EXPORTING iv_shipment = lv_shipment
                               IMPORTING es_shipment = DATA(ls_shipment)
                                         ev_is_error = DATA(lv_error)
                                         et_message  = DATA(lt_message) ).
    IF lv_error = abap_true.
      result = VALUE #( is_error  = abap_true
                        t_message = lt_message ).
      RETURN.
    ENDIF.

    DATA(lt_loaded) = zcerp_cl_sd_mob_load_step=>loaded_of( is_context ).
    DATA(lv_group) = |Shipment { ls_shipment-shipment }|.
    result-t_display = VALUE #( ( group = lv_group
                                  label = `License plate`
                                  value = ls_shipment-plate )
                                ( group = lv_group
                                  label = `Forwarding agent`
                                  value = ls_shipment-carrier_name )
                                ( group = lv_group
                                  label = `Loaded`
                                  value = |{ lines( lt_loaded ) } of { lines( ls_shipment-t_unit ) }| ) ).

    IF ls_shipment-stage >= zcerp_cl_sd_mob_load_step=>c_loaded_stage.
      INSERT |Shipment { ls_shipment-shipment } is loaded already - nothing posted| INTO TABLE result-t_message.
      RETURN.
    ENDIF.
    LOOP AT ls_shipment-t_unit INTO DATA(ls_unit).
      IF NOT line_exists( lt_loaded[ table_line = ls_unit-unit ] ).
        result-is_error = abap_true.
        INSERT |{ ls_unit-unit } of delivery { ls_unit-delivery } is not loaded - nothing posted| INTO TABLE result-t_message.
      ENDIF.
    ENDLOOP.
    IF result-is_error = abap_true.
      RETURN.
    ENDIF.

    mo_backend->set_loading_end( EXPORTING iv_shipment = ls_shipment-shipment
                                 IMPORTING ev_is_error = result-is_error
                                           et_message  = lt_message ).
    INSERT LINES OF lt_message INTO TABLE result-t_message.
    IF result-is_error = abap_false.
      INSERT |Shipment { ls_shipment-shipment } loaded - status "loading end" set| INTO TABLE result-t_message.
    ENDIF.

  ENDMETHOD.

ENDCLASS.
