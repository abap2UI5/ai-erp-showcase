"! <p class="shorttext synchronized" lang="en">Document flow - data source</p>
"!
"! The documents of a sales process around one order or delivery: the
"! order, its deliveries, their handling units, goods issues, shipments and
"! invoices. <em>zcerp_cl_sd_flow_source_live</em> reads them through
"! business-api - the system, or with source=demo its mock.
"! <em>zcerp_cl_sd_flow</em> turns the links into the nodes and arrows of
"! z2ui5_cl_cci_doc_flow. The order overview, the delivery rework and the
"! packing table show it.
INTERFACE zcerp_if_sd_flow_source
  PUBLIC.

  INTERFACES if_serializable_object.

  " The categories of a document, as ERP keeps them (VBTYP) - X is a
  " handling unit, which the sales document flow does not hold
  CONSTANTS:
    BEGIN OF cs_category,
      order       TYPE string VALUE `C`,
      delivery    TYPE string VALUE `J`,
      picking     TYPE string VALUE `Q`,
      goods_issue TYPE string VALUE `R`,
      gi_reversal TYPE string VALUE `h`,
      shipment    TYPE string VALUE `8`,
      invoice     TYPE string VALUE `M`,
      hu          TYPE string VALUE `X`,
    END OF cs_category.

  " One link of the flow: a document and the one it follows. The root - the
  " order, or a delivery without an order - has no predecessor.
  TYPES:
    BEGIN OF ty_s_link,
      predecessor TYPE string,
      document    TYPE string,
      category    TYPE string,
      created_on  TYPE d,
      " what the document holds in a few words: the packaging of a handling unit
      text        TYPE string,
    END OF ty_s_link.
  TYPES ty_t_link TYPE STANDARD TABLE OF ty_s_link WITH EMPTY KEY.

  "! The flow around a document
  "! @parameter document | an order or a delivery, as the user reads it
  "! @parameter links    | the links, the root first with an initial predecessor
  "! @parameter messages | what went wrong, as texts - then links is empty
  METHODS flow_read
    IMPORTING
      document TYPE string
    EXPORTING
      links    TYPE ty_t_link
      messages TYPE string_table.

ENDINTERFACE.
