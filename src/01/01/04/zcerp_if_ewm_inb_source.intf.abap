"! <p class="shorttext synchronized" lang="en">Inbound - data source</p>
"!
"! What the inbound monitor needs to know about the inbound deliveries of a
"! warehouse, and nothing about where it comes from.
"! <em>zcerp_cl_ewm_inb_source_live</em> reads EWM through business-api -
"! the system, or with source=demo the sample warehouse of its mock. A test
"! puts its own double behind the interface.
INTERFACE zcerp_if_ewm_inb_source
  PUBLIC.

  INTERFACES if_serializable_object.

  "! A quantity in the unit of an item
  TYPES ty_quantity TYPE p LENGTH 13 DECIMALS 3.

  CONSTANTS:
    "! the status of the goods receipt or the putaway of a delivery or an
    "! item, as EWM keeps it
    BEGIN OF c_status,
      "! not started
      none    TYPE string VALUE `1`,
      "! partly
      partly  TYPE string VALUE `2`,
      "! completely
      done    TYPE string VALUE `9`,
    END OF c_status.

  " One inbound delivery
  TYPES:
    BEGIN OF ty_s_delivery,
      delivery        TYPE string,
      " name and number of the ship-from party
      supplier        TYPE string,
      supplier_no     TYPE string,
      door            TYPE string,
      " the staging bay of the goods receipt
      stage_bin       TYPE string,
      " the planned delivery: minutes from now - negative: past - and as
      " text (DD.MM. HH:MM)
      planned_minutes TYPE i,
      planned_text    TYPE string,
      " the truck has arrived; when, as text
      arrived         TYPE abap_bool,
      arrived_text    TYPE string,
      " a value of c_status each
      status_gr       TYPE string,
      status_putaway  TYPE string,
    END OF ty_s_delivery.
  TYPES ty_t_delivery TYPE STANDARD TABLE OF ty_s_delivery WITH EMPTY KEY.

  " One item of an inbound delivery
  TYPES:
    BEGIN OF ty_s_item,
      delivery       TYPE string,
      item           TYPE string,
      product        TYPE string,
      batch          TYPE string,
      " notified, received and put away so far
      quantity       TYPE ty_quantity,
      received       TYPE ty_quantity,
      put_away       TYPE ty_quantity,
      unit           TYPE string,
      " a value of c_status each
      status_gr      TYPE string,
      status_putaway TYPE string,
    END OF ty_s_item.
  TYPES ty_t_item TYPE STANDARD TABLE OF ty_s_item WITH EMPTY KEY.

  " One open putaway task of a delivery
  TYPES:
    BEGIN OF ty_s_task,
      task            TYPE string,
      warehouse_order TYPE string,
      process_type    TYPE string,
      product         TYPE string,
      batch           TYPE string,
      quantity        TYPE ty_quantity,
      unit            TYPE string,
      hu              TYPE string,
      source_bin      TYPE string,
      dest_bin        TYPE string,
      " minutes since the task was created
      age             TYPE i,
    END OF ty_s_task.
  TYPES ty_t_task TYPE STANDARD TABLE OF ty_s_task WITH EMPTY KEY.

  "! The inbound deliveries of a warehouse with their items, by planned
  "! delivery
  "! @parameter warehouse | the EWM warehouse number
  "! @parameter messages  | what went wrong, as texts - then both are empty
  METHODS deliveries_read
    IMPORTING
      warehouse  TYPE string
    EXPORTING
      deliveries TYPE ty_t_delivery
      items      TYPE ty_t_item
      messages   TYPE string_table.

  "! The open putaway tasks of one inbound delivery - the tasks of the
  "! handling units received for it
  "! @parameter messages | what went wrong, as texts - then tasks is empty
  METHODS tasks_read
    IMPORTING
      warehouse TYPE string
      delivery  TYPE string
    EXPORTING
      tasks     TYPE ty_t_task
      messages  TYPE string_table.

ENDINTERFACE.
