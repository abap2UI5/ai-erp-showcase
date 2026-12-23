"! <p class="shorttext synchronized" lang="en">Delivery note with signature - the app</p>
"!
"! Start with: <em>?app_start=zcerp_cl_ewm_sign_app</em>
"! (with <em>&source=demo</em> for the sample warehouse, without a system,
"! and <em>&warehouse=...</em> to search at once)
"!
"! At the ramp: the driver picks his outbound delivery (the warehouse
"! number, the deliveries as select-options), sees its items,
"! types his name and signs on the device. Saving prints the delivery note
"! with the signature as a PDF (abap-pdf, zcerp_cl_ewm_sign_form), shows
"! it (the document preview of the custom controls,
"! z2ui5_cl_cci_doc_preview) and stores it with the delivery.
"!
"! The deliveries come from a <em>zcerp_if_ewm_sign_source</em>, and that
"! is the system through business-api (zcerp_cl_ewm_sign_source_live). With
"! <em>source=demo</em> the same source runs on the mock of business-api
"! (zcerp_cl_99_app_source): the outbound deliveries of the sample
"! warehouse W100, and the mock keeps the notes attached to them - per
"! user, until its test data are reset.
CLASS zcerp_cl_ewm_sign_app DEFINITION
  INHERITING FROM zcerp_cl_99_app
  PUBLIC
  FINAL
  CREATE PUBLIC.

  PUBLIC SECTION.

    " ONLY bound data here - PUBLIC attributes are serialized every roundtrip
    TYPES:
      BEGIN OF ty_s_row,
        " the key of the row - hidden in the list
        id          TYPE string,
        delivery    TYPE z2ui5_cl_utk_layo_builder=>ty_s_cell_objident,
        ship_to     TYPE string,
        goods_issue TYPE string,
        " the state Success for a signed delivery, None otherwise
        status      TYPE z2ui5_cl_utk_layo_builder=>ty_s_cell_objstatus,
      END OF ty_s_row,
      BEGIN OF ty_s_item,
        item        TYPE string,
        product     TYPE string,
        description TYPE string,
        batch       TYPE string,
        quantity    TYPE string,
        unit        TYPE string,
      END OF ty_s_item.
    TYPES ty_t_row TYPE STANDARD TABLE OF ty_s_row WITH EMPTY KEY.
    TYPES ty_t_item TYPE STANDARD TABLE OF ty_s_item WITH EMPTY KEY.

    "! The prefix of the data URL the signature field delivers
    CONSTANTS c_png_prefix TYPE string VALUE `data:image/png;base64,`.

    " the filter: the warehouse, the deliveries as select-options
    DATA warehouse    TYPE string.
    DATA selection    TYPE REF TO z2ui5_cl_utk_var_filter.

    " the list of deliveries
    DATA t_row        TYPE ty_t_row.
    DATA list_title   TYPE string.
    " the layout of the list (ui-toolkit) - users arrange and save it
    DATA row_layout   TYPE REF TO z2ui5_cl_utk_layo_manager.

    " the delivery picked: its items, the driver and the signature
    DATA t_item       TYPE ty_t_item.
    DATA detail_title TYPE string.
    DATA ship_to_text TYPE string.
    DATA driver       TYPE string.
    " the signature as the signature field sends it: a PNG data URL
    DATA signature    TYPE string.

    " the note printed: base64 and its file name, shown by the document
    " preview of the custom controls and downloaded from there
    DATA pdf_title    TYPE string.
    DATA pdf          TYPE string.
    DATA pdf_name     TYPE string.

    "! The PNG of a signature from the data URL the signature field sends -
    "! empty for anything that is no PNG data URL
    CLASS-METHODS signature_png
      IMPORTING
        val           TYPE string
      RETURNING
        VALUE(result) TYPE xstring.

    "! What is missing before the note can be saved - empty when nothing is
    "! @parameter driver    | the name the driver typed
    "! @parameter signature | the PNG of the signature
    CLASS-METHODS note_check
      IMPORTING
        driver        TYPE string
        signature     TYPE xstring
      RETURNING
        VALUE(result) TYPE string.

    "! The form of the note, filled: header, items as the user reads them,
    "! driver, time and signature
    CLASS-METHODS form_fill
      IMPORTING
        delivery      TYPE zcerp_if_ewm_sign_source=>ty_s_delivery
        items         TYPE zcerp_if_ewm_sign_source=>ty_t_item
        driver        TYPE string
        signed_at     TYPE string
        signature     TYPE xstring
      RETURNING
        VALUE(result) TYPE REF TO zcerp_cl_ewm_sign_form.

    "! The name of the PDF file of a delivery note
    CLASS-METHODS file_name
      IMPORTING
        delivery      TYPE string
      RETURNING
        VALUE(result) TYPE string.

    "! The rows of the list: dates as texts, the state of the note in words
    CLASS-METHODS rows_map
      IMPORTING
        deliveries    TYPE zcerp_if_ewm_sign_source=>ty_t_delivery
      RETURNING
        VALUE(result) TYPE ty_t_row.

  PROTECTED SECTION.
    METHODS app_main REDEFINITION.
    DATA client      TYPE REF TO z2ui5_if_client.
    DATA mo_source   TYPE REF TO zcerp_if_ewm_sign_source.
    " the deliveries of the list and the one picked, as the source has them
    DATA mt_delivery TYPE zcerp_if_ewm_sign_source=>ty_t_delivery.
    DATA ms_delivery TYPE zcerp_if_ewm_sign_source=>ty_s_delivery.
    DATA mt_item     TYPE zcerp_if_ewm_sign_source=>ty_t_item.
    " list, sign or note: what the screen shows
    DATA mv_mode     TYPE string.

    METHODS view_display.
    METHODS layouts_init.
    METHODS view_list
      IMPORTING
        box TYPE REF TO z2ui5_cl_ui5_view_builder.
    METHODS view_sign
      IMPORTING
        box TYPE REF TO z2ui5_cl_ui5_view_builder.
    METHODS view_note
      IMPORTING
        box TYPE REF TO z2ui5_cl_ui5_view_builder.
    METHODS on_event.
    METHODS deliveries_load.
    METHODS delivery_open
      IMPORTING
        id TYPE string.
    METHODS note_save.

  PRIVATE SECTION.
ENDCLASS.


CLASS zcerp_cl_ewm_sign_app IMPLEMENTATION.

  METHOD app_main.

    me->client = client.

    IF client->check_on_init( ).
      mo_source = NEW zcerp_cl_ewm_sign_source_live( ).
      mv_mode   = `LIST`.
      warehouse = to_upper( client->get_start_param( `warehouse` ) ).
      IF warehouse IS INITIAL.
        warehouse = user_default( `/SCWM/LGN` ).
      ENDIF.
      selection = z2ui5_cl_utk_var_filter=>factory_by_fields(
          fields = VALUE #( ( name = `DELIVERY` label = `Delivery` ) )
          langu  = `E`
          app    = zabaputil_cl_util_util_context=>rtti_get_classname_by_ref( me ) ).
      IF warehouse IS NOT INITIAL.
        deliveries_load( ).
      ELSE.
        strip->set( `Enter a warehouse number and search.` ).
      ENDIF.
      layouts_init( ).
      view_display( ).
    ELSEIF client->check_on_navigated( ).
      " back from the dialog of a select-option or the layout popup of the list
      IF selection->main( client ) = abap_false.
        z2ui5_cl_utk_layo_pop=>take_over( client = client layout = row_layout ).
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
        deliveries_load( ).
      WHEN `ROW_SELECT`.
        " the row of a delivery - the event of ui-toolkit's list
        delivery_open( client->get_event_arg( ) ).
        view_display( ).
      WHEN `CLEAR`.
        CLEAR signature.
        strip->set( `The signature is cleared.` ).
      WHEN `SAVE`.
        note_save( ).
        IF mv_mode = `NOTE`.
          view_display( ).
        ENDIF.
      WHEN `DOWNLOAD`.
        IF pdf IS NOT INITIAL.
          client->follow_up_action( val   = client->cs_event-download_b64_file
                                    t_arg = VALUE #( ( |data:application/pdf;base64,{ pdf }| )
                                                     ( pdf_name ) ) ).
        ENDIF.
      WHEN `LIST`.
        mv_mode = `LIST`.
        CLEAR: t_item, detail_title, ship_to_text, driver, signature, pdf_title, pdf, pdf_name.
        deliveries_load( ).
        view_display( ).
      WHEN OTHERS.
        " the settings and the column sort of the list
        z2ui5_cl_utk_layo_pop=>on_event_layout( client = client
                                                layout = row_layout
                                                data   = REF #( t_row ) ).
    ENDCASE.

  ENDMETHOD.

  METHOD view_display.

    DATA(view) = z2ui5_cl_ui5_view_builder=>factory( ).

    DATA(root) = view->ele( n = `View` ns = `mvc`
        )->a( n = `xmlns`        v = `sap.m`
        )->a( n = `xmlns:core` v = `sap.ui.core`
        )->a( n = `xmlns:mvc`    v = `sap.ui.core.mvc`
        )->a( n = `displayBlock` v = `true`
        )->a( n = `height`       v = `100%` ).

    z2ui5_cl_cci=>xmlns( root ).

    DATA(page) = root->ele( `Shell`
        )->ele( `Page`
            )->a( n = `class` v = `erpPage erpWork` ).
    zcerp_cl_99_showcase=>toolbar( page = page title = `AI ERP Showcase` icon = `sap-icon://factory`
        back = COND #( WHEN client->check_app_prev_stack( ) = abap_true THEN client->_event_nav_app_leave( ) ) ).

    DATA(box) = zcerp_cl_99_showcase=>workspace( page = page app = `ZCERP_CL_EWM_SIGN_APP`
        title = `Signed delivery note` ).

    strip->set_output( client = client
                       view   = box ).

    CASE mv_mode.
      WHEN `SIGN`.
        view_sign( box ).
      WHEN `NOTE`.
        view_note( box ).
      WHEN OTHERS.
        view_list( box ).
    ENDCASE.

    client->view_display( view->stringify( ) ).

  ENDMETHOD.

  METHOD layouts_init.

    row_layout = z2ui5_cl_utk_layo_manager=>factory(
        data     = REF #( t_row )
        control  = z2ui5_cl_utk_layo_manager=>m_table
        handle01 = zabaputil_cl_util_util_context=>rtti_get_classname_by_ref( me )
        handle02 = `DELIVERIES`
        t_column = VALUE #( ( fname = `ID`          hidden = abap_true )
                            ( fname = `DELIVERY`    text = `Delivery` width = `10rem` )
                            ( fname = `SHIP_TO`     text = `Ship-to party` )
                            ( fname = `GOODS_ISSUE` text = `Goods issue` width = `8rem` )
                            ( fname = `STATUS`      text = `Delivery note` width = `16rem` ) ) ).

  ENDMETHOD.

  METHOD view_list.

    selection->set_output( client = client
                           view   = box ).

    box->ele( `HBox`
        )->a( n = `alignItems` v = `End`
        )->a( n = `wrap`       v = `Wrap`
        )->a( n = `class`      v = `sapUiSmallMarginTop`

        )->ele( `VBox`
            )->a( n = `class` v = `sapUiSmallMarginEnd`
            )->tag( `Label`
                )->a( n = `text`     v = `Warehouse number`
                )->a( n = `labelFor` v = `warehouse`
            )->tag( `Input`
                )->a( n = `id`     v = `warehouse`
                )->a( n = `value`  v = client->_bind( warehouse )
                )->a( n = `width`  v = `6rem`
                )->a( n = `submit` v = client->_event( `SEARCH` )
        )->end(

        )->tag( `Button`
            )->a( n = `text`  v = `Search`
            )->a( n = `icon`  v = `sap-icon://search`
            )->a( n = `type`  v = `Emphasized`
            )->a( n = `press` v = client->_event( `SEARCH` ) ).

    z2ui5_cl_utk_layo_builder=>xml_build_table(
        i_data         = REF #( t_row )
        i_no_data_text = `No outbound delivery`
        i_xml          = box->ele( `VBox`
                             )->a( n = `class` v = `sapUiSmallMarginTop` )
        i_client       = client
        i_layout       = row_layout
        i_headertext   = client->_bind( list_title )
        i_col_sort     = abap_true
        i_col_type     = `Navigation`
        i_col_bind_to  = `ID` ).

  ENDMETHOD.

  METHOD view_sign.

    box->tag( `Title`
        )->a( n = `text`  v = client->_bind( detail_title )
        )->a( n = `level` v = `H2` ).
    box->tag( `Text`
        )->a( n = `text`  v = client->_bind( ship_to_text )
        )->a( n = `class` v = `sapUiTinyMarginTop` ).

    box->ele( `Table`
        )->a( n = `items`      v = client->_bind( t_item )
        )->a( n = `noDataText` v = `No items`
        )->a( n = `class`      v = `sapUiSmallMarginTop`

        )->ele( `columns`
            )->ele( `Column`
                )->a( n = `width` v = `4rem`

                )->tag( `Text`
                    )->a( n = `text` v = `Item`
            )->end(
            )->ele( `Column`
                )->tag( `Text`
                    )->a( n = `text` v = `Product`
            )->end(
            )->ele( `Column`
                )->a( n = `width` v = `9rem`

                )->tag( `Text`
                    )->a( n = `text` v = `Batch`
            )->end(
            )->ele( `Column`
                )->a( n = `width`  v = `7rem`
                )->a( n = `hAlign` v = `End`

                )->tag( `Text`
                    )->a( n = `text` v = `Quantity`
            )->end(
            )->ele( `Column`
                )->a( n = `width` v = `5rem`

                )->tag( `Text`
                    )->a( n = `text` v = `Unit`
            )->end(
        )->end(

        )->ele( `items`
            )->ele( `ColumnListItem`
                )->ele( `cells`
                    )->tag( `Text`
                        )->a( n = `text` v = `{ITEM}`
                    )->tag( `ObjectIdentifier`
                        )->a( n = `title` v = `{PRODUCT}`
                        )->a( n = `text`  v = `{DESCRIPTION}`
                    )->tag( `Text`
                        )->a( n = `text` v = `{BATCH}`
                    )->tag( `Text`
                        )->a( n = `text` v = `{QUANTITY}`
                    )->tag( `Text`
                        )->a( n = `text` v = `{UNIT}` ).

    box->ele( `VBox`
        )->a( n = `class` v = `sapUiMediumMarginTop`
        )->tag( `Label`
            )->a( n = `text`     v = `Driver's name`
            )->a( n = `labelFor` v = `driver`
            )->a( n = `required` v = `true`
        )->tag( `Input`
            )->a( n = `id`    v = `driver`
            )->a( n = `value` v = client->_bind( driver )
            )->a( n = `width` v = `20rem`
        )->tag( `Label`
            )->a( n = `text`     v = `Signature`
            )->a( n = `required` v = `true`
            )->a( n = `class`    v = `sapUiSmallMarginTop` ).

    z2ui5_cl_cci_signature=>render( view   = box
                                    value  = client->_bind( signature )
                                    height = `200px` ).

    box->ele( `HBox`
        )->a( n = `alignItems` v = `Center`
        )->a( n = `class`      v = `sapUiSmallMarginTop`
        )->tag( `Button`
            )->a( n = `text`  v = `Save`
            )->a( n = `icon`  v = `sap-icon://save`
            )->a( n = `type`  v = `Emphasized`
            )->a( n = `press` v = client->_event( `SAVE` )
        )->tag( `Button`
            )->a( n = `text`  v = `Clear signature`
            )->a( n = `icon`  v = `sap-icon://eraser`
            )->a( n = `press` v = client->_event( `CLEAR` )
            )->a( n = `class` v = `sapUiTinyMarginBegin`
        )->tag( `Button`
            )->a( n = `text`  v = `To the list`
            )->a( n = `icon`  v = `sap-icon://list`
            )->a( n = `press` v = client->_event( `LIST` )
            )->a( n = `class` v = `sapUiTinyMarginBegin` ).

  ENDMETHOD.

  METHOD view_note.

    box->ele( `HBox`
        )->a( n = `alignItems` v = `Center`
        )->tag( `Title`
            )->a( n = `text`  v = client->_bind( pdf_title )
            )->a( n = `level` v = `H2`
        )->tag( `Button`
            )->a( n = `text`  v = `Download`
            )->a( n = `icon`  v = `sap-icon://download`
            )->a( n = `press` v = client->_event( `DOWNLOAD` )
            )->a( n = `class` v = `sapUiSmallMarginBegin`
        )->tag( `Button`
            )->a( n = `text`  v = `To the list`
            )->a( n = `icon`  v = `sap-icon://list`
            )->a( n = `press` v = client->_event( `LIST` )
            )->a( n = `class` v = `sapUiTinyMarginBegin` ).

    z2ui5_cl_cci_doc_preview=>render(
        view       = box
        value      = client->_bind( pdf )
        mimetype   = z2ui5_cl_cci_doc_preview=>cs_mime-pdf
        filename   = client->_bind( pdf_name )
        showheader = `false`
        height     = `70vh` ).

  ENDMETHOD.

  METHOD deliveries_load.

    CLEAR: t_row, mt_delivery, list_title.
    strip->clear( ).

    warehouse = to_upper( condense( warehouse ) ).

    TRY.
        mo_source->deliveries_read( EXPORTING filter     = VALUE #( warehouse = warehouse
                                                                   delivery  = selection->range( name  = `DELIVERY`
                                                                                                 upper = abap_true ) )
                                    IMPORTING deliveries = mt_delivery
                                              messages   = DATA(lt_message) ).
        IF lt_message IS NOT INITIAL.
          strip->set_texts( val  = lt_message
                            type = `Error` ).
          RETURN.
        ENDIF.

        t_row = rows_map( mt_delivery ).
        list_title = |Outbound deliveries ({ lines( t_row ) })|.

      CATCH cx_root INTO DATA(lx_error).
        strip->set( val  = lx_error->get_text( )
                    type = `Error` ).
    ENDTRY.

  ENDMETHOD.

  METHOD delivery_open.

    DATA lv_index TYPE i.

    lv_index = id.
    IF lv_index < 1 OR lv_index > lines( mt_delivery ).
      RETURN.
    ENDIF.
    ms_delivery = mt_delivery[ lv_index ].

    CLEAR: t_item, mt_item, driver, signature, pdf_title, pdf, pdf_name.
    strip->clear( ).

    TRY.
        mo_source->items_read( EXPORTING delivery = ms_delivery
                               IMPORTING items    = mt_item
                                         messages = DATA(lt_message) ).
        IF lt_message IS NOT INITIAL.
          strip->set_texts( val  = lt_message
                            type = `Error` ).
          RETURN.
        ENDIF.

        LOOP AT mt_item INTO DATA(ls_item).
          INSERT VALUE #( item        = ls_item-item
                          product     = ls_item-product
                          description = ls_item-description
                          batch       = ls_item-batch
                          quantity    = zabaputil_cl_util_util_context=>conv_number_to_string_short( val = ls_item-quantity zero_as_blank = abap_false )
                          unit        = ls_item-unit ) INTO TABLE t_item.
        ENDLOOP.

        detail_title = |Delivery { ms_delivery-delivery } ({ lines( t_item ) } items)|.
        ship_to_text = |Ship-to party: { ms_delivery-ship_to }, warehouse { ms_delivery-warehouse }|.
        mv_mode = `SIGN`.
        IF ms_delivery-signed = abap_true.
          strip->set( val  = |This delivery already has a signed delivery note| &&
                             |{ COND #( WHEN ms_delivery-signed_by IS NOT INITIAL
                                        THEN | by { ms_delivery-signed_by }| ) }. A new one is stored in addition.|
                      type = `Warning` ).
        ELSE.
          strip->set( `Check the items, enter the name and sign in the field.` ).
        ENDIF.

      CATCH cx_root INTO DATA(lx_error).
        strip->set( val  = lx_error->get_text( )
                    type = `Error` ).
    ENDTRY.

  ENDMETHOD.

  METHOD note_save.

    driver = condense( driver ).
    DATA(lv_png) = signature_png( signature ).
    DATA(lv_missing) = note_check( driver    = driver
                                   signature = lv_png ).
    IF lv_missing IS NOT INITIAL.
      strip->set( val  = lv_missing
                  type = `Error` ).
      RETURN.
    ENDIF.

    TRY.
        DATA(ls_now) = zabaputil_cl_util_util_context=>time_get_user_now( ).
        DATA(lo_form) = form_fill( delivery  = ms_delivery
                                   items     = mt_item
                                   driver    = driver
                                   signed_at = |{ COND string( WHEN ls_now-date IS NOT INITIAL THEN zabaputil_cl_util_util_context=>conv_date_to_string( val = ls_now-date format = `DD.MM.YYYY` ) ) } | &&
                                               |{ ls_now-time(2) }:{ ls_now-time+2(2) }|
                                   signature = lv_png ).
        DATA(lv_pdf) = zabapdoc_cl_adoc_pdf_form=>print( lo_form ).
        DATA(lv_file) = file_name( ms_delivery-delivery ).

        mo_source->note_store( EXPORTING delivery  = ms_delivery
                                         driver    = driver
                                         file_name = lv_file
                                         pdf       = lv_pdf
                               IMPORTING messages  = DATA(lt_message)
                                         is_error  = DATA(lv_error) ).
        IF lv_error = abap_true.
          strip->set_texts( val  = lt_message
                            type = `Error` ).
          RETURN.
        ENDIF.

        pdf       = zabaputil_cl_util_util_context=>conv_encode_x_base64( lv_pdf ).
        pdf_name  = lv_file.
        pdf_title = |Delivery note { ms_delivery-delivery }, signed by { driver }|.
        mv_mode   = `NOTE`.
        strip->set_texts( val  = lt_message
                          type = `Success` ).

      CATCH cx_root INTO DATA(lx_error).
        strip->set( val  = lx_error->get_text( )
                    type = `Error` ).
    ENDTRY.

  ENDMETHOD.

  METHOD signature_png.

    IF strlen( val ) <= strlen( c_png_prefix ).
      RETURN.
    ENDIF.
    IF substring( val = val
                  len = strlen( c_png_prefix ) ) <> c_png_prefix.
      RETURN.
    ENDIF.
    DATA(lv_base64) = substring( val = val
                                 off = strlen( c_png_prefix ) ).
    result = zabaputil_cl_util_util_context=>conv_decode_x_base64( lv_base64 ).
    " a PNG starts with its signature 89 50 4E 47
    IF xstrlen( result ) < 8.
      CLEAR result.
      RETURN.
    ENDIF.
    DATA(lv_head) = result(4).
    IF lv_head <> '89504E47'.
      CLEAR result.
    ENDIF.

  ENDMETHOD.

  METHOD note_check.

    DATA(lv_driver) = condense( driver ).
    IF lv_driver IS INITIAL AND signature IS INITIAL.
      result = `Enter the driver's name and sign.`.
    ELSEIF lv_driver IS INITIAL.
      result = `Enter the driver's name.`.
    ELSEIF signature IS INITIAL.
      result = `Sign in the field.`.
    ENDIF.

  ENDMETHOD.

  METHOD form_fill.

    result = NEW #( ).
    result->delivery    = delivery-delivery.
    result->warehouse   = delivery-warehouse.
    result->ship_to     = delivery-ship_to.
    result->goods_issue = COND string( WHEN delivery-goods_issue IS NOT INITIAL THEN zabaputil_cl_util_util_context=>conv_date_to_string( val = delivery-goods_issue format = `DD.MM.YYYY` ) ).
    result->driver      = driver.
    result->signed_at   = signed_at.
    result->signature   = signature.

    LOOP AT items INTO DATA(ls_item).
      INSERT VALUE #( item        = ls_item-item
                      product     = ls_item-product
                      description = ls_item-description
                      batch       = ls_item-batch
                      quantity    = zabaputil_cl_util_util_context=>conv_number_to_string_short( val = ls_item-quantity zero_as_blank = abap_false )
                      unit        = ls_item-unit ) INTO TABLE result->t_items.
    ENDLOOP.

  ENDMETHOD.

  METHOD file_name.

    result = |Delivery_note_{ condense( delivery ) }.pdf|.

  ENDMETHOD.

  METHOD rows_map.

    LOOP AT deliveries INTO DATA(ls_delivery).
      INSERT VALUE #( id          = |{ sy-tabix }|
                      delivery    = VALUE #( title = ls_delivery-delivery )
                      ship_to     = ls_delivery-ship_to
                      goods_issue = COND string( WHEN ls_delivery-goods_issue IS NOT INITIAL THEN zabaputil_cl_util_util_context=>conv_date_to_string( val = ls_delivery-goods_issue format = `DD.MM.YYYY` ) )
                      status      = VALUE #( text  = COND #( WHEN ls_delivery-signed = abap_false
                                                             THEN `open`
                                                             WHEN ls_delivery-signed_by IS INITIAL
                                                             THEN `signed`
                                                             ELSE |signed by { ls_delivery-signed_by }| )
                                             state = COND #( WHEN ls_delivery-signed = abap_true THEN `Success` ELSE `None` ) ) )
             INTO TABLE result.
    ENDLOOP.

  ENDMETHOD.

ENDCLASS.
