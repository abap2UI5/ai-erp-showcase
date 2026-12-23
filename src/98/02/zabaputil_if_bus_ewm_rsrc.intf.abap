"! EWM resources. All /SCWM/ objects are reached dynamically, so the class
"! activates in systems without EWM and fails only when it is called there.
"! A posting sets its warehouse number in the EWM transaction manager before the
"! module (ewm_set_lgnum( )) and cleans the manager up after a commit (ewm_finish( )).
INTERFACE zabaputil_if_bus_ewm_rsrc
  PUBLIC.

    "! a time stamp (UTC), as CONFIRMED_AT of a warehouse task
    TYPES ty_timestamp TYPE p LENGTH 8 DECIMALS 0.

    TYPES:
      "! A resource: fields of /SCWM/RSRC
      BEGIN OF ty_s_rsrc,
        lgnum        TYPE c LENGTH 4,
        rsrc         TYPE c LENGTH 18,
        rsrc_type    TYPE c LENGTH 4,
        rsrc_grp     TYPE c LENGTH 4,
        queue        TYPE c LENGTH 10,
        user_name    TYPE c LENGTH 12,
        actual_bin   TYPE c LENGTH 18,
        actual_queue TYPE c LENGTH 10,
      END OF ty_s_rsrc.
    "! Resources
    TYPES ty_t_rsrc TYPE STANDARD TABLE OF ty_s_rsrc WITH EMPTY KEY.

    TYPES:
      "! A warehouse order assigned to a resource: fields of the rows of the parameter ET_RSRC_WHO of /SCWM/RSRC_WHO_RESOURCE_GET
      BEGIN OF ty_s_rsrc_who,
        lgnum TYPE c LENGTH 4,
        rsrc  TYPE c LENGTH 18,
        who   TYPE c LENGTH 10,
      END OF ty_s_rsrc_who.
    "! Warehouse orders assigned to a resource
    TYPES ty_t_rsrc_who TYPE STANDARD TABLE OF ty_s_rsrc_who WITH EMPTY KEY.

    TYPES:
      "! What a resource did: its last bin and the warehouse tasks it confirmed, from the
      "! confirmed warehouse tasks (/SCWM/ORDIM_C)
      BEGIN OF ty_s_rsrc_activity,
        lgnum        TYPE c LENGTH 4,
        rsrc         TYPE c LENGTH 18,
        "! the user logged on to the resource (/SCWM/RSRC-UNAME)
        user_name    TYPE c LENGTH 12,
        "! the last bin: the destination bin of the latest confirmed task with a bin
        "! (NLPLA, NLTYP), its source bin (VLPLA, VLTYP) where it has none
        lgpla        TYPE c LENGTH 18,
        lgtyp        TYPE c LENGTH 4,
        "! the confirmation of that task
        confirmed_at TYPE ty_timestamp,
        "! the tasks confirmed since the time asked for
        tasks        TYPE i,
        "! the tasks confirmed in the hour before now
        tasks_hour   TYPE i,
      END OF ty_s_rsrc_activity.
    "! What resources did
    TYPES ty_t_rsrc_activity TYPE STANDARD TABLE OF ty_s_rsrc_activity WITH EMPTY KEY.

    "! Reads a resource (/SCWM/RSRC)
    "! @parameter es_resource | the resource
    METHODS read
      IMPORTING
        iv_lgnum    TYPE clike
        iv_rsrc     TYPE clike
      EXPORTING
        es_resource TYPE ty_s_rsrc
        ev_is_error TYPE abap_bool
        et_bapiret  TYPE bapirettab.

    "! Creates, changes or deletes a resource (/SCWM/RSRC_RESOURCE_SET)
    "! @parameter iv_action | the action, a value of the type group WMEGC (insert, update, delete)
    "! @parameter is_rsrc   | the resource, the structure of the parameter IS_RSRC
    METHODS set
      IMPORTING
        iv_action TYPE clike
        is_rsrc   TYPE any
        iv_commit TYPE abap_bool DEFAULT abap_false
      EXPORTING
        ev_is_error TYPE abap_bool
        et_bapiret  TYPE bapirettab.

    "! Writes the log of the users of a resource (/SCWM/RSRC_USER_LOG_SET)
    "! @parameter iv_action   | the action, a value of the type group WMEGC
    "! @parameter is_user_log | the structure of the parameter IS_USER_LOG
    METHODS set_user_log
      IMPORTING
        iv_action   TYPE clike
        is_user_log TYPE any
        iv_commit   TYPE abap_bool DEFAULT abap_false
      EXPORTING
        ev_is_error TYPE abap_bool
        et_bapiret  TYPE bapirettab.

    "! Logs resources off (/SCWM/RSRC_LOGOFF_MON)
    "! @parameter it_data | the resources: rows with LGNUM and RSRC, as read( ) and read_list( ) return
    "!                      them. Every row is read again in full (/SCWM/RSRC_READ_SINGLE) and the
    "!                      fields given are laid over it by name, so the module gets complete rows
    METHODS logoff
      IMPORTING
        iv_lgnum    TYPE clike
        it_data     TYPE STANDARD TABLE
        iv_commit   TYPE abap_bool DEFAULT abap_false
      EXPORTING
        ev_is_error TYPE abap_bool
        et_bapiret  TYPE bapirettab.

    "! Reads the warehouse orders assigned to a resource (/SCWM/RSRC_WHO_RESOURCE_GET)
    "! @parameter et_rsrc_who | the warehouse orders (parameter ET_RSRC_WHO)
    METHODS read_assigned_who
      IMPORTING
        iv_lgnum    TYPE clike
        iv_rsrc     TYPE clike
      EXPORTING
        et_rsrc_who TYPE ty_t_rsrc_who
        ev_is_error TYPE abap_bool
        et_bapiret  TYPE bapirettab.

    "! Logs a user on to a resource: the resource is read (/SCWM/RSRC_READ_SINGLE), its user
    "! set and the resource written with the update action (/SCWM/RSRC_RESOURCE_SET). The value
    "! of the update action is the constant WMEGC_UPDATE of the type group WMEGC, read from the
    "! source of the type group at runtime. A user who is logged on to another resource of the
    "! warehouse is refused; a resource the user is logged on to already is left as it is.
    "! @parameter iv_uname | the user, the current one by default
    "! @parameter iv_force | abap_false refuses a resource another user is logged on to;
    "!                      abap_true logs that user off first (logoff( ), the same LUW, no commit
    "!                      in between) and reads the resource again before the logon
    METHODS logon
      IMPORTING
        iv_lgnum    TYPE clike
        iv_rsrc     TYPE clike
        iv_uname    TYPE clike DEFAULT sy-uname
        iv_force    TYPE abap_bool DEFAULT abap_false
        iv_commit   TYPE abap_bool DEFAULT abap_false
      EXPORTING
        ev_is_error TYPE abap_bool
        et_bapiret  TYPE bapirettab.

    "! Reads the resource a user is logged on to (/SCWM/RSRC, by the field UNAME)
    "! @parameter es_resource | the resource, initial when the user is
    "!                         logged on to no resource of the warehouse (an error message)
    METHODS read_by_user
      IMPORTING
        iv_lgnum    TYPE clike
        iv_uname    TYPE clike DEFAULT sy-uname
      EXPORTING
        es_resource TYPE ty_s_rsrc
        ev_is_error TYPE abap_bool
        et_bapiret  TYPE bapirettab.

    "! Reads resources (/SCWM/RSRC) by ranges - an empty range does not restrict its field
    "! @parameter iv_lgnum    | the warehouse number - alone it selects the whole warehouse: add a range or iv_max_rows
    "! @parameter it_selopt   | ranges for any other field of /SCWM/RSRC, by field name
    "! @parameter iv_max_rows | at most that many rows - 0: all, then a range is required
    "! @parameter et_data     | the resources
    METHODS read_list
      IMPORTING
        iv_lgnum     TYPE clike
        it_rsrc      TYPE STANDARD TABLE OPTIONAL
        it_rsrc_type TYPE STANDARD TABLE OPTIONAL
        it_rsrc_grp  TYPE STANDARD TABLE OPTIONAL
        it_uname     TYPE STANDARD TABLE OPTIONAL
        it_selopt    TYPE zabaputil_cl_util_util_context=>ty_t_filter_multi OPTIONAL
        iv_max_rows  TYPE i DEFAULT 0
      EXPORTING
        et_data      TYPE ty_t_rsrc
        ev_is_error  TYPE abap_bool
        et_bapiret   TYPE bapirettab.

    "! Reads the resource a user works with from the memory of the session
    "! (/SCWM/RSRC_RESOURCE_MEMORY) - what an RF transaction of that user has set
    "! @parameter es_resource | the resource (parameter CS_RSRC)
    METHODS read_memory
      IMPORTING
        iv_uname    TYPE clike DEFAULT sy-uname
      EXPORTING
        es_resource TYPE ty_s_rsrc
        ev_is_error TYPE abap_bool
        et_bapiret  TYPE bapirettab.


    "! Reads what the resources of a warehouse did: the warehouse tasks confirmed since a
    "! time (/SCWM/ORDIM_C, TOSTAT C, CONFIRMED_AT), laid on the resources (/SCWM/RSRC). A
    "! task belongs to the resource in its component RSRC, else to the resource the user who
    "! confirmed it (CONFIRMED_BY) is logged on to.
    "! @parameter iv_since    | the tasks confirmed from then on - initial: the last 8 hours
    "! @parameter iv_max_rows | at most that many confirmed tasks are read - 0: all
    "! @parameter et_activity | one row per resource with a confirmed task
    METHODS read_activity
      IMPORTING
        iv_lgnum    TYPE clike
        iv_since    TYPE ty_timestamp OPTIONAL
        iv_max_rows TYPE i DEFAULT 0
      EXPORTING
        et_activity TYPE ty_t_rsrc_activity
        ev_is_error TYPE abap_bool
        et_bapiret  TYPE bapirettab.

ENDINTERFACE.
