"! What the outbound monitor (zcerp_cl_ewm_outb_app) reads: the outbound
"! delivery orders of a warehouse with their status and their warehouse
"! tasks, and the items and tasks of one of them. Flat types of its own -
"! the app does not know business-api. The implementation is
"! zcerp_cl_ewm_outb_source_live.
INTERFACE zcerp_if_ewm_outb_source
  PUBLIC.

  "! a quantity: up to 13 digits before and 3 after the decimal point
  TYPES ty_quantity TYPE p LENGTH 16 DECIMALS 3.

  CONSTANTS:
    "! the values of a status of a delivery - initial: the delivery does
    "! not carry the status
    BEGIN OF c_status,
      not_relevant TYPE string VALUE `0`,
      not_started  TYPE string VALUE `1`,
      partly       TYPE string VALUE `2`,
      completed    TYPE string VALUE `9`,
    END OF c_status.

  TYPES:
    "! one outbound delivery order
    BEGIN OF ty_s_delivery,
      "! the number, without leading zeros
      delivery    TYPE string,
      "! the document id as its 32 hex digits
      doc_id      TYPE string,
      "! a value of c_status each
      picking     TYPE string,
      loading     TYPE string,
      goods_issue TYPE string,
      "! the wave its warehouse tasks belong to - initial: none
      wave        TYPE string,
      items       TYPE i,
      "! its warehouse tasks, open and confirmed
      tasks       TYPE i,
      open_tasks  TYPE i,
    END OF ty_s_delivery.
  TYPES ty_t_delivery TYPE STANDARD TABLE OF ty_s_delivery WITH EMPTY KEY.

  TYPES:
    "! one item of a delivery
    BEGIN OF ty_s_item,
      item     TYPE string,
      product  TYPE string,
      batch    TYPE string,
      quantity TYPE ty_quantity,
      unit     TYPE string,
    END OF ty_s_item.
  TYPES ty_t_item TYPE STANDARD TABLE OF ty_s_item WITH EMPTY KEY.

  TYPES:
    "! one warehouse task of a delivery
    BEGIN OF ty_s_task,
      task         TYPE string,
      is_open      TYPE abap_bool,
      source_bin   TYPE string,
      dest_bin     TYPE string,
      "! the handling unit picked into
      dest_hu      TYPE string,
      quantity     TYPE ty_quantity,
      unit         TYPE string,
      wave         TYPE string,
      "! who confirmed it - initial: open, or nobody named
      confirmed_by TYPE string,
    END OF ty_s_task.
  TYPES ty_t_task TYPE STANDARD TABLE OF ty_s_task WITH EMPTY KEY.

  "! The outbound delivery orders of a warehouse with their status, wave and
  "! warehouse tasks.
  "! @parameter warehouse  | the warehouse number
  "! @parameter deliveries | ascending by number
  "! @parameter messages   | what could not be read, for the user
  METHODS deliveries_read
    IMPORTING
      warehouse  TYPE string
    EXPORTING
      deliveries TYPE ty_t_delivery
      messages   TYPE string_table.

  "! The items and the warehouse tasks of one delivery.
  "! @parameter delivery | the number, with or without leading zeros
  METHODS details_read
    IMPORTING
      warehouse TYPE string
      delivery  TYPE string
    EXPORTING
      items     TYPE ty_t_item
      tasks     TYPE ty_t_task
      messages  TYPE string_table.

ENDINTERFACE.
