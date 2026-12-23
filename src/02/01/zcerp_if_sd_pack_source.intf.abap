"! <p class="shorttext synchronized" lang="en">Packing desk - data source</p>
"!
"! What the packing desk needs to read and to post on the handling units
"! of an outbound delivery, and nothing about where it comes from.
"! <em>zcerp_cl_sd_pack_source_live</em> reads and posts through
"! business-api - every posting is one call with its own commit. With the
"! app started with source=demo business-api answers with its mock, which
"! keeps what was packed on its sample deliveries for the user.
"!
"! The app keeps its source between roundtrips, so a source is
"! serializable.
INTERFACE zcerp_if_sd_pack_source
  PUBLIC.

  INTERFACES if_serializable_object.

  "! A quantity in the unit of its row
  TYPES ty_quantity TYPE p LENGTH 13 DECIMALS 3.

  " what a row of a handling unit holds
  CONSTANTS:
    BEGIN OF cs_kind,
      " a quantity of a delivery item
      material TYPE string VALUE `M`,
      " another handling unit
      hu       TYPE string VALUE `H`,
    END OF cs_kind.

  " The header of an outbound delivery
  TYPES:
    BEGIN OF ty_s_delivery,
      delivery       TYPE string,
      shipping_point TYPE string,
      ship_to        TYPE string,
      ship_to_name   TYPE string,
      " the goods issue is posted: nothing can be packed any more
      gi_posted      TYPE abap_bool,
    END OF ty_s_delivery.

  " One item of the delivery: what is to be packed
  TYPES:
    BEGIN OF ty_s_item,
      item        TYPE string,
      material    TYPE string,
      description TYPE string,
      batch       TYPE string,
      quantity    TYPE ty_quantity,
      unit        TYPE string,
      plant       TYPE string,
      location    TYPE string,
    END OF ty_s_item.
  TYPES ty_t_item TYPE STANDARD TABLE OF ty_s_item WITH EMPTY KEY.

  " One handling unit of the delivery
  TYPES:
    BEGIN OF ty_s_hu,
      handling_unit TYPE string,
      " the packaging material and its short text
      packaging     TYPE string,
      description   TYPE string,
      " the handling unit it is packed into - initial: top level
      parent        TYPE string,
    END OF ty_s_hu.
  TYPES ty_t_hu TYPE STANDARD TABLE OF ty_s_hu WITH EMPTY KEY.

  " One row of what a handling unit holds: a quantity of an item or
  " another handling unit
  TYPES:
    BEGIN OF ty_s_content,
      handling_unit TYPE string,
      " cs_kind
      kind          TYPE string,
      item          TYPE string,
      material      TYPE string,
      batch         TYPE string,
      quantity      TYPE ty_quantity,
      unit          TYPE string,
      " the handling unit packed in, for kind hu
      sub_hu        TYPE string,
    END OF ty_s_content.
  TYPES ty_t_content TYPE STANDARD TABLE OF ty_s_content WITH EMPTY KEY.

  " A packaging material the user can pick for a new handling unit
  TYPES:
    BEGIN OF ty_s_packaging,
      material    TYPE string,
      description TYPE string,
    END OF ty_s_packaging.
  TYPES ty_t_packaging TYPE STANDARD TABLE OF ty_s_packaging WITH EMPTY KEY.

  " One message of a posting
  TYPES:
    BEGIN OF ty_s_message,
      " Error, Warning, Success, Information
      type TYPE string,
      text TYPE string,
    END OF ty_s_message.
  TYPES ty_t_message TYPE STANDARD TABLE OF ty_s_message WITH EMPTY KEY.

  "! One delivery with what is to be packed and what is packed
  "! @parameter messages | what went wrong, as texts - then header is initial
  METHODS delivery_read
    IMPORTING
      delivery TYPE string
    EXPORTING
      header   TYPE ty_s_delivery
      items    TYPE ty_t_item
      hus      TYPE ty_t_hu
      contents TYPE ty_t_content
      messages TYPE string_table.

  "! The packaging materials a new handling unit can be made of
  METHODS packagings_read
    EXPORTING
      packagings TYPE ty_t_packaging
      messages   TYPE string_table.

  "! Creates an empty handling unit for the delivery
  "! @parameter handling_unit | the number of the new handling unit
  "! @parameter error         | abap_true: nothing was posted
  METHODS hu_create
    IMPORTING
      delivery      TYPE string
      packaging     TYPE string
    EXPORTING
      handling_unit TYPE string
      messages      TYPE ty_t_message
      error         TYPE abap_bool.

  "! Packs a quantity of a delivery item into a handling unit
  "! @parameter error | abap_true: nothing was posted
  METHODS material_pack
    IMPORTING
      delivery      TYPE string
      handling_unit TYPE string
      item          TYPE string
      quantity      TYPE ty_quantity
    EXPORTING
      messages      TYPE ty_t_message
      error         TYPE abap_bool.

  "! Takes a quantity of a delivery item out of a handling unit
  "! @parameter error | abap_true: nothing was posted
  METHODS material_unpack
    IMPORTING
      delivery      TYPE string
      handling_unit TYPE string
      item          TYPE string
      quantity      TYPE ty_quantity
    EXPORTING
      messages      TYPE ty_t_message
      error         TYPE abap_bool.

  "! Packs a handling unit into another one
  "! @parameter handling_unit | the outer handling unit
  "! @parameter sub_hu        | the handling unit packed into it
  "! @parameter error         | abap_true: nothing was posted
  METHODS hu_pack
    IMPORTING
      delivery      TYPE string
      handling_unit TYPE string
      sub_hu        TYPE string
    EXPORTING
      messages      TYPE ty_t_message
      error         TYPE abap_bool.

  "! Takes a handling unit out of the one it is packed into
  "! @parameter error | abap_true: nothing was posted
  METHODS hu_unpack
    IMPORTING
      delivery      TYPE string
      handling_unit TYPE string
      sub_hu        TYPE string
    EXPORTING
      messages      TYPE ty_t_message
      error         TYPE abap_bool.

  "! Deletes an empty handling unit
  "! @parameter error | abap_true: nothing was posted
  METHODS hu_delete
    IMPORTING
      delivery      TYPE string
      handling_unit TYPE string
    EXPORTING
      messages      TYPE ty_t_message
      error         TYPE abap_bool.

ENDINTERFACE.
