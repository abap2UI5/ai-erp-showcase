"! <p class="shorttext synchronized" lang="en">HU confirmation - data source</p>
"!
"! What reporting finished handling units to a production order needs to
"! read and to post, and nothing about where it comes from.
"! <em>zcerp_cl_pp_hu_source_live</em> reads and posts through business-api
"! - in the system, or with source=demo in the sample orders and the sample
"! warehouse of its mock (zcerp_cl_99_app_source).
"!
"! The app keeps its source over the roundtrips - hence serializable.
INTERFACE zcerp_if_pp_hu_source
  PUBLIC.

  INTERFACES if_serializable_object.

  "! A quantity in the unit of the order
  TYPES ty_quantity TYPE p LENGTH 13 DECIMALS 3.

  " The order the handling units are reported to
  TYPES:
    BEGIN OF ty_s_order,
      order            TYPE string,
      material         TYPE string,
      plant            TYPE string,
      storage_location TYPE string,
      quantity         TYPE ty_quantity,
      " received so far
      delivered        TYPE ty_quantity,
      unit             TYPE string,
      " the last operation - its confirmation reports the yield
      operation        TYPE string,
      operation_text   TYPE string,
      status           TYPE string,
      released         TYPE abap_bool,
      completed        TYPE abap_bool,
    END OF ty_s_order.

  " A handling unit received for the order
  TYPES:
    BEGIN OF ty_s_receipt,
      hu               TYPE string,
      quantity         TYPE ty_quantity,
      unit             TYPE string,
      storage_location TYPE string,
      posting_date     TYPE d,
      user_name        TYPE string,
    END OF ty_s_receipt.
  TYPES ty_t_receipt TYPE STANDARD TABLE OF ty_s_receipt WITH EMPTY KEY.

  " What is reported: a handling unit with the yield packed in it
  TYPES:
    BEGIN OF ty_s_entry,
      order     TYPE string,
      operation TYPE string,
      hu        TYPE string,
      quantity  TYPE ty_quantity,
      unit      TYPE string,
      " the final confirmation of the operation
      final     TYPE abap_bool,
    END OF ty_s_entry.

  "! The order and the handling units received for it
  "! @parameter messages | what went wrong, as texts - then nothing else
  METHODS order_read
    IMPORTING
      order    TYPE string
    EXPORTING
      header   TYPE ty_s_order
      receipts TYPE ty_t_receipt
      messages TYPE string_table.

  "! Whether a handling unit exists in the warehouse
  "! @parameter messages | what is wrong with it - empty: it can be used
  METHODS hu_check
    IMPORTING
      warehouse TYPE string
      hu        TYPE string
    EXPORTING
      messages  TYPE string_table.

  "! Creates an empty handling unit in the warehouse
  "! @parameter hu | the new handling unit - initial: none was created
  METHODS hu_create
    IMPORTING
      warehouse TYPE string
      packaging TYPE string
      bin       TYPE string
    EXPORTING
      hu        TYPE string
      messages  TYPE string_table.

  "! Reports the handling unit: the confirmation of the operation with the
  "! yield, then the goods receipt of the handling unit for the order
  "! @parameter messages | what the system says
  "! @parameter is_error | something was not posted - the messages say what
  METHODS post
    IMPORTING
      entry    TYPE ty_s_entry
    EXPORTING
      messages TYPE string_table
      is_error TYPE abap_bool.

ENDINTERFACE.
