"! <p class="shorttext synchronized" lang="en">Mobile EWM setup - access paths</p>
"!
"! How the mobile solution reaches the EWM of a warehouse number - in the
"! own system (LOCAL) or through an RFC destination to a decentralized EWM
"! (RFC) - and whether it gets through. <em>zcerp_cl_ewm_cfg_source_live</em>
"! reads the paths from the table zcerp_ewm_mob_acc and tests them with
"! business-api and technical-api; with source=demo it has the paths of the
"! sample data. A test puts its own double behind the interface.
INTERFACE zcerp_if_ewm_cfg_source
  PUBLIC.

  INTERFACES if_serializable_object.

  CONSTANTS:
    "! The values of ACCESS_KIND in zcerp_ewm_mob_acc
    BEGIN OF cs_kind,
      "! EWM in the own system - business-api calls it in this session
      local TYPE string VALUE `LOCAL`,
      "! a decentralized EWM behind an RFC destination
      rfc   TYPE string VALUE `RFC`,
    END OF cs_kind.

  TYPES:
    BEGIN OF ty_s_access,
      warehouse   TYPE string,
      " a value of cs_kind - empty: LOCAL
      kind        TYPE string,
      destination TYPE string,
      text        TYPE string,
    END OF ty_s_access.
  TYPES ty_t_access TYPE STANDARD TABLE OF ty_s_access WITH EMPTY KEY.

  "! The access path of every warehouse number set up
  "! @parameter messages | what went wrong, as texts
  METHODS access_read
    EXPORTING
      paths    TYPE ty_t_access
      messages TYPE string_table.

  "! Tests a path: the warehouse is read through it
  "! @parameter is_ok | abap_true: the warehouse answered
  "! @parameter text  | what the test found, for the user
  METHODS access_test
    IMPORTING
      access TYPE ty_s_access
    EXPORTING
      is_ok  TYPE abap_bool
      text   TYPE string.

ENDINTERFACE.
