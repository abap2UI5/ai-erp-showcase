INTERFACE zabaputil_if_bus_co_order
  PUBLIC.

    TYPES:
      "! The master data of an internal order: fields of BAPI2075_2
      BEGIN OF ty_s_master_data,
        order             TYPE c LENGTH 12,
        order_type        TYPE c LENGTH 4,
        order_name        TYPE c LENGTH 40,
        co_area           TYPE c LENGTH 4,
        comp_code         TYPE c LENGTH 4,
        bus_area          TYPE c LENGTH 4,
        plant             TYPE c LENGTH 4,
        profit_ctr        TYPE c LENGTH 10,
        respcctr          TYPE c LENGTH 10,
        wbs_elem          TYPE c LENGTH 24,
        request_cctr      TYPE c LENGTH 10,
        requ_comp_code    TYPE c LENGTH 4,
        sales_ord         TYPE c LENGTH 10,
        s_ord_item        TYPE n LENGTH 6,
        taxjurcode        TYPE c LENGTH 15,
        cctr_posted       TYPE c LENGTH 10,
        currency          TYPE c LENGTH 5,
        cstg_sheet        TYPE c LENGTH 6,
        overhead_key      TYPE c LENGTH 6,
        res_anal_key      TYPE c LENGTH 6,
        interest_prof     TYPE c LENGTH 7,
        applicant         TYPE c LENGTH 20,
        applicant_phone   TYPE c LENGTH 20,
        person_resp       TYPE c LENGTH 20,
        person_resp_phone TYPE c LENGTH 20,
        estimated_costs   TYPE p LENGTH 12 DECIMALS 4,
        application_date  TYPE d,
        department        TYPE c LENGTH 15,
        date_work_begins  TYPE d,
        date_work_ends    TYPE d,
        work_permit       TYPE c LENGTH 1,
        external_order    TYPE c LENGTH 20,
        pln_release       TYPE d,
        pln_completion    TYPE d,
        pln_close         TYPE d,
        func_area         TYPE c LENGTH 4,
        func_area_long    TYPE c LENGTH 16,
        in_charge_user    TYPE c LENGTH 12,
        objectclass       TYPE c LENGTH 2,
        statistical       TYPE c LENGTH 1,
        date_release      TYPE d,
        date_completion   TYPE d,
        date_close        TYPE d,
        entered_by        TYPE c LENGTH 12,
        enter_date        TYPE d,
        changed_by        TYPE c LENGTH 12,
        change_date       TYPE d,
        location          TYPE c LENGTH 10,
        location_plant    TYPE c LENGTH 4,
      END OF ty_s_master_data.
    "! Master data of internal orders
    TYPES ty_t_master_data TYPE STANDARD TABLE OF ty_s_master_data WITH EMPTY KEY.

    TYPES:
      "! A system status of an internal order: fields of BAPI2075_3
      BEGIN OF ty_s_system_status,
        sys_status TYPE c LENGTH 5,
        sy_st_text TYPE c LENGTH 4,
        sy_st_dscr TYPE c LENGTH 30,
      END OF ty_s_system_status.
    "! System statuses of an internal order
    TYPES ty_t_system_status TYPE STANDARD TABLE OF ty_s_system_status WITH EMPTY KEY.

    TYPES:
      "! A user status of an internal order: fields of BAPI2075_4
      BEGIN OF ty_s_user_status,
        usr_status TYPE c LENGTH 5,
        us_st_text TYPE c LENGTH 4,
        us_st_dscr TYPE c LENGTH 30,
        us_st_numb TYPE n LENGTH 2,
      END OF ty_s_user_status.
    "! User statuses of an internal order
    TYPES ty_t_user_status TYPE STANDARD TABLE OF ty_s_user_status WITH EMPTY KEY.

    TYPES:
      "! The header of an order: fields of AUFK
      BEGIN OF ty_s_aufk,
        aufnr     TYPE c LENGTH 12,
        auart     TYPE c LENGTH 4,
        autyp     TYPE n LENGTH 2,
        refnr     TYPE c LENGTH 12,
        ernam     TYPE c LENGTH 12,
        erdat     TYPE d,
        aenam     TYPE c LENGTH 12,
        aedat     TYPE d,
        ktext     TYPE c LENGTH 40,
        ltext     TYPE c LENGTH 1,
        bukrs     TYPE c LENGTH 4,
        werks     TYPE c LENGTH 4,
        gsber     TYPE c LENGTH 4,
        kokrs     TYPE c LENGTH 4,
        kostv     TYPE c LENGTH 10,
        stort     TYPE c LENGTH 10,
        sowrk     TYPE c LENGTH 4,
        astkz     TYPE c LENGTH 1,
        waers     TYPE c LENGTH 5,
        astnr     TYPE n LENGTH 2,
        stdat     TYPE d,
        estnr     TYPE n LENGTH 2,
        phas0     TYPE c LENGTH 1,
        phas1     TYPE c LENGTH 1,
        phas2     TYPE c LENGTH 1,
        phas3     TYPE c LENGTH 1,
        pdat1     TYPE d,
        pdat2     TYPE d,
        pdat3     TYPE d,
        idat1     TYPE d,
        idat2     TYPE d,
        idat3     TYPE d,
        objnr     TYPE c LENGTH 22,
        prctr     TYPE c LENGTH 10,
        pspel     TYPE n LENGTH 8,
        kostl     TYPE c LENGTH 10,
        loekz     TYPE c LENGTH 1,
        zschl     TYPE c LENGTH 6,
        func_area TYPE c LENGTH 16,
        scope     TYPE c LENGTH 2,
        vaplz     TYPE c LENGTH 8,
        wawrk     TYPE c LENGTH 4,
        kdauf     TYPE c LENGTH 10,
        kdpos     TYPE n LENGTH 6,
      END OF ty_s_aufk.
    "! Headers of orders
    TYPES ty_t_aufk TYPE STANDARD TABLE OF ty_s_aufk WITH EMPTY KEY.

    TYPES:
      "! The budget of an order: fields of BPGE, the overall values (WRTTP 41 budget)
      BEGIN OF ty_s_bpge,
        objnr TYPE c LENGTH 22,
        wrttp TYPE c LENGTH 2,
        versn TYPE c LENGTH 3,
        vorga TYPE c LENGTH 4,
        twaer TYPE c LENGTH 5,
        wtges TYPE p LENGTH 15 DECIMALS 2,
      END OF ty_s_bpge.
    "! Budgets of orders
    TYPES ty_t_bpge TYPE STANDARD TABLE OF ty_s_bpge WITH EMPTY KEY.

    TYPES:
      "! A line item of costs on an order: fields of COEP with the posting date of COBK - the
      "! actual (WRTTP 04) and plan (WRTTP 01) of COEP, the commitments (WRTTP 22) of COOI
      BEGIN OF ty_s_coep,
        kokrs  TYPE c LENGTH 4,
        belnr  TYPE c LENGTH 10,
        buzei  TYPE n LENGTH 3,
        objnr  TYPE c LENGTH 22,
        gjahr  TYPE n LENGTH 4,
        perio  TYPE n LENGTH 3,
        budat  TYPE d,
        wrttp  TYPE c LENGTH 2,
        versn  TYPE c LENGTH 3,
        kstar  TYPE c LENGTH 10,
        wkgbtr TYPE p LENGTH 15 DECIMALS 2,
        twaer  TYPE c LENGTH 5,
        parob  TYPE c LENGTH 22,
        sgtxt  TYPE c LENGTH 50,
      END OF ty_s_coep.
    "! Line items of costs
    TYPES ty_t_coep TYPE STANDARD TABLE OF ty_s_coep WITH EMPTY KEY.

    "! Creates an internal order (BAPI_INTERNALORDER_CREATE)
    "! @parameter is_master_data | ORDER_TYPE, ORDER_NAME, CO_AREA, COMP_CODE, RESPCCTR, ... - ORDER only with external numbering
    "!                             (fields named like those of BAPI2075_7)
    "! @parameter iv_testrun     | abap_true: checks only, nothing is created
    "! @parameter ev_aufnr       | the number of the order
    "! @parameter es_master_data | the order as created
    METHODS create
      IMPORTING
        is_master_data TYPE any
        iv_testrun     TYPE abap_bool DEFAULT abap_false
        iv_commit      TYPE abap_bool DEFAULT abap_false
      EXPORTING
        ev_aufnr       TYPE string
        es_master_data TYPE ty_s_master_data
        ev_is_error    TYPE abap_bool
        et_bapiret     TYPE bapirettab.

    "! Reads an internal order with its status (BAPI_INTERNALORDER_GETDETAIL)
    "! @parameter iv_spras | the language of the status texts
    "! @parameter es_master_data | the master data
    "! @parameter et_system_status | the active system statuses with their texts
    "! @parameter et_user_status | the active user statuses with their texts
    METHODS read
      IMPORTING
        iv_aufnr         TYPE clike
        iv_spras         TYPE clike DEFAULT sy-langu
      EXPORTING
        es_master_data   TYPE ty_s_master_data
        et_system_status TYPE ty_t_system_status
        et_user_status   TYPE ty_t_user_status
        ev_is_error      TYPE abap_bool
        et_bapiret       TYPE bapirettab.

    "! Reads order headers - AUTYP 01 is an internal order (AUFK) by ranges - an empty range does not restrict its field
    "! @parameter it_selopt   | ranges for any other field of AUFK, by field name
    "! @parameter iv_max_rows | at most that many rows - 0: all, then a range is required
    "! @parameter et_aufk | the headers
    METHODS read_list
      IMPORTING
        it_aufnr     TYPE STANDARD TABLE OPTIONAL
        it_auart     TYPE STANDARD TABLE OPTIONAL
        it_autyp     TYPE STANDARD TABLE OPTIONAL
        it_bukrs     TYPE STANDARD TABLE OPTIONAL
        it_kokrs     TYPE STANDARD TABLE OPTIONAL
        it_erdat     TYPE STANDARD TABLE OPTIONAL
        it_selopt    TYPE zabaputil_cl_util_util_context=>ty_t_filter_multi OPTIONAL
        iv_max_rows  TYPE i DEFAULT 0
      EXPORTING
        et_aufk      TYPE ty_t_aufk
        ev_is_error  TYPE abap_bool
        et_bapiret   TYPE bapirettab.

    "! Reads the budget of orders (BPGE, overall budget - as transaction KO23 shows it)
    "! @parameter it_aufnr | the order numbers, a range
    "! @parameter et_bpge  | the overall budget per order (object number OR + order number)
    METHODS read_budget
      IMPORTING
        it_aufnr    TYPE STANDARD TABLE
      EXPORTING
        et_bpge     TYPE ty_t_bpge
        ev_is_error TYPE abap_bool
        et_bapiret  TYPE bapirettab.

    "! Reads the line items of costs of orders (COEP and COOI, as transaction KOB1 and KOB2 show
    "! them) - an empty range does not restrict its field
    "! @parameter it_aufnr | the order numbers, a range
    "! @parameter it_wrttp | range of the value types: 04 actual, 01 plan, 22 commitment
    "! @parameter it_budat | range of the posting dates
    "! @parameter et_coep  | the line items, by posting date
    METHODS read_costs
      IMPORTING
        it_aufnr    TYPE STANDARD TABLE
        it_wrttp    TYPE STANDARD TABLE OPTIONAL
        it_budat    TYPE STANDARD TABLE OPTIONAL
      EXPORTING
        et_coep     TYPE ty_t_coep
        ev_is_error TYPE abap_bool
        et_bapiret  TYPE bapirettab.

ENDINTERFACE.
