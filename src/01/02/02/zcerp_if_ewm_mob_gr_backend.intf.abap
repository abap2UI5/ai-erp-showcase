"! What the process "Goods receipt" (zcerp_cl_ewm_mob_gr) needs of the
"! warehouse. The process knows this interface only, so it runs under ABAP
"! Unit with a test double; the implementation that asks EWM through
"! business-api is zcerp_cl_ewm_mob_gr_backend.
INTERFACE zcerp_if_ewm_mob_gr_backend
  PUBLIC.

  "! a quantity: up to 15 digits before and 6 after the decimal point
  TYPES ty_quantity TYPE p LENGTH 16 DECIMALS 6.

  TYPES:
    "! an inbound delivery
    BEGIN OF ty_s_delivery,
      "! the delivery number, as the warehouse shows it
      delivery  TYPE string,
      "! the name of the ship-from party
      supplier  TYPE string,
      "! the door it is unloaded at
      door      TYPE string,
      "! the staging bay of the goods receipt - where a new handling unit
      "! is created
      stage_bin TYPE string,
    END OF ty_s_delivery.

  TYPES:
    "! an item of an inbound delivery
    BEGIN OF ty_s_item,
      "! the item number, as the warehouse shows it (10, 20 ...)
      item     TYPE string,
      "! the product number, as the warehouse shows it
      product  TYPE string,
      "! the batch the item is notified with - initial: none
      batch    TYPE string,
      "! the quantity notified
      quantity TYPE ty_quantity,
      "! the quantity received so far
      received TYPE ty_quantity,
      "! the unit of both, internal format
      unit     TYPE string,
    END OF ty_s_item.
  TYPES ty_t_item TYPE STANDARD TABLE OF ty_s_item WITH EMPTY KEY.

  TYPES:
    "! what is received
    BEGIN OF ty_s_receipt,
      item     TYPE string,
      quantity TYPE ty_quantity,
      "! internal format, the unit of the item
      unit     TYPE string,
      batch    TYPE string,
      "! the handling unit the quantity is packed into
      hu       TYPE string,
    END OF ty_s_receipt.

  "! An inbound delivery of the warehouse with its items, read from the
  "! database.
  "! @parameter iv_delivery | the delivery number, as scanned
  "! @parameter es_delivery | initial: the warehouse has no such inbound
  "!                          delivery, or ev_is_error is set
  "! @parameter ev_is_error | the delivery could not be read
  "! @parameter et_message  | the messages of the backend, as text
  METHODS read_delivery
    IMPORTING
      iv_warehouse TYPE string
      iv_delivery  TYPE string
    EXPORTING
      es_delivery  TYPE ty_s_delivery
      et_item      TYPE ty_t_item
      ev_is_error  TYPE abap_bool
      et_message   TYPE string_table.

  "! Where a handling unit is.
  "! @parameter iv_hu      | the handling unit, as scanned
  "! @parameter ev_exists  | abap_false: the warehouse has no such handling unit
  "! @parameter ev_bin     | its storage bin
  METHODS read_hu
    IMPORTING
      iv_warehouse TYPE string
      iv_hu        TYPE string
    EXPORTING
      ev_exists    TYPE abap_bool
      ev_bin       TYPE string
      ev_is_error  TYPE abap_bool
      et_message   TYPE string_table.

  "! Creates an empty handling unit with the number of its label on a
  "! storage bin and commits.
  "! @parameter iv_packaging_material | the packaging material, a product number
  METHODS create_hu
    IMPORTING
      iv_warehouse          TYPE string
      iv_hu                 TYPE string
      iv_packaging_material TYPE string
      iv_bin                TYPE string
    EXPORTING
      ev_is_error           TYPE abap_bool
      et_message            TYPE string_table.

  "! Posts the goods receipt of a quantity of an item, packed into a
  "! handling unit, and commits; rolls back on an error.
  "! @parameter iv_delivery | the delivery number, as read_delivery( ) returned it
  "! @parameter is_receipt  | quantity greater than zero
  METHODS receive
    IMPORTING
      iv_warehouse TYPE string
      iv_delivery  TYPE string
      is_receipt   TYPE ty_s_receipt
    EXPORTING
      ev_is_error  TYPE abap_bool
      et_message   TYPE string_table.

  "! Creates the warehouse task that puts a handling unit away to a
  "! storage bin, confirms it at once and commits.
  "! @parameter iv_process_type | the warehouse process type of the task
  "! @parameter ev_task         | the warehouse task - initial on an error
  METHODS put_away
    IMPORTING
      iv_warehouse    TYPE string
      iv_hu           TYPE string
      iv_process_type TYPE string
      iv_bin          TYPE string
    EXPORTING
      ev_task         TYPE string
      ev_is_error     TYPE abap_bool
      et_message      TYPE string_table.

ENDINTERFACE.
