"! <p class="shorttext synchronized" lang="en">EDI scheduling agreement - data source</p>
"!
"! What the check of incoming schedule lines reads and posts: the lines the
"! vendor or the customer system sent for scheduling agreements, kept in
"! the inbox table zcerp_mm_edi_in until they are taken over, rejected or
"! set done; the schedule lines planned in the agreements to compare them
"! with; the schedule line posted when one is taken over.
"! <em>zcerp_cl_mm_edi_source_live</em> does it through business-api and the
"! inbox table - in the system, or with source=demo on the purchasing data
"! of the mock and an inbox the mock keeps.
"!
"! The app keeps its source over the roundtrips - hence serializable.
INTERFACE zcerp_if_mm_edi_source
  PUBLIC.

  INTERFACES if_serializable_object.

  TYPES ty_quantity TYPE p LENGTH 13 DECIMALS 3.

  CONSTANTS:
    "! The status of an incoming line
    BEGIN OF cs_status,
      new      TYPE string VALUE `N`,
      taken    TYPE string VALUE `T`,
      rejected TYPE string VALUE `R`,
      done     TYPE string VALUE `D`,
    END OF cs_status.

  " An incoming schedule line
  TYPES:
    BEGIN OF ty_s_inbound,
      " the key in the inbox
      id        TYPE string,
      " the scheduling agreement and its item, without leading zeros
      agreement TYPE string,
      item      TYPE string,
      delivery  TYPE d,
      quantity  TYPE ty_quantity,
      unit      TYPE string,
      " the number of the message of the sender
      reference TYPE string,
      received  TYPE d,
      " a value of cs_status
      status    TYPE string,
      note      TYPE string,
    END OF ty_s_inbound.
  TYPES ty_t_inbound TYPE STANDARD TABLE OF ty_s_inbound WITH EMPTY KEY.

  " A schedule line planned in an agreement
  TYPES:
    BEGIN OF ty_s_planned,
      agreement  TYPE string,
      item       TYPE string,
      sched_line TYPE string,
      material   TYPE string,
      unit       TYPE string,
      delivery   TYPE d,
      quantity   TYPE ty_quantity,
      " received for the line
      received   TYPE ty_quantity,
    END OF ty_s_planned.
  TYPES ty_t_planned TYPE STANDARD TABLE OF ty_s_planned WITH EMPTY KEY.

  TYPES:
    BEGIN OF ty_s_message,
      " Error, Warning, Success, Information
      type TYPE string,
      text TYPE string,
    END OF ty_s_message.
  TYPES ty_t_message TYPE STANDARD TABLE OF ty_s_message WITH EMPTY KEY.

  "! The lines of the inbox, the newest first
  "! @parameter messages | what went wrong, as texts
  METHODS inbound_read
    EXPORTING
      inbound  TYPE ty_t_inbound
      messages TYPE string_table.

  "! Puts lines into the inbox, status new - an upload
  METHODS inbound_add
    IMPORTING
      inbound  TYPE ty_t_inbound
    EXPORTING
      messages TYPE string_table
      is_error TYPE abap_bool.

  "! Sets the status of a line of the inbox, with a note
  METHODS status_set
    IMPORTING
      id       TYPE string
      status   TYPE string
      note     TYPE string OPTIONAL
    EXPORTING
      messages TYPE string_table
      is_error TYPE abap_bool.

  "! The schedule lines planned in the agreements
  "! @parameter agreements | the numbers, without leading zeros
  METHODS planned_read
    IMPORTING
      agreements TYPE string_table
    EXPORTING
      planned    TYPE ty_t_planned
      messages   TYPE string_table.

  "! Posts a schedule line into an agreement: the line given gets the date
  "! and quantity, without a line a new one is added
  METHODS schedule_post
    IMPORTING
      agreement  TYPE string
      item       TYPE string
      sched_line TYPE string OPTIONAL
      delivery   TYPE d
      quantity   TYPE ty_quantity
    EXPORTING
      messages   TYPE ty_t_message
      is_error   TYPE abap_bool.

ENDINTERFACE.
