"! <p class="shorttext synchronized" lang="en">Operations - the app</p>
"!
"! Start with: <em>?app_start=zcerp_cl_ewm_ops_app</em>
"! (with <em>&source=demo</em> for the sample warehouse, without a system,
"! and <em>&warehouse=...</em> to read a warehouse at once)
"!
"! The operations of an EWM warehouse for IT and the warehouse management:
"! every resource with the user logged on to it (by name), its queue, its
"! warehouse orders and its last confirmed task. A resource is logged off,
"! its warehouse orders are taken away and go back to their queues - each
"! after a question. A message is left for the device of one resource or
"! for every device.
"!
"! The data come from a <em>zcerp_if_ewm_ops_source</em>:
"! zcerp_cl_ewm_ops_source_live, which reads and posts through business-api.
"! With <em>source=demo</em> business-api answers with its mock - the sample
"! warehouse W100 - and the mock keeps the messages per user, until its test
"! data are reset (zcerp_cl_99_app, the common entry, in every roundtrip). The
"! scanner app of a device logged on to the resource fetches its messages by
"! itself every few seconds (z2ui5_if_mob_inbox of zcerp_cl_ewm_mob_host)
"! and marks them read; a push channel of the system (APC/AMC) can announce
"! them at once.
CLASS zcerp_cl_ewm_ops_app DEFINITION
  INHERITING FROM zcerp_cl_99_app
  PUBLIC
  FINAL
  CREATE PUBLIC.

  PUBLIC SECTION.

    "! A resource whose last task is older counts as idle
    CONSTANTS c_minutes_idle TYPE i VALUE 30.

    " ONLY bound data here - PUBLIC attributes are serialized every roundtrip
    TYPES:
      " a button of the action cell of a resource
      BEGIN OF ty_s_action_button,
        text        TYPE string,
        icon        TYPE string,
        type        TYPE string,
        enabled     TYPE abap_bool,
        press       TYPE string,
        press_value TYPE string,
      END OF ty_s_action_button,
      " the three actions of a resource in one cell
      BEGIN OF ty_s_resource_cell_buttons,
        message  TYPE ty_s_action_button,
        withdraw TYPE ty_s_action_button,
        logoff   TYPE ty_s_action_button,
      END OF ty_s_resource_cell_buttons,
      BEGIN OF ty_s_row,
        resource   TYPE string,
        " the resource and its kind
        device     TYPE z2ui5_cl_utk_layo_builder=>ty_s_cell_objident,
        " the name and the user
        person     TYPE z2ui5_cl_utk_layo_builder=>ty_s_cell_objident,
        status     TYPE z2ui5_cl_utk_layo_builder=>ty_s_cell_objstatus,
        queue      TYPE string,
        orders     TYPE string,
        " the bin of the last task and how long ago
        last       TYPE z2ui5_cl_utk_layo_builder=>ty_s_cell_objident,
        tasks_hour TYPE string,
        action     TYPE ty_s_resource_cell_buttons,
        logged_on  TYPE abap_bool,
        has_orders TYPE abap_bool,
      END OF ty_s_row,
      BEGIN OF ty_s_message_row,
        sent     TYPE string,
        receiver TYPE string,
        text     TYPE string,
        sender   TYPE string,
        state    TYPE string,
        status   TYPE string,
      END OF ty_s_message_row,
      BEGIN OF ty_s_option,
        key  TYPE string,
        text TYPE string,
      END OF ty_s_option,
      BEGIN OF ty_s_tile,
        title  TYPE string,
        value  TYPE string,
        footer TYPE string,
        color  TYPE string,
      END OF ty_s_tile.
    TYPES ty_t_row TYPE STANDARD TABLE OF ty_s_row WITH EMPTY KEY.
    TYPES ty_t_message_row TYPE STANDARD TABLE OF ty_s_message_row WITH EMPTY KEY.
    TYPES ty_t_option TYPE STANDARD TABLE OF ty_s_option WITH EMPTY KEY.
    TYPES ty_t_tile TYPE STANDARD TABLE OF ty_s_tile WITH EMPTY KEY.

    DATA warehouse    TYPE string.
    DATA t_row        TYPE ty_t_row.
    DATA t_tile       TYPE ty_t_tile.
    DATA t_message    TYPE ty_t_message_row.
    DATA t_receiver   TYPE ty_t_option.
    DATA receiver     TYPE string.
    DATA message_text TYPE string.
    DATA table_title  TYPE string.
    DATA resource_layout TYPE REF TO z2ui5_cl_utk_layo_manager.

    "! The rows of the list: the logged-on resources first, then by
    "! resource. The user with the name the system knows; a resource is
    "! active, idle (no task for c_minutes_idle) or not logged on.
    CLASS-METHODS rows_of
      IMPORTING
        resources     TYPE zcerp_if_ewm_rsrc_source=>ty_t_resource
        users         TYPE zcerp_if_ewm_ops_source=>ty_t_user
      RETURNING
        VALUE(result) TYPE ty_t_row.

    "! The tiles: logged on, idle, warehouse orders on resources
    CLASS-METHODS tiles_of
      IMPORTING
        rows          TYPE ty_t_row
      RETURNING
        VALUE(result) TYPE ty_t_tile.

    "! The messages as the list shows them
    CLASS-METHODS message_rows_of
      IMPORTING
        messages      TYPE zcerp_if_ewm_ops_source=>ty_t_message
      RETURNING
        VALUE(result) TYPE ty_t_message_row.

  PROTECTED SECTION.
    METHODS app_main REDEFINITION.
    DATA client      TYPE REF TO z2ui5_if_client.
    DATA source      TYPE REF TO zcerp_if_ewm_ops_source.
    " the resources as read, for the actions
    DATA mt_resource TYPE zcerp_if_ewm_rsrc_source=>ty_t_resource.
    " what the question asked about: LOGOFF or UNASSIGN, and the resource
    DATA mv_pending  TYPE string.
    DATA mv_resource TYPE string.

    METHODS view_display.
    METHODS layouts_init.
    METHODS on_event.
    METHODS data_load.
    METHODS messages_load.
    METHODS ask
      IMPORTING
        action   TYPE string
        resource TYPE string.
    METHODS confirmed.

  PRIVATE SECTION.
ENDCLASS.


CLASS zcerp_cl_ewm_ops_app IMPLEMENTATION.

  METHOD app_main.

    me->client = client.

    IF client->check_on_init( ).
      layouts_init( ).
      warehouse = to_upper( condense( client->get_start_param( `warehouse` ) ) ).
      source = NEW zcerp_cl_ewm_ops_source_live( ).
      IF warehouse IS INITIAL.
        warehouse = user_default( `/SCWM/LGN` ).
      ENDIF.
      IF warehouse IS NOT INITIAL.
        data_load( ).
      ELSE.
        strip->set( `Please enter a warehouse number and read.` ).
      ENDIF.
      view_display( ).
    ELSEIF client->check_on_event( z2ui5_cl_utk_pop_confirm=>cs_event-confirmed ).
      confirmed( ).
      view_display( ).
    ELSEIF client->check_on_navigated( ).
      " back from a popup - the layout popup of the resources among them
      z2ui5_cl_utk_layo_pop=>take_over( client = client layout = resource_layout ).
      " back from the question
      view_display( ).
    ELSEIF client->check_on_event( ).
      on_event( ).
    ENDIF.

  ENDMETHOD.

  METHOD view_display.

    DATA(view) = z2ui5_cl_ui5_view_builder=>factory( ).

    DATA(page) = view->ele( n = `View` ns = `mvc`
        )->a( n = `xmlns`        v = `sap.m`
        )->a( n = `xmlns:mvc`    v = `sap.ui.core.mvc`
        )->a( n = `xmlns:core`   v = `sap.ui.core`
        )->a( n = `displayBlock` v = `true`
        )->a( n = `height`       v = `100%`

        )->ele( `Page`
            )->a( n = `class` v = `erpPage erpWork` ).
    zcerp_cl_99_showcase=>toolbar( page = page title = `AI ERP Showcase` icon = `sap-icon://factory`
        back = COND #( WHEN client->check_app_prev_stack( ) = abap_true THEN client->_event_nav_app_leave( ) ) ).

    DATA(box) = zcerp_cl_99_showcase=>workspace( page = page app = `ZCERP_CL_EWM_OPS_APP`
        title = `Operations` ).

    box->ele( `HBox`
        )->a( n = `alignItems` v = `End`
        )->a( n = `wrap`       v = `Wrap`

        )->ele( `VBox`
            )->a( n = `class` v = `sapUiSmallMarginEnd`
            )->tag( `Label`
                )->a( n = `text`     v = `Warehouse number`
                )->a( n = `labelFor` v = `warehouse`
            )->tag( `Input`
                )->a( n = `id`     v = `warehouse`
                )->a( n = `value`  v = client->_bind( warehouse )
                )->a( n = `width`  v = `8rem`
                )->a( n = `submit` v = client->_event( `READ` )
        )->end(

        )->tag( `Button`
            )->a( n = `text`  v = `Read`
            )->a( n = `icon`  v = `sap-icon://refresh`
            )->a( n = `type`  v = `Emphasized`
            )->a( n = `press` v = client->_event( `READ` ) ).

    strip->set_output( client      = client
                       view        = box
                       style_class = `sapUiSmallMarginTop` ).

    box->ele( `FlexBox`
        )->a( n = `wrap`  v = `Wrap`
        )->a( n = `class` v = `sapUiSmallMarginTop`
        )->a( n = `items` v = client->_bind( t_tile )

        )->ele( `GenericTile`
            )->a( n = `header`    v = `{TITLE}`
            )->a( n = `frameType` v = `OneByOne`
            )->a( n = `class`     v = `sapUiTinyMarginEnd sapUiTinyMarginTop`

            )->ele( `TileContent`
                )->a( n = `footer` v = `{FOOTER}`

                )->tag( `NumericContent`
                    )->a( n = `value`      v = `{VALUE}`
                    )->a( n = `valueColor` v = `{COLOR}`
                    )->a( n = `withMargin` v = `false` ).

    " the three actions of a resource in one cell; queue, orders and last
    " task move into the row on a screen narrower than a desktop
    z2ui5_cl_utk_layo_builder=>xml_build_table(
        i_data         = REF #( t_row )
        i_no_data_text = `No resources read`
        i_xml          = box->ele( `VBox`
                             )->a( n = `class` v = `sapUiMediumMarginTop` )
        i_client       = client
        i_layout       = resource_layout
        i_headertext   = client->_bind( table_title )
        i_col_sort     = abap_true ).

    " a message for the device of a resource or for every device
    DATA(panel) = box->ele( `Panel`
        )->a( n = `headerText` v = `Message to a device`
        )->a( n = `class`      v = `sapUiMediumMarginTop` ).

    panel->ele( `HBox`
        )->a( n = `alignItems` v = `End`
        )->a( n = `wrap`       v = `Wrap`

        )->ele( `VBox`
            )->a( n = `class` v = `sapUiSmallMarginEnd`
            )->tag( `Label`
                )->a( n = `text`     v = `To`
                )->a( n = `labelFor` v = `receiver`
            )->ele( `Select`
                )->a( n = `id`          v = `receiver`
                )->a( n = `selectedKey` v = client->_bind( receiver )
                )->a( n = `items`       v = client->_bind( t_receiver )
                )->a( n = `width`       v = `16rem`
                )->tag( n = `Item` ns = `core`
                    )->a( n = `key`  v = `{KEY}`
                    )->a( n = `text` v = `{TEXT}`
            )->end(
        )->end(

        )->ele( `VBox`
            )->a( n = `class` v = `sapUiSmallMarginEnd`
            )->tag( `Label`
                )->a( n = `text`     v = `Text`
                )->a( n = `labelFor` v = `message_text`
            )->tag( `Input`
                )->a( n = `id`          v = `message_text`
                )->a( n = `value`       v = client->_bind( message_text )
                )->a( n = `maxLength`   v = `255`
                )->a( n = `width`       v = `32rem`
                )->a( n = `placeholder` v = `e.g. Please clear door 3`
                )->a( n = `submit`      v = client->_event( `SEND` )
        )->end(

        )->tag( `Button`
            )->a( n = `text`  v = `Send`
            )->a( n = `icon`  v = `sap-icon://paper-plane`
            )->a( n = `type`  v = `Emphasized`
            )->a( n = `press` v = client->_event( `SEND` ) ).

    panel->tag( `MessageStrip`
        )->a( n = `text`     v = `The scanner app logged on to the resource shows the message within seconds and marks it read - at once with a push channel (APC and AMC). A message to every device reaches all of them.`
        )->a( n = `type`     v = `Information`
        )->a( n = `showIcon` v = `true`
        )->a( n = `class`    v = `sapUiSmallMarginTop` ).

    panel->ele( `Table`
        )->a( n = `items`      v = client->_bind( t_message )
        )->a( n = `noDataText` v = `No message yet`
        )->a( n = `class`      v = `sapUiSmallMarginTop`

        )->ele( `columns`
            )->ele( `Column`
                )->a( n = `width` v = `10rem`

                )->tag( `Text`
                    )->a( n = `text` v = `Sent`
            )->end(
            )->ele( `Column`
                )->a( n = `width` v = `10rem`

                )->tag( `Text`
                    )->a( n = `text` v = `To`
            )->end(
            )->ele( `Column`
                )->tag( `Text`
                    )->a( n = `text` v = `Text`
            )->end(
            )->ele( `Column`
                )->a( n = `width` v = `8rem`

                )->tag( `Text`
                    )->a( n = `text` v = `From`
            )->end(
            )->ele( `Column`
                )->a( n = `width` v = `9rem`

                )->tag( `Text`
                    )->a( n = `text` v = `Status`
            )->end(
        )->end(

        )->ele( `items`
            )->ele( `ColumnListItem`
                )->ele( `cells`
                    )->tag( `Text`
                        )->a( n = `text` v = `{SENT}`
                    )->tag( `Text`
                        )->a( n = `text` v = `{RECEIVER}`
                    )->tag( `Text`
                        )->a( n = `text` v = `{TEXT}`
                    )->tag( `Text`
                        )->a( n = `text` v = `{SENDER}`
                    )->tag( `ObjectStatus`
                        )->a( n = `text`  v = `{STATUS}`
                        )->a( n = `state` v = `{STATE}` ).

    client->view_display( view->stringify( ) ).

  ENDMETHOD.

  METHOD on_event.

    CASE client->get_event( ).
      WHEN `READ`.
        data_load( ).
        view_display( ).
      WHEN `TO`.
        receiver = client->get_event_arg( ).
        client->message_toast_display( |Message to resource { receiver } - enter the text below.| ).
        view_display( ).
      WHEN `SEND`.
        TRY.
            source->message_send( EXPORTING warehouse = warehouse
                                            resource  = receiver
                                            text      = message_text
                                  IMPORTING is_error  = DATA(lv_error)
                                            messages  = DATA(lt_message) ).
          CATCH cx_root INTO DATA(lx_error).
            lv_error = abap_true.
            lt_message = VALUE #( ( lx_error->get_text( ) ) ).
        ENDTRY.
        strip->set_texts( val  = lt_message
                          type = COND string( WHEN lv_error = abap_true THEN `Error` ELSE `Success` ) ).
        IF lv_error = abap_false.
          CLEAR message_text.
        ENDIF.
        messages_load( ).
        view_display( ).
      WHEN `LOGOFF`.
        ask( action   = `LOGOFF`
             resource = client->get_event_arg( ) ).
      WHEN `UNASSIGN`.
        ask( action   = `UNASSIGN`
             resource = client->get_event_arg( ) ).
      WHEN OTHERS.
        " the settings and the column sort of the resources
        z2ui5_cl_utk_layo_pop=>on_event_layout( client = client
                                                layout = resource_layout
                                                data   = REF #( t_row ) ).
    ENDCASE.

  ENDMETHOD.

  METHOD layouts_init.

    resource_layout = z2ui5_cl_utk_layo_manager=>factory(
        data     = REF #( t_row )
        control  = z2ui5_cl_utk_layo_manager=>m_table
        handle01 = zabaputil_cl_util_util_context=>rtti_get_classname_by_ref( me )
        handle02 = `RESOURCES`
        t_column = VALUE #( ( fname = `RESOURCE`   hidden = abap_true )
                            ( fname = `DEVICE`     text = `Resource` width = `8rem` )
                            ( fname = `PERSON`     text = `User` width = `10rem` )
                            ( fname = `STATUS`     text = `State` width = `8rem` )
                            ( fname = `QUEUE`      text = `Queue` width = `6rem` min_screen_width = `Desktop` )
                            ( fname = `ORDERS`     text = `Warehouse orders` min_screen_width = `Desktop` )
                            ( fname = `LAST`       text = `Last task` width = `9rem` min_screen_width = `Desktop` )
                            ( fname = `TASKS_HOUR` text = `per hour` width = `5rem` halign = `End` )
                            ( fname = `ACTION`     text = `Action` width = `22rem` halign = `End` )
                            ( fname = `LOGGED_ON`  hidden = abap_true )
                            ( fname = `HAS_ORDERS` hidden = abap_true ) ) ).

  ENDMETHOD.

  METHOD ask.

    DATA(ls_resource) = VALUE #( mt_resource[ resource = resource ] OPTIONAL ).
    mv_pending  = action.
    mv_resource = resource.
    DATA(lv_question) = COND string(
        WHEN action = `LOGOFF`
        THEN |Log { ls_resource-user } off from resource { resource }? Work started on the device is lost.|
        ELSE |Withdraw the warehouse orders { concat_lines_of( table = ls_resource-orders
                                                   sep   = `, ` ) } from resource { resource }? | &&
             `They go back to their queue.` ).
    client->nav_app_call( z2ui5_cl_utk_pop_confirm=>factory(
                              i_question_text       = lv_question
                              i_title               = `Confirmation`
                              i_button_text_confirm = COND #( WHEN action = `LOGOFF` THEN `Log off` ELSE `Withdraw` )
                              i_button_text_cancel  = `Cancel` ) ).

  ENDMETHOD.

  METHOD confirmed.

    DATA lt_all TYPE string_table.

    DATA(lv_error) = abap_false.
    TRY.
        CASE mv_pending.
          WHEN `LOGOFF`.
            source->logoff( EXPORTING warehouse = warehouse
                                      resource  = mv_resource
                            IMPORTING is_error  = lv_error
                                      messages  = lt_all ).
          WHEN `UNASSIGN`.
            DATA(ls_resource) = VALUE #( mt_resource[ resource = mv_resource ] OPTIONAL ).
            LOOP AT ls_resource-orders INTO DATA(lv_order).
              source->order_unassign( EXPORTING warehouse = warehouse
                                                order     = lv_order
                                      IMPORTING is_error  = DATA(lv_one_error)
                                                messages  = DATA(lt_message) ).
              INSERT LINES OF lt_message INTO TABLE lt_all.
              IF lv_one_error = abap_true.
                lv_error = abap_true.
              ENDIF.
            ENDLOOP.
        ENDCASE.
      CATCH cx_root INTO DATA(lx_error).
        lv_error = abap_true.
        lt_all = VALUE #( ( lx_error->get_text( ) ) ).
    ENDTRY.
    CLEAR: mv_pending, mv_resource.

    data_load( ).
    strip->set_texts( val  = lt_all
                      type = COND string( WHEN lv_error = abap_true THEN `Error` ELSE `Success` ) ).

  ENDMETHOD.

  METHOD data_load.

    CLEAR: t_row, t_tile, mt_resource, table_title.
    strip->clear( ).

    warehouse = to_upper( condense( warehouse ) ).
    IF warehouse IS INITIAL.
      strip->set( val  = `Please enter a warehouse number.`
                  type = `Warning` ).
      RETURN.
    ENDIF.

    TRY.
        source->resources_read( EXPORTING warehouse = warehouse
                                IMPORTING resources = mt_resource
                                          messages  = DATA(lt_message) ).
        source->users_read( IMPORTING users    = DATA(lt_user)
                                      messages = DATA(lt_user_message) ).
        INSERT LINES OF lt_user_message INTO TABLE lt_message.
      CATCH cx_root INTO DATA(lx_error).
        lt_message = VALUE #( ( lx_error->get_text( ) ) ).
    ENDTRY.
    IF lt_message IS NOT INITIAL.
      strip->set_texts( val  = lt_message
                        type = `Warning` ).
    ENDIF.

    t_row  = rows_of( resources = mt_resource
                      users     = lt_user ).
    t_tile = tiles_of( t_row ).
    table_title = |Resources in warehouse { warehouse } ({ lines( t_row ) })|.

    t_receiver = VALUE #( ( key = `` text = `All devices of the warehouse` ) ).
    LOOP AT t_row INTO DATA(ls_row).
      INSERT VALUE #( key  = ls_row-resource
                      text = COND #( WHEN ls_row-logged_on = abap_true
                                     THEN |{ ls_row-resource } - { ls_row-person-title }|
                                     ELSE |{ ls_row-resource } (not logged on)| ) ) INTO TABLE t_receiver.
    ENDLOOP.
    IF NOT line_exists( t_receiver[ key = receiver ] ).
      CLEAR receiver.
    ENDIF.

    messages_load( ).

  ENDMETHOD.

  METHOD messages_load.

    TRY.
        source->messages_read( EXPORTING warehouse = warehouse
                               IMPORTING result    = DATA(lt_message) ).
        t_message = message_rows_of( lt_message ).
      CATCH cx_root INTO DATA(lx_error).
        strip->set( val  = lx_error->get_text( )
                    type = `Error` ).
    ENDTRY.

  ENDMETHOD.

  METHOD rows_of.

    LOOP AT resources INTO DATA(ls_resource).
      DATA(lv_logged_on) = xsdbool( ls_resource-user IS NOT INITIAL ).
      DATA(lv_name) = VALUE #( users[ user = ls_resource-user ]-name OPTIONAL ).
      DATA(lv_idle) = xsdbool( lv_logged_on = abap_true
                               AND ( ls_resource-last_bin IS INITIAL OR ls_resource-last_minutes > c_minutes_idle ) ).
      INSERT VALUE #(
          resource   = ls_resource-resource
          device     = VALUE #( title = ls_resource-resource
                                text  = condense( |{ SWITCH string( ls_resource-type WHEN `FORK` THEN `Forklift`
                                                                                     WHEN `HAND` THEN `Handheld`
                                                                                     ELSE ls_resource-type ) } { ls_resource-group }| ) )
          person     = VALUE #( title = COND #( WHEN lv_logged_on = abap_false THEN `-`
                                                WHEN lv_name IS NOT INITIAL THEN lv_name
                                                ELSE ls_resource-user )
                                text  = ls_resource-user )
          status     = VALUE #( text  = COND #( WHEN lv_logged_on = abap_false THEN `not logged on`
                                                WHEN lv_idle = abap_true THEN `logged on, idle`
                                                ELSE `working` )
                                state = COND #( WHEN lv_logged_on = abap_false THEN `None`
                                                WHEN lv_idle = abap_true THEN `Warning`
                                                ELSE `Success` ) )
          queue      = ls_resource-queue
          orders     = COND #( WHEN ls_resource-orders IS INITIAL THEN `-`
                               ELSE concat_lines_of( table = ls_resource-orders
                                                     sep   = `, ` ) )
          last       = VALUE #( title = COND #( WHEN ls_resource-last_bin IS INITIAL THEN `-` ELSE ls_resource-last_bin )
                                text  = COND #( WHEN ls_resource-last_bin IS INITIAL THEN `none in this shift`
                                                ELSE |{ zcerp_cl_ewm_queue_app=>age_text( ls_resource-last_minutes ) } ago| ) )
          tasks_hour = |{ ls_resource-tasks_hour }|
          action     = VALUE #( message  = VALUE #( text        = `Message`
                                                    icon        = `sap-icon://email`
                                                    type        = `Transparent`
                                                    enabled     = abap_true
                                                    press       = `TO`
                                                    press_value = ls_resource-resource )
                                withdraw = VALUE #( text        = `Withdraw order`
                                                    icon        = `sap-icon://undo`
                                                    type        = `Transparent`
                                                    enabled     = xsdbool( ls_resource-orders IS NOT INITIAL )
                                                    press       = `UNASSIGN`
                                                    press_value = ls_resource-resource )
                                logoff   = VALUE #( text        = `Log off`
                                                    icon        = `sap-icon://log`
                                                    type        = `Reject`
                                                    enabled     = lv_logged_on
                                                    press       = `LOGOFF`
                                                    press_value = ls_resource-resource ) )
          logged_on  = lv_logged_on
          has_orders = xsdbool( ls_resource-orders IS NOT INITIAL ) ) INTO TABLE result.
    ENDLOOP.
    SORT result BY logged_on DESCENDING resource ASCENDING.

  ENDMETHOD.

  METHOD tiles_of.

    DATA(lv_on) = 0.
    DATA(lv_idle) = 0.
    DATA(lv_orders) = 0.
    LOOP AT rows INTO DATA(ls_row).
      IF ls_row-logged_on = abap_true.
        lv_on = lv_on + 1.
      ENDIF.
      IF ls_row-status-state = `Warning`.
        lv_idle = lv_idle + 1.
      ENDIF.
      IF ls_row-has_orders = abap_true.
        SPLIT ls_row-orders AT `, ` INTO TABLE DATA(lt_order).
        lv_orders = lv_orders + lines( lt_order ).
      ENDIF.
    ENDLOOP.

    result = VALUE #( ( title  = `Logged on`
                        value  = |{ lv_on }|
                        footer = |of { lines( rows ) } resources|
                        color  = `Good` )
                      ( title  = `Idle`
                        value  = |{ lv_idle }|
                        footer = |without a task for { c_minutes_idle } min|
                        color  = COND #( WHEN lv_idle = 0 THEN `Good` ELSE `Critical` ) )
                      ( title  = `Warehouse orders`
                        value  = |{ lv_orders }|
                        footer = `at resources`
                        color  = `Neutral` ) ).

  ENDMETHOD.

  METHOD message_rows_of.

    LOOP AT messages INTO DATA(ls_message).
      DATA(lv_read) = xsdbool( ls_message-read_on IS NOT INITIAL ).
      INSERT VALUE #( sent     = |{ zabaputil_cl_util_util_context=>conv_date_to_string( val    = ls_message-created_on
                                                                                     format = `DD.MM.YYYY` ) } | &&
                                 |{ ls_message-created_at TIME = ISO }|
                      receiver = COND #( WHEN ls_message-resource IS INITIAL
                                         THEN `all devices`
                                         ELSE ls_message-resource )
                      text     = ls_message-text
                      sender   = ls_message-created_by
                      state    = COND #( WHEN lv_read = abap_true THEN `Success` ELSE `Warning` )
                      status   = COND #( WHEN lv_read = abap_true
                                         THEN |fetched { ls_message-read_at TIME = ISO }|
                                         ELSE `waiting for the device` ) ) INTO TABLE result.
    ENDLOOP.

  ENDMETHOD.

ENDCLASS.
