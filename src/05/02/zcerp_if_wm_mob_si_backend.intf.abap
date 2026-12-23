"! What the process "Stock display" (zcerp_cl_wm_mob_si) needs of the
"! warehouse. The process knows this interface only, so it runs under ABAP
"! Unit with a test double; the implementation that reaches LE-WM through
"! business-api is zcerp_cl_wm_mob_si_backend. Every method reads, none
"! buffers.
INTERFACE zcerp_if_wm_mob_si_backend
  PUBLIC.

  "! a quantity: up to 15 digits before and 6 after the decimal point
  TYPES ty_quantity TYPE p LENGTH 16 DECIMALS 6.

  TYPES:
    "! a quant - the stock of one material on one bin, in a storage unit or not
    BEGIN OF ty_s_quant,
      storage_type   TYPE string,
      bin            TYPE string,
      "! the storage unit, without leading zeros - initial: none
      su             TYPE string,
      "! as the worker knows it, without leading zeros
      material       TYPE string,
      plant          TYPE string,
      batch          TYPE string,
      "! the stock category (BESTQ): initial unrestricted, Q quality
      "! inspection, S blocked, R returns
      stock_category TYPE string,
      "! the total stock of the quant
      quantity       TYPE ty_quantity,
      "! what of it is available - not reserved for a transfer order
      available      TYPE ty_quantity,
      unit           TYPE string,
    END OF ty_s_quant.
  TYPES ty_t_quant TYPE STANDARD TABLE OF ty_s_quant WITH EMPTY KEY.

  "! The storage types a bin exists in - a bin is scanned without its type.
  "! @parameter et_type     | empty: the bin does not exist
  "! @parameter ev_is_error | the bins could not be read
  "! @parameter et_message  | the messages of the backend, as text
  METHODS read_bin_types
    IMPORTING
      iv_warehouse TYPE string
      iv_bin       TYPE string
    EXPORTING
      et_type      TYPE string_table
      ev_is_error  TYPE abap_bool
      et_message   TYPE string_table.

  "! The quants of a bin or of a material in the warehouse.
  "! @parameter iv_bin      | the bin, as scanned - or
  "! @parameter iv_material | the material, as scanned
  "! @parameter et_quant    | empty: nothing there
  "! @parameter ev_is_error | the quants could not be read
  "! @parameter et_message  | the messages of the backend, as text
  METHODS read_quants
    IMPORTING
      iv_warehouse TYPE string
      iv_bin       TYPE string OPTIONAL
      iv_material  TYPE string OPTIONAL
    EXPORTING
      et_quant     TYPE ty_t_quant
      ev_is_error  TYPE abap_bool
      et_message   TYPE string_table.

  "! A storage unit: where it is and what it holds.
  "! @parameter iv_su           | the storage unit, as scanned
  "! @parameter ev_found        | abap_false: it does not exist in the
  "!                              warehouse, or could not be read
  "! @parameter ev_storage_type | where it is
  "! @parameter ev_bin          | where it is
  "! @parameter et_quant        | its quants
  METHODS read_su
    IMPORTING
      iv_warehouse    TYPE string
      iv_su           TYPE string
    EXPORTING
      ev_found        TYPE abap_bool
      ev_storage_type TYPE string
      ev_bin          TYPE string
      et_quant        TYPE ty_t_quant.

ENDINTERFACE.
