"! <p class="shorttext synchronized" lang="en">Packing station - data source</p>
"!
"! What the packing station needs from the warehouse, and nothing about
"! where it comes from. <em>zcerp_cl_ewm_pack_source_live</em> reads and
"! posts in EWM through business-api - on a system, or with
"! <em>source=demo</em> on the sample warehouse of its mock
"! (zcerp_cl_99_app_source). A test double of a process implements it, too.
"!
"! A method that fails says why in <em>messages</em>; empty messages mean it
"! went through. The app keeps its source from one roundtrip to the next.
INTERFACE zcerp_if_ewm_pack_source
  PUBLIC.

  INTERFACES if_serializable_object.

  "! A quantity or a weight
  TYPES ty_quantity TYPE p LENGTH 13 DECIMALS 3.

  " What a scan at the station named: the handling unit that came to it
  " (a tote, a pick HU) or a delivery with all of its handling units
  CONSTANTS:
    BEGIN OF c_work,
      hu       TYPE string VALUE `HU`,
      delivery TYPE string VALUE `DELIVERY`,
    END OF c_work.

  " The work center the packer stands at
  TYPES:
    BEGIN OF ty_s_station,
      warehouse   TYPE string,
      workstation TYPE string,
      description TYPE string,
      " the storage bin of the work center: new packages are created there
      bin         TYPE string,
    END OF ty_s_station.

  " A packaging material the packer can choose for a new package
  TYPES:
    BEGIN OF ty_s_packaging,
      material    TYPE string,
      description TYPE string,
    END OF ty_s_packaging.
  TYPES ty_t_packaging TYPE STANDARD TABLE OF ty_s_packaging WITH EMPTY KEY.

  " One stock item still to be packed: what lies in which handling unit
  TYPES:
    BEGIN OF ty_s_item,
      " the handling unit the stock lies in now
      source_hu   TYPE string,
      " the stock item in that handling unit, as the source knows it
      stock_id    TYPE string,
      product     TYPE string,
      description TYPE string,
      batch       TYPE string,
      quantity    TYPE ty_quantity,
      unit        TYPE string,
    END OF ty_s_item.
  TYPES ty_t_item TYPE STANDARD TABLE OF ty_s_item WITH EMPTY KEY.

  "! The scan engine asks this lookup what a scanned value is
  METHODS lookup
    RETURNING
      VALUE(result) TYPE REF TO z2ui5_if_mob_lookup.

  "! The work center and the packaging materials it offers
  METHODS station_read
    IMPORTING
      warehouse   TYPE string
      workstation TYPE string
    EXPORTING
      station     TYPE ty_s_station
      packagings  TYPE ty_t_packaging
      messages    TYPE string_table.

  "! What is to be packed for a scanned handling unit or delivery
  "! @parameter value     | as scanned: a handling unit or a delivery number
  "! @parameter kind      | c_work-hu or c_work-delivery
  "! @parameter reference | the handling unit or the delivery as the user reads it
  "! @parameter items     | the stock still in it - packed stock is gone
  METHODS work_read
    IMPORTING
      station   TYPE ty_s_station
      value     TYPE string
    EXPORTING
      kind      TYPE string
      reference TYPE string
      items     TYPE ty_t_item
      messages  TYPE string_table.

  "! Creates an empty package of a packaging material on the bin of the station
  "! @parameter handling_unit | the number of the new package
  METHODS package_create
    IMPORTING
      station       TYPE ty_s_station
      packaging     TYPE string
    EXPORTING
      handling_unit TYPE string
      messages      TYPE string_table.

  "! Moves a quantity of a stock item into a package
  METHODS item_pack
    IMPORTING
      station  TYPE ty_s_station
      item     TYPE ty_s_item
      quantity TYPE ty_quantity
      package  TYPE string
    EXPORTING
      messages TYPE string_table.

  "! Writes the weight to a package, closes it and prints its label at the
  "! printer of the station
  "! @parameter weight      | gross weight of the package
  "! @parameter weight_unit | its unit, KG
  "! @parameter warnings    | the package is closed, but something did not
  "!                          work - the label, say
  METHODS package_close
    IMPORTING
      station       TYPE ty_s_station
      handling_unit TYPE string
      weight        TYPE ty_quantity
      weight_unit   TYPE string
    EXPORTING
      warnings      TYPE string_table
      messages      TYPE string_table.

ENDINTERFACE.
