"! <p class="shorttext synchronized" lang="en">Vertical lifts - lift workplace</p>
"!
"! Start with: <em>?app_start=zcerp_cl_ewm_lift_app</em>
"! (with <em>&source=demo</em> for the sample warehouse, without a system;
"! <em>&warehouse=...</em>, <em>&storage_type=...</em> and
"! <em>&workplace=...</em> to sign on at once)
"!
"! The screen at the opening of a vertical lift. The worker signs on at a work
"! center and chooses the work:
"! <ul>
"! <li>Pick: the open tasks of the lift out of a tray - picks of the orders and
"! replenishments of the picking area - come as stops. A stop is one tray at
"! the opening and every task that needs it, of all orders: the tray is shown
"! from above with the compartment to reach into, the worker scans it (or taps
"! it), takes the quantity and puts it into the tote of the order. Less than
"! the task asks for is posted as a difference, an empty compartment as a
"! difference of all of it - EWM then looks for the goods elsewhere. The stop
"! with the oldest work comes first.</li>
"! <li>Putaway: goods come with a combined label - product|batch|quantity in
"! one barcode. The scan is split into its fields, the compartment that holds
"! the product already or a free one is proposed and pointed out, the scan of
"! that compartment puts the goods away: a warehouse task from the bin they
"! wait on, confirmed at once.</li>
"! </ul>
"! Compartment and label are scanned into the scan field of the custom
"! controls (z2ui5_cl_cci_scan_input), which selects its content on focus
"! so the next scan replaces it.
"! Function keys: F2 confirm, F3 skip (pick) or another compartment
"! (putaway), F4 compartment empty, F7 send the tray back, F8 sign off. The
"! switch in the header shows the task in large type for a screen read from a
"! distance.
"!
"! The lifts come from a <em>zcerp_if_ewm_lift_source</em>:
"! zcerp_cl_ewm_lift_source_live, which reads and posts through business-api.
"! With <em>source=demo</em> business-api answers with its mock - the vertical
"! lifts 0030 of the sample warehouse W100. What is calculated is
"! zcerp_cl_ewm_lift_model. The screen and the code are English.
CLASS zcerp_cl_ewm_lift_app DEFINITION
  INHERITING FROM zcerp_cl_99_app
  PUBLIC
  FINAL
  CREATE PUBLIC.

  PUBLIC SECTION.

    CONSTANTS:
      BEGIN OF cs_mode,
        sign_on TYPE string VALUE `SIGN_ON`,
        pick    TYPE string VALUE `PICK`,
        putaway TYPE string VALUE `PUTAWAY`,
      END OF cs_mode.

    TYPES:
      BEGIN OF ty_s_key,
        key  TYPE string,
        text TYPE string,
      END OF ty_s_key.
    TYPES ty_t_key TYPE STANDARD TABLE OF ty_s_key WITH EMPTY KEY.

    " One task of the stop, as the list shows it
    TYPES:
      BEGIN OF ty_s_line,
        task        TYPE string,
        product     TYPE string,
        description TYPE string,
        compartment TYPE string,
        quantity    TYPE string,
        target      TYPE string,
        state       TYPE string,
        state_text  TYPE string,
      END OF ty_s_line.
    TYPES ty_t_line TYPE STANDARD TABLE OF ty_s_line WITH EMPTY KEY.

    " ONLY bound data here - PUBLIC attributes are serialized every roundtrip
    DATA warehouse      TYPE string.
    DATA storage_type   TYPE string.
    DATA receipt_type   TYPE string.
    DATA workplace      TYPE string.
    DATA process        TYPE string VALUE `PICK`.
    DATA t_workplace    TYPE ty_t_key.
    DATA has_workplaces TYPE abap_bool.
    " the mock of business-api has a label to scan
    DATA has_sample     TYPE abap_bool.
    DATA large          TYPE abap_bool.
    DATA title_style    TYPE string VALUE `H3`.
    DATA page_title     TYPE string VALUE `Lift workplace`.
    " pick
    DATA stop_title     TYPE string.
    DATA stop_text      TYPE string.
    DATA task_title     TYPE string.
    DATA task_text      TYPE string.
    DATA task_target    TYPE string.
    DATA has_task       TYPE abap_bool.
    DATA t_line         TYPE ty_t_line.
    " putaway
    DATA label          TYPE string.
    DATA has_goods      TYPE abap_bool.
    DATA goods_title    TYPE string.
    DATA goods_text     TYPE string.
    " both
    DATA scan           TYPE string.
    DATA quantity       TYPE string.
    DATA tray_title     TYPE string.
    DATA t_item         TYPE z2ui5_cl_cci_floor_plan=>ty_t_item.
    DATA t_area         TYPE z2ui5_cl_cci_floor_plan=>ty_t_area.
    DATA can_confirm    TYPE abap_bool.

    "! The quantity typed - initial or not a number: none
    CLASS-METHODS quantity_of
      IMPORTING
        text          TYPE string
      EXPORTING
        quantity      TYPE zcerp_if_ewm_lift_source=>ty_amount
        valid         TYPE abap_bool.

  PROTECTED SECTION.
    METHODS app_main REDEFINITION.
    DATA client         TYPE REF TO z2ui5_if_client.
    " the step of the screen, not bound
    DATA mode           TYPE string VALUE `SIGN_ON`.
    DATA mo_source      TYPE REF TO zcerp_if_ewm_lift_source.
    " the lifts as read
    DATA mt_tray        TYPE zcerp_if_ewm_lift_source=>ty_t_tray.
    DATA mt_cmp         TYPE zcerp_if_ewm_lift_source=>ty_t_compartment.
    DATA mt_stock       TYPE zcerp_if_ewm_lift_source=>ty_t_stock.
    DATA mt_workplace   TYPE zcerp_if_ewm_lift_source=>ty_t_workplace.
    DATA mv_lift        TYPE string.
    DATA mv_opening     TYPE string.
    " pick: the stops of the lift and where the worker is
    DATA mt_stop        TYPE zcerp_cl_ewm_lift_model=>ty_t_stop.
    DATA mv_stop        TYPE i.
    DATA mv_index       TYPE i.
    " the tasks of the stop that were skipped or done
    DATA mt_done        TYPE string_table.
    DATA mt_skipped     TYPE string_table.
    " putaway: the goods of the label and where they go
    DATA ms_label       TYPE zcerp_cl_ewm_lift_model=>ty_s_label.
    DATA ms_place       TYPE zcerp_cl_ewm_lift_model=>ty_s_place.
    DATA mv_from_bin    TYPE string.
    DATA mv_unit        TYPE string.

    METHODS view_display.
    METHODS view_sign_on
      IMPORTING
        page TYPE REF TO z2ui5_cl_ui5_view_builder.
    METHODS view_pick
      IMPORTING
        page   TYPE REF TO z2ui5_cl_ui5_view_builder
        footer TYPE REF TO z2ui5_cl_ui5_view_builder.
    METHODS view_putaway
      IMPORTING
        page   TYPE REF TO z2ui5_cl_ui5_view_builder
        footer TYPE REF TO z2ui5_cl_ui5_view_builder.
    METHODS view_tray
      IMPORTING
        box TYPE REF TO z2ui5_cl_ui5_view_builder.
    METHODS keys_set.
    METHODS on_event.
    METHODS workplaces_load.
    METHODS sign_on.
    METHODS sign_off.
    METHODS lifts_load
      RETURNING
        VALUE(result) TYPE abap_bool.
    METHODS stops_load.
    METHODS task_show.
    METHODS task_current
      RETURNING
        VALUE(result) TYPE zcerp_if_ewm_lift_source=>ty_s_task.
    METHODS task_confirm
      IMPORTING
        empty TYPE abap_bool DEFAULT abap_false.
    METHODS task_next.
    METHODS stop_leave.
    METHODS compartment_scanned
      IMPORTING
        value TYPE string.
    METHODS label_scanned.
    METHODS putaway_confirm.
    METHODS place_other.
    METHODS goods_clear.
    METHODS source_get
      RETURNING
        VALUE(result) TYPE REF TO zcerp_if_ewm_lift_source.

  PRIVATE SECTION.
ENDCLASS.


CLASS zcerp_cl_ewm_lift_app IMPLEMENTATION.

  METHOD app_main.

    me->client = client.

    IF client->check_on_init( ).
      warehouse    = to_upper( condense( client->get_start_param( `warehouse` ) ) ).
      storage_type = to_upper( condense( client->get_start_param( `storage_type` ) ) ).
      workplace    = to_upper( condense( client->get_start_param( `workplace` ) ) ).
      has_sample   = xsdbool( sample( `EWM_LIFT_LABEL` ) IS NOT INITIAL ).
      IF warehouse IS INITIAL.
        warehouse = user_default( `/SCWM/LGN` ).
      ENDIF.
      IF storage_type IS INITIAL.
        storage_type = sample( `EWM_LIFT_STORAGE_TYPE` ).
      ENDIF.
      IF receipt_type IS INITIAL.
        receipt_type = sample( `EWM_LIFT_RECEIPT_TYPE` ).
      ENDIF.
      " only a work center given at the start signs on at once
      DATA(lv_given) = workplace.
      IF warehouse IS NOT INITIAL AND storage_type IS NOT INITIAL.
        workplaces_load( ).
      ELSE.
        strip->set( `Enter the warehouse number and the storage type of the lifts.` ).
      ENDIF.
      IF lv_given IS NOT INITIAL AND line_exists( t_workplace[ key = lv_given ] ).
        sign_on( ).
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
            )->a( n = `class` v = `erpWork`
            )->a( n = `title`          v = client->_bind( page_title )
            )->a( n = `showNavButton`  b = client->check_app_prev_stack( )
            )->a( n = `navButtonPress` v = client->_event_nav_app_leave( ) ).

    IF mode <> cs_mode-sign_on.
      page->ele( `headerContent`
          )->tag( `Label`
              )->a( n = `text` v = `Large`
          )->tag( `Switch`
              )->a( n = `state`  v = client->_bind( large )
              )->a( n = `change` v = client->_event( `LARGE` ) ).
    ENDIF.

    CASE mode.
      WHEN cs_mode-pick.
        view_pick( page   = page
                   footer = page->ele( `footer` )->ele( `OverflowToolbar` ) ).
      WHEN cs_mode-putaway.
        view_putaway( page   = page
                      footer = page->ele( `footer` )->ele( `OverflowToolbar` ) ).
      WHEN OTHERS.
        view_sign_on( page ).
    ENDCASE.

    client->view_display( view->stringify( ) ).
    keys_set( ).

  ENDMETHOD.

  METHOD view_sign_on.

    DATA(box) = zcerp_cl_99_showcase=>workspace( page = page app = `ZCERP_CL_EWM_LIFT_APP` handheld = abap_true ).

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

    DATA(form) = box->ele( `VBox`
        )->a( n = `visible` v = client->_bind( has_workplaces )
        )->a( n = `class`   v = `sapUiMediumMarginTop` ).

    form->tag( `Label`
        )->a( n = `text`     v = `Work center at the opening`
        )->a( n = `labelFor` v = `workplace` ).
    form->ele( `Select`
        )->a( n = `id`          v = `workplace`
        )->a( n = `selectedKey` v = client->_bind( workplace )
        )->a( n = `items`       v = client->_bind( t_workplace )
        )->a( n = `width`       v = `20rem`
        )->tag( `core:Item`
            )->a( n = `key`  v = `{KEY}`
            )->a( n = `text` v = `{TEXT}` ).

    form->tag( `Label`
        )->a( n = `text`  v = `Work`
        )->a( n = `class` v = `sapUiSmallMarginTop` ).
    form->ele( `SegmentedButton`
        )->a( n = `selectedKey` v = client->_bind( process )
        )->ele( `items`
            )->tag( `SegmentedButtonItem`
                )->a( n = `key`  v = cs_mode-pick
                )->a( n = `text` v = `Pick`
                )->a( n = `icon` v = `sap-icon://cart`
            )->tag( `SegmentedButtonItem`
                )->a( n = `key`  v = cs_mode-putaway
                )->a( n = `text` v = `Putaway`
                )->a( n = `icon` v = `sap-icon://inbox` ).

    form->tag( `Label`
        )->a( n = `text`     v = `Goods for putaway wait in storage type`
        )->a( n = `labelFor` v = `receipt_type`
        )->a( n = `class`    v = `sapUiSmallMarginTop` ).
    form->tag( `Input`
        )->a( n = `id`    v = `receipt_type`
        )->a( n = `value` v = client->_bind( receipt_type )
        )->a( n = `width` v = `6rem` ).

    form->tag( `Button`
        )->a( n = `text`  v = `Start (F2)`
        )->a( n = `type`  v = `Emphasized`
        )->a( n = `icon`  v = `sap-icon://begin`
        )->a( n = `class` v = `sapUiSmallMarginTop`
        )->a( n = `press` v = client->_event( `SIGN_ON` ) ).

  ENDMETHOD.

  METHOD view_pick.

    DATA(box) = zcerp_cl_99_showcase=>workspace( page = page app = `ZCERP_CL_EWM_LIFT_APP` handheld = abap_true ).

    strip->set_output( client      = client
                       view        = box
                       style_class = `sapUiSmallMarginBottom` ).

    DATA(row) = box->ele( `HBox`
        )->a( n = `wrap`    v = `Wrap`
        )->a( n = `visible` v = client->_bind( has_task ) ).

    DATA(left) = row->ele( `VBox`
        )->a( n = `width` v = `26rem`
        )->a( n = `class` v = `sapUiSmallMarginEnd` ).

    left->tag( `Title`
        )->a( n = `text`       v = client->_bind( stop_title )
        )->a( n = `titleStyle` v = `H5` ).
    left->tag( `Text`
        )->a( n = `text`  v = client->_bind( stop_text )
        )->a( n = `class` v = `sapUiSmallMarginBottom` ).
    left->tag( `Title`
        )->a( n = `text`       v = client->_bind( task_title )
        )->a( n = `titleStyle` v = client->_bind( title_style )
        )->a( n = `wrapping`   v = `true` ).
    left->tag( `Text`
        )->a( n = `text` v = client->_bind( task_text ) ).
    left->tag( `ObjectStatus`
        )->a( n = `text`  v = client->_bind( task_target )
        )->a( n = `icon`  v = `sap-icon://shipping-status`
        )->a( n = `state` v = `Information`
        )->a( n = `class` v = `sapUiTinyMarginTop` ).

    left->tag( `Label`
        )->a( n = `text`     v = `Compartment`
        )->a( n = `class`    v = `sapUiSmallMarginTop` ).
    z2ui5_cl_cci_scan_input=>render(
        view          = left
        id            = `scan`
        value         = client->_bind( scan )
        placeholder   = `Scan the compartment`
        selectonfocus = `true`
        submit        = client->_event( `SCAN` ) ).
    left->tag( `Label`
        )->a( n = `text`     v = `Quantity taken`
        )->a( n = `labelFor` v = `quantity` ).
    left->tag( `Input`
        )->a( n = `id`     v = `quantity`
        )->a( n = `value`  v = client->_bind( quantity )
        )->a( n = `type`   v = `Number`
        )->a( n = `submit` v = client->_event( `CONFIRM` ) ).

    view_tray( row->ele( `VBox` )->a( n = `width` v = `40rem` ) ).

    box->ele( `Table`
        )->a( n = `items`   v = client->_bind( t_line )
        )->a( n = `visible` v = client->_bind( has_task )
        )->a( n = `class`   v = `sapUiSmallMarginTop`
        )->ele( `headerToolbar`
            )->ele( `Toolbar`
                )->tag( `Title`
                    )->a( n = `text` v = `Tasks of this stop`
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
                    )->a( n = `text` v = `Quantity`
            )->end(
            )->ele( `Column`
                )->tag( `Text`
                    )->a( n = `text` v = `Into`
            )->end(
            )->ele( `Column`
                )->tag( `Text`
                    )->a( n = `text` v = `State`
            )->end(
        )->end(
        )->ele( `items`
            )->ele( `ColumnListItem`
                )->ele( `cells`
                    )->tag( `Text`
                        )->a( n = `text` v = `{COMPARTMENT}`
                    )->tag( `ObjectIdentifier`
                        )->a( n = `title` v = `{PRODUCT}`
                        )->a( n = `text` v = `{DESCRIPTION}`
                    )->tag( `Text`
                        )->a( n = `text` v = `{QUANTITY}`
                    )->tag( `Text`
                        )->a( n = `text` v = `{TARGET}`
                    )->tag( `ObjectStatus`
                        )->a( n = `text` v = `{STATE_TEXT}`
                        )->a( n = `state` v = `{STATE}` ).

    footer->tag( `Button`
        )->a( n = `text`  v = `Sign off (F8)`
        )->a( n = `icon`  v = `sap-icon://log`
        )->a( n = `press` v = client->_event( `SIGN_OFF` ) ).
    footer->tag( `Button`
        )->a( n = `text`    v = `Send tray back (F7)`
        )->a( n = `icon`    v = `sap-icon://undo`
        )->a( n = `enabled` v = client->_bind( has_task )
        )->a( n = `press`   v = client->_event( `TRAY_BACK` ) ).
    footer->tag( `Button`
        )->a( n = `text`    v = `Compartment empty (F4)`
        )->a( n = `enabled` v = client->_bind( has_task )
        )->a( n = `press`   v = client->_event( `EMPTY` ) ).
    footer->tag( `ToolbarSpacer` ).
    footer->tag( `Button`
        )->a( n = `text`    v = `Skip (F3)`
        )->a( n = `enabled` v = client->_bind( has_task )
        )->a( n = `press`   v = client->_event( `SKIP` ) ).
    footer->tag( `Button`
        )->a( n = `text`    v = `Confirm (F2)`
        )->a( n = `type`    v = `Emphasized`
        )->a( n = `icon`    v = `sap-icon://accept`
        )->a( n = `enabled` v = client->_bind( can_confirm )
        )->a( n = `press`   v = client->_event( `CONFIRM` ) ).

  ENDMETHOD.

  METHOD view_putaway.

    DATA(box) = zcerp_cl_99_showcase=>workspace( page = page app = `ZCERP_CL_EWM_LIFT_APP` handheld = abap_true ).

    strip->set_output( client      = client
                       view        = box
                       style_class = `sapUiSmallMarginBottom` ).

    DATA(row) = box->ele( `HBox`
        )->a( n = `wrap` v = `Wrap` ).

    DATA(left) = row->ele( `VBox`
        )->a( n = `width` v = `26rem`
        )->a( n = `class` v = `sapUiSmallMarginEnd` ).

    left->tag( `Label`
        )->a( n = `text` v = `Label (product|batch|quantity)` ).
    z2ui5_cl_cci_scan_input=>render(
        view          = left
        id            = `label`
        value         = client->_bind( label )
        placeholder   = `Scan the label of the goods`
        selectonfocus = `true`
        submit        = client->_event( `LABEL` ) ).
    left->tag( `Button`
        )->a( n = `text`    v = `Sample label`
        )->a( n = `icon`    v = `sap-icon://bar-code`
        )->a( n = `visible` v = client->_bind( has_sample )
        )->a( n = `press`   v = client->_event( `SAMPLE_LABEL` ) ).

    DATA(goods) = left->ele( `VBox`
        )->a( n = `visible` v = client->_bind( has_goods )
        )->a( n = `class`   v = `sapUiSmallMarginTop` ).
    goods->tag( `Title`
        )->a( n = `text`       v = client->_bind( goods_title )
        )->a( n = `titleStyle` v = client->_bind( title_style )
        )->a( n = `wrapping`   v = `true` ).
    goods->tag( `Text`
        )->a( n = `text` v = client->_bind( goods_text ) ).
    goods->tag( `Label`
        )->a( n = `text`     v = `Compartment`
        )->a( n = `class`    v = `sapUiSmallMarginTop` ).
    z2ui5_cl_cci_scan_input=>render(
        view          = goods
        id            = `put_scan`
        value         = client->_bind( scan )
        placeholder   = `Scan the compartment`
        selectonfocus = `true`
        submit        = client->_event( `SCAN` ) ).

    view_tray( row->ele( `VBox` )->a( n = `width` v = `40rem` )->a( n = `visible` v = client->_bind( has_goods ) ) ).

    footer->tag( `Button`
        )->a( n = `text`  v = `Sign off (F8)`
        )->a( n = `icon`  v = `sap-icon://log`
        )->a( n = `press` v = client->_event( `SIGN_OFF` ) ).
    footer->tag( `Button`
        )->a( n = `text`    v = `Clear the label`
        )->a( n = `enabled` v = client->_bind( has_goods )
        )->a( n = `press`   v = client->_event( `CLEAR` ) ).
    footer->tag( `ToolbarSpacer` ).
    footer->tag( `Button`
        )->a( n = `text`    v = `Another compartment (F3)`
        )->a( n = `enabled` v = client->_bind( has_goods )
        )->a( n = `press`   v = client->_event( `SKIP` ) ).
    footer->tag( `Button`
        )->a( n = `text`    v = `Confirm (F2)`
        )->a( n = `type`    v = `Emphasized`
        )->a( n = `icon`    v = `sap-icon://accept`
        )->a( n = `enabled` v = client->_bind( can_confirm )
        )->a( n = `press`   v = client->_event( `CONFIRM` ) ).

  ENDMETHOD.

  METHOD view_tray.

    box->tag( `Title`
        )->a( n = `text` v = client->_bind( tray_title ) ).

    z2ui5_cl_cci_floor_plan=>render(
        view          = box
        items         = client->_bind( t_item )
        areas         = client->_bind( t_area )
        selectionmode = z2ui5_cl_cci_floor_plan=>cs_selection_mode-none
        zoomable      = `false`
        height        = `260px`
        itempress     = client->_event( val = `TAP`
                                        arg = `${$parameters>/key}` ) ).

    box->tag( `Text`
        )->a( n = `text`  v = `A tap on a compartment is the same as scanning it.`
        )->a( n = `class` v = `sapUiTinyMarginTop` ).

  ENDMETHOD.

  METHOD keys_set.

    DATA lt_key TYPE STANDARD TABLE OF string_table WITH EMPTY KEY.

    CASE mode.
      WHEN cs_mode-sign_on.
        lt_key = VALUE #( ( VALUE #( ( `F2` ) ( `SIGN_ON` ) ) ) ).
      WHEN cs_mode-pick.
        lt_key = VALUE #( ( VALUE #( ( `F2` ) ( `CONFIRM` ) ) )
                          ( VALUE #( ( `F3` ) ( `SKIP` ) ) )
                          ( VALUE #( ( `F4` ) ( `EMPTY` ) ) )
                          ( VALUE #( ( `F7` ) ( `TRAY_BACK` ) ) )
                          ( VALUE #( ( `F8` ) ( `SIGN_OFF` ) ) ) ).
      WHEN cs_mode-putaway.
        lt_key = VALUE #( ( VALUE #( ( `F2` ) ( `CONFIRM` ) ) )
                          ( VALUE #( ( `F3` ) ( `SKIP` ) ) )
                          ( VALUE #( ( `F8` ) ( `SIGN_OFF` ) ) ) ).
    ENDCASE.

    " the keys belong to the running app: they are set with every view
    LOOP AT lt_key INTO DATA(lt_arg).
      client->follow_up_action( val   = z2ui5_if_client=>cs_event-keyboard_shortcut
                                t_arg = lt_arg ).
    ENDLOOP.

  ENDMETHOD.

  METHOD on_event.

    CASE client->get_event( ).
      WHEN `LOAD`.
        warehouse    = to_upper( condense( warehouse ) ).
        storage_type = to_upper( condense( storage_type ) ).
        workplaces_load( ).
      WHEN `SIGN_ON`.
        IF mode = cs_mode-sign_on.
          sign_on( ).
        ENDIF.
      WHEN `SIGN_OFF`.
        sign_off( ).
      WHEN `LARGE`.
        title_style = COND #( WHEN large = abap_true THEN `H1` ELSE `H3` ).
      WHEN `SCAN`.
        compartment_scanned( to_upper( condense( scan ) ) ).
      WHEN `TAP`.
        compartment_scanned( client->get_event_arg( ) ).
      WHEN `CONFIRM`.
        IF mode = cs_mode-pick AND can_confirm = abap_true.
          task_confirm( ).
        ELSEIF mode = cs_mode-putaway AND can_confirm = abap_true.
          putaway_confirm( ).
        ENDIF.
      WHEN `SKIP`.
        IF mode = cs_mode-pick AND has_task = abap_true.
          INSERT task_current( )-task INTO TABLE mt_skipped.
          task_next( ).
        ELSEIF mode = cs_mode-putaway AND has_goods = abap_true.
          place_other( ).
        ENDIF.
      WHEN `EMPTY`.
        IF mode = cs_mode-pick AND has_task = abap_true.
          task_confirm( empty = abap_true ).
        ENDIF.
      WHEN `TRAY_BACK`.
        IF mode = cs_mode-pick AND has_task = abap_true.
          stop_leave( ).
        ENDIF.
      WHEN `LABEL`.
        label_scanned( ).
      WHEN `SAMPLE_LABEL`.
        label = sample( `EWM_LIFT_LABEL` ).
        label_scanned( ).
      WHEN `CLEAR`.
        goods_clear( ).
        strip->set( `Scan the label of the goods.` ).
    ENDCASE.

    view_display( ).

  ENDMETHOD.

  METHOD workplaces_load.

    CLEAR: t_workplace, has_workplaces, mt_tray, mt_cmp, mt_stock, mt_workplace.

    IF lifts_load( ) = abap_false.
      RETURN.
    ENDIF.
    LOOP AT mt_workplace INTO DATA(ls_workplace).
      INSERT VALUE #( key  = ls_workplace-workplace
                      text = |{ ls_workplace-workplace } - lift { ls_workplace-lift }, opening { ls_workplace-opening }| )
             INTO TABLE t_workplace.
    ENDLOOP.
    IF t_workplace IS INITIAL.
      strip->set( val  = |No work center stands at an opening of the lifts of storage type { storage_type }.|
                  type = `Warning` ).
      RETURN.
    ENDIF.
    has_workplaces = abap_true.
    IF workplace IS INITIAL OR NOT line_exists( t_workplace[ key = workplace ] ).
      workplace = t_workplace[ 1 ]-key.
    ENDIF.
    strip->set( `Choose the work center and the work, then start.` ).

  ENDMETHOD.

  METHOD lifts_load.

    source_get( )->lifts_read( EXPORTING warehouse    = warehouse
                                         storage_type = storage_type
                               IMPORTING trays        = mt_tray
                                         compartments = mt_cmp
                                         stock        = mt_stock
                                         workplaces   = mt_workplace
                                         messages     = DATA(lt_message) ).
    IF lt_message IS NOT INITIAL.
      strip->set_texts( val  = lt_message
                        type = `Error` ).
      RETURN.
    ENDIF.
    result = abap_true.

  ENDMETHOD.

  METHOD sign_on.

    READ TABLE mt_workplace INTO DATA(ls_workplace) WITH KEY workplace = workplace.
    IF sy-subrc <> 0.
      strip->set( val  = `Choose the work center you stand at.`
                  type = `Warning` ).
      RETURN.
    ENDIF.
    mv_lift    = ls_workplace-lift.
    mv_opening = ls_workplace-opening.
    t_area     = zcerp_cl_ewm_lift_model=>tray_areas( ).

    IF process = cs_mode-putaway.
      receipt_type = to_upper( condense( receipt_type ) ).
      IF receipt_type IS INITIAL.
        strip->set( val  = `Enter the storage type the goods for putaway wait in.`
                    type = `Warning` ).
        RETURN.
      ENDIF.
      mode       = cs_mode-putaway.
      page_title = |Putaway - lift { mv_lift }, work center { workplace }|.
      goods_clear( ).
      strip->set( `Scan the label of the goods.` ).
    ELSE.
      mode       = cs_mode-pick.
      page_title = |Pick - lift { mv_lift }, work center { workplace }|.
      stops_load( ).
    ENDIF.

  ENDMETHOD.

  METHOD sign_off.

    mode       = cs_mode-sign_on.
    page_title = `Lift workplace`.
    CLEAR: mt_stop, mv_stop, mv_index, mt_done, mt_skipped, has_task, t_line, t_item, scan, quantity,
           can_confirm, large.
    title_style = `H3`.
    goods_clear( ).
    strip->set( |Signed off from { workplace }.| ).

  ENDMETHOD.

  METHOD stops_load.

    CLEAR: mt_stop, mv_stop, mv_index, mt_done, mt_skipped.

    IF lifts_load( ) = abap_false.
      has_task = abap_false.
      RETURN.
    ENDIF.
    source_get( )->tasks_read( EXPORTING warehouse    = warehouse
                                         storage_type = storage_type
                               IMPORTING tasks        = DATA(lt_task)
                                         messages     = DATA(lt_message) ).
    IF lt_message IS NOT INITIAL.
      strip->set_texts( val  = lt_message
                        type = `Error` ).
      has_task = abap_false.
      RETURN.
    ENDIF.

    mt_stop = zcerp_cl_ewm_lift_model=>stops( tasks = lt_task
                                              lift  = mv_lift ).
    IF mt_stop IS INITIAL.
      has_task = abap_false.
      CLEAR: t_item, t_line, can_confirm.
      tray_title = ``.
      strip->set( val  = |Lift { mv_lift } has no open work.|
                  type = `Success` ).
      RETURN.
    ENDIF.
    mv_stop  = 1.
    mv_index = 1.
    task_show( ).

  ENDMETHOD.

  METHOD task_current.

    READ TABLE mt_stop INTO DATA(ls_stop) INDEX mv_stop.
    IF sy-subrc = 0 AND mv_index <= lines( ls_stop-tasks ).
      result = ls_stop-tasks[ mv_index ].
    ENDIF.

  ENDMETHOD.

  METHOD task_show.

    READ TABLE mt_stop INTO DATA(ls_stop) INDEX mv_stop.
    IF sy-subrc <> 0.
      stops_load( ).
      RETURN.
    ENDIF.
    DATA(ls_task) = task_current( ).
    DATA(lv_target) = zcerp_cl_ewm_lift_model=>compartment_of( bin          = ls_stop-tray
                                                               product      = ls_task-product
                                                               compartments = mt_cmp ).

    has_task    = abap_true.
    can_confirm = abap_false.
    CLEAR scan.
    quantity    = zcerp_cl_ewm_lift_model=>amount_text( ls_task-quantity ).
    stop_title  = |Stop { mv_stop } of { lines( mt_stop ) } - tray { ls_stop-tray } at opening { mv_opening }|.
    stop_text   = |{ lines( ls_stop-tasks ) } task(s) for { ls_stop-orders }|.
    task_title  = |{ zcerp_cl_ewm_lift_model=>amount_text( amount = ls_task-quantity
                                                          unit   = ls_task-unit ) } { ls_task-product }|
                  && COND #( WHEN lv_target IS NOT INITIAL THEN | from { lv_target }| ).
    task_text   = condense( |{ ls_task-description }{ COND #( WHEN ls_task-batch IS NOT INITIAL
                                                               THEN |, batch { ls_task-batch }| ) }| ).
    task_target = COND #( WHEN ls_task-dest_hu IS NOT INITIAL
                          THEN |Into tote { ls_task-dest_hu } (order { ls_task-warehouse_order })|
                          WHEN ls_task-kind = zcerp_cl_ewm_lift_source_live=>cs_kind-move
                          THEN |Replenishment to { ls_task-dest_bin }|
                          ELSE |To { ls_task-dest_bin }| ).
    tray_title  = |Tray { ls_stop-tray } from above|.
    t_item      = zcerp_cl_ewm_lift_model=>tray_items( bin          = ls_stop-tray
                                                       compartments = mt_cmp
                                                       stock        = mt_stock
                                                       target       = lv_target ).

    CLEAR t_line.
    LOOP AT ls_stop-tasks INTO DATA(ls_other).
      DATA(lv_done)    = xsdbool( line_exists( mt_done[ table_line = ls_other-task ] ) ).
      DATA(lv_skipped) = xsdbool( line_exists( mt_skipped[ table_line = ls_other-task ] ) ).
      INSERT VALUE #( task        = ls_other-task
                      product     = ls_other-product
                      description = ls_other-description
                      compartment = zcerp_cl_ewm_lift_model=>compartment_of( bin          = ls_stop-tray
                                                                            product      = ls_other-product
                                                                            compartments = mt_cmp )
                      quantity    = zcerp_cl_ewm_lift_model=>amount_text( amount = ls_other-quantity
                                                                          unit   = ls_other-unit )
                      target      = COND #( WHEN ls_other-dest_hu IS NOT INITIAL THEN |Tote { ls_other-dest_hu }|
                                            ELSE ls_other-dest_bin )
                      state       = COND #( WHEN lv_done = abap_true THEN `Success`
                                            WHEN lv_skipped = abap_true THEN `Warning`
                                            WHEN sy-tabix = mv_index THEN `Information`
                                            ELSE `None` )
                      state_text  = COND #( WHEN lv_done = abap_true THEN `Done`
                                            WHEN lv_skipped = abap_true THEN `Skipped`
                                            WHEN sy-tabix = mv_index THEN `Now`
                                            ELSE `Open` ) ) INTO TABLE t_line.
    ENDLOOP.

    strip->set( COND #( WHEN lv_target IS INITIAL
                        THEN |No compartment of tray { ls_stop-tray } holds { ls_task-product } - scan the tray.|
                        ELSE |Scan compartment { lv_target } and take the quantity.| ) ).

  ENDMETHOD.

  METHOD compartment_scanned.

    DATA(lv_value) = to_upper( condense( value ) ).
    scan = lv_value.

    IF mode = cs_mode-pick AND has_task = abap_true.
      DATA(ls_stop) = VALUE #( mt_stop[ mv_stop ] OPTIONAL ).
      DATA(ls_task) = task_current( ).
      DATA(lv_target) = zcerp_cl_ewm_lift_model=>compartment_of( bin          = ls_stop-tray
                                                                 product      = ls_task-product
                                                                 compartments = mt_cmp ).
      " a tray without the compartment of the product is confirmed by its bin
      IF lv_value = lv_target OR ( lv_target IS INITIAL AND lv_value = ls_stop-tray ).
        can_confirm = abap_true.
        strip->set( val  = |Right compartment - take { quantity } { ls_task-unit } and confirm (F2).|
                    type = `Success` ).
      ELSE.
        can_confirm = abap_false.
        strip->set( val  = |{ lv_value } is not the compartment of the task - it is { lv_target }.|
                    type = `Error` ).
      ENDIF.
    ELSEIF mode = cs_mode-putaway AND has_goods = abap_true.
      IF lv_value = ms_place-id.
        can_confirm = abap_true.
        strip->set( val  = |Right compartment - put the goods in and confirm (F2).|
                    type = `Success` ).
      ELSE.
        can_confirm = abap_false.
        strip->set( val  = |{ lv_value } is not the compartment proposed - it is { ms_place-id }.|
                    type = `Error` ).
      ENDIF.
    ENDIF.

  ENDMETHOD.

  METHOD task_confirm.

    DATA lv_quantity TYPE zcerp_if_ewm_lift_source=>ty_amount.
    DATA lv_valid    TYPE abap_bool.

    DATA(ls_task) = task_current( ).
    IF empty = abap_true.
      lv_quantity = 0.
    ELSE.
      quantity_of( EXPORTING text     = quantity
                   IMPORTING quantity = lv_quantity
                             valid    = lv_valid ).
      IF lv_valid = abap_false.
        strip->set( val  = |Enter the quantity taken - at most { zcerp_cl_ewm_lift_model=>amount_text( ls_task-quantity ) }.|
                    type = `Error` ).
        RETURN.
      ENDIF.
    ENDIF.

    source_get( )->task_confirm( EXPORTING warehouse = warehouse
                                           task      = ls_task
                                           quantity  = lv_quantity
                                 IMPORTING messages  = DATA(lt_message) ).
    IF lt_message IS NOT INITIAL.
      strip->set_texts( val  = lt_message
                        type = `Error` ).
      RETURN.
    ENDIF.

    INSERT ls_task-task INTO TABLE mt_done.
    DATA(lv_text) = COND string(
        WHEN empty = abap_true
        THEN |Task { ls_task-task }: the compartment was empty - posted as a difference.|
        WHEN lv_quantity < ls_task-quantity
        THEN |Task { ls_task-task } confirmed with { zcerp_cl_ewm_lift_model=>amount_text( lv_quantity ) } - the difference is posted.|
        ELSE |Task { ls_task-task } confirmed.| ).
    task_next( ).
    strip->set( val  = |{ lv_text } { strip->mv_text }|
                type = `Success` ).

  ENDMETHOD.

  METHOD task_next.

    DATA(ls_stop) = VALUE #( mt_stop[ mv_stop ] OPTIONAL ).
    " the next task of the stop that is neither done nor skipped
    DO lines( ls_stop-tasks ) TIMES.
      mv_index = mv_index + 1.
      IF mv_index > lines( ls_stop-tasks ).
        EXIT.
      ENDIF.
      DATA(ls_task) = ls_stop-tasks[ mv_index ].
      IF NOT line_exists( mt_done[ table_line = ls_task-task ] )
         AND NOT line_exists( mt_skipped[ table_line = ls_task-task ] ).
        task_show( ).
        RETURN.
      ENDIF.
    ENDDO.

    " the stop is done: the tray goes back, the next one comes
    stop_leave( ).

  ENDMETHOD.

  METHOD stop_leave.

    mv_stop  = mv_stop + 1.
    mv_index = 1.
    IF mv_stop > lines( mt_stop ).
      " every stop was served: the work is read anew - skipped tasks come again
      stops_load( ).
      RETURN.
    ENDIF.
    task_show( ).

  ENDMETHOD.

  METHOD label_scanned.

    " the goods before are forgotten, the label just scanned is kept
    DATA(lv_label) = label.
    goods_clear( ).
    label    = lv_label.
    ms_label = zcerp_cl_ewm_lift_model=>label_split( label ).
    IF ms_label-error IS NOT INITIAL.
      strip->set( val  = ms_label-error
                  type = `Error` ).
      RETURN.
    ENDIF.

    " where the goods wait
    source_get( )->waiting_read( EXPORTING warehouse    = warehouse
                                           storage_type = receipt_type
                                           product      = ms_label-product
                                           batch        = ms_label-batch
                                 IMPORTING stock        = DATA(lt_waiting)
                                           messages     = DATA(lt_message) ).
    IF lt_message IS NOT INITIAL.
      strip->set_texts( val  = lt_message
                        type = `Error` ).
      RETURN.
    ENDIF.
    READ TABLE lt_waiting INTO DATA(ls_waiting) INDEX 1.
    IF sy-subrc <> 0 OR ls_waiting-quantity < ms_label-quantity.
      strip->set( val  = |No { zcerp_cl_ewm_lift_model=>amount_text( ms_label-quantity ) } of { ms_label-product } { ms_label-batch } wait in storage type { receipt_type }.|
                  type = `Error` ).
      RETURN.
    ENDIF.
    mv_from_bin = ls_waiting-bin.
    mv_unit     = ls_waiting-unit.

    IF lifts_load( ) = abap_false.
      RETURN.
    ENDIF.
    ms_place = zcerp_cl_ewm_lift_model=>putaway_place( product      = ms_label-product
                                                       lift         = mv_lift
                                                       trays        = mt_tray
                                                       compartments = mt_cmp
                                                       stock        = mt_stock ).
    IF ms_place IS INITIAL.
      strip->set( val  = |Lift { mv_lift } has no compartment for { ms_label-product } - none holds it, none is free.|
                  type = `Error` ).
      RETURN.
    ENDIF.

    has_goods   = abap_true.
    goods_title = |{ zcerp_cl_ewm_lift_model=>amount_text( amount = ms_label-quantity
                                                          unit   = mv_unit ) } { ms_label-product } into { ms_place-id }|.
    goods_text  = condense( |{ ls_waiting-description }{ COND #( WHEN ms_label-batch IS NOT INITIAL
                                                                THEN |, batch { ms_label-batch }| ) }, from { mv_from_bin }| ).
    tray_title  = |Tray { ms_place-bin } from above|.
    t_item      = zcerp_cl_ewm_lift_model=>tray_items( bin          = ms_place-bin
                                                       compartments = mt_cmp
                                                       stock        = mt_stock
                                                       target       = ms_place-id ).
    strip->set( |Tray { ms_place-bin } comes to the opening - scan compartment { ms_place-id }.| ).

  ENDMETHOD.

  METHOD place_other.

    DATA lt_free TYPE zcerp_if_ewm_lift_source=>ty_t_compartment.

    " the free compartments of the lift, tray by tray: the next one after the
    " compartment proposed - the first, when that one held the product already
    LOOP AT mt_tray INTO DATA(ls_tray) WHERE lift = mv_lift AND putaway_block = abap_false.
      INSERT LINES OF zcerp_cl_ewm_lift_model=>free_compartments( bin          = ls_tray-bin
                                                                  compartments = mt_cmp
                                                                  stock        = mt_stock ) INTO TABLE lt_free.
    ENDLOOP.
    READ TABLE lt_free TRANSPORTING NO FIELDS WITH KEY bin = ms_place-bin id = ms_place-id.
    DATA(lv_next) = COND i( WHEN sy-subrc = 0 THEN sy-tabix + 1 ELSE 1 ).
    READ TABLE lt_free INTO DATA(ls_free) INDEX lv_next.
    IF sy-subrc <> 0.
      strip->set( val  = |Lift { mv_lift } has no other free compartment.|
                  type = `Warning` ).
      RETURN.
    ENDIF.
    ms_place = VALUE #( bin = ls_free-bin id = ls_free-id ).

    can_confirm = abap_false.
    CLEAR scan.
    goods_title = |{ zcerp_cl_ewm_lift_model=>amount_text( amount = ms_label-quantity
                                                          unit   = mv_unit ) } { ms_label-product } into { ms_place-id }|.
    tray_title  = |Tray { ms_place-bin } from above|.
    t_item      = zcerp_cl_ewm_lift_model=>tray_items( bin          = ms_place-bin
                                                       compartments = mt_cmp
                                                       stock        = mt_stock
                                                       target       = ms_place-id ).
    strip->set( |Tray { ms_place-bin } comes to the opening - scan compartment { ms_place-id }.| ).

  ENDMETHOD.

  METHOD putaway_confirm.

    source_get( )->putaway( EXPORTING warehouse = warehouse
                                      product   = ms_label-product
                                      batch     = ms_label-batch
                                      quantity  = ms_label-quantity
                                      unit      = mv_unit
                                      from_bin  = mv_from_bin
                                      to_bin    = ms_place-bin
                            IMPORTING task      = DATA(lv_task)
                                      messages  = DATA(lt_message) ).
    IF lt_message IS NOT INITIAL.
      strip->set_texts( val  = lt_message
                        type = `Error` ).
      RETURN.
    ENDIF.

    " a free compartment now holds the product
    READ TABLE mt_cmp ASSIGNING FIELD-SYMBOL(<ls_cmp>) WITH KEY bin = ms_place-bin id = ms_place-id.
    IF sy-subrc = 0 AND <ls_cmp>-product IS INITIAL.
      <ls_cmp>-product = ms_label-product.
      source_get( )->trays_save( EXPORTING warehouse    = warehouse
                                           trays        = VALUE #( FOR t IN mt_tray WHERE ( bin = ms_place-bin ) ( t ) )
                                           compartments = VALUE #( FOR c IN mt_cmp WHERE ( bin = ms_place-bin ) ( c ) )
                                 IMPORTING messages     = lt_message ).
    ENDIF.

    DATA(lv_text) = |{ zcerp_cl_ewm_lift_model=>amount_text( amount = ms_label-quantity
                                                            unit   = mv_unit ) } { ms_label-product } put away into {
                     ms_place-bin } { ms_place-id } (task { lv_task }).|.
    goods_clear( ).
    lifts_load( ).
    strip->set( val  = |{ lv_text } Scan the next label.|
                type = `Success` ).

  ENDMETHOD.

  METHOD goods_clear.

    CLEAR: ms_label, ms_place, mv_from_bin, mv_unit, has_goods, goods_title, goods_text, label, scan, t_item,
           can_confirm, tray_title.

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

  METHOD source_get.

    " one source: what it reads - a system or the sample data - is said by
    " zcerp_cl_99_app_source at the start of the roundtrip
    IF mo_source IS NOT BOUND.
      mo_source = NEW zcerp_cl_ewm_lift_source_live( ).
    ENDIF.
    result = mo_source.

  ENDMETHOD.

ENDCLASS.
