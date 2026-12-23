"! <p class="shorttext synchronized" lang="en">Material documents - data source</p>
"!
"! What the material documents need to read and cancel, and nothing about
"! where it comes from. <em>zcerp_cl_im_doc_source_live</em> reads and
"! cancels through business-api - in the system, or in the sample data of
"! its mock. The app holds its source between roundtrips, so a source is
"! serializable.
INTERFACE zcerp_if_im_doc_source
  PUBLIC.

  INTERFACES if_serializable_object.

  "! A quantity in the unit of entry
  TYPES ty_quantity TYPE p LENGTH 13 DECIMALS 3.

  " What the user is looking for - an empty range does not restrict;
  " material, plant, movement type and user are ranges of a select-option
  TYPES:
    BEGIN OF ty_s_filter,
      material      TYPE zabaputil_cl_util_util_context=>ty_t_range,
      plant         TYPE zabaputil_cl_util_util_context=>ty_t_range,
      movement_type TYPE zabaputil_cl_util_util_context=>ty_t_range,
      user          TYPE zabaputil_cl_util_util_context=>ty_t_range,
      " the posting date from and to - initial: open
      date_from     TYPE d,
      date_to       TYPE d,
      " one document - with year, nothing else counts
      document      TYPE string,
      year          TYPE string,
    END OF ty_s_filter.

  " One material document
  TYPES:
    BEGIN OF ty_s_document,
      document       TYPE string,
      year           TYPE string,
      posting_date   TYPE d,
      entry_date     TYPE d,
      entry_time     TYPE t,
      user           TYPE string,
      text           TYPE string,
      reference      TYPE string,
      " the movement types of its items, comma separated
      movement_types TYPE string,
      items          TYPE i,
      " it cancels another document - that one
      cancels        TYPE string,
      " another document cancels it - that one
      cancelled_by   TYPE string,
    END OF ty_s_document.
  TYPES ty_t_document TYPE STANDARD TABLE OF ty_s_document WITH EMPTY KEY.

  " One item of a material document
  TYPES:
    BEGIN OF ty_s_item,
      item          TYPE string,
      movement_type TYPE string,
      movement_text TYPE string,
      material      TYPE string,
      description   TYPE string,
      plant         TYPE string,
      location      TYPE string,
      batch         TYPE string,
      quantity      TYPE ty_quantity,
      unit          TYPE string,
      " S: the stock comes in, H: it goes out
      sign          TYPE string,
      cost_center   TYPE string,
      order_id      TYPE string,
      to_plant      TYPE string,
      to_location   TYPE string,
      text          TYPE string,
    END OF ty_s_item.
  TYPES ty_t_item TYPE STANDARD TABLE OF ty_s_item WITH EMPTY KEY.

  "! The documents with an item that matches the filter, the newest first
  "! @parameter messages | what went wrong, as texts - then documents is empty
  METHODS documents_read
    IMPORTING
      filter    TYPE ty_s_filter
    EXPORTING
      documents TYPE ty_t_document
      messages  TYPE string_table.

  "! The items of one document, with the texts of material and movement type
  METHODS items_read
    IMPORTING
      document TYPE string
      year     TYPE string
    EXPORTING
      items    TYPE ty_t_item
      messages TYPE string_table.

  "! Cancels a document and commits it
  "! @parameter date     | the posting date of the reversal
  "! @parameter reversal | the document that cancels it - initial on an error
  "! @parameter is_error | abap_true: nothing was posted, messages say why
  METHODS cancel
    IMPORTING
      document TYPE string
      year     TYPE string
      date     TYPE d
    EXPORTING
      reversal TYPE string
      is_error TYPE abap_bool
      messages TYPE string_table.

ENDINTERFACE.
