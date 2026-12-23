"! <p class="shorttext synchronized" lang="en">Invoice verification - data source</p>
"!
"! What the check of incoming invoices reads: the invoice items posted to
"! purchase orders in a period, each with what was ordered at which price
"! and what was received for the order item - the three of the three-way
"! match - and the bank account of the vendor for the payment.
"! <em>zcerp_cl_mm_iv_source_live</em> reads them through
"! business-api - in the system, or with source=demo from the purchasing
"! data of its mock.
"!
"! The app keeps its source over the roundtrips - hence serializable.
INTERFACE zcerp_if_mm_iv_source
  PUBLIC.

  INTERFACES if_serializable_object.

  TYPES ty_quantity TYPE p LENGTH 13 DECIMALS 3.
  TYPES ty_amount TYPE p LENGTH 15 DECIMALS 2.

  " An item of an invoice, with its order item
  TYPES:
    BEGIN OF ty_s_line,
      " the invoice document and its year
      invoice     TYPE string,
      year        TYPE string,
      " the number the vendor gave the invoice
      reference   TYPE string,
      posted      TYPE d,
      order       TYPE string,
      item        TYPE string,
      vendor      TYPE string,
      vendor_name TYPE string,
      material    TYPE string,
      text        TYPE string,
      unit        TYPE string,
      " the net price of the order per unit
      price       TYPE ty_amount,
      ordered     TYPE ty_quantity,
      " received for the order item, all goods receipts
      received    TYPE ty_quantity,
      " invoiced with this invoice
      invoiced    TYPE ty_quantity,
      amount      TYPE ty_amount,
      currency    TYPE string,
    END OF ty_s_line.
  TYPES ty_t_line TYPE STANDARD TABLE OF ty_s_line WITH EMPTY KEY.

  " The bank account of a vendor
  TYPES:
    BEGIN OF ty_s_bank,
      iban   TYPE string,
      bic    TYPE string,
      holder TYPE string,
      bank   TYPE string,
    END OF ty_s_bank.

  "! The invoice items posted to orders in a period
  "! @parameter vendor   | the vendors, as typed (without leading zeros) -
  "!                       initial: every vendor
  "! @parameter messages | what went wrong, as texts
  METHODS invoices_read
    IMPORTING
      vendor    TYPE zabaputil_cl_util_util_context=>ty_t_range
      date_from TYPE d
    EXPORTING
      invoices  TYPE ty_t_line
      messages  TYPE string_table.

  "! The bank account of a vendor for the credit transfer - the first one
  "! with an IBAN; initial: the vendor has none
  "! @parameter messages | what went wrong, as texts
  METHODS bank_read
    IMPORTING
      vendor   TYPE string
    EXPORTING
      bank     TYPE ty_s_bank
      messages TYPE string_table.

ENDINTERFACE.
