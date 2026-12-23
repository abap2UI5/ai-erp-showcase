"! <p class="shorttext synchronized" lang="en">Relocation with requisition - data source</p>
"!
"! What the relocation with a purchase requisition needs to read and post,
"! and nothing about where it comes from.
"! <em>zcerp_cl_im_reloc_source_live</em> reads and posts through
"! business-api - in the system, or in the sample data of its mock. The
"! app holds its source between roundtrips, so a source is serializable.
INTERFACE zcerp_if_im_reloc_source
  PUBLIC.

  INTERFACES if_serializable_object.

  "! A quantity in the base unit of the material
  TYPES ty_quantity TYPE p LENGTH 13 DECIMALS 3.

  " A material: its short text, its base unit, whether it has batches
  TYPES:
    BEGIN OF ty_s_material,
      material    TYPE string,
      description TYPE string,
      unit        TYPE string,
      batches     TYPE abap_bool,
    END OF ty_s_material.

  " The unrestricted stock of the material in a storage location, per batch
  TYPES:
    BEGIN OF ty_s_stock,
      plant        TYPE string,
      location     TYPE string,
      batch        TYPE string,
      unrestricted TYPE ty_quantity,
      unit         TYPE string,
    END OF ty_s_stock.
  TYPES ty_t_stock TYPE STANDARD TABLE OF ty_s_stock WITH EMPTY KEY.

  " One storage location of a plant
  TYPES:
    BEGIN OF ty_s_location,
      plant    TYPE string,
      location TYPE string,
      name     TYPE string,
    END OF ty_s_location.
  TYPES ty_t_location TYPE STANDARD TABLE OF ty_s_location WITH EMPTY KEY.

  " What is relocated, from where to where, for whom - and whether the
  " giving storage location is replenished by a purchase requisition
  TYPES:
    BEGIN OF ty_s_request,
      material      TYPE string,
      batch         TYPE string,
      quantity      TYPE ty_quantity,
      unit          TYPE string,
      from_plant    TYPE string,
      from_location TYPE string,
      to_plant      TYPE string,
      to_location   TYPE string,
      " the cost center that asks for it - the requirement tracking number
      " of the requisition
      cost_center   TYPE string,
      " who asks for it - the requisitioner of the requisition
      requester     TYPE string,
      replenish     TYPE abap_bool,
      " when the replenishment is needed
      delivery_date TYPE d,
    END OF ty_s_request.

  "! A material - initial when it does not exist
  METHODS material_read
    IMPORTING
      material TYPE string
    EXPORTING
      result   TYPE ty_s_material
      messages TYPE string_table.

  "! The unrestricted stock of a material in the storage locations of a
  "! plant - rows without any are left out
  METHODS stock_read
    IMPORTING
      material TYPE string
      plant    TYPE string
    EXPORTING
      stock    TYPE ty_t_stock
      messages TYPE string_table.

  "! The storage locations of plants
  METHODS locations_read
    IMPORTING
      plants    TYPE string_table
    EXPORTING
      locations TYPE ty_t_location
      messages  TYPE string_table.

  "! Posts the relocation and commits it; then, with replenish, creates the
  "! purchase requisition for the giving storage location and commits it
  "! @parameter document    | the material document - initial on an error
  "! @parameter year        | its year
  "! @parameter requisition | the purchase requisition - initial when none
  "!                          was asked for or it failed (warnings say why)
  "! @parameter is_error    | abap_true: nothing was posted, messages say why
  "! @parameter warnings    | the relocation is posted, the requisition not
  METHODS post
    IMPORTING
      request     TYPE ty_s_request
    EXPORTING
      document    TYPE string
      year        TYPE string
      requisition TYPE string
      is_error    TYPE abap_bool
      messages    TYPE string_table
      warnings    TYPE string_table.

ENDINTERFACE.
