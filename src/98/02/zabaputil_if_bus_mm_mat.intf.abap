INTERFACE zabaputil_if_bus_mm_mat
  PUBLIC.

    TYPES:
      "! The general data of a material: fields of MARA
      BEGIN OF ty_s_mara,
        matnr      TYPE c LENGTH 40,
        ersda      TYPE d,
        ernam      TYPE c LENGTH 12,
        laeda      TYPE d,
        aenam      TYPE c LENGTH 12,
        vpsta      TYPE c LENGTH 15,
        pstat      TYPE c LENGTH 15,
        lvorm      TYPE c LENGTH 1,
        mtart      TYPE c LENGTH 4,
        mbrsh      TYPE c LENGTH 1,
        matkl      TYPE c LENGTH 9,
        bismt      TYPE c LENGTH 40,
        meins      TYPE c LENGTH 3,
        bstme      TYPE c LENGTH 3,
        groes      TYPE c LENGTH 32,
        wrkst      TYPE c LENGTH 48,
        normt      TYPE c LENGTH 18,
        labor      TYPE c LENGTH 3,
        brgew      TYPE p LENGTH 13 DECIMALS 3,
        ntgew      TYPE p LENGTH 13 DECIMALS 3,
        gewei      TYPE c LENGTH 3,
        volum      TYPE p LENGTH 13 DECIMALS 3,
        voleh      TYPE c LENGTH 3,
        raube      TYPE c LENGTH 2,
        tempb      TYPE c LENGTH 2,
        tragr      TYPE c LENGTH 4,
        stoff      TYPE c LENGTH 40,
        spart      TYPE c LENGTH 2,
        ean11      TYPE c LENGTH 18,
        numtp      TYPE c LENGTH 2,
        laeng      TYPE p LENGTH 13 DECIMALS 3,
        breit      TYPE p LENGTH 13 DECIMALS 3,
        hoehe      TYPE p LENGTH 13 DECIMALS 3,
        meabm      TYPE c LENGTH 3,
        prdha      TYPE c LENGTH 18,
        xchpf      TYPE c LENGTH 1,
        vhart      TYPE c LENGTH 4,
        magrv      TYPE c LENGTH 4,
        mstae      TYPE c LENGTH 2,
        mstav      TYPE c LENGTH 2,
        mstde      TYPE d,
        mstdv      TYPE d,
        mhdrz      TYPE p LENGTH 3 DECIMALS 0,
        mhdhb      TYPE p LENGTH 3 DECIMALS 0,
        iprkz      TYPE c LENGTH 1,
        mtpos_mara TYPE c LENGTH 4,
        extwg      TYPE c LENGTH 18,
        kzkfg      TYPE c LENGTH 1,
        satnr      TYPE c LENGTH 40,
        attyp      TYPE c LENGTH 2,
        mfrpn      TYPE c LENGTH 40,
        mfrnr      TYPE c LENGTH 10,
        bmatn      TYPE c LENGTH 40,
        begru      TYPE c LENGTH 4,
      END OF ty_s_mara.
    "! General data of materials
    TYPES ty_t_mara TYPE STANDARD TABLE OF ty_s_mara WITH EMPTY KEY.

    TYPES:
      "! The plant data of a material: fields of MARC
      BEGIN OF ty_s_marc,
        matnr TYPE c LENGTH 40,
        werks TYPE c LENGTH 4,
        pstat TYPE c LENGTH 15,
        lvorm TYPE c LENGTH 1,
        bwtty TYPE c LENGTH 1,
        xchar TYPE c LENGTH 1,
        mmsta TYPE c LENGTH 2,
        mmstd TYPE d,
        maabc TYPE c LENGTH 1,
        kzkri TYPE c LENGTH 1,
        ekgrp TYPE c LENGTH 3,
        ausme TYPE c LENGTH 3,
        dismm TYPE c LENGTH 2,
        dispo TYPE c LENGTH 3,
        plifz TYPE p LENGTH 2 DECIMALS 0,
        webaz TYPE p LENGTH 2 DECIMALS 0,
        perkz TYPE c LENGTH 1,
        disls TYPE c LENGTH 2,
        beskz TYPE c LENGTH 1,
        sobsl TYPE c LENGTH 2,
        minbe TYPE p LENGTH 13 DECIMALS 3,
        eisbe TYPE p LENGTH 13 DECIMALS 3,
        bstmi TYPE p LENGTH 13 DECIMALS 3,
        bstma TYPE p LENGTH 13 DECIMALS 3,
        bstfe TYPE p LENGTH 13 DECIMALS 3,
        bstrf TYPE p LENGTH 13 DECIMALS 3,
        mabst TYPE p LENGTH 13 DECIMALS 3,
        sbdkz TYPE c LENGTH 1,
        rgekz TYPE c LENGTH 1,
        fevor TYPE c LENGTH 3,
        dzeit TYPE p LENGTH 2 DECIMALS 0,
        ueeto TYPE p LENGTH 2 DECIMALS 1,
        ueetk TYPE c LENGTH 1,
        uneto TYPE p LENGTH 2 DECIMALS 1,
        insmk TYPE c LENGTH 1,
        ssqss TYPE c LENGTH 8,
        umlmc TYPE p LENGTH 13 DECIMALS 3,
        ladgr TYPE c LENGTH 4,
        xchpf TYPE c LENGTH 1,
        mtvfp TYPE c LENGTH 2,
        stawn TYPE c LENGTH 17,
        herkl TYPE c LENGTH 3,
        prctr TYPE c LENGTH 10,
        trame TYPE p LENGTH 13 DECIMALS 3,
        sauft TYPE c LENGTH 1,
        lgpro TYPE c LENGTH 4,
        disgr TYPE c LENGTH 4,
        sernp TYPE c LENGTH 4,
        strgr TYPE c LENGTH 2,
        lgfsb TYPE c LENGTH 4,
        schgt TYPE c LENGTH 1,
        sfcpf TYPE c LENGTH 6,
        vspvb TYPE c LENGTH 10,
      END OF ty_s_marc.
    "! Plant data of materials
    TYPES ty_t_marc TYPE STANDARD TABLE OF ty_s_marc WITH EMPTY KEY.

    TYPES:
      "! The short text of a material in a language: fields of MAKT
      BEGIN OF ty_s_makt,
        matnr TYPE c LENGTH 40,
        spras TYPE c LENGTH 1,
        maktx TYPE c LENGTH 40,
        maktg TYPE c LENGTH 40,
      END OF ty_s_makt.
    "! Short texts of materials
    TYPES ty_t_makt TYPE STANDARD TABLE OF ty_s_makt WITH EMPTY KEY.

    TYPES:
      "! A unit of measure of a material: fields of MARM
      BEGIN OF ty_s_marm,
        matnr TYPE c LENGTH 40,
        meinh TYPE c LENGTH 3,
        umrez TYPE p LENGTH 3 DECIMALS 0,
        umren TYPE p LENGTH 3 DECIMALS 0,
        eannr TYPE c LENGTH 13,
        ean11 TYPE c LENGTH 18,
        numtp TYPE c LENGTH 2,
        laeng TYPE p LENGTH 13 DECIMALS 3,
        breit TYPE p LENGTH 13 DECIMALS 3,
        hoehe TYPE p LENGTH 13 DECIMALS 3,
        meabm TYPE c LENGTH 3,
        volum TYPE p LENGTH 13 DECIMALS 3,
        voleh TYPE c LENGTH 3,
        brgew TYPE p LENGTH 13 DECIMALS 3,
        gewei TYPE c LENGTH 3,
        mesub TYPE c LENGTH 3,
        kzwso TYPE c LENGTH 1,
      END OF ty_s_marm.
    "! Units of measure of materials
    TYPES ty_t_marm TYPE STANDARD TABLE OF ty_s_marm WITH EMPTY KEY.

    TYPES:
      "! The valuation of a material in a valuation area (fields of MBEW) with the currency of its company code (WAERS of T001)
      BEGIN OF ty_s_valuation,
        matnr TYPE c LENGTH 40,
        bwkey TYPE c LENGTH 4,
        bwtar TYPE c LENGTH 10,
        vprsv TYPE c LENGTH 1,
        stprs TYPE p LENGTH 13 DECIMALS 2,
        verpr TYPE p LENGTH 13 DECIMALS 2,
        peinh TYPE p LENGTH 3 DECIMALS 0,
        waers TYPE c LENGTH 5,
      END OF ty_s_valuation.
    "! Valuations of materials
    TYPES ty_t_valuation TYPE STANDARD TABLE OF ty_s_valuation WITH EMPTY KEY.

    TYPES:
      "! The stock of a material in a storage location: fields of MARD
      BEGIN OF ty_s_mard,
        matnr TYPE c LENGTH 40,
        werks TYPE c LENGTH 4,
        lgort TYPE c LENGTH 4,
        pstat TYPE c LENGTH 15,
        lvorm TYPE c LENGTH 1,
        lfgja TYPE n LENGTH 4,
        lfmon TYPE n LENGTH 2,
        sperr TYPE c LENGTH 1,
        labst TYPE p LENGTH 13 DECIMALS 3,
        umlme TYPE p LENGTH 13 DECIMALS 3,
        insme TYPE p LENGTH 13 DECIMALS 3,
        einme TYPE p LENGTH 13 DECIMALS 3,
        speme TYPE p LENGTH 13 DECIMALS 3,
        retme TYPE p LENGTH 13 DECIMALS 3,
        vmlab TYPE p LENGTH 13 DECIMALS 3,
        vmuml TYPE p LENGTH 13 DECIMALS 3,
        vmins TYPE p LENGTH 13 DECIMALS 3,
        vmein TYPE p LENGTH 13 DECIMALS 3,
        vmspe TYPE p LENGTH 13 DECIMALS 3,
        vmret TYPE p LENGTH 13 DECIMALS 3,
        diskz TYPE c LENGTH 1,
        lsobs TYPE c LENGTH 2,
        lminb TYPE p LENGTH 13 DECIMALS 3,
        lbstf TYPE p LENGTH 13 DECIMALS 3,
        lgpbe TYPE c LENGTH 10,
        klabs TYPE p LENGTH 13 DECIMALS 3,
        kinsm TYPE p LENGTH 13 DECIMALS 3,
        keinm TYPE p LENGTH 13 DECIMALS 3,
        kspem TYPE p LENGTH 13 DECIMALS 3,
        dlinl TYPE d,
        ersda TYPE d,
      END OF ty_s_mard.
    "! Stocks of materials per storage location
    TYPES ty_t_mard TYPE STANDARD TABLE OF ty_s_mard WITH EMPTY KEY.

    TYPES:
      "! The stock of a batch in a storage location: fields of MCHB
      BEGIN OF ty_s_mchb,
        matnr TYPE c LENGTH 40,
        werks TYPE c LENGTH 4,
        lgort TYPE c LENGTH 4,
        charg TYPE c LENGTH 10,
        lvorm TYPE c LENGTH 1,
        ersda TYPE d,
        ernam TYPE c LENGTH 12,
        laeda TYPE d,
        aenam TYPE c LENGTH 12,
        lfgja TYPE n LENGTH 4,
        lfmon TYPE n LENGTH 2,
        sperc TYPE c LENGTH 1,
        clabs TYPE p LENGTH 13 DECIMALS 3,
        cumlm TYPE p LENGTH 13 DECIMALS 3,
        cinsm TYPE p LENGTH 13 DECIMALS 3,
        ceinm TYPE p LENGTH 13 DECIMALS 3,
        cspem TYPE p LENGTH 13 DECIMALS 3,
        cretm TYPE p LENGTH 13 DECIMALS 3,
        cvmla TYPE p LENGTH 13 DECIMALS 3,
        cvmum TYPE p LENGTH 13 DECIMALS 3,
        cvmin TYPE p LENGTH 13 DECIMALS 3,
        cvmei TYPE p LENGTH 13 DECIMALS 3,
        cvmsp TYPE p LENGTH 13 DECIMALS 3,
        cvmre TYPE p LENGTH 13 DECIMALS 3,
        herkl TYPE c LENGTH 3,
        chdll TYPE d,
      END OF ty_s_mchb.
    "! Stocks of materials per batch
    TYPES ty_t_mchb TYPE STANDARD TABLE OF ty_s_mchb WITH EMPTY KEY.

    TYPES:
      "! The sales order stock of a material: fields of MSKA
      BEGIN OF ty_s_mska,
        matnr TYPE c LENGTH 40,
        werks TYPE c LENGTH 4,
        lgort TYPE c LENGTH 4,
        charg TYPE c LENGTH 10,
        sobkz TYPE c LENGTH 1,
        vbeln TYPE c LENGTH 10,
        posnr TYPE n LENGTH 6,
        lfgja TYPE n LENGTH 4,
        lfmon TYPE n LENGTH 2,
        kaspr TYPE c LENGTH 1,
        kalab TYPE p LENGTH 13 DECIMALS 3,
        kains TYPE p LENGTH 13 DECIMALS 3,
        kaspe TYPE p LENGTH 13 DECIMALS 3,
        kavla TYPE p LENGTH 13 DECIMALS 3,
        kavin TYPE p LENGTH 13 DECIMALS 3,
        kavsp TYPE p LENGTH 13 DECIMALS 3,
        kadll TYPE d,
        kaein TYPE p LENGTH 13 DECIMALS 3,
        kavei TYPE p LENGTH 13 DECIMALS 3,
      END OF ty_s_mska.
    "! Sales order stocks
    TYPES ty_t_mska TYPE STANDARD TABLE OF ty_s_mska WITH EMPTY KEY.

    TYPES:
      "! The stock of a material provided to a vendor: fields of MSLB
      BEGIN OF ty_s_mslb,
        matnr TYPE c LENGTH 40,
        werks TYPE c LENGTH 4,
        charg TYPE c LENGTH 10,
        sobkz TYPE c LENGTH 1,
        lifnr TYPE c LENGTH 10,
        lfgja TYPE n LENGTH 4,
        lfmon TYPE n LENGTH 2,
        lbspr TYPE c LENGTH 1,
        lblab TYPE p LENGTH 13 DECIMALS 3,
        lbins TYPE p LENGTH 13 DECIMALS 3,
        lbvla TYPE p LENGTH 13 DECIMALS 3,
        lbvin TYPE p LENGTH 13 DECIMALS 3,
        lbdll TYPE d,
        lbein TYPE p LENGTH 13 DECIMALS 3,
        lbvei TYPE p LENGTH 13 DECIMALS 3,
      END OF ty_s_mslb.
    "! Stocks at vendors
    TYPES ty_t_mslb TYPE STANDARD TABLE OF ty_s_mslb WITH EMPTY KEY.

    TYPES:
      "! The stock of a material at a customer: fields of MSKU
      BEGIN OF ty_s_msku,
        matnr TYPE c LENGTH 40,
        werks TYPE c LENGTH 4,
        charg TYPE c LENGTH 10,
        sobkz TYPE c LENGTH 1,
        kunnr TYPE c LENGTH 10,
        lfgja TYPE n LENGTH 4,
        lfmon TYPE n LENGTH 2,
        kuspr TYPE c LENGTH 1,
        kulab TYPE p LENGTH 13 DECIMALS 3,
        kuins TYPE p LENGTH 13 DECIMALS 3,
        kuvla TYPE p LENGTH 13 DECIMALS 3,
        kuvin TYPE p LENGTH 13 DECIMALS 3,
        kudll TYPE d,
        kuein TYPE p LENGTH 13 DECIMALS 3,
        kuvei TYPE p LENGTH 13 DECIMALS 3,
      END OF ty_s_msku.
    "! Stocks at customers
    TYPES ty_t_msku TYPE STANDARD TABLE OF ty_s_msku WITH EMPTY KEY.

    TYPES:
      "! The vendor consignment stock of a material: fields of MKOL
      BEGIN OF ty_s_mkol,
        matnr TYPE c LENGTH 40,
        werks TYPE c LENGTH 4,
        lgort TYPE c LENGTH 4,
        charg TYPE c LENGTH 10,
        sobkz TYPE c LENGTH 1,
        lifnr TYPE c LENGTH 10,
        lvorm TYPE c LENGTH 1,
        ersda TYPE d,
        ernam TYPE c LENGTH 12,
        laeda TYPE d,
        aenam TYPE c LENGTH 12,
        lfgja TYPE n LENGTH 4,
        lfmon TYPE n LENGTH 2,
        sperr TYPE c LENGTH 1,
        slabs TYPE p LENGTH 13 DECIMALS 3,
        sinsm TYPE p LENGTH 13 DECIMALS 3,
        seinm TYPE p LENGTH 13 DECIMALS 3,
        sspem TYPE p LENGTH 13 DECIMALS 3,
        svmla TYPE p LENGTH 13 DECIMALS 3,
        svmin TYPE p LENGTH 13 DECIMALS 3,
        svmei TYPE p LENGTH 13 DECIMALS 3,
        svmsp TYPE p LENGTH 13 DECIMALS 3,
      END OF ty_s_mkol.
    "! Vendor consignment stocks
    TYPES ty_t_mkol TYPE STANDARD TABLE OF ty_s_mkol WITH EMPTY KEY.

    TYPES:
      "! The valuation of the sales order stock of a material: fields of EBEW
      BEGIN OF ty_s_ebew,
        matnr TYPE c LENGTH 40,
        bwkey TYPE c LENGTH 4,
        bwtar TYPE c LENGTH 10,
        sobkz TYPE c LENGTH 1,
        vbeln TYPE c LENGTH 10,
        posnr TYPE n LENGTH 6,
        lbkum TYPE p LENGTH 13 DECIMALS 3,
        salk3 TYPE p LENGTH 13 DECIMALS 2,
        vprsv TYPE c LENGTH 1,
        verpr TYPE p LENGTH 13 DECIMALS 2,
        stprs TYPE p LENGTH 13 DECIMALS 2,
        peinh TYPE p LENGTH 3 DECIMALS 0,
        bklas TYPE c LENGTH 4,
        salkv TYPE p LENGTH 13 DECIMALS 2,
        vmkum TYPE p LENGTH 13 DECIMALS 3,
        vmsal TYPE p LENGTH 13 DECIMALS 2,
        vmvpr TYPE c LENGTH 1,
        vmver TYPE p LENGTH 13 DECIMALS 2,
        vmstp TYPE p LENGTH 13 DECIMALS 2,
        vmpei TYPE p LENGTH 3 DECIMALS 0,
        vmbkl TYPE c LENGTH 4,
        lfgja TYPE n LENGTH 4,
        lfmon TYPE n LENGTH 2,
        kaln1 TYPE n LENGTH 12,
      END OF ty_s_ebew.
    "! Valuations of sales order stocks
    TYPES ty_t_ebew TYPE STANDARD TABLE OF ty_s_ebew WITH EMPTY KEY.

    TYPES:
      "! The project stock of a material: fields of MSPR
      BEGIN OF ty_s_mspr,
        matnr TYPE c LENGTH 40,
        werks TYPE c LENGTH 4,
        lgort TYPE c LENGTH 4,
        charg TYPE c LENGTH 10,
        sobkz TYPE c LENGTH 1,
        pspnr TYPE n LENGTH 8,
        lfgja TYPE n LENGTH 4,
        lfmon TYPE n LENGTH 2,
        prspr TYPE c LENGTH 1,
        prlab TYPE p LENGTH 13 DECIMALS 3,
        prins TYPE p LENGTH 13 DECIMALS 3,
        prspe TYPE p LENGTH 13 DECIMALS 3,
        prvla TYPE p LENGTH 13 DECIMALS 3,
        prvin TYPE p LENGTH 13 DECIMALS 3,
        prvsp TYPE p LENGTH 13 DECIMALS 3,
        prdll TYPE d,
        prein TYPE p LENGTH 13 DECIMALS 3,
        prvei TYPE p LENGTH 13 DECIMALS 3,
      END OF ty_s_mspr.
    "! Project stocks
    TYPES ty_t_mspr TYPE STANDARD TABLE OF ty_s_mspr WITH EMPTY KEY.

    TYPES:
      "! The link of a document to an object: fields of DRAD
      BEGIN OF ty_s_drad,
        dokar   TYPE c LENGTH 3,
        doknr   TYPE c LENGTH 25,
        dokvr   TYPE c LENGTH 2,
        doktl   TYPE c LENGTH 3,
        dokob   TYPE c LENGTH 10,
        obzae   TYPE n LENGTH 4,
        objky   TYPE c LENGTH 50,
        cad_pos TYPE c LENGTH 1,
      END OF ty_s_drad.
    "! Links of documents to objects
    TYPES ty_t_drad TYPE STANDARD TABLE OF ty_s_drad WITH EMPTY KEY.

    TYPES:
      "! A row of the stock overview: the key of the stock (fields named like those of MARD, MCHB, MSKA, MSPR, MKOL, MSLB and MSKU), its quantities and the base unit of the material
      BEGIN OF ty_s_stock_overview,
        matnr TYPE c LENGTH 40,
        werks TYPE c LENGTH 4,
        lgort TYPE c LENGTH 4,
        charg TYPE c LENGTH 10,
        sobkz TYPE c LENGTH 1,
        vbeln TYPE c LENGTH 10,
        posnr TYPE n LENGTH 6,
        pspnr TYPE n LENGTH 8,
        lifnr TYPE c LENGTH 10,
        kunnr TYPE c LENGTH 10,
        labst TYPE p LENGTH 13 DECIMALS 3,
        insme TYPE p LENGTH 13 DECIMALS 3,
        speme TYPE p LENGTH 13 DECIMALS 3,
        meins TYPE c LENGTH 3,
      END OF ty_s_stock_overview.
    "! The stock overview
    TYPES ty_t_stock_overview TYPE STANDARD TABLE OF ty_s_stock_overview WITH EMPTY KEY.

    "! Reads the general data and, with iv_werks, the plant data of a material
    "! @parameter es_mara | the general data
    "! @parameter es_marc | the plant data
    METHODS read
      IMPORTING
        iv_matnr    TYPE clike
        iv_werks    TYPE clike OPTIONAL
      EXPORTING
        es_mara     TYPE ty_s_mara
        es_marc     TYPE ty_s_marc
        ev_is_error TYPE abap_bool
        et_bapiret  TYPE bapirettab.

    "! Changes material master data (BAPI_MATERIAL_SAVEDATA) - the data
    "! structures with their X structures; MATERIAL in is_headdata is filled
    "! @parameter it_taxclass | the tax classifications per country (table TAXCLASSIFICATIONS), saved with the sales data
    "!                          (rows with fields named like those of BAPI_MLAN)
    "! @parameter is_headdata | fields named like those of BAPIMATHEAD
    "! @parameter is_clientdata | fields named like those of BAPI_MARA
    "! @parameter is_clientdatax | fields named like those of BAPI_MARAX
    "! @parameter is_plantdata | fields named like those of BAPI_MARC
    "! @parameter is_plantdatax | fields named like those of BAPI_MARCX
    "! @parameter it_uom | rows with fields named like those of BAPI_MARM
    "! @parameter it_uomx | rows with fields named like those of BAPI_MARMX
    "! @parameter is_salesdata | fields named like those of BAPI_MVKE
    "! @parameter is_salesdatax | fields named like those of BAPI_MVKEX
    METHODS change
      IMPORTING
        iv_matnr        TYPE clike
        is_headdata     TYPE any OPTIONAL
        is_clientdata   TYPE any OPTIONAL
        is_clientdatax  TYPE any OPTIONAL
        is_plantdata    TYPE any OPTIONAL
        is_plantdatax   TYPE any OPTIONAL
        it_uom          TYPE STANDARD TABLE OPTIONAL
        it_uomx         TYPE STANDARD TABLE OPTIONAL
        is_salesdata    TYPE any OPTIONAL
        is_salesdatax   TYPE any OPTIONAL
        it_taxclass     TYPE STANDARD TABLE OPTIONAL
        iv_commit       TYPE abap_bool DEFAULT abap_false
      EXPORTING
        ev_is_error     TYPE abap_bool
        et_bapiret      TYPE bapirettab.

    "! Changes gross weight, net weight and weight unit
    METHODS change_weight
      IMPORTING
        iv_matnr    TYPE clike
        iv_brgew    TYPE numeric
        iv_ntgew    TYPE numeric
        iv_gewei    TYPE clike
        iv_commit   TYPE abap_bool DEFAULT abap_false
      EXPORTING
        ev_is_error TYPE abap_bool
        et_bapiret  TYPE bapirettab.

    "! Changes the MRP controller of a material in a plant
    METHODS change_mrp_controller
      IMPORTING
        iv_matnr    TYPE clike
        iv_werks    TYPE clike
        iv_dispo    TYPE clike
        iv_commit   TYPE abap_bool DEFAULT abap_false
      EXPORTING
        ev_is_error TYPE abap_bool
        et_bapiret  TYPE bapirettab.

    "! Sets or removes the deletion flag - client wide, or in one plant with iv_werks
    METHODS set_deletion_flag
      IMPORTING
        iv_matnr    TYPE clike
        iv_werks    TYPE clike OPTIONAL
        iv_flag     TYPE abap_bool DEFAULT abap_true
        iv_commit   TYPE abap_bool DEFAULT abap_false
      EXPORTING
        ev_is_error TYPE abap_bool
        et_bapiret  TYPE bapirettab.

    "! Reads the short texts of materials in one language (MAKT)
    "! @parameter et_makt | the short texts
    METHODS read_texts
      IMPORTING
        it_matnr    TYPE STANDARD TABLE
        iv_spras    TYPE clike DEFAULT sy-langu
      EXPORTING
        et_makt     TYPE ty_t_makt
        ev_is_error TYPE abap_bool
        et_bapiret  TYPE bapirettab.

    "! Reads the units of measure of materials (MARM) - all, or one with iv_meinh
    "! @parameter et_marm | the units of measure
    METHODS read_units
      IMPORTING
        it_matnr    TYPE STANDARD TABLE
        iv_meinh    TYPE clike OPTIONAL
      EXPORTING
        et_marm     TYPE ty_t_marm
        ev_is_error TYPE abap_bool
        et_bapiret  TYPE bapirettab.

    "! Reads the valuation of materials in a valuation area (MBEW), with the
    "! currency of the company code of the area (T001K, T001). The price that
    "! counts is VERPR for price control V, STPRS otherwise, per PEINH units.
    "! @parameter iv_bwtar | valuation type - empty: the material without split valuation
    "! @parameter et_valuation | the valuations
    METHODS read_valuation
      IMPORTING
        it_matnr    TYPE STANDARD TABLE
        iv_bwkey    TYPE clike
        iv_bwtar    TYPE clike OPTIONAL
      EXPORTING
        et_valuation TYPE ty_t_valuation
        ev_is_error  TYPE abap_bool
        et_bapiret   TYPE bapirettab.

    "! Reads the stock of materials per storage location (MARD)
    "! @parameter iv_werks | the plant - empty: all
    "! @parameter iv_lgort | the storage location - empty: all
    "! @parameter et_mard | the stocks per storage location
    METHODS read_stock
      IMPORTING
        it_matnr    TYPE STANDARD TABLE
        iv_werks    TYPE clike OPTIONAL
        iv_lgort    TYPE clike OPTIONAL
      EXPORTING
        et_mard     TYPE ty_t_mard
        ev_is_error TYPE abap_bool
        et_bapiret  TYPE bapirettab.

    "! Reads the stock of materials per batch (MCHB)
    "! @parameter iv_werks | the plant - empty: all
    "! @parameter iv_lgort | the storage location - empty: all
    "! @parameter et_mchb | the stocks per batch
    METHODS read_batch_stock
      IMPORTING
        it_matnr    TYPE STANDARD TABLE
        iv_werks    TYPE clike OPTIONAL
        iv_lgort    TYPE clike OPTIONAL
      EXPORTING
        et_mchb     TYPE ty_t_mchb
        ev_is_error TYPE abap_bool
        et_bapiret  TYPE bapirettab.


    "! Reads the short text of one material in one language (MAKT_SINGLE_READ) -
    "! read_texts( ) reads the texts of many
    "! @parameter es_makt | the short text
    METHODS read_description
      IMPORTING
        iv_matnr    TYPE clike
        iv_spras    TYPE clike DEFAULT sy-langu
      EXPORTING
        es_makt     TYPE ty_s_makt
        ev_maktx    TYPE string
        ev_is_error TYPE abap_bool
        et_bapiret  TYPE bapirettab.

    "! Converts a quantity into another unit of the same dimension
    "! (UNIT_CONVERSION_SIMPLE). The conversion is that of the units of
    "! measure (T006), not of a material: for the units of a material
    "! see read_units( ).
    "! @parameter iv_round_sign | '+' rounds up, '-' rounds down, 'X' commercially, space not at all
    "! @parameter ev_menge      | the quantity in iv_meins_out - its type sets the decimals
    METHODS convert_unit
      IMPORTING
        iv_menge      TYPE numeric
        iv_meins_in   TYPE clike
        iv_meins_out  TYPE clike
        iv_round_sign TYPE clike DEFAULT space
      EXPORTING
        ev_menge      TYPE numeric
        ev_is_error   TYPE abap_bool
        et_bapiret    TYPE bapirettab.

    "! Reads general material data (MARA) by ranges - an empty range does not restrict its field
    "! @parameter it_selopt   | ranges for any other field of MARA, by field name
    "! @parameter iv_max_rows | at most that many rows - 0: all, then a range is required
    "! @parameter et_mara | the general data
    METHODS read_list
      IMPORTING
        it_matnr     TYPE STANDARD TABLE OPTIONAL
        it_mtart     TYPE STANDARD TABLE OPTIONAL
        it_matkl     TYPE STANDARD TABLE OPTIONAL
        it_ean11     TYPE STANDARD TABLE OPTIONAL
        it_selopt    TYPE zabaputil_cl_util_util_context=>ty_t_filter_multi OPTIONAL
        iv_max_rows  TYPE i DEFAULT 0
      EXPORTING
        et_mara      TYPE ty_t_mara
        ev_is_error  TYPE abap_bool
        et_bapiret   TYPE bapirettab.

    "! Reads plant data of materials (MARC) by ranges - an empty range does not restrict its field
    "! @parameter it_selopt   | ranges for any other field of MARC, by field name
    "! @parameter iv_max_rows | at most that many rows - 0: all, then a range is required
    "! @parameter et_marc | the plant data
    METHODS read_plant_list
      IMPORTING
        it_matnr     TYPE STANDARD TABLE OPTIONAL
        it_werks     TYPE STANDARD TABLE OPTIONAL
        it_selopt    TYPE zabaputil_cl_util_util_context=>ty_t_filter_multi OPTIONAL
        iv_max_rows  TYPE i DEFAULT 0
      EXPORTING
        et_marc      TYPE ty_t_marc
        ev_is_error  TYPE abap_bool
        et_bapiret   TYPE bapirettab.

    "! Reads sales order stock (MSKA) by ranges - an empty range does not restrict its field
    "! @parameter it_selopt   | ranges for any other field of MSKA, by field name
    "! @parameter iv_max_rows | at most that many rows - 0: all, then a range is required
    "! @parameter et_mska | the sales order stocks
    METHODS read_so_stock_list
      IMPORTING
        it_matnr     TYPE STANDARD TABLE OPTIONAL
        it_werks     TYPE STANDARD TABLE OPTIONAL
        it_lgort     TYPE STANDARD TABLE OPTIONAL
        it_charg     TYPE STANDARD TABLE OPTIONAL
        it_sobkz     TYPE STANDARD TABLE OPTIONAL
        it_vbeln     TYPE STANDARD TABLE OPTIONAL
        it_posnr     TYPE STANDARD TABLE OPTIONAL
        it_selopt    TYPE zabaputil_cl_util_util_context=>ty_t_filter_multi OPTIONAL
        iv_max_rows  TYPE i DEFAULT 0
      EXPORTING
        et_mska      TYPE ty_t_mska
        ev_is_error  TYPE abap_bool
        et_bapiret   TYPE bapirettab.

    "! Reads special stock at the vendor (MSLB) by ranges - an empty range does not restrict its field
    "! @parameter it_selopt   | ranges for any other field of MSLB, by field name
    "! @parameter iv_max_rows | at most that many rows - 0: all, then a range is required
    "! @parameter et_mslb | the stocks at vendors
    METHODS read_vendor_stock_list
      IMPORTING
        it_matnr     TYPE STANDARD TABLE OPTIONAL
        it_werks     TYPE STANDARD TABLE OPTIONAL
        it_charg     TYPE STANDARD TABLE OPTIONAL
        it_sobkz     TYPE STANDARD TABLE OPTIONAL
        it_lifnr     TYPE STANDARD TABLE OPTIONAL
        it_selopt    TYPE zabaputil_cl_util_util_context=>ty_t_filter_multi OPTIONAL
        iv_max_rows  TYPE i DEFAULT 0
      EXPORTING
        et_mslb      TYPE ty_t_mslb
        ev_is_error  TYPE abap_bool
        et_bapiret   TYPE bapirettab.

    "! Reads special stock at the customer (MSKU) by ranges - an empty range does not restrict its field
    "! @parameter it_selopt   | ranges for any other field of MSKU, by field name
    "! @parameter iv_max_rows | at most that many rows - 0: all, then a range is required
    "! @parameter et_msku | the stocks at customers
    METHODS read_cust_stock_list
      IMPORTING
        it_matnr     TYPE STANDARD TABLE OPTIONAL
        it_werks     TYPE STANDARD TABLE OPTIONAL
        it_charg     TYPE STANDARD TABLE OPTIONAL
        it_sobkz     TYPE STANDARD TABLE OPTIONAL
        it_kunnr     TYPE STANDARD TABLE OPTIONAL
        it_selopt    TYPE zabaputil_cl_util_util_context=>ty_t_filter_multi OPTIONAL
        iv_max_rows  TYPE i DEFAULT 0
      EXPORTING
        et_msku      TYPE ty_t_msku
        ev_is_error  TYPE abap_bool
        et_bapiret   TYPE bapirettab.

    "! Reads special stock from the vendor - consignment (MKOL) by ranges - an empty range does not restrict its field
    "! @parameter it_selopt   | ranges for any other field of MKOL, by field name
    "! @parameter iv_max_rows | at most that many rows - 0: all, then a range is required
    "! @parameter et_mkol | the vendor consignment stocks
    METHODS read_consign_stock_list
      IMPORTING
        it_matnr     TYPE STANDARD TABLE OPTIONAL
        it_werks     TYPE STANDARD TABLE OPTIONAL
        it_lgort     TYPE STANDARD TABLE OPTIONAL
        it_charg     TYPE STANDARD TABLE OPTIONAL
        it_sobkz     TYPE STANDARD TABLE OPTIONAL
        it_lifnr     TYPE STANDARD TABLE OPTIONAL
        it_selopt    TYPE zabaputil_cl_util_util_context=>ty_t_filter_multi OPTIONAL
        iv_max_rows  TYPE i DEFAULT 0
      EXPORTING
        et_mkol      TYPE ty_t_mkol
        ev_is_error  TYPE abap_bool
        et_bapiret   TYPE bapirettab.

    "! Reads valuation of sales order stock (EBEW) by ranges - an empty range does not restrict its field
    "! @parameter it_selopt   | ranges for any other field of EBEW, by field name
    "! @parameter iv_max_rows | at most that many rows - 0: all, then a range is required
    "! @parameter et_ebew | the valuations
    METHODS read_so_valuation_list
      IMPORTING
        it_matnr     TYPE STANDARD TABLE OPTIONAL
        it_bwkey     TYPE STANDARD TABLE OPTIONAL
        it_bwtar     TYPE STANDARD TABLE OPTIONAL
        it_sobkz     TYPE STANDARD TABLE OPTIONAL
        it_vbeln     TYPE STANDARD TABLE OPTIONAL
        it_posnr     TYPE STANDARD TABLE OPTIONAL
        it_selopt    TYPE zabaputil_cl_util_util_context=>ty_t_filter_multi OPTIONAL
        iv_max_rows  TYPE i DEFAULT 0
      EXPORTING
        et_ebew      TYPE ty_t_ebew
        ev_is_error  TYPE abap_bool
        et_bapiret   TYPE bapirettab.

    "! Reads project stock (MSPR) by ranges - an empty range does not restrict its field
    "! @parameter it_selopt   | ranges for any other field of MSPR, by field name
    "! @parameter iv_max_rows | at most that many rows - 0: all, then a range is required
    "! @parameter et_mspr | the project stocks
    METHODS read_project_stock_list
      IMPORTING
        it_matnr    TYPE STANDARD TABLE OPTIONAL
        it_werks    TYPE STANDARD TABLE OPTIONAL
        it_lgort    TYPE STANDARD TABLE OPTIONAL
        it_charg    TYPE STANDARD TABLE OPTIONAL
        it_sobkz    TYPE STANDARD TABLE OPTIONAL
        it_pspnr    TYPE STANDARD TABLE OPTIONAL
        it_selopt   TYPE zabaputil_cl_util_util_context=>ty_t_filter_multi OPTIONAL
        iv_max_rows TYPE i DEFAULT 0
      EXPORTING
        et_mspr     TYPE ty_t_mspr
        ev_is_error TYPE abap_bool
        et_bapiret  TYPE bapirettab.

    "! Reads the object links of documents (DRAD) by ranges - the documents of a material with DOKOB = MARA and the
    "! material number in OBJKY; an empty range does not restrict its field
    "! @parameter it_selopt   | ranges for any other field of DRAD, by field name
    "! @parameter iv_max_rows | at most that many rows - 0: all, then a range is required
    "! @parameter et_drad | the object links
    METHODS read_documents_list
      IMPORTING
        it_dokar    TYPE STANDARD TABLE OPTIONAL
        it_doknr    TYPE STANDARD TABLE OPTIONAL
        it_dokvr    TYPE STANDARD TABLE OPTIONAL
        it_doktl    TYPE STANDARD TABLE OPTIONAL
        it_dokob    TYPE STANDARD TABLE OPTIONAL
        it_objky    TYPE STANDARD TABLE OPTIONAL
        it_selopt   TYPE zabaputil_cl_util_util_context=>ty_t_filter_multi OPTIONAL
        iv_max_rows TYPE i DEFAULT 0
      EXPORTING
        et_drad     TYPE ty_t_drad
        ev_is_error TYPE abap_bool
        et_bapiret  TYPE bapirettab.

    "! Reads the stock of materials across the stock tables as one list: per storage location (MARD), per
    "! batch (MCHB) and, with iv_special, the special stocks - sales order (MSKA), project (MSPR), vendor
    "! consignment (MKOL), at the vendor (MSLB) and at the customer (MSKU). Every row carries the
    "! unrestricted (LABST), quality inspection (INSME) and blocked (SPEME) quantity in the base unit of
    "! the material; SOBKZ and the sales order item, WBS element, vendor or customer say whose stock it is.
    "! A storage location row is left out where the batches of that material, plant and storage location
    "! are listed. At least one range is required.
    "! @parameter it_lgort   | filled: the stock at the vendor and at the customer, which has no storage location, is not read
    "! @parameter it_charg   | filled: the stock per storage location, which has no batch, is not read
    "! @parameter iv_special | abap_false: MARD and MCHB only
    "! @parameter iv_zero    | abap_true: rows without any quantity as well
    "! @parameter et_stock | the stock rows
    METHODS read_stock_overview
      IMPORTING
        it_matnr    TYPE STANDARD TABLE OPTIONAL
        it_werks    TYPE STANDARD TABLE OPTIONAL
        it_lgort    TYPE STANDARD TABLE OPTIONAL
        it_charg    TYPE STANDARD TABLE OPTIONAL
        iv_special  TYPE abap_bool DEFAULT abap_true
        iv_zero     TYPE abap_bool DEFAULT abap_false
      EXPORTING
        et_stock    TYPE ty_t_stock_overview
        ev_is_error TYPE abap_bool
        et_bapiret  TYPE bapirettab.

ENDINTERFACE.
