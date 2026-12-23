"! <p class="shorttext synchronized" lang="en">Rework - data source</p>
"!
"! What the recording of rework at the work center needs to read, post and
"! keep, and nothing about where it comes from.
"! <em>zcerp_cl_pp_rew_source_live</em> reads and posts through business-api
"! and keeps the rework in the own table zcerp_pp_rework - in the system, or
"! with source=demo in the sample orders of the mock of business-api
"! (zcerp_cl_99_app_source), the list then kept by the mock.
"!
"! The app keeps its source over the roundtrips - hence serializable.
INTERFACE zcerp_if_pp_rew_source
  PUBLIC.

  INTERFACES if_serializable_object.

  "! A quantity in the unit of the order
  TYPES ty_quantity TYPE p LENGTH 13 DECIMALS 3.

  " The order rework is recorded for
  TYPES:
    BEGIN OF ty_s_order,
      order       TYPE string,
      material    TYPE string,
      plant       TYPE string,
      quantity    TYPE ty_quantity,
      unit        TYPE string,
      " the rework confirmed for the order so far
      rework      TYPE ty_quantity,
      " the system status as the system writes it: REL  PCNF
      status      TYPE string,
      released    TYPE abap_bool,
      completed   TYPE abap_bool,
    END OF ty_s_order.

  " An operation of the order
  TYPES:
    BEGIN OF ty_s_operation,
      operation   TYPE string,
      description TYPE string,
      work_center TYPE string,
    END OF ty_s_operation.
  TYPES ty_t_operation TYPE STANDARD TABLE OF ty_s_operation WITH EMPTY KEY.

  " A key with its text - a reason, a work center
  TYPES:
    BEGIN OF ty_s_key,
      key  TYPE string,
      text TYPE string,
    END OF ty_s_key.
  TYPES ty_t_key TYPE STANDARD TABLE OF ty_s_key WITH EMPTY KEY.

  " Rework as it is recorded
  TYPES:
    BEGIN OF ty_s_entry,
      order       TYPE string,
      operation   TYPE string,
      quantity    TYPE ty_quantity,
      unit        TYPE string,
      " the reason (variance reason of the plant)
      reason      TYPE string,
      text        TYPE string,
      " where the rework is done
      work_center TYPE string,
    END OF ty_s_entry.

  " Rework as it is kept: the entry, who recorded it and whether it is done
  TYPES:
    BEGIN OF ty_s_rework,
      " the confirmation it was posted with: number/counter
      id          TYPE string,
      plant       TYPE string,
      material    TYPE string,
      entry       TYPE ty_s_entry,
      created_at  TYPE string,
      created_by  TYPE string,
      done        TYPE abap_bool,
      done_at     TYPE string,
      done_by     TYPE string,
    END OF ty_s_rework.
  TYPES ty_t_rework TYPE STANDARD TABLE OF ty_s_rework WITH EMPTY KEY.

  "! The order with its operations, the reasons and the work centers of its plant
  "! @parameter messages | what went wrong, as texts - then nothing else
  METHODS order_read
    IMPORTING
      order        TYPE string
    EXPORTING
      header       TYPE ty_s_order
      operations   TYPE ty_t_operation
      reasons      TYPE ty_t_key
      work_centers TYPE ty_t_key
      messages     TYPE string_table.

  "! Records rework: a confirmation of the operation with the rework
  "! quantity, then the row in the list of open rework
  "! @parameter id       | the rework recorded - initial: nothing was posted
  "! @parameter messages | what the system says
  "! @parameter is_error | nothing was posted
  METHODS rework_record
    IMPORTING
      entry    TYPE ty_s_entry
    EXPORTING
      id       TYPE string
      messages TYPE string_table
      is_error TYPE abap_bool.

  "! The rework of a plant, the latest first
  "! @parameter open_only | abap_true: only what is not done yet
  METHODS rework_list
    IMPORTING
      plant         TYPE string
      open_only     TYPE abap_bool DEFAULT abap_true
    RETURNING
      VALUE(result) TYPE ty_t_rework.

  "! Sets rework done
  METHODS rework_done
    IMPORTING
      id       TYPE string
    EXPORTING
      messages TYPE string_table
      is_error TYPE abap_bool.

ENDINTERFACE.
