"! <p class="shorttext synchronized" lang="en">Capacity planning - data source</p>
"!
"! What the capacity planning needs to know and to post, and nothing about
"! where it comes from. <em>zcerp_cl_pp_cap_source_live</em> reads through
"! business-api - in the system, or with source=demo in the sample orders
"! of its mock (zcerp_cl_99_app_source).
"!
"! The app keeps its source over the roundtrips - hence serializable.
INTERFACE zcerp_if_pp_cap_source
  PUBLIC.

  INTERFACES if_serializable_object.

  "! A quantity in the unit of the order
  TYPES ty_quantity TYPE p LENGTH 13 DECIMALS 3.

  " What the planner looks at - the ranges of a select-option (values in
  " upper case, patterns with *); the plant is required
  TYPES:
    BEGIN OF ty_s_filter,
      plant       TYPE zabaputil_cl_util_util_context=>ty_t_range,
      work_center TYPE zabaputil_cl_util_util_context=>ty_t_range,
    END OF ty_s_filter.

  " A work center: a line of the planning board
  TYPES:
    BEGIN OF ty_s_work_center,
      work_center TYPE string,
      plant       TYPE string,
      " the supply area at the work center, if any
      supply_area TYPE string,
    END OF ty_s_work_center.
  TYPES ty_t_work_center TYPE STANDARD TABLE OF ty_s_work_center WITH EMPTY KEY.

  " An operation of an open production order with its scheduled dates
  TYPES:
    BEGIN OF ty_s_operation,
      order       TYPE string,
      operation   TYPE string,
      description TYPE string,
      material    TYPE string,
      work_center TYPE string,
      quantity    TYPE ty_quantity,
      unit        TYPE string,
      " the earliest scheduled start and finish of the execution
      start_date  TYPE d,
      start_time  TYPE t,
      end_date    TYPE d,
      end_time    TYPE t,
      released    TYPE abap_bool,
    END OF ty_s_operation.
  TYPES ty_t_operation TYPE STANDARD TABLE OF ty_s_operation WITH EMPTY KEY.

  "! The work centers of the filter and the scheduled operations of the open
  "! production orders at them
  "! @parameter messages | what went wrong, as texts - then both are empty
  METHODS plan_read
    IMPORTING
      filter       TYPE ty_s_filter
    EXPORTING
      work_centers TYPE ty_t_work_center
      operations   TYPE ty_t_operation
      messages     TYPE string_table.

  " An operation the planner moved: where it is to be now
  TYPES:
    BEGIN OF ty_s_move,
      order       TYPE string,
      operation   TYPE string,
      work_center TYPE string,
      start_date  TYPE d,
      start_time  TYPE t,
      end_date    TYPE d,
      end_time    TYPE t,
    END OF ty_s_move.
  TYPES ty_t_move TYPE STANDARD TABLE OF ty_s_move WITH EMPTY KEY.

  "! Posts the moved operations: their new dates and work centers, one
  "! operation after the other - what is posted stays posted when a later
  "! one fails
  "! @parameter messages | what the system says, per operation
  "! @parameter is_error | at least one operation was not changed
  METHODS operations_move
    IMPORTING
      moves    TYPE ty_t_move
    EXPORTING
      messages TYPE string_table
      is_error TYPE abap_bool.

ENDINTERFACE.
