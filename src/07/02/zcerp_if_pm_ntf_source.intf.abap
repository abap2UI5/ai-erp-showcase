"! <p class="shorttext synchronized" lang="en">Maintenance notifications - data source</p>
"!
"! What the notification board (zcerp_cl_pm_board_app) and the damage
"! analysis (zcerp_cl_pm_cause_app) need to know and do, and nothing about
"! where it comes from. <em>zcerp_cl_pm_ntf_source_live</em> reads and posts
"! through business-api - in the system, or with source=demo in the sample
"! plant 1000 of its mock (zcerp_cl_99_app_source).
"!
"! The apps keep their source over the roundtrips - hence serializable.
INTERFACE zcerp_if_pm_ntf_source
  PUBLIC.

  INTERFACES if_serializable_object.

  "! Hours of a downtime
  TYPES ty_hours TYPE p LENGTH 8 DECIMALS 2.

  " Which notifications are read - an initial field does not restrict
  TYPES:
    BEGIN OF ty_s_filter,
      " the maintenance plants, as a select-option
      plant TYPE zabaputil_cl_util_util_context=>ty_t_range,
      " reported from and to this day
      from  TYPE d,
      to    TYPE d,
    END OF ty_s_filter.

  " One maintenance notification
  TYPES:
    BEGIN OF ty_s_notif,
      notif          TYPE string,
      " M1 maintenance request, M2 malfunction report
      notif_type     TYPE string,
      text           TYPE string,
      " 1 very high to 4 low
      priority       TYPE string,
      date           TYPE d,
      reported_by    TYPE string,
      equipment      TYPE string,
      equipment_text TYPE string,
      funct_loc      TYPE string,
      " the damage of the first item: its code and text
      damage_code    TYPE string,
      damage         TYPE string,
      " the object part of the first item
      part_code      TYPE string,
      part           TYPE string,
      breakdown      TYPE abap_bool,
      downtime       TYPE ty_hours,
      " the maintenance order, without leading zeros
      order          TYPE string,
      " the order is released
      order_released TYPE abap_bool,
      " the notification is completed (NOCO)
      completed      TYPE abap_bool,
      completed_on   TYPE d,
    END OF ty_s_notif.
  TYPES ty_t_notif TYPE STANDARD TABLE OF ty_s_notif WITH EMPTY KEY.

  "! The notifications of the filter, by date, the newest first
  "! @parameter messages | what went wrong, as texts - then notifs is empty
  METHODS notifs_read
    IMPORTING
      filter   TYPE ty_s_filter
    EXPORTING
      notifs   TYPE ty_t_notif
      messages TYPE string_table.

  "! Creates a maintenance order for a notification - its object, text and
  "! priority, one operation of two hours at the mechanical workshop
  "! @parameter order    | the number of the new order
  "! @parameter messages | what the system said, the success as well
  "! @parameter is_error | abap_true: nothing was posted
  METHODS order_create
    IMPORTING
      notif    TYPE string
      start    TYPE d
    EXPORTING
      order    TYPE string
      messages TYPE string_table
      is_error TYPE abap_bool.

  "! Releases a maintenance order
  "! @parameter messages | what the system said, the success as well
  "! @parameter is_error | abap_true: nothing was posted
  METHODS order_release
    IMPORTING
      order    TYPE string
    EXPORTING
      messages TYPE string_table
      is_error TYPE abap_bool.

  "! Completes a notification
  "! @parameter messages | what the system said, the success as well
  "! @parameter is_error | abap_true: nothing was posted
  METHODS notif_close
    IMPORTING
      notif    TYPE string
      date     TYPE d
      time     TYPE t
    EXPORTING
      messages TYPE string_table
      is_error TYPE abap_bool.

ENDINTERFACE.
