"! <p class="shorttext synchronized" lang="en">Vertical lifts - trays and compartments</p>
"!
"! Start with: <em>?app_start=zcerp_cl_ewm_lift_tray_app</em>
"! (with <em>&source=demo</em> for the sample warehouse, without a system;
"! <em>&warehouse=...</em> and <em>&storage_type=...</em> to load at once)
"!
"! How the trays of the vertical lifts are laid out:
"! <ul>
"! <li>A tray is a grid of 12 x 4 cells. Its compartments are dragged and
"! resized on the grid; a tap selects one, then the product it holds and
"! whether it is locked are set below. A locked compartment stays where it is
"! when a template is applied.</li>
"! <li>The height of the tray in mm - what the lift needs to know to store it,
"! and what the choice of a tray for new goods asks for.</li>
"! <li>Templates: a layout of compartments to apply to a tray, and the layout
"! of a tray saved as a template.</li>
"! <li>A tray for new goods: product, quantity and the height of the goods -
"! every tray of the lifts is rated, those that fit first, of them the one
"! that gives the least height away.</li>
"! </ul>
"! The trays, their compartments and the templates come from a
"! <em>zcerp_if_ewm_lift_source</em>: zcerp_cl_ewm_lift_source_live. With
"! <em>source=demo</em> business-api answers with its mock - the vertical lifts
"! 0030 of the sample warehouse W100. What is calculated is
"! zcerp_cl_ewm_lift_model. The screen and the code are English.
CLASS zcerp_cl_ewm_lift_tray_app DEFINITION
  INHERITING FROM zcerp_cl_99_app
  PUBLIC
  FINAL
  CREATE PUBLIC.

  PUBLIC SECTION.

    TYPES:
      BEGIN OF ty_s_key,
        key  TYPE string,
        text TYPE string,
      END OF ty_s_key.
    TYPES ty_t_key TYPE STANDARD TABLE OF ty_s_key WITH EMPTY KEY.

    " One compartment of the tray, as the list shows it
    TYPES:
      BEGIN OF ty_s_row,
        id       TYPE string,
        product  TYPE string,
        stock    TYPE string,
        place    TYPE string,
        locked   TYPE abap_bool,
        state    TYPE string,
        state_text TYPE string,
      END OF ty_s_row.
    TYPES ty_t_row TYPE STANDARD TABLE OF ty_s_row WITH EMPTY KEY.

    " One tray rated for new goods, as the list shows it
    TYPES:
      BEGIN OF ty_s_fit,
        bin         TYPE string,
        lift        TYPE string,
        height      TYPE string,
        free        TYPE i,
        weight_left TYPE string,
        reason      TYPE string,
        state       TYPE string,
      END OF ty_s_fit.
    TYPES ty_t_fit TYPE STANDARD TABLE OF ty_s_fit WITH EMPTY KEY.

    " ONLY bound data here - PUBLIC attributes are serialized every roundtrip
    DATA warehouse     TYPE string.
    DATA storage_type  TYPE string.
    DATA has_trays     TYPE abap_bool.
    DATA lifts_title   TYPE string.
    DATA t_tray        TYPE ty_t_key.
    DATA tray          TYPE string.
    DATA tray_text     TYPE string.
    DATA height        TYPE string.
    DATA t_template    TYPE ty_t_key.
    DATA template      TYPE string.
    DATA template_name TYPE string.
    DATA t_grid        TYPE z2ui5_cl_cci_gridstack=>ty_t_item.
    DATA t_row         TYPE ty_t_row.
    " the compartment tapped
    DATA selected      TYPE string.
    DATA has_selected  TYPE abap_bool.
    DATA sel_product   TYPE string.
    DATA sel_locked    TYPE abap_bool.
    " a tray for new goods
    DATA fit_product   TYPE string.
    DATA fit_quantity  TYPE string.
    DATA fit_height    TYPE string.
    DATA fit_text      TYPE string.
    DATA t_fit         TYPE ty_t_fit.

    "! The quantity typed - initial or not a number: none
    CLASS-METHODS quantity_of
      IMPORTING
        text          TYPE string
      EXPORTING
        quantity      TYPE zcerp_if_ewm_lift_source=>ty_amount
        valid         TYPE abap_bool.

    "! The compartments of a tray as items of the grid
    CLASS-METHODS grid_items
      IMPORTING
        bin           TYPE string
        compartments  TYPE zcerp_if_ewm_lift_source=>ty_t_compartment
        stock         TYPE zcerp_if_ewm_lift_source=>ty_t_stock
        selected      TYPE string OPTIONAL
      RETURNING
        VALUE(result) TYPE z2ui5_cl_cci_gridstack=>ty_t_item.

    "! The compartments of a tray where the grid has them: the position and the
    "! size from the items, what each holds and whether it is locked as before
    CLASS-METHODS grid_apply
      IMPORTING
        bin           TYPE string
        items         TYPE z2ui5_cl_cci_gridstack=>ty_t_item
        compartments  TYPE zcerp_if_ewm_lift_source=>ty_t_compartment
      RETURNING
        VALUE(result) TYPE zcerp_if_ewm_lift_source=>ty_t_compartment.

    "! The first name A01 ... D12 no compartment of the tray has
    CLASS-METHODS id_next
      IMPORTING
        bin           TYPE string
        compartments  TYPE zcerp_if_ewm_lift_source=>ty_t_compartment
      RETURNING
        VALUE(result) TYPE string.

    "! A free place of the given size on the tray - initial: none
    CLASS-METHODS place_free
      IMPORTING
        bin          TYPE string
        compartments TYPE zcerp_if_ewm_lift_source=>ty_t_compartment
        width        TYPE i
        depth        TYPE i
      EXPORTING
        x            TYPE i
        y            TYPE i
        found        TYPE abap_bool.

  PROTECTED SECTION.
    METHODS app_main REDEFINITION.
    DATA client      TYPE REF TO z2ui5_if_client.
    DATA mo_source   TYPE REF TO zcerp_if_ewm_lift_source.
    DATA mt_tray     TYPE zcerp_if_ewm_lift_source=>ty_t_tray.
    DATA mt_cmp      TYPE zcerp_if_ewm_lift_source=>ty_t_compartment.
    DATA mt_stock    TYPE zcerp_if_ewm_lift_source=>ty_t_stock.
    DATA mt_template TYPE zcerp_if_ewm_lift_source=>ty_t_template.

    METHODS view_display.
    METHODS on_event.
    METHODS lifts_load.
    METHODS tray_show.
    METHODS grid_take.
    METHODS compartment_select
      IMPORTING
        id TYPE string.
    METHODS compartment_add.
    METHODS compartment_delete.
    METHODS compartment_set.
    METHODS template_apply.
    METHODS template_save.
    METHODS tray_save.
    METHODS fit_find.
    METHODS source_get
      RETURNING
        VALUE(result) TYPE REF TO zcerp_if_ewm_lift_source.

  PRIVATE SECTION.
ENDCLASS.


CLASS zcerp_cl_ewm_lift_tray_app IMPLEMENTATION.

  METHOD app_main.

    me->client = client.

    IF client->check_on_init( ).
      warehouse    = to_upper( condense( client->get_start_param( `warehouse` ) ) ).
      storage_type = to_upper( condense( client->get_start_param( `storage_type` ) ) ).
      IF warehouse IS INITIAL.
        warehouse = user_default( `/SCWM/LGN` ).
      ENDIF.
      IF storage_type IS INITIAL.
        storage_type = sample( `EWM_LIFT_STORAGE_TYPE` ).
      ENDIF.
      IF warehouse IS NOT INITIAL AND storage_type IS NOT INITIAL.
        lifts_load( ).
      ELSE.
        strip->set( `Enter the warehouse number and the storage type of the lifts.` ).
      ENDIF.
      view_display( ).
    ELSEIF client->check_on_navigated( ).
      " back from a called app
      view_display( ).
    ELSEIF client->check_on_event( ).
      on_event( ).
    ENDIF.

  ENDMETHOD.

  METHOD view_display.

    DATA(view) = z2ui5_cl_ui5_view_builder=>factory( ).

    DATA(root) = view->ele( n = `View` ns = `mvc`
        )->a( n = `xmlns`      v = `sap.m`
        )->a( n = `xmlns:mvc`  v = `sap.ui.core.mvc`
        )->a( n = `xmlns:core` v = `sap.ui.core` ).

    z2ui5_cl_cci=>xmlns( root ).

    DATA(page) = root->a( n = `displayBlock` v = `true`
        )->a( n = `height`       v = `100%`

        )->ele( `Page`
            )->a( n = `class` v = `erpPage erpWork` ).
    zcerp_cl_99_showcase=>toolbar( page = page title = `AI ERP Showcase` icon = `sap-icon://factory`
        back = COND #( WHEN client->check_app_prev_stack( ) = abap_true THEN client->_event_nav_app_leave( ) ) ).

    DATA(box) = zcerp_cl_99_showcase=>workspace( page = page app = `ZCERP_CL_EWM_LIFT_TRAY_APP`
        title = `Trays and compartments` ).

    strip->set_output( client      = client
                       view        = box
                       style_class = `sapUiSmallMarginBottom` ).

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
                )->a( n = `width`  v = `6rem`
                )->a( n = `submit` v = client->_event( `LOAD` )
        )->end(

        )->ele( `VBox`
            )->a( n = `class` v = `sapUiSmallMarginEnd`
            )->tag( `Label`
                )->a( n = `text`     v = `Storage type of the lifts`
                )->a( n = `labelFor` v = `storage_type`
            )->tag( `Input`
                )->a( n = `id`     v = `storage_type`
                )->a( n = `value`  v = client->_bind( storage_type )
                )->a( n = `width`  v = `6rem`
                )->a( n = `submit` v = client->_event( `LOAD` )
        )->end(

        )->tag( `Button`
            )->a( n = `text`  v = `Load`
            )->a( n = `icon`  v = `sap-icon://refresh`
            )->a( n = `press` v = client->_event( `LOAD` ) ).

    DATA(body) = box->ele( `VBox`
        )->a( n = `visible` v = client->_bind( has_trays )
        )->a( n = `class`   v = `sapUiMediumMarginTop` ).

    body->tag( `Title`
        )->a( n = `text` v = client->_bind( lifts_title ) ).

    body->ele( `HBox`
        )->a( n = `alignItems` v = `End`
        )->a( n = `wrap`       v = `Wrap`
        )->a( n = `class`      v = `sapUiSmallMarginTop`

        )->ele( `VBox`
            )->a( n = `class` v = `sapUiSmallMarginEnd`
            )->tag( `Label`
                )->a( n = `text`     v = `Tray`
                )->a( n = `labelFor` v = `tray`
            )->ele( `Select`
                )->a( n = `id`          v = `tray`
                )->a( n = `selectedKey` v = client->_bind( tray )
                )->a( n = `items`       v = client->_bind( t_tray )
                )->a( n = `width`       v = `18rem`
                )->a( n = `change`      v = client->_event( `TRAY` )
                )->tag( `core:Item`
                    )->a( n = `key`  v = `{KEY}`
                    )->a( n = `text` v = `{TEXT}`
            )->end(
        )->end(

        )->ele( `VBox`
            )->a( n = `class` v = `sapUiSmallMarginEnd`
            )->tag( `Label`
                )->a( n = `text`     v = `Height in mm`
                )->a( n = `labelFor` v = `height`
            )->tag( `Input`
                )->a( n = `id`    v = `height`
                )->a( n = `value` v = client->_bind( height )
                )->a( n = `type`  v = `Number`
                )->a( n = `width` v = `6rem`
        )->end(

        )->ele( `VBox`
            )->a( n = `class` v = `sapUiSmallMarginEnd`
            )->tag( `Label`
                )->a( n = `text`     v = `Template`
                )->a( n = `labelFor` v = `template`
            )->ele( `Select`
                )->a( n = `id`          v = `template`
                )->a( n = `selectedKey` v = client->_bind( template )
                )->a( n = `items`       v = client->_bind( t_template )
                )->a( n = `width`       v = `14rem`
                )->tag( `core:Item`
                    )->a( n = `key`  v = `{KEY}`
                    )->a( n = `text` v = `{TEXT}`
            )->end(
        )->end(

        )->tag( `Button`
            )->a( n = `text`  v = `Apply template`
            )->a( n = `icon`  v = `sap-icon://grid`
            )->a( n = `class` v = `sapUiSmallMarginEnd`
            )->a( n = `press` v = client->_event( `TEMPLATE_APPLY` ) ).

    body->tag( `Text`
        )->a( n = `text`  v = client->_bind( tray_text )
        )->a( n = `class` v = `sapUiSmallMarginTop sapUiSmallMarginBottom` ).

    z2ui5_cl_cci_gridstack=>render(
        view       = body
        items      = client->_bind( t_grid )
        columns    = `12`
        rows       = `4`
        cellheight = `70`
        editable   = `true`
        change     = client->_event( val = `MOVED`
                                     arg = `${$parameters>/ids}` )
        itempress  = client->_event( val = `SELECT`
                                     arg = `${$parameters>/id}` ) ).

    body->tag( `Text`
        )->a( n = `text`  v = `Drag a compartment to move it, its corner to resize it, a tap selects it.`
        )->a( n = `class` v = `sapUiTinyMarginTop` ).

    body->ele( `HBox`
        )->a( n = `alignItems` v = `End`
        )->a( n = `wrap`       v = `Wrap`
        )->a( n = `visible`    v = client->_bind( has_selected )
        )->a( n = `class`      v = `sapUiSmallMarginTop`

        )->ele( `VBox`
            )->a( n = `class` v = `sapUiSmallMarginEnd`
            )->tag( `Label`
                )->a( n = `text` v = client->_bind( selected )
            )->tag( `Input`
                )->a( n = `value`       v = client->_bind( sel_product )
                )->a( n = `placeholder` v = `Product - empty: free`
                )->a( n = `width`       v = `14rem`
                )->a( n = `submit`      v = client->_event( `COMPARTMENT_SET` )
        )->end(

        )->tag( `CheckBox`
            )->a( n = `text`     v = `Locked`
            )->a( n = `selected` v = client->_bind( sel_locked )
            )->a( n = `class`    v = `sapUiSmallMarginEnd`

        )->tag( `Button`
            )->a( n = `text`  v = `Take over`
            )->a( n = `icon`  v = `sap-icon://accept`
            )->a( n = `class` v = `sapUiSmallMarginEnd`
            )->a( n = `press` v = client->_event( `COMPARTMENT_SET` )

        )->tag( `Button`
            )->a( n = `text`  v = `Delete compartment`
            )->a( n = `icon`  v = `sap-icon://delete`
            )->a( n = `press` v = client->_event( `COMPARTMENT_DELETE` ) ).

    body->ele( `Table`
        )->a( n = `items` v = client->_bind( t_row )
        )->a( n = `class` v = `sapUiSmallMarginTop`
        )->ele( `headerToolbar`
            )->ele( `Toolbar`
                )->tag( `Title`
                    )->a( n = `text` v = `Compartments`
                )->tag( `ToolbarSpacer`
                )->tag( `Button`
                    )->a( n = `text`  v = `Add compartment`
                    )->a( n = `icon`  v = `sap-icon://add`
                    )->a( n = `press` v = client->_event( `COMPARTMENT_ADD` )
            )->end(
        )->end(
        )->ele( `columns`
            )->ele( `Column`
                )->tag( `Text`
                    )->a( n = `text` v = `Compartment`
            )->end(
            )->ele( `Column`
                )->tag( `Text`
                    )->a( n = `text` v = `Product`
            )->end(
            )->ele( `Column`
                )->tag( `Text`
                    )->a( n = `text` v = `Stock`
            )->end(
            )->ele( `Column`
                )->tag( `Text`
                    )->a( n = `text` v = `Cells`
            )->end(
            )->ele( `Column`
                )->tag( `Text`
                    )->a( n = `text` v = `State`
            )->end(
        )->end(
        )->ele( `items`
            )->ele( `ColumnListItem`
                )->a( n = `type`  v = `Active`
                )->a( n = `press` v = client->_event( val = `SELECT`
                                                      arg = `${ID}` )
                )->ele( `cells`
                    )->tag( `Text`
                        )->a( n = `text` v = `{ID}`
                    )->tag( `Text`
                        )->a( n = `text` v = `{PRODUCT}`
                    )->tag( `Text`
                        )->a( n = `text` v = `{STOCK}`
                    )->tag( `Text`
                        )->a( n = `text` v = `{PLACE}`
                    )->tag( `ObjectStatus`
                        )->a( n = `text` v = `{STATE_TEXT}`
                        )->a( n = `state` v = `{STATE}` ).

    body->ele( `Panel`
        )->a( n = `headerText` v = `A tray for new goods`
        )->a( n = `class`      v = `sapUiMediumMarginTop`

        )->ele( `HBox`
            )->a( n = `alignItems` v = `End`
            )->a( n = `wrap`       v = `Wrap`

            )->ele( `VBox`
                )->a( n = `class` v = `sapUiSmallMarginEnd`
                )->tag( `Label`
                    )->a( n = `text`     v = `Product`
                    )->a( n = `labelFor` v = `fit_product`
                )->tag( `Input`
                    )->a( n = `id`    v = `fit_product`
                    )->a( n = `value` v = client->_bind( fit_product )
                    )->a( n = `width` v = `10rem`
            )->end(

            )->ele( `VBox`
                )->a( n = `class` v = `sapUiSmallMarginEnd`
                )->tag( `Label`
                    )->a( n = `text`     v = `Quantity`
                    )->a( n = `labelFor` v = `fit_quantity`
                )->tag( `Input`
                    )->a( n = `id`    v = `fit_quantity`
                    )->a( n = `value` v = client->_bind( fit_quantity )
                    )->a( n = `type`  v = `Number`
                    )->a( n = `width` v = `6rem`
            )->end(

            )->ele( `VBox`
                )->a( n = `class` v = `sapUiSmallMarginEnd`
                )->tag( `Label`
                    )->a( n = `text`     v = `Height of the goods in mm`
                    )->a( n = `labelFor` v = `fit_height`
                )->tag( `Input`
                    )->a( n = `id`    v = `fit_height`
                    )->a( n = `value` v = client->_bind( fit_height )
                    )->a( n = `type`  v = `Number`
                    )->a( n = `width` v = `6rem`
            )->end(

            )->tag( `Button`
                )->a( n = `text`  v = `Find a tray`
                )->a( n = `icon`  v = `sap-icon://search`
                )->a( n = `press` v = client->_event( `FIT` )
        )->end(

        )->tag( `Text`
            )->a( n = `text`  v = client->_bind( fit_text )
            )->a( n = `class` v = `sapUiSmallMarginTop`

        )->ele( `Table`
            )->a( n = `items` v = client->_bind( t_fit )
            )->ele( `columns`
                )->ele( `Column`
                    )->tag( `Text`
                        )->a( n = `text` v = `Tray`
                )->end(
                )->ele( `Column`
                    )->tag( `Text`
                        )->a( n = `text` v = `Lift`
                )->end(
                )->ele( `Column`
                    )->tag( `Text`
                        )->a( n = `text` v = `Height`
                )->end(
                )->ele( `Column`
                    )->tag( `Text`
                        )->a( n = `text` v = `Free compartments`
                )->end(
                )->ele( `Column`
                    )->tag( `Text`
                        )->a( n = `text` v = `Weight left`
                )->end(
                )->ele( `Column`
                    )->tag( `Text`
                        )->a( n = `text` v = `Rating`
                )->end(
            )->end(
            )->ele( `items`
                )->ele( `ColumnListItem`
                    )->ele( `cells`
                        )->tag( `Text`
                            )->a( n = `text` v = `{BIN}`
                        )->tag( `Text`
                            )->a( n = `text` v = `{LIFT}`
                        )->tag( `Text`
                            )->a( n = `text` v = `{HEIGHT}`
                        )->tag( `Text`
                            )->a( n = `text` v = `{FREE}`
                        )->tag( `Text`
                            )->a( n = `text` v = `{WEIGHT_LEFT}`
                        )->tag( `ObjectStatus`
                            )->a( n = `text` v = `{REASON}`
                            )->a( n = `state` v = `{STATE}` ).

    DATA(footer) = page->ele( `footer`
        )->ele( `OverflowToolbar` ).
    footer->tag( `Input`
        )->a( n = `value`       v = client->_bind( template_name )
        )->a( n = `placeholder` v = `Name of a template`
        )->a( n = `width`       v = `12rem`
        )->a( n = `enabled`     v = client->_bind( has_trays ) ).
    footer->tag( `Button`
        )->a( n = `text`    v = `Save as template`
        )->a( n = `enabled` v = client->_bind( has_trays )
        )->a( n = `press`   v = client->_event( `TEMPLATE_SAVE` ) ).
    footer->tag( `ToolbarSpacer` ).
    footer->tag( `Button`
        )->a( n = `text`    v = `Discard changes`
        )->a( n = `enabled` v = client->_bind( has_trays )
        )->a( n = `press`   v = client->_event( `TRAY` ) ).
    footer->tag( `Button`
        )->a( n = `text`    v = `Save tray`
        )->a( n = `type`    v = `Emphasized`
        )->a( n = `icon`    v = `sap-icon://save`
        )->a( n = `enabled` v = client->_bind( has_trays )
        )->a( n = `press`   v = client->_event( `SAVE` ) ).

    client->view_display( view->stringify( ) ).

  ENDMETHOD.

  METHOD on_event.

    CASE client->get_event( ).
      WHEN `LOAD`.
        warehouse    = to_upper( condense( warehouse ) ).
        storage_type = to_upper( condense( storage_type ) ).
        lifts_load( ).
      WHEN `TRAY`.
        " another tray, or the changes discarded: as saved
        lifts_load( ).
      WHEN `MOVED`.
        grid_take( ).
        tray_show( ).
      WHEN `SELECT`.
        grid_take( ).
        compartment_select( client->get_event_arg( ) ).
        tray_show( ).
      WHEN `COMPARTMENT_SET`.
        grid_take( ).
        compartment_set( ).
      WHEN `COMPARTMENT_ADD`.
        grid_take( ).
        compartment_add( ).
      WHEN `COMPARTMENT_DELETE`.
        grid_take( ).
        compartment_delete( ).
      WHEN `TEMPLATE_APPLY`.
        grid_take( ).
        template_apply( ).
      WHEN `TEMPLATE_SAVE`.
        grid_take( ).
        template_save( ).
      WHEN `SAVE`.
        grid_take( ).
        tray_save( ).
      WHEN `FIT`.
        fit_find( ).
    ENDCASE.

    view_display( ).

  ENDMETHOD.

  METHOD lifts_load.

    CLEAR: has_trays, t_tray, t_template, mt_tray, mt_cmp, mt_stock, mt_template, t_grid, t_row, t_fit, fit_text,
           selected, has_selected.

    source_get( )->lifts_read( EXPORTING warehouse    = warehouse
                                         storage_type = storage_type
                               IMPORTING title        = DATA(lv_title)
                                         trays        = mt_tray
                                         compartments = mt_cmp
                                         stock        = mt_stock
                                         messages     = DATA(lt_message) ).
    IF lt_message IS NOT INITIAL.
      strip->set_texts( val  = lt_message
                        type = `Error` ).
      RETURN.
    ENDIF.
    IF mt_tray IS INITIAL.
      strip->set( val  = |Storage type { storage_type } has no trays.|
                  type = `Warning` ).
      RETURN.
    ENDIF.

    source_get( )->templates_read( IMPORTING templates = mt_template
                                             messages  = lt_message ).
    INSERT VALUE #( key = `` text = `(none)` ) INTO TABLE t_template.
    LOOP AT mt_template INTO DATA(ls_tpl).
      IF NOT line_exists( t_template[ key = ls_tpl-template ] ).
        INSERT VALUE #( key  = ls_tpl-template
                        text = |{ ls_tpl-template } - { ls_tpl-text }| ) INTO TABLE t_template.
      ENDIF.
    ENDLOOP.

    LOOP AT mt_tray INTO DATA(ls_tray).
      INSERT VALUE #( key  = ls_tray-bin
                      text = |{ ls_tray-bin } - lift { ls_tray-lift }{ COND #( WHEN ls_tray-height > 0
                                                                               THEN |, { ls_tray-height } mm| ) }| )
             INTO TABLE t_tray.
    ENDLOOP.
    IF tray IS INITIAL OR NOT line_exists( t_tray[ key = tray ] ).
      tray = t_tray[ 1 ]-key.
    ENDIF.

    has_trays   = abap_true.
    lifts_title = |{ lv_title } - { lines( mt_tray ) } trays in { lines( zcerp_cl_ewm_lift_model=>lifts( mt_tray ) ) } lift(s)|.
    DATA(ls_current) = VALUE #( mt_tray[ bin = tray ] OPTIONAL ).
    height   = COND #( WHEN ls_current-height > 0 THEN |{ ls_current-height }| ).
    template = ls_current-template.
    tray_show( ).
    strip->set( `Lay out the tray, then save it.` ).

  ENDMETHOD.

  METHOD tray_show.

    DATA(ls_tray) = VALUE #( mt_tray[ bin = tray ] OPTIONAL ).
    t_grid = grid_items( bin          = tray
                         compartments = mt_cmp
                         stock        = mt_stock
                         selected     = selected ).

    CLEAR t_row.
    LOOP AT mt_cmp INTO DATA(ls_cmp) WHERE bin = tray.
      DATA(ls_row) = VALUE ty_s_row( id      = ls_cmp-id
                                     product = ls_cmp-product
                                     place   = |{ ls_cmp-x + 1 }/{ ls_cmp-y + 1 }, { ls_cmp-width } x { ls_cmp-depth }|
                                     locked  = ls_cmp-locked ).
      LOOP AT mt_stock INTO DATA(ls_stock) WHERE bin = tray AND product = ls_cmp-product AND quantity > 0.
        ls_row-stock = condense( |{ ls_row-stock } { zcerp_cl_ewm_lift_model=>amount_text( amount = ls_stock-quantity
                                                                                          unit   = ls_stock-unit ) }| ).
      ENDLOOP.
      IF ls_cmp-product IS INITIAL.
        ls_row-state      = `None`.
        ls_row-state_text = `Free`.
      ELSEIF ls_row-stock IS INITIAL.
        ls_row-state      = `Information`.
        ls_row-state_text = `Kept for the product`.
      ELSE.
        ls_row-state      = `Success`.
        ls_row-state_text = `Holds stock`.
      ENDIF.
      IF ls_cmp-locked = abap_true.
        ls_row-state_text = |{ ls_row-state_text }, locked|.
      ENDIF.
      INSERT ls_row INTO TABLE t_row.
    ENDLOOP.

    DATA(lv_share) = zcerp_cl_ewm_lift_model=>used_share( bin          = tray
                                                          compartments = mt_cmp
                                                          stock        = mt_stock ).
    tray_text = |Tray { ls_tray-tray } of column { ls_tray-column }, lift { ls_tray-lift } - |
             && |{ lines( t_row ) } compartment(s), { zcerp_cl_ewm_rack_model=>percent_text( lv_share ) } used|
             && COND #( WHEN ls_tray-template IS NOT INITIAL THEN |, from template { ls_tray-template }| )
             && COND #( WHEN ls_tray-putaway_block = abap_true OR ls_tray-removal_block = abap_true
                        THEN `, blocked` ).

  ENDMETHOD.

  METHOD grid_take.

    " the grid wrote the positions and sizes into t_grid
    DATA(lt_tray_cmp) = grid_apply( bin          = tray
                                    items        = t_grid
                                    compartments = mt_cmp ).
    DELETE mt_cmp WHERE bin = tray.
    INSERT LINES OF lt_tray_cmp INTO TABLE mt_cmp.

  ENDMETHOD.

  METHOD compartment_select.

    IF id = selected OR NOT line_exists( mt_cmp[ bin = tray id = id ] ).
      CLEAR: selected, has_selected, sel_product, sel_locked.
      RETURN.
    ENDIF.
    DATA(ls_cmp) = mt_cmp[ bin = tray id = id ].
    selected     = id.
    has_selected = abap_true.
    sel_product  = ls_cmp-product.
    sel_locked   = ls_cmp-locked.

  ENDMETHOD.

  METHOD compartment_set.

    READ TABLE mt_cmp ASSIGNING FIELD-SYMBOL(<ls_cmp>) WITH KEY bin = tray id = selected.
    IF sy-subrc <> 0.
      RETURN.
    ENDIF.
    DATA(lv_product) = to_upper( condense( sel_product ) ).
    IF lv_product <> <ls_cmp>-product AND <ls_cmp>-product IS NOT INITIAL.
      LOOP AT mt_stock TRANSPORTING NO FIELDS WHERE bin = tray AND product = <ls_cmp>-product AND quantity > 0.
        strip->set( val  = |{ selected } still holds { <ls_cmp>-product } - take it out first.|
                    type = `Warning` ).
        tray_show( ).
        RETURN.
      ENDLOOP.
    ENDIF.
    <ls_cmp>-product = lv_product.
    <ls_cmp>-locked  = sel_locked.
    sel_product      = lv_product.
    tray_show( ).
    strip->set( |{ selected } changed - save the tray to keep it.| ).

  ENDMETHOD.

  METHOD compartment_add.

    " two by two cells where there is room, else one
    DATA(lv_size) = 2.
    place_free( EXPORTING bin          = tray
                          compartments = mt_cmp
                          width        = lv_size
                          depth        = lv_size
                IMPORTING x            = DATA(lv_x)
                          y            = DATA(lv_y)
                          found        = DATA(lv_found) ).
    IF lv_found = abap_false.
      lv_size = 1.
      place_free( EXPORTING bin          = tray
                            compartments = mt_cmp
                            width        = lv_size
                            depth        = lv_size
                  IMPORTING x            = lv_x
                            y            = lv_y
                            found        = lv_found ).
    ENDIF.
    IF lv_found = abap_false.
      strip->set( val  = `The tray has no free cell left.`
                  type = `Warning` ).
      tray_show( ).
      RETURN.
    ENDIF.

    DATA(lv_id) = id_next( bin          = tray
                           compartments = mt_cmp ).
    INSERT VALUE #( bin   = tray
                    id    = lv_id
                    x     = lv_x
                    y     = lv_y
                    width = lv_size
                    depth = lv_size ) INTO TABLE mt_cmp.
    compartment_select( lv_id ).
    tray_show( ).
    strip->set( |{ lv_id } added - drag it where it belongs.| ).

  ENDMETHOD.

  METHOD compartment_delete.

    READ TABLE mt_cmp INTO DATA(ls_cmp) WITH KEY bin = tray id = selected.
    IF sy-subrc <> 0.
      RETURN.
    ENDIF.
    LOOP AT mt_stock TRANSPORTING NO FIELDS WHERE bin = tray AND product = ls_cmp-product AND quantity > 0.
      strip->set( val  = |{ selected } holds { ls_cmp-product } - take it out first.|
                  type = `Warning` ).
      tray_show( ).
      RETURN.
    ENDLOOP.
    DELETE mt_cmp WHERE bin = tray AND id = selected.
    strip->set( |{ selected } deleted - save the tray to keep it.| ).
    CLEAR: selected, has_selected, sel_product, sel_locked.
    tray_show( ).

  ENDMETHOD.

  METHOD template_apply.

    IF template IS INITIAL.
      strip->set( val  = `Choose a template.`
                  type = `Warning` ).
      tray_show( ).
      RETURN.
    ENDIF.
    DATA(lt_tray_cmp) = zcerp_cl_ewm_lift_model=>template_apply(
                            bin          = tray
                            template     = VALUE #( FOR t IN mt_template WHERE ( template = template ) ( t ) )
                            compartments = mt_cmp ).
    " goods must not lose their compartment
    LOOP AT mt_cmp INTO DATA(ls_cmp) WHERE bin = tray AND product IS NOT INITIAL.
      IF NOT line_exists( lt_tray_cmp[ product = ls_cmp-product ] ).
        LOOP AT mt_stock TRANSPORTING NO FIELDS WHERE bin = tray AND product = ls_cmp-product AND quantity > 0.
          strip->set( val  = |{ ls_cmp-product } in { ls_cmp-id } would lose its compartment - lock it first.|
                      type = `Warning` ).
          tray_show( ).
          RETURN.
        ENDLOOP.
      ENDIF.
    ENDLOOP.

    DELETE mt_cmp WHERE bin = tray.
    INSERT LINES OF lt_tray_cmp INTO TABLE mt_cmp.
    READ TABLE mt_tray ASSIGNING FIELD-SYMBOL(<ls_tray>) WITH KEY bin = tray.
    IF sy-subrc = 0.
      <ls_tray>-template = template.
    ENDIF.
    CLEAR: selected, has_selected, sel_product, sel_locked.
    tray_show( ).
    strip->set( |Template { template } applied - save the tray to keep it.| ).

  ENDMETHOD.

  METHOD template_save.

    DATA lt_tpl TYPE zcerp_if_ewm_lift_source=>ty_t_template.

    DATA(lv_name) = to_upper( condense( template_name ) ).
    IF lv_name IS INITIAL.
      strip->set( val  = `Enter the name of the template.`
                  type = `Warning` ).
      tray_show( ).
      RETURN.
    ENDIF.
    DATA(lv_check) = zcerp_cl_ewm_lift_model=>layout_check( VALUE #( FOR c IN mt_cmp WHERE ( bin = tray ) ( c ) ) ).
    IF lv_check IS NOT INITIAL.
      strip->set( val  = lv_check
                  type = `Error` ).
      tray_show( ).
      RETURN.
    ENDIF.

    LOOP AT mt_cmp INTO DATA(ls_cmp) WHERE bin = tray.
      INSERT VALUE #( template = lv_name
                      text     = |Layout of { tray }|
                      id       = ls_cmp-id
                      x        = ls_cmp-x
                      y        = ls_cmp-y
                      width    = ls_cmp-width
                      depth    = ls_cmp-depth ) INTO TABLE lt_tpl.
    ENDLOOP.
    source_get( )->template_save( EXPORTING template     = lv_name
                                            compartments = lt_tpl
                                  IMPORTING messages     = DATA(lt_message) ).
    IF lt_message IS NOT INITIAL.
      strip->set_texts( val  = lt_message
                        type = `Error` ).
      tray_show( ).
      RETURN.
    ENDIF.

    DELETE mt_template WHERE template = lv_name.
    INSERT LINES OF lt_tpl INTO TABLE mt_template.
    IF NOT line_exists( t_template[ key = lv_name ] ).
      INSERT VALUE #( key  = lv_name
                      text = |{ lv_name } - Layout of { tray }| ) INTO TABLE t_template.
    ENDIF.
    CLEAR template_name.
    tray_show( ).
    strip->set( val  = |Template { lv_name } saved with { lines( lt_tpl ) } compartment(s).|
                type = `Success` ).

  ENDMETHOD.

  METHOD tray_save.

    DATA lv_height TYPE i.

    DATA(lv_text) = condense( height ).
    IF lv_text IS NOT INITIAL AND lv_text CO `0123456789`.
      lv_height = lv_text.
    ELSEIF lv_text IS NOT INITIAL.
      strip->set( val  = `Enter the height in whole mm.`
                  type = `Error` ).
      tray_show( ).
      RETURN.
    ENDIF.
    DATA(lt_tray_cmp) = VALUE zcerp_if_ewm_lift_source=>ty_t_compartment( FOR c IN mt_cmp WHERE ( bin = tray ) ( c ) ).
    DATA(lv_check) = zcerp_cl_ewm_lift_model=>layout_check( lt_tray_cmp ).
    IF lv_check IS NOT INITIAL.
      strip->set( val  = lv_check
                  type = `Error` ).
      tray_show( ).
      RETURN.
    ENDIF.

    READ TABLE mt_tray ASSIGNING FIELD-SYMBOL(<ls_tray>) WITH KEY bin = tray.
    IF sy-subrc <> 0.
      RETURN.
    ENDIF.
    <ls_tray>-height = lv_height.
    source_get( )->trays_save( EXPORTING warehouse    = warehouse
                                         trays        = VALUE #( ( <ls_tray> ) )
                                         compartments = lt_tray_cmp
                               IMPORTING messages     = DATA(lt_message) ).
    IF lt_message IS NOT INITIAL.
      strip->set_texts( val  = lt_message
                        type = `Error` ).
      tray_show( ).
      RETURN.
    ENDIF.

    DATA(lv_tray) = tray.
    lifts_load( ).
    strip->set( val  = |Tray { lv_tray } saved: { lines( lt_tray_cmp ) } compartment(s), { lv_height } mm.|
                type = `Success` ).

  ENDMETHOD.

  METHOD fit_find.

    DATA lv_quantity TYPE zcerp_if_ewm_lift_source=>ty_amount.
    DATA lv_height   TYPE i.

    CLEAR: t_fit, fit_text.
    DATA(lv_product) = to_upper( condense( fit_product ) ).
    fit_product = lv_product.
    DATA(lv_height_text) = condense( fit_height ).
    zcerp_cl_ewm_lift_tray_app=>quantity_of( EXPORTING text     = fit_quantity
                                        IMPORTING quantity = lv_quantity
                                                  valid    = DATA(lv_valid) ).
    IF lv_product IS INITIAL OR lv_valid = abap_false OR lv_quantity <= 0
       OR lv_height_text IS INITIAL OR lv_height_text CN `0123456789`.
      strip->set( val  = `Enter the product, the quantity and the height of the goods in whole mm.`
                  type = `Warning` ).
      tray_show( ).
      RETURN.
    ENDIF.
    lv_height = lv_height_text.

    source_get( )->product_read( EXPORTING warehouse = warehouse
                                           product   = lv_product
                                 IMPORTING result    = DATA(ls_product)
                                           messages  = DATA(lt_message) ).
    IF lt_message IS NOT INITIAL.
      strip->set_texts( val  = lt_message
                        type = `Error` ).
      tray_show( ).
      RETURN.
    ENDIF.

    DATA(lv_weight) = CONV zcerp_if_ewm_lift_source=>ty_amount( ls_product-weight * lv_quantity ).
    DATA(lt_rating) = zcerp_cl_ewm_lift_model=>ratings( trays        = mt_tray
                                                        compartments = mt_cmp
                                                        stock        = mt_stock
                                                        height       = lv_height
                                                        weight       = lv_weight ).
    LOOP AT lt_rating INTO DATA(ls_rating).
      INSERT VALUE #( bin         = ls_rating-bin
                      lift        = ls_rating-lift
                      height      = COND #( WHEN ls_rating-height > 0 THEN |{ ls_rating-height } mm| )
                      free        = ls_rating-free
                      weight_left = zcerp_cl_ewm_lift_model=>amount_text( amount = ls_rating-weight_left
                                                                          unit   = ls_product-weight_unit )
                      reason      = ls_rating-reason
                      state       = COND #( WHEN ls_rating-fits = abap_true AND sy-tabix = 1 THEN `Success`
                                            WHEN ls_rating-fits = abap_true THEN `Information`
                                            ELSE `Warning` ) ) INTO TABLE t_fit.
    ENDLOOP.

    fit_text = |{ lv_product } { ls_product-description }: { zcerp_cl_ewm_lift_model=>amount_text(
                                                                 amount = lv_quantity
                                                                 unit   = ls_product-unit ) }, |
            && |{ zcerp_cl_ewm_lift_model=>amount_text( amount = lv_weight
                                                       unit   = ls_product-weight_unit ) }, { lv_height } mm high.|.
    IF lt_rating IS NOT INITIAL AND lt_rating[ 1 ]-fits = abap_true.
      strip->set( val  = |Tray { lt_rating[ 1 ]-bin } fits best.|
                  type = `Success` ).
    ELSE.
      strip->set( val  = `No tray fits the goods.`
                  type = `Warning` ).
    ENDIF.
    tray_show( ).

  ENDMETHOD.

  METHOD grid_items.

    LOOP AT compartments INTO DATA(ls_cmp) WHERE bin = bin.
      DATA(lv_stock) = abap_false.
      LOOP AT stock TRANSPORTING NO FIELDS WHERE bin = bin AND product = ls_cmp-product AND quantity > 0.
        lv_stock = abap_true.
      ENDLOOP.
      INSERT VALUE #( id       = ls_cmp-id
                      x        = ls_cmp-x
                      y        = ls_cmp-y
                      w        = ls_cmp-width
                      h        = ls_cmp-depth
                      text     = ls_cmp-id
                      info     = COND #( WHEN ls_cmp-product IS INITIAL THEN `free` ELSE ls_cmp-product )
                      state    = COND #( WHEN ls_cmp-product IS INITIAL THEN z2ui5_cl_cci_gridstack=>cs_state-none
                                         WHEN lv_stock = abap_true THEN z2ui5_cl_cci_gridstack=>cs_state-success
                                         ELSE z2ui5_cl_cci_gridstack=>cs_state-information )
                      selected = xsdbool( ls_cmp-id = selected AND selected IS NOT INITIAL )
                      locked   = ls_cmp-locked ) INTO TABLE result.
    ENDLOOP.

  ENDMETHOD.

  METHOD grid_apply.

    LOOP AT items INTO DATA(ls_item).
      DATA(ls_cmp) = VALUE #( compartments[ bin = bin id = ls_item-id ] OPTIONAL ).
      ls_cmp-bin = bin.
      ls_cmp-id  = ls_item-id.
      " a locked compartment does not move
      IF ls_cmp-locked = abap_false.
        ls_cmp-x     = ls_item-x.
        ls_cmp-y     = ls_item-y.
        ls_cmp-width = ls_item-w.
        ls_cmp-depth = ls_item-h.
      ENDIF.
      INSERT ls_cmp INTO TABLE result.
    ENDLOOP.

  ENDMETHOD.

  METHOD id_next.

    result = zcerp_cl_ewm_lift_model=>id_free(
                 taken    = VALUE #( FOR c IN compartments WHERE ( bin = bin ) ( c ) )
                 template = VALUE #( ) ).

  ENDMETHOD.

  METHOD place_free.

    DATA lv_x TYPE i.
    DATA lv_y TYPE i.

    CLEAR: x, y, found.
    DO zcerp_cl_ewm_lift_model=>c_rows - depth + 1 TIMES.
      lv_y = sy-index - 1.
      DO zcerp_cl_ewm_lift_model=>c_columns - width + 1 TIMES.
        lv_x = sy-index - 1.
        found = abap_true.
        LOOP AT compartments INTO DATA(ls_cmp) WHERE bin = bin.
          IF lv_x < ls_cmp-x + ls_cmp-width AND ls_cmp-x < lv_x + width
             AND lv_y < ls_cmp-y + ls_cmp-depth AND ls_cmp-y < lv_y + depth.
            found = abap_false.
            EXIT.
          ENDIF.
        ENDLOOP.
        IF found = abap_true.
          x = lv_x.
          y = lv_y.
          RETURN.
        ENDIF.
      ENDDO.
    ENDDO.
    found = abap_false.

  ENDMETHOD.

  METHOD source_get.

    " one source: what it reads - a system or the sample data - is said by
    " zcerp_cl_99_app_source at the start of the roundtrip
    IF mo_source IS NOT BOUND.
      mo_source = NEW zcerp_cl_ewm_lift_source_live( ).
    ENDIF.
    result = mo_source.

  ENDMETHOD.

  METHOD quantity_of.

    CLEAR: quantity, valid.
    DATA(lv_text) = condense( text ).
    IF lv_text IS INITIAL OR lv_text CN `0123456789.`.
      RETURN.
    ENDIF.
    quantity = lv_text.
    valid    = xsdbool( quantity >= 0 ).

  ENDMETHOD.

ENDCLASS.
