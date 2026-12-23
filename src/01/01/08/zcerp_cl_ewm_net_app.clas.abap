"! <p class="shorttext synchronized" lang="en">Warehouse network - the app</p>
"!
"! Start with: <em>?app_start=zcerp_cl_ewm_net_app</em>
"! (with <em>&source=demo</em> for the sample network, without a system)
"!
"! The warehouses of a company on a map (z2ui5_cl_cci_world_map): a marker
"! per site, coloured by the open warehouse tasks of its warehouse, a line
"! per transfer between two sites, as wide as the transfers of a week. A
"! click on a marker shows the site with its transfers to and from the
"! other sites and draws moving lines between them.
"!
"! The network comes from a <em>zcerp_if_ewm_net_source</em>:
"! zcerp_cl_ewm_net_source_live, which reads the sites and transfers from
"! its tables and the open work through business-api. With
"! <em>source=demo</em> it is the sample network around the sample
"! warehouse W100 (zcerp_cl_99_app, the common entry, in every roundtrip).
CLASS zcerp_cl_ewm_net_app DEFINITION
  INHERITING FROM zcerp_cl_99_app
  PUBLIC
  FINAL
  CREATE PUBLIC.

  PUBLIC SECTION.

    "! Up to that many open tasks a warehouse is quiet (Success)
    CONSTANTS c_quiet TYPE i VALUE 20.
    "! Up to that many it is busy (Warning), above it is overloaded (Error)
    CONSTANTS c_busy TYPE i VALUE 100.

    " ONLY bound data here - PUBLIC attributes are serialized every roundtrip
    TYPES:
      BEGIN OF ty_s_route,
        " to / from
        direction TYPE string,
        site      TYPE string,
        city      TYPE string,
        transfers TYPE i,
      END OF ty_s_route.
    TYPES ty_t_route TYPE STANDARD TABLE OF ty_s_route WITH EMPTY KEY.

    " the map
    DATA t_marker TYPE z2ui5_cl_cci_world_map=>ty_t_marker.
    DATA t_line   TYPE z2ui5_cl_cci_world_map=>ty_t_line.
    DATA legend   TYPE string.

    " the site clicked
    DATA has_site   TYPE abap_bool.
    DATA site_title TYPE string.
    DATA site_text  TYPE string.
    DATA site_work  TYPE string.
    " ObjectStatus takes no empty state
    DATA site_state TYPE string VALUE `None`.
    DATA t_route    TYPE ty_t_route.

    "! The state of a site on the map by the open tasks of its warehouse;
    "! empty when they are not known
    CLASS-METHODS site_state_of
      IMPORTING
        site          TYPE zcerp_if_ewm_net_source=>ty_s_site
      RETURNING
        VALUE(result) TYPE string.

    "! The open work of a site in words
    CLASS-METHODS site_work_of
      IMPORTING
        site          TYPE zcerp_if_ewm_net_source=>ty_s_site
      RETURNING
        VALUE(result) TYPE string.

    "! The map: a marker per site that lies on it, as large as its
    "! transfers, a line per transfer between two of them - those of the
    "! site selected move and are highlighted
    CLASS-METHODS map_build
      IMPORTING
        sites    TYPE zcerp_if_ewm_net_source=>ty_t_site
        links    TYPE zcerp_if_ewm_net_source=>ty_t_link
        selected TYPE string OPTIONAL
      EXPORTING
        markers  TYPE z2ui5_cl_cci_world_map=>ty_t_marker
        lines    TYPE z2ui5_cl_cci_world_map=>ty_t_line.

    "! The transfers of one site: to which site, from which site
    CLASS-METHODS routes_of
      IMPORTING
        site          TYPE string
        sites         TYPE zcerp_if_ewm_net_source=>ty_t_site
        links         TYPE zcerp_if_ewm_net_source=>ty_t_link
      RETURNING
        VALUE(result) TYPE ty_t_route.

  PROTECTED SECTION.
    METHODS app_main REDEFINITION.
    DATA client      TYPE REF TO z2ui5_if_client.
    " the source, kept over the roundtrips
    DATA source      TYPE REF TO zcerp_if_ewm_net_source.
    " the network as read, and the site clicked
    DATA t_site      TYPE zcerp_if_ewm_net_source=>ty_t_site.
    DATA t_link      TYPE zcerp_if_ewm_net_source=>ty_t_link.
    DATA selected    TYPE string.

    METHODS view_display.
    METHODS on_event.
    METHODS network_load.
    METHODS site_show.
    METHODS source_get
      RETURNING
        VALUE(result) TYPE REF TO zcerp_if_ewm_net_source.

  PRIVATE SECTION.
ENDCLASS.


CLASS zcerp_cl_ewm_net_app IMPLEMENTATION.

  METHOD app_main.

    me->client = client.

    IF client->check_on_init( ).
      network_load( ).
      view_display( ).
    ELSEIF client->check_on_navigated( ).
      view_display( ).
    ELSEIF client->check_on_event( ).
      on_event( ).
    ENDIF.

  ENDMETHOD.

  METHOD view_display.

    DATA(view) = z2ui5_cl_ui5_view_builder=>factory( ).

    DATA(root) = view->ele( n = `View` ns = `mvc`
        )->a( n = `xmlns`     v = `sap.m`
        )->a( n = `xmlns:mvc` v = `sap.ui.core.mvc`
        )->a( n = `xmlns:core` v = `sap.ui.core` ).

    z2ui5_cl_cci=>xmlns( root ).

    DATA(page) = root->a( n = `displayBlock` v = `true`
        )->a( n = `height`       v = `100%`

        )->ele( `Page`
            )->a( n = `class` v = `erpWork`
            )->a( n = `title`          v = `AI ERP Showcase`
            )->a( n = `showNavButton`  b = client->check_app_prev_stack( )
            )->a( n = `navButtonPress` v = client->_event_nav_app_leave( ) ).

    page->ele( `headerContent`
        )->tag( `Button`
            )->a( n = `icon`    v = `sap-icon://refresh`
            )->a( n = `tooltip` v = `Refresh`
            )->a( n = `press`   v = client->_event( `REFRESH` ) ).

    DATA(box) = zcerp_cl_99_showcase=>workspace( page = page app = `ZCERP_CL_EWM_NET_APP`
        title = `Warehouse network` ).

    strip->set_output( client = client
                       view   = box ).

    box->tag( `Text`
        )->a( n = `text`  v = client->_bind( legend )
        )->a( n = `class` v = `sapUiTinyMarginBottom` ).

    z2ui5_cl_cci_world_map=>render(
        view        = box
        markers     = client->_bind( t_marker )
        lines       = client->_bind( t_line )
        focus       = `DE`
        height      = `480px`
        zoombuttons = `false`
        markerpress = client->_event( val = `SITE`
                                      arg = `${$parameters>/key}` ) ).

    " jsvectormap appends its tooltip to the body; the rule body > div
    " { height: 100% } of the abap2UI5 page stretched it to a blue bar over
    " the whole page - the tooltip keeps the height of its text
    box->tag( n = `HTML` ns = `core`
        )->a( n = `content` v = `<style>.jvm-tooltip\{height:auto\}</style>` ).

    DATA(detail) = box->ele( `VBox`
        )->a( n = `visible` v = client->_bind( has_site )
        )->a( n = `class`   v = `sapUiSmallMarginTop` ).

    detail->tag( `Title`
        )->a( n = `text`  v = client->_bind( site_title )
        )->a( n = `level` v = `H3` ).
    detail->tag( `Text`
        )->a( n = `text` v = client->_bind( site_text ) ).
    detail->tag( `ObjectStatus`
        )->a( n = `text`  v = client->_bind( site_work )
        )->a( n = `state` v = client->_bind( site_state ) ).

    detail->ele( `Table`
        )->a( n = `items`      v = client->_bind( t_route )
        )->a( n = `noDataText` v = `No transfers`
        )->a( n = `class`      v = `sapUiSmallMarginTop`

        )->ele( `columns`
            )->ele( `Column`
                )->a( n = `width` v = `5rem`

                )->tag( `Text`
                    )->a( n = `text` v = `Direction`
            )->end(
            )->ele( `Column`
                )->tag( `Text`
                    )->a( n = `text` v = `Site`
            )->end(
            )->ele( `Column`
                )->tag( `Text`
                    )->a( n = `text` v = `City`
            )->end(
            )->ele( `Column`
                )->a( n = `width`  v = `12rem`
                )->a( n = `hAlign` v = `End`

                )->tag( `Text`
                    )->a( n = `text` v = `Transfers per week`
            )->end(
        )->end(

        )->ele( `items`
            )->ele( `ColumnListItem`
                )->ele( `cells`
                    )->tag( `Text`
                        )->a( n = `text` v = `{DIRECTION}`
                    )->tag( `Text`
                        )->a( n = `text` v = `{SITE}`
                    )->tag( `Text`
                        )->a( n = `text` v = `{CITY}`
                    )->tag( `Text`
                        )->a( n = `text` v = `{TRANSFERS}` ).

    client->view_display( view->stringify( ) ).

  ENDMETHOD.

  METHOD on_event.

    CASE client->get_event( ).
      WHEN `REFRESH`.
        network_load( ).
      WHEN `SITE`.
        " a second click on the same site lets it go
        selected = COND #( WHEN selected = client->get_event_arg( ) THEN `` ELSE client->get_event_arg( ) ).
        site_show( ).
    ENDCASE.

  ENDMETHOD.

  METHOD source_get.

    " one source: what it reads - a system or the sample data - is said by
    " zcerp_cl_99_app_source at the start of the roundtrip
    IF source IS NOT BOUND.
      source = NEW zcerp_cl_ewm_net_source_live( ).
    ENDIF.
    result = source.

  ENDMETHOD.

  METHOD network_load.

    CLEAR: t_site, t_link.
    strip->clear( ).

    TRY.
        source_get( )->network_read( IMPORTING sites    = t_site
                                               links    = t_link
                                               messages = DATA(lt_message) ).
      CATCH cx_root INTO DATA(lx_error).
        lt_message = VALUE #( ( lx_error->get_text( ) ) ).
    ENDTRY.
    IF lt_message IS NOT INITIAL.
      strip->set_texts( val  = lt_message
                        type = `Error` ).
    ELSE.
      DATA(lt_lost) = VALUE string_table( FOR ls_site IN t_site WHERE ( located = abap_false )
                                          ( |{ ls_site-name } ({ ls_site-city })| ) ).
      IF lt_lost IS NOT INITIAL.
        strip->set( val  = |Without coordinates, not on the map: { concat_lines_of( table = lt_lost
                                                                                       sep   = `, ` ) }. | &&
                           `Set up the city in table ZCERP_99_GEO.`
                    type = `Warning` ).
      ENDIF.
    ENDIF.

    IF NOT line_exists( t_site[ site = selected ] ).
      CLEAR selected.
    ENDIF.
    legend = |{ lines( t_site ) } sites, { lines( t_link ) } transfer relations. | &&
             |Color: open warehouse tasks - green up to { c_quiet }, yellow up to { c_busy }, red above, grey unknown. | &&
             `A click on a site shows its transfers.`.
    site_show( ).

  ENDMETHOD.

  METHOD site_show.

    map_build( EXPORTING sites    = t_site
                         links    = t_link
                         selected = selected
               IMPORTING markers  = t_marker
                         lines    = t_line ).

    CLEAR: site_title, site_text, site_work, t_route.
    site_state = `None`.
    DATA(ls_site) = VALUE #( t_site[ site = selected ] OPTIONAL ).
    has_site = xsdbool( ls_site IS NOT INITIAL ).
    IF has_site = abap_false.
      RETURN.
    ENDIF.

    site_title = |{ ls_site-name } ({ ls_site-site })|.
    site_text  = |{ ls_site-city }, plant { ls_site-plant }| &&
                 COND #( WHEN ls_site-warehouse IS NOT INITIAL THEN |, warehouse number { ls_site-warehouse }| ) &&
                 COND #( WHEN ls_site-ship_point IS NOT INITIAL THEN |, shipping point { ls_site-ship_point }| ).
    site_work  = site_work_of( ls_site ).
    site_state = COND #( LET lv_state = site_state_of( ls_site ) IN
                         WHEN lv_state IS NOT INITIAL THEN lv_state ELSE `None` ).
    t_route    = routes_of( site  = selected
                            sites = t_site
                            links = t_link ).

  ENDMETHOD.

  METHOD site_state_of.

    IF site-tasks_read = abap_false.
      result = z2ui5_cl_cci_floor_plan=>cs_state-none.
    ELSEIF site-open_tasks <= c_quiet.
      result = z2ui5_cl_cci_floor_plan=>cs_state-success.
    ELSEIF site-open_tasks <= c_busy.
      result = z2ui5_cl_cci_floor_plan=>cs_state-warning.
    ELSE.
      result = z2ui5_cl_cci_floor_plan=>cs_state-error.
    ENDIF.

  ENDMETHOD.

  METHOD site_work_of.

    IF site-warehouse IS INITIAL.
      result = `No own warehouse`.
    ELSEIF site-tasks_read = abap_false.
      result = |Warehouse { site-warehouse }: open work not readable|.
    ELSE.
      result = |Warehouse { site-warehouse }: { site-open_tasks } open warehouse tasks|.
    ENDIF.

  ENDMETHOD.

  METHOD map_build.

    CLEAR: markers, lines.

    LOOP AT sites INTO DATA(ls_site) WHERE located = abap_true.
      DATA(lv_transfers) = 0.
      LOOP AT links INTO DATA(ls_link) WHERE from_site = ls_site-site OR to_site = ls_site-site.
        lv_transfers = lv_transfers + ls_link-transfers.
      ENDLOOP.
      INSERT VALUE #( key     = ls_site-site
                      name    = ls_site-name
                      lat     = ls_site-lat
                      lon     = ls_site-lon
                      state   = site_state_of( ls_site )
                      " a site whose work is not known stays grey
                      color   = COND #( WHEN ls_site-tasks_read = abap_false THEN `#8c8c8c` )
                      size    = 6 + nmin( val1 = 10
                                          val2 = lv_transfers DIV 10 )
                              + COND i( WHEN ls_site-site = selected THEN 4 )
                      tooltip = |{ ls_site-name }, { ls_site-city } - { site_work_of( ls_site ) }, | &&
                                |{ lv_transfers } transfers per week| ) INTO TABLE markers.
    ENDLOOP.

    LOOP AT links INTO ls_link.
      IF NOT line_exists( markers[ key = ls_link-from_site ] ) OR NOT line_exists( markers[ key = ls_link-to_site ] ).
        CONTINUE.
      ENDIF.
      DATA(lv_mine) = xsdbool( selected IS NOT INITIAL
                               AND ( ls_link-from_site = selected OR ls_link-to_site = selected ) ).
      INSERT VALUE #( from    = ls_link-from_site
                      to      = ls_link-to_site
                      state   = COND #( WHEN lv_mine = abap_true THEN z2ui5_cl_cci_floor_plan=>cs_state-information )
                      color   = COND #( WHEN selected IS NOT INITIAL AND lv_mine = abap_false THEN `#b0b0b0` )
                      width   = 1 + nmin( val1 = 5
                                          val2 = ls_link-transfers DIV 10 )
                      dash    = COND #( WHEN lv_mine = abap_true THEN `6 4` )
                      animate = lv_mine ) INTO TABLE lines.
    ENDLOOP.

  ENDMETHOD.

  METHOD routes_of.

    LOOP AT links INTO DATA(ls_link) WHERE from_site = site OR to_site = site.
      DATA(lv_other) = COND string( WHEN ls_link-from_site = site THEN ls_link-to_site ELSE ls_link-from_site ).
      DATA(ls_other) = VALUE #( sites[ site = lv_other ] OPTIONAL ).
      INSERT VALUE #( direction = COND #( WHEN ls_link-from_site = site THEN `to` ELSE `from` )
                      site      = COND #( WHEN ls_other-name IS NOT INITIAL THEN ls_other-name ELSE lv_other )
                      city      = ls_other-city
                      transfers = ls_link-transfers ) INTO TABLE result.
    ENDLOOP.
    SORT result BY transfers DESCENDING site.

  ENDMETHOD.

ENDCLASS.
