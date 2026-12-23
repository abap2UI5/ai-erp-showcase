INTERFACE zabaputil_if_bus_mm_inv
  PUBLIC.

    TYPES:
      "! The header of a physical inventory document: fields of IKPF
      BEGIN OF ty_s_ikpf,
        iblnr  TYPE c LENGTH 10,
        gjahr  TYPE n LENGTH 4,
        vgart  TYPE c LENGTH 2,
        werks  TYPE c LENGTH 4,
        lgort  TYPE c LENGTH 4,
        sobkz  TYPE c LENGTH 1,
        bldat  TYPE d,
        gidat  TYPE d,
        zldat  TYPE d,
        budat  TYPE d,
        monat  TYPE n LENGTH 2,
        usnam  TYPE c LENGTH 12,
        sperr  TYPE c LENGTH 1,
        zstat  TYPE c LENGTH 1,
        dstat  TYPE c LENGTH 1,
        xblni  TYPE c LENGTH 16,
        lstat  TYPE c LENGTH 1,
        xbufi  TYPE c LENGTH 1,
        keord  TYPE c LENGTH 2,
        ordng  TYPE c LENGTH 10,
        invnu  TYPE c LENGTH 16,
        ibltxt TYPE c LENGTH 40,
      END OF ty_s_ikpf.
    "! Headers of physical inventory documents
    TYPES ty_t_ikpf TYPE STANDARD TABLE OF ty_s_ikpf WITH EMPTY KEY.

    TYPES:
      "! An item of a physical inventory document: fields of ISEG
      BEGIN OF ty_s_iseg,
        iblnr TYPE c LENGTH 10,
        gjahr TYPE n LENGTH 4,
        zeili TYPE n LENGTH 3,
        matnr TYPE c LENGTH 40,
        werks TYPE c LENGTH 4,
        lgort TYPE c LENGTH 4,
        charg TYPE c LENGTH 10,
        sobkz TYPE c LENGTH 1,
        bstar TYPE c LENGTH 1,
        kdauf TYPE c LENGTH 10,
        kdpos TYPE n LENGTH 6,
        kdein TYPE n LENGTH 4,
        lifnr TYPE c LENGTH 10,
        kunnr TYPE c LENGTH 10,
        usnam TYPE c LENGTH 12,
        aedat TYPE d,
        usnaz TYPE c LENGTH 12,
        zldat TYPE d,
        buchm TYPE p LENGTH 13 DECIMALS 3,
        xnull TYPE c LENGTH 1,
        xzael TYPE c LENGTH 1,
        menge TYPE p LENGTH 13 DECIMALS 3,
        meins TYPE c LENGTH 3,
        erfmg TYPE p LENGTH 13 DECIMALS 3,
        erfme TYPE c LENGTH 3,
        mblnr TYPE c LENGTH 10,
        mjahr TYPE n LENGTH 4,
        zeile TYPE n LENGTH 4,
        xdiff TYPE c LENGTH 1,
        xloek TYPE c LENGTH 1,
        xnzae TYPE c LENGTH 1,
        grund TYPE n LENGTH 4,
      END OF ty_s_iseg.
    "! Items of physical inventory documents
    TYPES ty_t_iseg TYPE STANDARD TABLE OF ty_s_iseg WITH EMPTY KEY.

    "! Creates a physical inventory document (BAPI_MATPHYSINV_CREATE_MULT - the successor of
    "! BAPI_MATPHYSINV_CREATE, which ERP names obsolete). The module opens a further document
    "! when the items exceed the maximum per document.
    "! @parameter ev_iblnr  | the document, as the message M7 710 of the module names it - the last one of several
    "! @parameter ev_gjahr  | the calendar year of the planned count date (else of the document date) -
    "!                        the fiscal year of the document (IKPF-GJAHR) where the two are the same
    "! @parameter is_header | PLANT, STGE_LOC, DOC_DATE, PLAN_DATE, ...
    "!                        (fields named like those of BAPI_PHYSINV_CREATE_HEAD)
    "! @parameter it_item   | MATERIAL, BATCH, ...
    "!                        (rows with fields named like those of BAPI_PHYSINV_CREATE_ITEMS)
    METHODS create
      IMPORTING
        is_header   TYPE any
        it_item     TYPE STANDARD TABLE
        iv_commit   TYPE abap_bool DEFAULT abap_false
      EXPORTING
        ev_iblnr    TYPE string
        ev_gjahr    TYPE string
        ev_is_error TYPE abap_bool
        et_bapiret  TYPE bapirettab.

    "! Enters a count for a physical inventory document (BAPI_MATPHYSINV_COUNT)
    "! @parameter it_item   | ITEM, MATERIAL, BATCH, ENTRY_QNT, ENTRY_UOM, ZERO_COUNT
    "!                        (rows with fields named like those of BAPI_PHYSINV_COUNT_ITEMS)
    "! @parameter it_serial | the serial numbers counted: ITEM and SERIALNO - an item with
    "!                        serial number profile needs as many as its quantity
    "!                        (rows with fields named like those of BAPI_PHYSINV_SERIALNUMBERS)
    METHODS count
      IMPORTING
        iv_iblnr    TYPE clike
        iv_gjahr    TYPE clike
        iv_date     TYPE d DEFAULT sy-datum
        it_item     TYPE STANDARD TABLE
        it_serial   TYPE STANDARD TABLE OPTIONAL
        iv_commit   TYPE abap_bool DEFAULT abap_false
      EXPORTING
        ev_is_error TYPE abap_bool
        et_bapiret  TYPE bapirettab.

    "! Posts the differences of a counted document (BAPI_MATPHYSINV_POSTDIFF)
    "! @parameter ev_mblnr | always initial: the module does not return the material document - it is in
    "!                       the items of the document once the posting is committed (ISEG-MBLNR, read( ))
    "! @parameter ev_mjahr | always initial, as ev_mblnr (ISEG-MJAHR)
    METHODS post_differences
      IMPORTING
        iv_iblnr    TYPE clike
        iv_gjahr    TYPE clike
        iv_budat    TYPE d DEFAULT sy-datum
        iv_commit   TYPE abap_bool DEFAULT abap_false
      EXPORTING
        ev_mblnr    TYPE string
        ev_mjahr    TYPE string
        ev_is_error TYPE abap_bool
        et_bapiret  TYPE bapirettab.

    "! Reads header and items of a physical inventory document (IKPF, ISEG)
    "! @parameter es_ikpf | the header
    "! @parameter et_iseg | the items
    METHODS read
      IMPORTING
        iv_iblnr    TYPE clike
        iv_gjahr    TYPE clike
      EXPORTING
        es_ikpf     TYPE ty_s_ikpf
        et_iseg     TYPE ty_t_iseg
        ev_is_error TYPE abap_bool
        et_bapiret  TYPE bapirettab.

    "! Reads physical inventory document headers (IKPF) by ranges - an empty range does not restrict its field
    "! @parameter it_selopt   | ranges for any other field of IKPF, by field name
    "! @parameter iv_max_rows | at most that many rows - 0: all, then a range is required
    "! @parameter et_ikpf | the headers
    METHODS read_list
      IMPORTING
        it_iblnr     TYPE STANDARD TABLE OPTIONAL
        it_gjahr     TYPE STANDARD TABLE OPTIONAL
        it_werks     TYPE STANDARD TABLE OPTIONAL
        it_lgort     TYPE STANDARD TABLE OPTIONAL
        it_sobkz     TYPE STANDARD TABLE OPTIONAL
        it_bldat     TYPE STANDARD TABLE OPTIONAL
        it_zldat     TYPE STANDARD TABLE OPTIONAL
        it_selopt    TYPE zabaputil_cl_util_util_context=>ty_t_filter_multi OPTIONAL
        iv_max_rows  TYPE i DEFAULT 0
      EXPORTING
        et_ikpf      TYPE ty_t_ikpf
        ev_is_error  TYPE abap_bool
        et_bapiret   TYPE bapirettab.

    "! Reads physical inventory document items (ISEG) by ranges - an empty range does not restrict its field
    "! @parameter it_selopt   | ranges for any other field of ISEG, by field name
    "! @parameter iv_max_rows | at most that many rows - 0: all, then a range is required
    "! @parameter et_iseg | the items
    METHODS read_items_list
      IMPORTING
        it_iblnr     TYPE STANDARD TABLE OPTIONAL
        it_gjahr     TYPE STANDARD TABLE OPTIONAL
        it_zeili     TYPE STANDARD TABLE OPTIONAL
        it_matnr     TYPE STANDARD TABLE OPTIONAL
        it_werks     TYPE STANDARD TABLE OPTIONAL
        it_lgort     TYPE STANDARD TABLE OPTIONAL
        it_charg     TYPE STANDARD TABLE OPTIONAL
        it_selopt    TYPE zabaputil_cl_util_util_context=>ty_t_filter_multi OPTIONAL
        iv_max_rows  TYPE i DEFAULT 0
      EXPORTING
        et_iseg      TYPE ty_t_iseg
        ev_is_error  TYPE abap_bool
        et_bapiret   TYPE bapirettab.

ENDINTERFACE.
