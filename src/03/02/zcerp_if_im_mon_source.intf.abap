"! <p class="shorttext synchronized" lang="en">Stock monitor - data source</p>
"!
"! What the stock monitor needs to know about one storage location - its
"! stock with the price of every material, and the goods movements of the
"! last days - and nothing about where it comes from.
"! <em>zcerp_cl_im_mon_source_live</em> reads through business-api - in the
"! system, or in the sample data of its mock. The app holds its source
"! between roundtrips, so a source is serializable.
INTERFACE zcerp_if_im_mon_source
  PUBLIC.

  INTERFACES if_serializable_object.

  "! A quantity in the base unit of a material
  TYPES ty_quantity TYPE p LENGTH 13 DECIMALS 3.
  "! An amount, or a price per base unit
  TYPES ty_amount TYPE p LENGTH 15 DECIMALS 4.

  CONSTANTS:
    "! What a movement does with the stock of the storage location
    BEGIN OF cs_direction,
      in         TYPE string VALUE `IN`,
      out        TYPE string VALUE `OUT`,
      " from one stock type to another - the quantity stays
      stock_type TYPE string VALUE `TYPE`,
    END OF cs_direction.

  " One storage location of a plant
  TYPES:
    BEGIN OF ty_s_location,
      location TYPE string,
      name     TYPE string,
    END OF ty_s_location.
  TYPES ty_t_location TYPE STANDARD TABLE OF ty_s_location WITH EMPTY KEY.

  " The stock of a material in the storage location, per batch
  TYPES:
    BEGIN OF ty_s_stock,
      material     TYPE string,
      description  TYPE string,
      batch        TYPE string,
      unrestricted TYPE ty_quantity,
      inspection   TYPE ty_quantity,
      blocked      TYPE ty_quantity,
      unit         TYPE string,
      " the price of one base unit in the valuation of the plant - initial:
      " the material is not valuated
      price        TYPE ty_amount,
      currency     TYPE string,
    END OF ty_s_stock.
  TYPES ty_t_stock TYPE STANDARD TABLE OF ty_s_stock WITH EMPTY KEY.

  " One item of a material document that moved stock into or out of the
  " storage location
  TYPES:
    BEGIN OF ty_s_movement,
      document      TYPE string,
      year          TYPE string,
      item          TYPE string,
      posting_date  TYPE d,
      entry_date    TYPE d,
      entry_time    TYPE t,
      user          TYPE string,
      movement_type TYPE string,
      movement_text TYPE string,
      material      TYPE string,
      description   TYPE string,
      batch         TYPE string,
      " in the base unit, always positive - direction says which way
      quantity      TYPE ty_quantity,
      unit          TYPE string,
      " a value of cs_direction
      direction     TYPE string,
    END OF ty_s_movement.
  TYPES ty_t_movement TYPE STANDARD TABLE OF ty_s_movement WITH EMPTY KEY.

  "! The storage locations of a plant
  METHODS locations_read
    IMPORTING
      plant     TYPE string
    EXPORTING
      locations TYPE ty_t_location
      messages  TYPE string_table.

  "! The stock of the storage location with its prices - rows without any
  "! quantity are left out
  "! @parameter messages | what went wrong, as texts - then stock is empty
  METHODS stock_read
    IMPORTING
      plant    TYPE string
      location TYPE string
    EXPORTING
      stock    TYPE ty_t_stock
      messages TYPE string_table.

  "! The goods movements into and out of the storage location posted from
  "! a day on, the newest first; a transfer to the storage location is
  "! read from the item of the storage location that gives it
  "! @parameter messages | what went wrong, as texts - then movements is empty
  METHODS movements_read
    IMPORTING
      plant     TYPE string
      location  TYPE string
      date_from TYPE d
    EXPORTING
      movements TYPE ty_t_movement
      messages  TYPE string_table.

ENDINTERFACE.
