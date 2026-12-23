"! What the process "Create transfer requirement" (zcerp_cl_wm_mob_tr) needs of
"! LE-WM. The process knows this interface only; the implementation that
"! asks LE-WM through business-api is zcerp_cl_wm_mob_tr_backend.
INTERFACE zcerp_if_wm_mob_tr_backend
  PUBLIC.

  "! The base unit of a material.
  "! @parameter result | initial: no such material
  METHODS read_unit
    IMPORTING
      iv_material   TYPE string
    RETURNING
      VALUE(result) TYPE string.

  "! Creates a transfer requirement of one item and commits.
  "! @parameter iv_movement_type | the WM movement type (BWLVS)
  "! @parameter iv_dest_type     | destination storage type and bin
  "! @parameter ev_requirement   | its number - initial on an error
  "! @parameter ev_is_error      | nothing was posted
  "! @parameter et_message       | the messages of LE-WM, as text
  METHODS create
    IMPORTING
      iv_warehouse        TYPE string
      iv_movement_type    TYPE string
      iv_plant            TYPE string
      iv_storage_location TYPE string
      iv_material         TYPE string
      iv_quantity         TYPE zcerp_cl_wm_mob_util=>ty_quantity
      iv_unit             TYPE string
      iv_dest_type        TYPE string
      iv_dest_bin         TYPE string
    EXPORTING
      ev_requirement      TYPE string
      ev_is_error         TYPE abap_bool
      et_message          TYPE string_table.

  "! Creates the transfer order of a transfer requirement and commits.
  "! @parameter ev_order    | its number - initial on an error
  "! @parameter ev_is_error | nothing was posted, the requirement stays open
  "! @parameter et_message  | the messages of LE-WM, as text
  METHODS create_order
    IMPORTING
      iv_warehouse   TYPE string
      iv_requirement TYPE string
    EXPORTING
      ev_order       TYPE string
      ev_is_error    TYPE abap_bool
      et_message     TYPE string_table.

ENDINTERFACE.
