"! What the process "Change stock type" (zcerp_cl_ewm_mob_chg) needs of the
"! warehouse. The process knows this interface only, so it runs under ABAP
"! Unit with a test double; the implementation that asks EWM through
"! business-api is zcerp_cl_ewm_mob_chg_backend.
INTERFACE zcerp_if_ewm_mob_chg_backend
  PUBLIC.

  "! a quantity: up to 15 digits before and 6 after the decimal point
  TYPES ty_quantity TYPE p LENGTH 16 DECIMALS 6.

  TYPES:
    "! one stock item (quant) of a product on a storage bin
    BEGIN OF ty_s_item,
      "! the quant and where it lies - handed back to change( ) unchanged
      guid_stock  TYPE xstring,
      guid_parent TYPE xstring,
      "! the product number, as the warehouse shows it
      product     TYPE string,
      "! the handling unit the stock is packed in - initial: loose on the bin
      hu          TYPE string,
      batch       TYPE string,
      "! the stock type
      cat         TYPE string,
      quantity    TYPE ty_quantity,
      "! the unit of the quantity, internal format
      unit        TYPE string,
    END OF ty_s_item.
  TYPES ty_t_item TYPE STANDARD TABLE OF ty_s_item WITH EMPTY KEY.

  TYPES:
    "! what a posting reports
    BEGIN OF ty_s_result,
      "! nothing was posted
      is_error  TYPE abap_bool,
      "! the warehouse document - initial on an error
      document  TYPE string,
      "! the messages of the backend, as text
      t_message TYPE string_table,
    END OF ty_s_result.

  "! The stock items of a product on a storage bin - loose and in handling
  "! units on the bin - read from the database.
  "! @parameter iv_bin     | the storage bin, as scanned
  "! @parameter iv_product | the product number, as scanned
  "! @parameter result     | empty: the product is not on the bin
  "! @raising z2ui5_cx_mob_error | the stock could not be read
  METHODS read_items
    IMPORTING
      iv_warehouse  TYPE string
      iv_bin        TYPE string
      iv_product    TYPE string
    RETURNING
      VALUE(result) TYPE ty_t_item
    RAISING
      z2ui5_cx_mob_error.

  "! The storage bin a handling unit is on, read from the database.
  "! @parameter result | initial: the handling unit is on no bin
  "! @raising z2ui5_cx_mob_error | the handling unit does not exist or
  "!                         could not be read
  METHODS read_hu_bin
    IMPORTING
      iv_warehouse  TYPE string
      iv_hu         TYPE string
    RETURNING
      VALUE(result) TYPE string
    RAISING
      z2ui5_cx_mob_error.

  "! Changes the stock type of a quantity of one stock item - a posting
  "! change that leaves the stock where it is - then commits; rolls back on
  "! an error.
  "! @parameter is_item     | the stock item, as read_items( ) returned it
  "! @parameter iv_quantity | at most the quantity of the item, in its unit
  "! @parameter iv_cat      | the new stock type
  METHODS change
    IMPORTING
      iv_warehouse  TYPE string
      is_item       TYPE ty_s_item
      iv_quantity   TYPE ty_quantity
      iv_cat        TYPE string
    RETURNING
      VALUE(result) TYPE ty_s_result.

ENDINTERFACE.
