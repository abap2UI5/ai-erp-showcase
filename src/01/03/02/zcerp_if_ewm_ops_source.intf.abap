"! <p class="shorttext synchronized" lang="en">Operations - data source</p>
"!
"! What the operations of a warehouse need: the resources with who is
"! logged on, their warehouse orders and last activity, the names of the
"! users, logging off a resource, taking its warehouse orders away, and
"! the messages to the devices. <em>zcerp_cl_ewm_ops_source_live</em> reads
"! and posts through business-api - the system, or with source=demo the
"! sample warehouse of its mock - and keeps the messages in the table
"! zcerp_ewm_msg. A test puts its own double behind the interface.
INTERFACE zcerp_if_ewm_ops_source
  PUBLIC.

  INTERFACES if_serializable_object.

  " A user of the system
  TYPES:
    BEGIN OF ty_s_user,
      user TYPE string,
      " first and last name - empty: the system knows none
      name TYPE string,
    END OF ty_s_user.
  TYPES ty_t_user TYPE STANDARD TABLE OF ty_s_user WITH EMPTY KEY.

  " A message to the device of a resource, or to every device
  TYPES:
    BEGIN OF ty_s_message,
      id         TYPE string,
      " empty: to every device of the warehouse
      resource   TYPE string,
      text       TYPE string,
      created_by TYPE string,
      created_on TYPE d,
      created_at TYPE t,
      " initial: no device has fetched it yet
      read_on    TYPE d,
      read_at    TYPE t,
    END OF ty_s_message.
  TYPES ty_t_message TYPE STANDARD TABLE OF ty_s_message WITH EMPTY KEY.

  "! The resources of a warehouse with their user, queue, orders and last
  "! confirmed task
  "! @parameter is_error | abap_true: resources is empty
  "! @parameter messages | what went wrong or is incomplete, as texts
  METHODS resources_read
    IMPORTING
      warehouse TYPE string
    EXPORTING
      resources TYPE zcerp_if_ewm_rsrc_source=>ty_t_resource
      is_error  TYPE abap_bool
      messages  TYPE string_table.

  "! Every user of the system with the name
  "! @parameter messages | what went wrong, as texts - then users is empty
  METHODS users_read
    EXPORTING
      users    TYPE ty_t_user
      messages TYPE string_table.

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

  "! Takes a warehouse order away from its resource, back to its queue -
  "! posted at once
  "! @parameter is_error | abap_true: nothing was changed
  "! @parameter messages | what the system said, as texts
  METHODS order_unassign
    IMPORTING
      warehouse TYPE string
      order     TYPE string
    EXPORTING
      is_error  TYPE abap_bool
      messages  TYPE string_table.

  "! Leaves a message for the device of a resource or of every resource
  "! @parameter resource | empty: every device of the warehouse
  "! @parameter is_error | abap_true: nothing was kept
  METHODS message_send
    IMPORTING
      warehouse TYPE string
      resource  TYPE string OPTIONAL
      text      TYPE string
    EXPORTING
      is_error  TYPE abap_bool
      messages  TYPE string_table.

  "! The messages of a warehouse, the newest first
  METHODS messages_read
    IMPORTING
      warehouse TYPE string
    EXPORTING
      result    TYPE ty_t_message
      messages  TYPE string_table.

  "! What the device of a resource fetches: the messages of today to that
  "! resource or to every device, the newest first. A message nobody had
  "! fetched yet is marked read with the time of this call.
  "! @parameter resource | the resource the device is logged on to
  METHODS messages_fetch
    IMPORTING
      warehouse TYPE string
      resource  TYPE string
    EXPORTING
      result    TYPE ty_t_message
      messages  TYPE string_table.

ENDINTERFACE.
