"! <p class="shorttext synchronized" lang="en">Start page - the apps of a module</p>
"!
"! Start with: <em>?app_start=zcerp_cl_99_app_module&module=IM</em> - or from
"! the start page (<em>zcerp_cl_99_app_start</em>), which sets <em>module</em>.
"!
"! The apps of one module, one row of tiles per topic. A tap starts the
"! app; an app that is planned and not built is greyed out. The apps are
"! created by their class name, so this page needs none of them at
"! activation: an app that is not installed says so when it is tapped. An
"! entry with start parameters opens the scanner app
"! (zcerp_cl_99_mob_app=&gt;factory) on its area or process.
"!
"! Above the tiles the process of the module as a flowchart
"! (z2ui5_cl_cci_diagram): its apps in the order of the business process,
"! as the catalogue lists it (zcerp_cl_99_app_catalog=&gt;process). A press
"! on a step starts its app, as its tile does. A module without a process
"! shows the tiles only.
CLASS zcerp_cl_99_app_module DEFINITION
  INHERITING FROM zcerp_cl_99_app
  PUBLIC
  FINAL
  CREATE PUBLIC.

  PUBLIC SECTION.
    " ONLY bound data here - every attribute is serialized every roundtrip
    TYPES:
      BEGIN OF ty_s_tile,
        id          TYPE string,
        topic       TYPE string,
        title       TYPE string,
        description TYPE string,
        icon        TYPE string,
        footer      TYPE string,
        " Loaded, or Disabled for an app that is planned
        state       TYPE string,
      END OF ty_s_tile.
    TYPES ty_t_tile TYPE STANDARD TABLE OF ty_s_tile WITH EMPTY KEY.

    "! the key of the module shown - set by the caller or by the start parameter
    DATA module     TYPE string.
    DATA query TYPE string.
    "! the process of the module as mermaid text - initial: none
    DATA process    TYPE string.

    "! The tiles of a module: one per app of the catalogue, numbered.
    "! With a menu (zcerp_cl_99_menu_app) its hidden apps are left out, its
    "! favourites come first under "Favorites", by their position.
    CLASS-METHODS tiles_map
      IMPORTING
        module        TYPE clike
        menu          TYPE zcerp_if_99_menu_source=>ty_t_entry OPTIONAL
      RETURNING
        VALUE(result) TYPE ty_t_tile.

    "! The process of a module as a mermaid flowchart: one node per app, its
    "! id app and the place of the app in the catalogue of the module (the id
    "! of its tile), one arrow per step - initial when the module has none
    CLASS-METHODS process_mermaid
      IMPORTING
        module        TYPE clike
      RETURNING
        VALUE(result) TYPE string.

    "! The topics of the tiles in the order they first appear
    CLASS-METHODS topics_of
      IMPORTING
        tiles         TYPE ty_t_tile
      RETURNING
        VALUE(result) TYPE string_table.

    "! The menu of the user, from the start page - not set: read at the start
    CLASS-METHODS launch
      IMPORTING client TYPE REF TO z2ui5_if_client
                module TYPE string
                id TYPE string
                connected TYPE abap_bool DEFAULT abap_false.

    METHODS menu_set
      IMPORTING
        menu TYPE zcerp_if_99_menu_source=>ty_t_entry.

  PROTECTED SECTION.
    DATA page_title TYPE string.
    DATA t_tile TYPE ty_t_tile.
    METHODS app_main REDEFINITION.
    "! A start page leaves the sample data as they are: it opens apps and
    "! changes nothing - the menu a preview (zcerp_cl_99_menu_app) shows stays
    METHODS begins_anew REDEFINITION.

    DATA client TYPE REF TO z2ui5_if_client.
    DATA mt_menu    TYPE zcerp_if_99_menu_source=>ty_t_entry.
    DATA mv_has_menu TYPE abap_bool.

    METHODS view_display.
    METHODS on_event.
    METHODS model_init.
    METHODS app_start
      IMPORTING
        id TYPE string.

  PRIVATE SECTION.
ENDCLASS.


CLASS zcerp_cl_99_app_module IMPLEMENTATION.

  METHOD app_main.
    zcerp_cl_99_app_source=>join_shift( ).

    me->client = client.

    IF client->check_on_init( ).
      model_init( ).
      view_display( ).
    ELSEIF client->check_on_navigated( ).
      view_display( ).
    ELSEIF client->check_on_event( ).
      on_event( ).
    ENDIF.

  ENDMETHOD.

  METHOD model_init.

    IF module IS INITIAL.
      module = client->get_start_param( `module` ).
    ENDIF.
    module = to_upper( condense( module ) ).

    page_title = `Module`.
    LOOP AT zcerp_cl_99_app_catalog=>modules( ) INTO DATA(ls_module) WHERE key = module.
      page_title = ls_module-description.
    ENDLOOP.
    IF mv_has_menu = abap_false.
      " started on its own: the menu of the logged-on user
      DATA(li_menu) = CAST zcerp_if_99_menu_source( NEW zcerp_cl_99_menu_source_live( ) ).
      TRY.
          li_menu->menu_of_user( EXPORTING user    = li_menu->user_get( )
                                 IMPORTING entries = mt_menu ).
        CATCH cx_root ##NO_HANDLER.
          " no menu: the whole catalogue
      ENDTRY.
    ENDIF.
    t_tile = tiles_map( module = module
                        menu   = mt_menu ).
    process = process_mermaid( module ).

  ENDMETHOD.

  METHOD begins_anew.

    result = abap_false.

  ENDMETHOD.

  METHOD menu_set.

    mt_menu = menu.
    mv_has_menu = abap_true.

  ENDMETHOD.

  METHOD view_display.

    DATA(view) = z2ui5_cl_ui5_view_builder=>factory(
        )->ele( n = `View` ns = `mvc`
            )->a( n = `xmlns`        v = `sap.m`
            )->a( n = `xmlns:core`   v = `sap.ui.core`
            )->a( n = `xmlns:mvc`    v = `sap.ui.core.mvc`
            )->a( n = `displayBlock` v = `true`
            )->a( n = `height`       v = `100%` ).

    z2ui5_cl_cci=>xmlns( view ).

    DATA(box) = zcerp_cl_99_showcase=>page( root = view title = `AI ERP Showcase` icon = `sap-icon://factory`
        back = COND #( WHEN client->check_app_prev_stack( ) = abap_true THEN client->_event_nav_app_leave( ) )
        search = client->_bind( query ) submit = client->_event( `SEARCH` ) ).

    DATA visible TYPE ty_t_tile.
    LOOP AT t_tile INTO DATA(candidate).
      IF query IS INITIAL OR |{ candidate-title } { candidate-description } { candidate-topic }| CS query.
        INSERT candidate INTO TABLE visible.
      ENDIF.
    ENDLOOP.
    DATA(topics) = topics_of( visible ).
    DATA(catalog) = zcerp_cl_99_app_catalog=>modules( ).
    DATA(meta) = VALUE #( catalog[ key = module ] OPTIONAL ).
    DATA(hero) = zcerp_cl_99_showcase=>banner( parent = box area = module
        title = page_title icon = meta-icon label = |Business module  /  { meta-title }| ).
    DATA(app_label) = COND string( WHEN lines( visible ) = 1 THEN `App` ELSE `Apps` ).
    DATA(group_label) = COND string( WHEN lines( topics ) = 1 THEN `Group` ELSE `Groups` ).
    hero->tag( n = `HTML` ns = `core` )->a( n = `content` t =
        |<div class="erpStats erpModuleStats"><span><b>{ lines( visible ) }</b>{ app_label }</span>| &&
        |<span><b>{ lines( topics ) }</b>{ group_label }</span></div>| ).

    IF process IS NOT INITIAL AND query IS INITIAL.
      DATA(flow) = box->ele( `Panel`
          )->a( n = `class` v = `erpFlow`
          )->a( n = `headerText` v = `Process flow`
          )->a( n = `expandable` v = `true`
          )->a( n = `expanded` v = `true` ).
      DATA(chart) = flow->ele( `VBox` )->a( n = `class` v = COND #( WHEN module = `SD` OR module = `PP` THEN `erpDiagramWide` ELSE `erpDiagram` ) ).
      z2ui5_cl_cci_diagram=>render( view = chart source = client->_bind( process )
          node_press = client->_event( val = `NODE` arg = `${$parameters>/key}` ) ).
    ENDIF.

    LOOP AT topics INTO DATA(lv_topic).
      DATA(group) = zcerp_cl_99_showcase=>section( parent = box title = lv_topic ).
      LOOP AT visible INTO DATA(tile) WHERE topic = lv_topic.
        zcerp_cl_99_showcase=>card( parent = group title = tile-title detail = tile-description icon = tile-icon
            active = xsdbool( tile-state = `Loaded` ) press = client->_event( val = `START` arg = tile-id ) ).
      ENDLOOP.
    ENDLOOP.
    IF visible IS INITIAL.
      box->tag( `MessageStrip`
          )->a( n = `class` v = `sapUiSmallMarginTop`
          )->a( n = `text` v = COND #( WHEN query IS INITIAL THEN `No apps available.` ELSE `No matching apps. Clear the search to see all apps.` )
          )->a( n = `type` v = `Information`
          )->a( n = `showIcon` v = `true` ).
    ENDIF.

    client->view_display( view->stringify( ) ).

  ENDMETHOD.

  METHOD on_event.

    CASE client->get_event( ).
      WHEN `SEARCH`.
        query = condense( query ).
        view_display( ).
      WHEN `START`.
        app_start( client->get_event_arg( ) ).
      WHEN `NODE`.
        " a step of the process: its node is app and the id of the tile
        app_start( substring_after( val = client->get_event_arg( )
                                    sub = `app` ) ).
    ENDCASE.

  ENDMETHOD.

  METHOD app_start.
    launch( client = client module = module id = id ).
  ENDMETHOD.

  METHOD launch.

    DATA li_app TYPE REF TO z2ui5_if_app.

    " the id comes back from the browser: only an app the catalogue lists
    " for this module as built is created
    DATA(lt_app) = zcerp_cl_99_app_catalog=>apps( module ).
    DATA(lv_index) = 0.
    IF id CO `0123456789` AND id IS NOT INITIAL.
      lv_index = id.
    ENDIF.
    IF lv_index < 1 OR lv_index > lines( lt_app ).
      RETURN.
    ENDIF.
    DATA(ls_app) = lt_app[ lv_index ].
    IF ls_app-class IS INITIAL.
      RETURN.
    ENDIF.

    IF ls_app-class = `ZCERP_CL_99_LAB`.
      DATA(station) = NEW zcerp_cl_99_lab( ).
      station->entry_scene = substring_after( val = ls_app-start sub = `scene=` ).
      client->nav_app_call( station ).
      RETURN.
    ENDIF.
    IF ls_app-start IS NOT INITIAL.
      " the scanner app, on the area or process the entry names
      client->nav_app_call( zcerp_cl_99_mob_app=>factory( ls_app-start ) ).
      RETURN.
    ENDIF.

    TRY.
        CREATE OBJECT li_app TYPE (ls_app-class).
      CATCH cx_sy_create_object_error.
        client->message_box_display( text = |{ ls_app-title } is not installed in this system ({ ls_app-class })|
                                     type = `error` ).
        RETURN.
    ENDTRY.

    IF connected = abap_true AND li_app IS INSTANCE OF zcerp_cl_99_app.
      CAST zcerp_cl_99_app( li_app )->continue_shift( ).
    ENDIF.
    client->nav_app_call( li_app ).

  ENDMETHOD.

  METHOD tiles_map.

    TYPES:
      BEGIN OF ty_s_sorted,
        favorite TYPE i,
        topic_no TYPE i,
        position TYPE i,
        tile     TYPE ty_s_tile,
      END OF ty_s_sorted.
    DATA lt_sorted TYPE STANDARD TABLE OF ty_s_sorted WITH EMPTY KEY.
    DATA lt_topic  TYPE string_table.

    LOOP AT zcerp_cl_99_app_catalog=>apps( module ) INTO DATA(ls_app).
      DATA(lv_id) = |{ sy-tabix }|.
      DATA(ls_entry) = VALUE #( menu[ item = zcerp_cl_99_menu_app=>item_of( ls_app ) ] OPTIONAL ).
      IF NOT line_exists( lt_topic[ table_line = ls_app-topic ] ).
        INSERT ls_app-topic INTO TABLE lt_topic.
      ENDIF.
      IF ls_entry-hidden = abap_true.
        CONTINUE.
      ENDIF.
      INSERT VALUE #( favorite = COND #( WHEN ls_entry-favorite = abap_true THEN 0 ELSE 1 )
                      topic_no = COND #( WHEN ls_entry-favorite = abap_false
                                         THEN line_index( lt_topic[ table_line = ls_app-topic ] ) )
                      position = COND #( WHEN ls_entry-position > 0 THEN ls_entry-position ELSE 999 )
                      tile     = VALUE #( id          = lv_id
                                          topic       = COND #( WHEN ls_entry-favorite = abap_true
                                                                THEN `Favorites`
                                                                ELSE ls_app-topic )
                                          title       = ls_app-title
                                          description = ls_app-description
                                          icon        = ls_app-icon
                                          footer      = COND #( WHEN ls_app-class IS INITIAL THEN `planned` )
                                          state       = COND #( WHEN ls_app-class IS INITIAL THEN `Disabled` ELSE `Loaded` ) ) )
             INTO TABLE lt_sorted.
    ENDLOOP.

    " the favourites first, then the topics in the order of the catalogue;
    " within them an app with a position before the others
    SORT lt_sorted STABLE BY favorite topic_no position.
    LOOP AT lt_sorted INTO DATA(ls_sorted).
      INSERT ls_sorted-tile INTO TABLE result.
    ENDLOOP.

  ENDMETHOD.

  METHOD process_mermaid.

    DATA lt_line TYPE string_table.
    DATA lt_node TYPE string_table.

    DATA(lt_flow) = zcerp_cl_99_app_catalog=>process( module ).
    IF lt_flow IS INITIAL.
      RETURN.
    ENDIF.
    DATA(lt_app) = zcerp_cl_99_app_catalog=>apps( module ).

    INSERT `flowchart LR` INTO TABLE lt_line.
    " the nodes in the order they first appear, then the arrows
    LOOP AT lt_flow INTO DATA(ls_flow).
      DO 2 TIMES.
        DATA(lv_id) = COND string( WHEN sy-index = 1 THEN ls_flow-from ELSE ls_flow-to ).
        DATA(lv_index) = line_index( lt_app[ id = lv_id ] ).
        IF lv_index > 0 AND NOT line_exists( lt_node[ table_line = lv_id ] ).
          INSERT lv_id INTO TABLE lt_node.
          INSERT |  app{ lv_index }["{ replace( val  = lt_app[ lv_index ]-title
                                                sub  = `"`
                                                with = `#quot;`
                                                occ  = 0 ) }"]| INTO TABLE lt_line.
        ENDIF.
      ENDDO.
    ENDLOOP.
    LOOP AT lt_flow INTO ls_flow.
      DATA(lv_from) = line_index( lt_app[ id = ls_flow-from ] ).
      DATA(lv_to)   = line_index( lt_app[ id = ls_flow-to ] ).
      DATA(lv_label) = COND string( WHEN ls_flow-label IS NOT INITIAL THEN |\|{ ls_flow-label }\|| ).
      IF lv_from > 0 AND lv_to > 0.
        INSERT |  app{ lv_from } -->{ lv_label } app{ lv_to }| INTO TABLE lt_line.
      ENDIF.
    ENDLOOP.

    result = concat_lines_of( table = lt_line
                              sep   = cl_abap_char_utilities=>newline ).

  ENDMETHOD.

  METHOD topics_of.

    LOOP AT tiles INTO DATA(ls_tile).
      IF NOT line_exists( result[ table_line = ls_tile-topic ] ).
        INSERT ls_tile-topic INTO TABLE result.
      ENDIF.
    ENDLOOP.

  ENDMETHOD.

ENDCLASS.
