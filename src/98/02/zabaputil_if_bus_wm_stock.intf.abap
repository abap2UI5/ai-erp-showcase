INTERFACE zabaputil_if_bus_wm_stock
  PUBLIC.

    TYPES:
      "! A quant - the stock of one material in one bin: fields of LQUA
      BEGIN OF ty_s_lqua,
        lgnum TYPE c LENGTH 3,
        lqnum TYPE n LENGTH 10,
        matnr TYPE c LENGTH 40,
        werks TYPE c LENGTH 4,
        charg TYPE c LENGTH 10,
        bestq TYPE c LENGTH 1,
        sobkz TYPE c LENGTH 1,
        sonum TYPE c LENGTH 16,
        lgtyp TYPE c LENGTH 3,
        lgpla TYPE c LENGTH 10,
        plpos TYPE c LENGTH 2,
        skzue TYPE c LENGTH 1,
        skzua TYPE c LENGTH 1,
        skzse TYPE c LENGTH 1,
        skzsa TYPE c LENGTH 1,
        skzsi TYPE c LENGTH 1,
        spgru TYPE c LENGTH 1,
        zeugn TYPE c LENGTH 10,
        bdatu TYPE d,
        bzeit TYPE t,
        btanr TYPE n LENGTH 10,
        btaps TYPE n LENGTH 4,
        edatu TYPE d,
        ezeit TYPE t,
        adatu TYPE d,
        azeit TYPE t,
        zdatu TYPE d,
        wdatu TYPE d,
        wenum TYPE c LENGTH 10,
        wepos TYPE n LENGTH 4,
        letyp TYPE c LENGTH 3,
        meins TYPE c LENGTH 3,
        gesme TYPE p LENGTH 13 DECIMALS 3,
        verme TYPE p LENGTH 13 DECIMALS 3,
        einme TYPE p LENGTH 13 DECIMALS 3,
        ausme TYPE p LENGTH 13 DECIMALS 3,
        mgewi TYPE p LENGTH 11 DECIMALS 3,
        gewei TYPE c LENGTH 3,
        tbnum TYPE n LENGTH 10,
        ivnum TYPE c LENGTH 10,
        ivpos TYPE n LENGTH 4,
        betyp TYPE c LENGTH 1,
        benum TYPE c LENGTH 10,
        lenum TYPE c LENGTH 20,
        qplos TYPE n LENGTH 12,
        vfdat TYPE d,
        qkapv TYPE p LENGTH 11 DECIMALS 3,
        kober TYPE c LENGTH 3,
        lgort TYPE c LENGTH 4,
        trame TYPE p LENGTH 13 DECIMALS 3,
        kzhuq TYPE c LENGTH 1,
        vbeln TYPE c LENGTH 10,
        posnr TYPE n LENGTH 6,
        idatu TYPE d,
      END OF ty_s_lqua.
    "! Quants
    TYPES ty_t_lqua TYPE STANDARD TABLE OF ty_s_lqua WITH EMPTY KEY.

    TYPES:
      "! A storage bin: fields of LAGP
      BEGIN OF ty_s_lagp,
        lgnum TYPE c LENGTH 3,
        lgtyp TYPE c LENGTH 3,
        lgpla TYPE c LENGTH 10,
        lgber TYPE c LENGTH 3,
        lptyp TYPE c LENGTH 2,
        plauf TYPE c LENGTH 1,
        skzua TYPE c LENGTH 1,
        skzue TYPE c LENGTH 1,
        skzsa TYPE c LENGTH 1,
        skzse TYPE c LENGTH 1,
        skzsi TYPE c LENGTH 1,
        spgru TYPE c LENGTH 1,
        anzqu TYPE p LENGTH 7 DECIMALS 0,
        maxqu TYPE p LENGTH 7 DECIMALS 0,
        anzle TYPE p LENGTH 9 DECIMALS 3,
        maxle TYPE p LENGTH 5 DECIMALS 0,
        kzdyn TYPE c LENGTH 1,
        lgewi TYPE p LENGTH 11 DECIMALS 3,
        gewei TYPE c LENGTH 3,
        mgewi TYPE p LENGTH 11 DECIMALS 3,
        bdatu TYPE d,
        bzeit TYPE t,
        btanr TYPE n LENGTH 10,
        btaps TYPE n LENGTH 4,
        rdatu TYPE d,
        rzeit TYPE t,
        kzinv TYPE c LENGTH 2,
        idatu TYPE d,
        ivnum TYPE c LENGTH 10,
        ivpos TYPE n LENGTH 4,
        ivivo TYPE c LENGTH 1,
        kzler TYPE c LENGTH 1,
        kzvol TYPE c LENGTH 1,
        sorlp TYPE c LENGTH 6,
        brand TYPE c LENGTH 2,
        user_name TYPE c LENGTH 12,
        laedt TYPE d,
        lkapv TYPE p LENGTH 11 DECIMALS 3,
        rkapv TYPE p LENGTH 11 DECIMALS 3,
        kober TYPE c LENGTH 3,
        reihf TYPE c LENGTH 6,
        verif TYPE c LENGTH 10,
        lzone TYPE c LENGTH 10,
      END OF ty_s_lagp.
    "! Storage bins
    TYPES ty_t_lagp TYPE STANDARD TABLE OF ty_s_lagp WITH EMPTY KEY.

    "! Reads quants - the stock of a bin, a material or a storage unit (LQUA) by ranges - an empty range does not restrict its field
    "! @parameter et_lqua     | the quants
    "! @parameter it_selopt   | ranges for any other field of LQUA, by field name
    "! @parameter iv_max_rows | at most that many rows - 0: all, then a range is required
    METHODS read_list
      IMPORTING
        it_lgnum     TYPE STANDARD TABLE OPTIONAL
        it_lgtyp     TYPE STANDARD TABLE OPTIONAL
        it_lgpla     TYPE STANDARD TABLE OPTIONAL
        it_matnr     TYPE STANDARD TABLE OPTIONAL
        it_werks     TYPE STANDARD TABLE OPTIONAL
        it_charg     TYPE STANDARD TABLE OPTIONAL
        it_lenum     TYPE STANDARD TABLE OPTIONAL
        it_selopt    TYPE zabaputil_cl_util_util_context=>ty_t_filter_multi OPTIONAL
        iv_max_rows  TYPE i DEFAULT 0
      EXPORTING
        et_lqua      TYPE ty_t_lqua
        ev_is_error  TYPE abap_bool
        et_bapiret   TYPE bapirettab.


    "! Reads storage bins (LAGP) by ranges - an empty range does not restrict its field
    "! @parameter et_lagp     | the bins
    "! @parameter it_selopt   | ranges for any other field of LAGP, by field name
    "! @parameter iv_max_rows | at most that many rows - 0: all, then a range is required
    METHODS read_bins_list
      IMPORTING
        it_lgnum     TYPE STANDARD TABLE OPTIONAL
        it_lgtyp     TYPE STANDARD TABLE OPTIONAL
        it_lgpla     TYPE STANDARD TABLE OPTIONAL
        it_lgber     TYPE STANDARD TABLE OPTIONAL
        it_selopt    TYPE zabaputil_cl_util_util_context=>ty_t_filter_multi OPTIONAL
        iv_max_rows  TYPE i DEFAULT 0
      EXPORTING
        et_lagp      TYPE ty_t_lagp
        ev_is_error  TYPE abap_bool
        et_bapiret   TYPE bapirettab.

ENDINTERFACE.
