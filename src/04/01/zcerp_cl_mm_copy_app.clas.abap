"! <p class="shorttext synchronized" lang="en">Copy a purchase order - the app</p>
"!
"! Start with: <em>?app_start=zcerp_cl_mm_copy_app</em>
"! (with <em>&source=demo</em> for the purchasing data of the mock, without a
"! system)
"!
"! A standard purchase order as the template of a new one: the orders are
"! listed, a click shows the copy - the vendor can be changed, the items
"! stand in a grid (z2ui5_cl_cci_data_grid) where quantity, price and
"! delivery date are typed or pasted, the check boxes choose the items
"! taken over. The delivery dates are moved to today with the lead time of
"! the template. Create posts the new order and shows its number;
"! discarding the copy asks first.
"! The screen and the code are English.
"!
"! The data come from a <em>zcerp_if_mm_copy_source</em>:
"! zcerp_cl_mm_copy_source_live, which reads and posts through business-api.
"! With <em>source=demo</em> business-api answers with its mock
"! (zcerp_cl_99_app, the common entry, in every roundtrip).
CLASS zcerp_cl_mm_copy_app DEFINITION
  INHERITING FROM zcerp_cl_99_app
  PUBLIC
  FINAL
  CREATE PUBLIC.

  PUBLIC SECTION.

    " ONLY bound data here - PUBLIC attributes are serialized every roundtrip
    TYPES:
      BEGIN OF ty_s_order,
        order       TYPE string,
        order_date  TYPE string,
        vendor      TYPE string,
        vendor_name TYPE string,
        items       TYPE i,
        value       TYPE string,
        currency    TYPE string,
      END OF ty_s_order,
      BEGIN OF ty_s_row,
        selected TYPE abap_bool,
        item     TYPE string,
        material TYPE string,
        text     TYPE string,
        quantity TYPE zcerp_if_mm_copy_source=>ty_quantity,
        unit     TYPE string,
        price    TYPE zcerp_if_mm_copy_source=>ty_amount,
        value    TYPE zcerp_if_mm_copy_source=>ty_amount,
        delivery TYPE d,
        plant    TYPE string,
        stge_loc TYPE string,
      END OF ty_s_row,
      BEGIN OF ty_s_key,
        key  TYPE string,
        text TYPE string,
      END OF ty_s_key.
    TYPES ty_t_order TYPE STANDARD TABLE OF ty_s_order WITH EMPTY KEY.
    TYPES ty_t_row TYPE STANDARD TABLE OF ty_s_row WITH EMPTY KEY.
    TYPES ty_t_key TYPE STANDARD TABLE OF ty_s_key WITH EMPTY KEY.

    " the filter
    DATA selection   TYPE REF TO z2ui5_cl_utk_var_filter.
    DATA t_order     TYPE ty_t_order.
    DATA order_layout TYPE REF TO z2ui5_cl_utk_layo_manager.
    DATA order_title TYPE string.

    " the copy
    DATA has_copy      TYPE abap_bool.
    DATA copy_title    TYPE string.
    DATA copy_vendor   TYPE string.
    DATA t_vendor      TYPE ty_t_key.
    DATA t_row         TYPE ty_t_row.
    DATA t_column      TYPE z2ui5_cl_cci_data_grid=>ty_t_column.
    DATA t_change      TYPE z2ui5_cl_cci_data_grid=>ty_t_change.
    DATA total         TYPE string.

    "! The rows of the copy from the items of the template: every item
    "! chosen, its delivery date moved to today by the lead time it had -
    "! at least tomorrow
    CLASS-METHODS rows_of
      IMPORTING
        items         TYPE zcerp_if_mm_copy_source=>ty_t_item
        order_date    TYPE d
        today         TYPE d
      RETURNING
        VALUE(result) TYPE ty_t_row.

    "! The items of the new order: the chosen rows - a row without quantity,
    "! price or a date in the past is left out with a message
    CLASS-METHODS items_of
      IMPORTING
        rows     TYPE ty_t_row
        today    TYPE d
      EXPORTING
        items    TYPE zcerp_if_mm_copy_source=>ty_t_item
        messages TYPE string_table.

    "! The columns of the grid
    CLASS-METHODS columns_of
      RETURNING
        VALUE(result) TYPE z2ui5_cl_cci_data_grid=>ty_t_column.

  PROTECTED SECTION.
    METHODS app_main REDEFINITION.
    DATA client      TYPE REF TO z2ui5_if_client.
    " the source, kept over the roundtrips
    DATA source      TYPE REF TO zcerp_if_mm_copy_source.
    " the header of the template
    DATA ms_header   TYPE zcerp_if_mm_copy_source=>ty_s_header.
    DATA mv_today    TYPE d.

    METHODS view_display.
    METHODS on_event.
    METHODS layouts_init.
    METHODS orders_load.
    METHODS copy_open
      IMPORTING
        order TYPE string.
    METHODS copy_create.
    METHODS total_set.
    METHODS source_get
      RETURNING
        VALUE(result) TYPE REF TO zcerp_if_mm_copy_source.
    METHODS number_text
      IMPORTING
        val           TYPE zcerp_if_mm_copy_source=>ty_amount
      RETURNING
        VALUE(result) TYPE string.

  PRIVATE SECTION.
ENDCLASS.


CLASS zcerp_cl_mm_copy_app IMPLEMENTATION.

  METHOD app_main.

    me->client = client.
    IF client->check_on_init( ).
      selection = z2ui5_cl_utk_var_filter=>factory_by_fields(
          fields = VALUE #( ( name = `VENDOR` label = `Supplier` ) )
          langu  = `E`
          app    = zabaputil_cl_util_util_context=>rtti_get_classname_by_ref( me ) ).
      layouts_init( ).
      mv_today = zabaputil_cl_util_util_context=>time_get_date_by_stampl(
                     zabaputil_cl_util_util_context=>time_get_timestampl( ) ).
      t_column = columns_of( ).
      orders_load( ).
      view_display( ).
    ELSEIF client->check_on_event( z2ui5_cl_utk_pop_confirm=>cs_event-confirmed ).
      " yes to the question before the copy is discarded
      CLEAR: has_copy, t_row, t_change.
      strip->set( `Copy discarded.` ).
      view_display( ).
    ELSEIF client->check_on_navigated( ).
      " back from the dialog of a select-option or a popup - the layout
      " popup of the purchase orders among them
      IF selection->main( client ) = abap_false.
        z2ui5_cl_utk_layo_pop=>take_over( client = client layout = order_layout ).
      ENDIF.
      view_display( ).
    ELSEIF client->check_on_event( ).
      " the events of the select-options first
      IF selection->main( client ) = abap_false.
        on_event( ).
      ENDIF.
    ENDIF.

  ENDMETHOD.

  METHOD on_event.

    CASE client->get_event( ).
      WHEN `SEARCH`.
        orders_load( ).
      WHEN `ROW_SELECT`.
        " a purchase order of the list
        copy_open( client->get_event_arg( ) ).
      WHEN `CHANGE`.
        LOOP AT t_row ASSIGNING FIELD-SYMBOL(<ls_row>).
          <ls_row>-value = <ls_row>-quantity * <ls_row>-price.
        ENDLOOP.
        total_set( ).
        RETURN.
      WHEN `CREATE`.
        copy_create( ).
      WHEN `DISCARD`.
        client->nav_app_call( z2ui5_cl_utk_pop_confirm=>factory(
                                  i_question_text       = `Discard the copy? The changes will be lost.`
                                  i_title               = `Confirmation`
                                  i_button_text_confirm = `Discard`
                                  i_button_text_cancel  = `Cancel` ) ).
        RETURN.
      WHEN OTHERS.
        " the settings and the column sort of the purchase orders
        z2ui5_cl_utk_layo_pop=>on_event_layout( client = client
                                                layout = order_layout
                                                data   = REF #( t_order ) ).
        RETURN.
    ENDCASE.
    view_display( ).

  ENDMETHOD.

  METHOD layouts_init.

    order_layout = z2ui5_cl_utk_layo_manager=>factory(
        data     = REF #( t_order )
        control  = z2ui5_cl_utk_layo_manager=>m_table
        handle01 = zabaputil_cl_util_util_context=>rtti_get_classname_by_ref( me )
        handle02 = `ORDERS`
        t_column = VALUE #( ( fname = `ORDER`       text = `Purchase order` )
                            ( fname = `ORDER_DATE`  text = `Order date` )
                            ( fname = `VENDOR`      text = `Supplier` )
                            ( fname = `VENDOR_NAME` text = `Name` )
                            ( fname = `ITEMS`       text = `Items` halign = `End` )
                            ( fname = `VALUE`       text = `Value` halign = `End` )
                            ( fname = `CURRENCY`    text = `Currency` ) ) ).

  ENDMETHOD.

  METHOD orders_load.

    DATA lt_order TYPE zcerp_if_mm_copy_source=>ty_t_order.

    CLEAR t_order.
    strip->clear( ).
    source_get( )->orders_read( EXPORTING vendor   = selection->range( name  = `VENDOR`
                                                                       upper = abap_true )
                                IMPORTING orders   = lt_order
                                          messages = DATA(lt_message) ).
    IF lt_message IS NOT INITIAL.
      strip->set_texts( val  = lt_message
                        type = `Error` ).
      RETURN.
    ENDIF.
    LOOP AT lt_order INTO DATA(ls_order).
      INSERT VALUE #( order       = ls_order-order
                      order_date  = zabaputil_cl_util_util_context=>conv_date_to_string( val    = ls_order-order_date
                                                                                         format = `DD.MM.YYYY` )
                      vendor      = ls_order-vendor
                      vendor_name = ls_order-vendor_name
                      items       = ls_order-items
                      value       = number_text( ls_order-value )
                      currency    = ls_order-currency ) INTO TABLE t_order.
    ENDLOOP.
    order_title = |Purchase orders as template ({ lines( t_order ) })|.

  ENDMETHOD.

  METHOD copy_open.

    CLEAR: t_row, t_change.
    strip->clear( ).
    source_get( )->order_read( EXPORTING order    = order
                               IMPORTING header   = ms_header
                                         items    = DATA(lt_item)
                                         messages = DATA(lt_message) ).
    IF lt_message IS NOT INITIAL.
      has_copy = abap_false.
      strip->set_texts( val  = lt_message
                        type = `Error` ).
      RETURN.
    ENDIF.

    IF t_vendor IS INITIAL.
      source_get( )->vendors_read( IMPORTING vendors  = DATA(lt_vendor)
                                             messages = lt_message ).
      LOOP AT lt_vendor INTO DATA(ls_vendor).
        INSERT VALUE #( key  = ls_vendor-vendor
                        text = |{ ls_vendor-name }, { ls_vendor-city } ({ ls_vendor-vendor })| ) INTO TABLE t_vendor.
      ENDLOOP.
    ENDIF.

    has_copy    = abap_true.
    copy_vendor = ms_header-vendor.
    copy_title  = |Copy of purchase order { ms_header-order } of {
                  zabaputil_cl_util_util_context=>conv_date_to_string( val    = ms_header-order_date
                                                                       format = `DD.MM.YYYY` ) }|.
    t_row = rows_of( items      = lt_item
                     order_date = ms_header-order_date
                     today      = mv_today ).
    total_set( ).
    strip->set( `Check the supplier, quantities, prices and dates; select items with the checkboxes.` ).

  ENDMETHOD.

  METHOD copy_create.

    items_of( EXPORTING rows     = t_row
                        today    = mv_today
              IMPORTING items    = DATA(lt_item)
                        messages = DATA(lt_text) ).
    IF lt_item IS INITIAL.
      INSERT `No item to create.` INTO lt_text INDEX 1.
      strip->set_texts( val  = lt_text
                        type = `Warning` ).
      RETURN.
    ENDIF.

    DATA(ls_header) = ms_header.
    ls_header-vendor = condense( copy_vendor ).
    source_get( )->order_create( EXPORTING header   = ls_header
                                           items    = lt_item
                                 IMPORTING order    = DATA(lv_order)
                                           messages = DATA(lt_message)
                                           is_error = DATA(lv_error) ).
    IF lv_error = abap_true.
      LOOP AT lt_message INTO DATA(ls_message) WHERE type = `Error`.
        INSERT ls_message-text INTO TABLE lt_text.
      ENDLOOP.
      strip->set_texts( val  = lt_text
                        type = `Error` ).
      RETURN.
    ENDIF.

    CLEAR: has_copy, t_row, t_change.
    orders_load( ).
    INSERT |Purchase order { lv_order } created ({ lines( lt_item ) } item(s), supplier { ls_header-vendor }).|
           INTO lt_text INDEX 1.
    strip->set_texts( val  = lt_text
                      type = `Success` ).

  ENDMETHOD.

  METHOD total_set.

    DATA lv_value TYPE zcerp_if_mm_copy_source=>ty_amount.
    DATA lv_count TYPE i.

    LOOP AT t_row INTO DATA(ls_row) WHERE selected = abap_true.
      lv_count = lv_count + 1.
      lv_value = lv_value + ls_row-value.
    ENDLOOP.
    total = |{ lv_count } of { lines( t_row ) } items selected, value { number_text( lv_value ) } {
            ms_header-currency }|.

  ENDMETHOD.

  METHOD rows_of.

    LOOP AT items INTO DATA(ls_item).
      DATA(ls_row) = CORRESPONDING ty_s_row( ls_item ).
      ls_row-selected = abap_true.
      ls_row-value    = ls_item-quantity * ls_item-price.
      IF ls_item-delivery IS NOT INITIAL AND order_date IS NOT INITIAL AND ls_item-delivery > order_date.
        ls_row-delivery = today + ( ls_item-delivery - order_date ).
      ELSE.
        ls_row-delivery = today + 1.
      ENDIF.
      INSERT ls_row INTO TABLE result.
    ENDLOOP.

  ENDMETHOD.

  METHOD items_of.

    CLEAR: items, messages.

    LOOP AT rows INTO DATA(ls_row) WHERE selected = abap_true.
      IF ls_row-quantity <= 0.
        INSERT |Item { ls_row-item }: no quantity.| INTO TABLE messages.
        CONTINUE.
      ELSEIF ls_row-price <= 0.
        INSERT |Item { ls_row-item }: no price.| INTO TABLE messages.
        CONTINUE.
      ELSEIF ls_row-delivery IS NOT INITIAL AND ls_row-delivery < today.
        INSERT |Item { ls_row-item }: delivery date in the past.| INTO TABLE messages.
        CONTINUE.
      ENDIF.
      INSERT CORRESPONDING #( ls_row ) INTO TABLE items.
    ENDLOOP.

  ENDMETHOD.

  METHOD columns_of.

    result = VALUE #(
      ( field = `ITEM`     title = `Item`         width = `60`  frozen = abap_true )
      ( field = `MATERIAL` title = `Material`     width = `90` )
      ( field = `TEXT`     title = `Short text`   min_width = `200` )
      ( field = `QUANTITY` title = `Quantity`     width = `90`  type = z2ui5_cl_cci_data_grid=>cs_type-number
        decimals = 0 editable = abap_true )
      ( field = `UNIT`     title = `Unit`         width = `50` )
      ( field = `PRICE`    title = `Price`        width = `100` type = z2ui5_cl_cci_data_grid=>cs_type-number
        decimals = 2 editable = abap_true )
      ( field = `VALUE`    title = `Value`        width = `120` type = z2ui5_cl_cci_data_grid=>cs_type-number
        decimals = 2 calc = z2ui5_cl_cci_data_grid=>cs_calc-sum )
      ( field = `DELIVERY` title = `Delivery`     width = `120` type = z2ui5_cl_cci_data_grid=>cs_type-date
        editable = abap_true )
      ( field = `PLANT`    title = `Plant`        width = `60` )
      ( field = `STGE_LOC` title = `Stor. loc.`   width = `80` ) ).

  ENDMETHOD.

  METHOD source_get.

    IF source IS NOT BOUND.
      source = NEW zcerp_cl_mm_copy_source_live( ).
    ENDIF.
    result = source.

  ENDMETHOD.

  METHOD number_text.

    result = zabaputil_cl_util_util_context=>conv_number_to_string( val           = val
                                                                    decimals      = 2
                                                                    sep_thousands = '.'
                                                                    sep_decimal   = ',' ).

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

    DATA(box) = zcerp_cl_99_showcase=>workspace( page = page app = `ZCERP_CL_MM_COPY_APP`
        title = `Copy purchase order` ).

    selection->set_output( client = client
                           view   = box ).

    box->ele( `HBox`
        )->a( n = `alignItems` v = `End`
        )->a( n = `wrap`       v = `Wrap`
        )->tag( `Button`
            )->a( n = `text`  v = `Search`
            )->a( n = `icon`  v = `sap-icon://search`
            )->a( n = `type`  v = `Emphasized`
            )->a( n = `press` v = client->_event( `SEARCH` ) ).

    strip->set_output( client      = client
                       view        = box
                       style_class = `sapUiSmallMarginTop` ).

    DATA(panel) = box->ele( `Panel`
        )->a( n = `headerText` v = client->_bind( copy_title )
        )->a( n = `visible`    v = client->_bind( has_copy )
        )->a( n = `class`      v = `sapUiSmallMarginTop` ).

    panel->ele( `OverflowToolbar`
        )->tag( `Label`
            )->a( n = `text`     v = `Supplier of the copy`
            )->a( n = `labelFor` v = `copy_vendor`
        )->ele( `Select`
            )->a( n = `id`          v = `copy_vendor`
            )->a( n = `selectedKey` v = client->_bind( copy_vendor )
            )->a( n = `items`       v = client->_bind( t_vendor )
            )->a( n = `width`       v = `22rem`
            )->tag( `core:Item`
                )->a( n = `key`  v = `{KEY}`
                )->a( n = `text` v = `{TEXT}`
        )->end(
        )->tag( `ToolbarSpacer`
        )->tag( `Title`
            )->a( n = `text`  v = client->_bind( total )
            )->a( n = `level` v = `H5`
        )->tag( `Button`
            )->a( n = `text`  v = `Discard`
            )->a( n = `icon`  v = `sap-icon://decline`
            )->a( n = `press` v = client->_event( `DISCARD` )
        )->tag( `Button`
            )->a( n = `text`  v = `Create copy`
            )->a( n = `icon`  v = `sap-icon://copy`
            )->a( n = `type`  v = `Emphasized`
            )->a( n = `press` v = client->_event( `CREATE` ) ).

    z2ui5_cl_cci_data_grid=>render( view            = panel
                                    columns         = client->_bind( t_column )
                                    rows            = client->_bind( t_row )
                                    changes         = client->_bind( t_change )
                                    selectionmode   = z2ui5_cl_cci_data_grid=>cs_selection_mode-multi
                                    language        = `en`
                                    height          = `260px`
                                    change          = client->_event( `CHANGE` )
                                    selectionchange = client->_event( `CHANGE` ) ).

    " a press on a row opens the purchase order
    z2ui5_cl_utk_layo_builder=>xml_build_table(
        i_data             = REF #( t_order )
        i_no_data_text     = `No purchase orders for this selection`
        i_growingthreshold = `20`
        i_xml              = box->ele( `VBox`
                                 )->a( n = `class` v = `sapUiSmallMarginTop` )
        i_client           = client
        i_layout           = order_layout
        i_headertext       = client->_bind( order_title )
        i_col_sort         = abap_true
        i_col_type         = `Navigation`
        i_col_bind_to      = `ORDER` ).

    client->view_display( view->stringify( ) ).

  ENDMETHOD.

ENDCLASS.
