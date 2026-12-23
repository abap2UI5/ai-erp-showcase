"! <p class="shorttext synchronized" lang="en">Purchase orders - data source</p>
"!
"! What the purchase order overview reads and posts: the orders of a period
"! with their value, what of it was received and invoiced; one order with
"! its vendor, items, schedule lines and header text; the deletion flag of
"! an item and the header text.
"! <em>zcerp_cl_mm_po_source_live</em> does it through business-api - in the
"! system, or with source=demo on the purchasing data of its mock.
"!
"! The app keeps its source over the roundtrips - hence serializable.
INTERFACE zcerp_if_mm_po_source
  PUBLIC.

  INTERFACES if_serializable_object.

  TYPES ty_quantity TYPE p LENGTH 13 DECIMALS 3.
  TYPES ty_amount TYPE p LENGTH 15 DECIMALS 2.

  " A purchase order in the list
  TYPES:
    BEGIN OF ty_s_order,
      " without leading zeros
      order          TYPE string,
      vendor         TYPE string,
      vendor_name    TYPE string,
      date           TYPE d,
      purch_group    TYPE string,
      currency       TYPE string,
      items          TYPE i,
      " the net value of the items not deleted
      value          TYPE ty_amount,
      " the value of the goods receipts and of the invoices
      received_value TYPE ty_amount,
      invoiced_value TYPE ty_amount,
    END OF ty_s_order.
  TYPES ty_t_order TYPE STANDARD TABLE OF ty_s_order WITH EMPTY KEY.

  " The vendor of an order, with its address
  TYPES:
    BEGIN OF ty_s_vendor,
      vendor      TYPE string,
      name        TYPE string,
      street      TYPE string,
      postal_code TYPE string,
      city        TYPE string,
      country     TYPE string,
    END OF ty_s_vendor.

  " The header of one order
  TYPES:
    BEGIN OF ty_s_header,
      order          TYPE string,
      date           TYPE d,
      doc_type       TYPE string,
      purch_org      TYPE string,
      purch_group    TYPE string,
      currency       TYPE string,
      payment_terms  TYPE string,
      incoterms      TYPE string,
      created_by     TYPE string,
      vendor         TYPE ty_s_vendor,
    END OF ty_s_header.

  " An item of one order
  TYPES:
    BEGIN OF ty_s_item,
      " without leading zeros
      item     TYPE string,
      material TYPE string,
      text     TYPE string,
      quantity TYPE ty_quantity,
      unit     TYPE string,
      price    TYPE ty_amount,
      value    TYPE ty_amount,
      plant    TYPE string,
      " the delivery date of the first schedule line
      delivery TYPE d,
      received TYPE ty_quantity,
      invoiced TYPE ty_quantity,
      deleted  TYPE abap_bool,
      " the requisition it was ordered from, number/item - initial: none
      requisition TYPE string,
    END OF ty_s_item.
  TYPES ty_t_item TYPE STANDARD TABLE OF ty_s_item WITH EMPTY KEY.

  TYPES:
    BEGIN OF ty_s_message,
      " Error, Warning, Success, Information
      type TYPE string,
      text TYPE string,
    END OF ty_s_message.
  TYPES ty_t_message TYPE STANDARD TABLE OF ty_s_message WITH EMPTY KEY.

  "! The purchase orders of a period
  "! @parameter vendor   | the vendors, as typed (without leading zeros) -
  "!                       initial: every vendor
  "! @parameter material | only orders with an item of one of them -
  "!                       initial: any
  "! @parameter messages | what went wrong, as texts
  METHODS orders_read
    IMPORTING
      vendor    TYPE zabaputil_cl_util_util_context=>ty_t_range
      material  TYPE zabaputil_cl_util_util_context=>ty_t_range
      date_from TYPE d
      date_to   TYPE d
    EXPORTING
      orders    TYPE ty_t_order
      messages  TYPE string_table.

  "! One purchase order with its items and its header text
  "! @parameter text | the header text, the lines joined by line breaks
  METHODS order_read
    IMPORTING
      order    TYPE string
    EXPORTING
      header   TYPE ty_s_header
      items    TYPE ty_t_item
      text     TYPE string
      messages TYPE string_table.

  "! Sets or removes the deletion flag of an item
  METHODS deletion_flag_set
    IMPORTING
      order    TYPE string
      item     TYPE string
      flag     TYPE abap_bool
    EXPORTING
      messages TYPE ty_t_message
      is_error TYPE abap_bool.

  "! Replaces the header text of an order
  "! @parameter text | the lines separated by line breaks - empty: no text
  METHODS text_change
    IMPORTING
      order    TYPE string
      text     TYPE string
    EXPORTING
      messages TYPE ty_t_message
      is_error TYPE abap_bool.

ENDINTERFACE.
