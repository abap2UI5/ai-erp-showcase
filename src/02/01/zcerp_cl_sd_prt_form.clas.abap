"! <p class="shorttext synchronized" lang="en">Delivery note and invoice - the forms</p>
"!
"! The delivery note and the invoice of a delivery as abap-pdf forms: the
"! PUBLIC attributes are what they print, get( ) is the layout of the kind.
"! create( ) fills them from what zcerp_if_sd_prt_source reads:
"!
"!   DATA(lo_form) = zcerp_cl_sd_prt_form=>create( kind   = zcerp_cl_sd_prt_form=>cs_kind-invoice
"!                                                 header = ls_header
"!                                                 items  = lt_item
"!                                                 today  = lv_today ).
"!   DATA(lv_pdf) = zabapdoc_cl_adoc_pdf_form=>print( lo_form ).
"!
"! The invoice of a billing document prints its amounts: the net value of
"! each item, net amount and VAT of the billing document. A delivery not
"! invoiced yet gets a pro forma invoice that prices the delivered
"! quantities with the net prices of the order items and adds the VAT of
"! the issuer. The invoice prints the EPC QR code
"! (payment QR code) of the transfer - payload from z2ui5_cl_cci_payment_qr, the
"! remittance an ISO 11649 creditor reference of the invoice number; the
"! pro forma invoice has no code.
CLASS zcerp_cl_sd_prt_form DEFINITION
  PUBLIC
  FINAL
  CREATE PUBLIC.

  PUBLIC SECTION.
    INTERFACES zabapdoc_if_adoc_pdf_data.

    CONSTANTS:
      BEGIN OF cs_kind,
        note    TYPE string VALUE `NOTE`,
        invoice TYPE string VALUE `INVOICE`,
      END OF cs_kind.

    TYPES:
      BEGIN OF ty_s_item,
        item        TYPE string,
        material    TYPE string,
        description TYPE string,
        batch       TYPE string,
        quantity    TYPE string,
        unit        TYPE string,
        price       TYPE string,
        value       TYPE string,
      END OF ty_s_item.
    TYPES ty_t_item TYPE STANDARD TABLE OF ty_s_item WITH EMPTY KEY.

    " what is PUBLIC is what the form can print
    DATA kind        TYPE string.
    DATA title       TYPE string.
    DATA number      TYPE string.
    DATA doc_date    TYPE string.
    DATA delivery    TYPE string.
    DATA sales_order TYPE string.
    DATA reference   TYPE string.
    DATA customer    TYPE string.
    " the address of the recipient, a line each
    DATA address     TYPE string.
    DATA ship_to     TYPE string.
    " the sender above the address window
    DATA sender      TYPE string.
    " name, address, VAT number and bank of the issuer, at the bottom
    DATA issuer      TYPE string.
    DATA goods_issue TYPE string.
    DATA weight      TYPE string.
    DATA t_items     TYPE ty_t_item.
    DATA net         TYPE string.
    DATA tax         TYPE string.
    DATA gross       TYPE string.
    DATA payment     TYPE string.
    " the text of the EPC QR code - empty: none printed
    DATA payload     TYPE string.

    " not printed: the amount to pay, for the code on the screen
    DATA amount      TYPE z2ui5_cl_cci_payment_qr=>ty_amount READ-ONLY.
    DATA messages    TYPE z2ui5_cl_cci_payment_qr=>ty_t_message READ-ONLY.

    "! The form of a kind for a delivery
    "! @parameter today | the date of a pro forma invoice and of the note
    CLASS-METHODS create
      IMPORTING
        kind          TYPE string
        header        TYPE zcerp_if_sd_prt_source=>ty_s_header
        items         TYPE zcerp_if_sd_prt_source=>ty_t_item
        today         TYPE d
      RETURNING
        VALUE(result) TYPE REF TO zcerp_cl_sd_prt_form.

    "! The layout of a kind as a structure - what get( ) writes as text
    CLASS-METHODS layout
      IMPORTING
        kind          TYPE string
      RETURNING
        VALUE(result) TYPE zabapdoc_cl_adoc_pdf_form=>ty_s_form.

    "! The VAT of a net amount, rounded to the cent
    CLASS-METHODS tax_of
      IMPORTING
        net           TYPE zcerp_if_sd_prt_source=>ty_amount
        rate          TYPE i
      RETURNING
        VALUE(result) TYPE zcerp_if_sd_prt_source=>ty_amount.

    "! The name of the PDF file
    CLASS-METHODS file_name
      IMPORTING
        kind          TYPE string
        number        TYPE string
      RETURNING
        VALUE(result) TYPE string.

  PROTECTED SECTION.
  PRIVATE SECTION.
    CLASS-METHODS money
      IMPORTING
        val           TYPE zcerp_if_sd_prt_source=>ty_amount
      RETURNING
        VALUE(result) TYPE string.

    CLASS-METHODS date_text
      IMPORTING
        val           TYPE d
      RETURNING
        VALUE(result) TYPE string.

    CLASS-METHODS address_text
      IMPORTING
        val           TYPE zcerp_if_sd_prt_source=>ty_s_address
      RETURNING
        VALUE(result) TYPE string.
ENDCLASS.


CLASS zcerp_cl_sd_prt_form IMPLEMENTATION.

  METHOD zabapdoc_if_adoc_pdf_data~get.

    result = zabapdoc_cl_adoc_pdf_form=>stringify( layout( kind ) ).

  ENDMETHOD.

  METHOD create.

    DATA lv_net TYPE zcerp_if_sd_prt_source=>ty_amount.

    result = NEW #( ).
    result->kind        = kind.
    result->delivery    = header-delivery.
    result->sales_order = header-sales_order.
    result->reference   = COND #( WHEN header-reference IS NOT INITIAL THEN header-reference ELSE `-` ).
    result->customer    = header-sold_to-partner.
    result->address     = address_text( header-sold_to ).
    result->ship_to     = address_text( header-ship_to ).
    result->sender      = |{ header-issuer-name } · { header-issuer-street } · { header-issuer-zip } { header-issuer-city }|.
    result->issuer      = |{ header-issuer-name }, { header-issuer-street }, { header-issuer-zip } { header-issuer-city }| &&
                          |\nVAT ID { header-issuer-vat_id } · IBAN { header-issuer-iban } · BIC { header-issuer-bic }|.
    result->goods_issue = COND #( WHEN header-goods_issue = abap_true
                                  THEN date_text( header-issue_date )
                                  ELSE |planned { date_text( header-issue_date ) }| ).
    result->weight      = |{ zabaputil_cl_util_util_context=>conv_number_to_string_short( header-gross_weight ) } { header-weight_unit }|.

    LOOP AT items INTO DATA(ls_item).
      INSERT VALUE #( item        = ls_item-item
                      material    = ls_item-material
                      description = ls_item-description
                      batch       = ls_item-batch
                      quantity    = zabaputil_cl_util_util_context=>conv_number_to_string_short( ls_item-quantity )
                      unit        = ls_item-unit
                      price       = money( ls_item-price )
                      value       = money( ls_item-net_value ) ) INTO TABLE result->t_items.
      lv_net = lv_net + ls_item-net_value.
    ENDLOOP.

    IF kind = cs_kind-note.
      result->title    = `Delivery note`.
      result->number   = header-delivery.
      result->doc_date = date_text( COND #( WHEN header-created_on IS NOT INITIAL THEN header-created_on ELSE today ) ).
      RETURN.
    ENDIF.

    DATA(lv_tax) = tax_of( net  = lv_net
                           rate = header-issuer-tax_rate ).
    IF header-billed = abap_true.
      " the amounts of the billing document, as the system priced them
      lv_net = header-net_amount.
      lv_tax = header-tax_amount.
    ENDIF.
    DATA(lv_gross) = CONV zcerp_if_sd_prt_source=>ty_amount( lv_net + lv_tax ).
    DATA(lv_date)  = COND d( WHEN header-invoice_date IS NOT INITIAL THEN header-invoice_date ELSE today ).
    result->amount = lv_gross.
    result->net    = |{ money( lv_net ) } { header-currency }|.
    result->tax    = |{ money( lv_tax ) } { header-currency }|.
    result->gross  = |{ money( lv_gross ) } { header-currency }|.
    result->doc_date = date_text( lv_date ).

    IF header-invoice IS INITIAL.
      result->title   = `Pro forma invoice`.
      result->number  = header-delivery.
      result->payment = `Pro forma invoice for the delivery - not for payment.`.
      RETURN.
    ENDIF.

    result->title   = `Invoice`.
    result->number  = header-invoice.
    result->payment = |Payable without deduction by { date_text( CONV d( lv_date + header-issuer-pay_days ) ) } | &&
                      |to IBAN { header-issuer-iban }, BIC { header-issuer-bic }. | &&
                      |Please quote the reference { z2ui5_cl_cci_payment_qr=>creditor_reference( header-invoice ) } | &&
                      |or scan the code with your banking app.|.
    DATA(ls_qr) = z2ui5_cl_cci_payment_qr=>epc_payload(
        VALUE #( bic         = header-issuer-bic
                 name        = header-issuer-name
                 iban        = header-issuer-iban
                 amount      = lv_gross
                 reference   = z2ui5_cl_cci_payment_qr=>creditor_reference( header-invoice )
                 information = |Invoice { header-invoice }| ) ).
    result->payload  = ls_qr-payload.
    result->messages = ls_qr-messages.

  ENDMETHOD.

  METHOD layout.

    result = zabapdoc_cl_adoc_pdf_form=>new_form( ).
    result-name   = `ZCERP_CL_SD_PRT_FORM`.
    result-title  = COND #( WHEN kind = cs_kind-note THEN `Delivery note` ELSE `Invoice` ).
    result-format = `A4`.
    result-header = `{TITLE} {NUMBER}`.
    result-footer = `Page {page} of {pages}`.

    result-t_element = VALUE #(
      ( type = zabapdoc_cl_adoc_pdf_form=>cs_type-text
        name = `Sender`
        text = `{SENDER}`
        size = 7 )
      ( type = zabapdoc_cl_adoc_pdf_form=>cs_type-spacer
        h    = 2 )
      ( type = zabapdoc_cl_adoc_pdf_form=>cs_type-text
        name = `Address`
        text = `{ADDRESS}`
        size = 10 )
      ( type = zabapdoc_cl_adoc_pdf_form=>cs_type-spacer
        h    = 8 )
      ( type = zabapdoc_cl_adoc_pdf_form=>cs_type-text
        name = `Title`
        text = `{TITLE} {NUMBER}`
        font = `Helvetica-Bold`
        size = 16 )
      ( type = zabapdoc_cl_adoc_pdf_form=>cs_type-spacer
        h    = 3 )
      ( type = zabapdoc_cl_adoc_pdf_form=>cs_type-text
        name = `Header`
        text = `Date: {DOC_DATE}` && |\n| && `Customer: {CUSTOMER}` && |\n| && `Sales order: {SALES_ORDER}` && |\n| &&
               `Delivery: {DELIVERY}` && |\n| && `Your purchase order: {REFERENCE}`
        size = 9 )
      ( type = zabapdoc_cl_adoc_pdf_form=>cs_type-spacer
        h    = 6 ) ).

    IF kind = cs_kind-note.
      INSERT LINES OF VALUE zabapdoc_cl_adoc_pdf_form=>ty_t_element(
        ( type = zabapdoc_cl_adoc_pdf_form=>cs_type-text
          name = `ShipTo`
          text = `Delivery address:` && |\n| && `{SHIP_TO}` && |\n\n| &&
                 `Goods issue: {GOODS_ISSUE}` && |\n| && `Gross weight: {WEIGHT}`
          size = 9 )
        ( type = zabapdoc_cl_adoc_pdf_form=>cs_type-spacer
          h    = 6 )
        ( type     = zabapdoc_cl_adoc_pdf_form=>cs_type-table
          name     = `Items`
          source   = `T_ITEMS`
          size     = 9
          t_column = VALUE #( ( name = `ITEM`        title = `Item`        width = 14 )
                              ( name = `MATERIAL`    title = `Material`    width = 28 )
                              ( name = `DESCRIPTION` title = `Description` )
                              ( name = `BATCH`       title = `Batch`       width = 26 )
                              ( name = `QUANTITY`    title = `Quantity`    width = 22 align = `R` )
                              ( name = `UNIT`        title = `Unit`        width = 16 ) ) )
        ( type = zabapdoc_cl_adoc_pdf_form=>cs_type-spacer
          h    = 14 )
        ( type = zabapdoc_cl_adoc_pdf_form=>cs_type-line
          name = `ReceiptLine`
          h    = 2
          size = '0.5' )
        ( type = zabapdoc_cl_adoc_pdf_form=>cs_type-text
          name = `Receipt`
          text = `Goods received complete and without visible damage - date, signature`
          size = 8 ) ) INTO TABLE result-t_element.
    ELSE.
      INSERT LINES OF VALUE zabapdoc_cl_adoc_pdf_form=>ty_t_element(
        ( type     = zabapdoc_cl_adoc_pdf_form=>cs_type-table
          name     = `Items`
          source   = `T_ITEMS`
          size     = 9
          t_column = VALUE #( ( name = `ITEM`        title = `Item`        width = 12 )
                              ( name = `MATERIAL`    title = `Material`    width = 24 )
                              ( name = `DESCRIPTION` title = `Description` )
                              ( name = `QUANTITY`    title = `Quantity`    width = 18 align = `R` )
                              ( name = `UNIT`        title = `Unit`        width = 14 )
                              ( name = `PRICE`       title = `Price`       width = 24 align = `R` )
                              ( name = `VALUE`       title = `Amount`      width = 26 align = `R` ) ) )
        ( type = zabapdoc_cl_adoc_pdf_form=>cs_type-spacer
          h    = 4 )
        ( type  = zabapdoc_cl_adoc_pdf_form=>cs_type-text
          name  = `Totals`
          text  = `Net amount: {NET}` && |\n| && `VAT: {TAX}`
          align = `R`
          size  = 9 )
        ( type  = zabapdoc_cl_adoc_pdf_form=>cs_type-text
          name  = `InvoiceAmount`
          text  = `Invoice amount: {GROSS}`
          font  = `Helvetica-Bold`
          align = `R`
          size  = 11 )
        ( type = zabapdoc_cl_adoc_pdf_form=>cs_type-spacer
          h    = 6 )
        ( type = zabapdoc_cl_adoc_pdf_form=>cs_type-text
          name = `Payment`
          text = `{PAYMENT}`
          size = 9 )
        ( type      = zabapdoc_cl_adoc_pdf_form=>cs_type-spacer
          condition = `PAYLOAD`
          h         = 3 )
        ( type      = zabapdoc_cl_adoc_pdf_form=>cs_type-barcode
          name      = `payment QR code`
          symbology = zabapdoc_cl_adoc_pdf_barcode=>cs_type-qr
          text      = `{PAYLOAD}`
          condition = `PAYLOAD`
          w         = 32
          h         = 32
          alt       = `payment QR code of the transfer` ) ) INTO TABLE result-t_element.
    ENDIF.

    INSERT LINES OF VALUE zabapdoc_cl_adoc_pdf_form=>ty_t_element(
      ( type = zabapdoc_cl_adoc_pdf_form=>cs_type-spacer
        h    = 10 )
      ( type = zabapdoc_cl_adoc_pdf_form=>cs_type-line
        name = `FooterLine`
        h    = 2
        size = '0.3' )
      ( type = zabapdoc_cl_adoc_pdf_form=>cs_type-text
        name = `Issuer`
        text = `{ISSUER}`
        size = 7 ) ) INTO TABLE result-t_element.

  ENDMETHOD.

  METHOD tax_of.

    result = round( val = net * rate / 100
                    dec = 2 ).

  ENDMETHOD.

  METHOD file_name.

    result = |{ COND #( WHEN kind = cs_kind-note THEN `Delivery_Note` ELSE `Invoice` ) }_{ condense( number ) }.pdf|.

  ENDMETHOD.

  METHOD money.

    result = zabaputil_cl_util_util_context=>conv_number_to_string( val           = val
                                                                    decimals      = 2
                                                                    sep_thousands = '.'
                                                                    sep_decimal   = ',' ).

  ENDMETHOD.

  METHOD date_text.

    IF val IS INITIAL.
      RETURN.
    ENDIF.
    result = zabaputil_cl_util_util_context=>conv_date_to_string( val    = val
                                                                  format = `DD.MM.YYYY` ).

  ENDMETHOD.

  METHOD address_text.

    DATA(lt_line) = VALUE string_table( ( val-name ) ).
    IF val-name2 IS NOT INITIAL.
      INSERT val-name2 INTO TABLE lt_line.
    ENDIF.
    IF val-street IS NOT INITIAL.
      INSERT val-street INTO TABLE lt_line.
    ENDIF.
    INSERT |{ val-zip } { val-city }| INTO TABLE lt_line.
    IF val-country IS NOT INITIAL AND val-country <> `DE`.
      INSERT val-country INTO TABLE lt_line.
    ENDIF.
    result = concat_lines_of( table = lt_line
                              sep   = |\n| ).

  ENDMETHOD.

ENDCLASS.
