"! <p class="shorttext synchronized" lang="en">Physical inventory copy - data source</p>
"!
"! What the copy of a physical inventory document needs to read and post, and
"! nothing about where it comes from.
"! <em>zcerp_cl_ewm_inv_source_live</em> reads the document and creates the
"! copy through business-api - on the system, or with source=demo on the
"! sample documents of its mock. The app holds its source between
"! roundtrips, so a source is serializable.
INTERFACE zcerp_if_ewm_inv_source
  PUBLIC.

  INTERFACES if_serializable_object.

  " The header of a physical inventory document
  TYPES:
    BEGIN OF ty_s_header,
      document         TYPE string,
      year             TYPE string,
      plant            TYPE string,
      location         TYPE string,
      special_stock    TYPE string,
      posting_block    TYPE abap_bool,
      book_frozen      TYPE abap_bool,
      inventory_number TYPE string,
      reference        TYPE string,
      grouping         TYPE string,
    END OF ty_s_header.

  " One item of a document: what is to be counted
  TYPES:
    BEGIN OF ty_s_item,
      item        TYPE string,
      material    TYPE string,
      batch       TYPE string,
      stock_type  TYPE string,
      unit        TYPE string,
      sales_order TYPE string,
      sales_item  TYPE string,
    END OF ty_s_item.
  TYPES ty_t_item TYPE STANDARD TABLE OF ty_s_item WITH EMPTY KEY.

  " One message of the system: type is E, A, X (error), W, S or I
  TYPES:
    BEGIN OF ty_s_message,
      type TYPE string,
      text TYPE string,
    END OF ty_s_message.
  TYPES ty_t_message TYPE STANDARD TABLE OF ty_s_message WITH EMPTY KEY.

  "! One document with its items
  "! @parameter document | the number as typed, with or without leading zeros
  "! @parameter failed   | the document was not read - messages says why
  METHODS document_read
    IMPORTING
      document TYPE string
      year     TYPE string
    EXPORTING
      header   TYPE ty_s_header
      items    TYPE ty_t_item
      failed   TYPE abap_bool
      messages TYPE ty_t_message.

  "! Creates a copy of a document: the same plant, storage location, special
  "! stock, posting block, freeze of the book inventory, inventory number,
  "! reference, grouping and items, planned and dated today
  "! @parameter new_document | the number of the copy
  "! @parameter new_year     | its fiscal year
  "! @parameter failed       | no copy was created - messages says why
  METHODS document_copy
    IMPORTING
      document     TYPE string
      year         TYPE string
    EXPORTING
      new_document TYPE string
      new_year     TYPE string
      failed       TYPE abap_bool
      messages     TYPE ty_t_message.

ENDINTERFACE.
