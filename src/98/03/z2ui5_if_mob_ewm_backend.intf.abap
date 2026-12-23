"! What the warehouse apps (stock information, move a handling unit) need
"! from the system. The application implements it on its warehouse
"! management; the apps know this interface only, so they run under ABAP
"! Unit and on the sample data without any system.
INTERFACE z2ui5_if_mob_ewm_backend
  PUBLIC.

  "! the area of the start screen the warehouse apps belong to - the one
  "! that asks for the warehouse number
  CONSTANTS c_area TYPE string VALUE `EWM`.

  TYPES:
    BEGIN OF ty_s_hu,
      hu       TYPE string,
      bin      TYPE string,
      product  TYPE string,
      "! in plain notation with a decimal point
      quantity TYPE string,
      unit     TYPE string,
    END OF ty_s_hu.
  TYPES ty_t_hu TYPE STANDARD TABLE OF ty_s_hu WITH EMPTY KEY.

  "! Whether the bin exists in the warehouse.
  METHODS bin_exists
    IMPORTING
      iv_warehouse  TYPE clike
      iv_bin        TYPE clike
    RETURNING
      VALUE(result) TYPE abap_bool
    RAISING
      z2ui5_cx_mob_error.

  "! The text of a product.
  "! @parameter result | initial: the warehouse does not know the product
  METHODS product_text
    IMPORTING
      iv_warehouse  TYPE clike
      iv_product    TYPE clike
    RETURNING
      VALUE(result) TYPE string
    RAISING
      z2ui5_cx_mob_error.

  "! A handling unit.
  "! @parameter result | hu initial: the warehouse does not know it
  METHODS hu_read
    IMPORTING
      iv_warehouse  TYPE clike
      iv_hu         TYPE clike
    RETURNING
      VALUE(result) TYPE ty_s_hu
    RAISING
      z2ui5_cx_mob_error.

  "! The handling units on a bin, or with a product.
  METHODS hus_where
    IMPORTING
      iv_warehouse  TYPE clike
      iv_bin        TYPE clike OPTIONAL
      iv_product    TYPE clike OPTIONAL
    RETURNING
      VALUE(result) TYPE ty_t_hu
    RAISING
      z2ui5_cx_mob_error.

  "! Moves a handling unit to another bin: one task, created and
  "! confirmed, and its COMMIT. Safe to call again with the same attempt
  "! id - the handling unit is not moved twice.
  "! @parameter iv_attempt | z2ui5_if_mob_types=>ty_s_context-attempt_id
  "! @parameter result     | the number of the task that moved it
  "! @raising z2ui5_cx_mob_error | nothing was moved, and why
  METHODS hu_move
    IMPORTING
      iv_warehouse  TYPE clike
      iv_hu         TYPE clike
      iv_bin        TYPE clike
      iv_attempt    TYPE clike
    RETURNING
      VALUE(result) TYPE string
    RAISING
      z2ui5_cx_mob_error.

ENDINTERFACE.
