INTERFACE zabaputil_if_bus_wm_inv
  PUBLIC.

    TYPES:
      "! The header of a LE-WM inventory document: fields of LINK
      BEGIN OF ty_s_link,
        lgnum TYPE c LENGTH 3,
        ivnum TYPE c LENGTH 10,
        istat TYPE c LENGTH 1,
        dstat TYPE c LENGTH 1,
        nvers TYPE n LENGTH 2,
        lgtyp TYPE c LENGTH 3,
        pdatu TYPE d,
        irnum TYPE c LENGTH 10,
        ivakt TYPE c LENGTH 1,
        user_name TYPE c LENGTH 12,
        quinv TYPE c LENGTH 1,
      END OF ty_s_link.
    "! Headers of LE-WM inventory documents
    TYPES ty_t_link TYPE STANDARD TABLE OF ty_s_link WITH EMPTY KEY.

    TYPES:
      "! An item of a LE-WM inventory document - a quant to count: fields of LINV
      BEGIN OF ty_s_linv,
        lgnum TYPE c LENGTH 3,
        ivnum TYPE c LENGTH 10,
        ivpos TYPE n LENGTH 4,
        lqnum TYPE n LENGTH 10,
        nanum TYPE n LENGTH 2,
        istat TYPE c LENGTH 1,
        nvers TYPE n LENGTH 2,
        iseit TYPE n LENGTH 4,
        lgtyp TYPE c LENGTH 3,
        lgpla TYPE c LENGTH 10,
        plpos TYPE c LENGTH 2,
        matnr TYPE c LENGTH 40,
        werks TYPE c LENGTH 4,
        charg TYPE c LENGTH 10,
        letyp TYPE c LENGTH 3,
        anzle TYPE p LENGTH 9 DECIMALS 3,
        menge TYPE p LENGTH 13 DECIMALS 3,
        meins TYPE c LENGTH 3,
        menga TYPE p LENGTH 13 DECIMALS 3,
        altme TYPE c LENGTH 3,
        umrez TYPE p LENGTH 5 DECIMALS 0,
        umren TYPE p LENGTH 5 DECIMALS 0,
        bestq TYPE c LENGTH 1,
        sobkz TYPE c LENGTH 1,
        sonum TYPE c LENGTH 16,
        wdatu TYPE d,
        gesme TYPE p LENGTH 13 DECIMALS 3,
        idatu TYPE d,
        kzinv TYPE c LENGTH 2,
        irnum TYPE c LENGTH 10,
        tanum TYPE n LENGTH 10,
        tapos TYPE n LENGTH 4,
        lenum TYPE c LENGTH 20,
        vfdat TYPE d,
        lgort TYPE c LENGTH 4,
        user_name TYPE c LENGTH 25,
        quinv TYPE c LENGTH 1,
      END OF ty_s_linv.
    "! Items of LE-WM inventory documents
    TYPES ty_t_linv TYPE STANDARD TABLE OF ty_s_linv WITH EMPTY KEY.

    "! Reads inventory document headers (LINK) by ranges - an empty range does not restrict its field
    "! @parameter et_link     | the headers
    "! @parameter it_selopt   | ranges for any other field of LINK, by field name
    "! @parameter iv_max_rows | at most that many rows - 0: all, then a range is required
    METHODS read_list
      IMPORTING
        it_lgnum     TYPE STANDARD TABLE OPTIONAL
        it_ivnum     TYPE STANDARD TABLE OPTIONAL
        it_lgtyp     TYPE STANDARD TABLE OPTIONAL
        it_selopt    TYPE zabaputil_cl_util_util_context=>ty_t_filter_multi OPTIONAL
        iv_max_rows  TYPE i DEFAULT 0
      EXPORTING
        et_link      TYPE ty_t_link
        ev_is_error  TYPE abap_bool
        et_bapiret   TYPE bapirettab.


    "! Reads inventory document items - one row per quant to count (LINV) by ranges - an empty range does not restrict its field
    "! @parameter et_linv     | the items, one row per quant to count
    "! @parameter it_selopt   | ranges for any other field of LINV, by field name
    "! @parameter iv_max_rows | at most that many rows - 0: all, then a range is required
    METHODS read_items_list
      IMPORTING
        it_lgnum     TYPE STANDARD TABLE OPTIONAL
        it_ivnum     TYPE STANDARD TABLE OPTIONAL
        it_lgtyp     TYPE STANDARD TABLE OPTIONAL
        it_lgpla     TYPE STANDARD TABLE OPTIONAL
        it_matnr     TYPE STANDARD TABLE OPTIONAL
        it_istat     TYPE STANDARD TABLE OPTIONAL
        it_selopt    TYPE zabaputil_cl_util_util_context=>ty_t_filter_multi OPTIONAL
        iv_max_rows  TYPE i DEFAULT 0
      EXPORTING
        et_linv      TYPE ty_t_linv
        ev_is_error  TYPE abap_bool
        et_bapiret   TYPE bapirettab.


    "! Enters the count of inventory document items (L_INV_COUNT_EXT) - one row per
    "! counted quant, or a row that reports the bin as empty.
    "! The module is called without its own commit, so iv_commit decides on it.
    "! @parameter it_count | the counts - rows with fields named like those of E1LINVX
    METHODS count
      IMPORTING
        it_count    TYPE STANDARD TABLE
        iv_commit   TYPE abap_bool DEFAULT abap_false
      EXPORTING
        ev_is_error TYPE abap_bool
        et_bapiret  TYPE bapirettab.

ENDINTERFACE.
