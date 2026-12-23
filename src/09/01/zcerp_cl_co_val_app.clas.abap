"! <p class="shorttext synchronized" lang="en">Goods issue valuation - the app</p>
"!
"! Start with: <em>?app_start=zcerp_cl_co_val_app</em>
"! (with <em>&source=demo</em> for the sample plant 1000, without a system,
"! and <em>&material=...&plant=...</em> to valuate a material at once)
"!
"! The value of a goods issue before it is posted: material, plant,
"! quantity and movement type - and, for the stock of a sales order item,
"! the item. "Value" shows the price control, the price, the value the
"! posting would have and the stock value of the plant before and after as
"! a waterfall (z2ui5_cl_cci_chartjs_cfg=>waterfall), the rule of the value
"! with the numbers of the material as a formula (z2ui5_cl_cci_formula), and
"! the messages of the check (zcerp_cl_co_val_check): no valuation, a price of zero, a
"! moving average price far off, too little stock, the deviation of a
"! sales order stock valuated on its own. "Transfer posting" opens the transfer
"! posting (zcerp_cl_im_move_app) for the material. Nothing is posted here.
"! The screen and the code are English.
"!
"! The data come from a <em>zcerp_if_co_val_source</em>:
"! zcerp_cl_co_val_source_live, which reads through business-api. With
"! <em>source=demo</em> business-api answers with its mock
"! (zcerp_cl_99_app, the common entry, in every roundtrip).
CLASS zcerp_cl_co_val_app DEFINITION
  INHERITING FROM zcerp_cl_99_app
  PUBLIC
  FINAL
  CREATE PUBLIC.

  PUBLIC SECTION.

    " ONLY bound data here - PUBLIC attributes are serialized every roundtrip
    TYPES:
      BEGIN OF ty_s_key,
        key  TYPE string,
        text TYPE string,
      END OF ty_s_key,
      BEGIN OF ty_s_message_row,
        text  TYPE string,
        state TYPE string,
        icon  TYPE string,
      END OF ty_s_message_row,
      BEGIN OF ty_s_stock_row,
        location     TYPE string,
        unrestricted TYPE string,
        quality      TYPE string,
        blocked      TYPE string,
        unit         TYPE string,
      END OF ty_s_stock_row.
    TYPES ty_t_key TYPE STANDARD TABLE OF ty_s_key WITH EMPTY KEY.
    TYPES ty_t_message_row TYPE STANDARD TABLE OF ty_s_message_row WITH EMPTY KEY.
    TYPES ty_t_stock_row TYPE STANDARD TABLE OF ty_s_stock_row WITH EMPTY KEY.

    " what is valuated
    DATA material      TYPE string.
    DATA plant         TYPE string.
    DATA quantity      TYPE string.
    DATA movement_type TYPE string VALUE `201`.
    DATA sales_order   TYPE string.
    DATA so_item       TYPE string.
    DATA t_movement    TYPE ty_t_key.

    " the result
    DATA has_result    TYPE abap_bool.
    DATA result_title  TYPE string.
    DATA kpi_control   TYPE string.
    DATA kpi_price     TYPE string.
    DATA kpi_value     TYPE string.
    DATA kpi_value_state TYPE string VALUE `None`.
    DATA kpi_stock     TYPE string.
    DATA kpi_deviation TYPE string.
    DATA kpi_dev_state TYPE string VALUE `None`.
    DATA kpi_assignment TYPE string.
    DATA s_bridge      TYPE z2ui5_cl_cci_chartjs=>ty_chart.
    " the rule of the value as TeX (zcerp_cl_co_val_check=>formula)
    DATA rule_tex      TYPE string.
    DATA has_rule      TYPE abap_bool.
    DATA t_message_row TYPE ty_t_message_row.
    DATA t_stock_row   TYPE ty_t_stock_row.

    "! The app for a material, called from another app
    CLASS-METHODS factory
      IMPORTING
        source_kind   TYPE string
        material      TYPE string
        plant         TYPE string
        quantity      TYPE string OPTIONAL
      RETURNING
        VALUE(result) TYPE REF TO zcerp_cl_co_val_app.

    "! The quantity as typed, German or English decimals - -1 when it is no number
    CLASS-METHODS quantity_of
      IMPORTING
        val           TYPE string
      RETURNING
        VALUE(result) TYPE zcerp_if_co_val_source=>ty_quantity.

    "! The rows of the messages of the check
    CLASS-METHODS message_rows
      IMPORTING
        messages      TYPE zcerp_cl_co_val_check=>ty_t_message
      RETURNING
        VALUE(result) TYPE ty_t_message_row.

    "! The stock value of the plant before and after the goods issue
    CLASS-METHODS bridge_chart
      IMPORTING
        check         TYPE zcerp_cl_co_val_check=>ty_s_result
        currency      TYPE string
      RETURNING
        VALUE(result) TYPE z2ui5_cl_cci_chartjs=>ty_chart.

  PROTECTED SECTION.
    METHODS app_main REDEFINITION.
    DATA client      TYPE REF TO z2ui5_if_client.
    DATA source      TYPE REF TO zcerp_if_co_val_source.

    METHODS view_display.
    METHODS kpi
      IMPORTING
        view  TYPE REF TO z2ui5_cl_ui5_view_builder
        label TYPE string
        value TYPE string
        state TYPE string OPTIONAL.
    METHODS valuate.
    METHODS source_get
      RETURNING
        VALUE(result) TYPE REF TO zcerp_if_co_val_source.

  PRIVATE SECTION.
ENDCLASS.


CLASS zcerp_cl_co_val_app IMPLEMENTATION.

  METHOD factory.

    result = NEW #( ).
    result->source_kind = source_kind.
    result->material    = material.
    result->plant       = plant.
    result->quantity    = quantity.

  ENDMETHOD.

  METHOD app_main.

    me->client = client.

    IF client->check_on_init( ).
      t_movement = VALUE #( FOR ls_mvt IN zcerp_cl_co_val_check=>movement_types( )
                            ( key = ls_mvt-movement_type text = |{ ls_mvt-movement_type } { ls_mvt-text }| ) ).
      " called from another app: material, plant and source are set
      IF material IS INITIAL.
        plant    = to_upper( client->get_start_param( `plant` ) ).
        material = to_upper( client->get_start_param( `material` ) ).
        IF material IS INITIAL.
          material = sample( `CO_VAL_MATERIAL` ).
          quantity = sample( `CO_VAL_QUANTITY` ).
        ENDIF.
        IF plant IS INITIAL.
          plant = user_default( `WRK` ).
        ENDIF.
      ENDIF.
      IF material IS NOT INITIAL AND quantity IS NOT INITIAL.
        valuate( ).
      ELSE.
        strip->set( `Please enter a material, a plant, a quantity and a movement type.` ).
      ENDIF.
      view_display( ).
    ELSEIF client->check_on_navigated( ).
      view_display( ).
    ELSEIF client->check_on_event( ).
      CASE client->get_event( ).
        WHEN `VALUATE`.
          valuate( ).
        WHEN `TRANSFER`.
          client->nav_app_call( zcerp_cl_im_move_app=>factory( source_kind = source_kind
                                                               material    = to_upper( condense( material ) )
                                                               plant       = to_upper( condense( plant ) ) ) ).
      ENDCASE.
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

    DATA(box) = zcerp_cl_99_showcase=>workspace( page = page app = `ZCERP_CL_CO_VAL_APP`
        title = `Value goods issue` ).

    box->ele( `HBox`
        )->a( n = `alignItems` v = `End`
        )->a( n = `wrap`       v = `Wrap`
        )->ele( `VBox`
            )->a( n = `class` v = `sapUiSmallMarginEnd`
            )->tag( `Label`
                )->a( n = `text`     v = `Material`
                )->a( n = `labelFor` v = `material`
                )->a( n = `required` v = `true`
            )->tag( `Input`
                )->a( n = `id`     v = `material`
                )->a( n = `value`  v = client->_bind( material )
                )->a( n = `width`  v = `10rem`
                )->a( n = `submit` v = client->_event( `VALUATE` )
        )->end(
        )->ele( `VBox`
            )->a( n = `class` v = `sapUiSmallMarginEnd`
            )->tag( `Label`
                )->a( n = `text`     v = `Plant`
                )->a( n = `labelFor` v = `plant`
                )->a( n = `required` v = `true`
            )->tag( `Input`
                )->a( n = `id`    v = `plant`
                )->a( n = `value` v = client->_bind( plant )
                )->a( n = `width` v = `5rem`
        )->end(
        )->ele( `VBox`
            )->a( n = `class` v = `sapUiSmallMarginEnd`
            )->tag( `Label`
                )->a( n = `text`     v = `Quantity`
                )->a( n = `labelFor` v = `quantity`
                )->a( n = `required` v = `true`
            )->tag( `Input`
                )->a( n = `id`     v = `quantity`
                )->a( n = `value`  v = client->_bind( quantity )
                )->a( n = `width`  v = `6rem`
                )->a( n = `submit` v = client->_event( `VALUATE` )
        )->end(
        )->ele( `VBox`
            )->a( n = `class` v = `sapUiSmallMarginEnd`
            )->tag( `Label`
                )->a( n = `text`     v = `Movement type`
                )->a( n = `labelFor` v = `movement`
            )->ele( `Select`
                )->a( n = `id`          v = `movement`
                )->a( n = `selectedKey` v = client->_bind( movement_type )
                )->a( n = `items`       v = client->_bind( t_movement )
                )->a( n = `width`       v = `17rem`
                )->tag( n = `Item` ns = `core`
                    )->a( n = `key`  v = `{KEY}`
                    )->a( n = `text` v = `{TEXT}`
            )->end(
        )->end(
        )->ele( `VBox`
            )->a( n = `class` v = `sapUiSmallMarginEnd`
            )->tag( `Label`
                )->a( n = `text`     v = `Sales order (individual stock)`
                )->a( n = `labelFor` v = `sales_order`
            )->ele( `HBox`
                )->tag( `Input`
                    )->a( n = `id`          v = `sales_order`
                    )->a( n = `value`       v = client->_bind( sales_order )
                    )->a( n = `placeholder` v = `optional`
                    )->a( n = `width`       v = `8rem`
                    )->a( n = `class`       v = `sapUiTinyMarginEnd`
                )->tag( `Input`
                    )->a( n = `value`       v = client->_bind( so_item )
                    )->a( n = `placeholder` v = `Item`
                    )->a( n = `width`       v = `4rem`
            )->end(
        )->end(
        )->tag( `Button`
            )->a( n = `text`  v = `Value`
            )->a( n = `icon`  v = `sap-icon://lead`
            )->a( n = `type`  v = `Emphasized`
            )->a( n = `press` v = client->_event( `VALUATE` )
            )->a( n = `class` v = `sapUiSmallMarginEnd`
        )->tag( `Button`
            )->a( n = `text`  v = `Transfer posting`
            )->a( n = `icon`  v = `sap-icon://move`
            )->a( n = `press` v = client->_event( `TRANSFER` ) ).

    strip->set_output( client      = client
                       view        = box
                       style_class = `sapUiSmallMarginTop` ).

    DATA(result) = box->ele( `VBox`
        )->a( n = `visible` v = client->_bind( has_result )
        )->a( n = `class`   v = `sapUiSmallMarginTop` ).

    result->tag( `Title`
        )->a( n = `text`  v = client->_bind( result_title )
        )->a( n = `level` v = `H3` ).

    DATA(kpis) = result->ele( `HBox`
        )->a( n = `wrap`  v = `Wrap`
        )->a( n = `class` v = `sapUiSmallMarginTopBottom erpMeasures` ).
    kpi( view  = kpis
         label = `Price control`
         value = client->_bind( kpi_control ) ).
    kpi( view  = kpis
         label = `Price`
         value = client->_bind( kpi_price ) ).
    kpi( view  = kpis
         label = `Value of the goods issue`
         value = client->_bind( kpi_value )
         state = client->_bind( kpi_value_state ) ).
    kpi( view  = kpis
         label = `Deviation sales order stock`
         value = client->_bind( kpi_deviation )
         state = client->_bind( kpi_dev_state ) ).
    kpi( view  = kpis
         label = `Unrestricted in the plant`
         value = client->_bind( kpi_stock ) ).
    kpi( view  = kpis
         label = `Account assignment`
         value = client->_bind( kpi_assignment ) ).

    DATA(rule) = result->ele( `VBox`
        )->a( n = `visible` v = client->_bind( has_rule )
        )->a( n = `class`   v = `sapUiSmallMarginBottom` ).
    rule->tag( `Label`
        )->a( n = `text` v = `Valuation rule` ).
    z2ui5_cl_cci_formula=>render( view      = rule
                                  value     = client->_bind( rule_tex )
                                  alignleft = `true`
                                  size      = `1.2rem` ).

    DATA(parts) = result->ele( `HBox`
        )->a( n = `wrap` v = `Wrap` ).

    DATA(panel) = parts->ele( `Panel`
        )->a( n = `headerText` v = `Stock value in the plant before and after the goods issue`
        )->a( n = `width`      v = `34rem`
        )->a( n = `class`      v = `sapUiSmallMarginEnd` ).
    z2ui5_cl_cci_chartjs=>render(
        view    = panel
        config  = client->_bind( val          = s_bridge
                                 omit_initial = abap_true )
        height  = `280px`
        plugins = z2ui5_cl_cci_chartjs=>cs_plugin-datalabels ).

    DATA(right) = parts->ele( `VBox`
        )->a( n = `width` v = `34rem` ).

    right->ele( `List`
        )->a( n = `headerText` v = `Check`
        )->a( n = `items`      v = client->_bind( t_message_row )
        )->tag( `StandardListItem`
            )->a( n = `title`     v = `{TEXT}`
            )->a( n = `icon`      v = `{ICON}`
            )->a( n = `highlight` v = `{STATE}`
            )->a( n = `wrapping`  v = `true` ).

    right->ele( `Table`
        )->a( n = `headerText` v = `Stock in the plant per storage location`
        )->a( n = `items`      v = client->_bind( t_stock_row )
        )->a( n = `class`      v = `sapUiSmallMarginTop`
        )->ele( `columns`
            )->ele( `Column`
                )->tag( `Text`
                    )->a( n = `text` v = `Storage location`
            )->end(
            )->ele( `Column`
                )->a( n = `hAlign` v = `End`
                )->tag( `Text`
                    )->a( n = `text` v = `Unrestricted`
            )->end(
            )->ele( `Column`
                )->a( n = `hAlign` v = `End`
                )->tag( `Text`
                    )->a( n = `text` v = `Quality inspection`
            )->end(
            )->ele( `Column`
                )->a( n = `hAlign` v = `End`
                )->tag( `Text`
                    )->a( n = `text` v = `Blocked`
            )->end(
            )->ele( `Column`
                )->tag( `Text`
                    )->a( n = `text` v = `Unit`
            )->end(
        )->end(
        )->ele( `items`
            )->ele( `ColumnListItem`
                )->ele( `cells`
                    )->tag( `Text`
                        )->a( n = `text` v = `{LOCATION}`
                    )->tag( `Text`
                        )->a( n = `text` v = `{UNRESTRICTED}`
                    )->tag( `Text`
                        )->a( n = `text` v = `{QUALITY}`
                    )->tag( `Text`
                        )->a( n = `text` v = `{BLOCKED}`
                    )->tag( `Text`
                        )->a( n = `text` v = `{UNIT}` ).

    client->view_display( view->stringify( ) ).

  ENDMETHOD.

  METHOD kpi.

    DATA(tile) = view->ele( `VBox`
        )->a( n = `class` v = `sapUiMediumMarginEnd sapUiSmallMarginBottom`
        )->tag( `Label`
            )->a( n = `text` v = label ).

    IF state IS INITIAL.
      tile->tag( `ObjectNumber`
          )->a( n = `number` v = value ).
    ELSE.
      tile->tag( `ObjectNumber`
          )->a( n = `number` v = value
          )->a( n = `state`  v = state ).
    ENDIF.

  ENDMETHOD.

  METHOD source_get.

    IF source IS NOT BOUND.
      source = NEW zcerp_cl_co_val_source_live( ).
    ENDIF.
    result = source.

  ENDMETHOD.

  METHOD valuate.

    DATA ls_input  TYPE zcerp_cl_co_val_check=>ty_s_input.
    DATA lt_messages TYPE string_table.

    has_result = abap_false.
    strip->clear( ).
    material    = to_upper( condense( material ) ).
    plant       = to_upper( condense( plant ) ).
    sales_order = condense( sales_order ).
    so_item     = condense( so_item ).

    TRY.
        source_get( )->material_read( EXPORTING material  = material
                                                plant     = plant
                                      IMPORTING text      = DATA(lv_text)
                                                valuation = ls_input-valuation
                                                stock     = DATA(lt_stock)
                                                messages  = lt_messages ).
        IF lt_messages IS INITIAL AND sales_order IS NOT INITIAL.
          source_get( )->so_valuation_read( EXPORTING material     = material
                                                      plant        = plant
                                                      sales_order  = sales_order
                                                      item         = COND #( WHEN so_item IS INITIAL THEN `10` ELSE so_item )
                                            IMPORTING so_valuation = ls_input-so_valuation
                                                      messages     = lt_messages ).
        ENDIF.
        IF lt_messages IS NOT INITIAL.
          strip->set_texts( val  = lt_messages
                            type = `Error` ).
          RETURN.
        ENDIF.
      CATCH cx_root INTO DATA(lx_error).
        strip->set( val  = lx_error->get_text( )
                    type = `Error` ).
        RETURN.
    ENDTRY.

    ls_input-material      = material.
    ls_input-plant         = plant.
    ls_input-quantity      = quantity_of( quantity ).
    ls_input-movement_type = movement_type.
    ls_input-sales_order   = sales_order.
    ls_input-so_item       = COND #( WHEN so_item IS INITIAL THEN `10` ELSE so_item ).
    LOOP AT lt_stock INTO DATA(ls_stock).
      ls_input-unrestricted = ls_input-unrestricted + ls_stock-unrestricted.
      ls_input-unit = ls_stock-unit.
    ENDLOOP.
    IF ls_input-unit IS INITIAL.
      ls_input-unit = `ST`.
    ENDIF.

    DATA(ls_check) = zcerp_cl_co_val_check=>check( ls_input ).
    t_message_row = message_rows( ls_check-messages ).
    IF ls_check-state = zcerp_cl_co_val_check=>c_state-error.
      strip->set_texts( val  = VALUE string_table( FOR ls_msg IN ls_check-messages ( ls_msg-text ) )
                        type = `Error` ).
      RETURN.
    ENDIF.

    DATA(lv_currency) = COND string( WHEN ls_input-valuation-currency IS NOT INITIAL
                                     THEN ls_input-valuation-currency ELSE `EUR` ).
    result_title = |{ material }{ COND #( WHEN lv_text IS NOT INITIAL THEN | { lv_text }| ) } - plant { plant }, | &&
                   |{ zabaputil_cl_util_util_context=>conv_number_to_string_short( ls_input-quantity ) } { ls_input-unit }, movement type { movement_type }|.
    kpi_control = COND #( WHEN ls_input-valuation-is_valuated = abap_false THEN `not valuated`
                          WHEN ls_input-valuation-price_control = zcerp_if_co_val_source=>c_price_control-moving
                          THEN `V - moving average price`
                          ELSE `S - standard price` ).
    kpi_price = COND #( WHEN ls_input-valuation-is_valuated = abap_false THEN `-`
                        ELSE |{ zcerp_cl_co_val_check=>amount_text( ls_check-price ) } { lv_currency } per { ls_check-price_unit } { ls_input-unit }| ).
    kpi_value = |{ zcerp_cl_co_val_check=>amount_text( ls_check-value ) } { lv_currency }|.
    kpi_value_state = COND #( WHEN ls_check-value = 0 THEN `Warning` ELSE `Success` ).
    kpi_deviation = COND #( WHEN sales_order IS INITIAL OR ls_input-so_valuation-is_valuated = abap_false THEN `-`
                            ELSE |{ zcerp_cl_co_val_check=>amount_text( ls_check-deviation ) } { lv_currency }| ).
    kpi_dev_state = COND #( WHEN ls_check-deviation <> 0 THEN `Warning` ELSE `None` ).
    kpi_stock = |{ zabaputil_cl_util_util_context=>conv_number_to_string_short( ls_input-unrestricted ) } { ls_input-unit }|.
    DATA(lt_movement) = zcerp_cl_co_val_check=>movement_types( ).
    kpi_assignment = VALUE #( lt_movement[ movement_type = movement_type ]-assignment OPTIONAL ).
    s_bridge = bridge_chart( check    = ls_check
                             currency = lv_currency ).
    rule_tex = zcerp_cl_co_val_check=>formula( input = ls_input
                                               check = ls_check ).
    has_rule = xsdbool( rule_tex IS NOT INITIAL ).
    t_stock_row = VALUE #( FOR ls_row IN lt_stock
                           ( location     = ls_row-location
                             unrestricted = zabaputil_cl_util_util_context=>conv_number_to_string_short( ls_row-unrestricted )
                             quality      = zabaputil_cl_util_util_context=>conv_number_to_string_short( ls_row-quality )
                             blocked      = zabaputil_cl_util_util_context=>conv_number_to_string_short( ls_row-blocked )
                             unit         = ls_row-unit ) ).
    has_result = abap_true.

  ENDMETHOD.

  METHOD quantity_of.

    DATA(lv_text) = translate( val  = condense( val )
                               from = `,`
                               to   = `.` ).
    IF lv_text IS INITIAL.
      result = 0.
      RETURN.
    ENDIF.
    TRY.
        result = lv_text.
      CATCH cx_root.
        result = -1.
    ENDTRY.

  ENDMETHOD.

  METHOD message_rows.

    LOOP AT messages INTO DATA(ls_message).
      INSERT VALUE #( text  = ls_message-text
                      state = ls_message-state
                      icon  = SWITCH #( ls_message-state
                                        WHEN zcerp_cl_co_val_check=>c_state-error THEN `sap-icon://error`
                                        WHEN zcerp_cl_co_val_check=>c_state-warning THEN `sap-icon://alert`
                                        ELSE `sap-icon://sys-enter-2` ) ) INTO TABLE result.
    ENDLOOP.

  ENDMETHOD.

  METHOD bridge_chart.

    result = z2ui5_cl_cci_chartjs_cfg=>waterfall( start_label = |Stock before ({ currency })|
                                                  start       = CONV #( check-stock_before )
                                                  steps       = VALUE #( ( label = `Goods issue`
                                                                           value = 0 - check-plant_value ) )
                                                  end_label   = |Stock after ({ currency })|
                                                  color_down  = `#BB0000`
                                                  color_total = `#5899DA` ).

  ENDMETHOD.

ENDCLASS.
