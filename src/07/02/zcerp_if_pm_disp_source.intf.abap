"! <p class="shorttext synchronized" lang="en">Maintenance scheduling - data source</p>
"!
"! What the scheduling of maintenance work (zcerp_cl_pm_disp_app) needs to
"! know and do, and nothing about where it comes from.
"! <em>zcerp_cl_pm_disp_source_live</em> reads and posts through
"! business-api - in the system, or with source=demo in the sample plant
"! 1000 of its mock (zcerp_cl_99_app_source).
"!
"! The app keeps its source over the roundtrips - hence serializable.
INTERFACE zcerp_if_pm_disp_source
  PUBLIC.

  INTERFACES if_serializable_object.

  " Which operations are read - an initial date does not restrict
  TYPES:
    BEGIN OF ty_s_filter,
      " the planning plants of the orders, as a select-option - required
      plant TYPE zabaputil_cl_util_util_context=>ty_t_range,
      " operations that start from and to this day
      from  TYPE d,
      to    TYPE d,
    END OF ty_s_filter.

  " One operation of an open maintenance order
  TYPES:
    BEGIN OF ty_s_operation,
      " the order without leading zeros
      order       TYPE string,
      activity    TYPE string,
      order_type  TYPE string,
      order_text  TYPE string,
      text        TYPE string,
      work_center TYPE string,
      " the personnel number of the technician, without leading zeros
      person      TYPE string,
      equipment   TYPE string,
      funct_loc   TYPE string,
      " 1 very high to 4 low
      priority    TYPE string,
      " the order is released
      released    TYPE abap_bool,
      start_date  TYPE d,
      start_time  TYPE t,
      end_date    TYPE d,
      end_time    TYPE t,
    END OF ty_s_operation.
  TYPES ty_t_operation TYPE STANDARD TABLE OF ty_s_operation WITH EMPTY KEY.

  "! The operations of the open orders of the filter, by start
  "! @parameter messages | what went wrong, as texts - then operations is empty
  METHODS operations_read
    IMPORTING
      filter     TYPE ty_s_filter
    EXPORTING
      operations TYPE ty_t_operation
      messages   TYPE string_table.

  "! Plans an operation anew: another work center, another start and end
  "! @parameter messages | what the system said, the success as well
  "! @parameter is_error | abap_true: nothing was posted
  METHODS reschedule
    IMPORTING
      operation TYPE ty_s_operation
    EXPORTING
      messages  TYPE string_table
      is_error  TYPE abap_bool.

ENDINTERFACE.
