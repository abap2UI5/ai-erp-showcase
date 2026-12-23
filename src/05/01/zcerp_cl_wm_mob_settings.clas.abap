"! What an LE-WM warehouse has set up for the scanner app: nothing yet. The
"! verification profiles are those the processes bring, the scans are read
"! as GS1 with check digits, and a process takes its own defaults where it
"! asks for a value - the WM movement types of the standard customizing.
"! A setup table per warehouse (like zcerp_ewm_mob_par of EWM) comes when a
"! system needs other values; the processes ask through this interface
"! already (z2ui5_if_mob_settings->get_parameter with c_parameter). Plant
"! and storage location of the warehouse number of the user are those of
"! the user (parameters WRK and LAG).
CLASS zcerp_cl_wm_mob_settings DEFINITION
  PUBLIC
  FINAL
  CREATE PUBLIC.

  PUBLIC SECTION.

    INTERFACES z2ui5_if_mob_settings.

    CONSTANTS:
      "! the values a WM process asks for
      BEGIN OF c_parameter,
        "! the WM movement type of the transfer order or requirement (BWLVS)
        movement_type    TYPE string VALUE `MOVEMENT_TYPE`,
        "! the movement type of inventory management (BWART)
        im_movement_type TYPE string VALUE `IM_MOVEMENT_TYPE`,
        "! the plant of the warehouse (T320-WERKS)
        plant            TYPE string VALUE `PLANT`,
        "! the storage location of the warehouse (T320-LGORT)
        storage_location TYPE string VALUE `STORAGE_LOCATION`,
      END OF c_parameter.

  PROTECTED SECTION.
  PRIVATE SECTION.
ENDCLASS.


CLASS zcerp_cl_wm_mob_settings IMPLEMENTATION.

  METHOD z2ui5_if_mob_settings~get_profile.

    " the default profiles of the processes
    CLEAR result.

  ENDMETHOD.

  METHOD z2ui5_if_mob_settings~get_scan_config.

    " GS1 with check digits, no rules of one's own
    CLEAR result.

  ENDMETHOD.

  METHOD z2ui5_if_mob_settings~get_parameter.

    " nothing set up: the process takes its default. The warehouse number of
    " the user has the plant and storage location of the user (later the
    " setup table)
    CLEAR result.
    IF iv_warehouse IS INITIAL OR to_upper( iv_warehouse ) <> to_upper( zcerp_cl_99_app_source=>user_parameter( `LGN` ) ).
      RETURN.
    ENDIF.
    CASE iv_name.
      WHEN c_parameter-plant.
        result = zcerp_cl_99_app_source=>user_parameter( `WRK` ).
      WHEN c_parameter-storage_location.
        result = zcerp_cl_99_app_source=>user_parameter( `LAG` ).
    ENDCASE.

  ENDMETHOD.

ENDCLASS.
