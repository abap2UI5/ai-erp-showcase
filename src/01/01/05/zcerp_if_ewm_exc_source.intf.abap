"! <p class="shorttext synchronized" lang="en">Exceptions - data source</p>
"!
"! What the monitor of exceptions needs to know about a warehouse, and
"! nothing about where it comes from. <em>zcerp_cl_ewm_exc_source_live</em>
"! reads EWM through business-api - the system, or with source=demo the
"! sample warehouse of its mock - and the posting errors from the
"! application log (technical-api). A test puts its own double behind the
"! interface.
INTERFACE zcerp_if_ewm_exc_source
  PUBLIC.

  INTERFACES if_serializable_object.

  "! A quantity in the unit of a task
  TYPES ty_quantity TYPE p LENGTH 13 DECIMALS 3.

  " A warehouse task confirmed with a difference
  TYPES:
    BEGIN OF ty_s_difference,
      task        TYPE string,
      queue       TYPE string,
      product     TYPE string,
      description TYPE string,
      source_bin  TYPE string,
      planned     TYPE ty_quantity,
      confirmed   TYPE ty_quantity,
      difference  TYPE ty_quantity,
      unit        TYPE string,
      resource    TYPE string,
      user        TYPE string,
      " minutes since the task was confirmed
      age         TYPE i,
    END OF ty_s_difference.
  TYPES ty_t_difference TYPE STANDARD TABLE OF ty_s_difference WITH EMPTY KEY.

  " An open warehouse task, as far as a queue that hangs is told by it
  TYPES:
    BEGIN OF ty_s_open,
      task            TYPE string,
      queue           TYPE string,
      warehouse_order TYPE string,
      " minutes since the task was created
      age             TYPE i,
    END OF ty_s_open.
  TYPES ty_t_open TYPE STANDARD TABLE OF ty_s_open WITH EMPTY KEY.

  " A posting of the scanner app that failed
  TYPES:
    BEGIN OF ty_s_error,
      log_date  TYPE d,
      log_time  TYPE t,
      " the process of the scanner app - the subobject of the log
      process   TYPE string,
      reference TYPE string,
      user      TYPE string,
      " the first error message of the log
      text      TYPE string,
    END OF ty_s_error.
  TYPES ty_t_error TYPE STANDARD TABLE OF ty_s_error WITH EMPTY KEY.

  "! The warehouse tasks confirmed with a difference in the last hours
  "! @parameter hours    | how far back
  "! @parameter messages | what went wrong, as texts - then differences is empty
  METHODS differences_read
    IMPORTING
      warehouse   TYPE string
      hours       TYPE i
    EXPORTING
      differences TYPE ty_t_difference
      messages    TYPE string_table.

  "! The open warehouse tasks of a warehouse
  "! @parameter messages | what went wrong, as texts - then tasks is empty
  METHODS open_read
    IMPORTING
      warehouse TYPE string
    EXPORTING
      tasks     TYPE ty_t_open
      messages  TYPE string_table.

  "! The postings of the scanner app that failed on a day
  "! @parameter messages | why there are none to read, as texts
  METHODS errors_read
    IMPORTING
      day      TYPE d
    EXPORTING
      errors   TYPE ty_t_error
      messages TYPE string_table.

ENDINTERFACE.
