"! <p class="shorttext synchronized" lang="en">Sales order overview - data source</p>
"!
"! What the order overview needs to know about sales orders and the
"! documents that follow them, and nothing about where it comes from.
"! <em>zcerp_cl_sd_ord_source_live</em> reads the system through
"! business-api - or, with the app started with source=demo, the mock of
"! business-api and its sample orders. The source only reads.
INTERFACE zcerp_if_sd_ord_source
  PUBLIC .

  "! A quantity in the unit of its row
  TYPES ty_quantity TYPE p LENGTH 13 DECIMALS 3.
  "! An amount in the currency of its row
  TYPES ty_amount TYPE p LENGTH 15 DECIMALS 2.

  " the overall status of an order or a document, as ERP keeps it
  CONSTANTS:
    BEGIN OF cs_status,
      open   TYPE string VALUE `A`,
      partly TYPE string VALUE `B`,
      done   TYPE string VALUE `C`,
    END OF cs_status.

  " What the user is looking for - an initial field or empty range does not
  " restrict. sales_order, customer and order_type are the ranges of a
  " select-option (values in upper case, patterns with *)
  TYPES:
    BEGIN OF ty_s_filter,
      sales_order TYPE zabaputil_cl_util_util_context=>ty_t_range,
      customer    TYPE zabaputil_cl_util_util_context=>ty_t_range,
      order_type  TYPE zabaputil_cl_util_util_context=>ty_t_range,
      " the order date, from and to
      date_from   TYPE d,
      date_to     TYPE d,
      " only orders that are not completely processed
      open_only   TYPE abap_bool,
    END OF ty_s_filter.

  " One sales order: its header
  TYPES:
    BEGIN OF ty_s_order,
      sales_order   TYPE string,
      order_type    TYPE string,
      sales_org     TYPE string,
      customer      TYPE string,
      customer_name TYPE string,
      order_date    TYPE d,
      net_value     TYPE ty_amount,
      currency      TYPE string,
      " cs_status - initial: the system does not say
      status        TYPE string,
    END OF ty_s_order.
  TYPES ty_t_order TYPE STANDARD TABLE OF ty_s_order WITH EMPTY KEY.

  " One item of an order
  TYPES:
    BEGIN OF ty_s_item,
      item        TYPE string,
      material    TYPE string,
      description TYPE string,
      quantity    TYPE ty_quantity,
      unit        TYPE string,
      plant       TYPE string,
      net_value   TYPE ty_amount,
      currency    TYPE string,
    END OF ty_s_item.
  TYPES ty_t_item TYPE STANDARD TABLE OF ty_s_item WITH EMPTY KEY.

  " One partner of an order: sold-to, ship-to, bill-to, payer ...
  TYPES:
    BEGIN OF ty_s_partner,
      " the partner function, internal: AG, WE, RE, RG, SP ...
      function TYPE string,
      partner  TYPE string,
      name     TYPE string,
    END OF ty_s_partner.
  TYPES ty_t_partner TYPE STANDARD TABLE OF ty_s_partner WITH EMPTY KEY.

  " One link of the document flow: a document and the one it follows.
  " The order itself is the root - its followers name it as predecessor.
  TYPES:
    BEGIN OF ty_s_link,
      predecessor TYPE string,
      document    TYPE string,
      " the category of the document, as ERP keeps it: J delivery,
      " Q picking, R goods movement, h its reversal, 8 shipment, M invoice ...
      category    TYPE string,
      created_on  TYPE d,
    END OF ty_s_link.
  TYPES ty_t_link TYPE STANDARD TABLE OF ty_s_link WITH EMPTY KEY.

  "! The orders that match the filter, newest first
  "! @parameter messages | what went wrong, as texts - then orders is empty
  METHODS orders_read
    IMPORTING
      filter   TYPE ty_s_filter
    EXPORTING
      orders   TYPE ty_t_order
      messages TYPE string_table.

  "! One order in detail: its items, partners and the documents that follow it
  "! @parameter sales_order | the order number, as orders_read names it
  "! @parameter flow        | the links of the document flow below the order
  "! @parameter messages    | what went wrong, as texts
  METHODS order_read
    IMPORTING
      sales_order TYPE string
    EXPORTING
      items       TYPE ty_t_item
      partners    TYPE ty_t_partner
      flow        TYPE ty_t_link
      messages    TYPE string_table.

ENDINTERFACE.
