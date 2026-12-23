"! <p class="shorttext synchronized" lang="en">Goods movement - data source</p>
"!
"! What the free goods movement needs to read and post, and nothing about
"! where it comes from. <em>zcerp_cl_im_gm_source_live</em> reads and posts
"! through business-api - in the system, or in the sample data of its mock.
"! The app holds its source between roundtrips, so a source is
"! serializable.
INTERFACE zcerp_if_im_gm_source
  PUBLIC.

  INTERFACES if_serializable_object.

  "! A quantity in the unit of the material
  TYPES ty_quantity TYPE p LENGTH 13 DECIMALS 3.

  CONSTANTS:
    "! What a movement type does with the stock - says the GM code of the
    "! posting and the fields an item needs
    BEGIN OF cs_kind,
      " the stock leaves: to a cost center, an order, the scrap
      issue      TYPE string VALUE `ISSUE`,
      " the stock comes in without a purchase order
      receipt    TYPE string VALUE `RECEIPT`,
      " to another storage location or plant
      transfer   TYPE string VALUE `TRANSFER`,
      " from one stock type to another in the same place
      stock_type TYPE string VALUE `STOCK_TYPE`,
    END OF cs_kind.

  " One movement type and its text
  TYPES:
    BEGIN OF ty_s_movement,
      movement_type TYPE string,
      text          TYPE string,
    END OF ty_s_movement.
  TYPES ty_t_movement TYPE STANDARD TABLE OF ty_s_movement WITH EMPTY KEY.

  " A material as the posting needs it: its unit, whether it has batches
  TYPES:
    BEGIN OF ty_s_material,
      material    TYPE string,
      description TYPE string,
      unit        TYPE string,
      batches     TYPE abap_bool,
    END OF ty_s_material.
  TYPES ty_t_material TYPE STANDARD TABLE OF ty_s_material WITH EMPTY KEY.

  " One storage location of a plant
  TYPES:
    BEGIN OF ty_s_location,
      plant    TYPE string,
      location TYPE string,
      name     TYPE string,
    END OF ty_s_location.
  TYPES ty_t_location TYPE STANDARD TABLE OF ty_s_location WITH EMPTY KEY.

  " The header of the material document
  TYPES:
    BEGIN OF ty_s_header,
      movement_type TYPE string,
      " a value of cs_kind
      kind          TYPE string,
      posting_date  TYPE d,
      document_date TYPE d,
      text          TYPE string,
      reference     TYPE string,
    END OF ty_s_header.

  " One item: what, how much, from where, and the account assignment or the
  " target the movement type asks for
  TYPES:
    BEGIN OF ty_s_item,
      material    TYPE string,
      quantity    TYPE ty_quantity,
      unit        TYPE string,
      plant       TYPE string,
      location    TYPE string,
      batch       TYPE string,
      cost_center TYPE string,
      order_id    TYPE string,
      to_plant    TYPE string,
      to_location TYPE string,
      text        TYPE string,
    END OF ty_s_item.
  TYPES ty_t_item TYPE STANDARD TABLE OF ty_s_item WITH EMPTY KEY.

  "! The texts of movement types, in the language of the user - a movement
  "! type without a text is left out
  METHODS movements_read
    IMPORTING
      movement_types TYPE string_table
    EXPORTING
      movements      TYPE ty_t_movement
      messages       TYPE string_table.

  "! Unit, batch management and short text of materials - a material that
  "! does not exist is left out
  METHODS materials_read
    IMPORTING
      materials TYPE string_table
    EXPORTING
      result    TYPE ty_t_material
      messages  TYPE string_table.

  "! The storage locations of plants
  METHODS locations_read
    IMPORTING
      plants    TYPE string_table
    EXPORTING
      locations TYPE ty_t_location
      messages  TYPE string_table.

  "! Posts the items as one material document and commits it - all of them
  "! or none
  "! @parameter document | the material document - initial on an error
  "! @parameter year     | its year
  "! @parameter is_error | abap_true: nothing was posted, messages say why
  METHODS post
    IMPORTING
      header   TYPE ty_s_header
      items    TYPE ty_t_item
    EXPORTING
      document TYPE string
      year     TYPE string
      is_error TYPE abap_bool
      messages TYPE string_table.

ENDINTERFACE.
