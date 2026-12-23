"! What the production apps need from the system. The application
"! implements it on its production orders and handling units; the apps
"! know this interface only, so they run under ABAP Unit and on the sample
"! data without any system.
"!
"! Production asks for no warehouse number (c_area is an area without
"! one): where the user works - the plant - is known to the application,
"! from the settings of the user for example.
"!
"! The two postings are separate calls with a COMMIT each, as they are in
"! the system. That is why the handling unit says how far it got
"! (confirmed, received): an attempt that broke off between the two is
"! continued, not repeated.
INTERFACE z2ui5_if_mob_pp_backend
  PUBLIC.

  "! the area of the start screen the production apps belong to
  CONSTANTS c_area TYPE string VALUE `PP`.

  TYPES:
    "! a handling unit packed in production
    BEGIN OF ty_s_hu,
      hu           TYPE string,
      "! not packed into another handling unit
      top_level    TYPE abap_bool,
      "! the production order it was packed for - initial: none
      order        TYPE string,
      product      TYPE string,
      product_text TYPE string,
      "! in plain notation with a decimal point
      quantity     TYPE string,
      unit         TYPE string,
      "! its quantity is confirmed to the order as yield
      confirmed    TYPE abap_bool,
      "! its goods receipt is posted
      received     TYPE abap_bool,
    END OF ty_s_hu.

  "! A handling unit, as it is now.
  "! @parameter result      | hu initial: the system does not know it
  "! @raising z2ui5_cx_mob_error | the system could not be asked
  METHODS hu_read
    IMPORTING
      iv_hu         TYPE clike
    RETURNING
      VALUE(result) TYPE ty_s_hu
    RAISING
      z2ui5_cx_mob_error.

  "! Whether the production order exists and may be confirmed.
  METHODS order_exists
    IMPORTING
      iv_order      TYPE clike
    RETURNING
      VALUE(result) TYPE abap_bool
    RAISING
      z2ui5_cx_mob_error.

  "! Confirms the quantity of the handling unit to its production order as
  "! yield: one confirmation and its COMMIT. Which operation is confirmed
  "! is the business of the application. Safe to call again with the same
  "! attempt id - the yield is not confirmed twice.
  "! @parameter iv_attempt | z2ui5_if_mob_types=>ty_s_context-attempt_id
  "! @parameter result     | the number of the confirmation
  "! @raising z2ui5_cx_mob_error | nothing was confirmed, and why
  METHODS confirm
    IMPORTING
      iv_hu         TYPE clike
      iv_attempt    TYPE clike
    RETURNING
      VALUE(result) TYPE string
    RAISING
      z2ui5_cx_mob_error.

  "! Posts the goods receipt of the handling unit from its production
  "! order, and its COMMIT. Safe to call again with the same attempt id.
  "! @parameter iv_attempt | z2ui5_if_mob_types=>ty_s_context-attempt_id
  "! @parameter result     | the number of the material document
  "! @raising z2ui5_cx_mob_error | nothing was received, and why
  METHODS goods_receipt
    IMPORTING
      iv_hu         TYPE clike
      iv_attempt    TYPE clike
    RETURNING
      VALUE(result) TYPE string
    RAISING
      z2ui5_cx_mob_error.

ENDINTERFACE.
