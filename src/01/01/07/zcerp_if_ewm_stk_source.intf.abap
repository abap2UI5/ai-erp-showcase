"! <p class="shorttext synchronized" lang="en">Stock in the warehouse - data source</p>
"!
"! What the stock search of a warehouse needs to know, and nothing about
"! where it comes from. <em>zcerp_cl_ewm_stk_source_live</em> reads EWM
"! through business-api - the system, or with source=demo the sample
"! warehouse of its mock. A test puts its own double behind the interface.
"!
"! Besides reading, the source knows the serial numbers of a quant and
"! takes stock out of the warehouse: an unplanned goods issue to
"! consumption, to a storage location outside the warehouse or to a cost
"! centre.
"!
"! What a scan is - a product, a batch, a handling unit or a bin - the app
"! asks the scan engine of the mobile framework; the source hands it the
"! lookup that knows the warehouse.
INTERFACE zcerp_if_ewm_stk_source
  PUBLIC.

  "! A quantity in the unit of a quant
  TYPES ty_quantity TYPE p LENGTH 13 DECIMALS 3.

  " One quant: what lies where, whose it is and how much of it
  TYPES:
    BEGIN OF ty_s_quant,
      storage_type  TYPE string,
      bin           TYPE string,
      handling_unit TYPE string,
      product       TYPE string,
      description   TYPE string,
      batch         TYPE string,
      " the stock type: F2 unrestricted, Q4 in quality inspection, B6 blocked ...
      stock_type    TYPE string,
      owner         TYPE string,
      " the shelf life expiration date - initial: none
      best_before   TYPE d,
      quantity      TYPE ty_quantity,
      unit          TYPE string,
    END OF ty_s_quant.
  TYPES ty_t_quant TYPE STANDARD TABLE OF ty_s_quant WITH EMPTY KEY.

  CONSTANTS:
    "! Where stock goes that is taken out of the warehouse
    BEGIN OF c_target,
      "! used up: scrapped without an account assignment of its own
      consumption TYPE string VALUE `CONSUMPTION`,
      "! to a storage location that is not managed in the warehouse
      location    TYPE string VALUE `LOCATION`,
      "! to a cost centre
      cost_center TYPE string VALUE `COST_CENTER`,
    END OF c_target.

  " What is taken out of a quant, and where it goes
  TYPES:
    BEGIN OF ty_s_issue,
      "! a value of c_target
      target   TYPE string,
      "! the storage location or the cost centre of the target
      object   TYPE string,
      quantity TYPE ty_quantity,
      "! the serial numbers of the quantity, for a product that has them
      serials  TYPE string_table,
      "! a text that goes with the posting
      text     TYPE string,
    END OF ty_s_issue.

  "! The lookup the scan engine asks what a scanned value is
  "! (z2ui5_cl_mob_scan_classify)
  METHODS lookup
    RETURNING
      VALUE(result) TYPE REF TO z2ui5_if_mob_lookup.

  "! The stock of a product, by bin and handling unit
  "! @parameter batch    | the batch - initial: every batch
  "! @parameter messages | what went wrong, as texts - then quants is empty
  METHODS product_read
    IMPORTING
      warehouse TYPE string
      product   TYPE string
      batch     TYPE string OPTIONAL
    EXPORTING
      quants    TYPE ty_t_quant
      messages  TYPE string_table.

  "! The stock of a batch, of whatever product
  "! @parameter messages | what went wrong, as texts - then quants is empty
  METHODS batch_read
    IMPORTING
      warehouse TYPE string
      batch     TYPE string
    EXPORTING
      quants    TYPE ty_t_quant
      messages  TYPE string_table.

  "! What a handling unit holds
  "! @parameter messages | what went wrong, as texts - then quants is empty
  METHODS hu_read
    IMPORTING
      warehouse     TYPE string
      handling_unit TYPE string
    EXPORTING
      quants        TYPE ty_t_quant
      messages      TYPE string_table.

  "! Everything that lies on a storage bin, in handling units or loose
  "! @parameter messages | what went wrong, as texts - then quants is empty
  METHODS bin_read
    IMPORTING
      warehouse TYPE string
      bin       TYPE string
    EXPORTING
      quants    TYPE ty_t_quant
      messages  TYPE string_table.

  "! The serial numbers of the stock of a quant - empty when its product has
  "! none in the warehouse
  "! @parameter messages | what went wrong, as texts - then serials is empty
  METHODS serials_read
    IMPORTING
      warehouse TYPE string
      quant     TYPE ty_s_quant
    EXPORTING
      serials   TYPE string_table
      messages  TYPE string_table.

  "! Takes a quantity of a quant out of the warehouse
  "! @parameter document | the warehouse document of the posting
  "! @parameter messages | what the system says, as texts
  "! @parameter is_error | nothing was posted
  METHODS issue_post
    IMPORTING
      warehouse TYPE string
      quant     TYPE ty_s_quant
      issue     TYPE ty_s_issue
    EXPORTING
      document  TYPE string
      messages  TYPE string_table
      is_error  TYPE abap_bool.

ENDINTERFACE.
