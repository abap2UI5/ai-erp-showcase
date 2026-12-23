"! LE-WM transfer requirements. No LE-WM object is referenced statically -
"! types, tables and function modules are reached by name, and every
"! parameter of a module gets the type the module declares for it
"! (zabaputil_cl_bus_ca_bapi=&gt;function_param_add( )). So the class
"! activates where LE-WM is not released or not there, and fails only when
"! it is called there.
INTERFACE zabaputil_if_bus_wm_tr
  PUBLIC.

    TYPES:
      "! The header of a transfer requirement: fields of LTBK
      BEGIN OF ty_s_ltbk,
        lgnum TYPE c LENGTH 3,
        tbnum TYPE n LENGTH 10,
        statu TYPE c LENGTH 1,
        trart TYPE c LENGTH 1,
        tbpri TYPE c LENGTH 1,
        bname TYPE c LENGTH 12,
        bdatu TYPE d,
        bzeit TYPE t,
        tbktx TYPE c LENGTH 40,
        betyp TYPE c LENGTH 1,
        benum TYPE c LENGTH 10,
        bwart TYPE c LENGTH 3,
        bwlvs TYPE n LENGTH 3,
        vltyp TYPE c LENGTH 3,
        vlpla TYPE c LENGTH 10,
        vkdyn TYPE c LENGTH 1,
        nltyp TYPE c LENGTH 3,
        nlpla TYPE c LENGTH 10,
        nkdyn TYPE c LENGTH 1,
        pdatu TYPE d,
        pzeit TYPE t,
        mblnr TYPE c LENGTH 10,
        mjahr TYPE n LENGTH 4,
        anzps TYPE p LENGTH 4 DECIMALS 0,
        brgew TYPE p LENGTH 11 DECIMALS 3,
        gewei TYPE c LENGTH 3,
        klfr2 TYPE c LENGTH 1,
        kfar2 TYPE c LENGTH 1,
        tbrue TYPE c LENGTH 1,
        rsnum TYPE n LENGTH 10,
        lznum TYPE c LENGTH 20,
        autta TYPE c LENGTH 1,
        bdart TYPE c LENGTH 2,
        pknum TYPE c LENGTH 7,
        pkpos TYPE n LENGTH 3,
        dirta TYPE c LENGTH 1,
        kbnkz TYPE c LENGTH 1,
      END OF ty_s_ltbk.

    TYPES:
      "! An item of a transfer requirement: fields of LTBP
      BEGIN OF ty_s_ltbp,
        lgnum TYPE c LENGTH 3,
        tbnum TYPE n LENGTH 10,
        tbpos TYPE n LENGTH 4,
        elikz TYPE c LENGTH 1,
        matnr TYPE c LENGTH 40,
        werks TYPE c LENGTH 4,
        bestq TYPE c LENGTH 1,
        charg TYPE c LENGTH 10,
        sobkz TYPE c LENGTH 1,
        sonum TYPE c LENGTH 16,
        menge TYPE p LENGTH 13 DECIMALS 3,
        meins TYPE c LENGTH 3,
        menga TYPE p LENGTH 13 DECIMALS 3,
        altme TYPE c LENGTH 3,
        umrez TYPE p LENGTH 5 DECIMALS 0,
        umren TYPE p LENGTH 5 DECIMALS 0,
        tanum TYPE n LENGTH 10,
        tamen TYPE p LENGTH 13 DECIMALS 3,
        tamea TYPE p LENGTH 13 DECIMALS 3,
        aofta TYPE p LENGTH 5 DECIMALS 0,
        agsta TYPE p LENGTH 5 DECIMALS 0,
        tdatu TYPE d,
        tzeit TYPE t,
        wempf TYPE c LENGTH 12,
        ablad TYPE c LENGTH 25,
        mbpos TYPE n LENGTH 4,
        wdatu TYPE d,
        zeugn TYPE c LENGTH 10,
        brgew TYPE p LENGTH 11 DECIMALS 3,
        gewei TYPE c LENGTH 3,
        qplos TYPE n LENGTH 12,
        rspos TYPE n LENGTH 4,
        vfdat TYPE d,
        anzl1 TYPE p LENGTH 3 DECIMALS 0,
        anzl2 TYPE p LENGTH 3 DECIMALS 0,
        lmen1 TYPE p LENGTH 13 DECIMALS 3,
        lmen2 TYPE p LENGTH 13 DECIMALS 3,
        lety1 TYPE c LENGTH 3,
        lety2 TYPE c LENGTH 3,
        qploa TYPE n LENGTH 12,
        rsart TYPE c LENGTH 1,
        kzech TYPE c LENGTH 1,
        lgort TYPE c LENGTH 4,
        l2skr TYPE c LENGTH 1,
        kzfme TYPE c LENGTH 1,
      END OF ty_s_ltbp.
    "! Items of transfer requirements
    TYPES ty_t_ltbp TYPE STANDARD TABLE OF ty_s_ltbp WITH EMPTY KEY.

    "! Creates a transfer requirement for one material (L_TR_CREATE) - one row
    "! of the parameter T_LTBA, saved only when the module accepts it
    "! @parameter iv_betyp | reference type, e.g. F production order
    "! @parameter iv_benum | reference number
    "! @parameter ev_tbnum | the number of the transfer requirement, as the module writes it into its row
    "! @parameter iv_vltyp | source storage type (LTBA-VLTYP) - initial: as the movement type says
    "! @parameter iv_vlpla | source bin (LTBA-VLPLA)
    "! @parameter iv_nltyp | destination storage type (LTBA-NLTYP) - initial: as the movement type says
    "! @parameter iv_nlpla | destination bin (LTBA-NLPLA)
    METHODS create
      IMPORTING
        iv_lgnum    TYPE clike
        iv_bwlvs    TYPE clike
        iv_matnr    TYPE clike
        iv_werks    TYPE clike
        iv_lgort    TYPE clike OPTIONAL
        iv_charg    TYPE clike OPTIONAL
        iv_menge    TYPE numeric
        iv_meins    TYPE clike
        iv_betyp    TYPE clike OPTIONAL
        iv_benum    TYPE clike OPTIONAL
        iv_commit   TYPE abap_bool DEFAULT abap_false
        iv_vltyp    TYPE clike OPTIONAL
        iv_vlpla    TYPE clike OPTIONAL
        iv_nltyp    TYPE clike OPTIONAL
        iv_nlpla    TYPE clike OPTIONAL
      EXPORTING
        ev_tbnum    TYPE string
        ev_is_error TYPE abap_bool
        et_bapiret  TYPE bapirettab.

    "! Reads header and items of a transfer requirement
    "! @parameter es_ltbk | the header
    "! @parameter et_ltbp | the items, ordered by the item
    METHODS read
      IMPORTING
        iv_lgnum    TYPE clike
        iv_tbnum    TYPE clike
      EXPORTING
        es_ltbk     TYPE ty_s_ltbk
        et_ltbp     TYPE ty_t_ltbp
        ev_is_error TYPE abap_bool
        et_bapiret  TYPE bapirettab.

    "! Cancels a transfer requirement (L_TR_CANCEL) - every item of it,
    "! completely (ELIKZ), as the module cancels item by item
    METHODS cancel
      IMPORTING
        iv_lgnum    TYPE clike
        iv_tbnum    TYPE clike
        iv_commit   TYPE abap_bool DEFAULT abap_false
      EXPORTING
        ev_is_error TYPE abap_bool
        et_bapiret  TYPE bapirettab.

ENDINTERFACE.
