"! What the process "Physical inventory count" (zcerp_cl_ewm_mob_pi_count) needs
"! of the warehouse. The process knows this interface only, so it runs
"! under ABAP Unit with a test double; the implementation that asks EWM
"! through business-api is zcerp_cl_ewm_mob_pi_backend. Nothing is buffered
"! here: zcerp_cl_ewm_mob_pi_reader keeps the reads of one roundtrip.
INTERFACE zcerp_if_ewm_mob_pi_backend
  PUBLIC.

  CONSTANTS:
    "! the status of a physical inventory item (values of the EWM domain
    "! /LIME/PI_STATUS as assumed - not checked on a system)
    BEGIN OF c_status,
      "! open: it may be counted
      active   TYPE string VALUE `ACTI`,
      "! created and not activated: it cannot be counted yet
      inactive TYPE string VALUE `INAC`,
      counted  TYPE string VALUE `COUN`,
      posted   TYPE string VALUE `POST`,
    END OF c_status.

  TYPES:
    "! one item of a physical inventory document
    BEGIN OF ty_s_item,
      doc_number TYPE string,
      doc_year   TYPE string,
      item_no    TYPE string,
      "! a value of c_status, or another status of EWM
      status     TYPE string,
      "! the storage bin the item counts
      bin        TYPE string,
      "! the product number - initial: the item counts the whole bin
      product    TYPE string,
      "! the handling unit - initial: the item names none
      hu         TYPE string,
    END OF ty_s_item.
  TYPES ty_t_item TYPE STANDARD TABLE OF ty_s_item WITH EMPTY KEY.

  TYPES:
    "! what was counted for one item: a quantity of a product, or a
    "! handling unit found complete
    BEGIN OF ty_s_count,
      product  TYPE string,
      hu       TYPE string,
      "! in plain notation with a decimal point - initial for a handling unit
      quantity TYPE string,
      "! initial: the base unit of the product
      unit     TYPE string,
    END OF ty_s_count.

  TYPES:
    BEGIN OF ty_s_result,
      "! nothing was counted
      is_error  TYPE abap_bool,
      "! the messages of the backend, as text
      t_message TYPE string_table,
    END OF ty_s_result.

  "! The items of physical inventory documents that count a storage bin,
  "! whatever their status, read from the database.
  "! @parameter result      | empty: no document names the bin
  "! @raising z2ui5_cx_mob_error | the documents could not be read
  METHODS read_items
    IMPORTING
      iv_warehouse  TYPE string
      iv_bin        TYPE string
    RETURNING
      VALUE(result) TYPE ty_t_item
    RAISING
      z2ui5_cx_mob_error.

  "! Enters the count of one item and commits; rolls back on an error.
  "! The item is not checked for its status here - the caller reads the
  "! items again right before and passes an active one, so an item that is
  "! already counted is not counted twice.
  "! @parameter is_item     | an item read_items returned, status active
  "! @parameter is_count    | what was counted: a handling unit counts as
  "!                          complete, else a quantity of a product
  "! @parameter result      | is_error: nothing was counted
  "! @raising z2ui5_cx_mob_error | the count could not be attempted at all (the
  "!                          quantity is not a number, the product or its
  "!                          base unit is not known)
  METHODS enter_count
    IMPORTING
      iv_warehouse  TYPE string
      is_item       TYPE ty_s_item
      is_count      TYPE ty_s_count
    RETURNING
      VALUE(result) TYPE ty_s_result
    RAISING
      z2ui5_cx_mob_error.

ENDINTERFACE.
