"! <p class="shorttext synchronized" lang="en">Delivery rework - data source</p>
"!
"! What the delivery rework needs to read and to post on an outbound
"! delivery, and nothing about where it comes from.
"! <em>zcerp_cl_sd_dlv_source_live</em> reads and posts through business-api
"! - every posting is one call with its own commit. With the app started
"! with source=demo business-api answers with its mock, which keeps the
"! postings on its sample deliveries for the user.
"!
"! The app keeps its source between roundtrips, so a source is
"! serializable.
INTERFACE zcerp_if_sd_dlv_source
  PUBLIC.

  INTERFACES if_serializable_object.

  "! A quantity in the unit of its row
  TYPES ty_quantity TYPE p LENGTH 13 DECIMALS 3.
  "! A weight in the unit of its row
  TYPES ty_weight TYPE p LENGTH 15 DECIMALS 3.

  " the goods issue status of a delivery, as ERP keeps it
  CONSTANTS:
    BEGIN OF cs_gi_status,
      none TYPE string VALUE `A`,
      done TYPE string VALUE `C`,
    END OF cs_gi_status.

  " What the user is looking for - an initial field or empty range does not
  " restrict. delivery and shipping_point are the ranges of a select-option
  " (values in upper case, patterns with *)
  TYPES:
    BEGIN OF ty_s_filter,
      delivery       TYPE zabaputil_cl_util_util_context=>ty_t_range,
      shipping_point TYPE zabaputil_cl_util_util_context=>ty_t_range,
      " the planned goods issue date, from and to
      date_from      TYPE d,
      date_to        TYPE d,
      " only deliveries whose goods issue is not posted
      open_only      TYPE abap_bool,
    END OF ty_s_filter.

  " One outbound delivery: its header
  TYPES:
    BEGIN OF ty_s_delivery,
      delivery       TYPE string,
      delivery_type  TYPE string,
      shipping_point TYPE string,
      ship_to        TYPE string,
      ship_to_name   TYPE string,
      gi_date        TYPE d,
      " cs_gi_status - initial: the system does not say
      gi_status      TYPE string,
      gross_weight   TYPE ty_weight,
      net_weight     TYPE ty_weight,
      weight_unit    TYPE string,
    END OF ty_s_delivery.
  TYPES ty_t_delivery TYPE STANDARD TABLE OF ty_s_delivery WITH EMPTY KEY.

  " One item of a delivery
  TYPES:
    BEGIN OF ty_s_item,
      item          TYPE string,
      material      TYPE string,
      description   TYPE string,
      " the delivery quantity and the picked quantity, in unit
      quantity      TYPE ty_quantity,
      picked        TYPE ty_quantity,
      unit          TYPE string,
      batch         TYPE string,
      plant         TYPE string,
      location      TYPE string,
      " the item needs serial numbers: it has a serial number profile
      serial_needed TYPE abap_bool,
    END OF ty_s_item.
  TYPES ty_t_item TYPE STANDARD TABLE OF ty_s_item WITH EMPTY KEY.

  " One partner of the delivery header: ship-to, sold-to, forwarding agent ...
  TYPES:
    BEGIN OF ty_s_partner,
      " the partner function, internal: AG, WE, SP ...
      function TYPE string,
      partner  TYPE string,
      name     TYPE string,
    END OF ty_s_partner.
  TYPES ty_t_partner TYPE STANDARD TABLE OF ty_s_partner WITH EMPTY KEY.

  " One serial number assigned to an item
  TYPES:
    BEGIN OF ty_s_serial,
      item     TYPE string,
      material TYPE string,
      serial   TYPE string,
    END OF ty_s_serial.
  TYPES ty_t_serial TYPE STANDARD TABLE OF ty_s_serial WITH EMPTY KEY.

  " The weight of one unit of an item, in the weight unit of the delivery
  TYPES:
    BEGIN OF ty_s_weight_item,
      item     TYPE string,
      material TYPE string,
      quantity TYPE ty_quantity,
      unit     TYPE string,
      " the gross weight of one unit of the material
      per_unit TYPE ty_weight,
      " abap_false: the material master has no weight for the unit
      known    TYPE abap_bool,
    END OF ty_s_weight_item.
  TYPES ty_t_weight_item TYPE STANDARD TABLE OF ty_s_weight_item WITH EMPTY KEY.

  " One handling unit of the delivery and the weight of its packaging,
  " in the weight unit of the delivery
  TYPES:
    BEGIN OF ty_s_hu,
      handling_unit TYPE string,
      packaging     TYPE string,
      tare          TYPE ty_weight,
    END OF ty_s_hu.
  TYPES ty_t_hu TYPE STANDARD TABLE OF ty_s_hu WITH EMPTY KEY.

  " One message of a posting
  TYPES:
    BEGIN OF ty_s_message,
      " Error, Warning, Success, Information
      type TYPE string,
      text TYPE string,
    END OF ty_s_message.
  TYPES ty_t_message TYPE STANDARD TABLE OF ty_s_message WITH EMPTY KEY.

  "! The deliveries that match the filter
  "! @parameter messages | what went wrong, as texts - then deliveries is empty
  METHODS deliveries_read
    IMPORTING
      filter     TYPE ty_s_filter
    EXPORTING
      deliveries TYPE ty_t_delivery
      messages   TYPE string_table.

  "! One delivery in detail
  "! @parameter messages | what went wrong, as texts - then header is initial
  METHODS delivery_read
    IMPORTING
      delivery TYPE string
    EXPORTING
      header   TYPE ty_s_delivery
      items    TYPE ty_t_item
      partners TYPE ty_t_partner
      serials  TYPE ty_t_serial
      messages TYPE string_table.

  "! What the weight of a delivery is made of: the items with the weight of
  "! one unit and the handling units with their packaging, both in the
  "! weight unit of the delivery
  "! @parameter weight_unit | the weight unit of the delivery - KG where it has none
  METHODS weight_read
    IMPORTING
      delivery    TYPE string
      weight_unit TYPE string
    EXPORTING
      items       TYPE ty_t_weight_item
      hus         TYPE ty_t_hu
      messages    TYPE string_table.

  "! Changes the delivery quantity of an item
  "! @parameter error | abap_true: nothing was posted
  METHODS quantity_change
    IMPORTING
      delivery TYPE string
      item     TYPE string
      quantity TYPE ty_quantity
      unit     TYPE string
    EXPORTING
      messages TYPE ty_t_message
      error    TYPE abap_bool.

  "! Sets the picked quantity of an item
  "! @parameter error | abap_true: nothing was posted
  METHODS pick_change
    IMPORTING
      delivery TYPE string
      item     TYPE string
      picked   TYPE ty_quantity
      unit     TYPE string
    EXPORTING
      messages TYPE ty_t_message
      error    TYPE abap_bool.

  "! Deletes an item
  "! @parameter error | abap_true: nothing was posted
  METHODS item_delete
    IMPORTING
      delivery TYPE string
      item     TYPE string
    EXPORTING
      messages TYPE ty_t_message
      error    TYPE abap_bool.

  "! Puts another partner into a partner function of the header
  "! @parameter error | abap_true: nothing was posted
  METHODS partner_change
    IMPORTING
      delivery TYPE string
      function TYPE string
      partner  TYPE string
    EXPORTING
      messages TYPE ty_t_message
      error    TYPE abap_bool.

  "! Assigns serial numbers to an item
  "! @parameter create_missing | abap_true: a serial number without a master
  "!                             record gets one first
  "! @parameter error          | abap_true: nothing was posted
  METHODS serials_add
    IMPORTING
      delivery       TYPE string
      item           TYPE string
      material       TYPE string
      serials        TYPE string_table
      create_missing TYPE abap_bool DEFAULT abap_false
    EXPORTING
      messages       TYPE ty_t_message
      error          TYPE abap_bool.

  "! Posts the goods issue of the delivery
  "! @parameter error | abap_true: nothing was posted
  METHODS goods_issue_post
    IMPORTING
      delivery TYPE string
    EXPORTING
      messages TYPE ty_t_message
      error    TYPE abap_bool.

  "! Reverses the goods issue of the delivery
  "! @parameter error | abap_true: nothing was posted
  METHODS goods_issue_reverse
    IMPORTING
      delivery TYPE string
    EXPORTING
      messages TYPE ty_t_message
      error    TYPE abap_bool.

  "! Writes the gross and the net weight into the header
  "! @parameter error | abap_true: nothing was posted
  METHODS weight_change
    IMPORTING
      delivery     TYPE string
      gross_weight TYPE ty_weight
      net_weight   TYPE ty_weight
      weight_unit  TYPE string
    EXPORTING
      messages     TYPE ty_t_message
      error        TYPE abap_bool.

ENDINTERFACE.
