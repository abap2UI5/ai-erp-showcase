" What the resource monitor shows of a resource, under ABAP Unit. The screen
" itself is run on the test backend, not here.

CLASS ltcl_app DEFINITION FINAL FOR TESTING RISK LEVEL HARMLESS DURATION SHORT.

  PRIVATE SECTION.

    METHODS rows_logged_on_first FOR TESTING RAISING cx_static_check.
    METHODS summary              FOR TESTING RAISING cx_static_check.
    METHODS storage_types        FOR TESTING RAISING cx_static_check.

ENDCLASS.


CLASS ltcl_app IMPLEMENTATION.

  METHOD rows_logged_on_first.

    DATA(lt_row) = zcerp_cl_ewm_rsrc_app=>rows_map(
        resources = VALUE #( ( resource = `RF03` type = `PICK` )
                             ( resource = `FS02` type = `STAP` group = `STAPLER` user = `U2`
                               orders = VALUE #( ( `1` ) ( `2` ) ) last_bin = `A` last_minutes = 75
                               tasks_hour = 3 )
                             ( resource = `FS01` user = `U1` last_bin = `B` last_minutes = 4 ) )
        places    = VALUE #( ( bin = `A` ) ) ).

    cl_abap_unit_assert=>assert_equals( exp = 3
                                        act = lines( lt_row ) ).
    cl_abap_unit_assert=>assert_equals( exp = `FS01`
                                        act = lt_row[ 1 ]-resource ).
    cl_abap_unit_assert=>assert_equals( exp = `FS02`
                                        act = lt_row[ 2 ]-resource ).
    cl_abap_unit_assert=>assert_equals( exp = `RF03`
                                        act = lt_row[ 3 ]-resource ).

    DATA(ls_fs02) = lt_row[ 2 ].
    cl_abap_unit_assert=>assert_equals( exp = `STAP / STAPLER`
                                        act = ls_fs02-object-text ).
    cl_abap_unit_assert=>assert_equals( exp = `1, 2`
                                        act = ls_fs02-orders ).
    cl_abap_unit_assert=>assert_equals( exp = `Idle`
                                        act = ls_fs02-status-text ).
    cl_abap_unit_assert=>assert_equals( exp = `Warning`
                                        act = ls_fs02-status-state ).
    cl_abap_unit_assert=>assert_equals( exp = `3`
                                        act = ls_fs02-tasks_hour ).
    cl_abap_unit_assert=>assert_true( ls_fs02-logoff-enabled ).
    " a bin in the plan can be tapped, one outside it not
    cl_abap_unit_assert=>assert_equals( exp = `Navigation`
                                        act = ls_fs02-row_type ).
    cl_abap_unit_assert=>assert_equals( exp = `Inactive`
                                        act = lt_row[ 1 ]-row_type ).

    DATA(ls_rf03) = lt_row[ 3 ].
    cl_abap_unit_assert=>assert_equals( exp = `-`
                                        act = ls_rf03-user ).
    cl_abap_unit_assert=>assert_false( ls_rf03-logoff-enabled ).
    cl_abap_unit_assert=>assert_equals( exp = `None`
                                        act = ls_rf03-status-state ).
    cl_abap_unit_assert=>assert_initial( ls_rf03-last-text ).

  ENDMETHOD.

  METHOD summary.

    cl_abap_unit_assert=>assert_equals(
        exp = `1 working, 0 without an order, 1 idle, 2 not logged on`
        act = zcerp_cl_ewm_rsrc_app=>summary_of( VALUE #(
                  ( resource = `A` user = `U` last_bin = `X` orders = VALUE #( ( `1` ) ) )
                  ( resource = `B` user = `U` )
                  ( resource = `C` )
                  ( resource = `D` ) ) ) ).

  ENDMETHOD.

  METHOD storage_types.

    cl_abap_unit_assert=>assert_equals(
        exp = VALUE string_table( ( `0010` ) ( `0020` ) )
        act = zcerp_cl_ewm_rsrc_app=>storage_types_of( VALUE #( ( last_type = `0020` )
                                                                ( last_type = `0010` )
                                                                ( last_type = `0020` )
                                                                ( resource = `X` ) ) ) ).

  ENDMETHOD.

ENDCLASS.
