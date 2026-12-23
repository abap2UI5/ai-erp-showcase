" The live source of the operations against the mock of business-api: the
" resources of the sample warehouse W100, the users, taking a warehouse
" order away, logging off and the messages kept in the mock.

CLASS ltcl_mock DEFINITION FINAL FOR TESTING RISK LEVEL HARMLESS DURATION SHORT.

  PRIVATE SECTION.

    DATA mo_source TYPE REF TO zcerp_if_ewm_ops_source.

    METHODS setup.
    METHODS resources_and_users FOR TESTING RAISING cx_static_check.
    METHODS order_taken_away    FOR TESTING RAISING cx_static_check.
    METHODS logged_off          FOR TESTING RAISING cx_static_check.
    METHODS messages_kept       FOR TESTING RAISING cx_static_check.
    METHODS messages_fetched    FOR TESTING RAISING cx_static_check.

ENDCLASS.


CLASS ltcl_mock IMPLEMENTATION.

  METHOD setup.

    zabaputil_cl_bus_mock=>reset( ).
    mo_source = NEW zcerp_cl_ewm_ops_source_live( ).

  ENDMETHOD.

  METHOD resources_and_users.

    mo_source->resources_read( EXPORTING warehouse = `w100`
                               IMPORTING resources = DATA(lt_resource)
                                         is_error  = DATA(lv_error) ).
    cl_abap_unit_assert=>assert_false( lv_error ).
    cl_abap_unit_assert=>assert_equals( exp = `USER99`
                                        act = lt_resource[ resource = `FORK2` ]-user ).

    mo_source->users_read( IMPORTING users    = DATA(lt_user)
                                     messages = DATA(lt_message) ).
    cl_abap_unit_assert=>assert_initial( lt_message ).
    cl_abap_unit_assert=>assert_equals( exp = `User 99`
                                        act = lt_user[ user = `USER99` ]-name ).

  ENDMETHOD.

  METHOD order_taken_away.

    mo_source->resources_read( EXPORTING warehouse = `W100`
                               IMPORTING resources = DATA(lt_resource) ).
    DATA(lt_with_order) = VALUE zcerp_if_ewm_rsrc_source=>ty_t_resource(
        FOR r IN lt_resource WHERE ( orders IS NOT INITIAL ) ( r ) ).
    cl_abap_unit_assert=>assert_not_initial( lt_with_order ).
    DATA(lv_resource) = lt_with_order[ 1 ]-resource.
    DATA(lv_order) = lt_with_order[ 1 ]-orders[ 1 ].

    mo_source->order_unassign( EXPORTING warehouse = `W100`
                                         order     = lv_order
                               IMPORTING is_error  = DATA(lv_error)
                                         messages  = DATA(lt_message) ).
    cl_abap_unit_assert=>assert_false( lv_error ).
    cl_abap_unit_assert=>assert_not_initial( lt_message ).

    " the next read no more has the order on the resource
    mo_source->resources_read( EXPORTING warehouse = `W100`
                               IMPORTING resources = lt_resource ).
    DATA(lt_orders) = lt_resource[ resource = lv_resource ]-orders.
    cl_abap_unit_assert=>assert_false( xsdbool( line_exists( lt_orders[ table_line = lv_order ] ) ) ).

    " twice is an error: it has no resource any more
    mo_source->order_unassign( EXPORTING warehouse = `W100`
                                         order     = lv_order
                               IMPORTING is_error  = lv_error ).
    cl_abap_unit_assert=>assert_true( lv_error ).

  ENDMETHOD.

  METHOD logged_off.

    mo_source->logoff( EXPORTING warehouse = `W100`
                                 resource  = `FORK2`
                       IMPORTING is_error  = DATA(lv_error) ).
    cl_abap_unit_assert=>assert_false( lv_error ).

    mo_source->resources_read( EXPORTING warehouse = `W100`
                               IMPORTING resources = DATA(lt_resource) ).
    cl_abap_unit_assert=>assert_initial( lt_resource[ resource = `FORK2` ]-user ).

    " nobody is logged on any more
    mo_source->logoff( EXPORTING warehouse = `W100`
                                 resource  = `FORK2`
                       IMPORTING is_error  = lv_error ).
    cl_abap_unit_assert=>assert_true( lv_error ).

  ENDMETHOD.

  METHOD messages_kept.

    mo_source->message_send( EXPORTING warehouse = `W100`
                                       resource  = `rf01`
                                       text      = `  Please go to door 3  `
                             IMPORTING is_error  = DATA(lv_error) ).
    cl_abap_unit_assert=>assert_false( lv_error ).
    mo_source->message_send( EXPORTING warehouse = `W100`
                                       text      = `Shift change in 10 minutes`
                             IMPORTING is_error  = lv_error ).
    cl_abap_unit_assert=>assert_false( lv_error ).

    mo_source->message_send( EXPORTING warehouse = `W100`
                                       text      = ``
                             IMPORTING is_error  = lv_error ).
    cl_abap_unit_assert=>assert_true( lv_error ).

    mo_source->messages_read( EXPORTING warehouse = `W100`
                              IMPORTING result    = DATA(lt_message) ).
    cl_abap_unit_assert=>assert_equals( exp = 2
                                        act = lines( lt_message ) ).
    " the newest first
    cl_abap_unit_assert=>assert_initial( lt_message[ 1 ]-resource ).
    cl_abap_unit_assert=>assert_equals( exp = `RF01`
                                        act = lt_message[ 2 ]-resource ).
    cl_abap_unit_assert=>assert_equals( exp = `Please go to door 3`
                                        act = lt_message[ 2 ]-text ).

  ENDMETHOD.

  METHOD messages_fetched.

    mo_source->message_send( EXPORTING warehouse = `W100`
                                       text      = `To every device` ).
    mo_source->message_send( EXPORTING warehouse = `W100`
                                       resource  = `HAND1`
                                       text      = `To HAND1` ).
    mo_source->message_send( EXPORTING warehouse = `W100`
                                       resource  = `FORK1`
                                       text      = `To FORK1` ).

    " a new object - the scanner app does not share the one of the
    " operations
    DATA(li_device) = CAST zcerp_if_ewm_ops_source( NEW zcerp_cl_ewm_ops_source_live( ) ).
    li_device->messages_fetch( EXPORTING warehouse = `w100`
                                         resource  = `hand1`
                                IMPORTING result    = DATA(lt_message) ).

    cl_abap_unit_assert=>assert_equals( exp = 2
                                        act = lines( lt_message ) ).
    cl_abap_unit_assert=>assert_equals( exp = `To HAND1`
                                        act = lt_message[ 1 ]-text ).
    cl_abap_unit_assert=>assert_equals( exp = `To every device`
                                        act = lt_message[ 2 ]-text ).
    cl_abap_unit_assert=>assert_not_initial( lt_message[ 1 ]-read_on ).

    " the operations see what was fetched
    mo_source->messages_read( EXPORTING warehouse = `W100`
                              IMPORTING result    = DATA(lt_all) ).
    cl_abap_unit_assert=>assert_not_initial( lt_all[ text = `To HAND1` ]-read_on ).
    cl_abap_unit_assert=>assert_initial( lt_all[ text = `To FORK1` ]-read_on ).

    " no resource: nothing
    li_device->messages_fetch( EXPORTING warehouse = `W100`
                                         resource  = ``
                                IMPORTING result    = lt_message ).
    cl_abap_unit_assert=>assert_initial( lt_message ).

  ENDMETHOD.

ENDCLASS.
