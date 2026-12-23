INTERFACE zabaputil_if_bus_mm_bom
  PUBLIC.

    TYPES:
      "! The header of a BOM as the BOM API returns it, values in external format: fields of STKO_API02
      BEGIN OF ty_s_stko_api02,
        bom_no     TYPE c LENGTH 8,
        valid_from TYPE c LENGTH 10,
        chg_no     TYPE c LENGTH 12,
        delete_ind TYPE c LENGTH 1,
        base_quan  TYPE c LENGTH 17,
        base_unit  TYPE c LENGTH 3,
        bom_status TYPE c LENGTH 2,
        alt_text   TYPE c LENGTH 40,
        bom_text   TYPE c LENGTH 40,
        laboratory TYPE c LENGTH 3,
        auth_group TYPE c LENGTH 4,
        bom_group  TYPE c LENGTH 18,
        created_on TYPE c LENGTH 10,
        created_by TYPE c LENGTH 12,
        changed_on TYPE c LENGTH 10,
        changed_by TYPE c LENGTH 12,
      END OF ty_s_stko_api02.
    "! Headers of BOMs as the BOM API returns them
    TYPES ty_t_stko_api02 TYPE STANDARD TABLE OF ty_s_stko_api02 WITH EMPTY KEY.

    TYPES:
      "! An item of a BOM as the BOM API returns it, values in external format: fields of STPO_API02
      BEGIN OF ty_s_stpo_api02,
        item_categ TYPE c LENGTH 1,
        item_no    TYPE c LENGTH 4,
        component  TYPE c LENGTH 40,
        comp_qty   TYPE c LENGTH 18,
        comp_unit  TYPE c LENGTH 3,
        fixed_qty  TYPE c LENGTH 1,
        item_text1 TYPE c LENGTH 40,
        item_text2 TYPE c LENGTH 40,
        sortstring TYPE c LENGTH 10,
        rel_cost   TYPE c LENGTH 1,
        rel_engin  TYPE c LENGTH 1,
        rel_pmaint TYPE c LENGTH 1,
        rel_prod   TYPE c LENGTH 1,
        rel_sales  TYPE c LENGTH 1,
        spare_part TYPE c LENGTH 1,
        mat_provis TYPE c LENGTH 1,
        bulk_mat   TYPE c LENGTH 1,
        comp_scrap TYPE c LENGTH 6,
        op_scrap   TYPE c LENGTH 6,
        op_net_ind TYPE c LENGTH 1,
        issue_loc  TYPE c LENGTH 4,
        supplyarea TYPE c LENGTH 10,
        spproctype TYPE c LENGTH 2,
        co_product TYPE c LENGTH 1,
        rec_allowd TYPE c LENGTH 1,
        document   TYPE c LENGTH 25,
        doc_type   TYPE c LENGTH 3,
        doc_part   TYPE c LENGTH 3,
        doc_vers   TYPE c LENGTH 2,
        item_node  TYPE c LENGTH 8,
        item_count TYPE c LENGTH 8,
        bom_no     TYPE c LENGTH 8,
        valid_from TYPE c LENGTH 10,
        chg_no     TYPE c LENGTH 12,
      END OF ty_s_stpo_api02.
    "! Items of BOMs as the BOM API returns them
    TYPES ty_t_stpo_api02 TYPE STANDARD TABLE OF ty_s_stpo_api02 WITH EMPTY KEY.

    TYPES:
      "! The assignment of a material to a BOM: fields of MAST
      BEGIN OF ty_s_mast,
        matnr TYPE c LENGTH 40,
        werks TYPE c LENGTH 4,
        stlan TYPE c LENGTH 1,
        stlnr TYPE c LENGTH 8,
        stlal TYPE c LENGTH 2,
        losvn TYPE p LENGTH 13 DECIMALS 3,
        losbs TYPE p LENGTH 13 DECIMALS 3,
        andat TYPE d,
        annam TYPE c LENGTH 12,
        aedat TYPE d,
        aenam TYPE c LENGTH 12,
        cslty TYPE c LENGTH 1,
      END OF ty_s_mast.
    "! Assignments of materials to BOMs
    TYPES ty_t_mast TYPE STANDARD TABLE OF ty_s_mast WITH EMPTY KEY.

    TYPES:
      "! The header of a BOM: fields of STKO
      BEGIN OF ty_s_stko,
        stlty TYPE c LENGTH 1,
        stlnr TYPE c LENGTH 8,
        stlal TYPE c LENGTH 2,
        stkoz TYPE n LENGTH 8,
        datuv TYPE d,
        techv TYPE c LENGTH 12,
        aennr TYPE c LENGTH 12,
        lkenz TYPE c LENGTH 1,
        loekz TYPE c LENGTH 1,
        vgkzl TYPE n LENGTH 8,
        andat TYPE d,
        annam TYPE c LENGTH 12,
        aedat TYPE d,
        aenam TYPE c LENGTH 12,
        bmein TYPE c LENGTH 3,
        bmeng TYPE p LENGTH 13 DECIMALS 3,
        cadkz TYPE c LENGTH 1,
        labor TYPE c LENGTH 3,
        ltxsp TYPE c LENGTH 1,
        stktx TYPE c LENGTH 40,
        stlst TYPE n LENGTH 2,
        wrkan TYPE c LENGTH 4,
        dvdat TYPE d,
        dvnam TYPE c LENGTH 12,
      END OF ty_s_stko.
    "! Headers of BOMs
    TYPES ty_t_stko TYPE STANDARD TABLE OF ty_s_stko WITH EMPTY KEY.

    TYPES:
      "! An item of a BOM: fields of STPO
      BEGIN OF ty_s_stpo,
        stlty TYPE c LENGTH 1,
        stlnr TYPE c LENGTH 8,
        stlkn TYPE n LENGTH 8,
        stpoz TYPE n LENGTH 8,
        datuv TYPE d,
        techv TYPE c LENGTH 12,
        aennr TYPE c LENGTH 12,
        lkenz TYPE c LENGTH 1,
        vgknt TYPE n LENGTH 8,
        vgpzl TYPE n LENGTH 8,
        andat TYPE d,
        annam TYPE c LENGTH 12,
        aedat TYPE d,
        aenam TYPE c LENGTH 12,
        idnrk TYPE c LENGTH 40,
        pswrk TYPE c LENGTH 4,
        postp TYPE c LENGTH 1,
        posnr TYPE c LENGTH 4,
        sortf TYPE c LENGTH 10,
        meins TYPE c LENGTH 3,
        menge TYPE p LENGTH 13 DECIMALS 3,
        fmeng TYPE c LENGTH 1,
        ausch TYPE p LENGTH 3 DECIMALS 2,
        avoau TYPE p LENGTH 3 DECIMALS 2,
        netau TYPE c LENGTH 1,
        schgt TYPE c LENGTH 1,
        beikz TYPE c LENGTH 1,
        erskz TYPE c LENGTH 1,
        rvrel TYPE c LENGTH 1,
        sanfe TYPE c LENGTH 1,
        sanin TYPE c LENGTH 1,
        sanka TYPE c LENGTH 1,
        sanko TYPE c LENGTH 1,
        sanvs TYPE c LENGTH 1,
        stkkz TYPE c LENGTH 1,
        rekri TYPE c LENGTH 1,
        rekrs TYPE c LENGTH 1,
        potx1 TYPE c LENGTH 40,
        potx2 TYPE c LENGTH 40,
        lgort TYPE c LENGTH 4,
        prvbe TYPE c LENGTH 10,
        kzkup TYPE c LENGTH 1,
        alpgr TYPE c LENGTH 2,
        alprf TYPE n LENGTH 2,
        alpst TYPE c LENGTH 1,
        ewahr TYPE p LENGTH 2 DECIMALS 0,
        dokar TYPE c LENGTH 3,
        doknr TYPE c LENGTH 25,
        dokvr TYPE c LENGTH 2,
        doktl TYPE c LENGTH 3,
        matkl TYPE c LENGTH 9,
        ekgrp TYPE c LENGTH 3,
        lifnr TYPE c LENGTH 10,
        preis TYPE p LENGTH 13 DECIMALS 2,
        peinh TYPE p LENGTH 3 DECIMALS 0,
        waers TYPE c LENGTH 5,
      END OF ty_s_stpo.
    "! Items of BOMs
    TYPES ty_t_stpo TYPE STANDARD TABLE OF ty_s_stpo WITH EMPTY KEY.

    "! Reads a material BOM with its items as valid on a date (CSAP_MAT_BOM_READ)
    "! @parameter iv_werks | the plant - initial: the group BOM
    "! @parameter iv_stlan | the BOM usage
    "! @parameter iv_stlal | the alternative - initial: the first one
    "! @parameter iv_datuv | the date the BOM is read for
    "! @parameter et_stko  | the header (table T_STKO)
    "! @parameter et_stpo  | the items (table T_STPO)
    METHODS read
      IMPORTING
        iv_matnr    TYPE clike
        iv_werks    TYPE clike OPTIONAL
        iv_stlan    TYPE clike
        iv_stlal    TYPE clike OPTIONAL
        iv_datuv    TYPE d DEFAULT sy-datum
      EXPORTING
        et_stko     TYPE ty_t_stko_api02
        et_stpo     TYPE ty_t_stpo_api02
        ev_is_error TYPE abap_bool
        et_bapiret  TYPE bapirettab.

    "! Reads the assignment of materials to BOMs (MAST) by ranges - an empty range does not restrict its field
    "! @parameter it_selopt   | ranges for any other field of MAST, by field name
    "! @parameter iv_max_rows | at most that many rows - 0: all, then a range is required
    "! @parameter et_mast | the assignments
    METHODS read_links_list
      IMPORTING
        it_matnr    TYPE STANDARD TABLE OPTIONAL
        it_werks    TYPE STANDARD TABLE OPTIONAL
        it_stlan    TYPE STANDARD TABLE OPTIONAL
        it_stlnr    TYPE STANDARD TABLE OPTIONAL
        it_stlal    TYPE STANDARD TABLE OPTIONAL
        it_selopt   TYPE zabaputil_cl_util_util_context=>ty_t_filter_multi OPTIONAL
        iv_max_rows TYPE i DEFAULT 0
      EXPORTING
        et_mast     TYPE ty_t_mast
        ev_is_error TYPE abap_bool
        et_bapiret  TYPE bapirettab.


    "! Reads BOM headers (STKO) by ranges - an empty range does not restrict its field
    "! @parameter it_selopt   | ranges for any other field of STKO, by field name
    "! @parameter iv_max_rows | at most that many rows - 0: all, then a range is required
    "! @parameter et_stko | the headers
    METHODS read_headers_list
      IMPORTING
        it_stlty    TYPE STANDARD TABLE OPTIONAL
        it_stlnr    TYPE STANDARD TABLE OPTIONAL
        it_stlal    TYPE STANDARD TABLE OPTIONAL
        it_datuv    TYPE STANDARD TABLE OPTIONAL
        it_stlst    TYPE STANDARD TABLE OPTIONAL
        it_selopt   TYPE zabaputil_cl_util_util_context=>ty_t_filter_multi OPTIONAL
        iv_max_rows TYPE i DEFAULT 0
      EXPORTING
        et_stko     TYPE ty_t_stko
        ev_is_error TYPE abap_bool
        et_bapiret  TYPE bapirettab.


    "! Reads BOM items (STPO) by ranges - an empty range does not restrict its field
    "! @parameter it_selopt   | ranges for any other field of STPO, by field name
    "! @parameter iv_max_rows | at most that many rows - 0: all, then a range is required
    "! @parameter et_stpo | the items
    METHODS read_items_list
      IMPORTING
        it_stlty    TYPE STANDARD TABLE OPTIONAL
        it_stlnr    TYPE STANDARD TABLE OPTIONAL
        it_stlkn    TYPE STANDARD TABLE OPTIONAL
        it_idnrk    TYPE STANDARD TABLE OPTIONAL
        it_posnr    TYPE STANDARD TABLE OPTIONAL
        it_postp    TYPE STANDARD TABLE OPTIONAL
        it_selopt   TYPE zabaputil_cl_util_util_context=>ty_t_filter_multi OPTIONAL
        iv_max_rows TYPE i DEFAULT 0
      EXPORTING
        et_stpo     TYPE ty_t_stpo
        ev_is_error TYPE abap_bool
        et_bapiret  TYPE bapirettab.

ENDINTERFACE.
