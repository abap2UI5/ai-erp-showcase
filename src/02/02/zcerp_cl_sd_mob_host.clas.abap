"! <p class="shorttext synchronized" lang="en">Scanner app - the host of SD</p>
"!
"! The host of the scanner app for the area SD (its tile, or the start
"! parameter <em>area=SD</em>; found by zcerp_cl_99_mob_hosts by its name): the
"! process "Load shipment" (zcerp_cl_sd_mob_load), no resource - SD knows
"! none -, a lookup that knows the handling units (zabaputil_if_bus_sd_hu)
"! and no settings of its own: the processes run with their default
"! profiles and the scan engine reads GS1 and plain values. The
"! "warehouse" of the app is the transportation planning point. Every user
"! may work with the process - the BAPI checks the authorization when the
"! status is set. Nothing is written to the application log. It keeps no
"! state.
"!
"! The host proposes the transportation planning point of the user
"! (parameter TDP). With <em>source=demo</em> the app has switched
"! business-api to its mock (zcerp_cl_99_app_source) before it asks the
"! host: the label and the hints of the mock then say what there is to scan.
CLASS zcerp_cl_sd_mob_host DEFINITION
  PUBLIC
  FINAL
  CREATE PUBLIC.

  PUBLIC SECTION.
    INTERFACES z2ui5_if_mob_host.
    INTERFACES z2ui5_if_mob_lookup.
    INTERFACES z2ui5_if_mob_settings.

    "! @parameter io_backend | the shipments and handling units - not
    "!                         supplied: zcerp_cl_sd_mob_load_backend
    METHODS constructor
      IMPORTING
        io_backend TYPE REF TO zcerp_if_sd_mob_load_backend OPTIONAL.

  PROTECTED SECTION.
  PRIVATE SECTION.
    DATA mo_backend TYPE REF TO zcerp_if_sd_mob_load_backend.

ENDCLASS.


CLASS zcerp_cl_sd_mob_host IMPLEMENTATION.

  METHOD constructor.

    mo_backend = io_backend.
    IF mo_backend IS NOT BOUND.
      mo_backend = NEW zcerp_cl_sd_mob_load_backend( ).
    ENDIF.

  ENDMETHOD.

  METHOD z2ui5_if_mob_host~get_processes.

    result = VALUE #( ( NEW zcerp_cl_sd_mob_load( mo_backend ) ) ).

  ENDMETHOD.

  METHOD z2ui5_if_mob_host~get_resource.

    " SD works without resources
    CLEAR result.

  ENDMETHOD.

  METHOD z2ui5_if_mob_host~get_lookup.

    result = me.

  ENDMETHOD.

  METHOD z2ui5_if_mob_host~get_label.

    result = zabaputil_cl_bus_mock=>sample_label( `SD` ).

  ENDMETHOD.

  METHOD z2ui5_if_mob_host~get_warehouse.

    result = zcerp_cl_99_app_source=>user_parameter( `TDP` ).

  ENDMETHOD.

  METHOD z2ui5_if_mob_host~get_hints.

    " what the test data hold, and how the process takes it
    result = zabaputil_cl_bus_mock=>sample_hints( `SD` ).
    IF result IS NOT INITIAL.
      INSERT `Scan a handling unit, or a delivery number to load the delivery with all its handling units` INTO TABLE result.
    ENDIF.

  ENDMETHOD.

  METHOD z2ui5_if_mob_host~get_settings.

    result = me.

  ENDMETHOD.

  METHOD z2ui5_if_mob_host~is_allowed.

    " the BAPI checks the authorization when the status is set
    result = abap_true.

  ENDMETHOD.

  METHOD z2ui5_if_mob_host~get_log_object.

    CLEAR result.

  ENDMETHOD.

  METHOD z2ui5_if_mob_settings~get_profile.

    " the default profiles of the processes
    CLEAR result.

  ENDMETHOD.

  METHOD z2ui5_if_mob_settings~get_scan_config.

    " GS1 and plain values
    CLEAR result.

  ENDMETHOD.

  METHOD z2ui5_if_mob_settings~get_parameter.

    CLEAR result.

  ENDMETHOD.

  METHOD z2ui5_if_mob_lookup~identify.

    " the handling units only - shipments and deliveries pass as unknown
    " to the step that asks for them
    IF NOT line_exists( it_kind[ table_line = z2ui5_if_mob_types=>c_kind-hu ] ).
      RETURN.
    ENDIF.
    LOOP AT mo_backend->find_hus( it_value ) INTO DATA(lv_value).
      INSERT VALUE #( value = lv_value
                      kind  = z2ui5_if_mob_types=>c_kind-hu ) INTO TABLE result.
    ENDLOOP.

  ENDMETHOD.

  METHOD z2ui5_if_mob_lookup~resolve_gtin.

    CLEAR result.

  ENDMETHOD.

  METHOD z2ui5_if_mob_lookup~resolve_gtin_unit.

    CLEAR result.

  ENDMETHOD.

ENDCLASS.
