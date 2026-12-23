INTERFACE zabaputil_if_bus_mm_gmvt
  PUBLIC.

    TYPES:
      "! The header of a material document: fields of MKPF
      BEGIN OF ty_s_mkpf,
        mblnr    TYPE c LENGTH 10,
        mjahr    TYPE n LENGTH 4,
        vgart    TYPE c LENGTH 2,
        blart    TYPE c LENGTH 2,
        blaum    TYPE c LENGTH 2,
        bldat    TYPE d,
        budat    TYPE d,
        cpudt    TYPE d,
        cputm    TYPE t,
        aedat    TYPE d,
        usnam    TYPE c LENGTH 12,
        tcode2   TYPE c LENGTH 20,
        xblnr    TYPE c LENGTH 16,
        bktxt    TYPE c LENGTH 25,
        frath    TYPE p LENGTH 13 DECIMALS 2,
        frbnr    TYPE c LENGTH 16,
        wever    TYPE c LENGTH 1,
        xabln    TYPE c LENGTH 10,
        awsys    TYPE c LENGTH 10,
        le_vbeln TYPE c LENGTH 10,
      END OF ty_s_mkpf.
    "! Headers of material documents
    TYPES ty_t_mkpf TYPE STANDARD TABLE OF ty_s_mkpf WITH EMPTY KEY.

    TYPES:
      "! An item of a material document: fields of MSEG
      BEGIN OF ty_s_mseg,
        mblnr      TYPE c LENGTH 10,
        mjahr      TYPE n LENGTH 4,
        zeile      TYPE n LENGTH 4,
        line_id    TYPE n LENGTH 6,
        parent_id  TYPE n LENGTH 6,
        bwart      TYPE c LENGTH 3,
        xauto      TYPE c LENGTH 1,
        matnr      TYPE c LENGTH 40,
        werks      TYPE c LENGTH 4,
        lgort      TYPE c LENGTH 4,
        charg      TYPE c LENGTH 10,
        insmk      TYPE c LENGTH 1,
        zusch      TYPE c LENGTH 1,
        zustd      TYPE c LENGTH 1,
        sobkz      TYPE c LENGTH 1,
        lifnr      TYPE c LENGTH 10,
        kunnr      TYPE c LENGTH 10,
        kdauf      TYPE c LENGTH 10,
        kdpos      TYPE n LENGTH 6,
        kdein      TYPE n LENGTH 4,
        shkzg      TYPE c LENGTH 1,
        waers      TYPE c LENGTH 5,
        dmbtr      TYPE p LENGTH 13 DECIMALS 2,
        bwtar      TYPE c LENGTH 10,
        menge      TYPE p LENGTH 13 DECIMALS 3,
        meins      TYPE c LENGTH 3,
        erfmg      TYPE p LENGTH 13 DECIMALS 3,
        erfme      TYPE c LENGTH 3,
        bpmng      TYPE p LENGTH 13 DECIMALS 3,
        bprme      TYPE c LENGTH 3,
        ebeln      TYPE c LENGTH 10,
        ebelp      TYPE n LENGTH 5,
        lfbja      TYPE n LENGTH 4,
        lfbnr      TYPE c LENGTH 10,
        lfpos      TYPE n LENGTH 4,
        sjahr      TYPE n LENGTH 4,
        smbln      TYPE c LENGTH 10,
        smblp      TYPE n LENGTH 4,
        elikz      TYPE c LENGTH 1,
        sgtxt      TYPE c LENGTH 50,
        wempf      TYPE c LENGTH 12,
        ablad      TYPE c LENGTH 25,
        kostl      TYPE c LENGTH 10,
        aufnr      TYPE c LENGTH 12,
        anln1      TYPE c LENGTH 12,
        anln2      TYPE c LENGTH 4,
        rsnum      TYPE n LENGTH 10,
        rspos      TYPE n LENGTH 4,
        kzear      TYPE c LENGTH 1,
        ummat      TYPE c LENGTH 40,
        umwrk      TYPE c LENGTH 4,
        umlgo      TYPE c LENGTH 4,
        umcha      TYPE c LENGTH 10,
        kzbew      TYPE c LENGTH 1,
        kzvbr      TYPE c LENGTH 1,
        kzzug      TYPE c LENGTH 1,
        grund      TYPE n LENGTH 4,
        bukrs      TYPE c LENGTH 4,
        prctr      TYPE c LENGTH 10,
        ps_psp_pnr TYPE n LENGTH 8,
        vfdat      TYPE d,
        hsdat      TYPE d,
        lgnum      TYPE c LENGTH 3,
        lgtyp      TYPE c LENGTH 3,
        lgpla      TYPE c LENGTH 10,
        tbnum      TYPE n LENGTH 10,
        tbpos      TYPE n LENGTH 4,
        tanum      TYPE n LENGTH 10,
        tapos      TYPE n LENGTH 4,
        vbeln_im   TYPE c LENGTH 10,
        vbelp_im   TYPE n LENGTH 6,
        budat_mkpf TYPE d,
        cpudt_mkpf TYPE d,
        cputm_mkpf TYPE t,
        usnam_mkpf TYPE c LENGTH 12,
        xblnr_mkpf TYPE c LENGTH 16,
      END OF ty_s_mseg.
    "! Items of material documents
    TYPES ty_t_mseg TYPE STANDARD TABLE OF ty_s_mseg WITH EMPTY KEY.

    TYPES:
      "! The consumption of a material in a plant in a month: the goods issues of the month
      "! less their reversals, from MSEG (MATNR, WERKS, MENGE, MEINS) by the posting date
      BEGIN OF ty_s_consumption,
        matnr TYPE c LENGTH 40,
        werks TYPE c LENGTH 4,
        "! the month, YYYYMM
        spmon TYPE n LENGTH 6,
        menge TYPE p LENGTH 13 DECIMALS 3,
        meins TYPE c LENGTH 3,
      END OF ty_s_consumption.
    "! Consumption per material, plant and month
    TYPES ty_t_consumption TYPE STANDARD TABLE OF ty_s_consumption WITH EMPTY KEY.

    CONSTANTS:
      "! GM_CODE of BAPI_GOODSMVT_CREATE
      BEGIN OF cs_code,
        goods_receipt_po    TYPE c LENGTH 2 VALUE '01',
        goods_receipt_order TYPE c LENGTH 2 VALUE '02',
        goods_issue         TYPE c LENGTH 2 VALUE '03',
        transfer_posting    TYPE c LENGTH 2 VALUE '04',
        other_receipts      TYPE c LENGTH 2 VALUE '05',
        reversal            TYPE c LENGTH 2 VALUE '06',
      END OF cs_code.

    "! Posts any goods movement (BAPI_GOODSMVT_CREATE)
    "! @parameter iv_code   | one of cs_code
    "! @parameter is_header | PSTNG_DATE, DOC_DATE, HEADER_TXT, REF_DOC_NO
    "!                        (fields named like those of BAPI2017_GM_HEAD_01)
    "! @parameter it_item   | the items: MATERIAL, PLANT, STGE_LOC, MOVE_TYPE, ENTRY_QNT, ...
    "!                        (rows with fields named like those of BAPI2017_GM_ITEM_CREATE)
    METHODS create
      IMPORTING
        iv_code     TYPE clike
        is_header   TYPE any OPTIONAL
        it_item     TYPE STANDARD TABLE
        iv_commit   TYPE abap_bool DEFAULT abap_false
      EXPORTING
        ev_mblnr    TYPE string
        ev_mjahr    TYPE string
        ev_is_error TYPE abap_bool
        et_bapiret  TYPE bapirettab.

    "! Transfer posting from storage location to storage location (311)
    METHODS transfer_storage_location
      IMPORTING
        iv_matnr      TYPE clike
        iv_werks      TYPE clike
        iv_lgort_from TYPE clike
        iv_lgort_to   TYPE clike
        iv_menge      TYPE numeric
        iv_meins      TYPE clike
        iv_charg      TYPE clike OPTIONAL
        iv_commit     TYPE abap_bool DEFAULT abap_false
      EXPORTING
        ev_mblnr      TYPE string
        ev_mjahr      TYPE string
        ev_is_error   TYPE abap_bool
        et_bapiret    TYPE bapirettab.

    "! Transfer posting from plant to plant (301)
    METHODS transfer_plant
      IMPORTING
        iv_matnr      TYPE clike
        iv_werks_from TYPE clike
        iv_lgort_from TYPE clike
        iv_werks_to   TYPE clike
        iv_lgort_to   TYPE clike
        iv_menge      TYPE numeric
        iv_meins      TYPE clike
        iv_charg      TYPE clike OPTIONAL
        iv_commit     TYPE abap_bool DEFAULT abap_false
      EXPORTING
        ev_mblnr      TYPE string
        ev_mjahr      TYPE string
        ev_is_error   TYPE abap_bool
        et_bapiret    TYPE bapirettab.

    "! Transfer posting between stock types in one storage location:
    "! 321 quality to unrestricted, 322 back, 343 blocked to unrestricted, 344 back
    METHODS transfer_stock_type
      IMPORTING
        iv_bwart    TYPE clike
        iv_matnr    TYPE clike
        iv_werks    TYPE clike
        iv_lgort    TYPE clike
        iv_menge    TYPE numeric
        iv_meins    TYPE clike
        iv_charg    TYPE clike OPTIONAL
        iv_commit   TYPE abap_bool DEFAULT abap_false
      EXPORTING
        ev_mblnr    TYPE string
        ev_mjahr    TYPE string
        ev_is_error TYPE abap_bool
        et_bapiret  TYPE bapirettab.

    "! Goods issue for a production or maintenance order (261) without a reference to the
    "! reservation of the order: an unplanned withdrawal, the reservation item stays open.
    "! For a planned withdrawal use goods_issue_reservation( ).
    METHODS goods_issue_order
      IMPORTING
        iv_aufnr    TYPE clike
        iv_matnr    TYPE clike
        iv_werks    TYPE clike
        iv_lgort    TYPE clike
        iv_menge    TYPE numeric
        iv_meins    TYPE clike
        iv_charg    TYPE clike OPTIONAL
        iv_commit   TYPE abap_bool DEFAULT abap_false
      EXPORTING
        ev_mblnr    TYPE string
        ev_mjahr    TYPE string
        ev_is_error TYPE abap_bool
        et_bapiret  TYPE bapirettab.

    "! Goods issue for a reservation item, with the movement type of the reservation.
    "! A transfer reservation (movement type 3xx) is posted as transfer posting (GM code 04)
    "! to the receiving plant and storage location of the reservation, any other with GM code 03.
    "! @parameter iv_menge | the quantity, in iv_meins
    "! @parameter iv_meins | the unit of iv_menge; initial: the unit of entry of the
    "!                       reservation (RESB-ERFME), not necessarily the base unit
    METHODS goods_issue_reservation
      IMPORTING
        iv_rsnum    TYPE clike
        iv_rspos    TYPE clike
        iv_menge    TYPE numeric
        iv_meins    TYPE clike OPTIONAL
        iv_lgort    TYPE clike OPTIONAL
        iv_charg    TYPE clike OPTIONAL
        iv_commit   TYPE abap_bool DEFAULT abap_false
      EXPORTING
        ev_mblnr    TYPE string
        ev_mjahr    TYPE string
        ev_is_error TYPE abap_bool
        et_bapiret  TYPE bapirettab.

    "! Goods receipt without reference (561, initial entry of stock)
    METHODS goods_receipt_initial
      IMPORTING
        iv_matnr    TYPE clike
        iv_werks    TYPE clike
        iv_lgort    TYPE clike
        iv_menge    TYPE numeric
        iv_meins    TYPE clike
        iv_charg    TYPE clike OPTIONAL
        iv_commit   TYPE abap_bool DEFAULT abap_false
      EXPORTING
        ev_mblnr    TYPE string
        ev_mjahr    TYPE string
        ev_is_error TYPE abap_bool
        et_bapiret  TYPE bapirettab.

    "! Cancels a material document (BAPI_GOODSMVT_CANCEL)
    METHODS cancel
      IMPORTING
        iv_mblnr        TYPE clike
        iv_mjahr        TYPE clike
        iv_budat        TYPE d DEFAULT sy-datum
        iv_commit       TYPE abap_bool DEFAULT abap_false
      EXPORTING
        ev_mblnr_cancel TYPE string
        ev_mjahr_cancel TYPE string
        ev_is_error     TYPE abap_bool
        et_bapiret      TYPE bapirettab.

    "! Reads material document headers (MKPF) by ranges - an empty range does not restrict its field
    "! @parameter it_selopt   | ranges for any other field of MKPF, by field name
    "! @parameter iv_max_rows | at most that many rows - 0: all, then a range is required
    "! @parameter et_mkpf | the headers
    METHODS read_list
      IMPORTING
        it_mblnr     TYPE STANDARD TABLE OPTIONAL
        it_mjahr     TYPE STANDARD TABLE OPTIONAL
        it_budat     TYPE STANDARD TABLE OPTIONAL
        it_usnam     TYPE STANDARD TABLE OPTIONAL
        it_xblnr     TYPE STANDARD TABLE OPTIONAL
        it_selopt    TYPE zabaputil_cl_util_util_context=>ty_t_filter_multi OPTIONAL
        iv_max_rows  TYPE i DEFAULT 0
      EXPORTING
        et_mkpf      TYPE ty_t_mkpf
        ev_is_error  TYPE abap_bool
        et_bapiret   TYPE bapirettab.

    "! Reads material document items (MSEG) by ranges - an empty range does not restrict its field
    "! @parameter it_selopt   | ranges for any other field of MSEG, by field name
    "! @parameter iv_max_rows | at most that many rows - 0: all, then a range is required
    "! @parameter et_mseg | the items
    METHODS read_items_list
      IMPORTING
        it_mblnr     TYPE STANDARD TABLE OPTIONAL
        it_mjahr     TYPE STANDARD TABLE OPTIONAL
        it_matnr     TYPE STANDARD TABLE OPTIONAL
        it_werks     TYPE STANDARD TABLE OPTIONAL
        it_lgort     TYPE STANDARD TABLE OPTIONAL
        it_charg     TYPE STANDARD TABLE OPTIONAL
        it_bwart     TYPE STANDARD TABLE OPTIONAL
        it_aufnr     TYPE STANDARD TABLE OPTIONAL
        it_selopt    TYPE zabaputil_cl_util_util_context=>ty_t_filter_multi OPTIONAL
        iv_max_rows  TYPE i DEFAULT 0
      EXPORTING
        et_mseg      TYPE ty_t_mseg
        ev_is_error  TYPE abap_bool
        et_bapiret   TYPE bapirettab.


    "! Reads the consumption of materials per month: the quantities of the goods issues of
    "! the movement types given (MSEG, by BUDAT_MKPF), less those of their reversals - the
    "! movement type that follows, 602 for 601 - in the base unit (MEINS)
    "! @parameter it_matnr       | ranges of the materials - required
    "! @parameter it_werks       | ranges of the plants - empty: all
    "! @parameter iv_from        | the first posting date
    "! @parameter iv_to          | the last posting date
    "! @parameter it_bwart       | the movement types of the goods issues: rows with the component LOW (ranges
    "!                            with option EQ) or the movement types themselves - empty: 201, 261 and 601
    "! @parameter et_consumption | one row per material, plant, month and unit with a goods issue or a reversal;
    "!                            MENGE is negative where the reversals outweigh
    METHODS read_consumption
      IMPORTING
        it_matnr       TYPE STANDARD TABLE
        it_werks       TYPE STANDARD TABLE OPTIONAL
        iv_from        TYPE d
        iv_to          TYPE d
        it_bwart       TYPE STANDARD TABLE OPTIONAL
      EXPORTING
        et_consumption TYPE ty_t_consumption
        ev_is_error    TYPE abap_bool
        et_bapiret     TYPE bapirettab.

ENDINTERFACE.
