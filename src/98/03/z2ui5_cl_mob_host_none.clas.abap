"! <p class="shorttext synchronized" lang="en">Mobile SDK - the host of no warehouse</p>
"!
"! What a session gets when the module it asks for has no host in this
"! system: no process, no resource, a lookup that knows nothing - and a
"! label that says so. The app starts and explains itself instead of
"! failing.
CLASS z2ui5_cl_mob_host_none DEFINITION
  PUBLIC
  FINAL
  CREATE PUBLIC.

  PUBLIC SECTION.
    INTERFACES z2ui5_if_mob_host.
    INTERFACES z2ui5_if_mob_lookup.
    INTERFACES z2ui5_if_mob_settings.

  PROTECTED SECTION.
  PRIVATE SECTION.
ENDCLASS.


CLASS z2ui5_cl_mob_host_none IMPLEMENTATION.

  METHOD z2ui5_if_mob_host~get_processes.

    " no warehouse, no process
    CLEAR result.

  ENDMETHOD.

  METHOD z2ui5_if_mob_host~get_resource.

    " no warehouse, no resource
    CLEAR result.

  ENDMETHOD.

  METHOD z2ui5_if_mob_host~get_lookup.

    result = me.

  ENDMETHOD.

  METHOD z2ui5_if_mob_host~get_label.

    result = `No warehouse of this module is installed in this system.`.

  ENDMETHOD.

  METHOD z2ui5_if_mob_host~get_warehouse.

    CLEAR result.

  ENDMETHOD.

  METHOD z2ui5_if_mob_host~get_hints.

    CLEAR result.

  ENDMETHOD.

  METHOD z2ui5_if_mob_host~get_settings.

    result = me.

  ENDMETHOD.

  METHOD z2ui5_if_mob_host~is_allowed.

    " there is no process to work with anyway
    result = abap_false.

  ENDMETHOD.

  METHOD z2ui5_if_mob_host~get_log_object.

    CLEAR result.

  ENDMETHOD.

  METHOD z2ui5_if_mob_settings~get_profile.

    CLEAR result.

  ENDMETHOD.

  METHOD z2ui5_if_mob_settings~get_scan_config.

    CLEAR result.

  ENDMETHOD.

  METHOD z2ui5_if_mob_settings~get_parameter.

    CLEAR result.

  ENDMETHOD.

  METHOD z2ui5_if_mob_lookup~identify.

    " nothing is known here
    CLEAR result.

  ENDMETHOD.

  METHOD z2ui5_if_mob_lookup~resolve_gtin.

    CLEAR result.

  ENDMETHOD.

  METHOD z2ui5_if_mob_lookup~resolve_gtin_unit.

    CLEAR result.

  ENDMETHOD.

ENDCLASS.
