"! <p class="shorttext synchronized" lang="en">Delivery note with signature - data source</p>
"!
"! What the delivery note app needs to know about outbound deliveries, and
"! where the signed note goes, and nothing about where it comes from.
"! <em>zcerp_cl_ewm_sign_source_live</em> reads the EWM outbound delivery
"! orders through business-api and attaches the note to the delivery
"! (Generic Object Services, technical-api). With <em>source=demo</em> the
"! same class reads the deliveries of the sample warehouse from the mock of
"! business-api (zcerp_cl_99_app_source) and keeps a note in memory.
"!
"! The app keeps its source for the session: an implementation is
"! serialized with it between two roundtrips.
INTERFACE zcerp_if_ewm_sign_source
  PUBLIC.

  INTERFACES if_serializable_object.

  "! A quantity in the unit of the delivery item
  TYPES ty_quantity TYPE p LENGTH 13 DECIMALS 3.

  " What the user is looking for - an initial field or range does not restrict
  TYPES:
    BEGIN OF ty_s_filter,
      " the EWM warehouse number - required on a system
      warehouse TYPE string,
      " the delivery numbers, as a range - values, intervals or patterns
      delivery  TYPE zabaputil_cl_util_util_context=>ty_t_range,
    END OF ty_s_filter.

  " One outbound delivery as the driver signs for it
  TYPES:
    BEGIN OF ty_s_delivery,
      " the delivery number as the user reads it
      delivery    TYPE string,
      " the key of the delivery in the system (the document id) - the
      " note is attached to it
      doc_id      TYPE string,
      warehouse   TYPE string,
      " the ship-to party, as a name
      ship_to     TYPE string,
      " the planned goods issue
      goods_issue TYPE d,
      " a signed note is stored with the delivery already
      signed      TYPE abap_bool,
      " who signed it, when it is signed
      signed_by   TYPE string,
    END OF ty_s_delivery.
  TYPES ty_t_delivery TYPE STANDARD TABLE OF ty_s_delivery WITH EMPTY KEY.

  " One item of a delivery
  TYPES:
    BEGIN OF ty_s_item,
      item        TYPE string,
      product     TYPE string,
      description TYPE string,
      batch       TYPE string,
      quantity    TYPE ty_quantity,
      unit        TYPE string,
    END OF ty_s_item.
  TYPES ty_t_item TYPE STANDARD TABLE OF ty_s_item WITH EMPTY KEY.

  "! The outbound deliveries that match the filter, by delivery number
  "! @parameter messages | what went wrong, as texts - then deliveries is empty
  METHODS deliveries_read
    IMPORTING
      filter     TYPE ty_s_filter
    EXPORTING
      deliveries TYPE ty_t_delivery
      messages   TYPE string_table.

  "! The items of one delivery
  "! @parameter delivery | a row deliveries_read returned
  "! @parameter messages | what went wrong, as texts - then items is empty
  METHODS items_read
    IMPORTING
      delivery TYPE ty_s_delivery
    EXPORTING
      items    TYPE ty_t_item
      messages TYPE string_table.

  "! Stores the signed delivery note with the delivery
  "! @parameter delivery  | a row deliveries_read returned
  "! @parameter driver    | who signed
  "! @parameter file_name | the name of the PDF file
  "! @parameter pdf       | the PDF file
  "! @parameter messages  | what happened, as texts
  "! @parameter is_error  | abap_true: nothing is stored
  METHODS note_store
    IMPORTING
      delivery  TYPE ty_s_delivery
      driver    TYPE string
      file_name TYPE string
      pdf       TYPE xstring
    EXPORTING
      messages  TYPE string_table
      is_error  TYPE abap_bool.

ENDINTERFACE.
