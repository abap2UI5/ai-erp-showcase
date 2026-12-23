"! What the process "Confirm transfer order" (zcerp_cl_wm_mob_to) needs
"! of LE-WM. The process knows this interface only; the implementation that
"! asks LE-WM through business-api is zcerp_cl_wm_mob_to_backend.
INTERFACE zcerp_if_wm_mob_to_backend
  PUBLIC.

  TYPES:
    "! one item of a transfer order
    BEGIN OF ty_s_item,
      item        TYPE string,
      material    TYPE string,
      batch       TYPE string,
      "! the quantity to move, in the base unit
      quantity    TYPE string,
      unit        TYPE string,
      source_type TYPE string,
      source_bin  TYPE string,
      "! the storage unit taken - initial: none
      source_su   TYPE string,
      dest_type   TYPE string,
      dest_bin    TYPE string,
      "! not confirmed yet
      open        TYPE abap_bool,
    END OF ty_s_item.
  TYPES ty_t_item TYPE STANDARD TABLE OF ty_s_item WITH EMPTY KEY.

  TYPES:
    "! a transfer order
    BEGIN OF ty_s_order,
      found         TYPE abap_bool,
      "! the number without leading zeros
      order         TYPE string,
      movement_type TYPE string,
      t_item        TYPE ty_t_item,
    END OF ty_s_order.

  "! The open transfer orders of the warehouse, oldest first.
  "! @parameter et_order    | the numbers without leading zeros
  "! @parameter ev_is_error | the backend could not be asked
  "! @parameter et_message  | the messages, as text
  METHODS read_open_orders
    IMPORTING
      iv_warehouse TYPE string
    EXPORTING
      et_order     TYPE string_table
      ev_is_error  TYPE abap_bool
      et_message   TYPE string_table.

  "! A transfer order and its items, unbuffered.
  "! @parameter iv_order | the number, as scanned
  "! @parameter result   | found = abap_false: no such order
  METHODS read_order
    IMPORTING
      iv_warehouse  TYPE string
      iv_order      TYPE string
    RETURNING
      VALUE(result) TYPE ty_s_order.

  "! Confirms one item and commits; a quantity below the planned one is
  "! confirmed with the rest as difference.
  "! @parameter iv_quantity | the quantity moved, in the base unit
  "! @parameter iv_dest_bin | another bin of the destination storage type -
  "!                          initial: the planned one
  "! @parameter ev_is_error | nothing was posted
  "! @parameter et_message  | the messages of LE-WM, as text
  METHODS confirm_item
    IMPORTING
      iv_warehouse TYPE string
      iv_order     TYPE string
      iv_item      TYPE string
      iv_quantity  TYPE zcerp_cl_wm_mob_util=>ty_quantity
      iv_dest_bin  TYPE string OPTIONAL
    EXPORTING
      ev_is_error  TYPE abap_bool
      et_message   TYPE string_table.

ENDINTERFACE.
