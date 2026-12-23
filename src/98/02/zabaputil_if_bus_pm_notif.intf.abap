INTERFACE zabaputil_if_bus_pm_notif
  PUBLIC.

    TYPES:
      "! The header of a maintenance notification: fields of BAPI2080_NOTHDRE
      BEGIN OF ty_s_nothdre,
        notif_no    TYPE c LENGTH 12,
        notif_type  TYPE c LENGTH 2,
        short_text  TYPE c LENGTH 40,
        priotype    TYPE c LENGTH 2,
        priority    TYPE c LENGTH 1,
        equipment   TYPE c LENGTH 18,
        funct_loc   TYPE c LENGTH 40,
        assembly    TYPE c LENGTH 18,
        serialno    TYPE c LENGTH 18,
        material    TYPE c LENGTH 18,
        orderid     TYPE c LENGTH 12,
        created_by  TYPE c LENGTH 12,
        created_on  TYPE d,
        changed_by  TYPE c LENGTH 12,
        changed_on  TYPE d,
        notif_date  TYPE d,
        notiftime   TYPE t,
        reportedby  TYPE c LENGTH 12,
        desstdate   TYPE d,
        dessttime   TYPE t,
        desenddate  TYPE d,
        desendtm    TYPE t,
        strmlfndate TYPE d,
        strmlfntime TYPE t,
        endmlfndate TYPE d,
        endmlfntime TYPE t,
        breakdown   TYPE c LENGTH 1,
        downtime    TYPE f,
        unit        TYPE c LENGTH 3,
        code_group  TYPE c LENGTH 8,
        coding      TYPE c LENGTH 4,
        catprofile  TYPE c LENGTH 9,
        planplant   TYPE c LENGTH 4,
        plangroup   TYPE c LENGTH 3,
        maintplant  TYPE c LENGTH 4,
        maintloc    TYPE c LENGTH 10,
        maintroom   TYPE c LENGTH 8,
        plsectn     TYPE c LENGTH 3,
        pm_wkctr    TYPE n LENGTH 8,
        compdate    TYPE d,
        comptime    TYPE t,
        sys_status  TYPE c LENGTH 40,
        userstatus  TYPE c LENGTH 40,
        object_no   TYPE c LENGTH 22,
        division    TYPE c LENGTH 2,
        sales_org   TYPE c LENGTH 4,
        distr_chan  TYPE c LENGTH 2,
        bus_area    TYPE c LENGTH 4,
        costcenter  TYPE c LENGTH 10,
        comp_code   TYPE c LENGTH 4,
        co_area     TYPE c LENGTH 4,
      END OF ty_s_nothdre.

    TYPES:
      "! An item of a maintenance notification: fields of BAPI2080_NOTITEME
      BEGIN OF ty_s_notiteme,
        notif_no     TYPE c LENGTH 12,
        item_key     TYPE n LENGTH 4,
        item_sort_no TYPE n LENGTH 4,
        descript     TYPE c LENGTH 40,
        d_cat_typ    TYPE c LENGTH 1,
        d_codegrp    TYPE c LENGTH 8,
        d_code       TYPE c LENGTH 4,
        dl_cat_typ   TYPE c LENGTH 1,
        dl_codegrp   TYPE c LENGTH 8,
        dl_code      TYPE c LENGTH 4,
        stxt_grpcd   TYPE c LENGTH 40,
        txt_probcd   TYPE c LENGTH 40,
        txt_grpcd    TYPE c LENGTH 40,
        txt_objptcd  TYPE c LENGTH 40,
        assembly     TYPE c LENGTH 18,
        delete_flag  TYPE c LENGTH 1,
        created_by   TYPE c LENGTH 12,
        created_date TYPE d,
        changed_by   TYPE c LENGTH 12,
        changed_date TYPE d,
        long_text    TYPE c LENGTH 1,
      END OF ty_s_notiteme.
    "! Items of a maintenance notification
    TYPES ty_t_notiteme TYPE STANDARD TABLE OF ty_s_notiteme WITH EMPTY KEY.

    TYPES:
      "! A task of a maintenance notification: fields of BAPI2080_NOTTASKE
      BEGIN OF ty_s_nottaske,
        notif_no         TYPE c LENGTH 12,
        task_key         TYPE n LENGTH 4,
        task_sort_no     TYPE n LENGTH 4,
        task_text        TYPE c LENGTH 40,
        task_cat_typ     TYPE c LENGTH 1,
        task_codegrp     TYPE c LENGTH 8,
        task_code        TYPE c LENGTH 4,
        txt_taskgrp      TYPE c LENGTH 40,
        txt_taskcd       TYPE c LENGTH 40,
        plnd_start_date  TYPE d,
        plnd_start_time  TYPE t,
        plnd_end_date    TYPE d,
        plnd_end_time    TYPE t,
        carried_out_by   TYPE c LENGTH 12,
        carried_out_date TYPE d,
        carried_out_time TYPE t,
        partn_role       TYPE c LENGTH 2,
        partner          TYPE c LENGTH 12,
        item_key         TYPE n LENGTH 4,
        item_sort_no     TYPE n LENGTH 4,
        status           TYPE c LENGTH 40,
        user_status      TYPE c LENGTH 40,
        object_no        TYPE c LENGTH 22,
        delete_flag      TYPE c LENGTH 1,
        created_by       TYPE c LENGTH 12,
        created_date     TYPE d,
        changed_by       TYPE c LENGTH 12,
        changed_date     TYPE d,
        long_text        TYPE c LENGTH 1,
      END OF ty_s_nottaske.
    "! Tasks of a maintenance notification
    TYPES ty_t_nottaske TYPE STANDARD TABLE OF ty_s_nottaske WITH EMPTY KEY.

    TYPES:
      "! The header of a notification: fields of QMEL
      BEGIN OF ty_s_qmel,
        qmnum     TYPE c LENGTH 12,
        qmart     TYPE c LENGTH 2,
        qmtxt     TYPE c LENGTH 40,
        artpr     TYPE c LENGTH 2,
        priok     TYPE c LENGTH 1,
        ernam     TYPE c LENGTH 12,
        erdat     TYPE d,
        aenam     TYPE c LENGTH 12,
        aedat     TYPE d,
        mzeit     TYPE t,
        qmdat     TYPE d,
        qmnam     TYPE c LENGTH 12,
        strmn     TYPE d,
        strur     TYPE t,
        ltrmn     TYPE d,
        ltrur     TYPE t,
        aufnr     TYPE c LENGTH 12,
        matnr     TYPE c LENGTH 40,
        matkl     TYPE c LENGTH 9,
        kunum     TYPE c LENGTH 10,
        lifnum    TYPE c LENGTH 10,
        charg     TYPE c LENGTH 10,
        ebeln     TYPE c LENGTH 10,
        ebelp     TYPE n LENGTH 5,
        mjahr     TYPE n LENGTH 4,
        mblnr     TYPE c LENGTH 10,
        mblpo     TYPE n LENGTH 4,
        prueflos  TYPE n LENGTH 12,
        vbeln     TYPE c LENGTH 10,
        ls_kdauf  TYPE c LENGTH 10,
        ls_kdpos  TYPE n LENGTH 6,
        ls_vbeln  TYPE c LENGTH 10,
        ls_posnr  TYPE n LENGTH 6,
        mawerk    TYPE c LENGTH 4,
        objnr     TYPE c LENGTH 22,
        qmkat     TYPE c LENGTH 1,
        qmgrp     TYPE c LENGTH 8,
        qmcod     TYPE c LENGTH 4,
        rkmng     TYPE p LENGTH 13 DECIMALS 3,
        mgein     TYPE c LENGTH 3,
        bzmng     TYPE p LENGTH 13 DECIMALS 3,
        mgfrd     TYPE p LENGTH 13 DECIMALS 3,
        mgeig     TYPE p LENGTH 13 DECIMALS 3,
        serialnr  TYPE c LENGTH 18,
        qmdab     TYPE d,
        qmzab     TYPE t,
        bezdt     TYPE d,
        bezur     TYPE t,
        rbnr      TYPE c LENGTH 9,
        arbpl     TYPE n LENGTH 8,
        arbplwerk TYPE c LENGTH 4,
      END OF ty_s_qmel.
    "! Headers of notifications
    TYPES ty_t_qmel TYPE STANDARD TABLE OF ty_s_qmel WITH EMPTY KEY.

    "! Creates and saves a maintenance notification (BAPI_ALM_NOTIF_CREATE + _SAVE)
    "! @parameter iv_qmart  | notification type
    "! @parameter is_header | SHORT_TEXT, EQUIPMENT, FUNCT_LOC, PRIORITY, ...
    "!                        (fields named like those of BAPI2080_NOTHDRI)
    "! @parameter it_item | rows with fields named like those of BAPI2080_NOTITEMI
    METHODS create
      IMPORTING
        iv_qmart    TYPE clike
        is_header   TYPE any
        it_item     TYPE STANDARD TABLE OPTIONAL
        iv_commit   TYPE abap_bool DEFAULT abap_false
      EXPORTING
        ev_qmnum    TYPE string
        ev_is_error TYPE abap_bool
        et_bapiret  TYPE bapirettab.

    "! Reads a maintenance notification (BAPI_ALM_NOTIF_GET_DETAIL)
    "! @parameter es_header | the header
    "! @parameter et_item | the items
    "! @parameter et_task | the tasks
    METHODS read
      IMPORTING
        iv_qmnum    TYPE clike
      EXPORTING
        es_header   TYPE ty_s_nothdre
        et_item     TYPE ty_t_notiteme
        et_task     TYPE ty_t_nottaske
        ev_is_error TYPE abap_bool
        et_bapiret  TYPE bapirettab.

    "! Changes the header of a notification and saves it (BAPI_ALM_NOTIF_DATA_MODIFY + _SAVE)
    "! @parameter is_header | fields named like those of BAPI2080_NOTHDRI
    "! @parameter is_headerx | fields named like those of BAPI2080_NOTHDRI_X
    METHODS change
      IMPORTING
        iv_qmnum    TYPE clike
        is_header   TYPE any
        is_headerx  TYPE any
        iv_commit   TYPE abap_bool DEFAULT abap_false
      EXPORTING
        ev_is_error TYPE abap_bool
        et_bapiret  TYPE bapirettab.

    "! Completes a task of a notification and saves it (BAPI_ALM_NOTIF_TASK_COMPLETE + _SAVE)
    METHODS complete_task
      IMPORTING
        iv_qmnum    TYPE clike
        iv_task_key TYPE clike
        iv_commit   TYPE abap_bool DEFAULT abap_false
      EXPORTING
        ev_is_error TYPE abap_bool
        et_bapiret  TYPE bapirettab.

    "! Completes a notification and saves it (BAPI_ALM_NOTIF_CLOSE + _SAVE)
    METHODS close
      IMPORTING
        iv_qmnum    TYPE clike
        iv_date     TYPE d DEFAULT sy-datum
        iv_time     TYPE t DEFAULT sy-uzeit
        iv_commit   TYPE abap_bool DEFAULT abap_false
      EXPORTING
        ev_is_error TYPE abap_bool
        et_bapiret  TYPE bapirettab.


    "! Sets a task of a notification to successful and saves it (BAPI_ALM_NOTIF_TASK_SUCCESS + _SAVE)
    METHODS set_task_success
      IMPORTING
        iv_qmnum    TYPE clike
        iv_task_key TYPE clike
        iv_spras    TYPE clike DEFAULT sy-langu
        iv_commit   TYPE abap_bool DEFAULT abap_false
      EXPORTING
        ev_is_error TYPE abap_bool
        et_bapiret  TYPE bapirettab.

    "! Reads notification headers (QMEL) by ranges - an empty range does not restrict its field
    "! @parameter it_selopt   | ranges for any other field of QMEL, by field name
    "! @parameter iv_max_rows | at most that many rows - 0: all, then a range is required
    "! @parameter et_qmel | the headers
    METHODS read_list
      IMPORTING
        it_qmnum     TYPE STANDARD TABLE OPTIONAL
        it_qmart     TYPE STANDARD TABLE OPTIONAL
        it_erdat     TYPE STANDARD TABLE OPTIONAL
        it_qmdat     TYPE STANDARD TABLE OPTIONAL
        it_selopt    TYPE zabaputil_cl_util_util_context=>ty_t_filter_multi OPTIONAL
        iv_max_rows  TYPE i DEFAULT 0
      EXPORTING
        et_qmel      TYPE ty_t_qmel
        ev_is_error  TYPE abap_bool
        et_bapiret   TYPE bapirettab.

ENDINTERFACE.
