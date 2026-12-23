"! <p class="shorttext synchronized" lang="en">Goods issue valuation - data source</p>
"!
"! What the valuation of a goods issue needs to know, and nothing about
"! where it comes from. <em>zcerp_cl_co_val_source_live</em> reads through
"! business-api - in the system, or with source=demo in the sample plant
"! 1000 of its mock (zcerp_cl_99_app_source).
"!
"! The app keeps its source over the roundtrips - hence serializable.
INTERFACE zcerp_if_co_val_source
  PUBLIC.

  INTERFACES if_serializable_object.

  "! A quantity in the base unit of the material
  TYPES ty_quantity TYPE p LENGTH 13 DECIMALS 3.
  "! A price or an amount in the currency of the company code
  TYPES ty_amount TYPE p LENGTH 15 DECIMALS 2.

  " The price control of a valuation
  CONSTANTS:
    BEGIN OF c_price_control,
      standard TYPE string VALUE `S`,
      moving   TYPE string VALUE `V`,
    END OF c_price_control.

  " The valuation of a material in a plant (its valuation area)
  TYPES:
    BEGIN OF ty_s_valuation,
      " abap_false: the plant does not valuate the material - no value is posted
      is_valuated    TYPE abap_bool,
      " c_price_control
      price_control  TYPE string,
      standard_price TYPE ty_amount,
      moving_price   TYPE ty_amount,
      " the prices are for that many units
      price_unit     TYPE i,
      currency       TYPE string,
    END OF ty_s_valuation.

  " The valuation of the stock of a sales order item - valuated on its own
  TYPES:
    BEGIN OF ty_s_so_valuation,
      " abap_false: the item has no stock of its own
      is_valuated    TYPE abap_bool,
      price_control  TYPE string,
      standard_price TYPE ty_amount,
      moving_price   TYPE ty_amount,
      price_unit     TYPE i,
      " the stock of the item and its value
      stock          TYPE ty_quantity,
      stock_value    TYPE ty_amount,
    END OF ty_s_so_valuation.

  " The stock of the material in a storage location of the plant
  TYPES:
    BEGIN OF ty_s_stock,
      location     TYPE string,
      unrestricted TYPE ty_quantity,
      quality      TYPE ty_quantity,
      blocked      TYPE ty_quantity,
      unit         TYPE string,
    END OF ty_s_stock.
  TYPES ty_t_stock TYPE STANDARD TABLE OF ty_s_stock WITH EMPTY KEY.

  "! The valuation of a material in a plant and its own stock there
  "! @parameter text      | the short text of the material
  "! @parameter stock     | per storage location, without special stocks
  "! @parameter messages  | what went wrong, as texts
  METHODS material_read
    IMPORTING
      material  TYPE string
      plant     TYPE string
    EXPORTING
      text      TYPE string
      valuation TYPE ty_s_valuation
      stock     TYPE ty_t_stock
      messages  TYPE string_table.

  "! The valuation of the stock of a sales order item
  "! @parameter messages | what went wrong, as texts
  METHODS so_valuation_read
    IMPORTING
      material     TYPE string
      plant        TYPE string
      sales_order  TYPE string
      item         TYPE string
    EXPORTING
      so_valuation TYPE ty_s_so_valuation
      messages     TYPE string_table.

ENDINTERFACE.
