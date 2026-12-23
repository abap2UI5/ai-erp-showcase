"! <p class="shorttext synchronized" lang="en">Purchase order - the form</p>
"!
"! The purchase order as an abap-pdf form: its PUBLIC attributes are what it
"! prints, get( ) is the layout. Fill the attributes and print it:
"!
"!   DATA(lo_form) = NEW zcerp_cl_mm_po_form( ).
"!   lo_form->order = `4500000109`.
"!   ...
"!   DATA(lv_pdf) = zabapdoc_cl_adoc_pdf_form=>print( lo_form ).
"!
"! The values are texts the app has formatted already - quantities and
"! amounts with a decimal comma, dates as the user reads them.
CLASS zcerp_cl_mm_po_form DEFINITION
  PUBLIC
  FINAL
  CREATE PUBLIC.

  PUBLIC SECTION.
    INTERFACES zabapdoc_if_adoc_pdf_data.

    TYPES:
      BEGIN OF ty_s_item,
        item     TYPE string,
        material TYPE string,
        text     TYPE string,
        quantity TYPE string,
        unit     TYPE string,
        price    TYPE string,
        value    TYPE string,
        delivery TYPE string,
      END OF ty_s_item.
    TYPES ty_t_item TYPE STANDARD TABLE OF ty_s_item WITH EMPTY KEY.

    " what is PUBLIC is what the form can print
    DATA order         TYPE string.
    DATA order_date    TYPE string.
    DATA vendor        TYPE string.
    DATA vendor_name   TYPE string.
    DATA vendor_street TYPE string.
    DATA vendor_city   TYPE string.
    DATA purch_group   TYPE string.
    DATA payment_terms TYPE string.
    DATA incoterms     TYPE string.
    DATA delivery_to   TYPE string.
    DATA total         TYPE string.
    DATA currency      TYPE string.
    " the header text - initial: none
    DATA note          TYPE string.
    DATA t_items       TYPE ty_t_item.

    "! The layout of the order as a structure - what get( ) writes as text
    CLASS-METHODS layout
      RETURNING
        VALUE(result) TYPE zabapdoc_cl_adoc_pdf_form=>ty_s_form.

  PROTECTED SECTION.
  PRIVATE SECTION.
ENDCLASS.


CLASS zcerp_cl_mm_po_form IMPLEMENTATION.

  METHOD zabapdoc_if_adoc_pdf_data~get.

    result = zabapdoc_cl_adoc_pdf_form=>stringify( layout( ) ).

  ENDMETHOD.

  METHOD layout.

    result = zabapdoc_cl_adoc_pdf_form=>new_form( ).
    result-name   = `ZCERP_CL_MM_PO_FORM`.
    result-title  = `Purchase order`.
    result-format = `A4`.
    result-header = `Purchase order {ORDER} of {ORDER_DATE}`.
    result-footer = `Page {page} of {pages}`.

    result-t_element = VALUE #(
      ( type = zabapdoc_cl_adoc_pdf_form=>cs_type-text
        name = `Address`
        text = `{VENDOR_NAME}` && |\n| && `{VENDOR_STREET}` && |\n| && `{VENDOR_CITY}`
        size = 11 )
      ( type = zabapdoc_cl_adoc_pdf_form=>cs_type-spacer
        h    = 8 )
      ( type = zabapdoc_cl_adoc_pdf_form=>cs_type-text
        name = `Title`
        text = `Purchase order {ORDER}`
        font = `Helvetica-Bold`
        size = 18 )
      ( type = zabapdoc_cl_adoc_pdf_form=>cs_type-spacer
        h    = 3 )
      ( type = zabapdoc_cl_adoc_pdf_form=>cs_type-text
        name = `Header`
        text = `Date: {ORDER_DATE}` && |\n| && `Your supplier number: {VENDOR}` && |\n| &&
               `Purchasing group: {PURCH_GROUP}` && |\n| && `Payment terms: {PAYMENT_TERMS}` && |\n| &&
               `Incoterms: {INCOTERMS}` && |\n| && `Delivery address: {DELIVERY_TO}`
        size = 10 )
      ( type = zabapdoc_cl_adoc_pdf_form=>cs_type-spacer
        h    = 6 )
      ( type      = zabapdoc_cl_adoc_pdf_form=>cs_type-text
        name      = `Header text`
        text      = `{NOTE}`
        condition = `NOTE`
        size      = 10 )
      ( type      = zabapdoc_cl_adoc_pdf_form=>cs_type-spacer
        condition = `NOTE`
        h         = 4 )
      ( type     = zabapdoc_cl_adoc_pdf_form=>cs_type-table
        name     = `Items`
        source   = `T_ITEMS`
        size     = 9
        t_column = VALUE #( ( name = `ITEM`     title = `Item`        width = 12 )
                            ( name = `MATERIAL` title = `Material`    width = 22 )
                            ( name = `TEXT`     title = `Description` )
                            ( name = `QUANTITY` title = `Quantity`       width = 18 align = `R` )
                            ( name = `UNIT`     title = `Unit`        width = 10 )
                            ( name = `PRICE`    title = `Price`       width = 22 align = `R` )
                            ( name = `VALUE`    title = `Value`        width = 26 align = `R` )
                            ( name = `DELIVERY` title = `Delivery date` width = 24 ) ) )
      ( type = zabapdoc_cl_adoc_pdf_form=>cs_type-line
        name = `Total line`
        h    = 2
        size = '0.5' )
      ( type  = zabapdoc_cl_adoc_pdf_form=>cs_type-text
        name  = `Total`
        text  = `Total net value: {TOTAL} {CURRENCY}`
        font  = `Helvetica-Bold`
        align = `R`
        size  = 10 )
      ( type = zabapdoc_cl_adoc_pdf_form=>cs_type-spacer
        h    = 10 )
      ( type = zabapdoc_cl_adoc_pdf_form=>cs_type-text
        name = `Note`
        text = `Please state the purchase order number on the delivery note and the invoice.`
        size = 9 ) ).

  ENDMETHOD.

ENDCLASS.
