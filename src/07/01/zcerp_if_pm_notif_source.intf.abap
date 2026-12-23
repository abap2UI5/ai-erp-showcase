"! <p class="shorttext synchronized" lang="en">Report a malfunction - data source</p>
"!
"! What the app to report a malfunction (zcerp_cl_pm_notif_app) needs to
"! read and post, and nothing about where it comes from.
"! <em>zcerp_cl_pm_notif_source_live</em> reads and posts through
"! business-api - in the system, or with source=demo in the sample plant
"! 1000 of its mock (zcerp_cl_99_app_source).
"!
"! The app keeps its source over the roundtrips - hence serializable.
INTERFACE zcerp_if_pm_notif_source
  PUBLIC.

  INTERFACES if_serializable_object.

  " The status of a task
  CONSTANTS:
    BEGIN OF c_task_status,
      outstanding TYPE string VALUE `TSOS`,
      completed   TYPE string VALUE `TSCO`,
      successful  TYPE string VALUE `TSSC`,
    END OF c_task_status.

  " An equipment as the worker scanned it
  TYPES:
    BEGIN OF ty_s_equipment,
      " without leading zeros
      equipment TYPE string,
      text      TYPE string,
      type      TYPE string,
      funct_loc TYPE string,
    END OF ty_s_equipment.

  " A code of a catalog: a damage or an object part
  TYPES:
    BEGIN OF ty_s_code,
      code TYPE string,
      text TYPE string,
    END OF ty_s_code.
  TYPES ty_t_code TYPE STANDARD TABLE OF ty_s_code WITH EMPTY KEY.

  " What the worker reports
  TYPES:
    BEGIN OF ty_s_new,
      equipment TYPE string,
      text      TYPE string,
      " a code of the damages and of the object parts - initial: none
      damage    TYPE string,
      part      TYPE string,
      " 1 very high to 4 low
      priority  TYPE string,
      " the equipment stands still
      breakdown TYPE abap_bool,
    END OF ty_s_new.

  " A task of a notification
  TYPES:
    BEGIN OF ty_s_task,
      key       TYPE string,
      text      TYPE string,
      " the task code as text: check, replace ...
      kind      TYPE string,
      planned   TYPE d,
      " c_task_status
      status    TYPE string,
      done_by   TYPE string,
      done_on   TYPE d,
    END OF ty_s_task.
  TYPES ty_t_task TYPE STANDARD TABLE OF ty_s_task WITH EMPTY KEY.

  " An open notification
  TYPES:
    BEGIN OF ty_s_notif,
      " without leading zeros
      notif          TYPE string,
      text           TYPE string,
      equipment      TYPE string,
      equipment_text TYPE string,
      date           TYPE d,
      priority       TYPE string,
      damage         TYPE string,
      part           TYPE string,
      reporter       TYPE string,
      " with a maintenance order: in process
      order          TYPE string,
      breakdown      TYPE abap_bool,
      tasks          TYPE i,
      " the tasks not completed yet
      tasks_open     TYPE i,
    END OF ty_s_notif.
  TYPES ty_t_notif TYPE STANDARD TABLE OF ty_s_notif WITH EMPTY KEY.

  "! An equipment by its number, as scanned or typed
  "! @parameter messages | what went wrong, as texts - then equipment is initial
  METHODS equipment_read
    IMPORTING
      number    TYPE string
    EXPORTING
      equipment TYPE ty_s_equipment
      messages  TYPE string_table.

  "! The damages and the object parts a worker can choose from
  "! @parameter messages | what went wrong, as texts
  METHODS codes_read
    EXPORTING
      damages  TYPE ty_t_code
      parts    TYPE ty_t_code
      messages TYPE string_table.

  "! Creates and saves a maintenance notification
  "! @parameter notif    | its number without leading zeros - initial on an error
  "! @parameter messages | what the system said, as texts
  METHODS notif_create
    IMPORTING
      new      TYPE ty_s_new
    EXPORTING
      notif    TYPE string
      is_error TYPE abap_bool
      messages TYPE string_table.

  "! The open notifications, the newest first
  "! @parameter reporter | only those this user reported - initial: all
  "! @parameter messages | what went wrong, as texts
  METHODS notifs_read
    IMPORTING
      reporter TYPE string OPTIONAL
    EXPORTING
      notifs   TYPE ty_t_notif
      messages TYPE string_table.

  "! One notification with its tasks
  "! @parameter messages | what went wrong, as texts - then header is initial
  METHODS notif_read
    IMPORTING
      notif    TYPE string
    EXPORTING
      header   TYPE ty_s_notif
      tasks    TYPE ty_t_task
      messages TYPE string_table.

  "! Sets a task completed, or successful once it is completed
  "! @parameter status   | c_task_status-completed or -successful
  "! @parameter messages | what the system said, as texts
  METHODS task_set
    IMPORTING
      notif    TYPE string
      task     TYPE string
      status   TYPE string
    EXPORTING
      is_error TYPE abap_bool
      messages TYPE string_table.

  "! Completes a notification
  "! @parameter messages | what the system said, as texts
  METHODS notif_close
    IMPORTING
      notif    TYPE string
    EXPORTING
      is_error TYPE abap_bool
      messages TYPE string_table.

  "! The user who reports - what "my notifications" are
  METHODS user
    RETURNING
      VALUE(result) TYPE string.

ENDINTERFACE.
