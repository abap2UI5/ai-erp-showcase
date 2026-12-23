"! What the process "Repack" (zcerp_cl_ewm_mob_repack) needs of the warehouse.
"! The process knows this interface only, so it runs under ABAP Unit with a
"! test double; the implementation that asks EWM through business-api is
"! zcerp_cl_ewm_mob_rp_backend.
INTERFACE zcerp_if_ewm_mob_rp_backend
  PUBLIC.

  "! a GUID of EWM (RAW 16) - the stock item of a handling unit
  TYPES ty_guid TYPE x LENGTH 16.
  "! a quantity: up to 15 digits before and 6 after the decimal point
  TYPES ty_quantity TYPE p LENGTH 16 DECIMALS 6.

  TYPES:
    "! one stock item of a handling unit
    BEGIN OF ty_s_item,
      "! what identifies the stock item for the repack (GUID_STOCK)
      guid_stock TYPE ty_guid,
      "! the product number
      product    TYPE string,
      batch      TYPE string,
      quantity   TYPE ty_quantity,
      "! the unit of the quantity, internal format
      unit       TYPE string,
    END OF ty_s_item.
  TYPES ty_t_item TYPE STANDARD TABLE OF ty_s_item WITH EMPTY KEY.

  "! The stock items of a handling unit itself - not those of handling
  "! units packed into it.
  "! @parameter iv_warehouse | the warehouse number
  "! @parameter iv_hu        | the handling unit identification, as scanned
  "! @parameter iv_fresh     | abap_true: the handling unit buffer of the
  "!                           session is dropped first, so the items come
  "!                           from the database. Only when no LUW is open
  "! @parameter et_item      | empty: an empty handling unit, or ev_is_error
  "! @parameter ev_is_error  | the handling unit does not exist or could
  "!                           not be read
  "! @parameter et_message   | the messages of the backend, as text
  METHODS read_items
    IMPORTING
      iv_warehouse TYPE string
      iv_hu        TYPE string
      iv_fresh     TYPE abap_bool DEFAULT abap_false
    EXPORTING
      et_item      TYPE ty_t_item
      ev_is_error  TYPE abap_bool
      et_message   TYPE string_table.

  "! Locks a handling unit exclusively for this session, until unlock( ).
  "! @parameter ev_is_error | not locked - someone else holds the lock
  "! @parameter et_message  | the messages of the backend, as text
  METHODS lock
    IMPORTING
      iv_warehouse TYPE string
      iv_hu        TYPE string
    EXPORTING
      ev_is_error  TYPE abap_bool
      et_message   TYPE string_table.

  "! Releases the lock of lock( ). Never fails visibly: a lock that is
  "! gone already is no error.
  METHODS unlock
    IMPORTING
      iv_warehouse TYPE string
      iv_hu        TYPE string.

  "! Moves a quantity of one stock item from one handling unit into
  "! another and commits; rolls back on an error.
  "! @parameter iv_guid_stock | the stock item of the source handling unit
  "! @parameter iv_quantity   | the quantity to move, greater than zero
  "! @parameter iv_unit       | its unit, internal format
  "! @parameter ev_is_error   | nothing was posted
  "! @parameter et_message    | the messages of the backend, as text
  METHODS repack
    IMPORTING
      iv_warehouse  TYPE string
      iv_source_hu  TYPE string
      iv_dest_hu    TYPE string
      iv_guid_stock TYPE ty_guid
      iv_quantity   TYPE ty_quantity
      iv_unit       TYPE string
    EXPORTING
      ev_is_error   TYPE abap_bool
      et_message    TYPE string_table.

ENDINTERFACE.
