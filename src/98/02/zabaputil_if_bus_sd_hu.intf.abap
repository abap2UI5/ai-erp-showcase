"! Handling units. The write methods reset the HU buffers (HU_PACKING_REFRESH)
"! before they post only with iv_commit = abap_true: with abap_false the
"! caller owns the LUW, the buffers hold the HUs its earlier calls created or
"! packed, and several calls - create, then pack - are committed together.
INTERFACE zabaputil_if_bus_sd_hu
  PUBLIC.

    TYPES:
      "! The header of a handling unit: fields of BAPIHUHEADER
      BEGIN OF ty_s_huheader,
        hu_id            TYPE c LENGTH 10,
        hu_exid          TYPE c LENGTH 20,
        hu_exid_type     TYPE c LENGTH 1,
        ship_point       TYPE c LENGTH 4,
        loading_point    TYPE c LENGTH 2,
        total_wght       TYPE p LENGTH 13 DECIMALS 3,
        load_wght        TYPE p LENGTH 13 DECIMALS 3,
        allowed_wght     TYPE p LENGTH 13 DECIMALS 3,
        tare_wght        TYPE p LENGTH 13 DECIMALS 3,
        unit_of_wt       TYPE c LENGTH 3,
        unit_of_wt_iso   TYPE c LENGTH 3,
        total_vol        TYPE p LENGTH 13 DECIMALS 3,
        load_vol         TYPE p LENGTH 13 DECIMALS 3,
        allowed_vol      TYPE p LENGTH 13 DECIMALS 3,
        tare_vol         TYPE p LENGTH 13 DECIMALS 3,
        volumeunit       TYPE c LENGTH 3,
        volumeunit_iso   TYPE c LENGTH 3,
        created_by       TYPE c LENGTH 12,
        created_date     TYPE d,
        created_time     TYPE t,
        changed_by       TYPE c LENGTH 12,
        changed_date     TYPE d,
        changed_time     TYPE t,
        sort_fld         TYPE c LENGTH 10,
        ship_mat         TYPE c LENGTH 18,
        lenght           TYPE p LENGTH 13 DECIMALS 3,
        width            TYPE p LENGTH 13 DECIMALS 3,
        height           TYPE p LENGTH 13 DECIMALS 3,
        unit_dim         TYPE c LENGTH 3,
        unit_dim_iso     TYPE c LENGTH 3,
        content          TYPE c LENGTH 40,
        pack_mat_type    TYPE c LENGTH 4,
        plant            TYPE c LENGTH 4,
        stge_loc         TYPE c LENGTH 4,
        warehouse_number TYPE c LENGTH 3,
        pack_mat_object  TYPE c LENGTH 2,
        pack_mat_obj_key TYPE c LENGTH 20,
        higher_level_hu  TYPE c LENGTH 10,
        closed_box       TYPE c LENGTH 1,
        ext_id_hu_2      TYPE c LENGTH 20,
        ship_mat_long    TYPE c LENGTH 40,
      END OF ty_s_huheader.
    "! Headers of handling units (BAPIHUHEADER)
    TYPES ty_t_huheader TYPE STANDARD TABLE OF ty_s_huheader WITH EMPTY KEY.

    TYPES:
      "! An item of a handling unit: fields of BAPIHUITEM
      BEGIN OF ty_s_huitem,
        hu_exid           TYPE c LENGTH 20,
        hu_item_number    TYPE n LENGTH 6,
        hu_item_type      TYPE c LENGTH 1,
        lower_level_exid  TYPE c LENGTH 20,
        object_doc        TYPE c LENGTH 10,
        obj_item_number   TYPE n LENGTH 6,
        pack_qty          TYPE p LENGTH 13 DECIMALS 3,
        base_unit_qty     TYPE c LENGTH 3,
        base_unit_qty_iso TYPE c LENGTH 3,
        alt_unit_qty      TYPE c LENGTH 3,
        alt_unit_qty_iso  TYPE c LENGTH 3,
        material          TYPE c LENGTH 18,
        batch             TYPE c LENGTH 10,
        plant             TYPE c LENGTH 4,
        stge_loc          TYPE c LENGTH 4,
        stock_cat         TYPE c LENGTH 1,
        spec_stock        TYPE c LENGTH 1,
        sp_stck_no        TYPE c LENGTH 16,
        material_partner  TYPE c LENGTH 35,
        expirydate        TYPE d,
        gr_date           TYPE d,
        material_long     TYPE c LENGTH 40,
      END OF ty_s_huitem.
    "! Items of handling units (BAPIHUITEM)
    TYPES ty_t_huitem TYPE STANDARD TABLE OF ty_s_huitem WITH EMPTY KEY.

    TYPES:
      "! The header of a handling unit: fields of VEKP
      BEGIN OF ty_s_vekp,
        venum      TYPE c LENGTH 10,
        exidv      TYPE c LENGTH 20,
        exida      TYPE c LENGTH 1,
        vstel      TYPE c LENGTH 4,
        lstel      TYPE c LENGTH 2,
        brgew      TYPE p LENGTH 13 DECIMALS 3,
        ntgew      TYPE p LENGTH 13 DECIMALS 3,
        magew      TYPE p LENGTH 13 DECIMALS 3,
        tarag      TYPE p LENGTH 13 DECIMALS 3,
        gewei      TYPE c LENGTH 3,
        gewei_tare TYPE c LENGTH 3,
        gewei_max  TYPE c LENGTH 3,
        btvol      TYPE p LENGTH 13 DECIMALS 3,
        ntvol      TYPE p LENGTH 13 DECIMALS 3,
        mavol      TYPE p LENGTH 13 DECIMALS 3,
        tavol      TYPE p LENGTH 13 DECIMALS 3,
        voleh      TYPE c LENGTH 3,
        ernam      TYPE c LENGTH 12,
        erdat      TYPE d,
        eruhr      TYPE t,
        aenam      TYPE c LENGTH 12,
        aedat      TYPE d,
        sortl      TYPE c LENGTH 10,
        vhilm      TYPE c LENGTH 40,
        vhilm_ku   TYPE c LENGTH 35,
        laeng      TYPE p LENGTH 13 DECIMALS 3,
        breit      TYPE p LENGTH 13 DECIMALS 3,
        hoehe      TYPE p LENGTH 13 DECIMALS 3,
        meabm      TYPE c LENGTH 3,
        inhalt     TYPE c LENGTH 40,
        vhart      TYPE c LENGTH 4,
        magrv      TYPE c LENGTH 4,
        werks      TYPE c LENGTH 4,
        lgort      TYPE c LENGTH 4,
        lgnum      TYPE c LENGTH 3,
        vpobj      TYPE c LENGTH 2,
        vpobjkey   TYPE c LENGTH 20,
        uevel      TYPE c LENGTH 10,
        status     TYPE c LENGTH 4,
        kzgvh      TYPE c LENGTH 1,
        exidv2     TYPE c LENGTH 20,
      END OF ty_s_vekp.
    "! Headers of handling units
    TYPES ty_t_vekp TYPE STANDARD TABLE OF ty_s_vekp WITH EMPTY KEY.

    TYPES:
      "! An item of a handling unit: fields of VEPO
      BEGIN OF ty_s_vepo,
        venum  TYPE c LENGTH 10,
        vepos  TYPE n LENGTH 6,
        velin  TYPE c LENGTH 1,
        vbeln  TYPE c LENGTH 10,
        posnr  TYPE n LENGTH 6,
        unvel  TYPE c LENGTH 10,
        vemng  TYPE p LENGTH 13 DECIMALS 3,
        vemeh  TYPE c LENGTH 3,
        altme  TYPE c LENGTH 3,
        matnr  TYPE c LENGTH 40,
        kdmat  TYPE c LENGTH 35,
        charg  TYPE c LENGTH 10,
        werks  TYPE c LENGTH 4,
        lgort  TYPE c LENGTH 4,
        bestq  TYPE c LENGTH 1,
        sobkz  TYPE c LENGTH 1,
        sonum  TYPE c LENGTH 16,
        wdatu  TYPE d,
        vfdat  TYPE d,
        pstyv  TYPE c LENGTH 4,
        serail TYPE c LENGTH 4,
        qplos  TYPE n LENGTH 12,
      END OF ty_s_vepo.
    "! Items of handling units
    TYPES ty_t_vepo TYPE STANDARD TABLE OF ty_s_vepo WITH EMPTY KEY.

    "! Creates a handling unit (BAPI_HU_CREATE)
    "! @parameter iv_vhilm | packaging material
    "! @parameter iv_exidv | external HU number, initial: from the number range
    METHODS create
      IMPORTING
        iv_vhilm    TYPE clike
        iv_werks    TYPE clike
        iv_lgort    TYPE clike OPTIONAL
        iv_exidv    TYPE clike OPTIONAL
        iv_commit   TYPE abap_bool DEFAULT abap_false
      EXPORTING
        ev_exidv    TYPE string
        ev_is_error TYPE abap_bool
        et_bapiret  TYPE bapirettab.

    "! Reads header and items of a handling unit (BAPI_HU_GETLIST)
    "! @parameter es_header | the header
    "! @parameter et_item | the items
    METHODS read
      IMPORTING
        iv_exidv    TYPE clike
      EXPORTING
        es_header   TYPE ty_s_huheader
        et_item     TYPE ty_t_huitem
        ev_is_error TYPE abap_bool
        et_bapiret  TYPE bapirettab.

    "! Packs a material quantity into a handling unit (BAPI_HU_PACK)
    METHODS pack_material
      IMPORTING
        iv_exidv    TYPE clike
        iv_matnr    TYPE clike
        iv_quantity TYPE numeric
        iv_unit     TYPE clike
        iv_werks    TYPE clike
        iv_lgort    TYPE clike OPTIONAL
        iv_charg    TYPE clike OPTIONAL
        iv_commit   TYPE abap_bool DEFAULT abap_false
      EXPORTING
        ev_is_error TYPE abap_bool
        et_bapiret  TYPE bapirettab.

    "! Packs a handling unit into another one (BAPI_HU_PACK)
    METHODS pack_hu
      IMPORTING
        iv_exidv     TYPE clike
        iv_exidv_sub TYPE clike
        iv_commit    TYPE abap_bool DEFAULT abap_false
      EXPORTING
        ev_is_error  TYPE abap_bool
        et_bapiret   TYPE bapirettab.

    "! Unpacks a material quantity from a handling unit (BAPI_HU_UNPACK)
    METHODS unpack_material
      IMPORTING
        iv_exidv    TYPE clike
        iv_matnr    TYPE clike
        iv_quantity TYPE numeric
        iv_unit     TYPE clike
        iv_werks    TYPE clike
        iv_lgort    TYPE clike OPTIONAL
        iv_charg    TYPE clike OPTIONAL
        iv_commit   TYPE abap_bool DEFAULT abap_false
      EXPORTING
        ev_is_error TYPE abap_bool
        et_bapiret  TYPE bapirettab.

    "! Unpacks a handling unit from another one (BAPI_HU_UNPACK)
    METHODS unpack_hu
      IMPORTING
        iv_exidv     TYPE clike
        iv_exidv_sub TYPE clike
        iv_commit    TYPE abap_bool DEFAULT abap_false
      EXPORTING
        ev_is_error  TYPE abap_bool
        et_bapiret   TYPE bapirettab.

    "! Deletes a handling unit (BAPI_HU_DELETE)
    METHODS delete
      IMPORTING
        iv_exidv    TYPE clike
        iv_commit   TYPE abap_bool DEFAULT abap_false
      EXPORTING
        ev_is_error TYPE abap_bool
        et_bapiret  TYPE bapirettab.

    "! Reads handling unit headers (VEKP) by ranges - an empty range does not restrict its field
    "! @parameter it_selopt   | ranges for any other field of VEKP, by field name
    "! @parameter iv_max_rows | at most that many rows - 0: all, then a range is required
    "! @parameter et_vekp | the headers
    METHODS read_list
      IMPORTING
        it_venum     TYPE STANDARD TABLE OPTIONAL
        it_exidv     TYPE STANDARD TABLE OPTIONAL
        it_vhilm     TYPE STANDARD TABLE OPTIONAL
        it_vpobj     TYPE STANDARD TABLE OPTIONAL
        it_vpobjkey  TYPE STANDARD TABLE OPTIONAL
        it_werks     TYPE STANDARD TABLE OPTIONAL
        it_lgort     TYPE STANDARD TABLE OPTIONAL
        it_selopt    TYPE zabaputil_cl_util_util_context=>ty_t_filter_multi OPTIONAL
        iv_max_rows  TYPE i DEFAULT 0
      EXPORTING
        et_vekp      TYPE ty_t_vekp
        ev_is_error  TYPE abap_bool
        et_bapiret   TYPE bapirettab.

    "! Reads handling unit items (VEPO) by ranges - an empty range does not restrict its field
    "! @parameter it_selopt   | ranges for any other field of VEPO, by field name
    "! @parameter iv_max_rows | at most that many rows - 0: all, then a range is required
    "! @parameter et_vepo | the items
    METHODS read_items_list
      IMPORTING
        it_venum     TYPE STANDARD TABLE OPTIONAL
        it_vbeln     TYPE STANDARD TABLE OPTIONAL
        it_posnr     TYPE STANDARD TABLE OPTIONAL
        it_matnr     TYPE STANDARD TABLE OPTIONAL
        it_charg     TYPE STANDARD TABLE OPTIONAL
        it_selopt    TYPE zabaputil_cl_util_util_context=>ty_t_filter_multi OPTIONAL
        iv_max_rows  TYPE i DEFAULT 0
      EXPORTING
        et_vepo      TYPE ty_t_vepo
        ev_is_error  TYPE abap_bool
        et_bapiret   TYPE bapirettab.

ENDINTERFACE.
