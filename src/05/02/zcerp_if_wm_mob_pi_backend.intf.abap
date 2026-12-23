"! What the process "Physical inventory count" (zcerp_cl_wm_mob_pi) needs of
"! the warehouse. The process knows this interface only, so it runs under
"! ABAP Unit with a test double; the implementation that reaches LE-WM
"! through business-api is zcerp_cl_wm_mob_pi_backend.
INTERFACE zcerp_if_wm_mob_pi_backend
  PUBLIC.

  "! a quantity: up to 15 digits before and 6 after the decimal point
  TYPES ty_quantity TYPE p LENGTH 16 DECIMALS 6.

  TYPES:
    "! an item of an inventory document: one quant to count, or a bin that
    "! is to be confirmed empty
    BEGIN OF ty_s_item,
      "! the inventory document and its item
      document     TYPE string,
      item         TYPE string,
      storage_type TYPE string,
      bin          TYPE string,
      "! initial: the bin is expected empty
      material     TYPE string,
      plant        TYPE string,
      batch        TYPE string,
      "! the stock category (BESTQ)
      category     TYPE string,
      su           TYPE string,
      "! the book quantity when the document was activated
      book         TYPE ty_quantity,
      unit         TYPE string,
      "! abap_true: counted already - not to be counted again here
      counted      TYPE abap_bool,
    END OF ty_s_item.
  TYPES ty_t_item TYPE STANDARD TABLE OF ty_s_item WITH EMPTY KEY.

  TYPES:
    "! the count of one item
    BEGIN OF ty_s_count,
      document TYPE string,
      item     TYPE string,
      material TYPE string,
      plant    TYPE string,
      batch    TYPE string,
      category TYPE string,
      su       TYPE string,
      quantity TYPE ty_quantity,
      unit     TYPE string,
      "! abap_true: counted nothing - the zero count
      zero     TYPE abap_bool,
    END OF ty_s_count.

  "! The items of the active inventory documents on a bin, counted or not.
  "! @parameter iv_bin      | the bin, as scanned
  "! @parameter et_item     | empty: no inventory runs on the bin
  "! @parameter ev_is_error | the items could not be read
  "! @parameter et_message  | the messages of the backend, as text
  METHODS read_items
    IMPORTING
      iv_warehouse TYPE string
      iv_bin       TYPE string
    EXPORTING
      et_item      TYPE ty_t_item
      ev_is_error  TYPE abap_bool
      et_message   TYPE string_table.

  "! Enters the count of an item and commits.
  "! @parameter ev_is_error | nothing was entered
  "! @parameter et_message  | the messages of the backend, as text
  METHODS count
    IMPORTING
      iv_warehouse TYPE string
      is_count     TYPE ty_s_count
    EXPORTING
      ev_is_error  TYPE abap_bool
      et_message   TYPE string_table.

ENDINTERFACE.
