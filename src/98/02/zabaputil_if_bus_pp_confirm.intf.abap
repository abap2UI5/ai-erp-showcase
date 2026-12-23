INTERFACE zabaputil_if_bus_pp_confirm
  PUBLIC.

    TYPES:
      "! A time ticket - the confirmation of an operation: fields of BAPI_PP_TIMETICKET
      BEGIN OF ty_s_timeticket,
        conf_no                 TYPE n LENGTH 10,
        orderid                 TYPE c LENGTH 12,
        sequence                TYPE c LENGTH 6,
        operation               TYPE c LENGTH 4,
        sub_oper                TYPE c LENGTH 4,
        capa_category           TYPE c LENGTH 3,
        split                   TYPE i,
        fin_conf                TYPE c LENGTH 1,
        clear_res               TYPE c LENGTH 1,
        postg_date              TYPE d,
        dev_reason              TYPE c LENGTH 4,
        conf_text               TYPE c LENGTH 40,
        plant                   TYPE c LENGTH 4,
        work_cntr               TYPE c LENGTH 8,
        recordtype              TYPE c LENGTH 3,
        conf_quan_unit          TYPE c LENGTH 3,
        conf_quan_unit_iso      TYPE c LENGTH 3,
        yield                   TYPE p LENGTH 13 DECIMALS 3,
        scrap                   TYPE p LENGTH 13 DECIMALS 3,
        rework                  TYPE p LENGTH 13 DECIMALS 3,
        conf_acti_unit1         TYPE c LENGTH 3,
        conf_acti_unit1_iso     TYPE c LENGTH 3,
        conf_activity1          TYPE p LENGTH 13 DECIMALS 3,
        no_remn_acti1           TYPE c LENGTH 1,
        conf_acti_unit2         TYPE c LENGTH 3,
        conf_acti_unit2_iso     TYPE c LENGTH 3,
        conf_activity2          TYPE p LENGTH 13 DECIMALS 3,
        no_remn_acti2           TYPE c LENGTH 1,
        conf_acti_unit3         TYPE c LENGTH 3,
        conf_acti_unit3_iso     TYPE c LENGTH 3,
        conf_activity3          TYPE p LENGTH 13 DECIMALS 3,
        no_remn_acti3           TYPE c LENGTH 1,
        conf_acti_unit4         TYPE c LENGTH 3,
        conf_acti_unit4_iso     TYPE c LENGTH 3,
        conf_activity4          TYPE p LENGTH 13 DECIMALS 3,
        no_remn_acti4           TYPE c LENGTH 1,
        conf_acti_unit5         TYPE c LENGTH 3,
        conf_acti_unit5_iso     TYPE c LENGTH 3,
        conf_activity5          TYPE p LENGTH 13 DECIMALS 3,
        no_remn_acti5           TYPE c LENGTH 1,
        conf_acti_unit6         TYPE c LENGTH 3,
        conf_acti_unit6_iso     TYPE c LENGTH 3,
        conf_activity6          TYPE p LENGTH 13 DECIMALS 3,
        no_remn_acti6           TYPE c LENGTH 1,
        conf_bus_proc_unit1     TYPE c LENGTH 3,
        conf_bus_proc_unit1_iso TYPE c LENGTH 3,
        conf_bus_proc1          TYPE p LENGTH 13 DECIMALS 3,
        no_remn_bus_proc1       TYPE c LENGTH 1,
        exec_start_date         TYPE d,
        exec_start_time         TYPE t,
        setup_fin_date          TYPE d,
        setup_fin_time          TYPE t,
        proc_start_date         TYPE d,
        proc_start_time         TYPE t,
        proc_fin_date           TYPE d,
        proc_fin_time           TYPE t,
        teardown_start_date     TYPE d,
        teardown_start_time     TYPE t,
        exec_fin_date           TYPE d,
        exec_fin_time           TYPE t,
        fcst_fin_date           TYPE d,
        fcst_fin_time           TYPE t,
        std_unit1               TYPE c LENGTH 3,
        std_unit1_iso           TYPE c LENGTH 3,
        forcast_std_val1        TYPE p LENGTH 9 DECIMALS 3,
        std_unit2               TYPE c LENGTH 3,
        std_unit2_iso           TYPE c LENGTH 3,
        forcast_std_val2        TYPE p LENGTH 9 DECIMALS 3,
        std_unit3               TYPE c LENGTH 3,
        std_unit3_iso           TYPE c LENGTH 3,
        forcast_std_val3        TYPE p LENGTH 9 DECIMALS 3,
        std_unit4               TYPE c LENGTH 3,
        std_unit4_iso           TYPE c LENGTH 3,
        forcast_std_val4        TYPE p LENGTH 9 DECIMALS 3,
        std_unit5               TYPE c LENGTH 3,
        std_unit5_iso           TYPE c LENGTH 3,
        forcast_std_val5        TYPE p LENGTH 9 DECIMALS 3,
        std_unit6               TYPE c LENGTH 3,
        std_unit6_iso           TYPE c LENGTH 3,
        forcast_std_val6        TYPE p LENGTH 9 DECIMALS 3,
        forcast_bus_proc_unit1  TYPE c LENGTH 3,
        forc_bus_proc_unit1_iso TYPE c LENGTH 3,
        forcast_bus_proc_val1   TYPE p LENGTH 13 DECIMALS 3,
        pers_no                 TYPE n LENGTH 8,
        timeid_no               TYPE n LENGTH 8,
        wagetype                TYPE c LENGTH 4,
        suitability             TYPE c LENGTH 2,
        no_of_employee          TYPE p LENGTH 5 DECIMALS 2,
        wagegroup               TYPE c LENGTH 3,
        break_unit              TYPE c LENGTH 3,
        break_unit_iso          TYPE c LENGTH 3,
        break_time              TYPE p LENGTH 9 DECIMALS 3,
        ex_created_by           TYPE c LENGTH 12,
        ex_created_date         TYPE d,
        ex_created_time         TYPE t,
        target_acti1            TYPE c LENGTH 1,
        target_acti2            TYPE c LENGTH 1,
        target_acti3            TYPE c LENGTH 1,
        target_acti4            TYPE c LENGTH 1,
        target_acti5            TYPE c LENGTH 1,
        target_acti6            TYPE c LENGTH 1,
        target_bus_proc1        TYPE c LENGTH 1,
        ex_ident                TYPE c LENGTH 32,
        logdate                 TYPE d,
        logtime                 TYPE t,
        wip_batch               TYPE c LENGTH 10,
        vendrbatch              TYPE c LENGTH 15,
      END OF ty_s_timeticket.
    "! Time tickets
    TYPES ty_t_timeticket TYPE STANDARD TABLE OF ty_s_timeticket WITH EMPTY KEY.

    TYPES:
      "! A goods movement of a confirmation: fields of BAPI2017_GM_ITEM_CREATE
      BEGIN OF ty_s_goodsmovement,
        material                       TYPE c LENGTH 18,
        plant                          TYPE c LENGTH 4,
        stge_loc                       TYPE c LENGTH 4,
        batch                          TYPE c LENGTH 10,
        move_type                      TYPE c LENGTH 3,
        stck_type                      TYPE c LENGTH 1,
        spec_stock                     TYPE c LENGTH 1,
        vendor                         TYPE c LENGTH 10,
        customer                       TYPE c LENGTH 10,
        sales_ord                      TYPE c LENGTH 10,
        s_ord_item                     TYPE n LENGTH 6,
        sched_line                     TYPE n LENGTH 4,
        val_type                       TYPE c LENGTH 10,
        entry_qnt                      TYPE p LENGTH 13 DECIMALS 3,
        entry_uom                      TYPE c LENGTH 3,
        entry_uom_iso                  TYPE c LENGTH 3,
        po_pr_qnt                      TYPE p LENGTH 13 DECIMALS 3,
        orderpr_un                     TYPE c LENGTH 3,
        orderpr_un_iso                 TYPE c LENGTH 3,
        po_number                      TYPE c LENGTH 10,
        po_item                        TYPE n LENGTH 5,
        shipping                       TYPE c LENGTH 2,
        comp_ship                      TYPE c LENGTH 2,
        no_more_gr                     TYPE c LENGTH 1,
        item_text                      TYPE c LENGTH 50,
        gr_rcpt                        TYPE c LENGTH 12,
        unload_pt                      TYPE c LENGTH 25,
        costcenter                     TYPE c LENGTH 10,
        orderid                        TYPE c LENGTH 12,
        order_itno                     TYPE n LENGTH 4,
        calc_motive                    TYPE c LENGTH 2,
        asset_no                       TYPE c LENGTH 12,
        sub_number                     TYPE c LENGTH 4,
        reserv_no                      TYPE n LENGTH 10,
        res_item                       TYPE n LENGTH 4,
        res_type                       TYPE c LENGTH 1,
        withdrawn                      TYPE c LENGTH 1,
        move_mat                       TYPE c LENGTH 18,
        move_plant                     TYPE c LENGTH 4,
        move_stloc                     TYPE c LENGTH 4,
        move_batch                     TYPE c LENGTH 10,
        move_val_type                  TYPE c LENGTH 10,
        mvt_ind                        TYPE c LENGTH 1,
        move_reas                      TYPE n LENGTH 4,
        rl_est_key                     TYPE c LENGTH 8,
        ref_date                       TYPE d,
        cost_obj                       TYPE c LENGTH 12,
        profit_segm_no                 TYPE n LENGTH 10,
        profit_ctr                     TYPE c LENGTH 10,
        wbs_elem                       TYPE c LENGTH 24,
        network                        TYPE c LENGTH 12,
        activity                       TYPE c LENGTH 4,
        part_acct                      TYPE c LENGTH 10,
        amount_lc                      TYPE p LENGTH 12 DECIMALS 4,
        amount_sv                      TYPE p LENGTH 12 DECIMALS 4,
        ref_doc_yr                     TYPE n LENGTH 4,
        ref_doc                        TYPE c LENGTH 10,
        ref_doc_it                     TYPE n LENGTH 4,
        expirydate                     TYPE d,
        prod_date                      TYPE d,
        fund                           TYPE c LENGTH 10,
        funds_ctr                      TYPE c LENGTH 16,
        cmmt_item                      TYPE c LENGTH 14,
        val_sales_ord                  TYPE c LENGTH 10,
        val_s_ord_item                 TYPE n LENGTH 6,
        val_wbs_elem                   TYPE c LENGTH 24,
        gl_account                     TYPE c LENGTH 10,
        ind_propose_quanx              TYPE c LENGTH 1,
        xstob                          TYPE c LENGTH 1,
        ean_upc                        TYPE c LENGTH 18,
        deliv_numb_to_search           TYPE c LENGTH 10,
        deliv_item_to_search           TYPE n LENGTH 6,
        serialno_auto_numberassignment TYPE c LENGTH 1,
        vendrbatch                     TYPE c LENGTH 15,
        stge_type                      TYPE c LENGTH 3,
        stge_bin                       TYPE c LENGTH 10,
        su_pl_stck_1                   TYPE p LENGTH 3 DECIMALS 0,
        st_un_qtyy_1                   TYPE p LENGTH 13 DECIMALS 3,
        st_un_qtyy_1_iso               TYPE c LENGTH 3,
        unittype_1                     TYPE c LENGTH 3,
        su_pl_stck_2                   TYPE p LENGTH 3 DECIMALS 0,
        st_un_qtyy_2                   TYPE p LENGTH 13 DECIMALS 3,
        st_un_qtyy_2_iso               TYPE c LENGTH 3,
        unittype_2                     TYPE c LENGTH 3,
        stge_type_pc                   TYPE c LENGTH 3,
        stge_bin_pc                    TYPE c LENGTH 10,
        no_pst_chgnt                   TYPE c LENGTH 1,
        gr_number                      TYPE c LENGTH 10,
        stge_type_st                   TYPE c LENGTH 3,
        stge_bin_st                    TYPE c LENGTH 10,
        matdoc_tr_cancel               TYPE c LENGTH 10,
        matitem_tr_cancel              TYPE n LENGTH 4,
        matyear_tr_cancel              TYPE n LENGTH 4,
        no_transfer_req                TYPE c LENGTH 1,
        co_busproc                     TYPE c LENGTH 12,
        acttype                        TYPE c LENGTH 6,
        suppl_vend                     TYPE c LENGTH 10,
        material_external              TYPE c LENGTH 40,
        material_guid                  TYPE c LENGTH 32,
        material_version               TYPE c LENGTH 10,
        move_mat_external              TYPE c LENGTH 40,
        move_mat_guid                  TYPE c LENGTH 32,
        move_mat_version               TYPE c LENGTH 10,
        func_area                      TYPE c LENGTH 4,
        tr_part_ba                     TYPE c LENGTH 4,
        par_compco                     TYPE c LENGTH 6,
        deliv_numb                     TYPE c LENGTH 10,
        deliv_item                     TYPE n LENGTH 6,
        nb_slips                       TYPE n LENGTH 3,
        nb_slipsx                      TYPE c LENGTH 1,
        gr_rcptx                       TYPE c LENGTH 1,
        unload_ptx                     TYPE c LENGTH 1,
        spec_mvmt                      TYPE c LENGTH 1,
        grant_nbr                      TYPE c LENGTH 20,
        cmmt_item_long                 TYPE c LENGTH 24,
        func_area_long                 TYPE c LENGTH 16,
        line_id                        TYPE n LENGTH 6,
        parent_id                      TYPE n LENGTH 6,
        line_depth                     TYPE n LENGTH 2,
        quantity                       TYPE p LENGTH 13 DECIMALS 3,
        base_uom                       TYPE c LENGTH 3,
        longnum                        TYPE c LENGTH 40,
        budget_period                  TYPE c LENGTH 10,
        earmarked_number               TYPE c LENGTH 10,
        earmarked_item                 TYPE n LENGTH 3,
        stk_segment                    TYPE c LENGTH 16,
        move_segment                   TYPE c LENGTH 16,
        material_long                  TYPE c LENGTH 40,
        move_mat_long                  TYPE c LENGTH 40,
      END OF ty_s_goodsmovement.
    "! Goods movements of confirmations
    TYPES ty_t_goodsmovement TYPE STANDARD TABLE OF ty_s_goodsmovement WITH EMPTY KEY.

    TYPES:
      "! The link of a goods movement to its time ticket, by row index: fields of BAPI_LINK_CONF_GOODSMOV
      BEGIN OF ty_s_link,
        index_confirm   TYPE i,
        index_goodsmov  TYPE i,
        index_gm_depend TYPE i,
      END OF ty_s_link.
    "! Links of goods movements to time tickets
    TYPES ty_t_link TYPE STANDARD TABLE OF ty_s_link WITH EMPTY KEY.

    TYPES:
      "! The message of one time ticket with its confirmation number and counter: fields of BAPI_CORU_RETURN
      BEGIN OF ty_s_detail_return,
        type       TYPE c LENGTH 1,
        id         TYPE c LENGTH 20,
        number     TYPE n LENGTH 3,
        message    TYPE c LENGTH 220,
        log_no     TYPE c LENGTH 20,
        log_msg_no TYPE n LENGTH 6,
        message_v1 TYPE c LENGTH 50,
        message_v2 TYPE c LENGTH 50,
        message_v3 TYPE c LENGTH 50,
        message_v4 TYPE c LENGTH 50,
        parameter  TYPE c LENGTH 32,
        row        TYPE i,
        field      TYPE c LENGTH 30,
        system     TYPE c LENGTH 10,
        flg_locked TYPE c LENGTH 1,
        conf_no    TYPE n LENGTH 10,
        conf_cnt   TYPE n LENGTH 8,
      END OF ty_s_detail_return.
    "! Messages of time tickets
    TYPES ty_t_detail_return TYPE STANDARD TABLE OF ty_s_detail_return WITH EMPTY KEY.

    TYPES:
      "! An order confirmation: fields of AFRU
      BEGIN OF ty_s_afru,
        rueck    TYPE n LENGTH 10,
        rmzhl    TYPE n LENGTH 8,
        ersda    TYPE d,
        erzet    TYPE t,
        ernam    TYPE c LENGTH 12,
        laeda    TYPE d,
        aenam    TYPE c LENGTH 12,
        budat    TYPE d,
        arbid    TYPE n LENGTH 8,
        werks    TYPE c LENGTH 4,
        ltxa1    TYPE c LENGTH 40,
        ile01    TYPE c LENGTH 3,
        ism01    TYPE p LENGTH 13 DECIMALS 3,
        ile02    TYPE c LENGTH 3,
        ism02    TYPE p LENGTH 13 DECIMALS 3,
        ile03    TYPE c LENGTH 3,
        ism03    TYPE p LENGTH 13 DECIMALS 3,
        ile04    TYPE c LENGTH 3,
        ism04    TYPE p LENGTH 13 DECIMALS 3,
        ile05    TYPE c LENGTH 3,
        ism05    TYPE p LENGTH 13 DECIMALS 3,
        ile06    TYPE c LENGTH 3,
        ism06    TYPE p LENGTH 13 DECIMALS 3,
        gmnga    TYPE p LENGTH 13 DECIMALS 3,
        lmnga    TYPE p LENGTH 13 DECIMALS 3,
        xmnga    TYPE p LENGTH 13 DECIMALS 3,
        rmnga    TYPE p LENGTH 13 DECIMALS 3,
        gmein    TYPE c LENGTH 3,
        meinh    TYPE c LENGTH 3,
        grund    TYPE c LENGTH 4,
        pernr    TYPE n LENGTH 8,
        isdd     TYPE d,
        isdz     TYPE t,
        ierd     TYPE d,
        ierz     TYPE t,
        isbd     TYPE d,
        isbz     TYPE t,
        iebd     TYPE d,
        iebz     TYPE t,
        isad     TYPE d,
        isaz     TYPE t,
        iedd     TYPE d,
        iedz     TYPE t,
        pedd     TYPE d,
        pedz     TYPE t,
        wablnr   TYPE c LENGTH 10,
        weblnr   TYPE c LENGTH 10,
        myear    TYPE n LENGTH 4,
        aueru    TYPE c LENGTH 1,
        ausor    TYPE c LENGTH 1,
        aufpl    TYPE n LENGTH 10,
        aplzl    TYPE n LENGTH 8,
        aufnr    TYPE c LENGTH 12,
        aplfl    TYPE c LENGTH 6,
        vornr    TYPE c LENGTH 4,
        stokz    TYPE c LENGTH 1,
        stzhl    TYPE n LENGTH 8,
        smeng    TYPE p LENGTH 13 DECIMALS 3,
        satza    TYPE c LENGTH 3,
        orind    TYPE c LENGTH 1,
        kaptprog TYPE c LENGTH 4,
      END OF ty_s_afru.
    "! Order confirmations
    TYPES ty_t_afru TYPE STANDARD TABLE OF ty_s_afru WITH EMPTY KEY.

    TYPES:
      "! The text of a reason for variance: fields of TRUGT
      BEGIN OF ty_s_trugt,
        spras TYPE c LENGTH 1,
        werks TYPE c LENGTH 4,
        grund TYPE c LENGTH 4,
        grdtx TYPE c LENGTH 30,
      END OF ty_s_trugt.
    "! Texts of reasons for variances
    TYPES ty_t_trugt TYPE STANDARD TABLE OF ty_s_trugt WITH EMPTY KEY.

    "! Proposes time tickets for operations (BAPI_PRODORDCONF_GET_TT_PROP) -
    "! fill ORDERID, OPERATION and YIELD, get back the proposed values and goods movements
    "! @parameter it_timeticket | rows with fields named like those of BAPI_PP_TIMETICKET
    "! @parameter et_timeticket | the time tickets with the proposed values
    "! @parameter et_goodsmovement | the goods movements proposed for the time tickets
    "! @parameter et_link | which goods movement belongs to which time ticket
    METHODS read_proposal
      IMPORTING
        it_timeticket    TYPE STANDARD TABLE
      EXPORTING
        et_timeticket    TYPE ty_t_timeticket
        et_goodsmovement TYPE ty_t_goodsmovement
        et_link          TYPE ty_t_link
        ev_is_error      TYPE abap_bool
        et_bapiret       TYPE bapirettab.

    "! Posts time ticket confirmations with their goods movements (BAPI_PRODORDCONF_CREATE_TT)
    "! @parameter et_detail_return | the BAPI's DETAIL_RETURN, one row per time ticket:
    "!                               the confirmation number and counter of each posted
    "!                               ticket (the input of cancel( )) next to its message
    "! @parameter it_timeticket | rows with fields named like those of BAPI_PP_TIMETICKET
    "! @parameter it_goodsmovement | rows with fields named like those of BAPI2017_GM_ITEM_CREATE
    "! @parameter it_link | rows with fields named like those of BAPI_LINK_CONF_GOODSMOV
    METHODS create
      IMPORTING
        it_timeticket    TYPE STANDARD TABLE
        it_goodsmovement TYPE STANDARD TABLE OPTIONAL
        it_link          TYPE STANDARD TABLE OPTIONAL
        iv_commit        TYPE abap_bool DEFAULT abap_false
      EXPORTING
        et_detail_return TYPE ty_t_detail_return
        ev_is_error      TYPE abap_bool
        et_bapiret       TYPE bapirettab.

    "! Cancels a confirmation (BAPI_PRODORDCONF_CANCEL)
    METHODS cancel
      IMPORTING
        iv_rueck    TYPE clike
        iv_rmzhl    TYPE clike
        iv_budat    TYPE d DEFAULT sy-datum
        iv_commit   TYPE abap_bool DEFAULT abap_false
      EXPORTING
        ev_is_error TYPE abap_bool
        et_bapiret  TYPE bapirettab.

    "! Reads order confirmations (AFRU) by ranges - an empty range does not restrict its field
    "! @parameter it_selopt   | ranges for any other field of AFRU, by field name
    "! @parameter iv_max_rows | at most that many rows - 0: all, then a range is required
    "! @parameter et_afru | the confirmations
    METHODS read_list
      IMPORTING
        it_rueck     TYPE STANDARD TABLE OPTIONAL
        it_rmzhl     TYPE STANDARD TABLE OPTIONAL
        it_aufnr     TYPE STANDARD TABLE OPTIONAL
        it_budat     TYPE STANDARD TABLE OPTIONAL
        it_selopt    TYPE zabaputil_cl_util_util_context=>ty_t_filter_multi OPTIONAL
        iv_max_rows  TYPE i DEFAULT 0
      EXPORTING
        et_afru      TYPE ty_t_afru
        ev_is_error  TYPE abap_bool
        et_bapiret   TYPE bapirettab.

    "! Reads the reasons for variances of confirmations with their texts (TRUGT) by
    "! ranges - an empty range does not restrict its field; a reason is entered per plant
    "! @parameter it_selopt   | ranges for any other field of TRUGT, by field name
    "! @parameter iv_max_rows | at most that many rows - 0: all
    "! @parameter et_trugt | the reasons with their texts
    METHODS read_reasons_list
      IMPORTING
        it_werks     TYPE STANDARD TABLE OPTIONAL
        it_grund     TYPE STANDARD TABLE OPTIONAL
        it_spras     TYPE STANDARD TABLE OPTIONAL
        it_selopt    TYPE zabaputil_cl_util_util_context=>ty_t_filter_multi OPTIONAL
        iv_max_rows  TYPE i DEFAULT 0
      EXPORTING
        et_trugt     TYPE ty_t_trugt
        ev_is_error  TYPE abap_bool
        et_bapiret   TYPE bapirettab.

ENDINTERFACE.
