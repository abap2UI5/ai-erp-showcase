"! Transfer orders (LE-WM). create_from_delivery resets the delivery, HU and
"! serial number buffers before it posts only with iv_commit = abap_true:
"! with abap_false the caller owns the LUW, and the buffers hold what its
"! earlier calls posted.
"! One call per LUW: ERP does not allow several modules of the function group
"! L03B (L_TO_CREATE_*, L_TO_CONFIRM, L_TO_CANCEL) without a COMMIT WORK
"! between them, and what one of them posts cannot be read before that
"! commit. So with iv_commit = abap_false exactly one such call fits into
"! the caller's LUW - create and confirm in one LUW does not work.
INTERFACE zabaputil_if_bus_wm_to
  PUBLIC.

    TYPES:
      "! The header of a transfer order: fields of LTAK
      BEGIN OF ty_s_ltak,
        lgnum TYPE c LENGTH 3,
        tanum TYPE n LENGTH 10,
        bwart TYPE c LENGTH 3,
        bwlvs TYPE n LENGTH 3,
        tbpri TYPE c LENGTH 1,
        trart TYPE c LENGTH 1,
        bdatu TYPE d,
        bzeit TYPE t,
        bname TYPE c LENGTH 12,
        refnr TYPE c LENGTH 10,
        tbnum TYPE n LENGTH 10,
        ubnum TYPE n LENGTH 10,
        vbeln TYPE c LENGTH 10,
        kquit TYPE c LENGTH 1,
        qdatu TYPE d,
        mblnr TYPE c LENGTH 10,
        mjahr TYPE n LENGTH 4,
        betyp TYPE c LENGTH 1,
        benum TYPE c LENGTH 10,
        drukz TYPE c LENGTH 2,
        druck TYPE c LENGTH 1,
        teilk TYPE c LENGTH 1,
        kzpla TYPE c LENGTH 1,
        pldat TYPE d,
        rsnum TYPE n LENGTH 10,
        lznum TYPE c LENGTH 20,
        bdart TYPE c LENGTH 2,
        pknum TYPE c LENGTH 7,
        pkpos TYPE n LENGTH 3,
        pernr TYPE n LENGTH 8,
        solwm TYPE p LENGTH 13 DECIMALS 3,
        solex TYPE p LENGTH 13 DECIMALS 3,
        istwm TYPE p LENGTH 13 DECIMALS 3,
        zeiei TYPE c LENGTH 3,
        stdat TYPE d,
        endat TYPE d,
        stuzt TYPE t,
        enuzt TYPE t,
        lgtor TYPE c LENGTH 3,
        lgbzo TYPE c LENGTH 10,
        ausfb TYPE c LENGTH 4,
        vbtyp TYPE c LENGTH 1,
        queue TYPE c LENGTH 10,
        kgvnq TYPE c LENGTH 1,
        tapri TYPE n LENGTH 2,
        kvqui TYPE c LENGTH 1,
        hucon TYPE c LENGTH 1,
        noitm TYPE n LENGTH 4,
      END OF ty_s_ltak.
    "! Headers of transfer orders
    TYPES ty_t_ltak TYPE STANDARD TABLE OF ty_s_ltak WITH EMPTY KEY.

    TYPES:
      "! An item of a transfer order: fields of LTAP
      BEGIN OF ty_s_ltap,
        lgnum TYPE c LENGTH 3,
        tanum TYPE n LENGTH 10,
        tapos TYPE n LENGTH 4,
        tbpos TYPE n LENGTH 4,
        posnr TYPE n LENGTH 6,
        matnr TYPE c LENGTH 40,
        werks TYPE c LENGTH 4,
        charg TYPE c LENGTH 10,
        bestq TYPE c LENGTH 1,
        sobkz TYPE c LENGTH 1,
        sonum TYPE c LENGTH 16,
        meins TYPE c LENGTH 3,
        altme TYPE c LENGTH 3,
        umrez TYPE p LENGTH 5 DECIMALS 0,
        umren TYPE p LENGTH 5 DECIMALS 0,
        letyp TYPE c LENGTH 3,
        kzinv TYPE c LENGTH 2,
        ivnum TYPE c LENGTH 10,
        pquit TYPE c LENGTH 1,
        qdatu TYPE d,
        qzeit TYPE t,
        qname TYPE c LENGTH 12,
        brgew TYPE p LENGTH 11 DECIMALS 3,
        gewei TYPE c LENGTH 3,
        wempf TYPE c LENGTH 12,
        ablad TYPE c LENGTH 25,
        wdatu TYPE d,
        wenum TYPE c LENGTH 10,
        wepos TYPE n LENGTH 4,
        zeugn TYPE c LENGTH 10,
        vorga TYPE c LENGTH 2,
        vltyp TYPE c LENGTH 3,
        vlber TYPE c LENGTH 3,
        vlpla TYPE c LENGTH 10,
        vppos TYPE c LENGTH 2,
        vsolm TYPE p LENGTH 13 DECIMALS 3,
        vistm TYPE p LENGTH 13 DECIMALS 3,
        vdifm TYPE p LENGTH 13 DECIMALS 3,
        vsola TYPE p LENGTH 13 DECIMALS 3,
        vista TYPE p LENGTH 13 DECIMALS 3,
        vdifa TYPE p LENGTH 13 DECIMALS 3,
        vlqnr TYPE n LENGTH 10,
        vlenr TYPE c LENGTH 20,
        nltyp TYPE c LENGTH 3,
        nlber TYPE c LENGTH 3,
        nlpla TYPE c LENGTH 10,
        nppos TYPE c LENGTH 2,
        nsolm TYPE p LENGTH 13 DECIMALS 3,
        nistm TYPE p LENGTH 13 DECIMALS 3,
        ndifm TYPE p LENGTH 13 DECIMALS 3,
        nsola TYPE p LENGTH 13 DECIMALS 3,
        nista TYPE p LENGTH 13 DECIMALS 3,
        ndifa TYPE p LENGTH 13 DECIMALS 3,
        nlqnr TYPE n LENGTH 10,
        nlenr TYPE c LENGTH 20,
        rltyp TYPE c LENGTH 3,
        rlber TYPE c LENGTH 3,
        rlpla TYPE c LENGTH 10,
        rppos TYPE c LENGTH 2,
        rsolm TYPE p LENGTH 13 DECIMALS 3,
        ristm TYPE p LENGTH 13 DECIMALS 3,
        rdifm TYPE p LENGTH 13 DECIMALS 3,
        rsola TYPE p LENGTH 13 DECIMALS 3,
        rista TYPE p LENGTH 13 DECIMALS 3,
        rdifa TYPE p LENGTH 13 DECIMALS 3,
        rlqnr TYPE n LENGTH 10,
        kzdif TYPE c LENGTH 1,
        maktx TYPE c LENGTH 40,
        vfdat TYPE d,
        kzsub TYPE c LENGTH 1,
        qplos TYPE n LENGTH 12,
        kober TYPE c LENGTH 3,
        lgort TYPE c LENGTH 4,
        volum TYPE p LENGTH 13 DECIMALS 3,
        voleh TYPE c LENGTH 3,
        pvqui TYPE c LENGTH 1,
        edatu TYPE d,
        ezeit TYPE t,
        ename TYPE c LENGTH 12,
        vbeln TYPE c LENGTH 10,
      END OF ty_s_ltap.
    "! Items of transfer orders
    TYPES ty_t_ltap TYPE STANDARD TABLE OF ty_s_ltap WITH EMPTY KEY.

    "! Creates a transfer order for one material (L_TO_CREATE_SINGLE)
    "! @parameter iv_bwlvs  | WM movement type
    "! @parameter iv_squit  | abap_true: confirm at once
    METHODS create
      IMPORTING
        iv_lgnum    TYPE clike
        iv_bwlvs    TYPE clike
        iv_matnr    TYPE clike
        iv_werks    TYPE clike
        iv_lgort    TYPE clike OPTIONAL
        iv_charg    TYPE clike OPTIONAL
        iv_anfme    TYPE numeric
        iv_altme    TYPE clike
        iv_vltyp    TYPE clike OPTIONAL
        iv_vlpla    TYPE clike OPTIONAL
        iv_nltyp    TYPE clike OPTIONAL
        iv_nlpla    TYPE clike OPTIONAL
        iv_squit    TYPE abap_bool DEFAULT abap_false
        iv_commit   TYPE abap_bool DEFAULT abap_false
      EXPORTING
        ev_tanum    TYPE string
        ev_is_error TYPE abap_bool
        et_bapiret  TYPE bapirettab.

    "! Creates a transfer order for a delivery (L_TO_CREATE_DN)
    METHODS create_from_delivery
      IMPORTING
        iv_lgnum    TYPE clike
        iv_vbeln    TYPE clike
        iv_squit    TYPE abap_bool DEFAULT abap_false
        iv_commit   TYPE abap_bool DEFAULT abap_false
      EXPORTING
        ev_tanum    TYPE string
        ev_is_error TYPE abap_bool
        et_bapiret  TYPE bapirettab.

    "! Creates a transfer order for a transfer requirement (L_TO_CREATE_TR)
    METHODS create_from_requirement
      IMPORTING
        iv_lgnum    TYPE clike
        iv_tbnum    TYPE clike
        iv_squit    TYPE abap_bool DEFAULT abap_false
        iv_commit   TYPE abap_bool DEFAULT abap_false
      EXPORTING
        ev_tanum    TYPE string
        ev_is_error TYPE abap_bool
        et_bapiret  TYPE bapirettab.

    "! Reads header and items of a transfer order
    "! @parameter es_ltak | the header
    "! @parameter et_ltap | the items
    METHODS read
      IMPORTING
        iv_lgnum    TYPE clike
        iv_tanum    TYPE clike
      EXPORTING
        es_ltak     TYPE ty_s_ltak
        et_ltap     TYPE ty_t_ltap
        ev_is_error TYPE abap_bool
        et_bapiret  TYPE bapirettab.

    "! Confirms all open items of a transfer order completely (L_TO_CONFIRM) - the
    "! items are read from LTAP and passed as T_LTAP_CONF
    METHODS confirm
      IMPORTING
        iv_lgnum    TYPE clike
        iv_tanum    TYPE clike
        iv_commit   TYPE abap_bool DEFAULT abap_false
      EXPORTING
        ev_is_error TYPE abap_bool
        et_bapiret  TYPE bapirettab.

    "! Confirms one open item of a transfer order (L_TO_CONFIRM with one row of T_LTAP_CONF):
    "! the quantity that arrived at the destination, what is missing is posted as a
    "! difference (NDIFA), another destination bin where the item went elsewhere
    "! @parameter iv_tapos | the item
    "! @parameter iv_menge | the quantity at the destination, in the unit of the item (ALTME)
    "! @parameter iv_nlpla | another destination bin in the destination storage type - initial: the planned one
    METHODS confirm_item
      IMPORTING
        iv_lgnum    TYPE clike
        iv_tanum    TYPE clike
        iv_tapos    TYPE clike
        iv_menge    TYPE numeric
        iv_nlpla    TYPE clike OPTIONAL
        iv_commit   TYPE abap_bool DEFAULT abap_false
      EXPORTING
        ev_is_error TYPE abap_bool
        et_bapiret  TYPE bapirettab.

    "! Cancels all open items of a transfer order (L_TO_CANCEL with I_CANCL)
    METHODS cancel
      IMPORTING
        iv_lgnum    TYPE clike
        iv_tanum    TYPE clike
        iv_commit   TYPE abap_bool DEFAULT abap_false
      EXPORTING
        ev_is_error TYPE abap_bool
        et_bapiret  TYPE bapirettab.


    "! Reads transfer order headers (LTAK) by ranges - an empty range does not restrict its field
    "! @parameter et_ltak     | the headers
    "! @parameter it_selopt   | ranges for any other field of LTAK, by field name
    "! @parameter iv_max_rows | at most that many rows - 0: all, then a range is required
    METHODS read_list
      IMPORTING
        it_lgnum     TYPE STANDARD TABLE OPTIONAL
        it_tanum     TYPE STANDARD TABLE OPTIONAL
        it_bwlvs     TYPE STANDARD TABLE OPTIONAL
        it_kquit     TYPE STANDARD TABLE OPTIONAL
        it_bdatu     TYPE STANDARD TABLE OPTIONAL
        it_selopt    TYPE zabaputil_cl_util_util_context=>ty_t_filter_multi OPTIONAL
        iv_max_rows  TYPE i DEFAULT 0
      EXPORTING
        et_ltak      TYPE ty_t_ltak
        ev_is_error  TYPE abap_bool
        et_bapiret   TYPE bapirettab.


    "! Reads transfer order items (LTAP) by ranges - an empty range does not restrict its field
    "! @parameter et_ltap     | the items
    "! @parameter it_selopt   | ranges for any other field of LTAP, by field name
    "! @parameter iv_max_rows | at most that many rows - 0: all, then a range is required
    METHODS read_items_list
      IMPORTING
        it_lgnum     TYPE STANDARD TABLE OPTIONAL
        it_tanum     TYPE STANDARD TABLE OPTIONAL
        it_matnr     TYPE STANDARD TABLE OPTIONAL
        it_vltyp     TYPE STANDARD TABLE OPTIONAL
        it_vlpla     TYPE STANDARD TABLE OPTIONAL
        it_nltyp     TYPE STANDARD TABLE OPTIONAL
        it_nlpla     TYPE STANDARD TABLE OPTIONAL
        it_pquit     TYPE STANDARD TABLE OPTIONAL
        it_selopt    TYPE zabaputil_cl_util_util_context=>ty_t_filter_multi OPTIONAL
        iv_max_rows  TYPE i DEFAULT 0
      EXPORTING
        et_ltap      TYPE ty_t_ltap
        ev_is_error  TYPE abap_bool
        et_bapiret   TYPE bapirettab.

ENDINTERFACE.
