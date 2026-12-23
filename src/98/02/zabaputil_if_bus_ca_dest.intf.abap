"! The RFC destinations of the system - whether one answers.
INTERFACE zabaputil_if_bus_ca_dest
  PUBLIC.

    "! Tests an RFC destination (RFC_PING) - in ABAP Cloud a destination of the BTP
    "! destination service
    "! @parameter iv_destination | the name of the destination
    "! @parameter ev_is_error    | abap_true: it does not exist or does not answer
    METHODS ping
      IMPORTING
        iv_destination TYPE clike
      EXPORTING
        ev_is_error    TYPE abap_bool
        et_bapiret     TYPE bapirettab.

ENDINTERFACE.
