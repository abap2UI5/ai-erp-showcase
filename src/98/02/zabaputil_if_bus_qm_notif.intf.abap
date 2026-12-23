INTERFACE zabaputil_if_bus_qm_notif
  PUBLIC.

    TYPES:
      "! The header of a quality notification: fields of BAPI2078_NOTHDRE
      BEGIN OF ty_s_nothdre,
        notif_no        TYPE c LENGTH 12,
        notif_type      TYPE c LENGTH 2,
        short_text      TYPE c LENGTH 40,
        priotype        TYPE c LENGTH 2,
        priority        TYPE c LENGTH 1,
        created_by      TYPE c LENGTH 12,
        created_on      TYPE d,
        changed_by      TYPE c LENGTH 12,
        changed_on      TYPE d,
        notif_date      TYPE d,
        notiftime       TYPE t,
        reportedby      TYPE c LENGTH 12,
        desstdate       TYPE d,
        dessttime       TYPE t,
        desenddate      TYPE d,
        desendtm        TYPE t,
        material        TYPE c LENGTH 18,
        material_long   TYPE c LENGTH 40,
        material_plant  TYPE c LENGTH 4,
        batch           TYPE c LENGTH 10,
        cust_no         TYPE c LENGTH 10,
        vend_no         TYPE c LENGTH 10,
        sales_ord       TYPE c LENGTH 10,
        s_ord_item      TYPE n LENGTH 6,
        pur_doc         TYPE c LENGTH 10,
        pur_item        TYPE n LENGTH 5,
        mat_doc         TYPE c LENGTH 10,
        mat_doc_year    TYPE n LENGTH 4,
        mat_doc_item    TYPE n LENGTH 4,
        prod_order      TYPE c LENGTH 12,
        insp_lot        TYPE n LENGTH 12,
        quant_complaint TYPE p LENGTH 13 DECIMALS 3,
        qty_unit        TYPE c LENGTH 3,
        code_group      TYPE c LENGTH 8,
        coding          TYPE c LENGTH 4,
        catprofile      TYPE c LENGTH 9,
        compdate        TYPE d,
        comptime        TYPE t,
        sys_status      TYPE c LENGTH 40,
        userstatus      TYPE c LENGTH 40,
        object_no       TYPE c LENGTH 22,
        division        TYPE c LENGTH 2,
        sales_org       TYPE c LENGTH 4,
        distr_chan      TYPE c LENGTH 2,
      END OF ty_s_nothdre.

    TYPES:
      "! A defect item of a quality notification: fields of BAPI2078_NOTITEME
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
    "! Defect items of a quality notification
    TYPES ty_t_notiteme TYPE STANDARD TABLE OF ty_s_notiteme WITH EMPTY KEY.

    TYPES:
      "! A task of a quality notification: fields of BAPI2078_NOTTASKE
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
    "! Tasks of a quality notification
    TYPES ty_t_nottaske TYPE STANDARD TABLE OF ty_s_nottaske WITH EMPTY KEY.

    TYPES:
      "! A code of a catalog with its texts: fields of QAICA
      BEGIN OF ty_s_qaica,
        satzart    TYPE c LENGTH 3,
        katalogart TYPE c LENGTH 1,
        codegruppe TYPE c LENGTH 8,
        code       TYPE c LENGTH 4,
        kurztextgr TYPE c LENGTH 40,
        kurztextcd TYPE c LENGTH 40,
        bewertung  TYPE c LENGTH 1,
        fehlklasse TYPE c LENGTH 2,
      END OF ty_s_qaica.
    "! Codes of a catalog
    TYPES ty_t_qaica TYPE STANDARD TABLE OF ty_s_qaica WITH EMPTY KEY.

    TYPES:
      "! A row of the error table of the catalog module: fields of QIERR
      BEGIN OF ty_s_qierr,
        satzart TYPE c LENGTH 3,
        msgid   TYPE c LENGTH 20,
        msgty   TYPE c LENGTH 1,
        msgno   TYPE n LENGTH 3,
        msgv1   TYPE c LENGTH 50,
        msgv2   TYPE c LENGTH 50,
        msgv3   TYPE c LENGTH 50,
        msgv4   TYPE c LENGTH 50,
      END OF ty_s_qierr.
    "! The error table of the catalog module
    TYPES ty_t_qierr TYPE STANDARD TABLE OF ty_s_qierr WITH EMPTY KEY.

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

    TYPES:
      "! An active status of a notification: OBJNR and STAT of JEST, the number of the
      "! notification (QMNUM of QMEL) and the texts of the status (TXT04 and TXT30 of TJ02T)
      BEGIN OF ty_s_jest,
        qmnum TYPE c LENGTH 12,
        objnr TYPE c LENGTH 22,
        stat  TYPE c LENGTH 5,
        txt04 TYPE c LENGTH 4,
        txt30 TYPE c LENGTH 30,
      END OF ty_s_jest.
    "! Active statuses of notifications
    TYPES ty_t_jest TYPE STANDARD TABLE OF ty_s_jest WITH EMPTY KEY.

    "! Creates and saves a quality notification (BAPI_QUALNOT_CREATE + _SAVE)
    "! @parameter is_header | SHORT_TEXT, MATERIAL, PLANT, BATCH, ...
    "!                        (fields named like those of BAPI2078_NOTHDRI)
    "! @parameter it_item   | the defects: D_CODEGRP, D_CODE, DESCRIPT, ...
    "!                        (rows with fields named like those of BAPI2078_NOTITEMI)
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

    "! Reads a quality notification (BAPI_QUALNOT_GETDETAIL)
    "! @parameter es_header | the header
    "! @parameter et_item | the defect items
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

    "! Adds defects to a quality notification and saves it (BAPI_QUALNOT_ADD_DATA + _SAVE)
    "! @parameter it_item | rows with fields named like those of BAPI2078_NOTITEMI
    METHODS add_defects
      IMPORTING
        iv_qmnum    TYPE clike
        it_item     TYPE STANDARD TABLE
        iv_commit   TYPE abap_bool DEFAULT abap_false
      EXPORTING
        ev_is_error TYPE abap_bool
        et_bapiret  TYPE bapirettab.


    "! Reads the code groups and codes of a catalog with their texts (QIRF_SEND_CATALOG_DATA2)
    "! @parameter iv_catalog_type | I_CATALOG_TYPE of the module
    "! @parameter iv_catalog      | I_CATALOG of the module
    "! @parameter et_qaica        | the codes
    "! @parameter et_qierr        | the error table of the module, as it returns it
    METHODS read_catalog_codes
      IMPORTING
        iv_catalog_type TYPE clike
        iv_catalog      TYPE clike
        iv_spras        TYPE clike DEFAULT sy-langu
      EXPORTING
        et_qaica        TYPE ty_t_qaica
        et_qierr        TYPE ty_t_qierr
        ev_is_error     TYPE abap_bool
        et_bapiret      TYPE bapirettab.

    "! Reads notification headers (QMEL) by ranges - an empty range does not restrict its field
    "! @parameter it_selopt   | ranges for any other field of QMEL, by field name
    "! @parameter iv_max_rows | at most that many rows - 0: all, then a range is required
    "! @parameter et_qmel | the headers
    METHODS read_list
      IMPORTING
        it_qmnum     TYPE STANDARD TABLE OPTIONAL
        it_qmart     TYPE STANDARD TABLE OPTIONAL
        it_matnr     TYPE STANDARD TABLE OPTIONAL
        it_erdat     TYPE STANDARD TABLE OPTIONAL
        it_selopt    TYPE zabaputil_cl_util_util_context=>ty_t_filter_multi OPTIONAL
        iv_max_rows  TYPE i DEFAULT 0
      EXPORTING
        et_qmel      TYPE ty_t_qmel
        ev_is_error  TYPE abap_bool
        et_bapiret   TYPE bapirettab.

    "! Puts a quality notification in process and saves it (BAPI_QUALNOT_RELSTAT + _SAVE)
    METHODS put_in_process
      IMPORTING
        iv_qmnum    TYPE clike
        iv_commit   TYPE abap_bool DEFAULT abap_false
      EXPORTING
        ev_is_error TYPE abap_bool
        et_bapiret  TYPE bapirettab.

    "! Completes a quality notification (BAPI_ALM_NOTIF_CLOSE + _SAVE)
    METHODS close
      IMPORTING
        iv_qmnum    TYPE clike
        iv_commit   TYPE abap_bool DEFAULT abap_false
      EXPORTING
        ev_is_error TYPE abap_bool
        et_bapiret  TYPE bapirettab.

    "! Reads the active system statuses of many notifications in one call (JEST of the
    "! object numbers of QMEL, texts of TJ02T) - for a list, instead of one read per notification
    "! @parameter it_qmnum  | range of the notification numbers - required, an empty one reads nothing
    "! @parameter iv_spras  | the language of the status texts
    "! @parameter et_status | the active system statuses, several per notification
    METHODS read_status_list
      IMPORTING
        it_qmnum    TYPE STANDARD TABLE
        iv_spras    TYPE clike DEFAULT sy-langu
      EXPORTING
        et_status   TYPE ty_t_jest
        ev_is_error TYPE abap_bool
        et_bapiret  TYPE bapirettab.

    "! Reads the defect items of many notifications in one call (QMFE with the code texts
    "! of QPCT) - for a list, instead of one read per notification. Deleted items are left out.
    "! @parameter it_qmnum | range of the notification numbers - required, an empty one reads nothing
    "! @parameter iv_spras | the language of the code texts
    "! @parameter et_item  | the defect items
    METHODS read_items_list
      IMPORTING
        it_qmnum    TYPE STANDARD TABLE
        iv_spras    TYPE clike DEFAULT sy-langu
      EXPORTING
        et_item     TYPE ty_t_notiteme
        ev_is_error TYPE abap_bool
        et_bapiret  TYPE bapirettab.

ENDINTERFACE.
