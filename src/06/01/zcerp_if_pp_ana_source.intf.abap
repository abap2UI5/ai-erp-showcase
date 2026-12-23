"! <p class="shorttext synchronized" lang="en">Confirmation analysis - data source</p>
"!
"! What the analysis of the confirmations needs to know, and nothing about
"! where it comes from. <em>zcerp_cl_pp_ana_source_live</em> reads through
"! business-api - in the system, or with source=demo in the sample orders of
"! its mock (zcerp_cl_99_app_source).
"!
"! The app keeps its source over the roundtrips - hence serializable.
INTERFACE zcerp_if_pp_ana_source
  PUBLIC.

  INTERFACES if_serializable_object.

  "! A quantity in the unit of the order, or minutes
  TYPES ty_quantity TYPE p LENGTH 13 DECIMALS 3.

  " What is analysed - the ranges of a select-option (values in upper case,
  " patterns with *); the plant is required, the dates are optional
  TYPES:
    BEGIN OF ty_s_filter,
      plant       TYPE zabaputil_cl_util_util_context=>ty_t_range,
      work_center TYPE zabaputil_cl_util_util_context=>ty_t_range,
      date_from   TYPE d,
      date_to     TYPE d,
    END OF ty_s_filter.

  " One confirmation that counts - neither cancelled nor a cancellation
  TYPES:
    BEGIN OF ty_s_confirmation,
      order        TYPE string,
      operation    TYPE string,
      work_center  TYPE string,
      " the posting date
      date         TYPE d,
      yield        TYPE ty_quantity,
      scrap        TYPE ty_quantity,
      unit         TYPE string,
      " the reason for the scrap and its text
      reason       TYPE string,
      reason_text  TYPE string,
      " the machine time confirmed, in minutes
      machine_time TYPE ty_quantity,
      " the final confirmation of the operation
      final        TYPE abap_bool,
    END OF ty_s_confirmation.
  TYPES ty_t_confirmation TYPE STANDARD TABLE OF ty_s_confirmation WITH EMPTY KEY.

  " An order of the confirmations, with what its burn-down needs
  TYPES:
    BEGIN OF ty_s_order,
      order          TYPE string,
      material       TYPE string,
      quantity       TYPE ty_quantity,
      unit           TYPE string,
      start_date     TYPE d,
      finish_date    TYPE d,
      " the last operation of the routing: what it yields is finished
      last_operation TYPE string,
    END OF ty_s_order.
  TYPES ty_t_order TYPE STANDARD TABLE OF ty_s_order WITH EMPTY KEY.

  "! The confirmations of the filter by date, and their orders
  "! @parameter messages | what went wrong, as texts - then both are empty
  METHODS confirmations_read
    IMPORTING
      filter        TYPE ty_s_filter
    EXPORTING
      confirmations TYPE ty_t_confirmation
      orders        TYPE ty_t_order
      messages      TYPE string_table.

ENDINTERFACE.
