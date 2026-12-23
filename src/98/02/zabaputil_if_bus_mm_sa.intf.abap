INTERFACE zabaputil_if_bus_mm_sa
  PUBLIC.

    TYPES:
      "! The header of a scheduling agreement: fields of BAPIMEOUTHEADER
      BEGIN OF ty_s_header,
        number     TYPE c LENGTH 10,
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
        suppl_plnt TYPE c LENGTH 4,
        incoterms1 TYPE c LENGTH 3,
        incoterms2 TYPE c LENGTH 28,
        our_ref    TYPE c LENGTH 12,
      END OF ty_s_header.

    TYPES:
      "! An item of a scheduling agreement: fields of BAPIMEOUTITEM
      BEGIN OF ty_s_item,
        item_no       TYPE n LENGTH 5,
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
        target_qty    TYPE p LENGTH 13 DECIMALS 3,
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
        gr_basediv    TYPE c LENGTH 1,
        ackn_reqd     TYPE c LENGTH 1,
        acknowl_no    TYPE c LENGTH 20,
        plan_del      TYPE p LENGTH 2 DECIMALS 0,
        conf_ctrl     TYPE c LENGTH 4,
      END OF ty_s_item.
    "! Items of a scheduling agreement
    TYPES ty_t_item TYPE STANDARD TABLE OF ty_s_item WITH EMPTY KEY.

    TYPES:
      "! A schedule line of a scheduling agreement: fields of BAPIMEOUTSCHEDULE
      BEGIN OF ty_s_schedule,
        item_no        TYPE n LENGTH 5,
        sched_line     TYPE n LENGTH 4,
        del_datcat_ext TYPE c LENGTH 1,
        delivery_date  TYPE c LENGTH 10,
        quantity       TYPE p LENGTH 13 DECIMALS 3,
        deliv_time     TYPE t,
        stat_date      TYPE d,
        preq_no        TYPE c LENGTH 10,
        preq_item      TYPE n LENGTH 5,
        po_date        TYPE d,
        batch          TYPE c LENGTH 10,
        vend_batch     TYPE c LENGTH 15,
        delete_ind     TYPE c LENGTH 1,
      END OF ty_s_schedule.
    "! Schedule lines of a scheduling agreement
    TYPES ty_t_schedule TYPE STANDARD TABLE OF ty_s_schedule WITH EMPTY KEY.

    "! Reads a scheduling agreement with its items and schedule lines (BAPI_SAG_GETDETAIL).
    "! Lists: the headers are purchasing documents of category L (zabaputil_if_bus_mm_po=>read_list
    "! with BSTYP in it_selopt), the items and schedule lines read_items_list and read_schedule_list there.
    "! @parameter es_header | the header
    "! @parameter et_item | the items
    "! @parameter et_schedule | the schedule lines
    METHODS read
      IMPORTING
        iv_ebeln    TYPE clike
      EXPORTING
        es_header   TYPE ty_s_header
        et_item     TYPE ty_t_item
        et_schedule TYPE ty_t_schedule
        ev_is_error TYPE abap_bool
        et_bapiret  TYPE bapirettab.
    "! Creates a scheduling agreement (BAPI_SAG_CREATE)
    "! @parameter iv_testrun | abap_true: check only, nothing is posted
    "! @parameter is_header | fields named like those of BAPIMEOUTHEADER
    "! @parameter is_headerx | fields named like those of BAPIMEOUTHEADERX
    "! @parameter it_item | rows with fields named like those of BAPIMEOUTITEM
    "! @parameter it_itemx | rows with fields named like those of BAPIMEOUTITEMX
    METHODS create
      IMPORTING
        is_header   TYPE any
        is_headerx  TYPE any
        it_item     TYPE STANDARD TABLE
        it_itemx    TYPE STANDARD TABLE
        iv_testrun  TYPE abap_bool DEFAULT abap_false
        iv_commit   TYPE abap_bool DEFAULT abap_false
      EXPORTING
        ev_ebeln    TYPE string
        ev_is_error TYPE abap_bool
        et_bapiret  TYPE bapirettab.
    "! Changes header and items of a scheduling agreement (BAPI_SAG_CHANGE)
    "! @parameter iv_testrun | abap_true: check only, nothing is posted
    "! @parameter is_header | fields named like those of BAPIMEOUTHEADER
    "! @parameter is_headerx | fields named like those of BAPIMEOUTHEADERX
    "! @parameter it_item | rows with fields named like those of BAPIMEOUTITEM
    "! @parameter it_itemx | rows with fields named like those of BAPIMEOUTITEMX
    METHODS change
      IMPORTING
        iv_ebeln    TYPE clike
        is_header   TYPE any OPTIONAL
        is_headerx  TYPE any OPTIONAL
        it_item     TYPE STANDARD TABLE OPTIONAL
        it_itemx    TYPE STANDARD TABLE OPTIONAL
        iv_testrun  TYPE abap_bool DEFAULT abap_false
        iv_commit   TYPE abap_bool DEFAULT abap_false
      EXPORTING
        ev_is_error TYPE abap_bool
        et_bapiret  TYPE bapirettab.
    "! Creates, changes and deletes the schedule lines of a scheduling agreement (BAPI_SCHEDULE_MAINTAIN)
    "! @parameter it_schedule | rows with fields named like those of BAPIMEOUTSCHEDULE
    "! @parameter it_schedulex | rows with fields named like those of BAPIMEOUTSCHEDULEX
    METHODS maintain_schedule
      IMPORTING
        iv_ebeln     TYPE clike
        it_schedule  TYPE STANDARD TABLE
        it_schedulex TYPE STANDARD TABLE
        iv_commit    TYPE abap_bool DEFAULT abap_false
      EXPORTING
        ev_is_error  TYPE abap_bool
        et_bapiret   TYPE bapirettab.

ENDINTERFACE.
