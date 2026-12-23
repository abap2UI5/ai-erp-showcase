"! What the stock information shows beyond the handling units: stock that
"! lies loose on a bin, and a handling unit that holds more than one
"! product. A companion of z2ui5_if_mob_ewm_backend - a backend that
"! implements it as well is asked for its stock quant by quant
"! (z2ui5_cl_mob_ewm_stock_info); a backend without it is shown with the
"! handling units of z2ui5_if_mob_ewm_backend alone.
INTERFACE z2ui5_if_mob_ewm_stock
  PUBLIC.

  TYPES:
    "! one quant: a quantity of a product on a bin, in a handling unit or
    "! loose
    BEGIN OF ty_s_stock,
      bin      TYPE string,
      "! initial: loose on the bin
      hu       TYPE string,
      product  TYPE string,
      "! in plain notation with a decimal point
      quantity TYPE string,
      unit     TYPE string,
    END OF ty_s_stock.
  TYPES ty_t_stock TYPE STANDARD TABLE OF ty_s_stock WITH EMPTY KEY.

  "! The stock on a bin, in a handling unit or of a product: one row per
  "! quant, loose and in handling units. One of bin, handling unit and
  "! product is given.
  "! @parameter iv_hu       | the stock in the handling unit; every row
  "!                          names the bin the handling unit is on
  "! @parameter result      | empty: there is no such stock
  "! @raising z2ui5_cx_mob_error | the stock could not be read
  METHODS stock_where
    IMPORTING
      iv_warehouse  TYPE clike
      iv_bin        TYPE clike OPTIONAL
      iv_hu         TYPE clike OPTIONAL
      iv_product    TYPE clike OPTIONAL
    RETURNING
      VALUE(result) TYPE ty_t_stock
    RAISING
      z2ui5_cx_mob_error.

ENDINTERFACE.
