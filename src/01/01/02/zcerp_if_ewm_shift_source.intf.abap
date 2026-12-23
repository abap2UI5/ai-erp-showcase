"! <p class="shorttext synchronized" lang="en">Shift plan of a warehouse - data source</p>
"!
"! What the shift plan needs: the resources of a warehouse with the user
"! logged on to each, and who is planned on which resource in which shift
"! of a day. <em>zcerp_cl_ewm_shift_source_live</em> reads the resources
"! through business-api and keeps the plan in its own table
"! zcerp_ewm_shift - with source=demo the resources of the sample
"! warehouse W100 and a sample plan that stays in the session.
"!
"! The app keeps its source over the roundtrips - hence serializable.
INTERFACE zcerp_if_ewm_shift_source
  PUBLIC.

  INTERFACES if_serializable_object.

  CONSTANTS:
    "! The shifts of a day
    BEGIN OF cs_shift,
      "! 06:00 to 14:00
      early TYPE string VALUE `F`,
      "! 14:00 to 22:00
      late  TYPE string VALUE `S`,
      "! 22:00 to 06:00 of the next day
      night TYPE string VALUE `N`,
    END OF cs_shift.

  TYPES:
    BEGIN OF ty_s_resource,
      resource TYPE string,
      " FORK, HAND ...
      type     TYPE string,
      group    TYPE string,
      " the user logged on now - empty: nobody
      user     TYPE string,
    END OF ty_s_resource.
  TYPES ty_t_resource TYPE STANDARD TABLE OF ty_s_resource WITH EMPTY KEY.

  " A user of the system who can be planned
  TYPES:
    BEGIN OF ty_s_user,
      user TYPE string,
      " first and last name - empty: the system knows none
      name TYPE string,
    END OF ty_s_user.
  TYPES ty_t_user TYPE STANDARD TABLE OF ty_s_user WITH EMPTY KEY.

  " One row of the plan: a resource in a shift of a day, and who works on it
  TYPES:
    BEGIN OF ty_s_shift,
      day      TYPE d,
      " a value of cs_shift
      shift    TYPE string,
      resource TYPE string,
      " empty: planned, but nobody named yet
      user     TYPE string,
    END OF ty_s_shift.
  TYPES ty_t_shift TYPE STANDARD TABLE OF ty_s_shift WITH EMPTY KEY.

  "! The resources of a warehouse
  "! @parameter messages | what went wrong, as texts - then resources is empty
  METHODS resources_read
    IMPORTING
      warehouse TYPE string
    EXPORTING
      resources TYPE ty_t_resource
      messages  TYPE string_table.

  "! Every user of the system who can be planned - not only those logged
  "! on to a resource now
  "! @parameter messages | what went wrong, as texts - then users is empty
  METHODS users_read
    EXPORTING
      users    TYPE ty_t_user
      messages TYPE string_table.

  "! The plan of the days from - to
  METHODS shifts_read
    IMPORTING
      warehouse TYPE string
      from      TYPE d
      to        TYPE d
    EXPORTING
      shifts    TYPE ty_t_shift
      messages  TYPE string_table.

  "! Replaces the plan of the days from - to by the rows given
  "! @parameter is_error | abap_true: nothing was saved
  METHODS shifts_save
    IMPORTING
      warehouse TYPE string
      from      TYPE d
      to        TYPE d
      shifts    TYPE ty_t_shift
    EXPORTING
      messages  TYPE string_table
      is_error  TYPE abap_bool.

ENDINTERFACE.
