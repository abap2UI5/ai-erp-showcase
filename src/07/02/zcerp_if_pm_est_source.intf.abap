"! <p class="shorttext synchronized" lang="en">Estimate counter readings - data source</p>
"!
"! What the app to estimate missing counter readings (zcerp_cl_pm_est_app)
"! needs to read and post, and nothing about where it comes from.
"! <em>zcerp_cl_pm_est_source_live</em> reads and posts through
"! business-api - in the system, or with source=demo in the sample plant
"! 1000 of its mock (zcerp_cl_99_app_source).
"!
"! The app keeps its source over the roundtrips - hence serializable.
INTERFACE zcerp_if_pm_est_source
  PUBLIC.

  INTERFACES if_serializable_object.

  " A counter: a measuring point that counts up, with its last reading
  TYPES:
    BEGIN OF ty_s_counter,
      " without leading zeros
      point          TYPE string,
      text           TYPE string,
      equipment      TYPE string,
      equipment_text TYPE string,
      " as stored, and as the planner reads it (H: h)
      unit           TYPE string,
      unit_text      TYPE string,
      decimals       TYPE i,
      " never read: initial
      last_date      TYPE d,
      last_value     TYPE zcerp_cl_pm_est_calc=>ty_value,
    END OF ty_s_counter.
  TYPES ty_t_counter TYPE STANDARD TABLE OF ty_s_counter WITH EMPTY KEY.

  "! The active counters with their last reading
  "! @parameter messages | what went wrong, as texts
  METHODS counters_read
    EXPORTING
      counters TYPE ty_t_counter
      messages TYPE string_table.

  "! The readings of a counter since a date, the oldest first - neither
  "! cancelled ones nor estimates of their own
  "! @parameter messages | what went wrong, as texts
  METHODS readings_read
    IMPORTING
      point    TYPE string
      from     TYPE d
    EXPORTING
      readings TYPE zcerp_cl_pm_est_calc=>ty_t_reading
      messages TYPE string_table.

  "! Posts an estimated reading, marked as estimated
  "! @parameter date     | the key date the reading is for
  "! @parameter document | the measurement document - initial on an error
  "! @parameter messages | what the system said, as texts
  METHODS estimate_post
    IMPORTING
      point    TYPE string
      value    TYPE zcerp_cl_pm_est_calc=>ty_value
      unit     TYPE string OPTIONAL
      !date    TYPE d
    EXPORTING
      document TYPE string
      is_error TYPE abap_bool
      messages TYPE string_table.

ENDINTERFACE.
