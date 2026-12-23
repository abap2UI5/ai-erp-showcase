"! <p class="shorttext synchronized" lang="en">Production orders - data source</p>
"!
"! What the list of production orders needs to know and do, and nothing
"! about where it comes from. <em>zcerp_cl_pp_ord_source_live</em> reads and
"! posts through business-api - in the system, or with source=demo in the
"! sample orders of its mock (zcerp_cl_99_app_source).
"!
"! The app keeps its source over the roundtrips - hence serializable.
INTERFACE zcerp_if_pp_ord_source
  PUBLIC.

  INTERFACES if_serializable_object.

  "! A quantity in the unit of the order or of the component
  TYPES ty_quantity TYPE p LENGTH 13 DECIMALS 3.

  " Which orders the status filter lets through
  CONSTANTS:
    BEGIN OF c_status,
      " neither technically completed nor closed
      open     TYPE string VALUE `OPEN`,
      " created, not yet released
      created  TYPE string VALUE `CRTD`,
      " released, not yet technically completed
      released TYPE string VALUE `REL`,
      " every order
      all      TYPE string VALUE ``,
    END OF c_status.

  " What the availability check last said about an order
  CONSTANTS:
    BEGIN OF c_avail,
      " not checked
      unknown TYPE string VALUE ``,
      " the material is there (MACM)
      ok      TYPE string VALUE `OK`,
      " missing parts (MSPT)
      missing TYPE string VALUE `MISSING`,
    END OF c_avail.

  " What the user is looking for - an initial field or empty range does not
  " restrict. plant, work_center, scheduler and order are the ranges of a
  " select-option (values in upper case, patterns with *)
  TYPES:
    BEGIN OF ty_s_filter,
      plant       TYPE zabaputil_cl_util_util_context=>ty_t_range,
      " an order is listed when one of its operations is at such a work center
      work_center TYPE zabaputil_cl_util_util_context=>ty_t_range,
      " the production scheduler (Disponent) of the order
      scheduler   TYPE zabaputil_cl_util_util_context=>ty_t_range,
      " c_status
      status      TYPE string,
      " finish date up to this day - initial: any
      finish_to   TYPE d,
      " order numbers
      order       TYPE zabaputil_cl_util_util_context=>ty_t_range,
    END OF ty_s_filter.

  " One production order
  TYPES:
    BEGIN OF ty_s_order,
      order        TYPE string,
      order_type   TYPE string,
      material     TYPE string,
      description  TYPE string,
      plant        TYPE string,
      " the work center of the first operation
      work_center  TYPE string,
      scheduler    TYPE string,
      quantity     TYPE ty_quantity,
      " delivered to stock so far
      delivered    TYPE ty_quantity,
      unit         TYPE string,
      start_date   TYPE d,
      finish_date  TYPE d,
      " the system status as the system writes it: REL  PRC  MACM
      status       TYPE string,
      released     TYPE abap_bool,
      " technically completed or closed
      completed    TYPE abap_bool,
      " c_avail
      availability TYPE string,
    END OF ty_s_order.
  TYPES ty_t_order TYPE STANDARD TABLE OF ty_s_order WITH EMPTY KEY.

  " One operation of an order
  TYPES:
    BEGIN OF ty_s_operation,
      operation   TYPE string,
      description TYPE string,
      work_center TYPE string,
      quantity    TYPE ty_quantity,
      " yield confirmed so far
      yield       TYPE ty_quantity,
      unit        TYPE string,
    END OF ty_s_operation.
  TYPES ty_t_operation TYPE STANDARD TABLE OF ty_s_operation WITH EMPTY KEY.

  " One component of an order: what it needs and what was withdrawn
  TYPES:
    BEGIN OF ty_s_component,
      item        TYPE string,
      material    TYPE string,
      description TYPE string,
      " the operation the component is needed for
      operation   TYPE string,
      quantity    TYPE ty_quantity,
      withdrawn   TYPE ty_quantity,
      unit        TYPE string,
      location    TYPE string,
      batch       TYPE string,
    END OF ty_s_component.
  TYPES ty_t_component TYPE STANDARD TABLE OF ty_s_component WITH EMPTY KEY.

  "! The orders that match the filter, by finish date
  "! @parameter messages | what went wrong, as texts - then orders is empty
  METHODS orders_read
    IMPORTING
      filter   TYPE ty_s_filter
    EXPORTING
      orders   TYPE ty_t_order
      messages TYPE string_table.

  "! One order with its operations and components
  "! @parameter messages | what went wrong, as texts - then header is initial
  METHODS order_read
    IMPORTING
      order      TYPE string
    EXPORTING
      header     TYPE ty_s_order
      operations TYPE ty_t_operation
      components TYPE ty_t_component
      messages   TYPE string_table.

  "! Releases an order
  "! @parameter messages | what the system said, the success as well
  "! @parameter is_error | abap_true: nothing was posted
  METHODS release
    IMPORTING
      order    TYPE string
    EXPORTING
      messages TYPE string_table
      is_error TYPE abap_bool.

  "! Checks the material availability of an order - the outcome is in the
  "! messages and afterwards in the availability of the order
  "! @parameter messages | what the system said - missing parts, too
  "! @parameter is_error | abap_true: the check itself failed
  METHODS availability_check
    IMPORTING
      order    TYPE string
    EXPORTING
      messages TYPE string_table
      is_error TYPE abap_bool.

  "! Completes an order technically
  "! @parameter messages | what the system said, the success as well
  "! @parameter is_error | abap_true: nothing was posted
  METHODS complete
    IMPORTING
      order    TYPE string
    EXPORTING
      messages TYPE string_table
      is_error TYPE abap_bool.

ENDINTERFACE.
