INTERFACE zabaputil_if_bus_ca_user
  PUBLIC.

    TYPES:
      "! A parameter of a user: fields of BAPIPARAM1
      BEGIN OF ty_s_parameter,
        parid  TYPE c LENGTH 20,
        parva  TYPE c LENGTH 40,
        partxt TYPE c LENGTH 60,
      END OF ty_s_parameter.
    "! Parameters of a user
    TYPES ty_t_parameter TYPE STANDARD TABLE OF ty_s_parameter WITH EMPTY KEY.

    TYPES:
      "! The defaults of a user: fields of BAPIDEFAUL
      BEGIN OF ty_s_defaults,
        spld   TYPE c LENGTH 4,
        splg   TYPE c LENGTH 1,
        spdb   TYPE c LENGTH 1,
        spda   TYPE c LENGTH 1,
        datfm  TYPE c LENGTH 1,
        dcpfm  TYPE c LENGTH 1,
        langu  TYPE c LENGTH 1,
        timefm TYPE c LENGTH 1,
        kostl  TYPE c LENGTH 8,
      END OF ty_s_defaults.

    TYPES:
      "! A user of the system: fields of BAPIUSNAME, a row of the table USERLIST of BAPI_USER_GETLIST
      BEGIN OF ty_s_user,
        user_name TYPE c LENGTH 12,
        firstname TYPE c LENGTH 40,
        lastname  TYPE c LENGTH 40,
        fullname  TYPE c LENGTH 80,
      END OF ty_s_user.
    "! Users of the system
    TYPES ty_t_user TYPE STANDARD TABLE OF ty_s_user WITH EMPTY KEY.

    TYPES:
      "! A role of a user: fields of BAPIAGR
      BEGIN OF ty_s_role,
        agr_name TYPE c LENGTH 30,
        from_dat TYPE d,
        to_dat   TYPE d,
        agr_text TYPE c LENGTH 80,
        org_flag TYPE c LENGTH 1,
      END OF ty_s_role.
    "! Roles of a user
    TYPES ty_t_role TYPE STANDARD TABLE OF ty_s_role WITH EMPTY KEY.

    "! Reads the parameters of a user (BAPI_USER_GET_DETAIL, table PARAMETER1)
    "! @parameter et_parameter | the parameters with their values and texts
    METHODS read_parameters
      IMPORTING
        iv_bname     TYPE clike DEFAULT sy-uname
      EXPORTING
        et_parameter TYPE ty_t_parameter
        ev_is_error  TYPE abap_bool
        et_bapiret   TYPE bapirettab.

    "! Changes the parameters of a user (BAPI_USER_CHANGE, table PARAMETER1
    "! with PARAMETERX) - nothing else of the user is touched.
    "! @parameter it_parameter | PARID and PARVA - all parameters of the user: the table
    "!                          replaces what the user has, a parameter that is not in it
    "!                          is removed. Read them with read_parameters( ) first.
    "!                           (rows with fields named like those of BAPIPARAM1)
    METHODS change_parameters
      IMPORTING
        iv_bname     TYPE clike DEFAULT sy-uname
        it_parameter TYPE STANDARD TABLE
        iv_commit    TYPE abap_bool DEFAULT abap_false
      EXPORTING
        ev_is_error  TYPE abap_bool
        et_bapiret   TYPE bapirettab.

    "! Reads the defaults of a user (BAPI_USER_GET_DETAIL, structure DEFAULTS) - the output
    "! device (SPLD), whether it prints at once (SPDB) and deletes after output (SPDA), the
    "! formats of date, decimals and time, the logon language and the cost center
    "! @parameter es_defaults | the defaults
    METHODS read_defaults
      IMPORTING
        iv_bname     TYPE clike DEFAULT sy-uname
      EXPORTING
        es_defaults  TYPE ty_s_defaults
        ev_is_error  TYPE abap_bool
        et_bapiret   TYPE bapirettab.

    "! Reads the users of the system with their names (BAPI_USER_GETLIST, table USERLIST,
    "! with WITH_USERNAME) - every user, not only those logged on. The list is sorted by the
    "! user name.
    "! @parameter it_user_name | range of the user name (USERNAME) - empty: all users
    "! @parameter it_selopt    | ranges for the other fields of the list (FIRSTNAME, LASTNAME,
    "!                          FULLNAME), by field name
    "! @parameter iv_max_rows  | at most that many rows - 0: all
    "! @parameter et_data      | the users
    METHODS read_list
      IMPORTING
        it_user_name TYPE STANDARD TABLE OPTIONAL
        it_selopt    TYPE zabaputil_cl_util_util_context=>ty_t_filter_multi OPTIONAL
        iv_max_rows  TYPE i DEFAULT 0
      EXPORTING
        et_data      TYPE ty_t_user
        ev_is_error  TYPE abap_bool
        et_bapiret   TYPE bapirettab.

    "! Reads the roles of a user (BAPI_USER_GET_DETAIL, table ACTIVITYGROUPS) - every role
    "! assigned, with its validity
    "! @parameter et_role | the roles with their texts
    METHODS read_roles
      IMPORTING
        iv_bname    TYPE clike DEFAULT sy-uname
      EXPORTING
        et_role     TYPE ty_t_role
        ev_is_error TYPE abap_bool
        et_bapiret  TYPE bapirettab.

    "! Checks an authorization of the current user for one field and an activity
    "! (AUTHORITY-CHECK)
    "! @parameter iv_object   | the authorization object, such as M_MATE_WRK
    "! @parameter iv_field    | the field, such as WERKS
    "! @parameter iv_value    | the value of the field
    "! @parameter iv_activity | the activity (field ACTVT), 03 display
    "! @parameter ev_allowed  | abap_true: the user has the authorization
    METHODS check_authority
      IMPORTING
        iv_object   TYPE clike
        iv_field    TYPE clike
        iv_value    TYPE clike
        iv_activity TYPE clike DEFAULT '03'
      EXPORTING
        ev_allowed  TYPE abap_bool
        ev_is_error TYPE abap_bool
        et_bapiret  TYPE bapirettab.

ENDINTERFACE.
