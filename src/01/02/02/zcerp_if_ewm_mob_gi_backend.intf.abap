"! What the process "Goods issue" (zcerp_cl_ewm_mob_gi) needs of the
"! warehouse - read_components and consume for the consumption to a
"! manufacturing order only. The process knows this interface only, so it runs under ABAP
"! Unit with a test double; the implementation that asks EWM through
"! business-api is zcerp_cl_ewm_mob_gi_backend.
INTERFACE zcerp_if_ewm_mob_gi_backend
  PUBLIC.

  "! a GUID of EWM (RAW 16) - the stock item
  TYPES ty_guid TYPE x LENGTH 16.
  "! a quantity: up to 15 digits before and 6 after the decimal point
  TYPES ty_quantity TYPE p LENGTH 16 DECIMALS 6.

  TYPES:
    "! one stock item of a product on a storage bin
    BEGIN OF ty_s_item,
      "! what identifies the stock item for the posting (GUID_STOCK)
      guid_stock TYPE ty_guid,
      "! the product number, as the warehouse shows it
      product    TYPE string,
      "! the handling unit the stock is packed in - initial: loose on the bin
      hu         TYPE string,
      batch      TYPE string,
      quantity   TYPE ty_quantity,
      "! the unit of the quantity, internal format
      unit       TYPE string,
    END OF ty_s_item.
  TYPES ty_t_item TYPE STANDARD TABLE OF ty_s_item WITH EMPTY KEY.

  TYPES:
    "! what is issued
    BEGIN OF ty_s_issue,
      "! the stock item, as read_items( ) returned it
      guid_stock       TYPE ty_guid,
      quantity         TYPE ty_quantity,
      "! internal format, the unit of the stock item
      unit             TYPE string,
      "! the account assignment category - initial: scrapping without
      "! account assignment
      account_category TYPE string,
      "! the cost center or order - with account_category
      account          TYPE string,
      "! the reason of the goods issue - initial: none
      reason           TYPE string,
    END OF ty_s_issue.

  TYPES:
    "! a component of a manufacturing order: an item of its production
    "! material request, staged at the production supply area
    BEGIN OF ty_s_component,
      "! the production material request and its item, as the warehouse
      "! shows them
      request TYPE string,
      item    TYPE string,
      "! the manufacturing order, as the warehouse shows it
      order   TYPE string,
      "! the product number, as the warehouse shows it
      product TYPE string,
      batch   TYPE string,
      "! the bin of the production supply area it is staged on
      bin     TYPE string,
      "! the handling unit it is staged in - initial: loose
      hu      TYPE string,
      "! the quantity staged on the bin
      staged  TYPE ty_quantity,
      "! what is still to be consumed for the order: planned less consumed
      open    TYPE ty_quantity,
      "! the unit of both, internal format
      unit    TYPE string,
    END OF ty_s_component.
  TYPES ty_t_component TYPE STANDARD TABLE OF ty_s_component WITH EMPTY KEY.

  "! The stock items of a product on a storage bin - loose and in handling
  "! units on the bin - read from the database.
  "! @parameter iv_warehouse | the warehouse number
  "! @parameter iv_bin       | the storage bin, as scanned
  "! @parameter iv_product   | the product number, as scanned
  "! @parameter et_item      | empty: the product is not on the bin, or
  "!                           ev_is_error is set
  "! @parameter ev_is_error  | the stock could not be read
  "! @parameter et_message   | the messages of the backend, as text
  METHODS read_items
    IMPORTING
      iv_warehouse TYPE string
      iv_bin       TYPE string
      iv_product   TYPE string
    EXPORTING
      et_item      TYPE ty_t_item
      ev_is_error  TYPE abap_bool
      et_message   TYPE string_table.

  "! Posts the goods issue of a quantity of one stock item - to the
  "! account assignment, or as scrapping - and commits; rolls back on an
  "! error.
  "! @parameter iv_product  | the product of the stock item, for the
  "!                          search of the stock item
  "! @parameter is_issue    | quantity greater than zero
  "! @parameter ev_document | the warehouse document - initial on an error
  "! @parameter ev_is_error | nothing was posted
  "! @parameter et_message  | the messages of the backend, as text
  METHODS issue
    IMPORTING
      iv_warehouse TYPE string
      iv_product   TYPE string
      is_issue     TYPE ty_s_issue
    EXPORTING
      ev_document  TYPE string
      ev_is_error  TYPE abap_bool
      et_message   TYPE string_table.

  "! The components of a manufacturing order, read from the database.
  "! @parameter iv_order     | the manufacturing order, as scanned
  "! @parameter et_component | empty: the order has no production material
  "!                           request in the warehouse, or ev_is_error is set
  METHODS read_components
    IMPORTING
      iv_warehouse TYPE string
      iv_order     TYPE string
    EXPORTING
      et_component TYPE ty_t_component
      ev_is_error  TYPE abap_bool
      et_message   TYPE string_table.

  "! Posts the consumption of a quantity of a component for its
  "! manufacturing order and commits; rolls back on an error.
  "! @parameter is_component | as read_components( ) returned it
  "! @parameter iv_quantity  | greater than zero, in the unit of the component
  METHODS consume
    IMPORTING
      iv_warehouse TYPE string
      is_component TYPE ty_s_component
      iv_quantity  TYPE ty_quantity
    EXPORTING
      ev_is_error  TYPE abap_bool
      et_message   TYPE string_table.

ENDINTERFACE.
