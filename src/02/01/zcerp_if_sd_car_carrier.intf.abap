"! The simulation checks a parcel and returns a test label with a tracking number.
INTERFACE zcerp_if_sd_car_carrier
  PUBLIC.

  "! A weight in kilogram
  TYPES ty_weight TYPE p LENGTH 13 DECIMALS 3.

  " An address as the parcel service needs it - country as the system keeps
  " it (ISO 3166 alpha-2, DE); the carrier converts what its service needs
  TYPES:
    BEGIN OF ty_s_address,
      name1       TYPE string,
      name2       TYPE string,
      street      TYPE string,
      house       TYPE string,
      postal_code TYPE string,
      city        TYPE string,
      country     TYPE string,
      phone       TYPE string,
      email       TYPE string,
    END OF ty_s_address.

  " One parcel: the handling unit it is in the system and its gross weight
  TYPES:
    BEGIN OF ty_s_parcel,
      handling_unit TYPE string,
      weight        TYPE ty_weight,
    END OF ty_s_parcel.
  TYPES ty_t_parcel TYPE STANDARD TABLE OF ty_s_parcel WITH EMPTY KEY.

  " What is sent: who gets which parcels, as which product. The sender is
  " the carrier's own setting.
  TYPES:
    BEGIN OF ty_s_shipment,
      " the delivery, printed on the label as the reference
      reference TYPE string,
      ship_date TYPE d,
      product   TYPE string,
      consignee TYPE ty_s_address,
      t_parcel  TYPE ty_t_parcel,
    END OF ty_s_shipment.

  " What comes back for one parcel - the label as base64
  TYPES:
    BEGIN OF ty_s_label,
      handling_unit TYPE string,
      tracking      TYPE string,
      label         TYPE string,
      format        TYPE string,
    END OF ty_s_label.
  TYPES ty_t_label TYPE STANDARD TABLE OF ty_s_label WITH EMPTY KEY.

  " The answer of the service: a label per parcel, or what went wrong
  TYPES:
    BEGIN OF ty_s_result,
      error    TYPE abap_bool,
      t_label  TYPE ty_t_label,
      messages TYPE string_table,
      " the body that was sent, to show what the service got
      request  TYPE string,
    END OF ty_s_result.

  TYPES:
    BEGIN OF ty_s_product,
      code TYPE string,
      text TYPE string,
    END OF ty_s_product.
  TYPES ty_t_product TYPE STANDARD TABLE OF ty_s_product WITH EMPTY KEY.

  TYPES:
    BEGIN OF ty_s_info,
      id        TYPE string,
      name      TYPE string,
      t_product TYPE ty_t_product,
      " abap_true: nothing is sent, the answer is made up
      test      TYPE abap_bool,
    END OF ty_s_info.
  TYPES ty_t_info TYPE STANDARD TABLE OF ty_s_info WITH EMPTY KEY.

  "! The service and the products it offers
  METHODS describe
    RETURNING
      VALUE(result) TYPE ty_s_info.

  "! What keeps the shipment from being sent, as texts - nothing when it
  "! can go. Nothing is sent.
  METHODS check
    IMPORTING
      shipment      TYPE ty_s_shipment
    RETURNING
      VALUE(result) TYPE string_table.

  "! Registers the shipment with the service: one tracking number and one
  "! label per parcel, in the order of the parcels
  METHODS ship
    IMPORTING
      shipment      TYPE ty_s_shipment
    RETURNING
      VALUE(result) TYPE ty_s_result.

ENDINTERFACE.
