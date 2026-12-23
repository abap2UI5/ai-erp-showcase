"! <p class="shorttext synchronized" lang="en">Delivery note with signature - the form</p>
"!
"! The delivery note as an abap-pdf form: its PUBLIC attributes are what it
"! prints, get( ) is the layout. Fill the attributes and print it:
"!
"!   DATA(lo_note) = NEW zcerp_cl_ewm_sign_form( ).
"!   lo_note->delivery = `80004711`.
"!   ...
"!   DATA(lv_pdf) = zabapdoc_cl_adoc_pdf_form=>print( lo_note ).
"!
"! The values are texts the app has formatted already - quantities with a
"! decimal comma, dates as the user reads them - so the form needs no
"! format of its own. The signature is the PNG the signature field
"! delivers; without it the note is printed with an empty line to sign on.
CLASS zcerp_cl_ewm_sign_form DEFINITION
  PUBLIC
  FINAL
  CREATE PUBLIC.

  PUBLIC SECTION.
    INTERFACES zabapdoc_if_adoc_pdf_data.

    TYPES:
      BEGIN OF ty_s_item,
        item        TYPE string,
        product     TYPE string,
        description TYPE string,
        batch       TYPE string,
        quantity    TYPE string,
        unit        TYPE string,
      END OF ty_s_item.
    TYPES ty_t_item TYPE STANDARD TABLE OF ty_s_item WITH EMPTY KEY.

    " what is PUBLIC is what the form can print
    DATA delivery    TYPE string.
    DATA warehouse   TYPE string.
    DATA ship_to     TYPE string.
    DATA goods_issue TYPE string.
    DATA driver      TYPE string.
    DATA signed_at   TYPE string.
    " the PNG of the signature
    DATA signature   TYPE xstring.
    DATA t_items     TYPE ty_t_item.

    "! The layout of the note as a structure - what get( ) writes as text
    CLASS-METHODS layout
      RETURNING
        VALUE(result) TYPE zabapdoc_cl_adoc_pdf_form=>ty_s_form.

  PROTECTED SECTION.
  PRIVATE SECTION.
ENDCLASS.


CLASS zcerp_cl_ewm_sign_form IMPLEMENTATION.

  METHOD zabapdoc_if_adoc_pdf_data~get.

    result = zabapdoc_cl_adoc_pdf_form=>stringify( layout( ) ).

  ENDMETHOD.

  METHOD layout.

    result = zabapdoc_cl_adoc_pdf_form=>new_form( ).
    result-name   = `ZCERP_CL_EWM_SIGN_FORM`.
    result-title  = `Delivery note`.
    result-format = `A4`.
    result-header = `Delivery note {DELIVERY}`.
    result-footer = `Page {page} of {pages}`.

    result-t_element = VALUE #(
      ( type = zabapdoc_cl_adoc_pdf_form=>cs_type-text
        name = `Title`
        text = `Delivery note`
        font = `Helvetica-Bold`
        size = 18 )
      ( type = zabapdoc_cl_adoc_pdf_form=>cs_type-spacer
        h    = 4 )
      ( type = zabapdoc_cl_adoc_pdf_form=>cs_type-text
        name = `Header`
        text = `Delivery: {DELIVERY}` && |\n| && `Warehouse: {WAREHOUSE}` && |\n| &&
               `Ship-to party: {SHIP_TO}` && |\n| && `Goods issue: {GOODS_ISSUE}`
        size = 10 )
      ( type = zabapdoc_cl_adoc_pdf_form=>cs_type-spacer
        h    = 6 )
      ( type     = zabapdoc_cl_adoc_pdf_form=>cs_type-table
        name     = `Items`
        source   = `T_ITEMS`
        size     = 9
        t_column = VALUE #( ( name = `ITEM`        title = `Item`        width = 14 )
                            ( name = `PRODUCT`     title = `Product`     width = 30 )
                            ( name = `DESCRIPTION` title = `Description` )
                            ( name = `BATCH`       title = `Batch`       width = 26 )
                            ( name = `QUANTITY`    title = `Quantity`    width = 22 align = `R` )
                            ( name = `UNIT`        title = `Unit`        width = 16 ) ) )
      ( type = zabapdoc_cl_adoc_pdf_form=>cs_type-spacer
        h    = 10 )
      ( type = zabapdoc_cl_adoc_pdf_form=>cs_type-text
        name = `Confirmation`
        text = `Goods received complete and without visible damage.`
        size = 10 )
      ( type      = zabapdoc_cl_adoc_pdf_form=>cs_type-image
        name      = `Signature`
        source    = `SIGNATURE`
        condition = `SIGNATURE`
        w         = 60
        h         = 25
        alt       = `Signature of the driver` )
      ( type      = zabapdoc_cl_adoc_pdf_form=>cs_type-spacer
        condition = `!SIGNATURE`
        h         = 25 )
      ( type = zabapdoc_cl_adoc_pdf_form=>cs_type-line
        name = `Signature line`
        h    = 2
        size = '0.5' )
      ( type = zabapdoc_cl_adoc_pdf_form=>cs_type-text
        name = `Driver`
        text = `Driver: {DRIVER}, signed on {SIGNED_AT}`
        size = 9 ) ).

  ENDMETHOD.

ENDCLASS.
