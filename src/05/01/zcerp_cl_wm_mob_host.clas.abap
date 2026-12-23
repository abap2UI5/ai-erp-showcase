"! The host of LE-WM: the processes of the scanner app for a warehouse that
"! still runs LE-WM, the lookup that asks LE-WM through business-api
"! (zcerp_cl_wm_mob_lookup) and the settings (zcerp_cl_wm_mob_settings). An
"! LE-WM warehouse works without resources: get_resource( ) hands out none,
"! the app hides the logon. It keeps no state.
"!
"! The processes are named here, one line each, in the order of the menu;
"! a process of one's own comes through the customer exit
"! (z2ui5_if_mob_exit->processes). The postings are written to the
"! application log object c_log_object, one subobject per process id -
"! object and subobjects have to be created in the system (SLG0).
"!
"! With <em>source=demo</em> the app has switched business-api to its mock
"! (zcerp_cl_99_app_source) before it asks the host: the processes and the
"! lookup are the same and reach the LE-WM sample warehouse of business-api
"! (zabaputil_cl_bus_mock=>wm_get, warehouse 100 of plant 1000). The host
"! proposes the warehouse number of the user (parameter LGN, in the mock
"! that warehouse); the label and the hints of the mock say what there is
"! to scan.
CLASS zcerp_cl_wm_mob_host DEFINITION
  PUBLIC
  FINAL
  CREATE PUBLIC.

  PUBLIC SECTION.

    INTERFACES z2ui5_if_mob_host.

    "! the object of the application log the postings are written to
    CONSTANTS c_log_object TYPE string VALUE `ZCERP_WM_MOB`.

  PROTECTED SECTION.
  PRIVATE SECTION.

ENDCLASS.


CLASS zcerp_cl_wm_mob_host IMPLEMENTATION.

  METHOD z2ui5_if_mob_host~get_processes.

    " one line per process, in the order of the menu (describe-sort)
    CLEAR result.
    INSERT NEW zcerp_cl_wm_mob_to( ) INTO TABLE result.
    INSERT NEW zcerp_cl_wm_mob_tr( io_settings = z2ui5_if_mob_host~get_settings( ) ) INTO TABLE result.
    INSERT NEW zcerp_cl_wm_mob_tr( iv_id       = zcerp_cl_wm_mob_tr=>c_id-with_order
                                   io_settings = z2ui5_if_mob_host~get_settings( ) ) INTO TABLE result.
    INSERT NEW zcerp_cl_wm_mob_su( io_settings = z2ui5_if_mob_host~get_settings( ) ) INTO TABLE result.
    INSERT NEW zcerp_cl_wm_mob_gm( io_settings = z2ui5_if_mob_host~get_settings( ) ) INTO TABLE result.
    INSERT NEW zcerp_cl_wm_mob_gm( iv_id       = zcerp_cl_wm_mob_gm=>c_id-delivery
                                   io_settings = z2ui5_if_mob_host~get_settings( ) ) INTO TABLE result.
    INSERT NEW zcerp_cl_wm_mob_gm( iv_id       = zcerp_cl_wm_mob_gm=>c_id-cost_center
                                   io_settings = z2ui5_if_mob_host~get_settings( ) ) INTO TABLE result.
    INSERT NEW zcerp_cl_wm_mob_chg( ) INTO TABLE result.
    INSERT NEW zcerp_cl_wm_mob_kan( zcerp_cl_wm_mob_kan=>c_id-empty ) INTO TABLE result.
    INSERT NEW zcerp_cl_wm_mob_kan( zcerp_cl_wm_mob_kan=>c_id-full ) INTO TABLE result.
    INSERT NEW zcerp_cl_wm_mob_pi( ) INTO TABLE result.
    INSERT NEW zcerp_cl_wm_mob_si( ) INTO TABLE result.

  ENDMETHOD.

  METHOD z2ui5_if_mob_host~get_resource.

    " LE-WM knows no resources
    CLEAR result.

  ENDMETHOD.

  METHOD z2ui5_if_mob_host~get_lookup.

    result = NEW zcerp_cl_wm_mob_lookup( ).

  ENDMETHOD.

  METHOD z2ui5_if_mob_host~get_label.

    result = zabaputil_cl_bus_mock=>sample_label( `WM` ).

  ENDMETHOD.

  METHOD z2ui5_if_mob_host~get_warehouse.

    result = zcerp_cl_99_app_source=>user_parameter( `LGN` ).

  ENDMETHOD.

  METHOD z2ui5_if_mob_host~get_hints.

    " what the test data hold, and how the processes take it
    result = zabaputil_cl_bus_mock=>sample_hints( `WM` ).
    IF result IS NOT INITIAL.
      INSERT `Quantities are typed. The process says what it expects next.` INTO TABLE result.
    ENDIF.

  ENDMETHOD.

  METHOD z2ui5_if_mob_host~get_settings.

    result = NEW zcerp_cl_wm_mob_settings( ).

  ENDMETHOD.

  METHOD z2ui5_if_mob_host~is_allowed.

    " LE-WM has no setup of its own yet: every user may work with every
    " process - the authority of the postings is checked by LE-WM itself
    result = abap_true.

  ENDMETHOD.

  METHOD z2ui5_if_mob_host~get_log_object.

    result = c_log_object.

  ENDMETHOD.

ENDCLASS.
