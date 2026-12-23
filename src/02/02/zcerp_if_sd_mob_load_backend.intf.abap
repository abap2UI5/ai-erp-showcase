"! <p class="shorttext synchronized" lang="en">Load shipment - what the process reads and posts</p>
"!
"! The shipment of the scanner process "Load shipment"
"! (zcerp_cl_sd_mob_load): its stage, its deliveries and what of them is
"! loaded one by one - a handling unit packed for a delivery (packing
"! object 01), or the delivery itself when nothing is packed for it - and
"! the status "loading end" set at the end.
"! <em>zcerp_cl_sd_mob_load_backend</em> reaches the system through
"! business-api; a test hands over a double.
"!
"! The host of the scanner app keeps its backend over the roundtrips -
"! hence serializable.
INTERFACE zcerp_if_sd_mob_load_backend
  PUBLIC.

  INTERFACES if_serializable_object.

  " what is loaded one by one
  TYPES:
    BEGIN OF ty_s_unit,
      " the handling unit, or the delivery when nothing is packed for it -
      " without leading zeros
      unit     TYPE string,
      delivery TYPE string,
      is_hu    TYPE abap_bool,
    END OF ty_s_unit.
  TYPES ty_t_unit TYPE STANDARD TABLE OF ty_s_unit WITH EMPTY KEY.

  TYPES:
    BEGIN OF ty_s_shipment,
      shipment     TYPE string,
      " the highest status set, 0 none to 7 shipment end
      " (zcerp_cl_sd_shp_progress=>stage_of)
      stage        TYPE i,
      plate        TYPE string,
      carrier_name TYPE string,
      t_unit       TYPE ty_t_unit,
    END OF ty_s_shipment.

  "! A shipment with what there is to load
  "! @parameter ev_is_error | abap_true: it was not found or not read
  METHODS read_shipment
    IMPORTING
      iv_shipment TYPE clike
    EXPORTING
      es_shipment TYPE ty_s_shipment
      ev_is_error TYPE abap_bool
      et_message  TYPE string_table.

  "! Sets the status "loading end" of a shipment - the shipment is locked
  "! before and unlocked after
  METHODS set_loading_end
    IMPORTING
      iv_shipment TYPE clike
    EXPORTING
      ev_is_error TYPE abap_bool
      et_message  TYPE string_table.

  "! The handling units among scanned values
  "! @parameter result | those values that are a handling unit
  METHODS find_hus
    IMPORTING
      it_value      TYPE string_table
    RETURNING
      VALUE(result) TYPE string_table.

ENDINTERFACE.
