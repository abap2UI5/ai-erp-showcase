"! <p class="shorttext synchronized" lang="en">Purchase orders - the app</p>
"!
"! Start with: <em>?app_start=zcerp_cl_mm_po_app</em>
"! (with <em>&source=demo</em> for the purchasing data of the mock, without a
"! system, and <em>&order=...</em> to open an order at once)
"!
"! The purchase orders of a period - by vendor and material - with their
"! value and how far they are received and invoiced. A click opens one:
"! <ul>
"! <li>Items: items with delivery date, received and invoiced quantity;
"! the deletion flag set (after a confirmation) or taken back</li>
"! <li>Header text: the header text, changed and saved</li>
"! <li>Print preview: the order as a PDF of abap-pdf (zcerp_cl_mm_po_form),
"! shown on the page with z2ui5_cl_cci_doc_preview - to read, download or
"! print, without a spool</li>
"! </ul>
"! The screen and the code are English.
"!
"! The data come from a <em>zcerp_if_mm_po_source</em>:
"! zcerp_cl_mm_po_source_live, which reads and posts through business-api.
"! With <em>source=demo</em> business-api answers with its mock
"! (zcerp_cl_99_app, the common entry, in every roundtrip).
CLASS zcerp_cl_mm_po_app DEFINITION
  INHERITING FROM zcerp_cl_99_app
  PUBLIC
  FINAL
  CREATE PUBLIC.

  PUBLIC SECTION.

    "! The orders of that many days are shown at the start
    CONSTANTS c_days TYPE i VALUE 90.

    " ONLY bound data here - PUBLIC attributes are serialized every roundtrip
    TYPES:
      BEGIN OF ty_s_order,
        order       TYPE string,
        vendor      TYPE string,
        vendor_name TYPE string,
        date        TYPE string,
        items       TYPE i,
        value       TYPE string,
        currency    TYPE string,
        " its state is Success, Information, Warning or None
        status      TYPE z2ui5_cl_utk_layo_builder=>ty_s_cell_objstatus,
      END OF ty_s_order,
      BEGIN OF ty_s_item,
        item        TYPE string,
        material    TYPE string,
        text        TYPE string,
        quantity    TYPE string,
        unit        TYPE string,
        price       TYPE string,
        value       TYPE string,
        delivery    TYPE string,
        received    TYPE string,
        invoiced    TYPE string,
        requisition TYPE string,
        deleted     TYPE abap_bool,
        status      TYPE string,
        state       TYPE string,
        " the text of the button: set or take back the deletion flag
        action      TYPE string,
      END OF ty_s_item.
    TYPES ty_t_order TYPE STANDARD TABLE OF ty_s_order WITH EMPTY KEY.
    TYPES ty_t_item TYPE STANDARD TABLE OF ty_s_item WITH EMPTY KEY.

    " the filter
    DATA selection TYPE REF TO z2ui5_cl_utk_var_filter.
    DATA date_from TYPE string.
    DATA date_to   TYPE string.

    DATA t_order     TYPE ty_t_order.
    DATA order_layout TYPE REF TO z2ui5_cl_utk_layo_manager.
    DATA order_title TYPE string.

    DATA has_order    TYPE abap_bool.
    DATA detail_title TYPE string.
    DATA vendor_text  TYPE string.
    DATA t_item       TYPE ty_t_item.
    DATA note         TYPE string.
    " the PDF, base64, and its name
    DATA pdf          TYPE string.
    DATA pdf_name     TYPE string.

    "! How far an order is: open, partly received, received, invoiced - with
    "! the state of its colour
    CLASS-METHODS status_of
      IMPORTING
        order TYPE zcerp_if_mm_po_source=>ty_s_order
      EXPORTING
        text  TYPE string
        state TYPE string.

    "! How far an item is
    CLASS-METHODS item_status_of
      IMPORTING
        item  TYPE zcerp_if_mm_po_source=>ty_s_item
      EXPORTING
        text  TYPE string
        state TYPE string.

    "! The form of an order, filled with its texts
    CLASS-METHODS form_of
      IMPORTING
        header        TYPE zcerp_if_mm_po_source=>ty_s_header
        items         TYPE zcerp_if_mm_po_source=>ty_t_item
        note          TYPE string
      RETURNING
        VALUE(result) TYPE REF TO zcerp_cl_mm_po_form.

    "! An amount as the screen shows it: 1.234,50
    CLASS-METHODS amount_text
      IMPORTING
        val           TYPE zcerp_if_mm_po_source=>ty_amount
      RETURNING
        VALUE(result) TYPE string.

  PROTECTED SECTION.
    METHODS app_main REDEFINITION.
    DATA client      TYPE REF TO z2ui5_if_client.
    " the source, kept over the roundtrips
    DATA source      TYPE REF TO zcerp_if_mm_po_source.
    " the item the confirmation is about
    DATA mv_pending  TYPE string.
    " the order opened - not bound, kept over the roundtrips
    DATA order       TYPE string.

    METHODS view_display.
    METHODS on_event.
    METHODS layouts_init.
    METHODS orders_load.
    METHODS order_load
      IMPORTING
        order TYPE string.
    METHODS deletion_flag
      IMPORTING
        item TYPE string.
    METHODS note_save.
    METHODS source_get
      RETURNING
        VALUE(result) TYPE REF TO zcerp_if_mm_po_source.

  PRIVATE SECTION.
ENDCLASS.


CLASS zcerp_cl_mm_po_app IMPLEMENTATION.

  METHOD app_main.

    me->client = client.

    IF client->check_on_init( ).
      selection = z2ui5_cl_utk_var_filter=>factory_by_fields(
          fields = VALUE #( ( name = `VENDOR`   label = `Supplier` )
                            ( name = `MATERIAL` label = `Material` ) )
          langu  = `E`
          app    = zabaputil_cl_util_util_context=>rtti_get_classname_by_ref( me ) ).
      layouts_init( ).
      DATA(lv_today) = zabaputil_cl_util_util_context=>time_get_date_by_stampl(
                           zabaputil_cl_util_util_context=>time_get_timestampl( ) ).
      date_from = CONV d( lv_today - c_days ).
      date_to   = lv_today.
      orders_load( ).
      DATA(lv_order) = client->get_start_param( `order` ).
      IF lv_order IS NOT INITIAL.
        order_load( lv_order ).
      ENDIF.
      view_display( ).
    ELSEIF client->check_on_event( z2ui5_cl_utk_pop_confirm=>cs_event-confirmed ).
      " yes to the question before the deletion flag is set
      deletion_flag( mv_pending ).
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

    DATA(box) = zcerp_cl_99_showcase=>workspace( page = page app = `ZCERP_CL_MM_PO_APP`
        title = `Purchase order overview` ).

    selection->set_output( client = client
                           view   = box ).

    box->ele( `HBox`
        )->a( n = `alignItems` v = `End`
        )->a( n = `wrap`       v = `Wrap`

        )->ele( `VBox`
            )->a( n = `class` v = `sapUiSmallMarginEnd`
            )->tag( `Label`
                )->a( n = `text`     v = `Ordered from`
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
                )->a( n = `text`     v = `to`
                )->a( n = `labelFor` v = `date_to`
            )->tag( `DatePicker`
                )->a( n = `id`            v = `date_to`
                )->a( n = `value`         v = client->_bind( date_to )
                )->a( n = `valueFormat`   v = `yyyyMMdd`
                )->a( n = `displayFormat` v = `dd.MM.yyyy`
                )->a( n = `width`         v = `10rem`
        )->end(

        )->tag( `Button`
            )->a( n = `text`  v = `Search`
            )->a( n = `icon`  v = `sap-icon://search`
            )->a( n = `type`  v = `Emphasized`
            )->a( n = `press` v = client->_event( `SEARCH` ) ).

    strip->set_output( client      = client
                       view        = box
                       style_class = `sapUiSmallMarginTop` ).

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

    DATA(panel) = box->ele( `Panel`
        )->a( n = `headerText` v = client->_bind( detail_title )
        )->a( n = `visible`    v = client->_bind( has_order )
        )->a( n = `class`      v = `sapUiSmallMarginTop` ).

    panel->tag( `Text`
        )->a( n = `text` v = client->_bind( vendor_text ) ).

    DATA(tabs) = panel->ele( `IconTabBar`
        )->a( n = `class` v = `sapUiSmallMarginTop`
        )->ele( `items` ).

    tabs->ele( `IconTabFilter`
        )->a( n = `text` v = `Items`
        )->a( n = `key`  v = `ITEMS`
        )->a( n = `icon` v = `sap-icon://list`
        )->ele( `Table`
            )->a( n = `items` v = client->_bind( t_item )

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
                    )->a( n = `hAlign` v = `End`

                    )->tag( `Text`
                        )->a( n = `text` v = `Quantity`
                )->end(
                )->ele( `Column`
                    )->a( n = `hAlign` v = `End`

                    )->tag( `Text`
                        )->a( n = `text` v = `Price`
                )->end(
                )->ele( `Column`
                    )->a( n = `hAlign` v = `End`

                    )->tag( `Text`
                        )->a( n = `text` v = `Value`
                )->end(
                )->ele( `Column`
                    )->tag( `Text`
                        )->a( n = `text` v = `Delivery date`
                )->end(
                )->ele( `Column`
                    )->a( n = `hAlign` v = `End`

                    )->tag( `Text`
                        )->a( n = `text` v = `Received / invoiced`
                )->end(
                )->ele( `Column`
                    )->tag( `Text`
                        )->a( n = `text` v = `Requisition`
                )->end(
                )->ele( `Column`
                    )->tag( `Text`
                        )->a( n = `text` v = `Stand`
                )->end(
                )->ele( `Column`
                    )->a( n = `width` v = `9rem`
                )->end(
            )->end(

            )->ele( `items`
                )->ele( `ColumnListItem`
                    )->ele( `cells`
                        )->tag( `Text`
                            )->a( n = `text` v = `{ITEM}`
                        )->tag( `ObjectIdentifier`
                            )->a( n = `title` v = `{MATERIAL}`
                            )->a( n = `text`  v = `{TEXT}`
                        )->tag( `Text`
                            )->a( n = `text` v = `{QUANTITY} {UNIT}`
                        )->tag( `Text`
                            )->a( n = `text` v = `{PRICE}`
                        )->tag( `Text`
                            )->a( n = `text` v = `{VALUE}`
                        )->tag( `Text`
                            )->a( n = `text` v = `{DELIVERY}`
                        )->tag( `Text`
                            )->a( n = `text` v = `{RECEIVED} / {INVOICED}`
                        )->tag( `Text`
                            )->a( n = `text` v = `{REQUISITION}`
                        )->tag( `ObjectStatus`
                            )->a( n = `text`  v = `{STATUS}`
                            )->a( n = `state` v = `{STATE}`
                        )->tag( `Button`
                            )->a( n = `text`  v = `{ACTION}`
                            )->a( n = `press` v = client->_event( val   = `DELETE`
                                                                  arg = `${ITEM}` ) ).

    tabs->ele( `IconTabFilter`
        )->a( n = `text` v = `Header text`
        )->a( n = `key`  v = `TEXT`
        )->a( n = `icon` v = `sap-icon://notes`
        )->ele( `VBox`
            )->tag( `TextArea`
                )->a( n = `value` v = client->_bind( note )
                )->a( n = `rows`  v = `6`
                )->a( n = `width` v = `100%`
            )->tag( `Button`
                )->a( n = `text`  v = `Save header text`
                )->a( n = `icon`  v = `sap-icon://save`
                )->a( n = `type`  v = `Emphasized`
                )->a( n = `press` v = client->_event( `NOTE` ) ).

    DATA(preview) = tabs->ele( `IconTabFilter`
        )->a( n = `text` v = `Print preview`
        )->a( n = `key`  v = `PDF`
        )->a( n = `icon` v = `sap-icon://pdf-attachment` ).
    z2ui5_cl_cci_doc_preview=>render(
        view       = preview
        value      = client->_bind( pdf )
        mimetype   = z2ui5_cl_cci_doc_preview=>cs_mime-pdf
        filename   = client->_bind( pdf_name )
        nodatatext = `No purchase order selected`
        height     = `640px` ).

    client->view_display( view->stringify( ) ).

  ENDMETHOD.

  METHOD layouts_init.

    order_layout = z2ui5_cl_utk_layo_manager=>factory(
        data     = REF #( t_order )
        control  = z2ui5_cl_utk_layo_manager=>m_table
        handle01 = zabaputil_cl_util_util_context=>rtti_get_classname_by_ref( me )
        handle02 = `ORDERS`
        t_column = VALUE #( ( fname = `ORDER`       text = `Purchase order` )
                            ( fname = `VENDOR`      text = `Supplier` )
                            ( fname = `VENDOR_NAME` text = `Name` )
                            ( fname = `DATE`        text = `Date` )
                            ( fname = `ITEMS`       text = `Items` halign = `End` )
                            ( fname = `VALUE`       text = `Value` halign = `End` )
                            ( fname = `CURRENCY`    text = `Currency` )
                            ( fname = `STATUS`      text = `Stand` ) ) ).

  ENDMETHOD.

  METHOD on_event.

    CASE client->get_event( ).
      WHEN `SEARCH`.
        orders_load( ).
        view_display( ).
      WHEN `ROW_SELECT`.
        " a purchase order of the list
        order_load( client->get_event_arg( ) ).
        view_display( ).
      WHEN `DELETE`.
        DATA(lv_item) = client->get_event_arg( ).
        DATA(ls_item) = VALUE #( t_item[ item = lv_item ] OPTIONAL ).
        IF ls_item-deleted = abap_true.
          " taking the flag back deletes nothing - no question
          deletion_flag( lv_item ).
          view_display( ).
          RETURN.
        ENDIF.
        mv_pending = lv_item.
        client->nav_app_call( z2ui5_cl_utk_pop_confirm=>factory(
                                  i_question_text       = |Flag item { lv_item } of purchase order { order } for deletion?|
                                  i_title               = `Confirmation`
                                  i_button_text_confirm = `Yes`
                                  i_button_text_cancel  = `Cancel` ) ).
      WHEN `NOTE`.
        note_save( ).
      WHEN OTHERS.
        " the settings and the column sort of the purchase orders
        z2ui5_cl_utk_layo_pop=>on_event_layout( client = client
                                                layout = order_layout
                                                data   = REF #( t_order ) ).
    ENDCASE.

  ENDMETHOD.

  METHOD source_get.

    " one source: what it reads - a system or the sample data - is said by
    " zcerp_cl_99_app_source at the start of the roundtrip
    IF source IS NOT BOUND.
      source = NEW zcerp_cl_mm_po_source_live( ).
    ENDIF.
    result = source.

  ENDMETHOD.

  METHOD orders_load.

    CLEAR t_order.
    strip->clear( ).

    TRY.
        source_get( )->orders_read( EXPORTING vendor    = selection->range( name  = `VENDOR`
                                                                            upper = abap_true )
                                              material  = selection->range( name  = `MATERIAL`
                                                                            upper = abap_true )
                                              date_from = CONV d( date_from )
                                              date_to   = CONV d( date_to )
                                    IMPORTING orders    = DATA(lt_order)
                                              messages  = DATA(lt_message) ).
      CATCH cx_root INTO DATA(lx_error).
        lt_message = VALUE #( ( lx_error->get_text( ) ) ).
    ENDTRY.
    IF lt_message IS NOT INITIAL.
      strip->set_texts( val  = lt_message
                        type = `Error` ).
      RETURN.
    ENDIF.

    DATA lv_total TYPE zcerp_if_mm_po_source=>ty_amount.
    LOOP AT lt_order INTO DATA(ls_order).
      DATA(ls_row) = VALUE ty_s_order( order       = ls_order-order
                                       vendor      = ls_order-vendor
                                       vendor_name = ls_order-vendor_name
                                       date        = zabaputil_cl_util_util_context=>conv_date_to_string( val    = ls_order-date
                                                                                                          format = `DD.MM.YYYY` )
                                       items       = ls_order-items
                                       value       = amount_text( ls_order-value )
                                       currency    = ls_order-currency ).
      status_of( EXPORTING order = ls_order
                 IMPORTING text  = ls_row-status-text
                           state = ls_row-status-state ).
      INSERT ls_row INTO TABLE t_order.
      lv_total = lv_total + ls_order-value.
    ENDLOOP.
    order_title = |Purchase orders ({ lines( t_order ) }, together { amount_text( lv_total ) } EUR)|.

  ENDMETHOD.

  METHOD order_load.

    CLEAR: t_item, note, pdf, pdf_name, detail_title, vendor_text.
    has_order = abap_false.
    me->order = condense( order ).

    TRY.
        source_get( )->order_read( EXPORTING order    = me->order
                                   IMPORTING header   = DATA(ls_header)
                                             items    = DATA(lt_item)
                                             text     = note
                                             messages = DATA(lt_message) ).
      CATCH cx_root INTO DATA(lx_error).
        lt_message = VALUE #( ( lx_error->get_text( ) ) ).
    ENDTRY.
    IF lt_message IS NOT INITIAL.
      strip->set_texts( val  = lt_message
                        type = `Error` ).
      RETURN.
    ENDIF.

    has_order    = abap_true.
    detail_title = |Purchase order { ls_header-order } of | &&
                   |{ zabaputil_cl_util_util_context=>conv_date_to_string( val    = ls_header-date
                                                                           format = `DD.MM.YYYY` ) }|.
    vendor_text  = |{ ls_header-vendor-name } ({ ls_header-vendor-vendor }), { ls_header-vendor-street }, | &&
                   |{ ls_header-vendor-postal_code } { ls_header-vendor-city } - purchasing group { ls_header-purch_group }|.

    LOOP AT lt_item INTO DATA(ls_item).
      DATA(ls_row) = VALUE ty_s_item(
          item        = ls_item-item
          material    = ls_item-material
          text        = ls_item-text
          quantity    = zabaputil_cl_util_util_context=>conv_number_to_string_short( ls_item-quantity )
          unit        = ls_item-unit
          price       = amount_text( ls_item-price )
          value       = amount_text( ls_item-value )
          delivery    = COND #( WHEN ls_item-delivery IS NOT INITIAL
                                THEN zabaputil_cl_util_util_context=>conv_date_to_string( val    = ls_item-delivery
                                                                                          format = `DD.MM.YYYY` ) )
          received    = zabaputil_cl_util_util_context=>conv_number_to_string_short( ls_item-received )
          invoiced    = zabaputil_cl_util_util_context=>conv_number_to_string_short( ls_item-invoiced )
          requisition = ls_item-requisition
          deleted     = ls_item-deleted
          action      = COND #( WHEN ls_item-deleted = abap_true THEN `Take back` ELSE `Delete` ) ).
      item_status_of( EXPORTING item  = ls_item
                      IMPORTING text  = ls_row-status
                                state = ls_row-state ).
      INSERT ls_row INTO TABLE t_item.
    ENDLOOP.

    TRY.
        DATA(lv_pdf) = zabapdoc_cl_adoc_pdf_form=>print( form_of( header = ls_header
                                                                   items  = lt_item
                                                                   note   = note ) ).
        pdf      = zabaputil_cl_util_util_context=>conv_encode_x_base64( lv_pdf ).
        pdf_name = |Purchase_order_{ ls_header-order }.pdf|.
      CATCH cx_root INTO lx_error.
        strip->set( val  = |The print preview failed: { lx_error->get_text( ) }|
                    type = `Warning` ).
    ENDTRY.

  ENDMETHOD.

  METHOD deletion_flag.

    DATA(ls_item) = VALUE #( t_item[ item = item ] OPTIONAL ).
    IF ls_item IS INITIAL.
      RETURN.
    ENDIF.
    source_get( )->deletion_flag_set( EXPORTING order    = order
                                                item     = item
                                                flag     = xsdbool( ls_item-deleted = abap_false )
                                      IMPORTING messages = DATA(lt_message)
                                                is_error = DATA(lv_error) ).
    DATA(lt_text) = VALUE string_table( FOR ls_message IN lt_message ( ls_message-text ) ).
    order_load( order ).
    orders_load( ).
    strip->set_texts( val  = lt_text
                      type = COND string( WHEN lv_error = abap_true THEN `Error` ELSE `Success` ) ).

  ENDMETHOD.

  METHOD note_save.

    source_get( )->text_change( EXPORTING order    = order
                                          text     = note
                                IMPORTING messages = DATA(lt_message)
                                          is_error = DATA(lv_error) ).
    DATA(lt_text) = VALUE string_table( FOR ls_message IN lt_message ( ls_message-text ) ).
    IF lv_error = abap_false.
      order_load( order ).
    ENDIF.
    strip->set_texts( val  = lt_text
                      type = COND string( WHEN lv_error = abap_true THEN `Error` ELSE `Success` ) ).
    view_display( ).

  ENDMETHOD.

  METHOD amount_text.

    result = zabaputil_cl_util_util_context=>conv_number_to_string( val           = val
                                                                    decimals      = 2
                                                                    sep_thousands = '.'
                                                                    sep_decimal   = ',' ).

  ENDMETHOD.

  METHOD status_of.

    IF order-value > 0 AND order-invoiced_value >= order-value.
      text  = `Invoiced`.
      state = `Success`.
    ELSEIF order-value > 0 AND order-received_value >= order-value.
      text  = COND #( WHEN order-invoiced_value > 0 THEN `Received, partially invoiced` ELSE `Received` ).
      state = `Information`.
    ELSEIF order-received_value > 0.
      text  = `Partially received`.
      state = `Warning`.
    ELSE.
      text  = `Open`.
      state = `None`.
    ENDIF.

  ENDMETHOD.

  METHOD item_status_of.

    IF item-deleted = abap_true.
      text  = `Flagged for deletion`.
      state = `Error`.
    ELSEIF item-invoiced >= item-quantity.
      text  = `Invoiced`.
      state = `Success`.
    ELSEIF item-received >= item-quantity.
      text  = `Received`.
      state = `Information`.
    ELSEIF item-received > 0.
      text  = `Partially received`.
      state = `Warning`.
    ELSE.
      text  = `Open`.
      state = `None`.
    ENDIF.

  ENDMETHOD.

  METHOD form_of.

    DATA lv_total TYPE zcerp_if_mm_po_source=>ty_amount.

    result = NEW #( ).
    result->order         = header-order.
    result->order_date    = zabaputil_cl_util_util_context=>conv_date_to_string( val    = header-date
                                                                                 format = `DD.MM.YYYY` ).
    result->vendor        = header-vendor-vendor.
    result->vendor_name   = header-vendor-name.
    result->vendor_street = header-vendor-street.
    result->vendor_city   = condense( |{ header-vendor-postal_code } { header-vendor-city }| ).
    result->purch_group   = header-purch_group.
    result->payment_terms = header-payment_terms.
    result->incoterms     = header-incoterms.
    result->currency      = header-currency.
    result->note          = note.

    LOOP AT items INTO DATA(ls_item) WHERE deleted = abap_false.
      INSERT VALUE #( item     = ls_item-item
                      material = ls_item-material
                      text     = ls_item-text
                      quantity = zabaputil_cl_util_util_context=>conv_number_to_string_short( ls_item-quantity )
                      unit     = ls_item-unit
                      price    = amount_text( ls_item-price )
                      value    = amount_text( ls_item-value )
                      delivery = COND #( WHEN ls_item-delivery IS NOT INITIAL
                                         THEN zabaputil_cl_util_util_context=>conv_date_to_string( val    = ls_item-delivery
                                                                                                   format = `DD.MM.YYYY` ) ) )
             INTO TABLE result->t_items.
      lv_total = lv_total + ls_item-value.
      IF result->delivery_to IS INITIAL.
        result->delivery_to = |Plant { ls_item-plant }|.
      ENDIF.
    ENDLOOP.
    result->total = amount_text( lv_total ).

  ENDMETHOD.

ENDCLASS.
