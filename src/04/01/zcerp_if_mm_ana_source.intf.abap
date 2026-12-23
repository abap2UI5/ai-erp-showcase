"! <p class="shorttext synchronized" lang="en">Purchasing analysis - data source</p>
"!
"! What the purchasing analysis reads: the value ordered per vendor in a
"! period, and how many items went the way from the requisition to the
"! invoice - requisition items, order items, order items received and
"! order items invoiced. <em>zcerp_cl_mm_ana_source_live</em> reads them
"! through business-api - in the system, or with source=demo from the
"! purchasing data of its mock.
"!
"! The app keeps its source over the roundtrips - hence serializable.
INTERFACE zcerp_if_mm_ana_source
  PUBLIC.

  INTERFACES if_serializable_object.

  TYPES ty_amount TYPE p LENGTH 15 DECIMALS 2.

  " The spend with one vendor
  TYPES:
    BEGIN OF ty_s_spend,
      " without leading zeros
      vendor   TYPE string,
      name     TYPE string,
      city     TYPE string,
      orders   TYPE i,
      " the net value of the items not deleted
      value    TYPE ty_amount,
      currency TYPE string,
    END OF ty_s_spend.
  TYPES ty_t_spend TYPE STANDARD TABLE OF ty_s_spend WITH EMPTY KEY.

  " The items on the way from the requisition to the invoice
  TYPES:
    BEGIN OF ty_s_flow,
      requisitions TYPE i,
      ordered      TYPE i,
      received     TYPE i,
      invoiced     TYPE i,
    END OF ty_s_flow.

  "! The spend per vendor and the flow of the items of a period
  "! @parameter date_from | requisitions and orders from that day on
  "! @parameter messages  | what went wrong, as texts
  METHODS figures_read
    IMPORTING
      date_from TYPE d
    EXPORTING
      spend     TYPE ty_t_spend
      flow      TYPE ty_s_flow
      messages  TYPE string_table.

ENDINTERFACE.
