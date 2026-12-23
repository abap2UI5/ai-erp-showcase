"! <p class="shorttext synchronized" lang="en">Open purchase orders - data source</p>
"!
"! What the report of open purchase orders reads and posts: every item of a
"! standard purchase order that is not received in full and not deleted,
"! with what was ordered and received, its delivery date and whether the
"! order or the item is blocked - and the confirmation of a delivery date by
"! the vendor. <em>zcerp_cl_mm_open_source_live</em> does it through
"! business-api - in the system, or with source=demo on the purchasing data
"! of its mock.
"!
"! The app keeps its source over the roundtrips - hence serializable.
INTERFACE zcerp_if_mm_open_source
  PUBLIC.

  INTERFACES if_serializable_object.

  TYPES ty_quantity TYPE p LENGTH 13 DECIMALS 3.
  TYPES ty_amount TYPE p LENGTH 15 DECIMALS 2.

  " An open item of a purchase order, with its first schedule line
  TYPES:
    BEGIN OF ty_s_line,
      " order and item without leading zeros
      order        TYPE string,
      item         TYPE string,
      order_date   TYPE d,
      vendor       TYPE string,
      vendor_name  TYPE string,
      material     TYPE string,
      text         TYPE string,
      unit         TYPE string,
      ordered      TYPE ty_quantity,
      " received, all goods receipts of the item
      received     TYPE ty_quantity,
      " the net price per unit
      price        TYPE ty_amount,
      currency     TYPE string,
      " the schedule line and its delivery date
      sched_line   TYPE string,
      delivery     TYPE d,
      " the delivery date before the last change - initial: never changed
      previous     TYPE d,
      " the order acknowledgment of the vendor - initial: not confirmed
      confirmation TYPE string,
      " the order is not released, or the item is blocked
      blocked      TYPE abap_bool,
      block_text   TYPE string,
    END OF ty_s_line.
  TYPES ty_t_line TYPE STANDARD TABLE OF ty_s_line WITH EMPTY KEY.

  TYPES:
    BEGIN OF ty_s_message,
      " Error, Warning, Success, Information
      type TYPE string,
      text TYPE string,
    END OF ty_s_message.
  TYPES ty_t_message TYPE STANDARD TABLE OF ty_s_message WITH EMPTY KEY.

  "! The open items of the standard purchase orders
  "! @parameter vendor   | the vendors, as typed (without leading zeros) -
  "!                       initial: every vendor
  "! @parameter messages | what went wrong, as texts
  METHODS lines_read
    IMPORTING
      vendor   TYPE zabaputil_cl_util_util_context=>ty_t_range
    EXPORTING
      lines    TYPE ty_t_line
      messages TYPE string_table.

  "! The vendor confirms a delivery date: the date goes into the schedule
  "! line, the number of the acknowledgment into the item
  "! @parameter confirmation | the number of the order acknowledgment
  METHODS delivery_confirm
    IMPORTING
      order        TYPE string
      item         TYPE string
      sched_line   TYPE string
      delivery     TYPE d
      confirmation TYPE string
    EXPORTING
      messages     TYPE ty_t_message
      is_error     TYPE abap_bool.

ENDINTERFACE.
