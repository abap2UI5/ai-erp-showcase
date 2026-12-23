"! What the process "Goods receipt and goods issue" (zcerp_cl_wm_mob_gm)
"! needs of inventory management and LE-WM. The process knows this
"! interface only; the implementation that asks the system through
"! business-api is zcerp_cl_wm_mob_gm_backend.
INTERFACE zcerp_if_wm_mob_gm_backend
  PUBLIC.

  TYPES:
    "! one item of a purchase order or delivery
    BEGIN OF ty_s_item,
      item     TYPE string,
      material TYPE string,
      plant    TYPE string,
      quantity TYPE string,
      unit     TYPE string,
      "! no further goods receipt (delivery completed or deleted)
      closed   TYPE abap_bool,
    END OF ty_s_item.
  TYPES ty_t_item TYPE STANDARD TABLE OF ty_s_item WITH EMPTY KEY.

  TYPES:
    "! a purchase order or delivery
    BEGIN OF ty_s_document,
      found    TYPE abap_bool,
      "! the number without leading zeros
      document TYPE string,
      t_item   TYPE ty_t_item,
    END OF ty_s_document.

  TYPES:
    "! the available stock of a material on one bin
    BEGIN OF ty_s_stock,
      type     TYPE string,
      bin      TYPE string,
      batch    TYPE string,
      quantity TYPE string,
      unit     TYPE string,
    END OF ty_s_stock.
  TYPES ty_t_stock TYPE STANDARD TABLE OF ty_s_stock WITH EMPTY KEY.

  TYPES:
    "! a transfer order to create
    BEGIN OF ty_s_order,
      movement_type    TYPE string,
      plant            TYPE string,
      storage_location TYPE string,
      material         TYPE string,
      batch            TYPE string,
      quantity         TYPE zcerp_cl_wm_mob_util=>ty_quantity,
      unit             TYPE string,
      source_type      TYPE string,
      source_bin       TYPE string,
      "! initial: the putaway strategy of LE-WM decides
      dest_type        TYPE string,
      dest_bin         TYPE string,
      "! confirm at once
      confirm          TYPE abap_bool,
    END OF ty_s_order.

  "! The base unit of a material.
  "! @parameter result | initial: no such material
  METHODS read_unit
    IMPORTING
      iv_material   TYPE string
    RETURNING
      VALUE(result) TYPE string.

  "! A purchase order and its items.
  "! @parameter result | found = abap_false: no such order
  METHODS read_purchase_order
    IMPORTING
      iv_order      TYPE string
    RETURNING
      VALUE(result) TYPE ty_s_document.

  "! An outbound delivery and its items.
  "! @parameter result | found = abap_false: no such delivery
  METHODS read_delivery
    IMPORTING
      iv_delivery   TYPE string
    RETURNING
      VALUE(result) TYPE ty_s_document.

  "! The available stock of a material in the warehouse, oldest first;
  "! interim storage and stock in quality inspection or blocked left out.
  METHODS read_stock
    IMPORTING
      iv_warehouse  TYPE string
      iv_material   TYPE string
    RETURNING
      VALUE(result) TYPE ty_t_stock.

  "! Posts the goods receipt of a purchase order item (101) and commits.
  "! @parameter ev_document | the material document - initial on an error
  "! @parameter ev_is_error | nothing was posted
  "! @parameter et_message  | the messages, as text
  METHODS post_goods_receipt
    IMPORTING
      iv_order            TYPE string
      iv_item             TYPE string
      iv_material         TYPE string
      iv_plant            TYPE string
      iv_storage_location TYPE string
      iv_quantity         TYPE zcerp_cl_wm_mob_util=>ty_quantity
      iv_unit             TYPE string
    EXPORTING
      ev_document         TYPE string
      ev_is_error         TYPE abap_bool
      et_message          TYPE string_table.

  "! Posts a goods issue to a cost center (201) and commits.
  "! @parameter ev_document | the material document - initial on an error
  "! @parameter ev_is_error | nothing was posted
  "! @parameter et_message  | the messages, as text
  METHODS post_goods_issue
    IMPORTING
      iv_cost_center      TYPE string
      iv_material         TYPE string
      iv_plant            TYPE string
      iv_storage_location TYPE string
      iv_batch            TYPE string
      iv_quantity         TYPE zcerp_cl_wm_mob_util=>ty_quantity
      iv_unit             TYPE string
    EXPORTING
      ev_document         TYPE string
      ev_is_error         TYPE abap_bool
      et_message          TYPE string_table.

  "! Creates a transfer order of one item and commits.
  "! @parameter ev_order    | its number - initial on an error
  "! @parameter ev_dest     | where it goes, `type/bin`
  "! @parameter ev_is_error | nothing was posted
  "! @parameter et_message  | the messages of LE-WM, as text
  METHODS create_order
    IMPORTING
      iv_warehouse TYPE string
      is_order     TYPE ty_s_order
    EXPORTING
      ev_order     TYPE string
      ev_dest      TYPE string
      ev_is_error  TYPE abap_bool
      et_message   TYPE string_table.

  "! Creates the picking transfer order of an outbound delivery and
  "! commits.
  "! @parameter ev_order    | its number - initial on an error
  "! @parameter ev_is_error | nothing was posted
  "! @parameter et_message  | the messages of LE-WM, as text
  METHODS create_delivery_order
    IMPORTING
      iv_warehouse TYPE string
      iv_delivery  TYPE string
    EXPORTING
      ev_order     TYPE string
      ev_is_error  TYPE abap_bool
      et_message   TYPE string_table.

ENDINTERFACE.
