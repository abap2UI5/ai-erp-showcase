"! What reaches a device without being asked for: new work waiting for the
"! resource, a message of the control station. The app of the device looks
"! here every few seconds while a worker is logged on to a resource and the
"! profile of the device allows it (z2ui5_if_mob_types=>ty_s_device-push),
"! and at once when the push channel of the device announces something.
"!
"! The application that has such news implements this interface; one
"! without it sends nothing. No method raises.
INTERFACE z2ui5_if_mob_inbox
  PUBLIC.

  "! What there is for the worker now. The app shows a notice once - the
  "! same id again is left out - so a notice may come back as long as it
  "! holds.
  "! @parameter iv_warehouse | the warehouse number
  "! @parameter iv_resource  | the resource the worker is logged on to
  "! @parameter iv_device    | the name of the device - initial: unnamed
  "! @parameter result       | the notices, the most urgent first; empty:
  "!                          nothing new
  METHODS read
    IMPORTING
      iv_warehouse  TYPE clike
      iv_resource   TYPE clike
      iv_device     TYPE clike
    RETURNING
      VALUE(result) TYPE z2ui5_if_mob_types=>ty_t_notice.

ENDINTERFACE.
