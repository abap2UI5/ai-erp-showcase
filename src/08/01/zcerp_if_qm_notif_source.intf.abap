"! <p class="shorttext synchronized" lang="en">Quality notifications - data source</p>
"!
"! What the app of the quality notifications (zcerp_cl_qm_notif_app) needs
"! to know and do, and nothing about where it comes from.
"! <em>zcerp_cl_qm_notif_source_live</em> reads and posts through
"! business-api - in the system, or with source=demo in the sample
"! notifications of its mock (zcerp_cl_99_app_source).
"!
"! The app keeps its source over the roundtrips - hence serializable.
INTERFACE zcerp_if_qm_notif_source
  PUBLIC.

  INTERFACES if_serializable_object.

  TYPES ty_quantity TYPE p LENGTH 13 DECIMALS 3.

  " The system status of a notification
  CONSTANTS:
    BEGIN OF c_status,
      " outstanding
      open      TYPE string VALUE `OSNO`,
      " in process
      progress  TYPE string VALUE `NOPR`,
      " completed
      completed TYPE string VALUE `NOCO`,
    END OF c_status.

  " The catalogs a defect is coded with
  CONSTANTS:
    BEGIN OF c_catalog,
      defect   TYPE string VALUE `9`,
      location TYPE string VALUE `E`,
    END OF c_catalog.

  " What the user is looking for - an empty range does not restrict
  TYPES:
    BEGIN OF ty_s_filter,
      " Q1, Q2, Q3 - empty: these three
      type     TYPE zabaputil_cl_util_util_context=>ty_t_range,
      material TYPE zabaputil_cl_util_util_context=>ty_t_range,
    END OF ty_s_filter.

  " One quality notification
  TYPES:
    BEGIN OF ty_s_notif,
      notif      TYPE string,
      " Q1 customer, Q2 vendor, Q3 internal
      type       TYPE string,
      text       TYPE string,
      " 1 very high ... 4 low
      priority   TYPE string,
      material   TYPE string,
      batch      TYPE string,
      lot        TYPE string,
      vendor     TYPE string,
      quantity   TYPE ty_quantity,
      unit       TYPE string,
      created_on TYPE d,
      created_by TYPE string,
      due_date   TYPE d,
      " c_status
      status     TYPE string,
    END OF ty_s_notif.
  TYPES ty_t_notif TYPE STANDARD TABLE OF ty_s_notif WITH EMPTY KEY.

  " One defect of a notification
  TYPES:
    BEGIN OF ty_s_defect,
      notif         TYPE string,
      item          TYPE string,
      code_group    TYPE string,
      code          TYPE string,
      code_text     TYPE string,
      location_group TYPE string,
      location      TYPE string,
      location_text TYPE string,
      text          TYPE string,
    END OF ty_s_defect.
  TYPES ty_t_defect TYPE STANDARD TABLE OF ty_s_defect WITH EMPTY KEY.

  " A code of a catalog
  TYPES:
    BEGIN OF ty_s_code,
      group TYPE string,
      code  TYPE string,
      text  TYPE string,
    END OF ty_s_code.
  TYPES ty_t_code TYPE STANDARD TABLE OF ty_s_code WITH EMPTY KEY.

  "! The notifications that match the filter with their status and their
  "! defects, the newest first
  "! @parameter messages | what went wrong, as texts - then notifs is empty
  METHODS notifs_read
    IMPORTING
      filter   TYPE ty_s_filter
    EXPORTING
      notifs   TYPE ty_t_notif
      defects  TYPE ty_t_defect
      messages TYPE string_table.

  "! The codes of a catalog
  "! @parameter catalog | c_catalog
  METHODS codes_read
    IMPORTING
      catalog  TYPE string
    EXPORTING
      codes    TYPE ty_t_code
      messages TYPE string_table.

  "! Creates a notification with its defects
  "! @parameter header   | type, text, priority, material, batch, lot, quantity, unit
  "! @parameter notif    | the number of the new notification
  "! @parameter messages | what the system said, the success as well
  "! @parameter is_error | abap_true: nothing was created
  METHODS create
    IMPORTING
      header   TYPE ty_s_notif
      defects  TYPE ty_t_defect
    EXPORTING
      notif    TYPE string
      messages TYPE string_table
      is_error TYPE abap_bool.

  "! Adds defects to a notification
  METHODS defects_add
    IMPORTING
      notif    TYPE string
      defects  TYPE ty_t_defect
    EXPORTING
      messages TYPE string_table
      is_error TYPE abap_bool.

  "! Moves a notification on: in process, or completed
  "! @parameter status | c_status-progress or c_status-completed
  METHODS status_set
    IMPORTING
      notif    TYPE string
      status   TYPE string
    EXPORTING
      messages TYPE string_table
      is_error TYPE abap_bool.

ENDINTERFACE.
