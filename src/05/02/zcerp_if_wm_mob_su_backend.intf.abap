"! What the process "Move storage unit" (zcerp_cl_wm_mob_su) needs of
"! LE-WM. The process knows this interface only; the implementation that
"! asks LE-WM through business-api is zcerp_cl_wm_mob_su_backend.
INTERFACE zcerp_if_wm_mob_su_backend
  PUBLIC.

  TYPES:
    "! one quant on a storage unit
    BEGIN OF ty_s_content,
      material TYPE string,
      batch    TYPE string,
      quantity TYPE string,
      unit     TYPE string,
    END OF ty_s_content.
  TYPES ty_t_content TYPE STANDARD TABLE OF ty_s_content WITH EMPTY KEY.

  TYPES:
    "! a storage unit and where it is
    BEGIN OF ty_s_su,
      "! the storage unit number without leading zeros
      su        TYPE string,
      "! storage type and bin it is on
      type      TYPE string,
      bin       TYPE string,
      "! it is the source or destination of an open transfer order
      moving    TYPE abap_bool,
      t_content TYPE ty_t_content,
    END OF ty_s_su.

  "! Reads a storage unit and its quants.
  "! @parameter iv_warehouse | the warehouse number
  "! @parameter iv_su        | the storage unit number, as scanned
  "! @parameter es_su        | initial when ev_is_error is set
  "! @parameter ev_is_error  | not found in the warehouse, or not readable
  "! @parameter et_message   | the messages, as text
  METHODS read_su
    IMPORTING
      iv_warehouse TYPE string
      iv_su        TYPE string
    EXPORTING
      es_su        TYPE ty_s_su
      ev_is_error  TYPE abap_bool
      et_message   TYPE string_table.

  "! Moves the storage unit to the bin with a transfer order that is
  "! confirmed at once, then commits.
  "! @parameter iv_movement_type | the WM movement type (BWLVS)
  "! @parameter ev_order         | the transfer order - initial on an error
  "! @parameter ev_is_error      | nothing was posted
  "! @parameter et_message       | the messages of LE-WM, as text
  METHODS move
    IMPORTING
      iv_warehouse     TYPE string
      iv_su            TYPE string
      iv_movement_type TYPE string
      iv_dest_type     TYPE string
      iv_dest_bin      TYPE string
    EXPORTING
      ev_order         TYPE string
      ev_is_error      TYPE abap_bool
      et_message       TYPE string_table.

ENDINTERFACE.
