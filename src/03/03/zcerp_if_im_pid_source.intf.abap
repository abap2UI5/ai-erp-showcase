"! <p class="shorttext synchronized" lang="en">Physical inventory documents - data source</p>
"!
"! What creating physical inventory documents and posting their differences
"! needs to read and post, and nothing about where it comes from.
"! <em>zcerp_cl_im_pid_source_live</em> reads and posts through
"! business-api - in the system, or in the sample data of its mock. The
"! app holds its source between roundtrips, so a source is serializable.
INTERFACE zcerp_if_im_pid_source
  PUBLIC.

  INTERFACES if_serializable_object.

  "! A quantity in the unit of the item
  TYPES ty_quantity TYPE p LENGTH 13 DECIMALS 3.
  "! A price per unit
  TYPES ty_amount TYPE p LENGTH 15 DECIMALS 4.

  CONSTANTS:
    "! Where a document stands
    BEGIN OF cs_status,
      " no item counted
      open     TYPE string VALUE `OPEN`,
      " some items counted
      counting TYPE string VALUE `COUNTING`,
      " every item counted, the differences not posted
      counted  TYPE string VALUE `COUNTED`,
      " the differences posted
      posted   TYPE string VALUE `POSTED`,
    END OF cs_status.

  " Which documents to list - an empty range does not restrict; the ranges
  " of a select-option (values in upper case, patterns with *)
  TYPES:
    BEGIN OF ty_s_filter,
      plant    TYPE zabaputil_cl_util_util_context=>ty_t_range,
      location TYPE zabaputil_cl_util_util_context=>ty_t_range,
      " a value of cs_status - initial: every status
      status   TYPE string,
    END OF ty_s_filter.

  " One physical inventory document
  TYPES:
    BEGIN OF ty_s_document,
      document  TYPE string,
      year      TYPE string,
      plant     TYPE string,
      location  TYPE string,
      " the planned count date
      planned   TYPE d,
      " the posting date of the differences
      posted_on TYPE d,
      reference TYPE string,
      user      TYPE string,
      " the posting is blocked
      blocked   TYPE abap_bool,
      items     TYPE i,
      counted   TYPE i,
      " a value of cs_status
      status    TYPE string,
    END OF ty_s_document.
  TYPES ty_t_document TYPE STANDARD TABLE OF ty_s_document WITH EMPTY KEY.

  " One item of a document with its book quantity, its count and the value
  " of the difference
  TYPES:
    BEGIN OF ty_s_item,
      item        TYPE string,
      material    TYPE string,
      description TYPE string,
      batch       TYPE string,
      " the book quantity when the document was created or counted
      book        TYPE ty_quantity,
      " the counted quantity - only meaningful where counted is set
      counted_qty TYPE ty_quantity,
      unit        TYPE string,
      counted     TYPE abap_bool,
      " the difference is posted - the material document says where
      posted      TYPE abap_bool,
      mat_doc     TYPE string,
      " the price of one unit in the valuation of the plant
      price       TYPE ty_amount,
      currency    TYPE string,
    END OF ty_s_item.
  TYPES ty_t_item TYPE STANDARD TABLE OF ty_s_item WITH EMPTY KEY.

  " The stock of a storage location a document can be created for
  TYPES:
    BEGIN OF ty_s_stock,
      material     TYPE string,
      description  TYPE string,
      batch        TYPE string,
      unrestricted TYPE ty_quantity,
      inspection   TYPE ty_quantity,
      blocked      TYPE ty_quantity,
      unit         TYPE string,
    END OF ty_s_stock.
  TYPES ty_t_stock TYPE STANDARD TABLE OF ty_s_stock WITH EMPTY KEY.

  " A new document
  TYPES:
    BEGIN OF ty_s_new,
      plant     TYPE string,
      location  TYPE string,
      planned   TYPE d,
      reference TYPE string,
      " block the posting of goods movements while counting
      block     TYPE abap_bool,
    END OF ty_s_new.

  " What a new document counts: a material, of a batch
  TYPES:
    BEGIN OF ty_s_new_item,
      material TYPE string,
      batch    TYPE string,
    END OF ty_s_new_item.
  TYPES ty_t_new_item TYPE STANDARD TABLE OF ty_s_new_item WITH EMPTY KEY.

  "! The documents that match the filter, the newest first
  "! @parameter messages | what went wrong, as texts - then documents is empty
  METHODS documents_read
    IMPORTING
      filter    TYPE ty_s_filter
    EXPORTING
      documents TYPE ty_t_document
      messages  TYPE string_table.

  "! The items of a document with the prices of their materials - deleted
  "! items are left out
  METHODS items_read
    IMPORTING
      document TYPE string
      year     TYPE string
    EXPORTING
      items    TYPE ty_t_item
      messages TYPE string_table.

  "! The stock of a storage location - rows without any quantity are left
  "! out
  METHODS stock_read
    IMPORTING
      plant    TYPE string
      location TYPE string
    EXPORTING
      stock    TYPE ty_t_stock
      messages TYPE string_table.

  "! Creates a document and commits it
  "! @parameter document | the document - initial on an error
  "! @parameter is_error | abap_true: nothing was created, messages say why
  METHODS create
    IMPORTING
      header   TYPE ty_s_new
      items    TYPE ty_t_new_item
    EXPORTING
      document TYPE string
      year     TYPE string
      is_error TYPE abap_bool
      messages TYPE string_table.

  "! Posts the differences of the counted items of a document and commits
  "! the posting
  "! @parameter date     | the posting date
  "! @parameter mat_doc  | the material document of the differences - initial
  "!                       when nothing differed
  "! @parameter is_error | abap_true: nothing was posted, messages say why
  METHODS post
    IMPORTING
      document TYPE string
      year     TYPE string
      date     TYPE d
    EXPORTING
      mat_doc  TYPE string
      is_error TYPE abap_bool
      messages TYPE string_table.

ENDINTERFACE.
