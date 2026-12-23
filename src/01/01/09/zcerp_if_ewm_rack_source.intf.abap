"! <p class="shorttext synchronized" lang="en">3D high-bay rack - data source</p>
"!
"! What the 3D high-bay rack needs to know, and nothing about where it comes
"! from: the trays of a storage type - every storage bin that has an aisle
"! (rack row), a stack (compartment) and a level - with what EWM keeps
"! on them as they fill up, and the stock that lies on them.
"! <em>zcerp_cl_ewm_rack_source_live</em> reads EWM through business-api -
"! the system, or with source=demo the sample warehouse of its mock.
INTERFACE zcerp_if_ewm_rack_source
  PUBLIC.

  "! A quantity, a weight or a volume
  TYPES ty_amount TYPE p LENGTH 13 DECIMALS 3.

  " One tray: a storage bin of the rack and how full it is
  TYPES:
    BEGIN OF ty_s_tray,
      bin           TYPE string,
      storage_type  TYPE string,
      aisle         TYPE string,
      stack         TYPE string,
      level         TYPE string,
      " the capacity of the bin and what lies on it - initial: not known
      max_weight    TYPE ty_amount,
      weight        TYPE ty_amount,
      weight_unit   TYPE string,
      max_volume    TYPE ty_amount,
      volume        TYPE ty_amount,
      volume_unit   TYPE string,
      " how many handling units fit, how many are there
      max_units     TYPE i,
      units         TYPE i,
      " nothing may be put away on it / removed from it
      putaway_block TYPE abap_bool,
      removal_block TYPE abap_bool,
    END OF ty_s_tray.
  TYPES ty_t_tray TYPE STANDARD TABLE OF ty_s_tray WITH EMPTY KEY.

  " One quant on a tray: in a handling unit, or loose
  TYPES:
    BEGIN OF ty_s_content,
      bin           TYPE string,
      " initial: loose on the bin
      handling_unit TYPE string,
      product       TYPE string,
      description   TYPE string,
      batch         TYPE string,
      " F2 unrestricted, Q4 in quality inspection, B6 blocked ...
      stock_type    TYPE string,
      quantity      TYPE ty_amount,
      unit          TYPE string,
      weight        TYPE ty_amount,
      weight_unit   TYPE string,
      volume        TYPE ty_amount,
      volume_unit   TYPE string,
    END OF ty_s_content.
  TYPES ty_t_content TYPE STANDARD TABLE OF ty_s_content WITH EMPTY KEY.

  "! The trays of a storage type and the stock on them
  "! @parameter title    | the description of the storage type - initial: none
  "! @parameter trays    | the bins with aisle, stack and level, sorted by them
  "! @parameter contents | the quants on these bins
  "! @parameter messages | what went wrong, as texts - then trays is empty
  METHODS rack_read
    IMPORTING
      warehouse    TYPE string
      storage_type TYPE string
    EXPORTING
      title        TYPE string
      trays        TYPE ty_t_tray
      contents     TYPE ty_t_content
      messages     TYPE string_table.

ENDINTERFACE.
