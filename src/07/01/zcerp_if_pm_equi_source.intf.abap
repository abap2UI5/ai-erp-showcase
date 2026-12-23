"! <p class="shorttext synchronized" lang="en">Equipment - data source</p>
"!
"! What the equipment app (zcerp_cl_pm_equi_app) needs to know, and nothing
"! about where it comes from. <em>zcerp_cl_pm_equi_source_live</em> reads
"! through business-api - in the system, or with source=demo in the sample
"! plant 1000 of its mock (zcerp_cl_99_app_source).
"!
"! The app keeps its source over the roundtrips - hence serializable.
INTERFACE zcerp_if_pm_equi_source
  PUBLIC.

  INTERFACES if_serializable_object.

  "! A reading or a limit of a measuring point
  TYPES ty_value TYPE p LENGTH 16 DECIMALS 4.

  " What a technical object is
  CONSTANTS:
    BEGIN OF c_kind,
      funct_loc TYPE string VALUE `F`,
      equipment TYPE string VALUE `E`,
    END OF c_kind.

  " One technical object of the structure of a plant
  TYPES:
    BEGIN OF ty_s_object,
      " the functional location, or the equipment without leading zeros
      key           TYPE string,
      " c_kind
      kind          TYPE string,
      " the object it is part of: the superior functional location or
      " equipment - initial for the top
      parent        TYPE string,
      text          TYPE string,
      " the equipment type (EQART), the structure indicator of a location
      type          TYPE string,
      " open notifications of the object, and the highest priority among
      " them (1 very high)
      open_notifs   TYPE i,
      priority      TYPE string,
    END OF ty_s_object.
  TYPES ty_t_object TYPE STANDARD TABLE OF ty_s_object WITH EMPTY KEY.

  " The master data of an equipment
  TYPES:
    BEGIN OF ty_s_equipment,
      equipment      TYPE string,
      text           TYPE string,
      type           TYPE string,
      manufacturer   TYPE string,
      model          TYPE string,
      serial         TYPE string,
      " year and month of construction
      built          TYPE string,
      funct_loc      TYPE string,
      superior       TYPE string,
      plant          TYPE string,
      abc            TYPE string,
      acquired_on    TYPE d,
      value          TYPE p LENGTH 12 DECIMALS 2,
      currency       TYPE string,
      weight         TYPE p LENGTH 13 DECIMALS 3,
      weight_unit    TYPE string,
    END OF ty_s_equipment.

  " A measuring point of an equipment
  TYPES:
    BEGIN OF ty_s_point,
      " without leading zeros
      point      TYPE string,
      text       TYPE string,
      unit       TYPE string,
      " a counter (operating hours) rather than a measured value
      is_counter TYPE abap_bool,
      " the measurement range, where one is maintained
      has_min    TYPE abap_bool,
      min        TYPE ty_value,
      has_max    TYPE abap_bool,
      max        TYPE ty_value,
      target     TYPE ty_value,
      last_value TYPE ty_value,
      last_date  TYPE d,
    END OF ty_s_point.
  TYPES ty_t_point TYPE STANDARD TABLE OF ty_s_point WITH EMPTY KEY.

  " A reading of a measuring point
  TYPES:
    BEGIN OF ty_s_reading,
      date  TYPE d,
      time  TYPE t,
      value TYPE ty_value,
    END OF ty_s_reading.
  TYPES ty_t_reading TYPE STANDARD TABLE OF ty_s_reading WITH EMPTY KEY.

  " A notification of an equipment
  TYPES:
    BEGIN OF ty_s_notif,
      notif     TYPE string,
      text      TYPE string,
      date      TYPE d,
      priority  TYPE string,
      damage    TYPE string,
      " the object part: its code and text
      part_code TYPE string,
      part      TYPE string,
      completed TYPE abap_bool,
    END OF ty_s_notif.
  TYPES ty_t_notif TYPE STANDARD TABLE OF ty_s_notif WITH EMPTY KEY.

  "! The functional locations and equipments of a plant, with their open
  "! notifications
  "! @parameter messages | what went wrong, as texts - then objects is empty
  METHODS structure_read
    IMPORTING
      plant    TYPE string
    EXPORTING
      objects  TYPE ty_t_object
      messages TYPE string_table.

  "! One equipment, its measuring points with the last reading, and its
  "! notifications of the last year, the newest first
  "! @parameter messages | what went wrong, as texts - then header is initial
  METHODS equipment_read
    IMPORTING
      equipment TYPE string
    EXPORTING
      header    TYPE ty_s_equipment
      points    TYPE ty_t_point
      notifs    TYPE ty_t_notif
      messages  TYPE string_table.

  "! The readings of a measuring point, the oldest first - a counter gives
  "! the difference to the reading before
  "! @parameter messages | what went wrong, as texts
  METHODS readings_read
    IMPORTING
      point    TYPE string
      from     TYPE d
    EXPORTING
      readings TYPE ty_t_reading
      messages TYPE string_table.

ENDINTERFACE.
