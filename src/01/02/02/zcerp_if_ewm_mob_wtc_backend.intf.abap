"! What the process "Create warehouse task" (zcerp_cl_ewm_mob_wtc) needs of
"! the warehouse. The process knows this interface only, so it runs under
"! ABAP Unit with a test double; the implementation that asks EWM through
"! business-api is zcerp_cl_ewm_mob_wtc_backend.
INTERFACE zcerp_if_ewm_mob_wtc_backend
  PUBLIC.

  "! a quantity: up to 15 digits before and 6 after the decimal point
  TYPES ty_quantity TYPE p LENGTH 16 DECIMALS 6.

  TYPES:
    "! one stock item of a product on a storage bin
    BEGIN OF ty_s_item,
      "! the product number, as the warehouse shows it
      product  TYPE string,
      "! the handling unit the stock is packed in - initial: loose on the bin
      hu       TYPE string,
      batch    TYPE string,
      "! the stock type
      cat      TYPE string,
      quantity TYPE ty_quantity,
      "! the unit of the quantity, internal format
      unit     TYPE string,
    END OF ty_s_item.
  TYPES ty_t_item TYPE STANDARD TABLE OF ty_s_item WITH EMPTY KEY.

  TYPES:
    "! what a posting reports
    BEGIN OF ty_s_result,
      "! nothing was posted
      is_error  TYPE abap_bool,
      "! the warehouse task - initial on an error
      task      TYPE string,
      "! the messages of the backend, as text
      t_message TYPE string_table,
    END OF ty_s_result.

  TYPES:
    "! a quantity of a product to move
    BEGIN OF ty_s_move,
      process_type TYPE string,
      product      TYPE string,
      batch        TYPE string,
      quantity     TYPE ty_quantity,
      unit         TYPE string,
      source_bin   TYPE string,
      dest_bin     TYPE string,
    END OF ty_s_move.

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
  "! @parameter iv_hu   | the handling unit identification, as scanned
  "! @parameter result  | initial: the handling unit is on no bin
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

  "! The open warehouse tasks that take the handling unit as their source.
  "! @parameter result | the task numbers - empty: none
  "! @raising z2ui5_cx_mob_error | they could not be read
  METHODS read_open_tasks
    IMPORTING
      iv_warehouse  TYPE string
      iv_hu         TYPE string
    RETURNING
      VALUE(result) TYPE string_table
    RAISING
      z2ui5_cx_mob_error.

  "! Creates a warehouse task that moves the handling unit to the bin and
  "! confirms it at once, then commits; rolls back on an error.
  METHODS move_hu
    IMPORTING
      iv_warehouse    TYPE string
      iv_hu           TYPE string
      iv_process_type TYPE string
      iv_dest_bin     TYPE string
    RETURNING
      VALUE(result)   TYPE ty_s_result.

  "! Creates a warehouse task that moves a quantity of a product loose from
  "! one bin to another and confirms it at once, then commits; rolls back
  "! on an error.
  METHODS move_product
    IMPORTING
      iv_warehouse  TYPE string
      is_move       TYPE ty_s_move
    RETURNING
      VALUE(result) TYPE ty_s_result.

ENDINTERFACE.
