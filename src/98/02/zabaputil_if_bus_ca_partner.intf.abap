INTERFACE zabaputil_if_bus_ca_partner
  PUBLIC.

    TYPES:
      "! The general data of a customer: fields of KNA1
      BEGIN OF ty_s_kna1,
        kunnr TYPE c LENGTH 10,
        land1 TYPE c LENGTH 3,
        name1 TYPE c LENGTH 35,
        name2 TYPE c LENGTH 35,
        name3 TYPE c LENGTH 35,
        name4 TYPE c LENGTH 35,
        ort01 TYPE c LENGTH 35,
        ort02 TYPE c LENGTH 35,
        pstlz TYPE c LENGTH 10,
        regio TYPE c LENGTH 3,
        sortl TYPE c LENGTH 10,
        stras TYPE c LENGTH 35,
        pfach TYPE c LENGTH 10,
        pstl2 TYPE c LENGTH 10,
        telf1 TYPE c LENGTH 16,
        telf2 TYPE c LENGTH 16,
        telfx TYPE c LENGTH 31,
        adrnr TYPE c LENGTH 10,
        mcod1 TYPE c LENGTH 25,
        mcod2 TYPE c LENGTH 25,
        mcod3 TYPE c LENGTH 25,
        anred TYPE c LENGTH 15,
        spras TYPE c LENGTH 1,
        ktokd TYPE c LENGTH 4,
        kukla TYPE c LENGTH 2,
        brsch TYPE c LENGTH 4,
        lifnr TYPE c LENGTH 10,
        werks TYPE c LENGTH 4,
        vbund TYPE c LENGTH 6,
        konzs TYPE c LENGTH 10,
        stcd1 TYPE c LENGTH 16,
        stcd2 TYPE c LENGTH 11,
        stceg TYPE c LENGTH 20,
        txjcd TYPE c LENGTH 15,
        lzone TYPE c LENGTH 10,
        xcpdk TYPE c LENGTH 1,
        aufsd TYPE c LENGTH 2,
        lifsd TYPE c LENGTH 2,
        faksd TYPE c LENGTH 2,
        cassd TYPE c LENGTH 2,
        sperr TYPE c LENGTH 1,
        loevm TYPE c LENGTH 1,
        erdat TYPE d,
        ernam TYPE c LENGTH 12,
      END OF ty_s_kna1.
    "! General data of customers
    TYPES ty_t_kna1 TYPE STANDARD TABLE OF ty_s_kna1 WITH EMPTY KEY.

    TYPES:
      "! An address: fields of ADRC
      BEGIN OF ty_s_adrc,
        addrnumber TYPE c LENGTH 10,
        date_from  TYPE d,
        nation     TYPE c LENGTH 1,
        date_to    TYPE d,
        title      TYPE c LENGTH 4,
        name1      TYPE c LENGTH 40,
        name2      TYPE c LENGTH 40,
        name3      TYPE c LENGTH 40,
        name4      TYPE c LENGTH 40,
        name_text  TYPE c LENGTH 50,
        name_co    TYPE c LENGTH 40,
        city1      TYPE c LENGTH 40,
        city2      TYPE c LENGTH 40,
        city_code  TYPE c LENGTH 12,
        home_city  TYPE c LENGTH 40,
        post_code1 TYPE c LENGTH 10,
        post_code2 TYPE c LENGTH 10,
        post_code3 TYPE c LENGTH 10,
        po_box     TYPE c LENGTH 10,
        po_box_loc TYPE c LENGTH 40,
        transpzone TYPE c LENGTH 10,
        street     TYPE c LENGTH 60,
        streetcode TYPE c LENGTH 12,
        house_num1 TYPE c LENGTH 10,
        house_num2 TYPE c LENGTH 10,
        str_suppl1 TYPE c LENGTH 40,
        str_suppl2 TYPE c LENGTH 40,
        str_suppl3 TYPE c LENGTH 40,
        location   TYPE c LENGTH 40,
        building   TYPE c LENGTH 20,
        floor      TYPE c LENGTH 10,
        roomnumber TYPE c LENGTH 10,
        country    TYPE c LENGTH 3,
        langu      TYPE c LENGTH 1,
        region     TYPE c LENGTH 3,
        county     TYPE c LENGTH 40,
        sort1      TYPE c LENGTH 20,
        sort2      TYPE c LENGTH 20,
        time_zone  TYPE c LENGTH 6,
        taxjurcode TYPE c LENGTH 15,
        tel_number TYPE c LENGTH 30,
        tel_extens TYPE c LENGTH 10,
        fax_number TYPE c LENGTH 30,
        fax_extens TYPE c LENGTH 10,
        mc_name1   TYPE c LENGTH 25,
        mc_city1   TYPE c LENGTH 25,
        mc_street  TYPE c LENGTH 25,
        addr_group TYPE c LENGTH 4,
        deflt_comm TYPE c LENGTH 3,
      END OF ty_s_adrc.
    "! Addresses
    TYPES ty_t_adrc TYPE STANDARD TABLE OF ty_s_adrc WITH EMPTY KEY.

    TYPES:
      "! The general data of a business partner: fields of BUT000
      BEGIN OF ty_s_but000,
        partner      TYPE c LENGTH 10,
        type         TYPE c LENGTH 1,
        bkind        TYPE c LENGTH 4,
        bu_group     TYPE c LENGTH 4,
        bpext        TYPE c LENGTH 20,
        bu_sort1     TYPE c LENGTH 20,
        bu_sort2     TYPE c LENGTH 20,
        source       TYPE c LENGTH 4,
        title        TYPE c LENGTH 4,
        xdele        TYPE c LENGTH 1,
        xblck        TYPE c LENGTH 1,
        augrp        TYPE c LENGTH 4,
        name_org1    TYPE c LENGTH 40,
        name_org2    TYPE c LENGTH 40,
        name_org3    TYPE c LENGTH 40,
        name_org4    TYPE c LENGTH 40,
        legal_enty   TYPE c LENGTH 2,
        ind_sector   TYPE c LENGTH 10,
        found_dat    TYPE d,
        liquid_dat   TYPE d,
        name_last    TYPE c LENGTH 40,
        name_first   TYPE c LENGTH 40,
        name_last2   TYPE c LENGTH 40,
        namemiddle   TYPE c LENGTH 40,
        title_aca1   TYPE c LENGTH 4,
        nickname     TYPE c LENGTH 40,
        initials     TYPE c LENGTH 10,
        langu_corr   TYPE c LENGTH 1,
        xsexm        TYPE c LENGTH 1,
        xsexf        TYPE c LENGTH 1,
        xsexu        TYPE c LENGTH 1,
        birthdt      TYPE d,
        deathdt      TYPE d,
        natio        TYPE c LENGTH 3,
        persnumber   TYPE c LENGTH 10,
        name_grp1    TYPE c LENGTH 40,
        name_grp2    TYPE c LENGTH 40,
        partgrptyp   TYPE c LENGTH 4,
        mc_name1     TYPE c LENGTH 35,
        mc_name2     TYPE c LENGTH 35,
        crusr        TYPE c LENGTH 12,
        crdat        TYPE d,
        crtim        TYPE t,
        chusr        TYPE c LENGTH 12,
        chdat        TYPE d,
        chtim        TYPE t,
        partner_guid TYPE x LENGTH 16,
        addrcomm     TYPE c LENGTH 10,
        natpers      TYPE c LENGTH 1,
      END OF ty_s_but000.
    "! General data of business partners
    TYPES ty_t_but000 TYPE STANDARD TABLE OF ty_s_but000 WITH EMPTY KEY.

    TYPES:
      "! The general data of a vendor: fields of LFA1
      BEGIN OF ty_s_lfa1,
        lifnr TYPE c LENGTH 10,
        land1 TYPE c LENGTH 3,
        name1 TYPE c LENGTH 35,
        name2 TYPE c LENGTH 35,
        name3 TYPE c LENGTH 35,
        name4 TYPE c LENGTH 35,
        ort01 TYPE c LENGTH 35,
        ort02 TYPE c LENGTH 35,
        pstlz TYPE c LENGTH 10,
        regio TYPE c LENGTH 3,
        sortl TYPE c LENGTH 10,
        stras TYPE c LENGTH 35,
        pfach TYPE c LENGTH 10,
        pstl2 TYPE c LENGTH 10,
        telf1 TYPE c LENGTH 16,
        telf2 TYPE c LENGTH 16,
        telfx TYPE c LENGTH 31,
        adrnr TYPE c LENGTH 10,
        mcod1 TYPE c LENGTH 25,
        mcod2 TYPE c LENGTH 25,
        mcod3 TYPE c LENGTH 25,
        anred TYPE c LENGTH 15,
        spras TYPE c LENGTH 1,
        ktokk TYPE c LENGTH 4,
        brsch TYPE c LENGTH 4,
        kunnr TYPE c LENGTH 10,
        werks TYPE c LENGTH 4,
        vbund TYPE c LENGTH 6,
        konzs TYPE c LENGTH 10,
        stcd1 TYPE c LENGTH 16,
        stcd2 TYPE c LENGTH 11,
        stceg TYPE c LENGTH 20,
        txjcd TYPE c LENGTH 15,
        sperr TYPE c LENGTH 1,
        sperm TYPE c LENGTH 1,
        sperq TYPE c LENGTH 2,
        loevm TYPE c LENGTH 1,
        erdat TYPE d,
        ernam TYPE c LENGTH 12,
      END OF ty_s_lfa1.
    "! General data of vendors
    TYPES ty_t_lfa1 TYPE STANDARD TABLE OF ty_s_lfa1 WITH EMPTY KEY.

    TYPES:
      "! A bank detail of a vendor: fields of LFBK, with the IBAN of TIBAN and the
      "! SWIFT code and name of the bank of BNKA
      BEGIN OF ty_s_lfbk,
        lifnr TYPE c LENGTH 10,
        banks TYPE c LENGTH 3,
        bankl TYPE c LENGTH 15,
        bankn TYPE c LENGTH 18,
        bkont TYPE c LENGTH 2,
        bvtyp TYPE c LENGTH 4,
        xezer TYPE c LENGTH 1,
        bkref TYPE c LENGTH 20,
        koinh TYPE c LENGTH 60,
        iban  TYPE c LENGTH 34,
        swift TYPE c LENGTH 11,
        banka TYPE c LENGTH 60,
      END OF ty_s_lfbk.
    "! Bank details of vendors
    TYPES ty_t_lfbk TYPE STANDARD TABLE OF ty_s_lfbk WITH EMPTY KEY.

    TYPES:
      "! A partner of an object: fields of IHPA
      BEGIN OF ty_s_ihpa,
        objnr    TYPE c LENGTH 22,
        parvw    TYPE c LENGTH 2,
        counter  TYPE n LENGTH 6,
        obtyp    TYPE c LENGTH 3,
        parnr    TYPE c LENGTH 12,
        inher    TYPE c LENGTH 1,
        erdat    TYPE d,
        erzeit   TYPE t,
        ernam    TYPE c LENGTH 12,
        aedat    TYPE d,
        aezeit   TYPE t,
        aenam    TYPE c LENGTH 12,
        kzloesch TYPE c LENGTH 1,
        adrnr    TYPE c LENGTH 10,
      END OF ty_s_ihpa.
    "! Partners of objects
    TYPES ty_t_ihpa TYPE STANDARD TABLE OF ty_s_ihpa WITH EMPTY KEY.

    "! Reads general customer data (KNA1) by ranges - an empty range does not restrict its field
    "! @parameter it_selopt   | ranges for any other field of KNA1, by field name
    "! @parameter iv_max_rows | at most that many rows - 0: all, then a range is required
    "! @parameter et_kna1 | the customers
    METHODS read_customers_list
      IMPORTING
        it_kunnr     TYPE STANDARD TABLE OPTIONAL
        it_land1     TYPE STANDARD TABLE OPTIONAL
        it_ktokd     TYPE STANDARD TABLE OPTIONAL
        it_ort01     TYPE STANDARD TABLE OPTIONAL
        it_pstlz     TYPE STANDARD TABLE OPTIONAL
        it_selopt    TYPE zabaputil_cl_util_util_context=>ty_t_filter_multi OPTIONAL
        iv_max_rows  TYPE i DEFAULT 0
      EXPORTING
        et_kna1      TYPE ty_t_kna1
        ev_is_error  TYPE abap_bool
        et_bapiret   TYPE bapirettab.

    "! Reads addresses (ADRC) by ranges - an empty range does not restrict its field
    "! @parameter it_selopt   | ranges for any other field of ADRC, by field name
    "! @parameter iv_max_rows | at most that many rows - 0: all, then a range is required
    "! @parameter et_adrc | the addresses
    METHODS read_addresses_list
      IMPORTING
        it_addrnumber TYPE STANDARD TABLE OPTIONAL
        it_country    TYPE STANDARD TABLE OPTIONAL
        it_post_code1 TYPE STANDARD TABLE OPTIONAL
        it_city1      TYPE STANDARD TABLE OPTIONAL
        it_selopt     TYPE zabaputil_cl_util_util_context=>ty_t_filter_multi OPTIONAL
        iv_max_rows   TYPE i DEFAULT 0
      EXPORTING
        et_adrc       TYPE ty_t_adrc
        ev_is_error   TYPE abap_bool
        et_bapiret    TYPE bapirettab.

    "! Reads general business partner data (BUT000) by ranges - an empty range does not restrict its field
    "! @parameter it_selopt   | ranges for any other field of BUT000, by field name
    "! @parameter iv_max_rows | at most that many rows - 0: all, then a range is required
    "! @parameter et_but000 | the business partners
    METHODS read_partners_list
      IMPORTING
        it_partner   TYPE STANDARD TABLE OPTIONAL
        it_type      TYPE STANDARD TABLE OPTIONAL
        it_bu_group  TYPE STANDARD TABLE OPTIONAL
        it_bu_sort1  TYPE STANDARD TABLE OPTIONAL
        it_bu_sort2  TYPE STANDARD TABLE OPTIONAL
        it_selopt    TYPE zabaputil_cl_util_util_context=>ty_t_filter_multi OPTIONAL
        iv_max_rows  TYPE i DEFAULT 0
      EXPORTING
        et_but000    TYPE ty_t_but000
        ev_is_error  TYPE abap_bool
        et_bapiret   TYPE bapirettab.

    "! Reads general vendor data (LFA1) by ranges - an empty range does not restrict its field
    "! @parameter it_selopt   | ranges for any other field of LFA1, by field name
    "! @parameter iv_max_rows | at most that many rows - 0: all, then a range is required
    "! @parameter et_lfa1 | the vendors
    METHODS read_vendors_list
      IMPORTING
        it_lifnr    TYPE STANDARD TABLE OPTIONAL
        it_land1    TYPE STANDARD TABLE OPTIONAL
        it_ktokk    TYPE STANDARD TABLE OPTIONAL
        it_ort01    TYPE STANDARD TABLE OPTIONAL
        it_pstlz    TYPE STANDARD TABLE OPTIONAL
        it_selopt   TYPE zabaputil_cl_util_util_context=>ty_t_filter_multi OPTIONAL
        iv_max_rows TYPE i DEFAULT 0
      EXPORTING
        et_lfa1     TYPE ty_t_lfa1
        ev_is_error TYPE abap_bool
        et_bapiret  TYPE bapirettab.

    "! Reads the bank details of vendors (LFBK, the IBAN from TIBAN, SWIFT code and bank name
    "! from BNKA) by ranges - an empty range does not restrict its field. On ERP the bank
    "! details of the business partner (BUT0BK) are those of the vendor.
    "! @parameter it_selopt   | ranges for any other field of LFBK, by field name
    "! @parameter iv_max_rows | at most that many rows - 0: all, then a range is required
    "! @parameter et_lfbk | the bank details
    METHODS read_vendor_banks_list
      IMPORTING
        it_lifnr    TYPE STANDARD TABLE OPTIONAL
        it_banks    TYPE STANDARD TABLE OPTIONAL
        it_selopt   TYPE zabaputil_cl_util_util_context=>ty_t_filter_multi OPTIONAL
        iv_max_rows TYPE i DEFAULT 0
      EXPORTING
        et_lfbk     TYPE ty_t_lfbk
        ev_is_error TYPE abap_bool
        et_bapiret  TYPE bapirettab.

    "! Reads the partners of objects (IHPA: notifications, orders, equipment, functional locations) by ranges - an
    "! empty range does not restrict its field
    "! @parameter it_selopt   | ranges for any other field of IHPA, by field name
    "! @parameter iv_max_rows | at most that many rows - 0: all, then a range is required
    "! @parameter et_ihpa | the partners
    METHODS read_object_partners_list
      IMPORTING
        it_objnr    TYPE STANDARD TABLE OPTIONAL
        it_parvw    TYPE STANDARD TABLE OPTIONAL
        it_parnr    TYPE STANDARD TABLE OPTIONAL
        it_obtyp    TYPE STANDARD TABLE OPTIONAL
        it_selopt   TYPE zabaputil_cl_util_util_context=>ty_t_filter_multi OPTIONAL
        iv_max_rows TYPE i DEFAULT 0
      EXPORTING
        et_ihpa     TYPE ty_t_ihpa
        ev_is_error TYPE abap_bool
        et_bapiret  TYPE bapirettab.

ENDINTERFACE.
