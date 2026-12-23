CLASS ltcl_app DEFINITION DEFERRED.
CLASS zcerp_cl_99_mob_app DEFINITION LOCAL FRIENDS ltcl_app.

CLASS ltcl_app DEFINITION FINAL
  FOR TESTING RISK LEVEL HARMLESS DURATION SHORT.

  PRIVATE SECTION.
    METHODS demo_sets_sample_data FOR TESTING RAISING cx_static_check.
    METHODS system_forced_to_mock FOR TESTING RAISING cx_static_check.
    METHODS host_of_every_module FOR TESTING RAISING cx_static_check.
    METHODS tiles_of_the_modules FOR TESTING RAISING cx_static_check.
    METHODS entry_opens_its_area FOR TESTING RAISING cx_static_check.
    METHODS entry_opens_its_process FOR TESTING RAISING cx_static_check.
    METHODS prefix_of_the_device FOR TESTING RAISING cx_static_check.

ENDCLASS.


CLASS ltcl_app IMPLEMENTATION.

  METHOD demo_sets_sample_data.

    " what the common entry zcerp_cl_99_app does for every other app: the
    " source is set in every roundtrip, not only in the first
    DATA lo_client TYPE REF TO z2ui5_if_client.

    DATA(lo_app) = NEW zcerp_cl_99_mob_app( ).
    lo_app->roundtrip_begin( client   = lo_client
                             iv_first = abap_false ).

    cl_abap_unit_assert=>assert_true( xsdbool( zabaputil_cl_bus_factory=>ewm_stock( ) IS INSTANCE OF zabaputil_cl_bus_ewm_stock_m ) ).
    cl_abap_unit_assert=>assert_true( lo_app->is_sample( ) ).

  ENDMETHOD.

  METHOD system_forced_to_mock.

    DATA lo_client TYPE REF TO z2ui5_if_client.

    DATA(lo_app) = zcerp_cl_99_mob_app=>factory( `source=system` ).
    lo_app->roundtrip_begin( client   = lo_client
                             iv_first = abap_false ).

    cl_abap_unit_assert=>assert_true( xsdbool( zabaputil_cl_bus_factory=>ewm_stock( ) IS INSTANCE OF zabaputil_cl_bus_ewm_stock_m ) ).
    cl_abap_unit_assert=>assert_true( lo_app->is_sample( ) ).

  ENDMETHOD.

  METHOD host_of_every_module.

    DATA(lo_app) = NEW zcerp_cl_99_mob_app( ).
    " also where a start parameter module of before names one
    cl_abap_unit_assert=>assert_true(
        xsdbool( lo_app->host_create( `` ) IS INSTANCE OF zcerp_cl_99_mob_host ) ).
    cl_abap_unit_assert=>assert_true(
        xsdbool( lo_app->host_create( zcerp_cl_99_mob_hosts=>cs_module-wm ) IS INSTANCE OF zcerp_cl_99_mob_host ) ).

  ENDMETHOD.

  METHOD tiles_of_the_modules.

    DATA lt_area TYPE string_table.

    DATA(lo_test) = z2ui5_cl_ui5_test=>start( NEW zcerp_cl_99_mob_app( ) ).
    DO.
      DATA(lv_area) = lo_test->model( |/T_AREA/{ sy-index - 1 }/ID| ).
      IF lv_area IS INITIAL.
        EXIT.
      ENDIF.
      INSERT lv_area INTO TABLE lt_area.
    ENDDO.

    LOOP AT VALUE string_table( ( zcerp_cl_99_mob_hosts=>cs_module-ewm )
                                ( zcerp_cl_99_mob_hosts=>cs_module-wm )
                                ( zcerp_cl_99_mob_hosts=>cs_module-sd )
                                ( zcerp_cl_99_mob_hosts=>cs_module-pm ) ) INTO DATA(lv_module).
      cl_abap_unit_assert=>assert_true( act = xsdbool( line_exists( lt_area[ table_line = lv_module ] ) )
                                        msg = |no tile for { lv_module }| ).
    ENDLOOP.
    " no warehouse before a tile is chosen: each module proposes its own
    cl_abap_unit_assert=>assert_initial( lo_test->model( `/WAREHOUSE` ) ).

  ENDMETHOD.

  METHOD entry_opens_its_area.

    " what the entry of the start page with area=WM does
    DATA(lo_test) = z2ui5_cl_ui5_test=>start( zcerp_cl_99_mob_app=>factory( `area=WM&source=demo` ) ).

    " the warehouse the host of WM proposes, and the menu of WM only
    cl_abap_unit_assert=>assert_equals( exp = `100`
                                        act = lo_test->model( `/WAREHOUSE` ) ).
    DATA(lv_first) = lo_test->model( `/T_MENU/0/ID` ).
    cl_abap_unit_assert=>assert_char_cp( exp = `WM_*`
                                         act = lv_first ).

  ENDMETHOD.

  METHOD entry_opens_its_process.

    DATA(lo_test) = z2ui5_cl_ui5_test=>start(
        zcerp_cl_99_mob_app=>factory( |area=WM&process={ zcerp_cl_wm_mob_si=>c_id }&source=demo| ) ).

    " the process is open: its first step asks for something
    cl_abap_unit_assert=>assert_not_initial( lo_test->model( `/INSTRUCTION` ) ).

  ENDMETHOD.

  METHOD prefix_of_the_device.

    " the name of a device stays where the browser kept it before
    cl_abap_unit_assert=>assert_equals( exp = `zcerp_mob`
                                        act = NEW zcerp_cl_99_mob_app( )->storage_prefix( ) ).

  ENDMETHOD.

ENDCLASS.
