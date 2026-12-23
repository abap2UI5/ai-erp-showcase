"! <p class="shorttext synchronized" lang="en">Record measurements - data source</p>
"!
"! What the mobile process to record measurements and counter readings
"! (zcerp_cl_pm_mob_meas) needs to read and post, and nothing about where
"! it comes from. <em>zcerp_cl_pm_meas_source_live</em> reads and posts
"! through business-api - in the system, or with source=demo in the sample
"! plant 1000 of its mock (zcerp_cl_99_app_source).
INTERFACE zcerp_if_pm_meas_source
  PUBLIC.

  TYPES ty_value TYPE p LENGTH 16 DECIMALS 4.

  " An equipment as the worker scanned it
  TYPES:
    BEGIN OF ty_s_equipment,
      " without leading zeros
      equipment TYPE string,
      text      TYPE string,
    END OF ty_s_equipment.

  " A measuring point of the equipment with its last reading
  TYPES:
    BEGIN OF ty_s_point,
      " without leading zeros
      point      TYPE string,
      text       TYPE string,
      " the unit as stored, and as the worker reads it (CEL: °C)
      unit       TYPE string,
      unit_text  TYPE string,
      decimals   TYPE i,
      " a counter (operating hours, kilometres): it only goes up
      is_counter TYPE abap_bool,
      " the measurement range, where one is maintained
      has_min    TYPE abap_bool,
      min        TYPE ty_value,
      has_max    TYPE abap_bool,
      max        TYPE ty_value,
      " no reading yet: last_date initial
      last_value TYPE ty_value,
      last_date  TYPE d,
      last_by    TYPE string,
    END OF ty_s_point.
  TYPES ty_t_point TYPE STANDARD TABLE OF ty_s_point WITH EMPTY KEY.

  "! An equipment by its number, as scanned or typed
  "! @parameter messages | what went wrong, as texts - then equipment is initial
  METHODS equipment_read
    IMPORTING
      number    TYPE string
    EXPORTING
      equipment TYPE ty_s_equipment
      messages  TYPE string_table.

  "! The active measuring points of an equipment, each with its last reading
  "! @parameter messages | what went wrong, as texts
  METHODS points_read
    IMPORTING
      equipment TYPE string
    EXPORTING
      points    TYPE ty_t_point
      messages  TYPE string_table.

  "! Posts a measurement document: a measured value or a counter reading
  "! @parameter value    | the reading
  "! @parameter document | the number of the document - initial on an error
  "! @parameter messages | what the system said, as texts
  METHODS reading_post
    IMPORTING
      point    TYPE string
      value    TYPE ty_value
      unit     TYPE string OPTIONAL
    EXPORTING
      document TYPE string
      is_error TYPE abap_bool
      messages TYPE string_table.

  "! The user who reads - who the last reading of a point was by
  METHODS user
    RETURNING
      VALUE(result) TYPE string.

ENDINTERFACE.
