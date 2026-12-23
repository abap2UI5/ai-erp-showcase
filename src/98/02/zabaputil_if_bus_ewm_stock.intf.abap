"! EWM stock. All /SCWM/ objects are reached dynamically, so the class
"! activates in systems without EWM and fails only when it is called there.
"! A posting sets the warehouse number in the EWM transaction manager where
"! it knows one (ewm_set_lgnum) and ends with ewm_finish( ), which cleans
"! the manager up after a commit.
INTERFACE zabaputil_if_bus_ewm_stock
  PUBLIC.

    "! product id as the EWM tables and modules hold it (16 bytes)
    TYPES ty_matid TYPE x LENGTH 16.

    TYPES:
      "! A storage bin: fields of /SCWM/LAGP
      BEGIN OF ty_s_lagp,
        lgnum      TYPE c LENGTH 4,
        lgpla      TYPE c LENGTH 18,
        lgtyp      TYPE c LENGTH 4,
        lgber      TYPE c LENGTH 4,
        lptyp      TYPE c LENGTH 4,
        aisle      TYPE c LENGTH 18,
        stack      TYPE c LENGTH 18,
        lvl_v      TYPE c LENGTH 18,
        guid_loc   TYPE x LENGTH 16,
        kzler      TYPE c LENGTH 1,
        kzvol      TYPE c LENGTH 1,
        skzua      TYPE c LENGTH 1,
        skzue      TYPE c LENGTH 1,
        skzsi      TYPE c LENGTH 1,
        max_weight TYPE p LENGTH 8 DECIMALS 3,
        weight     TYPE p LENGTH 8 DECIMALS 3,
        unit_w     TYPE c LENGTH 3,
        max_volume TYPE p LENGTH 8 DECIMALS 3,
        volume     TYPE p LENGTH 8 DECIMALS 3,
        unit_v     TYPE c LENGTH 3,
        max_capa   TYPE p LENGTH 8 DECIMALS 3,
        capa       TYPE p LENGTH 8 DECIMALS 3,
        flgmove    TYPE c LENGTH 1,
        created_by TYPE c LENGTH 12,
        created_at TYPE p LENGTH 15 DECIMALS 0,
        changed_by TYPE c LENGTH 12,
        changed_at TYPE p LENGTH 15 DECIMALS 0,
      END OF ty_s_lagp.
    "! Storage bins
    TYPES ty_t_lagp TYPE STANDARD TABLE OF ty_s_lagp WITH EMPTY KEY.

    TYPES:
      "! Available stock on a storage bin: fields of /SCWM/AQUA
      BEGIN OF ty_s_aqua,
        lgnum         TYPE c LENGTH 4,
        lgtyp         TYPE c LENGTH 4,
        lgpla         TYPE c LENGTH 18,
        guid_parent   TYPE x LENGTH 16,
        guid_stock    TYPE x LENGTH 16,
        flgmove       TYPE c LENGTH 1,
        vsi           TYPE c LENGTH 1,
        matid         TYPE x LENGTH 16,
        batchid       TYPE x LENGTH 16,
        cat           TYPE c LENGTH 2,
        stock_usage   TYPE c LENGTH 1,
        owner         TYPE c LENGTH 10,
        owner_role    TYPE c LENGTH 2,
        entitled      TYPE c LENGTH 10,
        entitled_role TYPE c LENGTH 2,
        stock_doccat  TYPE c LENGTH 3,
        stock_docno   TYPE c LENGTH 35,
        stock_itmno   TYPE n LENGTH 10,
        doccat        TYPE c LENGTH 3,
        wdatu         TYPE p LENGTH 15 DECIMALS 0,
        vfdat         TYPE d,
        coo           TYPE c LENGTH 3,
        idplate       TYPE c LENGTH 20,
        quan          TYPE p LENGTH 16 DECIMALS 14,
        quana         TYPE p LENGTH 16 DECIMALS 14,
        unit          TYPE c LENGTH 3,
      END OF ty_s_aqua.
    "! Available stock
    TYPES ty_t_aqua TYPE STANDARD TABLE OF ty_s_aqua WITH EMPTY KEY.

    TYPES:
      "! A quant as the stock monitor lists it: fields of /SCWM/S_STOCK_MON
      BEGIN OF ty_s_stock_mon,
        lgnum         TYPE c LENGTH 4,
        lgtyp         TYPE c LENGTH 4,
        lgpla         TYPE c LENGTH 18,
        rsrc          TYPE c LENGTH 18,
        huident       TYPE c LENGTH 20,
        guid_parent   TYPE x LENGTH 16,
        guid_stock    TYPE x LENGTH 16,
        matid         TYPE x LENGTH 16,
        matnr         TYPE c LENGTH 40,
        maktx         TYPE c LENGTH 40,
        batchid       TYPE x LENGTH 16,
        charg         TYPE c LENGTH 10,
        cat           TYPE c LENGTH 2,
        stock_usage   TYPE c LENGTH 1,
        owner         TYPE c LENGTH 10,
        owner_role    TYPE c LENGTH 2,
        entitled      TYPE c LENGTH 10,
        entitled_role TYPE c LENGTH 2,
        stock_doccat  TYPE c LENGTH 3,
        stock_docno   TYPE c LENGTH 35,
        stock_itmno   TYPE n LENGTH 10,
        doccat        TYPE c LENGTH 3,
        quan          TYPE p LENGTH 16 DECIMALS 14,
        meins         TYPE c LENGTH 3,
        quana         TYPE p LENGTH 16 DECIMALS 14,
        altme         TYPE c LENGTH 3,
        vfdat         TYPE d,
        wdatu         TYPE p LENGTH 15 DECIMALS 0,
        ui_wdatu      TYPE d,
        coo           TYPE c LENGTH 3,
        brestr        TYPE c LENGTH 1,
        idplate       TYPE c LENGTH 20,
        weight        TYPE p LENGTH 8 DECIMALS 3,
        unit_w        TYPE c LENGTH 3,
        volum         TYPE p LENGTH 8 DECIMALS 3,
        unit_v        TYPE c LENGTH 3,
      END OF ty_s_stock_mon.
    "! Quants of the stock monitor (/SCWM/TT_STOCK_MON)
    TYPES ty_t_stock_mon TYPE STANDARD TABLE OF ty_s_stock_mon WITH EMPTY KEY.

    TYPES:
      "! The packing data of a warehouse product: fields of /SCWM/S_MATERIAL_PACK
      BEGIN OF ty_s_material_pack,
        matid      TYPE x LENGTH 16,
        pmtyp      TYPE c LENGTH 4,
        hutyp      TYPE c LENGTH 4,
        maxl       TYPE p LENGTH 7 DECIMALS 3,
        maxb       TYPE p LENGTH 7 DECIMALS 3,
        maxh       TYPE p LENGTH 7 DECIMALS 3,
        maxdim_uom TYPE c LENGTH 3,
        maxw       TYPE p LENGTH 7 DECIMALS 3,
        maxw_uom   TYPE c LENGTH 3,
        maxv       TYPE p LENGTH 7 DECIMALS 3,
        maxv_uom   TYPE c LENGTH 3,
        maxc       TYPE p LENGTH 7 DECIMALS 3,
      END OF ty_s_material_pack.
    "! Packing data of warehouse products
    TYPES ty_t_material_pack TYPE STANDARD TABLE OF ty_s_material_pack WITH EMPTY KEY.

    TYPES:
      "! The attributes of a product that do not depend on the warehouse: fields of /SCWM/S_MATERIAL_GLOBAL
      BEGIN OF ty_s_material_global,
        matid     TYPE x LENGTH 16,
        matnr     TYPE c LENGTH 40,
        maktx     TYPE c LENGTH 40,
        meins     TYPE c LENGTH 3,
        matkl     TYPE c LENGTH 9,
        batch_req TYPE c LENGTH 1,
        brgew     TYPE p LENGTH 7 DECIMALS 3,
        ntgew     TYPE p LENGTH 7 DECIMALS 3,
        gewei     TYPE c LENGTH 3,
        volum     TYPE p LENGTH 7 DECIMALS 3,
        voleh     TYPE c LENGTH 3,
      END OF ty_s_material_global.
    "! Products
    TYPES ty_t_material_global TYPE STANDARD TABLE OF ty_s_material_global WITH EMPTY KEY.

    TYPES:
      "! A unit of measure of a product: fields of /SCWM/S_MATERIAL_UOM
      BEGIN OF ty_s_material_uom,
        matid TYPE x LENGTH 16,
        meinh TYPE c LENGTH 3,
        umrez TYPE p LENGTH 3 DECIMALS 0,
        umren TYPE p LENGTH 3 DECIMALS 0,
        ean11 TYPE c LENGTH 18,
        numtp TYPE c LENGTH 2,
        laeng TYPE p LENGTH 7 DECIMALS 3,
        breit TYPE p LENGTH 7 DECIMALS 3,
        hoehe TYPE p LENGTH 7 DECIMALS 3,
        meabm TYPE c LENGTH 3,
        volum TYPE p LENGTH 7 DECIMALS 3,
        voleh TYPE c LENGTH 3,
        brgew TYPE p LENGTH 7 DECIMALS 3,
        ntgew TYPE p LENGTH 7 DECIMALS 3,
        gewei TYPE c LENGTH 3,
      END OF ty_s_material_uom.
    "! Units of measure of products (/SCWM/TT_MATERIAL_UOM)
    TYPES ty_t_material_uom TYPE STANDARD TABLE OF ty_s_material_uom WITH EMPTY KEY.

    TYPES:
      "! The global data of a product: fields of the parameter ES_DATA of /SCMB/MDL_PRODUCT_READ
      BEGIN OF ty_s_mdl_product,
        matid TYPE x LENGTH 16,
        matnr TYPE c LENGTH 40,
        maktx TYPE c LENGTH 40,
        meins TYPE c LENGTH 3,
        matkl TYPE c LENGTH 9,
        brgew TYPE p LENGTH 7 DECIMALS 3,
        ntgew TYPE p LENGTH 7 DECIMALS 3,
        gewei TYPE c LENGTH 3,
        volum TYPE p LENGTH 7 DECIMALS 3,
        voleh TYPE c LENGTH 3,
      END OF ty_s_mdl_product.
    "! Products
    TYPES ty_t_mdl_product TYPE STANDARD TABLE OF ty_s_mdl_product WITH EMPTY KEY.

    TYPES:
      "! A serial number of stock on a storage bin: fields of the table of the parameter ET_DATA of /SCWM/WIP_BIN_SERID
      BEGIN OF ty_s_serid,
        lgnum       TYPE c LENGTH 4,
        lgpla       TYPE c LENGTH 18,
        huident     TYPE c LENGTH 20,
        guid_parent TYPE x LENGTH 16,
        guid_stock  TYPE x LENGTH 16,
        matid       TYPE x LENGTH 16,
        matnr       TYPE c LENGTH 40,
        serid       TYPE c LENGTH 30,
      END OF ty_s_serid.
    "! Serial numbers of stock
    TYPES ty_t_serid TYPE STANDARD TABLE OF ty_s_serid WITH EMPTY KEY.

    TYPES:
      "! A level of a packaging specification: fields of the header, the content and the level of /SCWM/S_PACKSPEC_NESTED
      BEGIN OF ty_s_packspec,
        guid_ps     TYPE x LENGTH 16,
        ps_id       TYPE c LENGTH 35,
        ps_group    TYPE c LENGTH 4,
        status      TYPE c LENGTH 1,
        description TYPE c LENGTH 40,
        matid       TYPE x LENGTH 16,
        quan        TYPE p LENGTH 7 DECIMALS 3,
        unit        TYPE c LENGTH 3,
        level_seq   TYPE n LENGTH 2,
        level_type  TYPE c LENGTH 4,
        hutyp       TYPE c LENGTH 4,
        hu_matid    TYPE x LENGTH 16,
        trgqty      TYPE p LENGTH 7 DECIMALS 3,
        total_quan  TYPE p LENGTH 7 DECIMALS 3,
        total_unit  TYPE c LENGTH 3,
        quancla     TYPE c LENGTH 1,
      END OF ty_s_packspec.
    "! Packaging specifications, one row per level
    TYPES ty_t_packspec TYPE STANDARD TABLE OF ty_s_packspec WITH EMPTY KEY.

    TYPES:
      "! A batch: fields of the parameter ES_BATCH of /SCWM/CL_BATCH_APPL->GET_BATCH
      BEGIN OF ty_s_batch,
        matid   TYPE x LENGTH 16,
        batchid TYPE x LENGTH 16,
        matnr   TYPE c LENGTH 40,
        charg   TYPE c LENGTH 10,
        class   TYPE c LENGTH 18,
        vfdat   TYPE d,
        hsdat   TYPE d,
        coo     TYPE c LENGTH 3,
        brestr  TYPE c LENGTH 1,
      END OF ty_s_batch.
    "! Batches
    TYPES ty_t_batch TYPE STANDARD TABLE OF ty_s_batch WITH EMPTY KEY.

    TYPES:
      "! A numeric characteristic value of a batch: fields of BAPI1003_ALLOC_VALUES_NUM
      BEGIN OF ty_s_batch_val_num,
        charact        TYPE c LENGTH 30,
        value_from     TYPE f,
        value_to       TYPE f,
        value_relation TYPE c LENGTH 1,
        unit_from      TYPE c LENGTH 3,
        unit_to        TYPE c LENGTH 3,
      END OF ty_s_batch_val_num.
    "! Numeric characteristic values of a batch
    TYPES ty_t_batch_val_num TYPE STANDARD TABLE OF ty_s_batch_val_num WITH EMPTY KEY.

    TYPES:
      "! A character characteristic value of a batch: fields of BAPI1003_ALLOC_VALUES_CHAR
      BEGIN OF ty_s_batch_val_char,
        charact       TYPE c LENGTH 30,
        value_char    TYPE c LENGTH 30,
        value_neutral TYPE c LENGTH 30,
      END OF ty_s_batch_val_char.
    "! Character characteristic values of a batch
    TYPES ty_t_batch_val_char TYPE STANDARD TABLE OF ty_s_batch_val_char WITH EMPTY KEY.

    TYPES:
      "! A currency characteristic value of a batch: fields of BAPI1003_ALLOC_VALUES_CURR
      BEGIN OF ty_s_batch_val_curr,
        charact        TYPE c LENGTH 30,
        value_from     TYPE f,
        value_to       TYPE f,
        value_relation TYPE c LENGTH 1,
        currency_from  TYPE c LENGTH 5,
        currency_to    TYPE c LENGTH 5,
      END OF ty_s_batch_val_curr.
    "! Currency characteristic values of a batch
    TYPES ty_t_batch_val_curr TYPE STANDARD TABLE OF ty_s_batch_val_curr WITH EMPTY KEY.

    TYPES:
      "! The external number of a product: fields of the table of the parameter ET_DATA of /SCMB/MDL_EXTPROD_READ_MULTI
      BEGIN OF ty_s_extprod,
        matid     TYPE x LENGTH 16,
        logsys    TYPE c LENGTH 10,
        ext_matnr TYPE c LENGTH 40,
      END OF ty_s_extprod.
    "! External product numbers
    TYPES ty_t_extprod TYPE STANDARD TABLE OF ty_s_extprod WITH EMPTY KEY.

    TYPES:
      "! Product id and product number: fields of /SCWM/S_MATID_MATNR
      BEGIN OF ty_s_matid_matnr,
        matid TYPE x LENGTH 16,
        matnr TYPE c LENGTH 40,
      END OF ty_s_matid_matnr.
    "! Product ids and product numbers
    TYPES ty_t_matid_matnr TYPE STANDARD TABLE OF ty_s_matid_matnr WITH EMPTY KEY.

    TYPES:
      "! Batch id with product id and batch number: fields of the table of the parameter ET_BATCHID_EXTKEY
      BEGIN OF ty_s_batchid_extkey,
        batchid TYPE x LENGTH 16,
        matid   TYPE x LENGTH 16,
        charg   TYPE c LENGTH 10,
      END OF ty_s_batchid_extkey.
    "! Batch ids and batch numbers
    TYPES ty_t_batchid_extkey TYPE STANDARD TABLE OF ty_s_batchid_extkey WITH EMPTY KEY.

    TYPES:
      "! A product with its number, short text and base unit: fields of /SAPAPO/MATKEY
      "! (MATID, MATNR, MEINS) and /SAPAPO/MATTXT (MAKTX)
      BEGIN OF ty_s_product,
        matid TYPE x LENGTH 16,
        "! the product number in its external format: an all-numeric number without its
        "! leading zeros, as the conversion exit MATN1 shows it
        matnr TYPE c LENGTH 40,
        maktx TYPE c LENGTH 40,
        meins TYPE c LENGTH 3,
      END OF ty_s_product.
    "! Products
    TYPES ty_t_product TYPE STANDARD TABLE OF ty_s_product WITH EMPTY KEY.

    "! Converts a product number to the product id (/SCWM/CL_UI_STOCK_FIELDS).
    "! A number as typed (4711) is found in its internal format as well: an
    "! all-numeric value that is not found as given is looked up again padded with
    "! leading zeros to 18 places, as the conversion exit MATN1 stores it.
    METHODS read_product_id
      IMPORTING
        iv_matnr    TYPE clike
      EXPORTING
        ev_matid    TYPE ty_matid
        ev_is_error TYPE abap_bool
        et_bapiret  TYPE bapirettab.

    "! Reads number, short text (in the logon language) and base unit of a
    "! product by its id (/SAPAPO/MATKEY, /SAPAPO/MATTXT)
    METHODS read_product
      IMPORTING
        iv_matid    TYPE ty_matid
      EXPORTING
        ev_matnr    TYPE string
        ev_text     TYPE string
        ev_unit     TYPE string
        ev_is_error TYPE abap_bool
        et_bapiret  TYPE bapirettab.

    "! Reads a storage bin (/SCWM/LAGP)
    "! @parameter es_bin | the storage bin - initial when it is not found
    METHODS read_bin
      IMPORTING
        iv_lgnum    TYPE clike
        iv_lgpla    TYPE clike
      EXPORTING
        es_bin      TYPE ty_s_lagp
        ev_is_error TYPE abap_bool
        et_bapiret  TYPE bapirettab.

    "! Reads the available stock on a storage bin (/SCWM/AQUA)
    "! @parameter et_stock | the available stock
    METHODS read_by_bin
      IMPORTING
        iv_lgnum    TYPE clike
        iv_lgpla    TYPE clike
      EXPORTING
        et_stock    TYPE ty_t_aqua
        ev_is_error TYPE abap_bool
        et_bapiret  TYPE bapirettab.

    "! Reads the physical stock of a warehouse, one row per quant, as the
    "! EWM stock monitor reads it (/SCWM/CL_MON_STOCK->GET_PHYSICAL_STOCK,
    "! without the stock on resources)
    "! @parameter et_stock | the stock, one row per quant
    METHODS read_physical
      IMPORTING
        iv_lgnum    TYPE clike
      EXPORTING
        et_stock    TYPE ty_t_stock_mon
        ev_is_error TYPE abap_bool
        et_bapiret  TYPE bapirettab.

    "! Reads the warehouse data of a product (/SCWM/MATERIAL_READ_SINGLE)
    "! @parameter es_material | the packing data, the parameter ES_MAT_PACK
    "! @parameter es_global   | the attributes that do not depend on the warehouse (description, ...), the parameter ES_MAT_GLOBAL
    "! @parameter et_uom      | the units of measure, the parameter ET_MAT_UOM
    METHODS read_material
      IMPORTING
        iv_lgnum TYPE clike
        iv_matid TYPE ty_matid
      EXPORTING
        es_material TYPE ty_s_material_pack
        es_global   TYPE ty_s_material_global
        et_uom      TYPE ty_t_material_uom
        ev_is_error TYPE abap_bool
        et_bapiret  TYPE bapirettab.

    "! Converts a quantity of a product from one unit to another (/SCWM/MATERIAL_QUAN_CONVERT)
    "! @parameter iv_batchid | the batch, for a batch-specific unit - initial: none
    "! @parameter ev_quan    | the converted quantity (parameter EV_QUAN)
    METHODS convert_quantity
      IMPORTING
        iv_matid     TYPE ty_matid
        iv_quan      TYPE numeric
        iv_unit_from TYPE clike
        iv_unit_to   TYPE clike
        iv_batchid   TYPE ty_matid OPTIONAL
      EXPORTING
        ev_quan     TYPE decfloat34
        ev_is_error TYPE abap_bool
        et_bapiret  TYPE bapirettab.

    "! Changes stock attributes - a posting change of the warehouse (/SCWM/STOCK_CHANGE)
    "! @parameter is_header | the structure of the parameter IS_HEADER
    "! @parameter it_item   | rows of the table of the parameter IT_ITEM
    METHODS change
      IMPORTING
        is_header TYPE any
        it_item   TYPE STANDARD TABLE
        iv_commit TYPE abap_bool DEFAULT abap_false
      EXPORTING
        ev_is_error TYPE abap_bool
        et_bapiret  TYPE bapirettab.

    "! Posts the goods movements the session has collected (/SCWM/GM_POST) - the
    "! step that writes what a preceding call has prepared without posting it
    "! (unplanned goods issue, scrapping, or change( ) with the header field POST
    "! not set). change( ) with IS_HEADER-POST = 'X' posts by itself and needs
    "! no call of this method.
    "! @parameter ev_tanum | the warehouse document of the posting (parameter EV_TANUM)
    METHODS post_goods_movement
      IMPORTING
        iv_commit   TYPE abap_bool DEFAULT abap_false
      EXPORTING
        ev_tanum    TYPE string
        ev_is_error TYPE abap_bool
        et_bapiret  TYPE bapirettab.

    "! Reads the serial number requirement of a product in a warehouse
    "! (/SCWM/CL_SERIAL=>GET_SERIAL)
    "! @parameter iv_entitled | the party entitled to dispose
    "! @parameter ev_stock    | the parameter EV_STOCK: abap_true when it is set
    METHODS read_serial_requirement
      IMPORTING
        iv_lgnum    TYPE clike
        iv_matid    TYPE ty_matid
        iv_entitled TYPE clike
      EXPORTING
        ev_stock    TYPE abap_bool
        ev_is_error TYPE abap_bool
        et_bapiret  TYPE bapirettab.

    "! Reads the default party entitled to dispose of a warehouse
    "! (/SCWM/ENTITLED_FOR_LGNUM_READ)
    "! @parameter ev_entitled | the parameter EV_ENTITLED_DFLT
    METHODS read_entitled
      IMPORTING
        iv_lgnum    TYPE clike
      EXPORTING
        ev_entitled TYPE string
        ev_is_error TYPE abap_bool
        et_bapiret  TYPE bapirettab.

    "! Reads the global data of a product by its id (/SCMB/MDL_PRODUCT_READ)
    "! @parameter es_product | the product, the parameter ES_DATA
    METHODS read_product_master
      IMPORTING
        iv_matid    TYPE ty_matid
      EXPORTING
        es_product  TYPE ty_s_mdl_product
        ev_is_error TYPE abap_bool
        et_bapiret  TYPE bapirettab.

    "! Reads the physical stock of one product in a warehouse, one row per quant,
    "! as the EWM stock monitor reads it (/SCWM/CL_MON_STOCK->GET_PHYSICAL_STOCK
    "! with a selection on the product number and the batch, without the stock on
    "! resources). The product is given by its id or by its number; a number is
    "! found as read_product_id( ) finds it.
    "! @parameter iv_matid | the product id - or iv_matnr
    "! @parameter iv_matnr | the product number - used when iv_matid is initial
    "! @parameter iv_charg | the batch - initial: every batch
    "! @parameter et_stock | the stock, one row per quant
    METHODS read_physical_by_product
      IMPORTING
        iv_lgnum    TYPE clike
        iv_matid    TYPE ty_matid OPTIONAL
        iv_matnr    TYPE clike OPTIONAL
        iv_charg    TYPE clike OPTIONAL
      EXPORTING
        et_stock    TYPE ty_t_stock_mon
        ev_is_error TYPE abap_bool
        et_bapiret  TYPE bapirettab.

    "! Finds the product and the unit of measure a GTIN (EAN/UPC) is assigned
    "! to in the material master (table MEAN, the EANs of a unit of measure of
    "! table MARM). A 14-digit GTIN with a leading zero, as a GS1 barcode carries
    "! an EAN-13, is looked up without that zero as well. The product id is the
    "! one of the EWM product master (/SAPAPO/MATKEY) - initial where the system
    "! has none.
    "! @parameter iv_gtin  | the GTIN as scanned
    "! @parameter iv_unit  | the unit of measure (internal format) - initial: any
    "! @parameter ev_matnr | the material number (internal format)
    "! @parameter ev_unit  | the unit of measure the GTIN belongs to (internal format)
    "! @parameter ev_matid | the product id - initial without an EWM product master
    METHODS read_product_by_gtin
      IMPORTING
        iv_gtin     TYPE clike
        iv_unit     TYPE clike OPTIONAL
      EXPORTING
        ev_matnr    TYPE string
        ev_unit     TYPE string
        ev_matid    TYPE ty_matid
        ev_is_error TYPE abap_bool
        et_bapiret  TYPE bapirettab.


    "! Reads the serial numbers of stock on storage bins, as the EWM stock
    "! monitor lists them below a stock row (/SCWM/WIP_BIN_SERID)
    "! @parameter it_stock  | the stock rows to read the serial numbers of - rows of a /SCWM/TT_STOCK_MON as
    "!                       read_physical( ) returns them, or of the table of the parameter IT_DATA_PARENT;
    "!                       moved to that parameter by component name
    "! @parameter iv_mode   | the parameter IV_MODE
    "! @parameter et_serial | the serial numbers, the parameter ET_DATA
    METHODS read_serial_by_bin
      IMPORTING
        iv_lgnum    TYPE clike
        it_stock    TYPE STANDARD TABLE
        iv_mode     TYPE clike DEFAULT '2'
      EXPORTING
        et_serial   TYPE ty_t_serid
        ev_is_error TYPE abap_bool
        et_bapiret  TYPE bapirettab.


    "! Reads the packaging specifications of a product (/SCWM/API_PACKSPEC_GETLIST
    "! by the product id, then /SCWM/API_PACKSPEC_READ)
    "! @parameter iv_matid     | the product id - or iv_matnr
    "! @parameter iv_matnr     | the product number - used when iv_matid is initial
    "! @parameter et_packspecs | the packaging specifications, one row per level (parameter ET_OBJECT) - empty when the product has none
    METHODS read_packspecs
      IMPORTING
        iv_matid     TYPE ty_matid OPTIONAL
        iv_matnr     TYPE clike OPTIONAL
      EXPORTING
        et_packspecs TYPE ty_t_packspec
        ev_is_error  TYPE abap_bool
        et_bapiret   TYPE bapirettab.

    "! Scraps stock - an unplanned goods issue of the warehouse
    "! (/SCWM/CL_RGI_SCRAP_SRVC-&gt;SCRAP_HANDLE). The messages of the posting
    "! log come back in et_bapiret. Not confirmed on a system.
    "! @parameter it_stock       | the stock to scrap - rows of the table of the parameter IT_STOCK_SEL, moved by
    "!                            component name: a stock row as read_physical( ) returns it, with SCRAP_QUANTITY and UNIT
    "! @parameter it_serid       | the serial numbers to scrap - rows of the table of the parameter IT_SERID_SEL
    "! @parameter iv_reason      | the parameter IV_REASON
    "! @parameter iv_reason_wm   | the parameter IV_REASON_WM
    "! @parameter iv_nwmloc      | the parameter IV_NWMLOC
    "! @parameter iv_itemtext    | the parameter IV_ITEMTEXT
    "! @parameter iv_acc_cat     | account assignment category - with iv_acc_obj_ext
    "! @parameter iv_acc_obj_ext | account assignment object, set through /SCWM/CL_RGI_SCRAP_SRVC_ACC before the posting
    "! @parameter ev_tanum       | the warehouse document of the posting
    METHODS scrap
      IMPORTING
        iv_lgnum       TYPE clike
        it_stock       TYPE STANDARD TABLE
        it_serid       TYPE STANDARD TABLE OPTIONAL
        iv_reason      TYPE clike OPTIONAL
        iv_reason_wm   TYPE clike OPTIONAL
        iv_nwmloc      TYPE clike OPTIONAL
        iv_itemtext    TYPE clike OPTIONAL
        iv_acc_cat     TYPE clike OPTIONAL
        iv_acc_obj_ext TYPE clike OPTIONAL
        iv_commit      TYPE abap_bool DEFAULT abap_false
      EXPORTING
        ev_tanum       TYPE string
        ev_is_error    TYPE abap_bool
        et_bapiret     TYPE bapirettab.

    "! Finds the packaging specifications for a set of condition fields
    "! (/SCWM/PS_FIND_AND_EVALUATE)
    "! @parameter is_fields    | fields of the parameter IS_FIELDS, the field catalog of the condition
    "!                          technique (PAK_LOCID, PAK_RULE, PAK_MATID, ...)
    "! @parameter iv_procedure | the determination procedure
    "! @parameter iv_data      | value of the parameter I_DATA - initial: not passed
    "! @parameter et_packspec  | the packaging specifications found, one row per level (parameter ET_PACKSPEC)
    METHODS find_packspec
      IMPORTING
        is_fields    TYPE any
        iv_procedure TYPE clike
        iv_data      TYPE any OPTIONAL
      EXPORTING
        et_packspec  TYPE ty_t_packspec
        ev_is_error  TYPE abap_bool
        et_bapiret   TYPE bapirettab.

    "! Determines the stock type that belongs to a stock type in another role of the
    "! location - for example the blocked stock type for a posting change
    "! (/SCWM/CL_STOCK_ID, GET_NEXT_CAT)
    "! @parameter iv_cat     | the stock type
    "! @parameter iv_catlocn | the role the new stock type has (IV_NEW_CATLOCN)
    "! @parameter ev_cat     | the stock type found
    METHODS read_next_stock_type
      IMPORTING
        iv_lgnum    TYPE clike
        iv_cat      TYPE clike
        iv_catlocn  TYPE clike
      EXPORTING
        ev_cat      TYPE string
        ev_is_error TYPE abap_bool
        et_bapiret  TYPE bapirettab.

    "! Reads the content of a packaging specification (/SCWM/PS_PACKSPEC_GET, with its
    "! elements and dynamic attributes)
    "! @parameter iv_guid_ps | the GUID of the packaging specification
    "! @parameter et_content | the content, one row per level (parameter ET_PACKSPEC_CONTENT)
    METHODS read_packspec_content
      IMPORTING
        iv_guid_ps  TYPE simple
      EXPORTING
        et_content  TYPE ty_t_packspec
        ev_is_error TYPE abap_bool
        et_bapiret  TYPE bapirettab.

    "! Creates or changes warehouse products (/SCWM/MATERIAL_WHST_MAINT_MULT). The module
    "! is called with IV_COMMIT = abap_false, so iv_commit decides on the commit. It sets
    "! no lock: a caller who needs one locks with /SCWM/MATERIAL_WHST_ENQ.
    "! @parameter it_mat_lgnum | the warehouse products, rows of /SCWM/TT_MATERIAL_LGNUM_MAINT
    "!                          (MATID, ENTITLED and the fields to maintain)
    METHODS maintain_products
      IMPORTING
        iv_lgnum     TYPE clike
        it_mat_lgnum TYPE STANDARD TABLE
        iv_commit    TYPE abap_bool DEFAULT abap_false
      EXPORTING
        ev_is_error  TYPE abap_bool
        et_bapiret   TYPE bapirettab.

    "! Reads the available stock of one product in a warehouse as the EWM stock monitor
    "! reads it (/SCWM/CL_MON_STOCK->GET_AVAILABLE_STOCK with a selection on the product
    "! number, with the stock on bins, without the stock on resources and transportation
    "! units). The product is given by its id or by its number.
    "! @parameter iv_matid | the product id - or iv_matnr
    "! @parameter iv_matnr | the product number - used when iv_matid is initial
    "! @parameter iv_cat      | stock type (IT_CAT_R) - initial: no restriction
    "! @parameter iv_owner    | owner (IT_OWNER_R) - initial: no restriction
    "! @parameter iv_entitled | party entitled to dispose (IT_ENTITLED_R) - initial: no restriction
    "! @parameter iv_charg    | batch (IT_CHARG_R) - initial: no restriction
    "! @parameter et_stock | the stock, one row per quant
    METHODS read_available_by_product
      IMPORTING
        iv_lgnum    TYPE clike
        iv_matid    TYPE ty_matid OPTIONAL
        iv_matnr    TYPE clike OPTIONAL
        iv_cat      TYPE clike OPTIONAL
        iv_owner    TYPE clike OPTIONAL
        iv_entitled TYPE clike OPTIONAL
        iv_charg    TYPE clike OPTIONAL
      EXPORTING
        et_stock    TYPE ty_t_stock_mon
        ev_is_error TYPE abap_bool
        et_bapiret  TYPE bapirettab.

    "! Reads a batch with its class, status and characteristics
    "! (/SCWM/CL_BATCH_APPL=&gt;GET_INSTANCE, GET_BATCH)
    "! @parameter iv_matnr | the product number
    "! @parameter iv_charg | the batch
    "! @parameter es_batch | the batch, the parameter ES_BATCH
    "! @parameter et_val_num  | the numeric characteristic values, the parameter ET_VAL_NUM
    "! @parameter et_val_char | the character characteristic values, the parameter ET_VAL_CHAR
    "! @parameter et_val_curr | the currency characteristic values, the parameter ET_VAL_CURR
    METHODS read_batch
      IMPORTING
        iv_matnr    TYPE clike
        iv_charg    TYPE clike
      EXPORTING
        es_batch    TYPE ty_s_batch
        et_val_num  TYPE ty_t_batch_val_num
        et_val_char TYPE ty_t_batch_val_char
        et_val_curr TYPE ty_t_batch_val_curr
        ev_is_error TYPE abap_bool
        et_bapiret  TYPE bapirettab.

    "! Determines the quantity classification of a product quantity - the packaging level
    "! such as each, case or pallet (/SCWM/QUANCLA_DET_UOM)
    "! @parameter iv_batchid  | the batch id - initial: none
    "! @parameter it_mat_uom  | the units of measure of the product, as read_material( ) returns
    "!                         them (ET_MAT_UOM) - not supplied: the module reads them
    "! @parameter ev_quancla  | the parameter EV_QUANCLA
    METHODS determine_quantity_class
      IMPORTING
        iv_lgnum    TYPE clike
        iv_matid    TYPE ty_matid
        iv_batchid  TYPE simple OPTIONAL
        iv_quan     TYPE numeric
        iv_unit     TYPE clike
        it_mat_uom  TYPE STANDARD TABLE OPTIONAL
      EXPORTING
        ev_quancla  TYPE string
        ev_is_error TYPE abap_bool
        et_bapiret  TYPE bapirettab.

    "! Reads the external product numbers of products for a logical system
    "! (/SCMB/MDL_EXTPROD_READ_MULTI)
    "! @parameter iv_logsys | the logical system the numbers belong to
    "! @parameter it_extkey | rows of the table of the parameter IT_EXTKEY
    "! @parameter et_data   | the external product numbers, the parameter ET_DATA
    METHODS read_external_products
      IMPORTING
        iv_logsys   TYPE clike
        it_extkey   TYPE STANDARD TABLE
      EXPORTING
        et_data     TYPE ty_t_extprod
        ev_is_error TYPE abap_bool
        et_bapiret  TYPE bapirettab.

    "! Locks warehouse products (/SCWM/MATERIAL_WHST_ENQ) - before maintain_products( ),
    "! which sets no lock of its own
    "! @parameter it_matid_matnr | the products, rows of the table of the parameter CT_MATID_MATNR (MATID, ...)
    METHODS lock_products
      IMPORTING
        iv_lgnum       TYPE clike
        iv_entitled    TYPE clike
        it_matid_matnr TYPE STANDARD TABLE
      EXPORTING
        ev_is_error    TYPE abap_bool
        et_bapiret     TYPE bapirettab.

    "! Releases all locks on warehouse products of the session (/SCWM/MATERIAL_WHST_DEQ_ALL)
    METHODS unlock_products
      EXPORTING
        ev_is_error TYPE abap_bool
        et_bapiret  TYPE bapirettab.

    "! Converts many product numbers into product ids in one call
    "! (/SCWM/CL_UI_STOCK_FIELDS, PREFETCH_MATID_BY_NO) - the mass form of read_product_id( )
    "! @parameter it_matnr | the product numbers
    "! @parameter et_matid | product id and product number, the parameter ET_MATID_MATNR
    METHODS read_product_ids
      IMPORTING
        it_matnr    TYPE STANDARD TABLE
      EXPORTING
        et_matid    TYPE ty_t_matid_matnr
        ev_is_error TYPE abap_bool
        et_bapiret  TYPE bapirettab.

    "! Converts many batch numbers into batch ids in one call
    "! (/SCWM/CL_UI_STOCK_FIELDS, PREFETCH_BATCHID_BY_NO)
    "! @parameter it_matid_charg | product id and batch number, rows of the table of the
    "!                            parameter IT_MATID_CHARG
    "! @parameter et_batchid     | batch id, product id and batch number, the parameter ET_BATCHID_EXTKEY
    METHODS read_batch_ids
      IMPORTING
        it_matid_charg TYPE STANDARD TABLE
      EXPORTING
        et_batchid     TYPE ty_t_batchid_extkey
        ev_is_error    TYPE abap_bool
        et_bapiret     TYPE bapirettab.

    "! Reads number, short text (in the logon language) and base unit of many products by
    "! their ids in one call (/SAPAPO/MATKEY, /SAPAPO/MATTXT) - the mass form of
    "! read_product( ). A product id that is not found is left out, with a warning.
    "! @parameter it_matid   | the product ids: rows with the component MATID, or the ids themselves
    "! @parameter et_product | one row per product found; the number in its external format
    METHODS read_products
      IMPORTING
        it_matid    TYPE STANDARD TABLE
      EXPORTING
        et_product  TYPE ty_t_product
        ev_is_error TYPE abap_bool
        et_bapiret  TYPE bapirettab.

    "! Reads the physical stock of a warehouse as read_physical( ) does, with the volume
    "! of every quant taken from its handling unit: the net volume of the handling unit
    "! (/SCWM/HUHDR-N_VOLUME, UNIT_GV) is shared by its quants in proportion to their
    "! quantities (QUAN)
    "! @parameter et_stock | the stock, one row per quant; VOLUM and UNIT_V are the share of the
    "!                      net volume of the handling unit - zero and initial for a quant on no
    "!                      handling unit or on one without a net volume
    METHODS read_physical_hu_volume
      IMPORTING
        iv_lgnum    TYPE clike
      EXPORTING
        et_stock    TYPE ty_t_stock_mon
        ev_is_error TYPE abap_bool
        et_bapiret  TYPE bapirettab.


    "! Changes the stock type of a quantity of one quant - a posting change of the
    "! warehouse that leaves the stock where it is (/SCWM/STOCK_CHANGE with one item: the
    "! quant by its GUID_STOCK and GUID_PARENT, the quantity, and the new stock type).
    "! Product, batch, owner and party entitled stay. Commits with iv_commit, rolls back
    "! on an error.
    "! @parameter iv_guid_stock  | the quant - GUID_STOCK of a row of read_physical( )
    "! @parameter iv_guid_parent | where it lies: the handling unit or the storage bin -
    "!                            GUID_PARENT of the same row
    "! @parameter iv_quantity    | the quantity that changes, at most that of the quant
    "! @parameter iv_unit        | the unit of iv_quantity: the unit of the quant (MEINS)
    "! @parameter iv_cat         | the new stock type
    "! @parameter ev_tanum       | the warehouse document of the posting change
    METHODS change_stock_type
      IMPORTING
        iv_lgnum       TYPE clike
        iv_guid_stock  TYPE simple
        iv_guid_parent TYPE simple
        iv_quantity    TYPE numeric
        iv_unit        TYPE clike
        iv_cat         TYPE clike
        iv_commit      TYPE abap_bool DEFAULT abap_false
      EXPORTING
        ev_tanum       TYPE string
        ev_is_error    TYPE abap_bool
        et_bapiret     TYPE bapirettab.

ENDINTERFACE.
