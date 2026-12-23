"! <p class="shorttext synchronized" lang="en">Shipment cockpit - the app</p>
"!
"! Start with: <em>?app_start=zcerp_cl_sd_shp_app</em>
"! (with <em>&source=demo</em> for the sample shipments of business-api,
"! without a system, and <em>&point=...</em> for a transportation planning
"! point)
"!
"! The shipments of a transportation planning point on one page: key
"! figures (planned, checked in, loading, completed, late - a click filters
"! the list), a line per shipment with its stage, its deliveries, its gross
"! weight, how far picking, loading and goods issue are and a traffic light;
"! for the shipment tapped its deliveries, stages, papers and header. And
"! the postings: the next status for all shipments marked, the last status
"! taken back, deliveries added and removed, forwarding agent and header
"! changed, papers printed again. The list refreshes itself if wanted. The
"! screen and the code are English.
"!
"! What the lines say is reckoned by zcerp_cl_sd_shp_progress; the
"! shipments come from a <em>zcerp_if_sd_shp_source</em>, always
"! zcerp_cl_sd_shp_source_live (through business-api). With
"! <em>source=demo</em> business-api answers with its mock - the sample
"! shipments of planning point 1000 - instead of the system
"! (zcerp_cl_99_app, the common entry, in every roundtrip).
CLASS zcerp_cl_sd_shp_app DEFINITION
  INHERITING FROM zcerp_cl_99_app
  PUBLIC
  FINAL
  CREATE PUBLIC.

  PUBLIC SECTION.

    " ONLY bound data here - PUBLIC attributes are serialized every roundtrip
    TYPES:
      " a key figure above the list, a filter as well
      BEGIN OF ty_s_kpi,
        key    TYPE string,
        header TYPE string,
        value  TYPE string,
        color  TYPE string,
      END OF ty_s_kpi,
      " a line of the list
      BEGIN OF ty_s_row,
        selected      TYPE abap_bool,
        shipment      TYPE string,
        shipment_type TYPE string,
        carrier       TYPE string,
        carrier_name  TYPE string,
        plate         TYPE string,
        external_id   TYPE string,
        description   TYPE string,
        planned_start TYPE string,
        actual_start  TYPE string,
        stage_text    TYPE string,
        stage_state   TYPE string,
        deliveries    TYPE i,
        gross_weight  TYPE string,
        picking       TYPE i,
        picking_text  TYPE string,
        loading       TYPE i,
        loading_text  TYPE string,
        goods_issue   TYPE string,
        light_state   TYPE string,
        light_text    TYPE string,
        light_icon    TYPE string,
        category      TYPE string,
      END OF ty_s_row,
      " a delivery of the shipment tapped, or an open one to add
      BEGIN OF ty_s_delivery_row,
        selected     TYPE abap_bool,
        delivery     TYPE string,
        sales_order  TYPE string,
        ship_to      TYPE string,
        ship_to_name TYPE string,
        issue_date   TYPE string,
        gross_weight TYPE string,
        picking      TYPE i,
        picking_text TYPE string,
        hus          TYPE i,
        status       TYPE string,
        state        TYPE string,
      END OF ty_s_delivery_row,
      BEGIN OF ty_s_stage_row,
        stage       TYPE string,
        departure   TYPE string,
        destination TYPE string,
        carrier     TYPE string,
        planned     TYPE string,
      END OF ty_s_stage_row,
      " a paper of the shipment or of one of its deliveries
      BEGIN OF ty_s_output_row,
        selected TYPE abap_bool,
        key      TYPE string,
        paper    TYPE string,
        object   TYPE string,
        status   TYPE string,
        state    TYPE string,
        printer  TYPE string,
        created  TYPE string,
      END OF ty_s_output_row.
    TYPES ty_t_kpi TYPE STANDARD TABLE OF ty_s_kpi WITH EMPTY KEY.
    TYPES ty_t_row TYPE STANDARD TABLE OF ty_s_row WITH EMPTY KEY.
    TYPES ty_t_delivery_row TYPE STANDARD TABLE OF ty_s_delivery_row WITH EMPTY KEY.
    TYPES ty_t_stage_row TYPE STANDARD TABLE OF ty_s_stage_row WITH EMPTY KEY.
    TYPES ty_t_output_row TYPE STANDARD TABLE OF ty_s_output_row WITH EMPTY KEY.

    "! The list shows the shipments of that many days back and ahead
    CONSTANTS c_days TYPE i VALUE 1.

    " the selection - the dates as yyyymmdd, as the date picker hands them over
    DATA planning_point TYPE string.
    DATA t_point        TYPE zcerp_if_sd_shp_source=>ty_t_key.
    DATA date_from      TYPE string.
    DATA date_to        TYPE string.
    " the refresh in seconds, 0: none
    DATA refresh        TYPE string VALUE `0`.
    DATA t_kpi          TYPE ty_t_kpi.
    DATA t_row          TYPE ty_t_row.
    DATA list_title     TYPE string.

    " the shipment tapped
    DATA has_detail     TYPE abap_bool.
    DATA detail_title   TYPE string.
    DATA shipment       TYPE string.
    DATA t_delivery     TYPE ty_t_delivery_row.
    DATA t_stage        TYPE ty_t_stage_row.
    DATA t_output       TYPE ty_t_output_row.
    DATA s_header       TYPE zcerp_if_sd_shp_source=>ty_s_shipment.
    DATA carrier        TYPE string.
    DATA t_carrier      TYPE zcerp_if_sd_shp_source=>ty_t_key.
    DATA printer        TYPE string.
    DATA t_printer      TYPE zcerp_if_sd_shp_source=>ty_t_key.

    "! The lines of the list - those of a key figure, all for an empty one
    CLASS-METHODS rows_of
      IMPORTING
        shipments     TYPE zcerp_if_sd_shp_source=>ty_t_shipment
        deliveries    TYPE zcerp_if_sd_shp_source=>ty_t_delivery
        category      TYPE string OPTIONAL
        now_date      TYPE d
        now_time      TYPE t
      RETURNING
        VALUE(result) TYPE ty_t_row.

    "! The key figures above the list
    CLASS-METHODS kpis_of
      IMPORTING
        kpi           TYPE zcerp_cl_sd_shp_progress=>ty_s_kpi
      RETURNING
        VALUE(result) TYPE ty_t_kpi.

    "! The lines of deliveries
    CLASS-METHODS delivery_rows_of
      IMPORTING
        deliveries    TYPE zcerp_if_sd_shp_source=>ty_t_delivery
      RETURNING
        VALUE(result) TYPE ty_t_delivery_row.

    "! The lines of the papers
    CLASS-METHODS output_rows_of
      IMPORTING
        outputs       TYPE zcerp_if_sd_shp_source=>ty_t_output
      RETURNING
        VALUE(result) TYPE ty_t_output_row.

    "! A date and a time as text - empty for no date
    CLASS-METHODS date_time_text
      IMPORTING
        date          TYPE d
        time          TYPE t OPTIONAL
      RETURNING
        VALUE(result) TYPE string.

  PROTECTED SECTION.
    METHODS app_main REDEFINITION.
    DATA client      TYPE REF TO z2ui5_if_client.
    " demo: the sample data of business-api - anything else: the system
    DATA source      TYPE REF TO zcerp_if_sd_shp_source.
    " what was read last - the list is filtered from it
    DATA mt_shipment TYPE zcerp_if_sd_shp_source=>ty_t_shipment.
    DATA mt_delivery TYPE zcerp_if_sd_shp_source=>ty_t_delivery.
    " the action the confirmation popup asks for: RESET or REMOVE
    DATA mv_pending  TYPE string.
    " the key figure that filters the list, empty: all
    DATA category    TYPE string.

    METHODS view_display.
    METHODS on_event.
    METHODS source_get
      RETURNING
        VALUE(result) TYPE REF TO zcerp_if_sd_shp_source.
    METHODS shipments_load.
    METHODS detail_load.
    METHODS status_next.
    METHODS status_reset.
    METHODS deliveries_open.
    "! assigns the deliveries picked in the popup of deliveries_open( )
    METHODS deliveries_add
      IMPORTING
        rows TYPE ty_t_delivery_row.
    METHODS deliveries_remove.
    METHODS carrier_change.
    METHODS header_save.
    METHODS outputs_repeat.
    METHODS jump
      IMPORTING
        app TYPE string.
    METHODS confirm
      IMPORTING
        action TYPE string
        text   TYPE string.
    "! Shows the messages of a posting - or the success text when there are none
    METHODS result_show
      IMPORTING
        messages TYPE string_table
        error    TYPE abap_bool
        success  TYPE string.

  PRIVATE SECTION.
ENDCLASS.


CLASS zcerp_cl_sd_shp_app IMPLEMENTATION.

  METHOD app_main.

    me->client = client.

    IF client->check_on_init( ).
      DATA(lv_today) = zabaputil_cl_util_util_context=>time_get_utc_now( )-date.
      date_from = |{ CONV d( lv_today - c_days ) }|.
      date_to   = |{ CONV d( lv_today + c_days ) }|.
      source_get( )->planning_points_read( IMPORTING points = t_point ).
      planning_point = to_upper( client->get_start_param( `point` ) ).
      IF planning_point IS INITIAL AND t_point IS NOT INITIAL.
        planning_point = t_point[ 1 ]-key.
      ENDIF.
      source_get( )->carriers_read( IMPORTING carriers = t_carrier ).
      source_get( )->printers_read( IMPORTING printers        = t_printer
                                              default_printer = printer ).
      shipments_load( ).
      view_display( ).
    ELSEIF client->check_on_event( z2ui5_cl_utk_pop_confirm=>cs_event-confirmed ).
      CASE mv_pending.
        WHEN `RESET`.
          status_reset( ).
        WHEN `REMOVE`.
          deliveries_remove( ).
      ENDCASE.
      CLEAR mv_pending.
      view_display( ).
    ELSEIF client->check_on_navigated( ).
      CLEAR mv_pending.
      DATA(lo_prev) = client->get_app_prev( ).
      IF lo_prev IS INSTANCE OF z2ui5_cl_utk_pop_select.
        DATA(ls_pick) = CAST z2ui5_cl_utk_pop_select( lo_prev )->result( ).
        IF ls_pick-check_confirmed = abap_true.
          FIELD-SYMBOLS <lt_pick> TYPE ty_t_delivery_row.
          ASSIGN ls_pick-table->* TO <lt_pick>.
          deliveries_add( <lt_pick> ).
        ENDIF.
      ENDIF.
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
        )->a( n = `xmlns:core` v = `sap.ui.core`
        )->a( n = `xmlns:f`    v = `sap.ui.layout.form` ).

    DATA(page) = root->a( n = `displayBlock` v = `true`
        )->a( n = `height` v = `100%`

        )->ele( `Page`
            )->a( n = `class` v = `erpPage erpWork` ).
    zcerp_cl_99_showcase=>toolbar( page = page title = `AI ERP Showcase` icon = `sap-icon://factory`
        back = COND #( WHEN client->check_app_prev_stack( ) = abap_true THEN client->_event_nav_app_leave( ) ) ).

    DATA(box) = zcerp_cl_99_showcase=>workspace( page = page app = `ZCERP_CL_SD_SHP_APP`
        title = `Shipments` ).

    box->ele( `HBox`
        )->a( n = `alignItems` v = `End`
        )->a( n = `wrap`       v = `Wrap`

        )->ele( `VBox`
            )->a( n = `class` v = `sapUiSmallMarginEnd`
            )->tag( `Label`
                )->a( n = `text`     v = `Transportation planning point`
                )->a( n = `labelFor` v = `point`
            )->ele( `Select`
                )->a( n = `id`          v = `point`
                )->a( n = `selectedKey` v = client->_bind( planning_point )
                )->a( n = `items`       v = client->_bind( t_point )
                )->a( n = `change`      v = client->_event( `SEARCH` )
                )->a( n = `width`       v = `14rem`
                )->tag( n = `Item` ns = `core`
                    )->a( n = `key`  v = `{KEY}`
                    )->a( n = `text` v = `{KEY} {TEXT}`
            )->end(
        )->end(

        )->ele( `VBox`
            )->a( n = `class` v = `sapUiSmallMarginEnd`
            )->tag( `Label`
                )->a( n = `text`     v = `Loading start from`
                )->a( n = `labelFor` v = `date_from`
            )->tag( `DatePicker`
                )->a( n = `id`            v = `date_from`
                )->a( n = `value`         v = client->_bind( date_from )
                )->a( n = `valueFormat`   v = `yyyyMMdd`
                )->a( n = `displayFormat` v = `dd.MM.yyyy`
                )->a( n = `width`         v = `10rem`
        )->end(

        )->ele( `VBox`
            )->a( n = `class` v = `sapUiSmallMarginEnd`
            )->tag( `Label`
                )->a( n = `text`     v = `To`
                )->a( n = `labelFor` v = `date_to`
            )->tag( `DatePicker`
                )->a( n = `id`            v = `date_to`
                )->a( n = `value`         v = client->_bind( date_to )
                )->a( n = `valueFormat`   v = `yyyyMMdd`
                )->a( n = `displayFormat` v = `dd.MM.yyyy`
                )->a( n = `width`         v = `10rem`
        )->end(

        )->ele( `VBox`
            )->a( n = `class` v = `sapUiSmallMarginEnd`
            )->tag( `Label`
                )->a( n = `text`     v = `Refresh`
                )->a( n = `labelFor` v = `refresh`
            )->ele( `Select`
                )->a( n = `id`          v = `refresh`
                )->a( n = `selectedKey` v = client->_bind( refresh )
                )->a( n = `change`      v = client->_event( `AUTO` )
                )->a( n = `width`       v = `9rem`
                )->tag( n = `Item` ns = `core`
                    )->a( n = `key`  v = `0`
                    )->a( n = `text` v = `Never`
                )->tag( n = `Item` ns = `core`
                    )->a( n = `key`  v = `60`
                    )->a( n = `text` v = `Every minute`
                )->tag( n = `Item` ns = `core`
                    )->a( n = `key`  v = `300`
                    )->a( n = `text` v = `Every 5 minutes`
            )->end(
        )->end(

        )->tag( `Button`
            )->a( n = `text`  v = `Search`
            )->a( n = `icon`  v = `sap-icon://search`
            )->a( n = `type`  v = `Emphasized`
            )->a( n = `press` v = client->_event( `SEARCH` ) ).

    strip->set_output( client      = client
                       view        = box
                       style_class = `sapUiSmallMarginTop` ).

    " the key figures - a click filters the list, a second one shows all
    box->ele( `HBox`
        )->a( n = `items` v = client->_bind( t_kpi )
        )->a( n = `wrap`  v = `Wrap`
        )->a( n = `class` v = `sapUiSmallMarginTop`
        )->ele( `GenericTile`
            )->a( n = `header` v = `{HEADER}`
            )->a( n = `class`  v = `sapUiTinyMarginEnd sapUiTinyMarginBottom`
            )->a( n = `press`  v = client->_event( val   = `KPI`
                                                   arg = `${KEY}` )
            )->ele( `TileContent`
                )->tag( `NumericContent`
                    )->a( n = `value`      v = `{VALUE}`
                    )->a( n = `valueColor` v = `{COLOR}`
                    )->a( n = `withMargin` v = `false` ).

    DATA(table) = box->ele( `Table`
        )->a( n = `items`      v = client->_bind( t_row )
        )->a( n = `mode`       v = `MultiSelect`
        )->a( n = `noDataText` v = `No shipments`
        )->a( n = `class`      v = `sapUiSmallMarginTop` ).

    table->ele( `headerToolbar`
        )->ele( `OverflowToolbar`
            )->tag( `Title`
                )->a( n = `text`  v = client->_bind( list_title )
                )->a( n = `level` v = `H2`
            )->tag( `ToolbarSpacer`
            )->tag( `Button`
                )->a( n = `text`    v = `Next status`
                )->a( n = `icon`    v = `sap-icon://process`
                )->a( n = `type`    v = `Emphasized`
                )->a( n = `tooltip` v = `Sets the next stage for all marked shipments`
                )->a( n = `press`   v = client->_event( `NEXT` )
            )->tag( `Button`
                )->a( n = `icon`    v = `sap-icon://refresh`
                )->a( n = `tooltip` v = `Refresh`
                )->a( n = `press`   v = client->_event( `SEARCH` ) ).

    table->ele( `columns`
        )->ele( `Column`
            )->a( n = `width` v = `7rem`
            )->tag( `Text`
                )->a( n = `text` v = `Shipment`
        )->end(
        )->ele( `Column`
            )->a( n = `width` v = `12rem`
            )->tag( `Text`
                )->a( n = `text` v = `Carrier`
        )->end(
        )->ele( `Column`
            )->a( n = `minScreenWidth` v = `Desktop`
            )->a( n = `demandPopin`    v = `true`
            )->tag( `Text`
                )->a( n = `text` v = `License plate`
        )->end(
        )->ele( `Column`
            )->a( n = `width` v = `8rem`
            )->tag( `Text`
                )->a( n = `text` v = `Loading start`
        )->end(
        )->ele( `Column`
            )->a( n = `width` v = `8rem`
            )->tag( `Text`
                )->a( n = `text` v = `Stage`
        )->end(
        )->ele( `Column`
            )->a( n = `width`  v = `7rem`
            )->a( n = `hAlign` v = `End`
            )->tag( `Text`
                )->a( n = `text` v = `Deliveries`
        )->end(
        )->ele( `Column`
            )->a( n = `width` v = `7rem`
            )->tag( `Text`
                )->a( n = `text` v = `Picked`
        )->end(
        )->ele( `Column`
            )->a( n = `width` v = `7rem`
            )->tag( `Text`
                )->a( n = `text` v = `Loaded`
        )->end(
        )->ele( `Column`
            )->a( n = `width`  v = `6rem`
            )->a( n = `hAlign` v = `Center`
            )->tag( `Text`
                )->a( n = `text` v = `Goods issue`
        )->end(
        )->ele( `Column`
            )->a( n = `width` v = `7rem`
            )->tag( `Text`
                )->a( n = `text` v = `Traffic light`
        )->end(
    )->end(

        )->ele( `items`
            )->ele( `ColumnListItem`
                )->a( n = `selected` v = `{SELECTED}`
                )->a( n = `type`     v = `Navigation`
                )->a( n = `vAlign`   v = `Middle`
                )->a( n = `press`    v = client->_event( val   = `ROW`
                                                         arg = `${SHIPMENT}` )
                )->ele( `cells`
                    )->tag( `ObjectIdentifier`
                        )->a( n = `title` v = `{SHIPMENT}`
                        )->a( n = `text`  v = `{SHIPMENT_TYPE}`
                    )->tag( `ObjectIdentifier`
                        )->a( n = `title` v = `{CARRIER_NAME}`
                        )->a( n = `text`  v = `{DESCRIPTION}`
                    )->tag( `Text`
                        )->a( n = `text` v = `{PLATE}`
                    )->tag( `ObjectIdentifier`
                        )->a( n = `title` v = `{PLANNED_START}`
                        )->a( n = `text`  v = `{ACTUAL_START}`
                    )->tag( `ObjectStatus`
                        )->a( n = `text`  v = `{STAGE_TEXT}`
                        )->a( n = `state` v = `{STAGE_STATE}`
                    )->tag( `ObjectNumber`
                        )->a( n = `number` v = `{DELIVERIES}`
                        )->a( n = `unit`   v = `{GROSS_WEIGHT}`
                    )->tag( `ProgressIndicator`
                        )->a( n = `percentValue` v = `{PICKING}`
                        )->a( n = `displayValue` v = `{PICKING_TEXT}`
                        )->a( n = `showValue`    v = `true`
                    )->tag( `ProgressIndicator`
                        )->a( n = `percentValue` v = `{LOADING}`
                        )->a( n = `displayValue` v = `{LOADING_TEXT}`
                        )->a( n = `showValue`    v = `true`
                    )->tag( `Text`
                        )->a( n = `text` v = `{GOODS_ISSUE}`
                    )->tag( `ObjectStatus`
                        )->a( n = `text`  v = `{LIGHT_TEXT}`
                        )->a( n = `icon`  v = `{LIGHT_ICON}`
                        )->a( n = `state` v = `{LIGHT_STATE}` ).

    " the shipment tapped
    DATA(detail) = box->ele( `VBox`
        )->a( n = `visible` v = client->_bind( has_detail )
        )->a( n = `class`   v = `sapUiMediumMarginTop` ).

    detail->ele( `HBox`
        )->a( n = `alignItems` v = `Center`
        )->a( n = `wrap`       v = `Wrap`
        )->tag( `Title`
            )->a( n = `text`  v = client->_bind( detail_title )
            )->a( n = `level` v = `H3`
            )->a( n = `class` v = `sapUiSmallMarginEnd`
        )->tag( `Button`
            )->a( n = `text`  v = `Revert status`
            )->a( n = `icon`  v = `sap-icon://undo`
            )->a( n = `press` v = client->_event( `RESET` ) ).

    DATA(tabs) = detail->ele( `IconTabBar`
        )->a( n = `expandable` v = `false`
        )->ele( `items` ).

    tabs->ele( `IconTabFilter`
        )->a( n = `text` v = `Deliveries`
        )->a( n = `key`  v = `DELIVERIES`
        )->ele( `Table`
            )->a( n = `items`      v = client->_bind( t_delivery )
            )->a( n = `mode`       v = `MultiSelect`
            )->a( n = `noDataText` v = `No deliveries`
            )->ele( `headerToolbar`
                )->ele( `OverflowToolbar`
                    )->tag( `ToolbarSpacer`
                    )->tag( `Button`
                        )->a( n = `text`  v = `Assign deliveries`
                        )->a( n = `icon`  v = `sap-icon://add`
                        )->a( n = `press` v = client->_event( `ADD_OPEN` )
                    )->tag( `Button`
                        )->a( n = `text`  v = `Remove`
                        )->a( n = `icon`  v = `sap-icon://less`
                        )->a( n = `press` v = client->_event( `REMOVE` )
                    )->tag( `Button`
                        )->a( n = `text`  v = `Rework delivery`
                        )->a( n = `icon`  v = `sap-icon://shipping-status`
                        )->a( n = `press` v = client->_event( `JUMP_DLV` )
                    )->tag( `Button`
                        )->a( n = `text`  v = `Sales order overview`
                        )->a( n = `icon`  v = `sap-icon://sales-order`
                        )->a( n = `press` v = client->_event( `JUMP_ORD` )
                )->end(
            )->end(
            )->ele( `columns`
                )->ele( `Column`
                    )->tag( `Text`
                        )->a( n = `text` v = `Delivery`
                )->end(
                )->ele( `Column`
                    )->tag( `Text`
                        )->a( n = `text` v = `Ship-to party`
                )->end(
                )->ele( `Column`
                    )->tag( `Text`
                        )->a( n = `text` v = `Sales order`
                )->end(
                )->ele( `Column`
                    )->a( n = `hAlign` v = `End`
                    )->tag( `Text`
                        )->a( n = `text` v = `Gross weight`
                )->end(
                )->ele( `Column`
                    )->a( n = `hAlign` v = `End`
                    )->tag( `Text`
                        )->a( n = `text` v = `HUs`
                )->end(
                )->ele( `Column`
                    )->tag( `Text`
                        )->a( n = `text` v = `Picked`
                )->end(
                )->ele( `Column`
                    )->tag( `Text`
                        )->a( n = `text` v = `Status`
                )->end(
            )->end(
            )->ele( `items`
                )->ele( `ColumnListItem`
                    )->a( n = `selected` v = `{SELECTED}`
                    )->ele( `cells`
                        )->tag( `ObjectIdentifier`
                            )->a( n = `title` v = `{DELIVERY}`
                            )->a( n = `text`  v = `{ISSUE_DATE}`
                        )->tag( `ObjectIdentifier`
                            )->a( n = `title` v = `{SHIP_TO_NAME}`
                            )->a( n = `text`  v = `{SHIP_TO}`
                        )->tag( `Text`
                            )->a( n = `text` v = `{SALES_ORDER}`
                        )->tag( `Text`
                            )->a( n = `text` v = `{GROSS_WEIGHT}`
                        )->tag( `Text`
                            )->a( n = `text` v = `{HUS}`
                        )->tag( `ProgressIndicator`
                            )->a( n = `percentValue` v = `{PICKING}`
                            )->a( n = `displayValue` v = `{PICKING_TEXT}`
                            )->a( n = `showValue`    v = `true`
                        )->tag( `ObjectStatus`
                            )->a( n = `text`  v = `{STATUS}`
                            )->a( n = `state` v = `{STATE}` ).

    tabs->ele( `IconTabFilter`
        )->a( n = `text` v = `Stages`
        )->a( n = `key`  v = `STAGES`
        )->ele( `Table`
            )->a( n = `items`      v = client->_bind( t_stage )
            )->a( n = `noDataText` v = `No stages`
            )->ele( `columns`
                )->ele( `Column`
                    )->a( n = `width` v = `6rem`
                    )->tag( `Text`
                        )->a( n = `text` v = `Stage`
                )->end(
                )->ele( `Column`
                    )->tag( `Text`
                        )->a( n = `text` v = `From`
                )->end(
                )->ele( `Column`
                    )->tag( `Text`
                        )->a( n = `text` v = `To`
                )->end(
                )->ele( `Column`
                    )->tag( `Text`
                        )->a( n = `text` v = `Carrier`
                )->end(
                )->ele( `Column`
                    )->tag( `Text`
                        )->a( n = `text` v = `Planned start`
                )->end(
            )->end(
            )->ele( `items`
                )->ele( `ColumnListItem`
                    )->ele( `cells`
                        )->tag( `Text`
                            )->a( n = `text` v = `{STAGE}`
                        )->tag( `Text`
                            )->a( n = `text` v = `{DEPARTURE}`
                        )->tag( `Text`
                            )->a( n = `text` v = `{DESTINATION}`
                        )->tag( `Text`
                            )->a( n = `text` v = `{CARRIER}`
                        )->tag( `Text`
                            )->a( n = `text` v = `{PLANNED}` ).

    tabs->ele( `IconTabFilter`
        )->a( n = `text` v = `Papers`
        )->a( n = `key`  v = `OUTPUTS`
        )->ele( `Table`
            )->a( n = `items`      v = client->_bind( t_output )
            )->a( n = `mode`       v = `MultiSelect`
            )->a( n = `noDataText` v = `No papers`
            )->ele( `headerToolbar`
                )->ele( `OverflowToolbar`
                    )->tag( `ToolbarSpacer`
                    )->tag( `Label`
                        )->a( n = `text`     v = `Printer`
                        )->a( n = `labelFor` v = `printer`
                    )->ele( `Select`
                        )->a( n = `id`          v = `printer`
                        )->a( n = `selectedKey` v = client->_bind( printer )
                        )->a( n = `items`       v = client->_bind( t_printer )
                        )->a( n = `width`       v = `16rem`
                        )->tag( n = `Item` ns = `core`
                            )->a( n = `key`  v = `{KEY}`
                            )->a( n = `text` v = `{KEY} {TEXT}`
                    )->end(
                    )->tag( `Button`
                        )->a( n = `text`  v = `Reprint`
                        )->a( n = `icon`  v = `sap-icon://print`
                        )->a( n = `press` v = client->_event( `REPRINT` )
                )->end(
            )->end(
            )->ele( `columns`
                )->ele( `Column`
                    )->tag( `Text`
                        )->a( n = `text` v = `Paper`
                )->end(
                )->ele( `Column`
                    )->tag( `Text`
                        )->a( n = `text` v = `For`
                )->end(
                )->ele( `Column`
                    )->tag( `Text`
                        )->a( n = `text` v = `Status`
                )->end(
                )->ele( `Column`
                    )->tag( `Text`
                        )->a( n = `text` v = `Printer`
                )->end(
                )->ele( `Column`
                    )->tag( `Text`
                        )->a( n = `text` v = `Created`
                )->end(
            )->end(
            )->ele( `items`
                )->ele( `ColumnListItem`
                    )->a( n = `selected` v = `{SELECTED}`
                    )->ele( `cells`
                        )->tag( `Text`
                            )->a( n = `text` v = `{PAPER}`
                        )->tag( `Text`
                            )->a( n = `text` v = `{OBJECT}`
                        )->tag( `ObjectStatus`
                            )->a( n = `text`  v = `{STATUS}`
                            )->a( n = `state` v = `{STATE}`
                        )->tag( `Text`
                            )->a( n = `text` v = `{PRINTER}`
                        )->tag( `Text`
                            )->a( n = `text` v = `{CREATED}` ).

    tabs->ele( `IconTabFilter`
        )->a( n = `text` v = `Header`
        )->a( n = `key`  v = `HEADER`
        )->ele( n = `SimpleForm` ns = `f`
            )->a( n = `editable`   v = `true`
            )->a( n = `layout`     v = `ResponsiveGridLayout`
            )->a( n = `labelSpanL` v = `3`
            )->a( n = `labelSpanM` v = `3`
            )->a( n = `columnsL`   v = `2`
            )->a( n = `columnsM`   v = `1`
            )->ele( n = `content` ns = `f`
                )->tag( n = `Title` ns = `core`
                    )->a( n = `text` v = `Carrier`
                )->tag( `Label`
                    )->a( n = `text` v = `Carrier`
                )->ele( `Select`
                    )->a( n = `selectedKey`    v = client->_bind( carrier )
                    )->a( n = `items`          v = client->_bind( t_carrier )
                    )->a( n = `forceSelection` v = `false`
                    )->tag( n = `Item` ns = `core`
                        )->a( n = `key`  v = `{KEY}`
                        )->a( n = `text` v = `{TEXT}`
                )->end(
                )->tag( `Button`
                    )->a( n = `text`  v = `Change carrier`
                    )->a( n = `press` v = client->_event( `CARRIER` )
                )->tag( n = `Title` ns = `core`
                    )->a( n = `text` v = `Header data`
                )->tag( `Label`
                    )->a( n = `text` v = `License plate`
                )->tag( `Input`
                    )->a( n = `value` v = client->_bind( s_header-plate )
                )->tag( `Label`
                    )->a( n = `text` v = `External ID 1 / 2`
                )->tag( `Input`
                    )->a( n = `value` v = client->_bind( s_header-external_id )
                )->tag( `Input`
                    )->a( n = `value` v = client->_bind( s_header-external_id2 )
                )->tag( `Label`
                    )->a( n = `text` v = `Description`
                )->tag( `Input`
                    )->a( n = `value` v = client->_bind( s_header-description )
                )->tag( `Label`
                    )->a( n = `text` v = `Text 1 / 2`
                )->tag( `Input`
                    )->a( n = `value` v = client->_bind( s_header-text1 )
                )->tag( `Input`
                    )->a( n = `value` v = client->_bind( s_header-text2 )
                )->tag( `Label`
                    )->a( n = `text` v = `Text 3 / 4`
                )->tag( `Input`
                    )->a( n = `value` v = client->_bind( s_header-text3 )
                )->tag( `Input`
                    )->a( n = `value` v = client->_bind( s_header-text4 )
                )->tag( `Label`
                    )->a( n = `text` v = ``
                )->tag( `Button`
                    )->a( n = `text`  v = `Save header data`
                    )->a( n = `icon`  v = `sap-icon://save`
                    )->a( n = `type`  v = `Emphasized`
                    )->a( n = `press` v = client->_event( `HEADER_SAVE` ) ).

    client->view_display( view->stringify( ) ).

  ENDMETHOD.

  METHOD on_event.

    CASE client->get_event( ).
      WHEN `AUTO`.
        DATA(lv_seconds) = COND i( WHEN refresh CO `0123456789` AND refresh IS NOT INITIAL THEN refresh ).
        IF lv_seconds > 0.
          client->timer_set( event    = `TICK`
                             delay_ms = lv_seconds * 1000
                             no_busy  = abap_true ).
          strip->set( val  = |The list is refreshed every { lv_seconds } seconds.| ).
        ELSE.
          client->timer_stop( ).
          strip->clear( ).
        ENDIF.
        view_display( ).
      WHEN `SEARCH` OR `TICK`.
        shipments_load( ).
        view_display( ).
      WHEN `KPI`.
        DATA(lv_category) = client->get_event_arg( ).
        category = COND #( WHEN lv_category = category THEN `` ELSE lv_category ).
        shipments_load( ).
        view_display( ).
      WHEN `ROW`.
        shipment = client->get_event_arg( ).
        detail_load( ).
        view_display( ).
      WHEN `NEXT`.
        status_next( ).
        view_display( ).
      WHEN `RESET`.
        DATA(ls_shipment) = VALUE #( mt_shipment[ shipment = shipment ] OPTIONAL ).
        IF ls_shipment-stage = 0.
          strip->set( val  = `No status is set for this shipment.`
                      type = `Warning` ).
          view_display( ).
          RETURN.
        ENDIF.
        confirm( action = `RESET`
                 text   = |Revert "{ zcerp_cl_sd_shp_progress=>stage_text( ls_shipment-stage ) }" for shipment { shipment }?| ).
      WHEN `ADD_OPEN`.
        deliveries_open( ).
      WHEN `REMOVE`.
        IF NOT line_exists( t_delivery[ selected = abap_true ] ).
          strip->set( val  = `Mark the deliveries to remove from the shipment.`
                      type = `Warning` ).
          view_display( ).
          RETURN.
        ENDIF.
        confirm( action = `REMOVE`
                 text   = |Remove the marked deliveries from shipment { shipment }?| ).
      WHEN `CARRIER`.
        carrier_change( ).
        view_display( ).
      WHEN `HEADER_SAVE`.
        header_save( ).
        view_display( ).
      WHEN `REPRINT`.
        outputs_repeat( ).
        view_display( ).
      WHEN `JUMP_DLV`.
        jump( `zcerp_cl_sd_dlv_app` ).
      WHEN `JUMP_ORD`.
        jump( `zcerp_cl_sd_ord_app` ).
    ENDCASE.

  ENDMETHOD.

  METHOD source_get.

    IF source IS NOT BOUND.
      source = NEW zcerp_cl_sd_shp_source_live( ).
    ENDIF.
    result = source.

  ENDMETHOD.

  METHOD shipments_load.

    DATA lv_from TYPE d.
    DATA lv_to   TYPE d.

    " the marks stay over a refresh
    DATA(lt_marked) = t_row.
    DELETE lt_marked WHERE selected = abap_false.

    IF date_from CO `0123456789` AND strlen( date_from ) = 8.
      lv_from = date_from.
    ENDIF.
    IF date_to CO `0123456789` AND strlen( date_to ) = 8.
      lv_to = date_to.
    ELSE.
      lv_to = '99991231'.
    ENDIF.

    TRY.
        source_get( )->shipments_read( EXPORTING planning_point = planning_point
                                                 date_from      = lv_from
                                                 date_to        = lv_to
                                       IMPORTING shipments      = mt_shipment
                                                 deliveries     = mt_delivery
                                                 messages       = DATA(lt_message) ).
        IF lt_message IS NOT INITIAL.
          strip->set_texts( val  = lt_message
                            type = `Error` ).
        ENDIF.

        DATA(ls_now) = zabaputil_cl_util_util_context=>time_get_utc_now( ).
        t_kpi = kpis_of( zcerp_cl_sd_shp_progress=>kpis( shipments  = mt_shipment
                                                         deliveries = mt_delivery
                                                         now_date   = ls_now-date
                                                         now_time   = ls_now-time ) ).
        LOOP AT t_kpi ASSIGNING FIELD-SYMBOL(<ls_kpi>) WHERE key = category.
          <ls_kpi>-header = |{ <ls_kpi>-header } (filter)|.
        ENDLOOP.
        t_row = rows_of( shipments  = mt_shipment
                         deliveries = mt_delivery
                         category   = category
                         now_date   = ls_now-date
                         now_time   = ls_now-time ).
        LOOP AT t_row ASSIGNING FIELD-SYMBOL(<ls_row>).
          <ls_row>-selected = xsdbool( line_exists( lt_marked[ shipment = <ls_row>-shipment ] ) ).
        ENDLOOP.
        list_title = |Shipments ({ lines( t_row ) }) - as of { date_time_text( date = ls_now-date
                                                                                time = ls_now-time ) }|.

        " the detail open stays open
        IF has_detail = abap_true.
          detail_load( ).
        ENDIF.

      CATCH cx_root INTO DATA(lx_error).
        strip->set( val  = lx_error->get_text( )
                    type = `Error` ).
    ENDTRY.

  ENDMETHOD.

  METHOD detail_load.

    DATA lt_delivery TYPE zcerp_if_sd_shp_source=>ty_t_delivery.

    CLEAR: t_delivery, t_stage, t_output, s_header, carrier, detail_title.
    has_detail = abap_false.

    DATA(ls_shipment) = VALUE #( mt_shipment[ shipment = shipment ] OPTIONAL ).
    IF ls_shipment IS INITIAL.
      RETURN.
    ENDIF.

    TRY.
        source_get( )->detail_read( EXPORTING shipment = shipment
                                    IMPORTING stages   = DATA(lt_stage)
                                              outputs  = DATA(lt_output)
                                              messages = DATA(lt_message) ).
        IF lt_message IS NOT INITIAL.
          strip->set_texts( val  = lt_message
                            type = `Error` ).
          RETURN.
        ENDIF.

        LOOP AT mt_delivery INTO DATA(ls_delivery) WHERE shipment = shipment.
          INSERT ls_delivery INTO TABLE lt_delivery.
        ENDLOOP.
        t_delivery = delivery_rows_of( lt_delivery ).
        LOOP AT lt_stage INTO DATA(ls_stage).
          INSERT VALUE #( stage       = ls_stage-stage
                          departure   = ls_stage-departure
                          destination = ls_stage-destination
                          carrier     = ls_stage-carrier
                          planned     = date_time_text( date = ls_stage-planned_date
                                                        time = ls_stage-planned_time ) ) INTO TABLE t_stage.
        ENDLOOP.
        t_output = output_rows_of( lt_output ).
        s_header = ls_shipment.
        carrier  = ls_shipment-carrier.

        detail_title = |Shipment { shipment } - { zcerp_cl_sd_shp_progress=>stage_text( ls_shipment-stage ) }|.
        IF ls_shipment-carrier_name IS NOT INITIAL.
          detail_title = |{ detail_title } - { ls_shipment-carrier_name }|.
        ENDIF.
        has_detail = abap_true.

      CATCH cx_root INTO DATA(lx_error).
        strip->set( val  = lx_error->get_text( )
                    type = `Error` ).
    ENDTRY.

  ENDMETHOD.

  METHOD status_next.

    DATA lt_text  TYPE string_table.
    DATA lv_error TYPE abap_bool.
    DATA lv_done  TYPE i.

    IF NOT line_exists( t_row[ selected = abap_true ] ).
      strip->set( val  = `Mark the shipments that get the next stage.`
                  type = `Warning` ).
      RETURN.
    ENDIF.

    " each shipment on its own: locked, posted, unlocked
    LOOP AT t_row INTO DATA(ls_row) WHERE selected = abap_true.
      DATA(ls_shipment) = VALUE #( mt_shipment[ shipment = ls_row-shipment ] OPTIONAL ).
      DATA(lv_status) = zcerp_cl_sd_shp_progress=>status_of( ls_shipment-stage + 1 ).
      IF lv_status IS INITIAL.
        INSERT |{ ls_row-shipment }: has the last stage.| INTO TABLE lt_text.
        lv_error = abap_true.
        CONTINUE.
      ENDIF.
      source_get( )->status_change( EXPORTING shipment = ls_row-shipment
                                              status   = lv_status
                                    IMPORTING messages = DATA(lt_message)
                                              error    = DATA(lv_failed) ).
      IF lv_failed = abap_true.
        lv_error = abap_true.
        INSERT |{ ls_row-shipment }: { concat_lines_of( table = lt_message
                                                        sep   = ` ` ) }| INTO TABLE lt_text.
      ELSE.
        zcerp_cl_99_lab=>record( command = `SHIPMENT` document = |Shipment { ls_row-shipment } / { lv_status }| ).
        lv_done = lv_done + 1.
        INSERT |{ ls_row-shipment }: { zcerp_cl_sd_shp_progress=>stage_text( ls_shipment-stage + 1 ) }| INTO TABLE lt_text.
      ENDIF.
    ENDLOOP.

    shipments_load( ).
    strip->set( val  = |{ lv_done } shipment(s) moved on. { concat_lines_of( table = lt_text
                                                                                      sep   = `; ` ) }|
                type = COND string( WHEN lv_error = abap_true THEN `Warning` ELSE `Success` ) ).

  ENDMETHOD.

  METHOD status_reset.

    DATA(ls_shipment) = VALUE #( mt_shipment[ shipment = shipment ] OPTIONAL ).
    DATA(lv_status) = zcerp_cl_sd_shp_progress=>status_of( ls_shipment-stage ).
    IF lv_status IS INITIAL.
      RETURN.
    ENDIF.

    source_get( )->status_change( EXPORTING shipment = shipment
                                            status   = lv_status
                                            reset    = abap_true
                                  IMPORTING messages = DATA(lt_message)
                                            error    = DATA(lv_error) ).
    shipments_load( ).
    result_show( messages = lt_message
                 error    = lv_error
                 success  = |Shipment { shipment }: "{ zcerp_cl_sd_shp_progress=>stage_text( ls_shipment-stage ) }" reverted.| ).

  ENDMETHOD.

  METHOD deliveries_open.

    source_get( )->open_deliveries_read( EXPORTING planning_point = planning_point
                                         IMPORTING deliveries     = DATA(lt_open)
                                                   messages       = DATA(lt_message) ).
    IF lt_message IS NOT INITIAL.
      strip->set_texts( val  = lt_message
                        type = `Error` ).
      view_display( ).
      RETURN.
    ENDIF.

    IF lt_open IS INITIAL.
      strip->set( `No open deliveries without a shipment.` ).
      view_display( ).
      RETURN.
    ENDIF.

    " the popup of ui-toolkit - the timer of the list waits while it is open
    client->nav_app_call( z2ui5_cl_utk_pop_select=>factory(
        i_tab          = delivery_rows_of( lt_open )
        i_title        = |Deliveries for shipment { shipment }|
        i_multiselect  = abap_true
        i_contentwidth = `44rem`
        i_t_column     = VALUE #( ( name = `DELIVERY`     label = `Delivery` )
                                  ( name = `ISSUE_DATE`   label = `Issue date` )
                                  ( name = `SHIP_TO_NAME` label = `Ship-to party` )
                                  ( name = `GROSS_WEIGHT` label = `Gross weight` ) ) ) ).

  ENDMETHOD.

  METHOD deliveries_add.

    DATA lt_delivery TYPE string_table.

    LOOP AT rows INTO DATA(ls_open).
      INSERT ls_open-delivery INTO TABLE lt_delivery.
    ENDLOOP.
    IF lt_delivery IS INITIAL.
      strip->set( val  = `No delivery marked - nothing assigned.`
                  type = `Warning` ).
      RETURN.
    ENDIF.

    source_get( )->deliveries_change( EXPORTING shipment   = shipment
                                                deliveries = lt_delivery
                                      IMPORTING messages   = DATA(lt_message)
                                                error      = DATA(lv_error) ).
    shipments_load( ).
    result_show( messages = lt_message
                 error    = lv_error
                 success  = |{ lines( lt_delivery ) } delivery(ies) assigned to shipment { shipment }.| ).

  ENDMETHOD.

  METHOD deliveries_remove.

    DATA lt_delivery TYPE string_table.

    LOOP AT t_delivery INTO DATA(ls_delivery) WHERE selected = abap_true.
      INSERT ls_delivery-delivery INTO TABLE lt_delivery.
    ENDLOOP.
    IF lt_delivery IS INITIAL.
      RETURN.
    ENDIF.

    source_get( )->deliveries_change( EXPORTING shipment   = shipment
                                                deliveries = lt_delivery
                                                remove     = abap_true
                                      IMPORTING messages   = DATA(lt_message)
                                                error      = DATA(lv_error) ).
    shipments_load( ).
    result_show( messages = lt_message
                 error    = lv_error
                 success  = |{ lines( lt_delivery ) } delivery(ies) removed from shipment { shipment }.| ).

  ENDMETHOD.

  METHOD carrier_change.

    source_get( )->carrier_change( EXPORTING shipment = shipment
                                             carrier  = carrier
                                   IMPORTING messages = DATA(lt_message)
                                             error    = DATA(lv_error) ).
    shipments_load( ).
    result_show( messages = lt_message
                 error    = lv_error
                 success  = |Shipment { shipment }: carrier changed.| ).

  ENDMETHOD.

  METHOD header_save.

    source_get( )->header_change( EXPORTING shipment = shipment
                                            header   = s_header
                                  IMPORTING messages = DATA(lt_message)
                                            error    = DATA(lv_error) ).
    shipments_load( ).
    result_show( messages = lt_message
                 error    = lv_error
                 success  = |Shipment { shipment }: header data saved.| ).

  ENDMETHOD.

  METHOD outputs_repeat.

    DATA lt_key TYPE string_table.

    LOOP AT t_output INTO DATA(ls_output) WHERE selected = abap_true.
      INSERT ls_output-key INTO TABLE lt_key.
    ENDLOOP.
    IF lt_key IS INITIAL.
      strip->set( val  = `Mark the papers to print again.`
                  type = `Warning` ).
      RETURN.
    ENDIF.
    IF printer IS INITIAL.
      strip->set( val  = `Choose a printer.`
                  type = `Warning` ).
      RETURN.
    ENDIF.

    source_get( )->outputs_repeat( EXPORTING keys     = lt_key
                                             printer  = printer
                                   IMPORTING messages = DATA(lt_message)
                                             error    = DATA(lv_error) ).
    detail_load( ).
    result_show( messages = lt_message
                 error    = lv_error
                 success  = |{ lines( lt_key ) } paper(s) printed on { printer }.| ).

  ENDMETHOD.

  METHOD jump.

    DATA lv_param TYPE string.
    DATA lv_value TYPE string.

    DATA(ls_delivery) = VALUE #( t_delivery[ selected = abap_true ] OPTIONAL ).
    IF ls_delivery IS INITIAL AND t_delivery IS NOT INITIAL.
      ls_delivery = t_delivery[ 1 ].
    ENDIF.
    IF ls_delivery IS INITIAL.
      strip->set( val  = `The shipment has no delivery.`
                  type = `Warning` ).
      view_display( ).
      RETURN.
    ENDIF.

    IF app = `zcerp_cl_sd_ord_app`.
      lv_param = `order`.
      lv_value = ls_delivery-sales_order.
    ELSE.
      lv_param = `delivery`.
      lv_value = ls_delivery-delivery.
    ENDIF.
    client->follow_up_action( val   = z2ui5_if_client=>cs_event-open_new_tab
                              t_arg = VALUE #( ( url_start( app   = app
                                                            param = lv_param
                                                            value = lv_value ) ) ) ).

  ENDMETHOD.

  METHOD confirm.

    mv_pending = action.
    client->nav_app_call( z2ui5_cl_utk_pop_confirm=>factory( i_question_text       = text
                                                             i_title               = `Confirm`
                                                             i_button_text_confirm = `Yes`
                                                             i_button_text_cancel  = `Cancel` ) ).

  ENDMETHOD.

  METHOD result_show.

    IF error = abap_true OR messages IS NOT INITIAL.
      strip->set_texts( val  = messages
                        type = COND string( WHEN error = abap_true THEN `Error` ELSE `Warning` ) ).
    ELSE.
      strip->set( val  = success
                  type = `Success` ).
    ENDIF.

  ENDMETHOD.

  METHOD rows_of.

    LOOP AT shipments INTO DATA(ls_shipment).
      DATA(ls_progress) = zcerp_cl_sd_shp_progress=>progress_of( shipment   = ls_shipment
                                                                 deliveries = deliveries
                                                                 now_date   = now_date
                                                                 now_time   = now_time ).
      DATA(lv_category) = zcerp_cl_sd_shp_progress=>category_of( ls_shipment-stage ).
      IF category IS NOT INITIAL.
        IF category = zcerp_cl_sd_shp_progress=>cs_category-late.
          IF ls_progress-light <> zcerp_cl_sd_shp_progress=>cs_light-red.
            CONTINUE.
          ENDIF.
        ELSEIF category <> lv_category.
          CONTINUE.
        ENDIF.
      ENDIF.

      INSERT VALUE #(
          shipment      = ls_shipment-shipment
          shipment_type = ls_shipment-shipment_type_text
          carrier       = ls_shipment-carrier
          carrier_name  = COND #( WHEN ls_shipment-carrier_name IS NOT INITIAL THEN ls_shipment-carrier_name
                                  WHEN ls_shipment-carrier IS NOT INITIAL THEN ls_shipment-carrier
                                  ELSE `no carrier` )
          plate         = ls_shipment-plate
          external_id   = ls_shipment-external_id
          description   = ls_shipment-description
          planned_start = date_time_text( date = ls_shipment-planned_start_date
                                          time = ls_shipment-planned_start_time )
          actual_start  = COND #( WHEN ls_shipment-actual_start_date IS NOT INITIAL
                                  THEN |started { date_time_text( date = ls_shipment-actual_start_date
                                                                   time = ls_shipment-actual_start_time ) }| )
          stage_text    = zcerp_cl_sd_shp_progress=>stage_text( ls_shipment-stage )
          stage_state   = COND #( WHEN ls_shipment-stage >= 5 THEN `Success`
                                  WHEN ls_shipment-stage >= 3 THEN `Information`
                                  ELSE `None` )
          deliveries    = ls_progress-deliveries
          gross_weight  = COND #( WHEN ls_progress-gross_weight > 0
                                  THEN |{ zabaputil_cl_util_util_context=>conv_number_to_string_short( ls_progress-gross_weight ) } { ls_progress-weight_unit }| )
          picking       = ls_progress-picking
          picking_text  = |{ ls_progress-picking } %|
          loading       = ls_progress-loading
          loading_text  = |{ ls_progress-loading } %|
          goods_issue   = |{ ls_progress-issued } / { ls_progress-deliveries }|
          light_state   = ls_progress-light
          light_text    = SWITCH #( ls_progress-light
                                    WHEN zcerp_cl_sd_shp_progress=>cs_light-red    THEN `overdue`
                                    WHEN zcerp_cl_sd_shp_progress=>cs_light-yellow THEN `tight`
                                    ELSE `on schedule` )
          light_icon    = SWITCH #( ls_progress-light
                                    WHEN zcerp_cl_sd_shp_progress=>cs_light-red    THEN `sap-icon://status-negative`
                                    WHEN zcerp_cl_sd_shp_progress=>cs_light-yellow THEN `sap-icon://status-critical`
                                    ELSE `sap-icon://status-positive` )
          category      = lv_category ) INTO TABLE result.
    ENDLOOP.

  ENDMETHOD.

  METHOD kpis_of.

    result = VALUE #( ( key    = zcerp_cl_sd_shp_progress=>cs_category-planned
                        header = `Planned`
                        value  = |{ kpi-planned }|
                        color  = `Neutral` )
                      ( key    = zcerp_cl_sd_shp_progress=>cs_category-checked_in
                        header = `Checked in`
                        value  = |{ kpi-checked_in }|
                        color  = `Neutral` )
                      ( key    = zcerp_cl_sd_shp_progress=>cs_category-loading
                        header = `Loading`
                        value  = |{ kpi-loading }|
                        color  = `Critical` )
                      ( key    = zcerp_cl_sd_shp_progress=>cs_category-completed
                        header = `Completed`
                        value  = |{ kpi-completed }|
                        color  = `Good` )
                      ( key    = zcerp_cl_sd_shp_progress=>cs_category-late
                        header = `Overdue`
                        value  = |{ kpi-late }|
                        color  = COND #( WHEN kpi-late > 0 THEN `Error` ELSE `Neutral` ) ) ).

  ENDMETHOD.

  METHOD delivery_rows_of.

    LOOP AT deliveries INTO DATA(ls_delivery).
      DATA(lv_picking) = zcerp_cl_sd_shp_progress=>picking_of( VALUE #( ( ls_delivery ) ) ).
      INSERT VALUE #( delivery     = ls_delivery-delivery
                      sales_order  = ls_delivery-sales_order
                      ship_to      = ls_delivery-ship_to
                      ship_to_name = ls_delivery-ship_to_name
                      issue_date   = date_time_text( ls_delivery-issue_date )
                      gross_weight = COND #( WHEN ls_delivery-gross_weight > 0
                                             THEN |{ zabaputil_cl_util_util_context=>conv_number_to_string_short( ls_delivery-gross_weight ) } { ls_delivery-weight_unit }| )
                      picking      = lv_picking
                      picking_text = |{ lv_picking } %|
                      hus          = ls_delivery-hus
                      status       = COND #( WHEN ls_delivery-goods_issue = abap_true THEN `goods issue posted`
                                             WHEN lv_picking >= 100 THEN `picked`
                                             ELSE `in picking` )
                      state        = COND #( WHEN ls_delivery-goods_issue = abap_true THEN `Success`
                                             WHEN lv_picking >= 100 THEN `Information`
                                             ELSE `Warning` ) ) INTO TABLE result.
    ENDLOOP.

  ENDMETHOD.

  METHOD output_rows_of.

    LOOP AT outputs INTO DATA(ls_output).
      INSERT VALUE #( key     = ls_output-key
                      paper   = |{ SWITCH string( ls_output-application
                                                  WHEN `V7` THEN `Shipment`
                                                  WHEN `V2` THEN `Delivery`
                                                  ELSE ls_output-application ) } { ls_output-output_type }|
                      object  = ls_output-object
                      status  = SWITCH #( ls_output-status
                                          WHEN `1` THEN `printed`
                                          WHEN `2` THEN `failed`
                                          ELSE `open` )
                      state   = SWITCH #( ls_output-status
                                          WHEN `1` THEN `Success`
                                          WHEN `2` THEN `Error`
                                          ELSE `None` )
                      printer = ls_output-printer
                      created = date_time_text( date = ls_output-created_on
                                                time = ls_output-created_at ) ) INTO TABLE result.
    ENDLOOP.

  ENDMETHOD.

  METHOD date_time_text.

    IF date IS INITIAL.
      RETURN.
    ENDIF.
    result = zabaputil_cl_util_util_context=>conv_date_to_string( val    = date
                                                                  format = `DD.MM.YYYY` ).
    IF time IS SUPPLIED.
      result = |{ result } { time(2) }:{ time+2(2) }|.
    ENDIF.

  ENDMETHOD.

ENDCLASS.
