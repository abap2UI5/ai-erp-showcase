"! <p class="shorttext synchronized" lang="en">Invoice verification - the app</p>
"!
"! Start with: <em>?app_start=zcerp_cl_mm_iv_app</em>
"! (with <em>&source=demo</em> for the purchasing data of the mock, without a
"! system)
"!
"! The incoming invoices of a period, each item held against its order item
"! and the goods received for it - the three-way match: more invoiced than
"! received is an error, a price above the order price a warning. A click
"! opens an invoice with its items and the payment: the amount to pay is
"! what was received at the order price. From the name and IBAN of the
"! vendor, the amount and the reference, z2ui5_cl_cci_payment_qr builds the
"! text of an EPC QR code (payment QR code) and z2ui5_cl_cci_barcode draws it - a
"! banking app scans it for the credit transfer. Wrong input shows its
"! messages and no code.
"!
"! The IBAN and BIC come from the bank account of the vendor
"! (zcerp_if_mm_iv_source=>bank_read) and can be overwritten; a vendor
"! without one gets a hint and the IBAN is typed. The invoice is not posted
"! or blocked here - the check shows what to do.
"! The screen and the code are English.
"!
"! The data come from a <em>zcerp_if_mm_iv_source</em>:
"! zcerp_cl_mm_iv_source_live, which reads through business-api. With
"! <em>source=demo</em> business-api answers with its mock
"! (zcerp_cl_99_app, the common entry, in every roundtrip).
CLASS zcerp_cl_mm_iv_app DEFINITION
  INHERITING FROM zcerp_cl_99_app
  PUBLIC
  FINAL
  CREATE PUBLIC.

  PUBLIC SECTION.

    "! The invoices of that many days are shown at the start
    CONSTANTS c_days TYPE i VALUE 90.

    " ONLY bound data here - PUBLIC attributes are serialized every roundtrip
    TYPES:
      BEGIN OF ty_s_invoice,
        invoice     TYPE string,
        year        TYPE string,
        reference   TYPE string,
        posted      TYPE string,
        vendor      TYPE string,
        vendor_name TYPE string,
        items       TYPE i,
        amount      TYPE string,
        payable     TYPE string,
        currency    TYPE string,
        " its state is the worst of the items: Success, Warning or Error
        status      TYPE z2ui5_cl_utk_layo_builder=>ty_s_cell_objstatus,
      END OF ty_s_invoice,
      BEGIN OF ty_s_item,
        order    TYPE string,
        item     TYPE string,
        material TYPE string,
        text     TYPE string,
        unit     TYPE string,
        ordered  TYPE string,
        received TYPE string,
        invoiced TYPE string,
        price    TYPE string,
        " the price the invoice asks per unit
        charged  TYPE string,
        amount   TYPE string,
        payable  TYPE string,
        status   TYPE string,
        state    TYPE string,
      END OF ty_s_item.
    TYPES ty_t_invoice TYPE STANDARD TABLE OF ty_s_invoice WITH EMPTY KEY.
    TYPES ty_t_item TYPE STANDARD TABLE OF ty_s_item WITH EMPTY KEY.

    " the filter
    DATA selection TYPE REF TO z2ui5_cl_utk_var_filter.
    DATA date_from TYPE string.

    DATA t_invoice     TYPE ty_t_invoice.
    DATA invoice_layout TYPE REF TO z2ui5_cl_utk_layo_manager.
    DATA invoice_title TYPE string.

    " the invoice opened
    DATA has_invoice  TYPE abap_bool.
    DATA detail_title TYPE string.
    DATA t_item       TYPE ty_t_item.

    " the payment
    DATA pay_name      TYPE string.
    DATA pay_iban      TYPE string.
    DATA pay_bic       TYPE string.
    DATA pay_amount    TYPE z2ui5_cl_cci_payment_qr=>ty_amount.
    DATA pay_text      TYPE string.
    DATA pay_info      TYPE string.
    DATA payload       TYPE string.
    DATA has_payload   TYPE abap_bool.
    " no code drawn: the messages or the hint instead
    DATA no_payload    TYPE abap_bool VALUE abap_true.
    DATA t_pay_message TYPE z2ui5_cl_cci_payment_qr=>ty_t_message.

    "! The three-way match of an invoice item: more invoiced than received
    "! Error, a price above the order price Warning, else Success
    CLASS-METHODS status_of
      IMPORTING
        line  TYPE zcerp_if_mm_iv_source=>ty_s_line
      EXPORTING
        text  TYPE string
        state TYPE string.

    "! What to pay for an invoice item: invoiced but at most received, at
    "! the order price - and never more than the invoice asks
    CLASS-METHODS payable_of
      IMPORTING
        line          TYPE zcerp_if_mm_iv_source=>ty_s_line
      RETURNING
        VALUE(result) TYPE zcerp_if_mm_iv_source=>ty_amount.

    "! The invoices of the items, with the worst status of their items
    CLASS-METHODS invoices_of
      IMPORTING
        lines         TYPE zcerp_if_mm_iv_source=>ty_t_line
      RETURNING
        VALUE(result) TYPE ty_t_invoice.

    "! The credit transfer of an invoice for the EPC QR code
    CLASS-METHODS transfer_of
      IMPORTING
        name          TYPE string
        iban          TYPE string
        bic           TYPE string
        amount        TYPE z2ui5_cl_cci_payment_qr=>ty_amount
        text          TYPE string
      RETURNING
        VALUE(result) TYPE z2ui5_cl_cci_payment_qr=>ty_s_epc.

    "! An amount or a quantity as the screen shows it: 1.234,50
    CLASS-METHODS number_text
      IMPORTING
        val           TYPE zcerp_if_mm_iv_source=>ty_amount
        decimals      TYPE i DEFAULT 2
      RETURNING
        VALUE(result) TYPE string.

  PROTECTED SECTION.
    METHODS app_main REDEFINITION.
    DATA client      TYPE REF TO z2ui5_if_client.
    " the source, kept over the roundtrips
    DATA source      TYPE REF TO zcerp_if_mm_iv_source.
    " the invoice items read
    DATA mt_line     TYPE zcerp_if_mm_iv_source=>ty_t_line.

    METHODS view_display.
    METHODS on_event.
    METHODS layouts_init.
    METHODS invoices_load.
    METHODS invoice_open
      IMPORTING
        invoice TYPE string
        year    TYPE string.
    METHODS payment_build.
    METHODS source_get
      RETURNING
        VALUE(result) TYPE REF TO zcerp_if_mm_iv_source.

  PRIVATE SECTION.
ENDCLASS.


CLASS zcerp_cl_mm_iv_app IMPLEMENTATION.

  METHOD app_main.

    me->client = client.
    IF client->check_on_init( ).
      selection = z2ui5_cl_utk_var_filter=>factory_by_fields(
          fields = VALUE #( ( name = `VENDOR` label = `Supplier` ) )
          langu  = `E`
          app    = zabaputil_cl_util_util_context=>rtti_get_classname_by_ref( me ) ).
      layouts_init( ).
      DATA(lv_today) = zabaputil_cl_util_util_context=>time_get_date_by_stampl(
                           zabaputil_cl_util_util_context=>time_get_timestampl( ) ).
      date_from = CONV d( lv_today - c_days ).
      invoices_load( ).
      view_display( ).
    ELSEIF client->check_on_navigated( ).
      " back from the dialog of a select-option or a popup - the layout
      " popup of the invoices among them
      IF selection->main( client ) = abap_false.
        z2ui5_cl_utk_layo_pop=>take_over( client = client layout = invoice_layout ).
      ENDIF.
      view_display( ).
    ELSEIF client->check_on_event( ).
      " the events of the select-options first
      IF selection->main( client ) = abap_false.
        on_event( ).
      ENDIF.
    ENDIF.

  ENDMETHOD.

  METHOD layouts_init.

    invoice_layout = z2ui5_cl_utk_layo_manager=>factory(
        data     = REF #( t_invoice )
        control  = z2ui5_cl_utk_layo_manager=>m_table
        handle01 = zabaputil_cl_util_util_context=>rtti_get_classname_by_ref( me )
        handle02 = `INVOICES`
        t_column = VALUE #( ( fname = `INVOICE`     text = `Invoice` )
                            ( fname = `YEAR`        text = `Year` )
                            ( fname = `REFERENCE`   text = `Reference` )
                            ( fname = `POSTED`      text = `Posted` )
                            ( fname = `VENDOR`      text = `Supplier` )
                            ( fname = `VENDOR_NAME` text = `Name` )
                            ( fname = `ITEMS`       text = `Items` halign = `End` )
                            ( fname = `AMOUNT`      text = `Invoiced` halign = `End` )
                            ( fname = `PAYABLE`     text = `To pay` halign = `End` )
                            ( fname = `CURRENCY`    text = `Currency` )
                            ( fname = `STATUS`      text = `Check` ) ) ).

  ENDMETHOD.

  METHOD on_event.

    CASE client->get_event( ).
      WHEN `SEARCH`.
        invoices_load( ).
      WHEN `ROW_SELECT`.
        " an invoice of the list: its number and year
        invoice_open( invoice = client->get_event_arg( )
                      year    = client->get_event_arg( 2 ) ).
      WHEN `QR`.
        payment_build( ).
      WHEN OTHERS.
        " the settings and the column sort of the invoices
        z2ui5_cl_utk_layo_pop=>on_event_layout( client = client
                                                layout = invoice_layout
                                                data   = REF #( t_invoice ) ).
        RETURN.
    ENDCASE.
    view_display( ).

  ENDMETHOD.

  METHOD invoices_load.

    CLEAR: t_invoice, t_item, has_invoice, payload, has_payload, t_pay_message.
    strip->clear( ).
    no_payload = abap_true.
    source_get( )->invoices_read( EXPORTING vendor    = selection->range( name  = `VENDOR`
                                                                          upper = abap_true )
                                            date_from = CONV d( date_from )
                                  IMPORTING invoices  = mt_line
                                            messages  = DATA(lt_message) ).
    IF lt_message IS NOT INITIAL.
      strip->set_texts( val  = lt_message
                        type = `Error` ).
      RETURN.
    ENDIF.
    t_invoice = invoices_of( mt_line ).
    DATA(lv_open) = 0.
    LOOP AT t_invoice TRANSPORTING NO FIELDS WHERE status-state <> `Success`.
      lv_open = lv_open + 1.
    ENDLOOP.
    invoice_title = |Invoices ({ lines( t_invoice ) }, { lv_open } of them with variance)|.

  ENDMETHOD.

  METHOD invoice_open.

    DATA lv_payable TYPE zcerp_if_mm_iv_source=>ty_amount.

    CLEAR: t_item, payload, has_payload, t_pay_message.
    strip->clear( ).
    no_payload = abap_true.
    DATA(ls_invoice) = VALUE #( t_invoice[ invoice = invoice year = year ] OPTIONAL ).
    IF ls_invoice IS INITIAL.
      has_invoice = abap_false.
      strip->set( val  = |Invoice { invoice } not found|
                  type = `Error` ).
      RETURN.
    ENDIF.

    LOOP AT mt_line INTO DATA(ls_line) WHERE invoice = invoice AND year = year.
      status_of( EXPORTING line  = ls_line
                 IMPORTING text  = DATA(lv_status)
                           state = DATA(lv_state) ).
      DATA(lv_line_payable) = payable_of( ls_line ).
      lv_payable = lv_payable + lv_line_payable.
      INSERT VALUE #( order    = ls_line-order
                      item     = ls_line-item
                      material = ls_line-material
                      text     = ls_line-text
                      unit     = ls_line-unit
                      ordered  = number_text( val      = CONV #( ls_line-ordered )
                                              decimals = 0 )
                      received = number_text( val      = CONV #( ls_line-received )
                                              decimals = 0 )
                      invoiced = number_text( val      = CONV #( ls_line-invoiced )
                                              decimals = 0 )
                      price    = number_text( ls_line-price )
                      charged  = COND #( WHEN ls_line-invoiced <> 0
                                         THEN number_text( CONV #( ls_line-amount / ls_line-invoiced ) ) )
                      amount   = number_text( ls_line-amount )
                      payable  = number_text( lv_line_payable )
                      status   = lv_status
                      state    = lv_state ) INTO TABLE t_item.
    ENDLOOP.

    has_invoice  = abap_true.
    detail_title = |Invoice { ls_invoice-invoice } / { ls_invoice-year } - { ls_invoice-reference }|.
    pay_name     = ls_invoice-vendor_name.
    source_get( )->bank_read( EXPORTING vendor   = ls_invoice-vendor
                              IMPORTING bank     = DATA(ls_bank)
                                        messages = DATA(lt_message) ).
    pay_iban = ls_bank-iban.
    pay_bic  = ls_bank-bic.
    IF ls_bank-holder IS NOT INITIAL.
      pay_name = ls_bank-holder.
    ENDIF.
    IF lt_message IS NOT INITIAL.
      strip->set_texts( val  = lt_message
                        type = `Warning` ).
    ELSEIF ls_bank IS INITIAL.
      strip->set( val  = |No bank details are stored for supplier { ls_invoice-vendor } - please enter the IBAN.|
                  type = `Warning` ).
    ENDIF.
    pay_amount   = lv_payable.
    pay_text     = |Invoice { ls_invoice-reference } of { ls_invoice-posted }|.
    pay_info     = |Invoiced { ls_invoice-amount } { ls_invoice-currency }, to pay { ls_invoice-payable } {
                   ls_invoice-currency }|.

  ENDMETHOD.

  METHOD payment_build.

    CLEAR: payload, has_payload, t_pay_message.
    DATA(ls_result) = z2ui5_cl_cci_payment_qr=>epc_payload( transfer_of( name   = pay_name
                                                                          iban   = pay_iban
                                                                          bic    = pay_bic
                                                                          amount = pay_amount
                                                                          text   = pay_text ) ).
    t_pay_message = ls_result-messages.
    payload       = ls_result-payload.
    has_payload   = xsdbool( payload IS NOT INITIAL ).
    no_payload    = xsdbool( has_payload = abap_false ).

  ENDMETHOD.

  METHOD status_of.

    DATA lv_expected TYPE zcerp_if_mm_iv_source=>ty_amount.

    lv_expected = line-invoiced * line-price.
    IF line-invoiced > line-received.
      text  = `Quantity above goods receipt`.
      state = `Error`.
    ELSEIF line-amount > lv_expected.
      text  = `Price above order price`.
      state = `Warning`.
    ELSE.
      text  = `Checked`.
      state = `Success`.
    ENDIF.

  ENDMETHOD.

  METHOD payable_of.

    DATA(lv_quantity) = nmin( val1 = line-invoiced
                              val2 = line-received ).
    IF lv_quantity <= 0.
      RETURN.
    ENDIF.
    result = lv_quantity * line-price.
    IF result > line-amount.
      result = line-amount.
    ENDIF.

  ENDMETHOD.

  METHOD invoices_of.

    DATA lv_amount  TYPE zcerp_if_mm_iv_source=>ty_amount.
    DATA lv_payable TYPE zcerp_if_mm_iv_source=>ty_amount.

    LOOP AT lines INTO DATA(ls_first) GROUP BY ( invoice = ls_first-invoice
                                                 year    = ls_first-year ) INTO DATA(lt_group).
      " the work area is not filled per group: the header from its first item
      DATA(ls_invoice) = VALUE ty_s_invoice( status = VALUE #( text  = `Checked`
                                                               state = `Success` ) ).
      CLEAR: lv_amount, lv_payable.
      LOOP AT GROUP lt_group INTO DATA(ls_line).
        IF ls_invoice-items = 0.
          ls_invoice-invoice     = ls_line-invoice.
          ls_invoice-year        = ls_line-year.
          ls_invoice-reference   = ls_line-reference.
          ls_invoice-posted      = zabaputil_cl_util_util_context=>conv_date_to_string( val    = ls_line-posted
                                                                                         format = `DD.MM.YYYY` ).
          ls_invoice-vendor      = ls_line-vendor.
          ls_invoice-vendor_name = ls_line-vendor_name.
          ls_invoice-currency    = ls_line-currency.
        ENDIF.
        ls_invoice-items = ls_invoice-items + 1.
        lv_amount  = lv_amount + ls_line-amount.
        lv_payable = lv_payable + payable_of( ls_line ).
        status_of( EXPORTING line  = ls_line
                   IMPORTING text  = DATA(lv_status)
                             state = DATA(lv_state) ).
        IF lv_state = `Error` OR ( lv_state = `Warning` AND ls_invoice-status-state = `Success` ).
          ls_invoice-status-text  = lv_status.
          ls_invoice-status-state = lv_state.
        ENDIF.
      ENDLOOP.
      ls_invoice-amount  = number_text( lv_amount ).
      ls_invoice-payable = number_text( lv_payable ).
      INSERT ls_invoice INTO TABLE result.
    ENDLOOP.

  ENDMETHOD.

  METHOD transfer_of.

    result = VALUE #( name   = name
                      iban   = z2ui5_cl_cci_payment_qr=>iban_normalize( iban )
                      bic    = to_upper( replace( val  = bic
                                                  sub  = ` `
                                                  with = ``
                                                  occ  = 0 ) )
                      amount = amount
                      text   = text ).

  ENDMETHOD.

  METHOD number_text.

    result = zabaputil_cl_util_util_context=>conv_number_to_string( val           = val
                                                                    decimals      = decimals
                                                                    sep_thousands = '.'
                                                                    sep_decimal   = ',' ).

  ENDMETHOD.

  METHOD source_get.

    IF source IS NOT BOUND.
      source = NEW zcerp_cl_mm_iv_source_live( ).
    ENDIF.
    result = source.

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

    DATA(box) = zcerp_cl_99_showcase=>workspace( page = page app = `ZCERP_CL_MM_IV_APP`
        title = `Invoice verification` ).

    selection->set_output( client = client
                           view   = box ).

    box->ele( `HBox`
        )->a( n = `alignItems` v = `End`
        )->a( n = `wrap`       v = `Wrap`
        )->ele( `VBox`
            )->a( n = `class` v = `sapUiSmallMarginEnd`
            )->tag( `Label`
                )->a( n = `text`     v = `Posted from`
                )->a( n = `labelFor` v = `date_from`
            )->tag( `DatePicker`
                )->a( n = `id`            v = `date_from`
                )->a( n = `value`         v = client->_bind( date_from )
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

    " a press on a row opens the invoice - its number and year
    z2ui5_cl_utk_layo_builder=>xml_build_table(
        i_data             = REF #( t_invoice )
        i_no_data_text     = `No invoices for this selection`
        i_growingthreshold = `20`
        i_xml              = box->ele( `VBox`
                                 )->a( n = `class` v = `sapUiSmallMarginTop` )
        i_client           = client
        i_layout           = invoice_layout
        i_headertext       = client->_bind( invoice_title )
        i_col_sort         = abap_true
        i_col_type         = `Navigation`
        i_col_bind_to      = `INVOICE`
        i_t_col_bind_to    = VALUE #( ( `YEAR` ) ) ).

    DATA(panel) = box->ele( `Panel`
        )->a( n = `headerText` v = client->_bind( detail_title )
        )->a( n = `visible`    v = client->_bind( has_invoice )
        )->a( n = `class`      v = `sapUiSmallMarginTop` ).

    panel->ele( `Table`
        )->a( n = `items` v = client->_bind( t_item )
        )->ele( `columns`
            )->ele( `Column`
                )->tag( `Text`
                    )->a( n = `text` v = `Purchase order`
            )->end(
            )->ele( `Column`
                )->tag( `Text`
                    )->a( n = `text` v = `Material`
            )->end(
            )->ele( `Column`
                )->a( n = `hAlign` v = `End`
                )->tag( `Text`
                    )->a( n = `text` v = `Ordered`
            )->end(
            )->ele( `Column`
                )->a( n = `hAlign` v = `End`
                )->tag( `Text`
                    )->a( n = `text` v = `Received`
            )->end(
            )->ele( `Column`
                )->a( n = `hAlign` v = `End`
                )->tag( `Text`
                    )->a( n = `text` v = `Invoiced`
            )->end(
            )->ele( `Column`
                )->a( n = `hAlign` v = `End`
                )->tag( `Text`
                    )->a( n = `text` v = `Order price`
            )->end(
            )->ele( `Column`
                )->a( n = `hAlign` v = `End`
                )->tag( `Text`
                    )->a( n = `text` v = `Invoice price`
            )->end(
            )->ele( `Column`
                )->a( n = `hAlign` v = `End`
                )->tag( `Text`
                    )->a( n = `text` v = `To pay`
            )->end(
            )->ele( `Column`
                )->tag( `Text`
                    )->a( n = `text` v = `Check`
            )->end(
        )->end(
        )->ele( `items`
            )->ele( `ColumnListItem`
                )->ele( `cells`
                    )->tag( `ObjectIdentifier`
                        )->a( n = `title` v = `{ORDER}`
                        )->a( n = `text`  v = `Item {ITEM}`
                    )->tag( `ObjectIdentifier`
                        )->a( n = `title` v = `{MATERIAL}`
                        )->a( n = `text`  v = `{TEXT}`
                    )->tag( `Text`
                        )->a( n = `text` v = `{ORDERED} {UNIT}`
                    )->tag( `Text`
                        )->a( n = `text` v = `{RECEIVED} {UNIT}`
                    )->tag( `Text`
                        )->a( n = `text` v = `{INVOICED} {UNIT}`
                    )->tag( `Text`
                        )->a( n = `text` v = `{PRICE}`
                    )->tag( `Text`
                        )->a( n = `text` v = `{CHARGED}`
                    )->tag( `ObjectNumber`
                        )->a( n = `number` v = `{PAYABLE}`
                    )->tag( `ObjectStatus`
                        )->a( n = `text`  v = `{STATUS}`
                        )->a( n = `state` v = `{STATE}` ).

    DATA(pay) = panel->ele( `HBox`
        )->a( n = `wrap`  v = `Wrap`
        )->a( n = `class` v = `sapUiSmallMarginTop` ).

    pay->ele( `VBox`
        )->a( n = `width` v = `28rem`
        )->a( n = `class` v = `sapUiMediumMarginEnd`
        )->tag( `Title`
            )->a( n = `text` v = `Payment by credit transfer`
        )->tag( `Text`
            )->a( n = `text`  v = client->_bind( pay_info )
            )->a( n = `class` v = `sapUiTinyMarginBottom`
        )->tag( `Label`
            )->a( n = `text`     v = `Payee`
            )->a( n = `labelFor` v = `pay_name`
        )->tag( `Input`
            )->a( n = `id`    v = `pay_name`
            )->a( n = `value` v = client->_bind( pay_name )
        )->tag( `Label`
            )->a( n = `text`     v = `IBAN`
            )->a( n = `labelFor` v = `pay_iban`
        )->tag( `Input`
            )->a( n = `id`          v = `pay_iban`
            )->a( n = `value`       v = client->_bind( pay_iban )
            )->a( n = `placeholder` v = `IBAN of the supplier`
        )->tag( `Label`
            )->a( n = `text`     v = `BIC (optional)`
            )->a( n = `labelFor` v = `pay_bic`
        )->tag( `Input`
            )->a( n = `id`    v = `pay_bic`
            )->a( n = `value` v = client->_bind( pay_bic )
        )->tag( `Label`
            )->a( n = `text`     v = `Amount (EUR)`
            )->a( n = `labelFor` v = `pay_amount`
        )->tag( `StepInput`
            )->a( n = `id`                    v = `pay_amount`
            )->a( n = `value`                 v = client->_bind( pay_amount )
            )->a( n = `min`                   v = `0`
            )->a( n = `max`                   v = `999999999.99`
            )->a( n = `displayValuePrecision` v = `2`
        )->tag( `Label`
            )->a( n = `text`     v = `Payment reference`
            )->a( n = `labelFor` v = `pay_text`
        )->tag( `Input`
            )->a( n = `id`    v = `pay_text`
            )->a( n = `value` v = client->_bind( pay_text )
        )->tag( `Button`
            )->a( n = `text`  v = `Create QR code`
            )->a( n = `icon`  v = `sap-icon://money-bills`
            )->a( n = `type`  v = `Emphasized`
            )->a( n = `class` v = `sapUiSmallMarginTop`
            )->a( n = `press` v = client->_event( `QR` ) ).

    DATA(code) = pay->ele( `VBox`
        )->a( n = `width` v = `22rem` ).

    code->tag( `Text`
        )->a( n = `text`    v = `payment QR code - scan with the banking app`
        )->a( n = `visible` v = client->_bind( has_payload )
        )->a( n = `class`   v = `sapUiTinyMarginBottom` ).

    z2ui5_cl_cci_barcode=>render( view    = code
                                  bcid    = z2ui5_cl_cci_payment_qr=>cs_bcid-epc
                                  text    = client->_bind( payload )
                                  options = z2ui5_cl_cci_payment_qr=>c_options
                                  scale   = `4` ).

    code->ele( `List`
        )->a( n = `items`      v = client->_bind( t_pay_message )
        )->a( n = `noDataText` v = `No QR code created yet`
        )->a( n = `visible`    v = client->_bind( no_payload )
        )->tag( `StandardListItem`
            )->a( n = `title`       v = `{TEXT}`
            )->a( n = `description` v = `{FIELD}`
            )->a( n = `icon`        v = `sap-icon://error` ).

    client->view_display( view->stringify( ) ).

  ENDMETHOD.

ENDCLASS.
