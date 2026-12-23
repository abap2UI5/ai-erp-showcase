"! <p class="shorttext synchronized" lang="en">Batch assignment - data source</p>
"!
"! What the assignment of batches to the components of a production order
"! needs to read and to post, and nothing about where it comes from.
"! <em>zcerp_cl_pp_bat_source_live</em> reads and posts through business-api
"! - in the system, or with source=demo in the sample orders of its mock
"! (zcerp_cl_99_app_source).
"!
"! The app keeps its source over the roundtrips - hence serializable.
INTERFACE zcerp_if_pp_bat_source
  PUBLIC.

  INTERFACES if_serializable_object.

  "! A quantity in the unit of the component
  TYPES ty_quantity TYPE p LENGTH 13 DECIMALS 3.

  " The order
  TYPES:
    BEGIN OF ty_s_order,
      order     TYPE string,
      material  TYPE string,
      plant     TYPE string,
      quantity  TYPE ty_quantity,
      unit      TYPE string,
      " technically completed or closed - nothing can change
      completed TYPE abap_bool,
    END OF ty_s_order.

  " A component of the order - one item of its reservation
  TYPES:
    BEGIN OF ty_s_component,
      " reservation/item: 1004/2
      item             TYPE string,
      reservation      TYPE string,
      reservation_item TYPE string,
      position         TYPE string,
      operation        TYPE string,
      material         TYPE string,
      description      TYPE string,
      storage_location TYPE string,
      quantity         TYPE ty_quantity,
      unit             TYPE string,
      batch            TYPE string,
      withdrawn        TYPE ty_quantity,
      " nothing withdrawn: the batch can still change
      changeable       TYPE abap_bool,
    END OF ty_s_component.
  TYPES ty_t_component TYPE STANDARD TABLE OF ty_s_component WITH EMPTY KEY.

  " The stock of a batch in a storage location
  TYPES:
    BEGIN OF ty_s_batch,
      material         TYPE string,
      storage_location TYPE string,
      batch            TYPE string,
      unrestricted     TYPE ty_quantity,
      quality          TYPE ty_quantity,
      blocked          TYPE ty_quantity,
    END OF ty_s_batch.
  TYPES ty_t_batch TYPE STANDARD TABLE OF ty_s_batch WITH EMPTY KEY.

  " A part of the assignment: a batch and its quantity
  TYPES:
    BEGIN OF ty_s_split,
      batch    TYPE string,
      quantity TYPE ty_quantity,
    END OF ty_s_split.
  TYPES ty_t_split TYPE STANDARD TABLE OF ty_s_split WITH EMPTY KEY.

  "! The order with its components - deleted components are left out
  "! @parameter messages | what went wrong, as texts - then nothing else
  METHODS order_read
    IMPORTING
      order      TYPE string
    EXPORTING
      header     TYPE ty_s_order
      components TYPE ty_t_component
      messages   TYPE string_table.

  "! The batches of the materials in a plant, with their stock
  METHODS batches_read
    IMPORTING
      plant     TYPE string
      materials TYPE string_table
    EXPORTING
      batches   TYPE ty_t_batch
      messages  TYPE string_table.

  "! Assigns batches to a component: the first batch takes the item, every
  "! further batch becomes an item of its own (batch split)
  "! @parameter messages | what the system says
  "! @parameter is_error | nothing was changed
  METHODS batches_assign
    IMPORTING
      order     TYPE string
      component TYPE ty_s_component
      splits    TYPE ty_t_split
    EXPORTING
      messages  TYPE string_table
      is_error  TYPE abap_bool.

ENDINTERFACE.
