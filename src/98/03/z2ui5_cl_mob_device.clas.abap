"! <p class="shorttext synchronized" lang="en">Mobile SDK - the profile of a device</p>
"!
"! What a device of the mobile app does beyond the scan field. The device
"! is known by the name the worker gave it in the app - it is kept in the
"! storage of the browser, belongs to the device, never to a person, and
"! comes back to the app by itself after a reload.
"!
"! The profile is what the warehouse set up for that device, else for every
"! device of the warehouse (z2ui5_if_mob_settings_dev), else the
"! defaults of the framework: the screen stays on, the network status is
"! shown, new work is looked for every c_push_interval seconds, the native
"! scanner and the camera are offered - the device stays silent: speech
"! is off until a profile switches it on, and so is the text recognition,
"! which loads its engine on the first picture. No backend call of its own.
CLASS z2ui5_cl_mob_device DEFINITION
  PUBLIC
  FINAL
  CREATE PUBLIC.

  PUBLIC SECTION.

    "! seconds between two looks for new work when the profile names none
    CONSTANTS c_push_interval TYPE i VALUE 30.
    "! the shortest interval a profile may set - a device does not poll
    "! the server every second
    CONSTANTS c_push_interval_min TYPE i VALUE 5.
    "! the longest name of a device, as the settings table keeps it
    CONSTANTS c_name_length TYPE i VALUE 30.

    "! The profile of a device nothing is set up for.
    "! @parameter iv_device | the name of the device, as name( ) makes it
    CLASS-METHODS default
      IMPORTING
        iv_device     TYPE clike OPTIONAL
      RETURNING
        VALUE(result) TYPE z2ui5_if_mob_types=>ty_s_device.

    "! The name of a device as the app keeps it: upper case, without
    "! blanks at either end, at most c_name_length characters.
    CLASS-METHODS name
      IMPORTING
        iv_device     TYPE clike
      RETURNING
        VALUE(result) TYPE string.

    "! The profile to work with.
    "! @parameter io_settings  | what the warehouse set up - not bound, or
    "!                           without z2ui5_if_mob_settings_dev: the
    "!                           defaults
    "! @parameter iv_warehouse | the warehouse number
    "! @parameter iv_device    | the name of the device
    "! @parameter result       | device holds the name; resource in upper
    "!                           case; push_interval at least
    "!                           c_push_interval_min, c_push_interval where
    "!                           nothing is set
    METHODS get
      IMPORTING
        io_settings   TYPE REF TO z2ui5_if_mob_settings OPTIONAL
        iv_warehouse  TYPE clike
        iv_device     TYPE clike
      RETURNING
        VALUE(result) TYPE z2ui5_if_mob_types=>ty_s_device.

  PROTECTED SECTION.
  PRIVATE SECTION.
ENDCLASS.


CLASS z2ui5_cl_mob_device IMPLEMENTATION.

  METHOD default.

    result = VALUE #( device        = name( iv_device )
                      wake_lock     = abap_true
                      network       = abap_true
                      push          = abap_true
                      push_interval = c_push_interval
                      native_scan   = abap_true
                      camera_scan   = abap_true ).

  ENDMETHOD.

  METHOD name.

    result = to_upper( condense( iv_device ) ).
    IF strlen( result ) > c_name_length.
      result = result(c_name_length).
    ENDIF.

  ENDMETHOD.

  METHOD get.

    DATA(lv_device) = name( iv_device ).

    IF io_settings IS BOUND AND io_settings IS INSTANCE OF z2ui5_if_mob_settings_dev.
      result = CAST z2ui5_if_mob_settings_dev( io_settings )->get_device( iv_warehouse = to_upper( iv_warehouse )
                                                                             iv_device    = lv_device ).
    ENDIF.
    IF result-set_up = abap_false.
      result = default( lv_device ).
      RETURN.
    ENDIF.

    result-device      = lv_device.
    result-resource    = to_upper( condense( result-resource ) ).
    result-speech_lang = condense( result-speech_lang ).
    result-push_path   = condense( result-push_path ).
    IF result-push_interval <= 0.
      result-push_interval = c_push_interval.
    ELSEIF result-push_interval < c_push_interval_min.
      result-push_interval = c_push_interval_min.
    ENDIF.

  ENDMETHOD.

ENDCLASS.
