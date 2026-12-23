"! <p class="shorttext synchronized" lang="en">Sales order overview - the app</p>
"!
"! Start with: <em>?app_start=zcerp_cl_sd_ord_app</em>
"! (with <em>&source=demo</em> for the sample orders of business-api,
"! without a system, and <em>&order=...</em> or <em>&customer=...</em> to
"! search at once)
"!
"! The processing of sales orders in one place: a list of the orders by
"! customer, order type, order date and status, and for the order tapped
"! its items, its partners and the document flow below it - deliveries,
"! picking, goods issue, shipment and invoice. The app only reads. The
"! screen and the code are English.
"!
"! The orders come from a <em>zcerp_if_sd_ord_source</em>, always
"! zcerp_cl_sd_ord_source_live (through business-api). With
"! <em>source=demo</em> business-api answers with its mock - the sample
"! orders of plant 1000 - instead of the system (zcerp_cl_99_app_source,
"! set in every roundtrip); the list then starts with the orders of the
"! last days the mock names (sample start value SD_DAYS).
CLASS zcerp_cl_sd_ord_app DEFINITION
  INHERITING FROM zcerp_cl_99_app
  PUBLIC
  FINAL
  CREATE PUBLIC.

  PUBLIC SECTION.

    " ONLY bound data here - PUBLIC attributes are serialized every roundtrip
    TYPES:
      " the cells are controls of ui-toolkit's layouts: the customer with
      " its name, the value with its currency, the status with its colour
      " (Success, Warning, None)
      BEGIN OF ty_s_order_row,
        sales_order TYPE string,
        order_type  TYPE string,
        customer    TYPE z2ui5_cl_utk_layo_builder=>ty_s_cell_objident,
        order_date  TYPE string,
        net_value   TYPE z2ui5_cl_utk_layo_builder=>ty_s_cell_objnumber,
        status      TYPE z2ui5_cl_utk_layo_builder=>ty_s_cell_objstatus,
      END OF ty_s_order_row,
      BEGIN OF ty_s_item_row,
        item        TYPE string,
        material    TYPE string,
        description TYPE string,
        quantity    TYPE string,
        unit        TYPE string,
        plant       TYPE string,
        net_value   TYPE z2ui5_cl_utk_layo_builder=>ty_s_cell_objnumber,
      END OF ty_s_item_row,
      BEGIN OF ty_s_partner_row,
        function_text TYPE string,
        partner       TYPE string,
        name          TYPE string,
      END OF ty_s_partner_row,
      BEGIN OF ty_s_flow_row,
        " 1: follows the order, 2: follows a document of level 1 ...
        level         TYPE i,
        " the category in words, indented by its level
        label         TYPE string,
        document      TYPE string,
        created_on    TYPE string,
      END OF ty_s_flow_row.
    TYPES ty_t_order_row TYPE STANDARD TABLE OF ty_s_order_row WITH EMPTY KEY.
    TYPES ty_t_item_row TYPE STANDARD TABLE OF ty_s_item_row WITH EMPTY KEY.
    TYPES ty_t_partner_row TYPE STANDARD TABLE OF ty_s_partner_row WITH EMPTY KEY.
    TYPES ty_t_flow_row TYPE STANDARD TABLE OF ty_s_flow_row WITH EMPTY KEY.

    " the filter - the dates as yyyymmdd, as the date picker hands them over
    DATA selection TYPE REF TO z2ui5_cl_utk_var_filter.
    DATA date_from   TYPE string.
    DATA date_to     TYPE string.
    DATA open_only   TYPE abap_bool.

    " the list and the order tapped
    DATA t_order      TYPE ty_t_order_row.
    DATA t_item       TYPE ty_t_item_row.
    DATA t_partner    TYPE ty_t_partner_row.
    DATA t_flow       TYPE ty_t_flow_row.
    " the same flow drawn: a node per document, an arrow to the next
    DATA t_flow_node  TYPE z2ui5_cl_cci_doc_flow=>ty_t_node.
    DATA t_flow_edge  TYPE z2ui5_cl_cci_doc_flow=>ty_t_edge.
    DATA flow_key     TYPE string.
    " the layouts of the lists (ui-toolkit) - users arrange and save them
    DATA order_layout   TYPE REF TO z2ui5_cl_utk_layo_manager.
    DATA item_layout    TYPE REF TO z2ui5_cl_utk_layo_manager.
    DATA partner_layout TYPE REF TO z2ui5_cl_utk_layo_manager.
    DATA list_title   TYPE string.
    DATA detail_title TYPE string.
    DATA has_detail   TYPE abap_bool.

    "! The rows of the list: values as texts, the status in words
    CLASS-METHODS orders_map
      IMPORTING
        orders        TYPE zcerp_if_sd_ord_source=>ty_t_order
      RETURNING
        VALUE(result) TYPE ty_t_order_row.

    "! The document flow below an order as rows, each document under the one
    "! it follows - a document is listed once, where it is first reached
    "! @parameter sales_order | the order, the root of the flow
    "! @parameter links       | the links as the source hands them over
    CLASS-METHODS flow_rows
      IMPORTING
        sales_order   TYPE string
        links         TYPE zcerp_if_sd_ord_source=>ty_t_link
      RETURNING
        VALUE(result) TYPE ty_t_flow_row.

    "! The overall status in words - initial for a status the system does not give
    CLASS-METHODS status_text
      IMPORTING
        status        TYPE clike
      RETURNING
        VALUE(result) TYPE string.

    "! The category of a document of the flow in words
    CLASS-METHODS category_text
      IMPORTING
        category      TYPE clike
      RETURNING
        VALUE(result) TYPE string.

    "! The partner function in words - the function itself for one this app
    "! has no word for
    CLASS-METHODS partner_text
      IMPORTING
        function      TYPE clike
      RETURNING
        VALUE(result) TYPE string.

  PROTECTED SECTION.
    METHODS app_main REDEFINITION.
    DATA client      TYPE REF TO z2ui5_if_client.
    " demo: the sample data of business-api - anything else: the system

    METHODS view_display.
    METHODS layouts_init.
    METHODS on_event.
    METHODS orders_load.
    METHODS order_load
      IMPORTING
        sales_order TYPE string.
    METHODS source_get
      RETURNING
        VALUE(result) TYPE REF TO zcerp_if_sd_ord_source.
    "! Where the drawn document flow comes from
    METHODS flow_source_get
      RETURNING
        VALUE(result) TYPE REF TO zcerp_if_sd_flow_source.

    "! The followers of one document as rows, each followed by its own
    "! followers - flow_rows( ) starts it at the order
    CLASS-METHODS flow_add
      IMPORTING
        document TYPE string
        level    TYPE i
        links    TYPE zcerp_if_sd_ord_source=>ty_t_link
      CHANGING
        seen     TYPE string_table
        rows     TYPE ty_t_flow_row.

  PRIVATE SECTION.
ENDCLASS.


CLASS zcerp_cl_sd_ord_app IMPLEMENTATION.

  METHOD app_main.

    me->client = client.
    IF client->get_event( ) = `NEW_ORDER`.
      DATA(lab) = NEW zcerp_cl_99_lab( ).
      lab->entry_scene = `CONFIG`.
      lab->guided = abap_true.
      client->nav_app_call( lab ).
      RETURN.
    ENDIF.

    IF client->check_on_init( ).
      selection = z2ui5_cl_utk_var_filter=>factory_by_fields(
          fields = VALUE #( ( name = `SALES_ORDER` label = `Sales order` )
                            ( name = `CUSTOMER`    label = `Customer` )
                            ( name = `ORDER_TYPE`  label = `Order type` ) )
          langu  = `E`
          app    = zabaputil_cl_util_util_context=>rtti_get_classname_by_ref( me ) ).
      selection->set_value( name  = `SALES_ORDER`
                            val   = client->get_start_param( `order` )
                            upper = abap_true ).
      selection->set_value( name  = `CUSTOMER`
                            val   = client->get_start_param( `customer` )
                            upper = abap_true ).
      " on the sample data the list starts with the last days of the mock
      DATA(lv_days) = sample( `SD_DAYS` ).
      IF lv_days IS NOT INITIAL.
        date_from = |{ CONV d( zabaputil_cl_util_util_context=>time_get_user_now( )-date - CONV i( lv_days ) ) }|.
      ENDIF.
      IF date_from IS NOT INITIAL OR selection->is_empty( ) = abap_false.
        orders_load( ).
      ELSE.
        strip->set( `Enter a sales order, a customer or a date and search.` ).
      ENDIF.
      layouts_init( ).
      view_display( ).
    ELSEIF client->check_on_navigated( ).
      " back from the dialog of a select-option, or from a popup of the app
      IF selection->main( client ) = abap_false.
        z2ui5_cl_utk_layo_pop=>take_over( client = client layout = order_layout ).
        z2ui5_cl_utk_layo_pop=>take_over( client = client layout = item_layout ).
        z2ui5_cl_utk_layo_pop=>take_over( client = client layout = partner_layout ).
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
        )->a( n = `xmlns`     v = `sap.m`
        )->a( n = `xmlns:core` v = `sap.ui.core`
        )->a( n = `xmlns:mvc` v = `sap.ui.core.mvc` ).

    z2ui5_cl_cci=>xmlns( root ).

    DATA(page) = root->a( n = `displayBlock` v = `true`
        )->a( n = `height`       v = `100%`

        )->ele( `Page`
            )->a( n = `class` v = `erpPage erpWork` ).
    zcerp_cl_99_showcase=>toolbar( page = page title = `AI ERP Showcase` icon = `sap-icon://factory`
        back = COND #( WHEN client->check_app_prev_stack( ) = abap_true THEN client->_event_nav_app_leave( ) ) ).

    DATA(box) = zcerp_cl_99_showcase=>workspace( page = page app = `ZCERP_CL_SD_ORD_APP`
        title = `Sales order overview` ).

    box->tag( `Button`
        )->a( n = `text` v = `Create or resume sales order`
        )->a( n = `icon` v = `sap-icon://add`
        )->a( n = `press` v = client->_event( `NEW_ORDER` ) ).
    selection->set_output( client = client
                           view   = box ).

    box->ele( `HBox`
        )->a( n = `alignItems` v = `End`
        )->a( n = `wrap`       v = `Wrap`



        )->ele( `VBox`
            )->a( n = `class` v = `sapUiSmallMarginEnd`
            )->tag( `Label`
                )->a( n = `text`     v = `Order date from`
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
            )->a( n = `text`     v = `Only open`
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

    z2ui5_cl_utk_layo_builder=>xml_build_table(
        i_data         = REF #( t_order )
        i_no_data_text = `No sales orders`
        i_xml          = box->ele( `VBox`
                             )->a( n = `class` v = `sapUiSmallMarginTop` )
        i_client       = client
        i_layout       = order_layout
        i_headertext   = client->_bind( list_title )
        i_col_sort     = abap_true
        i_col_type     = `Navigation`
        i_col_bind_to  = `SALES_ORDER` ).

    DATA(detail) = box->ele( `VBox`
        )->a( n = `visible` v = client->_bind( has_detail )
        )->a( n = `class`   v = `sapUiMediumMarginTop` ).

    detail->tag( `Title`
        )->a( n = `text`  v = client->_bind( detail_title )
        )->a( n = `level` v = `H3` ).

    DATA(tabs) = detail->ele( `IconTabBar`
        )->a( n = `expandable` v = `false`
        )->ele( `items` ).

    DATA(items_tab) = tabs->ele( `IconTabFilter`
        )->a( n = `text` v = `Items`
        )->a( n = `key`  v = `ITEMS` ).

    z2ui5_cl_utk_layo_builder=>xml_build_table(
        i_data         = REF #( t_item )
        i_no_data_text = `No items`
        i_xml          = items_tab
        i_client       = client
        i_layout       = item_layout
        i_col_sort     = abap_true ).

    DATA(partner_tab) = tabs->ele( `IconTabFilter`
        )->a( n = `text` v = `Partner`
        )->a( n = `key`  v = `PARTNERS` ).

    z2ui5_cl_utk_layo_builder=>xml_build_table(
        i_data         = REF #( t_partner )
        i_no_data_text = `No partners`
        i_xml          = partner_tab
        i_client       = client
        i_layout       = partner_layout
        i_col_sort     = abap_true ).

    DATA(flow_tab) = tabs->ele( `IconTabFilter`
        )->a( n = `text` v = `Document flow`
        )->a( n = `key`  v = `FLOW` ).

    z2ui5_cl_cci_doc_flow=>render(
        view        = flow_tab
        nodes       = client->_bind( t_flow_node )
        edges       = client->_bind( t_flow_edge )
        selectedkey = client->_bind( flow_key )
        height      = `320px`
        nodepress   = client->_event( val = `FLOW_NODE`
                                      arg = `${$parameters>/key}` ) ).

    flow_tab->ele( `Table`
        )->a( n = `items`      v = client->_bind( t_flow )
        )->a( n = `noDataText` v = `No subsequent documents yet`

        )->ele( `columns`
            )->ele( `Column`
                )->tag( `Text`
                    )->a( n = `text` v = `Document`
            )->end(
            )->ele( `Column`
                )->a( n = `width` v = `10rem`

                )->tag( `Text`
                    )->a( n = `text` v = `Number`
            )->end(
            )->ele( `Column`
                )->a( n = `width` v = `7rem`

                )->tag( `Text`
                    )->a( n = `text` v = `Created`
            )->end(
        )->end(

        )->ele( `items`
            )->ele( `ColumnListItem`
                )->ele( `cells`
                    )->tag( `Text`
                        )->a( n = `text`             v = `{LABEL}`
                        )->a( n = `renderWhitespace` v = `true`
                    )->tag( `Text`
                        )->a( n = `text` v = `{DOCUMENT}`
                    )->tag( `Text`
                        )->a( n = `text` v = `{CREATED_ON}` ).

    client->view_display( view->stringify( ) ).

  ENDMETHOD.

  METHOD layouts_init.

    DATA(lv_app) = zabaputil_cl_util_util_context=>rtti_get_classname_by_ref( me ).

    order_layout = z2ui5_cl_utk_layo_manager=>factory(
        data     = REF #( t_order )
        control  = z2ui5_cl_utk_layo_manager=>m_table
        handle01 = lv_app
        handle02 = `ORDERS`
        t_column = VALUE #( ( fname = `SALES_ORDER` text = `Sales order` width = `8rem` )
                            ( fname = `ORDER_TYPE`  text = `Type` width = `5rem` )
                            ( fname = `CUSTOMER`    text = `Customer` )
                            ( fname = `ORDER_DATE`  text = `Date` width = `7rem` )
                            ( fname = `NET_VALUE`   text = `Net value` width = `9rem` halign = `End` )
                            ( fname = `STATUS`      text = `Status` width = `8rem` ) ) ).

    item_layout = z2ui5_cl_utk_layo_manager=>factory(
        data     = REF #( t_item )
        control  = z2ui5_cl_utk_layo_manager=>m_table
        handle01 = lv_app
        handle02 = `ITEMS`
        t_column = VALUE #( ( fname = `ITEM`        text = `Item` width = `5rem` )
                            ( fname = `MATERIAL`    text = `Material` width = `8rem` )
                            ( fname = `DESCRIPTION` text = `Description` )
                            ( fname = `QUANTITY`    text = `Quantity` width = `7rem` halign = `End` )
                            ( fname = `UNIT`        text = `Unit` width = `5rem` )
                            ( fname = `PLANT`       text = `Plant` width = `5rem` )
                            ( fname = `NET_VALUE`   text = `Net value` width = `9rem` halign = `End` ) ) ).

    partner_layout = z2ui5_cl_utk_layo_manager=>factory(
        data     = REF #( t_partner )
        control  = z2ui5_cl_utk_layo_manager=>m_table
        handle01 = lv_app
        handle02 = `PARTNERS`
        t_column = VALUE #( ( fname = `FUNCTION_TEXT` text = `Role` width = `12rem` )
                            ( fname = `PARTNER`       text = `Partner` width = `8rem` )
                            ( fname = `NAME`          text = `Name` ) ) ).

  ENDMETHOD.

  METHOD on_event.

    CASE client->get_event( ).
      WHEN `SEARCH`.
        orders_load( ).
      WHEN `ROW_SELECT`.
        " the row of an order - the event of ui-toolkit's list
        order_load( client->get_event_arg( ) ).
      WHEN `FLOW_NODE`.
        " a document of the drawn flow: what it is, in the strip
        DATA(ls_node) = VALUE #( t_flow_node[ key = client->get_event_arg( ) ] OPTIONAL ).
        IF ls_node IS NOT INITIAL.
          strip->set( |{ ls_node-type } { ls_node-title }: { ls_node-subtitle }| ).
        ENDIF.
      WHEN OTHERS.
        " the settings and the column sort of the lists
        z2ui5_cl_utk_layo_pop=>on_event_layout( client = client
                                                layout = order_layout
                                                data   = REF #( t_order ) ).
        z2ui5_cl_utk_layo_pop=>on_event_layout( client = client
                                                layout = item_layout
                                                data   = REF #( t_item ) ).
        z2ui5_cl_utk_layo_pop=>on_event_layout( client = client
                                                layout = partner_layout
                                                data   = REF #( t_partner ) ).
    ENDCASE.

  ENDMETHOD.

  METHOD source_get.

    result = NEW zcerp_cl_sd_ord_source_live( ).

  ENDMETHOD.

  METHOD flow_source_get.

    result = NEW zcerp_cl_sd_flow_source_live( ).

  ENDMETHOD.

  METHOD orders_load.

    DATA ls_filter TYPE zcerp_if_sd_ord_source=>ty_s_filter.

    CLEAR: t_order, t_item, t_partner, t_flow, list_title, detail_title.
    has_detail = abap_false.
    strip->clear( ).


    ls_filter = VALUE #( sales_order = selection->range( name  = `SALES_ORDER`
                                                         upper = abap_true )
                         customer    = selection->range( name  = `CUSTOMER`
                                                         upper = abap_true )
                         order_type  = selection->range( name  = `ORDER_TYPE`
                                                         upper = abap_true )
                         open_only   = open_only ).
    IF date_from CO `0123456789` AND strlen( date_from ) = 8.
      ls_filter-date_from = date_from.
    ENDIF.
    IF date_to CO `0123456789` AND strlen( date_to ) = 8.
      ls_filter-date_to = date_to.
    ENDIF.

    TRY.
        source_get( )->orders_read( EXPORTING filter   = ls_filter
                                    IMPORTING orders   = DATA(lt_order)
                                              messages = DATA(lt_message) ).
        IF lt_message IS NOT INITIAL.
          strip->set_texts( val  = lt_message
                            type = `Error` ).
          RETURN.
        ENDIF.

        t_order = orders_map( lt_order ).
        list_title = |Sales orders ({ lines( t_order ) })|.

      CATCH cx_root INTO DATA(lx_error).
        strip->set( val  = lx_error->get_text( )
                    type = `Error` ).
    ENDTRY.

  ENDMETHOD.

  METHOD order_load.

    CLEAR: t_item, t_partner, t_flow, t_flow_node, t_flow_edge, flow_key, detail_title.
    has_detail = abap_false.

    IF NOT line_exists( t_order[ sales_order = sales_order ] ).
      RETURN.
    ENDIF.
    DATA(ls_order) = t_order[ sales_order = sales_order ].

    TRY.
        source_get( )->order_read( EXPORTING sales_order = sales_order
                                   IMPORTING items       = DATA(lt_item)
                                             partners    = DATA(lt_partner)
                                             flow        = DATA(lt_link)
                                             messages    = DATA(lt_message) ).
        IF lt_message IS NOT INITIAL.
          strip->set_texts( val  = lt_message
                            type = `Error` ).
          RETURN.
        ENDIF.

        LOOP AT lt_item INTO DATA(ls_item).
          INSERT VALUE #( item        = ls_item-item
                          material    = ls_item-material
                          description = ls_item-description
                          quantity    = zabaputil_cl_util_util_context=>conv_number_to_string_short( ls_item-quantity )
                          unit        = ls_item-unit
                          plant       = ls_item-plant
                          net_value   = VALUE #( number = zabaputil_cl_util_util_context=>conv_number_to_string( val         = ls_item-net_value
                                                                                                                  decimals    = 2
                                                                                                                  sep_decimal = ',' )
                                                 unit   = ls_item-currency ) ) INTO TABLE t_item.
        ENDLOOP.

        LOOP AT lt_partner INTO DATA(ls_partner).
          INSERT VALUE #( function_text = partner_text( ls_partner-function )
                          partner       = ls_partner-partner
                          name          = ls_partner-name ) INTO TABLE t_partner.
        ENDLOOP.

        t_flow = flow_rows( sales_order = sales_order
                            links       = lt_link ).

        " the flow drawn, with the handling units of the deliveries
        flow_source_get( )->flow_read( EXPORTING document = sales_order
                                       IMPORTING links    = DATA(lt_flow) ).
        zcerp_cl_sd_flow=>graph( EXPORTING links = lt_flow
                                 IMPORTING nodes = t_flow_node
                                           edges = t_flow_edge ).
        flow_key = zcerp_cl_sd_flow=>key_of( category = zcerp_if_sd_flow_source=>cs_category-order
                                             document = sales_order ).

        detail_title = |Sales order { sales_order } - { ls_order-customer-title }|.
        has_detail = abap_true.

      CATCH cx_root INTO DATA(lx_error).
        strip->set( val  = lx_error->get_text( )
                    type = `Error` ).
    ENDTRY.

  ENDMETHOD.

  METHOD orders_map.

    LOOP AT orders INTO DATA(ls_order).
      INSERT VALUE #( sales_order   = ls_order-sales_order
                      order_type    = ls_order-order_type
                      customer      = VALUE #( title = ls_order-customer_name
                                               text  = ls_order-customer )
                      order_date    = COND string( WHEN ls_order-order_date IS NOT INITIAL THEN zabaputil_cl_util_util_context=>conv_date_to_string( val = ls_order-order_date format = `DD.MM.YYYY` ) )
                      net_value     = VALUE #( number = zabaputil_cl_util_util_context=>conv_number_to_string( val         = ls_order-net_value
                                                                                                                decimals    = 2
                                                                                                                sep_decimal = ',' )
                                               unit   = ls_order-currency )
                      status        = VALUE #( text  = status_text( ls_order-status )
                                               state = SWITCH #( ls_order-status
                                                                 WHEN zcerp_if_sd_ord_source=>cs_status-done   THEN `Success`
                                                                 WHEN zcerp_if_sd_ord_source=>cs_status-partly THEN `Warning`
                                                                 ELSE `None` ) ) ) INTO TABLE result.
    ENDLOOP.

  ENDMETHOD.

  METHOD flow_rows.

    DATA(lt_seen) = VALUE string_table( ( sales_order ) ).
    flow_add( EXPORTING document = sales_order
                        level    = 1
                        links    = links
              CHANGING  seen     = lt_seen
                        rows     = result ).

  ENDMETHOD.

  METHOD flow_add.

    LOOP AT links INTO DATA(ls_link) WHERE predecessor = document.
      " a picking carries the number of its delivery: listed, not followed again
      IF ls_link-document <> document AND line_exists( seen[ table_line = ls_link-document ] ).
        CONTINUE.
      ENDIF.
      INSERT VALUE #( level      = level
                      label      = repeat( val = `    `
                                           occ = level - 1 ) && category_text( ls_link-category )
                      document   = ls_link-document
                      created_on = COND string( WHEN ls_link-created_on IS NOT INITIAL THEN zabaputil_cl_util_util_context=>conv_date_to_string( val = ls_link-created_on format = `DD.MM.YYYY` ) ) ) INTO TABLE rows.
      IF line_exists( seen[ table_line = ls_link-document ] ).
        CONTINUE.
      ENDIF.
      INSERT ls_link-document INTO TABLE seen.
      flow_add( EXPORTING document = ls_link-document
                          level    = level + 1
                          links    = links
                CHANGING  seen     = seen
                          rows     = rows ).
    ENDLOOP.

  ENDMETHOD.

  METHOD status_text.

    CASE to_upper( condense( CONV string( status ) ) ).
      WHEN zcerp_if_sd_ord_source=>cs_status-open.
        result = `open`.
      WHEN zcerp_if_sd_ord_source=>cs_status-partly.
        result = `in process`.
      WHEN zcerp_if_sd_ord_source=>cs_status-done.
        result = `completed`.
      WHEN OTHERS.
        result = ``.
    ENDCASE.

  ENDMETHOD.

  METHOD category_text.

    " the categories are case sensitive: h is the reversal of R
    CASE condense( CONV string( category ) ).
      WHEN `C`.
        result = `Sales order`.
      WHEN `J`.
        result = `Delivery`.
      WHEN `Q`.
        result = `Picking`.
      WHEN `R`.
        result = `Goods issue`.
      WHEN `h`.
        result = `Goods issue reversal`.
      WHEN `8`.
        result = `Shipment`.
      WHEN `M`.
        result = `Invoice`.
      WHEN `N`.
        result = `Invoice cancellation`.
      WHEN `O`.
        result = `Credit memo`.
      WHEN `T`.
        result = `Returns delivery`.
      WHEN OTHERS.
        result = |Document { category }|.
    ENDCASE.

  ENDMETHOD.

  METHOD partner_text.

    DATA(lv_function) = to_upper( condense( CONV string( function ) ) ).

    CASE lv_function.
      WHEN `AG`.
        result = `Sold-to party`.
      WHEN `WE`.
        result = `Ship-to party`.
      WHEN `RE`.
        result = `Bill-to party`.
      WHEN `RG`.
        result = `Payer`.
      WHEN `SP`.
        result = `Forwarding agent`.
      WHEN `VE`.
        result = `Sales employee`.
      WHEN OTHERS.
        result = |Partner function { lv_function }|.
    ENDCASE.

  ENDMETHOD.

ENDCLASS.
