"! <p class="shorttext synchronized" lang="en">Copy a purchase order - data source</p>
"!
"! What the copy of a purchase order reads and posts: the standard orders
"! to choose from, one order with its items and their delivery dates, the
"! vendors an order can go to - and the new order created from the copy.
"! <em>zcerp_cl_mm_copy_source_live</em> does it through business-api - in
"! the system, or with source=demo on the purchasing data of its mock.
"!
"! The app keeps its source over the roundtrips - hence serializable.
INTERFACE zcerp_if_mm_copy_source
  PUBLIC.

  INTERFACES if_serializable_object.

  TYPES ty_quantity TYPE p LENGTH 13 DECIMALS 3.
  TYPES ty_amount TYPE p LENGTH 15 DECIMALS 2.

  " An order to choose from
  TYPES:
    BEGIN OF ty_s_order,
      " without leading zeros
      order       TYPE string,
      order_date  TYPE d,
      vendor      TYPE string,
      vendor_name TYPE string,
      items       TYPE i,
      value       TYPE ty_amount,
      currency    TYPE string,
    END OF ty_s_order.
  TYPES ty_t_order TYPE STANDARD TABLE OF ty_s_order WITH EMPTY KEY.

  " The header of an order - what the copy takes over
  TYPES:
    BEGIN OF ty_s_header,
      order       TYPE string,
      order_date  TYPE d,
      vendor      TYPE string,
      doc_type    TYPE string,
      comp_code   TYPE string,
      purch_org   TYPE string,
      purch_group TYPE string,
      currency    TYPE string,
    END OF ty_s_header.

  " An item of an order
  TYPES:
    BEGIN OF ty_s_item,
      item     TYPE string,
      material TYPE string,
      text     TYPE string,
      quantity TYPE ty_quantity,
      unit     TYPE string,
      " the net price per unit
      price    TYPE ty_amount,
      " the date of its first schedule line
      delivery TYPE d,
      plant    TYPE string,
      stge_loc TYPE string,
    END OF ty_s_item.
  TYPES ty_t_item TYPE STANDARD TABLE OF ty_s_item WITH EMPTY KEY.

  " A vendor
  TYPES:
    BEGIN OF ty_s_vendor,
      " without leading zeros
      vendor TYPE string,
      name   TYPE string,
      city   TYPE string,
    END OF ty_s_vendor.
  TYPES ty_t_vendor TYPE STANDARD TABLE OF ty_s_vendor WITH EMPTY KEY.

  TYPES:
    BEGIN OF ty_s_message,
      " Error, Warning, Success, Information
      type TYPE string,
      text TYPE string,
    END OF ty_s_message.
  TYPES ty_t_message TYPE STANDARD TABLE OF ty_s_message WITH EMPTY KEY.

  "! The standard purchase orders that are not deleted, the newest first
  "! @parameter vendor   | the vendors, as typed (without leading zeros) -
  "!                       initial: every vendor
  "! @parameter messages | what went wrong, as texts
  METHODS orders_read
    IMPORTING
      vendor   TYPE zabaputil_cl_util_util_context=>ty_t_range
    EXPORTING
      orders   TYPE ty_t_order
      messages TYPE string_table.

  "! One order with its items that are not deleted
  METHODS order_read
    IMPORTING
      order    TYPE string
    EXPORTING
      header   TYPE ty_s_header
      items    TYPE ty_t_item
      messages TYPE string_table.

  "! The vendors an order can go to
  METHODS vendors_read
    EXPORTING
      vendors  TYPE ty_t_vendor
      messages TYPE string_table.

  "! A new purchase order from the header and items of a copy - all items or
  "! none
  "! @parameter order | the number of the new order, without leading zeros
  METHODS order_create
    IMPORTING
      header   TYPE ty_s_header
      items    TYPE ty_t_item
    EXPORTING
      order    TYPE string
      messages TYPE ty_t_message
      is_error TYPE abap_bool.

ENDINTERFACE.
