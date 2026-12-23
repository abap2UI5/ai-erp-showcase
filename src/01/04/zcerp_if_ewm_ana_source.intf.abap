"! <p class="shorttext synchronized" lang="en">Warehouse analysis - data source</p>
"!
"! What the analysis of a warehouse looks at: its stock quant by quant with
"! the day it came in, its bins with whether they are empty, and how often
"! each bin was touched by a warehouse task in a period and when the tasks
"! were confirmed.
"! <em>zcerp_cl_ewm_ana_source_live</em> reads them through business-api -
"! in the system, or with source=demo the sample warehouse W100 of its mock.
"!
"! The app keeps its source over the roundtrips - hence serializable.
INTERFACE zcerp_if_ewm_ana_source
  PUBLIC.

  INTERFACES if_serializable_object.

  TYPES ty_quantity TYPE p LENGTH 13 DECIMALS 3.

  " One quant of the stock
  TYPES:
    BEGIN OF ty_s_quant,
      bin           TYPE string,
      storage_type  TYPE string,
      product       TYPE string,
      description   TYPE string,
      quantity      TYPE ty_quantity,
      unit          TYPE string,
      handling_unit TYPE string,
      " the day of the goods receipt - initial: not known
      received      TYPE d,
      " days since then
      age_days      TYPE i,
    END OF ty_s_quant.
  TYPES ty_t_quant TYPE STANDARD TABLE OF ty_s_quant WITH EMPTY KEY.

  " One storage bin
  TYPES:
    BEGIN OF ty_s_bin,
      bin          TYPE string,
      storage_type TYPE string,
      section      TYPE string,
      empty        TYPE abap_bool,
      " blocked for putaway or removal
      blocked      TYPE abap_bool,
    END OF ty_s_bin.
  TYPES ty_t_bin TYPE STANDARD TABLE OF ty_s_bin WITH EMPTY KEY.

  " How often a bin was the source or the destination of a confirmed task
  TYPES:
    BEGIN OF ty_s_access,
      bin          TYPE string,
      storage_type TYPE string,
      tasks        TYPE i,
    END OF ty_s_access.
  TYPES ty_t_access TYPE STANDARD TABLE OF ty_s_access WITH EMPTY KEY.

  " When a task of the period was confirmed, in the time zone of the user
  TYPES:
    BEGIN OF ty_s_move,
      confirmed_on   TYPE d,
      confirmed_hour TYPE i,
    END OF ty_s_move.
  TYPES ty_t_move TYPE STANDARD TABLE OF ty_s_move WITH EMPTY KEY.

  "! The stock, the bins and the accesses of a warehouse
  "! @parameter days     | the accesses of that many days
  "! @parameter moves    | the confirmed tasks of these days, one row each
  "! @parameter messages | what went wrong, as texts
  METHODS analysis_read
    IMPORTING
      warehouse TYPE string
      days      TYPE i
    EXPORTING
      quants    TYPE ty_t_quant
      bins      TYPE ty_t_bin
      accesses  TYPE ty_t_access
      moves     TYPE ty_t_move
      messages  TYPE string_table.

ENDINTERFACE.
