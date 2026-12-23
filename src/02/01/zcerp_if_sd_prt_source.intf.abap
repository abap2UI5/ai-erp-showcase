"! <p class="shorttext synchronized" lang="en">Delivery note and invoice - data source</p>
"!
"! What the printing of a delivery note and an invoice needs: the
"! deliveries of a period to choose from, and one delivery with its ship-to
"! party, its items priced from their order items, the invoice that follows
"! it and the issuer of the invoice - name, address, bank account - of the
"! company code. <em>zcerp_cl_sd_prt_source_live</em> reads them through
"! business-api and the setting table zcerp_sd_inv, or with source=demo the
"! mock of business-api and a sample issuer. It posts two things: the
"! invoice of a delivery and its cancellation.
"!
"! The app keeps its source over the roundtrips - hence serializable.
INTERFACE zcerp_if_sd_prt_source
  PUBLIC.

  INTERFACES if_serializable_object.

  "! A quantity in the unit of its row
  TYPES ty_quantity TYPE p LENGTH 13 DECIMALS 3.
  "! An amount in the currency of its row
  TYPES ty_amount TYPE p LENGTH 15 DECIMALS 2.

  " A delivery to choose from
  TYPES:
    BEGIN OF ty_s_delivery,
      delivery      TYPE string,
      customer      TYPE string,
      customer_name TYPE string,
      " the planned goods issue
      issue_date    TYPE d,
      goods_issue   TYPE abap_bool,
      " the invoice that follows it - empty: not invoiced yet
      invoice       TYPE string,
    END OF ty_s_delivery.
  TYPES ty_t_delivery TYPE STANDARD TABLE OF ty_s_delivery WITH EMPTY KEY.

  " An address as it is printed
  TYPES:
    BEGIN OF ty_s_address,
      partner TYPE string,
      name    TYPE string,
      name2   TYPE string,
      street  TYPE string,
      zip     TYPE string,
      city    TYPE string,
      country TYPE string,
    END OF ty_s_address.

  " Who issues the invoice: the company code, its address and bank account
  TYPES:
    BEGIN OF ty_s_issuer,
      company_code TYPE string,
      name         TYPE string,
      street       TYPE string,
      zip          TYPE string,
      city         TYPE string,
      country      TYPE string,
      iban         TYPE string,
      bic          TYPE string,
      vat_id       TYPE string,
      " the VAT rate in percent
      tax_rate     TYPE i,
      " the invoice is due that many days after its date
      pay_days     TYPE i,
    END OF ty_s_issuer.

  " One delivery in detail
  TYPES:
    BEGIN OF ty_s_header,
      delivery      TYPE string,
      sales_order   TYPE string,
      " the purchase order number of the customer
      reference     TYPE string,
      sold_to       TYPE ty_s_address,
      ship_to       TYPE ty_s_address,
      created_on    TYPE d,
      issue_date    TYPE d,
      goods_issue   TYPE abap_bool,
      gross_weight  TYPE ty_quantity,
      weight_unit   TYPE string,
      invoice       TYPE string,
      invoice_date  TYPE d,
      currency      TYPE string,
      issuer        TYPE ty_s_issuer,
      " abap_true: the invoice is a billing document of the system - its
      " net amount, its VAT and the values of the items are those of the
      " billing document; abap_false: priced from the order (pro forma)
      billed        TYPE abap_bool,
      net_amount    TYPE ty_amount,
      tax_amount    TYPE ty_amount,
    END OF ty_s_header.

  " One item of a delivery, priced from its order item
  TYPES:
    BEGIN OF ty_s_item,
      item        TYPE string,
      material    TYPE string,
      description TYPE string,
      batch       TYPE string,
      quantity    TYPE ty_quantity,
      unit        TYPE string,
      " the net price of one unit, from the order item
      price       TYPE ty_amount,
      net_value   TYPE ty_amount,
    END OF ty_s_item.
  TYPES ty_t_item TYPE STANDARD TABLE OF ty_s_item WITH EMPTY KEY.

  "! The outbound deliveries of a period, by their planned goods issue
  "! @parameter messages | what went wrong, as texts
  METHODS deliveries_read
    IMPORTING
      date_from  TYPE d
      date_to    TYPE d
    EXPORTING
      deliveries TYPE ty_t_delivery
      messages   TYPE string_table.

  "! One delivery with its items, its invoice and the issuer
  "! @parameter messages | what went wrong, as texts
  METHODS delivery_read
    IMPORTING
      delivery TYPE string
    EXPORTING
      header   TYPE ty_s_header
      items    TYPE ty_t_item
      messages TYPE string_table.

  "! The invoice of a delivery whose goods issue is posted
  "! @parameter invoice | the billing document created
  "! @parameter error   | abap_true: nothing was created
  METHODS invoice_create
    IMPORTING
      delivery TYPE string
    EXPORTING
      invoice  TYPE string
      messages TYPE string_table
      error    TYPE abap_bool.

  "! Cancels an invoice - the delivery can be invoiced again
  "! @parameter cancellation | the cancellation document
  "! @parameter error        | abap_true: nothing was cancelled
  METHODS invoice_cancel
    IMPORTING
      invoice      TYPE string
    EXPORTING
      cancellation TYPE string
      messages     TYPE string_table
      error        TYPE abap_bool.

ENDINTERFACE.
