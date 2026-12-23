"! <p class="shorttext synchronized" lang="en">Physical inventory count - data source</p>
"!
"! What the count needs to read and post, and nothing about where it comes
"! from. <em>zcerp_cl_im_cnt_source_live</em> reads the physical inventory
"! documents and enters the count through business-api - in the system, or
"! in the sample data of its mock. The app holds its source between
"! roundtrips, so a source is serializable.
INTERFACE zcerp_if_im_cnt_source
  PUBLIC.

  INTERFACES if_serializable_object.

  "! A quantity in the unit of the item
  TYPES ty_quantity TYPE p LENGTH 13 DECIMALS 3.

  " Which documents to list - an empty range does not restrict; the ranges
  " of a select-option (values in upper case, patterns with *)
  TYPES:
    BEGIN OF ty_s_filter,
      plant    TYPE zabaputil_cl_util_util_context=>ty_t_range,
      location TYPE zabaputil_cl_util_util_context=>ty_t_range,
      document TYPE zabaputil_cl_util_util_context=>ty_t_range,
    END OF ty_s_filter.

  " One physical inventory document that is not posted yet
  TYPES:
    BEGIN OF ty_s_document,
      document TYPE string,
      year     TYPE string,
      plant    TYPE string,
      location TYPE string,
      " the items of the document and how many of them have a count
      items    TYPE i,
      counted  TYPE i,
    END OF ty_s_document.
  TYPES ty_t_document TYPE STANDARD TABLE OF ty_s_document WITH EMPTY KEY.

  " One item of a document: what is to be counted and what was counted
  TYPES:
    BEGIN OF ty_s_item,
      item            TYPE string,
      material        TYPE string,
      description     TYPE string,
      batch           TYPE string,
      " the counted quantity - only meaningful where counted or zero is set
      quantity        TYPE ty_quantity,
      unit            TYPE string,
      counted         TYPE abap_bool,
      " counted as zero: nothing found
      zero            TYPE abap_bool,
      " the material has a serial number profile in the plant: every
      " piece counted is named by its serial number
      serial_required TYPE abap_bool,
      serials         TYPE string_table,
    END OF ty_s_item.
  TYPES ty_t_item TYPE STANDARD TABLE OF ty_s_item WITH EMPTY KEY.

  " What the count needs to know of a material
  TYPES:
    BEGIN OF ty_s_material,
      material        TYPE string,
      description     TYPE string,
      unit            TYPE string,
      serial_required TYPE abap_bool,
    END OF ty_s_material.

  "! The documents that match the filter and are not posted yet
  "! @parameter messages | what went wrong, as texts - then documents is empty
  METHODS documents_read
    IMPORTING
      filter    TYPE ty_s_filter
    EXPORTING
      documents TYPE ty_t_document
      messages  TYPE string_table.

  "! One document with its items - deleted items are left out
  METHODS document_read
    IMPORTING
      document TYPE string
      year     TYPE string
    EXPORTING
      header   TYPE ty_s_document
      items    TYPE ty_t_item
      messages TYPE string_table.

  "! Text, unit and serial number obligation of a material in a plant
  METHODS material_read
    IMPORTING
      material TYPE string
      plant    TYPE string
    EXPORTING
      result   TYPE ty_s_material
      messages TYPE string_table.

  "! Whether a serial number of a material is known in the system
  METHODS serial_check
    IMPORTING
      material TYPE string
      serial   TYPE string
    EXPORTING
      known    TYPE abap_bool
      messages TYPE string_table.

  "! Adds a material that is not in the document as a new item
  "! @parameter item     | the new item, not counted yet
  "! @parameter is_error | abap_true: nothing was added, messages say why
  METHODS item_add
    IMPORTING
      document TYPE string
      year     TYPE string
      material TYPE string
      batch    TYPE string OPTIONAL
    EXPORTING
      item     TYPE ty_s_item
      is_error TYPE abap_bool
      messages TYPE string_table.

  "! Enters the count of the items given and commits it - an item with
  "! zero set is counted as zero
  "! @parameter is_error | abap_true: nothing was entered, messages say why
  "! @parameter messages | on success what the system has to add, if anything
  METHODS count_post
    IMPORTING
      document TYPE string
      year     TYPE string
      items    TYPE ty_t_item
    EXPORTING
      is_error TYPE abap_bool
      messages TYPE string_table.

ENDINTERFACE.
