"! <p class="shorttext synchronized" lang="en">Reprint labels - data source</p>
"!
"! What the labels are printed from: the handling units of a bin or named
"! by their number with what they hold, and the bins of a storage type.
"! A handling unit label is printed by EWM on the printer of a work
"! center. <em>zcerp_cl_ewm_lbl_source_live</em> reads and prints through
"! business-api - in the system, or with source=demo in the sample
"! warehouse W100 of its mock.
"!
"! The app keeps its source over the roundtrips - hence serializable.
INTERFACE zcerp_if_ewm_lbl_source
  PUBLIC.

  INTERFACES if_serializable_object.

  TYPES:
    BEGIN OF ty_s_hu,
      hu           TYPE string,
      bin          TYPE string,
      storage_type TYPE string,
      " the packaging material type, else the handling unit type
      packaging    TYPE string,
      " gross weight with its unit, as text - empty: not known
      weight       TYPE string,
    END OF ty_s_hu.
  TYPES ty_t_hu TYPE STANDARD TABLE OF ty_s_hu WITH EMPTY KEY.

  TYPES:
    BEGIN OF ty_s_item,
      hu          TYPE string,
      product     TYPE string,
      description TYPE string,
      batch       TYPE string,
      quantity    TYPE string,
      unit        TYPE string,
    END OF ty_s_item.
  TYPES ty_t_item TYPE STANDARD TABLE OF ty_s_item WITH EMPTY KEY.

  TYPES:
    BEGIN OF ty_s_bin,
      bin          TYPE string,
      storage_type TYPE string,
      section      TYPE string,
      aisle        TYPE string,
    END OF ty_s_bin.
  TYPES ty_t_bin TYPE STANDARD TABLE OF ty_s_bin WITH EMPTY KEY.

  "! The handling units named, or else those on a bin, with their items
  "! @parameter hus      | handling unit numbers - empty: those on the bin
  "! @parameter messages | what was not found, as texts
  METHODS hus_read
    IMPORTING
      warehouse TYPE string
      bin       TYPE string OPTIONAL
      hus       TYPE string_table OPTIONAL
    EXPORTING
      result    TYPE ty_t_hu
      items     TYPE ty_t_item
      messages  TYPE string_table.

  "! The bins of the storage types whose name fits the range of bins (a
  "! value with * or + is a pattern) - an empty range restricts nothing
  METHODS bins_read
    IMPORTING
      warehouse    TYPE string
      storage_type TYPE zabaputil_cl_util_util_context=>ty_t_range OPTIONAL
      pattern      TYPE zabaputil_cl_util_util_context=>ty_t_range OPTIONAL
    EXPORTING
      result       TYPE ty_t_bin
      messages     TYPE string_table.

  "! Prints the label of a handling unit on the printer of a work center
  METHODS hu_print
    IMPORTING
      warehouse   TYPE string
      hu          TYPE string
      workstation TYPE string
    EXPORTING
      messages    TYPE string_table
      is_error    TYPE abap_bool.

ENDINTERFACE.
