"! Shipments (SD). The six methods that change a shipment (set_status,
"! reset_status, add_deliveries, remove_deliveries, change_carrier,
"! change_header) call BAPI_SHIPMENT_CHANGE,
"! which ERP has not released for customers (ERP note 2825900) - ERP offers no
"! released module to change a shipment.
INTERFACE zabaputil_if_bus_sd_ship
  PUBLIC.

    TYPES:
      "! The header of a shipment: fields of VTTK
      BEGIN OF ty_s_vttk,
        tknum TYPE c LENGTH 10,
        vbtyp TYPE c LENGTH 4,
        shtyp TYPE c LENGTH 4,
        tplst TYPE c LENGTH 4,
        ernam TYPE c LENGTH 12,
        erdat TYPE d,
        erzet TYPE t,
        aenam TYPE c LENGTH 12,
        aedat TYPE d,
        aezet TYPE t,
        abfer TYPE c LENGTH 1,
        abwst TYPE c LENGTH 1,
        bfart TYPE c LENGTH 1,
        vsart TYPE c LENGTH 2,
        laufk TYPE c LENGTH 1,
        vsbed TYPE c LENGTH 2,
        route TYPE c LENGTH 6,
        signi TYPE c LENGTH 20,
        exti1 TYPE c LENGTH 20,
        exti2 TYPE c LENGTH 20,
        tpbez TYPE c LENGTH 20,
        stdis TYPE c LENGTH 1,
        dtdis TYPE d,
        uzdis TYPE t,
        streg TYPE c LENGTH 1,
        dpreg TYPE d,
        upreg TYPE t,
        dareg TYPE d,
        uareg TYPE t,
        stlbg TYPE c LENGTH 1,
        dplbg TYPE d,
        uplbg TYPE t,
        dalbg TYPE d,
        ualbg TYPE t,
        stlad TYPE c LENGTH 1,
        dplen TYPE d,
        uplen TYPE t,
        dalen TYPE d,
        ualen TYPE t,
        stabf TYPE c LENGTH 1,
        dpabf TYPE d,
        upabf TYPE t,
        dtabf TYPE d,
        uzabf TYPE t,
        sttbg TYPE c LENGTH 1,
        dptbg TYPE d,
        uptbg TYPE t,
        datbg TYPE d,
        uatbg TYPE t,
        stten TYPE c LENGTH 1,
        dpten TYPE d,
        upten TYPE t,
        daten TYPE d,
        uaten TYPE t,
        sttrg TYPE c LENGTH 1,
        tdlnr TYPE c LENGTH 10,
        pkstk TYPE c LENGTH 1,
        dtmeg TYPE c LENGTH 3,
        dtmev TYPE c LENGTH 3,
        distz TYPE p LENGTH 13 DECIMALS 3,
        medst TYPE c LENGTH 3,
        sdabw TYPE c LENGTH 4,
        add01 TYPE c LENGTH 10,
        add02 TYPE c LENGTH 10,
        add03 TYPE c LENGTH 10,
        add04 TYPE c LENGTH 10,
        text1 TYPE c LENGTH 40,
        text2 TYPE c LENGTH 40,
        text3 TYPE c LENGTH 40,
        text4 TYPE c LENGTH 40,
      END OF ty_s_vttk.
    "! Headers of shipments
    TYPES ty_t_vttk TYPE STANDARD TABLE OF ty_s_vttk WITH EMPTY KEY.

    TYPES:
      "! An item of a shipment - a delivery of it: fields of VTTP
      BEGIN OF ty_s_vttp,
        tknum TYPE c LENGTH 10,
        tpnum TYPE n LENGTH 4,
        vbeln TYPE c LENGTH 10,
        tprfo TYPE n LENGTH 4,
        ernam TYPE c LENGTH 12,
        erdat TYPE d,
        erzet TYPE t,
        pkstk TYPE c LENGTH 1,
      END OF ty_s_vttp.
    "! Items of shipments
    TYPES ty_t_vttp TYPE STANDARD TABLE OF ty_s_vttp WITH EMPTY KEY.

    TYPES:
      "! A stage of a shipment: fields of VTTS
      BEGIN OF ty_s_vtts,
        tknum  TYPE c LENGTH 10,
        tsnum  TYPE n LENGTH 4,
        tsrfo  TYPE n LENGTH 4,
        tstyp  TYPE c LENGTH 1,
        vsart  TYPE c LENGTH 2,
        inco1  TYPE c LENGTH 3,
        laufk  TYPE c LENGTH 1,
        distz  TYPE p LENGTH 13 DECIMALS 3,
        medst  TYPE c LENGTH 3,
        tdlnr  TYPE c LENGTH 10,
        knota  TYPE c LENGTH 10,
        vstel  TYPE c LENGTH 4,
        lstel  TYPE c LENGTH 2,
        werka  TYPE c LENGTH 4,
        lgorta TYPE c LENGTH 4,
        kunna  TYPE c LENGTH 10,
        lifna  TYPE c LENGTH 10,
        adrna  TYPE c LENGTH 10,
        knotz  TYPE c LENGTH 10,
        vstez  TYPE c LENGTH 4,
        lstez  TYPE c LENGTH 2,
        werkz  TYPE c LENGTH 4,
        lgortz TYPE c LENGTH 4,
        kunnz  TYPE c LENGTH 10,
        lifnz  TYPE c LENGTH 10,
        adrnz  TYPE c LENGTH 10,
        dptbg  TYPE d,
        uptbg  TYPE t,
        dpten  TYPE d,
        upten  TYPE t,
        datbg  TYPE d,
        uatbg  TYPE t,
        daten  TYPE d,
        uaten  TYPE t,
        sdabw  TYPE c LENGTH 4,
        ernam  TYPE c LENGTH 12,
        erdat  TYPE d,
        erzet  TYPE t,
        aenam  TYPE c LENGTH 12,
        aedat  TYPE d,
        aezet  TYPE t,
      END OF ty_s_vtts.
    "! Stages of shipments
    TYPES ty_t_vtts TYPE STANDARD TABLE OF ty_s_vtts WITH EMPTY KEY.

    TYPES:
      "! The assignment of a shipment item to a stage: fields of VTSP
      BEGIN OF ty_s_vtsp,
        tknum TYPE c LENGTH 10,
        tsnum TYPE n LENGTH 4,
        tpnum TYPE n LENGTH 4,
        ernam TYPE c LENGTH 12,
        erdat TYPE d,
        erzet TYPE t,
      END OF ty_s_vtsp.
    "! Assignments of shipment items to stages
    TYPES ty_t_vtsp TYPE STANDARD TABLE OF ty_s_vtsp WITH EMPTY KEY.

    TYPES:
      "! The text of a shipping type: fields of T173T
      BEGIN OF ty_s_t173t,
        spras TYPE c LENGTH 1,
        vsart TYPE c LENGTH 2,
        bezei TYPE c LENGTH 20,
      END OF ty_s_t173t.
    "! Texts of shipping types
    TYPES ty_t_t173t TYPE STANDARD TABLE OF ty_s_t173t WITH EMPTY KEY.

    TYPES:
      "! The text of a special processing indicator: fields of TVSAKT
      BEGIN OF ty_s_tvsakt,
        spras TYPE c LENGTH 1,
        sdabw TYPE c LENGTH 4,
        bezei TYPE c LENGTH 20,
      END OF ty_s_tvsakt.
    "! Texts of special processing indicators
    TYPES ty_t_tvsakt TYPE STANDARD TABLE OF ty_s_tvsakt WITH EMPTY KEY.

    TYPES:
      "! The text of a shipment type: fields of TVTKT
      BEGIN OF ty_s_tvtkt,
        spras TYPE c LENGTH 1,
        shtyp TYPE c LENGTH 4,
        bezei TYPE c LENGTH 20,
      END OF ty_s_tvtkt.
    "! Texts of shipment types
    TYPES ty_t_tvtkt TYPE STANDARD TABLE OF ty_s_tvtkt WITH EMPTY KEY.

    TYPES:
      "! The text of a transportation planning point: fields of TTDST
      BEGIN OF ty_s_ttdst,
        spras TYPE c LENGTH 1,
        tplst TYPE c LENGTH 4,
        bezei TYPE c LENGTH 20,
      END OF ty_s_ttdst.
    "! Texts of transportation planning points
    TYPES ty_t_ttdst TYPE STANDARD TABLE OF ty_s_ttdst WITH EMPTY KEY.

    CONSTANTS:
      "! the status values of set_status( ) - the BAPISHIPMENTHEADER fields
      BEGIN OF cs_status,
        planned        TYPE string VALUE 'STATUS_PLAN',
        checked_in     TYPE string VALUE 'STATUS_CHECKIN',
        loading_start  TYPE string VALUE 'STATUS_LOAD_START',
        loading_end    TYPE string VALUE 'STATUS_LOAD_END',
        completed      TYPE string VALUE 'STATUS_COMPL',
        shipment_start TYPE string VALUE 'STATUS_SHPMNT_START',
        shipment_end   TYPE string VALUE 'STATUS_SHPMNT_END',
      END OF cs_status.

    "! Creates a shipment for deliveries (BAPI_SHIPMENT_CREATE)
    "! @parameter it_vbeln | rows with fields named like those of VBELN_VL
    METHODS create
      IMPORTING
        iv_shtyp    TYPE clike
        iv_tplst    TYPE clike
        it_vbeln    TYPE STANDARD TABLE
        iv_commit   TYPE abap_bool DEFAULT abap_false
      EXPORTING
        ev_tknum    TYPE string
        ev_is_error TYPE abap_bool
        et_bapiret  TYPE bapirettab.

    "! Reads header and items of a shipment
    "! @parameter es_vttk | the header
    "! @parameter et_vttp | the items - the deliveries of the shipment
    METHODS read
      IMPORTING
        iv_tknum    TYPE clike
      EXPORTING
        es_vttk     TYPE ty_s_vttk
        et_vttp     TYPE ty_t_vttp
        ev_is_error TYPE abap_bool
        et_bapiret  TYPE bapirettab.

    "! Sets a status of a shipment, one of cs_status (BAPI_SHIPMENT_CHANGE)
    METHODS set_status
      IMPORTING
        iv_tknum    TYPE clike
        iv_status   TYPE clike
        iv_commit   TYPE abap_bool DEFAULT abap_false
      EXPORTING
        ev_is_error TYPE abap_bool
        et_bapiret  TYPE bapirettab.

    "! Adds deliveries to a shipment (BAPI_SHIPMENT_CHANGE)
    "! @parameter it_vbeln | rows with fields named like those of VBELN_VL
    METHODS add_deliveries
      IMPORTING
        iv_tknum    TYPE clike
        it_vbeln    TYPE STANDARD TABLE
        iv_commit   TYPE abap_bool DEFAULT abap_false
      EXPORTING
        ev_is_error TYPE abap_bool
        et_bapiret  TYPE bapirettab.

    "! Removes deliveries from a shipment (BAPI_SHIPMENT_CHANGE)
    "! @parameter it_vbeln | rows with fields named like those of VBELN_VL
    METHODS remove_deliveries
      IMPORTING
        iv_tknum    TYPE clike
        it_vbeln    TYPE STANDARD TABLE
        iv_commit   TYPE abap_bool DEFAULT abap_false
      EXPORTING
        ev_is_error TYPE abap_bool
        et_bapiret  TYPE bapirettab.

    "! Changes the forwarding agent of a shipment (BAPI_SHIPMENT_CHANGE)
    METHODS change_carrier
      IMPORTING
        iv_tknum    TYPE clike
        iv_tdlnr    TYPE clike
        iv_commit   TYPE abap_bool DEFAULT abap_false
      EXPORTING
        ev_is_error TYPE abap_bool
        et_bapiret  TYPE bapirettab.


    "! Locks a shipment (ENQUEUE_EVVTTKE). The lock is no database change: nothing is
    "! committed, and it is the caller who releases it with unlock( ).
    "! @parameter iv_mode  | lock mode: E exclusive, X exclusive not cumulative, S shared
    "! @parameter iv_scope | 1 stays with the program, 2 is handed to the update task of the next commit, 3 both
    "! @parameter iv_wait  | abap_true: waits and repeats the attempt when the object is locked
    METHODS lock
      IMPORTING
        iv_tknum    TYPE clike
        iv_mode     TYPE clike DEFAULT 'E'
        iv_scope    TYPE clike DEFAULT '2'
        iv_wait     TYPE abap_bool DEFAULT abap_false
      EXPORTING
        ev_is_error TYPE abap_bool
        et_bapiret  TYPE bapirettab.

    "! Releases the lock of a shipment (DEQUEUE_EVVTTKE)
    "! @parameter iv_mode     | the mode the lock was set with
    "! @parameter iv_scope    | 3 releases the lock of both owners
    "! @parameter iv_synchron | abap_true: returns when the lock is released
    METHODS unlock
      IMPORTING
        iv_tknum    TYPE clike
        iv_mode     TYPE clike DEFAULT 'E'
        iv_scope    TYPE clike DEFAULT '3'
        iv_synchron TYPE abap_bool DEFAULT abap_true
      EXPORTING
        ev_is_error TYPE abap_bool
        et_bapiret  TYPE bapirettab.

    "! Locks a delivery (ENQUEUE_EVVBLKE). The lock is no database change: nothing is
    "! committed, and it is the caller who releases it with unlock_delivery( ).
    "! @parameter iv_mode  | lock mode: E exclusive, X exclusive not cumulative, S shared
    "! @parameter iv_scope | 1 stays with the program, 2 is handed to the update task of the next commit, 3 both
    "! @parameter iv_wait  | abap_true: waits and repeats the attempt when the object is locked
    METHODS lock_delivery
      IMPORTING
        iv_vbeln    TYPE clike
        iv_mode     TYPE clike DEFAULT 'E'
        iv_scope    TYPE clike DEFAULT '2'
        iv_wait     TYPE abap_bool DEFAULT abap_false
      EXPORTING
        ev_is_error TYPE abap_bool
        et_bapiret  TYPE bapirettab.

    "! Releases the lock of a delivery (DEQUEUE_EVVBLKE)
    "! @parameter iv_mode     | the mode the lock was set with
    "! @parameter iv_scope    | 3 releases the lock of both owners
    "! @parameter iv_synchron | abap_true: returns when the lock is released
    METHODS unlock_delivery
      IMPORTING
        iv_vbeln    TYPE clike
        iv_mode     TYPE clike DEFAULT 'E'
        iv_scope    TYPE clike DEFAULT '3'
        iv_synchron TYPE abap_bool DEFAULT abap_true
      EXPORTING
        ev_is_error TYPE abap_bool
        et_bapiret  TYPE bapirettab.

    "! Reads shipment headers (VTTK) by ranges - an empty range does not restrict its field
    "! @parameter it_selopt   | ranges for any other field of VTTK, by field name
    "! @parameter iv_max_rows | at most that many rows - 0: all, then a range is required
    "! @parameter et_vttk | the headers
    METHODS read_list
      IMPORTING
        it_tknum     TYPE STANDARD TABLE OPTIONAL
        it_shtyp     TYPE STANDARD TABLE OPTIONAL
        it_tplst     TYPE STANDARD TABLE OPTIONAL
        it_tdlnr     TYPE STANDARD TABLE OPTIONAL
        it_signi     TYPE STANDARD TABLE OPTIONAL
        it_exti1     TYPE STANDARD TABLE OPTIONAL
        it_sttrg     TYPE STANDARD TABLE OPTIONAL
        it_dplbg     TYPE STANDARD TABLE OPTIONAL
        it_erdat     TYPE STANDARD TABLE OPTIONAL
        it_selopt    TYPE zabaputil_cl_util_util_context=>ty_t_filter_multi OPTIONAL
        iv_max_rows  TYPE i DEFAULT 0
      EXPORTING
        et_vttk      TYPE ty_t_vttk
        ev_is_error  TYPE abap_bool
        et_bapiret   TYPE bapirettab.

    "! Reads shipment items - the deliveries of shipments (VTTP) by ranges - an empty range does not restrict its field
    "! @parameter it_selopt   | ranges for any other field of VTTP, by field name
    "! @parameter iv_max_rows | at most that many rows - 0: all, then a range is required
    "! @parameter et_vttp | the items - the deliveries of the shipment
    METHODS read_items_list
      IMPORTING
        it_tknum     TYPE STANDARD TABLE OPTIONAL
        it_vbeln     TYPE STANDARD TABLE OPTIONAL
        it_selopt    TYPE zabaputil_cl_util_util_context=>ty_t_filter_multi OPTIONAL
        iv_max_rows  TYPE i DEFAULT 0
      EXPORTING
        et_vttp      TYPE ty_t_vttp
        ev_is_error  TYPE abap_bool
        et_bapiret   TYPE bapirettab.

    "! Reads shipment stages (VTTS) by ranges - an empty range does not restrict its field
    "! @parameter it_selopt   | ranges for any other field of VTTS, by field name
    "! @parameter iv_max_rows | at most that many rows - 0: all, then a range is required
    "! @parameter et_vtts | the stages
    METHODS read_stages_list
      IMPORTING
        it_tknum     TYPE STANDARD TABLE OPTIONAL
        it_tsnum     TYPE STANDARD TABLE OPTIONAL
        it_selopt    TYPE zabaputil_cl_util_util_context=>ty_t_filter_multi OPTIONAL
        iv_max_rows  TYPE i DEFAULT 0
      EXPORTING
        et_vtts      TYPE ty_t_vtts
        ev_is_error  TYPE abap_bool
        et_bapiret   TYPE bapirettab.

    "! Reads the assignment of shipment items to stages (VTSP) by ranges - an empty range does not restrict its field
    "! @parameter it_selopt   | ranges for any other field of VTSP, by field name
    "! @parameter iv_max_rows | at most that many rows - 0: all, then a range is required
    "! @parameter et_vtsp | the assignments of items to stages
    METHODS read_stage_items_list
      IMPORTING
        it_tknum     TYPE STANDARD TABLE OPTIONAL
        it_tsnum     TYPE STANDARD TABLE OPTIONAL
        it_selopt    TYPE zabaputil_cl_util_util_context=>ty_t_filter_multi OPTIONAL
        iv_max_rows  TYPE i DEFAULT 0
      EXPORTING
        et_vtsp      TYPE ty_t_vtsp
        ev_is_error  TYPE abap_bool
        et_bapiret   TYPE bapirettab.

    "! Reads texts of shipping types (T173T) by ranges - an empty range does not restrict its field
    "! @parameter it_selopt   | ranges for any other field of T173T, by field name
    "! @parameter iv_max_rows | at most that many rows - 0: all, then a range is required
    "! @parameter et_t173t | the texts of the shipping types
    METHODS read_shipping_types_list
      IMPORTING
        it_spras     TYPE STANDARD TABLE OPTIONAL
        it_vsart     TYPE STANDARD TABLE OPTIONAL
        it_selopt    TYPE zabaputil_cl_util_util_context=>ty_t_filter_multi OPTIONAL
        iv_max_rows  TYPE i DEFAULT 0
      EXPORTING
        et_t173t     TYPE ty_t_t173t
        ev_is_error  TYPE abap_bool
        et_bapiret   TYPE bapirettab.

    "! Reads texts of special processing indicators (TVSAKT) by ranges - an empty range does not restrict its field
    "! @parameter it_selopt   | ranges for any other field of TVSAKT, by field name
    "! @parameter iv_max_rows | at most that many rows - 0: all, then a range is required
    "! @parameter et_tvsakt | the texts of the special processing indicators
    METHODS read_processing_list
      IMPORTING
        it_spras     TYPE STANDARD TABLE OPTIONAL
        it_sdabw     TYPE STANDARD TABLE OPTIONAL
        it_selopt    TYPE zabaputil_cl_util_util_context=>ty_t_filter_multi OPTIONAL
        iv_max_rows  TYPE i DEFAULT 0
      EXPORTING
        et_tvsakt    TYPE ty_t_tvsakt
        ev_is_error  TYPE abap_bool
        et_bapiret   TYPE bapirettab.

    "! Takes a status of a shipment back, one of cs_status (BAPI_SHIPMENT_CHANGE): the
    "! status field with the action D, so its date and time are removed as well
    METHODS reset_status
      IMPORTING
        iv_tknum    TYPE clike
        iv_status   TYPE clike
        iv_commit   TYPE abap_bool DEFAULT abap_false
      EXPORTING
        ev_is_error TYPE abap_bool
        et_bapiret  TYPE bapirettab.

    "! Changes fields of the header of a shipment (BAPI_SHIPMENT_CHANGE): every field of
    "! is_header that is not initial is changed (action C), the others stay. The status
    "! fields are left out - they are set with set_status( ) and reset_status( ).
    "! @parameter is_header | fields named like those of BAPISHIPMENTHEADER, e.g. CONTAINER_ID,
    "!                        EXTERNAL_ID_1, EXTERNAL_ID_2, DESCRIPTION, TEXT_1 to TEXT_4
    METHODS change_header
      IMPORTING
        iv_tknum    TYPE clike
        is_header   TYPE any
        iv_commit   TYPE abap_bool DEFAULT abap_false
      EXPORTING
        ev_is_error TYPE abap_bool
        et_bapiret  TYPE bapirettab.

    "! Reads texts of shipment types (TVTKT) by ranges - an empty range does not restrict its field
    "! @parameter it_selopt   | ranges for any other field of TVTKT, by field name
    "! @parameter iv_max_rows | at most that many rows - 0: all, then a range is required
    "! @parameter et_tvtkt | the texts of the shipment types
    METHODS read_shipment_types_list
      IMPORTING
        it_spras     TYPE STANDARD TABLE OPTIONAL
        it_shtyp     TYPE STANDARD TABLE OPTIONAL
        it_selopt    TYPE zabaputil_cl_util_util_context=>ty_t_filter_multi OPTIONAL
        iv_max_rows  TYPE i DEFAULT 0
      EXPORTING
        et_tvtkt     TYPE ty_t_tvtkt
        ev_is_error  TYPE abap_bool
        et_bapiret   TYPE bapirettab.

    "! Reads texts of transportation planning points (TTDST) by ranges - an empty range does not restrict its field
    "! @parameter it_selopt   | ranges for any other field of TTDST, by field name
    "! @parameter iv_max_rows | at most that many rows - 0: all, then a range is required
    "! @parameter et_ttdst | the texts of the transportation planning points
    METHODS read_planning_points_list
      IMPORTING
        it_spras     TYPE STANDARD TABLE OPTIONAL
        it_tplst     TYPE STANDARD TABLE OPTIONAL
        it_selopt    TYPE zabaputil_cl_util_util_context=>ty_t_filter_multi OPTIONAL
        iv_max_rows  TYPE i DEFAULT 0
      EXPORTING
        et_ttdst     TYPE ty_t_ttdst
        ev_is_error  TYPE abap_bool
        et_bapiret   TYPE bapirettab.

ENDINTERFACE.
