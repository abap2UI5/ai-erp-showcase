"! <p class="shorttext synchronized" lang="en">Resources - data source</p>
"!
"! What the resource monitor needs to know about the resources of a
"! warehouse - who works on which, where they were last - and nothing about
"! where it comes from. <em>zcerp_cl_ewm_rsrc_source_live</em> reads EWM
"! through business-api - the system, or with source=demo the sample
"! warehouse of its mock. A test puts its own double behind the interface.
"!
"! Where a resource is, is the bin of its last confirmed warehouse task:
"! there is no positioning hardware behind it.
INTERFACE zcerp_if_ewm_rsrc_source
  PUBLIC.

  INTERFACES if_serializable_object.

  "! A length or a position in the units of the hall plan (metres)
  TYPES ty_number TYPE p LENGTH 9 DECIMALS 3.

  " One resource: a forklift, a picker, a terminal
  TYPES:
    BEGIN OF ty_s_resource,
      resource      TYPE string,
      " resource type and resource group
      type          TYPE string,
      group         TYPE string,
      " the user logged on to it - initial: nobody is
      user          TYPE string,
      " the queue it works in
      queue         TYPE string,
      " the warehouse orders assigned to it
      orders        TYPE string_table,
      " the bin and storage type of its last confirmed task - initial: it
      " confirmed nothing in the time looked at
      last_bin      TYPE string,
      last_type     TYPE string,
      " minutes since its last confirmed task - only with a last bin
      last_minutes  TYPE i,
      " warehouse tasks it confirmed in the last hour
      tasks_hour    TYPE i,
    END OF ty_s_resource.
  TYPES ty_t_resource TYPE STANDARD TABLE OF ty_s_resource WITH EMPTY KEY.

  " One storage bin and where it lies in the hall
  TYPES:
    BEGIN OF ty_s_bin,
      bin          TYPE string,
      storage_type TYPE string,
      " the centre of the bin - only with has_position
      x            TYPE ty_number,
      y            TYPE ty_number,
      " abap_false: the system knows no place for the bin, the plan lays
      " it out with the other bins of its storage type
      has_position TYPE abap_bool,
    END OF ty_s_bin.
  TYPES ty_t_bin TYPE STANDARD TABLE OF ty_s_bin WITH EMPTY KEY.

  "! The resources of a warehouse with their user, queue, orders and their
  "! last confirmed task
  "! @parameter warehouse | the EWM warehouse number
  "! @parameter messages  | what went wrong or is incomplete, as texts
  "! @parameter is_error  | abap_true: resources is empty
  METHODS resources_read
    IMPORTING
      warehouse TYPE string
    EXPORTING
      resources TYPE ty_t_resource
      is_error  TYPE abap_bool
      messages  TYPE string_table.

  "! The storage bins of some storage types, with their place in the hall
  "! @parameter storage_types | the storage types - initial: none is read
  "! @parameter messages      | what went wrong or is incomplete, as texts
  METHODS bins_read
    IMPORTING
      warehouse     TYPE string
      storage_types TYPE string_table
    EXPORTING
      bins          TYPE ty_t_bin
      messages      TYPE string_table.

  "! Logs the user off a resource - posted at once
  "! @parameter is_error | abap_true: nothing was changed
  "! @parameter messages | what the system said, as texts
  METHODS logoff
    IMPORTING
      warehouse TYPE string
      resource  TYPE string
    EXPORTING
      is_error  TYPE abap_bool
      messages  TYPE string_table.

ENDINTERFACE.
