"! <p class="shorttext synchronized" lang="en">Resources - the app</p>
"!
"! Start with: <em>?app_start=zcerp_cl_ewm_rsrc_app</em>
"! (with <em>&source=demo</em> for the sample warehouse, without a system,
"! and <em>&warehouse=...</em> to read a warehouse at once)
"!
"! Who works on what in an EWM warehouse, without the classic GUI monitor: one
"! row per resource with the user logged on, the queue, the warehouse
"! orders it has, its last confirmed task and how many tasks it confirmed
"! in the last hour - and whether it works, waits or is idle. A resource can
"! be logged off, so that its orders go back to their queue.
"!
"! The second view is the hall plan: every resource is a dot at the bin of
"! its last confirmed task - there is no positioning hardware behind it. A
"! click on a bin ranks the resources by their way to it, around the bins,
"! and draws the way of the nearest one: a proposal which forklift to send,
"! the shift lead decides. The screen is German,
"! the code is English.
"!
"! The resources come from a <em>zcerp_if_ewm_rsrc_source</em>:
"! zcerp_cl_ewm_rsrc_source_live, which reads through business-api. With
"! <em>source=demo</em> business-api answers with its mock - the sample
"! warehouse W100 - and a resource that was logged off stays logged off for
"! the session (zcerp_cl_99_app, the common entry, in every roundtrip).
CLASS zcerp_cl_ewm_rsrc_app DEFINITION
  INHERITING FROM zcerp_cl_99_app
  PUBLIC
  FINAL
  CREATE PUBLIC.

  PUBLIC SECTION.

    " ONLY bound data here - PUBLIC attributes are serialized every roundtrip
    TYPES:
      " the button of a row - a button of ui-toolkit's layouts that can be
      " switched off (i_t_cell_control)
      BEGIN OF ty_s_row_button,
        text        TYPE string,
        icon        TYPE string,
        enabled     TYPE abap_bool,
        press       TYPE string,
        press_value TYPE string,
      END OF ty_s_row_button,
      BEGIN OF ty_s_row,
        " the key of the row, hidden - OBJECT shows it with its kind
        resource   TYPE string,
        object     TYPE z2ui5_cl_utk_layo_builder=>ty_s_cell_objident,
        user       TYPE string,
        queue      TYPE string,
        orders     TYPE string,
        " the bin of the last confirmation and how long ago
        last       TYPE z2ui5_cl_utk_layo_builder=>ty_s_cell_objident,
        tasks_hour TYPE string,
        status     TYPE z2ui5_cl_utk_layo_builder=>ty_s_cell_objstatus,
        logoff     TYPE ty_s_row_button,
        " Navigation for a resource with a place in the plan, Inactive otherwise
        row_type   TYPE string,
      END OF ty_s_row,
      BEGIN OF ty_s_rank,
        resource TYPE string,
        title    TYPE string,
        info     TYPE string,
        state    TYPE string,
      END OF ty_s_rank.
    TYPES ty_t_row TYPE STANDARD TABLE OF ty_s_row WITH EMPTY KEY.
    TYPES ty_t_rank TYPE STANDARD TABLE OF ty_s_rank WITH EMPTY KEY.

    DATA warehouse  TYPE string.
    DATA t_row      TYPE ty_t_row.
    DATA list_title TYPE string.
    " the layout of the list (ui-toolkit) - users arrange and save it
    DATA row_layout TYPE REF TO z2ui5_cl_utk_layo_manager.
    DATA summary    TYPE string.
    " LIST or PLAN: the tab shown
    DATA tab        TYPE string VALUE `LIST`.

    " the hall plan
    DATA t_item     TYPE z2ui5_cl_cci_floor_plan=>ty_t_item.
    DATA t_area     TYPE z2ui5_cl_cci_floor_plan=>ty_t_area.
    DATA t_line     TYPE z2ui5_cl_cci_floor_plan=>ty_t_line.
    DATA t_marker   TYPE z2ui5_cl_cci_floor_plan=>ty_t_marker.
    DATA t_rank     TYPE ty_t_rank.
    DATA selected   TYPE string.
    DATA fit_keys   TYPE string.
    DATA rank_title TYPE string VALUE `Resources by route to the bin`.

    "! The rows of the list: a resource in words, logged-on ones first
    CLASS-METHODS rows_map
      IMPORTING
        resources     TYPE zcerp_if_ewm_rsrc_source=>ty_t_resource
        places        TYPE zcerp_cl_ewm_rsrc_plan=>ty_t_place OPTIONAL
      RETURNING
        VALUE(result) TYPE ty_t_row.

    "! How many resources work, wait, are idle and are not logged on - in words
    CLASS-METHODS summary_of
      IMPORTING
        resources     TYPE zcerp_if_ewm_rsrc_source=>ty_t_resource
      RETURNING
        VALUE(result) TYPE string.

    "! The storage types of the last bins, each once - what the plan reads
    CLASS-METHODS storage_types_of
      IMPORTING
        resources     TYPE zcerp_if_ewm_rsrc_source=>ty_t_resource
      RETURNING
        VALUE(result) TYPE string_table.

  PROTECTED SECTION.
    METHODS app_main REDEFINITION.
    DATA client        TYPE REF TO z2ui5_if_client.
    DATA source        TYPE REF TO zcerp_if_ewm_rsrc_source.
    DATA mt_resource   TYPE zcerp_if_ewm_rsrc_source=>ty_t_resource.
    " the resource whose log-off waits for its confirmation
    DATA mv_to_logoff  TYPE string.
    " the plan as zcerp_cl_ewm_rsrc_plan laid it out - what the way is found on
    DATA mt_item       TYPE zcerp_cl_ewm_rsrc_plan=>ty_t_item.
    DATA mt_area       TYPE zcerp_cl_ewm_rsrc_plan=>ty_t_area.

    METHODS view_display.
    METHODS layouts_init.
    METHODS on_event.
    METHODS resources_load.
    METHODS plan_build
      IMPORTING
        messages TYPE string_table OPTIONAL.
    METHODS bin_rank.
    METHODS marker_show
      IMPORTING
        resource TYPE string.
    METHODS row_show
      IMPORTING
        resource TYPE string.
    METHODS logoff_ask
      IMPORTING
        resource TYPE string.
    METHODS logoff_post.

  PRIVATE SECTION.
ENDCLASS.


CLASS zcerp_cl_ewm_rsrc_app IMPLEMENTATION.

  METHOD app_main.

    me->client = client.

    IF client->check_on_init( ).
      warehouse = to_upper( condense( client->get_start_param( `warehouse` ) ) ).
      source = NEW zcerp_cl_ewm_rsrc_source_live( ).
      IF warehouse IS INITIAL.
        warehouse = user_default( `/SCWM/LGN` ).
      ENDIF.
      IF warehouse IS NOT INITIAL.
        resources_load( ).
      ELSE.
        strip->set( `Please enter a warehouse number and read.` ).
      ENDIF.
      layouts_init( ).
      view_display( ).
    ELSEIF client->check_on_event( z2ui5_cl_utk_pop_confirm=>cs_event-confirmed ).
      " yes to the question of logoff_ask( )
      logoff_post( ).
      view_display( ).
    ELSEIF client->check_on_navigated( ).
      CLEAR mv_to_logoff.
      " back from the layout popup of the list
      z2ui5_cl_utk_layo_pop=>take_over( client = client layout = row_layout ).
      view_display( ).
    ELSEIF client->check_on_event( ).
      on_event( ).
    ENDIF.

  ENDMETHOD.

  METHOD view_display.

    DATA(view) = z2ui5_cl_ui5_view_builder=>factory( ).

    DATA(root) = view->ele( n = `View` ns = `mvc`
        )->a( n = `xmlns`        v = `sap.m`
        )->a( n = `xmlns:core` v = `sap.ui.core`
        )->a( n = `xmlns:mvc`    v = `sap.ui.core.mvc`
        )->a( n = `displayBlock` v = `true`
        )->a( n = `height`       v = `100%` ).

    z2ui5_cl_cci=>xmlns( root ).

    DATA(page) = root->ele( `Shell`
        )->ele( `Page`
            )->a( n = `class` v = `erpPage erpWork` ).
    zcerp_cl_99_showcase=>toolbar( page = page title = `AI ERP Showcase` icon = `sap-icon://factory`
        back = COND #( WHEN client->check_app_prev_stack( ) = abap_true THEN client->_event_nav_app_leave( ) ) ).

    DATA(box) = zcerp_cl_99_showcase=>workspace( page = page app = `ZCERP_CL_EWM_RSRC_APP`
        title = `Resources` ).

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
            )->a( n = `press` v = client->_event( `READ` )
            )->a( n = `class` v = `sapUiSmallMarginEnd`
        )->tag( `Text`
            )->a( n = `text`  v = client->_bind( summary )
            )->a( n = `class` v = `sapUiTinyMarginBottom` ).

    strip->set_output( client      = client
                       view        = box
                       style_class = `sapUiSmallMarginTop` ).

    DATA(tabs) = box->ele( `IconTabBar`
        )->a( n = `selectedKey` v = client->_bind( tab )
        )->a( n = `expandable`  v = `false`
        )->a( n = `class`       v = `sapUiSmallMarginTop`
        )->ele( `items` ).

    DATA(list) = tabs->ele( `IconTabFilter`
        )->a( n = `key`  v = `LIST`
        )->a( n = `text` v = `List`
        )->a( n = `icon` v = `sap-icon://list` ).

    " a row with a place in the plan can be tapped (ROW_TYPE)
    z2ui5_cl_utk_layo_builder=>xml_build_table(
        i_data           = REF #( t_row )
        i_no_data_text   = `No resources`
        i_xml            = list
        i_client         = client
        i_layout         = row_layout
        i_headertext     = client->_bind( list_title )
        i_col_sort       = abap_true
        i_col_type       = `{ROW_TYPE}`
        i_col_bind_to    = `RESOURCE`
        i_t_cell_control = VALUE #( ( rollname = `TY_S_ROW_BUTTON`
                                      control  = z2ui5_cl_utk_layo_builder=>cs_cell_control-button ) ) ).

    DATA(plan) = tabs->ele( `IconTabFilter`
        )->a( n = `key`  v = `PLAN`
        )->a( n = `text` v = `Hall plan`
        )->a( n = `icon` v = `sap-icon://map` ).

    plan->tag( `MessageStrip`
        )->a( n = `text`     v = `Each resource stands at the bin of its last confirmation. A click on a bin ranks the logged-on resources by their route there - a proposal of whom to send.`
        )->a( n = `showIcon` v = `true`
        )->a( n = `class`    v = `sapUiSmallMarginBottom` ).

    z2ui5_cl_cci_floor_plan=>render(
        view          = plan
        items         = client->_bind( t_item )
        areas         = client->_bind( t_area )
        lines         = client->_bind( t_line )
        markers       = client->_bind( t_marker )
        selectedkeys  = client->_bind( selected )
        fitkeys       = client->_bind( fit_keys )
        selectionmode = z2ui5_cl_cci_floor_plan=>cs_selection_mode-single
        height        = `55vh`
        itempress     = client->_event( `BIN` )
        markerpress   = client->_event( val = `MARKER`
                                        arg = `${$parameters>/key}` ) ).

    plan->ele( `List`
        )->a( n = `headerText` v = client->_bind( rank_title )
        )->a( n = `items`      v = client->_bind( t_rank )
        )->a( n = `noDataText` v = `No bin selected`
        )->a( n = `class`      v = `sapUiSmallMarginTop`
        )->ele( `items`
            )->tag( `StandardListItem`
                )->a( n = `title`     v = `{TITLE}`
                )->a( n = `info`      v = `{INFO}`
                )->a( n = `infoState` v = `{STATE}`
                )->a( n = `type`      v = `Active`
                )->a( n = `press`     v = client->_event( val = `MARKER`
                                                          arg = `${RESOURCE}` ) ).

    client->view_display( view->stringify( ) ).

  ENDMETHOD.

  METHOD layouts_init.

    row_layout = z2ui5_cl_utk_layo_manager=>factory(
        data     = REF #( t_row )
        control  = z2ui5_cl_utk_layo_manager=>m_table
        handle01 = zabaputil_cl_util_util_context=>rtti_get_classname_by_ref( me )
        handle02 = `RESOURCES`
        t_column = VALUE #( ( fname = `RESOURCE`   hidden = abap_true )
                            ( fname = `OBJECT`     text = `Resource` width = `9rem` )
                            ( fname = `USER`       text = `User` )
                            ( fname = `QUEUE`      text = `Queue` )
                            ( fname = `ORDERS`     text = `Warehouse orders` )
                            ( fname = `LAST`       text = `Last confirmation` )
                            ( fname = `TASKS_HOUR` text = `Tasks/h` width = `7rem` halign = `End` )
                            ( fname = `STATUS`     text = `Status` width = `9rem` )
                            ( fname = `LOGOFF`     text = `Action` width = `8rem` halign = `End` )
                            ( fname = `ROW_TYPE`   hidden = abap_true ) ) ).

  ENDMETHOD.

  METHOD on_event.

    CASE client->get_event( ).
      WHEN `READ`.
        resources_load( ).
      WHEN `ROW_SELECT`.
        " the row of a resource - the event of ui-toolkit's list
        row_show( client->get_event_arg( ) ).
      WHEN `BIN`.
        bin_rank( ).
      WHEN `MARKER`.
        marker_show( client->get_event_arg( ) ).
      WHEN `LOGOFF`.
        logoff_ask( client->get_event_arg( ) ).
      WHEN OTHERS.
        " the settings and the column sort of the list
        z2ui5_cl_utk_layo_pop=>on_event_layout( client = client
                                                layout = row_layout
                                                data   = REF #( t_row ) ).
    ENDCASE.

  ENDMETHOD.

  METHOD resources_load.

    CLEAR: t_row, mt_resource, list_title, summary, t_item, t_area, t_line, t_marker, t_rank,
           mt_item, mt_area,
           selected, fit_keys, mv_to_logoff.
    rank_title  = `Resources by route to the bin`.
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
                                          is_error  = DATA(lv_error)
                                          messages  = DATA(lt_message) ).
        IF lv_error = abap_true.
          CLEAR mt_resource.
          strip->set_texts( val  = lt_message
                            type = `Error` ).
          RETURN.
        ENDIF.

        plan_build( lt_message ).

      CATCH cx_root INTO DATA(lx_error).
        strip->set( val  = lx_error->get_text( )
                    type = `Error` ).
    ENDTRY.

  ENDMETHOD.

  METHOD plan_build.

    DATA lt_message TYPE string_table.

    lt_message = messages.

    source->bins_read( EXPORTING warehouse     = warehouse
                                 storage_types = storage_types_of( mt_resource )
                       IMPORTING bins          = DATA(lt_bin)
                                 messages      = DATA(lt_bin_message) ).
    INSERT LINES OF lt_bin_message INTO TABLE lt_message.

    DATA(lt_place) = zcerp_cl_ewm_rsrc_plan=>places_of( lt_bin ).
    mt_item  = zcerp_cl_ewm_rsrc_plan=>items_of( places    = lt_place
                                                 resources = mt_resource ).
    mt_area  = zcerp_cl_ewm_rsrc_plan=>areas_of( lt_place ).
    t_item   = CORRESPONDING #( mt_item ).
    t_area   = CORRESPONDING #( mt_area ).
    t_marker = CORRESPONDING #( zcerp_cl_ewm_rsrc_plan=>markers_of( places    = lt_place
                                                                    resources = mt_resource ) ).

    t_row      = rows_map( resources = mt_resource
                           places    = lt_place ).
    list_title = |Resources in warehouse { warehouse } ({ lines( t_row ) })|.
    summary    = summary_of( mt_resource ).

    IF lt_message IS NOT INITIAL.
      strip->set_texts( val  = lt_message
                        type = `Warning` ).
    ENDIF.

  ENDMETHOD.

  METHOD bin_rank.

    CLEAR: t_rank, t_line.
    rank_title = `Resources by route to the bin`.
    IF selected IS INITIAL.
      RETURN.
    ENDIF.
    " single selection: the plan sends one key
    SPLIT selected AT `,` INTO TABLE DATA(lt_key).
    DATA(lv_bin) = condense( lt_key[ 1 ] ).

    DATA(lt_rank) = zcerp_cl_ewm_rsrc_plan=>rank( items     = mt_item
                                                  areas     = mt_area
                                                  resources = mt_resource
                                                  bin       = lv_bin ).
    rank_title = |Resources by route to bin { lv_bin }|.

    LOOP AT lt_rank INTO DATA(ls_rank).
      INSERT VALUE #( resource = ls_rank-resource
                      title    = |{ ls_rank-resource } ({ ls_rank-user })|
                      info     = |{ ls_rank-distance DECIMALS = 0 } m|
                      state    = COND #( WHEN sy-tabix = 1 THEN `Success` ELSE `None` ) ) INTO TABLE t_rank.
    ENDLOOP.

    IF lt_rank IS INITIAL.
      strip->set( val  = |No logged-on resource has a route to bin { lv_bin }.|
                  type = `Warning` ).
      RETURN.
    ENDIF.

    " the way of the nearest one
    DATA(ls_first) = lt_rank[ 1 ].
    DATA(lv_from) = mt_resource[ resource = ls_first-resource ]-last_bin.
    DATA(ls_route) = zcerp_cl_ewm_rsrc_plan=>route_of( items = mt_item
                                                       areas = mt_area
                                                       from  = lv_from
                                                       to    = lv_bin ).
    IF ls_route-found = abap_true AND lines( ls_route-points ) >= 2.
      INSERT VALUE #( key    = `ROUTE`
                      points = ls_route-points
                      state  = z2ui5_cl_cci_floor_plan=>cs_state-information
                      arrow  = abap_true
                      title  = |{ ls_first-resource }: { ls_route-distance DECIMALS = 0 } m| ) INTO TABLE t_line.
    ENDIF.
    strip->set( |{ ls_first-resource } ({ ls_first-user }) is nearest to bin { lv_bin }: | &&
                |{ ls_first-distance DECIMALS = 0 } m. The shift supervisor decides on the assignment.| ).

  ENDMETHOD.

  METHOD marker_show.

    ASSIGN mt_resource[ resource = resource ] TO FIELD-SYMBOL(<ls_resource>).
    IF sy-subrc <> 0.
      RETURN.
    ENDIF.

    DATA(lv_state) = zcerp_cl_ewm_rsrc_plan=>state_of( <ls_resource> ).
    DATA(lv_text) = |{ <ls_resource>-resource }|.
    IF <ls_resource>-user IS NOT INITIAL.
      lv_text = |{ lv_text } ({ <ls_resource>-user })|.
    ENDIF.
    lv_text = |{ lv_text }: { zcerp_cl_ewm_rsrc_plan=>state_text( lv_state ) }|.
    IF <ls_resource>-orders IS NOT INITIAL.
      lv_text = |{ lv_text }, warehouse order { concat_lines_of( table = <ls_resource>-orders
                                                              sep   = `, ` ) }|.
    ENDIF.
    IF <ls_resource>-last_bin IS NOT INITIAL.
      lv_text = |{ lv_text }, last at bin { <ls_resource>-last_bin } | &&
                |{ zcerp_cl_ewm_queue_app=>age_text( <ls_resource>-last_minutes ) } ago|.
    ENDIF.
    strip->set( lv_text && `.` ).

  ENDMETHOD.

  METHOD row_show.

    ASSIGN mt_resource[ resource = resource ] TO FIELD-SYMBOL(<ls_resource>).
    IF sy-subrc <> 0 OR <ls_resource>-last_bin IS INITIAL
        OR NOT line_exists( mt_item[ key = <ls_resource>-last_bin ] ).
      RETURN.
    ENDIF.

    " the plan flies to the bin of the resource
    tab      = `PLAN`.
    fit_keys = <ls_resource>-last_bin.
    marker_show( resource ).

  ENDMETHOD.

  METHOD logoff_ask.

    ASSIGN mt_resource[ resource = resource ] TO FIELD-SYMBOL(<ls_resource>).
    IF sy-subrc <> 0 OR <ls_resource>-user IS INITIAL.
      RETURN.
    ENDIF.

    mv_to_logoff = resource.
    client->nav_app_call( z2ui5_cl_utk_pop_confirm=>factory(
        i_question_text       = |Log { <ls_resource>-user } off from resource { resource }?| &&
                                COND #( WHEN <ls_resource>-orders IS NOT INITIAL
                                        THEN | Its warehouse orders go back to the queue.| )
        i_title               = `Log off`
        i_button_text_confirm = `Log off`
        i_button_text_cancel  = `Cancel` ) ).

  ENDMETHOD.

  METHOD logoff_post.

    DATA(lv_resource) = mv_to_logoff.
    CLEAR mv_to_logoff.
    IF lv_resource IS INITIAL.
      RETURN.
    ENDIF.

    TRY.
        source->logoff( EXPORTING warehouse = warehouse
                                  resource  = lv_resource
                        IMPORTING is_error  = DATA(lv_error)
                                  messages  = DATA(lt_message) ).
        DATA(lv_text) = concat_lines_of( table = lt_message
                                         sep   = ` ` ).
        IF lv_error = abap_true.
          strip->set( val  = lv_text
                      type = `Error` ).
          RETURN.
        ENDIF.

        " read again: the system decides what the log-off changed
        resources_load( ).
        strip->set( val  = lv_text
                    type = `Success` ).

      CATCH cx_root INTO DATA(lx_error).
        strip->set( val  = lx_error->get_text( )
                    type = `Error` ).
    ENDTRY.

  ENDMETHOD.

  METHOD rows_map.

    DATA lt_sorted TYPE zcerp_if_ewm_rsrc_source=>ty_t_resource.
    DATA lt_off    TYPE zcerp_if_ewm_rsrc_source=>ty_t_resource.

    " logged-on resources first, each group by its name
    LOOP AT resources INTO DATA(ls_resource).
      IF ls_resource-user IS INITIAL.
        INSERT ls_resource INTO TABLE lt_off.
      ELSE.
        INSERT ls_resource INTO TABLE lt_sorted.
      ENDIF.
    ENDLOOP.
    SORT lt_sorted BY resource.
    SORT lt_off BY resource.
    INSERT LINES OF lt_off INTO TABLE lt_sorted.

    LOOP AT lt_sorted INTO ls_resource.
      DATA(lv_state) = zcerp_cl_ewm_rsrc_plan=>state_of( ls_resource ).
      DATA(lv_kind) = ls_resource-type.
      IF ls_resource-group IS NOT INITIAL.
        lv_kind = COND #( WHEN lv_kind IS INITIAL THEN ls_resource-group ELSE |{ lv_kind } / { ls_resource-group }| ).
      ENDIF.
      INSERT VALUE #(
          resource   = ls_resource-resource
          object     = VALUE #( title = ls_resource-resource
                                text  = lv_kind )
          user       = COND #( WHEN ls_resource-user IS INITIAL THEN `-` ELSE ls_resource-user )
          queue      = ls_resource-queue
          orders     = concat_lines_of( table = ls_resource-orders
                                        sep   = `, ` )
          last       = VALUE #( title = ls_resource-last_bin
                                text  = COND #( WHEN ls_resource-last_bin IS NOT INITIAL
                                                THEN |{ zcerp_cl_ewm_queue_app=>age_text( ls_resource-last_minutes ) } ago| ) )
          tasks_hour = |{ ls_resource-tasks_hour }|
          status     = VALUE #( text  = zcerp_cl_ewm_rsrc_plan=>state_text( lv_state )
                                state = lv_state )
          logoff     = VALUE #( text        = `Log off`
                                icon        = `sap-icon://log`
                                enabled     = xsdbool( ls_resource-user IS NOT INITIAL )
                                press       = `LOGOFF`
                                press_value = ls_resource-resource )
          row_type   = COND #( WHEN ls_resource-last_bin IS NOT INITIAL
                                    AND line_exists( places[ bin = ls_resource-last_bin ] )
                               THEN `Navigation` ELSE `Inactive` ) ) INTO TABLE result.
    ENDLOOP.

  ENDMETHOD.

  METHOD summary_of.

    DATA lv_working TYPE i.
    DATA lv_waiting TYPE i.
    DATA lv_idle    TYPE i.
    DATA lv_off     TYPE i.

    LOOP AT resources INTO DATA(ls_resource).
      CASE zcerp_cl_ewm_rsrc_plan=>state_of( ls_resource ).
        WHEN zcerp_cl_ewm_rsrc_plan=>cs_state-working.
          lv_working = lv_working + 1.
        WHEN zcerp_cl_ewm_rsrc_plan=>cs_state-waiting.
          lv_waiting = lv_waiting + 1.
        WHEN zcerp_cl_ewm_rsrc_plan=>cs_state-idle.
          lv_idle = lv_idle + 1.
        WHEN OTHERS.
          lv_off = lv_off + 1.
      ENDCASE.
    ENDLOOP.

    result = |{ lv_working } working, { lv_waiting } without an order, { lv_idle } idle, | &&
             |{ lv_off } not logged on|.

  ENDMETHOD.

  METHOD storage_types_of.

    LOOP AT resources INTO DATA(ls_resource) WHERE last_type IS NOT INITIAL.
      IF NOT line_exists( result[ table_line = ls_resource-last_type ] ).
        INSERT ls_resource-last_type INTO TABLE result.
      ENDIF.
    ENDLOOP.
    SORT result.

  ENDMETHOD.

ENDCLASS.
