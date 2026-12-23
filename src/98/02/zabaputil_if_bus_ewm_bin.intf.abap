"! EWM storage bins. All /SCWM/ objects are reached dynamically, so the class
"! activates in systems without EWM and fails only when it is called there.
"! A posting sets the warehouse number in the transaction manager first
"! (zabaputil_cl_bus_ca_bapi=&gt;ewm_set_lgnum( )) and ends with ewm_finish( ).
INTERFACE zabaputil_if_bus_ewm_bin
  PUBLIC.

    TYPES:
      "! A storage bin: fields of /SCWM/LAGP
      BEGIN OF ty_s_lagp,
        lgnum      TYPE c LENGTH 4,
        lgpla      TYPE c LENGTH 18,
        lgtyp      TYPE c LENGTH 4,
        lgber      TYPE c LENGTH 4,
        lptyp      TYPE c LENGTH 4,
        aisle      TYPE c LENGTH 18,
        stack      TYPE c LENGTH 18,
        lvl_v      TYPE c LENGTH 18,
        plauf      TYPE c LENGTH 2,
        skzua      TYPE c LENGTH 1,
        skzue      TYPE c LENGTH 1,
        skzsi      TYPE c LENGTH 1,
        kzler      TYPE c LENGTH 1,
        kzvol      TYPE c LENGTH 1,
        anzle      TYPE p LENGTH 6 DECIMALS 0,
        maxle      TYPE p LENGTH 6 DECIMALS 0,
        max_weight TYPE p LENGTH 15 DECIMALS 3,
        weight     TYPE p LENGTH 15 DECIMALS 3,
        unit_w     TYPE c LENGTH 3,
        max_volume TYPE p LENGTH 15 DECIMALS 3,
        volum      TYPE p LENGTH 15 DECIMALS 3,
        unit_v     TYPE c LENGTH 3,
        max_capa   TYPE p LENGTH 15 DECIMALS 3,
        fcapa      TYPE p LENGTH 15 DECIMALS 3,
        x_cord     TYPE p LENGTH 13 DECIMALS 3,
        y_cord     TYPE p LENGTH 13 DECIMALS 3,
        z_cord     TYPE p LENGTH 13 DECIMALS 3,
        kzinv      TYPE c LENGTH 2,
        idatu      TYPE p LENGTH 11 DECIMALS 7,
        brand      TYPE c LENGTH 2,
        verif      TYPE c LENGTH 18,
        moved_at   TYPE p LENGTH 15 DECIMALS 0,
        cleared_at TYPE p LENGTH 15 DECIMALS 0,
        user_name  TYPE c LENGTH 12,
        laedt      TYPE p LENGTH 15 DECIMALS 0,
        guid_loc   TYPE x LENGTH 16,
      END OF ty_s_lagp.
    "! Storage bins
    TYPES ty_t_lagp TYPE STANDARD TABLE OF ty_s_lagp WITH EMPTY KEY.

    TYPES:
      "! The settings of an activity area for an activity: fields of /SCWM/TAAREA_TA
      BEGIN OF ty_s_taarea_ta,
        lgnum    TYPE c LENGTH 4,
        aarea    TYPE c LENGTH 4,
        act_type TYPE c LENGTH 4,
      END OF ty_s_taarea_ta.

    "! Creates, changes or deletes storage bins (/SCWM/LAGP_MAINTAIN) and saves
    "! them (/SCWM/TO_POST). The bins are not locked by the module call. The
    "! warehouse number is set in the transaction manager (/SCWM/CL_TM) first;
    "! with iv_commit = abap_true its buffers are cleaned up after the commit or
    "! rollback (zabaputil_cl_bus_ca_bapi=&gt;ewm_set_lgnum( ), ewm_finish( )).
    "! @parameter it_bins     | rows of /SCWM/TT_LAGP_MAINTAIN
    "! @parameter iv_action   | action, a constant WMEGC_BIN_* of the type group WMEGC
    "! @parameter iv_complete | abap_true: all bins or none, abap_false: every bin without an error
    METHODS maintain
      IMPORTING
        iv_lgnum    TYPE clike
        it_bins     TYPE STANDARD TABLE
        iv_action   TYPE clike
        iv_complete TYPE abap_bool DEFAULT abap_true
        iv_commit   TYPE abap_bool DEFAULT abap_false
      EXPORTING
        ev_is_error TYPE abap_bool
        et_bapiret  TYPE bapirettab.

    "! Reads storage bins (/SCWM/LAGP_READ_MULTI)
    "! @parameter et_bins | the storage bins (parameter ET_LAGP)
    METHODS read_multi
      IMPORTING
        iv_lgnum TYPE clike
        it_lgpla TYPE string_table
      EXPORTING
        et_bins     TYPE ty_t_lagp
        ev_is_error TYPE abap_bool
        et_bapiret  TYPE bapirettab.

    "! Splits a storage bin as entered into the storage bin and the position
    "! in the bin (/SCWM/L_PLATZ_POSITION_TRENNEN)
    "! @parameter ev_lgpla | the storage bin (parameter O_LGPLA)
    "! @parameter ev_plpos | the position in the bin (parameter O_PLPOS)
    METHODS split_position
      IMPORTING
        iv_lgnum    TYPE clike
        iv_lgtyp    TYPE clike
        iv_lgpla    TYPE clike
      EXPORTING
        ev_lgpla    TYPE string
        ev_plpos    TYPE string
        ev_is_error TYPE abap_bool
        et_bapiret  TYPE bapirettab.

    "! Reads the settings of an activity area for an activity (/SCWM/TAAREA_TA_READ)
    "! @parameter es_taarea_ta | the settings (parameter ES_TAAREA_TA)
    METHODS read_activity_area
      IMPORTING
        iv_lgnum     TYPE clike
        iv_act_type  TYPE clike
        iv_aarea     TYPE clike
      EXPORTING
        es_taarea_ta TYPE ty_s_taarea_ta
        ev_is_error  TYPE abap_bool
        et_bapiret   TYPE bapirettab.

    "! Reads the storage bin that the session last failed to lock
    "! (/SCWM/LOCK_ERROR_BIN_READ)
    "! @parameter ev_lgpla | the parameter EV_LGPLA_LOCK_ERROR - initial: no bin
    METHODS read_lock_error
      EXPORTING
        ev_lgpla    TYPE string
        ev_is_error TYPE abap_bool
        et_bapiret  TYPE bapirettab.

    "! Reads storage bins (/SCWM/LAGP) by ranges - an empty range does not restrict its field
    "! @parameter iv_lgnum    | the warehouse number - alone it selects the whole warehouse: add a range or iv_max_rows
    "! @parameter it_selopt   | ranges for any other field of /SCWM/LAGP, by field name
    "! @parameter iv_max_rows | at most that many rows - 0: all, then a range is required
    "! @parameter et_data     | the storage bins
    METHODS read_list
      IMPORTING
        iv_lgnum     TYPE clike
        it_lgpla     TYPE STANDARD TABLE OPTIONAL
        it_lgtyp     TYPE STANDARD TABLE OPTIONAL
        it_lgber     TYPE STANDARD TABLE OPTIONAL
        it_selopt    TYPE zabaputil_cl_util_util_context=>ty_t_filter_multi OPTIONAL
        iv_max_rows  TYPE i DEFAULT 0
      EXPORTING
        et_data      TYPE ty_t_lagp
        ev_is_error  TYPE abap_bool
        et_bapiret   TYPE bapirettab.


    "! Sets or removes the putaway block of storage bins, as the warehouse
    "! monitor does (/SCWM/BIN_PUT_BLOCK_MON, /SCWM/BIN_PUT_FREE_MON). The
    "! modules are those of the monitor: whether they save on their own has
    "! not been confirmed on a system.
    "! @parameter it_lgpla | the storage bins
    "! @parameter iv_block | abap_true sets the block, abap_false removes it
    METHODS set_putaway_block
      IMPORTING
        iv_lgnum    TYPE clike
        it_lgpla    TYPE string_table
        iv_block    TYPE abap_bool DEFAULT abap_true
        iv_commit   TYPE abap_bool DEFAULT abap_false
      EXPORTING
        ev_is_error TYPE abap_bool
        et_bapiret  TYPE bapirettab.

ENDINTERFACE.
