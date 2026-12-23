"! Storage units (LE-WM). move( ) calls a module of the function group L03B:
"! ERP does not allow several of them without a COMMIT WORK between them, so
"! with iv_commit = abap_false exactly one such call fits into the caller's LUW.
INTERFACE zabaputil_if_bus_wm_su
  PUBLIC.

    TYPES:
      "! A storage unit: fields of LEIN
      BEGIN OF ty_s_lein,
        lenum TYPE c LENGTH 20,
        lgnum TYPE c LENGTH 3,
        letyp TYPE c LENGTH 3,
        lgtyp TYPE c LENGTH 3,
        lgpla TYPE c LENGTH 10,
        skzua TYPE c LENGTH 1,
        skzue TYPE c LENGTH 1,
        spgru TYPE c LENGTH 1,
        statu TYPE c LENGTH 1,
        anzqu TYPE p LENGTH 7 DECIMALS 0,
        bdatu TYPE d,
        bzeit TYPE t,
        btanr TYPE n LENGTH 10,
        btaps TYPE n LENGTH 4,
        mgewi TYPE p LENGTH 11 DECIMALS 3,
        gewei TYPE c LENGTH 3,
        plpos TYPE c LENGTH 2,
        aofta TYPE p LENGTH 5 DECIMALS 0,
        refnr TYPE c LENGTH 10,
        uvtyp TYPE c LENGTH 3,
        uvpla TYPE c LENGTH 10,
        kkapv TYPE p LENGTH 11 DECIMALS 3,
        okapv TYPE p LENGTH 11 DECIMALS 3,
        nplei TYPE c LENGTH 1,
        uvpos TYPE c LENGTH 2,
        uvqnr TYPE n LENGTH 10,
        wetyp TYPE c LENGTH 3,
        wepla TYPE c LENGTH 10,
        westa TYPE c LENGTH 1,
        weaqu TYPE p LENGTH 7 DECIMALS 0,
        vbeln TYPE c LENGTH 10,
      END OF ty_s_lein.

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

    "! Reads a storage unit and the quants on it
    "! @parameter iv_lenum | the storage unit number as the database has it (with leading zeros)
    "! @parameter es_lein  | the storage unit
    "! @parameter et_lqua  | its quants
    METHODS read
      IMPORTING
        iv_lenum    TYPE clike
      EXPORTING
        es_lein     TYPE ty_s_lein
        et_lqua     TYPE ty_t_lqua
        ev_is_error TYPE abap_bool
        et_bapiret  TYPE bapirettab.

    "! Moves a storage unit to another bin (L_TO_CREATE_MOVE_SU)
    METHODS move
      IMPORTING
        iv_lenum    TYPE clike
        iv_bwlvs    TYPE clike
        iv_nltyp    TYPE clike
        iv_nlpla    TYPE clike
        iv_squit    TYPE abap_bool DEFAULT abap_false
        iv_commit   TYPE abap_bool DEFAULT abap_false
      EXPORTING
        ev_tanum    TYPE string
        ev_is_error TYPE abap_bool
        et_bapiret  TYPE bapirettab.

ENDINTERFACE.
