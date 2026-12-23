INTERFACE zabaputil_if_bus_pp_order
  PUBLIC.

    TYPES:
      "! The header of a production order: fields of BAPI_ORDER_HEADER1
      BEGIN OF ty_s_header,
        order_number           TYPE c LENGTH 12,
        production_plant       TYPE c LENGTH 4,
        mrp_controller         TYPE c LENGTH 3,
        production_scheduler   TYPE c LENGTH 3,
        material               TYPE c LENGTH 18,
        expl_date              TYPE d,
        routing_no             TYPE n LENGTH 10,
        reservation_number     TYPE n LENGTH 10,
        sched_release_date     TYPE d,
        actual_release_date    TYPE d,
        finish_date            TYPE d,
        start_date             TYPE d,
        production_finish_date TYPE d,
        production_start_date  TYPE d,
        actual_start_date      TYPE d,
        actual_finish_date     TYPE d,
        scrap                  TYPE p LENGTH 13 DECIMALS 3,
        target_quantity        TYPE p LENGTH 13 DECIMALS 3,
        unit                   TYPE c LENGTH 3,
        unit_iso               TYPE c LENGTH 3,
        priority               TYPE c LENGTH 1,
        order_type             TYPE c LENGTH 4,
        entered_by             TYPE c LENGTH 12,
        enter_date             TYPE d,
        deletion_flag          TYPE c LENGTH 1,
        wbs_element            TYPE n LENGTH 8,
        conf_no                TYPE n LENGTH 10,
        conf_cnt               TYPE n LENGTH 8,
        int_obj_no             TYPE n LENGTH 18,
        sched_fin_time         TYPE t,
        sched_start_time       TYPE t,
        collective_order       TYPE c LENGTH 1,
        order_seq_no           TYPE n LENGTH 14,
        finish_time            TYPE t,
        start_time             TYPE t,
        actual_start_time      TYPE t,
        leading_order          TYPE c LENGTH 12,
        sales_order            TYPE c LENGTH 10,
        sales_order_item       TYPE n LENGTH 6,
        prod_sched_profile     TYPE c LENGTH 6,
        material_text          TYPE c LENGTH 40,
        system_status          TYPE c LENGTH 40,
        confirmed_quantity     TYPE p LENGTH 13 DECIMALS 3,
        plan_plant             TYPE c LENGTH 4,
        batch                  TYPE c LENGTH 10,
        material_external      TYPE c LENGTH 40,
        material_guid          TYPE c LENGTH 32,
        material_version       TYPE c LENGTH 10,
        date_of_expiry         TYPE d,
        date_of_manufacture    TYPE d,
        material_long          TYPE c LENGTH 40,
      END OF ty_s_header.

    TYPES:
      "! An item of a production order: fields of BAPI_ORDER_ITEM
      BEGIN OF ty_s_position,
        order_number           TYPE c LENGTH 12,
        order_item_number      TYPE n LENGTH 4,
        sales_order            TYPE c LENGTH 10,
        sales_order_item       TYPE n LENGTH 6,
        scrap                  TYPE p LENGTH 13 DECIMALS 3,
        quantity               TYPE p LENGTH 13 DECIMALS 3,
        delivered_quantity     TYPE p LENGTH 13 DECIMALS 3,
        base_unit              TYPE c LENGTH 3,
        base_unit_iso          TYPE c LENGTH 3,
        material               TYPE c LENGTH 18,
        actual_delivery_date   TYPE d,
        planned_delivery_date  TYPE d,
        plan_plant             TYPE c LENGTH 4,
        storage_location       TYPE c LENGTH 4,
        delivery_compl         TYPE c LENGTH 1,
        production_version     TYPE c LENGTH 4,
        prod_plant             TYPE c LENGTH 4,
        order_type             TYPE c LENGTH 4,
        finish_date            TYPE d,
        production_finish_date TYPE d,
        batch                  TYPE c LENGTH 10,
        deletion_flag          TYPE c LENGTH 1,
        mrp_area               TYPE c LENGTH 10,
        material_text          TYPE c LENGTH 40,
        material_external      TYPE c LENGTH 40,
        material_guid          TYPE c LENGTH 32,
        material_version       TYPE c LENGTH 10,
        material_long          TYPE c LENGTH 40,
      END OF ty_s_position.
    "! Items of a production order
    TYPES ty_t_position TYPE STANDARD TABLE OF ty_s_position WITH EMPTY KEY.

    TYPES:
      "! A component of a production order: fields of BAPI_ORDER_COMPONENT
      BEGIN OF ty_s_component,
        reservation_number   TYPE n LENGTH 10,
        reservation_item     TYPE n LENGTH 4,
        reservation_type     TYPE c LENGTH 1,
        deletion_indicator   TYPE c LENGTH 1,
        material             TYPE c LENGTH 18,
        prod_plant           TYPE c LENGTH 4,
        storage_location     TYPE c LENGTH 4,
        supply_area          TYPE c LENGTH 10,
        batch                TYPE c LENGTH 10,
        special_stock        TYPE c LENGTH 1,
        req_date             TYPE d,
        req_quan             TYPE p LENGTH 13 DECIMALS 3,
        base_uom             TYPE c LENGTH 3,
        base_uom_iso         TYPE c LENGTH 3,
        withdrawn_quantity   TYPE p LENGTH 13 DECIMALS 3,
        entry_quantity       TYPE p LENGTH 13 DECIMALS 3,
        entry_uom            TYPE c LENGTH 3,
        entry_uom_iso        TYPE c LENGTH 3,
        order_number         TYPE c LENGTH 12,
        movement_type        TYPE c LENGTH 3,
        item_category        TYPE c LENGTH 1,
        item_number          TYPE c LENGTH 4,
        sequence             TYPE c LENGTH 6,
        operation            TYPE c LENGTH 4,
        backflush            TYPE c LENGTH 1,
        valuation_spec_stock TYPE c LENGTH 1,
        system_status        TYPE c LENGTH 40,
        material_description TYPE c LENGTH 40,
        commited_quantity    TYPE p LENGTH 13 DECIMALS 3,
        shortage             TYPE p LENGTH 13 DECIMALS 3,
        purchase_req_no      TYPE c LENGTH 10,
        purchase_req_item    TYPE n LENGTH 5,
        material_external    TYPE c LENGTH 40,
        material_guid        TYPE c LENGTH 32,
        material_version     TYPE c LENGTH 10,
        material_long        TYPE c LENGTH 40,
      END OF ty_s_component.
    "! Components of a production order
    TYPES ty_t_component TYPE STANDARD TABLE OF ty_s_component WITH EMPTY KEY.

    TYPES:
      "! An operation of a production order: fields of BAPI_ORDER_OPERATION1
      BEGIN OF ty_s_operation,
        routing_no                  TYPE n LENGTH 10,
        counter                     TYPE n LENGTH 8,
        sequence_no                 TYPE c LENGTH 6,
        conf_no                     TYPE n LENGTH 10,
        conf_cnt                    TYPE n LENGTH 8,
        purchase_req_no             TYPE c LENGTH 10,
        purchase_req_item           TYPE n LENGTH 5,
        group_counter               TYPE c LENGTH 2,
        task_list_type              TYPE c LENGTH 1,
        task_list_group             TYPE c LENGTH 8,
        operation_number            TYPE c LENGTH 4,
        opr_cntrl_key               TYPE c LENGTH 4,
        prod_plant                  TYPE c LENGTH 4,
        description                 TYPE c LENGTH 40,
        description2                TYPE c LENGTH 40,
        standard_value_key          TYPE c LENGTH 4,
        activity_type_1             TYPE c LENGTH 6,
        activity_type_2             TYPE c LENGTH 6,
        activity_type_3             TYPE c LENGTH 6,
        activity_type_4             TYPE c LENGTH 6,
        activity_type_5             TYPE c LENGTH 6,
        activity_type_6             TYPE c LENGTH 6,
        unit                        TYPE c LENGTH 3,
        unit_iso                    TYPE c LENGTH 3,
        operation_measure_unit      TYPE c LENGTH 3,
        quantity                    TYPE p LENGTH 13 DECIMALS 3,
        scrap                       TYPE p LENGTH 13 DECIMALS 3,
        earl_sched_start_date_exec  TYPE d,
        earl_sched_start_time_exec  TYPE t,
        earl_sched_start_date_proc  TYPE d,
        earl_sched_start_time_proc  TYPE t,
        earl_sched_start_date_teard TYPE d,
        earl_sched_start_time_teard TYPE t,
        earl_sched_fin_date_exec    TYPE d,
        earl_sched_fin_time_exec    TYPE t,
        late_sched_start_date_exec  TYPE d,
        late_sched_start_time_exec  TYPE t,
        late_sched_start_date_proc  TYPE d,
        late_sched_start_time_proc  TYPE t,
        late_sched_start_date_teard TYPE d,
        late_sched_start_time_teard TYPE t,
        late_sched_fin_date_exec    TYPE d,
        late_sched_fin_time_exec    TYPE t,
        work_center                 TYPE c LENGTH 8,
        work_center_text            TYPE c LENGTH 40,
        system_status               TYPE c LENGTH 40,
        suboperation                TYPE c LENGTH 4,
      END OF ty_s_operation.
    "! Operations of a production order
    TYPES ty_t_operation TYPE STANDARD TABLE OF ty_s_operation WITH EMPTY KEY.

    TYPES:
      "! The master data of an order: fields of AUFK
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
        waers     TYPE c LENGTH 5,
        astnr     TYPE n LENGTH 2,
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
        loekz     TYPE c LENGTH 1,
        kostl     TYPE c LENGTH 10,
        objnr     TYPE c LENGTH 22,
        prctr     TYPE c LENGTH 10,
        pspel     TYPE n LENGTH 8,
        kdauf     TYPE c LENGTH 10,
        kdpos     TYPE n LENGTH 6,
        aufex     TYPE c LENGTH 20,
        logsystem TYPE c LENGTH 10,
        erfzeit   TYPE t,
        aezeit    TYPE t,
      END OF ty_s_aufk.
    "! Master data of orders
    TYPES ty_t_aufk TYPE STANDARD TABLE OF ty_s_aufk WITH EMPTY KEY.

    TYPES:
      "! An item of an order: fields of AFPO
      BEGIN OF ty_s_afpo,
        aufnr TYPE c LENGTH 12,
        posnr TYPE n LENGTH 4,
        plnum TYPE c LENGTH 10,
        strmp TYPE d,
        etrmp TYPE d,
        kdauf TYPE c LENGTH 10,
        kdpos TYPE n LENGTH 6,
        kdein TYPE n LENGTH 4,
        beskz TYPE c LENGTH 1,
        psamg TYPE p LENGTH 13 DECIMALS 3,
        psmng TYPE p LENGTH 13 DECIMALS 3,
        wemng TYPE p LENGTH 13 DECIMALS 3,
        iamng TYPE p LENGTH 13 DECIMALS 3,
        amein TYPE c LENGTH 3,
        meins TYPE c LENGTH 3,
        matnr TYPE c LENGTH 40,
        pamng TYPE p LENGTH 13 DECIMALS 3,
        pgmng TYPE p LENGTH 13 DECIMALS 3,
        ltrmi TYPE d,
        ltrmp TYPE d,
        uebto TYPE p LENGTH 3 DECIMALS 1,
        uebtk TYPE c LENGTH 1,
        untto TYPE p LENGTH 3 DECIMALS 1,
        insmk TYPE c LENGTH 1,
        bwtar TYPE c LENGTH 10,
        pwerk TYPE c LENGTH 4,
        lgort TYPE c LENGTH 4,
        umrez TYPE p LENGTH 5 DECIMALS 0,
        umren TYPE p LENGTH 5 DECIMALS 0,
        webaz TYPE p LENGTH 3 DECIMALS 0,
        elikz TYPE c LENGTH 1,
        verid TYPE c LENGTH 4,
        dwerk TYPE c LENGTH 4,
        dauty TYPE n LENGTH 2,
        dauat TYPE c LENGTH 4,
        dgltp TYPE d,
        dglts TYPE d,
        dfrei TYPE c LENGTH 1,
        dnrel TYPE c LENGTH 1,
        sobkz TYPE c LENGTH 1,
        ablad TYPE c LENGTH 25,
        wempf TYPE c LENGTH 12,
        charg TYPE c LENGTH 10,
        projn TYPE n LENGTH 8,
        xloek TYPE c LENGTH 1,
        berid TYPE c LENGTH 10,
      END OF ty_s_afpo.
    "! Items of orders
    TYPES ty_t_afpo TYPE STANDARD TABLE OF ty_s_afpo WITH EMPTY KEY.

    TYPES:
      "! A reservation item - a component of an order: fields of RESB
      BEGIN OF ty_s_resb,
        rsnum TYPE n LENGTH 10,
        rspos TYPE n LENGTH 4,
        rsart TYPE c LENGTH 1,
        bdart TYPE c LENGTH 2,
        rssta TYPE c LENGTH 1,
        xloek TYPE c LENGTH 1,
        xwaok TYPE c LENGTH 1,
        kzear TYPE c LENGTH 1,
        xfehl TYPE c LENGTH 1,
        matnr TYPE c LENGTH 40,
        werks TYPE c LENGTH 4,
        lgort TYPE c LENGTH 4,
        prvbe TYPE c LENGTH 10,
        charg TYPE c LENGTH 10,
        sobkz TYPE c LENGTH 1,
        bdter TYPE d,
        bdmng TYPE p LENGTH 13 DECIMALS 3,
        meins TYPE c LENGTH 3,
        shkzg TYPE c LENGTH 1,
        enmng TYPE p LENGTH 13 DECIMALS 3,
        erfmg TYPE p LENGTH 13 DECIMALS 3,
        erfme TYPE c LENGTH 3,
        plnum TYPE c LENGTH 10,
        banfn TYPE c LENGTH 10,
        bnfpo TYPE n LENGTH 5,
        aufnr TYPE c LENGTH 12,
        baugr TYPE c LENGTH 40,
        kdauf TYPE c LENGTH 10,
        kdpos TYPE n LENGTH 6,
        kdein TYPE n LENGTH 4,
        bwart TYPE c LENGTH 3,
        umwrk TYPE c LENGTH 4,
        umlgo TYPE c LENGTH 4,
        postp TYPE c LENGTH 1,
        posnr TYPE c LENGTH 4,
        sgtxt TYPE c LENGTH 50,
        potx1 TYPE c LENGTH 40,
        potx2 TYPE c LENGTH 40,
        schgt TYPE c LENGTH 1,
        dumps TYPE c LENGTH 1,
        ebeln TYPE c LENGTH 10,
        ebelp TYPE n LENGTH 5,
        aufpl TYPE n LENGTH 10,
        plnfl TYPE c LENGTH 6,
        vornr TYPE c LENGTH 4,
        aplzl TYPE n LENGTH 8,
        objnr TYPE c LENGTH 22,
        rgekz TYPE c LENGTH 1,
        vmeng TYPE p LENGTH 15 DECIMALS 3,
        lgnum TYPE c LENGTH 3,
        lgtyp TYPE c LENGTH 3,
        lgpla TYPE c LENGTH 10,
        kzkup TYPE c LENGTH 1,
        wempf TYPE c LENGTH 12,
        ablad TYPE c LENGTH 25,
        lifnr TYPE c LENGTH 10,
      END OF ty_s_resb.
    "! Reservation items
    TYPES ty_t_resb TYPE STANDARD TABLE OF ty_s_resb WITH EMPTY KEY.

    TYPES:
      "! An operation of an order: fields of AFVC
      BEGIN OF ty_s_afvc,
        aufpl TYPE n LENGTH 10,
        aplzl TYPE n LENGTH 8,
        plnfl TYPE c LENGTH 6,
        plnkn TYPE n LENGTH 8,
        plnal TYPE c LENGTH 2,
        plnty TYPE c LENGTH 1,
        plnnr TYPE c LENGTH 8,
        zaehl TYPE n LENGTH 8,
        vornr TYPE c LENGTH 4,
        steus TYPE c LENGTH 4,
        arbid TYPE n LENGTH 8,
        werks TYPE c LENGTH 4,
        ktsch TYPE c LENGTH 7,
        ltxa1 TYPE c LENGTH 40,
        ltxa2 TYPE c LENGTH 40,
        txtsp TYPE c LENGTH 1,
        lar01 TYPE c LENGTH 6,
        lar02 TYPE c LENGTH 6,
        lar03 TYPE c LENGTH 6,
        lar04 TYPE c LENGTH 6,
        lar05 TYPE c LENGTH 6,
        lar06 TYPE c LENGTH 6,
        sumnr TYPE n LENGTH 8,
        lifnr TYPE c LENGTH 10,
        preis TYPE p LENGTH 11 DECIMALS 2,
        peinh TYPE p LENGTH 5 DECIMALS 0,
        sakto TYPE c LENGTH 10,
        waers TYPE c LENGTH 5,
        infnr TYPE c LENGTH 10,
        ekorg TYPE c LENGTH 4,
        ekgrp TYPE c LENGTH 3,
        matkl TYPE c LENGTH 9,
        aplfl TYPE c LENGTH 6,
        rueck TYPE n LENGTH 10,
        rmzhl TYPE n LENGTH 8,
        projn TYPE n LENGTH 8,
        objnr TYPE c LENGTH 22,
        bedid TYPE n LENGTH 12,
        bedzl TYPE n LENGTH 8,
        banfn TYPE c LENGTH 10,
        bnfpo TYPE n LENGTH 5,
        phflg TYPE c LENGTH 1,
        phseq TYPE c LENGTH 2,
        gsber TYPE c LENGTH 4,
        prctr TYPE c LENGTH 10,
        ebeln TYPE c LENGTH 10,
        ebelp TYPE n LENGTH 5,
        pernr TYPE n LENGTH 8,
        loekz TYPE c LENGTH 1,
      END OF ty_s_afvc.
    "! Operations of orders
    TYPES ty_t_afvc TYPE STANDARD TABLE OF ty_s_afvc WITH EMPTY KEY.

    TYPES:
      "! The header of an order - dates, quantities, routing: fields of AFKO
      BEGIN OF ty_s_afko,
        aufnr      TYPE c LENGTH 12,
        gltrp      TYPE d,
        gstrp      TYPE d,
        ftrms      TYPE d,
        gltrs      TYPE d,
        gstrs      TYPE d,
        gstri      TYPE d,
        getri      TYPE d,
        gltri      TYPE d,
        ftrmi      TYPE d,
        ftrmp      TYPE d,
        rsnum      TYPE n LENGTH 10,
        gasmg      TYPE p LENGTH 13 DECIMALS 3,
        gamng      TYPE p LENGTH 13 DECIMALS 3,
        gmein      TYPE c LENGTH 3,
        plnbez     TYPE c LENGTH 40,
        plnty      TYPE c LENGTH 1,
        plnnr      TYPE c LENGTH 8,
        plnal      TYPE c LENGTH 2,
        stlty      TYPE c LENGTH 1,
        stlbez     TYPE c LENGTH 40,
        stlnr      TYPE c LENGTH 8,
        stlal      TYPE c LENGTH 2,
        stlan      TYPE c LENGTH 1,
        aufld      TYPE d,
        dispo      TYPE c LENGTH 3,
        aufpl      TYPE n LENGTH 10,
        fevor      TYPE c LENGTH 3,
        fhori      TYPE c LENGTH 3,
        terkz      TYPE c LENGTH 1,
        aprio      TYPE c LENGTH 1,
        bedid      TYPE n LENGTH 12,
        prueflos   TYPE n LENGTH 12,
        rueck      TYPE n LENGTH 10,
        rmzhl      TYPE n LENGTH 8,
        igmng      TYPE p LENGTH 13 DECIMALS 3,
        gluzs      TYPE t,
        gsuzs      TYPE t,
        maufnr     TYPE c LENGTH 12,
        iasmg      TYPE p LENGTH 13 DECIMALS 3,
        gluzp      TYPE t,
        gsuzp      TYPE t,
        gsuzi      TYPE t,
        geuzi      TYPE t,
        lead_aufnr TYPE c LENGTH 12,
        sfcpf      TYPE c LENGTH 6,
        rmnga      TYPE p LENGTH 13 DECIMALS 3,
        gsbtr      TYPE d,
      END OF ty_s_afko.
    "! Headers of orders
    TYPES ty_t_afko TYPE STANDARD TABLE OF ty_s_afko WITH EMPTY KEY.

    TYPES:
      "! A work center: fields of CRHD
      BEGIN OF ty_s_crhd,
        objty  TYPE c LENGTH 2,
        objid  TYPE n LENGTH 8,
        begda  TYPE d,
        endda  TYPE d,
        arbpl  TYPE c LENGTH 8,
        werks  TYPE c LENGTH 4,
        verwe  TYPE c LENGTH 4,
        lvorm  TYPE c LENGTH 1,
        planv  TYPE c LENGTH 3,
        stand  TYPE c LENGTH 10,
        veran  TYPE c LENGTH 3,
        vgwts  TYPE c LENGTH 4,
        xkost  TYPE c LENGTH 1,
        xsprr  TYPE c LENGTH 1,
        ktsch  TYPE c LENGTH 7,
        steus  TYPE c LENGTH 4,
        kapid  TYPE n LENGTH 8,
        ortgr  TYPE c LENGTH 4,
        matyp  TYPE c LENGTH 10,
        cplgr  TYPE c LENGTH 3,
        sortb  TYPE c LENGTH 9,
        pdest  TYPE c LENGTH 4,
        hroid  TYPE n LENGTH 8,
        prvbe  TYPE c LENGTH 10,
        subsys TYPE c LENGTH 6,
        bdegr  TYPE c LENGTH 3,
        lifnr  TYPE c LENGTH 10,
      END OF ty_s_crhd.
    "! Work centers
    TYPES ty_t_crhd TYPE STANDARD TABLE OF ty_s_crhd WITH EMPTY KEY.

    TYPES:
      "! The material availability of a production order, from its system status (JEST)
      BEGIN OF ty_s_availability,
        aufnr TYPE c LENGTH 12,
        objnr TYPE c LENGTH 22,
        "! I0004 missing parts (MSPT), I0340 material committed (MACM) - initial: neither is
        "! active, the availability is not checked or not known
        stat  TYPE c LENGTH 5,
        txt04 TYPE c LENGTH 4,
      END OF ty_s_availability.
    "! Material availability of production orders
    TYPES ty_t_availability TYPE STANDARD TABLE OF ty_s_availability WITH EMPTY KEY.

    TYPES:
      "! A batch and its quantity for change_component_batch( ): one part of the batch split
      "! of a component
      BEGIN OF ty_s_batch_split,
        charg TYPE c LENGTH 10,
        menge TYPE p LENGTH 13 DECIMALS 3,
      END OF ty_s_batch_split.
    "! The batch split of a component
    TYPES ty_t_batch_split TYPE STANDARD TABLE OF ty_s_batch_split WITH EMPTY KEY.

    TYPES:
      "! A handling unit packed for a production order and received into stock: fields of
      "! VEKP (packing object 09, the order in VPOBJKEY) and of VEPO, its item, with the
      "! storage location and the posting date of the goods receipt
      BEGIN OF ty_s_hu_receipt,
        exidv TYPE c LENGTH 20,
        aufnr TYPE c LENGTH 12,
        matnr TYPE c LENGTH 40,
        vemng TYPE p LENGTH 13 DECIMALS 3,
        vemeh TYPE c LENGTH 3,
        werks TYPE c LENGTH 4,
        lgort TYPE c LENGTH 4,
        budat TYPE d,
        ernam TYPE c LENGTH 12,
      END OF ty_s_hu_receipt.
    "! Handling units received for production orders
    TYPES ty_t_hu_receipt TYPE STANDARD TABLE OF ty_s_hu_receipt WITH EMPTY KEY.

    "! Reads a production order with items, components and operations (BAPI_PRODORD_GET_DETAIL)
    "! @parameter es_header | the header
    "! @parameter et_position | the items
    "! @parameter et_component | the components
    "! @parameter et_operation | the operations
    METHODS read
      IMPORTING
        iv_aufnr     TYPE clike
      EXPORTING
        es_header    TYPE ty_s_header
        et_position  TYPE ty_t_position
        et_component TYPE ty_t_component
        et_operation TYPE ty_t_operation
        ev_is_error  TYPE abap_bool
        et_bapiret   TYPE bapirettab.

    "! Releases a production order (BAPI_PRODORD_RELEASE)
    METHODS release
      IMPORTING
        iv_aufnr    TYPE clike
        iv_commit   TYPE abap_bool DEFAULT abap_false
      EXPORTING
        ev_is_error TYPE abap_bool
        et_bapiret  TYPE bapirettab.

    "! Checks the material availability of a production order (BAPI_PRODORD_CHECK_MAT_AVAIL).
    "! The outcome comes back as messages only: missing parts are typically a warning or an
    "! information in et_bapiret, which ev_is_error does not flag - ev_is_error says the check
    "! failed, not that material is missing. Once committed, the result is in the order's
    "! system status (MSPT missing parts, MACM material committed), which
    "! zabaputil_cl_bus_ca_status reads.
    METHODS check_availability
      IMPORTING
        iv_aufnr    TYPE clike
        iv_commit   TYPE abap_bool DEFAULT abap_false
      EXPORTING
        ev_is_error TYPE abap_bool
        et_bapiret  TYPE bapirettab.

    "! Completes a production order technically (BAPI_PRODORD_COMPLETE_TECH)
    METHODS complete_technically
      IMPORTING
        iv_aufnr    TYPE clike
        iv_commit   TYPE abap_bool DEFAULT abap_false
      EXPORTING
        ev_is_error TYPE abap_bool
        et_bapiret  TYPE bapirettab.

    "! Reads order master data (AUFK) by ranges - an empty range does not restrict its field
    "! @parameter it_selopt   | ranges for any other field of AUFK, by field name
    "! @parameter iv_max_rows | at most that many rows - 0: all, then a range is required
    "! @parameter et_aufk | the order master data
    METHODS read_list
      IMPORTING
        it_aufnr     TYPE STANDARD TABLE OPTIONAL
        it_auart     TYPE STANDARD TABLE OPTIONAL
        it_autyp     TYPE STANDARD TABLE OPTIONAL
        it_werks     TYPE STANDARD TABLE OPTIONAL
        it_erdat     TYPE STANDARD TABLE OPTIONAL
        it_selopt    TYPE zabaputil_cl_util_util_context=>ty_t_filter_multi OPTIONAL
        iv_max_rows  TYPE i DEFAULT 0
      EXPORTING
        et_aufk      TYPE ty_t_aufk
        ev_is_error  TYPE abap_bool
        et_bapiret   TYPE bapirettab.

    "! Reads order items (AFPO) by ranges - an empty range does not restrict its field
    "! @parameter it_selopt   | ranges for any other field of AFPO, by field name
    "! @parameter iv_max_rows | at most that many rows - 0: all, then a range is required
    "! @parameter et_afpo | the order items
    METHODS read_items_list
      IMPORTING
        it_aufnr     TYPE STANDARD TABLE OPTIONAL
        it_matnr     TYPE STANDARD TABLE OPTIONAL
        it_selopt    TYPE zabaputil_cl_util_util_context=>ty_t_filter_multi OPTIONAL
        iv_max_rows  TYPE i DEFAULT 0
      EXPORTING
        et_afpo      TYPE ty_t_afpo
        ev_is_error  TYPE abap_bool
        et_bapiret   TYPE bapirettab.

    "! Reads reservation items - the components of orders (RESB) by ranges - an empty range does not restrict its field
    "! @parameter it_selopt   | ranges for any other field of RESB, by field name
    "! @parameter iv_max_rows | at most that many rows - 0: all, then a range is required
    "! @parameter et_resb | the reservation items
    METHODS read_components_list
      IMPORTING
        it_rsnum     TYPE STANDARD TABLE OPTIONAL
        it_aufnr     TYPE STANDARD TABLE OPTIONAL
        it_matnr     TYPE STANDARD TABLE OPTIONAL
        it_werks     TYPE STANDARD TABLE OPTIONAL
        it_selopt    TYPE zabaputil_cl_util_util_context=>ty_t_filter_multi OPTIONAL
        iv_max_rows  TYPE i DEFAULT 0
      EXPORTING
        et_resb      TYPE ty_t_resb
        ev_is_error  TYPE abap_bool
        et_bapiret   TYPE bapirettab.

    "! Reads order operations - AUFPL is the routing number of the order (AFKO-AUFPL) (AFVC) by ranges - an empty range does not restrict its field
    "! @parameter it_selopt   | ranges for any other field of AFVC, by field name
    "! @parameter iv_max_rows | at most that many rows - 0: all, then a range is required
    "! @parameter et_afvc | the operations
    METHODS read_operations_list
      IMPORTING
        it_aufpl     TYPE STANDARD TABLE OPTIONAL
        it_aplzl     TYPE STANDARD TABLE OPTIONAL
        it_vornr     TYPE STANDARD TABLE OPTIONAL
        it_arbid     TYPE STANDARD TABLE OPTIONAL
        it_steus     TYPE STANDARD TABLE OPTIONAL
        it_selopt    TYPE zabaputil_cl_util_util_context=>ty_t_filter_multi OPTIONAL
        iv_max_rows  TYPE i DEFAULT 0
      EXPORTING
        et_afvc      TYPE ty_t_afvc
        ev_is_error  TYPE abap_bool
        et_bapiret   TYPE bapirettab.

    "! Reads order headers - the production scheduler (FEVOR), the basic dates and the routing number AUFPL (AFKO) by ranges - an empty range does not restrict its field
    "! @parameter it_selopt   | ranges for any other field of AFKO, by field name
    "! @parameter iv_max_rows | at most that many rows - 0: all, then a range is required
    "! @parameter it_aufnr | rows with fields named like those of TY_R_AUFNR
    "! @parameter it_aufpl | rows with fields named like those of TY_R_AUFPL
    "! @parameter et_afko | the order headers
    METHODS read_headers_list
      IMPORTING
        it_aufnr     TYPE STANDARD TABLE OPTIONAL
        it_fevor     TYPE STANDARD TABLE OPTIONAL
        it_gltrp     TYPE STANDARD TABLE OPTIONAL
        it_gstrp     TYPE STANDARD TABLE OPTIONAL
        it_aufpl     TYPE STANDARD TABLE OPTIONAL
        it_selopt    TYPE zabaputil_cl_util_util_context=>ty_t_filter_multi OPTIONAL
        iv_max_rows  TYPE i DEFAULT 0
      EXPORTING
        et_afko      TYPE ty_t_afko
        ev_is_error  TYPE abap_bool
        et_bapiret   TYPE bapirettab.

    "! Reads work centers - the object ID OBJID is ARBID of the operations (AFVC-ARBID) (CRHD, object type A) by ranges - an empty range does not restrict its field
    "! @parameter it_selopt   | ranges for any other field of CRHD, by field name
    "! @parameter iv_max_rows | at most that many rows - 0: all, then a range is required
    "! @parameter it_werks | rows with fields named like those of TY_R_WERKS
    "! @parameter et_crhd | the work centers
    METHODS read_work_centers_list
      IMPORTING
        it_objid     TYPE STANDARD TABLE OPTIONAL
        it_arbpl     TYPE STANDARD TABLE OPTIONAL
        it_werks     TYPE STANDARD TABLE OPTIONAL
        it_selopt    TYPE zabaputil_cl_util_util_context=>ty_t_filter_multi OPTIONAL
        iv_max_rows  TYPE i DEFAULT 0
      EXPORTING
        et_crhd      TYPE ty_t_crhd
        ev_is_error  TYPE abap_bool
        et_bapiret   TYPE bapirettab.

    "! Creates a production order (BAPI_PRODORD_CREATE)
    "! @parameter is_orderdata | fields named like those of BAPI_PP_ORDER_CREATE
    METHODS create
      IMPORTING
        is_orderdata TYPE any
        iv_commit    TYPE abap_bool DEFAULT abap_false
      EXPORTING
        ev_aufnr     TYPE string
        ev_is_error  TYPE abap_bool
        et_bapiret   TYPE bapirettab.


    "! Reads the material availability of production orders from their active system status
    "! (AUFK-OBJNR, JEST): I0004 MSPT missing parts, else I0340 MACM material committed, else
    "! not known - the result of the last availability check (check_availability( ))
    "! @parameter it_aufnr        | ranges of the order numbers - required
    "! @parameter et_availability | one row per order found
    METHODS read_availability
      IMPORTING
        it_aufnr        TYPE STANDARD TABLE
      EXPORTING
        et_availability TYPE ty_t_availability
        ev_is_error     TYPE abap_bool
        et_bapiret      TYPE bapirettab.

    "! Reschedules an operation of a production order and moves it to another work center
    "! (CO_SE_PRODORD_OPR_CHANGE, on releases without it CO_XT_OPERATION_CHANGE and
    "! CO_XT_ORDER_PREPARE_COMMIT): the earliest scheduled start and finish of the execution
    "! and the work center of the operation. What is left initial is not changed - a date
    "! without a time keeps the time.
    "! @parameter iv_aufnr       | the order
    "! @parameter iv_vornr       | the operation (VORNR)
    "! @parameter iv_arbpl       | the new work center, of the plant of the operation
    "! @parameter iv_start_date  | the new earliest scheduled start of the execution
    "! @parameter iv_start_time  | its time
    "! @parameter iv_finish_date | the new earliest scheduled finish of the execution
    "! @parameter iv_finish_time | its time
    METHODS change_operation
      IMPORTING
        iv_aufnr       TYPE clike
        iv_vornr       TYPE clike
        iv_arbpl       TYPE clike OPTIONAL
        iv_start_date  TYPE d OPTIONAL
        iv_start_time  TYPE t OPTIONAL
        iv_finish_date TYPE d OPTIONAL
        iv_finish_time TYPE t OPTIONAL
        iv_commit      TYPE abap_bool DEFAULT abap_false
      EXPORTING
        ev_is_error    TYPE abap_bool
        et_bapiret     TYPE bapirettab.

    "! Assigns batches to a component of a production order (CO_XT_COMPONENT_CHANGE for the
    "! item, CO_XT_COMPONENT_ADD for every further batch, then CO_XT_ORDER_PREPARE_COMMIT):
    "! the first batch takes the reservation item, every further batch becomes a new item of
    "! the same material, operation and storage location - the batch split. The quantities
    "! add up to the requirement quantity of the item, and nothing of it is withdrawn yet.
    "! @parameter iv_aufnr | the order
    "! @parameter iv_rsnum | the reservation of the order
    "! @parameter iv_rspos | its item - the component
    "! @parameter it_batch | rows with fields named like those of TY_S_BATCH_SPLIT, the
    "!                       quantities in the unit of the item
    METHODS change_component_batch
      IMPORTING
        iv_aufnr    TYPE clike
        iv_rsnum    TYPE clike
        iv_rspos    TYPE clike
        it_batch    TYPE STANDARD TABLE
        iv_commit   TYPE abap_bool DEFAULT abap_false
      EXPORTING
        ev_is_error TYPE abap_bool
        et_bapiret  TYPE bapirettab.

    "! Reads the handling units packed for production orders and received into stock
    "! (VEKP with packing object 09, VEPO)
    "! @parameter it_aufnr   | ranges of the order numbers - required
    "! @parameter et_receipt | one row per handling unit
    METHODS read_hu_receipts
      IMPORTING
        it_aufnr    TYPE STANDARD TABLE
      EXPORTING
        et_receipt  TYPE ty_t_hu_receipt
        ev_is_error TYPE abap_bool
        et_bapiret  TYPE bapirettab.

    "! Posts the goods receipt of a handling unit for a production order (goods receipt for
    "! handling units from production, transaction COWBHUWE, function group VHURM): the
    "! product of the order item, packed in the handling unit, into the storage location of
    "! the item; with EWM the posting creates the inbound delivery the warehouse puts the
    "! handling unit away from.
    "! @parameter iv_aufnr    | the order
    "! @parameter iv_exidv    | the handling unit
    "! @parameter iv_quantity | the quantity packed in it, in iv_unit
    "! @parameter iv_unit     | the unit - initial: the unit of the order
    "! @parameter iv_lgort    | the storage location - initial: that of the order item
    "! @parameter iv_budat    | the posting date - initial: today
    METHODS post_hu_receipt
      IMPORTING
        iv_aufnr    TYPE clike
        iv_exidv    TYPE clike
        iv_quantity TYPE numeric
        iv_unit     TYPE clike OPTIONAL
        iv_lgort    TYPE clike OPTIONAL
        iv_budat    TYPE d OPTIONAL
        iv_commit   TYPE abap_bool DEFAULT abap_false
      EXPORTING
        ev_is_error TYPE abap_bool
        et_bapiret  TYPE bapirettab.

ENDINTERFACE.
