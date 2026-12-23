"! <p class="shorttext synchronized" lang="en">Component check - data source</p>
"!
"! What the check of the built-in components against the production order
"! needs to read and to keep, and nothing about where it comes from.
"! <em>zcerp_cl_pp_comp_source_live</em> reads through business-api and
"! keeps a check in the own table zcerp_pp_comp - in the system, or with
"! source=demo in the sample orders of the mock of business-api
"! (zcerp_cl_99_app_source), the checks then kept by the mock.
"!
"! The app keeps its source over the roundtrips - hence serializable.
INTERFACE zcerp_if_pp_comp_source
  PUBLIC.

  INTERFACES if_serializable_object.

  "! A quantity in the unit of the component
  TYPES ty_quantity TYPE p LENGTH 13 DECIMALS 3.

  " The outcome of a component
  CONSTANTS:
    BEGIN OF c_result,
      " scanned at least the requirement
      complete TYPE string VALUE `COMPLETE`,
      " scanned, less than the requirement
      partial  TYPE string VALUE `PARTIAL`,
      " not scanned
      open     TYPE string VALUE `OPEN`,
      " scanned, but no component of the order
      foreign  TYPE string VALUE `FOREIGN`,
    END OF c_result.

  " The order the components are checked against
  TYPES:
    BEGIN OF ty_s_order,
      order       TYPE string,
      material    TYPE string,
      description TYPE string,
      plant       TYPE string,
      quantity    TYPE ty_quantity,
      unit        TYPE string,
      " technically completed or closed
      completed   TYPE abap_bool,
    END OF ty_s_order.

  " A component of the order: what is to be built in
  TYPES:
    BEGIN OF ty_s_component,
      material    TYPE string,
      description TYPE string,
      operation   TYPE string,
      quantity    TYPE ty_quantity,
      unit        TYPE string,
      batch       TYPE string,
    END OF ty_s_component.
  TYPES ty_t_component TYPE STANDARD TABLE OF ty_s_component WITH EMPTY KEY.

  " A line of a check: a component, or a material scanned that is none
  TYPES:
    BEGIN OF ty_s_result,
      material TYPE string,
      required TYPE ty_quantity,
      scanned  TYPE ty_quantity,
      unit     TYPE string,
      " a value of c_result
      result   TYPE string,
    END OF ty_s_result.
  TYPES ty_t_result TYPE STANDARD TABLE OF ty_s_result WITH EMPTY KEY.

  " A check that was saved
  TYPES:
    BEGIN OF ty_s_check,
      order      TYPE string,
      checked_at TYPE string,
      user_name  TYPE string,
      results    TYPE ty_t_result,
    END OF ty_s_check.
  TYPES ty_t_check TYPE STANDARD TABLE OF ty_s_check WITH EMPTY KEY.

  "! The order with its components - deleted components are left out
  "! @parameter messages | what went wrong, as texts - then nothing else
  METHODS order_read
    IMPORTING
      order      TYPE string
    EXPORTING
      header     TYPE ty_s_order
      components TYPE ty_t_component
      messages   TYPE string_table.

  "! Keeps a check of the order (table zcerp_pp_comp and the application log)
  "! @parameter messages | what went wrong, or what was saved
  "! @parameter is_error | nothing was saved
  METHODS check_save
    IMPORTING
      order    TYPE string
      results  TYPE ty_t_result
    EXPORTING
      messages TYPE string_table
      is_error TYPE abap_bool.

  "! The checks saved for an order, the latest first
  METHODS checks_read
    IMPORTING
      order         TYPE string
    RETURNING
      VALUE(result) TYPE ty_t_check.

ENDINTERFACE.
