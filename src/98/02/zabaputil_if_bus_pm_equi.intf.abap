INTERFACE zabaputil_if_bus_pm_equi
  PUBLIC.

    TYPES:
      "! The general data of a technical object: fields of BAPI_ITOB
      BEGIN OF ty_s_itob,
        authgrp    TYPE c LENGTH 4,
        objecttype TYPE c LENGTH 10,
        inventory  TYPE c LENGTH 25,
        obj_size   TYPE c LENGTH 18,
        obj_weight TYPE p LENGTH 13 DECIMALS 3,
        unit_of_wt TYPE c LENGTH 3,
        unit_iso   TYPE c LENGTH 3,
        acqdate    TYPE d,
        acquisval  TYPE p LENGTH 12 DECIMALS 4,
        currency   TYPE c LENGTH 5,
        curr_iso   TYPE c LENGTH 3,
        manfacture TYPE c LENGTH 30,
        mancountry TYPE c LENGTH 3,
        countr_iso TYPE c LENGTH 2,
        manserno   TYPE c LENGTH 30,
        manmodel   TYPE c LENGTH 20,
        constyear  TYPE c LENGTH 4,
        constmonth TYPE c LENGTH 2,
        start_from TYPE d,
        planplant  TYPE c LENGTH 4,
        plangroup  TYPE c LENGTH 3,
        catprofile TYPE c LENGTH 9,
        manparno   TYPE c LENGTH 30,
        descript   TYPE c LENGTH 40,
        abcindic   TYPE c LENGTH 1,
        sortfield  TYPE c LENGTH 30,
        maintplant TYPE c LENGTH 4,
        maintloc   TYPE c LENGTH 10,
        maintroom  TYPE c LENGTH 8,
        plsectn    TYPE c LENGTH 3,
        pp_wkctr   TYPE n LENGTH 8,
        bus_area   TYPE c LENGTH 4,
        costcenter TYPE c LENGTH 10,
        wbs_elem   TYPE c LENGTH 24,
        comp_code  TYPE c LENGTH 4,
        asset_no   TYPE c LENGTH 12,
        sub_number TYPE c LENGTH 4,
        standorder TYPE c LENGTH 12,
        settlorder TYPE c LENGTH 12,
        work_ctr   TYPE n LENGTH 8,
        sales_org  TYPE c LENGTH 4,
        distr_chan TYPE c LENGTH 2,
        division   TYPE c LENGTH 2,
        sales_off  TYPE c LENGTH 4,
        sales_grp  TYPE c LENGTH 3,
        read_crdat TYPE d,
        read_crnam TYPE c LENGTH 12,
        read_chdat TYPE d,
        read_chnam TYPE c LENGTH 12,
      END OF ty_s_itob.

    TYPES:
      "! The data of an equipment only: fields of BAPI_ITOB_EQ_ONLY
      BEGIN OF ty_s_itob_eq_only,
        material       TYPE c LENGTH 18,
        material_long  TYPE c LENGTH 40,
        serialno       TYPE c LENGTH 18,
        equicatgry     TYPE c LENGTH 1,
        batch          TYPE c LENGTH 10,
        techid         TYPE c LENGTH 25,
        read_floc      TYPE c LENGTH 40,
        read_supeq     TYPE c LENGTH 18,
        inst_pos       TYPE c LENGTH 4,
        configmat      TYPE c LENGTH 18,
        configmat_long TYPE c LENGTH 40,
      END OF ty_s_itob_eq_only.

    TYPES:
      "! An equipment: fields of EQUI
      BEGIN OF ty_s_equi,
        equnr  TYPE c LENGTH 18,
        erdat  TYPE d,
        ernam  TYPE c LENGTH 12,
        aedat  TYPE d,
        aenam  TYPE c LENGTH 12,
        begru  TYPE c LENGTH 4,
        eqtyp  TYPE c LENGTH 1,
        eqart  TYPE c LENGTH 10,
        lvorm  TYPE c LENGTH 1,
        invnr  TYPE c LENGTH 25,
        groes  TYPE c LENGTH 18,
        brgew  TYPE p LENGTH 13 DECIMALS 3,
        gewei  TYPE c LENGTH 3,
        ansdt  TYPE d,
        answt  TYPE p LENGTH 13 DECIMALS 2,
        waers  TYPE c LENGTH 5,
        elief  TYPE c LENGTH 10,
        gwlen  TYPE d,
        gwldt  TYPE d,
        herst  TYPE c LENGTH 30,
        herld  TYPE c LENGTH 3,
        serge  TYPE c LENGTH 30,
        typbz  TYPE c LENGTH 20,
        baujj  TYPE c LENGTH 4,
        baumm  TYPE c LENGTH 2,
        objnr  TYPE c LENGTH 22,
        matnr  TYPE c LENGTH 40,
        sernr  TYPE c LENGTH 18,
        werk   TYPE c LENGTH 4,
        lager  TYPE c LENGTH 4,
        charge TYPE c LENGTH 10,
        kunde  TYPE c LENGTH 10,
      END OF ty_s_equi.
    "! Equipment master data
    TYPES ty_t_equi TYPE STANDARD TABLE OF ty_s_equi WITH EMPTY KEY.

    "! Creates an equipment (BAPI_EQUI_CREATE)
    "! @parameter iv_equnr    | external number, initial: from the number range
    "! @parameter is_general  | DESCRIPT, MANFACTURE, OBJECTTYPE, PLANPLANT, ...
    "!                          (fields named like those of BAPI_ITOB)
    "! @parameter is_specific | EQUICATGRY, MATERIAL, SERIALNO, ...
    "!                          (fields named like those of BAPI_ITOB_EQ_ONLY)
    "! @parameter is_install  | where the new equipment is installed: FUNCLOC, SUPEQUI, INST_POS
    "!                          (fields named like those of BAPI_ITOB_EQ_INSTALL) - not supplied:
    "!                          it is not installed
    METHODS create
      IMPORTING
        iv_equnr    TYPE clike OPTIONAL
        is_general  TYPE any
        is_specific TYPE any
        iv_date     TYPE d DEFAULT sy-datum
        iv_commit   TYPE abap_bool DEFAULT abap_false
        is_install  TYPE any OPTIONAL
      EXPORTING
        ev_equnr    TYPE string
        ev_is_error TYPE abap_bool
        et_bapiret  TYPE bapirettab.

    "! Reads an equipment (BAPI_EQUI_GETDETAIL)
    "! @parameter es_general | the general data
    "! @parameter es_specific | the data of the equipment only
    METHODS read
      IMPORTING
        iv_equnr    TYPE clike
      EXPORTING
        es_general  TYPE ty_s_itob
        es_specific TYPE ty_s_itob_eq_only
        ev_is_error TYPE abap_bool
        et_bapiret  TYPE bapirettab.

    "! Changes an equipment (BAPI_EQUI_CHANGE) - data with their X structures
    "! @parameter is_general | fields named like those of BAPI_ITOB
    "! @parameter is_generalx | fields named like those of BAPI_ITOBX
    "! @parameter is_specific | fields named like those of BAPI_ITOB_EQ_ONLY
    "! @parameter is_specificx | fields named like those of BAPI_ITOB_EQ_ONLYX
    METHODS change
      IMPORTING
        iv_equnr     TYPE clike
        is_general   TYPE any OPTIONAL
        is_generalx  TYPE any OPTIONAL
        is_specific  TYPE any OPTIONAL
        is_specificx TYPE any OPTIONAL
        iv_date      TYPE d DEFAULT sy-datum
        iv_commit    TYPE abap_bool DEFAULT abap_false
      EXPORTING
        ev_is_error  TYPE abap_bool
        et_bapiret   TYPE bapirettab.


    "! Posts the consumption of a fleet object (ITOB_CONSUMPTION_UPDATE)
    "! @parameter iv_station | the gas station the consumption was taken at
    "! @parameter it_consp   | the counter readings and consumptions: POINT, RECDF, PRI_FUEL, ...
    "!                         (rows with fields named like those of RIFLTCONS)
    METHODS update_consumption
      IMPORTING
        iv_equnr    TYPE clike
        iv_station  TYPE clike
        it_consp    TYPE STANDARD TABLE
        iv_commit   TYPE abap_bool DEFAULT abap_false
      EXPORTING
        ev_is_error TYPE abap_bool
        et_bapiret  TYPE bapirettab.

    "! Reads equipment master data (EQUI) by ranges - an empty range does not restrict its field
    "! @parameter it_selopt   | ranges for any other field of EQUI, by field name
    "! @parameter iv_max_rows | at most that many rows - 0: all, then a range is required
    "! @parameter et_equi | the equipments
    METHODS read_list
      IMPORTING
        it_equnr     TYPE STANDARD TABLE OPTIONAL
        it_eqart     TYPE STANDARD TABLE OPTIONAL
        it_matnr     TYPE STANDARD TABLE OPTIONAL
        it_sernr     TYPE STANDARD TABLE OPTIONAL
        it_selopt    TYPE zabaputil_cl_util_util_context=>ty_t_filter_multi OPTIONAL
        iv_max_rows  TYPE i DEFAULT 0
      EXPORTING
        et_equi      TYPE ty_t_equi
        ev_is_error  TYPE abap_bool
        et_bapiret   TYPE bapirettab.

ENDINTERFACE.
