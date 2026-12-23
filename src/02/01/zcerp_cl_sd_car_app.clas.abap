"! <p class="shorttext synchronized" lang="en">Parcel carrier - the app</p>
"!
"! Start with: <em>?app_start=zcerp_cl_sd_car_app</em>
"! Use <em>&delivery=80013001</em> to open a sample delivery.
"! Register simulates a shipment and assigns a tracking number per parcel.
"! Edit a parcel on the canvas, then preview or download a PDF. Applied
"! labels remain available while this delivery stays open.
"!
"! The deliveries found are on a map as well (z2ui5_cl_cci_world_map): a
"! line from the city the shipping point ships from to the city of the
"! consignee, dashed while open, moving once registered. Where a shipping
"! point ships from (zcerp_sd_shp) and where a city lies (zcerp_99_geo) are
"! sample settings.
CLASS zcerp_cl_sd_car_app DEFINITION
  INHERITING FROM zcerp_cl_99_app
  PUBLIC
  FINAL
  CREATE PUBLIC.

  PUBLIC SECTION.

    " ONLY bound data here - PUBLIC attributes are serialized every roundtrip
    TYPES:
      BEGIN OF ty_s_row,
        id       TYPE string,
        delivery TYPE string,
        ship_to  TYPE z2ui5_cl_utk_layo_builder=>ty_s_cell_objident,
        place    TYPE string,
        gi_date  TYPE string,
        packages TYPE string,
        " registered or open, and its state - never empty
        shipment TYPE z2ui5_cl_utk_layo_builder=>ty_s_cell_objstatus,
        tracking TYPE string,
      END OF ty_s_row,
      BEGIN OF ty_s_package_row,
        id            TYPE string,
        handling_unit TYPE string,
        packaging     TYPE string,
        " as the user reads and types it: 12,4
        weight        TYPE string,
        unit          TYPE string,
        tracking      TYPE string,
        has_label     TYPE abap_bool,
        " the weight can be changed until the parcel is registered
        editable      TYPE abap_bool,
      END OF ty_s_package_row,
      BEGIN OF ty_s_key_text,
        key  TYPE string,
        text TYPE string,
      END OF ty_s_key_text.
    TYPES ty_t_row TYPE STANDARD TABLE OF ty_s_row WITH EMPTY KEY.
    TYPES ty_t_package_row TYPE STANDARD TABLE OF ty_s_package_row WITH EMPTY KEY.
    TYPES ty_t_key_text TYPE STANDARD TABLE OF ty_s_key_text WITH EMPTY KEY.

    DATA design_page TYPE z2ui5_cl_cci_pdf_designer=>ty_s_page.
    DATA design_rows TYPE z2ui5_cl_cci_pdf_designer=>ty_t_element.
    DATA design_pdf TYPE string.
    DATA export_columns TYPE z2ui5_cl_cci_spreadsheet=>ty_t_column.

    CLASS-METHODS label_studio RETURNING VALUE(result) TYPE REF TO zcerp_cl_sd_car_app.
    METHODS render_label RETURNING VALUE(result) TYPE string.

    " the filter
    DATA selection TYPE REF TO z2ui5_cl_utk_var_filter.
    DATA date_to        TYPE string.
    DATA open_only      TYPE abap_bool.

    " the list
    DATA t_row      TYPE ty_t_row.
    DATA list_title TYPE string.
    DATA delivery_layout TYPE REF TO z2ui5_cl_utk_layo_manager.

    " the delivery chosen
    DATA has_detail     TYPE abap_bool.
    DATA detail_title   TYPE string.
    DATA consignee_name TYPE string.
    DATA consignee_line TYPE string.
    DATA consignee_city TYPE string.
    DATA carrier        TYPE string.
    DATA t_carrier      TYPE ty_t_key_text.
    DATA product        TYPE string.
    DATA t_product      TYPE ty_t_key_text.
    DATA reference      TYPE string.
    DATA t_package      TYPE ty_t_package_row.
    DATA can_ship       TYPE abap_bool.
    DATA is_test        TYPE abap_bool.
    " the body of the last request to the service
    DATA request        TYPE string.
    DATA has_request    TYPE abap_bool.

    " the deliveries found on a map: shipping points, consignees, shipments
    DATA t_ship_marker TYPE z2ui5_cl_cci_world_map=>ty_t_marker.
    DATA t_ship_line   TYPE z2ui5_cl_cci_world_map=>ty_t_line.
    DATA map_text      TYPE string.

    "! The rows of the list
    CLASS-METHODS rows_map
      IMPORTING
        deliveries    TYPE zcerp_if_sd_car_source=>ty_t_delivery
      RETURNING
        VALUE(result) TYPE ty_t_row.

    "! The map of the shipments: a marker per shipping point and per city of
    "! a consignee, a line per shipping point and city - as wide as its
    "! deliveries, dashed while one is open, moving when all are registered
    "! @parameter unplaced | deliveries whose city or shipping point is not
    "!                       on the map
    CLASS-METHODS shipment_map
      IMPORTING
        deliveries  TYPE zcerp_if_sd_car_source=>ty_t_delivery
        ship_points TYPE zcerp_if_sd_car_source=>ty_t_ship_point
        cities      TYPE zcerp_cl_99_geo=>ty_t_city
      EXPORTING
        markers     TYPE z2ui5_cl_cci_world_map=>ty_t_marker
        lines       TYPE z2ui5_cl_cci_world_map=>ty_t_line
        unplaced    TYPE i.

    "! A weight as the user typed it: 12,4 or 12.4 - -1 for what is no
    "! weight
    CLASS-METHODS weight_of_text
      IMPORTING
        val           TYPE clike
      RETURNING
        VALUE(result) TYPE zcerp_if_sd_car_carrier=>ty_weight.

    "! A weight in kilogram - -1 for a unit this app cannot convert
    CLASS-METHODS weight_in_kg
      IMPORTING
        weight        TYPE zcerp_if_sd_car_carrier=>ty_weight
        unit          TYPE clike
      RETURNING
        VALUE(result) TYPE zcerp_if_sd_car_carrier=>ty_weight.

    "! The parcels to send, their weights in kilogram - what cannot be read
    "! as messages
    CLASS-METHODS parcels_of
      IMPORTING
        packages TYPE ty_t_package_row
      EXPORTING
        parcels  TYPE zcerp_if_sd_car_carrier=>ty_t_parcel
        messages TYPE string_table.

    "! The product that fits the country of the consignee: the first one
    "! the service offers for it
    CLASS-METHODS product_default
      IMPORTING
        products      TYPE zcerp_if_sd_car_carrier=>ty_t_product
        country       TYPE clike
      RETURNING
        VALUE(result) TYPE string.

  PROTECTED SECTION.
    METHODS app_main REDEFINITION.
    DATA client      TYPE REF TO z2ui5_if_client.
    " The embedded simulation supplies all deliveries.
    DATA mo_source   TYPE REF TO zcerp_if_sd_car_source.
    " the delivery chosen, as the source gave it
    DATA ms_detail   TYPE zcerp_if_sd_car_source=>ty_s_detail.
    " the labels of this session, by the id of the package row - not bound,
    " they never travel to the browser with the view
    DATA mt_label    TYPE zcerp_if_sd_car_carrier=>ty_t_label.

    METHODS view_display.
    METHODS layouts_init.
    METHODS on_event.
    METHODS deliveries_load.
    METHODS delivery_load
      IMPORTING
        delivery TYPE string.
    METHODS carriers_load.
    METHODS products_load.
    METHODS shipment_get
      EXPORTING
        shipment TYPE zcerp_if_sd_car_carrier=>ty_s_shipment
        messages TYPE string_table.
    METHODS check.
    METHODS ship.
    METHODS label_download
      IMPORTING
        id TYPE string.
    METHODS packages_map.
    METHODS messages_show
      IMPORTING
        messages TYPE string_table
        type     TYPE string DEFAULT `Error`.

    TYPES:
      BEGIN OF ty_s_layout,
        id TYPE string,
        rows TYPE z2ui5_cl_cci_pdf_designer=>ty_t_element,
      END OF ty_s_layout.
    DATA layouts TYPE STANDARD TABLE OF ty_s_layout WITH EMPTY KEY.
    DATA design_id TYPE string.
    DATA from_lab TYPE abap_bool.
  PRIVATE SECTION.
    METHODS design_open IMPORTING id TYPE string.
    METHODS design_view.
    METHODS design_event.
    METHODS design_columns
      IMPORTING
        val           TYPE string
        old           TYPE zabapdoc_cl_adoc_pdf_form=>ty_t_column OPTIONAL
      RETURNING
        VALUE(result) TYPE zabapdoc_cl_adoc_pdf_form=>ty_t_column.
ENDCLASS.


CLASS zcerp_cl_sd_car_app IMPLEMENTATION.

  METHOD label_studio.
    result = NEW #( ).
    result->from_lab = abap_true.
  ENDMETHOD.

  METHOD app_main.

    me->client = client.

    IF design_id IS NOT INITIAL.
      design_event( ).
      RETURN.
    ENDIF.
    IF client->check_on_init( ).
      export_columns = VALUE #( type = `String`
          ( label = `Handling unit` property = `HANDLING_UNIT` )
          ( label = `Packaging` property = `PACKAGING` )
          ( label = `Weight` property = `WEIGHT` )
          ( label = `Unit` property = `UNIT` )
          ( label = `Tracking` property = `TRACKING` ) ).
      layouts_init( ).
      selection = z2ui5_cl_utk_var_filter=>factory_by_fields(
          fields = VALUE #( ( name = `DELIVERY`       label = `Delivery` )
                            ( name = `SHIPPING_POINT` label = `Shipping point` ) )
          langu  = `E`
          app    = zabaputil_cl_util_util_context=>rtti_get_classname_by_ref( me ) ).
      mo_source = NEW zcerp_cl_sd_car_source_live( ).
      open_only = abap_true.
      DATA(lv_delivery) = client->get_start_param( `delivery` ).
      IF from_lab = abap_true.
        lv_delivery = `80013001`.
        open_only = abap_false.
      ENDIF.
      IF lv_delivery IS INITIAL.
        lv_delivery = sample( `SD_CARRIER_DELIVERIES` ).
      ENDIF.
      selection->set_value( name  = `DELIVERY`
                            val   = lv_delivery
                            upper = abap_true ).
      IF lv_delivery IS NOT INITIAL.
        deliveries_load( ).
        IF lv_delivery IS NOT INITIAL AND lines( t_row ) = 1.
          delivery_load( t_row[ 1 ]-delivery ).
          IF from_lab = abap_true AND t_package IS NOT INITIAL.
            design_open( t_package[ 1 ]-id ).
          ENDIF.
        ENDIF.
      ELSE.
        strip->set( `Enter a delivery or a shipping point and search.` ).
      ENDIF.
      view_display( ).
    ELSEIF client->check_on_navigated( ).
      " back from a popup - the layout popup of the delivery list among them
      z2ui5_cl_utk_layo_pop=>take_over( client = client layout = delivery_layout ).
      " back from the dialog of a select-option, or from a popup of the app
      selection->main( client ).
      view_display( ).
    ELSEIF client->check_on_event( ).
      " the events of the select-options first
      IF selection->main( client ) = abap_false.
        on_event( ).
      ENDIF.
    ENDIF.

  ENDMETHOD.

  METHOD view_display.

    IF design_id IS NOT INITIAL.
      design_view( ).
      RETURN.
    ENDIF.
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

    DATA(box) = zcerp_cl_99_showcase=>workspace( page = page app = `ZCERP_CL_SD_CAR_APP`
        title = `Carriers` ).

    selection->set_output( client = client
                           view   = box ).

    box->ele( `HBox`
        )->a( n = `alignItems` v = `End`
        )->a( n = `wrap`       v = `Wrap`


        )->ele( `VBox`
            )->a( n = `class` v = `sapUiSmallMarginEnd`
            )->tag( `Label`
                )->a( n = `text`     v = `Goods issue until`
                )->a( n = `labelFor` v = `date_to`
            )->tag( `DatePicker`
                )->a( n = `id`            v = `date_to`
                )->a( n = `value`         v = client->_bind( date_to )
                )->a( n = `valueFormat`   v = `yyyyMMdd`
                )->a( n = `displayFormat` v = `dd.MM.yyyy`
                )->a( n = `width`         v = `10rem`
        )->end(

        )->tag( `CheckBox`
            )->a( n = `text`     v = `Only without tracking number`
            )->a( n = `selected` v = client->_bind( open_only )
            )->a( n = `class`    v = `sapUiSmallMarginEnd`
        )->tag( `Button`
            )->a( n = `text`  v = `Search`
            )->a( n = `icon`  v = `sap-icon://search`
            )->a( n = `type`  v = `Emphasized`
            )->a( n = `press` v = client->_event( `SEARCH` ) ).

    strip->set_output( client      = client
                       view        = box
                       style_class = `sapUiSmallMarginTop` ).

    " a press on a row opens the delivery
    z2ui5_cl_utk_layo_builder=>xml_build_table(
        i_data         = REF #( t_row )
        i_no_data_text = `No delivery`
        i_xml          = box->ele( `VBox`
                             )->a( n = `class` v = `sapUiSmallMarginTop` )
        i_client       = client
        i_layout       = delivery_layout
        i_headertext   = client->_bind( list_title )
        i_col_sort     = abap_true
        i_col_type     = `Navigation`
        i_col_bind_to  = `DELIVERY` ).

    " A hidden vector map has no viewport. Mount it only with a nonempty route set.
    IF t_ship_line IS NOT INITIAL.
      DATA(map) = box->ele( `Panel`
          )->a( n = `headerText` v = `Shipments on the map`
          )->a( n = `expandable` v = `true`
          )->a( n = `expanded`   v = `true`
          )->a( n = `class`      v = `sapUiSmallMarginTop` ).

      map->tag( `Text`
          )->a( n = `text`  v = client->_bind( map_text )
          )->a( n = `class` v = `sapUiTinyMarginBottom` ).

      z2ui5_cl_cci_world_map=>render(
          view    = map
          markers = client->_bind( t_ship_marker )
          lines   = client->_bind( t_ship_line )
          focus       = `DE,AT`
          height      = `420px`
          zoombuttons = `false` ).

      " jsvectormap appends its tooltip to the body; the rule body > div
      " { height: 100% } of the abap2UI5 page stretched it to a blue bar over
      " the whole page - the tooltip keeps the height of its text
      map->tag( n = `HTML` ns = `core`
          )->a( n = `content` v = `<style>.jvm-tooltip\{height:auto\}</style>` ).
    ENDIF.

    DATA(panel) = box->ele( `Panel`
        )->a( n = `headerText` v = client->_bind( detail_title )
        )->a( n = `visible`    v = client->_bind( has_detail )
        )->a( n = `class`      v = `sapUiMediumMarginTop` ).

    panel->ele( `HBox`
        )->a( n = `wrap` v = `Wrap`

        )->ele( `VBox`
            )->a( n = `class` v = `sapUiLargeMarginEnd sapUiSmallMarginBottom`
            )->tag( `Label`
                )->a( n = `text` v = `Consignee`
            )->tag( `Text`
                )->a( n = `text`  v = client->_bind( consignee_name )
                )->a( n = `class` v = `sapUiTinyMarginTop`
            )->tag( `Text`
                )->a( n = `text` v = client->_bind( consignee_line )
            )->tag( `Text`
                )->a( n = `text` v = client->_bind( consignee_city )
        )->end(

        )->ele( `VBox`
            )->a( n = `class` v = `sapUiMediumMarginEnd`
            )->tag( `Label`
                )->a( n = `text`     v = `Parcel service`
                )->a( n = `labelFor` v = `carrier`
            )->ele( `HBox`
                )->a( n = `alignItems` v = `Center`
                )->ele( `Select`
                    )->a( n = `id`          v = `carrier`
                    )->a( n = `selectedKey` v = client->_bind( carrier )
                    )->a( n = `items`       v = client->_bind( t_carrier )
                    )->a( n = `change`      v = client->_event( `CARRIER` )
                    )->a( n = `width`       v = `16rem`
                    )->tag( n = `Item` ns = `core`
                        )->a( n = `key`  v = `{KEY}`
                        )->a( n = `text` v = `{TEXT}`
                )->end(
            )->end(
        )->end(

        )->ele( `VBox`
            )->a( n = `class` v = `sapUiMediumMarginEnd`
            )->tag( `Label`
                )->a( n = `text`     v = `Product`
                )->a( n = `labelFor` v = `product`
            )->ele( `Select`
                )->a( n = `id`          v = `product`
                )->a( n = `selectedKey` v = client->_bind( product )
                )->a( n = `items`       v = client->_bind( t_product )
                )->a( n = `width`       v = `16rem`
                )->tag( n = `Item` ns = `core`
                    )->a( n = `key`  v = `{KEY}`
                    )->a( n = `text` v = `{TEXT}`
            )->end(
        )->end(

        )->ele( `VBox`
            )->tag( `Label`
                )->a( n = `text`     v = `Reference`
                )->a( n = `labelFor` v = `reference`
            )->tag( `Input`
                )->a( n = `id`    v = `reference`
                )->a( n = `value` v = client->_bind( reference )
                )->a( n = `width` v = `12rem` ).

    panel->tag( `MessageStrip`
        )->a( n = `text`     v = `Test mode: nothing is sent to the parcel service, the tracking number and label are made up.`
        )->a( n = `type`     v = `Warning`
        )->a( n = `showIcon` v = `true`
        )->a( n = `visible`  v = client->_bind( is_test )
        )->a( n = `class`    v = `sapUiSmallMarginBottom` ).

    z2ui5_cl_cci_spreadsheet=>render( view = panel tableid = `parcelList`
        filename = `packing-list.xlsx` text = `Export packing list`
        columns = client->_bind( val = export_columns omit_initial = abap_true ) ).
    panel->ele( `Table`
        )->a( n = `id` v = `parcelList`
        )->a( n = `items`      v = client->_bind( t_package )
        )->a( n = `headerText` v = `Packages`
        )->a( n = `noDataText` v = `No package`

        )->ele( `columns`
            )->ele( `Column`
                )->tag( `Text`
                    )->a( n = `text` v = `Handling unit`
            )->end(
            )->ele( `Column`
                )->a( n = `width` v = `9rem`

                )->tag( `Text`
                    )->a( n = `text` v = `Packaging material`
            )->end(
            )->ele( `Column`
                )->a( n = `width`  v = `8rem`
                )->a( n = `hAlign` v = `End`

                )->tag( `Text`
                    )->a( n = `text` v = `Weight`
            )->end(
            )->ele( `Column`
                )->a( n = `width` v = `5rem`

                )->tag( `Text`
                    )->a( n = `text` v = `Unit`
            )->end(
            )->ele( `Column`
                )->tag( `Text`
                    )->a( n = `text` v = `Tracking number`
            )->end(
            )->ele( `Column`
                )->a( n = `width` v = `8rem`

                )->tag( `Text`
                    )->a( n = `text` v = `Label`
            )->end(
        )->end(

        )->ele( `items`
            )->ele( `ColumnListItem`
                )->ele( `cells`
                    )->tag( `Text`
                        )->a( n = `text` v = `{HANDLING_UNIT}`
                    )->tag( `Text`
                        )->a( n = `text` v = `{PACKAGING}`
                    )->tag( `Input`
                        )->a( n = `value`     v = `{WEIGHT}`
                        )->a( n = `textAlign` v = `End`
                        )->a( n = `editable`  v = `{EDITABLE}`
                    )->tag( `Text`
                        )->a( n = `text` v = `{UNIT}`
                    )->tag( `Text`
                        )->a( n = `text` v = `{TRACKING}`
                    )->ele( `HBox`
                        )->tag( `Button`
                            )->a( n = `icon` v = `sap-icon://edit`
                            )->a( n = `tooltip` v = `Design label`
                            )->a( n = `press` v = client->_event( val = `DESIGN_LABEL` arg = `${ID}` )
                        )->tag( `Button`
                            )->a( n = `text`    v = `PDF`
                            )->a( n = `icon`    v = `sap-icon://download`
                            )->a( n = `enabled` v = `{HAS_LABEL}`
                            )->a( n = `press`   v = client->_event( val = `LABEL` arg = `${ID}` ) ).

    panel->ele( `HBox`
        )->a( n = `justifyContent` v = `End`
        )->a( n = `class`          v = `sapUiSmallMarginTop`
        )->tag( `Button`
            )->a( n = `text`  v = `Inspect`
            )->a( n = `icon`  v = `sap-icon://accept`
            )->a( n = `press` v = client->_event( `CHECK` )
            )->a( n = `class` v = `sapUiSmallMarginEnd`
        )->tag( `Button`
            )->a( n = `text`    v = `Register`
            )->a( n = `icon`    v = `sap-icon://paper-plane`
            )->a( n = `type`    v = `Emphasized`
            )->a( n = `enabled` v = client->_bind( can_ship )
            )->a( n = `press`   v = client->_event( `SHIP` ) ).

    panel->ele( `Panel`
        )->a( n = `headerText` v = `Request to the parcel service`
        )->a( n = `expandable` v = `true`
        )->a( n = `visible`    v = client->_bind( has_request )
        )->a( n = `class`      v = `sapUiSmallMarginTop`
        )->tag( `TextArea`
            )->a( n = `value`    v = client->_bind( request )
            )->a( n = `editable` v = `false`
            )->a( n = `rows`     v = `12`
            )->a( n = `width`    v = `100%` ).

    client->view_display( view->stringify( ) ).

  ENDMETHOD.

  METHOD layouts_init.

    delivery_layout = z2ui5_cl_utk_layo_manager=>factory(
        data     = REF #( t_row )
        control  = z2ui5_cl_utk_layo_manager=>m_table
        handle01 = zabaputil_cl_util_util_context=>rtti_get_classname_by_ref( me )
        handle02 = `DELIVERIES`
        t_column = VALUE #( ( fname = `ID`       hidden = abap_true )
                            ( fname = `DELIVERY` text = `Delivery` width = `8rem` )
                            ( fname = `SHIP_TO`  text = `Ship-to party` )
                            ( fname = `PLACE`    text = `City` )
                            ( fname = `GI_DATE`  text = `Goods issue` width = `8rem` )
                            ( fname = `PACKAGES` text = `Packages` width = `7rem` halign = `End` )
                            ( fname = `SHIPMENT` text = `Shipment` width = `10rem` )
                            ( fname = `TRACKING` text = `Tracking number` width = `12rem` ) ) ).

  ENDMETHOD.

  METHOD on_event.

    CASE client->get_event( ).
      WHEN `SEARCH`.
        deliveries_load( ).
        view_display( ).
      WHEN `ROW_SELECT`.
        " a delivery of the list
        delivery_load( client->get_event_arg( ) ).
      WHEN `CARRIER`.
        products_load( ).
      WHEN `CHECK`.
        check( ).
      WHEN `SHIP`.
        ship( ).
        view_display( ).
      WHEN `DESIGN_LABEL`.
        design_open( client->get_event_arg( ) ).
        view_display( ).
      WHEN `LABEL`.
        label_download( client->get_event_arg( ) ).
      WHEN OTHERS.
        " the settings and the column sort of the delivery list
        z2ui5_cl_utk_layo_pop=>on_event_layout( client = client
                                                layout = delivery_layout
                                                data   = REF #( t_row ) ).
    ENDCASE.

  ENDMETHOD.

  METHOD deliveries_load.

    CLEAR: t_row, list_title, t_ship_marker, t_ship_line, map_text.
    strip->clear( ).


    TRY.
        mo_source->deliveries_read( EXPORTING filter     = VALUE #( delivery       = selection->range( name  = `DELIVERY`
                                                                                                       upper = abap_true )
                                                                    shipping_point = selection->range( name  = `SHIPPING_POINT`
                                                                                                       upper = abap_true )
                                                                    date_to        = CONV d( date_to )
                                                                    open_only      = open_only )
                                    IMPORTING deliveries = DATA(lt_delivery)
                                              messages   = DATA(lt_message) ).
        t_row = rows_map( lt_delivery ).
        list_title = |Deliveries ({ lines( t_row ) })|.

        mo_source->places_read( IMPORTING ship_points = DATA(lt_ship_point)
                                          cities      = DATA(lt_city) ).
        shipment_map( EXPORTING deliveries  = lt_delivery
                                ship_points = lt_ship_point
                                cities      = lt_city
                      IMPORTING markers     = t_ship_marker
                                lines       = t_ship_line
                                unplaced    = DATA(lv_unplaced) ).
        map_text = |From the shipping point to the ship-to party: dashed open, moving registered.| &&
                   COND #( WHEN lv_unplaced > 0
                           THEN | { lv_unplaced } delivery(ies) without a place on the map (tables ZCERP_SD_SHP, ZCERP_99_GEO).| ).
        IF lt_message IS NOT INITIAL.
          messages_show( messages = lt_message
                         type     = COND #( WHEN t_row IS INITIAL THEN `Error` ELSE `Warning` ) ).
        ENDIF.

      CATCH cx_root INTO DATA(lx_error).
        strip->set( val  = lx_error->get_text( )
                    type = `Error` ).
    ENDTRY.


  ENDMETHOD.

  METHOD delivery_load.

    CLEAR: layouts, ms_detail, mt_label, t_package, detail_title, consignee_name, consignee_line, consignee_city,
           request, reference.
    has_detail  = abap_false.
    has_request = abap_false.
    can_ship    = abap_false.

    TRY.
        mo_source->delivery_read( EXPORTING delivery = delivery
                                  IMPORTING detail   = ms_detail
                                            messages = DATA(lt_message) ).
        IF ms_detail IS INITIAL.
          messages_show( lt_message ).
          RETURN.
        ENDIF.

        DATA(ls_to) = ms_detail-consignee.
        detail_title   = |Delivery { ms_detail-delivery } to { ms_detail-ship_to }|.
        consignee_name = condense( |{ ls_to-name1 } { ls_to-name2 }| ).
        consignee_line = condense( |{ ls_to-street } { ls_to-house }| ).
        consignee_city = condense( |{ ls_to-postal_code } { ls_to-city }, { ls_to-country }| ).
        reference      = ms_detail-delivery.
        packages_map( ).
        carriers_load( ).
        has_detail = abap_true.

        IF lt_message IS NOT INITIAL.
          messages_show( messages = lt_message
                         type     = `Warning` ).
        ELSEIF NOT line_exists( t_package[ editable = abap_true ] ).
          strip->set( val  = |Delivery { ms_detail-delivery } is already registered.|
                      type = `Success` ).
        ELSE.
          strip->clear( ).
        ENDIF.

      CATCH cx_root INTO DATA(lx_error).
        strip->set( val  = lx_error->get_text( )
                    type = `Error` ).
    ENDTRY.


  ENDMETHOD.

  METHOD packages_map.

    CLEAR t_package.
    LOOP AT ms_detail-t_package INTO DATA(ls_package).
      DATA(lv_id) = |{ sy-tabix }|.
      " a label of this session, else the one the source keeps
      DATA(lv_has_label) = xsdbool( ls_package-label IS NOT INITIAL
                                    OR line_exists( mt_label[ handling_unit = lv_id ] ) ).
      INSERT VALUE #( id            = lv_id
                      handling_unit = COND #( WHEN ls_package-handling_unit IS INITIAL
                                              THEN `(whole delivery)`
                                              ELSE ls_package-handling_unit )
                      packaging     = ls_package-packaging
                      weight        = zabaputil_cl_util_util_context=>conv_number_to_string_short( ls_package-weight )
                      unit          = ls_package-weight_unit
                      tracking      = ls_package-tracking
                      has_label     = lv_has_label
                      editable      = xsdbool( ls_package-tracking IS INITIAL ) ) INTO TABLE t_package.
    ENDLOOP.
    can_ship = xsdbool( line_exists( t_package[ editable = abap_true ] ) ).

  ENDMETHOD.

  METHOD carriers_load.

    DATA(lt_info) = mo_source->carriers_read( ).
    t_carrier = VALUE #( FOR ls_info IN lt_info ( key  = ls_info-id
                                                  text = ls_info-name ) ).
    IF t_carrier IS INITIAL.
      CLEAR: carrier, t_product, product.
      is_test  = abap_false.
      can_ship = abap_false.
      strip->set( val  = `Demo parcel service unavailable.`
                  type = `Warning` ).
      RETURN.
    ENDIF.
    IF NOT line_exists( t_carrier[ key = carrier ] ).
      carrier = t_carrier[ 1 ]-key.
    ENDIF.
    products_load( ).

  ENDMETHOD.

  METHOD products_load.

    CLEAR: t_product, product.
    is_test = abap_false.

    DATA(li_carrier) = mo_source->carrier_get( carrier ).
    IF li_carrier IS NOT BOUND.
      RETURN.
    ENDIF.
    DATA(ls_info) = li_carrier->describe( ).
    is_test   = ls_info-test.
    t_product = VALUE #( FOR ls_product IN ls_info-t_product ( key  = ls_product-code
                                                               text = |{ ls_product-text } ({ ls_product-code })| ) ).
    product = product_default( products = ls_info-t_product
                               country  = ms_detail-consignee-country ).


  ENDMETHOD.

  METHOD shipment_get.

    CLEAR: shipment, messages.

    " the parcels without a tracking number: the others are sent already
    parcels_of( EXPORTING packages = VALUE #( FOR ls_row IN t_package WHERE ( editable = abap_true ) ( ls_row ) )
                IMPORTING parcels  = DATA(lt_parcel)
                          messages = messages ).

    shipment = VALUE #( reference = condense( reference )
                        product   = product
                        consignee = ms_detail-consignee
                        t_parcel  = lt_parcel ).

  ENDMETHOD.

  METHOD check.

    shipment_get( IMPORTING shipment = DATA(ls_shipment)
                            messages = DATA(lt_message) ).
    DATA(li_carrier) = mo_source->carrier_get( carrier ).
    IF li_carrier IS NOT BOUND.
      INSERT `Choose a parcel service.` INTO TABLE lt_message.
    ELSEIF lt_message IS INITIAL.
      lt_message = li_carrier->check( ls_shipment ).
    ENDIF.

    IF lt_message IS INITIAL.
      strip->set( val  = |The shipment with { lines( ls_shipment-t_parcel ) } package(s) can be registered.|
                  type = `Success` ).
    ELSE.
      messages_show( lt_message ).
    ENDIF.

  ENDMETHOD.

  METHOD ship.

    shipment_get( IMPORTING shipment = DATA(ls_shipment)
                            messages = DATA(lt_message) ).
    DATA(li_carrier) = mo_source->carrier_get( carrier ).
    IF li_carrier IS NOT BOUND.
      INSERT `Choose a parcel service.` INTO TABLE lt_message.
    ENDIF.
    IF ls_shipment-t_parcel IS INITIAL AND lt_message IS INITIAL.
      INSERT `All packages are registered already.` INTO TABLE lt_message.
    ENDIF.
    IF lt_message IS NOT INITIAL.
      messages_show( lt_message ).
      RETURN.
    ENDIF.

    TRY.
        DATA(ls_result) = li_carrier->ship( ls_shipment ).
      CATCH cx_root INTO DATA(lx_error).
        strip->set( val  = lx_error->get_text( )
                    type = `Error` ).
        RETURN.
    ENDTRY.

    request     = ls_result-request.
    has_request = xsdbool( request IS NOT INITIAL ).

    " the labels to the rows: a row's id stands for its handling unit here,
    " the delivery itself has none
    LOOP AT ls_result-t_label INTO DATA(ls_label).
      LOOP AT ms_detail-t_package ASSIGNING FIELD-SYMBOL(<ls_package>)
           WHERE handling_unit = ls_label-handling_unit AND tracking IS INITIAL.
        <ls_package>-tracking = ls_label-tracking.
        INSERT VALUE #( handling_unit = |{ sy-tabix }|
                        tracking      = ls_label-tracking
                        label         = ls_label-label
                        format        = ls_label-format ) INTO TABLE mt_label.
        EXIT.
      ENDLOOP.
    ENDLOOP.

    DATA lv_saved TYPE abap_bool.
    DATA lt_save_message TYPE string_table.
    IF ls_result-t_label IS NOT INITIAL.
      mo_source->tracking_save( EXPORTING delivery = ms_detail-delivery
                                          labels   = ls_result-t_label
                                IMPORTING saved    = lv_saved
                                          messages = lt_save_message ).
    ENDIF.
    packages_map( ).

    IF ls_result-error = abap_true.
      DATA(lt_all) = ls_result-messages.
      INSERT LINES OF lt_save_message INTO TABLE lt_all.
      messages_show( lt_all ).
    ELSEIF lv_saved = abap_false.
      DATA(lt_warning) = VALUE string_table( ( |{ lines( ls_result-t_label ) } package(s) registered.| ) ).
      INSERT LINES OF ls_result-messages INTO TABLE lt_warning.
      INSERT LINES OF lt_save_message INTO TABLE lt_warning.
      messages_show( messages = lt_warning
                     type     = `Warning` ).
    ELSE.
      DATA(lt_success) = VALUE string_table( ( |{ lines( ls_result-t_label ) } package(s) registered, |
                                               && |the tracking numbers are in the delivery.| ) ).
      INSERT LINES OF ls_result-messages INTO TABLE lt_success.
      messages_show( messages = lt_success
                     type     = `Success` ).
    ENDIF.

    " the list shows the new state
    DATA(lv_info)      = strip->mv_text.
    DATA(lv_info_type) = strip->mv_type.
    deliveries_load( ).
    strip->set( val  = lv_info
                type = lv_info_type ).

  ENDMETHOD.

  METHOD design_open.
    READ TABLE t_package INTO DATA(package) WITH KEY id = id.
    IF sy-subrc <> 0.
      RETURN.
    ENDIF.
    design_id = id.
    CLEAR design_pdf.
    design_page = VALUE #( format = `102x152` orientation = `P` ).
    READ TABLE layouts INTO DATA(saved) WITH KEY id = id.
    IF sy-subrc = 0.
      design_rows = saved-rows.
      RETURN.
    ENDIF.
    DATA(code) = COND string( WHEN package-tracking IS INITIAL THEN |DEMO-{ ms_detail-delivery }-{ id }|
                              ELSE package-tracking ).
    design_rows = VALUE #( x = 7 w = 88
        ( id = `1` type = `TEXT` h = 8 size = 12 name = `Delivery` y = 16 text = |Delivery { ms_detail-delivery }| )
        ( id = `2` type = `TEXT` h = 8 size = 15 name = `Recipient` y = 34 text = consignee_name )
        ( id = `3` type = `TEXT` h = 8 size = 12 name = `Street` y = 45 text = consignee_line )
        ( id = `4` type = `TEXT` h = 8 size = 12 name = `City` y = 55 text = consignee_city )
        ( id = `5` type = `TEXT` h = 8 size = 12 name = `Parcel` y = 75 text = |{ package-handling_unit } / { package-weight } { package-unit }| )
        ( id = `6` name = `Tracking` y = 97 h = 25 type = `BARCODE` symbology = `CODE128` size = 0 text = code )
        ( id = `7` type = `TEXT` h = 8 size = 12 name = `Number` y = 127 text = code ) ).
  ENDMETHOD.

  METHOD design_view.
    DATA(view) = z2ui5_cl_ui5_view_builder=>factory( ).
    DATA(root) = view->ele( n = `View` ns = `mvc`
        )->a( n = `xmlns` v = `sap.m`
        )->a( n = `xmlns:core` v = `sap.ui.core`
        )->a( n = `xmlns:mvc` v = `sap.ui.core.mvc`
        )->a( n = `height` v = `100%` ).
    z2ui5_cl_cci=>xmlns( root ).
    DATA(page) = root->ele( `Page`
        )->a( n = `class` v = `erpWork erpStudio`
        )->a( n = `title` v = |Label studio / Parcel { design_id }|
        )->a( n = `showNavButton` v = `true`
        )->a( n = `navButtonPress` v = client->_event( `CANCEL` ) ).
    zcerp_cl_99_showcase=>apply_theme( page ).
    zcerp_cl_99_showcase=>source_link( parent = page->ele( `headerContent` ) app = `ZCERP_CL_SD_CAR_APP` ).
    zcerp_cl_99_showcase=>hint( parent = page text = `Drag the address on the label, then preview the PDF to check the layout.` ).
    DATA(bar) = page->ele( `OverflowToolbar` ).
    bar->tag( `Button`
        )->a( n = `text` v = `Reset`
        )->a( n = `press` v = client->_event( `DEFAULT` )
        )->tag( `ToolbarSpacer`
        )->tag( `Button`
            )->a( n = `text` v = `Download PDF`
            )->a( n = `press` v = client->_event( `SAVE_PDF` ) ).
    DATA(hint) = `Test label. Register the parcel first to apply a layout with tracking. You can preview and download a draft now.`.
    IF line_exists( t_package[ id = design_id has_label = abap_true ] ).
      hint = `Test label. Apply keeps this layout for the selected parcel until you reopen the delivery.`.
      bar->tag( `Button` )->a( n = `text` v = `Apply to parcel` )->a( n = `press` v = client->_event( `APPLY` ) ).
    ENDIF.
    page->tag( `MessageStrip` )->a( n = `text` t = hint ).
    IF design_pdf IS INITIAL.
      bar->tag( `Button`
          )->a( n = `text` v = `Preview PDF`
          )->a( n = `type` v = `Emphasized`
          )->a( n = `press` v = client->_event( `PREVIEW` ) ).
      z2ui5_cl_cci_pdf_designer=>render( view = page page = client->_bind( design_page )
          elements = client->_bind( design_rows ) height = `75vh` ).
    ELSE.
      bar->tag( `Button` )->a( n = `text` v = `Edit layout` )->a( n = `press` v = client->_event( `EDIT` ) ).
      z2ui5_cl_cci_doc_preview=>render( view = page value = client->_bind( design_pdf )
          mimetype = z2ui5_cl_cci_doc_preview=>cs_mime-pdf height = `75vh` ).
    ENDIF.
    client->view_display( view->stringify( ) ).
  ENDMETHOD.

  METHOD design_event.
    DATA(action) = client->get_event( ).
    TRY.
        CASE action.
          WHEN `CANCEL`.
            CLEAR: design_id, design_pdf, design_rows.
          WHEN `EDIT`.
            CLEAR design_pdf.
          WHEN `DEFAULT`.
            DATA(backup) = layouts.
            DELETE layouts WHERE id = design_id.
            design_open( design_id ).
            layouts = backup.
          WHEN `PREVIEW`.
            design_pdf = render_label( ).
          WHEN `SAVE_PDF`.
            DATA(file) = render_label( ).
            client->follow_up_action( val = z2ui5_if_client=>cs_event-download_b64_file
                t_arg = VALUE #( ( |data:application/pdf;base64,{ file }| ) ( |demo-{ ms_detail-delivery }-{ design_id }.pdf| ) ) ).
            RETURN.
          WHEN `APPLY`.
            READ TABLE t_package INTO DATA(package) WITH KEY id = design_id has_label = abap_true.
            IF sy-subrc = 0.
              DATA(pdf) = render_label( ).
              DELETE mt_label WHERE handling_unit = design_id.
              INSERT VALUE #( handling_unit = design_id tracking = package-tracking label = pdf format = `PDF` ) INTO TABLE mt_label.
              DELETE layouts WHERE id = design_id.
              INSERT VALUE #( id = design_id rows = design_rows ) INTO TABLE layouts.
              CLEAR: design_id, design_pdf, design_rows.
            ENDIF.
        ENDCASE.
      CATCH cx_root INTO DATA(error).
        client->message_box_display( text = error->get_text( ) ).
        RETURN.
    ENDTRY.
    view_display( ).
  ENDMETHOD.

  " Adapted from app-pdf-form-editor, design_store and design_columns. See vendor/.
  METHOD render_label.
    DATA(form) = VALUE zabapdoc_cl_adoc_pdf_form=>ty_s_form( absolute = abap_true format = `102x152` ).
    DATA ls_element TYPE zabapdoc_cl_adoc_pdf_form=>ty_s_element.
    LOOP AT design_rows ASSIGNING FIELD-SYMBOL(<row>).
      CLEAR ls_element.
      ls_element-type = <row>-type.
      ls_element-text = <row>-text.
      ls_element-name = <row>-name.
      ls_element-every_page = <row>-every_page.
      ls_element-x = <row>-x.
      ls_element-y = <row>-y.
      ls_element-w = <row>-w.
      ls_element-h = <row>-h.
      ls_element-font = <row>-font.
      ls_element-size = <row>-size.
      ls_element-color = <row>-color.
      ls_element-align = <row>-align.
      ls_element-fill = <row>-fill.
      ls_element-source = <row>-source.
      ls_element-symbology = <row>-symbology.
      ls_element-angle = <row>-angle.
      ls_element-opacity = <row>-opacity.
      ls_element-radius = <row>-radius.
      ls_element-block = <row>-block.
      ls_element-t_column = design_columns( <row>-columns ).
      " an image the canvas was given or the user put on it
      IF <row>-image CS `;base64,`.
        ls_element-image = zabapdoc_cl_adoc_pdf_context=>conv_decode_x_base64(
                               substring_after( val = <row>-image
                                                sub = `;base64,` ) ).
      ENDIF.
      INSERT ls_element INTO TABLE form-t_element.
    ENDLOOP.
    INSERT VALUE #( type = `TEXT` x = 7 y = 4 w = 88 h = 8 size = 11 color = `B00020`
                    text = `TEST LABEL - DO NOT SHIP` ) INTO TABLE form-t_element.
    result = zabaputil_cl_util_util_context=>conv_encode_x_base64( zabapdoc_cl_adoc_pdf_form=>render( form ) ).
  ENDMETHOD.

  METHOD design_columns.

    DATA ls_column TYPE zabapdoc_cl_adoc_pdf_form=>ty_s_column.
    DATA ls_old    TYPE zabapdoc_cl_adoc_pdf_form=>ty_s_column.
    DATA lv_index  TYPE i.
    DATA lv_width  TYPE string.

    SPLIT val AT |\n| INTO TABLE DATA(lt_line).
    LOOP AT lt_line INTO DATA(lv_line).
      IF lv_line IS INITIAL.
        CONTINUE.
      ENDIF.
      CLEAR ls_column.
      CLEAR lv_width.
      SPLIT lv_line AT `|` INTO ls_column-name ls_column-title lv_width ls_column-align.
      TRY.
          ls_column-width = lv_width.
        CATCH cx_sy_conversion_error.
          ls_column-width = 0.
      ENDTRY.
      IF ls_column-align IS INITIAL.
        ls_column-align = `L`.
      ENDIF.
      " what the row does not carry - the barcode of a column - stays as it
      " was, for a column at the same place of the same field
      lv_index = lines( result ) + 1.
      READ TABLE old INDEX lv_index INTO ls_old.
      IF sy-subrc = 0 AND ls_old-name = ls_column-name.
        ls_column-symbology = ls_old-symbology.
        ls_column-height = ls_old-height.
      ENDIF.
      INSERT ls_column INTO TABLE result.
    ENDLOOP.

  ENDMETHOD.

  METHOD label_download.

    READ TABLE t_package INTO DATA(ls_row) WITH KEY id = id.
    IF sy-subrc <> 0.
      RETURN.
    ENDIF.

    DATA(lv_label) = VALUE string( ).
    LOOP AT mt_label INTO DATA(ls_label) WHERE handling_unit = id.
      lv_label = ls_label-label.
      EXIT.
    ENDLOOP.
    IF lv_label IS INITIAL.
      DATA(lv_index) = CONV i( id ).
      IF lv_index BETWEEN 1 AND lines( ms_detail-t_package ).
        lv_label = ms_detail-t_package[ lv_index ]-label.
      ENDIF.
    ENDIF.
    IF lv_label IS INITIAL.
      strip->set( val  = `There is no label for this package.`
                  type = `Warning` ).
      RETURN.
    ENDIF.

    client->follow_up_action(
        val   = z2ui5_if_client=>cs_event-download_b64_file
        t_arg = VALUE #( ( |data:application/pdf;base64,{ lv_label }| )
                         ( |label-{ ls_row-tracking }.pdf| ) ) ).

  ENDMETHOD.

  METHOD messages_show.

    strip->set_texts( val  = messages
                      type = type ).

  ENDMETHOD.

  METHOD rows_map.

    LOOP AT deliveries INTO DATA(ls_delivery).
      DATA(lv_shipped) = xsdbool( ls_delivery-tracking IS NOT INITIAL ).
      INSERT VALUE #( id       = |{ sy-tabix }|
                      delivery = ls_delivery-delivery
                      ship_to  = VALUE #( title = ls_delivery-ship_to_name
                                          text  = ls_delivery-ship_to )
                      place    = COND #( WHEN ls_delivery-country IS INITIAL
                                         THEN ls_delivery-city
                                         ELSE |{ ls_delivery-city }, { ls_delivery-country }| )
                      gi_date  = COND string( WHEN ls_delivery-gi_date IS NOT INITIAL THEN zabaputil_cl_util_util_context=>conv_date_to_string( val = ls_delivery-gi_date format = `DD.MM.YYYY` ) )
                      packages = COND #( WHEN ls_delivery-packages = 0
                                         THEN `1 (unpacked)`
                                         ELSE |{ ls_delivery-packages }| )
                      shipment = VALUE #( text  = COND #( WHEN lv_shipped = abap_true THEN `registered` ELSE `open` )
                                          state = COND #( WHEN lv_shipped = abap_true THEN `Success` ELSE `None` ) )
                      tracking = ls_delivery-tracking )
             INTO TABLE result.
    ENDLOOP.

  ENDMETHOD.

  METHOD shipment_map.

    TYPES:
      BEGIN OF ty_s_way,
        from       TYPE string,
        to         TYPE string,
        deliveries TYPE i,
        registered TYPE i,
      END OF ty_s_way.
    DATA lt_way TYPE STANDARD TABLE OF ty_s_way WITH EMPTY KEY.

    CLEAR: markers, lines, unplaced.

    LOOP AT deliveries INTO DATA(ls_delivery).
      DATA(ls_point) = VALUE #( ship_points[ ship_point = ls_delivery-shipping_point ] OPTIONAL ).
      DATA(ls_from)  = zcerp_cl_99_geo=>city_find( cities  = cities
                                                   country = ls_point-country
                                                   city    = ls_point-city ).
      DATA(ls_to)    = zcerp_cl_99_geo=>city_find( cities  = cities
                                                   country = ls_delivery-country
                                                   city    = ls_delivery-city ).
      IF ls_from IS INITIAL OR ls_to IS INITIAL.
        unplaced = unplaced + 1.
        CONTINUE.
      ENDIF.

      DATA(lv_from) = |VST_{ ls_delivery-shipping_point }|.
      IF NOT line_exists( markers[ key = lv_from ] ).
        INSERT VALUE #( key     = lv_from
                        name    = |Shipping point { ls_delivery-shipping_point }|
                        lat     = ls_from-lat
                        lon     = ls_from-lon
                        state   = z2ui5_cl_cci_floor_plan=>cs_state-information
                        size    = 9
                        tooltip = |Shipping point { ls_delivery-shipping_point }, { ls_from-city }| ) INTO TABLE markers.
      ENDIF.

      DATA(lv_to) = to_upper( |{ ls_to-country }_{ ls_to-city }| ).
      IF NOT line_exists( markers[ key = lv_to ] ).
        INSERT VALUE #( key  = lv_to
                        name = ls_to-city
                        lat  = ls_to-lat
                        lon  = ls_to-lon ) INTO TABLE markers.
      ENDIF.

      DATA(lv_registered) = COND i( WHEN ls_delivery-tracking IS NOT INITIAL THEN 1 ).
      READ TABLE lt_way ASSIGNING FIELD-SYMBOL(<ls_way>) WITH KEY from = lv_from to = lv_to.
      IF sy-subrc <> 0.
        INSERT VALUE #( from = lv_from
                        to   = lv_to ) INTO TABLE lt_way ASSIGNING <ls_way>.
      ENDIF.
      <ls_way>-deliveries = <ls_way>-deliveries + 1.
      <ls_way>-registered = <ls_way>-registered + lv_registered.
    ENDLOOP.

    " a city: how many deliveries go there, and whether all are registered
    LOOP AT markers ASSIGNING FIELD-SYMBOL(<ls_marker>) WHERE state IS INITIAL.
      DATA(lv_deliveries) = 0.
      DATA(lv_done)       = 0.
      LOOP AT lt_way INTO DATA(ls_way) WHERE to = <ls_marker>-key.
        lv_deliveries = lv_deliveries + ls_way-deliveries.
        lv_done       = lv_done + ls_way-registered.
      ENDLOOP.
      <ls_marker>-state   = COND #( WHEN lv_done = lv_deliveries
                                    THEN z2ui5_cl_cci_floor_plan=>cs_state-success
                                    ELSE z2ui5_cl_cci_floor_plan=>cs_state-warning ).
      <ls_marker>-size    = 6 + nmin( val1 = 8
                                      val2 = lv_deliveries * 2 ).
      <ls_marker>-tooltip = |{ <ls_marker>-name }: { lv_deliveries } delivery(ies), { lv_done } registered|.
    ENDLOOP.

    LOOP AT lt_way INTO ls_way.
      DATA(lv_all) = xsdbool( ls_way-registered = ls_way-deliveries ).
      INSERT VALUE #( from    = ls_way-from
                      to      = ls_way-to
                      state   = COND #( WHEN lv_all = abap_true
                                        THEN z2ui5_cl_cci_floor_plan=>cs_state-success
                                        ELSE z2ui5_cl_cci_floor_plan=>cs_state-warning )
                      width   = 1 + nmin( val1 = 5
                                          val2 = ls_way-deliveries )
                      dash    = COND #( WHEN lv_all = abap_false THEN `6 4` )
                      animate = lv_all ) INTO TABLE lines.
    ENDLOOP.

  ENDMETHOD.

  METHOD weight_of_text.

    " 12,4 or 12.4 or 1.000,5 - as technical-api reads a number typed by a user
    result = -1.
    IF zabaputil_cl_util_util_context=>check_is_number_text( val ) = abap_false.
      RETURN.
    ENDIF.
    TRY.
        result = zabaputil_cl_util_util_context=>conv_string_to_number( val ).
      CATCH cx_sy_conversion_error cx_sy_arithmetic_error.
        result = -1.
    ENDTRY.
    IF result < 0.
      result = -1.
    ENDIF.

  ENDMETHOD.

  METHOD weight_in_kg.

    CASE to_upper( condense( CONV string( unit ) ) ).
      WHEN `KG` OR ``.
        result = weight.
      WHEN `G`.
        result = weight / 1000.
      WHEN `TO` OR `T`.
        result = weight * 1000.
      WHEN `LB`.
        result = weight * '0.45359237'.
      WHEN OTHERS.
        result = -1.
    ENDCASE.

  ENDMETHOD.

  METHOD parcels_of.

    CLEAR: parcels, messages.

    LOOP AT packages INTO DATA(ls_package).
      DATA(lv_name) = |Package { ls_package-handling_unit }|.
      DATA(lv_weight) = weight_of_text( ls_package-weight ).
      IF lv_weight < 0.
        INSERT |{ lv_name }: "{ ls_package-weight }" is not a weight.| INTO TABLE messages.
        CONTINUE.
      ENDIF.
      DATA(lv_kg) = weight_in_kg( weight = lv_weight
                                  unit   = ls_package-unit ).
      IF lv_kg < 0.
        INSERT |{ lv_name }: the weight unit { ls_package-unit } cannot be converted to kg.| INTO TABLE messages.
        CONTINUE.
      ENDIF.
      INSERT VALUE #( handling_unit = COND #( WHEN ls_package-handling_unit CA `(` THEN `` ELSE ls_package-handling_unit )
                      weight        = lv_kg ) INTO TABLE parcels.
    ENDLOOP.

  ENDMETHOD.

  METHOD product_default.

    DATA(lv_country) = to_upper( condense( CONV string( country ) ) ).
    DATA(lt_wanted) = COND string_table(
        WHEN lv_country = `DE` OR lv_country IS INITIAL
        THEN VALUE #( ( `S01STD` ) ( `S62SM` ) )
        ELSE VALUE #( ( `S54REG` ) ( `S53INT` ) ) ).

    LOOP AT lt_wanted INTO DATA(lv_wanted).
      IF line_exists( products[ code = lv_wanted ] ).
        result = lv_wanted.
        RETURN.
      ENDIF.
    ENDLOOP.
    IF products IS NOT INITIAL.
      result = products[ 1 ]-code.
    ENDIF.

  ENDMETHOD.

ENDCLASS.
