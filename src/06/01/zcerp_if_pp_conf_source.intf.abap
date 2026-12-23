"! <p class="shorttext synchronized" lang="en">Confirmation - data source</p>
"!
"! What the confirmation of production orders needs to read and post, and
"! nothing about where it comes from. <em>zcerp_cl_pp_conf_source_live</em>
"! reads and posts through business-api - in the system, or with
"! source=demo in the sample orders of its mock (zcerp_cl_99_app_source).
"!
"! The app keeps its source over the roundtrips - hence serializable.
INTERFACE zcerp_if_pp_conf_source
  PUBLIC.

  INTERFACES if_serializable_object.

  "! A quantity or a time
  TYPES ty_quantity TYPE p LENGTH 13 DECIMALS 3.

  " The order a confirmation is for
  TYPES:
    BEGIN OF ty_s_order,
      order       TYPE string,
      material    TYPE string,
      description TYPE string,
      plant       TYPE string,
      quantity    TYPE ty_quantity,
      delivered   TYPE ty_quantity,
      unit        TYPE string,
      " the system status as the system writes it: REL  PCNF
      status      TYPE string,
      released    TYPE abap_bool,
      " technically completed or closed - nothing can be confirmed
      completed   TYPE abap_bool,
    END OF ty_s_order.

  " One operation and what was confirmed on it so far
  TYPES:
    BEGIN OF ty_s_operation,
      operation   TYPE string,
      description TYPE string,
      work_center TYPE string,
      quantity    TYPE ty_quantity,
      yield       TYPE ty_quantity,
      scrap       TYPE ty_quantity,
      unit        TYPE string,
      " finally confirmed
      final       TYPE abap_bool,
    END OF ty_s_operation.
  TYPES ty_t_operation TYPE STANDARD TABLE OF ty_s_operation WITH EMPTY KEY.

  " One confirmation as it is proposed and posted
  TYPES:
    BEGIN OF ty_s_entry,
      order        TYPE string,
      operation    TYPE string,
      yield        TYPE ty_quantity,
      scrap        TYPE ty_quantity,
      " the reason for the scrap (variance reason)
      scrap_reason TYPE string,
      unit         TYPE string,
      " the first three activities of the operation: set-up, machine, labour
      setup        TYPE ty_quantity,
      machine      TYPE ty_quantity,
      labor        TYPE ty_quantity,
      time_unit    TYPE string,
      " abap_true: final confirmation of the operation
      final        TYPE abap_bool,
      text         TYPE string,
    END OF ty_s_entry.

  " One confirmation posted on the order
  TYPES:
    BEGIN OF ty_s_confirmation,
      confirmation TYPE string,
      counter      TYPE string,
      operation    TYPE string,
      yield        TYPE ty_quantity,
      scrap        TYPE ty_quantity,
      unit         TYPE string,
      posting_date TYPE d,
      created_by   TYPE string,
      final        TYPE abap_bool,
      " cancelled - it no longer counts
      cancelled    TYPE abap_bool,
    END OF ty_s_confirmation.
  TYPES ty_t_confirmation TYPE STANDARD TABLE OF ty_s_confirmation WITH EMPTY KEY.

  TYPES:
    "! A reason for a variance with its text
    BEGIN OF ty_s_reason,
      reason TYPE string,
      text   TYPE string,
    END OF ty_s_reason.
  TYPES ty_t_reason TYPE STANDARD TABLE OF ty_s_reason WITH EMPTY KEY.

  "! The order and its operations, with what was confirmed on each
  "! @parameter messages | what went wrong, as texts - then header is initial
  METHODS order_read
    IMPORTING
      order      TYPE string
    EXPORTING
      header     TYPE ty_s_order
      operations TYPE ty_t_operation
      messages   TYPE string_table.

  "! What the system proposes for a confirmation of an operation: the open
  "! yield and the activities that go with it
  "! @parameter yield    | the yield to propose the activities for - 0: the open quantity
  "! @parameter messages | what went wrong, as texts - then entry is initial
  METHODS proposal_read
    IMPORTING
      order     TYPE string
      operation TYPE string
      yield     TYPE ty_quantity DEFAULT 0
    EXPORTING
      entry     TYPE ty_s_entry
      messages  TYPE string_table.

  "! Posts a confirmation
  "! @parameter confirmation | confirmation number and counter of the posting
  "! @parameter messages     | what the system said, the success as well
  "! @parameter is_error     | abap_true: nothing was posted
  METHODS confirm
    IMPORTING
      entry        TYPE ty_s_entry
    EXPORTING
      confirmation TYPE string
      messages     TYPE string_table
      is_error     TYPE abap_bool.

  "! The confirmations of an order, the newest first
  "! @parameter messages | what went wrong, as texts
  METHODS confirmations_read
    IMPORTING
      order         TYPE string
    EXPORTING
      confirmations TYPE ty_t_confirmation
      messages      TYPE string_table.

  "! Cancels a confirmation
  "! @parameter messages | what the system said, the success as well
  "! @parameter is_error | abap_true: nothing was posted
  METHODS cancel
    IMPORTING
      confirmation TYPE string
      counter      TYPE string
    EXPORTING
      messages     TYPE string_table
      is_error     TYPE abap_bool.

  "! The reasons for a variance - scrap - of a plant, sorted by reason
  "! @parameter messages | what went wrong, as texts
  METHODS reasons_read
    IMPORTING
      plant    TYPE string
    EXPORTING
      reasons  TYPE ty_t_reason
      messages TYPE string_table.

ENDINTERFACE.
