"! <p class="shorttext synchronized" lang="en">Mobile PM - the host of the maintenance processes</p>
"!
"! What the mobile framework (zcerp_cl_99_mob_app, src/99/03) works with in
"! maintenance: zcerp_cl_99_mob_hosts creates it by its name for the area
"! PM (its tile, or the start parameter area=PM). Its "warehouse" is the plant of the maintenance; there are no
"! resources, no lookup (equipment and measuring points are checked by the
"! steps themselves), no verification profiles and no scan rules - the
"! defaults of the processes apply. Its processes:
"! <ul>
"! <li>zcerp_cl_pm_mob_meas - record measurements and counter readings</li>
"! </ul>
"! Every device of the round reads printed text with the camera - a meter,
"! a type plate (z2ui5_if_mob_settings_dev, ty_s_device-ocr); the rest of
"! its profile are the defaults of the framework.
"! The plant is the maintenance planning plant of the user (parameter IWK).
"! With <em>source=demo</em> business-api answers with its mock: its label
"! and its hints then say what there is to scan.
CLASS zcerp_cl_pm_mob_host DEFINITION
  PUBLIC
  FINAL
  CREATE PUBLIC.

  PUBLIC SECTION.
    INTERFACES z2ui5_if_mob_host.
    INTERFACES z2ui5_if_mob_settings.
    INTERFACES z2ui5_if_mob_settings_dev.
    INTERFACES z2ui5_if_mob_lookup.

    "! The object of the application log the postings are written to
    CONSTANTS c_log_object TYPE string VALUE `ZCERP_PM_MOB`.

  PROTECTED SECTION.
  PRIVATE SECTION.
ENDCLASS.


CLASS zcerp_cl_pm_mob_host IMPLEMENTATION.

  METHOD z2ui5_if_mob_host~get_processes.

    result = VALUE #( ( NEW zcerp_cl_pm_mob_meas( ) ) ).

  ENDMETHOD.

  METHOD z2ui5_if_mob_host~get_resource.

    " maintenance works without resources: the logon is hidden
    CLEAR result.

  ENDMETHOD.

  METHOD z2ui5_if_mob_host~get_lookup.

    result = me.

  ENDMETHOD.

  METHOD z2ui5_if_mob_host~get_label.

    result = zabaputil_cl_bus_mock=>sample_label( `PM` ).

  ENDMETHOD.

  METHOD z2ui5_if_mob_host~get_warehouse.

    result = zcerp_cl_99_app_source=>user_parameter( `IWK` ).

  ENDMETHOD.

  METHOD z2ui5_if_mob_host~get_hints.

    " what the test data hold, and how the process takes it
    result = zabaputil_cl_bus_mock=>sample_hints( `PM` ).
    IF result IS INITIAL.
      RETURN.
    ENDIF.
    INSERT LINES OF VALUE string_table(
        ( `Select the measuring point by number or text, e.g. 9 or operating hours` )
        ( `Values are typed in, or read from the meter with "Read text". A counter reading below the last one is refused, a value outside the range is asked for.` ) ) INTO TABLE result.

  ENDMETHOD.

  METHOD z2ui5_if_mob_host~get_settings.

    result = me.

  ENDMETHOD.

  METHOD z2ui5_if_mob_host~is_allowed.

    " who may post measurements is decided by the posting itself
    result = abap_true.

  ENDMETHOD.

  METHOD z2ui5_if_mob_host~get_log_object.

    result = c_log_object.

  ENDMETHOD.

  METHOD z2ui5_if_mob_settings~get_profile.

    " nothing set up: the defaults of the processes apply
    CLEAR result.

  ENDMETHOD.

  METHOD z2ui5_if_mob_settings~get_scan_config.

    CLEAR result.

  ENDMETHOD.

  METHOD z2ui5_if_mob_settings~get_parameter.

    CLEAR result.

  ENDMETHOD.

  METHOD z2ui5_if_mob_settings_dev~get_device.

    " a round reads meters and type plates: the text recognition is on
    result = z2ui5_cl_mob_device=>default( iv_device ).
    result-set_up = abap_true.
    result-ocr    = abap_true.

  ENDMETHOD.

  METHOD z2ui5_if_mob_lookup~identify.

    " equipment and measuring points are checked by the steps
    CLEAR result.

  ENDMETHOD.

  METHOD z2ui5_if_mob_lookup~resolve_gtin.

    CLEAR result.

  ENDMETHOD.

  METHOD z2ui5_if_mob_lookup~resolve_gtin_unit.

    CLEAR result.

  ENDMETHOD.

ENDCLASS.
