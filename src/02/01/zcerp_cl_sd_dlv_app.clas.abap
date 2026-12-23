"! <p class="shorttext synchronized" lang="en">Delivery rework - the app</p>
"!
"! Start with: <em>?app_start=zcerp_cl_sd_dlv_app</em>
"! (with <em>&source=demo</em> for the sample deliveries of business-api,
"! without a system, and <em>&delivery=...</em> to open one at once)
"!
"! The small corrections of an outbound delivery on one screen: a list of
"! the deliveries, and for the one tapped its items, partners, serial
"! numbers and weight. Change the delivery quantity and the picked
"! quantity, delete an item, put another partner in, assign serial
"! numbers - scanned or pasted - against the delivery quantity, work out
"! the weight from the material master and the packaging and write it to
"! the delivery, post or reverse the goods issue. The screen and the code are English.
"!
"! Everything goes through a <em>zcerp_if_sd_dlv_source</em>, always
"! zcerp_cl_sd_dlv_source_live (through business-api). With
"! <em>source=demo</em> business-api answers with its mock - the sample
"! deliveries of plant 1000 - instead of the system (zcerp_cl_99_app_source,
"! set in every roundtrip); the mock keeps what was posted for the user,
"! and the list starts with the deliveries of the last days the mock names
"! (sample start value SD_DAYS).
CLASS zcerp_cl_sd_dlv_app DEFINITION
  INHERITING FROM zcerp_cl_99_app
  PUBLIC
  FINAL
  CREATE PUBLIC.

  PUBLIC SECTION.

    " ONLY bound data here - PUBLIC attributes are serialized every roundtrip
    TYPES:
      BEGIN OF ty_s_delivery_row,
        delivery     TYPE string,
        ship_to      TYPE string,
        ship_to_name TYPE string,
        gi_date      TYPE string,
        gi_text      TYPE string,
        gi_state     TYPE string,
        weight       TYPE string,
      END OF ty_s_delivery_row,
      BEGIN OF ty_s_item_row,
        item         TYPE string,
        material     TYPE string,
        description  TYPE string,
        " as typed: the inputs of the row
        quantity     TYPE string,
        picked       TYPE string,
        unit         TYPE string,
        batch        TYPE string,
        " serial numbers assigned of needed: 2 / 3 - initial: none needed
        serial_text  TYPE string,
        serial_state TYPE string,
      END OF ty_s_item_row,
      BEGIN OF ty_s_partner_row,
        function      TYPE string,
        function_text TYPE string,
        " as typed: the input of the row
        partner       TYPE string,
        name          TYPE string,
      END OF ty_s_partner_row,
      BEGIN OF ty_s_choice,
        item TYPE string,
        text TYPE string,
      END OF ty_s_choice,
      BEGIN OF ty_s_serial_row,
        serial TYPE string,
      END OF ty_s_serial_row,
      BEGIN OF ty_s_sum_row,
        label TYPE string,
        value TYPE string,
      END OF ty_s_sum_row,
      BEGIN OF ty_s_weight_row,
        item     TYPE string,
        material TYPE string,
        quantity TYPE string,
        per_unit TYPE string,
        weight   TYPE string,
      END OF ty_s_weight_row,
      BEGIN OF ty_s_hu_row,
        handling_unit TYPE string,
        packaging     TYPE string,
        tare          TYPE string,
      END OF ty_s_hu_row.
    TYPES ty_t_delivery_row TYPE STANDARD TABLE OF ty_s_delivery_row WITH EMPTY KEY.
    TYPES ty_t_item_row TYPE STANDARD TABLE OF ty_s_item_row WITH EMPTY KEY.
    TYPES ty_t_partner_row TYPE STANDARD TABLE OF ty_s_partner_row WITH EMPTY KEY.
    TYPES ty_t_choice TYPE STANDARD TABLE OF ty_s_choice WITH EMPTY KEY.
    TYPES ty_t_serial_row TYPE STANDARD TABLE OF ty_s_serial_row WITH EMPTY KEY.
    TYPES ty_t_sum_row TYPE STANDARD TABLE OF ty_s_sum_row WITH EMPTY KEY.
    TYPES ty_t_weight_row TYPE STANDARD TABLE OF ty_s_weight_row WITH EMPTY KEY.
    TYPES ty_t_hu_row TYPE STANDARD TABLE OF ty_s_hu_row WITH EMPTY KEY.

    " the filter - the dates as yyyymmdd, as the date picker hands them over
    DATA selection TYPE REF TO z2ui5_cl_utk_var_filter.
    DATA date_from      TYPE string.
    DATA date_to        TYPE string.
    DATA open_only      TYPE abap_bool VALUE abap_true.

    " the list
    DATA t_delivery TYPE ty_t_delivery_row.
    DATA list_title TYPE string.

    " the delivery tapped
    DATA has_detail   TYPE abap_bool.
    DATA detail_title TYPE string.
    DATA gi_text      TYPE string.
    DATA gi_state     TYPE string VALUE `None`.
    " abap_true: the goods issue is not posted - the delivery can be changed
    DATA can_change   TYPE abap_bool.
    DATA can_reverse  TYPE abap_bool.
    DATA t_item       TYPE ty_t_item_row.
    DATA t_partner    TYPE ty_t_partner_row.
    " the document flow around the delivery: order, handling units, goods
    " issue, shipment, invoice - drawn by z2ui5_cl_cci_doc_flow
    DATA t_flow_node  TYPE z2ui5_cl_cci_doc_flow=>ty_t_node.
    DATA t_flow_edge  TYPE z2ui5_cl_cci_doc_flow=>ty_t_edge.
    DATA flow_key     TYPE string.

    " serial numbers: the item chosen, its numbers and what is scanned
    DATA serial_item      TYPE string.
    DATA t_serial_item    TYPE ty_t_choice.
    DATA has_serial_items TYPE abap_bool.
    DATA no_serial_items  TYPE abap_bool.
    DATA t_serial         TYPE ty_t_serial_row.
    DATA serial_count     TYPE string.
    DATA serial_state     TYPE string VALUE `None`.
    DATA serial_input     TYPE string.
    DATA serial_create    TYPE abap_bool.

    " the weight worked out and the one of the delivery
    DATA t_sum        TYPE ty_t_sum_row.
    DATA t_weight     TYPE ty_t_weight_row.
    DATA t_hu         TYPE ty_t_hu_row.
    " the layouts of the goods and the packaging (ui-toolkit) - users
    " arrange and save them
    DATA weight_layout TYPE REF TO z2ui5_cl_utk_layo_manager.
    DATA hu_layout     TYPE REF TO z2ui5_cl_utk_layo_manager.
    DATA weight_text  TYPE string.
    DATA weight_state TYPE string VALUE `None`.
    DATA can_weigh    TYPE abap_bool.

    "! what the last posting said - a second strip, in the detail
    DATA result_strip TYPE REF TO z2ui5_cl_utk_msg_strip.

    METHODS constructor.

    "! A quantity as the user typed it: 12,5 or 12.5 or 1.000,5
    "! @parameter valid | abap_false: not a number
    CLASS-METHODS quantity_parse
      IMPORTING
        text  TYPE string
      EXPORTING
        value TYPE zcerp_if_sd_dlv_source=>ty_quantity
        valid TYPE abap_bool.

    "! The goods issue status in words
    CLASS-METHODS gi_text_of
      IMPORTING
        status        TYPE string
      RETURNING
        VALUE(result) TYPE string.

    "! The severity of a posting: the worst type of its messages
    CLASS-METHODS result_type_of
      IMPORTING
        messages      TYPE zcerp_if_sd_dlv_source=>ty_t_message
      RETURNING
        VALUE(result) TYPE string.

  PROTECTED SECTION.
    METHODS app_main REDEFINITION.
    DATA client      TYPE REF TO z2ui5_if_client.
    " demo: the sample data of business-api - anything else: the system
    DATA mo_source   TYPE REF TO zcerp_if_sd_dlv_source.
    DATA ms_header   TYPE zcerp_if_sd_dlv_source=>ty_s_delivery.
    DATA mt_items    TYPE zcerp_if_sd_dlv_source=>ty_t_item.
    DATA mt_serials  TYPE zcerp_if_sd_dlv_source=>ty_t_serial.
    DATA ms_weight   TYPE zcerp_cl_sd_dlv_weight=>ty_s_result.
    " the posting the question is about
    DATA pending_event TYPE string.
    DATA pending_arg   TYPE string.
    DATA list_loaded   TYPE abap_bool.

    METHODS view_display.
    METHODS layouts_init.
    METHODS on_event.
    METHODS deliveries_load.
    METHODS delivery_load
      IMPORTING
        delivery TYPE string.
    METHODS serials_show.
    "! The document flow around the delivery, drawn
    METHODS flow_load.
    METHODS weight_load.
    METHODS result_set
      IMPORTING
        messages TYPE zcerp_if_sd_dlv_source=>ty_t_message.
    "! After a posting: its messages, then the delivery and the list read anew
    METHODS posted
      IMPORTING
        messages TYPE zcerp_if_sd_dlv_source=>ty_t_message.
    METHODS quantity_post
      IMPORTING
        item   TYPE string
        picked TYPE abap_bool.
    METHODS partner_post
      IMPORTING
        function TYPE string.
    METHODS serials_post.
    METHODS weight_post.
    METHODS confirmed.
    METHODS ask
      IMPORTING
        event TYPE string
        arg   TYPE string OPTIONAL
        text  TYPE string.

  PRIVATE SECTION.
ENDCLASS.


CLASS zcerp_cl_sd_dlv_app IMPLEMENTATION.

  METHOD constructor.

    super->constructor( ).
    result_strip = z2ui5_cl_utk_msg_strip=>factory( ).

  ENDMETHOD.

  METHOD app_main.

    me->client = client.

    IF client->check_on_init( ).
      selection = z2ui5_cl_utk_var_filter=>factory_by_fields(
          fields = VALUE #( ( name = `DELIVERY`       label = `Delivery` )
                            ( name = `SHIPPING_POINT` label = `Shipping point` ) )
          langu  = `E`
          app    = zabaputil_cl_util_util_context=>rtti_get_classname_by_ref( me ) ).
      mo_source = NEW zcerp_cl_sd_dlv_source_live( ).
      " on the sample data the list starts with the last days of the mock
      DATA(lv_days) = sample( `SD_DAYS` ).
      IF lv_days IS NOT INITIAL.
        date_from = |{ CONV d( zabaputil_cl_util_util_context=>time_get_user_now( )-date - CONV i( lv_days ) ) }|.
      ENDIF.
      DATA(lv_delivery) = client->get_start_param( `delivery` ).
      selection->set_value( name  = `DELIVERY`
                            val   = lv_delivery
                            upper = abap_true ).
      IF date_from IS NOT INITIAL OR lv_delivery IS NOT INITIAL.
        deliveries_load( ).
        IF lv_delivery IS NOT INITIAL AND lines( t_delivery ) = 1.
          delivery_load( t_delivery[ 1 ]-delivery ).
        ENDIF.
      ELSE.
        strip->set( `Enter a delivery, a shipping point or a date and search.` ).
      ENDIF.
      layouts_init( ).
      view_display( ).
    ELSEIF client->check_on_event( z2ui5_cl_utk_pop_confirm=>cs_event-confirmed ).
      " yes to the question of ask( ): the posting it was about
      confirmed( ).
      view_display( ).
    ELSEIF client->check_on_navigated( ).
      " back from the dialog of a select-option, or from a popup of the app
      IF selection->main( client ) = abap_false.
        CLEAR: pending_event, pending_arg.
        z2ui5_cl_utk_layo_pop=>take_over( client = client layout = weight_layout ).
        z2ui5_cl_utk_layo_pop=>take_over( client = client layout = hu_layout ).
      ENDIF.
      view_display( ).
    ELSEIF client->check_on_event( ).
      " the events of the select-options first
      IF selection->main( client ) = abap_false.
        on_event( ).
      ENDIF.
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

    DATA(box) = zcerp_cl_99_showcase=>workspace( page = page app = `ZCERP_CL_SD_DLV_APP`
        title = `Rework delivery` ).

    selection->set_output( client = client
                           view   = box ).

    box->ele( `HBox`
        )->a( n = `alignItems` v = `End`
        )->a( n = `wrap`       v = `Wrap`


        )->ele( `VBox`
            )->a( n = `class` v = `sapUiSmallMarginEnd`
            )->tag( `Label`
                )->a( n = `text`     v = `Goods issue from`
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

        )->tag( `CheckBox`
            )->a( n = `text`     v = `Only without goods issue`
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

    box->ele( `Table`
        )->a( n = `items`      v = client->_bind( t_delivery )
        )->a( n = `headerText` v = client->_bind( list_title )
        )->a( n = `noDataText` v = `No deliveries`
        )->a( n = `class`      v = `sapUiSmallMarginTop`

        )->ele( `columns`
            )->ele( `Column`
                )->a( n = `width` v = `8rem`

                )->tag( `Text`
                    )->a( n = `text` v = `Delivery`
            )->end(
            )->ele( `Column`
                )->tag( `Text`
                    )->a( n = `text` v = `Ship-to party`
            )->end(
            )->ele( `Column`
                )->a( n = `width` v = `8rem`

                )->tag( `Text`
                    )->a( n = `text` v = `Goods issue on`
            )->end(
            )->ele( `Column`
                )->a( n = `width` v = `12rem`

                )->tag( `Text`
                    )->a( n = `text` v = `Status`
            )->end(
            )->ele( `Column`
                )->a( n = `width`  v = `9rem`
                )->a( n = `hAlign` v = `End`

                )->tag( `Text`
                    )->a( n = `text` v = `Gross weight`
            )->end(
        )->end(

        )->ele( `items`
            )->ele( `ColumnListItem`
                )->a( n = `type`  v = `Navigation`
                )->a( n = `press` v = client->_event( val = `DELIVERY` arg = `${DELIVERY}` )

                )->ele( `cells`
                    )->tag( `Text`
                        )->a( n = `text` v = `{DELIVERY}`
                    )->tag( `ObjectIdentifier`
                        )->a( n = `title` v = `{SHIP_TO_NAME}`
                        )->a( n = `text`  v = `{SHIP_TO}`
                    )->tag( `Text`
                        )->a( n = `text` v = `{GI_DATE}`
                    )->tag( `ObjectStatus`
                        )->a( n = `text`  v = `{GI_TEXT}`
                        )->a( n = `state` v = `{GI_STATE}`
                    )->tag( `Text`
                        )->a( n = `text` v = `{WEIGHT}` ).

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
        )->tag( `ObjectStatus`
            )->a( n = `text`  v = client->_bind( gi_text )
            )->a( n = `state` v = client->_bind( gi_state )
            )->a( n = `class` v = `sapUiSmallMarginEnd`
        )->tag( `Button`
            )->a( n = `text`  v = `Refresh`
            )->a( n = `icon`  v = `sap-icon://refresh`
            )->a( n = `press` v = client->_event( `REFRESH` )
            )->a( n = `class` v = `sapUiTinyMarginEnd`
        )->tag( `Button`
            )->a( n = `text`    v = `Post goods issue`
            )->a( n = `icon`    v = `sap-icon://shipping-status`
            )->a( n = `type`    v = `Emphasized`
            )->a( n = `enabled` v = client->_bind( can_change )
            )->a( n = `press`   v = client->_event( `GI_POST` )
            )->a( n = `class`   v = `sapUiTinyMarginEnd`
        )->tag( `Button`
            )->a( n = `text`    v = `Reverse goods issue`
            )->a( n = `icon`    v = `sap-icon://undo`
            )->a( n = `enabled` v = client->_bind( can_reverse )
            )->a( n = `press`   v = client->_event( `GI_REVERSE` ) ).

    result_strip->set_output( client      = client
                              view        = detail
                              style_class = `sapUiSmallMarginTop` ).

    DATA(tabs) = detail->ele( `IconTabBar`
        )->a( n = `expandable` v = `false`
        )->ele( `items` ).

    tabs->ele( `IconTabFilter`
        )->a( n = `text` v = `Items`
        )->a( n = `key`  v = `ITEMS`

        )->ele( `Table`
            )->a( n = `items`      v = client->_bind( t_item )
            )->a( n = `noDataText` v = `No items`

            )->ele( `columns`
                )->ele( `Column`
                    )->a( n = `width` v = `4rem`

                    )->tag( `Text`
                        )->a( n = `text` v = `Item`
                )->end(
                )->ele( `Column`
                    )->tag( `Text`
                        )->a( n = `text` v = `Material`
                )->end(
                )->ele( `Column`
                    )->a( n = `width` v = `8rem`

                    )->tag( `Text`
                        )->a( n = `text` v = `Delivery quantity`
                )->end(
                )->ele( `Column`
                    )->a( n = `width` v = `8rem`

                    )->tag( `Text`
                        )->a( n = `text` v = `Picked quantity`
                )->end(
                )->ele( `Column`
                    )->a( n = `width` v = `4rem`

                    )->tag( `Text`
                        )->a( n = `text` v = `Unit`
                )->end(
                )->ele( `Column`
                    )->a( n = `width` v = `7rem`

                    )->tag( `Text`
                        )->a( n = `text` v = `Batch`
                )->end(
                )->ele( `Column`
                    )->a( n = `width` v = `7rem`

                    )->tag( `Text`
                        )->a( n = `text` v = `Serial no.`
                )->end(
                )->ele( `Column`
                    )->a( n = `width` v = `16rem`

                    )->tag( `Text`
                        )->a( n = `text` v = ``
                )->end(
            )->end(

            )->ele( `items`
                )->ele( `ColumnListItem`
                    )->ele( `cells`
                        )->tag( `Text`
                            )->a( n = `text` v = `{ITEM}`
                        )->tag( `ObjectIdentifier`
                            )->a( n = `title` v = `{DESCRIPTION}`
                            )->a( n = `text`  v = `{MATERIAL}`
                        )->tag( `Input`
                            )->a( n = `value`    v = `{QUANTITY}`
                            )->a( n = `editable` v = client->_bind( can_change )
                            )->a( n = `textAlign` v = `End`
                        )->tag( `Input`
                            )->a( n = `value`    v = `{PICKED}`
                            )->a( n = `editable` v = client->_bind( can_change )
                            )->a( n = `textAlign` v = `End`
                        )->tag( `Text`
                            )->a( n = `text` v = `{UNIT}`
                        )->tag( `Text`
                            )->a( n = `text` v = `{BATCH}`
                        )->tag( `ObjectStatus`
                            )->a( n = `text`  v = `{SERIAL_TEXT}`
                            )->a( n = `state` v = `{SERIAL_STATE}`
                        )->ele( `HBox`
                            )->tag( `Button`
                                )->a( n = `text`    v = `Quantity`
                                )->a( n = `tooltip` v = `Save delivery quantity`
                                )->a( n = `enabled` v = client->_bind( can_change )
                                )->a( n = `press`   v = client->_event( val = `QUANTITY` arg = `${ITEM}` )
                                )->a( n = `class`   v = `sapUiTinyMarginEnd`
                            )->tag( `Button`
                                )->a( n = `text`    v = `Pick`
                                )->a( n = `tooltip` v = `Save picked quantity`
                                )->a( n = `enabled` v = client->_bind( can_change )
                                )->a( n = `press`   v = client->_event( val = `PICK` arg = `${ITEM}` )
                                )->a( n = `class`   v = `sapUiTinyMarginEnd`
                            )->tag( `Button`
                                )->a( n = `icon`    v = `sap-icon://delete`
                                )->a( n = `tooltip` v = `Delete item`
                                )->a( n = `type`    v = `Reject`
                                )->a( n = `enabled` v = client->_bind( can_change )
                                )->a( n = `press`   v = client->_event( val = `DELETE` arg = `${ITEM}` ) ).

    tabs->ele( `IconTabFilter`
        )->a( n = `text` v = `Partner`
        )->a( n = `key`  v = `PARTNERS`

        )->ele( `Table`
            )->a( n = `items`      v = client->_bind( t_partner )
            )->a( n = `noDataText` v = `No partners`

            )->ele( `columns`
                )->ele( `Column`
                    )->a( n = `width` v = `12rem`

                    )->tag( `Text`
                        )->a( n = `text` v = `Role`
                )->end(
                )->ele( `Column`
                    )->a( n = `width` v = `10rem`

                    )->tag( `Text`
                        )->a( n = `text` v = `Partner`
                )->end(
                )->ele( `Column`
                    )->tag( `Text`
                        )->a( n = `text` v = `Name`
                )->end(
                )->ele( `Column`
                    )->a( n = `width` v = `8rem`

                    )->tag( `Text`
                        )->a( n = `text` v = ``
                )->end(
            )->end(

            )->ele( `items`
                )->ele( `ColumnListItem`
                    )->ele( `cells`
                        )->tag( `Text`
                            )->a( n = `text` v = `{FUNCTION_TEXT}`
                        )->tag( `Input`
                            )->a( n = `value`    v = `{PARTNER}`
                            )->a( n = `editable` v = client->_bind( can_change )
                        )->tag( `Text`
                            )->a( n = `text` v = `{NAME}`
                        )->tag( `Button`
                            )->a( n = `text`    v = `Replace`
                            )->a( n = `enabled` v = client->_bind( can_change )
                            )->a( n = `press`   v = client->_event( val = `PARTNER` arg = `${FUNCTION}` ) ).

    DATA(serial_tab) = tabs->ele( `IconTabFilter`
        )->a( n = `text` v = `Serial numbers`
        )->a( n = `key`  v = `SERIALS` ).

    serial_tab->tag( `Text`
        )->a( n = `text`    v = `No item needs serial numbers.`
        )->a( n = `visible` v = client->_bind( no_serial_items ) ).

    DATA(serial_box) = serial_tab->ele( `VBox`
        )->a( n = `visible` v = client->_bind( has_serial_items ) ).

    serial_box->ele( `HBox`
        )->a( n = `alignItems` v = `Center`

        )->tag( `Label`
            )->a( n = `text`     v = `Position`
            )->a( n = `labelFor` v = `serial_item`
            )->a( n = `class`    v = `sapUiSmallMarginEnd`
        )->ele( `Select`
            )->a( n = `id`          v = `serial_item`
            )->a( n = `selectedKey` v = client->_bind( serial_item )
            )->a( n = `items`       v = client->_bind( t_serial_item )
            )->a( n = `change`      v = client->_event( `SERIAL_ITEM` )
            )->a( n = `width`       v = `20rem`
            )->a( n = `class`       v = `sapUiSmallMarginEnd`
            )->tag( n = `Item` ns = `core`
                )->a( n = `key`  v = `{ITEM}`
                )->a( n = `text` v = `{TEXT}`
        )->end(
        )->tag( `ObjectStatus`
            )->a( n = `text`  v = client->_bind( serial_count )
            )->a( n = `state` v = client->_bind( serial_state ) ).

    serial_box->ele( `Table`
        )->a( n = `items`      v = client->_bind( t_serial )
        )->a( n = `noDataText` v = `No serial number assigned yet`
        )->a( n = `width`      v = `24rem`
        )->a( n = `class`      v = `sapUiSmallMarginTop`

        )->ele( `columns`
            )->ele( `Column`
                )->tag( `Text`
                    )->a( n = `text` v = `Serial number`
            )->end(
        )->end(

        )->ele( `items`
            )->ele( `ColumnListItem`
                )->ele( `cells`
                    )->tag( `Text`
                        )->a( n = `text` v = `{SERIAL}` ).

    serial_box->tag( `TextArea`
        )->a( n = `value`       v = client->_bind( serial_input )
        )->a( n = `rows`        v = `4`
        )->a( n = `width`       v = `24rem`
        )->a( n = `editable`    v = client->_bind( can_change )
        )->a( n = `placeholder` v = `Scan or paste serial numbers, one per line`
        )->a( n = `class`       v = `sapUiSmallMarginTop` ).

    serial_box->ele( `HBox`
        )->a( n = `alignItems` v = `Center`

        )->tag( `CheckBox`
            )->a( n = `text`     v = `Create missing master records`
            )->a( n = `selected` v = client->_bind( serial_create )
            )->a( n = `class`    v = `sapUiSmallMarginEnd`
        )->tag( `Button`
            )->a( n = `text`    v = `Assign`
            )->a( n = `icon`    v = `sap-icon://bar-code`
            )->a( n = `type`    v = `Emphasized`
            )->a( n = `enabled` v = client->_bind( can_change )
            )->a( n = `press`   v = client->_event( `SERIALS` ) ).

    DATA(weight_tab) = tabs->ele( `IconTabFilter`
        )->a( n = `text` v = `Weight`
        )->a( n = `key`  v = `WEIGHT` ).

    weight_tab->ele( `HBox`
        )->a( n = `alignItems` v = `Center`

        )->tag( `ObjectStatus`
            )->a( n = `text`  v = client->_bind( weight_text )
            )->a( n = `state` v = client->_bind( weight_state )
            )->a( n = `class` v = `sapUiSmallMarginEnd`
        )->tag( `Button`
            )->a( n = `text`    v = `Apply`
            )->a( n = `tooltip` v = `Write the calculated gross and net weight to the delivery`
            )->a( n = `icon`    v = `sap-icon://accept`
            )->a( n = `enabled` v = client->_bind( can_weigh )
            )->a( n = `press`   v = client->_event( `WEIGHT` ) ).

    weight_tab->ele( `Table`
        )->a( n = `items` v = client->_bind( t_sum )
        )->a( n = `width` v = `28rem`
        )->a( n = `class` v = `sapUiSmallMarginTop`

        )->ele( `columns`
            )->ele( `Column`
                )->tag( `Text`
                    )->a( n = `text` v = `Weight`
            )->end(
            )->ele( `Column`
                )->a( n = `hAlign` v = `End`

                )->tag( `Text`
                    )->a( n = `text` v = ``
            )->end(
        )->end(

        )->ele( `items`
            )->ele( `ColumnListItem`
                )->ele( `cells`
                    )->tag( `Text`
                        )->a( n = `text` v = `{LABEL}`
                    )->tag( `Text`
                        )->a( n = `text` v = `{VALUE}` ).

    z2ui5_cl_utk_layo_builder=>xml_build_table(
        i_data         = REF #( t_weight )
        i_no_data_text = `No items`
        i_xml          = weight_tab->ele( `VBox`
                             )->a( n = `class` v = `sapUiSmallMarginTop` )
        i_client       = client
        i_layout       = weight_layout
        i_headertext   = `Goods`
        i_col_sort     = abap_true ).

    z2ui5_cl_utk_layo_builder=>xml_build_table(
        i_data         = REF #( t_hu )
        i_no_data_text = `No handling units`
        i_xml          = weight_tab->ele( `VBox`
                             )->a( n = `class` v = `sapUiSmallMarginTop` )
        i_client       = client
        i_layout       = hu_layout
        i_headertext   = `Packaging material`
        i_col_sort     = abap_true ).

    DATA(flow_tab) = tabs->ele( `IconTabFilter`
        )->a( n = `text` v = `Document flow`
        )->a( n = `key`  v = `FLOW` ).

    flow_tab->tag( `Text`
        )->a( n = `text`  v = `A click on another delivery opens it.`
        )->a( n = `class` v = `sapUiSmallMarginBottom` ).

    z2ui5_cl_cci_doc_flow=>render(
        view        = flow_tab
        nodes       = client->_bind( t_flow_node )
        edges       = client->_bind( t_flow_edge )
        selectedkey = client->_bind( flow_key )
        height      = `360px`
        nodepress   = client->_event( val = `FLOW_NODE`
                                      arg = `${$parameters>/key}` ) ).

    client->view_display( view->stringify( ) ).

  ENDMETHOD.

  METHOD layouts_init.

    DATA(lv_app) = zabaputil_cl_util_util_context=>rtti_get_classname_by_ref( me ).

    weight_layout = z2ui5_cl_utk_layo_manager=>factory(
        data     = REF #( t_weight )
        control  = z2ui5_cl_utk_layo_manager=>m_table
        handle01 = lv_app
        handle02 = `WEIGHT`
        t_column = VALUE #( ( fname = `ITEM`     text = `Item` width = `4rem` )
                            ( fname = `MATERIAL` text = `Material` )
                            ( fname = `QUANTITY` text = `Quantity` halign = `End` )
                            ( fname = `PER_UNIT` text = `Per unit` halign = `End` )
                            ( fname = `WEIGHT`   text = `Weight` halign = `End` ) ) ).

    hu_layout = z2ui5_cl_utk_layo_manager=>factory(
        data     = REF #( t_hu )
        control  = z2ui5_cl_utk_layo_manager=>m_table
        handle01 = lv_app
        handle02 = `HU`
        t_column = VALUE #( ( fname = `HANDLING_UNIT` text = `Handling unit` )
                            ( fname = `PACKAGING`     text = `Packaging material` )
                            ( fname = `TARE`          text = `Tare` halign = `End` ) ) ).

  ENDMETHOD.

  METHOD on_event.

    DATA(lv_event) = client->get_event( ).

    CASE lv_event.
      WHEN `SEARCH`.
        deliveries_load( ).
      WHEN `DELIVERY`.
        result_strip->clear( ).
        delivery_load( client->get_event_arg( ) ).
      WHEN `FLOW_NODE`.
        " another delivery of the flow opens; any other document is named
        zcerp_cl_sd_flow=>key_split( EXPORTING key      = client->get_event_arg( )
                                     IMPORTING category = DATA(lv_category)
                                               document = DATA(lv_document) ).
        IF lv_category = zcerp_if_sd_flow_source=>cs_category-delivery AND lv_document <> ms_header-delivery.
          result_strip->clear( ).
          delivery_load( lv_document ).
        ELSE.
          DATA(ls_node) = VALUE #( t_flow_node[ key = client->get_event_arg( ) ] OPTIONAL ).
          client->message_toast_display( |{ ls_node-type } { ls_node-title } - { ls_node-subtitle }| ).
        ENDIF.
      WHEN `REFRESH`.
        result_strip->clear( ).
        delivery_load( ms_header-delivery ).
      WHEN `QUANTITY`.
        quantity_post( item   = client->get_event_arg( )
                       picked = abap_false ).
      WHEN `PICK`.
        quantity_post( item   = client->get_event_arg( )
                       picked = abap_true ).
      WHEN `DELETE`.
        ask( event = `DELETE`
             arg   = client->get_event_arg( )
             text  = |Delete item { client->get_event_arg( ) } from delivery { ms_header-delivery }?| ).
      WHEN `PARTNER`.
        partner_post( client->get_event_arg( ) ).
      WHEN `SERIAL_ITEM`.
        serials_show( ).
      WHEN `SERIALS`.
        serials_post( ).
      WHEN `GI_POST`.
        mo_source->goods_issue_post( EXPORTING delivery = ms_header-delivery
                                     IMPORTING messages = DATA(lt_message) ).
        posted( lt_message ).
      WHEN `GI_REVERSE`.
        ask( event = `GI_REVERSE`
             text  = |Reverse the goods issue of delivery { ms_header-delivery }?| ).
      WHEN `WEIGHT`.
        weight_post( ).
      WHEN OTHERS.
        " the settings and the column sort of the lists
        z2ui5_cl_utk_layo_pop=>on_event_layout( client = client
                                                layout = weight_layout
                                                data   = REF #( t_weight ) ).
        z2ui5_cl_utk_layo_pop=>on_event_layout( client = client
                                                layout = hu_layout
                                                data   = REF #( t_hu ) ).
    ENDCASE.

  ENDMETHOD.

  METHOD ask.

    pending_event = event.
    pending_arg   = arg.
    client->nav_app_call( z2ui5_cl_utk_pop_confirm=>factory( i_question_text       = text
                                                             i_title               = `Confirm`
                                                             i_button_text_confirm = `Yes`
                                                             i_button_text_cancel  = `Cancel` ) ).

  ENDMETHOD.

  METHOD confirmed.

    DATA lt_message TYPE zcerp_if_sd_dlv_source=>ty_t_message.

    CASE pending_event.
      WHEN `DELETE`.
        mo_source->item_delete( EXPORTING delivery = ms_header-delivery
                                          item     = pending_arg
                                IMPORTING messages = lt_message ).
        posted( lt_message ).
      WHEN `GI_REVERSE`.
        mo_source->goods_issue_reverse( EXPORTING delivery = ms_header-delivery
                                        IMPORTING messages = lt_message ).
        posted( lt_message ).
    ENDCASE.
    CLEAR: pending_event, pending_arg.

  ENDMETHOD.

  METHOD deliveries_load.

    DATA ls_filter TYPE zcerp_if_sd_dlv_source=>ty_s_filter.

    CLEAR: t_delivery, list_title.
    strip->clear( ).


    ls_filter = VALUE #( delivery       = selection->range( name  = `DELIVERY`
                                                            upper = abap_true )
                         shipping_point = selection->range( name  = `SHIPPING_POINT`
                                                            upper = abap_true )
                         open_only      = open_only ).
    IF date_from CO `0123456789` AND strlen( date_from ) = 8.
      ls_filter-date_from = date_from.
    ENDIF.
    IF date_to CO `0123456789` AND strlen( date_to ) = 8.
      ls_filter-date_to = date_to.
    ENDIF.

    TRY.
        mo_source->deliveries_read( EXPORTING filter     = ls_filter
                                    IMPORTING deliveries = DATA(lt_delivery)
                                              messages   = DATA(lt_message) ).
        IF lt_message IS NOT INITIAL.
          strip->set_texts( val  = lt_message
                            type = `Error` ).
          RETURN.
        ENDIF.

        LOOP AT lt_delivery INTO DATA(ls_delivery).
          INSERT VALUE #( delivery     = ls_delivery-delivery
                          ship_to      = ls_delivery-ship_to
                          ship_to_name = ls_delivery-ship_to_name
                          gi_date      = COND string( WHEN ls_delivery-gi_date IS NOT INITIAL THEN zabaputil_cl_util_util_context=>conv_date_to_string( val = ls_delivery-gi_date format = `DD.MM.YYYY` ) )
                          gi_text      = gi_text_of( ls_delivery-gi_status )
                          gi_state     = COND #( WHEN ls_delivery-gi_status = zcerp_if_sd_dlv_source=>cs_gi_status-done
                                                 THEN `Success`
                                                 ELSE `Warning` )
                          weight       = COND #( WHEN ls_delivery-gross_weight <> 0
                                                 THEN |{ zabaputil_cl_util_util_context=>conv_number_to_string_short( ls_delivery-gross_weight ) } {
                                                         ls_delivery-weight_unit }| ) ) INTO TABLE t_delivery.
        ENDLOOP.
        list_title  = |Deliveries ({ lines( t_delivery ) })|.
        list_loaded = abap_true.

      CATCH cx_root INTO DATA(lx_error).
        strip->set( val  = lx_error->get_text( )
                    type = `Error` ).
    ENDTRY.

  ENDMETHOD.

  METHOD delivery_load.

    CLEAR: t_item, t_partner, t_serial_item, t_serial, t_sum, t_weight, t_hu, mt_items, mt_serials,
           t_flow_node, t_flow_edge, flow_key,
           ms_header, ms_weight, detail_title, gi_text, serial_count, weight_text.
    has_detail = abap_false.
    can_change = abap_false.
    can_reverse = abap_false.
    can_weigh = abap_false.

    IF delivery IS INITIAL.
      RETURN.
    ENDIF.

    TRY.
        mo_source->delivery_read( EXPORTING delivery = delivery
                                  IMPORTING header   = ms_header
                                            items    = mt_items
                                            partners = DATA(lt_partner)
                                            serials  = mt_serials
                                            messages = DATA(lt_message) ).
        IF lt_message IS NOT INITIAL.
          strip->set_texts( val  = lt_message
                            type = `Error` ).
          RETURN.
        ENDIF.

        detail_title = |Delivery { ms_header-delivery } - { ms_header-ship_to_name }|.
        gi_text      = gi_text_of( ms_header-gi_status ).
        gi_state     = COND #( WHEN ms_header-gi_status = zcerp_if_sd_dlv_source=>cs_gi_status-done
                               THEN `Success`
                               ELSE `Warning` ).
        can_reverse  = xsdbool( ms_header-gi_status = zcerp_if_sd_dlv_source=>cs_gi_status-done ).
        can_change   = xsdbool( can_reverse = abap_false ).

        LOOP AT mt_items INTO DATA(ls_item).
          " ObjectStatus takes no empty state
          DATA(ls_row) = VALUE ty_s_item_row( item         = ls_item-item
                                              material     = ls_item-material
                                              description  = ls_item-description
                                              quantity     = zabaputil_cl_util_util_context=>conv_number_to_string_short( ls_item-quantity )
                                              picked       = zabaputil_cl_util_util_context=>conv_number_to_string_short( ls_item-picked )
                                              unit         = ls_item-unit
                                              batch        = ls_item-batch
                                              serial_state = `None` ).
          IF ls_item-serial_needed = abap_true.
            DATA(lv_count) = 0.
            LOOP AT mt_serials TRANSPORTING NO FIELDS WHERE item = ls_item-item.
              lv_count = lv_count + 1.
            ENDLOOP.
            ls_row-serial_text  = |{ lv_count } / { zabaputil_cl_util_util_context=>conv_number_to_string_short( ls_item-quantity ) }|.
            ls_row-serial_state = COND #( WHEN lv_count = ls_item-quantity THEN `Success` ELSE `Warning` ).
            INSERT VALUE #( item = ls_item-item
                            text = |{ ls_item-item } - { ls_item-description }| ) INTO TABLE t_serial_item.
          ENDIF.
          INSERT ls_row INTO TABLE t_item.
        ENDLOOP.

        LOOP AT lt_partner INTO DATA(ls_partner).
          INSERT VALUE #( function      = ls_partner-function
                          function_text = zcerp_cl_sd_ord_app=>partner_text( ls_partner-function )
                          partner       = ls_partner-partner
                          name          = ls_partner-name ) INTO TABLE t_partner.
        ENDLOOP.

        has_serial_items = xsdbool( t_serial_item IS NOT INITIAL ).
        no_serial_items  = xsdbool( t_serial_item IS INITIAL ).
        IF NOT line_exists( t_serial_item[ item = serial_item ] ).
          serial_item = COND #( WHEN t_serial_item IS NOT INITIAL THEN t_serial_item[ 1 ]-item ).
        ENDIF.
        serials_show( ).

        has_detail = abap_true.
        weight_load( ).
        flow_load( ).

      CATCH cx_root INTO DATA(lx_error).
        strip->set( val  = lx_error->get_text( )
                    type = `Error` ).
    ENDTRY.

  ENDMETHOD.

  METHOD flow_load.

    NEW zcerp_cl_sd_flow_source_live( )->zcerp_if_sd_flow_source~flow_read( EXPORTING document = ms_header-delivery
                                                                          IMPORTING links    = DATA(lt_link) ).
    zcerp_cl_sd_flow=>graph( EXPORTING links = lt_link
                             IMPORTING nodes = t_flow_node
                                       edges = t_flow_edge ).
    flow_key = zcerp_cl_sd_flow=>key_of( category = zcerp_if_sd_flow_source=>cs_category-delivery
                                         document = ms_header-delivery ).

  ENDMETHOD.

  METHOD serials_show.

    CLEAR: t_serial, serial_count.
    serial_state = `None`.

    IF NOT line_exists( mt_items[ item = serial_item ] ).
      RETURN.
    ENDIF.
    DATA(ls_item) = mt_items[ item = serial_item ].

    LOOP AT mt_serials INTO DATA(ls_serial) WHERE item = serial_item.
      INSERT VALUE #( serial = ls_serial-serial ) INTO TABLE t_serial.
    ENDLOOP.
    serial_count = |{ lines( t_serial ) } of { zabaputil_cl_util_util_context=>conv_number_to_string_short( ls_item-quantity ) } entered|.
    serial_state = COND #( WHEN lines( t_serial ) = ls_item-quantity THEN `Success` ELSE `Warning` ).

  ENDMETHOD.

  METHOD weight_load.

    CLEAR: t_sum, t_weight, t_hu, weight_text, ms_weight.
    can_weigh    = abap_false.
    weight_state = `None`.

    DATA(lv_unit) = COND string( WHEN ms_header-weight_unit IS INITIAL THEN `KG` ELSE ms_header-weight_unit ).

    mo_source->weight_read( EXPORTING delivery    = ms_header-delivery
                                      weight_unit = lv_unit
                            IMPORTING items       = DATA(lt_item)
                                      hus         = DATA(lt_hu)
                                      messages    = DATA(lt_message) ).
    IF lt_message IS NOT INITIAL.
      weight_text  = concat_lines_of( table = lt_message
                                      sep   = ` ` ).
      weight_state = `Error`.
      RETURN.
    ENDIF.

    ms_weight = zcerp_cl_sd_dlv_weight=>calculate( items          = lt_item
                                                   hus            = lt_hu
                                                   delivery_gross = ms_header-gross_weight
                                                   delivery_net   = ms_header-net_weight ).

    LOOP AT lt_item INTO DATA(ls_item).
      INSERT VALUE #( item     = ls_item-item
                      material = ls_item-material
                      quantity = |{ zabaputil_cl_util_util_context=>conv_number_to_string_short( ls_item-quantity ) } { ls_item-unit }|
                      per_unit = COND #( WHEN ls_item-known = abap_true
                                         THEN |{ zabaputil_cl_util_util_context=>conv_number_to_string_short( ls_item-per_unit ) } { lv_unit }|
                                         ELSE `unknown` )
                      weight   = COND #( WHEN ls_item-known = abap_true
                                         THEN |{ zabaputil_cl_util_util_context=>conv_number_to_string_short( zcerp_cl_sd_dlv_weight=>item_weight( ls_item ) ) } {
                                                 lv_unit }| ) ) INTO TABLE t_weight.
    ENDLOOP.
    LOOP AT lt_hu INTO DATA(ls_hu).
      INSERT VALUE #( handling_unit = ls_hu-handling_unit
                      packaging     = ls_hu-packaging
                      tare          = |{ zabaputil_cl_util_util_context=>conv_number_to_string_short( ls_hu-tare ) } { lv_unit }| ) INTO TABLE t_hu.
    ENDLOOP.

    t_sum = VALUE #(
      ( label = `Goods (net, calculated)`
        value = |{ zabaputil_cl_util_util_context=>conv_number_to_string_short( ms_weight-goods ) } { lv_unit }| )
      ( label = |Packaging material ({ lines( lt_hu ) } HU)|
        value = |{ zabaputil_cl_util_util_context=>conv_number_to_string_short( ms_weight-packaging ) } { lv_unit }| )
      ( label = `Gross, calculated`
        value = |{ zabaputil_cl_util_util_context=>conv_number_to_string_short( ms_weight-gross ) } { lv_unit }| )
      ( label = `Gross in the delivery`
        value = |{ zabaputil_cl_util_util_context=>conv_number_to_string_short( ms_weight-delivery_gross ) } { lv_unit }| )
      ( label = `Net in the delivery`
        value = |{ zabaputil_cl_util_util_context=>conv_number_to_string_short( ms_weight-delivery_net ) } { lv_unit }| )
      ( label = `Gross difference`
        value = |{ zabaputil_cl_util_util_context=>conv_number_to_string_short( ms_weight-difference ) } { lv_unit }| ) ).

    IF ms_weight-matches = abap_true.
      weight_text  = `The delivery has the calculated weight.`.
      weight_state = `Success`.
    ELSE.
      weight_text  = `The weight of the delivery differs from the calculated one.`.
      weight_state = `Warning`.
      can_weigh    = can_change.
    ENDIF.
    IF ms_weight-unknown > 0.
      weight_text  = |{ weight_text } { ms_weight-unknown } item(s) without a weight in the material master are missing from the total.|.
      weight_state = `Warning`.
    ENDIF.

  ENDMETHOD.

  METHOD quantity_post.

    DATA lt_message TYPE zcerp_if_sd_dlv_source=>ty_t_message.

    IF NOT line_exists( t_item[ item = item ] ).
      RETURN.
    ENDIF.
    DATA(ls_row) = t_item[ item = item ].

    quantity_parse( EXPORTING text  = COND #( WHEN picked = abap_true THEN ls_row-picked ELSE ls_row-quantity )
                    IMPORTING value = DATA(lv_quantity)
                              valid = DATA(lv_valid) ).
    IF lv_valid = abap_false.
      result_set( VALUE #( ( type = `Error`
                             text = |Item { item }: the quantity is not a number.| ) ) ).
      RETURN.
    ENDIF.

    IF picked = abap_true.
      mo_source->pick_change( EXPORTING delivery = ms_header-delivery
                                        item     = item
                                        picked   = lv_quantity
                                        unit     = ls_row-unit
                              IMPORTING messages = lt_message ).
    ELSE.
      mo_source->quantity_change( EXPORTING delivery = ms_header-delivery
                                            item     = item
                                            quantity = lv_quantity
                                            unit     = ls_row-unit
                                  IMPORTING messages = lt_message ).
    ENDIF.
    posted( lt_message ).

  ENDMETHOD.

  METHOD partner_post.

    DATA lt_message TYPE zcerp_if_sd_dlv_source=>ty_t_message.

    IF NOT line_exists( t_partner[ function = function ] ).
      RETURN.
    ENDIF.
    DATA(lv_partner) = to_upper( condense( t_partner[ function = function ]-partner ) ).
    IF lv_partner IS INITIAL.
      result_set( VALUE #( ( type = `Error`
                             text = `Enter a partner.` ) ) ).
      RETURN.
    ENDIF.

    mo_source->partner_change( EXPORTING delivery = ms_header-delivery
                                         function = function
                                         partner  = lv_partner
                               IMPORTING messages = lt_message ).
    posted( lt_message ).

  ENDMETHOD.

  METHOD serials_post.

    DATA lt_message TYPE zcerp_if_sd_dlv_source=>ty_t_message.

    IF NOT line_exists( mt_items[ item = serial_item ] ).
      result_set( VALUE #( ( type = `Error`
                             text = `Choose an item.` ) ) ).
      RETURN.
    ENDIF.

    " what is already assigned is left out, what is new is assigned
    DATA lt_serial TYPE string_table.
    DATA(lt_input) = zcerp_cl_99_serial_popup=>split( serial_input ).
    LOOP AT lt_input INTO DATA(lv_serial).
      IF NOT line_exists( t_serial[ serial = lv_serial ] ) AND NOT line_exists( lt_serial[ table_line = lv_serial ] ).
        INSERT lv_serial INTO TABLE lt_serial.
      ENDIF.
    ENDLOOP.
    IF lt_serial IS INITIAL.
      result_set( VALUE #( ( type = `Warning`
                             text = `No new serial number entered.` ) ) ).
      RETURN.
    ENDIF.

    mo_source->serials_add( EXPORTING delivery       = ms_header-delivery
                                      item           = serial_item
                                      material       = mt_items[ item = serial_item ]-material
                                      serials        = lt_serial
                                      create_missing = serial_create
                            IMPORTING messages       = lt_message
                                      error          = DATA(lv_error) ).
    IF lv_error = abap_false.
      CLEAR serial_input.
    ENDIF.
    posted( lt_message ).

  ENDMETHOD.

  METHOD weight_post.

    DATA lt_message TYPE zcerp_if_sd_dlv_source=>ty_t_message.

    mo_source->weight_change( EXPORTING delivery     = ms_header-delivery
                                        gross_weight = ms_weight-gross
                                        net_weight   = ms_weight-net
                                        weight_unit  = COND #( WHEN ms_header-weight_unit IS INITIAL
                                                               THEN `KG`
                                                               ELSE ms_header-weight_unit )
                              IMPORTING messages     = lt_message ).
    posted( lt_message ).

  ENDMETHOD.

  METHOD posted.

    IF messages IS INITIAL.
      RETURN.
    ENDIF.
    DATA(lv_delivery) = ms_header-delivery.
    delivery_load( lv_delivery ).
    IF list_loaded = abap_true.
      DATA(lv_info) = strip->mv_text.
      deliveries_load( ).
      IF lv_info IS NOT INITIAL AND strip->mv_text IS INITIAL.
        strip->set( lv_info ).
      ENDIF.
    ENDIF.
    result_set( messages ).

  ENDMETHOD.

  METHOD result_set.

    result_strip->set( val  = concat_lines_of( table = VALUE string_table( FOR ls_message IN messages ( ls_message-text ) )
                                               sep   = ` ` )
                       type = result_type_of( messages ) ).

  ENDMETHOD.

  METHOD quantity_parse.

    CLEAR: value, valid.

    " 12,5 or 12.5 or 1.000,5 - as technical-api reads a number typed by a user
    IF zabaputil_cl_util_util_context=>check_is_number_text( text ) = abap_false.
      RETURN.
    ENDIF.
    TRY.
        value = zabaputil_cl_util_util_context=>conv_string_to_number( text ).
      CATCH cx_sy_conversion_error cx_sy_arithmetic_error.
        CLEAR value.
        RETURN.
    ENDTRY.
    IF value < 0.
      CLEAR value.
      RETURN.
    ENDIF.
    valid = abap_true.

  ENDMETHOD.

  METHOD gi_text_of.

    CASE status.
      WHEN zcerp_if_sd_dlv_source=>cs_gi_status-done.
        result = `Goods issue posted`.
      WHEN ``.
        result = `Goods issue unknown`.
      WHEN OTHERS.
        result = `Without goods issue`.
    ENDCASE.

  ENDMETHOD.

  METHOD result_type_of.

    result = `Information`.
    IF line_exists( messages[ type = `Error` ] ).
      result = `Error`.
    ELSEIF line_exists( messages[ type = `Warning` ] ).
      result = `Warning`.
    ELSEIF line_exists( messages[ type = `Success` ] ).
      result = `Success`.
    ENDIF.

  ENDMETHOD.

ENDCLASS.
