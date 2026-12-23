"! <p class="shorttext synchronized" lang="en">Material master - data source</p>
"!
"! What the material master display reads and changes: the materials found
"! by number or text; one material with its texts, units of measure,
"! plants, valuation, bill of material and the purchasing documents it is
"! ordered with; its weights, the MRP controller of a plant and the
"! deletion flag. <em>zcerp_cl_mm_mat_source_live</em> does it through
"! business-api - in the system, or with source=demo on the master data of
"! its mock.
"!
"! The app keeps its source over the roundtrips - hence serializable.
INTERFACE zcerp_if_mm_mat_source
  PUBLIC.

  INTERFACES if_serializable_object.

  TYPES ty_quantity TYPE p LENGTH 13 DECIMALS 3.
  TYPES ty_amount TYPE p LENGTH 15 DECIMALS 2.

  " A material found
  TYPES:
    BEGIN OF ty_s_material,
      material TYPE string,
      text     TYPE string,
      type     TYPE string,
      unit     TYPE string,
    END OF ty_s_material.
  TYPES ty_t_material TYPE STANDARD TABLE OF ty_s_material WITH EMPTY KEY.

  " The basic data of a material
  TYPES:
    BEGIN OF ty_s_basic,
      material    TYPE string,
      text        TYPE string,
      type        TYPE string,
      group       TYPE string,
      industry    TYPE string,
      unit        TYPE string,
      gross       TYPE ty_quantity,
      net         TYPE ty_quantity,
      weight_unit TYPE string,
      size        TYPE string,
      spec        TYPE string,
      batch       TYPE abap_bool,
      created_on  TYPE d,
      created_by  TYPE string,
      changed_on  TYPE d,
      changed_by  TYPE string,
      " flagged for deletion
      deleted     TYPE abap_bool,
    END OF ty_s_basic.

  " A text of a material in a language
  TYPES:
    BEGIN OF ty_s_text,
      language TYPE string,
      text     TYPE string,
    END OF ty_s_text.
  TYPES ty_t_text TYPE STANDARD TABLE OF ty_s_text WITH EMPTY KEY.

  " A unit of measure: so many base units are numerator / denominator
  TYPES:
    BEGIN OF ty_s_unit,
      unit        TYPE string,
      numerator   TYPE ty_quantity,
      denominator TYPE ty_quantity,
      ean         TYPE string,
      gross       TYPE ty_quantity,
      weight_unit TYPE string,
      dimensions  TYPE string,
    END OF ty_s_unit.
  TYPES ty_t_unit TYPE STANDARD TABLE OF ty_s_unit WITH EMPTY KEY.

  " The data of a plant
  TYPES:
    BEGIN OF ty_s_plant,
      plant          TYPE string,
      mrp_type       TYPE string,
      mrp_controller TYPE string,
      procurement    TYPE string,
      lead_time      TYPE i,
      safety_stock   TYPE ty_quantity,
      reorder_point  TYPE ty_quantity,
      purch_group    TYPE string,
      deleted        TYPE abap_bool,
    END OF ty_s_plant.
  TYPES ty_t_plant TYPE STANDARD TABLE OF ty_s_plant WITH EMPTY KEY.

  " The valuation in a valuation area
  TYPES:
    BEGIN OF ty_s_valuation,
      area           TYPE string,
      " S standard price, V moving average
      price_control  TYPE string,
      standard_price TYPE ty_amount,
      moving_price   TYPE ty_amount,
      price_unit     TYPE i,
      currency       TYPE string,
    END OF ty_s_valuation.
  TYPES ty_t_valuation TYPE STANDARD TABLE OF ty_s_valuation WITH EMPTY KEY.

  " The header of a bill of material
  TYPES:
    BEGIN OF ty_s_bom,
      number     TYPE string,
      plant      TYPE string,
      base_qty   TYPE ty_quantity,
      base_unit  TYPE string,
      valid_from TYPE d,
      text       TYPE string,
    END OF ty_s_bom.

  " A component of a bill of material
  TYPES:
    BEGIN OF ty_s_component,
      item      TYPE string,
      component TYPE string,
      text      TYPE string,
      quantity  TYPE ty_quantity,
      unit      TYPE string,
    END OF ty_s_component.
  TYPES ty_t_component TYPE STANDARD TABLE OF ty_s_component WITH EMPTY KEY.

  " A purchasing document the material is ordered with
  TYPES:
    BEGIN OF ty_s_document,
      order       TYPE string,
      item        TYPE string,
      " F purchase order, L scheduling agreement
      category    TYPE string,
      order_date  TYPE d,
      vendor      TYPE string,
      vendor_name TYPE string,
      quantity    TYPE ty_quantity,
      unit        TYPE string,
      value       TYPE ty_amount,
      currency    TYPE string,
      plant       TYPE string,
      delivered   TYPE abap_bool,
    END OF ty_s_document.
  TYPES ty_t_document TYPE STANDARD TABLE OF ty_s_document WITH EMPTY KEY.

  TYPES:
    BEGIN OF ty_s_message,
      " Error, Warning, Success, Information
      type TYPE string,
      text TYPE string,
    END OF ty_s_message.
  TYPES ty_t_message TYPE STANDARD TABLE OF ty_s_message WITH EMPTY KEY.

  "! The materials whose number or text contains the search - all when it
  "! is initial
  "! @parameter messages | what went wrong, as texts
  METHODS materials_find
    IMPORTING
      search    TYPE string
    EXPORTING
      materials TYPE ty_t_material
      messages  TYPE string_table.

  "! One material with its texts, units, plants and their valuation
  METHODS material_read
    IMPORTING
      material   TYPE string
    EXPORTING
      basic      TYPE ty_s_basic
      texts      TYPE ty_t_text
      units      TYPE ty_t_unit
      plants     TYPE ty_t_plant
      valuations TYPE ty_t_valuation
      messages   TYPE string_table.

  "! The bill of material of a material in a plant, production usage
  "! @parameter messages | why there is none
  METHODS bom_read
    IMPORTING
      material   TYPE string
      plant      TYPE string
    EXPORTING
      bom        TYPE ty_s_bom
      components TYPE ty_t_component
      messages   TYPE string_table.

  "! The purchasing documents the material is ordered with, the newest first
  METHODS documents_read
    IMPORTING
      material  TYPE string
    EXPORTING
      documents TYPE ty_t_document
      messages  TYPE string_table.

  "! Changes gross and net weight and their unit
  METHODS weight_change
    IMPORTING
      material    TYPE string
      gross       TYPE ty_quantity
      net         TYPE ty_quantity
      weight_unit TYPE string
    EXPORTING
      messages    TYPE ty_t_message
      is_error    TYPE abap_bool.

  "! Changes the MRP controller of a plant
  METHODS mrp_controller_change
    IMPORTING
      material   TYPE string
      plant      TYPE string
      controller TYPE string
    EXPORTING
      messages   TYPE ty_t_message
      is_error   TYPE abap_bool.

  "! Sets or takes back the deletion flag - of the material, or of a plant
  "! @parameter plant | initial: the material at client level
  METHODS deletion_flag_set
    IMPORTING
      material TYPE string
      plant    TYPE string OPTIONAL
      flag     TYPE abap_bool
    EXPORTING
      messages TYPE ty_t_message
      is_error TYPE abap_bool.

ENDINTERFACE.
