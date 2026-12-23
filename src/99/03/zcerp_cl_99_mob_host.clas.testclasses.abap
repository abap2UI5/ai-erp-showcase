CLASS ltcl_host DEFINITION FINAL
  FOR TESTING RISK LEVEL HARMLESS DURATION SHORT.

  PRIVATE SECTION.
    DATA mo_host TYPE REF TO zcerp_cl_99_mob_host.

    METHODS setup.
    METHODS a_tile_per_module FOR TESTING RAISING cx_static_check.
    METHODS area_served_by_its_module FOR TESTING RAISING cx_static_check.
    METHODS processes_of_every_module FOR TESTING RAISING cx_static_check.
    METHODS ids_unique_over_modules FOR TESTING RAISING cx_static_check.
    METHODS module_decides_allowed FOR TESTING RAISING cx_static_check.
    METHODS proposes_no_warehouse FOR TESTING RAISING cx_static_check.

ENDCLASS.


CLASS ltcl_host IMPLEMENTATION.

  METHOD setup.

    zabaputil_cl_bus_mock=>reset( ).
    mo_host = NEW zcerp_cl_99_mob_host( ).

  ENDMETHOD.

  METHOD a_tile_per_module.

    DATA(lt_area) = CAST z2ui5_if_mob_areas( mo_host )->get_areas( ).

    LOOP AT VALUE string_table( ( zcerp_cl_99_mob_hosts=>cs_module-ewm )
                                ( zcerp_cl_99_mob_hosts=>cs_module-wm )
                                ( zcerp_cl_99_mob_hosts=>cs_module-sd )
                                ( zcerp_cl_99_mob_hosts=>cs_module-pm ) ) INTO DATA(lv_module).
      cl_abap_unit_assert=>assert_true( act = xsdbool( line_exists( lt_area[ id = lv_module ] ) )
                                        msg = |no tile for { lv_module }| ).
    ENDLOOP.
    " the warehouse number of EWM, the plant of maintenance
    cl_abap_unit_assert=>assert_true( lt_area[ id = zcerp_cl_99_mob_hosts=>cs_module-ewm ]-needs_warehouse ).
    cl_abap_unit_assert=>assert_true( lt_area[ id = zcerp_cl_99_mob_hosts=>cs_module-pm ]-needs_warehouse ).
    " the menu of an area says what there is to scan in it
    DATA(lo_wm) = CAST z2ui5_if_mob_area_host( mo_host )->get_area_host( zcerp_cl_99_mob_hosts=>cs_module-wm ).
    cl_abap_unit_assert=>assert_not_initial( lo_wm->get_hints( ) ).

  ENDMETHOD.

  METHOD area_served_by_its_module.

    DATA(lo_area) = CAST z2ui5_if_mob_area_host( mo_host ).

    cl_abap_unit_assert=>assert_true(
        xsdbool( lo_area->get_area_host( zcerp_cl_99_mob_hosts=>cs_module-wm ) IS INSTANCE OF zcerp_cl_wm_mob_host ) ).
    cl_abap_unit_assert=>assert_true(
        xsdbool( lo_area->get_area_host( zcerp_cl_99_mob_hosts=>cs_module-ewm ) IS INSTANCE OF zcerp_cl_ewm_mob_host ) ).
    " an area of no module: the app stays with the host of every module
    cl_abap_unit_assert=>assert_not_bound( lo_area->get_area_host( `NO_SUCH_MODULE` ) ).

  ENDMETHOD.

  METHOD processes_of_every_module.

    DATA lt_id TYPE string_table.

    LOOP AT CAST z2ui5_if_mob_host( mo_host )->get_processes( ) INTO DATA(lo_process).
      INSERT lo_process->describe( )-id INTO TABLE lt_id.
    ENDLOOP.

    cl_abap_unit_assert=>assert_true( xsdbool( line_exists( lt_id[ table_line = zcerp_cl_ewm_mob_wt_confirm=>c_id ] ) ) ).
    cl_abap_unit_assert=>assert_true( xsdbool( line_exists( lt_id[ table_line = zcerp_cl_wm_mob_to=>c_id ] ) ) ).
    cl_abap_unit_assert=>assert_true( xsdbool( line_exists( lt_id[ table_line = zcerp_cl_sd_mob_load=>c_id ] ) ) ).
    cl_abap_unit_assert=>assert_true( xsdbool( line_exists( lt_id[ table_line = zcerp_cl_pm_mob_meas=>c_id ] ) ) ).

  ENDMETHOD.

  METHOD ids_unique_over_modules.

    " one scanner app holds the processes of every module: an id taken
    " twice would hide the second process (z2ui5_cl_mob_registry)
    DATA lt_id TYPE HASHED TABLE OF string WITH UNIQUE KEY table_line.

    LOOP AT CAST z2ui5_if_mob_host( mo_host )->get_processes( ) INTO DATA(lo_process).
      DATA(lv_id) = to_upper( lo_process->describe( )-id ).
      INSERT lv_id INTO TABLE lt_id.
      cl_abap_unit_assert=>assert_subrc( exp = 0
                                         msg = |the process id { lv_id } is taken twice| ).
    ENDLOOP.

  ENDMETHOD.

  METHOD module_decides_allowed.

    DATA(lo_wm) = zcerp_cl_99_mob_hosts=>host_of( zcerp_cl_99_mob_hosts=>cs_module-wm ).

    cl_abap_unit_assert=>assert_equals( exp = lo_wm->is_allowed( zcerp_cl_wm_mob_to=>c_id )
                                        act = CAST z2ui5_if_mob_host( mo_host )->is_allowed( zcerp_cl_wm_mob_to=>c_id ) ).
    cl_abap_unit_assert=>assert_false( CAST z2ui5_if_mob_host( mo_host )->is_allowed( `NO_SUCH_PROCESS` ) ).

  ENDMETHOD.

  METHOD proposes_no_warehouse.

    " each area proposes its own: a warehouse number of EWM is no plant
    cl_abap_unit_assert=>assert_initial( CAST z2ui5_if_mob_host( mo_host )->get_warehouse( ) ).
    cl_abap_unit_assert=>assert_bound( CAST z2ui5_if_mob_host( mo_host )->get_settings( ) ).

  ENDMETHOD.

ENDCLASS.
