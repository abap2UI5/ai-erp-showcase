INTERFACE zabaputil_if_bus_ca_status
  PUBLIC.

    TYPES:
      "! A status of an object: fields of JSTAT
      BEGIN OF ty_s_jstat,
        stat  TYPE c LENGTH 5,
        inact TYPE c LENGTH 1,
      END OF ty_s_jstat.
    "! Statuses of an object
    TYPES ty_t_jstat TYPE STANDARD TABLE OF ty_s_jstat WITH EMPTY KEY.

    "! Reads the active statuses of an object (STATUS_READ) and their texts (STATUS_TEXT_EDIT)
    "! @parameter iv_objnr | object number, e.g. OR000001000123 for a production order
    "! @parameter et_status | the active statuses
    METHODS read
      IMPORTING
        iv_objnr       TYPE clike
      EXPORTING
        et_status      TYPE ty_t_jstat
        ev_text_system TYPE string
        ev_text_user   TYPE string
        ev_is_error    TYPE abap_bool
        et_bapiret     TYPE bapirettab.

    "! abap_true if a system or user status is active for the object
    METHODS check_is_set
      IMPORTING
        iv_objnr         TYPE clike
        iv_stat          TYPE clike
      RETURNING
        VALUE(rv_result) TYPE abap_bool.

    "! Sets or resets a user status (STATUS_CHANGE_EXTERN) and registers the
    "! update of the status buffer for the next commit (STATUS_UPDATE_ON_COMMIT)
    "! @parameter iv_inactive | abap_true: reset the status
    METHODS set_user_status
      IMPORTING
        iv_objnr    TYPE clike
        iv_stat     TYPE clike
        iv_inactive TYPE abap_bool DEFAULT abap_false
        iv_commit   TYPE abap_bool DEFAULT abap_false
      EXPORTING
        ev_is_error TYPE abap_bool
        et_bapiret  TYPE bapirettab.

ENDINTERFACE.
