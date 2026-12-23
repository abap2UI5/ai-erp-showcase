"! What the process "Count bin" (zcerp_cl_ewm_mob_low) needs of the
"! warehouse. The process knows this interface only, so it runs under ABAP
"! Unit with a test double; the implementation that asks EWM through
"! business-api is zcerp_cl_ewm_mob_low_backend.
INTERFACE zcerp_if_ewm_mob_low_backend
  PUBLIC.

  "! a quantity: up to 15 digits before and 6 after the decimal point
  TYPES ty_quantity TYPE p LENGTH 16 DECIMALS 6.

  TYPES:
    "! the book quantity of one product on a bin, loose and in handling units
    BEGIN OF ty_s_stock,
      product  TYPE string,
      quantity TYPE ty_quantity,
      "! internal format
      unit     TYPE string,
    END OF ty_s_stock.
  TYPES ty_t_stock TYPE STANDARD TABLE OF ty_s_stock WITH EMPTY KEY.

  TYPES:
    "! a count to enter
    BEGIN OF ty_s_count,
      bin       TYPE string,
      "! initial: the whole bin, only for a zero count
      product   TYPE string,
      "! the bin (or the product on it) is empty
      zero      TYPE abap_bool,
      quantity  TYPE ty_quantity,
      "! initial: the base unit of the product
      unit      TYPE string,
      "! the physical inventory procedure of a document to create
      procedure TYPE string,
      "! an active item to count - initial: a document is created
      s_item    TYPE zcerp_if_ewm_mob_pi_backend=>ty_s_item,
    END OF ty_s_count.

  TYPES:
    "! what a posting reports
    BEGIN OF ty_s_result,
      "! nothing was posted
      is_error  TYPE abap_bool,
      "! the physical inventory document counted
      document  TYPE string,
      "! the messages of the backend, as text
      t_message TYPE string_table,
    END OF ty_s_result.

  "! The book stock of a bin, one row per product and unit.
  "! @raising z2ui5_cx_mob_error | the stock could not be read
  METHODS read_stock
    IMPORTING
      iv_warehouse  TYPE string
      iv_bin        TYPE string
    RETURNING
      VALUE(result) TYPE ty_t_stock
    RAISING
      z2ui5_cx_mob_error.

  "! The physical inventory items of a bin, of every status.
  "! @raising z2ui5_cx_mob_error | they could not be read
  METHODS read_items
    IMPORTING
      iv_warehouse  TYPE string
      iv_bin        TYPE string
    RETURNING
      VALUE(result) TYPE zcerp_if_ewm_mob_pi_backend=>ty_t_item
    RAISING
      z2ui5_cx_mob_error.

  "! Enters a count: in the active item given, else in a physical inventory
  "! document created for the bin (and product) - one commit; on an error
  "! nothing stays, not even the document.
  METHODS count
    IMPORTING
      iv_warehouse  TYPE string
      is_count      TYPE ty_s_count
    RETURNING
      VALUE(result) TYPE ty_s_result.

ENDINTERFACE.
