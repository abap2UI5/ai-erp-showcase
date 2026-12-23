INTERFACE zabaputil_if_bus_ca_org
  PUBLIC.

    TYPES:
      "! A plant: fields of T001W
      BEGIN OF ty_s_t001w,
        werks    TYPE c LENGTH 4,
        name1    TYPE c LENGTH 30,
        name2    TYPE c LENGTH 30,
        bwkey    TYPE c LENGTH 4,
        kunnr    TYPE c LENGTH 10,
        lifnr    TYPE c LENGTH 10,
        fabkl    TYPE c LENGTH 2,
        stras    TYPE c LENGTH 30,
        pfach    TYPE c LENGTH 10,
        pstlz    TYPE c LENGTH 10,
        ort01    TYPE c LENGTH 25,
        land1    TYPE c LENGTH 3,
        regio    TYPE c LENGTH 3,
        counc    TYPE c LENGTH 3,
        cityc    TYPE c LENGTH 4,
        adrnr    TYPE c LENGTH 10,
        spras    TYPE c LENGTH 1,
        ekorg    TYPE c LENGTH 4,
        vkorg    TYPE c LENGTH 4,
        vtweg    TYPE c LENGTH 2,
        spart    TYPE c LENGTH 2,
        txjcd    TYPE c LENGTH 15,
        vlfkz    TYPE c LENGTH 1,
        nodetype TYPE c LENGTH 3,
        iwerk    TYPE c LENGTH 4,
      END OF ty_s_t001w.
    "! Plants
    TYPES ty_t_t001w TYPE STANDARD TABLE OF ty_s_t001w WITH EMPTY KEY.

    TYPES:
      "! A storage location: fields of T001L
      BEGIN OF ty_s_t001l,
        werks TYPE c LENGTH 4,
        lgort TYPE c LENGTH 4,
        lgobe TYPE c LENGTH 16,
        spart TYPE c LENGTH 2,
        xlong TYPE c LENGTH 1,
        xbufx TYPE c LENGTH 1,
        diskz TYPE c LENGTH 1,
        xblgo TYPE c LENGTH 1,
        xress TYPE c LENGTH 1,
        xhupf TYPE c LENGTH 1,
        parlg TYPE c LENGTH 4,
        vkorg TYPE c LENGTH 4,
        vtweg TYPE c LENGTH 2,
        vstel TYPE c LENGTH 4,
        lifnr TYPE c LENGTH 10,
        kunnr TYPE c LENGTH 10,
      END OF ty_s_t001l.
    "! Storage locations
    TYPES ty_t_t001l TYPE STANDARD TABLE OF ty_s_t001l WITH EMPTY KEY.

    TYPES:
      "! A valuation area: fields of T001K
      BEGIN OF ty_s_t001k,
        bwkey    TYPE c LENGTH 4,
        bukrs    TYPE c LENGTH 4,
        bwmod    TYPE c LENGTH 4,
        xbkng    TYPE c LENGTH 1,
        mlbwa    TYPE c LENGTH 1,
        mlbwv    TYPE c LENGTH 1,
        xvkbw    TYPE c LENGTH 1,
        erklaert TYPE c LENGTH 1,
        uprof    TYPE c LENGTH 4,
        wbpro    TYPE c LENGTH 4,
        mlast    TYPE c LENGTH 1,
        mlasv    TYPE c LENGTH 1,
        xlbpd    TYPE c LENGTH 1,
        xewrx    TYPE c LENGTH 1,
        x2fdo    TYPE c LENGTH 1,
        prsfr    TYPE c LENGTH 1,
        xefre    TYPE c LENGTH 1,
        efrej    TYPE n LENGTH 4,
      END OF ty_s_t001k.
    "! Valuation areas
    TYPES ty_t_t001k TYPE STANDARD TABLE OF ty_s_t001k WITH EMPTY KEY.

    TYPES:
      "! A company code: fields of T001
      BEGIN OF ty_s_t001,
        bukrs      TYPE c LENGTH 4,
        butxt      TYPE c LENGTH 25,
        ort01      TYPE c LENGTH 25,
        land1      TYPE c LENGTH 3,
        waers      TYPE c LENGTH 5,
        spras      TYPE c LENGTH 1,
        ktopl      TYPE c LENGTH 4,
        waabw      TYPE n LENGTH 2,
        periv      TYPE c LENGTH 2,
        kokfi      TYPE c LENGTH 1,
        rcomp      TYPE c LENGTH 6,
        adrnr      TYPE c LENGTH 10,
        stceg      TYPE c LENGTH 20,
        fikrs      TYPE c LENGTH 4,
        kkber      TYPE c LENGTH 4,
        xgsbe      TYPE c LENGTH 1,
        xprod      TYPE c LENGTH 1,
        ktop2      TYPE c LENGTH 4,
        umkrs      TYPE c LENGTH 4,
        bukrs_glob TYPE c LENGTH 6,
        fstva      TYPE c LENGTH 4,
        opvar      TYPE c LENGTH 4,
        wfvar      TYPE c LENGTH 4,
        mwskv      TYPE c LENGTH 2,
        mwska      TYPE c LENGTH 2,
        xnegp      TYPE c LENGTH 1,
        txjcd      TYPE c LENGTH 15,
      END OF ty_s_t001.
    "! Company codes
    TYPES ty_t_t001 TYPE STANDARD TABLE OF ty_s_t001 WITH EMPTY KEY.

    TYPES:
      "! A unit of measurement: fields of T006
      BEGIN OF ty_s_t006,
        msehi      TYPE c LENGTH 3,
        kzex3      TYPE c LENGTH 1,
        kzex6      TYPE c LENGTH 1,
        andec      TYPE i,
        kzkeh      TYPE c LENGTH 1,
        kzwob      TYPE c LENGTH 1,
        kz1eh      TYPE c LENGTH 1,
        kz2eh      TYPE c LENGTH 1,
        dimid      TYPE c LENGTH 6,
        zaehl      TYPE i,
        nennr      TYPE i,
        exp10      TYPE i,
        addko      TYPE p LENGTH 5 DECIMALS 6,
        expon      TYPE i,
        decan      TYPE i,
        isocode    TYPE c LENGTH 3,
        primary    TYPE c LENGTH 1,
        temp_value TYPE f,
        temp_unit  TYPE c LENGTH 3,
        famunit    TYPE c LENGTH 3,
        press_val  TYPE f,
        press_unit TYPE c LENGTH 3,
      END OF ty_s_t006.
    "! Units of measurement
    TYPES ty_t_t006 TYPE STANDARD TABLE OF ty_s_t006 WITH EMPTY KEY.

    TYPES:
      "! The text of a movement type: fields of T156T
      BEGIN OF ty_s_t156t,
        spras TYPE c LENGTH 1,
        bwart TYPE c LENGTH 3,
        sobkz TYPE c LENGTH 1,
        kzbew TYPE c LENGTH 1,
        kzzug TYPE c LENGTH 1,
        kzvbr TYPE c LENGTH 1,
        btext TYPE c LENGTH 20,
      END OF ty_s_t156t.
    "! Texts of movement types
    TYPES ty_t_t156t TYPE STANDARD TABLE OF ty_s_t156t WITH EMPTY KEY.

    TYPES:
      "! The name of a country: fields of T005T
      BEGIN OF ty_s_t005t,
        spras   TYPE c LENGTH 1,
        land1   TYPE c LENGTH 3,
        landx   TYPE c LENGTH 15,
        natio   TYPE c LENGTH 15,
        landx50 TYPE c LENGTH 50,
        natio50 TYPE c LENGTH 50,
      END OF ty_s_t005t.
    "! Country names
    TYPES ty_t_t005t TYPE STANDARD TABLE OF ty_s_t005t WITH EMPTY KEY.

    TYPES:
      "! The text of an activity type: fields of CSLT
      BEGIN OF ty_s_cslt,
        spras TYPE c LENGTH 1,
        kokrs TYPE c LENGTH 4,
        lstar TYPE c LENGTH 6,
        datbi TYPE d,
        ktext TYPE c LENGTH 20,
        ltext TYPE c LENGTH 40,
      END OF ty_s_cslt.
    "! Texts of activity types
    TYPES ty_t_cslt TYPE STANDARD TABLE OF ty_s_cslt WITH EMPTY KEY.

    "! Reads plants (T001W) by ranges - an empty range does not restrict its field
    "! @parameter it_selopt   | ranges for any other field of T001W, by field name
    "! @parameter iv_max_rows | at most that many rows - 0: all, then a range is required
    "! @parameter et_t001w | the plants
    METHODS read_plants_list
      IMPORTING
        it_werks     TYPE STANDARD TABLE OPTIONAL
        it_bwkey     TYPE STANDARD TABLE OPTIONAL
        it_land1     TYPE STANDARD TABLE OPTIONAL
        it_selopt    TYPE zabaputil_cl_util_util_context=>ty_t_filter_multi OPTIONAL
        iv_max_rows  TYPE i DEFAULT 0
      EXPORTING
        et_t001w     TYPE ty_t_t001w
        ev_is_error  TYPE abap_bool
        et_bapiret   TYPE bapirettab.

    "! Reads storage locations (T001L) by ranges - an empty range does not restrict its field
    "! @parameter it_selopt   | ranges for any other field of T001L, by field name
    "! @parameter iv_max_rows | at most that many rows - 0: all, then a range is required
    "! @parameter et_t001l | the storage locations
    METHODS read_storage_locs_list
      IMPORTING
        it_werks     TYPE STANDARD TABLE OPTIONAL
        it_lgort     TYPE STANDARD TABLE OPTIONAL
        it_selopt    TYPE zabaputil_cl_util_util_context=>ty_t_filter_multi OPTIONAL
        iv_max_rows  TYPE i DEFAULT 0
      EXPORTING
        et_t001l     TYPE ty_t_t001l
        ev_is_error  TYPE abap_bool
        et_bapiret   TYPE bapirettab.

    "! Reads valuation areas (T001K) by ranges - an empty range does not restrict its field
    "! @parameter it_selopt   | ranges for any other field of T001K, by field name
    "! @parameter iv_max_rows | at most that many rows - 0: all, then a range is required
    "! @parameter et_t001k | the valuation areas
    METHODS read_valuation_areas_list
      IMPORTING
        it_bwkey     TYPE STANDARD TABLE OPTIONAL
        it_bukrs     TYPE STANDARD TABLE OPTIONAL
        it_selopt    TYPE zabaputil_cl_util_util_context=>ty_t_filter_multi OPTIONAL
        iv_max_rows  TYPE i DEFAULT 0
      EXPORTING
        et_t001k     TYPE ty_t_t001k
        ev_is_error  TYPE abap_bool
        et_bapiret   TYPE bapirettab.

    "! Reads company codes (T001) by ranges - an empty range does not restrict its field
    "! @parameter it_selopt   | ranges for any other field of T001, by field name
    "! @parameter iv_max_rows | at most that many rows - 0: all, then a range is required
    "! @parameter et_t001 | the company codes
    METHODS read_company_codes_list
      IMPORTING
        it_bukrs     TYPE STANDARD TABLE OPTIONAL
        it_land1     TYPE STANDARD TABLE OPTIONAL
        it_waers     TYPE STANDARD TABLE OPTIONAL
        it_selopt    TYPE zabaputil_cl_util_util_context=>ty_t_filter_multi OPTIONAL
        iv_max_rows  TYPE i DEFAULT 0
      EXPORTING
        et_t001      TYPE ty_t_t001
        ev_is_error  TYPE abap_bool
        et_bapiret   TYPE bapirettab.

    "! Reads units of measurement (T006) by ranges - an empty range does not restrict its field
    "! @parameter it_selopt   | ranges for any other field of T006, by field name
    "! @parameter iv_max_rows | at most that many rows - 0: all, then a range is required
    "! @parameter et_t006 | the units
    METHODS read_units_list
      IMPORTING
        it_msehi     TYPE STANDARD TABLE OPTIONAL
        it_dimid     TYPE STANDARD TABLE OPTIONAL
        it_selopt    TYPE zabaputil_cl_util_util_context=>ty_t_filter_multi OPTIONAL
        iv_max_rows  TYPE i DEFAULT 0
      EXPORTING
        et_t006      TYPE ty_t_t006
        ev_is_error  TYPE abap_bool
        et_bapiret   TYPE bapirettab.

    "! Reads texts of movement types (T156T) by ranges - an empty range does not restrict its field
    "! @parameter it_selopt   | ranges for any other field of T156T, by field name
    "! @parameter iv_max_rows | at most that many rows - 0: all, then a range is required
    "! @parameter et_t156t | the texts
    METHODS read_movement_texts_list
      IMPORTING
        it_spras     TYPE STANDARD TABLE OPTIONAL
        it_bwart     TYPE STANDARD TABLE OPTIONAL
        it_selopt    TYPE zabaputil_cl_util_util_context=>ty_t_filter_multi OPTIONAL
        iv_max_rows  TYPE i DEFAULT 0
      EXPORTING
        et_t156t     TYPE ty_t_t156t
        ev_is_error  TYPE abap_bool
        et_bapiret   TYPE bapirettab.

    "! Reads country names (T005T) by ranges - an empty range does not restrict its field
    "! @parameter it_selopt   | ranges for any other field of T005T, by field name
    "! @parameter iv_max_rows | at most that many rows - 0: all, then a range is required
    "! @parameter et_t005t | the country names
    METHODS read_country_texts_list
      IMPORTING
        it_spras     TYPE STANDARD TABLE OPTIONAL
        it_land1     TYPE STANDARD TABLE OPTIONAL
        it_selopt    TYPE zabaputil_cl_util_util_context=>ty_t_filter_multi OPTIONAL
        iv_max_rows  TYPE i DEFAULT 0
      EXPORTING
        et_t005t     TYPE ty_t_t005t
        ev_is_error  TYPE abap_bool
        et_bapiret   TYPE bapirettab.

    "! Reads the texts of activity types (CSLT) by ranges - an empty range does not restrict its field
    "! @parameter it_selopt   | ranges for any other field of CSLT, by field name
    "! @parameter iv_max_rows | at most that many rows - 0: all, then a range is required
    "! @parameter et_cslt | the texts
    METHODS read_activity_texts_list
      IMPORTING
        it_spras    TYPE STANDARD TABLE OPTIONAL
        it_kokrs    TYPE STANDARD TABLE OPTIONAL
        it_lstar    TYPE STANDARD TABLE OPTIONAL
        it_datbi    TYPE STANDARD TABLE OPTIONAL
        it_selopt   TYPE zabaputil_cl_util_util_context=>ty_t_filter_multi OPTIONAL
        iv_max_rows TYPE i DEFAULT 0
      EXPORTING
        et_cslt     TYPE ty_t_cslt
        ev_is_error TYPE abap_bool
        et_bapiret  TYPE bapirettab.

ENDINTERFACE.
