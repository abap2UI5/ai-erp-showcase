"! EWM transportation units (shipping and receiving), read and changed through
"! the object manager /SCWM/CL_SR_BOM and the business object /SCWM/CL_SR_BO_TU.
"! All /SCWM/ objects are reached dynamically, so the class activates in systems
"! without EWM and fails only when it is called there.
"! A transportation unit is identified by its number and the number of its
"! shipping and receiving activity - or by the activity alone.
INTERFACE zabaputil_if_bus_ewm_tu
  PUBLIC.

    TYPES:
      "! The data of a transportation unit: fields of /SCWM/S_BO_TU_DATA
      BEGIN OF ty_s_bo_tu_data,
        tu_num            TYPE c LENGTH 18,
        tu_sr_act_num     TYPE c LENGTH 18,
        tu_num_ext        TYPE c LENGTH 18,
        tsp               TYPE c LENGTH 10,
        scac              TYPE c LENGTH 4,
        mtr               TYPE c LENGTH 10,
        pmat              TYPE c LENGTH 40,
        lic_plate         TYPE c LENGTH 20,
        lic_plate_country TYPE c LENGTH 3,
        driver            TYPE c LENGTH 35,
      END OF ty_s_bo_tu_data.

    TYPES:
      "! The shipping and receiving activity of a transportation unit: fields of the parameter ES_ACT of GET_DATA
      BEGIN OF ty_s_bo_tu_act,
        tu_sr_act_num TYPE c LENGTH 18,
        act_dir       TYPE c LENGTH 1,
        yard          TYPE c LENGTH 4,
        start_plan    TYPE p LENGTH 15 DECIMALS 0,
        end_plan      TYPE p LENGTH 15 DECIMALS 0,
        start_actual  TYPE p LENGTH 15 DECIMALS 0,
        end_actual    TYPE p LENGTH 15 DECIMALS 0,
      END OF ty_s_bo_tu_act.

    TYPES:
      "! A door of a transportation unit: fields of the rows of the parameter ET_BO_TU_DOOR of GET_TU_DOOR
      BEGIN OF ty_s_bo_tu_door,
        tu_num        TYPE c LENGTH 18,
        tu_sr_act_num TYPE c LENGTH 18,
        lgnum         TYPE c LENGTH 4,
        door          TYPE c LENGTH 4,
        start_plan    TYPE p LENGTH 15 DECIMALS 0,
        end_plan      TYPE p LENGTH 15 DECIMALS 0,
        start_actual  TYPE p LENGTH 15 DECIMALS 0,
        end_actual    TYPE p LENGTH 15 DECIMALS 0,
      END OF ty_s_bo_tu_door.
    "! Doors of a transportation unit
    TYPES ty_t_bo_tu_door TYPE STANDARD TABLE OF ty_s_bo_tu_door WITH EMPTY KEY.

    TYPES:
      "! A delivery assigned to a transportation unit: fields of the rows of the parameter ET_BO_TU_DLV of GET_TU_DLV
      BEGIN OF ty_s_bo_tu_dlv,
        tu_num        TYPE c LENGTH 18,
        tu_sr_act_num TYPE c LENGTH 18,
        lgnum         TYPE c LENGTH 4,
        docid         TYPE x LENGTH 16,
        doccat        TYPE c LENGTH 3,
        docno         TYPE c LENGTH 35,
        itemid        TYPE x LENGTH 16,
        itemno        TYPE n LENGTH 10,
        huident       TYPE c LENGTH 20,
      END OF ty_s_bo_tu_dlv.
    "! Deliveries assigned to a transportation unit
    TYPES ty_t_bo_tu_dlv TYPE STANDARD TABLE OF ty_s_bo_tu_dlv WITH EMPTY KEY.

    TYPES:
      "! A transportation unit in a list: its shipping and receiving activity (/SCWM/TU_SR_ACT), the
      "! unit (/SCWM/TUNIT), its door (/SCWM/TU_DOOR) and the status of the activity, in one row
      BEGIN OF ty_s_tu,
        tu_num        TYPE c LENGTH 18,
        tu_sr_act_num TYPE c LENGTH 18,
        tu_num_ext    TYPE c LENGTH 18,
        lgnum         TYPE c LENGTH 4,
        act_dir       TYPE c LENGTH 1,
        tsp           TYPE c LENGTH 10,
        mtr           TYPE c LENGTH 10,
        lic_plate     TYPE c LENGTH 20,
        driver        TYPE c LENGTH 35,
        door          TYPE c LENGTH 4,
        status        TYPE c LENGTH 4,
        start_plan    TYPE p LENGTH 15 DECIMALS 0,
      END OF ty_s_tu.
    "! Transportation units in a list
    TYPES ty_t_tu TYPE STANDARD TABLE OF ty_s_tu WITH EMPTY KEY.

    CONSTANTS:
      "! The status of a shipping and receiving activity, in the order it is reached
      BEGIN OF cs_status,
        planned  TYPE c LENGTH 4 VALUE 'PLAN',
        arrived  TYPE c LENGTH 4 VALUE 'ARRV',
        docked   TYPE c LENGTH 4 VALUE 'DOCK',
        loading  TYPE c LENGTH 4 VALUE 'LOAD',
        loaded   TYPE c LENGTH 4 VALUE 'LEND',
        departed TYPE c LENGTH 4 VALUE 'DEPT',
      END OF cs_status.

    CONSTANTS:
      "! The direction of a shipping and receiving activity (ACT_DIR)
      BEGIN OF cs_direction,
        inbound  TYPE c LENGTH 1 VALUE '1',
        outbound TYPE c LENGTH 1 VALUE '2',
      END OF cs_direction.

    "! Reads a transportation unit (GET_BO_TU_BY_KEY or GET_BO_TU_BY_ACT_ID, GET_DATA,
    "! GET_SR_ACT_DIR, GET_MTR)
    "! @parameter iv_tu_num        | number of the transportation unit, internal format -
    "!                              initial: read by the activity alone
    "! @parameter iv_tu_sr_act_num | number of the shipping and receiving activity
    "! @parameter es_tu            | the data of the transportation unit (parameter ES_BO_TU_DATA)
    "! @parameter es_activity      | the activity (parameter ES_ACT)
    "! @parameter ev_direction     | direction of the activity (inbound, outbound)
    "! @parameter ev_mtr           | means of transport
    METHODS read
      IMPORTING
        iv_tu_num        TYPE clike OPTIONAL
        iv_tu_sr_act_num TYPE clike
      EXPORTING
        es_tu            TYPE ty_s_bo_tu_data
        es_activity      TYPE ty_s_bo_tu_act
        ev_direction     TYPE string
        ev_mtr           TYPE string
        ev_is_error      TYPE abap_bool
        et_bapiret       TYPE bapirettab.

    "! Reads the doors of a transportation unit (GET_TU_DOOR)
    "! @parameter iv_tu_num        | number of the transportation unit - initial: by the activity alone
    "! @parameter iv_tu_sr_act_num | number of the shipping and receiving activity
    "! @parameter iv_executed      | abap_true: the parameter IV_GET_EXECUTED is set
    "! @parameter et_doors         | the doors (parameter ET_BO_TU_DOOR)
    METHODS read_doors
      IMPORTING
        iv_tu_num        TYPE clike OPTIONAL
        iv_tu_sr_act_num TYPE clike
        iv_executed      TYPE abap_bool DEFAULT abap_false
      EXPORTING
        et_doors         TYPE ty_t_bo_tu_door
        ev_is_error      TYPE abap_bool
        et_bapiret       TYPE bapirettab.

    "! Reads the deliveries assigned to a transportation unit (GET_TU_DLV)
    "! @parameter iv_tu_num        | number of the transportation unit - initial: by the activity alone
    "! @parameter iv_tu_sr_act_num | number of the shipping and receiving activity
    "! @parameter iv_dlv_data      | abap_true: the parameter IV_DLV_DATA_RETRIEVAL is set
    "! @parameter et_deliveries    | the deliveries (parameter ET_BO_TU_DLV)
    METHODS read_deliveries
      IMPORTING
        iv_tu_num        TYPE clike OPTIONAL
        iv_tu_sr_act_num TYPE clike
        iv_dlv_data      TYPE abap_bool DEFAULT abap_true
      EXPORTING
        et_deliveries    TYPE ty_t_bo_tu_dlv
        ev_is_error      TYPE abap_bool
        et_bapiret       TYPE bapirettab.

    "! Changes the data of a transportation unit and saves it (GET_DATA, SET_TU_DATA,
    "! SAVE of the object manager). The data is read first; the fields of is_tu_data
    "! overwrite it by field name.
    "! @parameter iv_tu_num        | number of the transportation unit - initial: by the activity alone
    "! @parameter iv_tu_sr_act_num | number of the shipping and receiving activity
    "! @parameter is_tu_data       | the fields to change, named as in the parameter IS_BO_TU_DATA.
    "!                              Only these fields may be in the structure: an initial field
    "!                              overwrites as well
    METHODS change
      IMPORTING
        iv_tu_num        TYPE clike OPTIONAL
        iv_tu_sr_act_num TYPE clike
        is_tu_data       TYPE any
        iv_commit        TYPE abap_bool DEFAULT abap_false
      EXPORTING
        ev_is_error      TYPE abap_bool
        et_bapiret       TYPE bapirettab.

    "! Activates a transportation unit and saves it
    "! (/SCWM/CL_SR_MY_SERVICE=&gt;SWITCH_TU_ACTIVE, SAVE of the object manager)
    "! @parameter iv_lgnum         | warehouse number - the yard of the activity
    "! @parameter iv_tu_num        | number of the transportation unit, internal format
    "! @parameter iv_tu_sr_act_num | number of the shipping and receiving activity
    METHODS activate
      IMPORTING
        iv_lgnum         TYPE clike
        iv_tu_num        TYPE clike
        iv_tu_sr_act_num TYPE clike
        iv_commit        TYPE abap_bool DEFAULT abap_false
      EXPORTING
        ev_is_error      TYPE abap_bool
        et_bapiret       TYPE bapirettab.

    "! Creates a transportation unit with reference to an existing one and saves it
    "! (CREATE_NEW_BO_TU of the object manager, GET_NUM, SAVE) - for example the
    "! outbound transportation unit of a vehicle that arrived with an inbound one.
    "! The new transportation unit is not active, see activate( ).
    "! @parameter iv_tu_num        | number of the existing transportation unit, internal format
    "! @parameter iv_tu_sr_act_num | number of its shipping and receiving activity
    "! @parameter is_tu_new        | fields of the parameter IS_BO_TU_NEW (ACT_DIR, the planned times, ...)
    "! @parameter ev_tu_num        | number of the new transportation unit
    "! @parameter ev_tu_sr_act_num | number of the new shipping and receiving activity
    METHODS create_with_reference
      IMPORTING
        iv_tu_num        TYPE clike
        iv_tu_sr_act_num TYPE clike
        is_tu_new        TYPE any
        iv_commit        TYPE abap_bool DEFAULT abap_false
      EXPORTING
        ev_tu_num        TYPE string
        ev_tu_sr_act_num TYPE string
        ev_is_error      TYPE abap_bool
        et_bapiret       TYPE bapirettab.

    "! Reads the transportation units of a warehouse with their door and status (/SCWM/TU_SR_ACT,
    "! /SCWM/TUNIT, /SCWM/TU_DOOR and the status of the activity) by ranges - an empty range does
    "! not restrict its field
    "! @parameter iv_lgnum    | the warehouse number
    "! @parameter it_selopt   | ranges for any field of ty_s_tu, by field name
    "! @parameter iv_max_rows | at most that many rows - 0: all
    "! @parameter et_data     | the transportation units, by planned start
    METHODS read_list
      IMPORTING
        iv_lgnum    TYPE clike
        it_selopt   TYPE zabaputil_cl_util_util_context=>ty_t_filter_multi OPTIONAL
        iv_max_rows TYPE i DEFAULT 0
      EXPORTING
        et_data     TYPE ty_t_tu
        ev_is_error TYPE abap_bool
        et_bapiret  TYPE bapirettab.

    "! Sets the status of a shipping and receiving activity and saves it (SET_STATUS_CHANGE of
    "! /SCWM/CL_SR_BO_TU, SAVE of the object manager): arrival at the checkpoint, docking, start and
    "! end of loading, departure. A status before the current one is refused.
    "! @parameter iv_tu_num        | number of the transportation unit - initial: by the activity alone
    "! @parameter iv_tu_sr_act_num | number of the shipping and receiving activity
    "! @parameter iv_status        | the new status, one of cs_status
    METHODS set_status
      IMPORTING
        iv_tu_num        TYPE clike OPTIONAL
        iv_tu_sr_act_num TYPE clike
        iv_status        TYPE clike
        iv_commit        TYPE abap_bool DEFAULT abap_false
      EXPORTING
        ev_is_error      TYPE abap_bool
        et_bapiret       TYPE bapirettab.

    "! Assigns a door of the warehouse to a transportation unit and saves it (ASSIGN_DOOR of
    "! /SCWM/CL_SR_BO_TU, SAVE of the object manager). A door another transportation unit is
    "! docked at is refused.
    "! @parameter iv_lgnum         | the warehouse number of the door
    "! @parameter iv_tu_num        | number of the transportation unit - initial: by the activity alone
    "! @parameter iv_tu_sr_act_num | number of the shipping and receiving activity
    "! @parameter iv_door          | the door
    METHODS assign_door
      IMPORTING
        iv_lgnum         TYPE clike
        iv_tu_num        TYPE clike OPTIONAL
        iv_tu_sr_act_num TYPE clike
        iv_door          TYPE clike
        iv_commit        TYPE abap_bool DEFAULT abap_false
      EXPORTING
        ev_is_error      TYPE abap_bool
        et_bapiret       TYPE bapirettab.

ENDINTERFACE.
