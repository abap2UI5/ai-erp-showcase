"! <p class="shorttext synchronized" lang="en">Delivery note and invoice - the app</p>
"!
"! Start with: <em>?app_start=zcerp_cl_sd_prt_app</em>
"! (with <em>&source=demo</em> for the sample deliveries of business-api,
"! without a system, and <em>&delivery=...</em> to open one at once)
"!
"! The papers of a delivery as PDF, on the screen: the deliveries of a
"! period on the left, for the one chosen the delivery note or the invoice
"! on the right - printed with abap-pdf (zcerp_cl_sd_prt_form), shown with
"! z2ui5_cl_cci_doc_preview, with a download. Beside the invoice its EPC QR
"! code (payment QR code) for a banking app - built with z2ui5_cl_cci_payment_qr,
"! drawn with z2ui5_cl_cci_barcode, the same code as on the paper. The
"! invoice is the billing document of the system with its amounts; a
"! delivery with its goods issue is invoiced with "Create invoice", an invoice
"! cancelled with "Cancel invoice" after a confirmation
"! (z2ui5_cl_utk_pop_confirm). A delivery not invoiced yet gets a pro forma
"! invoice without a code. The order board (zcerp_cl_sd_kan_app) calls the
"! app with factory( ).
"! The screen and the code are English.
"!
"! The deliveries come from a <em>zcerp_if_sd_prt_source</em>
"! (zcerp_cl_sd_prt_source_live, through business-api). With
"! <em>source=demo</em> business-api answers with its mock
"! (zcerp_cl_99_app, the common entry, in every roundtrip).
CLASS zcerp_cl_sd_prt_app DEFINITION
  INHERITING FROM zcerp_cl_99_app
  PUBLIC
  FINAL
  CREATE PUBLIC.

  PUBLIC SECTION.

    " ONLY bound data here - PUBLIC attributes are serialized every roundtrip
    TYPES:
      BEGIN OF ty_s_row,
        delivery    TYPE string,
        customer    TYPE string,
        issue_date  TYPE string,
        status      TYPE string,
        state       TYPE string,
        selected    TYPE abap_bool,
      END OF ty_s_row,
      BEGIN OF ty_s_key,
        key  TYPE string,
        text TYPE string,
      END OF ty_s_key.
    TYPES ty_t_row TYPE STANDARD TABLE OF ty_s_row WITH EMPTY KEY.
    TYPES ty_t_key TYPE STANDARD TABLE OF ty_s_key WITH EMPTY KEY.

    DATA days        TYPE string VALUE `30`.
    DATA t_days      TYPE ty_t_key.
    DATA t_delivery  TYPE ty_t_row.

    " the delivery chosen and the paper shown: NOTE or INVOICE
    DATA delivery    TYPE string.
    DATA kind        TYPE string VALUE `NOTE`.
    DATA has_doc     TYPE abap_bool.
    DATA doc_title   TYPE string.
    " the PDF as a data URL and its file name
    DATA pdf         TYPE string.
    DATA file        TYPE string.
    " the payment QR code of the invoice
    DATA has_qr      TYPE abap_bool.
    DATA qr_payload  TYPE string.
    DATA qr_bcid     TYPE string.
    DATA qr_amount   TYPE string.
    " what the shown delivery allows
    DATA can_invoice TYPE abap_bool.
    DATA can_cancel  TYPE abap_bool.

    "! The app for one delivery - what another app calls
    "! @parameter source_kind | the start parameter source of the caller
    CLASS-METHODS factory
      IMPORTING
        delivery      TYPE string
        source_kind   TYPE string OPTIONAL
      RETURNING
        VALUE(result) TYPE REF TO zcerp_cl_sd_prt_app.

    "! The rows of the list: the status in words
    CLASS-METHODS rows_of
      IMPORTING
        deliveries    TYPE zcerp_if_sd_prt_source=>ty_t_delivery
      RETURNING
        VALUE(result) TYPE ty_t_row.

  PROTECTED SECTION.
    METHODS app_main REDEFINITION.
    "! Called from the kanban board, it goes on with the board's data - also
    "! on the system, where the caller hands over no source
    METHODS begins_anew REDEFINITION.
    " the invoice of the shown delivery - what "Cancel invoice" cancels
    DATA invoice     TYPE string.
    DATA client      TYPE REF TO z2ui5_if_client.
    DATA source      TYPE REF TO zcerp_if_sd_prt_source.
    " called by another app: its sample data stay as they are
    DATA mv_called   TYPE abap_bool.

    METHODS view_display.
    METHODS on_event.
    METHODS list_load.
    METHODS document_print.
    METHODS invoice_create.
    METHODS invoice_cancel.
    METHODS source_get
      RETURNING
        VALUE(result) TYPE REF TO zcerp_if_sd_prt_source.

  PRIVATE SECTION.
ENDCLASS.


CLASS zcerp_cl_sd_prt_app IMPLEMENTATION.

  METHOD factory.

    result = NEW #( ).
    result->delivery    = delivery.
    result->source_kind = to_lower( source_kind ).
    result->mv_called   = abap_true.

  ENDMETHOD.

  METHOD begins_anew.

    result = xsdbool( on_its_own = abap_true AND mv_called = abap_false ).

  ENDMETHOD.

  METHOD app_main.

    me->client = client.

    IF client->check_on_init( ).
      IF mv_called = abap_false.
        delivery = client->get_start_param( `delivery` ).
      ENDIF.
      t_days = VALUE #( ( key = `7`   text = `Last 7 days` )
                        ( key = `30`  text = `Last 30 days` )
                        ( key = `90`  text = `Last 90 days` ) ).
      list_load( ).
      IF delivery IS INITIAL AND t_delivery IS NOT INITIAL.
        " the newest one that is invoiced, else the newest one
        delivery = VALUE #( t_delivery[ status = `invoiced` ]-delivery DEFAULT t_delivery[ 1 ]-delivery ).
        kind = zcerp_cl_sd_prt_form=>cs_kind-invoice.
      ENDIF.
      IF delivery IS NOT INITIAL.
        document_print( ).
      ENDIF.
      view_display( ).
    ELSEIF client->check_on_event( z2ui5_cl_utk_pop_confirm=>cs_event-confirmed ).
      invoice_cancel( ).
      view_display( ).
    ELSEIF client->check_on_navigated( ).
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
            )->a( n = `class` v = `erpPage erpWork` ).
    zcerp_cl_99_showcase=>toolbar( page = page title = `AI ERP Showcase` icon = `sap-icon://factory`
        back = COND #( WHEN client->check_app_prev_stack( ) = abap_true THEN client->_event_nav_app_leave( ) ) ).

    DATA(box) = zcerp_cl_99_showcase=>workspace( page = page app = `ZCERP_CL_SD_PRT_APP`
        title = `Delivery note and invoice` ).

    strip->set_output( client = client
                       view   = box ).

    DATA(flex) = box->ele( `HBox`
        )->a( n = `wrap` v = `Wrap` ).

    DATA(left) = flex->ele( `VBox`
        )->a( n = `width` v = `22rem`
        )->a( n = `class` v = `sapUiSmallMarginEnd` ).

    left->ele( `HBox`
        )->a( n = `alignItems` v = `Center`

        )->ele( `Select`
            )->a( n = `selectedKey` v = client->_bind( days )
            )->a( n = `items`       v = client->_bind( t_days )
            )->a( n = `width`       v = `12rem`
            )->a( n = `change`      v = client->_event( `REFRESH` )
            )->tag( n = `Item` ns = `core`
                )->a( n = `key`  v = `{KEY}`
                )->a( n = `text` v = `{TEXT}`
        )->end(
        )->tag( `Button`
            )->a( n = `icon`    v = `sap-icon://refresh`
            )->a( n = `tooltip` v = `Refresh`
            )->a( n = `press`   v = client->_event( `REFRESH` )
            )->a( n = `class`   v = `sapUiTinyMarginBegin` ).

    left->ele( `List`
        )->a( n = `items`      v = client->_bind( t_delivery )
        )->a( n = `headerText` v = `Deliveries`
        )->a( n = `noDataText` v = `No delivery in the period`
        )->a( n = `growing`    v = `true`

        )->ele( `ObjectListItem`
            )->a( n = `title`    v = `Delivery {DELIVERY}`
            )->a( n = `number`   v = `{ISSUE_DATE}`
            )->a( n = `type`     v = `Active`
            )->a( n = `selected` v = `{SELECTED}`
            )->a( n = `press`    v = client->_event( val = `SELECT`
                                                     arg = `${DELIVERY}` )
            )->ele( `attributes`
                )->tag( `ObjectAttribute`
                    )->a( n = `text` v = `{CUSTOMER}`
            )->end(
            )->ele( `firstStatus`
                )->tag( `ObjectStatus`
                    )->a( n = `text`  v = `{STATUS}`
                    )->a( n = `state` v = `{STATE}` ).

    DATA(right) = flex->ele( `VBox`
        )->a( n = `width`   v = `50rem`
        )->a( n = `visible` v = client->_bind( has_doc ) ).

    right->ele( `HBox`
        )->a( n = `alignItems`     v = `Center`
        )->a( n = `justifyContent` v = `SpaceBetween`

        )->tag( `Title`
            )->a( n = `text`  v = client->_bind( doc_title )
            )->a( n = `level` v = `H2`
        )->tag( `Button`
            )->a( n = `text`    v = `Create invoice`
            )->a( n = `icon`    v = `sap-icon://receipt`
            )->a( n = `type`    v = `Emphasized`
            )->a( n = `visible` v = client->_bind( can_invoice )
            )->a( n = `press`   v = client->_event( `INVOICE` )
        )->tag( `Button`
            )->a( n = `text`    v = `Cancel invoice`
            )->a( n = `icon`    v = `sap-icon://undo`
            )->a( n = `visible` v = client->_bind( can_cancel )
            )->a( n = `press`   v = client->_event( `CANCEL` )
        )->ele( `SegmentedButton`
            )->a( n = `width`            v = `16rem`
            )->a( n = `selectedKey`      v = client->_bind( kind )
            )->a( n = `selectionChange`  v = client->_event( `KIND` )
            )->ele( `items`
                )->tag( `SegmentedButtonItem`
                    )->a( n = `key`  v = zcerp_cl_sd_prt_form=>cs_kind-note
                    )->a( n = `text` v = `Delivery note`
                    )->a( n = `icon` v = `sap-icon://shipping-status`
                )->tag( `SegmentedButtonItem`
                    )->a( n = `key`  v = zcerp_cl_sd_prt_form=>cs_kind-invoice
                    )->a( n = `text` v = `Invoice`
                    )->a( n = `icon` v = `sap-icon://monitor-payments` ).

    DATA(docs) = right->ele( `HBox`
        )->a( n = `class` v = `sapUiSmallMarginTop` ).

    DATA(preview) = docs->ele( `VBox`
        )->a( n = `width` v = `36rem` ).
    z2ui5_cl_cci_doc_preview=>render( view       = preview
                                      value      = client->_bind( pdf )
                                      filename   = client->_bind( file )
                                      mimetype   = z2ui5_cl_cci_doc_preview=>cs_mime-pdf
                                      nodatatext = `No delivery chosen`
                                      height     = `640px` ).

    DATA(qr) = docs->ele( `Panel`
        )->a( n = `headerText` v = `payment QR code`
        )->a( n = `width`      v = `13rem`
        )->a( n = `visible`    v = client->_bind( has_qr )
        )->a( n = `class`      v = `sapUiSmallMarginBegin`
        )->ele( `VBox`
            )->a( n = `alignItems` v = `Center` ).

    qr->tag( `ObjectNumber`
        )->a( n = `number`     v = client->_bind( qr_amount )
        )->a( n = `unit`       v = `EUR`
        )->a( n = `emphasized` v = `true`
        )->a( n = `class`      v = `sapUiSmallMarginBottom` ).
    z2ui5_cl_cci_barcode=>render( view    = qr
                                  bcid    = client->_bind( qr_bcid )
                                  text    = client->_bind( qr_payload )
                                  options = z2ui5_cl_cci_payment_qr=>c_options
                                  scale   = `3` ).
    qr->tag( `Text`
        )->a( n = `text`  v = `Scan with the banking app: recipient, IBAN, amount and reference are filled in.`
        )->a( n = `class` v = `sapUiSmallMarginTop` ).

    client->view_display( view->stringify( ) ).

  ENDMETHOD.

  METHOD on_event.

    CASE client->get_event( ).
      WHEN `REFRESH`.
        list_load( ).
      WHEN `SELECT`.
        delivery = client->get_event_arg( ).
        document_print( ).
      WHEN `KIND`.
        document_print( ).
      WHEN `INVOICE`.
        invoice_create( ).
      WHEN `CANCEL`.
        client->nav_app_call( z2ui5_cl_utk_pop_confirm=>factory(
                                  i_question_text       = |Cancel invoice { invoice }? The delivery can be invoiced again afterwards.|
                                  i_title               = `Confirm`
                                  i_button_text_confirm = `Cancel invoice`
                                  i_button_text_cancel  = `Cancel` ) ).
        RETURN.
    ENDCASE.

  ENDMETHOD.

  METHOD source_get.

    IF source IS NOT BOUND.
      source = NEW zcerp_cl_sd_prt_source_live( ).
    ENDIF.
    result = source.

  ENDMETHOD.

  METHOD list_load.

    DATA(lv_today) = zabaputil_cl_util_util_context=>time_get_utc_now( )-date.

    TRY.
        source_get( )->deliveries_read( EXPORTING date_from  = CONV d( lv_today - CONV i( days ) )
                                                  date_to    = CONV d( lv_today + 7 )
                                        IMPORTING deliveries = DATA(lt_delivery)
                                                  messages   = DATA(lt_message) ).
      CATCH cx_root INTO DATA(lx_error).
        lt_message = VALUE #( ( lx_error->get_text( ) ) ).
    ENDTRY.
    IF lt_message IS NOT INITIAL.
      strip->set_texts( val  = lt_message
                        type = `Error` ).
    ENDIF.
    t_delivery = rows_of( lt_delivery ).
    LOOP AT t_delivery ASSIGNING FIELD-SYMBOL(<ls_row>).
      <ls_row>-selected = xsdbool( <ls_row>-delivery = delivery ).
    ENDLOOP.

  ENDMETHOD.

  METHOD document_print.

    CLEAR: pdf, file, has_doc, doc_title, has_qr, qr_payload, qr_bcid, qr_amount, can_invoice, can_cancel, invoice.
    strip->clear( ).
    delivery = condense( delivery ).
    LOOP AT t_delivery ASSIGNING FIELD-SYMBOL(<ls_row>).
      <ls_row>-selected = xsdbool( <ls_row>-delivery = delivery ).
    ENDLOOP.

    TRY.
        source_get( )->delivery_read( EXPORTING delivery = delivery
                                      IMPORTING header   = DATA(ls_header)
                                                items    = DATA(lt_item)
                                                messages = DATA(lt_message) ).
        IF ls_header IS INITIAL.
          strip->set_texts( val  = lt_message
                            type = `Error` ).
          RETURN.
        ENDIF.
        IF lt_message IS NOT INITIAL.
          strip->set_texts( val  = lt_message
                            type = `Warning` ).
        ENDIF.

        DATA(lo_form) = zcerp_cl_sd_prt_form=>create( kind   = kind
                                                      header = ls_header
                                                      items  = lt_item
                                                      today  = zabaputil_cl_util_util_context=>time_get_utc_now( )-date ).
        DATA(lv_pdf) = zabapdoc_cl_adoc_pdf_form=>print( lo_form ).
      CATCH cx_root INTO DATA(lx_error).
        strip->set( val  = lx_error->get_text( )
                    type = `Error` ).
        RETURN.
    ENDTRY.

    pdf       = |data:application/pdf;base64,{ zabaputil_cl_util_util_context=>conv_encode_x_base64( lv_pdf ) }|.
    file      = zcerp_cl_sd_prt_form=>file_name( kind   = kind
                                                 number = lo_form->number ).
    doc_title = |{ lo_form->title } { lo_form->number } - { ls_header-sold_to-name }|.
    has_doc   = abap_true.
    invoice   = ls_header-invoice.
    IF kind = zcerp_cl_sd_prt_form=>cs_kind-invoice.
      can_invoice = xsdbool( ls_header-invoice IS INITIAL AND ls_header-goods_issue = abap_true ).
      can_cancel  = xsdbool( ls_header-invoice IS NOT INITIAL ).
    ENDIF.

    IF kind = zcerp_cl_sd_prt_form=>cs_kind-invoice.
      IF lo_form->payload IS NOT INITIAL.
        has_qr     = abap_true.
        qr_payload = lo_form->payload.
        qr_bcid    = z2ui5_cl_cci_payment_qr=>cs_bcid-epc.
        qr_amount  = zcerp_cl_sd_pipe=>amount_text( CONV #( lo_form->amount ) ).
      ELSEIF lo_form->messages IS NOT INITIAL.
        strip->set( val  = |No payment QR code: { concat_lines_of( table = VALUE string_table( FOR m IN lo_form->messages ( |{ m-field }: { m-text }| ) )
                                                              sep   = `; ` ) }|
                    type = `Warning` ).
      ELSEIF ls_header-invoice IS INITIAL AND ls_header-goods_issue = abap_true.
        strip->set( |Delivery { delivery } is not invoiced yet - the pro forma invoice has no payment QR code. | &&
                    |"Create invoice" creates the invoice.| ).
      ELSEIF ls_header-invoice IS INITIAL.
        strip->set( |Delivery { delivery } has no goods issue yet - the pro forma invoice has no payment QR code.| ).
      ENDIF.
    ENDIF.

  ENDMETHOD.

  METHOD invoice_create.

    TRY.
        source_get( )->invoice_create( EXPORTING delivery = delivery
                                       IMPORTING invoice  = DATA(lv_invoice)
                                                 messages = DATA(lt_message)
                                                 error    = DATA(lv_error) ).
      CATCH cx_root INTO DATA(lx_error).
        lv_error   = abap_true.
        lt_message = VALUE #( ( lx_error->get_text( ) ) ).
    ENDTRY.
    IF lv_error = abap_true.
      strip->set( val  = |Delivery { delivery }: { concat_lines_of( table = lt_message
                                                                     sep   = ` ` ) }|
                  type = `Error` ).
      RETURN.
    ENDIF.
    list_load( ).
    document_print( ).
    strip->set( val  = |Invoice { lv_invoice } for delivery { delivery } created.|
                type = `Success` ).

  ENDMETHOD.

  METHOD invoice_cancel.

    DATA(lv_invoice) = invoice.
    TRY.
        source_get( )->invoice_cancel( EXPORTING invoice      = lv_invoice
                                       IMPORTING cancellation = DATA(lv_cancel)
                                                 messages     = DATA(lt_message)
                                                 error        = DATA(lv_error) ).
      CATCH cx_root INTO DATA(lx_error).
        lv_error   = abap_true.
        lt_message = VALUE #( ( lx_error->get_text( ) ) ).
    ENDTRY.
    IF lv_error = abap_true.
      strip->set( val  = |Invoice { lv_invoice }: { concat_lines_of( table = lt_message
                                                                      sep   = ` ` ) }|
                  type = `Error` ).
      RETURN.
    ENDIF.
    list_load( ).
    document_print( ).
    strip->set( val  = |Invoice { lv_invoice } cancelled with { lv_cancel } - the delivery is open for billing again.|
                type = `Success` ).

  ENDMETHOD.

  METHOD rows_of.

    LOOP AT deliveries INTO DATA(ls_delivery).
      INSERT VALUE #( delivery   = ls_delivery-delivery
                      customer   = ls_delivery-customer_name
                      issue_date = COND #( WHEN ls_delivery-issue_date IS NOT INITIAL
                                           THEN zabaputil_cl_util_util_context=>conv_date_to_string( val    = ls_delivery-issue_date
                                                                                                     format = `DD.MM.YYYY` ) )
                      status     = COND #( WHEN ls_delivery-invoice IS NOT INITIAL THEN `invoiced`
                                           WHEN ls_delivery-goods_issue = abap_true THEN `goods issue posted`
                                           ELSE `open` )
                      state      = COND #( WHEN ls_delivery-invoice IS NOT INITIAL THEN `Success`
                                           WHEN ls_delivery-goods_issue = abap_true THEN `Information`
                                           ELSE `None` ) ) INTO TABLE result.
    ENDLOOP.

  ENDMETHOD.

ENDCLASS.
