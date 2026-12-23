"! <p class="shorttext synchronized" lang="en">Kanban board - data source</p>
"!
"! What the kanban board needs to know and do, and nothing about where it
"! comes from. <em>zcerp_cl_pp_kbn_source_live</em> reads and posts through
"! business-api - in the system, or with source=demo in the sample control
"! cycles of its mock (zcerp_cl_99_app_source).
"!
"! The app keeps its source over the roundtrips - hence serializable.
INTERFACE zcerp_if_pp_kbn_source
  PUBLIC.

  INTERFACES if_serializable_object.

  "! A quantity in the unit of the control cycle
  TYPES ty_quantity TYPE p LENGTH 13 DECIMALS 3.

  " The status of a container (PKBST)
  CONSTANTS:
    BEGIN OF c_status,
      waiting    TYPE string VALUE `1`,
      empty      TYPE string VALUE `2`,
      in_process TYPE string VALUE `3`,
      in_transit TYPE string VALUE `4`,
      full       TYPE string VALUE `5`,
      in_use     TYPE string VALUE `6`,
    END OF c_status.

  " How a control cycle is replenished
  CONSTANTS:
    BEGIN OF c_strategy,
      " made in-house: a planned order
      in_house TYPE string VALUE `INHOUSE`,
      " bought from a vendor: a purchase order
      external TYPE string VALUE `EXTERNAL`,
      " moved from another storage location: a reservation
      transfer TYPE string VALUE `TRANSFER`,
    END OF c_strategy.

  " What replenishes an empty container
  CONSTANTS:
    BEGIN OF c_element,
      none          TYPE string VALUE ``,
      purchase      TYPE string VALUE `PO`,
      planned_order TYPE string VALUE `PLAF`,
      reservation   TYPE string VALUE `RESB`,
    END OF c_element.

  " What the user is looking for - the ranges of a select-option (values in
  " upper case, patterns with *); an empty range does not restrict
  TYPES:
    BEGIN OF ty_s_filter,
      plant       TYPE zabaputil_cl_util_util_context=>ty_t_range,
      supply_area TYPE zabaputil_cl_util_util_context=>ty_t_range,
      material    TYPE zabaputil_cl_util_util_context=>ty_t_range,
    END OF ty_s_filter.

  " One container of a control cycle
  TYPES:
    BEGIN OF ty_s_container,
      " the kanban ID, without leading zeros
      container      TYPE string,
      " the control cycle, without leading zeros, and the number in it
      cycle          TYPE string,
      number         TYPE string,
      material       TYPE string,
      description    TYPE string,
      plant          TYPE string,
      supply_area    TYPE string,
      " c_status
      status         TYPE string,
      " what it holds now
      quantity       TYPE ty_quantity,
      " what it holds when full
      cycle_quantity TYPE ty_quantity,
      unit           TYPE string,
      " c_strategy
      strategy       TYPE string,
      " the kind of container: box, pallet
      carrier        TYPE string,
      " when the status was set last
      changed_date   TYPE d,
      changed_time   TYPE t,
      " c_element and its number
      element_kind   TYPE string,
      element        TYPE string,
    END OF ty_s_container.
  TYPES ty_t_container TYPE STANDARD TABLE OF ty_s_container WITH EMPTY KEY.

  "! The containers of the control cycles that match the filter, by
  "! control cycle and number
  "! @parameter messages | what went wrong, as texts - then containers is empty
  METHODS containers_read
    IMPORTING
      filter     TYPE ty_s_filter
    EXPORTING
      containers TYPE ty_t_container
      messages   TYPE string_table.

  "! Sets the status of a container - an empty one is replenished by the
  "! strategy of its control cycle
  "! @parameter container | the kanban ID
  "! @parameter status    | c_status
  "! @parameter messages  | what the system said, the success as well
  "! @parameter is_error  | abap_true: nothing was posted
  METHODS status_set
    IMPORTING
      container TYPE string
      status    TYPE string
    EXPORTING
      messages  TYPE string_table
      is_error  TYPE abap_bool.

ENDINTERFACE.
