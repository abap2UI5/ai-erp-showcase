" The live source of the resource monitor under ABAP Unit: how what the
" resources did is laid on them (ltcl_live), and the whole class against
" the mock of business-api - the same calls as on a system, answered by the
" sample warehouse W100 (ltcl_mock).

CLASS ltcl_live DEFINITION FINAL FOR TESTING RISK LEVEL HARMLESS DURATION SHORT.

  PRIVATE SECTION.

    METHODS latest_task_wins   FOR TESTING RAISING cx_static_check.
    METHODS by_user_without    FOR TESTING RAISING cx_static_check.

ENDCLASS.


CLASS ltcl_live IMPLEMENTATION.

  METHOD latest_task_wins.

    DATA lv_now TYPE timestampl VALUE '20261202120000'.
    DATA(lt_resource) = VALUE zcerp_if_ewm_rsrc_source=>ty_t_resource( ( resource = `FS01` user = `U1` )
                                                                       ( resource = `FS02` user = `U2` ) ).

    zcerp_cl_ewm_rsrc_source_live=>activity_set(
      EXPORTING activity  = VALUE #( ( rsrc = 'FS01' lgpla = 'B' lgtyp = '0020' confirmed_at = '20261202115500'
                                       tasks = 3 tasks_hour = 2 ) )
                now       = lv_now
      CHANGING  resources = lt_resource ).

    DATA(ls_fs01) = lt_resource[ resource = `FS01` ].
    cl_abap_unit_assert=>assert_equals( exp = `B`
                                        act = ls_fs01-last_bin ).
    cl_abap_unit_assert=>assert_equals( exp = `0020`
                                        act = ls_fs01-last_type ).
    cl_abap_unit_assert=>assert_equals( exp = 5
                                        act = ls_fs01-last_minutes ).
    cl_abap_unit_assert=>assert_equals( exp = 2
                                        act = ls_fs01-tasks_hour ).
    cl_abap_unit_assert=>assert_initial( lt_resource[ resource = `FS02` ]-last_bin ).

  ENDMETHOD.

  METHOD by_user_without.

    DATA lv_now TYPE timestampl VALUE '20261202120000'.
    DATA(lt_resource) = VALUE zcerp_if_ewm_rsrc_source=>ty_t_resource( ( resource = `RF01` user = `U3` )
                                                                       ( resource = `RF02` ) ).

    " a resource whose task had no bin keeps none
    zcerp_cl_ewm_rsrc_source_live=>activity_set(
      EXPORTING activity  = VALUE #( ( rsrc = 'RF01' lgpla = 'K1' lgtyp = '0020' confirmed_at = '20261202114000' tasks = 1 )
                                     ( rsrc = 'RF02' tasks = 1 tasks_hour = 1 ) )
                now       = lv_now
      CHANGING  resources = lt_resource ).

    cl_abap_unit_assert=>assert_equals( exp = `K1`
                                        act = lt_resource[ resource = `RF01` ]-last_bin ).
    cl_abap_unit_assert=>assert_equals( exp = 20
                                        act = lt_resource[ resource = `RF01` ]-last_minutes ).
    cl_abap_unit_assert=>assert_initial( lt_resource[ resource = `RF02` ]-last_bin ).
    cl_abap_unit_assert=>assert_equals( exp = 1
                                        act = lt_resource[ resource = `RF02` ]-tasks_hour ).

  ENDMETHOD.

ENDCLASS.


CLASS ltcl_mock DEFINITION FINAL FOR TESTING RISK LEVEL HARMLESS DURATION SHORT.

  PRIVATE SECTION.

    DATA mo_source TYPE REF TO zcerp_if_ewm_rsrc_source.

    METHODS setup.

    METHODS resources_of_w100   FOR TESTING RAISING cx_static_check.
    METHODS orders_and_activity FOR TESTING RAISING cx_static_check.
    METHODS no_warehouse        FOR TESTING RAISING cx_static_check.
    METHODS unknown_warehouse   FOR TESTING RAISING cx_static_check.
    METHODS bins_by_type        FOR TESTING RAISING cx_static_check.
    METHODS every_bin_is_known  FOR TESTING RAISING cx_static_check.
    METHODS logoff_remembered   FOR TESTING RAISING cx_static_check.
    METHODS logoff_refused      FOR TESTING RAISING cx_static_check.

ENDCLASS.


CLASS ltcl_mock IMPLEMENTATION.

  METHOD setup.

    zabaputil_cl_bus_mock=>reset( ).
    mo_source = NEW zcerp_cl_ewm_rsrc_source_live( ).

  ENDMETHOD.

  METHOD resources_of_w100.

    mo_source->resources_read( EXPORTING warehouse = `W100`
                               IMPORTING resources = DATA(lt_resource)
                                         is_error  = DATA(lv_error)
                                         messages  = DATA(lt_message) ).

    cl_abap_unit_assert=>assert_false( lv_error ).
    cl_abap_unit_assert=>assert_initial( lt_message ).
    cl_abap_unit_assert=>assert_equals( exp = 23
                                        act = lines( lt_resource ) ).
    " every state is there once at least
    DATA lt_state TYPE HASHED TABLE OF string WITH UNIQUE KEY table_line.
    LOOP AT lt_resource INTO DATA(ls_resource).
      INSERT zcerp_cl_ewm_rsrc_plan=>state_of( ls_resource ) INTO TABLE lt_state.
    ENDLOOP.
    cl_abap_unit_assert=>assert_equals( exp = 4
                                        act = lines( lt_state ) ).

  ENDMETHOD.

  METHOD orders_and_activity.

    mo_source->resources_read( EXPORTING warehouse = `W100`
                               IMPORTING resources = DATA(lt_resource) ).

    " a forklift at work: its user, its order, where and when it confirmed last
    DATA(ls_fs01) = lt_resource[ resource = `FS01` ].
    cl_abap_unit_assert=>assert_equals( exp = `FORK`
                                        act = ls_fs01-type ).
    cl_abap_unit_assert=>assert_equals( exp = `G1`
                                        act = ls_fs01-group ).
    cl_abap_unit_assert=>assert_equals( exp = `WORKER01`
                                        act = ls_fs01-user ).
    cl_abap_unit_assert=>assert_equals( exp = `INBOUND`
                                        act = ls_fs01-queue ).
    cl_abap_unit_assert=>assert_equals( exp = VALUE string_table( ( `2000000102` ) )
                                        act = ls_fs01-orders ).
    cl_abap_unit_assert=>assert_equals( exp = `02-05-01`
                                        act = ls_fs01-last_bin ).
    cl_abap_unit_assert=>assert_equals( exp = `0010`
                                        act = ls_fs01-last_type ).
    cl_abap_unit_assert=>assert_true( xsdbool( ls_fs01-last_minutes BETWEEN 4 AND 5 ) ).
    cl_abap_unit_assert=>assert_equals( exp = 1
                                        act = ls_fs01-tasks_hour ).
    cl_abap_unit_assert=>assert_equals( exp = zcerp_cl_ewm_rsrc_plan=>cs_state-working
                                        act = zcerp_cl_ewm_rsrc_plan=>state_of( ls_fs01 ) ).

    " a picker that waits: logged on, a fresh task, no order
    DATA(ls_rf02) = lt_resource[ resource = `RF02` ].
    cl_abap_unit_assert=>assert_initial( ls_rf02-orders ).
    cl_abap_unit_assert=>assert_equals( exp = `PICK-07`
                                        act = ls_rf02-last_bin ).
    cl_abap_unit_assert=>assert_equals( exp = zcerp_cl_ewm_rsrc_plan=>cs_state-waiting
                                        act = zcerp_cl_ewm_rsrc_plan=>state_of( ls_rf02 ) ).

    " nobody is logged on to FS03 - where it was two hours ago is known, its orders are not read
    DATA(ls_fs03) = lt_resource[ resource = `FS03` ].
    cl_abap_unit_assert=>assert_initial( ls_fs03-user ).
    cl_abap_unit_assert=>assert_initial( ls_fs03-orders ).
    cl_abap_unit_assert=>assert_equals( exp = `GI-02`
                                        act = ls_fs03-last_bin ).
    cl_abap_unit_assert=>assert_equals( exp = `9020`
                                        act = ls_fs03-last_type ).
    cl_abap_unit_assert=>assert_true( xsdbool( ls_fs03-last_minutes BETWEEN 125 AND 126 ) ).
    cl_abap_unit_assert=>assert_equals( exp = 0
                                        act = ls_fs03-tasks_hour ).

    " a resource that confirmed nothing has no place
    cl_abap_unit_assert=>assert_initial( lt_resource[ resource = `RF03` ]-last_bin ).

  ENDMETHOD.

  METHOD no_warehouse.

    mo_source->resources_read( EXPORTING warehouse = ``
                               IMPORTING resources = DATA(lt_resource)
                                         is_error  = DATA(lv_error)
                                         messages  = DATA(lt_message) ).

    cl_abap_unit_assert=>assert_true( lv_error ).
    cl_abap_unit_assert=>assert_initial( lt_resource ).
    cl_abap_unit_assert=>assert_not_initial( lt_message ).

  ENDMETHOD.

  METHOD unknown_warehouse.

    " a warehouse number nobody knows has no resources - that is no error
    mo_source->resources_read( EXPORTING warehouse = `W999`
                               IMPORTING resources = DATA(lt_resource)
                                         is_error  = DATA(lv_error) ).

    cl_abap_unit_assert=>assert_false( lv_error ).
    cl_abap_unit_assert=>assert_initial( lt_resource ).

  ENDMETHOD.

  METHOD bins_by_type.

    mo_source->bins_read( EXPORTING warehouse     = `W100`
                                    storage_types = VALUE #( ( `0020` ) ( `0050` ) )
                          IMPORTING bins          = DATA(lt_bin)
                                    messages      = DATA(lt_message) ).

    cl_abap_unit_assert=>assert_initial( lt_message ).
    " eight picking bins, three bins of the batch storage and its block of four
    cl_abap_unit_assert=>assert_equals( exp = 15
                                        act = lines( lt_bin ) ).
    DATA(ls_bin) = lt_bin[ bin = `PICK-03` ].
    cl_abap_unit_assert=>assert_true( ls_bin-has_position ).
    cl_abap_unit_assert=>assert_equals( exp = 92
                                        act = ls_bin-x ).
    cl_abap_unit_assert=>assert_equals( exp = 78
                                        act = ls_bin-y ).
    " the system knows no place for the block
    cl_abap_unit_assert=>assert_false( lt_bin[ bin = `BL-02` ]-has_position ).

    mo_source->bins_read( EXPORTING warehouse     = `W100`
                                    storage_types = VALUE #( )
                          IMPORTING bins          = lt_bin ).
    cl_abap_unit_assert=>assert_initial( lt_bin ).

  ENDMETHOD.

  METHOD every_bin_is_known.

    mo_source->resources_read( EXPORTING warehouse = `W100`
                               IMPORTING resources = DATA(lt_resource) ).
    mo_source->bins_read( EXPORTING warehouse     = `W100`
                                    storage_types = zcerp_cl_ewm_rsrc_app=>storage_types_of( lt_resource )
                          IMPORTING bins          = DATA(lt_bin) ).

    " the last bin of every resource is a bin of the hall, of its storage type
    LOOP AT lt_resource INTO DATA(ls_resource) WHERE last_bin IS NOT INITIAL.
      cl_abap_unit_assert=>assert_true(
          act = xsdbool( line_exists( lt_bin[ bin          = ls_resource-last_bin
                                              storage_type = ls_resource-last_type ] ) )
          msg = |{ ls_resource-resource } stands on the unknown bin { ls_resource-last_bin }| ).
    ENDLOOP.

  ENDMETHOD.

  METHOD logoff_remembered.

    mo_source->logoff( EXPORTING warehouse = `W100`
                                 resource  = `FS01`
                       IMPORTING is_error  = DATA(lv_error)
                                 messages  = DATA(lt_message) ).
    cl_abap_unit_assert=>assert_false( lv_error ).
    cl_abap_unit_assert=>assert_not_initial( lt_message ).

    " the next read - by another instance, as in the next roundtrip
    mo_source = NEW zcerp_cl_ewm_rsrc_source_live( ).
    mo_source->resources_read( EXPORTING warehouse = `W100`
                               IMPORTING resources = DATA(lt_resource) ).
    DATA(ls_fs01) = lt_resource[ resource = `FS01` ].
    cl_abap_unit_assert=>assert_initial( ls_fs01-user ).
    cl_abap_unit_assert=>assert_initial( ls_fs01-orders ).
    " where it was stays known
    cl_abap_unit_assert=>assert_equals( exp = `02-05-01`
                                        act = ls_fs01-last_bin ).

  ENDMETHOD.

  METHOD logoff_refused.

    " nobody is logged on to FS03
    mo_source->logoff( EXPORTING warehouse = `W100`
                                 resource  = `FS03`
                       IMPORTING is_error  = DATA(lv_error)
                                 messages  = DATA(lt_message) ).
    cl_abap_unit_assert=>assert_true( lv_error ).
    cl_abap_unit_assert=>assert_not_initial( lt_message ).

    mo_source->logoff( EXPORTING warehouse = `W100`
                                 resource  = `XX99`
                       IMPORTING is_error  = lv_error
                                 messages  = lt_message ).
    cl_abap_unit_assert=>assert_true( lv_error ).
    cl_abap_unit_assert=>assert_not_initial( lt_message ).

  ENDMETHOD.

ENDCLASS.
