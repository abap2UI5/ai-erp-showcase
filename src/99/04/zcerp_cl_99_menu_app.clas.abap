"! <p class="shorttext synchronized" lang="en">Start page menu - the app</p>
"!
"! Start with: <em>?app_start=zcerp_cl_99_menu_app</em>
"! (with <em>&source=demo</em> for the menus and roles of the sample data)
"!
"! The menu of the start page per user or per role: every module and every
"! app of the catalogue (zcerp_cl_99_app_catalog) in one list - shown or
"! hidden, favourite or not, and a position. A favourite stands first on
"! the page of its module, under "Favorites"; a hidden module or app is not
"! shown on the start page (zcerp_cl_99_app_start) and the page of its
"! module (zcerp_cl_99_app_module). "View start page" opens the start
"! page as the user (or as a user with the role) would see it. Resetting a
"! menu deletes it, after a question. "Changes" shows what a save would
"! change, before it is saved: the menu as saved and as edited, one line per
"! module or app that differs from the catalogue, side by side
"! (z2ui5_cl_cci_diff_view). The screen and the code are English.
"!
"! The data come from a <em>zcerp_if_99_menu_source</em>:
"! zcerp_cl_99_menu_source_live, table zcerp_99_menu. With
"! <em>source=demo</em> the mock of business-api keeps the menus, starting
"! with those of the sample data (zcerp_cl_99_app, the common entry, in every
"! roundtrip).
CLASS zcerp_cl_99_menu_app DEFINITION
  INHERITING FROM zcerp_cl_99_app
  PUBLIC
  FINAL
  CREATE PUBLIC.

  PUBLIC SECTION.

    " ONLY bound data here - PUBLIC attributes are serialized every roundtrip
    TYPES:
      BEGIN OF ty_s_row,
        item        TYPE string,
        module      TYPE string,
        title       TYPE string,
        description TYPE string,
        icon        TYPE string,
        kind        TYPE string,
        is_app      TYPE abap_bool,
        visible     TYPE abap_bool,
        favorite    TYPE abap_bool,
        position    TYPE string,
      END OF ty_s_row.
    TYPES ty_t_row TYPE STANDARD TABLE OF ty_s_row WITH EMPTY KEY.

    DATA scope        TYPE string VALUE `R`.
    DATA scope_id     TYPE string.
    DATA t_option     TYPE zcerp_if_99_menu_source=>ty_t_option.
    DATA t_row        TYPE ty_t_row.
    DATA table_title  TYPE string.
    " the menu as saved and as edited, as text - shown while has_changes
    DATA saved_text   TYPE string.
    DATA edited_text  TYPE string.
    DATA has_changes  TYPE abap_bool.

    "! The key of an app in a menu: its id (the class, with the start
    "! parameters of the scanner app), or MODULE/title while it is planned
    CLASS-METHODS item_of
      IMPORTING
        app           TYPE zcerp_cl_99_app_catalog=>ty_s_app
      RETURNING
        VALUE(result) TYPE string.

    "! Every module and app of the catalogue with what the menu of one user
    "! or role says about it
    CLASS-METHODS rows_of
      IMPORTING
        entries       TYPE zcerp_if_99_menu_source=>ty_t_entry
        scope         TYPE string
        scope_id      TYPE string
      RETURNING
        VALUE(result) TYPE ty_t_row.

    "! A menu as text, to compare: one line per module or app that differs
    "! from the catalogue - hidden, favourite, position - in the order of the
    "! catalogue
    CLASS-METHODS menu_text
      IMPORTING
        rows          TYPE ty_t_row
      RETURNING
        VALUE(result) TYPE string.

    "! The entries of the menu: the rows that differ from the catalogue
    "! @parameter invalid | the rows whose position is no whole number
    CLASS-METHODS entries_of
      IMPORTING
        rows    TYPE ty_t_row
      EXPORTING
        entries TYPE zcerp_if_99_menu_source=>ty_t_entry
        invalid TYPE string_table.

  PROTECTED SECTION.
    METHODS app_main REDEFINITION.

    DATA client      TYPE REF TO z2ui5_if_client.
    DATA source      TYPE REF TO zcerp_if_99_menu_source.
    DATA mt_entry    TYPE zcerp_if_99_menu_source=>ty_t_entry.

    METHODS view_display.
    METHODS on_event.
    METHODS options_load.
    METHODS menu_load.
    METHODS menu_save.
    METHODS menu_reset.
    METHODS preview.
    METHODS changes_show.

  PRIVATE SECTION.
ENDCLASS.


CLASS zcerp_cl_99_menu_app IMPLEMENTATION.

  METHOD app_main.

    me->client = client.

    IF client->check_on_init( ).
      source = NEW zcerp_cl_99_menu_source_live( ).
      " the role of the logged-on user first: what most users get
      source->roles_read( EXPORTING user  = source->user_get( )
                          IMPORTING roles = DATA(lt_role) ).
      scope_id = VALUE #( lt_role[ 1 ]-key OPTIONAL ).
      options_load( ).
      menu_load( ).
      view_display( ).
    ELSEIF client->check_on_event( z2ui5_cl_utk_pop_confirm=>cs_event-confirmed ).
      menu_reset( ).
      view_display( ).
    ELSEIF client->check_on_navigated( ).
      " back from the question or the preview
      view_display( ).
    ELSEIF client->check_on_event( ).
      on_event( ).
    ENDIF.

  ENDMETHOD.

  METHOD view_display.

    DATA(view) = z2ui5_cl_ui5_view_builder=>factory( ).

    DATA(root) = view->ele( n = `View` ns = `mvc`
        )->a( n = `xmlns`        v = `sap.m`
        )->a( n = `xmlns:mvc`    v = `sap.ui.core.mvc`
        )->a( n = `xmlns:core`   v = `sap.ui.core` ).

    z2ui5_cl_cci=>xmlns( root ).

    DATA(page) = root->a( n = `displayBlock` v = `true`
        )->a( n = `height`       v = `100%`

        )->ele( `Page`
            )->a( n = `class` v = `erpPage erpWork` ).
    zcerp_cl_99_showcase=>toolbar( page = page title = `AI ERP Showcase` icon = `sap-icon://factory`
        back = COND #( WHEN client->check_app_prev_stack( ) = abap_true THEN client->_event_nav_app_leave( ) ) ).

    DATA(box) = zcerp_cl_99_showcase=>workspace( page = page app = `ZCERP_CL_99_MENU_APP`
        title = `User menu` ).

    box->ele( `HBox`
        )->a( n = `alignItems` v = `End`
        )->a( n = `wrap`       v = `Wrap`

        )->ele( `VBox`
            )->a( n = `class` v = `sapUiSmallMarginEnd`
            )->tag( `Label`
                )->a( n = `text` v = `Menu for`
            )->ele( `SegmentedButton`
                )->a( n = `selectedKey`     v = client->_bind( scope )
                )->a( n = `width`           v = `14rem`
                )->a( n = `selectionChange` v = client->_event( `SCOPE` )
                )->ele( `items`
                    )->tag( `SegmentedButtonItem`
                        )->a( n = `key`  v = `R`
                        )->a( n = `text` v = `Role`
                    )->tag( `SegmentedButtonItem`
                        )->a( n = `key`  v = `U`
                        )->a( n = `text` v = `User`
                )->end(
            )->end(
        )->end(

        )->ele( `VBox`
            )->a( n = `class` v = `sapUiSmallMarginEnd`
            )->tag( `Label`
                )->a( n = `text`     v = `Role or user`
                )->a( n = `labelFor` v = `scope_id`
            )->ele( `ComboBox`
                )->a( n = `id`                 v = `scope_id`
                )->a( n = `value`              v = client->_bind( scope_id )
                )->a( n = `items`              v = client->_bind( t_option )
                )->a( n = `showSecondaryValues` v = `true`
                )->a( n = `width`              v = `18rem`
                )->a( n = `change`             v = client->_event( `LOAD` )
                )->tag( n = `ListItem` ns = `core`
                    )->a( n = `key`            v = `{KEY}`
                    )->a( n = `text`           v = `{KEY}`
                    )->a( n = `additionalText` v = `{TEXT}`
            )->end(
        )->end(

        )->tag( `Button`
            )->a( n = `text`  v = `Save`
            )->a( n = `icon`  v = `sap-icon://save`
            )->a( n = `type`  v = `Emphasized`
            )->a( n = `press` v = client->_event( `SAVE` )
        )->tag( `Button`
            )->a( n = `text`  v = `Changes`
            )->a( n = `icon`  v = `sap-icon://compare`
            )->a( n = `press` v = client->_event( `CHANGES` )
            )->a( n = `class` v = `sapUiTinyMarginBegin`
        )->tag( `Button`
            )->a( n = `text`  v = `Reset`
            )->a( n = `icon`  v = `sap-icon://reset`
            )->a( n = `press` v = client->_event( `RESET` )
            )->a( n = `class` v = `sapUiTinyMarginBegin`
        )->tag( `Button`
            )->a( n = `text`  v = `View start page`
            )->a( n = `icon`  v = `sap-icon://show`
            )->a( n = `press` v = client->_event( `PREVIEW` )
            )->a( n = `class` v = `sapUiTinyMarginBegin` ).

    strip->set_output( client      = client
                       view        = box
                       style_class = `sapUiSmallMarginTop` ).

    DATA(changes) = box->ele( `Panel`
        )->a( n = `headerText` v = `Changes before saving`
        )->a( n = `visible`    v = client->_bind( has_changes )
        )->a( n = `class`      v = `sapUiSmallMarginTop` ).
    z2ui5_cl_cci_diff_view=>render( view     = changes
                                    oldvalue = client->_bind( saved_text )
                                    newvalue = client->_bind( edited_text )
                                    oldname  = `Saved`
                                    newname  = `Edited`
                                    context  = `-1` ).

    box->ele( `Table`
        )->a( n = `items`      v = client->_bind( t_row )
        )->a( n = `headerText` v = client->_bind( table_title )
        )->a( n = `growing`    v = `true`
        )->a( n = `growingThreshold` v = `40`
        )->a( n = `class`      v = `sapUiSmallMarginTop`

        )->ele( `columns`
            )->ele( `Column`
                )->a( n = `width` v = `6rem`

                )->tag( `Text`
                    )->a( n = `text` v = `Module`
            )->end(
            )->ele( `Column`
                )->tag( `Text`
                    )->a( n = `text` v = `Module or app`
            )->end(
            )->ele( `Column`
                )->a( n = `width`  v = `7rem`
                )->a( n = `hAlign` v = `Center`

                )->tag( `Text`
                    )->a( n = `text` v = `Visible`
            )->end(
            )->ele( `Column`
                )->a( n = `width`  v = `6rem`
                )->a( n = `hAlign` v = `Center`

                )->tag( `Text`
                    )->a( n = `text` v = `Favorite`
            )->end(
            )->ele( `Column`
                )->a( n = `width` v = `6rem`

                )->tag( `Text`
                    )->a( n = `text` v = `Position`
            )->end(
        )->end(

        )->ele( `items`
            )->ele( `ColumnListItem`
                )->ele( `cells`
                    )->tag( `ObjectStatus`
                        )->a( n = `text`  v = `{MODULE}`
                        )->a( n = `icon`  v = `{ICON}`
                    )->tag( `ObjectIdentifier`
                        )->a( n = `title` v = `{TITLE}`
                        )->a( n = `text`  v = `{KIND}`
                    )->tag( `Switch`
                        )->a( n = `state`    v = `{VISIBLE}`
                        )->a( n = `customTextOn`  v = `Yes`
                        )->a( n = `customTextOff` v = `No`
                    )->tag( `CheckBox`
                        )->a( n = `selected` v = `{FAVORITE}`
                        )->a( n = `enabled`  v = `{IS_APP}`
                    )->tag( `Input`
                        )->a( n = `value`       v = `{POSITION}`
                        )->a( n = `type`        v = `Number`
                        )->a( n = `enabled`     v = `{IS_APP}`
                        )->a( n = `placeholder` v = `-` ).

    client->view_display( view->stringify( ) ).

  ENDMETHOD.

  METHOD on_event.

    CASE client->get_event( ).
      WHEN `SCOPE`.
        CLEAR scope_id.
        options_load( ).
        scope_id = VALUE #( t_option[ 1 ]-key OPTIONAL ).
        menu_load( ).
        view_display( ).
      WHEN `LOAD`.
        menu_load( ).
        view_display( ).
      WHEN `SAVE`.
        menu_save( ).
        view_display( ).
      WHEN `CHANGES`.
        changes_show( ).
        view_display( ).
      WHEN `RESET`.
        client->nav_app_call( z2ui5_cl_utk_pop_confirm=>factory(
                                  i_question_text       = |Delete the menu of { scope_id }? | &&
                                                          `Then the whole catalogue applies again.`
                                  i_title               = `Confirmation`
                                  i_button_text_confirm = `Delete`
                                  i_button_text_cancel  = `Cancel` ) ).
      WHEN `PREVIEW`.
        preview( ).
    ENDCASE.

  ENDMETHOD.

  METHOD options_load.

    CLEAR t_option.
    IF scope = zcerp_if_99_menu_source=>cs_scope-user.
      source->users_read( IMPORTING users    = t_option
                                    messages = DATA(lt_message) ).
    ELSE.
      " the roles of the logged-on user and every role that has a menu
      source->roles_read( EXPORTING user     = source->user_get( )
                          IMPORTING roles    = t_option
                                    messages = lt_message ).
      source->entries_read( IMPORTING entries = DATA(lt_entry) ).
      LOOP AT lt_entry INTO DATA(ls_entry) WHERE scope = zcerp_if_99_menu_source=>cs_scope-role.
        IF NOT line_exists( t_option[ key = ls_entry-scope_id ] ).
          INSERT VALUE #( key = ls_entry-scope_id ) INTO TABLE t_option.
        ENDIF.
      ENDLOOP.
    ENDIF.
    IF lt_message IS NOT INITIAL.
      strip->set_texts( val  = lt_message
                        type = `Warning` ).
    ENDIF.

  ENDMETHOD.

  METHOD menu_load.

    scope_id = to_upper( condense( scope_id ) ).
    TRY.
        source->entries_read( IMPORTING entries  = mt_entry
                                        messages = DATA(lt_message) ).
      CATCH cx_root INTO DATA(lx_error).
        lt_message = VALUE #( ( lx_error->get_text( ) ) ).
    ENDTRY.
    t_row = rows_of( entries  = mt_entry
                     scope    = scope
                     scope_id = scope_id ).
    CLEAR: has_changes, saved_text, edited_text.

    DATA(lv_own) = 0.
    LOOP AT mt_entry TRANSPORTING NO FIELDS WHERE scope = scope AND scope_id = scope_id.
      lv_own = lv_own + 1.
    ENDLOOP.
    table_title = |{ COND #( WHEN scope = zcerp_if_99_menu_source=>cs_scope-user THEN `User` ELSE `Role` ) } | &&
                  |{ scope_id } - { lv_own } entries, otherwise the catalogue|.
    IF lt_message IS NOT INITIAL.
      strip->set_texts( val  = lt_message
                        type = `Warning` ).
    ELSE.
      strip->clear( ).
    ENDIF.

  ENDMETHOD.

  METHOD menu_save.

    entries_of( EXPORTING rows    = t_row
                IMPORTING entries = DATA(lt_entry)
                          invalid = DATA(lt_invalid) ).
    IF lt_invalid IS NOT INITIAL.
      strip->set( val  = |No whole number as position: { concat_lines_of( table = lt_invalid
                                                                          sep   = `, ` ) }.|
                  type = `Error` ).
      RETURN.
    ENDIF.

    TRY.
        source->entries_save( EXPORTING scope    = scope
                                        scope_id = scope_id
                                        entries  = lt_entry
                              IMPORTING messages = DATA(lt_message)
                                        error    = DATA(lv_error) ).
      CATCH cx_root INTO DATA(lx_error).
        lv_error = abap_true.
        lt_message = VALUE #( ( lx_error->get_text( ) ) ).
    ENDTRY.
    IF lv_error = abap_false.
      menu_load( ).
    ENDIF.
    strip->set_texts( val  = lt_message
                      type = COND string( WHEN lv_error = abap_true THEN `Error` ELSE `Success` ) ).

  ENDMETHOD.

  METHOD menu_reset.

    TRY.
        source->entries_save( EXPORTING scope    = scope
                                        scope_id = scope_id
                                        entries  = VALUE #( )
                              IMPORTING messages = DATA(lt_message)
                                        error    = DATA(lv_error) ).
      CATCH cx_root INTO DATA(lx_error).
        lv_error = abap_true.
        lt_message = VALUE #( ( lx_error->get_text( ) ) ).
    ENDTRY.
    menu_load( ).
    strip->set( val  = COND string( WHEN lv_error = abap_true
                                    THEN concat_lines_of( table = lt_message sep = ` ` )
                                    ELSE |Menu of { scope_id } deleted.| )
                type = COND string( WHEN lv_error = abap_true THEN `Error` ELSE `Success` ) ).

  ENDMETHOD.

  METHOD preview.

    DATA lt_menu TYPE zcerp_if_99_menu_source=>ty_t_entry.

    IF scope = zcerp_if_99_menu_source=>cs_scope-user.
      source->menu_of_user( EXPORTING user    = scope_id
                            IMPORTING entries = lt_menu ).
    ELSE.
      " a user who has the role and no menu of his own
      lt_menu = zcerp_cl_99_menu_source_live=>merge( entries = mt_entry
                                                     user    = ``
                                                     roles   = VALUE #( ( key = scope_id ) ) ).
    ENDIF.

    DATA(lo_start) = NEW zcerp_cl_99_app_start( ).
    lo_start->menu_set( lt_menu ).
    client->nav_app_call( lo_start ).

  ENDMETHOD.

  METHOD changes_show.

    " each line ends with a newline - the last one as well, as in a file
    saved_text  = menu_text( rows_of( entries  = mt_entry
                                      scope    = scope
                                      scope_id = scope_id ) ) && cl_abap_char_utilities=>newline.
    edited_text = menu_text( t_row ) && cl_abap_char_utilities=>newline.
    has_changes = xsdbool( saved_text <> edited_text ).
    IF has_changes = abap_false.
      strip->set( `No changes to save.` ).
    ELSE.
      strip->clear( ).
    ENDIF.

  ENDMETHOD.

  METHOD menu_text.

    DATA lt_line TYPE string_table.

    LOOP AT rows INTO DATA(ls_row).
      DATA(lt_what) = VALUE string_table( ).
      IF ls_row-visible = abap_false.
        INSERT `hidden` INTO TABLE lt_what.
      ENDIF.
      IF ls_row-is_app = abap_true AND ls_row-favorite = abap_true.
        INSERT `favorite` INTO TABLE lt_what.
      ENDIF.
      DATA(lv_position) = condense( ls_row-position ).
      IF ls_row-is_app = abap_true AND lv_position IS NOT INITIAL.
        INSERT |position { lv_position }| INTO TABLE lt_what.
      ENDIF.
      IF lt_what IS NOT INITIAL.
        INSERT |{ ls_row-module } - { ls_row-title }: { concat_lines_of( table = lt_what
                                                                         sep   = `, ` ) }| INTO TABLE lt_line.
      ENDIF.
    ENDLOOP.

    result = concat_lines_of( table = lt_line
                              sep   = cl_abap_char_utilities=>newline ).

  ENDMETHOD.

  METHOD item_of.

    " the scanner app is listed once per area or process: its id says which
    result = COND #( WHEN app-id IS NOT INITIAL
                     THEN to_upper( app-id )
                     WHEN app-class IS NOT INITIAL
                     THEN to_upper( app-class )
                     ELSE |{ app-module }/{ app-title }| ).

  ENDMETHOD.

  METHOD rows_of.

    LOOP AT zcerp_cl_99_app_catalog=>modules( ) INTO DATA(ls_module).
      DATA(ls_entry) = VALUE #( entries[ scope = scope scope_id = scope_id item = ls_module-key ] OPTIONAL ).
      INSERT VALUE #( item        = ls_module-key
                      module      = ls_module-title
                      title       = ls_module-description
                      icon        = ls_module-icon
                      kind        = `Module`
                      is_app      = abap_false
                      visible     = xsdbool( ls_entry-hidden = abap_false ) ) INTO TABLE result.
      LOOP AT zcerp_cl_99_app_catalog=>apps( ls_module-key ) INTO DATA(ls_app).
        DATA(lv_item) = item_of( ls_app ).
        ls_entry = VALUE #( entries[ scope = scope scope_id = scope_id item = lv_item ] OPTIONAL ).
        INSERT VALUE #( item        = lv_item
                        module      = ls_module-title
                        title       = ls_app-title
                        description = ls_app-description
                        icon        = ls_app-icon
                        kind        = COND #( WHEN ls_app-class IS NOT INITIAL
                                              THEN |App - { ls_app-topic }|
                                              ELSE |App, planned - { ls_app-topic }| )
                        is_app      = abap_true
                        visible     = xsdbool( ls_entry-hidden = abap_false )
                        favorite    = ls_entry-favorite
                        position    = COND #( WHEN ls_entry-position > 0 THEN |{ ls_entry-position }| ) ) INTO TABLE result.
      ENDLOOP.
    ENDLOOP.

  ENDMETHOD.

  METHOD entries_of.

    CLEAR: entries, invalid.

    LOOP AT rows INTO DATA(ls_row).
      DATA(lv_position) = condense( ls_row-position ).
      IF lv_position IS NOT INITIAL AND lv_position CN `0123456789`.
        INSERT ls_row-title INTO TABLE invalid.
        CONTINUE.
      ENDIF.
      DATA(ls_entry) = VALUE zcerp_if_99_menu_source=>ty_s_entry(
          item     = ls_row-item
          hidden   = xsdbool( ls_row-visible = abap_false )
          favorite = xsdbool( ls_row-is_app = abap_true AND ls_row-favorite = abap_true )
          position = COND #( WHEN ls_row-is_app = abap_true AND lv_position IS NOT INITIAL
                             THEN CONV i( lv_position ) ) ).
      IF ls_entry-hidden = abap_true OR ls_entry-favorite = abap_true OR ls_entry-position > 0.
        INSERT ls_entry INTO TABLE entries.
      ENDIF.
    ENDLOOP.

  ENDMETHOD.

ENDCLASS.
