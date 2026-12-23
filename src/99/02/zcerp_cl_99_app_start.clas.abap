"! <p class="shorttext synchronized" lang="en">Start page - the modules</p>
"!
"! Start with: <em>?app_start=zcerp_cl_99_app_start</em>
"! (with <em>&source=demo</em> the apps that know made-up data start on it)
"!
"! One tile per module; a tap opens the page of the module with its apps
"! (<em>zcerp_cl_99_app_module</em>). A module of which nothing is built yet is
"! greyed out. What the tiles show comes from
"! <em>zcerp_cl_99_app_catalog</em>. The screen and the code are English.
CLASS zcerp_cl_99_app_start DEFINITION
  INHERITING FROM zcerp_cl_99_app
  PUBLIC
  FINAL
  CREATE PUBLIC.

  PUBLIC SECTION.
    " ONLY bound data here - every attribute is serialized every roundtrip
    TYPES:
      BEGIN OF ty_s_tile,
        key         TYPE string,
        title       TYPE string,
        description TYPE string,
        icon        TYPE string,
        " 2 of 7 apps
        footer      TYPE string,
        " Loaded, or Disabled for a module of which nothing is built
        state       TYPE string,
      END OF ty_s_tile.
    TYPES ty_t_tile TYPE STANDARD TABLE OF ty_s_tile WITH EMPTY KEY.


    DATA query TYPE string.

    "! The tiles of the start page: one per module of the catalogue - with a
    "! menu (zcerp_cl_99_menu_app) the modules it hides are left out
    CLASS-METHODS tiles_map
      IMPORTING
        menu          TYPE zcerp_if_99_menu_source=>ty_t_entry OPTIONAL
      RETURNING
        VALUE(result) TYPE ty_t_tile.

    "! The menu to show the page with - the preview of zcerp_cl_99_menu_app;
    "! not set: the menu of the logged-on user
    METHODS menu_set
      IMPORTING
        menu TYPE zcerp_if_99_menu_source=>ty_t_entry.

  PROTECTED SECTION.
    METHODS app_main REDEFINITION.
    "! A start page leaves the sample data as they are: it opens apps and
    "! changes nothing - the menu a preview (zcerp_cl_99_menu_app) shows stays
    METHODS begins_anew REDEFINITION.

    DATA client TYPE REF TO z2ui5_if_client.
    DATA mt_menu     TYPE zcerp_if_99_menu_source=>ty_t_entry.
    DATA mv_has_menu TYPE abap_bool.

    METHODS view_display.
    METHODS on_event.

    DATA t_tile TYPE ty_t_tile.
    TYPES: BEGIN OF ty_app,
             area TYPE string,
             id TYPE string,
             title TYPE string,
             detail TYPE string,
           END OF ty_app.
    DATA apps TYPE STANDARD TABLE OF ty_app WITH EMPTY KEY.
    DATA browsing TYPE abap_bool.
  PRIVATE SECTION.
    METHODS link IMPORTING parent TYPE REF TO z2ui5_cl_ui5_view_builder title TYPE string key TYPE string.
    CLASS-METHODS factory_art RETURNING VALUE(result) TYPE string.
ENDCLASS.


CLASS zcerp_cl_99_app_start IMPLEMENTATION.

  METHOD app_main.

    zcerp_cl_99_app_source=>join_shift( ).
    me->client = client.

    IF client->check_on_init( ).
      IF mv_has_menu = abap_false.
        " the menu of the logged-on user - on the sample data with source=demo
        DATA(li_menu) = CAST zcerp_if_99_menu_source( NEW zcerp_cl_99_menu_source_live( ) ).
        TRY.
            li_menu->menu_of_user( EXPORTING user    = li_menu->user_get( )
                                   IMPORTING entries = mt_menu ).
          CATCH cx_root ##NO_HANDLER.
            " no menu: the whole catalogue
        ENDTRY.
        mv_has_menu = abap_true.
      ENDIF.
      t_tile = tiles_map( mt_menu ).
      LOOP AT t_tile ASSIGNING FIELD-SYMBOL(<tile>).
        DATA(before) = lines( apps ).
        LOOP AT zcerp_cl_99_app_module=>tiles_map( module = <tile>-key menu = mt_menu ) INTO DATA(entry) WHERE state = `Loaded`.
          INSERT VALUE #( area = <tile>-key id = entry-id title = entry-title detail = entry-description ) INTO TABLE apps.
        ENDLOOP.
        DATA(count) = lines( apps ) - before.
        <tile>-footer = COND #( WHEN count = 1 THEN `1 app` ELSE |{ count } apps| ).
        IF count = 0.
          <tile>-state = `Disabled`.
        ENDIF.
      ENDLOOP.
      view_display( ).
    ELSEIF client->check_on_navigated( ).
      view_display( ).
    ELSEIF client->check_on_event( ).
      on_event( ).
    ENDIF.

  ENDMETHOD.

  METHOD view_display.
    DATA(view) = z2ui5_cl_ui5_view_builder=>factory( ).
    DATA(shell) = view->ele( n = `View` ns = `mvc`
        )->a( n = `xmlns` v = `sap.m`
        )->a( n = `xmlns:mvc` v = `sap.ui.core.mvc`
        )->a( n = `xmlns:core` v = `sap.ui.core`
        )->a( n = `height` v = `100%`
        ).
    DATA(root) = zcerp_cl_99_showcase=>page( root = shell title = `AI ERP Showcase` icon = `sap-icon://factory`
        back = COND #( WHEN browsing = abap_true THEN client->_event( `HOME` )
                       WHEN client->check_app_prev_stack( ) = abap_true THEN client->_event_nav_app_leave( ) )
        search = client->_bind( query ) submit = client->_event( `SEARCH` ) ).
    IF browsing = abap_true.
      DATA(head) = root->ele( `HBox` )->a( n = `class` v = `erpRow` ).
      head->tag( `Title` )->a( n = `text` v = COND #( WHEN query IS INITIAL THEN `Business apps` ELSE `Search results` ) ).
      DATA(results) = root->ele( `List`
          )->a( n = `class` v = `erpResults`
          )->a( n = `noDataText` v = `No matching apps. Try a module code or another keyword.` ).
      LOOP AT apps INTO DATA(app).
        DATA(idx) = sy-tabix.
        IF query IS NOT INITIAL AND |{ app-area } { app-title } { app-detail }| NS query.
          CONTINUE.
        ENDIF.
        results->tag( `StandardListItem`
            )->a( n = `title` v = app-title
            )->a( n = `description` v = app-detail
            )->a( n = `info` v = app-area
            )->a( n = `type` v = `Navigation`
            )->a( n = `press` v = client->_event( val = `APP` arg = |{ idx }| ) ).
      ENDLOOP.
    ELSE.
      DATA(hero) = root->ele( `VBox` )->a( n = `class` v = `erpHero` ).
      hero->tag( n = `HTML` ns = `core` )->a( n = `content` v = factory_art( ) ).
      hero->tag( `ObjectStatus`
          )->a( n = `text` v = `Interactive demo`
          )->a( n = `state` v = `Information`
          )->a( n = `icon` v = `sap-icon://sys-enter-2` ).
      hero->tag( `Title`
          )->a( n = `text` v = `Explore ERP in action.`
          )->a( n = `level` v = `H2`
          )->a( n = `class` v = `erpTitle` ).
      hero->tag( `Text`
          )->a( n = `class` v = `erpIntro`
          )->a( n = `text` v = `Run a factory, move stock and ship orders in a simulated enterprise built with AI, Open Source and pure ABAP.` ).
      DATA(actions) = hero->ele( `HBox` )->a( n = `wrap` v = `Wrap` )->a( n = `class` v = `erpActions` ).
      actions->tag( `Button`
          )->a( n = `type` v = `Emphasized`
          )->a( n = `text` v = COND #( WHEN zcerp_cl_99_lab=>plant-configured = abap_true THEN `Manage sales orders` ELSE `Create your first order` )
          )->a( n = `icon` v = `sap-icon://add`
          )->a( n = `press` v = client->_event( val = `STAGE` arg = `CONFIG` ) ).
      actions->tag( `Button`
          )->a( n = `text` v = `Digital Warehouse`
          )->a( n = `icon` v = `sap-icon://shipping-status`
          )->a( n = `press` v = client->_event( `LAB` ) ).
      hero->tag( n = `HTML` ns = `core` )->a( n = `content` v =
          |<div class="erpStats"><span><b>{ lines( apps ) }</b>Apps</span><span><b>{ lines( t_tile ) }</b>Modules</span>| &&
          `<span><b>23</b>Connected stations</span></div>` ).
      DATA(row) = root->ele( `HBox` )->a( n = `class` v = `erpRow` ).
      row->tag( `Title` )->a( n = `text` v = `Order journey` )->a( n = `level` v = `H2` )->a( n = `titleStyle` v = `H4` ).
      link( parent = row title = `Start guided tour` key = `GUIDE` ).
      TYPES: BEGIN OF ty_step,
               scene TYPE string,
               label TYPE string,
               icon TYPE string,
             END OF ty_step.
      DATA journey TYPE STANDARD TABLE OF ty_step WITH EMPTY KEY.
      journey = VALUE #(
          ( scene = `CONFIG` label = `Sales orders` icon = `sales-order` )
          ( scene = `TWIN` label = `Production` icon = `factory` )
          ( scene = `VISION` label = `Quality check` icon = `quality-issue` )
          ( scene = `FLEET` label = `Picking` icon = `product` )
          ( scene = `TRUCK` label = `Dispatch` icon = `shipping-status` )
          ( scene = `GLOBE` label = `Tracking` icon = `world` )
          ( scene = `BI` label = `Controlling` icon = `bar-chart` ) ).
      DATA(chain) = root->ele( `HBox` )->a( n = `class` v = `erpJourney` ).
      LOOP AT journey INTO DATA(stage).
        chain->tag( `Button`
            )->a( n = `type` v = `Transparent`
            )->a( n = `text` t = stage-label
            )->a( n = `icon` v = |sap-icon://{ stage-icon }|
            )->a( n = `press` v = client->_event( val = `STAGE` arg = stage-scene ) ).
      ENDLOOP.
      row = root->ele( `HBox` )->a( n = `class` v = `erpRow` ).
      row->tag( `Title` )->a( n = `text` v = `Warehouse in action` )->a( n = `level` v = `H2` )->a( n = `titleStyle` v = `H4` ).
      DATA(picks) = root->ele( `VBox` )->a( n = `class` v = `erpGrid erpPicks` ).
      DATA(item) = picks->ele( `List`
          )->a( n = `class` v = `erpPick`
          )->a( n = `showSeparators` v = `None`
          )->ele( `CustomListItem`
              )->a( n = `type` v = `Active`
              )->a( n = `press` v = client->_event( val = `SCENE` arg = `TWIN` ) ).
      item->tag( n = `HTML` ns = `core` )->a( n = `content` v =
        `<div class="erpFeature erpBlue"><small>3D simulation</small><strong>Digital twin</strong><span>Run a 3D production line</span><svg viewBox="0 0 120 114" xmlns="http:` &&
        `//www.w3.org/2000/svg"><path fill="#b5d8ff" d="M5 74 61 46 116 74 61 102Z"/><path fill="#478cfa" d="M5 74 61 102 116 74V80L61 108 5 80Z"/> <path fill="#65adff" d="M2` &&
        `1 34 61 54V94L21 74Z"/><path fill="#2561df" d="M61 54 101 34V74L61 94Z"/><path fill="#eefaff" d="M21 34 61 14 101 34 61 54Z"/> <path d="M41 24 81 44V84M41 84V44L81 2` &&
        `4M21 54 61 74 101 54" fill="none" stroke="#90d5ff" stroke-width="2"/> <path d="M21 34 61 54 101 34M61 54V94" stroke="white" fill="none" stroke-width="2"/><path d="M1` &&
        `0 39V26L27 18M94 18 111 26V39" stroke="#266bf3" stroke-width="3" fill="none"/></svg></div>` ).
      item = picks->ele( `List`
          )->a( n = `class` v = `erpPick`
          )->a( n = `showSeparators` v = `None`
          )->ele( `CustomListItem`
              )->a( n = `type` v = `Active`
              )->a( n = `press` v = client->_event( val = `SCENE` arg = `FLOW` ) ).
      item->tag( n = `HTML` ns = `core` )->a( n = `content` v =
        `<div class="erpFeature erpPurple"><small>Automation</small><strong>Workflow designer</strong><span>Build an approval flow</span><svg viewBox="0 0 120 114" xmlns="htt` &&
        `p://www.w3.org/2000/svg"><path d="M21 57H56V25H91M56 57V88H91" stroke="#8552e2" fill="none" stroke-width="4"/> <rect x="4" y="40" width="34" height="34" rx="9" fill=` &&
        `"#8853ee"/><path d="M17 49 29 57 17 65Z" fill="white"/> <rect x="76" y="8" width="34" height="34" rx="9" fill="#b796fc"/><path d="M85 25 91 31 102 19" fill="none" st` &&
        `roke="white" stroke-width="4"/> <rect x="76" y="71" width="34" height="34" rx="9" fill="#5931be"/><path d="M85 84H101M85 92H96" stroke="white" stroke-width="3"/> <pa` &&
        `th d="M56 44 69 57 56 70 43 57Z" fill="white" stroke="#7444d5" stroke-width="3"/></svg></div>` ).
      item = picks->ele( `List`
          )->a( n = `class` v = `erpPick`
          )->a( n = `showSeparators` v = `None`
          )->ele( `CustomListItem`
              )->a( n = `type` v = `Active`
              )->a( n = `press` v = client->_event( val = `SCENE` arg = `NETWORK` ) ).
      item->tag( n = `HTML` ns = `core` )->a( n = `content` v =
        `<div class="erpFeature erpOrange"><small>Logistics</small><strong>Supply chain</strong><span>Reroute global freight</span><svg viewBox="0 0 120 114" xmlns="http://ww` &&
        `w.w3.org/2000/svg"><circle cx="60" cy="58" r="44" fill="#ffcd91"/><g stroke="#fff4e8" fill="none" stroke-width="2"><ellipse cx="60" cy="58" rx="22" ry="44"/><path d=` &&
        `"M16 58H104M23 35Q60 52 97 35M23 81Q60 64 97 81M60 14V102"/></g> <path d="M17 78Q51 2 103 41" fill="none" stroke="#df6114" stroke-width="3" stroke-dasharray="5 4"/> ` &&
        `<g stroke="white" stroke-width="3" fill="#f97316"><circle cx="17" cy="78" r="8"/><circle cx="103" cy="41" r="8"/></g> <path d="M73 87Q54 66 54 57A19 19 0 1 1 92 57Q9` &&
        `2 66 73 87Z" fill="#f57121"/><circle cx="73" cy="57" r="7" fill="white"/></svg></div>` ).
      row = root->ele( `HBox` )->a( n = `class` v = `erpRow` ).
      row->tag( `Title` )->a( n = `text` v = `Business modules` )->a( n = `level` v = `H2` )->a( n = `titleStyle` v = `H4` ).
      link( parent = row title = `Business apps` key = `APPS` ).
      DATA(grid) = root->ele( `VBox` )->a( n = `class` v = `erpGrid erpModules` ).
      LOOP AT t_tile INTO DATA(tile).
        grid->ele( `GenericTile`
            )->a( n = `class` v = `erpTile`
            )->a( n = `header` v = tile-title
            )->a( n = `subheader` v = tile-description
            )->a( n = `state` v = tile-state
            )->a( n = `press` v = client->_event( val = `MODULE` arg = tile-key )
            )->ele( `TileContent`
                )->a( n = `footer` v = tile-footer
                )->tag( `ImageContent`
                    )->a( n = `src` v = tile-icon ).
      ENDLOOP.
    ENDIF.
    client->view_display( view->stringify( ) ).
  ENDMETHOD.

  METHOD link.
    parent->tag( `Button`
        )->a( n = `text` v = title
        )->a( n = `type` v = `Transparent`
        )->a( n = `icon` v = COND #( WHEN key = `GUIDE` THEN `sap-icon://media-play` ELSE `sap-icon://arrow-right` )
        )->a( n = `press` v = client->_event( key ) ).
  ENDMETHOD.

  METHOD factory_art.
    result =
        `<div class="erpArt" aria-hidden="true">` &&
        `<svg viewBox="0 -59 640 412" xmlns="http://www.w3.org/2000/svg">` &&
        `<defs>` &&
        `<filter id="halo" x="-60%" y="-60%" width="220%" height="220%">` &&
        `<feGaussianBlur stdDeviation="3"/>` &&
        `</filter>` &&
        `</defs>` &&
        `<g opacity=".16">` &&
        `<polyline points="329.0,-369.0 -851.0,191.0" fill="none" stroke="#4196ea" stroke-width="0.8"/>` &&
        `<polyline points="329.0,-369.0 1509.0,191.0" fill="none" stroke="#4196ea" stroke-width="0.8"/>` &&
        `<polyline points="364.4,-352.2 -815.6,207.8" fill="none" stroke="#4196ea" stroke-width="0.8"/>` &&
        `<polyline points="293.6,-352.2 1473.6,207.8" fill="none" stroke="#4196ea" stroke-width="0.8"/>` &&
        `<polyline points="399.8,-335.4 -780.2,224.6" fill="none" stroke="#4196ea" stroke-width="0.8"/>` &&
        `<polyline points="258.2,-335.4 1438.2,224.6" fill="none" stroke="#4196ea" stroke-width="0.8"/>` &&
        `<polyline points="435.2,-318.6 -744.8,241.4" fill="none" stroke="#4196ea" stroke-width="0.8"/>` &&
        `<polyline points="222.8,-318.6 1402.8,241.4" fill="none" stroke="#4196ea" stroke-width="0.8"/>` &&
        `<polyline points="470.6,-301.8 -709.4,258.2" fill="none" stroke="#4196ea" stroke-width="0.8"/>` &&
        `<polyline points="187.4,-301.8 1367.4,258.2" fill="none" stroke="#4196ea" stroke-width="0.8"/>` &&
        `<polyline points="506.0,-285.0 -674.0,275.0" fill="none" stroke="#4196ea" stroke-width="0.8"/>` &&
        `<polyline points="152.0,-285.0 1332.0,275.0" fill="none" stroke="#4196ea" stroke-width="0.8"/>` &&
        `<polyline points="541.4,-268.2 -638.6,291.8" fill="none" stroke="#4196ea" stroke-width="0.8"/>` &&
        `<polyline points="116.6,-268.2 1296.6,291.8" fill="none" stroke="#4196ea" stroke-width="0.8"/>` &&
        `<polyline points="576.8,-251.4 -603.2,308.6" fill="none" stroke="#4196ea" stroke-width="0.8"/>` &&
        `<polyline points="81.2,-251.4 1261.2,308.6" fill="none" stroke="#4196ea" stroke-width="0.8"/>` &&
        `<polyline points="612.2,-234.6 -567.8,325.4" fill="none" stroke="#4196ea" stroke-width="0.8"/>` &&
        `<polyline points="45.8,-234.6 1225.8,325.4" fill="none" stroke="#4196ea" stroke-width="0.8"/>` &&
        `<polyline points="647.6,-217.8 -532.4,342.2" fill="none" stroke="#4196ea" stroke-width="0.8"/>` &&
        `<polyline points="10.4,-217.8 1190.4,342.2" fill="none" stroke="#4196ea" stroke-width="0.8"/>` &&
        `<polyline points="683.0,-201.0 -497.0,359.0" fill="none" stroke="#4196ea" stroke-width="0.8"/>` &&
        `<polyline points="-25.0,-201.0 1155.0,359.0" fill="none" stroke="#4196ea" stroke-width="0.8"/>` &&
        `<polyline points="718.4,-184.2 -461.6,375.8" fill="none" stroke="#4196ea" stroke-width="0.8"/>` &&
        `<polyline points="-60.4,-184.2 1119.6,375.8" fill="none" stroke="#4196ea" stroke-width="0.8"/>` &&
        `<polyline points="753.8,-167.4 -426.2,392.6" fill="none" stroke="#4196ea" stroke-width="0.8"/>` &&
        `<polyline points="-95.8,-167.4 1084.2,392.6" fill="none" stroke="#4196ea" stroke-width="0.8"/>` &&
        `<polyline points="789.2,-150.6 -390.8,409.4" fill="none" stroke="#4196ea" stroke-width="0.8"/>` &&
        `<polyline points="-131.2,-150.6 1048.8,409.4" fill="none" stroke="#4196ea" stroke-width="0.8"/>` &&
        `<polyline points="824.6,-133.8 -355.4,426.2" fill="none" stroke="#4196ea" stroke-width="0.8"/>` &&
        `<polyline points="-166.6,-133.8 1013.4,426.2" fill="none" stroke="#4196ea" stroke-width="0.8"/>` &&
        `<polyline points="860.0,-117.0 -320.0,443.0" fill="none" stroke="#4196ea" stroke-width="0.8"/>` &&
        `<polyline points="-202.0,-117.0 978.0,443.0" fill="none" stroke="#4196ea" stroke-width="0.8"/>` &&
        `<polyline points="895.4,-100.2 -284.6,459.8" fill="none" stroke="#4196ea" stroke-width="0.8"/>` &&
        `<polyline points="-237.4,-100.2 942.6,459.8" fill="none" stroke="#4196ea" stroke-width="0.8"/>` &&
        `<polyline points="930.8,-83.4 -249.2,476.6" fill="none" stroke="#4196ea" stroke-width="0.8"/>` &&
        `<polyline points="-272.8,-83.4 907.2,476.6" fill="none" stroke="#4196ea" stroke-width="0.8"/>` &&
        `<polyline points="966.2,-66.6 -213.8,493.4" fill="none" stroke="#4196ea" stroke-width="0.8"/>` &&
        `<polyline points="-308.2,-66.6 871.8,493.4" fill="none" stroke="#4196ea" stroke-width="0.8"/>` &&
        `<polyline points="1001.6,-49.8 -178.4,510.2" fill="none" stroke="#4196ea" stroke-width="0.8"/>` &&
        `<polyline points="-343.6,-49.8 836.4,510.2" fill="none" stroke="#4196ea" stroke-width="0.8"/>` &&
        `<polyline points="1037.0,-33.0 -143.0,527.0" fill="none" stroke="#4196ea" stroke-width="0.8"/>` &&
        `<polyline points="-379.0,-33.0 801.0,527.0" fill="none" stroke="#4196ea" stroke-width="0.8"/>` &&
        `<polyline points="1072.4,-16.2 -107.6,543.8" fill="none" stroke="#4196ea" stroke-width="0.8"/>` &&
        `<polyline points="-414.4,-16.2 765.6,543.8" fill="none" stroke="#4196ea" stroke-width="0.8"/>` &&
        `<polyline points="1107.8,0.6 -72.2,560.6" fill="none" stroke="#4196ea" stroke-width="0.8"/>` &&
        `<polyline points="-449.8,0.6 730.2,560.6" fill="none" stroke="#4196ea" stroke-width="0.8"/>` &&
        `<polyline points="1143.2,17.4 -36.8,577.4" fill="none" stroke="#4196ea" stroke-width="0.8"/>` &&
        `<polyline points="-485.2,17.4 694.8,577.4" fill="none" stroke="#4196ea" stroke-width="0.8"/>` &&
        `<polyline points="1178.6,34.2 -1.4,594.2" fill="none" stroke="#4196ea" stroke-width="0.8"/>` &&
        `<polyline points="-520.6,34.2 659.4,594.2" fill="none" stroke="#4196ea" stroke-width="0.8"/>` &&
        `<polyline points="1214.0,51.0 34.0,611.0" fill="none" stroke="#4196ea" stroke-width="0.8"/>` &&
        `<polyline points="-556.0,51.0 624.0,611.0" fill="none" stroke="#4196ea" stroke-width="0.8"/>` &&
        `<polyline points="1249.4,67.8 69.4,627.8" fill="none" stroke="#4196ea" stroke-width="0.8"/>` &&
        `<polyline points="-591.4,67.8 588.6,627.8" fill="none" stroke="#4196ea" stroke-width="0.8"/>` &&
        `<polyline points="1284.8,84.6 104.8,644.6" fill="none" stroke="#4196ea" stroke-width="0.8"/>` &&
        `<polyline points="-626.8,84.6 553.2,644.6" fill="none" stroke="#4196ea" stroke-width="0.8"/>` &&
        `<polyline points="1320.2,101.4 140.2,661.4" fill="none" stroke="#4196ea" stroke-width="0.8"/>` &&
        `<polyline points="-662.2,101.4 517.8,661.4" fill="none" stroke="#4196ea" stroke-width="0.8"/>` &&
        `<polyline points="1355.6,118.2 175.6,678.2" fill="none" stroke="#4196ea" stroke-width="0.8"/>` &&
        `<polyline points="-697.6,118.2 482.4,678.2" fill="none" stroke="#4196ea" stroke-width="0.8"/>` &&
        `<polyline points="1391.0,135.0 211.0,695.0" fill="none" stroke="#4196ea" stroke-width="0.8"/>` &&
        `<polyline points="-733.0,135.0 447.0,695.0" fill="none" stroke="#4196ea" stroke-width="0.8"/>` &&
        `<polyline points="1426.4,151.8 246.4,711.8" fill="none" stroke="#4196ea" stroke-width="0.8"/>` &&
        `<polyline points="-768.4,151.8 411.6,711.8" fill="none" stroke="#4196ea" stroke-width="0.8"/>` &&
        `<polyline points="1461.8,168.6 281.8,728.6" fill="none" stroke="#4196ea" stroke-width="0.8"/>` &&
        `<polyline points="-803.8,168.6 376.2,728.6" fill="none" stroke="#4196ea" stroke-width="0.8"/>` &&
        `<polyline points="1497.2,185.4 317.2,745.4" fill="none" stroke="#4196ea" stroke-width="0.8"/>` &&
        `<polyline points="-839.2,185.4 340.8,745.4" fill="none" stroke="#4196ea" stroke-width="0.8"/>` &&
        `</g>` &&
        `<polyline points="334.9,205.0 39.9,65.0 93.0,39.8" fill="none" stroke="#28baf0" stroke-width="1.3"/>` &&
        `<circle cx="93.0" cy="39.8" r="4" fill="#0070f2"/>` &&
        `<polyline points="334.9,205.0 541.4,303.0 570.9,289.0" fill="none" stroke="#28baf0" stroke-width="1.3"/>` &&
        `<circle cx="570.9" cy="289.0" r="4" fill="#0070f2"/>` &&
        `<polyline points="334.9,205.0 349.1,211.7 131.9,314.8" fill="none" stroke="#28baf0" stroke-width="1.3"/>` &&
        `<circle cx="131.9" cy="314.8" r="4" fill="#0070f2"/>` &&
        `<polyline points="334.9,205.0 252.3,165.8 51.7,261.0" fill="none" stroke="#28baf0" stroke-width="1.3"/>` &&
        `<circle cx="51.7" cy="261.0" r="4" fill="#0070f2"/>` &&
        `<polyline points="334.9,205.0 509.5,287.9 751.4,173.1" fill="none" stroke="#28baf0" stroke-width="1.3"/>` &&
        `<circle cx="751.4" cy="173.1" r="4" fill="#0070f2"/>` &&
        `<polyline points="334.9,205.0 358.5,216.2 632.3,86.3" fill="none" stroke="#28baf0" stroke-width="1.3"/>` &&
        `<circle cx="632.3" cy="86.3" r="4" fill="#0070f2"/>` &&
        `<polygon points="90.6,199.2 367.9,330.8 367.9,318.8 90.6,187.2" fill="#102e60" stroke="#75d9ff" stroke-width="0.75"/>` &&
        `<polygon points="606.3,217.6 367.9,330.8 367.9,318.8 606.3,205.6" fill="#091f4c" stroke="#75d9ff" stroke-width="0.75"/>` &&
        `<polygon points="329.0,74.0 606.3,205.6 367.9,318.8 90.6,187.2" fill="#12396c" stroke="#75d9ff" stroke-width="0.75"/>` &&
        `<polygon points="90.6,188.2 367.9,319.8 367.9,314.8 90.6,183.2" fill="#153e92" stroke="#75d9ff" stroke-width="0.75"/>` &&
        `<polygon points="606.3,206.6 367.9,319.8 367.9,314.8 606.3,201.6" fill="#0d2f73" stroke="#75d9ff" stroke-width="0.75"/>` &&
        `<polygon points="329.0,70.0 606.3,201.6 367.9,314.8 90.6,183.2" fill="#2d7fe7" stroke="#75d9ff" stroke-width="0.75"/>` &&
        `<polygon points="329.0,79.0 588.6,202.2 367.9,306.9 108.3,183.7" fill="#113469" stroke="#75d9ff" stroke-width="0.75"/>` &&
        `<polyline points="329.0,79.0 588.6,202.2" fill="none" stroke="#245496" stroke-width="0.8"/>` &&
        `<polyline points="329.0,79.0 110.7,182.6" fill="none" stroke="#245496" stroke-width="0.8"/>` &&
        `<polyline points="305.4,90.2 565.0,213.4" fill="none" stroke="#245496" stroke-width="0.8"/>` &&
        `<polyline points="352.6,90.2 134.3,193.8" fill="none" stroke="#245496" stroke-width="0.8"/>` &&
        `<polyline points="281.8,101.4 541.4,224.6" fill="none" stroke="#245496" stroke-width="0.8"/>` &&
        `<polyline points="376.2,101.4 157.9,205.0" fill="none" stroke="#245496" stroke-width="0.8"/>` &&
        `<polyline points="258.2,112.6 517.8,235.8" fill="none" stroke="#245496" stroke-width="0.8"/>` &&
        `<polyline points="399.8,112.6 181.5,216.2" fill="none" stroke="#245496" stroke-width="0.8"/>` &&
        `<polyline points="234.6,123.8 494.2,247.0" fill="none" stroke="#245496" stroke-width="0.8"/>` &&
        `<polyline points="423.4,123.8 205.1,227.4" fill="none" stroke="#245496" stroke-width="0.8"/>` &&
        `<polyline points="211.0,135.0 470.6,258.2" fill="none" stroke="#245496" stroke-width="0.8"/>` &&
        `<polyline points="447.0,135.0 228.7,238.6" fill="none" stroke="#245496" stroke-width="0.8"/>` &&
        `<polyline points="187.4,146.2 447.0,269.4" fill="none" stroke="#245496" stroke-width="0.8"/>` &&
        `<polyline points="470.6,146.2 252.3,249.8" fill="none" stroke="#245496" stroke-width="0.8"/>` &&
        `<polyline points="163.8,157.4 423.4,280.6" fill="none" stroke="#245496" stroke-width="0.8"/>` &&
        `<polyline points="494.2,157.4 275.9,261.0" fill="none" stroke="#245496" stroke-width="0.8"/>` &&
        `<polyline points="140.2,168.6 399.8,291.8" fill="none" stroke="#245496" stroke-width="0.8"/>` &&
        `<polyline points="517.8,168.6 299.5,272.2" fill="none" stroke="#245496" stroke-width="0.8"/>` &&
        `<polyline points="116.6,179.8 376.2,303.0" fill="none" stroke="#245496" stroke-width="0.8"/>` &&
        `<polyline points="541.4,179.8 323.1,283.4" fill="none" stroke="#245496" stroke-width="0.8"/>` &&
        `<polygon points="409.2,127.2 509.5,174.8 509.5,94.8 409.2,47.2" fill="#153e92" stroke="#75d9ff" stroke-width="0.75"/>` &&
        `<polygon points="515.4,172.0 509.5,174.8 509.5,94.8 515.4,92.0" fill="#0d2f73" stroke="#75d9ff" stroke-width="0.75"/>` &&
        `<polygon points="415.1,44.4 515.4,92.0 509.5,94.8 409.2,47.2" fill="#2d7fe7" stroke="#75d9ff" stroke-width="0.75"/>` &&
        `<polygon points="414.0,116.4 504.8,159.5 504.8,98.5 414.0,55.4" fill="#081f4a" stroke="#75d9ff" stroke-width="0.75"/>` &&
        `<polyline points="419.9,108.2 497.7,145.2" fill="none" stroke="#1e4f87" stroke-width="0.8"/>` &&
        `<polyline points="419.9,98.2 497.7,135.2" fill="none" stroke="#1e4f87" stroke-width="0.8"/>` &&
        `<polyline points="419.9,88.2 497.7,125.2" fill="none" stroke="#1e4f87" stroke-width="0.8"/>` &&
        `<polyline points="419.9,78.2 497.7,115.2" fill="none" stroke="#1e4f87" stroke-width="0.8"/>` &&
        `<polyline points="418.7,101.6 425.8,100.0 432.8,107.4 439.9,97.7 447.0,106.1 454.1,95.4 461.2,103.8 468.2,99.2 475.3,108.5 482.4,101.9 489.5,108.2 496.6,104.6" fill="none" stroke="#50ffe6" stroke-width="2"/>` &&
        `<polyline points="418.7,112.6 437.6,121.6" fill="none" stroke="#51b8ff" stroke-width="3"/>` &&
        `<polyline points="445.8,125.5 464.7,134.5" fill="none" stroke="#51b8ff" stroke-width="3"/>` &&
        `<polyline points="473.0,138.4 491.8,147.4" fill="none" stroke="#51b8ff" stroke-width="3"/>` &&
        `<polygon points="193.3,146.8 234.6,166.4 234.6,162.4 193.3,142.8" fill="#153e92" stroke="#75d9ff" stroke-width="0.75"/>` &&
        `<polygon points="367.9,103.1 234.6,166.4 234.6,162.4 367.9,99.1" fill="#0d2f73" stroke="#75d9ff" stroke-width="0.75"/>` &&
        `<polygon points="326.6,79.5 367.9,99.1 234.6,162.4 193.3,142.8" fill="#2d7fe7" stroke="#75d9ff" stroke-width="0.75"/>` &&
        `<polygon points="303.0,97.4 327.8,109.2 327.8,88.2 303.0,76.4" fill="#27cfc3" stroke="#75d9ff" stroke-width="0.75"/>` &&
        `<polygon points="352.6,97.4 327.8,109.2 327.8,88.2 352.6,76.4" fill="#168caa" stroke="#75d9ff" stroke-width="0.75"/>` &&
        `<polygon points="327.8,64.6 352.6,76.4 327.8,88.2 303.0,76.4" fill="#83ffe8" stroke="#75d9ff" stroke-width="0.75"/>` &&
        `<polyline points="340.2,70.5 315.4,82.3 315.4,90.0" fill="none" stroke="#e5fffa" stroke-width="2"/>` &&
        `<polygon points="271.2,112.5 296.0,124.3 296.0,103.3 271.2,91.5" fill="#5db8f5" stroke="#75d9ff" stroke-width="0.75"/>` &&
        `<polygon points="320.7,112.5 296.0,124.3 296.0,103.3 320.7,91.5" fill="#387ae1" stroke="#75d9ff" stroke-width="0.75"/>` &&
        `<polygon points="296.0,79.8 320.7,91.5 296.0,103.3 271.2,91.5" fill="#bceaff" stroke="#75d9ff" stroke-width="0.75"/>` &&
        `<polyline points="308.4,85.6 283.6,97.4 283.6,105.2" fill="none" stroke="#e5fffa" stroke-width="2"/>` &&
        `<polygon points="239.3,127.6 264.1,139.4 264.1,118.4 239.3,106.6" fill="#5db8f5" stroke="#75d9ff" stroke-width="0.75"/>` &&
        `<polygon points="288.9,127.6 264.1,139.4 264.1,118.4 288.9,106.6" fill="#387ae1" stroke="#75d9ff" stroke-width="0.75"/>` &&
        `<polygon points="264.1,94.9 288.9,106.6 264.1,118.4 239.3,106.6" fill="#bceaff" stroke="#75d9ff" stroke-width="0.75"/>` &&
        `<polyline points="276.5,100.8 251.7,112.5 251.7,120.3" fill="none" stroke="#e5fffa" stroke-width="2"/>` &&
        `<polygon points="193.3,112.8 234.6,132.4 234.6,128.4 193.3,108.8" fill="#153e92" stroke="#75d9ff" stroke-width="0.75"/>` &&
        `<polygon points="367.9,69.1 234.6,132.4 234.6,128.4 367.9,65.1" fill="#0d2f73" stroke="#75d9ff" stroke-width="0.75"/>` &&
        `<polygon points="326.6,45.5 367.9,65.1 234.6,128.4 193.3,108.8" fill="#2d7fe7" stroke="#75d9ff" stroke-width="0.75"/>` &&
        `<polygon points="303.0,63.4 327.8,75.2 327.8,54.2 303.0,42.4" fill="#5db8f5" stroke="#75d9ff" stroke-width="0.75"/>` &&
        `<polygon points="352.6,63.4 327.8,75.2 327.8,54.2 352.6,42.4" fill="#387ae1" stroke="#75d9ff" stroke-width="0.75"/>` &&
        `<polygon points="327.8,30.6 352.6,42.4 327.8,54.2 303.0,42.4" fill="#bceaff" stroke="#75d9ff" stroke-width="0.75"/>` &&
        `<polyline points="340.2,36.5 315.4,48.3 315.4,56.0" fill="none" stroke="#e5fffa" stroke-width="2"/>` &&
        `<polygon points="271.2,78.5 296.0,90.3 296.0,69.3 271.2,57.5" fill="#5db8f5" stroke="#75d9ff" stroke-width="0.75"/>` &&
        `<polygon points="320.7,78.5 296.0,90.3 296.0,69.3 320.7,57.5" fill="#387ae1" stroke="#75d9ff" stroke-width="0.75"/>` &&
        `<polygon points="296.0,45.8 320.7,57.5 296.0,69.3 271.2,57.5" fill="#bceaff" stroke="#75d9ff" stroke-width="0.75"/>` &&
        `<polyline points="308.4,51.6 283.6,63.4 283.6,71.2" fill="none" stroke="#e5fffa" stroke-width="2"/>` &&
        `<polygon points="207.5,108.8 232.2,120.5 232.2,99.5 207.5,87.8" fill="#5db8f5" stroke="#75d9ff" stroke-width="0.75"/>` &&
        `<polygon points="257.0,108.8 232.2,120.5 232.2,99.5 257.0,87.8" fill="#387ae1" stroke="#75d9ff" stroke-width="0.75"/>` &&
        `<polygon points="232.2,76.0 257.0,87.8 232.2,99.5 207.5,87.8" fill="#bceaff" stroke="#75d9ff" stroke-width="0.75"/>` &&
        `<polyline points="244.6,81.9 219.9,93.6 219.9,101.4" fill="none" stroke="#e5fffa" stroke-width="2"/>` &&
        `<polygon points="193.3,78.8 234.6,98.4 234.6,94.4 193.3,74.8" fill="#153e92" stroke="#75d9ff" stroke-width="0.75"/>` &&
        `<polygon points="367.9,35.1 234.6,98.4 234.6,94.4 367.9,31.1" fill="#0d2f73" stroke="#75d9ff" stroke-width="0.75"/>` &&
        `<polygon points="326.6,11.5 367.9,31.1 234.6,94.4 193.3,74.8" fill="#2d7fe7" stroke="#75d9ff" stroke-width="0.75"/>` &&
        `<polygon points="303.0,29.4 327.8,41.2 327.8,20.2 303.0,8.4" fill="#5db8f5" stroke="#75d9ff" stroke-width="0.75"/>` &&
        `<polygon points="352.6,29.4 327.8,41.2 327.8,20.2 352.6,8.4" fill="#387ae1" stroke="#75d9ff" stroke-width="0.75"/>` &&
        `<polygon points="327.8,-3.4 352.6,8.4 327.8,20.2 303.0,8.4" fill="#bceaff" stroke="#75d9ff" stroke-width="0.75"/>` &&
        `<polyline points="340.2,2.5 315.4,14.3 315.4,22.0" fill="none" stroke="#e5fffa" stroke-width="2"/>` &&
        `<polygon points="239.3,59.6 264.1,71.4 264.1,50.4 239.3,38.6" fill="#5db8f5" stroke="#75d9ff" stroke-width="0.75"/>` &&
        `<polygon points="288.9,59.6 264.1,71.4 264.1,50.4 288.9,38.6" fill="#387ae1" stroke="#75d9ff" stroke-width="0.75"/>` &&
        `<polygon points="264.1,26.9 288.9,38.6 264.1,50.4 239.3,38.6" fill="#bceaff" stroke="#75d9ff" stroke-width="0.75"/>` &&
        `<polyline points="276.5,32.8 251.7,44.5 251.7,52.3" fill="none" stroke="#e5fffa" stroke-width="2"/>` &&
        `<polygon points="207.5,74.8 232.2,86.5 232.2,65.5 207.5,53.8" fill="#5db8f5" stroke="#75d9ff" stroke-width="0.75"/>` &&
        `<polygon points="257.0,74.8 232.2,86.5 232.2,65.5 257.0,53.8" fill="#387ae1" stroke="#75d9ff" stroke-width="0.75"/>` &&
        `<polygon points="232.2,42.0 257.0,53.8 232.2,65.5 207.5,53.8" fill="#bceaff" stroke="#75d9ff" stroke-width="0.75"/>` &&
        `<polyline points="244.6,47.9 219.9,59.6 219.9,67.4" fill="none" stroke="#e5fffa" stroke-width="2"/>` &&
        `<polygon points="324.3,84.6 326.6,85.7 326.6,-20.3 324.3,-21.4" fill="#5db8f5" stroke="#75d9ff" stroke-width="0.75"/>` &&
        `<polygon points="329.0,84.6 326.6,85.7 326.6,-20.3 329.0,-21.4" fill="#387ae1" stroke="#75d9ff" stroke-width="0.75"/>` &&
        `<polygon points="326.6,-22.5 329.0,-21.4 326.6,-20.3 324.3,-21.4" fill="#bceaff" stroke="#75d9ff" stroke-width="0.75"/>` &&
        `<polygon points="363.2,103.1 365.6,104.2 365.6,-1.8 363.2,-2.9" fill="#5db8f5" stroke="#75d9ff" stroke-width="0.75"/>` &&
        `<polygon points="367.9,103.1 365.6,104.2 365.6,-1.8 367.9,-2.9" fill="#387ae1" stroke="#75d9ff" stroke-width="0.75"/>` &&
        `<polygon points="365.6,-4.0 367.9,-2.9 365.6,-1.8 363.2,-2.9" fill="#bceaff" stroke="#75d9ff" stroke-width="0.75"/>` &&
        `<polygon points="292.4,99.7 294.8,100.8 294.8,-5.2 292.4,-6.3" fill="#5db8f5" stroke="#75d9ff" stroke-width="0.75"/>` &&
        `<polygon points="297.1,99.7 294.8,100.8 294.8,-5.2 297.1,-6.3" fill="#387ae1" stroke="#75d9ff" stroke-width="0.75"/>` &&
        `<polygon points="294.8,-7.4 297.1,-6.3 294.8,-5.2 292.4,-6.3" fill="#bceaff" stroke="#75d9ff" stroke-width="0.75"/>` &&
        `<polygon points="331.4,118.2 333.7,119.3 333.7,13.3 331.4,12.2" fill="#5db8f5" stroke="#75d9ff" stroke-width="0.75"/>` &&
        `<polygon points="336.1,118.2 333.7,119.3 333.7,13.3 336.1,12.2" fill="#387ae1" stroke="#75d9ff" stroke-width="0.75"/>` &&
        `<polygon points="333.7,11.1 336.1,12.2 333.7,13.3 331.4,12.2" fill="#bceaff" stroke="#75d9ff" stroke-width="0.75"/>` &&
        `<polygon points="260.6,114.8 262.9,116.0 262.9,10.0 260.6,8.8" fill="#5db8f5" stroke="#75d9ff" stroke-width="0.75"/>` &&
        `<polygon points="265.3,114.8 262.9,116.0 262.9,10.0 265.3,8.8" fill="#387ae1" stroke="#75d9ff" stroke-width="0.75"/>` &&
        `<polygon points="262.9,7.7 265.3,8.8 262.9,10.0 260.6,8.8" fill="#bceaff" stroke="#75d9ff" stroke-width="0.75"/>` &&
        `<polygon points="299.5,133.3 301.9,134.4 301.9,28.4 299.5,27.3" fill="#5db8f5" stroke="#75d9ff" stroke-width="0.75"/>` &&
        `<polygon points="304.2,133.3 301.9,134.4 301.9,28.4 304.2,27.3" fill="#387ae1" stroke="#75d9ff" stroke-width="0.75"/>` &&
        `<polygon points="301.9,26.2 304.2,27.3 301.9,28.4 299.5,27.3" fill="#bceaff" stroke="#75d9ff" stroke-width="0.75"/>` &&
        `<polygon points="228.7,130.0 231.1,131.1 231.1,25.1 228.7,24.0" fill="#5db8f5" stroke="#75d9ff" stroke-width="0.75"/>` &&
        `<polygon points="233.4,130.0 231.1,131.1 231.1,25.1 233.4,24.0" fill="#387ae1" stroke="#75d9ff" stroke-width="0.75"/>` &&
        `<polygon points="231.1,22.8 233.4,24.0 231.1,25.1 228.7,24.0" fill="#bceaff" stroke="#75d9ff" stroke-width="0.75"/>` &&
        `<polygon points="267.6,148.4 270.0,149.6 270.0,43.6 267.6,42.4" fill="#5db8f5" stroke="#75d9ff" stroke-width="0.75"/>` &&
        `<polygon points="272.4,148.4 270.0,149.6 270.0,43.6 272.4,42.4" fill="#387ae1" stroke="#75d9ff" stroke-width="0.75"/>` &&
        `<polygon points="270.0,41.3 272.4,42.4 270.0,43.6 267.6,42.4" fill="#bceaff" stroke="#75d9ff" stroke-width="0.75"/>` &&
        `<polygon points="195.7,145.6 198.0,146.8 198.0,40.8 195.7,39.6" fill="#5db8f5" stroke="#75d9ff" stroke-width="0.75"/>` &&
        `<polygon points="200.4,145.6 198.0,146.8 198.0,40.8 200.4,39.6" fill="#387ae1" stroke="#75d9ff" stroke-width="0.75"/>` &&
        `<polygon points="198.0,38.5 200.4,39.6 198.0,40.8 195.7,39.6" fill="#bceaff" stroke="#75d9ff" stroke-width="0.75"/>` &&
        `<polygon points="234.6,164.1 237.0,165.2 237.0,59.2 234.6,58.1" fill="#5db8f5" stroke="#75d9ff" stroke-width="0.75"/>` &&
        `<polygon points="239.3,164.1 237.0,165.2 237.0,59.2 239.3,58.1" fill="#387ae1" stroke="#75d9ff" stroke-width="0.75"/>` &&
        `<polygon points="237.0,57.0 239.3,58.1 237.0,59.2 234.6,58.1" fill="#bceaff" stroke="#75d9ff" stroke-width="0.75"/>` &&
        `<polygon points="189.8,42.3 234.6,63.6 234.6,59.6 189.8,38.3" fill="#153e92" stroke="#75d9ff" stroke-width="0.75"/>` &&
        `<polygon points="371.5,-1.4 234.6,63.6 234.6,59.6 371.5,-5.4" fill="#0d2f73" stroke="#75d9ff" stroke-width="0.75"/>` &&
        `<polygon points="326.6,-26.6 371.5,-5.4 234.6,59.6 189.8,38.3" fill="#2d7fe7" stroke="#75d9ff" stroke-width="0.75"/>` &&
        `<polygon points="267.6,165.2 272.4,167.5 272.4,147.5 267.6,145.2" fill="#102e60" stroke="#75d9ff" stroke-width="0.75"/>` &&
        `<polygon points="277.1,165.2 272.4,167.5 272.4,147.5 277.1,145.2" fill="#091f4c" stroke="#75d9ff" stroke-width="0.75"/>` &&
        `<polygon points="272.4,143.0 277.1,145.2 272.4,147.5 267.6,145.2" fill="#12396c" stroke="#75d9ff" stroke-width="0.75"/>` &&
        `<polygon points="241.7,177.6 246.4,179.8 246.4,159.8 241.7,157.6" fill="#102e60" stroke="#75d9ff" stroke-width="0.75"/>` &&
        `<polygon points="251.1,177.6 246.4,179.8 246.4,159.8 251.1,157.6" fill="#091f4c" stroke="#75d9ff" stroke-width="0.75"/>` &&
        `<polygon points="246.4,155.3 251.1,157.6 246.4,159.8 241.7,157.6" fill="#12396c" stroke="#75d9ff" stroke-width="0.75"/>` &&
        `<polygon points="325.5,192.7 330.2,194.9 330.2,174.9 325.5,172.7" fill="#102e60" stroke="#75d9ff" stroke-width="0.75"/>` &&
        `<polygon points="334.9,192.7 330.2,194.9 330.2,174.9 334.9,172.7" fill="#091f4c" stroke="#75d9ff" stroke-width="0.75"/>` &&
        `<polygon points="330.2,170.4 334.9,172.7 330.2,174.9 325.5,172.7" fill="#12396c" stroke="#75d9ff" stroke-width="0.75"/>` &&
        `<polygon points="299.5,205.0 304.2,207.2 304.2,187.2 299.5,185.0" fill="#102e60" stroke="#75d9ff" stroke-width="0.75"/>` &&
        `<polygon points="308.9,205.0 304.2,207.2 304.2,187.2 308.9,185.0" fill="#091f4c" stroke="#75d9ff" stroke-width="0.75"/>` &&
        `<polygon points="304.2,182.8 308.9,185.0 304.2,187.2 299.5,185.0" fill="#12396c" stroke="#75d9ff" stroke-width="0.75"/>` &&
        `<polygon points="378.6,217.9 383.3,220.1 383.3,200.1 378.6,197.9" fill="#102e60" stroke="#75d9ff" stroke-width="0.75"/>` &&
        `<polygon points="388.0,217.9 383.3,220.1 383.3,200.1 388.0,197.9" fill="#091f4c" stroke="#75d9ff" stroke-width="0.75"/>` &&
        `<polygon points="383.3,195.6 388.0,197.9 383.3,200.1 378.6,197.9" fill="#12396c" stroke="#75d9ff" stroke-width="0.75"/>` &&
        `<polygon points="352.6,230.2 357.3,232.4 357.3,212.4 352.6,210.2" fill="#102e60" stroke="#75d9ff" stroke-width="0.75"/>` &&
        `<polygon points="362.0,230.2 357.3,232.4 357.3,212.4 362.0,210.2" fill="#091f4c" stroke="#75d9ff" stroke-width="0.75"/>` &&
        `<polygon points="357.3,208.0 362.0,210.2 357.3,212.4 352.6,210.2" fill="#12396c" stroke="#75d9ff" stroke-width="0.75"/>` &&
        `<polygon points="436.4,245.3 441.1,247.6 441.1,227.6 436.4,225.3" fill="#102e60" stroke="#75d9ff" stroke-width="0.75"/>` &&
        `<polygon points="445.8,245.3 441.1,247.6 441.1,227.6 445.8,225.3" fill="#091f4c" stroke="#75d9ff" stroke-width="0.75"/>` &&
        `<polygon points="441.1,223.1 445.8,225.3 441.1,227.6 436.4,225.3" fill="#12396c" stroke="#75d9ff" stroke-width="0.75"/>` &&
        `<polygon points="410.4,257.6 415.1,259.9 415.1,239.9 410.4,237.6" fill="#102e60" stroke="#75d9ff" stroke-width="0.75"/>` &&
        `<polygon points="419.9,257.6 415.1,259.9 415.1,239.9 419.9,237.6" fill="#091f4c" stroke="#75d9ff" stroke-width="0.75"/>` &&
        `<polygon points="415.1,235.4 419.9,237.6 415.1,239.9 410.4,237.6" fill="#12396c" stroke="#75d9ff" stroke-width="0.75"/>` &&
        `<polygon points="233.4,159.0 424.6,249.7 424.6,242.7 233.4,152.0" fill="#102e60" stroke="#75d9ff" stroke-width="0.75"/>` &&
        `<polygon points="461.2,232.4 424.6,249.7 424.6,242.7 461.2,225.4" fill="#091f4c" stroke="#75d9ff" stroke-width="0.75"/>` &&
        `<polygon points="270.0,134.6 461.2,225.4 424.6,242.7 233.4,152.0" fill="#12396c" stroke="#75d9ff" stroke-width="0.75"/>` &&
        `<polyline points="272.4,136.9 238.1,153.1" fill="none" stroke="#6daef9" stroke-width="2"/>` &&
        `<polyline points="278.3,139.7 244.0,155.9" fill="none" stroke="#6daef9" stroke-width="2"/>` &&
        `<polyline points="284.2,142.5 249.9,158.7" fill="none" stroke="#6daef9" stroke-width="2"/>` &&
        `<polyline points="290.1,145.3 255.8,161.5" fill="none" stroke="#6daef9" stroke-width="2"/>` &&
        `<polyline points="296.0,148.1 261.7,164.3" fill="none" stroke="#6daef9" stroke-width="2"/>` &&
        `<polyline points="301.9,150.9 267.6,167.1" fill="none" stroke="#6daef9" stroke-width="2"/>` &&
        `<polyline points="307.8,153.7 273.5,169.9" fill="none" stroke="#6daef9" stroke-width="2"/>` &&
        `<polyline points="313.7,156.5 279.4,172.7" fill="none" stroke="#6daef9" stroke-width="2"/>` &&
        `<polyline points="319.6,159.3 285.3,175.5" fill="none" stroke="#6daef9" stroke-width="2"/>` &&
        `<polyline points="325.5,162.1 291.2,178.3" fill="none" stroke="#6daef9" stroke-width="2"/>` &&
        `<polyline points="331.4,164.9 297.1,181.1" fill="none" stroke="#6daef9" stroke-width="2"/>` &&
        `<polyline points="337.3,167.7 303.0,183.9" fill="none" stroke="#6daef9" stroke-width="2"/>` &&
        `<polyline points="343.2,170.5 308.9,186.7" fill="none" stroke="#6daef9" stroke-width="2"/>` &&
        `<polyline points="349.1,173.3 314.8,189.5" fill="none" stroke="#6daef9" stroke-width="2"/>` &&
        `<polyline points="355.0,176.1 320.7,192.3" fill="none" stroke="#6daef9" stroke-width="2"/>` &&
        `<polyline points="360.9,178.9 326.6,195.1" fill="none" stroke="#6daef9" stroke-width="2"/>` &&
        `<polyline points="366.8,181.7 332.5,197.9" fill="none" stroke="#6daef9" stroke-width="2"/>` &&
        `<polyline points="372.7,184.5 338.4,200.7" fill="none" stroke="#6daef9" stroke-width="2"/>` &&
        `<polyline points="378.6,187.3 344.3,203.5" fill="none" stroke="#6daef9" stroke-width="2"/>` &&
        `<polyline points="384.5,190.1 350.2,206.3" fill="none" stroke="#6daef9" stroke-width="2"/>` &&
        `<polyline points="390.4,192.9 356.1,209.1" fill="none" stroke="#6daef9" stroke-width="2"/>` &&
        `<polyline points="396.3,195.7 362.0,211.9" fill="none" stroke="#6daef9" stroke-width="2"/>` &&
        `<polyline points="402.2,198.5 367.9,214.7" fill="none" stroke="#6daef9" stroke-width="2"/>` &&
        `<polyline points="408.1,201.3 373.8,217.5" fill="none" stroke="#6daef9" stroke-width="2"/>` &&
        `<polyline points="414.0,204.1 379.7,220.3" fill="none" stroke="#6daef9" stroke-width="2"/>` &&
        `<polyline points="419.9,206.9 385.6,223.1" fill="none" stroke="#6daef9" stroke-width="2"/>` &&
        `<polyline points="425.8,209.7 391.5,225.9" fill="none" stroke="#6daef9" stroke-width="2"/>` &&
        `<polyline points="431.7,212.5 397.4,228.7" fill="none" stroke="#6daef9" stroke-width="2"/>` &&
        `<polyline points="437.6,215.3 403.3,231.5" fill="none" stroke="#6daef9" stroke-width="2"/>` &&
        `<polyline points="443.5,218.1 409.2,234.3" fill="none" stroke="#6daef9" stroke-width="2"/>` &&
        `<polyline points="449.4,220.9 415.1,237.1" fill="none" stroke="#6daef9" stroke-width="2"/>` &&
        `<polyline points="455.3,223.7 421.0,239.9" fill="none" stroke="#6daef9" stroke-width="2"/>` &&
        `<polygon points="255.8,155.9 279.4,167.1 279.4,147.1 255.8,135.9" fill="#27cfc3" stroke="#75d9ff" stroke-width="0.75"/>` &&
        `<polygon points="303.0,155.9 279.4,167.1 279.4,147.1 303.0,135.9" fill="#168caa" stroke="#75d9ff" stroke-width="0.75"/>` &&
        `<polygon points="279.4,124.7 303.0,135.9 279.4,147.1 255.8,135.9" fill="#83ffe8" stroke="#75d9ff" stroke-width="0.75"/>` &&
        `<polyline points="291.2,130.3 267.6,141.5 267.6,148.9" fill="none" stroke="#e5fffa" stroke-width="2"/>` &&
        `<polygon points="306.6,180.0 330.2,191.2 330.2,171.2 306.6,160.0" fill="#27cfc3" stroke="#75d9ff" stroke-width="0.75"/>` &&
        `<polygon points="353.8,180.0 330.2,191.2 330.2,171.2 353.8,160.0" fill="#168caa" stroke="#75d9ff" stroke-width="0.75"/>` &&
        `<polygon points="330.2,148.8 353.8,160.0 330.2,171.2 306.6,160.0" fill="#83ffe8" stroke="#75d9ff" stroke-width="0.75"/>` &&
        `<polyline points="342.0,154.4 318.4,165.6 318.4,173.0" fill="none" stroke="#e5fffa" stroke-width="2"/>` &&
        `<polygon points="385.6,217.5 409.2,228.7 409.2,208.7 385.6,197.5" fill="#27cfc3" stroke="#75d9ff" stroke-width="0.75"/>` &&
        `<polygon points="432.8,217.5 409.2,228.7 409.2,208.7 432.8,197.5" fill="#168caa" stroke="#75d9ff" stroke-width="0.75"/>` &&
        `<polygon points="409.2,186.3 432.8,197.5 409.2,208.7 385.6,197.5" fill="#83ffe8" stroke="#75d9ff" stroke-width="0.75"/>` &&
        `<polyline points="421.0,191.9 397.4,203.1 397.4,210.5" fill="none" stroke="#e5fffa" stroke-width="2"/>` &&
        `<polygon points="338.4,174.2 389.2,198.3 389.2,190.3 338.4,166.2" fill="#153e92" stroke="#75d9ff" stroke-width="0.75"/>` &&
        `<polygon points="432.8,177.6 389.2,198.3 389.2,190.3 432.8,169.6" fill="#0d2f73" stroke="#75d9ff" stroke-width="0.75"/>` &&
        `<polygon points="382.1,145.5 432.8,169.6 389.2,190.3 338.4,166.2" fill="#2d7fe7" stroke="#75d9ff" stroke-width="0.75"/>` &&
        `<polygon points="356.1,167.9 385.6,181.9 385.6,166.9 356.1,152.9" fill="#5db8f5" stroke="#75d9ff" stroke-width="0.75"/>` &&
        `<polygon points="416.3,167.3 385.6,181.9 385.6,166.9 416.3,152.3" fill="#387ae1" stroke="#75d9ff" stroke-width="0.75"/>` &&
        `<polygon points="386.8,138.3 416.3,152.3 385.6,166.9 356.1,152.9" fill="#bceaff" stroke="#75d9ff" stroke-width="0.75"/>` &&
        `<polyline points="385.6,152.3 358.5,96.4 409.2,77.5 409.2,147.2" fill="none" stroke="#92eeff" stroke-width="21"/>` &&
        `<polyline points="385.6,152.3 358.5,96.4 409.2,77.5 409.2,147.2" fill="none" stroke="#3885ff" stroke-width="19"/>` &&
        `<polyline points="385.6,152.3 358.5,96.4 409.2,77.5 409.2,147.2" fill="none" stroke="#2260d0" stroke-width="13"/>` &&
        `<polyline points="385.6,152.3 358.5,96.4 409.2,77.5 409.2,147.2" fill="none" stroke="#75dbff" stroke-width="8"/>` &&
        `<circle cx="385.6" cy="152.3" r="13" fill="#99edff"/>` &&
        `<circle cx="385.6" cy="152.3" r="12" fill="#103779"/>` &&
        `<circle cx="385.6" cy="152.3" r="7" fill="#449dff"/>` &&
        `<circle cx="385.6" cy="152.3" r="4" fill="#bafff7"/>` &&
        `<circle cx="358.5" cy="96.4" r="13" fill="#99edff"/>` &&
        `<circle cx="358.5" cy="96.4" r="12" fill="#103779"/>` &&
        `<circle cx="358.5" cy="96.4" r="7" fill="#449dff"/>` &&
        `<circle cx="358.5" cy="96.4" r="4" fill="#bafff7"/>` &&
        `<circle cx="409.2" cy="77.5" r="13" fill="#99edff"/>` &&
        `<circle cx="409.2" cy="77.5" r="12" fill="#103779"/>` &&
        `<circle cx="409.2" cy="77.5" r="7" fill="#449dff"/>` &&
        `<circle cx="409.2" cy="77.5" r="4" fill="#bafff7"/>` &&
        `<circle cx="409.2" cy="147.2" r="13" fill="#99edff"/>` &&
        `<circle cx="409.2" cy="147.2" r="12" fill="#103779"/>` &&
        `<circle cx="409.2" cy="147.2" r="7" fill="#449dff"/>` &&
        `<circle cx="409.2" cy="147.2" r="4" fill="#bafff7"/>` &&
        `<polygon points="396.3,170.6 410.4,177.4 410.4,162.4 396.3,155.6" fill="#5db8f5" stroke="#75d9ff" stroke-width="0.75"/>` &&
        `<polygon points="422.2,171.8 410.4,177.4 410.4,162.4 422.2,156.8" fill="#387ae1" stroke="#75d9ff" stroke-width="0.75"/>` &&
        `<polygon points="408.1,150.0 422.2,156.8 410.4,162.4 396.3,155.6" fill="#bceaff" stroke="#75d9ff" stroke-width="0.75"/>` &&
        `<polyline points="409.2,169.2 395.1,173.6 395.1,194.6" fill="none" stroke="#a5efff" stroke-width="3"/>` &&
        `<polyline points="409.2,169.2 425.8,188.1 425.8,209.1" fill="none" stroke="#a5efff" stroke-width="3"/>` &&
        `<polygon points="153.2,180.4 174.4,190.4 174.4,172.4 153.2,162.4" fill="#5db8f5" stroke="#75d9ff" stroke-width="0.75"/>` &&
        `<polygon points="195.7,180.4 174.4,190.4 174.4,172.4 195.7,162.4" fill="#387ae1" stroke="#75d9ff" stroke-width="0.75"/>` &&
        `<polygon points="174.4,152.3 195.7,162.4 174.4,172.4 153.2,162.4" fill="#bceaff" stroke="#75d9ff" stroke-width="0.75"/>` &&
        `<polyline points="185.0,157.3 163.8,167.4 163.8,174.1" fill="none" stroke="#e5fffa" stroke-width="2"/>` &&
        `<polygon points="176.8,191.6 198.0,201.6 198.0,183.6 176.8,173.6" fill="#5db8f5" stroke="#75d9ff" stroke-width="0.75"/>` &&
        `<polygon points="219.3,191.6 198.0,201.6 198.0,183.6 219.3,173.6" fill="#387ae1" stroke="#75d9ff" stroke-width="0.75"/>` &&
        `<polygon points="198.0,163.5 219.3,173.6 198.0,183.6 176.8,173.6" fill="#bceaff" stroke="#75d9ff" stroke-width="0.75"/>` &&
        `<polyline points="208.6,168.5 187.4,178.6 187.4,185.3" fill="none" stroke="#e5fffa" stroke-width="2"/>` &&
        `<polygon points="200.4,202.8 221.6,212.8 221.6,194.8 200.4,184.8" fill="#5db8f5" stroke="#75d9ff" stroke-width="0.75"/>` &&
        `<polygon points="242.9,202.8 221.6,212.8 221.6,194.8 242.9,184.8" fill="#387ae1" stroke="#75d9ff" stroke-width="0.75"/>` &&
        `<polygon points="221.6,174.7 242.9,184.8 221.6,194.8 200.4,184.8" fill="#bceaff" stroke="#75d9ff" stroke-width="0.75"/>` &&
        `<polyline points="232.2,179.7 211.0,189.8 211.0,196.5" fill="none" stroke="#e5fffa" stroke-width="2"/>` &&
        `<polygon points="165.0,166.8 187.4,177.5 187.4,158.5 165.0,147.8" fill="#27cfc3" stroke="#75d9ff" stroke-width="0.75"/>` &&
        `<polygon points="209.8,166.8 187.4,177.5 187.4,158.5 209.8,147.8" fill="#168caa" stroke="#75d9ff" stroke-width="0.75"/>` &&
        `<polygon points="187.4,137.2 209.8,147.8 187.4,158.5 165.0,147.8" fill="#83ffe8" stroke="#75d9ff" stroke-width="0.75"/>` &&
        `<polyline points="198.6,142.5 176.2,153.2 176.2,160.2" fill="none" stroke="#e5fffa" stroke-width="2"/>` &&
        `<polyline points="260.6,210.0 351.4,253.2" fill="none" stroke="#68dbff" stroke-width="0.8"/>` &&
        `<polyline points="254.7,212.8 345.5,256.0" fill="none" stroke="#68dbff" stroke-width="0.8"/>` &&
        `<polyline points="248.8,215.6 339.6,258.8" fill="none" stroke="#68dbff" stroke-width="0.8"/>` &&
        `<polygon points="450.5,198.3 503.6,223.5 503.6,217.5 450.5,192.3" fill="#102e60" stroke="#75d9ff" stroke-width="0.75"/>` &&
        `<polygon points="546.1,203.3 503.6,223.5 503.6,217.5 546.1,197.3" fill="#091f4c" stroke="#75d9ff" stroke-width="0.75"/>` &&
        `<polygon points="493.0,172.1 546.1,197.3 503.6,217.5 450.5,192.3" fill="#12396c" stroke="#75d9ff" stroke-width="0.75"/>` &&
        `<polygon points="461.2,190.6 491.8,205.2 491.8,179.2 461.2,164.6" fill="#5db8f5" stroke="#75d9ff" stroke-width="0.75"/>` &&
        `<polygon points="522.5,190.6 491.8,205.2 491.8,179.2 522.5,164.6" fill="#387ae1" stroke="#75d9ff" stroke-width="0.75"/>` &&
        `<polygon points="491.8,150.0 522.5,164.6 491.8,179.2 461.2,164.6" fill="#bceaff" stroke="#75d9ff" stroke-width="0.75"/>` &&
        `<polyline points="507.2,157.3 476.5,171.9 476.5,181.5" fill="none" stroke="#e5fffa" stroke-width="2"/>` &&
        `<polygon points="488.3,211.2 510.7,221.8 510.7,201.8 488.3,191.2" fill="#153e92" stroke="#75d9ff" stroke-width="0.75"/>` &&
        `<polygon points="554.4,201.1 510.7,221.8 510.7,201.8 554.4,181.1" fill="#0d2f73" stroke="#75d9ff" stroke-width="0.75"/>` &&
        `<polygon points="532.0,170.5 554.4,181.1 510.7,201.8 488.3,191.2" fill="#2d7fe7" stroke="#75d9ff" stroke-width="0.75"/>` &&
        `<polygon points="495.4,191.2 511.9,199.0 511.9,189.0 495.4,181.2" fill="#102e60" stroke="#75d9ff" stroke-width="0.75"/>` &&
        `<polygon points="548.5,181.7 511.9,199.0 511.9,189.0 548.5,171.7" fill="#091f4c" stroke="#75d9ff" stroke-width="0.75"/>` &&
        `<polygon points="532.0,163.8 548.5,171.7 511.9,189.0 495.4,181.2" fill="#12396c" stroke="#75d9ff" stroke-width="0.75"/>` &&
        `<polyline points="292.4,38.5 292.4,5.5" fill="none" stroke="#64eae8" stroke-width="0.8"/>` &&
        `<circle cx="292.4" cy="5.5" r="9" fill="#0070f2" filter="url(#halo)"/>` &&
        `<circle cx="292.4" cy="5.5" r="5" stroke="#52ffde" fill="#0c3b64"/>` &&
        `<circle cx="292.4" cy="5.5" r="2" fill="white"/>` &&
        `<polyline points="485.9,103.6 485.9,70.6" fill="none" stroke="#64eae8" stroke-width="0.8"/>` &&
        `<circle cx="485.9" cy="70.6" r="9" fill="#0070f2" filter="url(#halo)"/>` &&
        `<circle cx="485.9" cy="70.6" r="5" stroke="#52ffde" fill="#0c3b64"/>` &&
        `<circle cx="485.9" cy="70.6" r="2" fill="white"/>` &&
        `<polyline points="439.9,241.7 439.9,208.7" fill="none" stroke="#64eae8" stroke-width="0.8"/>` &&
        `<circle cx="439.9" cy="208.7" r="9" fill="#0070f2" filter="url(#halo)"/>` &&
        `<circle cx="439.9" cy="208.7" r="5" stroke="#52ffde" fill="#0c3b64"/>` &&
        `<circle cx="439.9" cy="208.7" r="2" fill="white"/>` &&
        `<polyline points="218.1,178.1 218.1,145.1" fill="none" stroke="#64eae8" stroke-width="0.8"/>` &&
        `<circle cx="218.1" cy="145.1" r="9" fill="#0070f2" filter="url(#halo)"/>` &&
        `<circle cx="218.1" cy="145.1" r="5" stroke="#52ffde" fill="#0c3b64"/>` &&
        `<circle cx="218.1" cy="145.1" r="2" fill="white"/>` &&
        `</svg>` &&
        `</div>`.
  ENDMETHOD.

  METHOD on_event.

    CASE client->get_event( ).
      WHEN `APPS` OR `SEARCH` OR `HOME`.
        browsing = xsdbool( client->get_event( ) = `APPS` ).
        IF client->get_event( ) <> `SEARCH`.
          CLEAR query.
        ELSE.
          query = condense( query ).
          browsing = xsdbool( query IS NOT INITIAL ).
        ENDIF.
        view_display( ).
      WHEN `APP`.
        DATA(index) = client->get_event_arg( ).
        IF index IS INITIAL OR index CN `0123456789` OR strlen( index ) > 6.
          RETURN.
        ENDIF.
        READ TABLE apps INDEX CONV i( index ) INTO DATA(app).
        IF sy-subrc = 0.
          zcerp_cl_99_app_module=>launch( client = client module = app-area id = app-id ).
        ENDIF.
      WHEN `SCENE` OR `GUIDE` OR `STAGE`.
        DATA(scene) = COND string( WHEN client->get_event( ) = `GUIDE` THEN `CONFIG` ELSE client->get_event_arg( ) ).
        IF scene = `CONFIG` OR scene = `TWIN` OR scene = `FLOW` OR scene = `NETWORK`
            OR scene = `VISION` OR scene = `FLEET` OR scene = `TRUCK` OR scene = `GLOBE` OR scene = `BI`.
          DATA(lab) = NEW zcerp_cl_99_lab( ).
          lab->entry_scene = scene.
          lab->guided = xsdbool( client->get_event( ) <> `SCENE` ).
          client->nav_app_call( lab ).
        ENDIF.
      WHEN `LAB`.
        client->nav_app_call( NEW zcerp_cl_99_lab( ) ).
      WHEN `MODULE`.
        " the key comes back from the browser: only a module of the
        " catalogue of which something is built is opened
        DATA(lv_key) = client->get_event_arg( ).
        LOOP AT t_tile INTO DATA(ls_tile) WHERE key = lv_key AND state = `Loaded`.
          DATA(lo_module) = NEW zcerp_cl_99_app_module( ).
          lo_module->module = ls_tile-key.
          lo_module->menu_set( mt_menu ).
          client->nav_app_call( lo_module ).
          RETURN.
        ENDLOOP.
    ENDCASE.

  ENDMETHOD.

  METHOD begins_anew.

    result = abap_false.

  ENDMETHOD.

  METHOD menu_set.

    mt_menu = menu.
    mv_has_menu = abap_true.

  ENDMETHOD.

  METHOD tiles_map.

    LOOP AT zcerp_cl_99_app_catalog=>modules( ) INTO DATA(ls_module).
      IF line_exists( menu[ item = ls_module-key hidden = abap_true ] ).
        CONTINUE.
      ENDIF.
      zcerp_cl_99_app_catalog=>app_count( EXPORTING module = ls_module-key
                                  IMPORTING built  = DATA(lv_built)
                                            total  = DATA(lv_total) ).
      INSERT VALUE #( key         = ls_module-key
                      title       = ls_module-title
                      description = ls_module-description
                      icon        = ls_module-icon
                      footer      = |{ lv_built } of { lv_total } apps|
                      state       = COND #( WHEN lv_built > 0 THEN `Loaded` ELSE `Disabled` ) ) INTO TABLE result.
    ENDLOOP.

  ENDMETHOD.

ENDCLASS.
