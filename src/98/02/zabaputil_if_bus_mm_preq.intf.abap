INTERFACE zabaputil_if_bus_mm_preq
  PUBLIC.

    TYPES:
      "! An item of a purchase requisition: fields of EBAN
      BEGIN OF ty_s_eban,
        banfn TYPE c LENGTH 10,
        bnfpo TYPE n LENGTH 5,
        bsart TYPE c LENGTH 4,
        bstyp TYPE c LENGTH 1,
        bsakz TYPE c LENGTH 1,
        loekz TYPE c LENGTH 1,
        statu TYPE c LENGTH 1,
        estkz TYPE c LENGTH 1,
        frgkz TYPE c LENGTH 1,
        frgzu TYPE c LENGTH 8,
        frgst TYPE c LENGTH 2,
        ekgrp TYPE c LENGTH 3,
        ernam TYPE c LENGTH 12,
        erdat TYPE d,
        afnam TYPE c LENGTH 12,
        txz01 TYPE c LENGTH 40,
        matnr TYPE c LENGTH 40,
        ematn TYPE c LENGTH 40,
        werks TYPE c LENGTH 4,
        lgort TYPE c LENGTH 4,
        bednr TYPE c LENGTH 10,
        matkl TYPE c LENGTH 9,
        reswk TYPE c LENGTH 4,
        menge TYPE p LENGTH 13 DECIMALS 3,
        meins TYPE c LENGTH 3,
        bumng TYPE p LENGTH 13 DECIMALS 3,
        badat TYPE d,
        lpein TYPE c LENGTH 1,
        lfdat TYPE d,
        frgdt TYPE d,
        webaz TYPE p LENGTH 2 DECIMALS 0,
        preis TYPE p LENGTH 13 DECIMALS 2,
        peinh TYPE p LENGTH 3 DECIMALS 0,
        pstyp TYPE c LENGTH 1,
        knttp TYPE c LENGTH 1,
        lifnr TYPE c LENGTH 10,
        flief TYPE c LENGTH 10,
        ekorg TYPE c LENGTH 4,
        konnr TYPE c LENGTH 10,
        ktpnr TYPE n LENGTH 5,
        infnr TYPE c LENGTH 10,
        dispo TYPE c LENGTH 3,
        ebeln TYPE c LENGTH 10,
        ebelp TYPE n LENGTH 5,
        bedat TYPE d,
        bsmng TYPE p LENGTH 13 DECIMALS 3,
        bwtar TYPE c LENGTH 10,
        ebakz TYPE c LENGTH 1,
        rsnum TYPE n LENGTH 10,
        sobkz TYPE c LENGTH 1,
        fixkz TYPE c LENGTH 1,
        frggr TYPE c LENGTH 2,
        frgrl TYPE c LENGTH 1,
        charg TYPE c LENGTH 10,
        waers TYPE c LENGTH 5,
        idnlf TYPE c LENGTH 35,
        plifz TYPE p LENGTH 2 DECIMALS 0,
        banpr TYPE n LENGTH 2,
        rlwrt TYPE p LENGTH 8 DECIMALS 2,
        blckd TYPE c LENGTH 1,
        blckt TYPE c LENGTH 60,
        beswk TYPE c LENGTH 4,
      END OF ty_s_eban.
    "! Items of purchase requisitions
    TYPES ty_t_eban TYPE STANDARD TABLE OF ty_s_eban WITH EMPTY KEY.

    "! Releases a purchase requisition item with a release code (BAPI_REQUISITION_RELEASE).
    "! The BAPI is called with NO_COMMIT_WORK, so iv_commit decides on the commit.
    METHODS release
      IMPORTING
        iv_banfn          TYPE clike
        iv_bnfpo          TYPE clike
        iv_rel_code       TYPE clike
        iv_commit         TYPE abap_bool DEFAULT abap_false
      EXPORTING
        ev_rel_status_new TYPE string
        ev_is_error       TYPE abap_bool
        et_bapiret        TYPE bapirettab.

    "! Resets the release of a purchase requisition item (BAPI_REQUISITION_RESET_RELEASE).
    "! The BAPI is called with NO_COMMIT_WORK, so iv_commit decides on the commit.
    METHODS reset_release
      IMPORTING
        iv_banfn          TYPE clike
        iv_bnfpo          TYPE clike
        iv_rel_code       TYPE clike
        iv_commit         TYPE abap_bool DEFAULT abap_false
      EXPORTING
        ev_rel_status_new TYPE string
        ev_is_error       TYPE abap_bool
        et_bapiret        TYPE bapirettab.

    "! Changes items of a purchase requisition (BAPI_PR_CHANGE) - the fields
    "! flagged in the X rows: quantity, price, delivery date, fixed vendor.
    "! An item that is ordered or deleted is not changed.
    "! @parameter it_item | rows with fields named like those of BAPIMEREQITEMIMP
    "! @parameter it_itemx | rows with fields named like those of BAPIMEREQITEMX
    METHODS change
      IMPORTING
        iv_banfn    TYPE clike
        it_item     TYPE STANDARD TABLE
        it_itemx    TYPE STANDARD TABLE
        iv_commit   TYPE abap_bool DEFAULT abap_false
      EXPORTING
        ev_is_error TYPE abap_bool
        et_bapiret  TYPE bapirettab.

    "! Reads purchase requisition items (EBAN) by ranges - an empty range does not restrict its field
    "! @parameter it_selopt   | ranges for any other field of EBAN, by field name
    "! @parameter iv_max_rows | at most that many rows - 0: all, then a range is required
    "! @parameter et_eban | the items
    METHODS read_list
      IMPORTING
        it_banfn     TYPE STANDARD TABLE OPTIONAL
        it_bnfpo     TYPE STANDARD TABLE OPTIONAL
        it_bsart     TYPE STANDARD TABLE OPTIONAL
        it_matnr     TYPE STANDARD TABLE OPTIONAL
        it_werks     TYPE STANDARD TABLE OPTIONAL
        it_frgkz     TYPE STANDARD TABLE OPTIONAL
        it_selopt    TYPE zabaputil_cl_util_util_context=>ty_t_filter_multi OPTIONAL
        iv_max_rows  TYPE i DEFAULT 0
      EXPORTING
        et_eban      TYPE ty_t_eban
        ev_is_error  TYPE abap_bool
        et_bapiret   TYPE bapirettab.
    "! Creates a purchase requisition (BAPI_PR_CREATE)
    "! @parameter iv_testrun | abap_true: check only, nothing is posted
    "! @parameter is_header | fields named like those of BAPIMEREQHEADER
    "! @parameter is_headerx | fields named like those of BAPIMEREQHEADERX
    "! @parameter it_item | rows with fields named like those of BAPIMEREQITEMIMP
    "! @parameter it_itemx | rows with fields named like those of BAPIMEREQITEMX
    "! @parameter it_account | rows with fields named like those of BAPIMEREQACCOUNT
    "! @parameter it_accountx | rows with fields named like those of BAPIMEREQACCOUNTX
    METHODS create
      IMPORTING
        is_header   TYPE any
        is_headerx  TYPE any
        it_item     TYPE STANDARD TABLE
        it_itemx    TYPE STANDARD TABLE
        it_account  TYPE STANDARD TABLE OPTIONAL
        it_accountx TYPE STANDARD TABLE OPTIONAL
        iv_testrun  TYPE abap_bool DEFAULT abap_false
        iv_commit   TYPE abap_bool DEFAULT abap_false
      EXPORTING
        ev_banfn    TYPE string
        ev_is_error TYPE abap_bool
        et_bapiret  TYPE bapirettab.

ENDINTERFACE.
