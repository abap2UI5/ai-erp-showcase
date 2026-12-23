"! EWM warehouse tasks. All /SCWM/ objects are reached dynamically, so the
"! class activates in systems without EWM and fails only when it is called there.
"! Every module is called one way: its parameters typed as the module declares them
"! (zabaputil_cl_bus_ca_bapi=>function_param_add( )), then bapi_call_function( ).
"! A module or a required parameter the system lacks is an error message, and the
"! module is not called. Every /SCWM/TO_* module is called with IV_COMMIT_WORK =
"! abap_false and its own default for IV_UPDATE_TASK, so all of them post the same
"! way; the commit is iv_commit's. One of /SCWM/TO_CREATE, /SCWM/TO_CREATE_WHR,
"! /SCWM/TO_CREATE_MOVE_HU, /SCWM/TO_CANCEL and /SCWM/TO_CONFIRM per LUW: each of them starts by initializing
"! the memory of warehouse task processing, so with iv_commit = abap_false exactly
"! one such call fits into the caller's LUW. A posting sets the warehouse number in the EWM
"! transaction manager first (ewm_set_lgnum( )) and ends with ewm_finish( ), which
"! with iv_commit = abap_true cleans up the manager after the commit or rollback.
INTERFACE zabaputil_if_bus_ewm_wt
  PUBLIC.

    "! A message type: S, I, W, E, A or X
    TYPES ty_msgty TYPE c LENGTH 1.
    "! A time stamp (UTC, YYYYMMDDhhmmss)
    TYPES ty_timestamp TYPE p LENGTH 8 DECIMALS 0.

    TYPES:
      "! An open warehouse task: fields of /SCWM/ORDIM_O (the quantities as the table has them, 31 digits with 14 decimals)
      BEGIN OF ty_s_ordim_o,
        lgnum         TYPE c LENGTH 4,
        tanum         TYPE n LENGTH 12,
        flghuto       TYPE c LENGTH 1,
        tostat        TYPE c LENGTH 1,
        priority      TYPE i,
        procty        TYPE c LENGTH 4,
        trart         TYPE c LENGTH 1,
        who           TYPE c LENGTH 10,
        queue         TYPE c LENGTH 10,
        wave          TYPE n LENGTH 10,
        wave_itm      TYPE n LENGTH 6,
        aarea         TYPE c LENGTH 4,
        act_type      TYPE c LENGTH 4,
        matid         TYPE x LENGTH 16,
        cat           TYPE c LENGTH 2,
        stock_doccat  TYPE c LENGTH 3,
        stock_docno   TYPE c LENGTH 35,
        stock_itmno   TYPE n LENGTH 10,
        stock_usage   TYPE c LENGTH 1,
        owner         TYPE c LENGTH 10,
        owner_role    TYPE c LENGTH 2,
        entitled      TYPE c LENGTH 10,
        entitled_role TYPE c LENGTH 2,
        charg         TYPE c LENGTH 10,
        batchid       TYPE x LENGTH 16,
        letyp         TYPE c LENGTH 4,
        meins         TYPE c LENGTH 3,
        vsolm         TYPE p LENGTH 16 DECIMALS 14,
        altme         TYPE c LENGTH 3,
        vsola         TYPE p LENGTH 16 DECIMALS 14,
        weight        TYPE p LENGTH 8 DECIMALS 3,
        unit_w        TYPE c LENGTH 3,
        volum         TYPE p LENGTH 8 DECIMALS 3,
        unit_v        TYPE c LENGTH 3,
        vltyp         TYPE c LENGTH 4,
        vlber         TYPE c LENGTH 4,
        vlpla         TYPE c LENGTH 18,
        vlenr         TYPE c LENGTH 20,
        sguid_hu      TYPE x LENGTH 16,
        srsrc         TYPE c LENGTH 18,
        nltyp         TYPE c LENGTH 4,
        nlber         TYPE c LENGTH 4,
        nlpla         TYPE c LENGTH 18,
        nlenr         TYPE c LENGTH 20,
        dguid_hu      TYPE x LENGTH 16,
        drsrc         TYPE c LENGTH 18,
        rdoccat       TYPE c LENGTH 3,
        rdocid        TYPE x LENGTH 16,
        ritmid        TYPE x LENGTH 16,
        dstgrp        TYPE c LENGTH 10,
        homve         TYPE c LENGTH 1,
        vfdat         TYPE d,
        coo           TYPE c LENGTH 3,
        created_by    TYPE c LENGTH 12,
        created_at    TYPE p LENGTH 15 DECIMALS 0,
      END OF ty_s_ordim_o.
    "! Open warehouse tasks
    TYPES ty_t_ordim_o TYPE STANDARD TABLE OF ty_s_ordim_o WITH EMPTY KEY.

    TYPES:
      "! A confirmed warehouse task: fields of /SCWM/ORDIM_C - those of the open task and the confirmation
      BEGIN OF ty_s_ordim_c,
        lgnum         TYPE c LENGTH 4,
        tanum         TYPE n LENGTH 12,
        tapos         TYPE n LENGTH 4,
        flghuto       TYPE c LENGTH 1,
        tostat        TYPE c LENGTH 1,
        priority      TYPE i,
        procty        TYPE c LENGTH 4,
        trart         TYPE c LENGTH 1,
        who           TYPE c LENGTH 10,
        queue         TYPE c LENGTH 10,
        wave          TYPE n LENGTH 10,
        wave_itm      TYPE n LENGTH 6,
        aarea         TYPE c LENGTH 4,
        act_type      TYPE c LENGTH 4,
        matid         TYPE x LENGTH 16,
        cat           TYPE c LENGTH 2,
        stock_doccat  TYPE c LENGTH 3,
        stock_docno   TYPE c LENGTH 35,
        stock_itmno   TYPE n LENGTH 10,
        stock_usage   TYPE c LENGTH 1,
        owner         TYPE c LENGTH 10,
        owner_role    TYPE c LENGTH 2,
        entitled      TYPE c LENGTH 10,
        entitled_role TYPE c LENGTH 2,
        charg         TYPE c LENGTH 10,
        batchid       TYPE x LENGTH 16,
        letyp         TYPE c LENGTH 4,
        meins         TYPE c LENGTH 3,
        vsolm         TYPE p LENGTH 16 DECIMALS 14,
        altme         TYPE c LENGTH 3,
        vsola         TYPE p LENGTH 16 DECIMALS 14,
        weight        TYPE p LENGTH 8 DECIMALS 3,
        unit_w        TYPE c LENGTH 3,
        volum         TYPE p LENGTH 8 DECIMALS 3,
        unit_v        TYPE c LENGTH 3,
        vltyp         TYPE c LENGTH 4,
        vlber         TYPE c LENGTH 4,
        vlpla         TYPE c LENGTH 18,
        vlenr         TYPE c LENGTH 20,
        sguid_hu      TYPE x LENGTH 16,
        srsrc         TYPE c LENGTH 18,
        nltyp         TYPE c LENGTH 4,
        nlber         TYPE c LENGTH 4,
        nlpla         TYPE c LENGTH 18,
        nlenr         TYPE c LENGTH 20,
        dguid_hu      TYPE x LENGTH 16,
        drsrc         TYPE c LENGTH 18,
        rdoccat       TYPE c LENGTH 3,
        rdocid        TYPE x LENGTH 16,
        ritmid        TYPE x LENGTH 16,
        dstgrp        TYPE c LENGTH 10,
        homve         TYPE c LENGTH 1,
        vfdat         TYPE d,
        coo           TYPE c LENGTH 3,
        created_by    TYPE c LENGTH 12,
        created_at    TYPE p LENGTH 15 DECIMALS 0,
        nistm         TYPE p LENGTH 16 DECIMALS 14,
        nista         TYPE p LENGTH 16 DECIMALS 14,
        ndifm         TYPE p LENGTH 16 DECIMALS 14,
        ndifa         TYPE p LENGTH 16 DECIMALS 14,
        confirmed_by  TYPE c LENGTH 12,
        confirmed_at  TYPE p LENGTH 15 DECIMALS 0,
        rsrc          TYPE c LENGTH 18,
      END OF ty_s_ordim_c.
    "! Confirmed warehouse tasks
    TYPES ty_t_ordim_c TYPE STANDARD TABLE OF ty_s_ordim_c WITH EMPTY KEY.

    TYPES:
      "! A warehouse task as a posting returns it: fields of /SCWM/LTAP_VB
      BEGIN OF ty_s_ltap_vb,
        lgnum         TYPE c LENGTH 4,
        tanum         TYPE n LENGTH 12,
        tapos         TYPE n LENGTH 4,
        flghuto       TYPE c LENGTH 1,
        tostat        TYPE c LENGTH 1,
        priority      TYPE i,
        procty        TYPE c LENGTH 4,
        trart         TYPE c LENGTH 1,
        who           TYPE c LENGTH 10,
        queue         TYPE c LENGTH 10,
        wave          TYPE n LENGTH 10,
        wave_itm      TYPE n LENGTH 6,
        aarea         TYPE c LENGTH 4,
        act_type      TYPE c LENGTH 4,
        matid         TYPE x LENGTH 16,
        cat           TYPE c LENGTH 2,
        stock_doccat  TYPE c LENGTH 3,
        stock_docno   TYPE c LENGTH 35,
        stock_itmno   TYPE n LENGTH 10,
        stock_usage   TYPE c LENGTH 1,
        owner         TYPE c LENGTH 10,
        owner_role    TYPE c LENGTH 2,
        entitled      TYPE c LENGTH 10,
        entitled_role TYPE c LENGTH 2,
        charg         TYPE c LENGTH 10,
        batchid       TYPE x LENGTH 16,
        letyp         TYPE c LENGTH 4,
        meins         TYPE c LENGTH 3,
        vsolm         TYPE p LENGTH 16 DECIMALS 14,
        altme         TYPE c LENGTH 3,
        vsola         TYPE p LENGTH 16 DECIMALS 14,
        weight        TYPE p LENGTH 8 DECIMALS 3,
        unit_w        TYPE c LENGTH 3,
        volum         TYPE p LENGTH 8 DECIMALS 3,
        unit_v        TYPE c LENGTH 3,
        vltyp         TYPE c LENGTH 4,
        vlber         TYPE c LENGTH 4,
        vlpla         TYPE c LENGTH 18,
        vlenr         TYPE c LENGTH 20,
        sguid_hu      TYPE x LENGTH 16,
        srsrc         TYPE c LENGTH 18,
        nltyp         TYPE c LENGTH 4,
        nlber         TYPE c LENGTH 4,
        nlpla         TYPE c LENGTH 18,
        nlenr         TYPE c LENGTH 20,
        dguid_hu      TYPE x LENGTH 16,
        drsrc         TYPE c LENGTH 18,
        rdoccat       TYPE c LENGTH 3,
        rdocid        TYPE x LENGTH 16,
        ritmid        TYPE x LENGTH 16,
        dstgrp        TYPE c LENGTH 10,
        homve         TYPE c LENGTH 1,
        vfdat         TYPE d,
        coo           TYPE c LENGTH 3,
        created_by    TYPE c LENGTH 12,
        created_at    TYPE p LENGTH 15 DECIMALS 0,
        nistm         TYPE p LENGTH 16 DECIMALS 14,
        nista         TYPE p LENGTH 16 DECIMALS 14,
        ndifm         TYPE p LENGTH 16 DECIMALS 14,
        ndifa         TYPE p LENGTH 16 DECIMALS 14,
        confirmed_by  TYPE c LENGTH 12,
        confirmed_at  TYPE p LENGTH 15 DECIMALS 0,
      END OF ty_s_ltap_vb.
    "! Warehouse tasks as a posting returns them (/SCWM/TT_LTAP_VB)
    TYPES ty_t_ltap_vb TYPE STANDARD TABLE OF ty_s_ltap_vb WITH EMPTY KEY.

    TYPES:
      "! A warehouse task as the warehouse monitor shows it: fields of /SCWM/S_TO_DET_MON
      BEGIN OF ty_s_to_det_mon,
        lgnum         TYPE c LENGTH 4,
        tanum         TYPE n LENGTH 12,
        tapos         TYPE n LENGTH 4,
        flghuto       TYPE c LENGTH 1,
        tostat        TYPE c LENGTH 1,
        priority      TYPE i,
        procty        TYPE c LENGTH 4,
        trart         TYPE c LENGTH 1,
        who           TYPE c LENGTH 10,
        queue         TYPE c LENGTH 10,
        wave          TYPE n LENGTH 10,
        wave_itm      TYPE n LENGTH 6,
        aarea         TYPE c LENGTH 4,
        act_type      TYPE c LENGTH 4,
        matid         TYPE x LENGTH 16,
        cat           TYPE c LENGTH 2,
        stock_doccat  TYPE c LENGTH 3,
        stock_docno   TYPE c LENGTH 35,
        stock_itmno   TYPE n LENGTH 10,
        stock_usage   TYPE c LENGTH 1,
        owner         TYPE c LENGTH 10,
        owner_role    TYPE c LENGTH 2,
        entitled      TYPE c LENGTH 10,
        entitled_role TYPE c LENGTH 2,
        charg         TYPE c LENGTH 10,
        batchid       TYPE x LENGTH 16,
        letyp         TYPE c LENGTH 4,
        meins         TYPE c LENGTH 3,
        vsolm         TYPE p LENGTH 16 DECIMALS 14,
        altme         TYPE c LENGTH 3,
        vsola         TYPE p LENGTH 16 DECIMALS 14,
        weight        TYPE p LENGTH 8 DECIMALS 3,
        unit_w        TYPE c LENGTH 3,
        volum         TYPE p LENGTH 8 DECIMALS 3,
        unit_v        TYPE c LENGTH 3,
        vltyp         TYPE c LENGTH 4,
        vlber         TYPE c LENGTH 4,
        vlpla         TYPE c LENGTH 18,
        vlenr         TYPE c LENGTH 20,
        sguid_hu      TYPE x LENGTH 16,
        srsrc         TYPE c LENGTH 18,
        nltyp         TYPE c LENGTH 4,
        nlber         TYPE c LENGTH 4,
        nlpla         TYPE c LENGTH 18,
        nlenr         TYPE c LENGTH 20,
        dguid_hu      TYPE x LENGTH 16,
        drsrc         TYPE c LENGTH 18,
        rdoccat       TYPE c LENGTH 3,
        rdocid        TYPE x LENGTH 16,
        ritmid        TYPE x LENGTH 16,
        dstgrp        TYPE c LENGTH 10,
        homve         TYPE c LENGTH 1,
        vfdat         TYPE d,
        coo           TYPE c LENGTH 3,
        created_by    TYPE c LENGTH 12,
        created_at    TYPE p LENGTH 15 DECIMALS 0,
        nistm         TYPE p LENGTH 16 DECIMALS 14,
        nista         TYPE p LENGTH 16 DECIMALS 14,
        ndifm         TYPE p LENGTH 16 DECIMALS 14,
        ndifa         TYPE p LENGTH 16 DECIMALS 14,
        confirmed_by  TYPE c LENGTH 12,
        confirmed_at  TYPE p LENGTH 15 DECIMALS 0,
        matnr         TYPE c LENGTH 40,
        maktx         TYPE c LENGTH 40,
      END OF ty_s_to_det_mon.
    "! Warehouse tasks as the warehouse monitor shows them (/SCWM/TT_TO_DET_MON)
    TYPES ty_t_to_det_mon TYPE STANDARD TABLE OF ty_s_to_det_mon WITH EMPTY KEY.

    TYPES:
      "! A warehouse task of a delivery: fields of the rows of the parameter ET_WT4DLV of /SCWM/WIP_GETWT4DLV
      BEGIN OF ty_s_wt4dlv,
        lgnum         TYPE c LENGTH 4,
        tanum         TYPE n LENGTH 12,
        tapos         TYPE n LENGTH 4,
        flghuto       TYPE c LENGTH 1,
        tostat        TYPE c LENGTH 1,
        priority      TYPE i,
        procty        TYPE c LENGTH 4,
        trart         TYPE c LENGTH 1,
        who           TYPE c LENGTH 10,
        queue         TYPE c LENGTH 10,
        wave          TYPE n LENGTH 10,
        wave_itm      TYPE n LENGTH 6,
        aarea         TYPE c LENGTH 4,
        act_type      TYPE c LENGTH 4,
        matid         TYPE x LENGTH 16,
        cat           TYPE c LENGTH 2,
        stock_doccat  TYPE c LENGTH 3,
        stock_docno   TYPE c LENGTH 35,
        stock_itmno   TYPE n LENGTH 10,
        stock_usage   TYPE c LENGTH 1,
        owner         TYPE c LENGTH 10,
        owner_role    TYPE c LENGTH 2,
        entitled      TYPE c LENGTH 10,
        entitled_role TYPE c LENGTH 2,
        charg         TYPE c LENGTH 10,
        batchid       TYPE x LENGTH 16,
        letyp         TYPE c LENGTH 4,
        meins         TYPE c LENGTH 3,
        vsolm         TYPE p LENGTH 16 DECIMALS 14,
        altme         TYPE c LENGTH 3,
        vsola         TYPE p LENGTH 16 DECIMALS 14,
        weight        TYPE p LENGTH 8 DECIMALS 3,
        unit_w        TYPE c LENGTH 3,
        volum         TYPE p LENGTH 8 DECIMALS 3,
        unit_v        TYPE c LENGTH 3,
        vltyp         TYPE c LENGTH 4,
        vlber         TYPE c LENGTH 4,
        vlpla         TYPE c LENGTH 18,
        vlenr         TYPE c LENGTH 20,
        sguid_hu      TYPE x LENGTH 16,
        srsrc         TYPE c LENGTH 18,
        nltyp         TYPE c LENGTH 4,
        nlber         TYPE c LENGTH 4,
        nlpla         TYPE c LENGTH 18,
        nlenr         TYPE c LENGTH 20,
        dguid_hu      TYPE x LENGTH 16,
        drsrc         TYPE c LENGTH 18,
        rdoccat       TYPE c LENGTH 3,
        rdocid        TYPE x LENGTH 16,
        ritmid        TYPE x LENGTH 16,
        dstgrp        TYPE c LENGTH 10,
        homve         TYPE c LENGTH 1,
        vfdat         TYPE d,
        coo           TYPE c LENGTH 3,
        created_by    TYPE c LENGTH 12,
        created_at    TYPE p LENGTH 15 DECIMALS 0,
        nistm         TYPE p LENGTH 16 DECIMALS 14,
        nista         TYPE p LENGTH 16 DECIMALS 14,
        ndifm         TYPE p LENGTH 16 DECIMALS 14,
        ndifa         TYPE p LENGTH 16 DECIMALS 14,
        confirmed_by  TYPE c LENGTH 12,
        confirmed_at  TYPE p LENGTH 15 DECIMALS 0,
      END OF ty_s_wt4dlv.
    "! Warehouse tasks of deliveries
    TYPES ty_t_wt4dlv TYPE STANDARD TABLE OF ty_s_wt4dlv WITH EMPTY KEY.

    TYPES:
      "! A serial number of an open warehouse task: fields of /SCWM/ORDIM_OS
      BEGIN OF ty_s_ordim_os,
        lgnum TYPE c LENGTH 4,
        tanum TYPE n LENGTH 12,
        serid TYPE c LENGTH 30,
      END OF ty_s_ordim_os.
    "! Serial numbers of open warehouse tasks
    TYPES ty_t_ordim_os TYPE STANDARD TABLE OF ty_s_ordim_os WITH EMPTY KEY.

    TYPES:
      "! An exception code as it is verified: fields of the parameter CS_EXCCODE of /SCWM/CL_EXCEPTION_APPL=>VERIFY_EXCEPTION_CODE
      BEGIN OF ty_s_exccode,
        lgnum     TYPE c LENGTH 4,
        buscon    TYPE c LENGTH 3,
        exec_step TYPE c LENGTH 2,
        exccode   TYPE c LENGTH 4,
        iprcode   TYPE c LENGTH 4,
        valid     TYPE c LENGTH 1,
      END OF ty_s_exccode.

    "! Creates a warehouse task that moves a handling unit (/SCWM/TO_CREATE_MOVE_HU)
    "! @parameter iv_procty | warehouse process type
    "! @parameter iv_squit  | abap_true: confirm at once
    METHODS create_hu
      IMPORTING
        iv_lgnum    TYPE clike
        iv_huident  TYPE clike
        iv_procty   TYPE clike
        iv_nltyp    TYPE clike OPTIONAL
        iv_nlpla    TYPE clike OPTIONAL
        iv_squit    TYPE abap_bool DEFAULT abap_false
        iv_commit   TYPE abap_bool DEFAULT abap_false
      EXPORTING
        ev_tanum    TYPE string
        ev_is_error TYPE abap_bool
        et_bapiret  TYPE bapirettab.

    "! Creates warehouse tasks from rows of the standard create structure (/SCWM/TO_CREATE)
    "! @parameter it_create   | rows of /SCWM/TT_TO_CREATE_INT
    "! @parameter ev_tanum    | number the module returns for the tasks created
    "! @parameter et_ltap_vb  | the tasks created, one row each (ET_LTAP_VB of the module) - the numbers of the second
    "!                          and later tasks of the call. Empty where the module has no such table
    METHODS create
      IMPORTING
        iv_lgnum    TYPE clike
        it_create   TYPE STANDARD TABLE
        iv_commit   TYPE abap_bool DEFAULT abap_false
      EXPORTING
        ev_tanum    TYPE string
        et_ltap_vb  TYPE ty_t_ltap_vb
        ev_is_error TYPE abap_bool
        et_bapiret  TYPE bapirettab.

    "! Creates the warehouse tasks for items of warehouse requests - of an outbound
    "! delivery order or an inbound delivery (/SCWM/TO_CREATE_WHR). The module refuses
    "! an item that is assigned to a wave.
    "! @parameter it_request  | the items, rows of /SCWM/TT_TO_PREP_WHR_INT: RDOCID (document id),
    "!                         RITMID (item id), RDOCCAT (document category) - the keys a
    "!                         delivery read returns (zabaputil_cl_bus_ewm_dlv)
    "! @parameter et_ltap_vb  | the tasks created (ET_LTAP_VB of the module)
    METHODS create_from_request
      IMPORTING
        iv_lgnum    TYPE clike
        it_request  TYPE STANDARD TABLE
        iv_commit   TYPE abap_bool DEFAULT abap_false
      EXPORTING
        et_ltap_vb  TYPE ty_t_ltap_vb
        ev_is_error TYPE abap_bool
        et_bapiret  TYPE bapirettab.

    "! Creates a warehouse task that moves a product quantity (/SCWM/TO_CREATE).
    "! The product number is converted to the product id by
    "! zabaputil_cl_bus_factory=>ewm_stock( )->read_product_id( ).
    "! @parameter iv_procty   | warehouse process type
    "! @parameter iv_unit     | unit of iv_quantity (alternative unit of measure)
    "! @parameter iv_vlpla    | source bin
    "! @parameter iv_nlpla    | destination bin
    "! @parameter iv_vlenr    | source handling unit
    "! @parameter iv_nlenr    | destination handling unit
    "! @parameter iv_cat      | stock type
    "! @parameter iv_owner    | owner of the stock
    "! @parameter iv_entitled | party entitled to dispose
    "! @parameter iv_squit    | abap_true: confirm at once
    METHODS create_product
      IMPORTING
        iv_lgnum    TYPE clike
        iv_procty   TYPE clike
        iv_matnr    TYPE clike
        iv_quantity TYPE numeric
        iv_unit     TYPE clike
        iv_vlpla    TYPE clike OPTIONAL
        iv_nlpla    TYPE clike OPTIONAL
        iv_vlenr    TYPE clike OPTIONAL
        iv_nlenr    TYPE clike OPTIONAL
        iv_cat      TYPE clike OPTIONAL
        iv_owner    TYPE clike OPTIONAL
        iv_entitled TYPE clike OPTIONAL
        iv_charg    TYPE clike OPTIONAL
        iv_squit    TYPE abap_bool DEFAULT abap_false
        iv_commit   TYPE abap_bool DEFAULT abap_false
      EXPORTING
        ev_tanum    TYPE string
        ev_is_error TYPE abap_bool
        et_bapiret  TYPE bapirettab.

    "! Changes open warehouse tasks (/SCWM/TO_CHANGE)
    "! @parameter it_change | rows of the table type of the parameter IT_CHANGE
    METHODS change
      IMPORTING
        iv_lgnum    TYPE clike
        it_change   TYPE STANDARD TABLE
        iv_commit   TYPE abap_bool DEFAULT abap_false
      EXPORTING
        ev_is_error TYPE abap_bool
        et_bapiret  TYPE bapirettab.

    "! Reads a warehouse task - open (/SCWM/ORDIM_O) or confirmed (/SCWM/ORDIM_C)
    "! @parameter es_task | the task with the fields of /SCWM/ORDIM_C - of an open task the fields of
    "!                      the confirmation are initial. Initial when the task is not found
    METHODS read
      IMPORTING
        iv_lgnum    TYPE clike
        iv_tanum    TYPE clike
      EXPORTING
        es_task     TYPE ty_s_ordim_c
        ev_is_open  TYPE abap_bool
        ev_is_error TYPE abap_bool
        et_bapiret  TYPE bapirettab.

    "! Confirms a warehouse task as planned (/SCWM/TO_CONFIRM)
    METHODS confirm
      IMPORTING
        iv_lgnum    TYPE clike
        iv_tanum    TYPE clike
        iv_commit   TYPE abap_bool DEFAULT abap_false
      EXPORTING
        ev_is_error TYPE abap_bool
        et_bapiret  TYPE bapirettab.

    "! Confirms a warehouse task with the quantity actually moved (/SCWM/TO_CONFIRM).
    "! Less than planned is a difference: NISTA the quantity moved, NDIFA the rest,
    "! both in the alternative unit of the task (ALTME, the unit of VSOLA), with an
    "! exception code of the warehouse (IT_CONF_EXC) - its business context from
    "! /SCWM/GET_BUSCON_FOR_TRART for the task's process category, the execution
    "! step 01 for a handling unit task and 02 for a product task. The planned
    "! quantity without a code confirms the task as planned (SQUIT).
    "! @parameter iv_quantity | the quantity moved, in the alternative unit of the task
    "! @parameter iv_altme    | its unit - when given, it has to be the task's ALTME
    "! @parameter iv_exccode  | exception code - needed when less was moved
    "! @parameter iv_nlenr    | another destination handling unit (NLENR, D_CHG)
    METHODS confirm_quantity
      IMPORTING
        iv_lgnum    TYPE clike
        iv_tanum    TYPE clike
        iv_quantity TYPE numeric
        iv_altme    TYPE clike OPTIONAL
        iv_exccode  TYPE clike OPTIONAL
        iv_nlenr    TYPE clike OPTIONAL
        iv_commit   TYPE abap_bool DEFAULT abap_false
      EXPORTING
        ev_is_error TYPE abap_bool
        et_bapiret  TYPE bapirettab.

    "! Reads the open warehouse tasks (/SCWM/ORDIM_O) whose source bin is one of
    "! it_bins, by task number
    "! @parameter et_tasks | the open tasks
    METHODS read_open_by_bins
      IMPORTING
        iv_lgnum    TYPE clike
        it_bins     TYPE string_table
      EXPORTING
        et_tasks    TYPE ty_t_ordim_o
        ev_is_error TYPE abap_bool
        et_bapiret  TYPE bapirettab.

    "! Cancels a warehouse task (/SCWM/TO_CANCEL)
    METHODS cancel
      IMPORTING
        iv_lgnum    TYPE clike
        iv_tanum    TYPE clike
        iv_commit   TYPE abap_bool DEFAULT abap_false
      EXPORTING
        ev_is_error TYPE abap_bool
        et_bapiret  TYPE bapirettab.

    TYPES:
      "! the number of warehouse tasks of a storage bin
      BEGIN OF ty_s_bin_count,
        lgpla   TYPE c LENGTH 18,
        tasks   TYPE i,
        "! the latest confirmation - for confirmed tasks only
        last_at TYPE ty_timestamp,
      END OF ty_s_bin_count.
    TYPES ty_t_bin_count TYPE STANDARD TABLE OF ty_s_bin_count WITH DEFAULT KEY.

    "! Counts the warehouse tasks of a warehouse per storage bin - from a bin
    "! (VLPLA) and to a bin (NLPLA): the open ones (/SCWM/ORDIM_O), or with
    "! iv_confirmed the confirmed ones since iv_since (/SCWM/ORDIM_C, TOSTAT C,
    "! CONFIRMED_AT) with the latest confirmation
    METHODS count_by_bins
      IMPORTING
        iv_lgnum     TYPE clike
        iv_confirmed TYPE abap_bool DEFAULT abap_false
        iv_since     TYPE ty_timestamp OPTIONAL
      EXPORTING
        et_from      TYPE ty_t_bin_count
        et_to        TYPE ty_t_bin_count
        ev_is_error  TYPE abap_bool
        et_bapiret   TYPE bapirettab.

    "! Reads warehouse tasks by the selection criteria of the warehouse management
    "! monitor (/SCWM/TO_GET_WIP)
    "! @parameter is_selcrit | the criteria, the structure of the parameter IS_SELCRIT
    "! @parameter iv_open    | the open tasks
    "! @parameter iv_conf    | the confirmed tasks
    "! @parameter et_tasks   | the tasks (ET_TO of the module)
    METHODS read_by_selection
      IMPORTING
        iv_lgnum   TYPE clike
        is_selcrit TYPE any
        iv_open    TYPE abap_bool DEFAULT abap_true
        iv_conf    TYPE abap_bool DEFAULT abap_false
      EXPORTING
        et_tasks    TYPE ty_t_to_det_mon
        ev_is_error TYPE abap_bool
        et_bapiret  TYPE bapirettab.

    "! Reads open warehouse tasks by their numbers (/SCWM/TO_READ_MULT)
    "! @parameter et_tasks | the open tasks (ET_ORDIM_O of the module)
    METHODS read_multi
      IMPORTING
        iv_lgnum TYPE clike
        it_tanum TYPE string_table
      EXPORTING
        et_tasks    TYPE ty_t_ordim_o
        ev_is_error TYPE abap_bool
        et_bapiret  TYPE bapirettab.

    "! Reads the open warehouse tasks of a warehouse order, unbuffered and without a
    "! lock (/SCWM/TO_READ_WHO)
    "! @parameter et_tasks | the open tasks (ET_ORDIM_O of the module)
    METHODS read_by_who
      IMPORTING
        iv_lgnum TYPE clike
        iv_who   TYPE clike
      EXPORTING
        et_tasks    TYPE ty_t_ordim_o
        ev_is_error TYPE abap_bool
        et_bapiret  TYPE bapirettab.

    "! Reads the open warehouse tasks of a source handling unit, unbuffered
    "! (/SCWM/TO_READ_SRC)
    "! @parameter et_tasks | the open tasks (ET_ORDIM_O of the module)
    METHODS read_by_source_hu
      IMPORTING
        iv_lgnum   TYPE clike
        iv_huident TYPE clike
      EXPORTING
        et_tasks    TYPE ty_t_ordim_o
        ev_is_error TYPE abap_bool
        et_bapiret  TYPE bapirettab.

    "! Reads the warehouse tasks of delivery documents (/SCWM/WIP_GETWT4DLV)
    "! @parameter iv_doccat | the document category of the deliveries
    "! @parameter it_docno  | the documents, rows of the table of the parameter IT_DOCNO
    "! @parameter et_tasks  | the tasks (ET_WT4DLV of the module)
    METHODS read_by_delivery
      IMPORTING
        iv_lgnum  TYPE clike
        iv_doccat TYPE clike
        it_docno  TYPE STANDARD TABLE
      EXPORTING
        et_tasks    TYPE ty_t_wt4dlv
        ev_is_error TYPE abap_bool
        et_bapiret  TYPE bapirettab.

    "! Changes attributes of open warehouse tasks (/SCWM/TO_CHANGE_ATT)
    "! @parameter it_change | rows of the table of the parameter IT_CHANGE_ATT
    METHODS change_attributes
      IMPORTING
        iv_lgnum  TYPE clike
        it_change TYPE STANDARD TABLE
        iv_commit TYPE abap_bool DEFAULT abap_false
      EXPORTING
        ev_is_error TYPE abap_bool
        et_bapiret  TYPE bapirettab.

    "! Simulates the confirmation of warehouse tasks (/SCWM/TO_CONF_INT_SIMULATE).
    "! Nothing is posted; the messages of the simulation are in et_bapiret
    "! @parameter it_conf           | rows of the table of the parameter IT_CONF
    "! @parameter it_conf_exc       | rows of the table of the parameter IT_CONF_EXC
    "! @parameter it_conf_serid     | rows of the table of the parameter IT_CONF_SERID
    "! @parameter iv_qname          | the user the confirmation is simulated for
    "! @parameter ev_ok             | EV_OK of the module
    "! @parameter ev_severity       | EV_SEVERITY, the highest message type
    "! @parameter ev_ser_err        | EV_SER_ERR, an error of the serial numbers
    METHODS simulate_confirm
      IMPORTING
        iv_lgnum                 TYPE clike
        it_conf                  TYPE STANDARD TABLE
        it_conf_exc              TYPE STANDARD TABLE OPTIONAL
        it_conf_serid            TYPE STANDARD TABLE OPTIONAL
        iv_wtcode                TYPE clike OPTIONAL
        iv_subst                 TYPE abap_bool DEFAULT abap_false
        iv_qname                 TYPE clike DEFAULT sy-uname
        iv_serial_no_check       TYPE abap_bool DEFAULT abap_false
        iv_catch_weight_no_check TYPE abap_bool DEFAULT abap_false
      EXPORTING
        ev_ok                    TYPE abap_bool
        ev_severity              TYPE ty_msgty
        ev_ser_err               TYPE abap_bool
        ev_is_error              TYPE abap_bool
        et_bapiret               TYPE bapirettab.

    "! Confirms an open warehouse task with what was done differently (/SCWM/TO_CONFIRM).
    "! One row of IT_CONF holds only what is given: NLPLA another destination bin,
    "! NLENR another destination handling unit (with D_CHG), VLENR another source
    "! handling unit, BATCHID another batch (iv_charg, the batch ID of the task's
    "! product and party entitled by /SCWM/CL_UI_STOCK_FIELDS->GET_BATCHID_BY_NO),
    "! NISTA and NDIFA the quantity moved as in confirm_quantity( ). An exception code
    "! is one row of IT_CONF_EXC for the same PAPOS, its business context and
    "! execution step as in confirm_quantity( ). Whether a change needs an exception
    "! code is the warehouse's configuration: the module says so - simulate_with_changes( )
    "! asks first. Another source bin is not offered: IT_CONF does not take it.
    "! @parameter iv_nlpla     | another destination bin (NLPLA)
    "! @parameter iv_nlenr     | another destination handling unit (NLENR, D_CHG)
    "! @parameter iv_vlenr     | another source handling unit (VLENR)
    "! @parameter iv_charg     | another batch of the task's product (BATCHID)
    "! @parameter iv_quantity  | the quantity moved, in the alternative unit of the task;
    "!                           not supplied: as planned, with iv_squit
    "! @parameter iv_unit      | its unit - when given, it has to be the task's ALTME
    "! @parameter iv_exccode   | exception code - needed when less was moved
    "! @parameter iv_exec_step | the execution step of the exception code - initial:
    "!                           01 for a handling unit task, 02 for a product task
    "! @parameter iv_squit     | abap_true: without iv_quantity, the planned quantity (SQUIT)
    "! @parameter ev_tanum     | another task in ET_LTAP_VB of the module - a follow-up
    "!                           task it created; initial where there is none
    METHODS confirm_with_changes
      IMPORTING
        iv_lgnum     TYPE clike
        iv_tanum     TYPE clike
        iv_nlpla     TYPE clike OPTIONAL
        iv_nlenr     TYPE clike OPTIONAL
        iv_vlenr     TYPE clike OPTIONAL
        iv_charg     TYPE clike OPTIONAL
        iv_quantity  TYPE numeric OPTIONAL
        iv_unit      TYPE clike OPTIONAL
        iv_exccode   TYPE clike OPTIONAL
        iv_exec_step TYPE clike OPTIONAL
        iv_squit     TYPE abap_bool DEFAULT abap_true
        iv_commit    TYPE abap_bool DEFAULT abap_false
      EXPORTING
        ev_tanum     TYPE string
        ev_is_error  TYPE abap_bool
        et_bapiret   TYPE bapirettab.

    "! Simulates confirm_with_changes( ): the same rows of IT_CONF and IT_CONF_EXC
    "! through /SCWM/TO_CONF_INT_SIMULATE (simulate_confirm( )) - nothing is posted
    "! @parameter ev_ok       | EV_OK of the module: the confirmation would be accepted
    "! @parameter ev_severity | EV_SEVERITY, the highest message type
    METHODS simulate_with_changes
      IMPORTING
        iv_lgnum     TYPE clike
        iv_tanum     TYPE clike
        iv_nlpla     TYPE clike OPTIONAL
        iv_nlenr     TYPE clike OPTIONAL
        iv_vlenr     TYPE clike OPTIONAL
        iv_charg     TYPE clike OPTIONAL
        iv_quantity  TYPE numeric OPTIONAL
        iv_unit      TYPE clike OPTIONAL
        iv_exccode   TYPE clike OPTIONAL
        iv_exec_step TYPE clike OPTIONAL
        iv_squit     TYPE abap_bool DEFAULT abap_true
      EXPORTING
        ev_ok        TYPE abap_bool
        ev_severity  TYPE ty_msgty
        ev_is_error  TYPE abap_bool
        et_bapiret   TYPE bapirettab.

    "! Creates the warehouse task of a bin denial for an open warehouse task
    "! (/SCWM/TO_CREATE_BIN_DENIAL)
    "! @parameter iv_anfme | the quantity denied, in iv_altme
    "! @parameter iv_altme | its unit, the alternative unit of the task
    "! @parameter iv_prsrc | the resource
    "! @parameter iv_repl  | IV_REPL of the module
    "! @parameter iv_huid  | IV_HUID of the module
    METHODS create_bin_denial
      IMPORTING
        iv_lgnum    TYPE clike
        iv_tanum    TYPE clike
        iv_anfme    TYPE numeric
        iv_altme    TYPE clike
        iv_prsrc    TYPE clike OPTIONAL
        iv_repl     TYPE any OPTIONAL
        iv_huid     TYPE any OPTIONAL
        iv_commit   TYPE abap_bool DEFAULT abap_false
      EXPORTING
        ev_is_error TYPE abap_bool
        et_bapiret  TYPE bapirettab.

    "! Reads the open warehouse tasks of a handling unit (/SCWM/TO_READ_HU)
    "! @parameter et_tasks | the open tasks (ET_ORDIM_O_SRC of the module)
    METHODS read_by_hu
      IMPORTING
        iv_lgnum   TYPE clike
        iv_huident TYPE clike
      EXPORTING
        et_tasks    TYPE ty_t_ordim_o
        ev_is_error TYPE abap_bool
        et_bapiret  TYPE bapirettab.

    "! Reads one warehouse task without a lock (/SCWM/TO_READ_SINGLE): its open
    "! part and every confirmed part - a task confirmed in several steps has
    "! several - with the serial numbers of the open part
    "! @parameter iv_read_from_db | abap_true: IV_READ_FROM_DB of the module
    "! @parameter es_ordim_o      | the open part (ES_ORDIM_O of the module)
    "! @parameter et_ordim_c      | the confirmed parts (ET_ORDIM_C of the module)
    "! @parameter et_ordim_os     | the serial numbers of the open part (ET_ORDIM_OS of the module)
    METHODS read_single
      IMPORTING
        iv_lgnum        TYPE clike
        iv_tanum        TYPE clike
        iv_read_from_db TYPE abap_bool DEFAULT abap_false
      EXPORTING
        es_ordim_o      TYPE ty_s_ordim_o
        et_ordim_c      TYPE ty_t_ordim_c
        et_ordim_os     TYPE ty_t_ordim_os
        ev_is_error     TYPE abap_bool
        et_bapiret      TYPE bapirettab.

    "! Verifies an exception code for a business context and an execution step
    "! (/SCWM/CL_EXCEPTION_APPL=>VERIFY_EXCEPTION_CODE). The exception object is
    "! the one of CREATE_EXCEPTION_OBJECT; nothing is processed
    "! @parameter is_appl_item_data | the item the code is for, e.g. the warehouse task
    "! @parameter ev_valid          | VALID of CS_EXCCODE: the code is allowed
    "! @parameter es_exccode        | the code as the method returns it (CS_EXCCODE)
    METHODS verify_exception_code
      IMPORTING
        iv_lgnum          TYPE clike
        iv_buscon         TYPE clike
        iv_execstep       TYPE clike
        iv_exccode        TYPE clike
        is_appl_item_data TYPE any
      EXPORTING
        ev_valid          TYPE abap_bool
        es_exccode        TYPE ty_s_exccode
        ev_is_error       TYPE abap_bool
        et_bapiret        TYPE bapirettab.

    "! Determines the next destination by the layout-oriented storage control
    "! (/SCWM/TROUTL_DET). The outputs are initial where the control has no
    "! intermediate destination. The messages of the log the module writes to
    "! (IO_PROT, a /SCWM/CL_LOG) are in et_bapiret
    "! @parameter iv_homve    | IV_HOMVE of the module
    "! @parameter iv_hutypgrp | handling unit type group
    "! @parameter is_huhdr    | the handling unit header, the structure of the parameter IS_HUHDR
    "! @parameter is_ordim_o  | the open warehouse task, the structure of the parameter IS_ORDIM_O
    "! @parameter ev_iprocty  | warehouse process type of the intermediate step
    METHODS determine_storage_control
      IMPORTING
        iv_lgnum    TYPE clike
        iv_vltyp    TYPE clike OPTIONAL
        iv_vlber    TYPE clike OPTIONAL
        iv_nltyp    TYPE clike OPTIONAL
        iv_nlber    TYPE clike OPTIONAL
        iv_nlpla    TYPE clike OPTIONAL
        iv_homve    TYPE clike OPTIONAL
        iv_hutypgrp TYPE clike OPTIONAL
        iv_row      TYPE i DEFAULT 0
        is_huhdr    TYPE any OPTIONAL
        is_ordim_o  TYPE any OPTIONAL
      EXPORTING
        ev_iltyp    TYPE string
        ev_ilber    TYPE string
        ev_ilpla    TYPE string
        ev_iprocty  TYPE string
        ev_is_error TYPE abap_bool
        et_bapiret  TYPE bapirettab.

    "! Passes open warehouse tasks of a resource to the resource execution
    "! control (/SCWM/REC_WT_CHANGE), which may change their sequence
    "! @parameter is_rsrc    | the resource, the structure of the parameter IS_RSRC
    "! @parameter it_ordim_o | the tasks, rows of the table of the parameter CT_ORDIM_O
    "! @parameter et_ordim_o | the tasks as the module returns them (CT_ORDIM_O)
    METHODS notify_resource_exec
      IMPORTING
        is_rsrc     TYPE any
        it_ordim_o  TYPE STANDARD TABLE
        iv_commit   TYPE abap_bool DEFAULT abap_false
      EXPORTING
        et_ordim_o  TYPE ty_t_ordim_o
        ev_is_error TYPE abap_bool
        et_bapiret  TYPE bapirettab.

    "! Reads open warehouse tasks (/SCWM/ORDIM_O) by ranges - an empty range does not restrict its field
    "! @parameter iv_lgnum    | the warehouse number - alone it selects the whole warehouse: add a range or iv_max_rows
    "! @parameter it_selopt   | ranges for any other field of /SCWM/ORDIM_O, by field name
    "! @parameter iv_max_rows | at most that many rows - 0: all, then a range is required
    "! @parameter et_data     | the open tasks
    METHODS read_open_list
      IMPORTING
        iv_lgnum     TYPE clike
        it_tanum     TYPE STANDARD TABLE OPTIONAL
        it_who       TYPE STANDARD TABLE OPTIONAL
        it_vlpla     TYPE STANDARD TABLE OPTIONAL
        it_nlpla     TYPE STANDARD TABLE OPTIONAL
        it_vlenr     TYPE STANDARD TABLE OPTIONAL
        it_nlenr     TYPE STANDARD TABLE OPTIONAL
        it_procty    TYPE STANDARD TABLE OPTIONAL
        it_selopt    TYPE zabaputil_cl_util_util_context=>ty_t_filter_multi OPTIONAL
        iv_max_rows  TYPE i DEFAULT 0
      EXPORTING
        et_data      TYPE ty_t_ordim_o
        ev_is_error  TYPE abap_bool
        et_bapiret   TYPE bapirettab.

    "! Reads confirmed warehouse tasks (/SCWM/ORDIM_C) by ranges - an empty range does not restrict its field
    "! @parameter iv_lgnum    | the warehouse number - alone it selects the whole warehouse: add a range or iv_max_rows
    "! @parameter it_selopt   | ranges for any other field of /SCWM/ORDIM_C, by field name
    "! @parameter iv_max_rows | at most that many rows - 0: all, then a range is required
    "! @parameter et_data     | the confirmed tasks
    METHODS read_confirmed_list
      IMPORTING
        iv_lgnum     TYPE clike
        it_tanum     TYPE STANDARD TABLE OPTIONAL
        it_who       TYPE STANDARD TABLE OPTIONAL
        it_vlpla     TYPE STANDARD TABLE OPTIONAL
        it_nlpla     TYPE STANDARD TABLE OPTIONAL
        it_vlenr     TYPE STANDARD TABLE OPTIONAL
        it_nlenr     TYPE STANDARD TABLE OPTIONAL
        it_procty    TYPE STANDARD TABLE OPTIONAL
        it_selopt    TYPE zabaputil_cl_util_util_context=>ty_t_filter_multi OPTIONAL
        iv_max_rows  TYPE i DEFAULT 0
      EXPORTING
        et_data      TYPE ty_t_ordim_c
        ev_is_error  TYPE abap_bool
        et_bapiret   TYPE bapirettab.

    "! Checks whether an open warehouse task exists for a handling unit (/SCWM/CHECK_OPEN_TO)
    "! @parameter iv_guid_hu | the GUID of the handling unit (GUID_HU of its header)
    "! @parameter ev_exists  | the parameter EV_EXIST: abap_true when a task is open
    METHODS check_open_task
      IMPORTING
        iv_lgnum    TYPE clike
        iv_guid_hu  TYPE simple
      EXPORTING
        ev_exists   TYPE abap_bool
        ev_is_error TYPE abap_bool
        et_bapiret  TYPE bapirettab.

ENDINTERFACE.
