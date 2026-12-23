INTERFACE zabaputil_if_bus_pp_kanban
  PUBLIC.

    TYPES:
      "! A kanban control cycle: fields of PKHD
      BEGIN OF ty_s_pkhd,
        pknum      TYPE c LENGTH 7,
        matnr      TYPE c LENGTH 40,
        werks      TYPE c LENGTH 4,
        prvbe      TYPE c LENGTH 10,
        behaz      TYPE n LENGTH 3,
        behmg      TYPE p LENGTH 13 DECIMALS 3,
        verid      TYPE c LENGTH 4,
        sigaz      TYPE n LENGTH 3,
        rgver      TYPE c LENGTH 3,
        pkosa      TYPE c LENGTH 12,
        pkste      TYPE c LENGTH 4,
        berkz      TYPE c LENGTH 1,
        lgnum      TYPE c LENGTH 3,
        lgtyp      TYPE c LENGTH 3,
        lgpla      TYPE c LENGTH 10,
        nkdyn      TYPE c LENGTH 1,
        pkstf      TYPE c LENGTH 4,
        pkstu      TYPE c LENGTH 4,
        lifnr      TYPE c LENGTH 10,
        ekorg      TYPE c LENGTH 4,
        ebeln      TYPE c LENGTH 10,
        ebelp      TYPE n LENGTH 5,
        pkbht      TYPE c LENGTH 40,
        umlgo      TYPE c LENGTH 4,
        meins      TYPE c LENGTH 3,
        rksta      TYPE c LENGTH 1,
        kostl      TYPE c LENGTH 10,
        pkumw      TYPE c LENGTH 4,
        pkadr      TYPE c LENGTH 10,
        pksfg      TYPE c LENGTH 4,
        pklog      TYPE c LENGTH 1,
        alsmg      TYPE p LENGTH 13 DECIMALS 3,
        ablad      TYPE c LENGTH 25,
        kcart      TYPE c LENGTH 1,
        pkrmg      TYPE p LENGTH 13 DECIMALS 3,
        pkfmg      TYPE p LENGTH 13 DECIMALS 3,
        kcprf      TYPE c LENGTH 4,
        vbeln      TYPE c LENGTH 10,
        vbelp      TYPE n LENGTH 6,
        pabprf     TYPE c LENGTH 4,
        packv      TYPE c LENGTH 22,
        anzlt      TYPE n LENGTH 3,
        zpunkt     TYPE c LENGTH 4,
        lcm_status TYPE c LENGTH 1,
        cre_date   TYPE d,
        rls_date   TYPE d,
        obs_date   TYPE d,
      END OF ty_s_pkhd.
    "! Kanban control cycles
    TYPES ty_t_pkhd TYPE STANDARD TABLE OF ty_s_pkhd WITH EMPTY KEY.

    TYPES:
      "! A kanban container with its status: fields of PKPS
      BEGIN OF ty_s_pkps,
        pkkey  TYPE n LENGTH 10,
        pknum  TYPE c LENGTH 7,
        pkpos  TYPE n LENGTH 3,
        pkbst  TYPE c LENGTH 1,
        pkimg  TYPE p LENGTH 13 DECIMALS 3,
        saedt  TYPE d,
        saeuz  TYPE t,
        sadt2  TYPE d,
        sauz2  TYPE t,
        plnum  TYPE c LENGTH 10,
        aufnr  TYPE c LENGTH 12,
        posnr  TYPE n LENGTH 4,
        ebeln  TYPE c LENGTH 10,
        ebelp  TYPE n LENGTH 5,
        etenr  TYPE n LENGTH 4,
        rsnum  TYPE n LENGTH 10,
        rspos  TYPE n LENGTH 4,
        tbnum  TYPE n LENGTH 10,
        tbpos  TYPE n LENGTH 4,
        spkkz  TYPE c LENGTH 1,
        mblnr  TYPE c LENGTH 10,
        mblpo  TYPE n LENGTH 4,
        pklkz  TYPE c LENGTH 1,
        pkbmg  TYPE p LENGTH 13 DECIMALS 3,
        pkbsa  TYPE c LENGTH 1,
        pabnum TYPE c LENGTH 10,
        pabpos TYPE n LENGTH 4,
        pkgpzg TYPE p LENGTH 15 DECIMALS 0,
        hdflg  TYPE c LENGTH 1,
        etens  TYPE n LENGTH 4,
        zpunkt TYPE c LENGTH 4,
        prtnr  TYPE n LENGTH 10,
        vbeln  TYPE c LENGTH 10,
        vbelp  TYPE n LENGTH 6,
      END OF ty_s_pkps.
    "! Kanban containers
    TYPES ty_t_pkps TYPE STANDARD TABLE OF ty_s_pkps WITH EMPTY KEY.

    TYPES:
      "! A container after the status change, with the replenishment element and the message: fields of BAPI1075_3
      BEGIN OF ty_s_result,
        kanban_id          TYPE n LENGTH 10,
        ctrlcyc_no         TYPE c LENGTH 7,
        kanban_no          TYPE n LENGTH 3,
        material           TYPE c LENGTH 18,
        plant              TYPE c LENGTH 4,
        supplyarea         TYPE c LENGTH 10,
        status             TYPE c LENGTH 1,
        statustext         TYPE c LENGTH 6,
        kanban_qty         TYPE p LENGTH 13 DECIMALS 3,
        base_uom           TYPE c LENGTH 3,
        base_uom_iso       TYPE c LENGTH 3,
        statusdate         TYPE d,
        statustime         TYPE t,
        plannedorder_num   TYPE c LENGTH 10,
        orderid            TYPE c LENGTH 12,
        purch_no           TYPE c LENGTH 10,
        reserv_no          TYPE n LENGTH 10,
        sumjitcall         TYPE c LENGTH 10,
        sumjitcall_item    TYPE n LENGTH 4,
        mat_doc            TYPE c LENGTH 10,
        type               TYPE c LENGTH 1,
        id                 TYPE c LENGTH 20,
        number             TYPE n LENGTH 3,
        message            TYPE c LENGTH 220,
        message_v1         TYPE c LENGTH 50,
        message_v2         TYPE c LENGTH 50,
        message_v3         TYPE c LENGTH 50,
        message_v4         TYPE c LENGTH 50,
        material_external  TYPE c LENGTH 40,
        material_guid      TYPE c LENGTH 32,
        material_version   TYPE c LENGTH 10,
        packinstrid        TYPE c LENGTH 20,
        number_loadcarrier TYPE n LENGTH 3,
        material_long      TYPE c LENGTH 40,
      END OF ty_s_result.
    "! Containers after the status change
    TYPES ty_t_result TYPE STANDARD TABLE OF ty_s_result WITH EMPTY KEY.

    "! Reads kanban control cycles (PKHD) by ranges - an empty range does not restrict its field
    "! @parameter it_selopt   | ranges for any other field of PKHD, by field name
    "! @parameter iv_max_rows | at most that many rows - 0: all, then a range is required
    "! @parameter et_pkhd | the control cycles
    METHODS read_cycles_list
      IMPORTING
        it_pknum     TYPE STANDARD TABLE OPTIONAL
        it_matnr     TYPE STANDARD TABLE OPTIONAL
        it_werks     TYPE STANDARD TABLE OPTIONAL
        it_prvbe     TYPE STANDARD TABLE OPTIONAL
        it_selopt    TYPE zabaputil_cl_util_util_context=>ty_t_filter_multi OPTIONAL
        iv_max_rows  TYPE i DEFAULT 0
      EXPORTING
        et_pkhd      TYPE ty_t_pkhd
        ev_is_error  TYPE abap_bool
        et_bapiret   TYPE bapirettab.

    "! Reads kanban containers with their status (PKPS) by ranges - an empty range does not restrict its field
    "! @parameter it_selopt   | ranges for any other field of PKPS, by field name
    "! @parameter iv_max_rows | at most that many rows - 0: all, then a range is required
    "! @parameter et_pkps | the containers
    METHODS read_list
      IMPORTING
        it_pkkey     TYPE STANDARD TABLE OPTIONAL
        it_pknum     TYPE STANDARD TABLE OPTIONAL
        it_pkbst     TYPE STANDARD TABLE OPTIONAL
        it_selopt    TYPE zabaputil_cl_util_util_context=>ty_t_filter_multi OPTIONAL
        iv_max_rows  TYPE i DEFAULT 0
      EXPORTING
        et_pkps      TYPE ty_t_pkps
        ev_is_error  TYPE abap_bool
        et_bapiret   TYPE bapirettab.

    "! Sets the status of a kanban container (BAPI_KANBAN_CHANGESTATUS) - empty, full,
    "! or the next status of the control cycle when iv_pkbst is initial
    "! @parameter iv_pkkey | the container (kanban ID number)
    "! @parameter iv_pkbst | the status to set - initial: the next status in the sequence
    "! @parameter iv_pkimg | the actual quantity, when it differs from the kanban quantity
    "! @parameter iv_meins | the base unit of measure of iv_pkimg (ACTUALQUANTITY-BASE_UOM)
    "! @parameter et_result | the containers changed, with their new status and replenishment element
    METHODS set_status
      IMPORTING
        iv_pkkey    TYPE clike
        iv_pkbst    TYPE clike OPTIONAL
        iv_pkimg    TYPE numeric OPTIONAL
        iv_meins    TYPE clike OPTIONAL
        iv_commit   TYPE abap_bool DEFAULT abap_false
      EXPORTING
        et_result   TYPE ty_t_result
        ev_is_error TYPE abap_bool
        et_bapiret  TYPE bapirettab.

ENDINTERFACE.
