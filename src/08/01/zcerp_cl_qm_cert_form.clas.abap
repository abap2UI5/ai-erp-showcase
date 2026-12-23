"! <p class="shorttext synchronized" lang="en">Inspection lots - the inspection certificate</p>
"!
"! The certificate of analysis of an inspection lot (an inspection
"! certificate after EN 10204 3.1 in spirit) as an abap-pdf form: its
"! PUBLIC attributes are what it prints, get( ) is the layout. Fill the attributes and print it:
"!
"!   DATA(lo_cert) = NEW zcerp_cl_qm_cert_form( ).
"!   lo_cert->lot = `40000000110`.
"!   ...
"!   DATA(lv_pdf) = zabapdoc_cl_adoc_pdf_form=>print( lo_cert ).
"!
"! The values are texts the app has formatted already - numbers with a
"! decimal comma, dates as the user reads them. Without a usage decision the
"! certificate says that it is provisional.
CLASS zcerp_cl_qm_cert_form DEFINITION
  PUBLIC
  FINAL
  CREATE PUBLIC.

  PUBLIC SECTION.
    INTERFACES zabapdoc_if_adoc_pdf_data.

    TYPES:
      BEGIN OF ty_s_char,
        char      TYPE string,
        text      TYPE string,
        target    TYPE string,
        tolerance TYPE string,
        count     TYPE string,
        mean      TYPE string,
        range     TYPE string,
        unit      TYPE string,
        valuation TYPE string,
      END OF ty_s_char.
    TYPES ty_t_char TYPE STANDARD TABLE OF ty_s_char WITH EMPTY KEY.

    " what is PUBLIC is what the form can print
    DATA lot         TYPE string.
    DATA plant       TYPE string.
    DATA material    TYPE string.
    DATA description TYPE string.
    DATA batch       TYPE string.
    DATA quantity    TYPE string.
    DATA reference   TYPE string.
    DATA created_on  TYPE string.
    DATA decision    TYPE string.
    DATA decided_by  TYPE string.
    DATA printed_on  TYPE string.
    " filled while no usage decision is made
    DATA provisional TYPE string.
    DATA t_chars     TYPE ty_t_char.

    "! The layout of the certificate as a structure - what get( ) writes as text
    CLASS-METHODS layout
      RETURNING
        VALUE(result) TYPE zabapdoc_cl_adoc_pdf_form=>ty_s_form.

  PROTECTED SECTION.
  PRIVATE SECTION.
ENDCLASS.


CLASS zcerp_cl_qm_cert_form IMPLEMENTATION.

  METHOD zabapdoc_if_adoc_pdf_data~get.

    result = zabapdoc_cl_adoc_pdf_form=>stringify( layout( ) ).

  ENDMETHOD.

  METHOD layout.

    result = zabapdoc_cl_adoc_pdf_form=>new_form( ).
    result-name   = `ZCERP_CL_QM_CERT_FORM`.
    result-title  = `Inspection certificate`.
    result-format = `A4`.
    result-header = `Inspection certificate for inspection lot {LOT}`.
    result-footer = `Created on {PRINTED_ON} - page {page} of {pages}`.

    result-t_element = VALUE #(
      ( type = zabapdoc_cl_adoc_pdf_form=>cs_type-text
        name = `Title`
        text = `Inspection certificate / acceptance test certificate`
        font = `Helvetica-Bold`
        size = 18 )
      ( type      = zabapdoc_cl_adoc_pdf_form=>cs_type-text
        name      = `Provisional`
        text      = `{PROVISIONAL}`
        condition = `PROVISIONAL`
        color     = `CC0000`
        size      = 10 )
      ( type = zabapdoc_cl_adoc_pdf_form=>cs_type-spacer
        h    = 4 )
      ( type = zabapdoc_cl_adoc_pdf_form=>cs_type-text
        name = `Header`
        text = `Inspection lot: {LOT}   Plant: {PLANT}` && |\n| &&
               `Material: {MATERIAL} - {DESCRIPTION}` && |\n| &&
               `Batch: {BATCH}   Quantity: {QUANTITY}` && |\n| &&
               `Reference: {REFERENCE}   Lot created on: {CREATED_ON}`
        size = 10 )
      ( type = zabapdoc_cl_adoc_pdf_form=>cs_type-spacer
        h    = 6 )
      ( type     = zabapdoc_cl_adoc_pdf_form=>cs_type-table
        name     = `Characteristics`
        source   = `T_CHARS`
        size     = 8
        t_column = VALUE #( ( name = `CHAR`      title = `No.`        width = 10 )
                            ( name = `TEXT`      title = `Characteristic` )
                            ( name = `TARGET`    title = `Target`     width = 16 align = `R` )
                            ( name = `TOLERANCE` title = `Tolerance`  width = 28 align = `R` )
                            ( name = `COUNT`     title = `n`          width = 8  align = `R` )
                            ( name = `MEAN`      title = `Mean`       width = 18 align = `R` )
                            ( name = `RANGE`     title = `Min - Max`  width = 28 align = `R` )
                            ( name = `UNIT`      title = `Unit`       width = 12 )
                            ( name = `VALUATION` title = `Valuation`  width = 18 ) ) )
      ( type = zabapdoc_cl_adoc_pdf_form=>cs_type-spacer
        h    = 8 )
      ( type = zabapdoc_cl_adoc_pdf_form=>cs_type-text
        name = `Decision`
        text = `Usage decision: {DECISION}`
        font = `Helvetica-Bold`
        size = 10 )
      ( type      = zabapdoc_cl_adoc_pdf_form=>cs_type-text
        name      = `Decided`
        text      = `Decided by {DECIDED_BY}`
        condition = `DECIDED_BY`
        size      = 9 )
      ( type = zabapdoc_cl_adoc_pdf_form=>cs_type-spacer
        h    = 6 )
      ( type = zabapdoc_cl_adoc_pdf_form=>cs_type-text
        name = `Confirmation`
        text = `We confirm that the delivered products were inspected and that the ` &&
               `results above match the inspection results of the batch.`
        size = 9 )
      ( type = zabapdoc_cl_adoc_pdf_form=>cs_type-spacer
        h    = 18 )
      ( type = zabapdoc_cl_adoc_pdf_form=>cs_type-line
        name = `Signature line`
        h    = 2
        size = '0.5' )
      ( type = zabapdoc_cl_adoc_pdf_form=>cs_type-text
        name = `Quality assurance`
        text = `Quality assurance`
        size = 9 ) ).

  ENDMETHOD.

ENDCLASS.
