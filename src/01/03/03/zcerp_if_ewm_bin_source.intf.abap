"! <p class="shorttext synchronized" lang="en">Storage bins - data source</p>
"!
"! What the maintenance of the storage bins needs to know and to post, and
"! nothing about where it comes from. <em>zcerp_cl_ewm_bin_source_live</em>
"! reads and maintains the bins of EWM through business-api - of a system,
"! or of the mock of business-api with <em>source=demo</em>.
INTERFACE zcerp_if_ewm_bin_source
  PUBLIC.

  "! A coordinate of a bin in the warehouse
  TYPES ty_coordinate TYPE p LENGTH 9 DECIMALS 3.

  " One storage bin, as far as the app shows and maintains it
  TYPES:
    BEGIN OF ty_s_bin,
      bin             TYPE string,
      storage_type    TYPE string,
      section         TYPE string,
      aisle           TYPE string,
      x               TYPE ty_coordinate,
      y               TYPE ty_coordinate,
      "! no putaway onto the bin
      putaway_block   TYPE abap_bool,
      "! no removal from the bin
      removal_block   TYPE abap_bool,
      "! something lies on the bin
      occupied        TYPE abap_bool,
    END OF ty_s_bin.
  TYPES ty_t_bin TYPE STANDARD TABLE OF ty_s_bin WITH EMPTY KEY.

  " What the list is restricted to, as ranges - an empty range restricts
  " nothing; a value of the bin may hold * or + as a pattern
  TYPES:
    BEGIN OF ty_s_filter,
      storage_type TYPE zabaputil_cl_util_util_context=>ty_t_range,
      aisle        TYPE zabaputil_cl_util_util_context=>ty_t_range,
      bin          TYPE zabaputil_cl_util_util_context=>ty_t_range,
    END OF ty_s_filter.

  " A storage type of the warehouse
  TYPES:
    BEGIN OF ty_s_type,
      storage_type TYPE string,
      text         TYPE string,
    END OF ty_s_type.
  TYPES ty_t_type TYPE STANDARD TABLE OF ty_s_type WITH EMPTY KEY.

  "! The bins of a warehouse that match the filter
  "! @parameter messages | what went wrong, as texts - then bins is empty
  METHODS bins_read
    IMPORTING
      warehouse TYPE string
      filter    TYPE ty_s_filter OPTIONAL
    EXPORTING
      bins      TYPE ty_t_bin
      messages  TYPE string_table.

  "! The storage types of a warehouse
  "! @parameter messages | what went wrong, as texts - then types is empty
  METHODS types_read
    IMPORTING
      warehouse TYPE string
    EXPORTING
      types     TYPE ty_t_type
      messages  TYPE string_table.

  "! Creates new bins, with their storage type, section, aisle and
  "! coordinates
  "! @parameter messages | what the system says, as texts
  "! @parameter is_error | nothing was created
  METHODS bins_create
    IMPORTING
      warehouse TYPE string
      bins      TYPE ty_t_bin
    EXPORTING
      messages  TYPE string_table
      is_error  TYPE abap_bool.

  "! Changes the aisle and the coordinates of bins that exist
  "! @parameter messages | what the system says, as texts
  "! @parameter is_error | nothing was changed
  METHODS bins_change
    IMPORTING
      warehouse TYPE string
      bins      TYPE ty_t_bin
    EXPORTING
      messages  TYPE string_table
      is_error  TYPE abap_bool.

  "! Sets or removes the putaway block of bins
  "! @parameter block    | abap_true sets it, abap_false removes it
  "! @parameter messages | what the system says, as texts
  "! @parameter is_error | nothing was changed
  METHODS block_set
    IMPORTING
      warehouse TYPE string
      bins      TYPE string_table
      block     TYPE abap_bool
    EXPORTING
      messages  TYPE string_table
      is_error  TYPE abap_bool.

ENDINTERFACE.
