"! <p class="shorttext synchronized" lang="en">Performance and key figures - data source</p>
"!
"! What the key figures of a warehouse are made of: the warehouse tasks
"! confirmed in a period, with who confirmed them, when, how long they
"! waited and whether they had a difference. <em>zcerp_cl_ewm_kpi_source_live</em>
"! reads them through business-api - in the system, or with source=demo the
"! shift of the sample warehouse W100 in its mock.
"!
"! The app keeps its source over the roundtrips - hence serializable.
INTERFACE zcerp_if_ewm_kpi_source
  PUBLIC.

  INTERFACES if_serializable_object.

  " One confirmed warehouse task
  TYPES:
    BEGIN OF ty_s_task,
      task           TYPE string,
      process_type   TYPE string,
      queue          TYPE string,
      " the resource (forklift, scanner) and the user who confirmed it
      resource       TYPE string,
      user           TYPE string,
      from_type      TYPE string,
      from_bin       TYPE string,
      to_type        TYPE string,
      to_bin         TYPE string,
      " when it was confirmed, in the time zone of the user
      confirmed_on   TYPE d,
      confirmed_hour TYPE i,
      " minutes from its creation to its confirmation
      wait_minutes   TYPE i,
      " confirmed with a difference quantity
      difference     TYPE abap_bool,
    END OF ty_s_task.
  TYPES ty_t_task TYPE STANDARD TABLE OF ty_s_task WITH EMPTY KEY.

  "! The tasks of a warehouse confirmed in the last hours
  "! @parameter messages | what went wrong, as texts - then tasks is empty
  METHODS tasks_read
    IMPORTING
      warehouse TYPE string
      hours     TYPE i
    EXPORTING
      tasks     TYPE ty_t_task
      messages  TYPE string_table.

ENDINTERFACE.
