INTERFACE zabaputil_if_bus_sd_order
  PUBLIC.

    TYPES:
      "! The header of a sales order: fields of VBAK (the status fields GBSTK ... are in VBAK on ERP only)
      BEGIN OF ty_s_vbak,
        vbeln    TYPE c LENGTH 10,
        erdat    TYPE d,
        erzet    TYPE t,
        ernam    TYPE c LENGTH 12,
        angdt    TYPE d,
        bnddt    TYPE d,
        audat    TYPE d,
        vbtyp    TYPE c LENGTH 4,
        trvog    TYPE c LENGTH 1,
        auart    TYPE c LENGTH 4,
        augru    TYPE c LENGTH 3,
        lifsk    TYPE c LENGTH 2,
        faksk    TYPE c LENGTH 2,
        netwr    TYPE p LENGTH 13 DECIMALS 2,
        waerk    TYPE c LENGTH 5,
        vkorg    TYPE c LENGTH 4,
        vtweg    TYPE c LENGTH 2,
        spart    TYPE c LENGTH 2,
        vkgrp    TYPE c LENGTH 3,
        vkbur    TYPE c LENGTH 4,
        gsber    TYPE c LENGTH 4,
        guebg    TYPE d,
        gueen    TYPE d,
        knumv    TYPE c LENGTH 10,
        vdatu    TYPE d,
        autlf    TYPE c LENGTH 1,
        vsbed    TYPE c LENGTH 2,
        kunnr    TYPE c LENGTH 10,
        aedat    TYPE d,
        bstnk    TYPE c LENGTH 20,
        bsark    TYPE c LENGTH 4,
        bstdk    TYPE d,
        bname    TYPE c LENGTH 35,
        ihrez    TYPE c LENGTH 12,
        objnr    TYPE c LENGTH 22,
        bukrs_vf TYPE c LENGTH 4,
        xblnr    TYPE c LENGTH 16,
        vgbel    TYPE c LENGTH 10,
        vgtyp    TYPE c LENGTH 4,
        gbstk    TYPE c LENGTH 1,
        lfstk    TYPE c LENGTH 1,
        lfgsk    TYPE c LENGTH 1,
        fksak    TYPE c LENGTH 1,
        abstk    TYPE c LENGTH 1,
        cmgst    TYPE c LENGTH 1,
      END OF ty_s_vbak.
    "! Headers of sales orders
    TYPES ty_t_vbak TYPE STANDARD TABLE OF ty_s_vbak WITH EMPTY KEY.

    TYPES:
      "! An item of a sales order: fields of VBAP (the status fields GBSTA ... are in VBAP on ERP only)
      BEGIN OF ty_s_vbap,
        vbeln  TYPE c LENGTH 10,
        posnr  TYPE n LENGTH 6,
        matnr  TYPE c LENGTH 40,
        matwa  TYPE c LENGTH 40,
        charg  TYPE c LENGTH 10,
        matkl  TYPE c LENGTH 9,
        arktx  TYPE c LENGTH 40,
        pstyv  TYPE c LENGTH 4,
        posar  TYPE c LENGTH 1,
        uepos  TYPE n LENGTH 6,
        abgru  TYPE c LENGTH 2,
        prodh  TYPE c LENGTH 18,
        zmeng  TYPE p LENGTH 13 DECIMALS 3,
        zieme  TYPE c LENGTH 3,
        meins  TYPE c LENGTH 3,
        posex  TYPE c LENGTH 6,
        kdmat  TYPE c LENGTH 35,
        faksp  TYPE c LENGTH 2,
        spart  TYPE c LENGTH 2,
        netwr  TYPE p LENGTH 13 DECIMALS 2,
        waerk  TYPE c LENGTH 5,
        kwmeng TYPE p LENGTH 13 DECIMALS 3,
        lsmeng TYPE p LENGTH 13 DECIMALS 3,
        kbmeng TYPE p LENGTH 13 DECIMALS 3,
        klmeng TYPE p LENGTH 13 DECIMALS 3,
        vrkme  TYPE c LENGTH 3,
        umvkz  TYPE p LENGTH 5 DECIMALS 0,
        umvkn  TYPE p LENGTH 5 DECIMALS 0,
        brgew  TYPE p LENGTH 13 DECIMALS 3,
        ntgew  TYPE p LENGTH 13 DECIMALS 3,
        gewei  TYPE c LENGTH 3,
        volum  TYPE p LENGTH 13 DECIMALS 3,
        voleh  TYPE c LENGTH 3,
        vgbel  TYPE c LENGTH 10,
        vgpos  TYPE n LENGTH 6,
        werks  TYPE c LENGTH 4,
        lgort  TYPE c LENGTH 4,
        vstel  TYPE c LENGTH 4,
        route  TYPE c LENGTH 6,
        erdat  TYPE d,
        ernam  TYPE c LENGTH 12,
        erzet  TYPE t,
        netpr  TYPE p LENGTH 11 DECIMALS 2,
        kpein  TYPE p LENGTH 5 DECIMALS 0,
        kmein  TYPE c LENGTH 3,
        aedat  TYPE d,
        ean11  TYPE c LENGTH 18,
        prctr  TYPE c LENGTH 10,
        sobkz  TYPE c LENGTH 1,
        objnr  TYPE c LENGTH 22,
        gbsta  TYPE c LENGTH 1,
        lfsta  TYPE c LENGTH 1,
        lfgsa  TYPE c LENGTH 1,
        fksaa  TYPE c LENGTH 1,
        absta  TYPE c LENGTH 1,
      END OF ty_s_vbap.
    "! Items of sales orders
    TYPES ty_t_vbap TYPE STANDARD TABLE OF ty_s_vbap WITH EMPTY KEY.

    TYPES:
      "! A partner of a sales document: fields of VBPA
      BEGIN OF ty_s_vbpa,
        vbeln TYPE c LENGTH 10,
        posnr TYPE n LENGTH 6,
        parvw TYPE c LENGTH 2,
        kunnr TYPE c LENGTH 10,
        lifnr TYPE c LENGTH 10,
        pernr TYPE n LENGTH 8,
        parnr TYPE n LENGTH 10,
        adrnr TYPE c LENGTH 10,
        ablad TYPE c LENGTH 25,
        land1 TYPE c LENGTH 3,
        adrda TYPE c LENGTH 1,
        xcpdk TYPE c LENGTH 1,
        hityp TYPE c LENGTH 1,
        knref TYPE c LENGTH 30,
        lzone TYPE c LENGTH 10,
        stceg TYPE c LENGTH 20,
        adrnp TYPE c LENGTH 10,
      END OF ty_s_vbpa.
    "! Partners of sales documents
    TYPES ty_t_vbpa TYPE STANDARD TABLE OF ty_s_vbpa WITH EMPTY KEY.

    TYPES:
      "! A partner of a sales document with its name: fields of VBPA and the name of the
      "! customer (KNA1) or vendor (LFA1)
      BEGIN OF ty_s_partner_name,
        vbeln TYPE c LENGTH 10,
        posnr TYPE n LENGTH 6,
        parvw TYPE c LENGTH 2,
        kunnr TYPE c LENGTH 10,
        lifnr TYPE c LENGTH 10,
        pernr TYPE n LENGTH 8,
        "! the address of the partner in the document (VBPA-ADRNR), else the one of
        "! the customer or vendor master
        adrnr TYPE c LENGTH 10,
        name1 TYPE c LENGTH 35,
        name2 TYPE c LENGTH 35,
      END OF ty_s_partner_name.
    "! Partners of sales documents with their names
    TYPES ty_t_partner_name TYPE STANDARD TABLE OF ty_s_partner_name WITH EMPTY KEY.

    TYPES:
      "! The business data of a sales document: fields of VBKD
      BEGIN OF ty_s_vbkd,
        vbeln   TYPE c LENGTH 10,
        posnr   TYPE n LENGTH 6,
        konda   TYPE c LENGTH 2,
        kdgrp   TYPE c LENGTH 2,
        bzirk   TYPE c LENGTH 6,
        pltyp   TYPE c LENGTH 2,
        inco1   TYPE c LENGTH 3,
        inco2   TYPE c LENGTH 28,
        kzazu   TYPE c LENGTH 1,
        perfk   TYPE c LENGTH 2,
        kurrf   TYPE p LENGTH 9 DECIMALS 5,
        valtg   TYPE n LENGTH 2,
        valdt   TYPE d,
        zterm   TYPE c LENGTH 4,
        zlsch   TYPE c LENGTH 1,
        ktgrd   TYPE c LENGTH 2,
        kursk   TYPE p LENGTH 9 DECIMALS 5,
        prsdt   TYPE d,
        fkdat   TYPE d,
        fbuda   TYPE d,
        fplnr   TYPE c LENGTH 10,
        bstkd   TYPE c LENGTH 35,
        bstdk   TYPE d,
        bsark   TYPE c LENGTH 4,
        ihrez   TYPE c LENGTH 12,
        bstkd_e TYPE c LENGTH 35,
        bstdk_e TYPE d,
        bsark_e TYPE c LENGTH 4,
        ihrez_e TYPE c LENGTH 12,
        posex_e TYPE c LENGTH 6,
        empst   TYPE c LENGTH 25,
        podkz   TYPE c LENGTH 1,
      END OF ty_s_vbkd.
    "! Business data of sales documents
    TYPES ty_t_vbkd TYPE STANDARD TABLE OF ty_s_vbkd WITH EMPTY KEY.

    "! Creates a sales order (BAPI_SALESORDER_CREATEFROMDAT2)
    "! @parameter is_header   | DOC_TYPE, SALES_ORG, DISTR_CHAN, DIVISION, PURCH_NO_C, ...
    "!                          (fields named like those of BAPISDHD1)
    "! @parameter it_partner  | PARTN_ROLE (AG sold-to, WE ship-to), PARTN_NUMB
    "!                          (rows with fields named like those of BAPIPARNR)
    "! @parameter it_item     | ITM_NUMBER, MATERIAL, PLANT, TARGET_QTY, ...
    "!                          (rows with fields named like those of BAPISDITM)
    "! @parameter it_schedule | ITM_NUMBER, REQ_QTY, REQ_DATE
    "!                          (rows with fields named like those of BAPISCHDL)
    METHODS create
      IMPORTING
        is_header   TYPE any
        it_partner  TYPE STANDARD TABLE
        it_item     TYPE STANDARD TABLE
        it_schedule TYPE STANDARD TABLE OPTIONAL
        iv_commit   TYPE abap_bool DEFAULT abap_false
      EXPORTING
        ev_vbeln    TYPE string
        ev_is_error TYPE abap_bool
        et_bapiret  TYPE bapirettab.

    "! Reads header and items of a sales order
    "! @parameter es_vbak | the header
    "! @parameter et_vbap | the items
    METHODS read
      IMPORTING
        iv_vbeln    TYPE clike
      EXPORTING
        es_vbak     TYPE ty_s_vbak
        et_vbap     TYPE ty_t_vbap
        ev_is_error TYPE abap_bool
        et_bapiret  TYPE bapirettab.

    "! Changes a sales order (BAPI_SALESORDER_CHANGE) - header, items and
    "! schedule lines with their X structures, UPDATEFLAG I/U/D per item
    "! @parameter is_header | fields named like those of BAPISDH1
    "! @parameter is_headerx | fields named like those of BAPISDH1X
    "! @parameter it_item | rows with fields named like those of BAPISDITM
    "! @parameter it_itemx | rows with fields named like those of BAPISDITMX
    "! @parameter it_schedule | rows with fields named like those of BAPISCHDL
    "! @parameter it_schedulex | rows with fields named like those of BAPISCHDLX
    METHODS change
      IMPORTING
        iv_vbeln     TYPE clike
        is_header    TYPE any OPTIONAL
        is_headerx   TYPE any OPTIONAL
        it_item      TYPE STANDARD TABLE OPTIONAL
        it_itemx     TYPE STANDARD TABLE OPTIONAL
        it_schedule  TYPE STANDARD TABLE OPTIONAL
        it_schedulex TYPE STANDARD TABLE OPTIONAL
        iv_commit    TYPE abap_bool DEFAULT abap_false
      EXPORTING
        ev_is_error  TYPE abap_bool
        et_bapiret   TYPE bapirettab.

    "! Changes the quantity of an order item: the quantity of its first schedule line
    "! (the lowest schedule line number); further schedule lines keep their quantity
    "! @parameter iv_quantity | the new quantity, in the sales unit of the item (VBAP-VRKME)
    "! @parameter iv_vrkme    | the unit of iv_quantity; when passed, a unit other than the
    "!                          sales unit of the item is an error, as the quantity is not converted
    METHODS change_quantity
      IMPORTING
        iv_vbeln    TYPE clike
        iv_posnr    TYPE clike
        iv_quantity TYPE numeric
        iv_vrkme    TYPE clike OPTIONAL
        iv_commit   TYPE abap_bool DEFAULT abap_false
      EXPORTING
        ev_is_error TYPE abap_bool
        et_bapiret  TYPE bapirettab.

    "! Deletes a sales order item
    METHODS delete_item
      IMPORTING
        iv_vbeln    TYPE clike
        iv_posnr    TYPE clike
        iv_commit   TYPE abap_bool DEFAULT abap_false
      EXPORTING
        ev_is_error TYPE abap_bool
        et_bapiret  TYPE bapirettab.

    "! Deletes a whole sales order
    METHODS delete
      IMPORTING
        iv_vbeln    TYPE clike
        iv_commit   TYPE abap_bool DEFAULT abap_false
      EXPORTING
        ev_is_error TYPE abap_bool
        et_bapiret  TYPE bapirettab.

    "! Reads sales order headers (VBAK) by ranges - an empty range does not restrict its field
    "! @parameter it_selopt   | ranges for any other field of VBAK, by field name
    "! @parameter iv_max_rows | at most that many rows - 0: all, then a range is required
    "! @parameter et_vbak | the headers
    METHODS read_list
      IMPORTING
        it_vbeln     TYPE STANDARD TABLE OPTIONAL
        it_auart     TYPE STANDARD TABLE OPTIONAL
        it_vkorg     TYPE STANDARD TABLE OPTIONAL
        it_vtweg     TYPE STANDARD TABLE OPTIONAL
        it_kunnr     TYPE STANDARD TABLE OPTIONAL
        it_erdat     TYPE STANDARD TABLE OPTIONAL
        it_audat     TYPE STANDARD TABLE OPTIONAL
        it_selopt    TYPE zabaputil_cl_util_util_context=>ty_t_filter_multi OPTIONAL
        iv_max_rows  TYPE i DEFAULT 0
      EXPORTING
        et_vbak      TYPE ty_t_vbak
        ev_is_error  TYPE abap_bool
        et_bapiret   TYPE bapirettab.

    "! Reads sales order items (VBAP) by ranges - an empty range does not restrict its field
    "! @parameter it_selopt   | ranges for any other field of VBAP, by field name
    "! @parameter iv_max_rows | at most that many rows - 0: all, then a range is required
    "! @parameter et_vbap | the items
    METHODS read_items_list
      IMPORTING
        it_vbeln     TYPE STANDARD TABLE OPTIONAL
        it_posnr     TYPE STANDARD TABLE OPTIONAL
        it_matnr     TYPE STANDARD TABLE OPTIONAL
        it_werks     TYPE STANDARD TABLE OPTIONAL
        it_selopt    TYPE zabaputil_cl_util_util_context=>ty_t_filter_multi OPTIONAL
        iv_max_rows  TYPE i DEFAULT 0
      EXPORTING
        et_vbap      TYPE ty_t_vbap
        ev_is_error  TYPE abap_bool
        et_bapiret   TYPE bapirettab.

    "! Reads partners of sales documents - orders and deliveries (VBPA) by ranges - an empty range does not restrict its field
    "! @parameter it_selopt   | ranges for any other field of VBPA, by field name
    "! @parameter iv_max_rows | at most that many rows - 0: all, then a range is required
    "! @parameter et_vbpa | the partners
    METHODS read_partners_list
      IMPORTING
        it_vbeln     TYPE STANDARD TABLE OPTIONAL
        it_posnr     TYPE STANDARD TABLE OPTIONAL
        it_parvw     TYPE STANDARD TABLE OPTIONAL
        it_kunnr     TYPE STANDARD TABLE OPTIONAL
        it_selopt    TYPE zabaputil_cl_util_util_context=>ty_t_filter_multi OPTIONAL
        iv_max_rows  TYPE i DEFAULT 0
      EXPORTING
        et_vbpa      TYPE ty_t_vbpa
        ev_is_error  TYPE abap_bool
        et_bapiret   TYPE bapirettab.

    "! Reads business data of sales documents (VBKD) by ranges - an empty range does not restrict its field
    "! @parameter it_selopt   | ranges for any other field of VBKD, by field name
    "! @parameter iv_max_rows | at most that many rows - 0: all, then a range is required
    "! @parameter et_vbkd | the business data - item 000000 is the header
    METHODS read_business_list
      IMPORTING
        it_vbeln     TYPE STANDARD TABLE OPTIONAL
        it_posnr     TYPE STANDARD TABLE OPTIONAL
        it_selopt    TYPE zabaputil_cl_util_util_context=>ty_t_filter_multi OPTIONAL
        iv_max_rows  TYPE i DEFAULT 0
      EXPORTING
        et_vbkd      TYPE ty_t_vbkd
        ev_is_error  TYPE abap_bool
        et_bapiret   TYPE bapirettab.


    "! Assigns serial numbers to a sales order item (SERNR_ADD_TO_DOCUMENT with
    "! the serialization procedure SDAU) and hands them to the update
    "! (SERIAL_LISTE_POST_AU). The material and the serial number profile are
    "! those of the item.
    "! @parameter it_sernr | rows with fields named like those of GERNR
    METHODS add_serial_numbers
      IMPORTING
        iv_vbeln    TYPE clike
        iv_posnr    TYPE clike
        it_sernr    TYPE STANDARD TABLE
        iv_commit   TYPE abap_bool DEFAULT abap_false
      EXPORTING
        ev_is_error TYPE abap_bool
        et_bapiret  TYPE bapirettab.

    "! Reads the partners of sales documents - orders and deliveries (VBPA) - with the
    "! name of the customer (KNA1) or vendor (LFA1) they are; a personnel number has no name
    "! @parameter it_vbeln   | ranges of the document numbers - required
    "! @parameter it_parvw   | ranges of the partner functions (internal format) - empty: all
    "! @parameter iv_header  | abap_true: the partners of the header only (POSNR initial)
    "! @parameter et_partner | the partners with their names
    METHODS read_partners_with_names
      IMPORTING
        it_vbeln    TYPE STANDARD TABLE
        it_parvw    TYPE STANDARD TABLE OPTIONAL
        iv_header   TYPE abap_bool DEFAULT abap_false
      EXPORTING
        et_partner  TYPE ty_t_partner_name
        ev_is_error TYPE abap_bool
        et_bapiret  TYPE bapirettab.

ENDINTERFACE.
