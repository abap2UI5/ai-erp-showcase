"! EWM warehouse orders. All /SCWM/ objects are reached dynamically, so the class
"! activates in systems without EWM and fails only when it is called there.
"! A posting sets its warehouse number in the EWM transaction manager before the
"! module (ewm_set_lgnum( )) and cleans the manager up after a commit (ewm_finish( )).
INTERFACE zabaputil_if_bus_ewm_who
  PUBLIC.

    "! A message type: S, I, W, E, A or X
    TYPES ty_msgty TYPE c LENGTH 1.

    TYPES:
      "! A warehouse order: fields of /SCWM/WHO
      BEGIN OF ty_s_who,
        lgnum      TYPE c LENGTH 4,
        who        TYPE c LENGTH 10,
        status     TYPE c LENGTH 1,
        wcr        TYPE c LENGTH 4,
        hdr_procty TYPE c LENGTH 4,
        queue      TYPE c LENGTH 10,
        areawho    TYPE c LENGTH 4,
        wave       TYPE n LENGTH 10,
        rsrc       TYPE c LENGTH 18,
        processor  TYPE c LENGTH 12,
        lsd        TYPE p LENGTH 15 DECIMALS 0,
        topwhoid   TYPE c LENGTH 10,
        refwhoid   TYPE c LENGTH 10,
        flgwho     TYPE c LENGTH 1,
        flgto      TYPE c LENGTH 1,
        started_at TYPE p LENGTH 15 DECIMALS 0,
        created_by TYPE c LENGTH 12,
        created_at TYPE p LENGTH 15 DECIMALS 0,
      END OF ty_s_who.
    "! Warehouse orders
    TYPES ty_t_who TYPE STANDARD TABLE OF ty_s_who WITH EMPTY KEY.

    TYPES:
      "! A handling unit of a warehouse order: fields of /SCWM/WHOHU
      BEGIN OF ty_s_whohu,
        lgnum   TYPE c LENGTH 4,
        who     TYPE c LENGTH 10,
        hukng   TYPE n LENGTH 4,
        pmat    TYPE x LENGTH 16,
        huident TYPE c LENGTH 20,
        hutyp   TYPE c LENGTH 4,
        dstgrp  TYPE c LENGTH 10,
      END OF ty_s_whohu.
    "! Handling units of warehouse orders
    TYPES ty_t_whohu TYPE STANDARD TABLE OF ty_s_whohu WITH EMPTY KEY.

    TYPES:
      "! A resource: fields of /SCWM/RSRC
      BEGIN OF ty_s_rsrc,
        lgnum     TYPE c LENGTH 4,
        rsrc      TYPE c LENGTH 18,
        rsrc_type TYPE c LENGTH 4,
        rsrc_grp  TYPE c LENGTH 4,
        user_name TYPE c LENGTH 12,
        queue     TYPE c LENGTH 10,
        who       TYPE c LENGTH 10,
      END OF ty_s_rsrc.

    TYPES:
      "! A warehouse order that waits for a resource type: fields of /SCWM/WO_RSRC_TY
      BEGIN OF ty_s_wo_rsrc_ty,
        lgnum     TYPE c LENGTH 4,
        who       TYPE c LENGTH 10,
        rsrc_type TYPE c LENGTH 4,
        queue     TYPE c LENGTH 10,
        priority  TYPE i,
        lsd       TYPE p LENGTH 15 DECIMALS 0,
      END OF ty_s_wo_rsrc_ty.
    "! Warehouse orders that wait for a resource type
    TYPES ty_t_wo_rsrc_ty TYPE STANDARD TABLE OF ty_s_wo_rsrc_ty WITH EMPTY KEY.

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
      "! A wave: fields of /SCWM/WAVEHDR
      BEGIN OF ty_s_wavehdr,
        lgnum       TYPE c LENGTH 4,
        wave        TYPE n LENGTH 10,
        tmplt       TYPE n LENGTH 10,
        wave_type   TYPE c LENGTH 4,
        wave_cat    TYPE c LENGTH 4,
        status      TYPE c LENGTH 1,
        rel_method  TYPE c LENGTH 1,
        released_at TYPE p LENGTH 15 DECIMALS 0,
        released_by TYPE c LENGTH 12,
        created_at  TYPE p LENGTH 15 DECIMALS 0,
        created_by  TYPE c LENGTH 12,
        changed_at  TYPE p LENGTH 15 DECIMALS 0,
        changed_by  TYPE c LENGTH 12,
      END OF ty_s_wavehdr.
    "! Waves
    TYPES ty_t_wavehdr TYPE STANDARD TABLE OF ty_s_wavehdr WITH EMPTY KEY.

    TYPES:
      "! A wave item: fields of /SCWM/WAVEITM - with the key of the warehouse request item, as /SCWM/WAVE_RELEASE_EXT takes it
      BEGIN OF ty_s_waveitm,
        lgnum      TYPE c LENGTH 4,
        wave       TYPE n LENGTH 10,
        wave_itm   TYPE n LENGTH 6,
        rdoccat    TYPE c LENGTH 3,
        rdocid     TYPE x LENGTH 16,
        ritmid     TYPE x LENGTH 16,
        status     TYPE c LENGTH 1,
        created_at TYPE p LENGTH 15 DECIMALS 0,
        created_by TYPE c LENGTH 12,
        changed_at TYPE p LENGTH 15 DECIMALS 0,
        changed_by TYPE c LENGTH 12,
      END OF ty_s_waveitm.
    "! Wave items
    TYPES ty_t_waveitm TYPE STANDARD TABLE OF ty_s_waveitm WITH EMPTY KEY.

    "! Maintains the handling units assigned to a warehouse order (/SCWM/WHO_WHOHU_MAINT)
    "! @parameter iv_who   | warehouse order
    "! @parameter it_whohu | rows of /SCWM/TT_WHOHU_MAINT, the field UPDKZ names the action per row
    METHODS maintain_hus
      IMPORTING
        iv_lgnum    TYPE clike
        iv_who      TYPE clike
        it_whohu    TYPE STANDARD TABLE
        iv_commit   TYPE abap_bool DEFAULT abap_false
      EXPORTING
        ev_is_error TYPE abap_bool
        et_bapiret  TYPE bapirettab.

    "! Reads a warehouse order with its handling units (/SCWM/WHO_SELECT)
    "! @parameter es_who | the warehouse order (ES_WHO of the module)
    "! @parameter et_hus | its handling units (ET_WHOHU of the module)
    METHODS read
      IMPORTING
        iv_lgnum TYPE clike
        iv_who   TYPE clike
      EXPORTING
        es_who      TYPE ty_s_who
        et_hus      TYPE ty_t_whohu
        ev_is_error TYPE abap_bool
        et_bapiret  TYPE bapirettab.

    "! Selects the next warehouse order for a resource by its queues and assigns it (/SCWM/RSRC_WHO_SELECT)
    "! @parameter is_rsrc        | the resource, the structure of the parameter CS_RSRC (a /SCWM/RSRC row)
    "! @parameter iv_rfrsrc      | the parameter IV_RFRSRC, passed when it is not initial
    "! @parameter iv_norsrc_upd  | the parameter IV_NORSRC_UPD
    "! @parameter iv_man_wo_sel  | the parameter IV_MAN_WO_SEL
    "! @parameter iv_no_rec_call | the parameter IV_NO_REC_CALL
    "! @parameter iv_mon         | the parameter IV_MON
    "! @parameter it_wo_rsrc_ty  | rows of the parameter CT_WO_RSRC_TY, a table of exactly that type
    "! @parameter es_rsrc        | the resource after the call (CS_RSRC)
    "! @parameter et_wo_rsrc_ty  | the rows of the parameter CT_WO_RSRC_TY after the call
    METHODS select_for_resource
      IMPORTING
        is_rsrc        TYPE any
        iv_rfrsrc      TYPE clike OPTIONAL
        iv_norsrc_upd  TYPE abap_bool DEFAULT abap_false
        iv_man_wo_sel  TYPE abap_bool DEFAULT abap_false
        iv_no_rec_call TYPE abap_bool DEFAULT abap_false
        iv_mon         TYPE abap_bool DEFAULT abap_false
        it_wo_rsrc_ty  TYPE STANDARD TABLE OPTIONAL
        iv_commit      TYPE abap_bool DEFAULT abap_false
      EXPORTING
        es_rsrc        TYPE ty_s_rsrc
        et_wo_rsrc_ty  TYPE ty_t_wo_rsrc_ty
        ev_is_error    TYPE abap_bool
        et_bapiret     TYPE bapirettab.

    "! Reads a warehouse order with its handling units and warehouse tasks (/SCWM/WHO_GET).
    "! A returning parameter the module does not have leaves its parameter initial.
    "! @parameter iv_to      | abap_true reads the warehouse tasks as well (parameter IV_TO)
    "! @parameter es_who     | the warehouse order (ES_WHO of the module)
    "! @parameter et_hus     | its handling units (ET_WHOHU of the module)
    "! @parameter et_ordim_o | the open warehouse tasks (ET_ORDIM_O of the module)
    "! @parameter et_ordim_c | the confirmed warehouse tasks (ET_ORDIM_C of the module)
    METHODS get
      IMPORTING
        iv_lgnum    TYPE clike
        iv_who      TYPE clike
        iv_to       TYPE abap_bool DEFAULT abap_true
      EXPORTING
        es_who      TYPE ty_s_who
        et_hus      TYPE ty_t_whohu
        et_ordim_o  TYPE ty_t_ordim_o
        et_ordim_c  TYPE ty_t_ordim_c
        ev_is_error TYPE abap_bool
        et_bapiret  TYPE bapirettab.

    "! Changes the release status of a warehouse order, for example closes it (/SCWM/WHO_UPDATE)
    "! @parameter iv_release   | the parameter IV_RELEASE, passed when it is not initial
    "! @parameter iv_db_update | the parameter IV_DB_UPDATE: abap_true writes the change to the database
    METHODS update
      IMPORTING
        iv_lgnum     TYPE clike
        iv_who       TYPE clike
        iv_release   TYPE clike OPTIONAL
        iv_db_update TYPE abap_bool DEFAULT abap_true
        iv_commit    TYPE abap_bool DEFAULT abap_false
      EXPORTING
        ev_is_error  TYPE abap_bool
        et_bapiret   TYPE bapirettab.

    "! Locks a warehouse order (ENQUEUE_/SCWM/EWHO). A lock is neither committed nor rolled
    "! back, so there is no iv_commit: it is held until unlock( ) or as its scope says.
    "! @parameter iv_scope | the parameter _SCOPE of the lock module: 1, 2 (its default) or 3
    METHODS lock
      IMPORTING
        iv_lgnum    TYPE clike
        iv_who      TYPE clike
        iv_scope    TYPE clike DEFAULT '2'
      EXPORTING
        ev_is_error TYPE abap_bool
        et_bapiret  TYPE bapirettab.

    "! Releases the lock of a warehouse order (DEQUEUE_/SCWM/EWHO)
    "! @parameter iv_scope | the parameter _SCOPE of the lock module: 1, 2 or 3 (its default)
    METHODS unlock
      IMPORTING
        iv_lgnum    TYPE clike
        iv_who      TYPE clike
        iv_scope    TYPE clike DEFAULT '3'
      EXPORTING
        ev_is_error TYPE abap_bool
        et_bapiret  TYPE bapirettab.

    "! Selects waves and their items by ranges (/SCWM/WAVE_SELECT_EXT)
    "! @parameter iv_rdoccat | the document category of the warehouse requests in the waves,
    "!                        PDO for outbound delivery orders
    "! @parameter it_ranges  | one row per selection parameter of the module: name without the
    "!                        prefix IR_ (TMPLT, WAVE_TYPE, WAVE_CAT, STAT_CR, RELEASED_AT, ...)
    "!                        and its range. A name the module does not have is an error.
    "! @parameter et_waveitm | the wave items (ET_WAVEITM of the module)
    "! @parameter et_wavehdr | the waves (ET_WAVEHDR of the module) - empty
    "!                         where the module has no such parameter
    METHODS select_waves
      IMPORTING
        iv_lgnum    TYPE clike
        iv_rdoccat  TYPE clike DEFAULT 'PDO'
        it_ranges   TYPE zabaputil_cl_util_util_context=>ty_t_filter_multi
      EXPORTING
        et_waveitm  TYPE ty_t_waveitm
        et_wavehdr  TYPE ty_t_wavehdr
        ev_is_error TYPE abap_bool
        et_bapiret  TYPE bapirettab.

    "! Releases wave items - creates their warehouse tasks (/SCWM/WAVE_RELEASE_EXT).
    "! The module is called with IV_COMMIT_WORK = abap_false, so iv_commit decides on the
    "! commit; it may be called once per LUW, and it cleans up the transaction manager,
    "! so it has no place in a BAdI implementation.
    "! @parameter iv_rdoccat        | the document category of the warehouse requests, PDO for
    "!                               outbound delivery orders
    "! @parameter it_wave_itm       | the wave items, rows with fields named like those of
    "!                               /SCWM/S_WAVE_ITM - the rows select_waves( ) returns fit
    "! @parameter iv_immediate      | abap_true: release at once
    "! @parameter iv_release_single | abap_true: warehouse orders are created per wave, not
    "!                               for all waves of the call together
    "! @parameter et_ordim_o        | the warehouse tasks created (ET_ORDIM_O of the module)
    METHODS release_waves
      IMPORTING
        iv_lgnum          TYPE clike
        iv_rdoccat        TYPE clike DEFAULT 'PDO'
        it_wave_itm       TYPE STANDARD TABLE
        iv_immediate      TYPE abap_bool DEFAULT abap_true
        iv_release_single TYPE abap_bool OPTIONAL
        iv_commit         TYPE abap_bool DEFAULT abap_false
      EXPORTING
        et_ordim_o        TYPE ty_t_ordim_o
        ev_is_error       TYPE abap_bool
        et_bapiret        TYPE bapirettab.

    "! Puts waves on hold, so that they are not released (/SCWM/WAVE_HOLD_EXT) - their
    "! status becomes On Hold. The module is called with IV_COMMIT_WORK = abap_false
    "! where it has the parameter, so iv_commit decides on the commit.
    "! @parameter it_wave | the wave numbers
    METHODS hold_waves
      IMPORTING
        iv_lgnum    TYPE clike
        it_wave     TYPE string_table
        iv_commit   TYPE abap_bool DEFAULT abap_false
      EXPORTING
        ev_is_error TYPE abap_bool
        et_bapiret  TYPE bapirettab.

    "! Takes waves off hold (/SCWM/WAVE_UNHOLD_EXT) - their status goes back to Initial,
    "! so that they can be released. Only a wave on hold can be taken off hold. The
    "! module is called with IV_COMMIT_WORK = abap_false where it has the parameter,
    "! so iv_commit decides on the commit.
    "! @parameter it_wave | the wave numbers
    METHODS unhold_waves
      IMPORTING
        iv_lgnum    TYPE clike
        it_wave     TYPE string_table
        iv_commit   TYPE abap_bool DEFAULT abap_false
      EXPORTING
        ev_is_error TYPE abap_bool
        et_bapiret  TYPE bapirettab.

    "! Reads a wave (/SCWM/WAVE_READ_WAVE).
    "! A returning parameter the module does not have leaves its parameter initial.
    "! @parameter et_wavehdr  | the wave (ET_WAVEHDR of the module)
    "! @parameter et_waveitm  | its items (ET_WAVEITM of the module)
    "! @parameter ev_severity | the parameter EV_SEVERITY, the highest message type of the read
    METHODS read_wave
      IMPORTING
        iv_lgnum    TYPE clike
        iv_wave     TYPE clike
      EXPORTING
        et_wavehdr  TYPE ty_t_wavehdr
        et_waveitm  TYPE ty_t_waveitm
        ev_severity TYPE ty_msgty
        ev_is_error TYPE abap_bool
        et_bapiret  TYPE bapirettab.

    "! Removes a warehouse order from its resource, so that it goes back to its queue
    "! (/SCWM/RSRC_WHO_UNASSIGN). The warehouse order is read and locked first
    "! (/SCWM/WHO_SELECT with IV_LOCK_WHO); the lock is held until the commit.
    "! A warehouse order without a resource is an error message.
    METHODS unassign
      IMPORTING
        iv_lgnum    TYPE clike
        iv_who      TYPE clike
        iv_commit   TYPE abap_bool DEFAULT abap_false
      EXPORTING
        ev_is_error TYPE abap_bool
        et_bapiret  TYPE bapirettab.
    "! Reads warehouse orders (/SCWM/WHO) by ranges - an empty range does not restrict its field
    "! @parameter it_selopt   | ranges for any other field of /SCWM/WHO, by field name
    "! @parameter iv_max_rows | at most that many rows - 0: all, then a range is required
    "! @parameter et_data     | the warehouse orders
    METHODS read_list
      IMPORTING
        it_lgnum     TYPE STANDARD TABLE OPTIONAL
        it_who       TYPE STANDARD TABLE OPTIONAL
        it_status    TYPE STANDARD TABLE OPTIONAL
        it_queue     TYPE STANDARD TABLE OPTIONAL
        it_selopt    TYPE zabaputil_cl_util_util_context=>ty_t_filter_multi OPTIONAL
        iv_max_rows  TYPE i DEFAULT 0
      EXPORTING
        et_data      TYPE ty_t_who
        ev_is_error  TYPE abap_bool
        et_bapiret   TYPE bapirettab.

    "! Reads wave headers as the warehouse monitor reads them (/SCWM/WAVEHDR_O_MON), without
    "! its selection screen
    "! @parameter iv_variant | a selection variant of the monitor node - initial: none
    "! @parameter et_data    | the waves (ET_DATA of the module, its fields named like those of /SCWM/WAVEHDR)
    METHODS read_monitor_waves
      IMPORTING
        iv_lgnum    TYPE clike
        iv_variant  TYPE clike OPTIONAL
      EXPORTING
        et_data     TYPE ty_t_wavehdr
        ev_is_error TYPE abap_bool
        et_bapiret  TYPE bapirettab.

ENDINTERFACE.
