"! <p class="shorttext synchronized" lang="en">Work queue - data source</p>
"!
"! What the work queue monitor needs to know about the open work of a
"! warehouse, and nothing about where it comes from.
"! <em>zcerp_cl_ewm_queue_source_live</em> reads EWM through business-api -
"! the system, or with source=demo the sample warehouse of its mock. A test
"! puts its own double behind the interface.
INTERFACE zcerp_if_ewm_queue_source
  PUBLIC.

  INTERFACES if_serializable_object.

  "! A quantity in the unit of a task
  TYPES ty_quantity TYPE p LENGTH 13 DECIMALS 3.

  " One open warehouse order
  TYPES:
    BEGIN OF ty_s_order,
      warehouse_order TYPE string,
      queue           TYPE string,
      " the status of the order: initial open, D in process
      status          TYPE string,
      " the resource the order is assigned to - initial: nobody has it
      resource        TYPE string,
      wave            TYPE string,
      " minutes since the order was created
      age             TYPE i,
    END OF ty_s_order.
  TYPES ty_t_order TYPE STANDARD TABLE OF ty_s_order WITH EMPTY KEY.

  " One open warehouse task
  TYPES:
    BEGIN OF ty_s_task,
      task            TYPE string,
      warehouse_order TYPE string,
      queue           TYPE string,
      process_type    TYPE string,
      " product number and short text - only where the tasks of one
      " order are read
      product         TYPE string,
      description     TYPE string,
      batch           TYPE string,
      quantity        TYPE ty_quantity,
      unit            TYPE string,
      source_bin      TYPE string,
      source_hu       TYPE string,
      dest_bin        TYPE string,
      dest_hu         TYPE string,
      " minutes since the task was created
      age             TYPE i,
    END OF ty_s_task.
  TYPES ty_t_task TYPE STANDARD TABLE OF ty_s_task WITH EMPTY KEY.

  "! The open warehouse orders and the open warehouse tasks of a warehouse
  "! @parameter warehouse | the EWM warehouse number
  "! @parameter messages  | what went wrong, as texts - then both are empty
  METHODS work_read
    IMPORTING
      warehouse TYPE string
    EXPORTING
      orders    TYPE ty_t_order
      tasks     TYPE ty_t_task
      messages  TYPE string_table.

  "! The open warehouse tasks of one warehouse order, with the short text of
  "! their products
  "! @parameter messages | what went wrong, as texts - then tasks is empty
  METHODS tasks_read
    IMPORTING
      warehouse       TYPE string
      warehouse_order TYPE string
    EXPORTING
      tasks           TYPE ty_t_task
      messages        TYPE string_table.

  "! Takes a warehouse order from its resource, so that it goes back to its
  "! queue - posted at once
  "! @parameter is_error | abap_true: nothing was changed
  "! @parameter messages | what the system said, as texts
  METHODS unassign
    IMPORTING
      warehouse       TYPE string
      warehouse_order TYPE string
    EXPORTING
      is_error        TYPE abap_bool
      messages        TYPE string_table.

ENDINTERFACE.
