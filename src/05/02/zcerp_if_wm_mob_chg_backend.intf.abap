"! What the process "Posting change" (zcerp_cl_wm_mob_chg) needs of the
"! warehouse. The process knows this interface only, so it runs under ABAP
"! Unit with a test double; the implementation that reaches LE-WM and
"! inventory management through business-api is zcerp_cl_wm_mob_chg_backend.
INTERFACE zcerp_if_wm_mob_chg_backend
  PUBLIC.

  "! a quantity: up to 15 digits before and 6 after the decimal point
  TYPES ty_quantity TYPE p LENGTH 16 DECIMALS 6.

  TYPES:
    "! a quant of a material on a bin
    BEGIN OF ty_s_quant,
      storage_type     TYPE string,
      bin              TYPE string,
      su               TYPE string,
      material         TYPE string,
      plant            TYPE string,
      storage_location TYPE string,
      batch            TYPE string,
      "! the stock category (BESTQ): initial unrestricted, Q quality
      "! inspection, S blocked
      category         TYPE string,
      "! what can be moved: not reserved for a transfer order
      available        TYPE ty_quantity,
      unit             TYPE string,
    END OF ty_s_quant.
  TYPES ty_t_quant TYPE STANDARD TABLE OF ty_s_quant WITH EMPTY KEY.

  TYPES:
    "! what is posted
    BEGIN OF ty_s_transfer,
      "! the quant the stock comes from
      s_quant       TYPE ty_s_quant,
      "! the movement type: 321 quality to unrestricted, 322 back, 343
      "! blocked to unrestricted, 344 back
      movement_type TYPE string,
      quantity      TYPE ty_quantity,
    END OF ty_s_transfer.

  "! The quants of a material on a bin.
  "! @parameter iv_bin      | the bin, as scanned
  "! @parameter iv_material | the material, as scanned - initial: every material
  "! @parameter et_quant    | empty: nothing of it there
  "! @parameter ev_is_error | the quants could not be read
  "! @parameter et_message  | the messages of the backend, as text
  METHODS read_quants
    IMPORTING
      iv_warehouse TYPE string
      iv_bin       TYPE string
      iv_material  TYPE string OPTIONAL
    EXPORTING
      et_quant     TYPE ty_t_quant
      ev_is_error  TYPE abap_bool
      et_message   TYPE string_table.

  "! Posts the change of the stock category in inventory management and
  "! moves the quant in the warehouse with a transfer order of the same
  "! movement type - two calls, each with its own commit.
  "! @parameter ev_document       | the material document - initial: nothing posted
  "! @parameter ev_transfer_order | the transfer order - initial: not created,
  "!                                et_message says why
  "! @parameter ev_is_error       | nothing was posted
  "! @parameter et_message        | the messages of the backend, as text
  METHODS transfer
    IMPORTING
      iv_warehouse      TYPE string
      is_transfer       TYPE ty_s_transfer
    EXPORTING
      ev_document       TYPE string
      ev_transfer_order TYPE string
      ev_is_error       TYPE abap_bool
      et_message        TYPE string_table.

ENDINTERFACE.
