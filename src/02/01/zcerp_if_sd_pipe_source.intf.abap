"! <p class="shorttext synchronized" lang="en">Order processing - data source of board and analysis</p>
"!
"! What the order board (zcerp_cl_sd_kan_app) and the sales analysis
"! (zcerp_cl_sd_ana_app) need: the quotations and orders of a period, the
"! items of the orders with how much of each is delivered, issued and
"! invoiced, and the three postings the board offers - a delivery for the
"! open items of an order, the goods issue of its deliveries and their
"! invoices.
"! <em>zcerp_cl_sd_pipe_source_live</em> reads and posts through
"! business-api - in the system, or with source=demo its mock.
"!
"! The apps keep their source over the roundtrips - hence serializable.
INTERFACE zcerp_if_sd_pipe_source
  PUBLIC.

  INTERFACES if_serializable_object.

  "! A quantity in the unit of its row
  TYPES ty_quantity TYPE p LENGTH 13 DECIMALS 3.
  "! An amount in the currency of its row
  TYPES ty_amount TYPE p LENGTH 15 DECIMALS 2.

  CONSTANTS:
    "! The kind of a document of the period
    BEGIN OF cs_kind,
      quotation TYPE string VALUE `B`,
      order     TYPE string VALUE `C`,
    END OF cs_kind.

  " A quotation or an order: its header
  TYPES:
    BEGIN OF ty_s_document,
      document      TYPE string,
      " cs_kind
      kind          TYPE string,
      doc_type      TYPE string,
      customer      TYPE string,
      customer_name TYPE string,
      created_on    TYPE d,
      net_value     TYPE ty_amount,
      currency      TYPE string,
      " the overall status: A open, B in part, C done - of a quotation: C
      " became an order
      status        TYPE string,
      " the quotation an order was made from
      reference     TYPE string,
    END OF ty_s_document.
  TYPES ty_t_document TYPE STANDARD TABLE OF ty_s_document WITH EMPTY KEY.

  " An item of an order and how far it is
  TYPES:
    BEGIN OF ty_s_item,
      document    TYPE string,
      item        TYPE string,
      material    TYPE string,
      description TYPE string,
      quantity    TYPE ty_quantity,
      unit        TYPE string,
      net_value   TYPE ty_amount,
      " in deliveries
      delivered   TYPE ty_quantity,
      " in deliveries whose goods issue is posted
      issued      TYPE ty_quantity,
      " in deliveries that are invoiced
      invoiced    TYPE ty_quantity,
    END OF ty_s_item.
  TYPES ty_t_item TYPE STANDARD TABLE OF ty_s_item WITH EMPTY KEY.

  " A delivery of an order
  TYPES:
    BEGIN OF ty_s_delivery,
      document    TYPE string,
      delivery    TYPE string,
      created_on  TYPE d,
      goods_issue TYPE abap_bool,
      " the invoice that follows it - empty: not invoiced
      invoice     TYPE string,
    END OF ty_s_delivery.
  TYPES ty_t_delivery TYPE STANDARD TABLE OF ty_s_delivery WITH EMPTY KEY.

  "! The quotations and orders created in a period, with the items and the
  "! deliveries of the orders
  "! @parameter messages | what went wrong, as texts
  METHODS documents_read
    IMPORTING
      date_from  TYPE d
      date_to    TYPE d
    EXPORTING
      documents  TYPE ty_t_document
      items      TYPE ty_t_item
      deliveries TYPE ty_t_delivery
      messages   TYPE string_table.

  "! A delivery for every open item of an order, with the open quantity
  "! @parameter delivery | the delivery created
  "! @parameter error    | abap_true: nothing was created
  METHODS delivery_create
    IMPORTING
      sales_order TYPE string
    EXPORTING
      delivery    TYPE string
      messages    TYPE string_table
      error       TYPE abap_bool.

  "! The invoice of every delivery of an order whose goods issue is posted
  "! and that is not invoiced yet
  "! @parameter invoices | the invoices created
  "! @parameter error    | abap_true: one could not be created - the others are
  METHODS invoice_create
    IMPORTING
      sales_order TYPE string
    EXPORTING
      invoices    TYPE string_table
      messages    TYPE string_table
      error       TYPE abap_bool.

  "! The goods issue of every delivery of an order that has none yet
  "! @parameter posted | the deliveries posted
  "! @parameter error  | abap_true: one could not be posted - the others are
  METHODS goods_issue_post
    IMPORTING
      sales_order TYPE string
    EXPORTING
      posted      TYPE string_table
      messages    TYPE string_table
      error       TYPE abap_bool.

ENDINTERFACE.
