"! The application logs of the system - finding them and reading their messages.
INTERFACE zabaputil_if_bus_ca_log
  PUBLIC.

    TYPES ty_msgty TYPE c LENGTH 1.

    TYPES:
      "! The header of an application log (BALHDR)
      BEGIN OF ty_s_balhdr,
        "! the handle read_messages( ) takes
        log_handle TYPE string,
        object     TYPE c LENGTH 20,
        subobject  TYPE c LENGTH 20,
        extnumber  TYPE c LENGTH 100,
        aldate     TYPE d,
        altime     TYPE t,
        aluser     TYPE c LENGTH 12,
      END OF ty_s_balhdr.
    TYPES ty_t_balhdr TYPE STANDARD TABLE OF ty_s_balhdr WITH EMPTY KEY.

    TYPES:
      "! A message of an application log, with its text
      BEGIN OF ty_s_balm,
        msgty TYPE ty_msgty,
        text  TYPE string,
      END OF ty_s_balm.
    TYPES ty_t_balm TYPE STANDARD TABLE OF ty_s_balm WITH EMPTY KEY.

    "! Finds the application logs of an object (BAL_DB_SEARCH) - newest first
    "! @parameter iv_object    | the log object
    "! @parameter iv_subobject | the subobject; empty: every subobject
    "! @parameter iv_extnumber | the external number; empty: every one
    "! @parameter iv_date_from | the first day; empty: no lower limit
    "! @parameter iv_date_to   | the last day; empty: no upper limit
    "! @parameter et_log       | the headers of the logs found
    METHODS search
      IMPORTING
        iv_object    TYPE clike
        iv_subobject TYPE clike OPTIONAL
        iv_extnumber TYPE clike OPTIONAL
        iv_date_from TYPE d OPTIONAL
        iv_date_to   TYPE d OPTIONAL
      EXPORTING
        et_log       TYPE ty_t_balhdr
        ev_is_error  TYPE abap_bool
        et_bapiret   TYPE bapirettab.

    "! Reads the messages of one application log (BAL_DB_LOAD, BAL_LOG_MSG_READ)
    "! @parameter iv_log_handle | the handle search( ) returned
    "! @parameter et_message    | the messages in the order they were added
    METHODS read_messages
      IMPORTING
        iv_log_handle TYPE clike
      EXPORTING
        et_message    TYPE ty_t_balm
        ev_is_error   TYPE abap_bool
        et_bapiret    TYPE bapirettab.

ENDINTERFACE.
