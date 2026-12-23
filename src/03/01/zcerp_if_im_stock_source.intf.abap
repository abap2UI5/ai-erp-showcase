"! <p class="shorttext synchronized" lang="en">Stock overview - data source</p>
"!
"! What the stock overview needs to know about the stock of materials, and
"! nothing about where it comes from. <em>zcerp_cl_im_stock_source_live</em>
"! reads the stock through business-api - of the system, or of the sample
"! data of its mock. Where a storage location is managed in EWM, the source
"! names its warehouse and reads where the material lies there.
INTERFACE zcerp_if_im_stock_source
  PUBLIC .

  "! A quantity in the base unit of a material
  TYPES ty_quantity TYPE p LENGTH 13 DECIMALS 3.

  " What the user is looking for - an empty range does not restrict.
  " material, plant, location and batch are ranges of a select-option
  " (values in upper case, patterns with *)
  TYPES:
    BEGIN OF ty_s_filter,
      material TYPE zabaputil_cl_util_util_context=>ty_t_range,
      plant    TYPE zabaputil_cl_util_util_context=>ty_t_range,
      location TYPE zabaputil_cl_util_util_context=>ty_t_range,
      batch    TYPE zabaputil_cl_util_util_context=>ty_t_range,
      " special stock as well: sales order, project, consignment, at the
      " vendor, at the customer
      special  TYPE abap_bool,
      " rows without any quantity as well
      zero     TYPE abap_bool,
    END OF ty_s_filter.

  " One row of stock: where it is, whose it is and how much of it
  TYPES:
    BEGIN OF ty_s_stock,
      material     TYPE string,
      description  TYPE string,
      plant        TYPE string,
      location     TYPE string,
      batch        TYPE string,
      " the special stock indicator - initial: the plant's own stock
      special      TYPE string,
      " whose special stock it is - one of these is filled
      sales_order  TYPE string,
      sales_item   TYPE string,
      wbs_element  TYPE string,
      vendor       TYPE string,
      customer     TYPE string,
      unrestricted TYPE ty_quantity,
      inspection   TYPE ty_quantity,
      blocked      TYPE ty_quantity,
      unit         TYPE string,
      " the EWM warehouse number the storage location belongs to -
      " initial: the storage location is not managed in EWM
      warehouse    TYPE string,
    END OF ty_s_stock.
  TYPES ty_t_stock TYPE STANDARD TABLE OF ty_s_stock WITH EMPTY KEY.

  " One quant of a material in an EWM warehouse: where it lies
  TYPES:
    BEGIN OF ty_s_ewm,
      warehouse     TYPE string,
      storage_type  TYPE string,
      bin           TYPE string,
      handling_unit TYPE string,
      batch         TYPE string,
      stock_type    TYPE string,
      quantity      TYPE ty_quantity,
      unit          TYPE string,
    END OF ty_s_ewm.
  TYPES ty_t_ewm TYPE STANDARD TABLE OF ty_s_ewm WITH EMPTY KEY.

  "! The stock that matches the filter, by material, plant, storage
  "! location and batch
  "! @parameter messages | what went wrong, as texts - then stock is empty
  METHODS stock_read
    IMPORTING
      filter   TYPE ty_s_filter
    EXPORTING
      stock    TYPE ty_t_stock
      messages TYPE string_table.

  "! Where a material lies in an EWM warehouse: its quants by storage type
  "! and storage bin
  "! @parameter warehouse | the EWM warehouse number, as a stock row names it
  "! @parameter batch     | the batch - initial: every batch
  "! @parameter messages  | what went wrong, as texts - then quants is empty
  METHODS ewm_read
    IMPORTING
      warehouse TYPE string
      material  TYPE string
      batch     TYPE string OPTIONAL
    EXPORTING
      quants    TYPE ty_t_ewm
      messages  TYPE string_table.

ENDINTERFACE.
