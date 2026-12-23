"! The resource of the worker, as the app needs it: read a resource,
"! find the one the current user is logged on to, log on and off, read the
"! warehouse order assigned to a resource and give it back to its queue.
"! The app knows this interface only. The host brings it - the one of a
"! system asks it, a host without a system brings its own.
"!
"! Nothing raises: every method reports through ev_is_error and et_message.
INTERFACE z2ui5_if_mob_resource
  PUBLIC.

  TYPES:
    "! a resource as the app shows it
    BEGIN OF ty_s_resource,
      warehouse TYPE string,
      resource  TYPE string,
      "! resource type
      type      TYPE string,
      "! resource group
      group     TYPE string,
      "! the queue the resource works in
      queue     TYPE string,
      "! the user logged on to the resource - initial: nobody
      user      TYPE string,
      logged_on TYPE abap_bool,
      "! logged on by the current user
      is_mine   TYPE abap_bool,
    END OF ty_s_resource.

  "! Reads a resource.
  "! @parameter iv_warehouse | the warehouse number
  "! @parameter iv_resource  | the resource
  "! @parameter es_resource  | initial when ev_is_error is set
  "! @parameter ev_is_error  | the resource does not exist or could not be read
  "! @parameter et_message   | the messages of the system, as text
  METHODS read
    IMPORTING
      iv_warehouse TYPE clike
      iv_resource  TYPE clike
    EXPORTING
      es_resource  TYPE ty_s_resource
      ev_is_error  TYPE abap_bool
      et_message   TYPE string_table.

  "! The warehouse order assigned to a resource.
  "! @parameter ev_warehouse_order | the first assigned warehouse order -
  "!                                 initial: none, or an error
  "! @parameter ev_is_error        | the backend could not be asked
  "! @parameter et_message         | the messages of the system, as text
  METHODS read_assigned_order
    IMPORTING
      iv_warehouse       TYPE clike
      iv_resource        TYPE clike
    EXPORTING
      ev_warehouse_order TYPE string
      ev_is_error        TYPE abap_bool
      et_message         TYPE string_table.

  "! Logs a resource off and commits: the implementation commits on
  "! success and rolls back on an error.
  "! @parameter ev_is_error | the resource was not logged off
  "! @parameter et_message  | the messages of the system, as text
  METHODS logoff
    IMPORTING
      iv_warehouse TYPE clike
      iv_resource  TYPE clike
    EXPORTING
      ev_is_error  TYPE abap_bool
      et_message   TYPE string_table.

  "! Logs the current user on to a resource and commits; an error rolls
  "! back. A resource the user is logged on to already is left as it is
  "! (no error). A user who is logged on to another resource of the
  "! warehouse is refused - log off there first.
  "! @parameter iv_force    | abap_false: a resource another user is logged on
  "!                          to is refused (ev_is_error); abap_true: that user
  "!                          is logged off first, in the same LUW
  "! @parameter ev_is_error | the user is not logged on to the resource
  "! @parameter et_message  | the messages of the system, as text
  METHODS logon
    IMPORTING
      iv_warehouse TYPE clike
      iv_resource  TYPE clike
      iv_force     TYPE abap_bool DEFAULT abap_false
    EXPORTING
      ev_is_error  TYPE abap_bool
      et_message   TYPE string_table.

  "! The resource the current user is logged on to in a warehouse.
  "! @parameter es_resource | the resource, is_mine set - initial when the
  "!                         user is logged on to none, or on an error
  "! @parameter ev_is_error | the user is logged on to no resource of the
  "!                         warehouse, or the backend could not be asked -
  "!                         et_message says which
  "! @parameter et_message  | the messages of the system, as text
  METHODS read_by_user
    IMPORTING
      iv_warehouse TYPE clike
    EXPORTING
      es_resource  TYPE ty_s_resource
      ev_is_error  TYPE abap_bool
      et_message   TYPE string_table.

  "! Gives a warehouse order back to its queue: it is removed from its
  "! resource and the change is committed; an error rolls back and the
  "! order stays with the resource.
  "! @parameter iv_warehouse_order | the warehouse order
  "! @parameter ev_is_error        | the order was not given back (also: it is
  "!                                 assigned to no resource)
  "! @parameter et_message         | the messages of the system, as text
  METHODS give_back
    IMPORTING
      iv_warehouse       TYPE clike
      iv_warehouse_order TYPE clike
    EXPORTING
      ev_is_error        TYPE abap_bool
      et_message         TYPE string_table.

ENDINTERFACE.
