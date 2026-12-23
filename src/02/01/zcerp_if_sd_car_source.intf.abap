"! <p class="shorttext synchronized" lang="en">Parcel carrier - data source</p>
"!
"! What the app needs to register a delivery with a parcel service: the
"! deliveries to ship, one delivery with its consignee and its packages, the
"! parcel services set up, and a place for the tracking numbers that come
"! back. <em>zcerp_cl_sd_car_source_live</em> reads the system through
"! business-api - or, with the app started with source=demo, the mock of
"! business-api, which keeps the tracking numbers of its sample deliveries
"! for the user.
"!
"! The source lives with the app across roundtrips (serializable).
INTERFACE zcerp_if_sd_car_source
  PUBLIC.

  INTERFACES if_serializable_object.

  " What the user is looking for - an initial field or empty range does not
  " restrict; delivery and shipping_point are the ranges of a select-option
  TYPES:
    BEGIN OF ty_s_filter,
      delivery       TYPE zabaputil_cl_util_util_context=>ty_t_range,
      shipping_point TYPE zabaputil_cl_util_util_context=>ty_t_range,
      " planned goods issue up to this day
      date_to        TYPE d,
      " only deliveries without a tracking number
      open_only      TYPE abap_bool,
    END OF ty_s_filter.

  " One delivery of the list
  TYPES:
    BEGIN OF ty_s_delivery,
      delivery       TYPE string,
      shipping_point TYPE string,
      gi_date        TYPE d,
      ship_to        TYPE string,
      ship_to_name   TYPE string,
      city           TYPE string,
      country        TYPE string,
      " the handling units packed for it - 0: the delivery is one parcel
      packages       TYPE i,
      " the tracking numbers it has, separated by commas
      tracking       TYPE string,
    END OF ty_s_delivery.
  TYPES ty_t_delivery TYPE STANDARD TABLE OF ty_s_delivery WITH EMPTY KEY.

  " One parcel of a delivery: a handling unit, or the delivery itself when
  " nothing is packed
  TYPES:
    BEGIN OF ty_s_package,
      handling_unit TYPE string,
      packaging     TYPE string,
      weight        TYPE zcerp_if_sd_car_carrier=>ty_weight,
      weight_unit   TYPE string,
      tracking      TYPE string,
      " the label as base64, when the source keeps it
      label         TYPE string,
    END OF ty_s_package.
  TYPES ty_t_package TYPE STANDARD TABLE OF ty_s_package WITH EMPTY KEY.

  TYPES:
    BEGIN OF ty_s_detail,
      delivery       TYPE string,
      shipping_point TYPE string,
      gi_date        TYPE d,
      ship_to        TYPE string,
      consignee      TYPE zcerp_if_sd_car_carrier=>ty_s_address,
      t_package      TYPE ty_t_package,
    END OF ty_s_detail.

  " Where a shipping point ships from - the start of its lines on the map
  TYPES:
    BEGIN OF ty_s_ship_point,
      ship_point TYPE string,
      country    TYPE string,
      city       TYPE string,
    END OF ty_s_ship_point.
  TYPES ty_t_ship_point TYPE STANDARD TABLE OF ty_s_ship_point WITH EMPTY KEY.

  "! The deliveries that match the filter, by goods issue date
  "! @parameter messages | what went wrong, as texts - then deliveries is empty
  METHODS deliveries_read
    IMPORTING
      filter     TYPE ty_s_filter
    EXPORTING
      deliveries TYPE ty_t_delivery
      messages   TYPE string_table.

  "! One delivery: its consignee and its parcels
  "! @parameter delivery | the number as the user reads it
  METHODS delivery_read
    IMPORTING
      delivery TYPE string
    EXPORTING
      detail   TYPE ty_s_detail
      messages TYPE string_table.

  "! The parcel services set up
  METHODS carriers_read
    RETURNING
      VALUE(result) TYPE zcerp_if_sd_car_carrier=>ty_t_info.

  "! One parcel service - not bound for an id that is not set up
  METHODS carrier_get
    IMPORTING
      id            TYPE string
    RETURNING
      VALUE(result) TYPE REF TO zcerp_if_sd_car_carrier.

  "! The places of the map of the shipments: the cities the shipping
  "! points ship from, and every city with its coordinates
  METHODS places_read
    EXPORTING
      ship_points TYPE ty_t_ship_point
      cities      TYPE zcerp_cl_99_geo=>ty_t_city.
  "! Keeps the tracking numbers of a shipment with the delivery
  "! @parameter saved    | abap_false: the numbers are not kept - messages say why
  "! @parameter messages | what the user has to know, as texts
  METHODS tracking_save
    IMPORTING
      delivery TYPE string
      labels   TYPE zcerp_if_sd_car_carrier=>ty_t_label
    EXPORTING
      saved    TYPE abap_bool
      messages TYPE string_table.

ENDINTERFACE.
