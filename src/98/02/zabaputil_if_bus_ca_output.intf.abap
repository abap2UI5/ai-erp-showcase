INTERFACE zabaputil_if_bus_ca_output
  PUBLIC.

    TYPES:
      "! An output message: fields of NAST
      BEGIN OF ty_s_nast,
        kappl   TYPE c LENGTH 2,
        objky   TYPE c LENGTH 30,
        kschl   TYPE c LENGTH 4,
        spras   TYPE c LENGTH 1,
        parnr   TYPE c LENGTH 10,
        parvw   TYPE c LENGTH 2,
        erdat   TYPE d,
        eruhr   TYPE t,
        adrnr   TYPE c LENGTH 10,
        nacha   TYPE c LENGTH 1,
        anzal   TYPE n LENGTH 2,
        vsztp   TYPE c LENGTH 1,
        vsdat   TYPE d,
        vsura   TYPE t,
        vsurb   TYPE t,
        manue   TYPE c LENGTH 1,
        datvr   TYPE d,
        uhrvr   TYPE t,
        usnam   TYPE c LENGTH 12,
        vstat   TYPE c LENGTH 1,
        aktiv   TYPE c LENGTH 1,
        tcode   TYPE c LENGTH 20,
        ldest   TYPE c LENGTH 4,
        dsnam   TYPE c LENGTH 6,
        dsuf1   TYPE c LENGTH 4,
        dsuf2   TYPE c LENGTH 12,
        dimme   TYPE c LENGTH 1,
        delet   TYPE c LENGTH 1,
        telfx   TYPE c LENGTH 30,
        aende   TYPE c LENGTH 1,
        repid   TYPE c LENGTH 40,
        cmfpnr  TYPE c LENGTH 20,
        objtype TYPE c LENGTH 10,
        sort1   TYPE c LENGTH 10,
        sort2   TYPE c LENGTH 10,
        sort3   TYPE c LENGTH 10,
        tdarmod TYPE c LENGTH 1,
      END OF ty_s_nast.
    "! Output messages
    TYPES ty_t_nast TYPE STANDARD TABLE OF ty_s_nast WITH EMPTY KEY.

    TYPES:
      "! An output device of the spool: fields of TSP03
      BEGIN OF ty_s_tsp03,
        padest     TYPE c LENGTH 4,
        patype     TYPE c LENGTH 8,
        pamserver  TYPE c LENGTH 20,
        paprosname TYPE c LENGTH 64,
        padisabled TYPE c LENGTH 1,
        pastandort TYPE c LENGTH 30,
        pamsg      TYPE c LENGTH 60,
      END OF ty_s_tsp03.
    "! Output devices
    TYPES ty_t_tsp03 TYPE STANDARD TABLE OF ty_s_tsp03 WITH EMPTY KEY.

    TYPES:
      "! The long name of an output device: fields of TSP03L
      BEGIN OF ty_s_tsp03l,
        padest TYPE c LENGTH 4,
        lname  TYPE c LENGTH 32,
      END OF ty_s_tsp03l.
    "! Long names of output devices
    TYPES ty_t_tsp03l TYPE STANDARD TABLE OF ty_s_tsp03l WITH EMPTY KEY.

    "! Processes one output message (WFMC_MESSAGE_SINGLE). The processing
    "! program of the output type runs inside the call - what it does to the
    "! LUW is its own matter.
    "! @parameter is_nast  | the message to process, a row of NAST
    "!                       (fields named like those of NAST)
    "! @parameter ev_rcode | PE_RCODE of the module - other than 0: not processed
    METHODS process_message
      IMPORTING
        is_nast     TYPE any
        iv_commit   TYPE abap_bool DEFAULT abap_false
      EXPORTING
        ev_rcode    TYPE sy-subrc
        ev_is_error TYPE abap_bool
        et_bapiret  TYPE bapirettab.

    "! Reads output messages (NAST) by ranges - an empty range does not restrict its field
    "! @parameter it_selopt   | ranges for any other field of NAST, by field name
    "! @parameter iv_max_rows | at most that many rows - 0: all, then a range is required
    "! @parameter et_nast | the output messages
    METHODS read_list
      IMPORTING
        it_kappl     TYPE STANDARD TABLE OPTIONAL
        it_objky     TYPE STANDARD TABLE OPTIONAL
        it_kschl     TYPE STANDARD TABLE OPTIONAL
        it_vstat     TYPE STANDARD TABLE OPTIONAL
        it_selopt    TYPE zabaputil_cl_util_util_context=>ty_t_filter_multi OPTIONAL
        iv_max_rows  TYPE i DEFAULT 0
      EXPORTING
        et_nast      TYPE ty_t_nast
        ev_is_error  TYPE abap_bool
        et_bapiret   TYPE bapirettab.

    "! Repeats an output message (WFMC_MESSAGE_SINGLE): a copy of the message, created now
    "! by the current user as a manual one with the processing status 0, is processed at
    "! once - on another output device when iv_ldest is given. The message it copies stays
    "! as it is. The processing program of the output type runs inside the call.
    "! @parameter is_nast  | the message to repeat, a row of NAST (fields named like those of NAST)
    "! @parameter iv_ldest | the output device of the copy - initial: that of the message
    "! @parameter es_nast  | the copy as it was processed
    "! @parameter ev_rcode | PE_RCODE of the module - other than 0: not processed
    METHODS repeat_message
      IMPORTING
        is_nast     TYPE any
        iv_ldest    TYPE clike OPTIONAL
        iv_commit   TYPE abap_bool DEFAULT abap_false
      EXPORTING
        es_nast     TYPE ty_s_nast
        ev_rcode    TYPE i
        ev_is_error TYPE abap_bool
        et_bapiret  TYPE bapirettab.

    "! Reads output devices of the spool (TSP03) by ranges - an empty range does not restrict its field
    "! @parameter it_selopt   | ranges for any other field of TSP03, by field name
    "! @parameter iv_max_rows | at most that many rows - 0: all, then a range is required
    "! @parameter et_tsp03 | the output devices
    METHODS read_printers_list
      IMPORTING
        it_padest    TYPE STANDARD TABLE OPTIONAL
        it_patype    TYPE STANDARD TABLE OPTIONAL
        it_selopt    TYPE zabaputil_cl_util_util_context=>ty_t_filter_multi OPTIONAL
        iv_max_rows  TYPE i DEFAULT 0
      EXPORTING
        et_tsp03     TYPE ty_t_tsp03
        ev_is_error  TYPE abap_bool
        et_bapiret   TYPE bapirettab.

    "! Reads the long names of output devices (TSP03L) by ranges - an empty range does not restrict its field
    "! @parameter it_selopt   | ranges for any other field of TSP03L, by field name
    "! @parameter iv_max_rows | at most that many rows - 0: all, then a range is required
    "! @parameter et_tsp03l | the long names
    METHODS read_printer_names_list
      IMPORTING
        it_padest    TYPE STANDARD TABLE OPTIONAL
        it_lname     TYPE STANDARD TABLE OPTIONAL
        it_selopt    TYPE zabaputil_cl_util_util_context=>ty_t_filter_multi OPTIONAL
        iv_max_rows  TYPE i DEFAULT 0
      EXPORTING
        et_tsp03l    TYPE ty_t_tsp03l
        ev_is_error  TYPE abap_bool
        et_bapiret   TYPE bapirettab.

ENDINTERFACE.
