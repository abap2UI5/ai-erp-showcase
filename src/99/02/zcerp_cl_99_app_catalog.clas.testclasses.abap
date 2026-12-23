" The catalogue under ABAP Unit: it is one list typed by hand, so the tests
" look for what a slip of the hand leaves behind.

CLASS ltcl_catalog DEFINITION FINAL FOR TESTING RISK LEVEL HARMLESS DURATION SHORT.

  PRIVATE SECTION.

    METHODS modules_are_unique    FOR TESTING RAISING cx_static_check.
    METHODS apps_have_a_module    FOR TESTING RAISING cx_static_check.
    METHODS apps_are_complete     FOR TESTING RAISING cx_static_check.
    METHODS classes_are_unique    FOR TESTING RAISING cx_static_check.
    METHODS apps_of_one_module    FOR TESTING RAISING cx_static_check.
    METHODS counts                FOR TESTING RAISING cx_static_check.
    METHODS apps_use_common_entry FOR TESTING RAISING cx_static_check.
    METHODS process_names_apps    FOR TESTING RAISING cx_static_check.

ENDCLASS.


CLASS ltcl_catalog IMPLEMENTATION.

  METHOD modules_are_unique.

    DATA lt_key TYPE HASHED TABLE OF string WITH UNIQUE KEY table_line.

    DATA(lt_module) = zcerp_cl_99_app_catalog=>modules( ).
    cl_abap_unit_assert=>assert_equals( exp = 10
                                        act = lines( lt_module ) ).
    LOOP AT lt_module INTO DATA(ls_module).
      cl_abap_unit_assert=>assert_not_initial( ls_module-title ).
      cl_abap_unit_assert=>assert_not_initial( ls_module-icon ).
      INSERT ls_module-key INTO TABLE lt_key.
      cl_abap_unit_assert=>assert_subrc( exp = 0
                                         msg = |module { ls_module-key } is listed twice| ).
    ENDLOOP.

  ENDMETHOD.

  METHOD apps_have_a_module.

    DATA(lt_module) = zcerp_cl_99_app_catalog=>modules( ).
    LOOP AT zcerp_cl_99_app_catalog=>apps( ) INTO DATA(ls_app).
      cl_abap_unit_assert=>assert_true( act = xsdbool( line_exists( lt_module[ key = ls_app-module ] ) )
                                        msg = |{ ls_app-title } names the unknown module { ls_app-module }| ).
    ENDLOOP.

    " and every module has something to show, built or planned
    LOOP AT lt_module INTO DATA(ls_module).
      cl_abap_unit_assert=>assert_not_initial( act = zcerp_cl_99_app_catalog=>apps( ls_module-key )
                                               msg = |module { ls_module-key } has no app| ).
    ENDLOOP.

  ENDMETHOD.

  METHOD apps_are_complete.

    LOOP AT zcerp_cl_99_app_catalog=>apps( ) INTO DATA(ls_app).
      cl_abap_unit_assert=>assert_not_initial( ls_app-topic ).
      cl_abap_unit_assert=>assert_not_initial( ls_app-title ).
      cl_abap_unit_assert=>assert_not_initial( ls_app-description ).
      cl_abap_unit_assert=>assert_not_initial( ls_app-example ).
      cl_abap_unit_assert=>assert_not_initial( ls_app-icon ).
      IF ls_app-class IS NOT INITIAL.
        cl_abap_unit_assert=>assert_equals( exp = to_upper( ls_app-class )
                                            act = ls_app-class ).
        cl_abap_unit_assert=>assert_true( xsdbool( ls_app-class CP `ZCERP_CL_*` ) ).
      ENDIF.
    ENDLOOP.

  ENDMETHOD.

  METHOD classes_are_unique.

    DATA lt_class TYPE HASHED TABLE OF string WITH UNIQUE KEY table_line.

    " an app is listed once - the scanner app once per area or process it
    " starts with
    LOOP AT zcerp_cl_99_app_catalog=>apps( ) INTO DATA(ls_app) WHERE class IS NOT INITIAL.
      INSERT ls_app-id INTO TABLE lt_class.
      cl_abap_unit_assert=>assert_subrc( exp = 0
                                         msg = |{ ls_app-id } is listed twice| ).
      " scanners and warehouse scenes take start parameters
      IF ls_app-class = `ZCERP_CL_99_LAB`.
        cl_abap_unit_assert=>assert_true( xsdbool( ls_app-start CP `scene=+*` ) ).
      ELSEIF ls_app-start IS NOT INITIAL.
        cl_abap_unit_assert=>assert_equals( exp = `ZCERP_CL_99_MOB_APP`
                                            act = ls_app-class ).
      ENDIF.
    ENDLOOP.

  ENDMETHOD.

  METHOD apps_of_one_module.

    DATA(lt_app) = zcerp_cl_99_app_catalog=>apps( `im` ).
    cl_abap_unit_assert=>assert_not_initial( lt_app ).
    LOOP AT lt_app INTO DATA(ls_app).
      cl_abap_unit_assert=>assert_equals( exp = `IM`
                                          act = ls_app-module ).
    ENDLOOP.
    cl_abap_unit_assert=>assert_initial( zcerp_cl_99_app_catalog=>apps( `NO_SUCH_MODULE` ) ).

  ENDMETHOD.

  METHOD counts.

    zcerp_cl_99_app_catalog=>app_count( EXPORTING module = `IM`
                                IMPORTING built  = DATA(lv_built)
                                          total  = DATA(lv_total) ).
    cl_abap_unit_assert=>assert_equals( exp = 8
                                        act = lv_built ).
    " nothing left planned in cloud-im
    cl_abap_unit_assert=>assert_equals( exp = lv_built
                                        act = lv_total ).

    " the purchasing and material master apps - all built
    zcerp_cl_99_app_catalog=>app_count( EXPORTING module = `MM`
                                IMPORTING built  = lv_built
                                          total  = lv_total ).
    cl_abap_unit_assert=>assert_equals( exp = 12
                                        act = lv_built ).
    cl_abap_unit_assert=>assert_equals( exp = lv_built
                                        act = lv_total ).

  ENDMETHOD.

  METHOD apps_use_common_entry.

    " every app goes through zcerp_cl_99_app: there the source is set in
    " every roundtrip, so no app sets or asks the mode itself and none can
    " forget it. Apps of an addon (z2ui5_*) are not ours; the start pages
    " are in no catalogue. The scanner app is the app of mobile-sdk: it
    " inherits from z2ui5_cl_mob_app and sets the source in its hook
    " roundtrip_begin (its own tests).
    DATA lo_object TYPE REF TO object.
    DATA lo_app    TYPE REF TO zcerp_cl_99_app.
    DATA lt_class  TYPE string_table.

    LOOP AT zcerp_cl_99_app_catalog=>apps( ) INTO DATA(ls_app) WHERE class IS NOT INITIAL.
      IF ls_app-class CP `ZCERP_*`.
        INSERT ls_app-class INTO TABLE lt_class.
      ENDIF.
    ENDLOOP.
    INSERT `ZCERP_CL_99_APP_START` INTO TABLE lt_class.
    INSERT `ZCERP_CL_99_APP_MODULE` INTO TABLE lt_class.
    DELETE lt_class WHERE table_line = `ZCERP_CL_99_MOB_APP`.

    DATA lo_scanner TYPE REF TO z2ui5_cl_mob_app.
    CREATE OBJECT lo_object TYPE (`ZCERP_CL_99_MOB_APP`).
    TRY.
        lo_scanner ?= lo_object.
      CATCH cx_sy_move_cast_error.
        cl_abap_unit_assert=>fail( `ZCERP_CL_99_MOB_APP does not inherit from z2ui5_cl_mob_app` ).
    ENDTRY.

    LOOP AT lt_class INTO DATA(lv_class).
      CREATE OBJECT lo_object TYPE (lv_class).
      TRY.
          lo_app ?= lo_object.
        CATCH cx_sy_move_cast_error.
          cl_abap_unit_assert=>fail( |{ lv_class } does not inherit from zcerp_cl_99_app| ).
      ENDTRY.
    ENDLOOP.

  ENDMETHOD.

  METHOD process_names_apps.

    " a step of a process goes from one built app of the module to another
    LOOP AT zcerp_cl_99_app_catalog=>modules( ) INTO DATA(ls_module).
      DATA(lt_app) = zcerp_cl_99_app_catalog=>apps( ls_module-key ).
      LOOP AT zcerp_cl_99_app_catalog=>process( ls_module-key ) INTO DATA(ls_flow).
        cl_abap_unit_assert=>assert_true( act = xsdbool( line_exists( lt_app[ id = ls_flow-from ] ) )
                                          msg = |{ ls_flow-from } is no app of { ls_module-key }| ).
        cl_abap_unit_assert=>assert_true( act = xsdbool( line_exists( lt_app[ id = ls_flow-to ] ) )
                                          msg = |{ ls_flow-to } is no app of { ls_module-key }| ).
        cl_abap_unit_assert=>assert_differs( exp = ls_flow-from
                                             act = ls_flow-to ).
      ENDLOOP.
    ENDLOOP.

    cl_abap_unit_assert=>assert_not_initial( zcerp_cl_99_app_catalog=>process( `sd` ) ).
    " a module without a process of its apps
    cl_abap_unit_assert=>assert_initial( zcerp_cl_99_app_catalog=>process( `UTIL` ) ).

  ENDMETHOD.

ENDCLASS.
