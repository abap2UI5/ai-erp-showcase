"! <p class="shorttext synchronized" lang="en">Organizational structure - the app</p>
"!
"! Start with: <em>?app_start=zcerp_cl_99_org_app</em>
"! (with <em>&source=demo</em> for the sample organization, without a system)
"!
"! The organization as a chart (z2ui5_cl_cci_org_chart): the company codes,
"! below each its plants, below a plant its storage locations and the EWM
"! warehouse that manages them, below a warehouse its resource groups and
"! the resources with the user logged on to each (with the name), and the
"! users of the system logged on to no resource. A click on a box shows
"! what the system knows about it; a search finds a plant, a storage
"! location, a warehouse, a resource or a user and moves it into the middle.
"! The resource groups start folded. The screen and the code are English.
"!
"! The organization comes from a <em>zcerp_if_99_org_source</em>:
"! zcerp_cl_99_org_source_live, which reads through business-api. With
"! <em>source=demo</em> business-api answers with its mock - the two company
"! codes of the sample data and the sample warehouse W100
"! (zcerp_cl_99_app, the common entry, in every roundtrip).
CLASS zcerp_cl_99_org_app DEFINITION
  INHERITING FROM zcerp_cl_99_app
  PUBLIC
  FINAL
  CREATE PUBLIC.

  PUBLIC SECTION.

    "! The key of the box on top
    CONSTANTS c_root TYPE string VALUE `ROOT`.
    "! The key of the box of the users logged on to no resource
    CONSTANTS c_users TYPE string VALUE `UG:`.

    TYPES:
      "! Everything the chart is drawn from, as the source returns it
      BEGIN OF ty_s_org,
        companies  TYPE zcerp_if_99_org_source=>ty_t_company,
        plants     TYPE zcerp_if_99_org_source=>ty_t_plant,
        locations  TYPE zcerp_if_99_org_source=>ty_t_location,
        warehouses TYPE zcerp_if_99_org_source=>ty_t_warehouse,
        resources  TYPE zcerp_if_99_org_source=>ty_t_resource,
        users      TYPE zcerp_if_99_org_source=>ty_t_user,
      END OF ty_s_org.

    " ONLY bound data here - PUBLIC attributes are serialized every roundtrip
    TYPES:
      BEGIN OF ty_s_detail,
        label TYPE string,
        value TYPE string,
      END OF ty_s_detail.
    TYPES ty_t_detail TYPE STANDARD TABLE OF ty_s_detail WITH EMPTY KEY.

    DATA t_node       TYPE z2ui5_cl_cci_org_chart=>ty_t_node.
    DATA selected     TYPE string.
    DATA collapsed    TYPE string.
    DATA search       TYPE string.
    DATA legend       TYPE string.
    DATA t_detail     TYPE ty_t_detail.
    DATA detail_title TYPE string.
    DATA has_detail   TYPE abap_bool.

    "! The boxes of the chart: one on top, then company code, plant,
    "! storage location and warehouse, resource group and resource - a
    "! resource with the name of its user. The users logged on to no
    "! resource hang from the top in a box of their own. A plant
    "! without a known company code hangs from the top; a warehouse hangs
    "! from the plant of the first storage location it manages.
    CLASS-METHODS nodes_of
      IMPORTING
        org           TYPE ty_s_org
      RETURNING
        VALUE(result) TYPE z2ui5_cl_cci_org_chart=>ty_t_node.

    "! The keys of the resource groups and of the box of the users without
    "! resource, comma separated - folded at the start
    CLASS-METHODS groups_of
      IMPORTING
        nodes         TYPE z2ui5_cl_cci_org_chart=>ty_t_node
      RETURNING
        VALUE(result) TYPE string.

    "! The first box whose key, name, title or unit contains the text, case
    "! ignored - empty: none
    CLASS-METHODS node_find
      IMPORTING
        nodes         TYPE z2ui5_cl_cci_org_chart=>ty_t_node
        text          TYPE string
      RETURNING
        VALUE(result) TYPE string.

    "! What is known about the box of a key, line by line
    CLASS-METHODS details_of
      IMPORTING
        key           TYPE string
        org           TYPE ty_s_org
      RETURNING
        VALUE(result) TYPE ty_t_detail.

    "! A resource type in words: forklift, handheld - else the type
    CLASS-METHODS type_text
      IMPORTING
        type          TYPE string
      RETURNING
        VALUE(result) TYPE string.

  PROTECTED SECTION.
    METHODS app_main REDEFINITION.

    DATA client      TYPE REF TO z2ui5_if_client.
    " the source, kept over the roundtrips
    DATA source      TYPE REF TO zcerp_if_99_org_source.
    " the organization as read
    DATA ms_org      TYPE ty_s_org.

    METHODS view_display.
    METHODS on_event.
    METHODS org_load.
    METHODS detail_show.
    METHODS source_get
      RETURNING
        VALUE(result) TYPE REF TO zcerp_if_99_org_source.

  PRIVATE SECTION.
ENDCLASS.


CLASS zcerp_cl_99_org_app IMPLEMENTATION.

  METHOD app_main.

    me->client = client.

    IF client->check_on_init( ).
      org_load( ).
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
        )->a( n = `xmlns:core` v = `sap.ui.core`
        )->a( n = `xmlns:mvc` v = `sap.ui.core.mvc` ).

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

    DATA(box) = zcerp_cl_99_showcase=>workspace( page = page app = `ZCERP_CL_99_ORG_APP`
        title = `Organizational structure` ).

    strip->set_output( client = client
                       view   = box ).

    box->ele( `HBox`
        )->a( n = `alignItems` v = `Center`
        )->a( n = `wrap`       v = `Wrap`
        )->a( n = `class`      v = `sapUiTinyMarginBottom`

        )->tag( `SearchField`
            )->a( n = `value`       v = client->_bind( search )
            )->a( n = `placeholder` v = `Plant, storage location, warehouse, resource or user`
            )->a( n = `width`       v = `22rem`
            )->a( n = `search`      v = client->_event( `FIND` )
        )->tag( `Button`
            )->a( n = `text`  v = `Expand all`
            )->a( n = `icon`  v = `sap-icon://expand-group`
            )->a( n = `press` v = client->_event( `OPEN` )
            )->a( n = `class` v = `sapUiTinyMarginBegin`
        )->tag( `Button`
            )->a( n = `text`  v = `Collapse resources`
            )->a( n = `icon`  v = `sap-icon://collapse-group`
            )->a( n = `press` v = client->_event( `FOLD` )
            )->a( n = `class` v = `sapUiTinyMarginBegin`
        )->tag( `Text`
            )->a( n = `text`  v = client->_bind( legend )
            )->a( n = `class` v = `sapUiSmallMarginBegin` ).

    z2ui5_cl_cci_org_chart=>render(
        view        = box
        nodes       = client->_bind( t_node )
        selectedkey = client->_bind( selected )
        collapsed   = client->_bind( collapsed )
        height      = `560px`
        nodepress   = client->_event( val = `NODE`
                                      arg = `${$parameters>/key}` ) ).

    box->ele( `List`
        )->a( n = `headerText` v = client->_bind( detail_title )
        )->a( n = `items`      v = client->_bind( t_detail )
        )->a( n = `visible`    v = client->_bind( has_detail )
        )->a( n = `class`      v = `sapUiSmallMarginTop`

        )->tag( `DisplayListItem`
            )->a( n = `label` v = `{LABEL}`
            )->a( n = `value` v = `{VALUE}` ).

    client->view_display( view->stringify( ) ).

  ENDMETHOD.

  METHOD on_event.

    CASE client->get_event( ).
      WHEN `REFRESH`.
        org_load( ).
      WHEN `NODE`.
        selected = client->get_event_arg( ).
        detail_show( ).
      WHEN `FIND`.
        DATA(lv_key) = node_find( nodes = t_node
                             text  = search ).
        IF lv_key IS INITIAL.
          strip->set( val  = |Nothing found for "{ search }".|
                      type = `Warning` ).
        ELSE.
          strip->clear( ).
          selected = lv_key.
          detail_show( ).
        ENDIF.
      WHEN `OPEN`.
        CLEAR collapsed.
      WHEN `FOLD`.
        collapsed = groups_of( t_node ).
    ENDCASE.

  ENDMETHOD.

  METHOD source_get.

    " one source: what it reads - a system or the sample data - is said by
    " zcerp_cl_99_app_source at the start of the roundtrip
    IF source IS NOT BOUND.
      source = NEW zcerp_cl_99_org_source_live( ).
    ENDIF.
    result = source.

  ENDMETHOD.

  METHOD org_load.

    CLEAR: ms_org, t_node, t_detail, detail_title.
    has_detail = abap_false.
    strip->clear( ).

    TRY.
        source_get( )->org_read( IMPORTING companies  = ms_org-companies
                                           plants     = ms_org-plants
                                           locations  = ms_org-locations
                                           warehouses = ms_org-warehouses
                                           resources  = ms_org-resources
                                           messages   = DATA(lt_message) ).
        " every user of the system, not only those logged on to a resource
        source_get( )->users_read( IMPORTING users    = ms_org-users
                                             messages = DATA(lt_user_message) ).
        INSERT LINES OF lt_user_message INTO TABLE lt_message.
      CATCH cx_root INTO DATA(lx_error).
        lt_message = VALUE #( ( lx_error->get_text( ) ) ).
    ENDTRY.
    IF lt_message IS NOT INITIAL.
      strip->set_texts( val  = lt_message
                        type = `Error` ).
    ENDIF.

    t_node    = nodes_of( ms_org ).
    collapsed = groups_of( t_node ).
    legend = |{ lines( ms_org-companies ) } company codes, { lines( ms_org-plants ) } plants, | &&
             |{ lines( ms_org-locations ) } storage locations, { lines( ms_org-warehouses ) } EWM warehouses, | &&
             |{ lines( ms_org-resources ) } resources, { lines( ms_org-users ) } users. | &&
             `A click on a box shows it in detail.`.
    IF NOT line_exists( t_node[ key = selected ] ).
      CLEAR selected.
    ENDIF.
    detail_show( ).

  ENDMETHOD.

  METHOD detail_show.

    DATA(ls_node) = VALUE #( t_node[ key = selected ] OPTIONAL ).
    has_detail   = xsdbool( ls_node IS NOT INITIAL ).
    detail_title = |{ ls_node-title }: { ls_node-name }|.
    t_detail     = details_of( key = selected
                               org = ms_org ).

  ENDMETHOD.

  METHOD nodes_of.

    INSERT VALUE #( key      = c_root
                    name     = `Organization`
                    title    = `Group`
                    unit     = |{ lines( org-companies ) } company codes|
                    initials = `ORG`
                    color    = `#5b738b` ) INTO TABLE result.

    LOOP AT org-companies INTO DATA(ls_company).
      INSERT VALUE #( key      = |CC:{ ls_company-company }|
                      parent   = c_root
                      name     = ls_company-name
                      title    = |Company code { ls_company-company }|
                      unit     = |{ ls_company-city }, { ls_company-country } - { ls_company-currency }|
                      initials = `CC`
                      state    = z2ui5_cl_cci_org_chart=>cs_state-information ) INTO TABLE result.
    ENDLOOP.

    LOOP AT org-plants INTO DATA(ls_plant).
      INSERT VALUE #( key      = |PL:{ ls_plant-plant }|
                      parent   = COND #( WHEN line_exists( org-companies[ company = ls_plant-company ] )
                                         THEN |CC:{ ls_plant-company }|
                                         ELSE c_root )
                      name     = ls_plant-name
                      title    = |Plant { ls_plant-plant }|
                      unit     = condense( |{ ls_plant-city } { ls_plant-country }| )
                      initials = `PL`
                      state    = z2ui5_cl_cci_org_chart=>cs_state-success ) INTO TABLE result.
    ENDLOOP.

    LOOP AT org-locations INTO DATA(ls_location).
      INSERT VALUE #( key      = |SL:{ ls_location-plant }/{ ls_location-location }|
                      parent   = |PL:{ ls_location-plant }|
                      name     = COND #( WHEN ls_location-name IS NOT INITIAL
                                         THEN ls_location-name
                                         ELSE |Storage location { ls_location-location }| )
                      title    = |Storage location { ls_location-location }|
                      unit     = COND #( WHEN ls_location-warehouse IS NOT INITIAL
                                         THEN |EWM warehouse { ls_location-warehouse }|
                                         ELSE `Inventory management` )
                      initials = `SL` ) INTO TABLE result.
    ENDLOOP.

    LOOP AT org-warehouses INTO DATA(ls_warehouse).
      DATA(lt_managed) = VALUE string_table( FOR l IN org-locations WHERE ( warehouse = ls_warehouse-warehouse )
                                             ( l-location ) ).
      DATA(ls_first) = VALUE #( org-locations[ warehouse = ls_warehouse-warehouse ] OPTIONAL ).
      DATA(lv_resources) = REDUCE i( INIT n = 0
                                     FOR r IN org-resources WHERE ( warehouse = ls_warehouse-warehouse )
                                     NEXT n = n + 1 ).
      INSERT VALUE #( key      = |WH:{ ls_warehouse-warehouse }|
                      parent   = COND #( WHEN ls_first IS NOT INITIAL
                                         THEN |PL:{ ls_first-plant }|
                                         ELSE c_root )
                      name     = COND #( WHEN ls_warehouse-name IS NOT INITIAL
                                         THEN ls_warehouse-name
                                         ELSE |Warehouse { ls_warehouse-warehouse }| )
                      title    = |EWM warehouse { ls_warehouse-warehouse }|
                      unit     = |Storage locations { concat_lines_of( table = lt_managed
                                                                       sep   = `, ` ) } - { lv_resources } resources|
                      initials = `WM`
                      state    = z2ui5_cl_cci_org_chart=>cs_state-warning ) INTO TABLE result.
    ENDLOOP.

    " the resources by group - the groups in the order they come first
    LOOP AT org-resources INTO DATA(ls_resource).
      DATA(lv_group) = |RG:{ ls_resource-warehouse }/{ ls_resource-group }|.
      IF NOT line_exists( result[ key = lv_group ] ).
        DATA(lv_in_group) = 0.
        DATA(lv_logged_on) = 0.
        LOOP AT org-resources INTO DATA(ls_member) WHERE warehouse = ls_resource-warehouse AND group = ls_resource-group.
          lv_in_group = lv_in_group + 1.
          IF ls_member-user IS NOT INITIAL.
            lv_logged_on = lv_logged_on + 1.
          ENDIF.
        ENDLOOP.
        INSERT VALUE #( key      = lv_group
                        parent   = |WH:{ ls_resource-warehouse }|
                        name     = COND #( WHEN ls_resource-group IS NOT INITIAL
                                           THEN |Resource group { ls_resource-group }|
                                           ELSE `Without resource group` )
                        title    = |{ lv_in_group } resources|
                        unit     = |{ lv_logged_on } logged on|
                        initials = `RG` ) INTO TABLE result.
      ENDIF.
      INSERT VALUE #( key      = |RS:{ ls_resource-warehouse }/{ ls_resource-resource }|
                      parent   = lv_group
                      name     = COND #( WHEN ls_resource-user IS INITIAL
                                         THEN `not logged on`
                                         WHEN line_exists( org-users[ user = ls_resource-user ] )
                                              AND org-users[ user = ls_resource-user ]-name IS NOT INITIAL
                                         THEN org-users[ user = ls_resource-user ]-name
                                         ELSE ls_resource-user )
                      title    = |{ ls_resource-resource } - { type_text( ls_resource-type ) }|
                      unit     = COND #( WHEN ls_resource-user IS NOT INITIAL
                                              AND line_exists( org-users[ user = ls_resource-user ] )
                                         THEN |{ ls_resource-user } - Queue { ls_resource-queue }|
                                         ELSE |Queue { ls_resource-queue }| )
                      initials = COND #( WHEN ls_resource-user IS INITIAL THEN `-` )
                      state    = COND #( WHEN ls_resource-user IS NOT INITIAL
                                         THEN z2ui5_cl_cci_org_chart=>cs_state-success )
                      vacant   = xsdbool( ls_resource-user IS INITIAL ) ) INTO TABLE result.
    ENDLOOP.

    " the users of the system logged on to no resource
    DATA(lt_free) = VALUE zcerp_if_99_org_source=>ty_t_user( FOR u IN org-users
                                                             WHERE ( user IS NOT INITIAL )
                                                             ( u ) ).
    LOOP AT org-resources INTO DATA(ls_used) WHERE user IS NOT INITIAL.
      DELETE lt_free WHERE user = ls_used-user.
    ENDLOOP.
    IF lt_free IS INITIAL.
      RETURN.
    ENDIF.
    INSERT VALUE #( key      = c_users
                    parent   = c_root
                    name     = `Users without resource`
                    title    = |{ lines( lt_free ) } users|
                    unit     = |of { lines( org-users ) } in the system|
                    initials = `US` ) INTO TABLE result.
    LOOP AT lt_free INTO DATA(ls_free).
      INSERT VALUE #( key      = |US:{ ls_free-user }|
                      parent   = c_users
                      name     = COND #( WHEN ls_free-name IS NOT INITIAL THEN ls_free-name ELSE ls_free-user )
                      title    = |User { ls_free-user }|
                      unit     = `logged on to no resource`
                      state    = z2ui5_cl_cci_org_chart=>cs_state-information ) INTO TABLE result.
    ENDLOOP.

  ENDMETHOD.

  METHOD groups_of.

    DATA lt_key TYPE string_table.

    LOOP AT nodes INTO DATA(ls_node) WHERE key CP `RG:*` OR key = c_users.
      INSERT ls_node-key INTO TABLE lt_key.
    ENDLOOP.
    result = concat_lines_of( table = lt_key
                              sep   = `,` ).

  ENDMETHOD.

  METHOD node_find.

    DATA(lv_text) = to_upper( condense( text ) ).
    IF lv_text IS INITIAL.
      RETURN.
    ENDIF.

    LOOP AT nodes INTO DATA(ls_node).
      IF to_upper( |{ ls_node-key } { ls_node-name } { ls_node-title } { ls_node-unit }| ) CS lv_text.
        result = ls_node-key.
        RETURN.
      ENDIF.
    ENDLOOP.

  ENDMETHOD.

  METHOD details_of.

    DATA(lv_kind) = substring( val = key
                               len = nmin( val1 = 3
                                           val2 = strlen( key ) ) ).
    DATA(lv_id) = COND string( WHEN strlen( key ) > 3 THEN substring( val = key
                                                                     off = 3 ) ).
    SPLIT lv_id AT `/` INTO DATA(lv_first) DATA(lv_second).

    CASE lv_kind.
      WHEN `CC:`.
        DATA(ls_company) = VALUE #( org-companies[ company = lv_first ] OPTIONAL ).
        DATA(lt_plant) = VALUE string_table( FOR p IN org-plants WHERE ( company = lv_first ) ( |{ p-plant } { p-name }| ) ).
        result = VALUE #( ( label = `Company code` value = ls_company-company )
                          ( label = `Name`         value = ls_company-name )
                          ( label = `City`         value = |{ ls_company-city }, { ls_company-country }| )
                          ( label = `Currency`     value = ls_company-currency )
                          ( label = `Plants`       value = concat_lines_of( table = lt_plant
                                                                            sep   = `; ` ) ) ).
      WHEN `PL:`.
        DATA(ls_plant) = VALUE #( org-plants[ plant = lv_first ] OPTIONAL ).
        DATA(lt_location) = VALUE string_table( FOR l IN org-locations WHERE ( plant = lv_first ) ( |{ l-location } { l-name }| ) ).
        result = VALUE #( ( label = `Plant`             value = ls_plant-plant )
                          ( label = `Name`              value = ls_plant-name )
                          ( label = `Address`           value = |{ ls_plant-street }, { ls_plant-city } { ls_plant-country }| )
                          ( label = `Company code`      value = ls_plant-company )
                          ( label = `Storage locations` value = concat_lines_of( table = lt_location
                                                                                 sep   = `; ` ) ) ).
      WHEN `SL:`.
        DATA(ls_location) = VALUE #( org-locations[ plant = lv_first location = lv_second ] OPTIONAL ).
        result = VALUE #( ( label = `Plant`            value = ls_location-plant )
                          ( label = `Storage location` value = ls_location-location )
                          ( label = `Name`             value = ls_location-name )
                          ( label = `Managed`          value = COND #( WHEN ls_location-warehouse IS NOT INITIAL
                                                                       THEN |in EWM, warehouse { ls_location-warehouse }|
                                                                       ELSE `in inventory management only` ) ) ).
      WHEN `WH:`.
        DATA(ls_warehouse) = VALUE #( org-warehouses[ warehouse = lv_first ] OPTIONAL ).
        DATA(lt_managed) = VALUE string_table( FOR m IN org-locations WHERE ( warehouse = lv_first )
                                               ( |{ m-plant }/{ m-location }| ) ).
        DATA(lv_all) = 0.
        DATA(lv_on) = 0.
        LOOP AT org-resources INTO DATA(ls_resource) WHERE warehouse = lv_first.
          lv_all = lv_all + 1.
          IF ls_resource-user IS NOT INITIAL.
            lv_on = lv_on + 1.
          ENDIF.
        ENDLOOP.
        result = VALUE #( ( label = `Warehouse number`         value = ls_warehouse-warehouse )
                          ( label = `Description`              value = ls_warehouse-name )
                          ( label = `Plant / storage location` value = concat_lines_of( table = lt_managed
                                                                                        sep   = `; ` ) )
                          ( label = `Resources`                value = |{ lv_all }, { lv_on } of them logged on| ) ).
      WHEN `RG:`.
        DATA(lt_member) = VALUE string_table( FOR g IN org-resources WHERE ( warehouse = lv_first AND group = lv_second )
                                              ( COND #( WHEN g-user IS NOT INITIAL THEN |{ g-resource } ({ g-user })| ELSE g-resource ) ) ).
        result = VALUE #( ( label = `Warehouse`      value = lv_first )
                          ( label = `Resource group` value = lv_second )
                          ( label = `Resources`      value = concat_lines_of( table = lt_member
                                                                              sep   = `, ` ) ) ).
      WHEN `RS:`.
        DATA(ls_one) = VALUE #( org-resources[ warehouse = lv_first resource = lv_second ] OPTIONAL ).
        result = VALUE #( ( label = `Resource`       value = ls_one-resource )
                          ( label = `Type`           value = type_text( ls_one-type ) )
                          ( label = `Resource group` value = ls_one-group )
                          ( label = `Queue`          value = ls_one-queue )
                          ( label = `User`           value = COND #( WHEN ls_one-user IS INITIAL
                                                                     THEN `not logged on`
                                                                     WHEN line_exists( org-users[ user = ls_one-user ] )
                                                                     THEN |{ ls_one-user } ({ org-users[ user = ls_one-user ]-name })|
                                                                     ELSE ls_one-user ) ) ).
      WHEN `US:`.
        DATA(ls_user) = VALUE #( org-users[ user = lv_first ] OPTIONAL ).
        result = VALUE #( ( label = `User`     value = ls_user-user )
                          ( label = `Name`     value = ls_user-name )
                          ( label = `Resource` value = `logged on to no resource` ) ).
      WHEN OTHERS.
        IF key = c_users.
          DATA(lt_users) = VALUE string_table( FOR n IN nodes_of( org ) WHERE ( parent = c_users ) ( n-name ) ).
          result = VALUE #( ( label = `Users without resource` value = concat_lines_of( table = lt_users
                                                                                        sep   = `, ` ) ) ).
        ELSEIF key = c_root.
          result = VALUE #( ( label = `Company codes`     value = |{ lines( org-companies ) }| )
                            ( label = `Plants`            value = |{ lines( org-plants ) }| )
                            ( label = `Storage locations` value = |{ lines( org-locations ) }| )
                            ( label = `EWM warehouses`    value = |{ lines( org-warehouses ) }| )
                            ( label = `Resources`         value = |{ lines( org-resources ) }| )
                            ( label = `Users`             value = |{ lines( org-users ) }| ) ).
        ENDIF.
    ENDCASE.

  ENDMETHOD.

  METHOD type_text.

    result = SWITCH #( type
                       WHEN `FORK` THEN `Forklift`
                       WHEN `HAND` THEN `Handheld`
                       ELSE type ).

  ENDMETHOD.

ENDCLASS.
