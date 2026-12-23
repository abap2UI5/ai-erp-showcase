"! <p class="shorttext synchronized" lang="en">Structure of technical objects - data source</p>
"!
"! What the app to create the structure of a plant (zcerp_cl_pm_str_app)
"! needs to read and post, and nothing about where it comes from.
"! <em>zcerp_cl_pm_str_source_live</em> reads and posts through
"! business-api - in the system, or with source=demo in the sample plant
"! 1000 of its mock (zcerp_cl_99_app_source). The templates are no part of
"! it: they are set up in this repository (zcerp_cl_pm_str_tpl).
"!
"! The app keeps its source over the roundtrips - hence serializable.
INTERFACE zcerp_if_pm_str_source
  PUBLIC.

  INTERFACES if_serializable_object.

  " An equipment
  TYPES:
    BEGIN OF ty_s_equipment,
      " without leading zeros
      equipment TYPE string,
      text      TYPE string,
      type      TYPE string,
      plant     TYPE string,
      funct_loc TYPE string,
      superior  TYPE string,
    END OF ty_s_equipment.

  " An equipment to create below another one
  TYPES:
    BEGIN OF ty_s_new,
      text     TYPE string,
      type     TYPE string,
      plant    TYPE string,
      " the equipment it is installed in
      superior TYPE string,
    END OF ty_s_new.

  "! An equipment by its number
  "! @parameter messages | what went wrong, as texts - then equipment is initial
  METHODS equipment_read
    IMPORTING
      number    TYPE string
    EXPORTING
      equipment TYPE ty_s_equipment
      messages  TYPE string_table.

  "! Creates an equipment and installs it in its superior equipment
  "! @parameter equipment | the new number without leading zeros - initial on an error
  "! @parameter messages  | what the system said, as texts
  METHODS equipment_create
    IMPORTING
      new       TYPE ty_s_new
    EXPORTING
      equipment TYPE string
      is_error  TYPE abap_bool
      messages  TYPE string_table.

ENDINTERFACE.
