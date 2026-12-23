INTERFACE zabaputil_if_bus_mm_po
  PUBLIC.

    TYPES:
      "! The header of a purchase order: fields of BAPIMEPOHEADER
      BEGIN OF ty_s_header,
        po_number  TYPE c LENGTH 10,
        comp_code  TYPE c LENGTH 4,
        doc_type   TYPE c LENGTH 4,
        delete_ind TYPE c LENGTH 1,
        status     TYPE c LENGTH 1,
        creat_date TYPE d,
        created_by TYPE c LENGTH 12,
        item_intvl TYPE n LENGTH 5,
        vendor     TYPE c LENGTH 10,
        langu      TYPE c LENGTH 1,
        pmnttrms   TYPE c LENGTH 4,
        purch_org  TYPE c LENGTH 4,
        pur_group  TYPE c LENGTH 3,
        currency   TYPE c LENGTH 5,
        exch_rate  TYPE p LENGTH 5 DECIMALS 5,
        ex_rate_fx TYPE c LENGTH 1,
        doc_date   TYPE d,
        vper_start TYPE d,
        vper_end   TYPE d,
        quotation  TYPE c LENGTH 10,
        quot_date  TYPE d,
        ref_1      TYPE c LENGTH 12,
        sales_pers TYPE c LENGTH 30,
        telephone  TYPE c LENGTH 16,
        suppl_vend TYPE c LENGTH 10,
        customer   TYPE c LENGTH 10,
        agreement  TYPE c LENGTH 10,
        suppl_plnt TYPE c LENGTH 4,
        incoterms1 TYPE c LENGTH 3,
        incoterms2 TYPE c LENGTH 28,
        collect_no TYPE c LENGTH 10,
        our_ref    TYPE c LENGTH 12,
        po_rel_ind TYPE c LENGTH 1,
        rel_status TYPE c LENGTH 8,
      END OF ty_s_header.

    TYPES:
      "! An item of a purchase order: fields of BAPIMEPOITEM
      BEGIN OF ty_s_item,
        po_item       TYPE n LENGTH 5,
        delete_ind    TYPE c LENGTH 1,
        short_text    TYPE c LENGTH 40,
        material      TYPE c LENGTH 40,
        material_long TYPE c LENGTH 40,
        plant         TYPE c LENGTH 4,
        stge_loc      TYPE c LENGTH 4,
        trackingno    TYPE c LENGTH 10,
        matl_group    TYPE c LENGTH 9,
        info_rec      TYPE c LENGTH 10,
        vend_mat      TYPE c LENGTH 35,
        quantity      TYPE p LENGTH 13 DECIMALS 3,
        po_unit       TYPE c LENGTH 3,
        orderpr_un    TYPE c LENGTH 3,
        conv_num1     TYPE p LENGTH 3 DECIMALS 0,
        conv_den1     TYPE p LENGTH 3 DECIMALS 0,
        net_price     TYPE p LENGTH 12 DECIMALS 4,
        price_unit    TYPE p LENGTH 3 DECIMALS 0,
        gr_pr_time    TYPE p LENGTH 2 DECIMALS 0,
        tax_code      TYPE c LENGTH 2,
        over_dlv_tol  TYPE p LENGTH 2 DECIMALS 1,
        unlimited_dlv TYPE c LENGTH 1,
        under_dlv_tol TYPE p LENGTH 2 DECIMALS 1,
        val_type      TYPE c LENGTH 10,
        no_more_gr    TYPE c LENGTH 1,
        final_inv     TYPE c LENGTH 1,
        item_cat      TYPE c LENGTH 1,
        acctasscat    TYPE c LENGTH 1,
        gr_ind        TYPE c LENGTH 1,
        gr_non_val    TYPE c LENGTH 1,
        ir_ind        TYPE c LENGTH 1,
        free_item     TYPE c LENGTH 1,
        gr_basediv    TYPE c LENGTH 1,
        ackn_reqd     TYPE c LENGTH 1,
        acknowl_no    TYPE c LENGTH 20,
        customer      TYPE c LENGTH 10,
        agreement     TYPE c LENGTH 10,
        agmt_item     TYPE n LENGTH 5,
        plan_del      TYPE p LENGTH 2 DECIMALS 0,
        conf_ctrl     TYPE c LENGTH 4,
        preq_no       TYPE c LENGTH 10,
        preq_item     TYPE n LENGTH 5,
        preq_name     TYPE c LENGTH 12,
        ret_item      TYPE c LENGTH 1,
        batch         TYPE c LENGTH 10,
        vendrbatch    TYPE c LENGTH 15,
      END OF ty_s_item.
    "! Items of a purchase order
    TYPES ty_t_item TYPE STANDARD TABLE OF ty_s_item WITH EMPTY KEY.

    TYPES:
      "! The header of a purchasing document: fields of EKKO
      BEGIN OF ty_s_ekko,
        ebeln    TYPE c LENGTH 10,
        bukrs    TYPE c LENGTH 4,
        bstyp    TYPE c LENGTH 1,
        bsart    TYPE c LENGTH 4,
        bsakz    TYPE c LENGTH 1,
        loekz    TYPE c LENGTH 1,
        statu    TYPE c LENGTH 1,
        aedat    TYPE d,
        ernam    TYPE c LENGTH 12,
        pincr    TYPE n LENGTH 5,
        lponr    TYPE n LENGTH 5,
        lifnr    TYPE c LENGTH 10,
        spras    TYPE c LENGTH 1,
        zterm    TYPE c LENGTH 4,
        ekorg    TYPE c LENGTH 4,
        ekgrp    TYPE c LENGTH 3,
        waers    TYPE c LENGTH 5,
        wkurs    TYPE p LENGTH 5 DECIMALS 5,
        kufix    TYPE c LENGTH 1,
        bedat    TYPE d,
        kdatb    TYPE d,
        kdate    TYPE d,
        angdt    TYPE d,
        bnddt    TYPE d,
        gwldt    TYPE d,
        ausnr    TYPE c LENGTH 10,
        angnr    TYPE c LENGTH 10,
        ihran    TYPE d,
        ihrez    TYPE c LENGTH 12,
        verkf    TYPE c LENGTH 30,
        telf1    TYPE c LENGTH 16,
        llief    TYPE c LENGTH 10,
        kunnr    TYPE c LENGTH 10,
        konnr    TYPE c LENGTH 10,
        reswk    TYPE c LENGTH 4,
        inco1    TYPE c LENGTH 3,
        inco2    TYPE c LENGTH 28,
        ktwrt    TYPE p LENGTH 8 DECIMALS 2,
        submi    TYPE c LENGTH 10,
        knumv    TYPE c LENGTH 10,
        unsez    TYPE c LENGTH 12,
        logsy    TYPE c LENGTH 10,
        frggr    TYPE c LENGTH 2,
        frgsx    TYPE c LENGTH 2,
        frgke    TYPE c LENGTH 1,
        frgzu    TYPE c LENGTH 8,
        frgrl    TYPE c LENGTH 1,
        adrnr    TYPE c LENGTH 10,
        procstat TYPE c LENGTH 2,
        rlwrt    TYPE p LENGTH 8 DECIMALS 2,
        memory   TYPE c LENGTH 1,
      END OF ty_s_ekko.
    "! Headers of purchasing documents
    TYPES ty_t_ekko TYPE STANDARD TABLE OF ty_s_ekko WITH EMPTY KEY.

    TYPES:
      "! An item of a purchasing document: fields of EKPO
      BEGIN OF ty_s_ekpo,
        ebeln TYPE c LENGTH 10,
        ebelp TYPE n LENGTH 5,
        loekz TYPE c LENGTH 1,
        statu TYPE c LENGTH 1,
        aedat TYPE d,
        txz01 TYPE c LENGTH 40,
        matnr TYPE c LENGTH 40,
        ematn TYPE c LENGTH 40,
        bukrs TYPE c LENGTH 4,
        werks TYPE c LENGTH 4,
        lgort TYPE c LENGTH 4,
        bednr TYPE c LENGTH 10,
        matkl TYPE c LENGTH 9,
        infnr TYPE c LENGTH 10,
        idnlf TYPE c LENGTH 35,
        ktmng TYPE p LENGTH 13 DECIMALS 3,
        menge TYPE p LENGTH 13 DECIMALS 3,
        meins TYPE c LENGTH 3,
        bprme TYPE c LENGTH 3,
        bpumz TYPE p LENGTH 3 DECIMALS 0,
        bpumn TYPE p LENGTH 3 DECIMALS 0,
        umrez TYPE p LENGTH 3 DECIMALS 0,
        umren TYPE p LENGTH 3 DECIMALS 0,
        netpr TYPE p LENGTH 13 DECIMALS 2,
        peinh TYPE p LENGTH 3 DECIMALS 0,
        netwr TYPE p LENGTH 13 DECIMALS 2,
        brtwr TYPE p LENGTH 13 DECIMALS 2,
        webaz TYPE p LENGTH 2 DECIMALS 0,
        mwskz TYPE c LENGTH 2,
        insmk TYPE c LENGTH 1,
        uebto TYPE p LENGTH 2 DECIMALS 1,
        uebtk TYPE c LENGTH 1,
        untto TYPE p LENGTH 2 DECIMALS 1,
        bwtar TYPE c LENGTH 10,
        elikz TYPE c LENGTH 1,
        erekz TYPE c LENGTH 1,
        pstyp TYPE c LENGTH 1,
        knttp TYPE c LENGTH 1,
        wepos TYPE c LENGTH 1,
        weunb TYPE c LENGTH 1,
        repos TYPE c LENGTH 1,
        webre TYPE c LENGTH 1,
        labnr TYPE c LENGTH 20,
        konnr TYPE c LENGTH 10,
        ktpnr TYPE n LENGTH 5,
        lmein TYPE c LENGTH 3,
        bstyp TYPE c LENGTH 1,
        kunnr TYPE c LENGTH 10,
        adrnr TYPE c LENGTH 10,
        plifz TYPE p LENGTH 2 DECIMALS 0,
        ntgew TYPE p LENGTH 13 DECIMALS 3,
        gewei TYPE c LENGTH 3,
        sobkz TYPE c LENGTH 1,
        ean11 TYPE c LENGTH 18,
        bstae TYPE c LENGTH 4,
        uebpo TYPE n LENGTH 5,
        emlif TYPE c LENGTH 10,
        lblkz TYPE c LENGTH 1,
        banfn TYPE c LENGTH 10,
        bnfpo TYPE n LENGTH 5,
        mtart TYPE c LENGTH 4,
        uptyp TYPE c LENGTH 1,
        retpo TYPE c LENGTH 1,
        mfrpn TYPE c LENGTH 40,
        mfrnr TYPE c LENGTH 10,
        afnam TYPE c LENGTH 12,
        reslo TYPE c LENGTH 4,
      END OF ty_s_ekpo.
    "! Items of purchasing documents
    TYPES ty_t_ekpo TYPE STANDARD TABLE OF ty_s_ekpo WITH EMPTY KEY.

    TYPES:
      "! A schedule line of a purchasing document: fields of EKET
      BEGIN OF ty_s_eket,
        ebeln TYPE c LENGTH 10,
        ebelp TYPE n LENGTH 5,
        etenr TYPE n LENGTH 4,
        eindt TYPE d,
        slfdt TYPE d,
        lpein TYPE c LENGTH 1,
        menge TYPE p LENGTH 13 DECIMALS 3,
        ameng TYPE p LENGTH 13 DECIMALS 3,
        wemng TYPE p LENGTH 13 DECIMALS 3,
        wamng TYPE p LENGTH 13 DECIMALS 3,
        uzeit TYPE t,
        banfn TYPE c LENGTH 10,
        bnfpo TYPE n LENGTH 5,
        estkz TYPE c LENGTH 1,
        bedat TYPE d,
        rsnum TYPE n LENGTH 10,
        fixkz TYPE c LENGTH 1,
        glmng TYPE p LENGTH 13 DECIMALS 3,
        dabmg TYPE p LENGTH 13 DECIMALS 3,
        charg TYPE c LENGTH 10,
        licha TYPE c LENGTH 15,
        verid TYPE c LENGTH 4,
        mng02 TYPE p LENGTH 13 DECIMALS 3,
        dat01 TYPE d,
        altdt TYPE d,
        mbdat TYPE d,
        mbuhr TYPE t,
        lddat TYPE d,
        lduhr TYPE t,
        tddat TYPE d,
        tduhr TYPE t,
        wadat TYPE d,
        wauhr TYPE t,
      END OF ty_s_eket.
    "! Schedule lines of purchasing documents
    TYPES ty_t_eket TYPE STANDARD TABLE OF ty_s_eket WITH EMPTY KEY.

    TYPES:
      "! A line of a header text of a purchase order: fields of BAPIMEPOTEXTHEADER
      BEGIN OF ty_s_text_header,
        po_number TYPE c LENGTH 10,
        text_id   TYPE c LENGTH 4,
        text_form TYPE c LENGTH 2,
        text_line TYPE c LENGTH 132,
      END OF ty_s_text_header.
    "! Lines of the header texts of a purchase order
    TYPES ty_t_text_header TYPE STANDARD TABLE OF ty_s_text_header WITH EMPTY KEY.

    TYPES:
      "! A line of an item text of a purchase order: fields of BAPIMEPOTEXT
      BEGIN OF ty_s_text_item,
        po_number TYPE c LENGTH 10,
        po_item   TYPE n LENGTH 5,
        text_id   TYPE c LENGTH 4,
        text_form TYPE c LENGTH 2,
        text_line TYPE c LENGTH 132,
      END OF ty_s_text_item.
    "! Lines of the item texts of a purchase order
    TYPES ty_t_text_item TYPE STANDARD TABLE OF ty_s_text_item WITH EMPTY KEY.

    TYPES:
      "! A row of the purchase order history: fields of EKBE
      BEGIN OF ty_s_ekbe,
        ebeln    TYPE c LENGTH 10,
        ebelp    TYPE n LENGTH 5,
        zekkn    TYPE n LENGTH 2,
        vgabe    TYPE c LENGTH 1,
        gjahr    TYPE n LENGTH 4,
        belnr    TYPE c LENGTH 10,
        buzei    TYPE n LENGTH 4,
        bewtp    TYPE c LENGTH 1,
        bwart    TYPE c LENGTH 3,
        budat    TYPE d,
        menge    TYPE p LENGTH 13 DECIMALS 3,
        bpmng    TYPE p LENGTH 13 DECIMALS 3,
        dmbtr    TYPE p LENGTH 13 DECIMALS 2,
        wrbtr    TYPE p LENGTH 13 DECIMALS 2,
        waers    TYPE c LENGTH 5,
        arewr    TYPE p LENGTH 13 DECIMALS 2,
        wesbs    TYPE p LENGTH 13 DECIMALS 3,
        bpwes    TYPE p LENGTH 13 DECIMALS 3,
        shkzg    TYPE c LENGTH 1,
        bwtar    TYPE c LENGTH 10,
        elikz    TYPE c LENGTH 1,
        xblnr    TYPE c LENGTH 16,
        lfgja    TYPE n LENGTH 4,
        lfbnr    TYPE c LENGTH 10,
        lfpos    TYPE n LENGTH 4,
        grund    TYPE n LENGTH 4,
        cpudt    TYPE d,
        cputm    TYPE t,
        reewr    TYPE p LENGTH 13 DECIMALS 2,
        refwr    TYPE p LENGTH 13 DECIMALS 2,
        matnr    TYPE c LENGTH 40,
        werks    TYPE c LENGTH 4,
        etens    TYPE n LENGTH 4,
        lsmng    TYPE p LENGTH 13 DECIMALS 3,
        lsmeh    TYPE c LENGTH 3,
        ematn    TYPE c LENGTH 40,
        hswae    TYPE c LENGTH 5,
        bamng    TYPE p LENGTH 13 DECIMALS 3,
        charg    TYPE c LENGTH 10,
        bldat    TYPE d,
        ernam    TYPE c LENGTH 12,
        vbeln_st TYPE c LENGTH 10,
        vbelp_st TYPE n LENGTH 6,
      END OF ty_s_ekbe.
    "! The purchase order history
    TYPES ty_t_ekbe TYPE STANDARD TABLE OF ty_s_ekbe WITH EMPTY KEY.

    "! Reads header and items of a purchase order (BAPI_PO_GETDETAIL1)
    "! @parameter es_header | the header
    "! @parameter et_item | the items
    METHODS read
      IMPORTING
        iv_ebeln    TYPE clike
      EXPORTING
        es_header   TYPE ty_s_header
        et_item     TYPE ty_t_item
        ev_is_error TYPE abap_bool
        et_bapiret  TYPE bapirettab.

    "! Changes a purchase order (BAPI_PO_CHANGE) - header, items and schedule lines with their
    "! X structures
    "! @parameter is_header | fields named like those of BAPIMEPOHEADER
    "! @parameter is_headerx | fields named like those of BAPIMEPOHEADERX
    "! @parameter it_item | rows with fields named like those of BAPIMEPOITEM
    "! @parameter it_itemx | rows with fields named like those of BAPIMEPOITEMX
    "! @parameter it_schedule | rows with fields named like those of BAPIMEPOSCHEDULE
    "! @parameter it_schedulex | rows with fields named like those of BAPIMEPOSCHEDULX
    METHODS change
      IMPORTING
        iv_ebeln     TYPE clike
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

    "! Sets (L) or removes the deletion indicator of a purchase order item
    METHODS set_deletion_flag
      IMPORTING
        iv_ebeln    TYPE clike
        iv_ebelp    TYPE clike
        iv_flag     TYPE abap_bool DEFAULT abap_true
        iv_commit   TYPE abap_bool DEFAULT abap_false
      EXPORTING
        ev_is_error TYPE abap_bool
        et_bapiret  TYPE bapirettab.

    "! Reads purchasing document headers (EKKO) by ranges - an empty range does not restrict its field
    "! @parameter it_selopt   | ranges for any other field of EKKO, by field name
    "! @parameter iv_max_rows | at most that many rows - 0: all, then a range is required
    "! @parameter et_ekko | the headers
    METHODS read_list
      IMPORTING
        it_ebeln     TYPE STANDARD TABLE OPTIONAL
        it_bsart     TYPE STANDARD TABLE OPTIONAL
        it_lifnr     TYPE STANDARD TABLE OPTIONAL
        it_ekorg     TYPE STANDARD TABLE OPTIONAL
        it_bedat     TYPE STANDARD TABLE OPTIONAL
        it_selopt    TYPE zabaputil_cl_util_util_context=>ty_t_filter_multi OPTIONAL
        iv_max_rows  TYPE i DEFAULT 0
      EXPORTING
        et_ekko      TYPE ty_t_ekko
        ev_is_error  TYPE abap_bool
        et_bapiret   TYPE bapirettab.

    "! Reads purchasing document items (EKPO) by ranges - an empty range does not restrict its field
    "! @parameter it_selopt   | ranges for any other field of EKPO, by field name
    "! @parameter iv_max_rows | at most that many rows - 0: all, then a range is required
    "! @parameter et_ekpo | the items
    METHODS read_items_list
      IMPORTING
        it_ebeln     TYPE STANDARD TABLE OPTIONAL
        it_ebelp     TYPE STANDARD TABLE OPTIONAL
        it_matnr     TYPE STANDARD TABLE OPTIONAL
        it_werks     TYPE STANDARD TABLE OPTIONAL
        it_lgort     TYPE STANDARD TABLE OPTIONAL
        it_selopt    TYPE zabaputil_cl_util_util_context=>ty_t_filter_multi OPTIONAL
        iv_max_rows  TYPE i DEFAULT 0
      EXPORTING
        et_ekpo      TYPE ty_t_ekpo
        ev_is_error  TYPE abap_bool
        et_bapiret   TYPE bapirettab.

    "! Reads schedule lines of purchasing documents (EKET) by ranges - an empty range does not restrict its field
    "! @parameter it_selopt   | ranges for any other field of EKET, by field name
    "! @parameter iv_max_rows | at most that many rows - 0: all, then a range is required
    "! @parameter et_eket | the schedule lines
    METHODS read_schedule_list
      IMPORTING
        it_ebeln     TYPE STANDARD TABLE OPTIONAL
        it_ebelp     TYPE STANDARD TABLE OPTIONAL
        it_selopt    TYPE zabaputil_cl_util_util_context=>ty_t_filter_multi OPTIONAL
        iv_max_rows  TYPE i DEFAULT 0
      EXPORTING
        et_eket      TYPE ty_t_eket
        ev_is_error  TYPE abap_bool
        et_bapiret   TYPE bapirettab.


    "! Reads the header and item texts of a purchase order (BAPI_PO_GETDETAIL1)
    "! @parameter et_header_text | one row per text line: TEXT_ID, TEXT_FORM, TEXT_LINE
    "! @parameter et_item_text   | one row per text line: PO_ITEM, TEXT_ID, TEXT_FORM, TEXT_LINE
    METHODS read_texts
      IMPORTING
        iv_ebeln       TYPE clike
      EXPORTING
        et_header_text TYPE ty_t_text_header
        et_item_text   TYPE ty_t_text_item
        ev_is_error    TYPE abap_bool
        et_bapiret     TYPE bapirettab.

    "! Changes header and item texts of a purchase order (BAPI_PO_CHANGE). The
    "! lines given for a text id replace the text of that id; texts of other
    "! ids stay as they are.
    "! @parameter it_header_text | rows with fields named like those of BAPIMEPOTEXTHEADER
    "! @parameter it_item_text | rows with fields named like those of BAPIMEPOTEXT
    METHODS change_texts
      IMPORTING
        iv_ebeln       TYPE clike
        it_header_text TYPE STANDARD TABLE OPTIONAL
        it_item_text   TYPE STANDARD TABLE OPTIONAL
        iv_commit      TYPE abap_bool DEFAULT abap_false
      EXPORTING
        ev_is_error    TYPE abap_bool
        et_bapiret     TYPE bapirettab.

    "! Reads the purchase order history - goods receipts and invoices of an item (EKBE) by ranges - an empty range does not restrict its field
    "! @parameter it_selopt   | ranges for any other field of EKBE, by field name
    "! @parameter iv_max_rows | at most that many rows - 0: all, then a range is required
    "! @parameter et_ekbe | the history rows
    METHODS read_history_list
      IMPORTING
        it_ebeln     TYPE STANDARD TABLE OPTIONAL
        it_ebelp     TYPE STANDARD TABLE OPTIONAL
        it_vgabe     TYPE STANDARD TABLE OPTIONAL
        it_bwart     TYPE STANDARD TABLE OPTIONAL
        it_budat     TYPE STANDARD TABLE OPTIONAL
        it_selopt    TYPE zabaputil_cl_util_util_context=>ty_t_filter_multi OPTIONAL
        iv_max_rows  TYPE i DEFAULT 0
      EXPORTING
        et_ekbe      TYPE ty_t_ekbe
        ev_is_error  TYPE abap_bool
        et_bapiret   TYPE bapirettab.
    "! Creates a purchase order (BAPI_PO_CREATE1)
    "! @parameter iv_testrun | abap_true: check only, nothing is posted
    "! @parameter is_header | fields named like those of BAPIMEPOHEADER
    "! @parameter is_headerx | fields named like those of BAPIMEPOHEADERX
    "! @parameter it_item | rows with fields named like those of BAPIMEPOITEM
    "! @parameter it_itemx | rows with fields named like those of BAPIMEPOITEMX
    "! @parameter it_schedule | rows with fields named like those of BAPIMEPOSCHEDULE
    "! @parameter it_schedulex | rows with fields named like those of BAPIMEPOSCHEDULX
    METHODS create
      IMPORTING
        is_header    TYPE any
        is_headerx   TYPE any
        it_item      TYPE STANDARD TABLE
        it_itemx     TYPE STANDARD TABLE
        it_schedule  TYPE STANDARD TABLE OPTIONAL
        it_schedulex TYPE STANDARD TABLE OPTIONAL
        iv_testrun   TYPE abap_bool DEFAULT abap_false
        iv_commit    TYPE abap_bool DEFAULT abap_false
      EXPORTING
        ev_ebeln     TYPE string
        ev_is_error  TYPE abap_bool
        et_bapiret   TYPE bapirettab.

ENDINTERFACE.
