" The operations app under ABAP Unit: the rows and tiles it makes of the
" resources and the messages. The screen is run on the test backend.

CLASS ltcl_app DEFINITION FINAL FOR TESTING RISK LEVEL HARMLESS DURATION SHORT.

  PRIVATE SECTION.

    METHODS rows_by_state   FOR TESTING RAISING cx_static_check.
    METHODS tiles_counted   FOR TESTING RAISING cx_static_check.
    METHODS messages_shown  FOR TESTING RAISING cx_static_check.

    METHODS resources
      RETURNING
        VALUE(result) TYPE zcerp_if_ewm_rsrc_source=>ty_t_resource.

ENDCLASS.


CLASS ltcl_app IMPLEMENTATION.

  METHOD resources.

    result = VALUE #(
        ( resource = `RF01` type = `HAND` group = `G2` user = `WORKER03` queue = `OUTBOUND`
          orders = VALUE #( ( `2000001` ) ( `2000002` ) ) last_bin = `PICK-03` last_minutes = 5 tasks_hour = 12 )
        ( resource = `FS02` type = `FORK` group = `G1` user = `WORKER02` queue = `REPLEN`
          last_bin = `GR-01` last_minutes = 90 )
        ( resource = `FORK9` type = `FORK` group = `G1` ) ).

  ENDMETHOD.

  METHOD rows_by_state.

    DATA(lt_row) = zcerp_cl_ewm_ops_app=>rows_of( resources = resources( )
                                                  users     = VALUE #( ( user = `WORKER03` name = `User 07` ) ) ).

    " logged on first, then by resource
    cl_abap_unit_assert=>assert_equals( exp = `FS02`
                                        act = lt_row[ 1 ]-resource ).
    cl_abap_unit_assert=>assert_equals( exp = `FORK9`
                                        act = lt_row[ 3 ]-resource ).
    " the name the system knows, else the user
    cl_abap_unit_assert=>assert_equals( exp = `User 07`
                                        act = lt_row[ resource = `RF01` ]-person-title ).
    cl_abap_unit_assert=>assert_equals( exp = `WORKER02`
                                        act = lt_row[ resource = `FS02` ]-person-title ).
    " a last task 90 minutes ago: idle
    cl_abap_unit_assert=>assert_equals( exp = `Warning`
                                        act = lt_row[ resource = `FS02` ]-status-state ).
    cl_abap_unit_assert=>assert_equals( exp = `Success`
                                        act = lt_row[ resource = `RF01` ]-status-state ).
    cl_abap_unit_assert=>assert_equals( exp = `2000001, 2000002`
                                        act = lt_row[ resource = `RF01` ]-orders ).
    cl_abap_unit_assert=>assert_true( lt_row[ resource = `RF01` ]-has_orders ).
    cl_abap_unit_assert=>assert_false( lt_row[ resource = `FORK9` ]-logged_on ).
    cl_abap_unit_assert=>assert_equals( exp = `Forklift G1`
                                        act = lt_row[ resource = `FORK9` ]-device-text ).

  ENDMETHOD.

  METHOD tiles_counted.

    DATA(lt_tile) = zcerp_cl_ewm_ops_app=>tiles_of( zcerp_cl_ewm_ops_app=>rows_of( resources = resources( )
                                                                                   users     = VALUE #( ) ) ).

    cl_abap_unit_assert=>assert_equals( exp = `2`
                                        act = lt_tile[ title = `Logged on` ]-value ).
    cl_abap_unit_assert=>assert_equals( exp = `1`
                                        act = lt_tile[ title = `Idle` ]-value ).
    cl_abap_unit_assert=>assert_equals( exp = `2`
                                        act = lt_tile[ title = `Warehouse orders` ]-value ).

  ENDMETHOD.

  METHOD messages_shown.

    DATA(lt_row) = zcerp_cl_ewm_ops_app=>message_rows_of(
        VALUE #( ( text = `Clear door 3` created_on = '20261204' created_at = '101500' created_by = `SHIFT01` )
                 ( text = `Break` resource = `RF01` created_on = '20261204' created_at = '091000'
                   read_on = '20261204' read_at = '091200' ) ) ).

    cl_abap_unit_assert=>assert_equals( exp = `04.12.2026 10:15:00`
                                        act = lt_row[ 1 ]-sent ).
    cl_abap_unit_assert=>assert_equals( exp = `all devices`
                                        act = lt_row[ 1 ]-receiver ).
    cl_abap_unit_assert=>assert_equals( exp = `Warning`
                                        act = lt_row[ 1 ]-state ).
    cl_abap_unit_assert=>assert_equals( exp = `fetched 09:12:00`
                                        act = lt_row[ 2 ]-status ).

  ENDMETHOD.

ENDCLASS.
