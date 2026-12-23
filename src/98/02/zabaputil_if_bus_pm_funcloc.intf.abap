INTERFACE zabaputil_if_bus_pm_funcloc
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
      "! The data of a functional location only: fields of BAPI_ITOB_FL_ONLY
      BEGIN OF ty_s_itob_fl_only,
        strind    TYPE c LENGTH 5,
        category  TYPE c LENGTH 1,
        supfloc   TYPE c LENGTH 40,
        eqinstall TYPE c LENGTH 1,
        eqsingle  TYPE c LENGTH 1,
        posnr     TYPE c LENGTH 4,
      END OF ty_s_itob_fl_only.

    TYPES:
      "! A functional location: fields of IFLOT
      BEGIN OF ty_s_iflot,
        tplnr TYPE c LENGTH 40,
        tplkz TYPE c LENGTH 5,
        fltyp TYPE c LENGTH 1,
        tplma TYPE c LENGTH 40,
        erdat TYPE d,
        ernam TYPE c LENGTH 12,
        aedat TYPE d,
        aenam TYPE c LENGTH 12,
        begru TYPE c LENGTH 4,
        objnr TYPE c LENGTH 22,
        eqart TYPE c LENGTH 10,
        invnr TYPE c LENGTH 25,
        groes TYPE c LENGTH 18,
        brgew TYPE p LENGTH 13 DECIMALS 3,
        gewei TYPE c LENGTH 3,
        ansdt TYPE d,
        answt TYPE p LENGTH 13 DECIMALS 2,
        waers TYPE c LENGTH 5,
        herst TYPE c LENGTH 30,
        herld TYPE c LENGTH 3,
        serge TYPE c LENGTH 30,
        typbz TYPE c LENGTH 20,
        baujj TYPE c LENGTH 4,
        baumm TYPE c LENGTH 2,
        iwerk TYPE c LENGTH 4,
        ingrp TYPE c LENGTH 3,
        iloan TYPE c LENGTH 12,
        lgwid TYPE n LENGTH 8,
        trpnr TYPE c LENGTH 40,
        posnr TYPE c LENGTH 4,
        iequi TYPE c LENGTH 1,
        einzl TYPE c LENGTH 1,
        submt TYPE c LENGTH 40,
        datab TYPE d,
        rbnr  TYPE c LENGTH 9,
        lvorm TYPE c LENGTH 1,
      END OF ty_s_iflot.
    "! Functional locations
    TYPES ty_t_iflot TYPE STANDARD TABLE OF ty_s_iflot WITH EMPTY KEY.

    "! Reads a functional location (BAPI_FUNCLOC_GETDETAIL)
    "! @parameter es_general | the general data
    "! @parameter es_specific | the data of the functional location only
    METHODS read
      IMPORTING
        iv_tplnr    TYPE clike
      EXPORTING
        es_general  TYPE ty_s_itob
        es_specific TYPE ty_s_itob_fl_only
        ev_is_error TYPE abap_bool
        et_bapiret  TYPE bapirettab.

    "! Reads functional locations - TPLMA is the superior location (IFLOT) by ranges - an empty range does not restrict its field
    "! @parameter it_selopt   | ranges for any other field of IFLOT, by field name
    "! @parameter iv_max_rows | at most that many rows - 0: all, then a range is required
    "! @parameter et_iflot | the functional locations
    METHODS read_list
      IMPORTING
        it_tplnr     TYPE STANDARD TABLE OPTIONAL
        it_fltyp     TYPE STANDARD TABLE OPTIONAL
        it_tplma     TYPE STANDARD TABLE OPTIONAL
        it_iwerk     TYPE STANDARD TABLE OPTIONAL
        it_selopt    TYPE zabaputil_cl_util_util_context=>ty_t_filter_multi OPTIONAL
        iv_max_rows  TYPE i DEFAULT 0
      EXPORTING
        et_iflot     TYPE ty_t_iflot
        ev_is_error  TYPE abap_bool
        et_bapiret   TYPE bapirettab.

ENDINTERFACE.
