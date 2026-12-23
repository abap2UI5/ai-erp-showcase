"! What a warehouse has set up for a device: the resource it proposes and
"! which of its features the app of the device uses - wake lock, network status,
"! speech, push, the native scanner, the camera and the text recognition.
"! The device is known by the name it was given in the app (kept in its
"! browser).
"!
"! Settings that know devices implement this interface beside
"! z2ui5_if_mob_settings; z2ui5_cl_mob_device asks for it. Settings
"! without it, and a device nothing is set up for, get the defaults of the
"! framework (z2ui5_cl_mob_device=>default). No method raises.
INTERFACE z2ui5_if_mob_settings_dev
  PUBLIC.

  "! The profile of a device.
  "! @parameter iv_warehouse | the warehouse number
  "! @parameter iv_device    | the name of the device - initial: a device
  "!                          without a name
  "! @parameter result       | set_up = abap_true with the values set up for
  "!                          the device, else for every device of the
  "!                          warehouse; set_up = abap_false: nothing set up
  METHODS get_device
    IMPORTING
      iv_warehouse  TYPE clike
      iv_device     TYPE clike
    RETURNING
      VALUE(result) TYPE z2ui5_if_mob_types=>ty_s_device.

ENDINTERFACE.
