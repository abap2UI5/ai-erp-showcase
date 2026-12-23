"! What a warehouse has set up for the mobile solution: deviations from the
"! verification profile a process brings, the scan settings and the values
"! a process needs from its warehouse. The application hands it out;
"! where the settings are kept is its business - in tables of its own, for
"! example.
"!
"! Nothing set up is the normal case and means the defaults of the
"! framework and of the process. No method raises.
INTERFACE z2ui5_if_mob_settings
  PUBLIC.

  " the parameters the framework knows of; a process may ask for others
  CONSTANTS:
    BEGIN OF c_parameter,
      " the warehouse process type of the tasks a process creates
      process_type     TYPE string VALUE `PROCESS_TYPE`,
      " the account assignment category a goods issue is posted with
      account_category TYPE string VALUE `ACCOUNT_CATEGORY`,
      " the reason a goods issue or scrapping is posted with
      reason           TYPE string VALUE `REASON`,
    END OF c_parameter.

  "! What the warehouse changed in the verification profile of a process.
  "! @parameter iv_warehouse | the warehouse number
  "! @parameter iv_process   | the id of the process
  "! @parameter result       | only the rows set up: an object row replaces
  "!                           the default row of the same object, a step row
  "!                           the one of the same step (z2ui5_cl_mob_profile).
  "!                           Empty: the default profile of the process
  METHODS get_profile
    IMPORTING
      iv_warehouse  TYPE clike
      iv_process    TYPE clike
    RETURNING
      VALUE(result) TYPE z2ui5_if_mob_types=>ty_s_profile.

  "! How the scans of the warehouse are read.
  "! @parameter iv_warehouse | the warehouse number
  "! @parameter result       | initial: GS1 with check digits, no rules of
  "!                           one's own
  METHODS get_scan_config
    IMPORTING
      iv_warehouse  TYPE clike
    RETURNING
      VALUE(result) TYPE z2ui5_if_mob_types=>ty_s_scan_config.

  "! A value a process needs from its warehouse.
  "! @parameter iv_warehouse | the warehouse number
  "! @parameter iv_process   | the id of the process
  "! @parameter iv_name      | the name of the value, e.g. c_parameter-process_type
  "! @parameter result       | initial: not set up
  METHODS get_parameter
    IMPORTING
      iv_warehouse  TYPE clike
      iv_process    TYPE clike
      iv_name       TYPE clike
    RETURNING
      VALUE(result) TYPE string.

ENDINTERFACE.
