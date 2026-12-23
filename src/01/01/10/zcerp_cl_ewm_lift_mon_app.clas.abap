"! <p class="shorttext synchronized" lang="en">Vertical lifts - lift monitor</p>
"!
"! Start with: <em>?app_start=zcerp_cl_ewm_lift_mon_app</em>
"! (with <em>&source=demo</em> for the sample warehouse, without a system;
"! <em>&warehouse=...</em> and <em>&storage_type=...</em> to load at once)
"!
"! The lifts of a storage type at a glance, read only:
"! <ul>
"! <li>The lifts from the side: every tray of the front column with its
"! height, filled as far as its compartments hold goods. A high tray that
"! holds little gives room away - it is marked, and the switch shows only
"! those. A tap on a tray shows what lies on it.</li>
"! <li>The open orders of the lifts: lifts and trays each needs, its lines,
"! the kind of work and the age of the oldest task - the oldest first.</li>
"! </ul>
"! The lifts and the work come from a <em>zcerp_if_ewm_lift_source</em>:
"! zcerp_cl_ewm_lift_source_live. With <em>source=demo</em> business-api
"! answers with its mock - the vertical lifts 0030 of the sample warehouse
"! W100. What is calculated is zcerp_cl_ewm_lift_model. The screen and the
"! code are English.
CLASS zcerp_cl_ewm_lift_mon_app DEFINITION
  INHERITING FROM zcerp_cl_99_app
  PUBLIC
  FINAL
  CREATE PUBLIC.

  PUBLIC SECTION.

    " One quant of the tray tapped, as the list shows it
    TYPES:
      BEGIN OF ty_s_content,
        compartment TYPE string,
        product     TYPE string,
        description TYPE string,
        batch       TYPE string,
        quantity    TYPE string,
        weight      TYPE string,
        age         TYPE string,
      END OF ty_s_content.
    TYPES ty_t_content TYPE STANDARD TABLE OF ty_s_content WITH EMPTY KEY.

    " One open order, as the list shows it
    TYPES:
      BEGIN OF ty_s_order_line,
        warehouse_order TYPE string,
        lifts           TYPE string,
        trays           TYPE i,
        lines           TYPE i,
        kind            TYPE string,
        age             TYPE string,
        state           TYPE string,
      END OF ty_s_order_line.
    TYPES ty_t_order_line TYPE STANDARD TABLE OF ty_s_order_line WITH EMPTY KEY.

    " ONLY bound data here - PUBLIC attributes are serialized every roundtrip
    DATA warehouse    TYPE string.
    DATA storage_type TYPE string.
    DATA has_lifts    TYPE abap_bool.
    DATA lifts_title  TYPE string.
    DATA only_waste   TYPE abap_bool.
    DATA waste_text   TYPE string.
    DATA t_item       TYPE z2ui5_cl_cci_floor_plan=>ty_t_item.
    DATA t_area       TYPE z2ui5_cl_cci_floor_plan=>ty_t_area.
    DATA tray_title   TYPE string.
    DATA has_tray     TYPE abap_bool.
    DATA t_content    TYPE ty_t_content.
    DATA orders_title TYPE string.
    DATA t_order      TYPE ty_t_order_line.

    "! The contents of a tray: each quant with the compartment that holds it
    CLASS-METHODS contents
      IMPORTING
        bin           TYPE string
        compartments  TYPE zcerp_if_ewm_lift_source=>ty_t_compartment
        stock         TYPE zcerp_if_ewm_lift_source=>ty_t_stock
      RETURNING
        VALUE(result) TYPE ty_t_content.

    "! The trays that give room away
    CLASS-METHODS waste_count
      IMPORTING
        trays         TYPE zcerp_if_ewm_lift_source=>ty_t_tray
        compartments  TYPE zcerp_if_ewm_lift_source=>ty_t_compartment
        stock         TYPE zcerp_if_ewm_lift_source=>ty_t_stock
      RETURNING
        VALUE(result) TYPE i.

  PROTECTED SECTION.
    METHODS app_main REDEFINITION.
    DATA client    TYPE REF TO z2ui5_if_client.
    " the tray selected on the plan, not bound
    DATA tray      TYPE string.
    DATA mo_source TYPE REF TO zcerp_if_ewm_lift_source.
    DATA mt_tray   TYPE zcerp_if_ewm_lift_source=>ty_t_tray.
    DATA mt_cmp    TYPE zcerp_if_ewm_lift_source=>ty_t_compartment.
    DATA mt_stock  TYPE zcerp_if_ewm_lift_source=>ty_t_stock.

    METHODS view_display.
    METHODS on_event.
    METHODS lifts_load.
    METHODS side_show.
    METHODS tray_show.
    METHODS source_get
      RETURNING
        VALUE(result) TYPE REF TO zcerp_if_ewm_lift_source.

  PRIVATE SECTION.
ENDCLASS.


CLASS zcerp_cl_ewm_lift_mon_app IMPLEMENTATION.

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
        )->a( n = `xmlns:core` v = `sap.ui.core`
        )->a( n = `xmlns:mvc`  v = `sap.ui.core.mvc` ).

    z2ui5_cl_cci=>xmlns( root ).

    DATA(page) = root->a( n = `displayBlock` v = `true`
        )->a( n = `height`       v = `100%`

        )->ele( `Page`
            )->a( n = `class` v = `erpPage erpWork` ).
    zcerp_cl_99_showcase=>toolbar( page = page title = `AI ERP Showcase` icon = `sap-icon://factory`
        back = COND #( WHEN client->check_app_prev_stack( ) = abap_true THEN client->_event_nav_app_leave( ) ) ).

    DATA(box) = zcerp_cl_99_showcase=>workspace( page = page app = `ZCERP_CL_EWM_LIFT_MON_APP`
        title = `Lift monitor` ).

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
            )->a( n = `text`  v = `Refresh`
            )->a( n = `icon`  v = `sap-icon://refresh`
            )->a( n = `press` v = client->_event( `LOAD` ) ).

    DATA(body) = box->ele( `VBox`
        )->a( n = `visible` v = client->_bind( has_lifts )
        )->a( n = `class`   v = `sapUiMediumMarginTop` ).

    body->ele( `HBox`
        )->a( n = `alignItems` v = `Center`
        )->a( n = `wrap`       v = `Wrap`
        )->tag( `Title`
            )->a( n = `text`  v = client->_bind( lifts_title )
            )->a( n = `class` v = `sapUiSmallMarginEnd`
        )->tag( `Switch`
            )->a( n = `state`  v = client->_bind( only_waste )
            )->a( n = `change` v = client->_event( `WASTE` )
        )->tag( `Text`
            )->a( n = `text`  v = client->_bind( waste_text )
            )->a( n = `class` v = `sapUiTinyMarginBegin` ).

    z2ui5_cl_cci_floor_plan=>render(
        view          = body
        items         = client->_bind( t_item )
        areas         = client->_bind( t_area )
        selectionmode = z2ui5_cl_cci_floor_plan=>cs_selection_mode-none
        height        = `420px`
        itempress     = client->_event( val = `TRAY`
                                        arg = `${$parameters>/key}` ) ).

    body->tag( `Text`
        )->a( n = `text`  v = `The front column of each lift from the side; a tap on a tray shows what lies on it.`
        )->a( n = `class` v = `sapUiTinyMarginTop` ).

    body->ele( `Table`
        )->a( n = `items`   v = client->_bind( t_content )
        )->a( n = `visible` v = client->_bind( has_tray )
        )->a( n = `class`   v = `sapUiSmallMarginTop`
        )->ele( `headerToolbar`
            )->ele( `Toolbar`
                )->tag( `Title`
                    )->a( n = `text` v = client->_bind( tray_title )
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
                    )->a( n = `text` v = `Batch`
            )->end(
            )->ele( `Column`
                )->tag( `Text`
                    )->a( n = `text` v = `Quantity`
            )->end(
            )->ele( `Column`
                )->tag( `Text`
                    )->a( n = `text` v = `Weight`
            )->end(
            )->ele( `Column`
                )->tag( `Text`
                    )->a( n = `text` v = `Since`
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
                        )->a( n = `text` v = `{BATCH}`
                    )->tag( `Text`
                        )->a( n = `text` v = `{QUANTITY}`
                    )->tag( `Text`
                        )->a( n = `text` v = `{WEIGHT}`
                    )->tag( `Text`
                        )->a( n = `text` v = `{AGE}` ).

    body->ele( `Table`
        )->a( n = `items` v = client->_bind( t_order )
        )->a( n = `class` v = `sapUiMediumMarginTop`
        )->ele( `headerToolbar`
            )->ele( `Toolbar`
                )->tag( `Title`
                    )->a( n = `text` v = client->_bind( orders_title )
            )->end(
        )->end(
        )->ele( `columns`
            )->ele( `Column`
                )->tag( `Text`
                    )->a( n = `text` v = `Warehouse order`
            )->end(
            )->ele( `Column`
                )->tag( `Text`
                    )->a( n = `text` v = `Lifts`
            )->end(
            )->ele( `Column`
                )->tag( `Text`
                    )->a( n = `text` v = `Trays`
            )->end(
            )->ele( `Column`
                )->tag( `Text`
                    )->a( n = `text` v = `Lines`
            )->end(
            )->ele( `Column`
                )->tag( `Text`
                    )->a( n = `text` v = `Work`
            )->end(
            )->ele( `Column`
                )->tag( `Text`
                    )->a( n = `text` v = `Waiting`
            )->end(
        )->end(
        )->ele( `items`
            )->ele( `ColumnListItem`
                )->ele( `cells`
                    )->tag( `Text`
                        )->a( n = `text` v = `{WAREHOUSE_ORDER}`
                    )->tag( `Text`
                        )->a( n = `text` v = `{LIFTS}`
                    )->tag( `Text`
                        )->a( n = `text` v = `{TRAYS}`
                    )->tag( `Text`
                        )->a( n = `text` v = `{LINES}`
                    )->tag( `Text`
                        )->a( n = `text` v = `{KIND}`
                    )->tag( `ObjectStatus`
                        )->a( n = `text` v = `{AGE}`
                        )->a( n = `state` v = `{STATE}` ).

    client->view_display( view->stringify( ) ).

  ENDMETHOD.

  METHOD on_event.

    CASE client->get_event( ).
      WHEN `LOAD`.
        warehouse    = to_upper( condense( warehouse ) ).
        storage_type = to_upper( condense( storage_type ) ).
        lifts_load( ).
      WHEN `WASTE`.
        side_show( ).
      WHEN `TRAY`.
        DATA(lv_bin) = client->get_event_arg( ).
        tray = COND #( WHEN lv_bin <> tray THEN lv_bin ).
        side_show( ).
        tray_show( ).
    ENDCASE.

    view_display( ).

  ENDMETHOD.

  METHOD lifts_load.

    CLEAR: has_lifts, mt_tray, mt_cmp, mt_stock, t_item, t_area, t_order, t_content, has_tray.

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

    source_get( )->tasks_read( EXPORTING warehouse    = warehouse
                                         storage_type = storage_type
                               IMPORTING tasks        = DATA(lt_task)
                                         messages     = lt_message ).
    IF lt_message IS NOT INITIAL.
      strip->set_texts( val  = lt_message
                        type = `Error` ).
      RETURN.
    ENDIF.

    has_lifts   = abap_true.
    lifts_title = |{ lv_title } - { lines( zcerp_cl_ewm_lift_model=>lifts( mt_tray ) ) } lift(s), |
               && |{ lines( mt_tray ) } trays|.
    t_area      = zcerp_cl_ewm_lift_model=>side_areas( mt_tray ).
    side_show( ).
    tray_show( ).

    LOOP AT zcerp_cl_ewm_lift_model=>orders( lt_task ) INTO DATA(ls_order).
      INSERT VALUE #( warehouse_order = ls_order-warehouse_order
                      lifts           = ls_order-lifts
                      trays           = ls_order-trays
                      lines           = ls_order-lines
                      kind            = ls_order-kind
                      age             = |{ ls_order-age } min|
                      state           = COND #( WHEN ls_order-age >= 60 THEN `Error`
                                                WHEN ls_order-age >= 20 THEN `Warning`
                                                ELSE `Success` ) ) INTO TABLE t_order.
    ENDLOOP.
    orders_title = |Open orders of the lifts ({ lines( t_order ) }), { lines( lt_task ) } task(s)|.

    DATA(lv_waste) = waste_count( trays        = mt_tray
                                  compartments = mt_cmp
                                  stock        = mt_stock ).
    IF lv_waste > 0.
      strip->set( val  = |{ lv_waste } high tray(s) hold little and give room away.|
                  type = `Warning` ).
    ELSE.
      strip->set( val  = `No tray gives room away.`
                  type = `Success` ).
    ENDIF.

  ENDMETHOD.

  METHOD side_show.

    t_item = zcerp_cl_ewm_lift_model=>side_items( trays        = mt_tray
                                                  compartments = mt_cmp
                                                  stock        = mt_stock
                                                  only_waste   = only_waste ).
    IF only_waste = abap_true.
      DELETE t_item WHERE state <> z2ui5_cl_cci_floor_plan=>cs_state-warning.
    ENDIF.
    LOOP AT t_item ASSIGNING FIELD-SYMBOL(<ls_item>) WHERE key = tray.
      <ls_item>-color = `#0a6ed1`.
    ENDLOOP.
    waste_text = COND #( WHEN only_waste = abap_true THEN `Only trays that give room away`
                         ELSE `All trays` ).

  ENDMETHOD.

  METHOD tray_show.

    CLEAR: t_content, has_tray, tray_title.
    IF tray IS INITIAL.
      RETURN.
    ENDIF.
    DATA(ls_tray) = VALUE #( mt_tray[ bin = tray ] OPTIONAL ).
    t_content = contents( bin          = tray
                          compartments = mt_cmp
                          stock        = mt_stock ).
    has_tray   = abap_true.
    tray_title = |Tray { tray } - { COND #( WHEN ls_tray-height > 0 THEN |{ ls_tray-height } mm| ELSE `height not maintained` ) }, |
              && |{ zcerp_cl_ewm_lift_model=>amount_text( amount = ls_tray-weight
                                                         unit   = ls_tray-weight_unit ) }|
              && COND #( WHEN ls_tray-max_weight > 0
                         THEN | of { zcerp_cl_ewm_lift_model=>amount_text( amount = ls_tray-max_weight
                                                                          unit   = ls_tray-weight_unit ) }| )
              && COND #( WHEN t_content IS INITIAL THEN ` - empty` ).

  ENDMETHOD.

  METHOD contents.

    LOOP AT stock INTO DATA(ls_stock) WHERE bin = bin.
      INSERT VALUE #( compartment = zcerp_cl_ewm_lift_model=>compartment_of( bin          = bin
                                                                             product      = ls_stock-product
                                                                             compartments = compartments )
                      product     = ls_stock-product
                      description = ls_stock-description
                      batch       = ls_stock-batch
                      quantity    = zcerp_cl_ewm_lift_model=>amount_text( amount = ls_stock-quantity
                                                                          unit   = ls_stock-unit )
                      weight      = zcerp_cl_ewm_lift_model=>amount_text( amount = ls_stock-weight
                                                                          unit   = ls_stock-weight_unit )
                      age         = |{ ls_stock-age } days| ) INTO TABLE result.
    ENDLOOP.
    SORT result BY compartment product batch.

  ENDMETHOD.

  METHOD waste_count.

    LOOP AT trays INTO DATA(ls_tray).
      IF zcerp_cl_ewm_lift_model=>gives_room_away(
             tray  = ls_tray
             share = zcerp_cl_ewm_lift_model=>used_share( bin          = ls_tray-bin
                                                          compartments = compartments
                                                          stock        = stock ) ) = abap_true.
        result = result + 1.
      ENDIF.
    ENDLOOP.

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
