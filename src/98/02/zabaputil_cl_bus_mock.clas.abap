"! The test data of the mock implementations (the classes ..._M). They live
"! in memory and, once a mock commits, in the key / value table of
"! technical-api under the user - so they survive the roundtrips of an app.
"! Where that table cannot be reached the data stay in memory.
CLASS zabaputil_cl_bus_mock DEFINITION
  PUBLIC
  FINAL
  CREATE PRIVATE.

  PUBLIC SECTION.

    TYPES:
      "! A product of the warehouse
      BEGIN OF ty_s_ewm_product,
        matid TYPE x LENGTH 16,
        matnr TYPE c LENGTH 40,
        maktx TYPE c LENGTH 40,
        meins TYPE c LENGTH 3,
        "! the gross weight of the base unit in KG - initial: not known
        brgew TYPE p LENGTH 13 DECIMALS 3,
        "! the volume of the base unit in M3 - initial: not known
        volum TYPE p LENGTH 13 DECIMALS 6,
      END OF ty_s_ewm_product.
    TYPES ty_t_ewm_product TYPE STANDARD TABLE OF ty_s_ewm_product WITH EMPTY KEY.

    TYPES:
      "! The counted quantity of a physical inventory item
      BEGIN OF ty_s_ewm_pi_count,
        doc_number TYPE c LENGTH 20,
        doc_year   TYPE n LENGTH 4,
        item_no    TYPE n LENGTH 6,
        quantity   TYPE p LENGTH 16 DECIMALS 3,
        unit       TYPE c LENGTH 3,
        huident    TYPE c LENGTH 20,
      END OF ty_s_ewm_pi_count.
    TYPES ty_t_ewm_pi_count TYPE STANDARD TABLE OF ty_s_ewm_pi_count WITH EMPTY KEY.

    TYPES:
      "! A GTIN (EAN/UPC) of a unit of measure of a product
      BEGIN OF ty_s_ewm_gtin,
        gtin  TYPE c LENGTH 18,
        matid TYPE x LENGTH 16,
        meinh TYPE c LENGTH 3,
      END OF ty_s_ewm_gtin.
    TYPES ty_t_ewm_gtin TYPE STANDARD TABLE OF ty_s_ewm_gtin WITH EMPTY KEY.

    TYPES:
      "! The header of an outbound delivery order - the fields of the interface type and
      "! what a caller selects by or shows, but the interface type does not carry
      BEGIN OF ty_s_ewm_dlv_header,
        docid   TYPE x LENGTH 16,
        docno   TYPE c LENGTH 35,
        doccat  TYPE c LENGTH 3,
        doctype TYPE c LENGTH 4,
        manual  TYPE c LENGTH 1,
        whno    TYPE c LENGTH 4,
        ship_to TYPE c LENGTH 40,
        gi_date TYPE d,
      END OF ty_s_ewm_dlv_header.
    TYPES ty_t_ewm_dlv_header TYPE STANDARD TABLE OF ty_s_ewm_dlv_header WITH EMPTY KEY.

    TYPES:
      "! The exclusive lock of a handling unit
      BEGIN OF ty_s_ewm_hu_lock,
        lgnum     TYPE c LENGTH 4,
        huident   TYPE c LENGTH 20,
        user_name TYPE c LENGTH 12,
      END OF ty_s_ewm_hu_lock.
    TYPES ty_t_ewm_hu_lock TYPE STANDARD TABLE OF ty_s_ewm_hu_lock WITH EMPTY KEY.

    "! Exception codes of internal exception codes
    TYPES ty_t_ewm_texcoie TYPE STANDARD TABLE OF zabaputil_if_bus_ewm_cust=>ty_s_texcoie WITH EMPTY KEY.
    "! Work centers
    TYPES ty_t_ewm_tworkst TYPE STANDARD TABLE OF zabaputil_if_bus_ewm_cust=>ty_s_tworkst WITH EMPTY KEY.
    "! Storage locations with their warehouse number
    TYPES ty_t_ewm_tmapstloc TYPE STANDARD TABLE OF zabaputil_if_bus_ewm_cust=>ty_s_tmapstloc WITH EMPTY KEY.
    "! Descriptions of storage types
    TYPES ty_t_ewm_t301t TYPE STANDARD TABLE OF zabaputil_if_bus_ewm_cust=>ty_s_t301t WITH EMPTY KEY.
    "! Descriptions of warehouse numbers
    TYPES ty_t_ewm_t300t TYPE STANDARD TABLE OF zabaputil_if_bus_ewm_cust=>ty_s_t300t WITH EMPTY KEY.

    TYPES:
      "! A numeric value of the configuration of a material in a plant (MARC-CUOBJ, IBSYMBOL-ATFLV)
      BEGIN OF ty_s_ewm_config,
        werks TYPE c LENGTH 4,
        matnr TYPE c LENGTH 40,
        atnam TYPE c LENGTH 30,
        atflv TYPE f,
      END OF ty_s_ewm_config.
    TYPES ty_t_ewm_config TYPE STANDARD TABLE OF ty_s_ewm_config WITH EMPTY KEY.

    TYPES:
      "! An item of a delivery of SD that is not issued yet (LIPS with LIKP-WADAT), with its
      "! plant and warehouse number
      BEGIN OF ty_s_ewm_open_item,
        werks TYPE c LENGTH 4,
        lgnum TYPE c LENGTH 4,
        vbeln TYPE c LENGTH 10,
        posnr TYPE n LENGTH 6,
        matnr TYPE c LENGTH 40,
        wadat TYPE d,
        volum TYPE p LENGTH 13 DECIMALS 3,
        voleh TYPE c LENGTH 3,
      END OF ty_s_ewm_open_item.
    TYPES ty_t_ewm_open_item TYPE STANDARD TABLE OF ty_s_ewm_open_item WITH EMPTY KEY.

    TYPES:
      "! The warehouse: what the EWM mocks read and change. A table has the public type
      "! of its interface, so the rows have the shape of the table of the system.
      BEGIN OF ty_s_ewm,
        "! the last number a new GUID was built from
        last_guid    TYPE i,
        "! the last warehouse task number of the interval new tasks come from
        last_tanum   TYPE n LENGTH 12,
        "! the last handling unit number of the interval new handling units come from
        last_huident TYPE n LENGTH 20,
        t_product    TYPE ty_t_ewm_product,
        t_gtin       TYPE ty_t_ewm_gtin,
        t_batch      TYPE zabaputil_if_bus_ewm_stock=>ty_t_batch,
        "! storage bins (/SCWM/LAGP)
        t_bin        TYPE zabaputil_if_bus_ewm_bin=>ty_t_lagp,
        "! handling unit headers (/SCWM/HUHDR)
        t_hu         TYPE zabaputil_if_bus_ewm_hu=>ty_t_huhdr,
        "! the quants: stock in a handling unit (HUIDENT, GUID_PARENT its GUID) or loose
        "! on a bin (GUID_PARENT the GUID of the bin); LGTYP and LGPLA are those of the place
        t_quant      TYPE zabaputil_if_bus_ewm_stock=>ty_t_stock_mon,
        "! references of handling units to deliveries (/SCWM/HUREF)
        t_hu_ref     TYPE zabaputil_if_bus_ewm_hu=>ty_t_huref,
        t_hu_lock    TYPE ty_t_ewm_hu_lock,
        "! resources (/SCWM/RSRC)
        t_rsrc       TYPE zabaputil_if_bus_ewm_rsrc=>ty_t_rsrc,
        "! warehouse orders (/SCWM/WHO)
        t_who        TYPE zabaputil_if_bus_ewm_who=>ty_t_who,
        "! warehouse tasks, open (TOSTAT initial) and confirmed (TOSTAT C)
        t_task       TYPE zabaputil_if_bus_ewm_wt=>ty_t_ordim_c,
        t_dlv_header TYPE ty_t_ewm_dlv_header,
        "! items of outbound delivery orders (/SCDL/DB_PROCI_O)
        t_dlv_item   TYPE zabaputil_if_bus_ewm_dlv=>ty_t_proci_o,
        t_exccode    TYPE ty_t_ewm_texcoie,
        t_workst     TYPE ty_t_ewm_tworkst,
        t_stloc_map  TYPE ty_t_ewm_tmapstloc,
        t_pi_item    TYPE zabaputil_if_bus_ewm_pi=>ty_t_pi_item_read,
        t_pi_count   TYPE ty_t_ewm_pi_count,
        "! the material master of the products: units of measure (MARM), valuation (MBEW)
        "! and a few numeric values of their configuration
        t_marm       TYPE zabaputil_if_bus_mm_mat=>ty_t_marm,
        t_valuation  TYPE zabaputil_if_bus_mm_mat=>ty_t_valuation,
        t_config     TYPE ty_t_ewm_config,
        "! the delivery items of SD the products leave by in the next weeks
        t_open_item  TYPE ty_t_ewm_open_item,
        "! serial numbers of the quants: GUID_STOCK is that of the quant
        t_serial     TYPE zabaputil_if_bus_ewm_stock=>ty_t_serid,
        "! descriptions of the storage types (/SCWM/T301T)
        t_stype_text TYPE ty_t_ewm_t301t,
        "! the descriptions of the warehouse numbers
        t_wh_text    TYPE ty_t_ewm_t300t,
        "! the status of the outbound delivery orders, one row per delivery and status type
        t_dlv_status TYPE zabaputil_if_bus_ewm_dlv=>ty_t_dlv_status,
        "! the transportation units of shipping, with their door and status
        t_tu         TYPE zabaputil_if_bus_ewm_tu=>ty_t_tu,
        "! the deliveries of a transportation unit (HUIDENT initial) and the handling units
        "! loaded onto it (HUIDENT the handling unit)
        t_tu_dlv     TYPE zabaputil_if_bus_ewm_tu=>ty_t_bo_tu_dlv,
        "! inbound deliveries: the status fields are worked out when they are read
        t_inb_header TYPE zabaputil_if_bus_ewm_dlv=>ty_t_whrhead_in,
        "! their items with the quantity received (QTY_GR); the quantity put away and the
        "! status fields are worked out when they are read
        t_inb_item   TYPE zabaputil_if_bus_ewm_dlv=>ty_t_whritem_in,
        "! the items of the production material requests with the stock staged for them
        t_pmr        TYPE zabaputil_if_bus_ewm_mfg=>ty_t_cons_overview,
      END OF ty_s_ewm.

    "! a quantity of a quant
    TYPES ty_ewm_quan TYPE p LENGTH 16 DECIMALS 14.

    "! The warehouse number of the sample warehouse
    CONSTANTS c_ewm_lgnum TYPE c LENGTH 4 VALUE 'W100'.

    " Readers can access large tables without copying the complete warehouse.
    CLASS-DATA ms_ewm TYPE ty_s_ewm READ-ONLY.
    CLASS-METHODS ensure_ewm.
    TYPES: BEGIN OF ty_active,
             serial TYPE i,
             sales TYPE c LENGTH 10,
             delivery TYPE c LENGTH 10,
             production TYPE c LENGTH 12,
             object TYPE c LENGTH 14,
             routing TYPE c LENGTH 10,
             reservation TYPE c LENGTH 10,
             confirmation TYPE c LENGTH 10,
             lot TYPE c LENGTH 12,
           END OF ty_active.
    CLASS-DATA active TYPE ty_active.
    CLASS-METHODS select_shift IMPORTING number TYPE i.
    CLASS-METHODS shift_order IMPORTING quantity TYPE i motor TYPE i sold_to TYPE string po_ref TYPE string
                                         lead_days TYPE i steel TYPE abap_bool DEFAULT abap_false.
    CLASS-METHODS parcel_alert IMPORTING damaged TYPE i.
    CLASS-METHODS shift_inspect IMPORTING decision TYPE string quantity TYPE i.
    CLASS-METHODS shift_service IMPORTING stopped TYPE abap_bool.
    CLASS-METHODS shift_delivery IMPORTING picked TYPE i issued TYPE abap_bool.
    CLASS-METHODS shift_output IMPORTING quantity TYPE i.
    CLASS-METHODS shift_cost IMPORTING cost TYPE i.
    CLASS-METHODS shift_stock IMPORTING quantity TYPE i OPTIONAL RETURNING VALUE(result) TYPE i.
    CLASS-DATA shift_hold TYPE abap_bool.
    CLASS-DATA shift_closed TYPE abap_bool.
    " Only an explicitly reset, unmodified sample may reuse monitor results.
    CLASS-DATA warehouse_pristine TYPE abap_bool READ-ONLY.

    "! The warehouse as it is now - the initial test data on the first call
    CLASS-METHODS ewm_get
      RETURNING
        VALUE(result) TYPE ty_s_ewm.

    "! Takes the changed warehouse
    "! @parameter iv_commit | abap_true: it is stored for the next roundtrip as well
    CLASS-METHODS ewm_set
      IMPORTING
        is_ewm    TYPE ty_s_ewm
        iv_commit TYPE abap_bool DEFAULT abap_false.

    "! Back to the initial test data, in memory and in the table
    CLASS-METHODS reset.

    "! Registers the initial rows of a table an application brings itself, and its key - the
    "! mock of ca_table reads and changes only registered tables. The row type of it_data is the
    "! type the mock keeps the table in; registering again replaces rows and key, what was
    "! posted stays until reset( ).
    "! @parameter iv_table | the name of the table, e.g. ZMY_SETTINGS
    "! @parameter it_key   | the key fields, without the client
    "! @parameter it_data  | the initial rows - may be empty
    CLASS-METHODS table_sample_set
      IMPORTING
        iv_table TYPE clike
        it_key   TYPE string_table
        it_data  TYPE STANDARD TABLE.

    "! Registers a table like table_sample_set( ), with an object that makes its initial
    "! rows instead of the rows: the mock asks it the first time it reads the table. Cheap
    "! where the factory does not return the mock - the rows are never made there.
    "! Registering again replaces key and object; what was posted stays until reset( ).
    "! @parameter iv_table  | the name of the table
    "! @parameter it_key    | the key fields, without the client
    "! @parameter io_sample | makes the initial rows
    CLASS-METHODS table_sample_lazy
      IMPORTING
        iv_table  TYPE clike
        it_key    TYPE string_table
        io_sample TYPE REF TO zabaputil_if_bus_ca_table_smp.

    "! The rows of a registered table as they are now, in the caller's row type (by field name)
    "! @parameter ev_known | abap_false: the table is not registered, et_data is empty
    CLASS-METHODS table_get
      IMPORTING
        iv_table TYPE clike
      EXPORTING
        et_data  TYPE STANDARD TABLE
        ev_known TYPE abap_bool.

    "! Writes rows into a registered table: a row with the key of one there replaces it, any
    "! other is added; a field the row has not is written initial
    "! @parameter iv_commit | abap_true: stored for the next roundtrip as well
    "! @parameter ev_known  | abap_false: the table is not registered, nothing was written
    CLASS-METHODS table_modify
      IMPORTING
        iv_table  TYPE clike
        it_data   TYPE STANDARD TABLE
        iv_commit TYPE abap_bool DEFAULT abap_false
      EXPORTING
        ev_known  TYPE abap_bool.

    "! Deletes the rows of a registered table with the key of a row given
    "! @parameter iv_commit | abap_true: stored for the next roundtrip as well
    "! @parameter ev_known  | abap_false: the table is not registered, nothing was deleted
    CLASS-METHODS table_delete
      IMPORTING
        iv_table  TYPE clike
        it_data   TYPE STANDARD TABLE
        iv_commit TYPE abap_bool DEFAULT abap_false
      EXPORTING
        ev_known  TYPE abap_bool.

    "! The line a scanner app shows above its processes while the test data answer: that
    "! nothing reaches a system. Empty when the factory does not return the mock.
    "! @parameter iv_area | EWM, WM, PM or SD - the areas of a scanner app
    "! @parameter result  | the line; empty for another area
    CLASS-METHODS sample_label
      IMPORTING
        iv_area       TYPE clike
      RETURNING
        VALUE(result) TYPE string.

    "! What there is in the test data of an area, for a person trying them out - the sample
    "! warehouse has no labels to hold a scanner to. One line per kind of thing, naming
    "! numbers that exist in the initial data. Empty when the factory does not return the mock.
    "! @parameter iv_area | EWM, WM, PM or SD - the areas of a scanner app
    "! @parameter result  | the lines; empty for another area
    CLASS-METHODS sample_hints
      IMPORTING
        iv_area       TYPE clike
      RETURNING
        VALUE(result) TYPE string_table.

    "! The value an app of the sample data starts with - the order, product, storage type
    "! or date that shows something at once, so the person trying the app out does not have
    "! to know the test data. Keys are named by area and purpose, such as EWM_LIFT_STORAGE_TYPE.
    "! Empty when the factory does not return the mock: on a system an app starts empty.
    "! @parameter iv_key | the key, case is ignored
    "! @parameter result | the value; empty for a key the test data do not know
    CLASS-METHODS sample_start
      IMPORTING
        iv_key        TYPE clike
      RETURNING
        VALUE(result) TYPE string.

    TYPES:
      "! A field of a row an app of the sample data starts with
      BEGIN OF ty_s_sample_cell,
        "! the row, from 1
        row   TYPE i,
        "! the name of the field, as the app names it
        field TYPE string,
        value TYPE string,
      END OF ty_s_sample_cell.
    TYPES ty_t_sample_cell TYPE STANDARD TABLE OF ty_s_sample_cell WITH EMPTY KEY.

    "! The rows an input table of an app starts with on the sample data - the lines of a
    "! goods movement or of an allocation that can be posted at once. Field by field, so that
    "! the app fills its own table. Keys are named by area and purpose, such as IM_GM_LINES.
    "! Empty when the factory does not return the mock: on a system an app starts empty.
    "! @parameter iv_key | the key, case is ignored
    "! @parameter result | the fields; empty for a key the test data do not know
    CLASS-METHODS sample_rows
      IMPORTING
        iv_key        TYPE clike
      RETURNING
        VALUE(result) TYPE ty_t_sample_cell.

    "! Converts a weight into another unit of mass, by the factors of the units to the
    "! kilogram (KG, G, MG, TO, T, LB)
    "! @parameter ev_known | abap_false: a unit is not one of them - ev_weight is zero
    CLASS-METHODS weight_convert
      IMPORTING
        iv_weight TYPE numeric
        iv_from   TYPE clike
        iv_to     TYPE clike
      EXPORTING
        ev_weight TYPE decfloat34
        ev_known  TYPE abap_bool.

    "! A number as it is typed: upper case, no blanks around, no leading zeros - what two
    "! values are compared by, whether they come with leading zeros or without
    CLASS-METHODS plain
      IMPORTING
        iv_value      TYPE any
      RETURNING
        VALUE(result) TYPE string.

    "! abap_true when a value matches a range (rows with SIGN, OPTION, LOW, HIGH) - an
    "! empty range matches everything. Numbers are compared as numbers, GUIDs by their
    "! hex digits, an EQ also without leading zeros.
    CLASS-METHODS range_match
      IMPORTING
        iv_value      TYPE any
        it_range      TYPE ANY TABLE
      RETURNING
        VALUE(result) TYPE abap_bool.

    "! abap_true when a row matches the ranges given by field name - a field the row
    "! does not have restricts nothing
    CLASS-METHODS selopt_match
      IMPORTING
        is_row        TYPE any
        it_selopt     TYPE zabaputil_cl_util_util_context=>ty_t_filter_multi
      RETURNING
        VALUE(result) TYPE abap_bool.

    "! A GUID of the test data: 16 bytes built from an area and a number
    "! @parameter iv_area   | 0 product, 1 bin, 2 handling unit, 4 batch, 5 delivery, 6 delivery item, 9 created at runtime
    "! @parameter iv_number | the number within the area
    CLASS-METHODS guid
      IMPORTING
        iv_area       TYPE i
        iv_number     TYPE i
      RETURNING
        VALUE(result) TYPE zabaputil_if_bus_ewm_hu=>ty_guid.

    "! A new GUID for something a mock creates
    CLASS-METHODS ewm_guid_next
      CHANGING
        cs_ewm        TYPE ty_s_ewm
      RETURNING
        VALUE(result) TYPE zabaputil_if_bus_ewm_hu=>ty_guid.

    "! The time stamp of now (UTC), or of some minutes ago
    CLASS-METHODS ewm_time
      IMPORTING
        iv_minutes_ago TYPE i DEFAULT 0
      RETURNING
        VALUE(result)  TYPE zabaputil_if_bus_ewm_wt=>ty_timestamp.

    "! A storage bin of the warehouse
    "! @parameter result | initial: no such bin
    CLASS-METHODS ewm_bin_get
      IMPORTING
        is_ewm        TYPE ty_s_ewm
        iv_lgnum      TYPE clike
        iv_lgpla      TYPE clike
      RETURNING
        VALUE(result) TYPE zabaputil_if_bus_ewm_bin=>ty_s_lagp.

    "! The header of a handling unit, found with or without its leading zeros
    "! @parameter result | initial: no such handling unit
    CLASS-METHODS ewm_hu_get
      IMPORTING
        is_ewm        TYPE ty_s_ewm
        iv_lgnum      TYPE clike
        iv_huident    TYPE clike
      RETURNING
        VALUE(result) TYPE zabaputil_if_bus_ewm_hu=>ty_s_huhdr.

    "! A product by its number
    "! @parameter result | initial: no such product
    CLASS-METHODS ewm_product_get
      IMPORTING
        is_ewm        TYPE ty_s_ewm
        iv_matnr      TYPE clike
      RETURNING
        VALUE(result) TYPE ty_s_ewm_product.

    "! Sets the weight (KG) and the volume (M3) of a quant from its product: the quantity
    "! times the gross weight and the volume of the base unit. A product that does not
    "! know them leaves the quant as it is.
    CLASS-METHODS ewm_quant_measure
      IMPORTING
        is_ewm   TYPE ty_s_ewm
      CHANGING
        cs_quant TYPE zabaputil_if_bus_ewm_stock=>ty_s_stock_mon.

    "! Sets what EWM keeps on a bin as it is filled: the weight (KG) and the volume
    "! (M3) of the stock on it (ewm_quant_measure) and the number of handling units
    "! (ANZLE) - for every bin of the table, from the stock as it is now
    CLASS-METHODS ewm_bins_measure
      IMPORTING
        is_ewm  TYPE ty_s_ewm
      CHANGING
        ct_bins TYPE zabaputil_if_bus_ewm_bin=>ty_t_lagp.

    "! Adds a quantity to the stock of a handling unit or of a bin: to the quant of the
    "! same product, batch, stock type and owner there, else as a new quant
    "! @parameter is_quant   | the stock: product, batch, stock type, owner and unit are taken from it
    "! @parameter iv_huident | the handling unit - initial: loose on iv_lgpla
    "! @parameter iv_lgpla   | the bin of loose stock
    "! @parameter iv_quan    | the quantity in the unit of is_quant
    CLASS-METHODS ewm_quant_put
      IMPORTING
        is_quant   TYPE zabaputil_if_bus_ewm_stock=>ty_s_stock_mon
        iv_huident TYPE clike OPTIONAL
        iv_lgpla   TYPE clike OPTIONAL
        iv_quan    TYPE ty_ewm_quan
      CHANGING
        cs_ewm     TYPE ty_s_ewm.

    "! Gives a quant serial numbers: the prefix with a running number of five digits,
    "! one per piece
    "! @parameter iv_huident | the handling unit of the quant - or iv_lgpla
    "! @parameter iv_lgpla   | the bin of the loose quant
    CLASS-METHODS ewm_serials_add
      IMPORTING
        iv_lgnum   TYPE clike DEFAULT c_ewm_lgnum
        iv_huident TYPE clike OPTIONAL
        iv_lgpla   TYPE clike OPTIONAL
        iv_matnr   TYPE clike
        iv_prefix  TYPE clike
      CHANGING
        cs_ewm     TYPE ty_s_ewm.

    "! Moves a handling unit with its stock to another bin
    CLASS-METHODS ewm_hu_move
      IMPORTING
        iv_lgnum   TYPE clike
        iv_huident TYPE clike
        iv_lgpla   TYPE clike
      CHANGING
        cs_ewm     TYPE ty_s_ewm.

    TYPES:
      "! The physical inventory documents of inventory management (IKPF, ISEG): what the
      "! mock of mm_inv reads and creates
      BEGIN OF ty_s_mm_inv,
        "! the last number of the interval new documents come from
        last_iblnr TYPE n LENGTH 10,
        t_ikpf     TYPE zabaputil_if_bus_mm_inv=>ty_t_ikpf,
        t_iseg     TYPE zabaputil_if_bus_mm_inv=>ty_t_iseg,
      END OF ty_s_mm_inv.

    "! The physical inventory documents as they are now - the initial test data on the first call
    CLASS-METHODS mm_inv_get
      RETURNING
        VALUE(result) TYPE ty_s_mm_inv.

    "! Takes the changed physical inventory documents
    "! @parameter iv_commit | abap_true: they are stored for the next roundtrip as well
    CLASS-METHODS mm_inv_set
      IMPORTING
        is_mm_inv TYPE ty_s_mm_inv
        iv_commit TYPE abap_bool DEFAULT abap_false.

    TYPES:
      "! Purchasing of plant 1000: purchase requisitions, purchase orders with their schedule
      "! lines, texts and history (goods receipts and invoices) - what the mocks of mm_preq and
      "! mm_po read and change - and the scheduling agreements (category L) of mm_sa. The
      "! materials are those of inventory management, the vendors those of ca_partner
      "! (account group LIEF), with their bank details.
      BEGIN OF ty_s_mm_pur,
        "! the last numbers of the intervals new requisitions and orders come from
        last_banfn    TYPE n LENGTH 10,
        last_ebeln    TYPE n LENGTH 10,
        t_eban        TYPE zabaputil_if_bus_mm_preq=>ty_t_eban,
        t_ekko        TYPE zabaputil_if_bus_mm_po=>ty_t_ekko,
        t_ekpo        TYPE zabaputil_if_bus_mm_po=>ty_t_ekpo,
        t_eket        TYPE zabaputil_if_bus_mm_po=>ty_t_eket,
        t_ekbe        TYPE zabaputil_if_bus_mm_po=>ty_t_ekbe,
        t_text_header TYPE zabaputil_if_bus_mm_po=>ty_t_text_header,
        t_text_item   TYPE zabaputil_if_bus_mm_po=>ty_t_text_item,
        "! the bank details of the vendors - read by ca_partner
        t_lfbk        TYPE zabaputil_if_bus_ca_partner=>ty_t_lfbk,
      END OF ty_s_mm_pur.

    "! Purchasing as it is now - the initial test data on the first call
    CLASS-METHODS mm_pur_get
      RETURNING
        VALUE(result) TYPE ty_s_mm_pur.

    "! Takes the changed purchasing data
    "! @parameter iv_commit | abap_true: they are stored for the next roundtrip as well
    CLASS-METHODS mm_pur_set
      IMPORTING
        is_mm_pur TYPE ty_s_mm_pur
        iv_commit TYPE abap_bool DEFAULT abap_false.

    TYPES:
      "! A class of the classification (KLAH) with its description (KLAT)
      BEGIN OF ty_s_mm_md_class,
        klart TYPE c LENGTH 3,
        class TYPE c LENGTH 18,
        kschl TYPE c LENGTH 40,
      END OF ty_s_mm_md_class.
    TYPES ty_t_mm_md_class TYPE STANDARD TABLE OF ty_s_mm_md_class WITH EMPTY KEY.

    TYPES:
      "! A characteristic of a class (KSML, CABN), in the order of the class
      BEGIN OF ty_s_mm_md_char,
        klart           TYPE c LENGTH 3,
        class           TYPE c LENGTH 18,
        name_char       TYPE c LENGTH 30,
        descr_char      TYPE c LENGTH 30,
        data_type       TYPE c LENGTH 4,
        number_digits   TYPE n LENGTH 2,
        number_decimals TYPE n LENGTH 2,
        unit            TYPE c LENGTH 3,
        single_value    TYPE c LENGTH 1,
        entry_required  TYPE c LENGTH 1,
      END OF ty_s_mm_md_char.
    TYPES ty_t_mm_md_char TYPE STANDARD TABLE OF ty_s_mm_md_char WITH EMPTY KEY.

    TYPES:
      "! The assignment of an object to a class (KSSK)
      BEGIN OF ty_s_mm_md_alloc,
        objek TYPE c LENGTH 50,
        obtab TYPE c LENGTH 30,
        klart TYPE c LENGTH 3,
        class TYPE c LENGTH 18,
      END OF ty_s_mm_md_alloc.
    TYPES ty_t_mm_md_alloc TYPE STANDARD TABLE OF ty_s_mm_md_alloc WITH EMPTY KEY.

    TYPES:
      "! A value of a characteristic of an object in a class (AUSP): ATWRT for a
      "! character, ATFLV for a numeric characteristic
      BEGIN OF ty_s_mm_md_value,
        objek TYPE c LENGTH 50,
        klart TYPE c LENGTH 3,
        class TYPE c LENGTH 18,
        atnam TYPE c LENGTH 30,
        atwrt TYPE c LENGTH 30,
        atflv TYPE f,
      END OF ty_s_mm_md_value.
    TYPES ty_t_mm_md_value TYPE STANDARD TABLE OF ty_s_mm_md_value WITH EMPTY KEY.

    TYPES:
      "! The material master beyond inventory management: the bills of material of plant
      "! 1000 and the classification of the materials - what the mocks of mm_bom and
      "! ca_classif read and change
      BEGIN OF ty_s_mm_md,
        t_mast       TYPE zabaputil_if_bus_mm_bom=>ty_t_mast,
        t_stko       TYPE zabaputil_if_bus_mm_bom=>ty_t_stko,
        t_stpo       TYPE zabaputil_if_bus_mm_bom=>ty_t_stpo,
        t_class      TYPE ty_t_mm_md_class,
        t_char       TYPE ty_t_mm_md_char,
        t_char_value TYPE zabaputil_if_bus_ca_classif=>ty_t_char_value,
        t_alloc      TYPE ty_t_mm_md_alloc,
        t_value      TYPE ty_t_mm_md_value,
      END OF ty_s_mm_md.

    "! The material master data as they are now - the initial test data on the first call
    CLASS-METHODS mm_md_get
      RETURNING
        VALUE(result) TYPE ty_s_mm_md.

    "! Takes the changed material master data
    "! @parameter iv_commit | abap_true: they are stored for the next roundtrip as well
    CLASS-METHODS mm_md_set
      IMPORTING
        is_mm_md  TYPE ty_s_mm_md
        iv_commit TYPE abap_bool DEFAULT abap_false.

    TYPES:
      "! An active status of an object of production (JEST): the status and its short text
      BEGIN OF ty_s_pp_status,
        objnr TYPE c LENGTH 22,
        stat  TYPE c LENGTH 5,
        txt04 TYPE c LENGTH 4,
      END OF ty_s_pp_status.
    TYPES ty_t_pp_status TYPE STANDARD TABLE OF ty_s_pp_status WITH EMPTY KEY.

    TYPES:
      "! The stock the availability check of an order counts on, per plant and storage location
      BEGIN OF ty_s_pp_stock,
        matnr TYPE c LENGTH 40,
        werks TYPE c LENGTH 4,
        lgort TYPE c LENGTH 4,
        labst TYPE p LENGTH 13 DECIMALS 3,
      END OF ty_s_pp_stock.
    TYPES ty_t_pp_stock TYPE STANDARD TABLE OF ty_s_pp_stock WITH EMPTY KEY.

    TYPES:
      "! The dates of an operation that was rescheduled (AFVV): the earliest scheduled start
      "! and finish of the execution - an operation without a row is scheduled by the mock
      "! of pp_order between the basic dates of its order
      BEGIN OF ty_s_pp_afvv,
        aufpl TYPE n LENGTH 10,
        aplzl TYPE n LENGTH 8,
        fsavd TYPE d,
        fsavz TYPE t,
        fsedd TYPE d,
        fsedz TYPE t,
      END OF ty_s_pp_afvv.
    TYPES ty_t_pp_afvv TYPE STANDARD TABLE OF ty_s_pp_afvv WITH EMPTY KEY.

    TYPES:
      "! The production orders of plant 1000 with their operations, components and
      "! confirmations (AUFK, AFKO, AFPO, AFVC, RESB, CRHD, AFRU, TRUGT), the status of the
      "! orders and the stock of their components: what the mocks of pp_order, pp_confirm
      "! and ca_status read and post; the kanban control cycles of the plant and their
      "! containers (PKHD, PKPS) for the mock of pp_kanban
      BEGIN OF ty_s_pp,
        t_aufk   TYPE zabaputil_if_bus_pp_order=>ty_t_aufk,
        t_afko   TYPE zabaputil_if_bus_pp_order=>ty_t_afko,
        t_afpo   TYPE zabaputil_if_bus_pp_order=>ty_t_afpo,
        t_afvc   TYPE zabaputil_if_bus_pp_order=>ty_t_afvc,
        t_resb   TYPE zabaputil_if_bus_pp_order=>ty_t_resb,
        t_crhd   TYPE zabaputil_if_bus_pp_order=>ty_t_crhd,
        t_afru   TYPE zabaputil_if_bus_pp_confirm=>ty_t_afru,
        t_trugt  TYPE zabaputil_if_bus_pp_confirm=>ty_t_trugt,
        t_status TYPE ty_t_pp_status,
        t_stock  TYPE ty_t_pp_stock,
        t_pkhd   TYPE zabaputil_if_bus_pp_kanban=>ty_t_pkhd,
        t_pkps   TYPE zabaputil_if_bus_pp_kanban=>ty_t_pkps,
        "! the operations rescheduled by pp_order=>change_operation( )
        t_afvv   TYPE ty_t_pp_afvv,
        "! the handling units received for the orders (pp_order=>post_hu_receipt( ))
        t_hu_rec TYPE zabaputil_if_bus_pp_order=>ty_t_hu_receipt,
      END OF ty_s_pp.

    "! The production orders as they are now - the initial test data on the first call
    CLASS-METHODS pp_get
      RETURNING
        VALUE(result) TYPE ty_s_pp.

    "! Takes the changed production orders
    "! @parameter iv_commit | abap_true: they are stored for the next roundtrip as well
    CLASS-METHODS pp_set
      IMPORTING
        is_pp     TYPE ty_s_pp
        iv_commit TYPE abap_bool DEFAULT abap_false.

    "! Sets or resets a status of an object of production
    "! @parameter iv_objnr    | the object number, OR and the order number for an order
    "! @parameter iv_stat     | the status, I0002 for released
    "! @parameter iv_txt04    | its short text, REL for released
    "! @parameter iv_inactive | abap_true: the status is no longer active
    CLASS-METHODS pp_status_set
      IMPORTING
        iv_objnr    TYPE clike
        iv_stat     TYPE clike
        iv_txt04    TYPE clike OPTIONAL
        iv_inactive TYPE abap_bool DEFAULT abap_false
      CHANGING
        cs_pp       TYPE ty_s_pp.

    TYPES:
      "! A reservation item (RESB): what the mock of mm_gmvt issues goods to
      BEGIN OF ty_s_mm_resb,
        rsnum TYPE n LENGTH 10,
        rspos TYPE n LENGTH 4,
        matnr TYPE c LENGTH 40,
        werks TYPE c LENGTH 4,
        lgort TYPE c LENGTH 4,
        charg TYPE c LENGTH 10,
        bwart TYPE c LENGTH 3,
        "! the quantity required and the quantity withdrawn, in the base unit
        bdmng TYPE p LENGTH 13 DECIMALS 3,
        enmng TYPE p LENGTH 13 DECIMALS 3,
        meins TYPE c LENGTH 3,
        kostl TYPE c LENGTH 10,
        aufnr TYPE c LENGTH 12,
        umwrk TYPE c LENGTH 4,
        umlgo TYPE c LENGTH 4,
        "! final issue: nothing more is withdrawn
        kzear TYPE c LENGTH 1,
      END OF ty_s_mm_resb.
    TYPES ty_t_mm_resb TYPE STANDARD TABLE OF ty_s_mm_resb WITH EMPTY KEY.

    TYPES:
      "! Inventory management of plant 1000 (and of plant 2000, which goods are moved to):
      "! the materials, their stock and what moves it - what the mocks of mm_mat, mm_gmvt
      "! and ca_org read and change. The products are those of the sample warehouse.
      BEGIN OF ty_s_mm,
        "! the last number of the interval new material documents come from
        last_mblnr TYPE n LENGTH 10,
        t_mara     TYPE zabaputil_if_bus_mm_mat=>ty_t_mara,
        t_marc     TYPE zabaputil_if_bus_mm_mat=>ty_t_marc,
        "! the short texts of the materials that are no product of the sample warehouse
        t_makt     TYPE zabaputil_if_bus_mm_mat=>ty_t_makt,
        "! the stock: per storage location (MARD), per batch where the material has
        "! batches (MCHB) and the special stocks - SOBKZ initial is the plant's own stock
        t_stock    TYPE zabaputil_if_bus_mm_mat=>ty_t_stock_overview,
        t_t001l    TYPE zabaputil_if_bus_ca_org=>ty_t_t001l,
        t_t156t    TYPE zabaputil_if_bus_ca_org=>ty_t_t156t,
        t_resb     TYPE ty_t_mm_resb,
        "! the material documents posted
        t_mkpf     TYPE zabaputil_if_bus_mm_gmvt=>ty_t_mkpf,
        t_mseg     TYPE zabaputil_if_bus_mm_gmvt=>ty_t_mseg,
        "! the organization the storage locations belong to: company codes, their
        "! valuation areas (a plant each) and the plants - read by ca_org
        t_t001     TYPE zabaputil_if_bus_ca_org=>ty_t_t001,
        t_t001k    TYPE zabaputil_if_bus_ca_org=>ty_t_t001k,
        t_t001w    TYPE zabaputil_if_bus_ca_org=>ty_t_t001w,
      END OF ty_s_mm.

    "! Inventory management as it is now - the initial test data on the first call
    CLASS-METHODS mm_get
      RETURNING
        VALUE(result) TYPE ty_s_mm.

    "! Takes the changed inventory management data
    "! @parameter iv_commit | abap_true: they are stored for the next roundtrip as well
    CLASS-METHODS mm_set
      IMPORTING
        is_mm     TYPE ty_s_mm
        iv_commit TYPE abap_bool DEFAULT abap_false.

    TYPES:
      "! A serial number assigned to an item of an outbound delivery (SER01, OBJK)
      BEGIN OF ty_s_sd_serial,
        vbeln TYPE c LENGTH 10,
        posnr TYPE n LENGTH 6,
        matnr TYPE c LENGTH 40,
        sernr TYPE c LENGTH 18,
      END OF ty_s_sd_serial.
    TYPES ty_t_sd_serial TYPE STANDARD TABLE OF ty_s_sd_serial WITH EMPTY KEY.

    TYPES:
      "! Sales and distribution of plant 1000: customers and forwarding agents with their
      "! addresses, sales orders, outbound deliveries with their document flow (picking,
      "! goods issue, shipment, invoice), the handling units packed for them and the serial
      "! numbers, the shipments of the deliveries and the output messages of both - what the
      "! mocks of sd_order, sd_dlv, sd_hu, sd_serial, sd_ship, ca_partner and ca_output read
      "! and change. The materials are the products of the sample warehouse. A table has the
      "! public type of its interface; numbers are kept with their leading zeros.
      BEGIN OF ty_s_sd,
        "! the last number of the interval new material documents come from
        last_mblnr TYPE n LENGTH 10,
        "! the last internal number of a handling unit
        last_venum TYPE n LENGTH 10,
        "! the last number of the interval new handling units come from: the serial part of
        "! the number behind the prefix of the company (c_sd_exidv_prefix)
        last_exidv TYPE n LENGTH 9,
        "! the last equipment number of a serial number
        last_equnr TYPE n LENGTH 18,
        "! customers (KNA1)
        t_kna1     TYPE zabaputil_if_bus_ca_partner=>ty_t_kna1,
        "! vendors - the forwarding agents (LFA1)
        t_lfa1     TYPE zabaputil_if_bus_ca_partner=>ty_t_lfa1,
        "! addresses of customers, vendors and documents (ADRC)
        t_adrc     TYPE zabaputil_if_bus_ca_partner=>ty_t_adrc,
        "! sales orders (VBTYP C) and quotations (VBTYP B) - VBAK, VBAP
        t_vbak     TYPE zabaputil_if_bus_sd_order=>ty_t_vbak,
        t_vbap     TYPE zabaputil_if_bus_sd_order=>ty_t_vbap,
        "! partners of orders and deliveries (VBPA)
        t_vbpa     TYPE zabaputil_if_bus_sd_order=>ty_t_vbpa,
        "! outbound deliveries (LIKP, LIPS); the goods issue status is WBSTK of the header
        t_likp     TYPE zabaputil_if_bus_sd_dlv=>ty_t_likp,
        t_lips     TYPE zabaputil_if_bus_sd_dlv=>ty_t_lips,
        "! the document flow (VBFA): J delivery of an order, Q picking - the picked quantity in
        "! the base unit -, R goods issue, h its reversal, 8 shipment, M invoice
        t_vbfa     TYPE zabaputil_if_bus_sd_dlv=>ty_t_vbfa,
        "! handling units of deliveries (VEKP, packing object 01) and what they hold (VEPO)
        t_vekp     TYPE zabaputil_if_bus_sd_hu=>ty_t_vekp,
        t_vepo     TYPE zabaputil_if_bus_sd_hu=>ty_t_vepo,
        t_serial   TYPE ty_t_sd_serial,
        "! the master records of serial numbers (EQUI)
        t_equi     TYPE zabaputil_if_bus_sd_serial=>ty_t_equi,
        "! the gross weight of a unit of the materials, in KG (MARM)
        t_marm     TYPE zabaputil_if_bus_mm_mat=>ty_t_marm,
        "! the last number of the interval new shipments come from
        last_tknum TYPE n LENGTH 10,
        "! shipments of transportation planning point 1000 (VTTK), their deliveries (VTTP), their
        "! stages (VTTS) and the deliveries of a stage (VTSP); a delivery of a shipment has the
        "! flow 8 to it
        t_vttk     TYPE zabaputil_if_bus_sd_ship=>ty_t_vttk,
        t_vttp     TYPE zabaputil_if_bus_sd_ship=>ty_t_vttp,
        t_vtts     TYPE zabaputil_if_bus_sd_ship=>ty_t_vtts,
        t_vtsp     TYPE zabaputil_if_bus_sd_ship=>ty_t_vtsp,
        "! texts of shipment types, transportation planning points, shipping types and special
        "! processing indicators (TVTKT, TTDST, T173T, TVSAKT)
        t_tvtkt    TYPE zabaputil_if_bus_sd_ship=>ty_t_tvtkt,
        t_ttdst    TYPE zabaputil_if_bus_sd_ship=>ty_t_ttdst,
        t_t173t    TYPE zabaputil_if_bus_sd_ship=>ty_t_t173t,
        t_tvsakt   TYPE zabaputil_if_bus_sd_ship=>ty_t_tvsakt,
        "! output messages of the shipments (V7) and deliveries (V2) - NAST - and the output
        "! devices of the spool with their long names (TSP03, TSP03L)
        t_nast     TYPE zabaputil_if_bus_ca_output=>ty_t_nast,
        t_tsp03    TYPE zabaputil_if_bus_ca_output=>ty_t_tsp03,
        t_tsp03l   TYPE zabaputil_if_bus_ca_output=>ty_t_tsp03l,
        "! the last number of the interval new billing documents come from
        last_fkbeln TYPE n LENGTH 10,
        "! billing documents of the deliveries - invoices (VBTYP M) and their cancellations
        "! (VBTYP N) - VBRK, VBRP; an invoiced delivery has the flow M to its invoice
        t_vbrk     TYPE zabaputil_if_bus_sd_bill=>ty_t_vbrk,
        t_vbrp     TYPE zabaputil_if_bus_sd_bill=>ty_t_vbrp,
      END OF ty_s_sd.

    "! The prefix of the numbers of the handling units of the sample data
    CONSTANTS c_sd_exidv_prefix TYPE c LENGTH 11 VALUE '00112345678'.

    "! Sales and distribution as they are now - the initial test data on the first call
    CLASS-METHODS sd_get
      RETURNING
        VALUE(result) TYPE ty_s_sd.

    "! Takes the changed sales and distribution data
    "! @parameter iv_commit | abap_true: they are stored for the next roundtrip as well
    CLASS-METHODS sd_set
      IMPORTING
        is_sd     TYPE ty_s_sd
        iv_commit TYPE abap_bool DEFAULT abap_false.

    "! The header of an outbound delivery, found with or without its leading zeros
    "! @parameter result | initial: no such delivery
    CLASS-METHODS sd_dlv_get
      IMPORTING
        is_sd         TYPE ty_s_sd
        iv_vbeln      TYPE clike
      RETURNING
        VALUE(result) TYPE zabaputil_if_bus_sd_dlv=>ty_s_likp.

    "! An item of an outbound delivery, found with or without leading zeros
    "! @parameter result | initial: no such item
    CLASS-METHODS sd_dlv_item_get
      IMPORTING
        is_sd         TYPE ty_s_sd
        iv_vbeln      TYPE clike
        iv_posnr      TYPE clike
      RETURNING
        VALUE(result) TYPE zabaputil_if_bus_sd_dlv=>ty_s_lips.

    "! The quantity picked of a delivery item, in its sales unit: its picking rows of the flow
    CLASS-METHODS sd_dlv_picked
      IMPORTING
        is_sd         TYPE ty_s_sd
        is_lips       TYPE zabaputil_if_bus_sd_dlv=>ty_s_lips
      RETURNING
        VALUE(result) TYPE zabaputil_if_bus_sd_dlv=>ty_s_lips-lfimg.

    "! The quantity of a delivery item packed into handling units, in its sales unit
    "! @parameter iv_venum | only in this handling unit - initial: in all of them
    CLASS-METHODS sd_dlv_packed
      IMPORTING
        is_sd         TYPE ty_s_sd
        is_lips       TYPE zabaputil_if_bus_sd_dlv=>ty_s_lips
        iv_venum      TYPE clike OPTIONAL
      RETURNING
        VALUE(result) TYPE zabaputil_if_bus_sd_dlv=>ty_s_lips-lfimg.

    "! The header of a handling unit by its external number, with or without leading zeros
    "! @parameter result | initial: no such handling unit
    CLASS-METHODS sd_hu_get
      IMPORTING
        is_sd         TYPE ty_s_sd
        iv_exidv      TYPE clike
      RETURNING
        VALUE(result) TYPE zabaputil_if_bus_sd_hu=>ty_s_vekp.

    "! The invoice of a delivery of the sample data, without its document flow: a billing
    "! document F2 over every item with a quantity, each item priced with the net price of
    "! its order item (VBAP-NETWR / KWMENG) and 19 % VAT
    "! @parameter iv_vbeln_vl | the delivery
    "! @parameter iv_vbeln    | the number of the billing document
    "! @parameter iv_fkdat    | its billing date
    "! @parameter result      | the header added - initial: no such delivery
    CLASS-METHODS sd_bill_add
      IMPORTING
        iv_vbeln_vl   TYPE clike
        iv_vbeln      TYPE clike
        iv_fkdat      TYPE d
        iv_fkart      TYPE clike DEFAULT 'F2'
      CHANGING
        cs_sd         TYPE ty_s_sd
      RETURNING
        VALUE(result) TYPE zabaputil_if_bus_sd_bill=>ty_s_vbrk.

    "! Weighs a handling unit anew - its tare and what it holds, the material by the gross
    "! weight of its unit - and the handling units it lies in
    "! @parameter iv_venum | the internal number of the handling unit
    CLASS-METHODS sd_hu_weigh
      IMPORTING
        iv_venum TYPE clike
      CHANGING
        cs_sd    TYPE ty_s_sd.

    TYPES:
      "! A technical object of plant maintenance with what its own table holds beside
      "! IFLOT and EQUI: the text (IFLOTX, EQKT), where an equipment is installed
      "! (EQUZ, ILOA) and its main work center
      BEGIN OF ty_s_pm_object,
        "! F a functional location, E an equipment
        kind  TYPE c LENGTH 1,
        "! the functional location (TPLNR) or the equipment (EQUNR)
        key   TYPE c LENGTH 40,
        text  TYPE c LENGTH 40,
        "! an equipment: the functional location it is installed at
        tplnr TYPE c LENGTH 40,
        "! an equipment: the superior equipment
        hequi TYPE c LENGTH 18,
        "! the main work center of maintenance (CRHD-ARBPL)
        arbpl TYPE c LENGTH 8,
        "! the ABC indicator
        abckz TYPE c LENGTH 1,
        "! the catalog profile
        rbnr  TYPE c LENGTH 9,
      END OF ty_s_pm_object.
    TYPES ty_t_pm_object TYPE STANDARD TABLE OF ty_s_pm_object WITH EMPTY KEY.

    TYPES:
      "! The object and the breakdown of a maintenance notification (QMIH)
      BEGIN OF ty_s_pm_qmih,
        qmnum TYPE c LENGTH 12,
        equnr TYPE c LENGTH 18,
        tplnr TYPE c LENGTH 40,
        "! X: the object broke down
        msaus TYPE c LENGTH 1,
        "! the downtime in hours
        auszt TYPE p LENGTH 8 DECIMALS 2,
      END OF ty_s_pm_qmih.
    TYPES ty_t_pm_qmih TYPE STANDARD TABLE OF ty_s_pm_qmih WITH EMPTY KEY.

    TYPES:
      "! An operation of a maintenance order (AFVC, AFVV) and the order it belongs to
      BEGIN OF ty_s_pm_operation,
        aufnr     TYPE c LENGTH 12,
        operation TYPE zabaputil_if_bus_pm_order=>ty_s_order_operation,
      END OF ty_s_pm_operation.
    TYPES ty_t_pm_operation TYPE STANDARD TABLE OF ty_s_pm_operation WITH EMPTY KEY.
    "! Headers of maintenance orders, the system status in SYS_STATUS: CRTD, REL or TECO
    TYPES ty_t_pm_order TYPE STANDARD TABLE OF zabaputil_if_bus_pm_order=>ty_s_order_header WITH EMPTY KEY.

    TYPES:
      "! The plant maintenance of plant 1000: the functional locations and
      "! equipments of its cooling water, compressed air and conveyor systems,
      "! their measuring points and measurement documents, the maintenance
      "! notifications with their damage and object part codes, and the
      "! maintenance orders with their operations at the work centers MECH,
      "! ELEC and INST - what the mocks of pm_funcloc, pm_equi, pm_measure,
      "! pm_notif and pm_order read and post
      BEGIN OF ty_s_pm,
        t_iflot     TYPE zabaputil_if_bus_pm_funcloc=>ty_t_iflot,
        t_equi      TYPE zabaputil_if_bus_pm_equi=>ty_t_equi,
        t_object    TYPE ty_t_pm_object,
        t_impt      TYPE zabaputil_if_bus_pm_measure=>ty_t_imptt,
        t_imrg      TYPE zabaputil_if_bus_pm_measure=>ty_t_imrg,
        t_qmel      TYPE zabaputil_if_bus_pm_notif=>ty_t_qmel,
        t_qmih      TYPE ty_t_pm_qmih,
        t_item      TYPE zabaputil_if_bus_pm_notif=>ty_t_notiteme,
        t_order     TYPE ty_t_pm_order,
        t_operation TYPE ty_t_pm_operation,
        "! the last numbers given: order, measurement document
        last_aufnr  TYPE i,
        last_mdocm  TYPE i,
        "! the tasks of the notifications, the status in STATUS: TSOS outstanding,
        "! TSCO completed, TSSC successful
        t_task      TYPE zabaputil_if_bus_pm_notif=>ty_t_nottaske,
        "! the last numbers given: notification, equipment
        last_qmnum  TYPE i,
        last_equnr  TYPE i,
      END OF ty_s_pm.

    "! The plant maintenance as it is now - the initial test data on the first call
    CLASS-METHODS pm_get
      RETURNING
        VALUE(result) TYPE ty_s_pm.

    "! Takes the changed plant maintenance
    "! @parameter iv_commit | abap_true: it is stored for the next roundtrip as well
    CLASS-METHODS pm_set
      IMPORTING
        is_pm     TYPE ty_s_pm
        iv_commit TYPE abap_bool DEFAULT abap_false.

    TYPES:
      "! The system status of a quality notification in the sample: OSNO outstanding,
      "! NOPR in process, NOCO completed
      BEGIN OF ty_s_qm_status,
        qmnum TYPE c LENGTH 12,
        stat  TYPE c LENGTH 4,
      END OF ty_s_qm_status.
    TYPES ty_t_qm_status TYPE STANDARD TABLE OF ty_s_qm_status WITH EMPTY KEY.
    TYPES ty_t_qm_qave TYPE STANDARD TABLE OF zabaputil_if_bus_qm_lot=>ty_s_qave WITH EMPTY KEY.

    TYPES:
      "! The quality management of plant 1000: inspection lots with their characteristics,
      "! single results and usage decisions (QALS, QAMV, QASE, QAVE), quality notifications
      "! with their defects and status (QMEL, QMFE), the catalogs (QPCD) and the selected
      "! sets of the coded characteristics (QPAC): what the mocks of qm_lot and qm_notif
      "! read and post
      BEGIN OF ty_s_qm,
        t_qals   TYPE zabaputil_if_bus_qm_lot=>ty_t_qals,
        t_qamv   TYPE zabaputil_if_bus_qm_lot=>ty_t_qamv,
        t_qase   TYPE zabaputil_if_bus_qm_lot=>ty_t_qase,
        t_qave   TYPE ty_t_qm_qave,
        t_qmel   TYPE zabaputil_if_bus_qm_notif=>ty_t_qmel,
        t_item   TYPE zabaputil_if_bus_qm_notif=>ty_t_notiteme,
        t_status TYPE ty_t_qm_status,
        t_qaica  TYPE zabaputil_if_bus_qm_notif=>ty_t_qaica,
        t_qpac   TYPE zabaputil_if_bus_qm_lot=>ty_t_qpac,
      END OF ty_s_qm.

    "! The quality data as they are now - the initial test data on the first call
    CLASS-METHODS qm_get
      RETURNING
        VALUE(result) TYPE ty_s_qm.

    "! Takes the changed quality data
    "! @parameter iv_commit | abap_true: they are stored for the next roundtrip as well
    CLASS-METHODS qm_set
      IMPORTING
        is_qm     TYPE ty_s_qm
        iv_commit TYPE abap_bool DEFAULT abap_false.

    TYPES:
      "! Controlling of controlling area 1000: the cost centers with their totals of plan and
      "! actual (CSKS, CSKB, COSP and COSS), the prices of their activity types, the internal
      "! orders with their budget and line items (AUFK, BPGE, COEP) and the last CO document
      "! number - what the mocks of co_cctr, co_alloc and co_order read and post
      BEGIN OF ty_s_co,
        t_csks  TYPE zabaputil_if_bus_co_cctr=>ty_t_csks,
        t_csku  TYPE zabaputil_if_bus_co_cctr=>ty_t_csku,
        t_price TYPE zabaputil_if_bus_co_cctr=>ty_t_act_price,
        t_cosp  TYPE zabaputil_if_bus_co_cctr=>ty_t_cosp,
        t_order TYPE zabaputil_if_bus_co_order=>ty_t_master_data,
        t_bpge  TYPE zabaputil_if_bus_co_order=>ty_t_bpge,
        t_coep  TYPE zabaputil_if_bus_co_order=>ty_t_coep,
        belnr   TYPE i,
      END OF ty_s_co.

    "! The controlling area of the sample data
    CONSTANTS c_co_kokrs TYPE c LENGTH 4 VALUE '1000'.
    "! The fiscal year of the sample data - plan for all twelve periods, actual up to the
    "! eleventh
    CONSTANTS c_co_gjahr TYPE n LENGTH 4 VALUE '2026'.

    "! Controlling as it is now - the initial test data on the first call
    CLASS-METHODS co_get
      RETURNING
        VALUE(result) TYPE ty_s_co.

    "! Takes the changed controlling data
    "! @parameter iv_commit | abap_true: they are stored for the next roundtrip as well
    CLASS-METHODS co_set
      IMPORTING
        is_co     TYPE ty_s_co
        iv_commit TYPE abap_bool DEFAULT abap_false.

    "! Adds an amount to the totals of an object in a period - the row of its value type and
    "! cost element is created when there is none
    "! @parameter iv_objnr  | the object number, KS + controlling area + cost center
    "! @parameter iv_period | 1 to 12
    CLASS-METHODS co_total_add
      IMPORTING
        iv_objnr  TYPE clike
        iv_gjahr  TYPE clike
        iv_wrttp  TYPE clike
        iv_versn  TYPE clike DEFAULT '000'
        iv_kstar  TYPE clike
        iv_period TYPE i
        iv_amount TYPE zabaputil_if_bus_co_cctr=>ty_amount
      CHANGING
        cs_co     TYPE ty_s_co.

    "! The storage units of the LE-WM sample warehouse
    TYPES ty_t_wm_lein TYPE STANDARD TABLE OF zabaputil_if_bus_wm_su=>ty_s_lein WITH EMPTY KEY.
    "! Headers of transfer requirements of the LE-WM sample warehouse
    TYPES ty_t_wm_ltbk TYPE STANDARD TABLE OF zabaputil_if_bus_wm_tr=>ty_s_ltbk WITH EMPTY KEY.

    TYPES:
      "! The LE-WM warehouse 100 of plant 1000, storage location 0001: its bins (LAGP), quants
      "! (LQUA), storage units (LEIN), transfer orders (LTAK, LTAP) and transfer requirements
      "! (LTBK, LTBP) - what the mocks of wm_stock, wm_su, wm_to and wm_tr read and change -
      "! and the inventory documents (LINK, LINV) the mock of wm_inv reads and counts.
      "! Storage types: 001 high rack (storage units, one per bin), 002 shelves, 100
      "! production supply, and the interim types 902 goods receipt, 911 goods issue, 916
      "! shipping, 999 differences, whose bins are dynamic - named after the document. The
      "! stock of the quants is the stock of inventory management in 1000 / 0001 (mm_get).
      BEGIN OF ty_s_wm,
        "! the last numbers of the intervals new transfer orders, requirements and quants
        "! come from
        last_tanum TYPE n LENGTH 10,
        last_tbnum TYPE n LENGTH 10,
        last_lqnum TYPE n LENGTH 10,
        t_lagp     TYPE zabaputil_if_bus_wm_stock=>ty_t_lagp,
        t_lqua     TYPE zabaputil_if_bus_wm_stock=>ty_t_lqua,
        t_lein     TYPE ty_t_wm_lein,
        t_ltak     TYPE zabaputil_if_bus_wm_to=>ty_t_ltak,
        t_ltap     TYPE zabaputil_if_bus_wm_to=>ty_t_ltap,
        t_ltbk     TYPE ty_t_wm_ltbk,
        t_ltbp     TYPE zabaputil_if_bus_wm_tr=>ty_t_ltbp,
        t_link     TYPE zabaputil_if_bus_wm_inv=>ty_t_link,
        t_linv     TYPE zabaputil_if_bus_wm_inv=>ty_t_linv,
      END OF ty_s_wm.

    "! The warehouse number of the LE-WM sample warehouse
    CONSTANTS c_wm_lgnum TYPE c LENGTH 3 VALUE '100'.
    "! The plant and storage location the LE-WM sample warehouse manages
    CONSTANTS c_wm_werks TYPE c LENGTH 4 VALUE '1000'.
    CONSTANTS c_wm_lgort TYPE c LENGTH 4 VALUE '0001'.

    "! The LE-WM sample warehouse as it is now - the initial test data on the first call
    CLASS-METHODS wm_get
      RETURNING
        VALUE(result) TYPE ty_s_wm.

    "! Takes the changed LE-WM sample warehouse
    "! @parameter iv_commit | abap_true: it is stored for the next roundtrip as well
    CLASS-METHODS wm_set
      IMPORTING
        is_wm     TYPE ty_s_wm
        iv_commit TYPE abap_bool DEFAULT abap_false.

    "! The role every user of the test data has (ca_user=>read_roles)
    CONSTANTS c_ca_role TYPE c LENGTH 30 VALUE 'Z_WAREHOUSE'.

    TYPES:
      "! A parameter of a user (USR05)
      BEGIN OF ty_s_ca_param,
        bname TYPE c LENGTH 12,
        parid TYPE c LENGTH 20,
        parva TYPE c LENGTH 40,
      END OF ty_s_ca_param.
    TYPES ty_t_ca_param TYPE STANDARD TABLE OF ty_s_ca_param WITH EMPTY KEY.

    TYPES:
      "! An attachment of a business object, as the mock of ca_attach keeps it
      BEGIN OF ty_s_ca_attach,
        object_type TYPE string,
        object_key  TYPE string,
        doc_id      TYPE string,
        file_name   TYPE string,
        description TYPE string,
        file_ext    TYPE string,
        size        TYPE i,
        created_by  TYPE string,
        created_on  TYPE d,
      END OF ty_s_ca_attach.
    TYPES ty_t_ca_attach TYPE STANDARD TABLE OF ty_s_ca_attach WITH EMPTY KEY.

    TYPES:
      "! The users and what the mock of ca_user reads and changes: the parameters of the users
      "! whose parameters were changed (t_param), and those users (t_own) - every other user
      "! has the parameters of the sample, ca_param_sample( ) - and the attachments the mock
      "! of ca_attach created (t_attach)
      BEGIN OF ty_s_ca,
        t_param  TYPE ty_t_ca_param,
        t_own    TYPE string_table,
        t_attach TYPE ty_t_ca_attach,
      END OF ty_s_ca.

    "! The users as they are now - the initial test data on the first call
    CLASS-METHODS ca_get
      RETURNING
        VALUE(result) TYPE ty_s_ca.

    "! Takes the changed users
    "! @parameter iv_commit | abap_true: they are stored for the next roundtrip as well
    CLASS-METHODS ca_set
      IMPORTING
        is_ca     TYPE ty_s_ca
        iv_commit TYPE abap_bool DEFAULT abap_false.

    "! The parameters every user of the sample has until they are changed: the organizational
    "! units of the test data - company code, plant and storage location, the warehouses of
    "! EWM and LE-WM, sales, shipping, purchasing, controlling area and maintenance plant
    CLASS-METHODS ca_param_sample
      RETURNING
        VALUE(result) TYPE zabaputil_if_bus_ca_user=>ty_t_parameter.


  PROTECTED SECTION.
  PRIVATE SECTION.

    CONSTANTS c_handle TYPE string VALUE `BUSINESS-API-MOCK`.

    "! A photo of the sample warehouse: a pallet with a dented carton, as a data URL
    "! of a PNG
    CLASS-METHODS sample_photo_ewm
      RETURNING
        VALUE(result) TYPE string.

    "! A photo of the sample plant: the centrifugal pump P-101, as a data URL of
    "! a PNG
    CLASS-METHODS sample_photo_pm
      RETURNING
        VALUE(result) TYPE string.

    TYPES:
      "! A product of the block storage hall
      BEGIN OF ty_s_hall_good,
        matnr   TYPE c LENGTH 40,
        maktx   TYPE c LENGTH 40,
        "! the pieces of a pallet
        pieces  TYPE i,
        "! the pallet: across the lane and along it, in mm
        length  TYPE i,
        width   TYPE i,
        "! the height a piece adds to the pallet, in mm
        piece_h TYPE p LENGTH 5 DECIMALS 1,
        "! the price of a piece in EUR
        price   TYPE p LENGTH 9 DECIMALS 2,
        "! the pieces that go out in a common month
        demand  TYPE i,
        "! how much a month varies: X little, Y more, Z a lot
        xyz     TYPE c LENGTH 1,
        "! W winter, S spring, U summer, F frost only, empty all year
        season  TYPE c LENGTH 1,
        "! the storage type of the hall it lies in
        zone    TYPE c LENGTH 4,
      END OF ty_s_hall_good.
    TYPES ty_t_hall_good TYPE STANDARD TABLE OF ty_s_hall_good WITH EMPTY KEY.
    TYPES:
      "! A lane of the hall and the product at its back
      BEGIN OF ty_s_hall_lane,
        lgpla TYPE c LENGTH 18,
        matnr TYPE c LENGTH 40,
      END OF ty_s_hall_lane.
    TYPES ty_t_hall_lane TYPE STANDARD TABLE OF ty_s_hall_lane WITH EMPTY KEY.

    CLASS-DATA mv_ewm_loaded TYPE abap_bool.

    "! The initial test data of the warehouse
    CLASS-METHODS ewm_initial
      RETURNING
        VALUE(result) TYPE ty_s_ewm.

    "! The products, their GTINs and batches
    CLASS-METHODS ewm_initial_products
      CHANGING
        cs_ewm TYPE ty_s_ewm.

    "! The storage bins
    CLASS-METHODS ewm_initial_bins
      CHANGING
        cs_ewm TYPE ty_s_ewm.

    "! The handling units and the stock
    CLASS-METHODS ewm_initial_stock
      CHANGING
        cs_ewm TYPE ty_s_ewm.

    "! The resources, warehouse orders and warehouse tasks
    CLASS-METHODS ewm_initial_work
      CHANGING
        cs_ewm TYPE ty_s_ewm.

    "! The outbound deliveries and the customizing
    CLASS-METHODS ewm_initial_deliveries
      CHANGING
        cs_ewm TYPE ty_s_ewm.

    "! The physical inventory documents
    CLASS-METHODS ewm_initial_pi
      CHANGING
        cs_ewm TYPE ty_s_ewm.

    "! The initial inbound deliveries: expected, arrived, received and in putaway, put away
    CLASS-METHODS ewm_initial_inbound
      CHANGING
        cs_ewm TYPE ty_s_ewm.

    "! One inbound delivery of the initial data
    "! @parameter iv_planned | its planned delivery, minutes from now - negative: in the past
    "! @parameter iv_arrived | it arrived that many minutes ago - 0: not arrived
    CLASS-METHODS inb_add
      IMPORTING
        iv_number  TYPE i
        iv_docno   TYPE clike
        iv_partyno TYPE clike
        iv_party   TYPE clike
        iv_door    TYPE clike
        iv_lgpla   TYPE clike
        iv_planned TYPE i
        iv_arrived TYPE i DEFAULT 0
      CHANGING
        cs_ewm     TYPE ty_s_ewm.

    "! One item of an inbound delivery of the initial data
    "! @parameter iv_quan_gr | the quantity received so far
    CLASS-METHODS inb_item_add
      IMPORTING
        iv_docno   TYPE clike
        iv_itemno  TYPE clike
        iv_matnr   TYPE clike
        iv_charg   TYPE clike OPTIONAL
        iv_quan    TYPE ty_ewm_quan
        iv_quan_gr TYPE ty_ewm_quan OPTIONAL
      CHANGING
        cs_ewm     TYPE ty_s_ewm.

    "! The initial production material requests of the manufacturing orders of plant 1000
    "! and the stock staged for them at the production supply areas
    CLASS-METHODS ewm_initial_production
      CHANGING
        cs_ewm TYPE ty_s_ewm.

    "! The stock of the aisles 03 to 06 of the high rack, and its blocked bins
    CLASS-METHODS ewm_initial_rack
      CHANGING
        cs_ewm TYPE ty_s_ewm.

    "! The two vertical lifts of the sample warehouse (storage type 0030): every tray a
    "! storage bin lift-column-tray, small parts loose on them, a work center at the
    "! opening of each lift and the open work of the queue LIFT - picks of three
    "! warehouse orders into totes, a replenishment of the picking area
    CLASS-METHODS ewm_initial_lifts
      CHANGING
        cs_ewm TYPE ty_s_ewm.

    "! The block storage hall of the sample warehouse: ten rows of lanes in four storage
    "! types with pallets of building and garden supplies, the goods receipt doors on one
    "! wall and the goods issue doors on the other
    CLASS-METHODS ewm_initial_hall
      CHANGING
        cs_ewm TYPE ty_s_ewm.

    "! The pallets of a good a lane holds, as the warehouse monitor counts them
    "! @parameter iv_depth | the depth of the lane in mm
    CLASS-METHODS hall_capacity
      IMPORTING
        is_good       TYPE ty_s_hall_good
        iv_depth      TYPE i
      RETURNING
        VALUE(result) TYPE i.

    "! The work of the block storage hall: its forklifts and pickers, a shift of confirmed
    "! warehouse tasks and the tasks still open
    CLASS-METHODS ewm_initial_hall_work
      CHANGING
        cs_ewm TYPE ty_s_ewm.

    "! An open warehouse task of the hall: a pallet out of a lane to a goods issue door,
    "! or in from a goods receipt door
    "! @parameter iv_in   | in from a door
    "! @parameter it_lane | the lanes with stock
    "! @parameter cv_open | the open tasks so far; the task gets the next number
    CLASS-METHODS hall_task_open
      IMPORTING
        iv_who  TYPE clike
        iv_in   TYPE abap_bool
        it_lane TYPE ty_t_hall_lane
        it_good TYPE ty_t_hall_good
      CHANGING
        cv_open TYPE i
        cv_seed TYPE i
        cs_ewm  TYPE ty_s_ewm.

    "! The products of the block storage hall: number, text, pieces of a pallet, the size of
    "! the pallet (mm), the height a piece adds to it (mm), the price of a piece and the
    "! goods issues of a common month with their season
    CLASS-METHODS hall_goods
      RETURNING
        VALUE(result) TYPE ty_t_hall_good.

    "! The next number of a fixed sequence (Lehmer, seed 4711): the sample data vary,
    "! the same way on every reset
    CLASS-METHODS next_random
      CHANGING
        cv_seed       TYPE i
      RETURNING
        VALUE(result) TYPE i.

    "! The material master of the products and the delivery items of SD still to be issued
    CLASS-METHODS ewm_initial_master
      CHANGING
        cs_ewm TYPE ty_s_ewm.

    "! One storage bin of the initial data
    "! @parameter iv_x | the coordinates, in metres - 0 / 0: the bin has no place on the floor plan
    CLASS-METHODS bin_add
      IMPORTING
        iv_lgnum TYPE clike DEFAULT c_ewm_lgnum
        iv_lgpla TYPE clike
        iv_lgtyp TYPE clike
        iv_x     TYPE i DEFAULT 0
        iv_y     TYPE i DEFAULT 0
      CHANGING
        cs_ewm   TYPE ty_s_ewm.

    "! One handling unit of the initial data, on a bin
    "! @parameter iv_volume | its net volume in cubic metres
    CLASS-METHODS hu_add
      IMPORTING
        iv_lgnum   TYPE clike DEFAULT c_ewm_lgnum
        iv_huident TYPE clike
        iv_lgpla   TYPE clike
        iv_pmat    TYPE clike DEFAULT 'PK-PALLET'
        iv_volume  TYPE zabaputil_if_bus_ewm_hu=>ty_s_huhdr-n_volume OPTIONAL
      CHANGING
        cs_ewm     TYPE ty_s_ewm.

    "! One quant of the initial data: in a handling unit, or loose on a bin
    "! @parameter iv_days | the goods receipt was that many days ago
    CLASS-METHODS quant_add
      IMPORTING
        iv_lgnum   TYPE clike DEFAULT c_ewm_lgnum
        iv_huident TYPE clike OPTIONAL
        iv_lgpla   TYPE clike OPTIONAL
        iv_matnr   TYPE clike
        iv_charg   TYPE clike OPTIONAL
        iv_quan    TYPE ty_ewm_quan
        iv_cat     TYPE clike DEFAULT 'F2'
        iv_days    TYPE i DEFAULT 10
      CHANGING
        cs_ewm     TYPE ty_s_ewm.

    "! One warehouse order of the initial data
    "! @parameter iv_minutes | created that many minutes ago
    CLASS-METHODS who_add
      IMPORTING
        iv_who     TYPE clike
        iv_queue   TYPE clike
        iv_rsrc    TYPE clike OPTIONAL
        iv_wave    TYPE clike OPTIONAL
        iv_minutes TYPE i
      CHANGING
        cs_ewm     TYPE ty_s_ewm.

    "! One warehouse task of the initial data
    "! @parameter iv_hu_task   | the task moves the whole source handling unit
    "! @parameter iv_minutes   | created that many minutes ago
    "! @parameter iv_confirmed | confirmed that many minutes ago - 0: the task is open
    "! @parameter iv_rsrc      | the resource that confirmed it
    "! @parameter iv_user      | the user who confirmed it
    "! @parameter iv_diff      | the quantity missing at the confirmation
    CLASS-METHODS task_add
      IMPORTING
        iv_tanum     TYPE clike
        iv_who       TYPE clike OPTIONAL
        iv_queue     TYPE clike OPTIONAL
        iv_procty    TYPE clike
        iv_matnr     TYPE clike
        iv_charg     TYPE clike OPTIONAL
        iv_quan      TYPE ty_ewm_quan
        iv_vlpla     TYPE clike
        iv_vlenr     TYPE clike OPTIONAL
        iv_nlpla     TYPE clike
        iv_nlenr     TYPE clike OPTIONAL
        iv_hu_task   TYPE abap_bool DEFAULT abap_false
        iv_minutes   TYPE i
        iv_confirmed TYPE i DEFAULT 0
        iv_rsrc      TYPE clike OPTIONAL
        iv_user      TYPE clike OPTIONAL
        iv_diff      TYPE ty_ewm_quan OPTIONAL
      CHANGING
        cs_ewm       TYPE ty_s_ewm.

    "! One outbound delivery of the initial data
    "! @parameter iv_days | its goods issue was that many days ago
    CLASS-METHODS dlv_add
      IMPORTING
        iv_number  TYPE i
        iv_docno   TYPE clike
        iv_ship_to TYPE clike
        iv_days    TYPE i
      CHANGING
        cs_ewm     TYPE ty_s_ewm.

    "! The shipping of the initial data: two more deliveries, the status of every delivery,
    "! the picked handling units, the pick tasks of the deliveries and three transportation
    "! units - one arrived, one planned, one loaded
    CLASS-METHODS ewm_initial_shipping
      CHANGING
        cs_ewm TYPE ty_s_ewm.

    "! The status rows of one delivery of the initial data
    CLASS-METHODS dlv_status_add
      IMPORTING
        iv_docno       TYPE clike
        iv_wave        TYPE clike
        iv_picking     TYPE clike
        iv_loading     TYPE clike
        iv_goods_issue TYPE clike
      CHANGING
        cs_ewm         TYPE ty_s_ewm.

    "! A handling unit of the initial data as packed for a delivery: the reference to it
    CLASS-METHODS dlv_hu_add
      IMPORTING
        iv_docno   TYPE clike
        iv_huident TYPE clike
      CHANGING
        cs_ewm     TYPE ty_s_ewm.

    "! One transportation unit of the initial data, with its deliveries
    "! @parameter iv_hours | the planned start is that many hours from now
    CLASS-METHODS tu_add
      IMPORTING
        iv_number    TYPE clike
        iv_ext       TYPE clike
        iv_door      TYPE clike OPTIONAL
        iv_lic_plate TYPE clike OPTIONAL
        iv_status    TYPE clike
        iv_hours     TYPE i
        it_docno     TYPE string_table
      CHANGING
        cs_ewm       TYPE ty_s_ewm.

    "! One item of an outbound delivery of the initial data
    CLASS-METHODS dlv_item_add
      IMPORTING
        iv_docno  TYPE clike
        iv_itemno TYPE clike
        iv_matnr  TYPE clike
        iv_charg  TYPE clike OPTIONAL
        iv_quan   TYPE ty_ewm_quan
      CHANGING
        cs_ewm    TYPE ty_s_ewm.

    CLASS-DATA ms_mm_inv        TYPE ty_s_mm_inv.
    CLASS-DATA mv_mm_inv_loaded TYPE abap_bool.

    "! The initial physical inventory documents: those of this year in plant 1000
    CLASS-METHODS mm_inv_initial
      RETURNING
        VALUE(result) TYPE ty_s_mm_inv.

    CLASS-DATA ms_pp        TYPE ty_s_pp.
    CLASS-DATA mv_pp_loaded TYPE abap_bool.

    "! The initial production orders: six in plant 1000 - created, released, partly
    "! confirmed, one with a missing part, one completed technically
    CLASS-METHODS pp_initial
      RETURNING
        VALUE(result) TYPE ty_s_pp.

    CLASS-DATA ms_mm        TYPE ty_s_mm.
    CLASS-DATA mv_mm_loaded TYPE abap_bool.

    "! The initial data of inventory management: materials, stock, storage locations,
    "! movement types and reservations
    CLASS-METHODS mm_initial
      RETURNING
        VALUE(result) TYPE ty_s_mm.

    "! The stock of the initial data
    CLASS-METHODS mm_initial_stock
      CHANGING
        cs_mm TYPE ty_s_mm.

    "! A year of goods issues of the goods of the block storage hall in plant 1000, with a
    "! few consumptions for an order and reversals - what the consumption of a month is
    "! made of
    CLASS-METHODS mm_initial_issues
      CHANGING
        cs_mm TYPE ty_s_mm.

    "! The material documents of the last nine days in plant 1000 - transfers, goods
    "! issues to a cost center and an order, changes of the stock type, an initial entry -
    "! with the materials of inventory management; they tell what happened, the stock of
    "! the initial data stays as it is
    CLASS-METHODS mm_initial_documents
      CHANGING
        cs_mm TYPE ty_s_mm.

    "! One material of the initial data, with its plant data in plant 1000 and 2000
    "! @parameter iv_sernp | the serial number profile - initial: no serial numbers
    CLASS-METHODS mm_material_add
      IMPORTING
        iv_matnr TYPE clike
        iv_mtart TYPE clike DEFAULT 'HAWA'
        iv_meins TYPE clike
        iv_xchpf TYPE abap_bool DEFAULT abap_false
        iv_sernp TYPE clike OPTIONAL
      CHANGING
        cs_mm    TYPE ty_s_mm.

    "! The master data of the materials of inventory management: material
    "! group, weights, dimensions, who created them, and the MRP of the plants
    CLASS-METHODS mm_initial_master
      CHANGING
        cs_mm TYPE ty_s_mm.

    "! The physical inventory documents of the count: added to the initial documents
    CLASS-METHODS mm_inv_initial_count
      CHANGING
        cs_mm_inv TYPE ty_s_mm_inv.

    CLASS-DATA ms_sd        TYPE ty_s_sd.
    CLASS-DATA mv_sd_loaded TYPE abap_bool.

    TYPES ty_pur_quan TYPE p LENGTH 13 DECIMALS 3.
    TYPES ty_pur_price TYPE p LENGTH 13 DECIMALS 2.

    CLASS-DATA ms_mm_pur        TYPE ty_s_mm_pur.
    CLASS-DATA mv_mm_pur_loaded TYPE abap_bool.

    CLASS-DATA ms_mm_md        TYPE ty_s_mm_md.
    CLASS-DATA mv_mm_md_loaded TYPE abap_bool.

    "! The initial material master data: the bills of material of the two pumps and the
    "! classification of pumps, valves and operating supplies
    CLASS-METHODS mm_md_initial
      RETURNING
        VALUE(result) TYPE ty_s_mm_md.

    "! The scheduling agreements of the initial purchasing data: valves and pipes, bolts -
    "! with schedule lines from two weeks ago to five weeks ahead
    CLASS-METHODS mm_pur_initial_sa
      CHANGING
        cs_mm_pur TYPE ty_s_mm_pur.

    "! The initial purchasing data: eleven purchase orders of seven vendors in the last two
    "! months - received and invoiced, partly received, with a price and a quantity
    "! difference in the invoice, open - and the requisitions behind them, with eight
    "! more that wait for their release or their order
    CLASS-METHODS mm_pur_initial
      RETURNING
        VALUE(result) TYPE ty_s_mm_pur.

    "! The header of a purchase order of the initial data
    "! @parameter iv_days | ordered that many days ago
    CLASS-METHODS mm_pur_po_add
      IMPORTING
        iv_ebeln  TYPE clike
        iv_lifnr  TYPE clike
        iv_days   TYPE i
      CHANGING
        cs_mm_pur TYPE ty_s_mm_pur.

    "! An item of a purchase order of the initial data: its schedule line, its goods
    "! receipt and its invoice, and the requisition it was ordered from
    "! @parameter iv_received  | the quantity received - 0: no goods receipt
    "! @parameter iv_invoiced  | the quantity invoiced - 0: no invoice
    "! @parameter iv_inv_price | the price per unit the vendor invoiced - initial: the net price
    "! @parameter iv_banfn     | the requisition the item comes from - initial: none
    CLASS-METHODS mm_pur_item_add
      IMPORTING
        iv_ebeln     TYPE clike
        iv_ebelp     TYPE clike
        iv_matnr     TYPE clike
        iv_txz01     TYPE clike
        iv_menge     TYPE ty_pur_quan
        iv_meins     TYPE clike
        iv_netpr     TYPE ty_pur_price
        iv_received  TYPE ty_pur_quan OPTIONAL
        iv_invoiced  TYPE ty_pur_quan OPTIONAL
        iv_inv_price TYPE ty_pur_price OPTIONAL
        iv_banfn     TYPE clike OPTIONAL
      CHANGING
        cs_mm_pur    TYPE ty_s_mm_pur.

    "! A requisition item of the initial data that is not ordered yet
    "! @parameter iv_released | abap_true: released, else it waits for its release
    CLASS-METHODS mm_pur_preq_add
      IMPORTING
        iv_banfn    TYPE clike
        iv_bnfpo    TYPE clike
        iv_matnr    TYPE clike
        iv_txz01    TYPE clike
        iv_menge    TYPE ty_pur_quan
        iv_meins    TYPE clike
        iv_preis    TYPE ty_pur_price
        iv_days     TYPE i
        iv_released TYPE abap_bool DEFAULT abap_false
        iv_flief    TYPE clike OPTIONAL
        iv_afnam    TYPE clike DEFAULT 'WORKSHOP'
      CHANGING
        cs_mm_pur   TYPE ty_s_mm_pur.

    "! The initial sales and distribution data: customers, five sales orders and twelve
    "! outbound deliveries of plant 1000 in every state of their processing
    CLASS-METHODS sd_initial
      RETURNING
        VALUE(result) TYPE ty_s_sd.

    "! The customers, the forwarding agents, their addresses and the weights of the materials
    CLASS-METHODS sd_initial_partners
      CHANGING
        cs_sd TYPE ty_s_sd.

    "! The sales orders
    CLASS-METHODS sd_initial_orders
      CHANGING
        cs_sd TYPE ty_s_sd.

    "! The outbound deliveries of the sales orders, with their flow, handling units and serial numbers
    CLASS-METHODS sd_initial_deliveries
      CHANGING
        cs_sd TYPE ty_s_sd.

    "! The outbound deliveries without an order a parcel service takes
    CLASS-METHODS sd_initial_parcels
      CHANGING
        cs_sd TYPE ty_s_sd.

    "! The shipments of the deliveries, the texts they show, their output messages and the
    "! output devices
    CLASS-METHODS sd_initial_shipments
      CHANGING
        cs_sd TYPE ty_s_sd.

    "! One shipment of the initial data with one stage, from shipping point 1000 to the
    "! ship-to party of its first delivery
    "! @parameter iv_days   | its loading is planned that many days from today - negative: ago
    "! @parameter iv_status | the statuses set, in their order: 1 planned, 2 checked in, 3 loading
    "!                        started, 4 loading ended, 5 completed, 6 shipment started, 7 ended
    "! @parameter it_vbeln  | its deliveries
    CLASS-METHODS sd_ship_add
      IMPORTING
        iv_tknum  TYPE clike
        iv_tdlnr  TYPE clike
        iv_days   TYPE i
        iv_status TYPE i
        iv_signi  TYPE clike OPTIONAL
        it_vbeln  TYPE string_table
      CHANGING
        cs_sd     TYPE ty_s_sd.

    "! One outbound delivery of the initial data, with its sold-to and ship-to party
    "! @parameter iv_days  | its planned goods issue is that many days from today - negative: ago
    "! @parameter iv_wbstk | its goods issue status: A not posted, C posted
    CLASS-METHODS sd_dlv_add
      IMPORTING
        iv_vbeln TYPE clike
        iv_lfart TYPE clike DEFAULT 'LF'
        iv_vstel TYPE clike DEFAULT '1000'
        iv_kunag TYPE clike
        iv_kunnr TYPE clike
        iv_days  TYPE i
        iv_wbstk TYPE clike DEFAULT 'A'
        iv_btgew TYPE zabaputil_if_bus_sd_dlv=>ty_s_likp-btgew OPTIONAL
        iv_ntgew TYPE zabaputil_if_bus_sd_dlv=>ty_s_likp-ntgew OPTIONAL
        iv_bolnr TYPE clike OPTIONAL
      CHANGING
        cs_sd    TYPE ty_s_sd.

    "! One item of an outbound delivery of the initial data, with its picking and the
    "! order item it delivers
    "! @parameter iv_picked | the quantity picked - 0: not picked
    "! @parameter iv_serail | the serial number profile - given: the item needs serial numbers
    CLASS-METHODS sd_dlv_item_add
      IMPORTING
        iv_vbeln  TYPE clike
        iv_posnr  TYPE zabaputil_if_bus_sd_dlv=>ty_s_lips-posnr
        iv_matnr  TYPE clike
        iv_arktx  TYPE clike
        iv_lfimg  TYPE zabaputil_if_bus_sd_dlv=>ty_s_lips-lfimg
        iv_vrkme  TYPE clike DEFAULT 'PC'
        iv_picked TYPE zabaputil_if_bus_sd_dlv=>ty_s_lips-lfimg DEFAULT 0
        iv_charg  TYPE clike OPTIONAL
        iv_lgort  TYPE clike DEFAULT '0001'
        iv_serail TYPE clike OPTIONAL
        iv_vgbel  TYPE clike OPTIONAL
        iv_vgpos  TYPE zabaputil_if_bus_sd_dlv=>ty_s_lips-vgpos OPTIONAL
      CHANGING
        cs_sd     TYPE ty_s_sd.

    "! One row of the document flow of the initial data that follows a delivery
    "! @parameter iv_days | created that many days from today - negative: ago
    CLASS-METHODS sd_flow_add
      IMPORTING
        iv_vbelv   TYPE clike
        iv_vbeln   TYPE clike
        iv_vbtyp_n TYPE clike
        iv_days    TYPE i
      CHANGING
        cs_sd      TYPE ty_s_sd.

    "! One handling unit of a delivery of the initial data, its tare that of its packaging material
    "! @parameter iv_gewei | the unit it is weighed in
    CLASS-METHODS sd_hu_add
      IMPORTING
        iv_vbeln TYPE clike
        iv_exidv TYPE clike
        iv_vhilm TYPE clike
        iv_gewei TYPE clike DEFAULT 'KG'
      CHANGING
        cs_sd    TYPE ty_s_sd.

    "! A quantity of a delivery item packed into a handling unit of the initial data
    CLASS-METHODS sd_hu_item_add
      IMPORTING
        iv_exidv TYPE clike
        iv_posnr TYPE zabaputil_if_bus_sd_dlv=>ty_s_lips-posnr
        iv_vemng TYPE zabaputil_if_bus_sd_hu=>ty_s_vepo-vemng
      CHANGING
        cs_sd    TYPE ty_s_sd.


    CLASS-DATA ms_pm        TYPE ty_s_pm.
    CLASS-DATA mv_pm_loaded TYPE abap_bool.

    "! The initial plant maintenance of plant 1000
    CLASS-METHODS pm_initial
      RETURNING
        VALUE(result) TYPE ty_s_pm.

    "! The measuring points of the initial plant maintenance and their weekly readings
    CLASS-METHODS pm_initial_measure
      CHANGING
        cs_pm TYPE ty_s_pm.

    "! The maintenance notifications of the initial plant maintenance
    CLASS-METHODS pm_initial_notif
      CHANGING
        cs_pm TYPE ty_s_pm.

    "! The maintenance orders of the initial plant maintenance
    CLASS-METHODS pm_initial_order
      CHANGING
        cs_pm TYPE ty_s_pm.

    "! The catalogs of plant maintenance in the catalog codes the quality
    "! notifications read: damages (C), object parts (B) and tasks (2)
    CLASS-METHODS pm_initial_catalog
      CHANGING
        cs_qm TYPE ty_s_qm.

    CLASS-DATA ms_qm        TYPE ty_s_qm.
    CLASS-DATA mv_qm_loaded TYPE abap_bool.

    "! The initial quality data: twelve production lots of a shaft over three months -
    "! nine decided, one drifting, one half measured, one new -, two goods receipt lots,
    "! twelve notifications in every status and the catalogs
    CLASS-METHODS qm_initial
      RETURNING
        VALUE(result) TYPE ty_s_qm.

    "! The catalogs: usage decisions (3), defect types (9), defect locations (E)
    CLASS-METHODS qm_initial_catalog
      CHANGING
        cs_qm TYPE ty_s_qm.

    "! An inspection lot of the initial data with its characteristics and, for the first
    "! iv_measured samples, its single results: the nominal value plus iv_drift and a
    "! scatter, in sixths of the tolerance
    CLASS-METHODS qm_lot_add
      IMPORTING
        is_qals     TYPE zabaputil_if_bus_qm_lot=>ty_s_qals
        it_qamv     TYPE zabaputil_if_bus_qm_lot=>ty_t_qamv
        iv_drift    TYPE decfloat34
        iv_measured TYPE i
        iv_ud_code  TYPE clike OPTIONAL
      CHANGING
        cs_qm       TYPE ty_s_qm.

    "! A quality notification of the initial data with its defects (code and location,
    "! comma separated: F002/O001,F001/O002)
    CLASS-METHODS qm_notif_add
      IMPORTING
        is_qmel    TYPE zabaputil_if_bus_qm_notif=>ty_s_qmel
        iv_stat    TYPE clike
        iv_defects TYPE string
      CHANGING
        cs_qm      TYPE ty_s_qm.

    CLASS-DATA ms_co        TYPE ty_s_co.
    CLASS-DATA mv_co_loaded TYPE abap_bool.

    "! The initial controlling data: seven cost centers with plan and actual of 2026, four
    "! activity types, six internal orders - created, released, completed, closed
    CLASS-METHODS co_initial
      RETURNING
        VALUE(result) TYPE ty_s_co.

    "! The plan and actual of the initial cost centers, primary and secondary
    CLASS-METHODS co_initial_totals
      CHANGING
        cs_co TYPE ty_s_co.

    "! The initial internal orders with their budget and line items
    CLASS-METHODS co_initial_orders
      CHANGING
        cs_co TYPE ty_s_co.

    "! Line items of actual costs of an initial order: on the 10th and the 25th of every month
    "! from iv_from to iv_to, together iv_total, the cost elements in turn
    CLASS-METHODS co_order_costs_add
      IMPORTING
        iv_aufnr TYPE clike
        iv_from  TYPE d
        iv_to    TYPE d
        iv_total TYPE zabaputil_if_bus_co_cctr=>ty_amount
        it_kstar TYPE string_table
      CHANGING
        cs_co    TYPE ty_s_co.


    CLASS-DATA ms_wm        TYPE ty_s_wm.
    CLASS-DATA mv_wm_loaded TYPE abap_bool.
    CLASS-DATA ms_ca        TYPE ty_s_ca.
    CLASS-DATA mv_ca_loaded TYPE abap_bool.

    TYPES:
      "! A table an application registered: its key and initial rows, in the type of its rows
      BEGIN OF ty_s_table_sample,
        name   TYPE string,
        t_key  TYPE string_table,
        rows   TYPE REF TO data,
        " makes the rows on the first read, when rows is not bound
        sample TYPE REF TO zabaputil_if_bus_ca_table_smp,
      END OF ty_s_table_sample.
    TYPES ty_t_table_sample TYPE STANDARD TABLE OF ty_s_table_sample WITH EMPTY KEY.
    TYPES:
      "! A table as it is now, after a posting: its rows as XML - all tables in one entry, so
      "! that reset( ) drops them at once
      BEGIN OF ty_s_table,
        name TYPE string,
        xml  TYPE string,
      END OF ty_s_table.
    TYPES ty_t_table TYPE STANDARD TABLE OF ty_s_table WITH EMPTY KEY.

    CLASS-DATA mt_table_sample  TYPE ty_t_table_sample.
    CLASS-DATA mt_table         TYPE ty_t_table.
    CLASS-DATA mv_table_loaded  TYPE abap_bool.

    "! The rows of a registered table as they are now, in the type it was registered with
    "! @parameter result | unbound: the table is not registered
    CLASS-METHODS table_rows
      IMPORTING
        iv_table      TYPE clike
      RETURNING
        VALUE(result) TYPE REF TO data.

    "! Takes the rows of a registered table, in its registered type
    CLASS-METHODS table_rows_set
      IMPORTING
        iv_table  TYPE clike
        ir_rows   TYPE REF TO data
        iv_commit TYPE abap_bool.

    "! abap_true when the key fields of two rows are equal
    CLASS-METHODS table_key_equal
      IMPORTING
        it_key        TYPE string_table
        is_row        TYPE any
        is_other      TYPE any
      RETURNING
        VALUE(result) TYPE abap_bool.

    "! The initial LE-WM sample warehouse: the bins of the high rack, the shelves and the
    "! production supply, the stock of 1000 / 0001 on them, four storage units, three open
    "! transfer orders, one confirmed, and two open transfer requirements
    CLASS-METHODS wm_initial
      RETURNING
        VALUE(result) TYPE ty_s_wm.

    "! A bin of the initial LE-WM data
    CLASS-METHODS wm_bin_add
      IMPORTING
        iv_lgtyp TYPE clike
        iv_lgpla TYPE clike
        iv_lgber TYPE clike DEFAULT '001'
        iv_maxle TYPE i DEFAULT 0
      CHANGING
        cs_wm    TYPE ty_s_wm.

    "! A quant of the initial LE-WM data, with its storage unit when one is given
    "! @parameter iv_days | put away that many days ago
    CLASS-METHODS wm_quant_add
      IMPORTING
        iv_lgtyp TYPE clike
        iv_lgpla TYPE clike
        iv_matnr TYPE clike
        iv_charg TYPE clike OPTIONAL
        iv_bestq TYPE clike OPTIONAL
        iv_menge TYPE zabaputil_if_bus_wm_stock=>ty_s_lqua-gesme
        iv_meins TYPE clike
        iv_lenum TYPE clike OPTIONAL
        iv_days  TYPE i
      CHANGING
        cs_wm    TYPE ty_s_wm.

    "! An item of a transfer order of the initial LE-WM data - an open one reserves its
    "! quantity on the source quant
    CLASS-METHODS wm_to_item_add
      IMPORTING
        is_ltap TYPE zabaputil_if_bus_wm_to=>ty_s_ltap
      CHANGING
        cs_wm   TYPE ty_s_wm.

ENDCLASS.


CLASS zabaputil_cl_bus_mock IMPLEMENTATION.

  METHOD shift_stock.
    " Only unrestricted own stock in the W100 picking location is available.
    IF mv_mm_loaded = abap_false.
      DATA(initial_mm) = mm_get( ).
    ENDIF.
    LOOP AT ms_mm-t_stock ASSIGNING FIELD-SYMBOL(<stock>)
        WHERE matnr = 'P-100' AND werks = '1000' AND lgort = '0001' AND sobkz IS INITIAL.
      IF quantity IS SUPPLIED AND quantity >= 0 AND quantity <> <stock>-labst.
        <stock>-labst = quantity.
        mm_set( is_mm = ms_mm iv_commit = abap_true ).
      ENDIF.
      result = <stock>-labst.
      RETURN.
    ENDLOOP.
  ENDMETHOD.

  METHOD select_shift.
    active-serial = nmax( val1 = 17 val2 = number ).
    active-sales = |{ 10004700 + active-serial WIDTH = 10 ALIGN = RIGHT PAD = `0` }|.
    active-delivery = |{ 80012100 + active-serial WIDTH = 10 ALIGN = RIGHT PAD = `0` }|.
    active-production = |{ 1000100 + active-serial WIDTH = 12 ALIGN = RIGHT PAD = `0` }|.
    active-object = |OR{ 1000100 + active-serial WIDTH = 12 ALIGN = RIGHT PAD = `0` }|.
    active-routing = |{ 100 + active-serial WIDTH = 10 ALIGN = RIGHT PAD = `0` }|.
    active-reservation = |{ 1000 + active-serial WIDTH = 10 ALIGN = RIGHT PAD = `0` }|.
    active-confirmation = |{ 4800 + active-serial WIDTH = 10 ALIGN = RIGHT PAD = `0` }|.
    active-lot = |04{ 100 + active-serial WIDTH = 10 ALIGN = RIGHT PAD = `0` }|.
  ENDMETHOD.

  METHOD shift_order.
    DATA(buyer) = CONV string( sold_to ).
    DATA(today) = zabaputil_cl_util_util_context=>time_get_utc_now( )-date.
    DATA(price) = motor * 120 + COND i( WHEN steel = abap_true THEN 596 ELSE 346 ).
    DATA(sd) = sd_get( ).
    INSERT VALUE #( BASE sd-t_vbak[ vbeln = '0010004711' ] vbeln = active-sales audat = today erdat = today
                    kunnr = buyer bstnk = po_ref gbstk = 'B' netwr = quantity * price ) INTO TABLE sd-t_vbak.
    INSERT VALUE #( BASE sd-t_vbap[ vbeln = '0010004711' posnr = 10 ] vbeln = active-sales
                    arktx = |W100 pump { motor } kW| kwmeng = quantity netwr = quantity * price ) INTO TABLE sd-t_vbap.
    sd_dlv_add( EXPORTING iv_vbeln = active-delivery iv_kunag = buyer iv_kunnr = buyer iv_days = lead_days
                CHANGING cs_sd = sd ).
    sd_dlv_item_add( EXPORTING iv_vbeln = active-delivery iv_posnr = 10 iv_matnr = 'P-100' iv_arktx = 'W100 pump'
                              iv_lfimg = CONV #( quantity ) iv_vgbel = active-sales iv_vgpos = 10 CHANGING cs_sd = sd ).
    sd_set( is_sd = sd iv_commit = abap_true ).

    DATA(pp) = pp_get( ).
    INSERT VALUE #( BASE pp-t_aufk[ aufnr = '000001000101' ] aufnr = active-production
                    objnr = active-object erdat = today idat1 = today ) INTO TABLE pp-t_aufk.
    INSERT VALUE #( BASE pp-t_afko[ aufnr = '000001000101' ] aufnr = active-production gstrp = today gltrp = today + 1
                    gamng = quantity aufpl = active-routing rsnum = active-reservation ) INTO TABLE pp-t_afko.
    INSERT VALUE #( BASE pp-t_afpo[ aufnr = '000001000101' ] aufnr = active-production psmng = quantity
                    wemng = 0 dgltp = today + 1 ) INTO TABLE pp-t_afpo.
    INSERT VALUE #( BASE pp-t_afvc[ aufpl = '0000000101' vornr = '0020' ] aufpl = active-routing
                    aplzl = '00000001' vornr = '0010' rueck = active-confirmation ) INTO TABLE pp-t_afvc.
    INSERT VALUE #( objnr = active-object stat = 'I0002' txt04 = 'REL' ) INTO TABLE pp-t_status.
    pp_set( is_pp = pp iv_commit = abap_true ).
    shift_inspect( decision = `` quantity = quantity ).
  ENDMETHOD.

  METHOD shift_service.
    DATA(pm) = pm_get( ).
    DATA(today) = zabaputil_cl_util_util_context=>time_get_utc_now( )-date.
    READ TABLE pm-t_qmel ASSIGNING FIELD-SYMBOL(<message>) WITH KEY qmnum = '000010009117'.
    IF sy-subrc <> 0 AND stopped = abap_true.
      INSERT VALUE #( qmnum = '000010009117' qmart = 'M2' qmtxt = 'W100 pump vibration / line stopped'
                      artpr = 'PM' priok = '1' ernam = 'W100' erdat = today qmdat = today strmn = today ltrmn = today + 1
                      objnr = 'QM000010009117' mawerk = '1000' rbnr = 'PM-PUMP' arbplwerk = '1000' ) INTO TABLE pm-t_qmel.
      INSERT VALUE #( qmnum = '000010009117' equnr = '000000000010000101' tplnr = '1000-CW-PU1' msaus = 'X' )
          INTO TABLE pm-t_qmih.
    ELSEIF sy-subrc = 0.
      <message>-qmdab = COND #( WHEN stopped = abap_false THEN today ).
    ELSE.
      RETURN.
    ENDIF.
    pm_set( is_pm = pm iv_commit = abap_true ).
  ENDMETHOD.

  METHOD parcel_alert.
    DATA(qm) = qm_get( ).
    DATA(today) = zabaputil_cl_util_util_context=>time_get_utc_now( )-date.
    DATA(number) = |0003{ active-serial WIDTH = 8 ALIGN = RIGHT PAD = `0` }|.
    IF NOT line_exists( qm-t_qmel[ qmnum = number ] ).
      qm_notif_add( EXPORTING is_qmel    = VALUE #( qmnum = number qmart = 'Q3' qmtxt = 'Parcel damage marker detected'
                                                     priok = '2' erdat = today qmdat = today ltrmn = today + 1
                                                     matnr = 'P-100' prueflos = active-lot rkmng = damaged mgein = 'PC' )
                               iv_stat    = 'NOPR'
                               iv_defects = `F006/O004`
                    CHANGING  cs_qm      = qm ).
      qm_set( is_qm = qm iv_commit = abap_true ).
    ENDIF.
  ENDMETHOD.

  METHOD shift_inspect.
    DATA(qm) = qm_get( ).
    DATA(today) = zabaputil_cl_util_util_context=>time_get_utc_now( )-date.
    DATA(lot) = active-lot.
    DELETE qm-t_qals WHERE prueflos = lot.
    DELETE qm-t_qase WHERE prueflos = lot.
    DELETE qm-t_qamv WHERE prueflos = lot.
    DELETE qm-t_qave WHERE prueflos = lot.
    qm_lot_add( EXPORTING is_qals = VALUE #( prueflos = lot werk = '1000' art = '04' herkunft = '04'
                      objnr = |QL{ lot }| enstehdat = today ersteller = 'W100' ersteldat = today pastrterm = today
                      paendterm = today + 1 plnty = 'Q' aufnr = active-production matnr = 'P-100' lagortchrg = '0001'
                      ktextlos = 'W100 visual inspection' ktextmat = 'Pump P-100' losmenge = quantity
                      mengeneinh = 'PC' gesstichpr = 1 einhprobe = 'PC' insmk = 'X' )
                 it_qamv = VALUE #( ( vorglfnr = '00000001' merknr = '0010' verwmerkm = 'VISUAL'
                                      kurztext = 'Surface defects' sollstpumf = 1 sollwert = 0 toleranzob = 0 toleranzun = 0 ) )
                 iv_measured = 0 iv_drift = 0 CHANGING cs_qm = qm ).
    IF decision IS NOT INITIAL.
      DATA(held) = xsdbool( decision = `HOLD` ).
      INSERT VALUE #( prueflos = lot kzart = 'L' zaehler = '000001' vkatart = '3' vwerks = '1000'
                      vauswahlmg = 'QM-UD' vcodegrp = 'QM-UD' vcode = COND #( WHEN held = abap_true THEN 'R1' ELSE 'A1' )
                      vbewertung = COND #( WHEN held = abap_true THEN 'R' ELSE 'A' ) vname = 'W100' vdatum = today ) INTO TABLE qm-t_qave.
      LOOP AT qm-t_qals ASSIGNING FIELD-SYMBOL(<lot>) WHERE prueflos = lot.
        <lot>-stat35 = abap_true.
        <lot>-insmk = held.
        <lot>-lmenge01 = COND #( WHEN held = abap_false THEN quantity ).
      ENDLOOP.
    ENDIF.
    qm_set( is_qm = qm iv_commit = abap_true ).
  ENDMETHOD.

  METHOD shift_delivery.
    DATA(sd) = sd_get( ).
    READ TABLE sd-t_likp ASSIGNING FIELD-SYMBOL(<delivery>) WITH KEY vbeln = active-delivery.
    IF sy-subrc <> 0.
      RETURN.
    ENDIF.
    DATA(today) = zabaputil_cl_util_util_context=>time_get_utc_now( )-date.
    IF picked > 0.
      INSERT VALUE #( vbelv = active-delivery posnv = 10 vbeln = active-delivery posnn = 10 vbtyp_n = 'Q' vbtyp_v = 'J'
                      rfmng = picked meins = 'PC' matnr = 'P-100' erdat = today ) INTO TABLE sd-t_vbfa.
    ENDIF.
    IF issued = abap_true AND <delivery>-wbstk <> 'C'.
      <delivery>-wbstk = 'C'.
      <delivery>-wadat_ist = today.
      sd-last_mblnr = sd-last_mblnr + 1.
      sd_flow_add( EXPORTING iv_vbelv = active-delivery iv_vbeln = sd-last_mblnr iv_vbtyp_n = 'R' iv_days = 0 CHANGING cs_sd = sd ).
      LOOP AT sd-t_vbak ASSIGNING FIELD-SYMBOL(<order>) WHERE vbeln = active-sales.
        <order>-gbstk = 'C'.
      ENDLOOP.
    ENDIF.
    sd_set( is_sd = sd iv_commit = abap_true ).
  ENDMETHOD.

  METHOD shift_output.
    DATA(pp) = pp_get( ).
    LOOP AT pp-t_afpo ASSIGNING FIELD-SYMBOL(<item>) WHERE aufnr = active-production.
      <item>-wemng = <item>-wemng + quantity.
      <item>-elikz = xsdbool( <item>-wemng >= <item>-psmng ).
      pp_status_set( EXPORTING iv_objnr = active-object iv_stat = 'I0009' iv_txt04 = 'CNF'
                               iv_inactive = xsdbool( <item>-elikz = abap_false ) CHANGING cs_pp = pp ).
      pp_status_set( EXPORTING iv_objnr = active-object iv_stat = 'I0010' iv_txt04 = 'PCNF'
                               iv_inactive = <item>-elikz CHANGING cs_pp = pp ).
      DATA(today) = zabaputil_cl_util_util_context=>time_get_utc_now( )-date.
      INSERT VALUE #( rueck = active-confirmation rmzhl = lines( pp-t_afru ) + 1 aufnr = active-production
                      aufpl = active-routing vornr = '0010' arbid = '10000002' lmnga = quantity aueru = <item>-elikz
                      werks = '1000' meinh = 'PC' gmein = 'PC' budat = today ersda = today ernam = 'W100' ) INTO TABLE pp-t_afru.
      pp_set( is_pp = pp iv_commit = abap_true ).
      RETURN.
    ENDLOOP.
  ENDMETHOD.

  METHOD shift_cost.
    DATA(co) = co_get( ).
    DATA(today) = zabaputil_cl_util_util_context=>time_get_utc_now( )-date.
    co-belnr = co-belnr + 1.
    INSERT VALUE #( kokrs = c_co_kokrs belnr = |{ co-belnr WIDTH = 10 ALIGN = RIGHT PAD = `0` }|
                    buzei = '001' objnr = 'OR000000400102' gjahr = today(4) perio = today+4(2) budat = today
                    wrttp = '04' versn = '000' kstar = '0000417000' wkgbtr = cost twaer = 'EUR'
                    sgtxt = |W100-{ active-serial } warehouse operations| ) INTO TABLE co-t_coep.
    co_set( is_co = co iv_commit = abap_true ).
  ENDMETHOD.

  METHOD ensure_ewm.

    IF mv_ewm_loaded = abap_false.
      TRY.
          zabaputil_cl_util_util_db=>load_by_handle(
            EXPORTING uname   = zabaputil_cl_util_util_context=>context_get_user_tech( )
                      handle  = c_handle
                      handle2 = `EWM`
            IMPORTING result  = ms_ewm ).
        CATCH cx_root.
          " nothing stored, or no table: the initial data
          ms_ewm = ewm_initial( ).
      ENDTRY.
      mv_ewm_loaded = abap_true.
    ENDIF.
  ENDMETHOD.

  METHOD ewm_get.

    ensure_ewm( ).
    result = ms_ewm.

  ENDMETHOD.

  METHOD ewm_set.

    warehouse_pristine = abap_false.

    ms_ewm = is_ewm.
    mv_ewm_loaded = abap_true.
    IF iv_commit = abap_true.
      TRY.
          zabaputil_cl_util_util_db=>save( uname   = zabaputil_cl_util_util_context=>context_get_user_tech( )
                                           handle  = c_handle
                                           handle2 = `EWM`
                                           data    = ms_ewm ).
        CATCH cx_root.
          " no table: the data stay in memory
          RETURN.
      ENDTRY.
    ENDIF.

  ENDMETHOD.

  METHOD reset.

    CLEAR: active, shift_hold, shift_closed.
    warehouse_pristine = abap_true.

    CLEAR: ms_ewm, mv_ewm_loaded.
    CLEAR: ms_mm_inv, mv_mm_inv_loaded.
    CLEAR: ms_pp, mv_pp_loaded.
    CLEAR: ms_mm, mv_mm_loaded.
    CLEAR: ms_sd, mv_sd_loaded.
    CLEAR: ms_co, mv_co_loaded.
    CLEAR: ms_qm, mv_qm_loaded.
    CLEAR: ms_pm, mv_pm_loaded.
    CLEAR: ms_mm_pur, mv_mm_pur_loaded.
    CLEAR: ms_mm_md, mv_mm_md_loaded.
    CLEAR: ms_wm, mv_wm_loaded.
    CLEAR: ms_ca, mv_ca_loaded.
    CLEAR: mt_table, mv_table_loaded.
    TRY.
        " one row per area, under its name
        zabaputil_cl_util_util_db=>delete_by_handle( uname   = zabaputil_cl_util_util_context=>context_get_user_tech( )
                                                     handle  = c_handle
                                                     handle2 = `EWM` ).
        zabaputil_cl_util_util_db=>delete_by_handle( uname   = zabaputil_cl_util_util_context=>context_get_user_tech( )
                                                     handle  = c_handle
                                                     handle2 = `MM_INV` ).
        zabaputil_cl_util_util_db=>delete_by_handle( uname   = zabaputil_cl_util_util_context=>context_get_user_tech( )
                                                     handle  = c_handle
                                                     handle2 = `PP` ).
        zabaputil_cl_util_util_db=>delete_by_handle( uname   = zabaputil_cl_util_util_context=>context_get_user_tech( )
                                                     handle  = c_handle
                                                     handle2 = `MM` ).
        zabaputil_cl_util_util_db=>delete_by_handle( uname   = zabaputil_cl_util_util_context=>context_get_user_tech( )
                                                     handle  = c_handle
                                                     handle2 = `CO` ).
        zabaputil_cl_util_util_db=>delete_by_handle( uname   = zabaputil_cl_util_util_context=>context_get_user_tech( )
                                                     handle  = c_handle
                                                     handle2 = `SD` ).
        zabaputil_cl_util_util_db=>delete_by_handle( uname   = zabaputil_cl_util_util_context=>context_get_user_tech( )
                                                     handle  = c_handle
                                                     handle2 = `PM` ).
        zabaputil_cl_util_util_db=>delete_by_handle( uname   = zabaputil_cl_util_util_context=>context_get_user_tech( )
                                                     handle  = c_handle
                                                     handle2 = `MM_PUR` ).
        zabaputil_cl_util_util_db=>delete_by_handle( uname   = zabaputil_cl_util_util_context=>context_get_user_tech( )
                                                     handle  = c_handle
                                                     handle2 = `MM_MD` ).
        zabaputil_cl_util_util_db=>delete_by_handle( uname   = zabaputil_cl_util_util_context=>context_get_user_tech( )
                                                     handle  = c_handle
                                                     handle2 = `QM` ).
        zabaputil_cl_util_util_db=>delete_by_handle( uname   = zabaputil_cl_util_util_context=>context_get_user_tech( )
                                                     handle  = c_handle
                                                     handle2 = `WM` ).
        zabaputil_cl_util_util_db=>delete_by_handle( uname   = zabaputil_cl_util_util_context=>context_get_user_tech( )
                                                     handle  = c_handle
                                                     handle2 = `CA` ).
        zabaputil_cl_util_util_db=>delete_by_handle( uname   = zabaputil_cl_util_util_context=>context_get_user_tech( )
                                                     handle  = c_handle
                                                     handle2 = `TABLE` ).
      CATCH cx_root.
        RETURN.
    ENDTRY.

  ENDMETHOD.

  METHOD weight_convert.

    DATA lv_from TYPE decfloat34.
    DATA lv_to   TYPE decfloat34.

    CLEAR: ev_weight, ev_known.

    DATA(lt_factor) = VALUE string_table( ( `KG 1` ) ( `G 0.001` ) ( `MG 0.000001` ) ( `TO 1000` ) ( `T 1000` )
                                          ( `LB 0.45359237` ) ).
    LOOP AT lt_factor INTO DATA(lv_factor).
      SPLIT lv_factor AT ` ` INTO DATA(lv_unit) DATA(lv_value).
      IF lv_unit = to_upper( condense( iv_from ) ).
        lv_from = lv_value.
      ENDIF.
      IF lv_unit = to_upper( condense( iv_to ) ).
        lv_to = lv_value.
      ENDIF.
    ENDLOOP.
    IF lv_from = 0 OR lv_to = 0.
      RETURN.
    ENDIF.
    ev_weight = iv_weight * lv_from / lv_to.
    ev_known  = abap_true.

  ENDMETHOD.

  METHOD plain.

    result = to_upper( condense( |{ iv_value }| ) ).
    SHIFT result LEFT DELETING LEADING `0`.

  ENDMETHOD.

  METHOD range_match.

    DATA lv_type        TYPE c LENGTH 1.
    DATA lv_numeric     TYPE abap_bool.
    DATA lv_value       TYPE string.
    DATA lv_low         TYPE string.
    DATA lv_high        TYPE string.
    DATA lv_option      TYPE string.
    DATA lv_num         TYPE decfloat34.
    DATA lv_num_low     TYPE decfloat34.
    DATA lv_num_high    TYPE decfloat34.
    DATA lv_match       TYPE abap_bool.
    DATA lv_has_include TYPE abap_bool.
    DATA lv_included    TYPE abap_bool.
    FIELD-SYMBOLS <ls_row>    TYPE any.
    FIELD-SYMBOLS <lv_sign>   TYPE any.
    FIELD-SYMBOLS <lv_option> TYPE any.
    FIELD-SYMBOLS <lv_low>    TYPE any.
    FIELD-SYMBOLS <lv_high>   TYPE any.

    result = abap_true.
    IF it_range IS INITIAL.
      RETURN.
    ENDIF.

    lv_type = cl_abap_typedescr=>describe_by_data( iv_value )->type_kind.
    " a numeric text (a task number) counts as a number: its leading zeros say nothing
    lv_numeric = xsdbool( lv_type CA 'PIFbs8aeN' ).
    lv_value   = to_upper( condense( |{ iv_value }| ) ).
    IF lv_numeric = abap_true.
      lv_num = iv_value.
    ENDIF.

    LOOP AT it_range ASSIGNING <ls_row>.
      ASSIGN COMPONENT 'SIGN' OF STRUCTURE <ls_row> TO <lv_sign>.
      IF sy-subrc <> 0.
        CONTINUE.
      ENDIF.
      ASSIGN COMPONENT 'OPTION' OF STRUCTURE <ls_row> TO <lv_option>.
      IF sy-subrc <> 0.
        CONTINUE.
      ENDIF.
      ASSIGN COMPONENT 'LOW' OF STRUCTURE <ls_row> TO <lv_low>.
      IF sy-subrc <> 0.
        CONTINUE.
      ENDIF.
      lv_option = to_upper( condense( |{ <lv_option> }| ) ).
      lv_low    = to_upper( condense( |{ <lv_low> }| ) ).
      CLEAR lv_high.
      ASSIGN COMPONENT 'HIGH' OF STRUCTURE <ls_row> TO <lv_high>.
      IF sy-subrc = 0.
        lv_high = to_upper( condense( |{ <lv_high> }| ) ).
      ENDIF.

      lv_match = abap_false.
      IF lv_numeric = abap_true AND lv_option <> `CP` AND lv_option <> `NP`.
        TRY.
            lv_num_low  = lv_low.
            lv_num_high = lv_high.
            CASE lv_option.
              WHEN `EQ` OR ``.
                lv_match = xsdbool( lv_num = lv_num_low ).
              WHEN `NE`.
                lv_match = xsdbool( lv_num <> lv_num_low ).
              WHEN `GT`.
                lv_match = xsdbool( lv_num > lv_num_low ).
              WHEN `GE`.
                lv_match = xsdbool( lv_num >= lv_num_low ).
              WHEN `LT`.
                lv_match = xsdbool( lv_num < lv_num_low ).
              WHEN `LE`.
                lv_match = xsdbool( lv_num <= lv_num_low ).
              WHEN `BT`.
                lv_match = xsdbool( lv_num >= lv_num_low AND lv_num <= lv_num_high ).
              WHEN `NB`.
                lv_match = xsdbool( lv_num < lv_num_low OR lv_num > lv_num_high ).
            ENDCASE.
          CATCH cx_root.
            " a bound that is no number matches nothing
            lv_match = abap_false.
        ENDTRY.
      ELSE.
        CASE lv_option.
          WHEN `EQ` OR ``.
            lv_match = xsdbool( lv_value = lv_low OR plain( lv_value ) = plain( lv_low ) ).
          WHEN `NE`.
            lv_match = xsdbool( lv_value <> lv_low AND plain( lv_value ) <> plain( lv_low ) ).
          WHEN `GT`.
            lv_match = xsdbool( lv_value > lv_low ).
          WHEN `GE`.
            lv_match = xsdbool( lv_value >= lv_low ).
          WHEN `LT`.
            lv_match = xsdbool( lv_value < lv_low ).
          WHEN `LE`.
            lv_match = xsdbool( lv_value <= lv_low ).
          WHEN `BT`.
            lv_match = xsdbool( lv_value >= lv_low AND lv_value <= lv_high ).
          WHEN `NB`.
            lv_match = xsdbool( lv_value < lv_low OR lv_value > lv_high ).
          WHEN `CP`.
            lv_match = xsdbool( lv_value CP lv_low ).
          WHEN `NP`.
            lv_match = xsdbool( lv_value NP lv_low ).
        ENDCASE.
      ENDIF.

      IF to_upper( condense( |{ <lv_sign> }| ) ) = `E`.
        IF lv_match = abap_true.
          result = abap_false.
          RETURN.
        ENDIF.
      ELSE.
        lv_has_include = abap_true.
        IF lv_match = abap_true.
          lv_included = abap_true.
        ENDIF.
      ENDIF.
    ENDLOOP.

    IF lv_has_include = abap_true AND lv_included = abap_false.
      result = abap_false.
    ENDIF.

  ENDMETHOD.

  METHOD selopt_match.

    DATA lv_name TYPE string.
    FIELD-SYMBOLS <lv_field> TYPE any.

    result = abap_true.
    LOOP AT it_selopt INTO DATA(ls_selopt).
      IF ls_selopt-t_range IS INITIAL.
        CONTINUE.
      ENDIF.
      lv_name = to_upper( condense( ls_selopt-name ) ).
      IF lv_name = `UNAME`.
        " the user of a row is USER_NAME in every public type
        lv_name = `USER_NAME`.
      ENDIF.
      ASSIGN COMPONENT lv_name OF STRUCTURE is_row TO <lv_field>.
      IF sy-subrc <> 0.
        CONTINUE.
      ENDIF.
      IF range_match( iv_value = <lv_field>
                      it_range = ls_selopt-t_range ) = abap_false.
        result = abap_false.
        RETURN.
      ENDIF.
    ENDLOOP.

  ENDMETHOD.

  METHOD guid.

    DATA lv_area   TYPE n LENGTH 4.
    DATA lv_number TYPE n LENGTH 12.
    DATA lv_hex    TYPE c LENGTH 32.

    lv_area   = iv_area.
    lv_number = iv_number.
    lv_hex    = |0000000000000000{ lv_area }{ lv_number }|.
    result    = lv_hex.

  ENDMETHOD.

  METHOD ewm_guid_next.

    cs_ewm-last_guid = cs_ewm-last_guid + 1.
    result = guid( iv_area   = 9
                   iv_number = cs_ewm-last_guid ).

  ENDMETHOD.

  METHOD ewm_time.

    " typed as technical-api types it - no data element of ERP here
    DATA(lv_now) = zabaputil_cl_util_util_context=>time_get_timestampl( ).
    IF iv_minutes_ago > 0.
      lv_now = zabaputil_cl_util_util_context=>time_subtract_seconds( time    = lv_now
                                                                      seconds = iv_minutes_ago * 60 ).
    ENDIF.
    result = trunc( lv_now ).

  ENDMETHOD.

  METHOD ewm_bin_get.

    DATA lv_lgnum TYPE c LENGTH 4.
    DATA lv_lgpla TYPE c LENGTH 18.

    lv_lgnum = to_upper( condense( iv_lgnum ) ).
    lv_lgpla = to_upper( condense( iv_lgpla ) ).
    IF lv_lgpla IS INITIAL.
      RETURN.
    ENDIF.
    LOOP AT is_ewm-t_bin INTO result WHERE lgnum = lv_lgnum AND lgpla = lv_lgpla.
      RETURN.
    ENDLOOP.
    CLEAR result.

  ENDMETHOD.

  METHOD ewm_hu_get.

    DATA lv_lgnum   TYPE c LENGTH 4.
    DATA lv_huident TYPE string.

    lv_lgnum   = to_upper( condense( iv_lgnum ) ).
    lv_huident = plain( iv_huident ).
    IF lv_huident IS INITIAL.
      RETURN.
    ENDIF.
    LOOP AT is_ewm-t_hu INTO result WHERE lgnum = lv_lgnum.
      IF plain( result-huident ) = lv_huident.
        RETURN.
      ENDIF.
    ENDLOOP.
    CLEAR result.

  ENDMETHOD.

  METHOD ewm_product_get.

    DATA lv_matnr TYPE string.

    lv_matnr = plain( iv_matnr ).
    IF lv_matnr IS INITIAL.
      RETURN.
    ENDIF.
    LOOP AT is_ewm-t_product INTO result.
      IF plain( result-matnr ) = lv_matnr.
        RETURN.
      ENDIF.
    ENDLOOP.
    CLEAR result.

  ENDMETHOD.

  METHOD ewm_quant_measure.

    DATA(lt_product) = is_ewm-t_product.
    LOOP AT lt_product INTO DATA(ls_product) WHERE matid = cs_quant-matid.
      IF ls_product-brgew IS NOT INITIAL.
        cs_quant-weight = cs_quant-quan * ls_product-brgew.
        cs_quant-unit_w = 'KG'.
      ENDIF.
      IF ls_product-volum IS NOT INITIAL.
        cs_quant-volum  = cs_quant-quan * ls_product-volum.
        cs_quant-unit_v = 'M3'.
      ENDIF.
      RETURN.
    ENDLOOP.

  ENDMETHOD.

  METHOD ewm_bins_measure.

    TYPES:
      BEGIN OF ty_s_load,
        lgnum  TYPE c LENGTH 4,
        lgpla  TYPE c LENGTH 18,
        weight TYPE p LENGTH 15 DECIMALS 3,
        volum  TYPE p LENGTH 15 DECIMALS 3,
        anzle  TYPE i,
      END OF ty_s_load.
    DATA lt_load TYPE HASHED TABLE OF ty_s_load WITH UNIQUE KEY lgnum lgpla.
    DATA ls_load TYPE ty_s_load.
    FIELD-SYMBOLS <ls_load> TYPE ty_s_load.

    IF ct_bins IS INITIAL.
      RETURN.
    ENDIF.

    " once through the stock and the handling units, summed by bin
    LOOP AT is_ewm-t_quant INTO DATA(ls_quant) WHERE lgpla IS NOT INITIAL.
      ewm_quant_measure( EXPORTING is_ewm   = is_ewm
                         CHANGING  cs_quant = ls_quant ).
      ASSIGN lt_load[ lgnum = ls_quant-lgnum lgpla = ls_quant-lgpla ] TO <ls_load>.
      IF sy-subrc <> 0.
        INSERT VALUE #( lgnum = ls_quant-lgnum lgpla = ls_quant-lgpla ) INTO TABLE lt_load ASSIGNING <ls_load>.
      ENDIF.
      <ls_load>-weight = <ls_load>-weight + ls_quant-weight.
      <ls_load>-volum  = <ls_load>-volum + ls_quant-volum.
    ENDLOOP.
    LOOP AT is_ewm-t_hu INTO DATA(ls_hu) WHERE lgpla IS NOT INITIAL AND top = abap_true.
      ASSIGN lt_load[ lgnum = ls_hu-lgnum lgpla = ls_hu-lgpla ] TO <ls_load>.
      IF sy-subrc <> 0.
        INSERT VALUE #( lgnum = ls_hu-lgnum lgpla = ls_hu-lgpla ) INTO TABLE lt_load ASSIGNING <ls_load>.
      ENDIF.
      <ls_load>-anzle = <ls_load>-anzle + 1.
    ENDLOOP.

    LOOP AT ct_bins ASSIGNING FIELD-SYMBOL(<ls_bin>).
      READ TABLE lt_load INTO ls_load WITH TABLE KEY lgnum = <ls_bin>-lgnum lgpla = <ls_bin>-lgpla.
      IF sy-subrc <> 0.
        CLEAR: <ls_bin>-weight, <ls_bin>-volum, <ls_bin>-anzle.
        CONTINUE.
      ENDIF.
      <ls_bin>-weight = ls_load-weight.
      <ls_bin>-volum  = ls_load-volum.
      <ls_bin>-anzle  = ls_load-anzle.
      IF <ls_bin>-unit_w IS INITIAL AND ls_load-weight IS NOT INITIAL.
        <ls_bin>-unit_w = 'KG'.
      ENDIF.
      IF <ls_bin>-unit_v IS INITIAL AND ls_load-volum IS NOT INITIAL.
        <ls_bin>-unit_v = 'M3'.
      ENDIF.
    ENDLOOP.

  ENDMETHOD.

  METHOD ewm_quant_put.

    DATA ls_new TYPE zabaputil_if_bus_ewm_stock=>ty_s_stock_mon.
    FIELD-SYMBOLS <ls_quant> TYPE zabaputil_if_bus_ewm_stock=>ty_s_stock_mon.

    ls_new = is_quant.
    CLEAR: ls_new-rsrc, ls_new-huident, ls_new-guid_parent, ls_new-guid_stock.
    IF iv_huident IS NOT INITIAL.
      DATA(ls_hu) = ewm_hu_get( is_ewm     = cs_ewm
                                iv_lgnum   = is_quant-lgnum
                                iv_huident = iv_huident ).
      IF ls_hu IS INITIAL.
        RETURN.
      ENDIF.
      ls_new-huident     = ls_hu-huident.
      ls_new-guid_parent = ls_hu-guid_hu.
      ls_new-lgtyp       = ls_hu-lgtyp.
      ls_new-lgpla       = ls_hu-lgpla.
    ELSE.
      DATA(ls_bin) = ewm_bin_get( is_ewm   = cs_ewm
                                  iv_lgnum = is_quant-lgnum
                                  iv_lgpla = iv_lgpla ).
      IF ls_bin IS INITIAL.
        RETURN.
      ENDIF.
      ls_new-guid_parent = ls_bin-guid_loc.
      ls_new-lgtyp       = ls_bin-lgtyp.
      ls_new-lgpla       = ls_bin-lgpla.
    ENDIF.

    LOOP AT cs_ewm-t_quant ASSIGNING <ls_quant>
         WHERE lgnum = ls_new-lgnum AND guid_parent = ls_new-guid_parent AND matid = ls_new-matid
           AND charg = ls_new-charg AND cat = ls_new-cat AND owner = ls_new-owner.
      <ls_quant>-quan  = <ls_quant>-quan + iv_quan.
      <ls_quant>-quana = <ls_quant>-quan.
      RETURN.
    ENDLOOP.

    ls_new-guid_stock = ewm_guid_next( CHANGING cs_ewm = cs_ewm ).
    ls_new-quan       = iv_quan.
    ls_new-quana      = iv_quan.
    INSERT ls_new INTO TABLE cs_ewm-t_quant.

  ENDMETHOD.

  METHOD ewm_serials_add.

    DATA lv_lgnum  TYPE c LENGTH 4.
    DATA lv_number TYPE n LENGTH 5.

    lv_lgnum = iv_lgnum.
    DATA(ls_product) = ewm_product_get( is_ewm   = cs_ewm
                                        iv_matnr = iv_matnr ).
    IF iv_huident IS NOT INITIAL.
      DATA(lv_parent) = ewm_hu_get( is_ewm     = cs_ewm
                                    iv_lgnum   = lv_lgnum
                                    iv_huident = iv_huident )-guid_hu.
    ELSE.
      lv_parent = ewm_bin_get( is_ewm   = cs_ewm
                               iv_lgnum = lv_lgnum
                               iv_lgpla = iv_lgpla )-guid_loc.
    ENDIF.
    IF lv_parent IS INITIAL OR ls_product IS INITIAL.
      RETURN.
    ENDIF.

    LOOP AT cs_ewm-t_quant INTO DATA(ls_quant)
         WHERE lgnum = lv_lgnum AND guid_parent = lv_parent AND matid = ls_product-matid.
      DO ls_quant-quan TIMES.
        lv_number = lines( cs_ewm-t_serial ) + 1.
        INSERT VALUE #( lgnum       = ls_quant-lgnum
                        lgpla       = ls_quant-lgpla
                        huident     = ls_quant-huident
                        guid_parent = ls_quant-guid_parent
                        guid_stock  = ls_quant-guid_stock
                        matid       = ls_quant-matid
                        matnr       = ls_quant-matnr
                        serid       = |{ iv_prefix }{ lv_number }| ) INTO TABLE cs_ewm-t_serial.
      ENDDO.
    ENDLOOP.

  ENDMETHOD.

  METHOD ewm_hu_move.

    FIELD-SYMBOLS <ls_hu>    TYPE zabaputil_if_bus_ewm_hu=>ty_s_huhdr.
    FIELD-SYMBOLS <ls_quant> TYPE zabaputil_if_bus_ewm_stock=>ty_s_stock_mon.

    DATA(ls_hu) = ewm_hu_get( is_ewm     = cs_ewm
                              iv_lgnum   = iv_lgnum
                              iv_huident = iv_huident ).
    DATA(ls_bin) = ewm_bin_get( is_ewm   = cs_ewm
                                iv_lgnum = iv_lgnum
                                iv_lgpla = iv_lgpla ).
    IF ls_hu IS INITIAL OR ls_bin IS INITIAL.
      RETURN.
    ENDIF.
    LOOP AT cs_ewm-t_hu ASSIGNING <ls_hu> WHERE guid_hu = ls_hu-guid_hu.
      <ls_hu>-lgtyp      = ls_bin-lgtyp.
      <ls_hu>-lgber      = ls_bin-lgber.
      <ls_hu>-lgpla      = ls_bin-lgpla.
      <ls_hu>-changed_by = zabaputil_cl_util_util_context=>context_get_user_tech( ).
      <ls_hu>-changed_at = ewm_time( ).
    ENDLOOP.
    LOOP AT cs_ewm-t_quant ASSIGNING <ls_quant> WHERE guid_parent = ls_hu-guid_hu.
      <ls_quant>-lgtyp = ls_bin-lgtyp.
      <ls_quant>-lgpla = ls_bin-lgpla.
    ENDLOOP.
    LOOP AT cs_ewm-t_serial ASSIGNING FIELD-SYMBOL(<ls_serial>) WHERE guid_parent = ls_hu-guid_hu.
      <ls_serial>-lgpla = ls_bin-lgpla.
    ENDLOOP.

  ENDMETHOD.

  METHOD ewm_initial.

    " the intervals new warehouse tasks and new handling units get their numbers from
    result-last_tanum   = 3000004.
    result-last_huident = 800099.

    ewm_initial_products( CHANGING cs_ewm = result ).
    ewm_initial_bins( CHANGING cs_ewm = result ).
    ewm_initial_stock( CHANGING cs_ewm = result ).
    ewm_initial_work( CHANGING cs_ewm = result ).
    ewm_initial_deliveries( CHANGING cs_ewm = result ).
    ewm_initial_pi( CHANGING cs_ewm = result ).
    ewm_initial_hall( CHANGING cs_ewm = result ).
    ewm_initial_hall_work( CHANGING cs_ewm = result ).
    ewm_initial_master( CHANGING cs_ewm = result ).
    ewm_initial_inbound( CHANGING cs_ewm = result ).
    ewm_initial_production( CHANGING cs_ewm = result ).
    ewm_initial_rack( CHANGING cs_ewm = result ).
    ewm_initial_lifts( CHANGING cs_ewm = result ).

  ENDMETHOD.

  METHOD ewm_initial_products.

    cs_ewm-t_product = VALUE #(
      ( matid = guid( iv_area = 0 iv_number = 101 ) matnr = 'P-100' maktx = 'Pump, cast iron' meins = 'PC'
        brgew = '18.5' volum = '0.03' )
      ( matid = guid( iv_area = 0 iv_number = 102 ) matnr = 'P-200' maktx = 'Hex bolt M8 x 40' meins = 'PC'
        brgew = '0.05' volum = '0.00005' )
      ( matid = guid( iv_area = 0 iv_number = 103 ) matnr = 'C-200' maktx = 'Sealant, 5 kg bucket' meins = 'KG'
        brgew = '1.1' volum = '0.001' )
      ( matid = guid( iv_area = 0 iv_number = 104 ) matnr = 'P-300' maktx = 'Hydraulic oil 5 l' meins = 'PC'
        brgew = '4.6' volum = '0.0055' )
      ( matid = guid( iv_area = 0 iv_number = 105 ) matnr = 'V-500' maktx = 'Valve, DN 50' meins = 'PC'
        brgew = '9.5' volum = '0.012' )
      ( matid = guid( iv_area = 0 iv_number = 106 ) matnr = 'R-300' maktx = 'Pipe, 2 m' meins = 'M'
        brgew = '3.2' volum = '0.004' )
      ( matid = guid( iv_area = 0 iv_number = 107 ) matnr = 'S-400' maktx = 'Control cabinet' meins = 'PC'
        brgew = '85' volum = '0.48' )
      ( matid = guid( iv_area = 0 iv_number = 108 ) matnr = 'P-109' maktx = 'Pump, stainless steel' meins = 'PC'
        brgew = '21' volum = '0.032' )
      " the goods of the upper aisles of the high rack
      ( matid = guid( iv_area = 0 iv_number = 109 ) matnr = 'G-600' maktx = 'Gear unit, helical' meins = 'PC'
        brgew = '46' volum = '0.06' )
      ( matid = guid( iv_area = 0 iv_number = 110 ) matnr = 'M-800' maktx = 'Electric motor 4 kW' meins = 'PC'
        brgew = '38' volum = '0.045' )
      ( matid = guid( iv_area = 0 iv_number = 111 ) matnr = 'F-900' maktx = 'Filter cartridge' meins = 'PC'
        brgew = '0.8' volum = '0.006' )
      " the small parts of the vertical lifts
      ( matid = guid( iv_area = 0 iv_number = 112 ) matnr = 'K-110' maktx = 'Ball bearing 6204' meins = 'PC'
        brgew = '0.11' volum = '0.00008' )
      ( matid = guid( iv_area = 0 iv_number = 113 ) matnr = 'K-120' maktx = 'O-ring set NBR' meins = 'PC'
        brgew = '0.05' volum = '0.0002' )
      ( matid = guid( iv_area = 0 iv_number = 114 ) matnr = 'K-130' maktx = 'Proximity sensor M12' meins = 'PC'
        brgew = '0.06' volum = '0.0001' )
      ( matid = guid( iv_area = 0 iv_number = 115 ) matnr = 'K-140' maktx = 'Cable gland M20' meins = 'PC'
        brgew = '0.02' volum = '0.00003' )
      ( matid = guid( iv_area = 0 iv_number = 116 ) matnr = 'K-150' maktx = 'Fuse 16 A' meins = 'PC'
        brgew = '0.01' volum = '0.00001' )
      ( matid = guid( iv_area = 0 iv_number = 117 ) matnr = 'K-160' maktx = 'Relay 24 V' meins = 'PC'
        brgew = '0.04' volum = '0.00006' )
      " packaging materials
      ( matid = guid( iv_area = 0 iv_number = 201 ) matnr = 'PK-BOX-S' maktx = 'Carton S - 30 x 20 x 15 cm' meins = 'PC' )
      ( matid = guid( iv_area = 0 iv_number = 202 ) matnr = 'PK-BOX-M' maktx = 'Carton M - 40 x 30 x 25 cm' meins = 'PC' )
      ( matid = guid( iv_area = 0 iv_number = 203 ) matnr = 'PK-BAG' maktx = 'Padded bag' meins = 'PC' )
      ( matid = guid( iv_area = 0 iv_number = 204 ) matnr = 'PK-PALLET' maktx = 'Pallet 1200 x 800 mm' meins = 'PC' )
      ( matid = guid( iv_area = 0 iv_number = 205 ) matnr = 'PK-TOTE' maktx = 'Tote 600 x 400 mm' meins = 'PC' ) ).

    " the goods of the block storage hall
    LOOP AT hall_goods( ) INTO DATA(ls_good).
      INSERT VALUE #( matid = guid( iv_area   = 0
                                    iv_number = 300 + sy-tabix )
                      matnr = ls_good-matnr
                      maktx = ls_good-maktx
                      meins = 'PC' ) INTO TABLE cs_ewm-t_product.
    ENDLOOP.

    " EAN-13 - a GS1 barcode carries it with a leading zero, as 14 digits
    cs_ewm-t_gtin = VALUE #(
      ( gtin = '4006381333931' matid = guid( iv_area = 0 iv_number = 101 ) meinh = 'PC' )
      ( gtin = '4006381000109' matid = guid( iv_area = 0 iv_number = 101 ) meinh = 'PC' )
      ( gtin = '4012345678901' matid = guid( iv_area = 0 iv_number = 102 ) meinh = 'PC' )
      ( gtin = '4098765432106' matid = guid( iv_area = 0 iv_number = 104 ) meinh = 'PC' )
      ( gtin = '4006381000208' matid = guid( iv_area = 0 iv_number = 105 ) meinh = 'PC' )
      ( gtin = '4012345000016' matid = guid( iv_area = 0 iv_number = 103 ) meinh = 'KG' )
      ( gtin = '4006381000307' matid = guid( iv_area = 0 iv_number = 103 ) meinh = 'KG' ) ).

    cs_ewm-t_batch = VALUE #(
      ( matid = guid( iv_area = 0 iv_number = 103 ) batchid = guid( iv_area = 4 iv_number = 1 )
        matnr = 'C-200' charg = 'B2024001' vfdat = '20270630' hsdat = '20260630' )
      ( matid = guid( iv_area = 0 iv_number = 103 ) batchid = guid( iv_area = 4 iv_number = 2 )
        matnr = 'C-200' charg = 'B2024002' vfdat = '20270915' hsdat = '20260915' )
      ( matid = guid( iv_area = 0 iv_number = 103 ) batchid = guid( iv_area = 4 iv_number = 3 )
        matnr = 'C-200' charg = 'B2024003' vfdat = '20271130' hsdat = '20261130' )
      ( matid = guid( iv_area = 0 iv_number = 104 ) batchid = guid( iv_area = 4 iv_number = 4 )
        matnr = 'P-300' charg = 'B2601' )
      ( matid = guid( iv_area = 0 iv_number = 104 ) batchid = guid( iv_area = 4 iv_number = 5 )
        matnr = 'P-300' charg = 'B2602' )
      ( matid = guid( iv_area = 0 iv_number = 111 ) batchid = guid( iv_area = 4 iv_number = 6 )
        matnr = 'F-900' charg = 'F2611' vfdat = '20281031' hsdat = '20261031' )
      ( matid = guid( iv_area = 0 iv_number = 111 ) batchid = guid( iv_area = 4 iv_number = 7 )
        matnr = 'F-900' charg = 'F2612' vfdat = '20281130' hsdat = '20261130' )
      ( matid = guid( iv_area = 0 iv_number = 113 ) batchid = guid( iv_area = 4 iv_number = 8 )
        matnr = 'K-120' charg = 'L2301' ) ).

  ENDMETHOD.

  METHOD ewm_initial_bins.

    DATA lv_row   TYPE i.
    DATA lv_col   TYPE i.
    DATA lv_stack TYPE n LENGTH 2.
    DATA lv_bin   TYPE string.

    " the high rack below the block storage hall: six aisles of twenty stacks, the bins
    " of level 01 three metres apart
    DO 6 TIMES.
      lv_row = sy-index.
      DO 20 TIMES.
        lv_col   = sy-index.
        lv_stack = lv_col.
        bin_add( EXPORTING iv_lgpla = |0{ lv_row }-{ lv_stack }-01|
                           iv_lgtyp = '0010'
                           iv_x     = 18 + ( lv_col - 1 ) * 3
                           iv_y     = 74 + ( lv_row - 1 ) * 5
                 CHANGING  cs_ewm   = cs_ewm ).
      ENDDO.
    ENDDO.
    " the upper levels that hold stock
    bin_add( EXPORTING iv_lgpla = '01-01-02' iv_lgtyp = '0010' iv_x = 18 iv_y = 74 CHANGING cs_ewm = cs_ewm ).
    bin_add( EXPORTING iv_lgpla = '01-01-03' iv_lgtyp = '0010' iv_x = 18 iv_y = 74 CHANGING cs_ewm = cs_ewm ).
    bin_add( EXPORTING iv_lgpla = '01-01-04' iv_lgtyp = '0010' iv_x = 18 iv_y = 74 CHANGING cs_ewm = cs_ewm ).
    bin_add( EXPORTING iv_lgpla = '01-02-03' iv_lgtyp = '0010' iv_x = 21 iv_y = 74 CHANGING cs_ewm = cs_ewm ).
    bin_add( EXPORTING iv_lgpla = '02-01-02' iv_lgtyp = '0010' iv_x = 18 iv_y = 79 CHANGING cs_ewm = cs_ewm ).
    bin_add( EXPORTING iv_lgpla = '02-01-03' iv_lgtyp = '0010' iv_x = 18 iv_y = 79 CHANGING cs_ewm = cs_ewm ).
    bin_add( EXPORTING iv_lgpla = '03-01-04' iv_lgtyp = '0010' iv_x = 18 iv_y = 84 CHANGING cs_ewm = cs_ewm ).
    " the aisle that is counted
    bin_add( EXPORTING iv_lgpla = 'A-01-01' iv_lgtyp = '0010' CHANGING cs_ewm = cs_ewm ).
    bin_add( EXPORTING iv_lgpla = 'A-01-02' iv_lgtyp = '0010' CHANGING cs_ewm = cs_ewm ).
    bin_add( EXPORTING iv_lgpla = 'A-01-03' iv_lgtyp = '0010' CHANGING cs_ewm = cs_ewm ).

    " the picking area beside the rack
    DO 8 TIMES.
      lv_bin = |PICK-0{ sy-index }|.
      bin_add( EXPORTING iv_lgpla = lv_bin
                         iv_lgtyp = '0020'
                         iv_x     = 84 + ( sy-index - 1 ) * 4
                         iv_y     = 78
               CHANGING  cs_ewm   = cs_ewm ).
    ENDDO.

    " the batch storage, and its block the system knows no place for
    bin_add( EXPORTING iv_lgpla = '05-01-02' iv_lgtyp = '0050' iv_x = 124 iv_y = 78 CHANGING cs_ewm = cs_ewm ).
    bin_add( EXPORTING iv_lgpla = '05-01-03' iv_lgtyp = '0050' iv_x = 127 iv_y = 78 CHANGING cs_ewm = cs_ewm ).
    bin_add( EXPORTING iv_lgpla = '05-01-04' iv_lgtyp = '0050' iv_x = 130 iv_y = 78 CHANGING cs_ewm = cs_ewm ).
    DO 4 TIMES.
      lv_bin = |BL-0{ sy-index }|.
      bin_add( EXPORTING iv_lgpla = lv_bin
                         iv_lgtyp = '0050'
               CHANGING  cs_ewm   = cs_ewm ).
    ENDDO.

    " the staging zones behind the doors - goods receipt on the left wall, goods issue
    " on the right one -, the packing station before the goods issue, the blocked stock
    bin_add( EXPORTING iv_lgpla = 'GR-ZONE' iv_lgtyp = '9010' iv_x = 11 iv_y = 36 CHANGING cs_ewm = cs_ewm ).
    bin_add( EXPORTING iv_lgpla = 'GR-01' iv_lgtyp = '9010' iv_x = 11 iv_y = 26 CHANGING cs_ewm = cs_ewm ).
    bin_add( EXPORTING iv_lgpla = 'GR-02' iv_lgtyp = '9010' iv_x = 11 iv_y = 46 CHANGING cs_ewm = cs_ewm ).
    bin_add( EXPORTING iv_lgpla = 'GI-ZONE' iv_lgtyp = '9020' iv_x = 186 iv_y = 36 CHANGING cs_ewm = cs_ewm ).
    bin_add( EXPORTING iv_lgpla = 'GI-01' iv_lgtyp = '9020' iv_x = 186 iv_y = 26 CHANGING cs_ewm = cs_ewm ).
    bin_add( EXPORTING iv_lgpla = 'GI-02' iv_lgtyp = '9020' iv_x = 186 iv_y = 46 CHANGING cs_ewm = cs_ewm ).
    bin_add( EXPORTING iv_lgpla = 'GI-03' iv_lgtyp = '9020' iv_x = 186 iv_y = 56 CHANGING cs_ewm = cs_ewm ).
    bin_add( EXPORTING iv_lgpla = 'PACK-01' iv_lgtyp = '8010' iv_x = 186 iv_y = 76 CHANGING cs_ewm = cs_ewm ).
    bin_add( EXPORTING iv_lgpla = 'BLOCK-01' iv_lgtyp = '9030' CHANGING cs_ewm = cs_ewm ).
    bin_add( EXPORTING iv_lgpla = 'BLOCK-02' iv_lgtyp = '9030' CHANGING cs_ewm = cs_ewm ).

    " the levels 02 and 03 of every stack of the rack, after the bins above
    DO 6 TIMES.
      lv_row = sy-index.
      DO 20 TIMES.
        lv_col   = sy-index.
        lv_stack = lv_col.
        DO 2 TIMES.
          lv_bin = |0{ lv_row }-{ lv_stack }-0{ sy-index + 1 }|.
          IF ewm_bin_get( is_ewm   = cs_ewm
                          iv_lgnum = c_ewm_lgnum
                          iv_lgpla = lv_bin ) IS INITIAL.
            bin_add( EXPORTING iv_lgpla = lv_bin
                               iv_lgtyp = '0010'
                               iv_x     = 18 + ( lv_col - 1 ) * 3
                               iv_y     = 74 + ( lv_row - 1 ) * 5
                     CHANGING  cs_ewm   = cs_ewm ).
          ENDIF.
        ENDDO.
      ENDDO.
    ENDDO.

    cs_ewm-t_wh_text = VALUE #( ( spras = 'E' lgnum = c_ewm_lgnum lnumt = 'Central warehouse Kassel' ) ).

    " the descriptions of the storage types
    cs_ewm-t_stype_text = VALUE #( spras = 'E'
                                   lgnum = c_ewm_lgnum
                                   ( lgtyp = '0010' ltypt = 'High rack storage' )
                                   ( lgtyp = '0020' ltypt = 'Picking area' )
                                   ( lgtyp = '0030' ltypt = 'Vertical lifts' )
                                   ( lgtyp = '0050' ltypt = 'Batch storage' )
                                   ( lgtyp = '8010' ltypt = 'Packing station' )
                                   ( lgtyp = '9010' ltypt = 'Goods receipt zone' )
                                   ( lgtyp = '9020' ltypt = 'Goods issue zone' )
                                   ( lgtyp = '9030' ltypt = 'Blocked stock' )
                                   ( lgtyp = '0040' ltypt = 'Block storage building materials' )
                                   ( lgtyp = '0041' ltypt = 'Block storage heavy goods' )
                                   ( lgtyp = '0042' ltypt = 'Block storage garden' )
                                   ( lgtyp = '0043' ltypt = 'Block storage tiles, wood, tools' )
                                   ( lgtyp = '9040' ltypt = 'Dock doors' ) ).

  ENDMETHOD.

  METHOD ewm_initial_stock.

    " the rack
    hu_add( EXPORTING iv_huident = '800001' iv_lgpla = '01-01-01' CHANGING cs_ewm = cs_ewm ).
    hu_add( EXPORTING iv_huident = '800002' iv_lgpla = '01-01-02' CHANGING cs_ewm = cs_ewm ).
    hu_add( EXPORTING iv_huident = '800003' iv_lgpla = '01-01-03' CHANGING cs_ewm = cs_ewm ).
    hu_add( EXPORTING iv_huident = '800004' iv_lgpla = '02-01-02' CHANGING cs_ewm = cs_ewm ).
    hu_add( EXPORTING iv_huident = '800005' iv_lgpla = 'GR-ZONE' CHANGING cs_ewm = cs_ewm ).
    " the pick handling unit, empty
    hu_add( EXPORTING iv_huident = '800006' iv_lgpla = 'GI-ZONE' CHANGING cs_ewm = cs_ewm ).
    hu_add( EXPORTING iv_huident = '112345678000000017' iv_lgpla = '01-02-03' CHANGING cs_ewm = cs_ewm ).
    hu_add( EXPORTING iv_huident = '112345678000000024' iv_lgpla = '01-04-01' CHANGING cs_ewm = cs_ewm ).
    hu_add( EXPORTING iv_huident = '112345678000000101' iv_lgpla = '05-01-02' CHANGING cs_ewm = cs_ewm ).
    hu_add( EXPORTING iv_huident = '112345678000000118' iv_lgpla = '05-01-03' CHANGING cs_ewm = cs_ewm ).
    " at the packing station: a tote, and the two handling units of a delivery
    hu_add( EXPORTING iv_huident = '340063810000005013' iv_lgpla = 'PACK-01' iv_pmat = 'PK-TOTE' iv_volume = '0.09' CHANGING cs_ewm = cs_ewm ).
    hu_add( EXPORTING iv_huident = '340063810000005020' iv_lgpla = 'PACK-01' iv_pmat = 'PK-TOTE' CHANGING cs_ewm = cs_ewm ).
    hu_add( EXPORTING iv_huident = '340063810000005037' iv_lgpla = 'PACK-01' iv_pmat = 'PK-TOTE' CHANGING cs_ewm = cs_ewm ).
    " in the aisle that is counted
    hu_add( EXPORTING iv_huident = '1000000017' iv_lgpla = 'A-01-03' CHANGING cs_ewm = cs_ewm ).
    " goods receipt: waiting for their putaway
    hu_add( EXPORTING iv_huident = '112345678000000208' iv_lgpla = 'GR-01' CHANGING cs_ewm = cs_ewm ).
    hu_add( EXPORTING iv_huident = '112345678000000215' iv_lgpla = 'GR-01' CHANGING cs_ewm = cs_ewm ).
    hu_add( EXPORTING iv_huident = '112345678000000222' iv_lgpla = 'GR-02' CHANGING cs_ewm = cs_ewm ).

    quant_add( EXPORTING iv_huident = '800001' iv_matnr = 'P-100' iv_quan = 40 CHANGING cs_ewm = cs_ewm ).
    quant_add( EXPORTING iv_huident = '800002' iv_matnr = 'P-200' iv_quan = 120 CHANGING cs_ewm = cs_ewm ).
    quant_add( EXPORTING iv_huident = '800002' iv_matnr = 'P-100' iv_quan = 10 CHANGING cs_ewm = cs_ewm ).
    quant_add( EXPORTING iv_huident = '800004' iv_matnr = 'P-300' iv_charg = 'B2601' iv_quan = 24 CHANGING cs_ewm = cs_ewm ).
    quant_add( EXPORTING iv_huident = '800005' iv_matnr = 'P-100' iv_quan = 12 iv_days = 0 CHANGING cs_ewm = cs_ewm ).
    quant_add( EXPORTING iv_lgpla = '01-01-04' iv_matnr = 'P-200' iv_quan = 60 CHANGING cs_ewm = cs_ewm ).
    quant_add( EXPORTING iv_lgpla = '02-01-01' iv_matnr = 'P-300' iv_charg = 'B2602' iv_quan = 18 CHANGING cs_ewm = cs_ewm ).
    quant_add( EXPORTING iv_lgpla = '02-05-01' iv_matnr = 'P-100' iv_quan = 10 iv_days = 0 CHANGING cs_ewm = cs_ewm ).
    quant_add( EXPORTING iv_lgpla = '03-01-04' iv_matnr = 'V-500' iv_quan = 80 iv_days = 40 CHANGING cs_ewm = cs_ewm ).

    quant_add( EXPORTING iv_huident = '112345678000000017' iv_matnr = 'P-100' iv_quan = 20 iv_days = 25 CHANGING cs_ewm = cs_ewm ).
    quant_add( EXPORTING iv_huident = '112345678000000024' iv_matnr = 'P-100' iv_quan = 10 iv_days = 25 CHANGING cs_ewm = cs_ewm ).
    quant_add( EXPORTING iv_huident = '112345678000000024' iv_matnr = 'V-500' iv_quan = 24 iv_days = 25 CHANGING cs_ewm = cs_ewm ).
    quant_add( EXPORTING iv_lgpla = 'PICK-07' iv_matnr = 'P-100' iv_quan = 5 CHANGING cs_ewm = cs_ewm ).
    quant_add( EXPORTING iv_lgpla = 'PICK-07' iv_matnr = 'V-500' iv_quan = 36 CHANGING cs_ewm = cs_ewm ).
    quant_add( EXPORTING iv_lgpla = 'PICK-08' iv_matnr = 'R-300' iv_quan = 120 CHANGING cs_ewm = cs_ewm ).
    quant_add( EXPORTING iv_huident = '112345678000000101' iv_matnr = 'C-200' iv_charg = 'B2024001' iv_quan = 15 CHANGING cs_ewm = cs_ewm ).
    " in quality inspection
    quant_add( EXPORTING iv_huident = '112345678000000118' iv_matnr = 'C-200' iv_charg = 'B2024002' iv_quan = '40.25' iv_cat = 'Q4' CHANGING cs_ewm = cs_ewm ).
    " blocked
    quant_add( EXPORTING iv_lgpla = 'BLOCK-01' iv_matnr = 'P-100' iv_quan = 5 iv_cat = 'B6' CHANGING cs_ewm = cs_ewm ).
    quant_add( EXPORTING iv_lgpla = 'BLOCK-02' iv_matnr = 'C-200' iv_charg = 'B2024001' iv_quan = 25 iv_cat = 'B6' CHANGING cs_ewm = cs_ewm ).

    quant_add( EXPORTING iv_huident = '340063810000005013' iv_matnr = 'P-100' iv_quan = 4 iv_days = 0 CHANGING cs_ewm = cs_ewm ).
    quant_add( EXPORTING iv_huident = '340063810000005013' iv_matnr = 'V-500' iv_quan = 2 iv_days = 0 CHANGING cs_ewm = cs_ewm ).
    quant_add( EXPORTING iv_huident = '340063810000005013' iv_matnr = 'C-200' iv_charg = 'B2024001' iv_quan = 5 iv_days = 0 CHANGING cs_ewm = cs_ewm ).
    quant_add( EXPORTING iv_huident = '340063810000005020' iv_matnr = 'P-100' iv_quan = 6 iv_days = 0 CHANGING cs_ewm = cs_ewm ).
    quant_add( EXPORTING iv_huident = '340063810000005037' iv_matnr = 'R-300' iv_quan = 10 iv_days = 0 CHANGING cs_ewm = cs_ewm ).
    quant_add( EXPORTING iv_huident = '340063810000005037' iv_matnr = 'C-200' iv_charg = 'B2024002' iv_quan = 15 iv_days = 0 CHANGING cs_ewm = cs_ewm ).

    quant_add( EXPORTING iv_lgpla = 'A-01-01' iv_matnr = 'P-100' iv_quan = 12 CHANGING cs_ewm = cs_ewm ).
    quant_add( EXPORTING iv_lgpla = 'A-01-02' iv_matnr = 'C-200' iv_charg = 'B2024001' iv_quan = '7.5' CHANGING cs_ewm = cs_ewm ).
    quant_add( EXPORTING iv_huident = '1000000017' iv_matnr = 'P-200' iv_quan = 30 CHANGING cs_ewm = cs_ewm ).

    quant_add( EXPORTING iv_huident = '112345678000000208' iv_matnr = 'P-100' iv_quan = 20 iv_days = 0 CHANGING cs_ewm = cs_ewm ).
    quant_add( EXPORTING iv_huident = '112345678000000215' iv_matnr = 'V-500' iv_quan = 10 iv_days = 0 CHANGING cs_ewm = cs_ewm ).
    quant_add( EXPORTING iv_huident = '112345678000000222' iv_matnr = 'C-200' iv_charg = 'B2024003' iv_quan = 15 iv_days = 0 CHANGING cs_ewm = cs_ewm ).

    " the pumps are serialized: those of one handling unit carry their serial numbers
    ewm_serials_add( EXPORTING iv_huident = '112345678000000017'
                               iv_matnr   = 'P-100'
                               iv_prefix  = 'PU'
                     CHANGING  cs_ewm     = cs_ewm ).

    " the handling unit in quality inspection is locked by the inspector
    INSERT VALUE #( lgnum     = c_ewm_lgnum
                    huident   = '00112345678000000118'
                    user_name = 'USER99' ) INTO TABLE cs_ewm-t_hu_lock.

  ENDMETHOD.

  METHOD ewm_initial_work.

    cs_ewm-t_rsrc = VALUE #(
      lgnum = c_ewm_lgnum
      ( rsrc = 'FORK1' rsrc_type = 'FORK' rsrc_grp = 'G1' queue = 'PUTAWAY' )
      ( rsrc = 'FORK2' rsrc_type = 'FORK' rsrc_grp = 'G1' queue = 'PUTAWAY' user_name = 'USER99' )
      ( rsrc = 'HAND1' rsrc_type = 'HAND' rsrc_grp = 'G2' queue = 'PICK' )
      ( rsrc = 'FS01' rsrc_type = 'FORK' rsrc_grp = 'G1' queue = 'INBOUND' user_name = 'WORKER01' actual_bin = '02-05-01' )
      ( rsrc = 'FS02' rsrc_type = 'FORK' rsrc_grp = 'G1' queue = 'REPLEN' user_name = 'WORKER02' actual_bin = 'GR-01' )
      ( rsrc = 'FS03' rsrc_type = 'FORK' rsrc_grp = 'G1' queue = 'INBOUND' actual_bin = 'GI-02' )
      ( rsrc = 'RF01' rsrc_type = 'HAND' rsrc_grp = 'G2' queue = 'OUTBOUND' user_name = 'WORKER03' actual_bin = 'PICK-03' )
      ( rsrc = 'RF02' rsrc_type = 'HAND' rsrc_grp = 'G2' queue = 'OUTBOUND' user_name = 'WORKER04' actual_bin = 'PICK-07' )
      ( rsrc = 'RF03' rsrc_type = 'HAND' rsrc_grp = 'G2' queue = 'OUTBOUND' ) ).

    who_add( EXPORTING iv_who = '2000001' iv_queue = 'PUTAWAY' iv_minutes = 50 CHANGING cs_ewm = cs_ewm ).
    who_add( EXPORTING iv_who = '2000002' iv_queue = 'PICK' iv_minutes = 40 CHANGING cs_ewm = cs_ewm ).
    who_add( EXPORTING iv_who = '2000000101' iv_queue = 'INBOUND' iv_minutes = 35 CHANGING cs_ewm = cs_ewm ).
    who_add( EXPORTING iv_who = '2000000102' iv_queue = 'INBOUND' iv_rsrc = 'FS01' iv_minutes = 18 CHANGING cs_ewm = cs_ewm ).
    who_add( EXPORTING iv_who = '2000000201' iv_queue = 'OUTBOUND' iv_wave = '4711' iv_minutes = 190 CHANGING cs_ewm = cs_ewm ).
    who_add( EXPORTING iv_who = '2000000202' iv_queue = 'OUTBOUND' iv_rsrc = 'RF01' iv_wave = '4711' iv_minutes = 75 CHANGING cs_ewm = cs_ewm ).
    who_add( EXPORTING iv_who = '2000000203' iv_queue = 'OUTBOUND' iv_wave = '4712' iv_minutes = 12 CHANGING cs_ewm = cs_ewm ).
    who_add( EXPORTING iv_who = '2000000301' iv_queue = 'REPLEN' iv_rsrc = 'FS02' iv_minutes = 1510 CHANGING cs_ewm = cs_ewm ).

    " putaway: a whole handling unit from goods receipt into the rack
    task_add( EXPORTING iv_tanum = '3000001' iv_who = '2000001' iv_queue = 'PUTAWAY' iv_procty = '1011' iv_matnr = 'P-100' iv_quan = 12
                        iv_vlpla = 'GR-ZONE' iv_vlenr = '800005' iv_nlpla = '01-01-03' iv_hu_task = abap_true iv_minutes = 50
              CHANGING  cs_ewm = cs_ewm ).
    " a loose quantity from one bin to another
    task_add( EXPORTING iv_tanum = '3000002' iv_who = '2000001' iv_queue = 'PUTAWAY' iv_procty = '9999' iv_matnr = 'P-200' iv_quan = 30
                        iv_vlpla = '01-01-04' iv_nlpla = '02-01-03' iv_minutes = 50
              CHANGING  cs_ewm = cs_ewm ).
    " picks: out of a handling unit and loose, into the pick handling unit
    task_add( EXPORTING iv_tanum = '3000003' iv_who = '2000002' iv_queue = 'PICK' iv_procty = '2010' iv_matnr = 'P-100' iv_quan = 8
                        iv_vlpla = '01-01-01' iv_vlenr = '800001' iv_nlpla = 'GI-ZONE' iv_nlenr = '800006' iv_minutes = 40
              CHANGING  cs_ewm = cs_ewm ).
    task_add( EXPORTING iv_tanum = '3000004' iv_who = '2000002' iv_queue = 'PICK' iv_procty = '2010' iv_matnr = 'P-300' iv_charg = 'B2602'
                        iv_quan = 6 iv_vlpla = '02-01-01' iv_nlpla = 'GI-ZONE' iv_nlenr = '800006' iv_minutes = 40
              CHANGING  cs_ewm = cs_ewm ).

    " the work of the queues
    task_add( EXPORTING iv_tanum = '100000001001' iv_who = '2000000101' iv_queue = 'INBOUND' iv_procty = '1010' iv_matnr = 'P-100' iv_quan = 20
                        iv_vlpla = 'GR-01' iv_vlenr = '112345678000000208' iv_nlpla = '01-05-01' iv_hu_task = abap_true iv_minutes = 35
              CHANGING  cs_ewm = cs_ewm ).
    task_add( EXPORTING iv_tanum = '100000001002' iv_who = '2000000101' iv_queue = 'INBOUND' iv_procty = '1010' iv_matnr = 'V-500' iv_quan = 10
                        iv_vlpla = 'GR-01' iv_vlenr = '112345678000000215' iv_nlpla = '01-06-01' iv_hu_task = abap_true iv_minutes = 33
              CHANGING  cs_ewm = cs_ewm ).
    task_add( EXPORTING iv_tanum = '100000001003' iv_who = '2000000102' iv_queue = 'INBOUND' iv_procty = '1010' iv_matnr = 'C-200'
                        iv_charg = 'B2024003' iv_quan = 15 iv_vlpla = 'GR-02' iv_vlenr = '112345678000000222' iv_nlpla = '05-01-04'
                        iv_hu_task = abap_true iv_minutes = 18
              CHANGING  cs_ewm = cs_ewm ).
    task_add( EXPORTING iv_tanum = '100000002001' iv_who = '2000000201' iv_queue = 'OUTBOUND' iv_procty = '2010' iv_matnr = 'R-300' iv_quan = 40
                        iv_vlpla = 'PICK-08' iv_nlpla = 'GI-ZONE' iv_minutes = 190
              CHANGING  cs_ewm = cs_ewm ).
    task_add( EXPORTING iv_tanum = '100000002002' iv_who = '2000000201' iv_queue = 'OUTBOUND' iv_procty = '2010' iv_matnr = 'V-500' iv_quan = 12
                        iv_vlpla = 'PICK-07' iv_nlpla = 'GI-ZONE' iv_minutes = 188
              CHANGING  cs_ewm = cs_ewm ).
    task_add( EXPORTING iv_tanum = '100000002003' iv_who = '2000000202' iv_queue = 'OUTBOUND' iv_procty = '2010' iv_matnr = 'P-100' iv_quan = 5
                        iv_vlpla = 'PICK-07' iv_nlpla = 'GI-ZONE' iv_minutes = 75
              CHANGING  cs_ewm = cs_ewm ).
    task_add( EXPORTING iv_tanum = '100000002004' iv_who = '2000000203' iv_queue = 'OUTBOUND' iv_procty = '2010' iv_matnr = 'C-200'
                        iv_charg = 'B2024001' iv_quan = '2.5' iv_vlpla = '05-01-02' iv_vlenr = '112345678000000101' iv_nlpla = 'GI-ZONE'
                        iv_minutes = 12
              CHANGING  cs_ewm = cs_ewm ).
    task_add( EXPORTING iv_tanum = '100000003001' iv_who = '2000000301' iv_queue = 'REPLEN' iv_procty = '3010' iv_matnr = 'P-100' iv_quan = 20
                        iv_vlpla = '01-02-03' iv_vlenr = '112345678000000017' iv_nlpla = 'PICK-07' iv_minutes = 1510
              CHANGING  cs_ewm = cs_ewm ).
    " not yet in a warehouse order
    task_add( EXPORTING iv_tanum = '100000003002' iv_queue = 'REPLEN' iv_procty = '3010' iv_matnr = 'V-500' iv_quan = 50
                        iv_vlpla = '03-01-04' iv_nlpla = 'PICK-08' iv_minutes = 95
              CHANGING  cs_ewm = cs_ewm ).

    " what the resources confirmed in this shift
    task_add( EXPORTING iv_tanum = '100000000901' iv_who = '2000000102' iv_queue = 'INBOUND' iv_procty = '1010' iv_matnr = 'P-100' iv_quan = 10
                        iv_vlpla = 'GR-01' iv_nlpla = '02-05-01' iv_minutes = 30 iv_confirmed = 4 iv_rsrc = 'FS01' iv_user = 'WORKER01'
              CHANGING  cs_ewm = cs_ewm ).
    task_add( EXPORTING iv_tanum = '100000000902' iv_queue = 'REPLEN' iv_procty = '9999' iv_matnr = 'V-500' iv_quan = 5
                        iv_vlpla = '02-03-01' iv_nlpla = 'GR-01' iv_minutes = 90 iv_confirmed = 47 iv_rsrc = 'FS02' iv_user = 'WORKER02'
              CHANGING  cs_ewm = cs_ewm ).
    task_add( EXPORTING iv_tanum = '100000000903' iv_who = '2000000202' iv_queue = 'OUTBOUND' iv_procty = '3010' iv_matnr = 'P-100' iv_quan = 6
                        iv_vlpla = '01-07-01' iv_nlpla = 'PICK-03' iv_minutes = 60 iv_confirmed = 2 iv_rsrc = 'RF01' iv_user = 'WORKER03'
              CHANGING  cs_ewm = cs_ewm ).
    task_add( EXPORTING iv_tanum = '100000000904' iv_queue = 'OUTBOUND' iv_procty = '3010' iv_matnr = 'V-500' iv_quan = 36
                        iv_vlpla = '01-08-01' iv_nlpla = 'PICK-07' iv_minutes = 45 iv_confirmed = 9
                        iv_rsrc = 'RF02' iv_user = 'WORKER04'
              CHANGING  cs_ewm = cs_ewm ).
    task_add( EXPORTING iv_tanum = '100000000905' iv_queue = 'OUTBOUND' iv_procty = '2010' iv_matnr = 'R-300' iv_quan = 20
                        iv_vlpla = 'PICK-08' iv_nlpla = 'GI-02' iv_minutes = 200 iv_confirmed = 125 iv_rsrc = 'FS03' iv_user = 'WORKER05'
              CHANGING  cs_ewm = cs_ewm ).

  ENDMETHOD.

  METHOD ewm_initial_deliveries.

    " at the packing station, with its two handling units
    dlv_add( EXPORTING iv_number = 1 iv_docno = '80000123' iv_ship_to = 'Customer 005' iv_days = 0 CHANGING cs_ewm = cs_ewm ).
    dlv_item_add( EXPORTING iv_docno = '80000123' iv_itemno = '10' iv_matnr = 'P-100' iv_quan = 6 CHANGING cs_ewm = cs_ewm ).
    dlv_item_add( EXPORTING iv_docno = '80000123' iv_itemno = '20' iv_matnr = 'R-300' iv_quan = 10 CHANGING cs_ewm = cs_ewm ).
    dlv_item_add( EXPORTING iv_docno = '80000123' iv_itemno = '30' iv_matnr = 'C-200' iv_charg = 'B2024002' iv_quan = 15 CHANGING cs_ewm = cs_ewm ).
    cs_ewm-t_hu_ref = VALUE #(
      doccat = 'PDO' docid = guid( iv_area = 5 iv_number = 1 )
      ( guid_hu = ewm_hu_get( is_ewm = cs_ewm iv_lgnum = c_ewm_lgnum iv_huident = '340063810000005020' )-guid_hu )
      ( guid_hu = ewm_hu_get( is_ewm = cs_ewm iv_lgnum = c_ewm_lgnum iv_huident = '340063810000005037' )-guid_hu ) ).

    " waiting for the driver
    dlv_add( EXPORTING iv_number = 2 iv_docno = '80004711' iv_ship_to = 'Customer 006' iv_days = 1 CHANGING cs_ewm = cs_ewm ).
    dlv_item_add( EXPORTING iv_docno = '80004711' iv_itemno = '10' iv_matnr = 'P-100' iv_quan = 12 CHANGING cs_ewm = cs_ewm ).
    dlv_item_add( EXPORTING iv_docno = '80004711' iv_itemno = '20' iv_matnr = 'V-500' iv_quan = 40 CHANGING cs_ewm = cs_ewm ).
    dlv_item_add( EXPORTING iv_docno = '80004711' iv_itemno = '30' iv_matnr = 'C-200' iv_charg = 'B2024001' iv_quan = '22.5' CHANGING cs_ewm = cs_ewm ).
    dlv_add( EXPORTING iv_number = 3 iv_docno = '80004712' iv_ship_to = 'Customer 007' iv_days = 1 CHANGING cs_ewm = cs_ewm ).
    dlv_item_add( EXPORTING iv_docno = '80004712' iv_itemno = '10' iv_matnr = 'R-300' iv_quan = 120 CHANGING cs_ewm = cs_ewm ).
    dlv_add( EXPORTING iv_number = 4 iv_docno = '80004713' iv_ship_to = 'Customer 008' iv_days = 0 CHANGING cs_ewm = cs_ewm ).
    dlv_item_add( EXPORTING iv_docno = '80004713' iv_itemno = '10' iv_matnr = 'S-400' iv_quan = 2 CHANGING cs_ewm = cs_ewm ).
    dlv_item_add( EXPORTING iv_docno = '80004713' iv_itemno = '20' iv_matnr = 'P-109' iv_quan = 4 CHANGING cs_ewm = cs_ewm ).
    dlv_add( EXPORTING iv_number = 5 iv_docno = '80004714' iv_ship_to = 'Customer 006' iv_days = 2 CHANGING cs_ewm = cs_ewm ).
    dlv_item_add( EXPORTING iv_docno = '80004714' iv_itemno = '10' iv_matnr = 'V-500' iv_quan = 8 CHANGING cs_ewm = cs_ewm ).

    ewm_initial_shipping( CHANGING cs_ewm = cs_ewm ).

    " customizing: the exception code of a quantity difference, the packing station,
    " the storage locations of the warehouse
    cs_ewm-t_exccode = VALUE #(
      ( lgnum = c_ewm_lgnum buscon = 'TPT' execstep = '02' exccode_int = 'DIFF' exccode = 'DIFF' )
      ( lgnum = c_ewm_lgnum buscon = 'TPT' execstep = '02' exccode_int = 'CHBD' exccode = 'CHBD' )
      ( lgnum = c_ewm_lgnum buscon = 'TPT' execstep = '02' exccode_int = 'CHHU' exccode = 'CHHU' ) ).
    cs_ewm-t_workst = VALUE #(
      ( lgnum = c_ewm_lgnum workstation = 'PACK' worksttyp = 'PACK' lgtyp = '8010' lgber = '0001' lgpla = 'PACK-01' procs = 'OB02' ) ).
    cs_ewm-t_stloc_map = VALUE #(
      ( plant = '1000' stge_loc = '0001' lgnum = c_ewm_lgnum avlgrp = '0001' )
      ( plant = '1000' stge_loc = '0002' lgnum = c_ewm_lgnum avlgrp = '0002' ) ).

  ENDMETHOD.

  METHOD ewm_initial_pi.

    DATA ls_item TYPE zabaputil_if_bus_ewm_pi=>ty_s_pi_item_read.

    " one document with three items: a product on a bin, a second product
    " on another bin, and a handling unit
    ls_item-data-doc_number        = '0000000000000000001'.
    ls_item-data-doc_year          = '2026'.
    ls_item-data-lgnum             = c_ewm_lgnum.
    ls_item-data-doc_status        = 'ACTI'.
    ls_item-data-loc_parent-lgnum  = c_ewm_lgnum.
    ls_item-data-loc_parent-lgtyp  = '0010'.

    ls_item-data-item_no           = '000001'.
    ls_item-data-loc_parent-lgpla  = 'A-01-01'.
    ls_item-data-stock_item-matid  = guid( iv_area = 0 iv_number = 101 ).
    INSERT ls_item INTO TABLE cs_ewm-t_pi_item.

    ls_item-data-item_no           = '000002'.
    ls_item-data-loc_parent-lgpla  = 'A-01-02'.
    ls_item-data-stock_item-matid  = guid( iv_area = 0 iv_number = 103 ).
    INSERT ls_item INTO TABLE cs_ewm-t_pi_item.

    ls_item-data-item_no           = '000003'.
    ls_item-data-loc_parent-lgpla  = 'A-01-03'.
    CLEAR ls_item-data-stock_item.
    ls_item-data-hu_item-huident   = '00000000001000000017'.
    ls_item-data-hu_item-lgnum_hu  = c_ewm_lgnum.
    INSERT ls_item INTO TABLE cs_ewm-t_pi_item.

    " a second document in the rack: a product, a handling unit, an item that
    " is counted already, and a bin that is counted as a whole
    CLEAR: ls_item-data-hu_item, ls_item-data-stock_item.
    ls_item-data-doc_number        = '0000000000004000001'.

    ls_item-data-item_no           = '000001'.
    ls_item-data-loc_parent-lgpla  = '02-01-01'.
    ls_item-data-stock_item-matid  = guid( iv_area = 0 iv_number = 104 ).
    INSERT ls_item INTO TABLE cs_ewm-t_pi_item.

    ls_item-data-item_no           = '000002'.
    ls_item-data-loc_parent-lgpla  = '02-01-02'.
    CLEAR ls_item-data-stock_item.
    ls_item-data-hu_item-huident   = '00000000000000800004'.
    ls_item-data-hu_item-lgnum_hu  = c_ewm_lgnum.
    INSERT ls_item INTO TABLE cs_ewm-t_pi_item.

    ls_item-data-item_no           = '000003'.
    ls_item-data-loc_parent-lgpla  = '01-01-04'.
    CLEAR ls_item-data-hu_item.
    ls_item-data-stock_item-matid  = guid( iv_area = 0 iv_number = 102 ).
    ls_item-data-doc_status        = 'COUN'.
    ls_item-data-count_user        = 'USER99'.
    INSERT ls_item INTO TABLE cs_ewm-t_pi_item.
    INSERT VALUE #( doc_number = ls_item-data-doc_number
                    doc_year   = ls_item-data-doc_year
                    item_no    = ls_item-data-item_no
                    quantity   = 60
                    unit       = 'PC' ) INTO TABLE cs_ewm-t_pi_count.

    ls_item-data-item_no           = '000004'.
    ls_item-data-loc_parent-lgpla  = '02-01-03'.
    CLEAR: ls_item-data-stock_item, ls_item-data-count_user.
    ls_item-data-doc_status        = 'ACTI'.
    INSERT ls_item INTO TABLE cs_ewm-t_pi_item.

  ENDMETHOD.

  METHOD hall_goods.

    " building and garden supplies on pallets, by the storage type of the hall they lie in:
    " 0040 bagged building materials, 0041 heavy goods, 0042 garden, 0043 tiles, wood,
    " paints and tools. The texts are German, as on the shelf labels of the hall
    result = VALUE #(
      ( matnr = 'B-1001' maktx = 'Tile adhesive, bag 25 kg' pieces = 40 length = 1200 width = 800 piece_h = '27.5'
        price = '9.80' demand = 900 xyz = 'X' zone = '0040' )
      ( matnr = 'B-1002' maktx = 'Screed mortar, bag 40 kg' pieces = 35 length = 1200 width = 800 piece_h = '30'
        price = '6.40' demand = 700 xyz = 'X' zone = '0040' )
      ( matnr = 'B-1003' maktx = 'Gypsum plaster, bag 30 kg' pieces = 40 length = 1200 width = 800 piece_h = '28'
        price = '8.90' demand = 300 xyz = 'Y' zone = '0040' )
      ( matnr = 'B-1004' maktx = 'Wood pellets, bag 15 kg' pieces = 66 length = 1200 width = 800 piece_h = '22'
        price = '5.20' demand = 1100 xyz = 'Y' season = 'W' zone = '0042' )
      ( matnr = 'B-1005' maktx = 'De-icing salt, bag 25 kg' pieces = 48 length = 1200 width = 800 piece_h = '22.5'
        price = '4.10' demand = 260 xyz = 'Z' season = 'F' zone = '0042' )
      ( matnr = 'B-1006' maktx = 'Cement CEM II, bag 25 kg' pieces = 56 length = 1200 width = 800 piece_h = '20'
        price = '5.60' demand = 1000 xyz = 'X' zone = '0040' )
      ( matnr = 'B-1007' maktx = 'Rapid-set concrete, bag 30 kg' pieces = 42 length = 1200 width = 800 piece_h = '25'
        price = '7.30' demand = 350 xyz = 'X' zone = '0040' )
      ( matnr = 'B-1008' maktx = 'Potting soil, bag 70 l' pieces = 39 length = 1200 width = 800 piece_h = '40'
        price = '4.90' demand = 600 xyz = 'Y' season = 'S' zone = '0042' )
      ( matnr = 'B-1009' maktx = 'Bark mulch, bag 60 l' pieces = 45 length = 1200 width = 800 piece_h = '36'
        price = '3.80' demand = 300 xyz = 'Z' season = 'S' zone = '0042' )
      ( matnr = 'B-1010' maktx = 'Lawn seed, box 10 kg' pieces = 60 length = 1200 width = 800 piece_h = '20'
        price = '39.00' demand = 80 xyz = 'Z' season = 'S' zone = '0042' )
      ( matnr = 'B-2001' maktx = 'Pipe insulation 22 mm, box' pieces = 24 length = 1200 width = 1000 piece_h = '75'
        price = '28.00' demand = 200 xyz = 'Y' zone = '0041' )
      ( matnr = 'B-2002' maktx = 'Sewer pipe DN 110, bundle' pieces = 20 length = 1200 width = 1000 piece_h = '50'
        price = '46.00' demand = 150 xyz = 'X' zone = '0041' )
      ( matnr = 'B-2003' maktx = 'Drainage pipe DN 100, roll' pieces = 12 length = 1200 width = 1000 piece_h = '150'
        price = '52.00' demand = 40 xyz = 'Y' zone = '0041' )
      ( matnr = 'B-2004' maktx = 'Mineral wool 100 mm, roll' pieces = 24 length = 1200 width = 1000 piece_h = '80'
        price = '31.00' demand = 500 xyz = 'Y' season = 'W' zone = '0041' )
      ( matnr = 'B-2005' maktx = 'Paving slab 40 x 40 cm' pieces = 120 length = 1200 width = 800 piece_h = '6.5'
        price = '2.90' demand = 1500 xyz = 'X' season = 'U' zone = '0041' )
      ( matnr = 'B-2006' maktx = 'Facing brick, pack of 50' pieces = 16 length = 1200 width = 1000 piece_h = '62.5'
        price = '34.00' demand = 60 xyz = 'Y' zone = '0041' )
      ( matnr = 'B-3001' maktx = 'Wall paint white, bucket 10 l' pieces = 44 length = 1200 width = 800 piece_h = '30'
        price = '29.00' demand = 600 xyz = 'X' zone = '0043' )
      ( matnr = 'B-3002' maktx = 'Primer, bucket 10 l' pieces = 44 length = 1200 width = 800 piece_h = '30'
        price = '24.00' demand = 250 xyz = 'Y' zone = '0043' )
      ( matnr = 'B-3003' maktx = 'Filler, bucket 5 kg' pieces = 96 length = 1200 width = 800 piece_h = '12.5'
        price = '9.50' demand = 400 xyz = 'X' zone = '0043' )
      ( matnr = 'B-3004' maktx = 'Wallpaper paste, box 5 kg' pieces = 80 length = 1200 width = 800 piece_h = '15'
        price = '7.90' demand = 120 xyz = 'Y' zone = '0043' )
      ( matnr = 'B-3005' maktx = 'Paint roller set, box' pieces = 60 length = 1200 width = 800 piece_h = '22'
        price = '12.00' demand = 90 xyz = 'Z' zone = '0043' )
      ( matnr = 'B-4001' maktx = 'Garden hose 25 m, box' pieces = 48 length = 1200 width = 800 piece_h = '30'
        price = '21.00' demand = 200 xyz = 'Y' season = 'U' zone = '0042' )
      ( matnr = 'B-4002' maktx = 'Rain barrel 300 l' pieces = 4 length = 1200 width = 1000 piece_h = '275'
        price = '59.00' demand = 20 xyz = 'Z' season = 'U' zone = '0042' )
      ( matnr = 'B-4003' maktx = 'Barbecue briquettes, bag 10 kg' pieces = 60 length = 1200 width = 800 piece_h = '25'
        price = '8.50' demand = 400 xyz = 'Z' season = 'U' zone = '0042' ) ).

    " bagged building materials and boards
    INSERT LINES OF VALUE ty_t_hall_good(
      zone = '0040'
      ( matnr = 'B-1011' maktx = 'Plaster mortar MG II, bag 30 kg' pieces = 40 piece_h = '27.5' price = '6.90' demand = 500 xyz = 'X' )
      ( matnr = 'B-1012' maktx = 'Masonry mortar, bag 25 kg' pieces = 48 piece_h = '22.5' price = '5.40' demand = 650 xyz = 'X' )
      ( matnr = 'B-1013' maktx = 'Grout grey, bag 25 kg' pieces = 48 piece_h = '22.5' price = '11.50' demand = 280 xyz = 'Y' )
      ( matnr = 'B-1014' maktx = 'Self-levelling compound, bag 25 kg' pieces = 48 piece_h = '22.5' price = '16.90' demand = 240 xyz = 'Y' )
      ( matnr = 'B-1015' maktx = 'Lime-cement plaster, bag 30 kg' pieces = 40 piece_h = '27.5' price = '7.20' demand = 320 xyz = 'Y' )
      ( matnr = 'B-1016' maktx = 'Dry concrete, bag 40 kg' pieces = 35 piece_h = '30' price = '5.90' demand = 950 xyz = 'X' )
      ( matnr = 'B-1017' maktx = 'Bonding primer, bag 15 kg' pieces = 60 piece_h = '20' price = '14.80' demand = 110 xyz = 'Z' )
      ( matnr = 'B-1018' maktx = 'Waterproofing slurry, bucket 20 kg' pieces = 33 piece_h = '36' price = '34.00' demand = 90 xyz = 'Z' )
      ( matnr = 'B-1019' maktx = 'Repair mortar, bucket 5 kg' pieces = 96 piece_h = '12.5' price = '13.90' demand = 140 xyz = 'Y' )
      ( matnr = 'B-1020' maktx = 'Mounting foam, box of 12 cans' pieces = 60 piece_h = '20' price = '79.00' demand = 60 xyz = 'Y' )
      ( matnr = 'B-1021' maktx = 'Plasterboard 12.5 mm, 2.0 x 1.25 m' pieces = 50 length = 1250 width = 2000 piece_h = '12.5'
        price = '4.20' demand = 1400 xyz = 'X' )
      ( matnr = 'B-1022' maktx = 'Flexible tile adhesive, bag 25 kg' pieces = 40 piece_h = '27.5' price = '18.50' demand = 420 xyz = 'X' )
      ( matnr = 'B-1023' maktx = 'Bitumen primer, bucket 10 l' pieces = 44 piece_h = '30' price = '27.00' demand = 70 xyz = 'Z' ) )
      INTO TABLE result.

    " heavy goods: stones, slabs, pipes and insulation
    INSERT LINES OF VALUE ty_t_hall_good(
      zone = '0041'
      ( matnr = 'B-2007' maktx = 'Aerated concrete block 62.5 x 25 x 17.5' pieces = 64 piece_h = '15.5' price = '3.40' demand = 1800 xyz = 'X' )
      ( matnr = 'B-2008' maktx = 'Sand-lime brick KS 2DF' pieces = 240 piece_h = '3.5' price = '0.65' demand = 6000 xyz = 'X' )
      ( matnr = 'B-2009' maktx = 'Concrete paver 20 x 10 x 8 cm' pieces = 480 piece_h = '1.7' price = '0.32' demand = 9000 xyz = 'X'
        season = 'U' )
      ( matnr = 'B-2010' maktx = 'Curb stone 100 x 25 x 8 cm' pieces = 36 piece_h = '22' price = '6.90' demand = 350 xyz = 'Y' season = 'U' )
      ( matnr = 'B-2011' maktx = 'Lawn edging stone 100 x 25 cm' pieces = 60 width = 800 piece_h = '13' price = '3.80' demand = 300 xyz = 'Y'
        season = 'S' )
      ( matnr = 'B-2012' maktx = 'Hollow block 50 x 24 cm' pieces = 40 piece_h = '25' price = '2.90' demand = 600 xyz = 'Y' )
      ( matnr = 'B-2013' maktx = 'Sewer pipe DN 160, bundle 2 m' pieces = 12 piece_h = '100' price = '19.50' demand = 120 xyz = 'Y' )
      ( matnr = 'B-2014' maktx = 'Manhole ring DN 1000' pieces = 1 width = 1200 piece_h = '500' price = '89.00' demand = 10 xyz = 'Z' )
      ( matnr = 'B-2015' maktx = 'Roof tile double trough, pack' pieces = 240 piece_h = '4.5' price = '1.35' demand = 2500 xyz = 'Y' )
      ( matnr = 'B-2016' maktx = 'Paving slab 30 x 30 cm grey' pieces = 160 width = 800 piece_h = '6' price = '1.90' demand = 1800 xyz = 'X'
        season = 'U' )
      ( matnr = 'B-2017' maktx = 'Insulation board EPS 100 mm, pack' pieces = 30 piece_h = '50' price = '22.00' demand = 400 xyz = 'Y' season = 'W' )
      ( matnr = 'B-2018' maktx = 'Clay block 36.5 cm' pieces = 40 piece_h = '31' price = '5.60' demand = 900 xyz = 'X' ) )
      INTO TABLE result.

    " garden
    INSERT LINES OF VALUE ty_t_hall_good(
      zone = '0042'
      ( matnr = 'B-4004' maktx = 'Lawn fertilizer, bag 20 kg' pieces = 50 piece_h = '18' price = '24.90' demand = 350 xyz = 'Z' season = 'S' )
      ( matnr = 'B-4005' maktx = 'Gravel 16-32 mm, bag 25 kg' pieces = 40 piece_h = '22.5' price = '3.90' demand = 700 xyz = 'Y' season = 'U' )
      ( matnr = 'B-4006' maktx = 'Decorative gravel white, bag 20 kg' pieces = 50 piece_h = '18' price = '6.50' demand = 260 xyz = 'Z' season = 'U' )
      ( matnr = 'B-4007' maktx = 'Raised bed soil, bag 50 l' pieces = 48 piece_h = '30' price = '7.90' demand = 300 xyz = 'Z' season = 'S' )
      ( matnr = 'B-4008' maktx = 'Lawn soil, bag 40 l' pieces = 60 piece_h = '25' price = '3.20' demand = 450 xyz = 'Y' season = 'S' )
      ( matnr = 'B-4009' maktx = 'Raised bed larch, kit' pieces = 6 width = 1000 piece_h = '150' price = '129.00' demand = 25 xyz = 'Z'
        season = 'S' )
      ( matnr = 'B-4010' maktx = 'Composter 400 l' pieces = 5 width = 1000 piece_h = '200' price = '49.00' demand = 30 xyz = 'Z' season = 'S' )
      ( matnr = 'B-4011' maktx = 'Garden bench, acacia' pieces = 4 width = 1000 piece_h = '230' price = '159.00' demand = 18 xyz = 'Z' season = 'U' )
      ( matnr = 'B-4012' maktx = 'Planter 60 cm, box' pieces = 24 piece_h = '60' price = '29.00' demand = 90 xyz = 'Z' season = 'U' )
      ( matnr = 'B-4013' maktx = 'Beech charcoal, bag 3 kg' pieces = 100 piece_h = '14' price = '6.50' demand = 600 xyz = 'Z' season = 'U' )
      ( matnr = 'B-4014' maktx = 'Pond liner 4 x 5 m, box' pieces = 30 piece_h = '30' price = '39.00' demand = 40 xyz = 'Z' season = 'S' )
      ( matnr = 'B-4015' maktx = 'Grit, bag 25 kg' pieces = 48 piece_h = '22.5' price = '5.90' demand = 400 xyz = 'Z' season = 'F' ) )
      INTO TABLE result.

    " tiles, wood - the long goods lie along the lane -, paints and tools
    INSERT LINES OF VALUE ty_t_hall_good(
      zone = '0043'
      ( matnr = 'B-3006' maktx = 'Facade paint, bucket 12.5 l' pieces = 32 piece_h = '37.5' price = '59.00' demand = 260 xyz = 'Y' season = 'U' )
      ( matnr = 'B-3007' maktx = 'Wood stain 2.5 l, box of 6 cans' pieces = 60 piece_h = '20' price = '74.00' demand = 110 xyz = 'Z' season = 'S' )
      ( matnr = 'B-3008' maktx = 'Deep primer, canister 10 l' pieces = 44 piece_h = '30' price = '16.00' demand = 200 xyz = 'Y' )
      ( matnr = 'B-5001' maktx = 'Porcelain stoneware 60 x 60 grey, box' pieces = 40 piece_h = '25' price = '32.00' demand = 500 xyz = 'X' )
      ( matnr = 'B-5002' maktx = 'Wall tile white 30 x 60, box' pieces = 56 piece_h = '20' price = '21.00' demand = 450 xyz = 'X' )
      ( matnr = 'B-5003' maktx = 'Patio slab 60 x 60 x 2 cm' pieces = 30 piece_h = '30' price = '39.00' demand = 220 xyz = 'Y' season = 'U' )
      ( matnr = 'B-5004' maktx = 'Mosaic tile 30 x 30, box' pieces = 80 piece_h = '12' price = '18.00' demand = 80 xyz = 'Z' )
      ( matnr = 'B-5005' maktx = 'Skirting tile 8 x 60, box' pieces = 100 piece_h = '10' price = '9.50' demand = 120 xyz = 'Y' )
      ( matnr = 'B-6001' maktx = 'Structural timber 60 x 120, 5 m' pieces = 40 width = 5000 piece_h = '30' price = '14.50' demand = 300 xyz = 'Y' )
      ( matnr = 'B-6002' maktx = 'OSB board 18 mm, 2.5 x 1.25 m' pieces = 50 length = 1250 width = 2500 piece_h = '18' price = '14.90' demand = 900
        xyz = 'X' )
      ( matnr = 'B-6003' maktx = 'Spruce profile board 19 x 96, pack 4 m' pieces = 50 width = 4000 piece_h = '25' price = '12.50' demand = 300 xyz = 'Y' )
      ( matnr = 'B-6004' maktx = 'Decking board WPC, 4 m' pieces = 60 width = 4000 piece_h = '25' price = '23.00' demand = 350 xyz = 'Y' season = 'U' )
      ( matnr = 'B-6005' maktx = 'Roof batten 30 x 50 mm, bundle 4 m' pieces = 30 width = 4000 piece_h = '30' price = '9.80' demand = 600 xyz = 'X' )
      ( matnr = 'B-6006' maktx = 'Chipboard 19 mm, 2.8 x 2.07 m' pieces = 40 length = 2070 width = 2800 piece_h = '19' price = '21.00' demand = 220
        xyz = 'Y' )
      ( matnr = 'B-7001' maktx = 'Wheelbarrow 100 l' pieces = 6 width = 1000 piece_h = '180' price = '69.00' demand = 60 xyz = 'Y' season = 'S' )
      ( matnr = 'B-7002' maktx = 'Mortar tub 90 l' pieces = 80 piece_h = '18' price = '7.50' demand = 180 xyz = 'Z' )
      ( matnr = 'B-7003' maktx = 'Fence base, concrete' pieces = 24 piece_h = '60' price = '9.00' demand = 40 xyz = 'Z' )
      ( matnr = 'B-7004' maktx = 'Work gloves, box of 120 pairs' pieces = 60 piece_h = '22' price = '96.00' demand = 80 xyz = 'X' )
      ( matnr = 'B-7005' maktx = 'Spade, box of 5' pieces = 40 piece_h = '30' price = '90.00' demand = 30 xyz = 'Z' ) )
      INTO TABLE result.

    " a pallet of 1200 mm across the lane, 800 mm along it - those of the heavy goods 1000
    LOOP AT result ASSIGNING FIELD-SYMBOL(<ls_good>) WHERE length = 0.
      <ls_good>-length = 1200.
      <ls_good>-width  = COND #( WHEN <ls_good>-width > 0 THEN <ls_good>-width
                                 WHEN <ls_good>-zone = '0041' THEN 1000
                                 ELSE 800 ).
    ENDLOOP.

  ENDMETHOD.

  METHOD next_random.

    " Lehmer with the modulus 2^16 + 1: the product stays within an integer
    IF cv_seed <= 0.
      cv_seed = 4711.
    ENDIF.
    cv_seed = ( cv_seed * 75 ) MOD 65537.
    result  = cv_seed MOD 100.

  ENDMETHOD.

  METHOD ewm_initial_hall.

    TYPES:
      "! a row of lanes: its aisle and storage type, the number of its first lane, the
      "! top left corner of the first lane and the pallet places one behind the other
      "! (MAXLE) - a place is 1.25 m deep
      BEGIN OF ty_s_row,
        aisle  TYPE c LENGTH 1,
        lgtyp  TYPE c LENGTH 4,
        first  TYPE i,
        x      TYPE i,
        y      TYPE i,
        places TYPE i,
      END OF ty_s_row.
    TYPES:
      "! a product of a storage type, once for every few lanes it needs
      BEGIN OF ty_s_slot,
        lgtyp TYPE c LENGTH 4,
        matnr TYPE c LENGTH 40,
      END OF ty_s_slot.
    TYPES:
      "! pallets of a product in a lane: the youngest came that many days ago, each one
      "! further back step days earlier; the one at position blocked is blocked stock
      BEGIN OF ty_s_fill,
        lgpla   TYPE c LENGTH 18,
        matnr   TYPE c LENGTH 40,
        count   TYPE i,
        days    TYPE i,
        step    TYPE i,
        blocked TYPE i,
      END OF ty_s_fill.
    DATA lt_row    TYPE STANDARD TABLE OF ty_s_row WITH EMPTY KEY.
    DATA lt_slot   TYPE STANDARD TABLE OF ty_s_slot WITH EMPTY KEY.
    DATA lt_fill   TYPE STANDARD TABLE OF ty_s_fill WITH EMPTY KEY.
    DATA lt_lane   TYPE STANDARD TABLE OF zabaputil_if_bus_ewm_bin=>ty_s_lagp WITH EMPTY KEY.
    DATA ls_fill   TYPE ty_s_fill.
    DATA ls_bin    TYPE zabaputil_if_bus_ewm_bin=>ty_s_lagp.
    DATA ls_hu     TYPE zabaputil_if_bus_ewm_hu=>ty_s_huhdr.
    DATA ls_quant  TYPE zabaputil_if_bus_ewm_stock=>ty_s_stock_mon.
    DATA lv_volume TYPE zabaputil_if_bus_ewm_hu=>ty_s_huhdr-n_volume.
    DATA lv_number TYPE i.
    DATA lv_days   TYPE i.
    DATA lv_lane   TYPE i.
    DATA lv_count  TYPE i.
    DATA lv_seed   TYPE i.
    DATA lv_cap    TYPE i.
    DATA lv_share  TYPE i.
    DATA lv_weight TYPE i.
    DATA lv_next   TYPE i.
    DATA lv_k      TYPE i.

    DATA(lt_good) = hall_goods( ).

    " ten rows of 24 lanes, 2.6 m wide, 3 m apart, with a cross aisle after the 12th:
    " the rows A to E left of the main aisle, F to J right of it, the goods receipt
    " doors on the left wall, the goods issue doors on the right one. A row is filled
    " from the aisle below it; the aisles are six metres wide
    lt_row = VALUE #(
      ( aisle = 'A' lgtyp = '0040' first = 4001 x = 18  y = 6  places = 5 )
      ( aisle = 'B' lgtyp = '0040' first = 4101 x = 18  y = 19 places = 4 )
      ( aisle = 'C' lgtyp = '0040' first = 4201 x = 18  y = 32 places = 4 )
      ( aisle = 'D' lgtyp = '0041' first = 4301 x = 18  y = 46 places = 4 )
      ( aisle = 'E' lgtyp = '0041' first = 4401 x = 18  y = 59 places = 4 )
      ( aisle = 'F' lgtyp = '0042' first = 4501 x = 102 y = 6  places = 4 )
      ( aisle = 'G' lgtyp = '0042' first = 4601 x = 102 y = 19 places = 4 )
      ( aisle = 'H' lgtyp = '0043' first = 4701 x = 102 y = 32 places = 5 )
      ( aisle = 'I' lgtyp = '0043' first = 4801 x = 102 y = 46 places = 4 )
      ( aisle = 'J' lgtyp = '0043' first = 4901 x = 102 y = 59 places = 4 ) ).
    LOOP AT lt_row INTO DATA(ls_row).
      DO 24 TIMES.
        lv_lane = ls_row-first + sy-index - 1.
        bin_add( EXPORTING iv_lgpla = |{ lv_lane }|
                           iv_lgtyp = ls_row-lgtyp
                           iv_x     = ls_row-x + ( sy-index - 1 ) * 3 + COND i( WHEN sy-index > 12 THEN 4 ELSE 0 )
                           iv_y     = ls_row-y
                 CHANGING  cs_ewm   = cs_ewm ).
        ASSIGN cs_ewm-t_bin[ lines( cs_ewm-t_bin ) ] TO FIELD-SYMBOL(<ls_lane>).
        <ls_lane>-aisle = ls_row-aisle.
        <ls_lane>-maxle = ls_row-places.
        " lanes locked for putaway and removal: an empty one, and two with stock
        IF <ls_lane>-lgpla = '4307' OR <ls_lane>-lgpla = '4612' OR <ls_lane>-lgpla = '4819'.
          <ls_lane>-skzue = abap_true.
          <ls_lane>-skzua = abap_true.
        ENDIF.
        INSERT <ls_lane> INTO TABLE lt_lane.
      ENDDO.
    ENDLOOP.

    " the dock doors: goods receipt on the left wall, goods issue on the right one
    DO 12 TIMES.
      bin_add( EXPORTING iv_lgpla = |DOOR-{ sy-index DIV 10 }{ sy-index MOD 10 }|
                         iv_lgtyp = '9040'
                         iv_x     = COND #( WHEN sy-index <= 6 THEN 3 ELSE 195 )
                         iv_y     = 10 + ( ( sy-index - 1 ) MOD 6 ) * 11
               CHANGING  cs_ewm   = cs_ewm ).
    ENDDO.

    " which product goes into which lanes: those of a storage type in turn, a product
    " that goes out by many pallets a month more often, its lanes side by side
    LOOP AT lt_good INTO DATA(ls_good).
      lv_weight = nmin( val1 = 4
                        val2 = 1 + ( ls_good-demand DIV ls_good-pieces ) DIV 8 ).
      DO lv_weight TIMES.
        INSERT VALUE #( lgtyp = ls_good-zone
                        matnr = ls_good-matnr ) INTO TABLE lt_slot.
      ENDDO.
    ENDLOOP.

    " every eleventh lane is empty, every seventeenth holds more than it can, every
    " thirteenth was not touched for three months; now and then a blocked pallet or a
    " few pallets of a second product in front
    LOOP AT lt_lane INTO ls_bin.

      lv_k = sy-tabix.
      DATA(lv_r) = next_random( CHANGING cv_seed = lv_seed ).
      IF lv_k MOD 11 = 6 OR ls_bin-lgpla = '4307'.
        CONTINUE.
      ENDIF.

      " the next product of the storage type that has room in the lane - long goods
      " need a deep one
      CLEAR ls_fill.
      DO lines( lt_slot ) TIMES.
        lv_next = lv_next MOD lines( lt_slot ) + 1.
        DATA(ls_slot) = lt_slot[ lv_next ].
        IF ls_slot-lgtyp <> ls_bin-lgtyp.
          CONTINUE.
        ENDIF.
        ls_good = lt_good[ matnr = ls_slot-matnr ].
        lv_cap = hall_capacity( is_good  = ls_good
                                iv_depth = ls_bin-maxle * 1250 ).
        IF lv_cap >= 4.
          ls_fill-matnr = ls_good-matnr.
          EXIT.
        ENDIF.
      ENDDO.
      IF ls_fill-matnr IS INITIAL.
        CONTINUE.
      ENDIF.

      lv_share = COND #( WHEN lv_r < 16 THEN 4 + lv_r
                         WHEN lv_r < 45 THEN 15 + lv_r
                         ELSE 35 + lv_r / 2 ).
      ls_fill-lgpla = ls_bin-lgpla.
      ls_fill-count = COND #( WHEN lv_k MOD 17 = 9 THEN lv_cap + 1 + lv_r MOD 3
                              ELSE nmax( val1 = 1
                                         val2 = lv_cap * lv_share / 100 ) ).
      lv_weight = 1 + ( ls_good-demand DIV ls_good-pieces ) DIV 8.
      IF lv_k MOD 13 = 4.
        ls_fill-days = 92 + lv_r.
        ls_fill-step = 3 + lv_r MOD 4.
      ELSEIF lv_weight >= 3.
        ls_fill-days = lv_r MOD 3.
        ls_fill-step = 1.
      ELSEIF lv_weight = 2.
        ls_fill-days = 1 + lv_r MOD 6.
        ls_fill-step = 2.
      ELSE.
        ls_fill-days = 5 + lv_r MOD 30.
        ls_fill-step = 4 + lv_r MOD 5.
      ENDIF.
      ls_fill-blocked = COND #( WHEN lv_k MOD 29 = 15 THEN 2 ELSE 0 ).
      INSERT ls_fill INTO TABLE lt_fill.

      IF lv_k MOD 41 = 22.
        DATA(lv_other) = lv_next.
        DO lines( lt_slot ) TIMES.
          lv_other = lv_other MOD lines( lt_slot ) + 1.
          IF lt_slot[ lv_other ]-matnr <> ls_fill-matnr AND lt_slot[ lv_other ]-lgtyp = ls_bin-lgtyp.
            INSERT VALUE #( lgpla = ls_bin-lgpla
                            matnr = lt_slot[ lv_other ]-matnr
                            count = 3
                            days  = 0
                            step  = 1 ) INTO TABLE lt_fill.
            EXIT.
          ENDIF.
        ENDDO.
      ENDIF.

    ENDLOOP.

    TYPES:
      BEGIN OF ty_s_time,
        days  TYPE i,
        stamp TYPE zabaputil_if_bus_ewm_stock=>ty_s_stock_mon-wdatu,
      END OF ty_s_time.
    DATA lt_time    TYPE HASHED TABLE OF ty_s_time WITH UNIQUE KEY days.
    DATA lv_huident TYPE n LENGTH 20.

    DATA(lv_today)   = zabaputil_cl_util_util_context=>time_get_utc_now( )-date.
    DATA(lv_created) = ewm_time( 600 ).
    DATA(lv_pmat)    = guid( iv_area   = 0
                             iv_number = 204 ).

    " built row by row, not with hu_add( ) and quant_add( ): they look every handling
    " unit up, and these are many
    LOOP AT lt_fill INTO ls_fill.

      ls_bin = lt_lane[ lgpla = ls_fill-lgpla ].
      ls_good = lt_good[ matnr = ls_fill-matnr ].
      DATA(ls_product) = ewm_product_get( is_ewm   = cs_ewm
                                          iv_matnr = ls_fill-matnr ).
      lv_volume = ls_good-length * ls_good-width * ls_good-piece_h * ls_good-pieces / 1000000000.

      DO ls_fill-count TIMES.

        lv_number = lv_number + 1.
        lv_count  = sy-index.
        lv_days   = ls_fill-days + ( ls_fill-count - lv_count ) * ls_fill-step.

        CLEAR ls_hu.
        ls_hu-guid_hu    = guid( iv_area   = 2
                                 iv_number = lines( cs_ewm-t_hu ) + 1 ).
        lv_huident       = 900000000 + lv_number.
        ls_hu-huident    = lv_huident.
        ls_hu-lgnum      = c_ewm_lgnum.
        ls_hu-lgtyp      = ls_bin-lgtyp.
        ls_hu-lgber      = ls_bin-lgber.
        ls_hu-lgpla      = ls_bin-lgpla.
        ls_hu-top        = abap_true.
        ls_hu-bottom     = abap_true.
        ls_hu-hutyp      = 'E1'.
        ls_hu-pmat_guid  = lv_pmat.
        ls_hu-unit_gw    = 'KG'.
        ls_hu-unit_tw    = 'KG'.
        ls_hu-g_volume   = lv_volume.
        ls_hu-n_volume   = lv_volume.
        ls_hu-unit_gv    = 'M3'.
        ls_hu-created_by = 'USER99'.
        ls_hu-created_at = lv_created.
        INSERT ls_hu INTO TABLE cs_ewm-t_hu.

        CLEAR ls_quant.
        ls_quant-lgnum         = c_ewm_lgnum.
        ls_quant-matid         = ls_product-matid.
        ls_quant-matnr         = ls_product-matnr.
        ls_quant-maktx         = ls_product-maktx.
        ls_quant-meins         = ls_product-meins.
        ls_quant-altme         = ls_product-meins.
        ls_quant-cat           = COND #( WHEN lv_count = ls_fill-blocked THEN 'B6' ELSE 'F2' ).
        ls_quant-owner         = '1000'.
        ls_quant-owner_role    = 'BP'.
        ls_quant-entitled      = '1000'.
        ls_quant-entitled_role = 'BP'.
        " the time stamp of a day once: many pallets share it
        READ TABLE lt_time INTO DATA(ls_time) WITH TABLE KEY days = lv_days.
        IF sy-subrc <> 0.
          ls_time = VALUE #( days  = lv_days
                             stamp = ewm_time( lv_days * 1440 ) ).
          INSERT ls_time INTO TABLE lt_time.
        ENDIF.
        ls_quant-wdatu         = ls_time-stamp.
        ls_quant-ui_wdatu      = lv_today - lv_days.
        ls_quant-huident       = ls_hu-huident.
        ls_quant-guid_parent   = ls_hu-guid_hu.
        ls_quant-lgtyp         = ls_bin-lgtyp.
        ls_quant-lgpla         = ls_bin-lgpla.
        ls_quant-guid_stock    = ewm_guid_next( CHANGING cs_ewm = cs_ewm ).
        ls_quant-quan          = ls_good-pieces.
        ls_quant-quana         = ls_good-pieces.
        INSERT ls_quant INTO TABLE cs_ewm-t_quant.

      ENDDO.

    ENDLOOP.

  ENDMETHOD.

  METHOD hall_capacity.

    DATA lv_stack  TYPE p LENGTH 9 DECIMALS 3.
    DATA lv_pallet TYPE p LENGTH 9 DECIMALS 3.
    DATA lv_across TYPE i.
    DATA lv_deep   TYPE i.
    CONSTANTS c_stack_max TYPE p LENGTH 9 DECIMALS 3 VALUE '4.5'.
    CONSTANTS c_pallet    TYPE p LENGTH 9 DECIMALS 3 VALUE '0.15'.

    " as the warehouse monitor counts a lane: pallets across, behind each other, and on
    " top of each other up to three times the pallet's width, at most 4.5 m
    lv_across = nmax( val1 = 1
                      val2 = 2600 DIV is_good-length ).
    lv_deep   = iv_depth DIV is_good-width.
    lv_stack  = is_good-width * 3.
    lv_stack  = round( val = nmin( val1 = lv_stack / 1000
                                   val2 = c_stack_max )
                       dec = 1 ).
    lv_pallet = is_good-piece_h * is_good-pieces / 1000 + c_pallet.
    result = lv_across * lv_deep * ceil( lv_stack / lv_pallet ).

  ENDMETHOD.

  METHOD ewm_initial_hall_work.

    TYPES:
      "! a forklift of the hall: who drives it, how many tasks it confirmed in this
      "! shift, the minutes between two of them and since its last one
      BEGIN OF ty_s_fork,
        rsrc  TYPE c LENGTH 18,
        user  TYPE c LENGTH 12,
        tasks TYPE i,
        every TYPE i,
        last  TYPE i,
      END OF ty_s_fork.
    DATA lt_fork      TYPE STANDARD TABLE OF ty_s_fork WITH EMPTY KEY.
    DATA lt_lane_mat  TYPE SORTED TABLE OF ty_s_hall_lane WITH UNIQUE KEY lgpla.
    DATA lt_stocked   TYPE ty_t_hall_lane.
    DATA lt_empty     TYPE ty_t_hall_lane.
    DATA ls_lane      TYPE ty_s_hall_lane.
    DATA lv_seed      TYPE i.
    DATA lv_r         TYPE i.
    DATA lv_door      TYPE i.
    DATA lv_task      TYPE i.
    DATA lv_open      TYPE i.
    DATA lv_index     TYPE i.
    DATA lv_confirmed TYPE i.
    DATA lv_out       TYPE abap_bool.
    DATA lv_from      TYPE string.
    DATA lv_to        TYPE string.
    DATA lv_tanum     TYPE n LENGTH 12.
    DATA lv_who       TYPE n LENGTH 10.
    DATA lv_procty    TYPE c LENGTH 4.
    DATA lv_user      TYPE c LENGTH 12.

    DATA(lt_good) = hall_goods( ).

    " the lanes with stock, the product at their back, and the empty ones
    LOOP AT cs_ewm-t_quant INTO DATA(ls_quant) WHERE lgnum = c_ewm_lgnum AND lgtyp >= '0040' AND lgtyp <= '0043'.
      INSERT VALUE #( lgpla = ls_quant-lgpla
                      matnr = ls_quant-matnr ) INTO TABLE lt_lane_mat.
    ENDLOOP.
    LOOP AT cs_ewm-t_bin INTO DATA(ls_bin) WHERE lgnum = c_ewm_lgnum AND lgtyp >= '0040' AND lgtyp <= '0043'
                                              AND skzue = abap_false.
      READ TABLE lt_lane_mat INTO ls_lane WITH KEY lgpla = ls_bin-lgpla.
      IF sy-subrc = 0.
        INSERT ls_lane INTO TABLE lt_stocked.
      ELSE.
        INSERT VALUE #( lgpla = ls_bin-lgpla ) INTO TABLE lt_empty.
      ENDIF.
    ENDLOOP.

    " ten forklifts in the hall - two nobody is logged on to any more, one standing
    " idle -, and the pickers of the picking area
    lt_fork = VALUE #(
      ( rsrc = 'FS04' user = 'WORKER06' tasks = 26 every = 17 last = 4 )
      ( rsrc = 'FS05' user = 'WORKER07' tasks = 24 every = 19 last = 9 )
      ( rsrc = 'FS06' tasks = 8  every = 20 last = 290 )
      ( rsrc = 'FS07' user = 'WORKER09' tasks = 25 every = 18 last = 2 )
      ( rsrc = 'FS08' user = 'WORKER10' tasks = 22 every = 20 last = 12 )
      ( rsrc = 'FS09' user = 'WORKER11' tasks = 18 every = 22 last = 48 )
      ( rsrc = 'FS10' user = 'WORKER12' tasks = 24 every = 19 last = 6 )
      ( rsrc = 'FS11' tasks = 6  every = 25 last = 320 )
      ( rsrc = 'FS12' user = 'WORKER13' tasks = 21 every = 21 last = 15 )
      ( rsrc = 'FS13' user = 'WORKER14' tasks = 12 every = 15 last = 3 ) ).
    LOOP AT lt_fork INTO DATA(ls_fork).
      INSERT VALUE #( lgnum     = c_ewm_lgnum
                      rsrc      = ls_fork-rsrc
                      rsrc_type = 'FORK'
                      rsrc_grp  = 'G3'
                      queue     = 'BLOCK'
                      user_name = ls_fork-user ) INTO TABLE cs_ewm-t_rsrc.
    ENDLOOP.
    INSERT LINES OF VALUE zabaputil_if_bus_ewm_rsrc=>ty_t_rsrc(
      lgnum = c_ewm_lgnum rsrc_type = 'HAND' rsrc_grp = 'G2' queue = 'OUTBOUND'
      ( rsrc = 'RF04' user_name = 'WORKER08' actual_bin = 'PICK-05' )
      ( rsrc = 'RF05' user_name = 'WORKER15' actual_bin = 'PICK-02' )
      ( rsrc = 'RF06' user_name = 'WORKER16' actual_bin = 'PICK-06' )
      ( rsrc = 'RF07' actual_bin = 'PICK-01' ) )
      INTO TABLE cs_ewm-t_rsrc.

    " the shift of the forklifts: pallets out of the lanes to the goods issue doors, and
    " in from the goods receipt doors, one every quarter of an hour or so, a few with a
    " difference; a forklift stands where it confirmed last
    LOOP AT lt_fork INTO ls_fork.
      DO ls_fork-tasks TIMES.
        lv_index = sy-index.
        lv_task  = lv_task + 1.
        lv_r     = next_random( CHANGING cv_seed = lv_seed ).
        ls_lane  = lt_stocked[ lv_r * lines( lt_stocked ) DIV 100 + 1 ].
        lv_out   = xsdbool( lv_task MOD 3 <> 0 ).
        lv_door  = next_random( CHANGING cv_seed = lv_seed ) MOD 6 + COND i( WHEN lv_out = abap_true THEN 7 ELSE 1 ).
        lv_from  = COND #( WHEN lv_out = abap_true THEN ls_lane-lgpla ELSE |DOOR-{ lv_door DIV 10 }{ lv_door MOD 10 }| ).
        lv_to    = COND #( WHEN lv_out = abap_true THEN |DOOR-{ lv_door DIV 10 }{ lv_door MOD 10 }| ELSE ls_lane-lgpla ).
        lv_confirmed = ls_fork-last + ( ls_fork-tasks - lv_index ) * ls_fork-every.
        lv_tanum = '100000005000'.
        lv_tanum = lv_tanum + lv_task.
        lv_procty = COND #( WHEN lv_out = abap_true THEN '2010' ELSE '1010' ).
        lv_user   = COND #( WHEN ls_fork-user IS INITIAL THEN 'WORKER05' ELSE ls_fork-user ).
        task_add( EXPORTING iv_tanum     = lv_tanum
                            iv_queue     = 'BLOCK'
                            iv_procty    = lv_procty
                            iv_matnr     = ls_lane-matnr
                            iv_quan      = CONV ty_ewm_quan( lt_good[ matnr = ls_lane-matnr ]-pieces )
                            iv_vlpla     = lv_from
                            iv_nlpla     = lv_to
                            iv_hu_task   = abap_true
                            iv_minutes   = lv_confirmed + 8 + lv_r MOD 10
                            iv_confirmed = lv_confirmed
                            iv_rsrc      = ls_fork-rsrc
                            iv_user      = lv_user
                            iv_diff      = COND #( WHEN lv_task = 7 OR lv_task = 61 OR lv_task = 140 THEN 2 ELSE 0 )
                  CHANGING  cs_ewm       = cs_ewm ).
        IF lv_index = ls_fork-tasks.
          LOOP AT cs_ewm-t_rsrc ASSIGNING FIELD-SYMBOL(<ls_rsrc>) WHERE lgnum = c_ewm_lgnum AND rsrc = ls_fork-rsrc.
            <ls_rsrc>-actual_bin = lv_to.
          ENDLOOP.
        ENDIF.
      ENDDO.
    ENDLOOP.

    " the pickers: cartons out of the picking area into the goods issue zone
    DATA(lt_pick) = VALUE string_table( ( `P-100` ) ( `V-500` ) ( `R-300` ) ).
    LOOP AT cs_ewm-t_rsrc INTO DATA(ls_picker) WHERE lgnum = c_ewm_lgnum AND rsrc_type = 'HAND' AND rsrc >= 'RF04'
                                                 AND user_name IS NOT INITIAL.
      DO 14 TIMES.
        lv_index = sy-index.
        lv_task  = lv_task + 1.
        lv_r     = next_random( CHANGING cv_seed = lv_seed ).
        lv_tanum = '100000007000'.
        lv_tanum = lv_tanum + lv_task.
        task_add( EXPORTING iv_tanum     = lv_tanum
                            iv_queue     = 'OUTBOUND'
                            iv_procty    = '2010'
                            iv_matnr     = lt_pick[ lv_r MOD 3 + 1 ]
                            iv_quan      = 1 + lv_r MOD 6
                            iv_vlpla     = |PICK-0{ lv_r MOD 8 + 1 }|
                            iv_nlpla     = 'GI-ZONE'
                            iv_minutes   = 20 + ( 14 - lv_index ) * 12
                            iv_confirmed = 5 + ( 14 - lv_index ) * 12 + lv_r MOD 4
                            iv_rsrc      = ls_picker-rsrc
                            iv_user      = ls_picker-user_name
                  CHANGING  cs_ewm       = cs_ewm ).
      ENDDO.
    ENDLOOP.

    " what is still to be driven: an order of every forklift at work with two pallets,
    " three orders nobody took yet, and a truck at door 1 to be unloaded
    lv_who = '2000000400'.
    LOOP AT lt_fork INTO ls_fork WHERE user IS NOT INITIAL AND last < 30.
      lv_who = lv_who + 1.
      who_add( EXPORTING iv_who     = lv_who
                         iv_queue   = 'BLOCK'
                         iv_rsrc    = ls_fork-rsrc
                         iv_minutes = 5 + sy-tabix * 3
               CHANGING  cs_ewm     = cs_ewm ).
      DO 2 TIMES.
        hall_task_open( EXPORTING iv_who   = lv_who
                                  iv_in    = xsdbool( sy-index = 2 AND lv_who MOD 2 = 0 )
                                  it_lane  = lt_stocked
                                  it_good  = lt_good
                        CHANGING  cv_open  = lv_open
                                  cv_seed  = lv_seed
                                  cs_ewm   = cs_ewm ).
      ENDDO.
    ENDLOOP.
    lv_who = '2000000420'.
    DO 3 TIMES.
      lv_who = lv_who + 1.
      who_add( EXPORTING iv_who     = lv_who
                         iv_queue   = 'BLOCK'
                         iv_minutes = 4 + sy-index * 7
               CHANGING  cs_ewm     = cs_ewm ).
      DO 2 TIMES.
        hall_task_open( EXPORTING iv_who   = lv_who
                                  iv_in    = abap_false
                                  it_lane  = lt_stocked
                                  it_good  = lt_good
                        CHANGING  cv_open  = lv_open
                                  cv_seed  = lv_seed
                                  cs_ewm   = cs_ewm ).
      ENDDO.
    ENDDO.
    DO 2 TIMES.
      lv_open  = lv_open + 1.
      lv_tanum = '100000006000'.
      lv_tanum = lv_tanum + lv_open.
      task_add( EXPORTING iv_tanum   = lv_tanum
                          iv_queue   = 'BLOCK'
                          iv_procty  = '1010'
                          iv_matnr   = 'B-1002'
                          iv_quan    = 35
                          iv_vlpla   = 'DOOR-01'
                          iv_nlpla   = lt_empty[ sy-index ]-lgpla
                          iv_hu_task = abap_true
                          iv_minutes = 5
                CHANGING  cs_ewm     = cs_ewm ).
    ENDDO.

  ENDMETHOD.

  METHOD hall_task_open.

    DATA lv_tanum  TYPE n LENGTH 12.
    DATA lv_door   TYPE i.
    DATA lv_procty TYPE c LENGTH 4.

    " out of a lane to a goods issue door, or in from a goods receipt door
    DATA(lv_r)    = next_random( CHANGING cv_seed = cv_seed ).
    DATA(ls_lane) = it_lane[ lv_r * lines( it_lane ) DIV 100 + 1 ].
    lv_door = next_random( CHANGING cv_seed = cv_seed ) MOD 6 + COND i( WHEN iv_in = abap_true THEN 1 ELSE 7 ).
    DATA(lv_door_bin) = |DOOR-{ lv_door DIV 10 }{ lv_door MOD 10 }|.

    cv_open  = cv_open + 1.
    lv_tanum = '100000006000'.
    lv_tanum = lv_tanum + cv_open.
    lv_procty = COND #( WHEN iv_in = abap_true THEN '1010' ELSE '2010' ).
    task_add( EXPORTING iv_tanum   = lv_tanum
                        iv_who     = iv_who
                        iv_queue   = 'BLOCK'
                        iv_procty  = lv_procty
                        iv_matnr   = ls_lane-matnr
                        iv_quan    = CONV ty_ewm_quan( VALUE #( it_good[ matnr = ls_lane-matnr ]-pieces OPTIONAL ) )
                        iv_vlpla   = COND #( WHEN iv_in = abap_true THEN lv_door_bin ELSE ls_lane-lgpla )
                        iv_nlpla   = COND #( WHEN iv_in = abap_true THEN ls_lane-lgpla ELSE lv_door_bin )
                        iv_hu_task = abap_true
                        iv_minutes = 3 + lv_r MOD 40
              CHANGING  cs_ewm     = cs_ewm ).

  ENDMETHOD.

  METHOD ewm_initial_master.

    DATA lv_today TYPE d.
    DATA lv_vbeln TYPE n LENGTH 10.
    DATA lv_price TYPE zabaputil_if_bus_mm_mat=>ty_s_valuation-stprs.

    DATA(lt_good) = hall_goods( ).

    " a pallet of the hall with its size in mm: the length lies across a lane, the width
    " along it, the height is that of the goods; a carton of bolts holds a hundred
    LOOP AT lt_good INTO DATA(ls_good).
      INSERT VALUE #( matnr = ls_good-matnr
                      meinh = 'PAL'
                      umrez = ls_good-pieces
                      umren = 1
                      laeng = ls_good-length
                      breit = ls_good-width
                      hoehe = ls_good-piece_h * ls_good-pieces
                      meabm = 'MM'
                      volum = ls_good-length * ls_good-width * ls_good-piece_h * ls_good-pieces / 1000000000
                      voleh = 'M3' ) INTO TABLE cs_ewm-t_marm.
    ENDLOOP.
    INSERT VALUE #( matnr = 'P-200' meinh = 'KAR' umrez = 100 umren = 1 ) INTO TABLE cs_ewm-t_marm.

    " everything in plant 1000 of warehouse W100; company code 1000 in EUR. Every third
    " product of the hall has the moving average price, the bricks a price per 100
    cs_ewm-t_valuation = VALUE #(
      waers = 'EUR' bwkey = '1000'
      ( matnr = 'P-100' vprsv = 'S' stprs = '185.00' peinh = 1 )
      ( matnr = 'P-200' vprsv = 'S' stprs = '12.50' peinh = 100 )
      ( matnr = 'C-200' vprsv = 'V' verpr = '8.40' peinh = 1 )
      ( matnr = 'P-300' vprsv = 'S' stprs = '14.90' peinh = 1 )
      ( matnr = 'V-500' vprsv = 'S' stprs = '64.00' peinh = 1 )
      ( matnr = 'R-300' vprsv = 'V' verpr = '7.80' peinh = 1 )
      ( matnr = 'S-400' vprsv = 'S' stprs = '2450.00' peinh = 1 )
      ( matnr = 'P-109' vprsv = 'S' stprs = '310.00' peinh = 1 ) ).
    LOOP AT lt_good INTO ls_good.
      IF ls_good-matnr = 'B-2006'.
        lv_price = ls_good-price * 100.
        INSERT VALUE #( matnr = ls_good-matnr bwkey = '1000' vprsv = 'S' stprs = lv_price peinh = 100 waers = 'EUR' )
               INTO TABLE cs_ewm-t_valuation.
      ELSEIF sy-tabix MOD 3 = 0.
        INSERT VALUE #( matnr = ls_good-matnr bwkey = '1000' vprsv = 'V' verpr = ls_good-price
                        stprs = ls_good-price - '0.10' peinh = 1 waers = 'EUR' ) INTO TABLE cs_ewm-t_valuation.
      ELSE.
        INSERT VALUE #( matnr = ls_good-matnr bwkey = '1000' vprsv = 'S' stprs = ls_good-price peinh = 1 waers = 'EUR' )
               INTO TABLE cs_ewm-t_valuation.
      ENDIF.
    ENDLOOP.

    " the size and the weight of a bag in the configuration of three products of the hall;
    " the fourth has none
    cs_ewm-t_config = VALUE #(
      werks = '1000'
      ( matnr = 'B-1001' atnam = 'BAG_LENGTH_MM' atflv = 600 )
      ( matnr = 'B-1001' atnam = 'BAG_WIDTH_MM' atflv = 400 )
      ( matnr = 'B-1001' atnam = 'BAG_HEIGHT_MM' atflv = '110' )
      ( matnr = 'B-1001' atnam = 'BAG_WEIGHT_KG' atflv = 25 )
      ( matnr = 'B-1002' atnam = 'BAG_LENGTH_MM' atflv = 650 )
      ( matnr = 'B-1002' atnam = 'BAG_WIDTH_MM' atflv = 420 )
      ( matnr = 'B-1002' atnam = 'BAG_HEIGHT_MM' atflv = 120 )
      ( matnr = 'B-1006' atnam = 'BAG_LENGTH_MM' atflv = 600 )
      ( matnr = 'B-1006' atnam = 'BAG_WIDTH_MM' atflv = 400 )
      ( matnr = 'B-1006' atnam = 'BAG_HEIGHT_MM' atflv = 100 ) ).

    " the deliveries of the next weeks out of the hall, and one of the rack
    lv_today = zabaputil_cl_util_util_context=>time_get_utc_now( )-date.
    cs_ewm-t_open_item = VALUE #(
      werks = '1000' lgnum = c_ewm_lgnum voleh = 'M3'
      ( vbeln = '0080001001' posnr = 10 matnr = 'B-1001' wadat = lv_today + 1  volum = '3.168' )
      ( vbeln = '0080001001' posnr = 20 matnr = 'B-1006' wadat = lv_today + 1  volum = '2.150' )
      ( vbeln = '0080001002' posnr = 10 matnr = 'B-2005' wadat = lv_today + 2  volum = '4.493' )
      ( vbeln = '0080001003' posnr = 10 matnr = 'B-3001' wadat = lv_today + 3  volum = '0' )
      ( vbeln = '0080001004' posnr = 10 matnr = 'B-1004' wadat = lv_today + 4  volum = '6.970' )
      ( vbeln = '0080001004' posnr = 20 matnr = 'B-2004' wadat = lv_today + 4  volum = '7.680' )
      ( vbeln = '0080001005' posnr = 10 matnr = 'B-1008' wadat = lv_today + 7  volum = '4.680' )
      ( vbeln = '0080001006' posnr = 10 matnr = 'B-1001' wadat = lv_today + 9  volum = '1.056' )
      ( vbeln = '0080001007' posnr = 10 matnr = 'B-1006' wadat = lv_today + 12 volum = '8.602' )
      ( vbeln = '0080001008' posnr = 10 matnr = 'B-1002' wadat = lv_today + 20 volum = '3.024' )
      ( vbeln = '0080001009' posnr = 10 matnr = 'P-100' wadat = lv_today + 1 volum = '0.240' ) ).
    " and one more delivery of each good of the hall that goes out by hundreds a month:
    " one to four pallets, spread over the next two weeks
    lv_vbeln = '0080001009'.
    LOOP AT lt_good INTO ls_good WHERE demand >= 400.
      lv_vbeln = lv_vbeln + 1.
      INSERT VALUE #( werks = '1000'
                      lgnum = c_ewm_lgnum
                      voleh = 'M3'
                      vbeln = lv_vbeln
                      posnr = 10
                      matnr = ls_good-matnr
                      wadat = lv_today + 1 + lv_vbeln MOD 13
                      volum = ls_good-length * ls_good-width * ls_good-piece_h * ls_good-pieces / 1000000000
                              * ( 1 + lv_vbeln MOD 4 ) ) INTO TABLE cs_ewm-t_open_item.
    ENDLOOP.

  ENDMETHOD.

  METHOD ewm_initial_rack.

    FIELD-SYMBOLS <ls_bin> TYPE zabaputil_if_bus_ewm_bin=>ty_s_lagp.

    " pallets from a few kilograms to full - the share of a bin is the larger of
    " weight and volume against its capacity (bin_add)
    hu_add( EXPORTING iv_huident = '900101' iv_lgpla = '03-03-01' CHANGING cs_ewm = cs_ewm ).
    hu_add( EXPORTING iv_huident = '900102' iv_lgpla = '03-03-02' CHANGING cs_ewm = cs_ewm ).
    hu_add( EXPORTING iv_huident = '900103' iv_lgpla = '03-04-01' CHANGING cs_ewm = cs_ewm ).
    hu_add( EXPORTING iv_huident = '900104' iv_lgpla = '03-05-03' CHANGING cs_ewm = cs_ewm ).
    hu_add( EXPORTING iv_huident = '900105' iv_lgpla = '03-08-01' CHANGING cs_ewm = cs_ewm ).
    hu_add( EXPORTING iv_huident = '900106' iv_lgpla = '03-08-02' CHANGING cs_ewm = cs_ewm ).
    hu_add( EXPORTING iv_huident = '900107' iv_lgpla = '03-10-01' CHANGING cs_ewm = cs_ewm ).
    hu_add( EXPORTING iv_huident = '900108' iv_lgpla = '03-14-02' CHANGING cs_ewm = cs_ewm ).
    hu_add( EXPORTING iv_huident = '900109' iv_lgpla = '03-14-02' CHANGING cs_ewm = cs_ewm ).
    hu_add( EXPORTING iv_huident = '900110' iv_lgpla = '04-02-01' CHANGING cs_ewm = cs_ewm ).
    hu_add( EXPORTING iv_huident = '900111' iv_lgpla = '04-02-01' CHANGING cs_ewm = cs_ewm ).
    hu_add( EXPORTING iv_huident = '900112' iv_lgpla = '04-02-02' CHANGING cs_ewm = cs_ewm ).
    hu_add( EXPORTING iv_huident = '900113' iv_lgpla = '04-05-01' CHANGING cs_ewm = cs_ewm ).
    hu_add( EXPORTING iv_huident = '900114' iv_lgpla = '04-11-01' CHANGING cs_ewm = cs_ewm ).
    hu_add( EXPORTING iv_huident = '900115' iv_lgpla = '04-11-02' CHANGING cs_ewm = cs_ewm ).
    hu_add( EXPORTING iv_huident = '900116' iv_lgpla = '04-16-01' CHANGING cs_ewm = cs_ewm ).
    hu_add( EXPORTING iv_huident = '900117' iv_lgpla = '05-02-01' CHANGING cs_ewm = cs_ewm ).
    hu_add( EXPORTING iv_huident = '900118' iv_lgpla = '05-04-02' CHANGING cs_ewm = cs_ewm ).
    hu_add( EXPORTING iv_huident = '900119' iv_lgpla = '05-07-01' CHANGING cs_ewm = cs_ewm ).
    hu_add( EXPORTING iv_huident = '900120' iv_lgpla = '05-07-03' CHANGING cs_ewm = cs_ewm ).
    hu_add( EXPORTING iv_huident = '900121' iv_lgpla = '05-10-01' CHANGING cs_ewm = cs_ewm ).
    hu_add( EXPORTING iv_huident = '900122' iv_lgpla = '05-13-01' CHANGING cs_ewm = cs_ewm ).
    hu_add( EXPORTING iv_huident = '900123' iv_lgpla = '05-18-02' CHANGING cs_ewm = cs_ewm ).
    hu_add( EXPORTING iv_huident = '900124' iv_lgpla = '06-02-01' CHANGING cs_ewm = cs_ewm ).
    hu_add( EXPORTING iv_huident = '900125' iv_lgpla = '06-09-01' CHANGING cs_ewm = cs_ewm ).
    hu_add( EXPORTING iv_huident = '900126' iv_lgpla = '06-09-02' CHANGING cs_ewm = cs_ewm ).
    hu_add( EXPORTING iv_huident = '900127' iv_lgpla = '06-12-03' CHANGING cs_ewm = cs_ewm ).
    hu_add( EXPORTING iv_huident = '900128' iv_lgpla = '06-19-01' CHANGING cs_ewm = cs_ewm ).

    quant_add( EXPORTING iv_huident = '900101' iv_matnr = 'S-400' iv_quan = 2 CHANGING cs_ewm = cs_ewm ).
    quant_add( EXPORTING iv_huident = '900102' iv_matnr = 'P-109' iv_quan = 36 CHANGING cs_ewm = cs_ewm ).
    quant_add( EXPORTING iv_huident = '900103' iv_matnr = 'M-800' iv_quan = 26 iv_days = 60 CHANGING cs_ewm = cs_ewm ).
    quant_add( EXPORTING iv_huident = '900104' iv_matnr = 'F-900' iv_charg = 'F2611' iv_quan = 110 CHANGING cs_ewm = cs_ewm ).
    quant_add( EXPORTING iv_huident = '900105' iv_matnr = 'G-600' iv_quan = 9 CHANGING cs_ewm = cs_ewm ).
    quant_add( EXPORTING iv_huident = '900106' iv_matnr = 'F-900' iv_charg = 'F2612' iv_quan = 70 CHANGING cs_ewm = cs_ewm ).
    quant_add( EXPORTING iv_huident = '900107' iv_matnr = 'P-109' iv_quan = 4 CHANGING cs_ewm = cs_ewm ).
    quant_add( EXPORTING iv_huident = '900108' iv_matnr = 'P-109' iv_quan = 10 CHANGING cs_ewm = cs_ewm ).
    quant_add( EXPORTING iv_huident = '900109' iv_matnr = 'P-109' iv_quan = 12 iv_days = 3 CHANGING cs_ewm = cs_ewm ).
    quant_add( EXPORTING iv_huident = '900110' iv_matnr = 'S-400' iv_quan = 1 CHANGING cs_ewm = cs_ewm ).
    quant_add( EXPORTING iv_huident = '900111' iv_matnr = 'S-400' iv_quan = 1 iv_days = 2 CHANGING cs_ewm = cs_ewm ).
    quant_add( EXPORTING iv_huident = '900112' iv_matnr = 'G-600' iv_quan = 20 CHANGING cs_ewm = cs_ewm ).
    quant_add( EXPORTING iv_huident = '900113' iv_matnr = 'M-800' iv_quan = 16 CHANGING cs_ewm = cs_ewm ).
    quant_add( EXPORTING iv_huident = '900114' iv_matnr = 'P-109' iv_quan = 36 iv_days = 30 CHANGING cs_ewm = cs_ewm ).
    quant_add( EXPORTING iv_huident = '900115' iv_matnr = 'M-800' iv_quan = 10 CHANGING cs_ewm = cs_ewm ).
    quant_add( EXPORTING iv_huident = '900116' iv_matnr = 'G-600' iv_quan = 18 CHANGING cs_ewm = cs_ewm ).
    quant_add( EXPORTING iv_huident = '900117' iv_matnr = 'F-900' iv_charg = 'F2611' iv_quan = 40 CHANGING cs_ewm = cs_ewm ).
    quant_add( EXPORTING iv_huident = '900118' iv_matnr = 'M-800' iv_quan = 24 CHANGING cs_ewm = cs_ewm ).
    quant_add( EXPORTING iv_huident = '900119' iv_matnr = 'S-400' iv_quan = 2 CHANGING cs_ewm = cs_ewm ).
    quant_add( EXPORTING iv_huident = '900120' iv_matnr = 'P-109' iv_quan = 20 CHANGING cs_ewm = cs_ewm ).
    " on a blocked bin, in quality inspection
    quant_add( EXPORTING iv_huident = '900121' iv_matnr = 'M-800' iv_quan = 12 iv_cat = 'Q4' CHANGING cs_ewm = cs_ewm ).
    quant_add( EXPORTING iv_huident = '900122' iv_matnr = 'G-600' iv_quan = 15 CHANGING cs_ewm = cs_ewm ).
    quant_add( EXPORTING iv_huident = '900123' iv_matnr = 'F-900' iv_charg = 'F2612' iv_quan = 25 CHANGING cs_ewm = cs_ewm ).
    quant_add( EXPORTING iv_huident = '900124' iv_matnr = 'M-800' iv_quan = 8 CHANGING cs_ewm = cs_ewm ).
    quant_add( EXPORTING iv_huident = '900125' iv_matnr = 'P-109' iv_quan = 30 CHANGING cs_ewm = cs_ewm ).
    quant_add( EXPORTING iv_huident = '900126' iv_matnr = 'P-109' iv_quan = 34 CHANGING cs_ewm = cs_ewm ).
    quant_add( EXPORTING iv_huident = '900127' iv_matnr = 'G-600' iv_quan = 12 CHANGING cs_ewm = cs_ewm ).
    quant_add( EXPORTING iv_huident = '900128' iv_matnr = 'F-900' iv_charg = 'F2611' iv_quan = 90 CHANGING cs_ewm = cs_ewm ).
    " loose, without a pallet
    quant_add( EXPORTING iv_lgpla = '04-06-03' iv_matnr = 'F-900' iv_charg = 'F2612' iv_quan = 50 CHANGING cs_ewm = cs_ewm ).

    " blocked: a damaged beam (both directions), a bin in quality inspection
    " (putaway), a bin waiting for its count (both)
    LOOP AT cs_ewm-t_bin ASSIGNING <ls_bin> WHERE lgnum = c_ewm_lgnum AND lgtyp = '0010'.
      CASE <ls_bin>-lgpla.
        WHEN '04-08-01' OR '04-08-02' OR '06-15-03'.
          <ls_bin>-skzua = abap_true.
          <ls_bin>-skzue = abap_true.
        WHEN '05-10-01'.
          <ls_bin>-skzue = abap_true.
      ENDCASE.
    ENDLOOP.

  ENDMETHOD.

  METHOD ewm_initial_lifts.

    DATA lv_lift TYPE i.
    DATA lv_tray TYPE n LENGTH 2.
    DATA lv_bin  TYPE string.
    FIELD-SYMBOLS <ls_bin> TYPE zabaputil_if_bus_ewm_bin=>ty_s_lagp.

    " two lifts of twelve trays each, ten at the front and two at the back, and the
    " opening of each lift the trays come to
    DO 2 TIMES.
      lv_lift = sy-index.
      DO 12 TIMES.
        lv_tray = COND #( WHEN sy-index <= 10 THEN sy-index ELSE sy-index - 10 ).
        lv_bin  = |L{ lv_lift }-{ COND string( WHEN sy-index <= 10 THEN `01` ELSE `02` ) }-{ lv_tray }|.
        bin_add( EXPORTING iv_lgpla = lv_bin
                           iv_lgtyp = '0030'
                 CHANGING  cs_ewm   = cs_ewm ).
      ENDDO.
      lv_bin = |L{ lv_lift }-OPEN|.
      bin_add( EXPORTING iv_lgpla = lv_bin
                         iv_lgtyp = '0030'
               CHANGING  cs_ewm   = cs_ewm ).
    ENDDO.

    " an opening belongs to its lift, it has no column and no tray
    LOOP AT cs_ewm-t_bin ASSIGNING <ls_bin> WHERE lgnum = c_ewm_lgnum AND lgtyp = '0030' AND stack IS INITIAL.
      <ls_bin>-aisle = <ls_bin>-lgpla(2).
    ENDLOOP.

    INSERT VALUE #( lgnum = c_ewm_lgnum workstation = 'LFT1' worksttyp = 'LIFT' lgtyp = '0030' lgber = '0001'
                    lgpla = 'L1-OPEN' procs = 'OB01' ) INTO TABLE cs_ewm-t_workst.
    INSERT VALUE #( lgnum = c_ewm_lgnum workstation = 'LFT2' worksttyp = 'LIFT' lgtyp = '0030' lgber = '0001'
                    lgpla = 'L2-OPEN' procs = 'OB01' ) INTO TABLE cs_ewm-t_workst.

    " small parts, loose on the trays; a tray of lift 1 holds two products, one at the
    " back is nearly empty
    quant_add( EXPORTING iv_lgpla = 'L1-01-01' iv_matnr = 'K-110' iv_quan = 40 CHANGING cs_ewm = cs_ewm ).
    quant_add( EXPORTING iv_lgpla = 'L1-01-01' iv_matnr = 'K-120' iv_charg = 'L2301' iv_quan = 25 CHANGING cs_ewm = cs_ewm ).
    quant_add( EXPORTING iv_lgpla = 'L1-01-02' iv_matnr = 'K-130' iv_quan = 60 iv_days = 40 CHANGING cs_ewm = cs_ewm ).
    quant_add( EXPORTING iv_lgpla = 'L1-01-03' iv_matnr = 'P-200' iv_quan = 800 iv_days = 90 CHANGING cs_ewm = cs_ewm ).
    quant_add( EXPORTING iv_lgpla = 'L1-01-05' iv_matnr = 'K-140' iv_quan = 300 CHANGING cs_ewm = cs_ewm ).
    quant_add( EXPORTING iv_lgpla = 'L1-01-05' iv_matnr = 'K-150' iv_quan = 500 CHANGING cs_ewm = cs_ewm ).
    quant_add( EXPORTING iv_lgpla = 'L1-02-01' iv_matnr = 'K-160' iv_quan = 12 iv_days = 200 CHANGING cs_ewm = cs_ewm ).
    quant_add( EXPORTING iv_lgpla = 'L2-01-01' iv_matnr = 'K-110' iv_quan = 80 CHANGING cs_ewm = cs_ewm ).
    quant_add( EXPORTING iv_lgpla = 'L2-01-02' iv_matnr = 'K-150' iv_quan = 200 CHANGING cs_ewm = cs_ewm ).
    quant_add( EXPORTING iv_lgpla = 'L2-01-04' iv_matnr = 'K-120' iv_charg = 'L2301' iv_quan = 10 CHANGING cs_ewm = cs_ewm ).
    quant_add( EXPORTING iv_lgpla = 'L2-01-06' iv_matnr = 'K-130' iv_quan = 15 CHANGING cs_ewm = cs_ewm ).
    " what came in for the lifts and waits at the goods receipt
    quant_add( EXPORTING iv_lgpla = 'GR-02' iv_matnr = 'K-120' iv_charg = 'L2301' iv_quan = 12 iv_days = 0
               CHANGING  cs_ewm = cs_ewm ).

    " the totes on the cart at the opening of lift 1, one per warehouse order
    hu_add( EXPORTING iv_huident = '800201' iv_lgpla = 'L1-OPEN' iv_pmat = 'PK-TOTE' CHANGING cs_ewm = cs_ewm ).
    hu_add( EXPORTING iv_huident = '800202' iv_lgpla = 'L1-OPEN' iv_pmat = 'PK-TOTE' CHANGING cs_ewm = cs_ewm ).
    hu_add( EXPORTING iv_huident = '800203' iv_lgpla = 'L1-OPEN' iv_pmat = 'PK-TOTE' CHANGING cs_ewm = cs_ewm ).

    " the work of the lifts: two orders that reach into the same tray, one of lift 2,
    " and a replenishment of the picking area
    who_add( EXPORTING iv_who = '2000000401' iv_queue = 'LIFT' iv_minutes = 25 CHANGING cs_ewm = cs_ewm ).
    who_add( EXPORTING iv_who = '2000000402' iv_queue = 'LIFT' iv_minutes = 20 CHANGING cs_ewm = cs_ewm ).
    who_add( EXPORTING iv_who = '2000000403' iv_queue = 'LIFT' iv_minutes = 15 CHANGING cs_ewm = cs_ewm ).
    who_add( EXPORTING iv_who = '2000000404' iv_queue = 'LIFT' iv_minutes = 70 CHANGING cs_ewm = cs_ewm ).
    task_add( EXPORTING iv_tanum = '100000004001' iv_who = '2000000401' iv_queue = 'LIFT' iv_procty = '2010' iv_matnr = 'K-110'
                        iv_quan = 4 iv_vlpla = 'L1-01-01' iv_nlpla = 'L1-OPEN' iv_nlenr = '800201' iv_minutes = 25
              CHANGING  cs_ewm = cs_ewm ).
    task_add( EXPORTING iv_tanum = '100000004002' iv_who = '2000000401' iv_queue = 'LIFT' iv_procty = '2010' iv_matnr = 'K-150'
                        iv_quan = 20 iv_vlpla = 'L1-01-05' iv_nlpla = 'L1-OPEN' iv_nlenr = '800201' iv_minutes = 25
              CHANGING  cs_ewm = cs_ewm ).
    task_add( EXPORTING iv_tanum = '100000004003' iv_who = '2000000402' iv_queue = 'LIFT' iv_procty = '2010' iv_matnr = 'K-110'
                        iv_quan = 6 iv_vlpla = 'L1-01-01' iv_nlpla = 'L1-OPEN' iv_nlenr = '800202' iv_minutes = 20
              CHANGING  cs_ewm = cs_ewm ).
    task_add( EXPORTING iv_tanum = '100000004004' iv_who = '2000000402' iv_queue = 'LIFT' iv_procty = '2010' iv_matnr = 'K-130'
                        iv_quan = 10 iv_vlpla = 'L1-01-02' iv_nlpla = 'L1-OPEN' iv_nlenr = '800202' iv_minutes = 20
              CHANGING  cs_ewm = cs_ewm ).
    task_add( EXPORTING iv_tanum = '100000004005' iv_who = '2000000403' iv_queue = 'LIFT' iv_procty = '2010' iv_matnr = 'K-110'
                        iv_quan = 10 iv_vlpla = 'L2-01-01' iv_nlpla = 'L2-OPEN' iv_minutes = 15
              CHANGING  cs_ewm = cs_ewm ).
    task_add( EXPORTING iv_tanum = '100000004006' iv_who = '2000000403' iv_queue = 'LIFT' iv_procty = '2010' iv_matnr = 'K-120'
                        iv_charg = 'L2301' iv_quan = 4 iv_vlpla = 'L2-01-04' iv_nlpla = 'L2-OPEN' iv_minutes = 15
              CHANGING  cs_ewm = cs_ewm ).
    task_add( EXPORTING iv_tanum = '100000004007' iv_who = '2000000404' iv_queue = 'LIFT' iv_procty = '3010' iv_matnr = 'P-200'
                        iv_quan = 200 iv_vlpla = 'L1-01-03' iv_nlpla = 'PICK-02' iv_minutes = 70
              CHANGING  cs_ewm = cs_ewm ).

  ENDMETHOD.

  METHOD bin_add.

    DATA ls_bin TYPE zabaputil_if_bus_ewm_bin=>ty_s_lagp.

    ls_bin-lgnum    = iv_lgnum.
    ls_bin-lgpla    = iv_lgpla.
    ls_bin-lgtyp    = iv_lgtyp.
    ls_bin-lgber    = '0001'.
    ls_bin-x_cord   = iv_x.
    ls_bin-y_cord   = iv_y.
    ls_bin-maxle    = 2.
    ls_bin-guid_loc = guid( iv_area   = 1
                            iv_number = lines( cs_ewm-t_bin ) + 1 ).
    " a bin of the rack is aisle-stack-level, a place for two pallets of at most a
    " tonne and 1.2 cubic metres together
    IF iv_lgtyp = '0010' AND strlen( ls_bin-lgpla ) = 8.
      ls_bin-aisle      = ls_bin-lgpla(2).
      ls_bin-stack      = ls_bin-lgpla+3(2).
      ls_bin-lvl_v      = ls_bin-lgpla+6(2).
      ls_bin-max_weight = 1000.
      ls_bin-unit_w     = 'KG'.
      ls_bin-max_volume = '1.2'.
      ls_bin-unit_v     = 'M3'.
    ENDIF.
    " a tray of a vertical lift is lift-column-tray: the column 01 at the front, 02 at
    " the back; a tray carries 250 kg and has room for a quarter of a cubic metre
    IF iv_lgtyp = '0030' AND strlen( ls_bin-lgpla ) = 8.
      ls_bin-aisle      = ls_bin-lgpla(2).
      ls_bin-stack      = ls_bin-lgpla+3(2).
      ls_bin-lvl_v      = ls_bin-lgpla+6(2).
      ls_bin-lptyp      = 'TRAY'.
      ls_bin-maxle      = 0.
      ls_bin-max_weight = 250.
      ls_bin-unit_w     = 'KG'.
      ls_bin-max_volume = '0.25'.
      ls_bin-unit_v     = 'M3'.
    ENDIF.
    INSERT ls_bin INTO TABLE cs_ewm-t_bin.

  ENDMETHOD.

  METHOD hu_add.

    DATA ls_hu TYPE zabaputil_if_bus_ewm_hu=>ty_s_huhdr.

    DATA(ls_bin) = ewm_bin_get( is_ewm   = cs_ewm
                                iv_lgnum = iv_lgnum
                                iv_lgpla = iv_lgpla ).
    ls_hu-guid_hu    = guid( iv_area   = 2
                             iv_number = lines( cs_ewm-t_hu ) + 1 ).
    ls_hu-huident    = zabaputil_cl_util_util_context=>conv_alpha_in( iv_value  = iv_huident
                                                                      iv_length = 20 ).
    ls_hu-lgnum      = iv_lgnum.
    ls_hu-lgtyp      = ls_bin-lgtyp.
    ls_hu-lgber      = ls_bin-lgber.
    ls_hu-lgpla      = ls_bin-lgpla.
    ls_hu-top        = abap_true.
    ls_hu-bottom     = abap_true.
    ls_hu-hutyp      = 'E1'.
    ls_hu-pmat_guid  = ewm_product_get( is_ewm   = cs_ewm
                                        iv_matnr = iv_pmat )-matid.
    ls_hu-unit_gw    = 'KG'.
    ls_hu-unit_tw    = 'KG'.
    IF iv_volume IS NOT INITIAL.
      ls_hu-g_volume = iv_volume.
      ls_hu-n_volume = iv_volume.
      ls_hu-unit_gv  = 'M3'.
    ENDIF.
    ls_hu-created_by = 'USER99'.
    ls_hu-created_at = ewm_time( 600 ).
    INSERT ls_hu INTO TABLE cs_ewm-t_hu.

  ENDMETHOD.

  METHOD quant_add.

    DATA ls_quant TYPE zabaputil_if_bus_ewm_stock=>ty_s_stock_mon.
    DATA lv_charg TYPE c LENGTH 10.

    DATA(ls_product) = ewm_product_get( is_ewm   = cs_ewm
                                        iv_matnr = iv_matnr ).
    lv_charg = iv_charg.
    ls_quant-lgnum         = iv_lgnum.
    ls_quant-matid         = ls_product-matid.
    ls_quant-matnr         = ls_product-matnr.
    ls_quant-maktx         = ls_product-maktx.
    ls_quant-meins         = ls_product-meins.
    ls_quant-altme         = ls_product-meins.
    ls_quant-cat           = iv_cat.
    ls_quant-owner         = '1000'.
    ls_quant-owner_role    = 'BP'.
    ls_quant-entitled      = '1000'.
    ls_quant-entitled_role = 'BP'.
    ls_quant-charg         = lv_charg.
    IF lv_charg IS NOT INITIAL.
      LOOP AT cs_ewm-t_batch INTO DATA(ls_batch) WHERE matid = ls_product-matid AND charg = lv_charg.
        ls_quant-batchid = ls_batch-batchid.
        ls_quant-vfdat   = ls_batch-vfdat.
        ls_quant-coo     = ls_batch-coo.
      ENDLOOP.
    ENDIF.
    ls_quant-wdatu    = ewm_time( iv_days * 1440 ).
    ls_quant-ui_wdatu = zabaputil_cl_util_util_context=>time_get_utc_now( )-date - iv_days.

    ewm_quant_put( EXPORTING is_quant   = ls_quant
                             iv_huident = iv_huident
                             iv_lgpla   = iv_lgpla
                             iv_quan    = iv_quan
                   CHANGING  cs_ewm     = cs_ewm ).

  ENDMETHOD.

  METHOD who_add.

    DATA ls_who TYPE zabaputil_if_bus_ewm_who=>ty_s_who.

    ls_who-lgnum      = c_ewm_lgnum.
    ls_who-who        = zabaputil_cl_util_util_context=>conv_alpha_in( iv_who ).
    ls_who-queue      = iv_queue.
    ls_who-wave       = iv_wave.
    ls_who-flgto      = abap_true.
    ls_who-created_by = 'USER99'.
    ls_who-created_at = ewm_time( iv_minutes ).
    ls_who-lsd        = ls_who-created_at.
    IF iv_rsrc IS NOT INITIAL.
      " in process
      ls_who-rsrc       = iv_rsrc.
      ls_who-status     = 'D'.
      ls_who-started_at = ls_who-created_at.
      LOOP AT cs_ewm-t_rsrc INTO DATA(ls_rsrc) WHERE lgnum = c_ewm_lgnum AND rsrc = ls_who-rsrc.
        ls_who-processor = ls_rsrc-user_name.
      ENDLOOP.
    ENDIF.
    INSERT ls_who INTO TABLE cs_ewm-t_who.

  ENDMETHOD.

  METHOD task_add.

    DATA ls_task  TYPE zabaputil_if_bus_ewm_wt=>ty_s_ordim_c.
    DATA lv_charg TYPE c LENGTH 10.

    DATA(ls_product) = ewm_product_get( is_ewm   = cs_ewm
                                        iv_matnr = iv_matnr ).
    DATA(ls_from) = ewm_bin_get( is_ewm   = cs_ewm
                                 iv_lgnum = c_ewm_lgnum
                                 iv_lgpla = iv_vlpla ).
    DATA(ls_to) = ewm_bin_get( is_ewm   = cs_ewm
                               iv_lgnum = c_ewm_lgnum
                               iv_lgpla = iv_nlpla ).
    lv_charg = iv_charg.

    ls_task-lgnum         = c_ewm_lgnum.
    ls_task-tanum         = iv_tanum.
    ls_task-tapos         = '0001'.
    ls_task-flghuto       = iv_hu_task.
    ls_task-procty        = iv_procty.
    " 1 putaway, 2 stock removal, 3 internal movement
    ls_task-trart         = COND #( WHEN ls_task-procty(1) = '1' THEN '1'
                                    WHEN ls_task-procty(1) = '2' THEN '2'
                                    ELSE '3' ).
    ls_task-queue         = iv_queue.
    IF iv_who IS NOT INITIAL.
      ls_task-who         = zabaputil_cl_util_util_context=>conv_alpha_in( iv_who ).
    ENDIF.
    ls_task-matid         = ls_product-matid.
    ls_task-cat           = 'F2'.
    ls_task-owner         = '1000'.
    ls_task-owner_role    = 'BP'.
    ls_task-entitled      = '1000'.
    ls_task-entitled_role = 'BP'.
    ls_task-charg         = lv_charg.
    IF lv_charg IS NOT INITIAL.
      LOOP AT cs_ewm-t_batch INTO DATA(ls_batch) WHERE matid = ls_product-matid AND charg = lv_charg.
        ls_task-batchid = ls_batch-batchid.
        ls_task-vfdat   = ls_batch-vfdat.
      ENDLOOP.
    ENDIF.
    ls_task-meins         = ls_product-meins.
    ls_task-altme         = ls_product-meins.
    ls_task-vsolm         = iv_quan.
    ls_task-vsola         = iv_quan.
    ls_task-vltyp         = ls_from-lgtyp.
    ls_task-vlber         = ls_from-lgber.
    ls_task-vlpla         = ls_from-lgpla.
    IF iv_vlenr IS NOT INITIAL.
      DATA(ls_hu) = ewm_hu_get( is_ewm     = cs_ewm
                                iv_lgnum   = c_ewm_lgnum
                                iv_huident = iv_vlenr ).
      ls_task-vlenr       = ls_hu-huident.
      ls_task-sguid_hu    = ls_hu-guid_hu.
    ENDIF.
    ls_task-nltyp         = ls_to-lgtyp.
    ls_task-nlber         = ls_to-lgber.
    ls_task-nlpla         = ls_to-lgpla.
    IF iv_nlenr IS NOT INITIAL.
      ls_hu = ewm_hu_get( is_ewm     = cs_ewm
                          iv_lgnum   = c_ewm_lgnum
                          iv_huident = iv_nlenr ).
      ls_task-nlenr       = ls_hu-huident.
      ls_task-dguid_hu    = ls_hu-guid_hu.
    ENDIF.
    ls_task-created_by    = 'USER99'.
    ls_task-created_at    = ewm_time( iv_minutes ).
    IF iv_confirmed > 0.
      ls_task-tostat       = 'C'.
      ls_task-nistm        = iv_quan - iv_diff.
      ls_task-nista        = iv_quan - iv_diff.
      ls_task-ndifa        = iv_diff.
      ls_task-confirmed_by = iv_user.
      ls_task-confirmed_at = ewm_time( iv_confirmed ).
      ls_task-rsrc         = iv_rsrc.
    ENDIF.
    INSERT ls_task INTO TABLE cs_ewm-t_task.

  ENDMETHOD.

  METHOD dlv_add.

    DATA ls_header TYPE ty_s_ewm_dlv_header.

    ls_header-docid   = guid( iv_area   = 5
                              iv_number = iv_number ).
    ls_header-docno   = zabaputil_cl_util_util_context=>conv_alpha_in( iv_value  = iv_docno
                                                                       iv_length = 35 ).
    ls_header-doccat  = 'PDO'.
    ls_header-doctype = 'OUTB'.
    ls_header-whno    = c_ewm_lgnum.
    ls_header-ship_to = iv_ship_to.
    ls_header-gi_date = zabaputil_cl_util_util_context=>time_get_utc_now( )-date - iv_days.
    INSERT ls_header INTO TABLE cs_ewm-t_dlv_header.

  ENDMETHOD.

  METHOD ewm_initial_shipping.

    " posted yesterday, and loaded on the transportation unit that waits for its goods issue
    dlv_add( EXPORTING iv_number = 6 iv_docno = '80004709' iv_ship_to = 'Customer 009' iv_days = 1 CHANGING cs_ewm = cs_ewm ).
    dlv_item_add( EXPORTING iv_docno = '80004709' iv_itemno = '10' iv_matnr = 'P-200' iv_quan = 20 CHANGING cs_ewm = cs_ewm ).
    dlv_add( EXPORTING iv_number = 7 iv_docno = '80004710' iv_ship_to = 'Customer 010' iv_days = 0 CHANGING cs_ewm = cs_ewm ).
    dlv_item_add( EXPORTING iv_docno = '80004710' iv_itemno = '10' iv_matnr = 'P-200' iv_quan = 30 CHANGING cs_ewm = cs_ewm ).

    dlv_status_add( EXPORTING iv_docno = '80004709' iv_wave = '9' iv_picking = '9' iv_loading = '9' iv_goods_issue = '9' CHANGING cs_ewm = cs_ewm ).
    dlv_status_add( EXPORTING iv_docno = '80004710' iv_wave = '9' iv_picking = '9' iv_loading = '9' iv_goods_issue = '1' CHANGING cs_ewm = cs_ewm ).
    dlv_status_add( EXPORTING iv_docno = '80000123' iv_wave = '9' iv_picking = '9' iv_loading = '1' iv_goods_issue = '1' CHANGING cs_ewm = cs_ewm ).
    dlv_status_add( EXPORTING iv_docno = '80004711' iv_wave = '9' iv_picking = '9' iv_loading = '1' iv_goods_issue = '1' CHANGING cs_ewm = cs_ewm ).
    dlv_status_add( EXPORTING iv_docno = '80004712' iv_wave = '9' iv_picking = '2' iv_loading = '1' iv_goods_issue = '1' CHANGING cs_ewm = cs_ewm ).
    dlv_status_add( EXPORTING iv_docno = '80004713' iv_wave = '1' iv_picking = '1' iv_loading = '1' iv_goods_issue = '1' CHANGING cs_ewm = cs_ewm ).
    dlv_status_add( EXPORTING iv_docno = '80004714' iv_wave = '9' iv_picking = '2' iv_loading = '1' iv_goods_issue = '1' CHANGING cs_ewm = cs_ewm ).

    " picked into handling units in the goods issue zone - the third one is still being filled
    hu_add( EXPORTING iv_huident = '112345678000000307' iv_lgpla = 'GI-ZONE' CHANGING cs_ewm = cs_ewm ).
    hu_add( EXPORTING iv_huident = '112345678000000314' iv_lgpla = 'GI-ZONE' CHANGING cs_ewm = cs_ewm ).
    hu_add( EXPORTING iv_huident = '112345678000000321' iv_lgpla = 'GI-ZONE' CHANGING cs_ewm = cs_ewm ).
    hu_add( EXPORTING iv_huident = '112345678000000338' iv_lgpla = 'GI-ZONE' CHANGING cs_ewm = cs_ewm ).
    quant_add( EXPORTING iv_huident = '112345678000000307' iv_matnr = 'P-100' iv_quan = 12 iv_days = 0 CHANGING cs_ewm = cs_ewm ).
    quant_add( EXPORTING iv_huident = '112345678000000307' iv_matnr = 'V-500' iv_quan = 40 iv_days = 0 CHANGING cs_ewm = cs_ewm ).
    quant_add( EXPORTING iv_huident = '112345678000000314' iv_matnr = 'C-200' iv_charg = 'B2024001' iv_quan = '22.5' iv_days = 0 CHANGING cs_ewm = cs_ewm ).
    quant_add( EXPORTING iv_huident = '112345678000000321' iv_matnr = 'R-300' iv_quan = 80 iv_days = 0 CHANGING cs_ewm = cs_ewm ).
    quant_add( EXPORTING iv_huident = '112345678000000338' iv_matnr = 'P-200' iv_quan = 30 iv_days = 0 CHANGING cs_ewm = cs_ewm ).
    dlv_hu_add( EXPORTING iv_docno = '80004711' iv_huident = '112345678000000307' CHANGING cs_ewm = cs_ewm ).
    dlv_hu_add( EXPORTING iv_docno = '80004711' iv_huident = '112345678000000314' CHANGING cs_ewm = cs_ewm ).
    dlv_hu_add( EXPORTING iv_docno = '80004712' iv_huident = '112345678000000321' CHANGING cs_ewm = cs_ewm ).
    dlv_hu_add( EXPORTING iv_docno = '80004710' iv_huident = '112345678000000338' CHANGING cs_ewm = cs_ewm ).

    " the confirmed picks of the waves of last evening
    task_add( EXPORTING iv_tanum = '100000000801' iv_queue = 'OUTBOUND' iv_procty = '2010' iv_matnr = 'P-100' iv_quan = 12
                        iv_vlpla = 'PICK-07' iv_nlpla = 'GI-ZONE' iv_nlenr = '112345678000000307' iv_minutes = 900 iv_confirmed = 620
                        iv_rsrc = 'RF02' iv_user = 'WORKER04'
              CHANGING  cs_ewm = cs_ewm ).
    task_add( EXPORTING iv_tanum = '100000000802' iv_queue = 'OUTBOUND' iv_procty = '2010' iv_matnr = 'V-500' iv_quan = 40
                        iv_vlpla = 'PICK-07' iv_nlpla = 'GI-ZONE' iv_nlenr = '112345678000000307' iv_minutes = 900 iv_confirmed = 610
                        iv_rsrc = 'RF02' iv_user = 'WORKER04'
              CHANGING  cs_ewm = cs_ewm ).
    task_add( EXPORTING iv_tanum = '100000000803' iv_queue = 'OUTBOUND' iv_procty = '2010' iv_matnr = 'C-200' iv_charg = 'B2024001'
                        iv_quan = '22.5' iv_vlpla = '05-01-02' iv_nlpla = 'GI-ZONE' iv_nlenr = '112345678000000314' iv_minutes = 900
                        iv_confirmed = 600
                        iv_rsrc = 'RF02' iv_user = 'WORKER04'
              CHANGING  cs_ewm = cs_ewm ).
    task_add( EXPORTING iv_tanum = '100000000804' iv_queue = 'OUTBOUND' iv_procty = '2010' iv_matnr = 'R-300' iv_quan = 80
                        iv_vlpla = 'PICK-08' iv_nlpla = 'GI-ZONE' iv_nlenr = '112345678000000321' iv_minutes = 880 iv_confirmed = 560
                        iv_rsrc = 'RF02' iv_user = 'WORKER04'
              CHANGING  cs_ewm = cs_ewm ).
    task_add( EXPORTING iv_tanum = '100000000805' iv_queue = 'OUTBOUND' iv_procty = '2010' iv_matnr = 'P-200' iv_quan = 30
                        iv_vlpla = '01-01-04' iv_nlpla = 'GI-ZONE' iv_nlenr = '112345678000000338' iv_minutes = 1500 iv_confirmed = 1400
                        iv_rsrc = 'RF02' iv_user = 'WORKER04'
              CHANGING  cs_ewm = cs_ewm ).

    " the tasks of the deliveries and the waves they were picked in
    LOOP AT cs_ewm-t_task ASSIGNING FIELD-SYMBOL(<ls_task>).
      DATA(lv_docno) = SWITCH string( plain( <ls_task>-tanum )
                                      WHEN '100000000801' OR '100000000802' OR '100000000803' THEN `80004711`
                                      WHEN '100000000804' OR '100000002001' THEN `80004712`
                                      WHEN '100000000805' THEN `80004710`
                                      WHEN '100000002002' THEN `80004714` ).
      IF lv_docno IS INITIAL.
        CONTINUE.
      ENDIF.
      <ls_task>-wave = SWITCH #( plain( <ls_task>-tanum )
                                 WHEN '100000000805' THEN '4709'
                                 WHEN '100000002001' OR '100000002002' THEN '4711'
                                 ELSE '4710' ).
      LOOP AT cs_ewm-t_dlv_header INTO DATA(ls_header).
        IF plain( ls_header-docno ) = lv_docno.
          <ls_task>-rdoccat = ls_header-doccat.
          <ls_task>-rdocid  = ls_header-docid.
        ENDIF.
      ENDLOOP.
    ENDLOOP.

    " arrived for the next tour, still without a door; planned for the afternoon; loaded
    tu_add( EXPORTING iv_number    = '1000000001'
                      iv_ext       = 'TOUR-NORTH-1'
                      iv_status    = zabaputil_if_bus_ewm_tu=>cs_status-arrived
                      iv_hours     = 1
                      it_docno     = VALUE #( ( `80004711` ) ( `80004712` ) )
            CHANGING  cs_ewm       = cs_ewm ).
    tu_add( EXPORTING iv_number    = '1000000002'
                      iv_ext       = 'TOUR-SOUTH-1'
                      iv_status    = zabaputil_if_bus_ewm_tu=>cs_status-planned
                      iv_hours     = 5
                      it_docno     = VALUE #( ( `80000123` ) ( `80004713` ) )
            CHANGING  cs_ewm       = cs_ewm ).
    tu_add( EXPORTING iv_number    = '1000000003'
                      iv_ext       = 'TOUR-WEST-1'
                      iv_door      = 'D02'
                      iv_lic_plate = 'XX-AB 1234'
                      iv_status    = zabaputil_if_bus_ewm_tu=>cs_status-loaded
                      iv_hours     = 0
                      it_docno     = VALUE #( ( `80004710` ) )
            CHANGING  cs_ewm       = cs_ewm ).
    " its one handling unit is on board
    READ TABLE cs_ewm-t_tu_dlv INTO DATA(ls_tu_dlv) WITH KEY tu_num = '000000001000000003'.
    ls_tu_dlv-huident = ewm_hu_get( is_ewm     = cs_ewm
                                    iv_lgnum   = c_ewm_lgnum
                                    iv_huident = '112345678000000338' )-huident.
    INSERT ls_tu_dlv INTO TABLE cs_ewm-t_tu_dlv.

  ENDMETHOD.

  METHOD dlv_status_add.

    DATA ls_status TYPE zabaputil_if_bus_ewm_dlv=>ty_s_dlv_status.
    DATA lv_docno  TYPE string.

    lv_docno = plain( iv_docno ).
    LOOP AT cs_ewm-t_dlv_header INTO DATA(ls_header).
      IF plain( ls_header-docno ) = lv_docno.
        ls_status-docid = ls_header-docid.
        ls_status-docno = ls_header-docno.
      ENDIF.
    ENDLOOP.
    ls_status-status_type  = zabaputil_if_bus_ewm_dlv=>cs_status_type-wave.
    ls_status-status_value = iv_wave.
    INSERT ls_status INTO TABLE cs_ewm-t_dlv_status.
    ls_status-status_type  = zabaputil_if_bus_ewm_dlv=>cs_status_type-picking.
    ls_status-status_value = iv_picking.
    INSERT ls_status INTO TABLE cs_ewm-t_dlv_status.
    ls_status-status_type  = zabaputil_if_bus_ewm_dlv=>cs_status_type-loading.
    ls_status-status_value = iv_loading.
    INSERT ls_status INTO TABLE cs_ewm-t_dlv_status.
    ls_status-status_type  = zabaputil_if_bus_ewm_dlv=>cs_status_type-goods_issue.
    ls_status-status_value = iv_goods_issue.
    INSERT ls_status INTO TABLE cs_ewm-t_dlv_status.

  ENDMETHOD.

  METHOD dlv_hu_add.

    DATA ls_ref   TYPE zabaputil_if_bus_ewm_hu=>ty_s_huref.
    DATA lv_docno TYPE string.

    lv_docno = plain( iv_docno ).
    LOOP AT cs_ewm-t_dlv_header INTO DATA(ls_header).
      IF plain( ls_header-docno ) = lv_docno.
        ls_ref-doccat = ls_header-doccat.
        ls_ref-docid  = ls_header-docid.
      ENDIF.
    ENDLOOP.
    ls_ref-guid_hu = ewm_hu_get( is_ewm     = cs_ewm
                                 iv_lgnum   = c_ewm_lgnum
                                 iv_huident = iv_huident )-guid_hu.
    INSERT ls_ref INTO TABLE cs_ewm-t_hu_ref.

  ENDMETHOD.

  METHOD tu_add.

    DATA ls_tu     TYPE zabaputil_if_bus_ewm_tu=>ty_s_tu.
    DATA ls_tu_dlv TYPE zabaputil_if_bus_ewm_tu=>ty_s_bo_tu_dlv.
    DATA lv_docno  TYPE string.

    ls_tu-tu_num        = zabaputil_cl_util_util_context=>conv_alpha_in( iv_value  = iv_number
                                                                         iv_length = 18 ).
    ls_tu-tu_sr_act_num = ls_tu-tu_num.
    ls_tu-tu_num_ext    = iv_ext.
    ls_tu-lgnum         = c_ewm_lgnum.
    ls_tu-act_dir       = zabaputil_if_bus_ewm_tu=>cs_direction-outbound.
    ls_tu-tsp           = 'CARRIER01'.
    ls_tu-mtr           = 'TRUCK'.
    ls_tu-lic_plate     = iv_lic_plate.
    ls_tu-door          = iv_door.
    ls_tu-status        = iv_status.
    ls_tu-start_plan    = trunc( zabaputil_cl_util_util_context=>time_add_seconds(
                                     time    = zabaputil_cl_util_util_context=>time_get_timestampl( )
                                     seconds = iv_hours * 3600 ) ).
    INSERT ls_tu INTO TABLE cs_ewm-t_tu.

    LOOP AT it_docno INTO DATA(lv_number).
      lv_docno = plain( lv_number ).
      LOOP AT cs_ewm-t_dlv_header INTO DATA(ls_header).
        IF plain( ls_header-docno ) = lv_docno.
          CLEAR ls_tu_dlv.
          ls_tu_dlv-tu_num        = ls_tu-tu_num.
          ls_tu_dlv-tu_sr_act_num = ls_tu-tu_sr_act_num.
          ls_tu_dlv-lgnum         = c_ewm_lgnum.
          ls_tu_dlv-docid         = ls_header-docid.
          ls_tu_dlv-doccat        = ls_header-doccat.
          ls_tu_dlv-docno         = ls_header-docno.
          INSERT ls_tu_dlv INTO TABLE cs_ewm-t_tu_dlv.
        ENDIF.
      ENDLOOP.
    ENDLOOP.

  ENDMETHOD.

  METHOD dlv_item_add.

    DATA ls_item  TYPE zabaputil_if_bus_ewm_dlv=>ty_s_proci_o.
    DATA lv_docno TYPE string.

    lv_docno = plain( iv_docno ).
    LOOP AT cs_ewm-t_dlv_header INTO DATA(ls_header).
      IF plain( ls_header-docno ) = lv_docno.
        ls_item-docid  = ls_header-docid.
        ls_item-docno  = ls_header-docno.
        ls_item-doccat = ls_header-doccat.
      ENDIF.
    ENDLOOP.
    DATA(ls_product) = ewm_product_get( is_ewm   = cs_ewm
                                        iv_matnr = iv_matnr ).
    ls_item-itemid         = guid( iv_area   = 6
                                   iv_number = lines( cs_ewm-t_dlv_item ) + 1 ).
    ls_item-itemno         = iv_itemno.
    ls_item-itemcat        = 'DLV'.
    ls_item-itemtype       = 'ODLV'.
    ls_item-productid      = ls_product-matid.
    ls_item-productno      = ls_product-matnr.
    ls_item-batchno        = iv_charg.
    ls_item-qty            = iv_quan.
    ls_item-uom            = ls_product-meins.
    ls_item-stock_category = 'F2'.
    ls_item-stock_owner    = '1000'.
    INSERT ls_item INTO TABLE cs_ewm-t_dlv_item.

  ENDMETHOD.

  METHOD ewm_initial_inbound.

    " put away yesterday: nothing of it is left in the goods receipt area
    inb_add( EXPORTING iv_number = 1 iv_docno = '180000100' iv_partyno = '100200' iv_party = 'Supplier 009'
                       iv_door = 'D01' iv_lgpla = 'GR-01' iv_planned = -1560 iv_arrived = 1500 CHANGING cs_ewm = cs_ewm ).
    inb_item_add( EXPORTING iv_docno = '180000100' iv_itemno = '10' iv_matnr = 'V-500' iv_quan = 5 iv_quan_gr = 5 CHANGING cs_ewm = cs_ewm ).

    " received, their handling units wait on the staging bays for their putaway tasks
    inb_add( EXPORTING iv_number = 2 iv_docno = '180000104' iv_partyno = '100100' iv_party = 'Supplier 008'
                       iv_door = 'D01' iv_lgpla = 'GR-01' iv_planned = -150 iv_arrived = 140 CHANGING cs_ewm = cs_ewm ).
    inb_item_add( EXPORTING iv_docno = '180000104' iv_itemno = '10' iv_matnr = 'P-100' iv_quan = 20 iv_quan_gr = 20 CHANGING cs_ewm = cs_ewm ).
    inb_item_add( EXPORTING iv_docno = '180000104' iv_itemno = '20' iv_matnr = 'V-500' iv_quan = 10 iv_quan_gr = 10 CHANGING cs_ewm = cs_ewm ).
    " the pumps are put away already, the sealant waits
    inb_add( EXPORTING iv_number = 3 iv_docno = '180000105' iv_partyno = '100300' iv_party = 'Supplier 010'
                       iv_door = 'D02' iv_lgpla = 'GR-02' iv_planned = -90 iv_arrived = 80 CHANGING cs_ewm = cs_ewm ).
    inb_item_add( EXPORTING iv_docno = '180000105' iv_itemno = '10' iv_matnr = 'C-200' iv_charg = 'B2024003' iv_quan = 15 iv_quan_gr = 15
                  CHANGING cs_ewm = cs_ewm ).
    inb_item_add( EXPORTING iv_docno = '180000105' iv_itemno = '20' iv_matnr = 'P-100' iv_quan = 10 iv_quan_gr = 10 CHANGING cs_ewm = cs_ewm ).
    DATA(lt_huident) = VALUE string_table( ( `112345678000000208` ) ( `112345678000000215` ) ).
    LOOP AT lt_huident INTO DATA(lv_huident).
      INSERT VALUE #( guid_hu = ewm_hu_get( is_ewm = cs_ewm iv_lgnum = c_ewm_lgnum iv_huident = lv_huident )-guid_hu
                      doccat  = 'PDI'
                      docid   = guid( iv_area = 7 iv_number = 2 ) ) INTO TABLE cs_ewm-t_hu_ref.
    ENDLOOP.
    INSERT VALUE #( guid_hu = ewm_hu_get( is_ewm = cs_ewm iv_lgnum = c_ewm_lgnum iv_huident = '112345678000000222' )-guid_hu
                    doccat  = 'PDI'
                    docid   = guid( iv_area = 7 iv_number = 3 ) ) INTO TABLE cs_ewm-t_hu_ref.

    " arrived, nothing received yet - what the scanner receives on the sample warehouse
    inb_add( EXPORTING iv_number = 4 iv_docno = '180000103' iv_partyno = '100100' iv_party = 'Supplier 008'
                       iv_door = 'D02' iv_lgpla = 'GR-02' iv_planned = -40 iv_arrived = 25 CHANGING cs_ewm = cs_ewm ).
    inb_item_add( EXPORTING iv_docno = '180000103' iv_itemno = '10' iv_matnr = 'P-200' iv_quan = 200 CHANGING cs_ewm = cs_ewm ).
    inb_item_add( EXPORTING iv_docno = '180000103' iv_itemno = '20' iv_matnr = 'V-500' iv_quan = 24 CHANGING cs_ewm = cs_ewm ).
    inb_item_add( EXPORTING iv_docno = '180000103' iv_itemno = '30' iv_matnr = 'C-200' iv_charg = 'B2024003' iv_quan = 20 CHANGING cs_ewm = cs_ewm ).

    " expected: one is late, two are still to come
    inb_add( EXPORTING iv_number = 5 iv_docno = '180000107' iv_partyno = '100500' iv_party = 'Supplier 012'
                       iv_door = 'D01' iv_lgpla = 'GR-01' iv_planned = -75 CHANGING cs_ewm = cs_ewm ).
    inb_item_add( EXPORTING iv_docno = '180000107' iv_itemno = '10' iv_matnr = 'R-300' iv_quan = 120 CHANGING cs_ewm = cs_ewm ).
    inb_add( EXPORTING iv_number = 6 iv_docno = '180000101' iv_partyno = '100400' iv_party = 'Supplier 011'
                       iv_door = 'D01' iv_lgpla = 'GR-01' iv_planned = 45 CHANGING cs_ewm = cs_ewm ).
    inb_item_add( EXPORTING iv_docno = '180000101' iv_itemno = '10' iv_matnr = 'P-200' iv_quan = 500 CHANGING cs_ewm = cs_ewm ).
    inb_item_add( EXPORTING iv_docno = '180000101' iv_itemno = '20' iv_matnr = 'P-300' iv_charg = 'B2602' iv_quan = 12 CHANGING cs_ewm = cs_ewm ).
    inb_add( EXPORTING iv_number = 7 iv_docno = '180000102' iv_partyno = '100200' iv_party = 'Supplier 009'
                       iv_door = 'D02' iv_lgpla = 'GR-02' iv_planned = 180 CHANGING cs_ewm = cs_ewm ).
    inb_item_add( EXPORTING iv_docno = '180000102' iv_itemno = '10' iv_matnr = 'V-500' iv_quan = 40 CHANGING cs_ewm = cs_ewm ).

  ENDMETHOD.

  METHOD inb_add.

    DATA ls_header TYPE zabaputil_if_bus_ewm_dlv=>ty_s_whrhead_in.

    DATA(lv_now) = zabaputil_cl_util_util_context=>time_get_timestampl( ).
    ls_header-docid     = guid( iv_area   = 7
                                iv_number = iv_number ).
    ls_header-docno     = zabaputil_cl_util_util_context=>conv_alpha_in( iv_value  = iv_docno
                                                                         iv_length = 35 ).
    ls_header-doccat    = 'PDI'.
    ls_header-doctype   = 'INB'.
    ls_header-whno      = c_ewm_lgnum.
    ls_header-partyno   = iv_partyno.
    ls_header-partyname = iv_party.
    ls_header-door      = iv_door.
    ls_header-lgpla     = iv_lgpla.
    IF iv_planned < 0.
      ls_header-tst_planned = trunc( zabaputil_cl_util_util_context=>time_subtract_seconds( time    = lv_now
                                                                                            seconds = abs( iv_planned ) * 60 ) ).
    ELSE.
      ls_header-tst_planned = trunc( zabaputil_cl_util_util_context=>time_add_seconds( time    = lv_now
                                                                                       seconds = iv_planned * 60 ) ).
    ENDIF.
    IF iv_arrived > 0.
      ls_header-tst_arrival = ewm_time( iv_arrived ).
    ENDIF.
    INSERT ls_header INTO TABLE cs_ewm-t_inb_header.

  ENDMETHOD.

  METHOD inb_item_add.

    DATA ls_item  TYPE zabaputil_if_bus_ewm_dlv=>ty_s_whritem_in.
    DATA lv_docno TYPE string.

    lv_docno = plain( iv_docno ).
    LOOP AT cs_ewm-t_inb_header INTO DATA(ls_header).
      IF plain( ls_header-docno ) = lv_docno.
        ls_item-docid  = ls_header-docid.
        ls_item-docno  = ls_header-docno.
        ls_item-doccat = ls_header-doccat.
      ENDIF.
    ENDLOOP.
    DATA(ls_product) = ewm_product_get( is_ewm   = cs_ewm
                                        iv_matnr = iv_matnr ).
    ls_item-itemid    = guid( iv_area   = 8
                              iv_number = lines( cs_ewm-t_inb_item ) + 1 ).
    ls_item-itemno    = iv_itemno.
    ls_item-itemcat   = 'DLV'.
    ls_item-itemtype  = 'IDLV'.
    ls_item-productid = ls_product-matid.
    ls_item-productno = ls_product-matnr.
    ls_item-batchno   = iv_charg.
    ls_item-qty       = iv_quan.
    ls_item-uom       = ls_product-meins.
    ls_item-qty_gr    = iv_quan_gr.
    INSERT ls_item INTO TABLE cs_ewm-t_inb_item.

  ENDMETHOD.

  METHOD ewm_initial_production.

    DATA ls_pmr TYPE zabaputil_if_bus_ewm_mfg=>ty_s_cons_overview.

    " the production supply areas beside the assembly - their batches are
    " staged there only, so the stock of the warehouse keeps its batches
    bin_add( EXPORTING iv_lgpla = 'PSA-01' iv_lgtyp = '9050' CHANGING cs_ewm = cs_ewm ).
    bin_add( EXPORTING iv_lgpla = 'PSA-02' iv_lgtyp = '9050' CHANGING cs_ewm = cs_ewm ).
    quant_add( EXPORTING iv_lgpla = 'PSA-01' iv_matnr = 'C-200' iv_charg = 'B2024005' iv_quan = '7.5' iv_days = 1 CHANGING cs_ewm = cs_ewm ).
    quant_add( EXPORTING iv_lgpla = 'PSA-01' iv_matnr = 'R-300' iv_quan = 10 iv_days = 1 CHANGING cs_ewm = cs_ewm ).
    quant_add( EXPORTING iv_lgpla = 'PSA-02' iv_matnr = 'C-200' iv_charg = 'B2024006' iv_quan = 8 iv_days = 1 CHANGING cs_ewm = cs_ewm ).
    quant_add( EXPORTING iv_lgpla = 'PSA-02' iv_matnr = 'P-200' iv_quan = 12 iv_days = 1 CHANGING cs_ewm = cs_ewm ).

    " the requests of the manufacturing orders 1000101 (released), 1000102 (created)
    " and 1000103 (released) - what is consumed is what PP confirms for them
    DATA(lt_pmr) = VALUE zabaputil_if_bus_ewm_mfg=>ty_t_cons_overview(
      lgnum = c_ewm_lgnum
      ( docno = '5000000101' itemno = '10' aufnr = '000001000101' matnr = 'C-200' charg = 'B2024005' lgpla = 'PSA-01'
        quan = '7.5' unit = 'KG' quan_plan = '12.5' quan_cons = 5 )
      ( docno = '5000000101' itemno = '20' aufnr = '000001000101' matnr = 'R-300' lgpla = 'PSA-01'
        quan = 0 unit = 'M' quan_plan = 25 quan_cons = 25 )
      ( docno = '5000000102' itemno = '10' aufnr = '000001000102' matnr = 'R-300' lgpla = 'PSA-01'
        quan = 10 unit = 'M' quan_plan = 10 )
      ( docno = '5000000102' itemno = '20' aufnr = '000001000102' matnr = 'P-200' lgpla = 'PSA-02'
        quan = 12 unit = 'PC' quan_plan = 40 )
      ( docno = '5000000103' itemno = '10' aufnr = '000001000103' matnr = 'C-200' charg = 'B2024006' lgpla = 'PSA-02'
        quan = 8 unit = 'KG' quan_plan = 20 quan_cons = 12 ) ).
    LOOP AT lt_pmr INTO ls_pmr.
      DATA(ls_product) = ewm_product_get( is_ewm   = cs_ewm
                                          iv_matnr = ls_pmr-matnr ).
      ls_pmr-matid    = ls_product-matid.
      ls_pmr-maktx    = ls_product-maktx.
      ls_pmr-cat      = 'F2'.
      ls_pmr-owner    = '1000'.
      ls_pmr-entitled = '1000'.
      LOOP AT cs_ewm-t_batch INTO DATA(ls_batch) WHERE matid = ls_product-matid AND charg = ls_pmr-charg.
        ls_pmr-batchid = ls_batch-batchid.
      ENDLOOP.
      INSERT ls_pmr INTO TABLE cs_ewm-t_pmr.
    ENDLOOP.

  ENDMETHOD.

  METHOD mm_inv_get.

    IF mv_mm_inv_loaded = abap_false.
      TRY.
          zabaputil_cl_util_util_db=>load_by_handle(
            EXPORTING uname   = zabaputil_cl_util_util_context=>context_get_user_tech( )
                      handle  = c_handle
                      handle2 = `MM_INV`
            IMPORTING result  = ms_mm_inv ).
        CATCH cx_root.
          " nothing stored, or no table: the initial data
          ms_mm_inv = mm_inv_initial( ).
      ENDTRY.
      mv_mm_inv_loaded = abap_true.
    ENDIF.
    result = ms_mm_inv.

  ENDMETHOD.

  METHOD mm_inv_set.

    ms_mm_inv = is_mm_inv.
    mv_mm_inv_loaded = abap_true.
    IF iv_commit = abap_true.
      TRY.
          zabaputil_cl_util_util_db=>save( uname   = zabaputil_cl_util_util_context=>context_get_user_tech( )
                                           handle  = c_handle
                                           handle2 = `MM_INV`
                                           data    = ms_mm_inv ).
        CATCH cx_root.
          " no table: the data stay in memory
          RETURN.
      ENDTRY.
    ENDIF.

  ENDMETHOD.

  METHOD mm_inv_initial.

    DATA ls_ikpf TYPE zabaputil_if_bus_mm_inv=>ty_s_ikpf.
    DATA ls_iseg TYPE zabaputil_if_bus_mm_inv=>ty_s_iseg.

    DATA(lv_today) = zabaputil_cl_util_util_context=>time_get_utc_now( )-date.

    " the interval new documents get their numbers from
    result-last_iblnr = 100000200.

    " a document of unrestricted and inspection stock, with batches
    ls_ikpf-iblnr = '0100000101'.
    ls_ikpf-gjahr = lv_today(4).
    ls_ikpf-vgart = 'IB'.
    ls_ikpf-werks = '1000'.
    ls_ikpf-lgort = '0001'.
    ls_ikpf-bldat = lv_today.
    ls_ikpf-gidat = lv_today.
    ls_ikpf-usnam = 'USER99'.
    ls_ikpf-invnu = 'INV-A'.
    ls_ikpf-xblni = 'Hall 1'.
    INSERT ls_ikpf INTO TABLE result-t_ikpf.

    ls_iseg-iblnr = ls_ikpf-iblnr.
    ls_iseg-gjahr = ls_ikpf-gjahr.
    ls_iseg-werks = ls_ikpf-werks.
    ls_iseg-lgort = ls_ikpf-lgort.
    ls_iseg-usnam = ls_ikpf-usnam.
    ls_iseg-zeili = 1.
    ls_iseg-matnr = 'P-100'.
    ls_iseg-bstar = '1'.
    ls_iseg-meins = 'PC'.
    INSERT ls_iseg INTO TABLE result-t_iseg.
    ls_iseg-zeili = 2.
    ls_iseg-matnr = 'C-200'.
    ls_iseg-charg = 'B2024001'.
    ls_iseg-meins = 'KG'.
    INSERT ls_iseg INTO TABLE result-t_iseg.
    ls_iseg-zeili = 3.
    ls_iseg-charg = 'B2024002'.
    ls_iseg-bstar = '2'.
    INSERT ls_iseg INTO TABLE result-t_iseg.

    " a document of sales order stock, with posting block and frozen book inventory
    ls_ikpf-iblnr = '0100000102'.
    ls_ikpf-lgort = '0002'.
    ls_ikpf-sobkz = 'E'.
    ls_ikpf-sperr = 'X'.
    ls_ikpf-xbufi = 'X'.
    CLEAR: ls_ikpf-invnu, ls_ikpf-xblni.
    INSERT ls_ikpf INTO TABLE result-t_ikpf.

    CLEAR ls_iseg.
    ls_iseg-iblnr = ls_ikpf-iblnr.
    ls_iseg-gjahr = ls_ikpf-gjahr.
    ls_iseg-werks = ls_ikpf-werks.
    ls_iseg-lgort = ls_ikpf-lgort.
    ls_iseg-sobkz = ls_ikpf-sobkz.
    ls_iseg-usnam = ls_ikpf-usnam.
    ls_iseg-zeili = 1.
    ls_iseg-matnr = 'S-400'.
    ls_iseg-bstar = '1'.
    ls_iseg-meins = 'PC'.
    ls_iseg-kdauf = '0000004711'.
    ls_iseg-kdpos = 10.
    INSERT ls_iseg INTO TABLE result-t_iseg.

    mm_inv_initial_count( CHANGING cs_mm_inv = result ).

  ENDMETHOD.

  METHOD mm_get.

    IF mv_mm_loaded = abap_false.
      TRY.
          zabaputil_cl_util_util_db=>load_by_handle(
            EXPORTING uname   = zabaputil_cl_util_util_context=>context_get_user_tech( )
                      handle  = c_handle
                      handle2 = `MM`
            IMPORTING result  = ms_mm ).
        CATCH cx_root.
          " nothing stored, or no table: the initial data
          ms_mm = mm_initial( ).
      ENDTRY.
      mv_mm_loaded = abap_true.
    ENDIF.
    result = ms_mm.

  ENDMETHOD.

  METHOD mm_set.

    warehouse_pristine = abap_false.

    ms_mm = is_mm.
    mv_mm_loaded = abap_true.
    IF iv_commit = abap_true.
      TRY.
          zabaputil_cl_util_util_db=>save( uname   = zabaputil_cl_util_util_context=>context_get_user_tech( )
                                           handle  = c_handle
                                           handle2 = `MM`
                                           data    = ms_mm ).
        CATCH cx_root.
          " no table: the data stay in memory
          RETURN.
      ENDTRY.
    ENDIF.

  ENDMETHOD.

  METHOD mm_initial.

    " the interval new material documents get their numbers from
    result-last_mblnr = '4900000100'.

    mm_material_add( EXPORTING iv_matnr = 'P-100' iv_meins = 'PC' CHANGING cs_mm = result ).
    mm_material_add( EXPORTING iv_matnr = 'P-200' iv_meins = 'PC' CHANGING cs_mm = result ).
    mm_material_add( EXPORTING iv_matnr = 'C-200' iv_meins = 'KG' iv_xchpf = abap_true CHANGING cs_mm = result ).
    mm_material_add( EXPORTING iv_matnr = 'P-300' iv_meins = 'PC' iv_xchpf = abap_true CHANGING cs_mm = result ).
    mm_material_add( EXPORTING iv_matnr = 'V-500' iv_meins = 'PC' CHANGING cs_mm = result ).
    mm_material_add( EXPORTING iv_matnr = 'R-300' iv_meins = 'M' CHANGING cs_mm = result ).
    mm_material_add( EXPORTING iv_matnr = 'S-400' iv_meins = 'PC' CHANGING cs_mm = result ).
    mm_material_add( EXPORTING iv_matnr = 'P-109' iv_meins = 'PC' CHANGING cs_mm = result ).
    " a measuring device with serial numbers - no product of the warehouse
    mm_material_add( EXPORTING iv_matnr = 'M-700' iv_mtart = 'FERT' iv_meins = 'PC' iv_sernp = 'Z001' CHANGING cs_mm = result ).
    result-t_makt = VALUE #(
      ( matnr = 'M-700' spras = 'E' maktx = 'Measuring device, digital' maktg = 'MEASURING DEVICE, DIGITAL' ) ).

    mm_initial_master( CHANGING cs_mm = result ).
    mm_initial_stock( CHANGING cs_mm = result ).
    mm_initial_issues( CHANGING cs_mm = result ).
    mm_initial_documents( CHANGING cs_mm = result ).

    result-t_t001l = VALUE #(
      ( werks = '1000' lgort = '0001' lgobe = 'Main warehouse' )
      ( werks = '1000' lgort = '0002' lgobe = 'Finished goods' )
      ( werks = '2000' lgort = '0001' lgobe = 'Main warehouse' ) ).

    " two company codes, a plant each - plant 2000 is not managed by EWM
    result-t_t001 = VALUE #(
      ( bukrs = '1000' butxt = 'Entity 001' ort01 = 'Kassel' land1 = 'DE' waers = 'EUR' spras = 'E' ktopl = 'INT' )
      ( bukrs = '2000' butxt = 'Entity 002' ort01 = 'Vienna' land1 = 'AT' waers = 'EUR' spras = 'E' ktopl = 'INT' ) ).
    result-t_t001k = VALUE #(
      ( bwkey = '1000' bukrs = '1000' )
      ( bwkey = '2000' bukrs = '2000' ) ).
    result-t_t001w = VALUE #(
      ( werks = '1000' name1 = 'Plant Kassel' bwkey = '1000' stras = 'Street 001 1' pstlz = '34123' ort01 = 'Kassel' land1 = 'DE' spras = 'E' vkorg = '1000' )
      ( werks = '2000' name1 = 'Plant Vienna' bwkey = '2000' stras = 'Street 002 5' pstlz = '1220' ort01 = 'Vienna' land1 = 'AT' spras = 'E' vkorg = '2000' ) ).

    " the movement types of transfer postings and goods issues, in English
    result-t_t156t = VALUE #(
      ( spras = 'E' bwart = '202' btext = 'GI cost center rev.' )
      ( spras = 'E' bwart = '262' btext = 'GI for order rev.' )
      ( spras = 'E' bwart = '302' btext = 'TF plnt to plnt rev.' )
      ( spras = 'E' bwart = '312' btext = 'TF within plnt rev.' )
      ( spras = 'E' bwart = '501' btext = 'GR without PO' )
      ( spras = 'E' bwart = '502' btext = 'GR without PO rev.' )
      ( spras = 'E' bwart = '551' btext = 'GI scrapping' )
      ( spras = 'E' bwart = '552' btext = 'GI scrapping rev.' )
      ( spras = 'E' bwart = '561' btext = 'Initial stock entry' )
      ( spras = 'E' bwart = '562' btext = 'Initial entry rev.' )
      ( spras = 'E' bwart = '601' btext = 'GI for delivery' )
      ( spras = 'E' bwart = '602' btext = 'GI delivery rev.' )
      ( spras = 'E' bwart = '701' btext = 'Phys. inv. diff. GR' )
      ( spras = 'E' bwart = '702' btext = 'Phys. inv. diff. GI' )
      ( spras = 'E' bwart = '201' btext = 'GI for cost center' )
      ( spras = 'E' bwart = '261' btext = 'GI for order' )
      ( spras = 'E' bwart = '301' btext = 'TF tfr plnt to plnt' )
      ( spras = 'E' bwart = '311' btext = 'TF tfr within plant' )
      ( spras = 'E' bwart = '311' sobkz = 'E' btext = 'TF tfr in plant SO' )
      ( spras = 'E' bwart = '321' btext = 'TF quality to unr.' )
      ( spras = 'E' bwart = '322' btext = 'TF unr. to quality' )
      ( spras = 'E' bwart = '343' btext = 'TF blocked to unr.' )
      ( spras = 'E' bwart = '344' btext = 'TF unr. to blocked' ) ).

    " a reservation of a production order and of a cost center
    result-t_resb = VALUE #(
      ( rsnum = '0000004711' rspos = '0001' matnr = 'P-100' werks = '1000' lgort = '0001'
        bwart = '261' bdmng = 6 meins = 'PC' aufnr = '000001000123' )
      ( rsnum = '0000004711' rspos = '0002' matnr = 'C-200' werks = '1000' lgort = '0001' charg = 'B2024001'
        bwart = '201' bdmng = 25 meins = 'KG' kostl = '0000004711' ) ).

  ENDMETHOD.

  METHOD mm_initial_issues.

    DATA lv_month  TYPE d.
    DATA lv_budat  TYPE d.
    DATA lv_mblnr  TYPE n LENGTH 10 VALUE '4800000000'.
    DATA lv_seed   TYPE i.
    DATA lv_factor TYPE p LENGTH 5 DECIMALS 2.
    DATA lv_spread TYPE i.
    DATA lv_menge  TYPE p LENGTH 13 DECIMALS 0.
    DATA ls_mkpf   TYPE zabaputil_if_bus_mm_gmvt=>ty_s_mkpf.
    DATA ls_mseg   TYPE zabaputil_if_bus_mm_gmvt=>ty_s_mseg.

    " a year of goods issues of the goods of the hall in plant 1000: one delivery a month
    " on the 10th of the twelve months before this one and on the 1st of this month, as
    " much as a common month of its season, varied by its XYZ class; now and then a
    " consumption for an order and a reversal
    DATA(lv_today) = zabaputil_cl_util_util_context=>time_get_utc_now( )-date.
    lv_month = |{ lv_today(6) }01|.
    DO 12 TIMES.
      lv_month = lv_month - 1.
      lv_month = |{ lv_month(6) }01|.
    ENDDO.

    DO 13 TIMES.

      DATA(lv_index) = sy-index.
      lv_budat = COND #( WHEN lv_index = 13 THEN lv_month ELSE |{ lv_month(6) }10| ).

      LOOP AT hall_goods( ) INTO DATA(ls_good).

        " the season of the month
        DATA(lv_mm) = CONV i( lv_month+4(2) ).
        lv_factor = SWITCH #( ls_good-season
                              WHEN 'W' THEN COND #( WHEN lv_mm >= 11 OR lv_mm <= 2 THEN '1.8'
                                                    WHEN lv_mm = 3 OR lv_mm = 10 THEN '1.0' ELSE '0.4' )
                              WHEN 'F' THEN COND #( WHEN lv_mm = 12 OR lv_mm <= 2 THEN '2.6'
                                                    WHEN lv_mm = 11 OR lv_mm = 3 THEN '0.8' ELSE '0' )
                              WHEN 'S' THEN COND #( WHEN lv_mm >= 3 AND lv_mm <= 5 THEN '2.0'
                                                    WHEN lv_mm >= 6 AND lv_mm <= 8 THEN '1.0' ELSE '0.4' )
                              WHEN 'U' THEN COND #( WHEN lv_mm >= 5 AND lv_mm <= 8 THEN '1.8'
                                                    WHEN lv_mm = 4 OR lv_mm = 9 THEN '1.0' ELSE '0.3' )
                              ELSE '1.0' ).
        " and the month's own variation: X up to 10 %, Y up to 30 %, Z up to 70 %
        lv_spread = SWITCH #( ls_good-xyz WHEN 'X' THEN 10 WHEN 'Y' THEN 30 ELSE 70 ).
        lv_factor = lv_factor * ( 100 - lv_spread + 2 * lv_spread * next_random( CHANGING cv_seed = lv_seed ) / 100 ) / 100.
        lv_menge  = ls_good-demand * lv_factor.
        IF lv_menge <= 0.
          CONTINUE.
        ENDIF.

        lv_mblnr = lv_mblnr + 1.
        CLEAR: ls_mkpf, ls_mseg.
        ls_mkpf-mblnr = lv_mblnr.
        ls_mkpf-mjahr = lv_budat(4).
        ls_mkpf-vgart = 'WL'.
        ls_mkpf-blart = 'WL'.
        ls_mkpf-bldat = lv_budat.
        ls_mkpf-budat = lv_budat.
        ls_mkpf-cpudt = lv_budat.
        ls_mkpf-usnam = 'USER99'.
        INSERT ls_mkpf INTO TABLE cs_mm-t_mkpf.
        ls_mseg-mblnr      = ls_mkpf-mblnr.
        ls_mseg-mjahr      = ls_mkpf-mjahr.
        ls_mseg-zeile      = 1.
        ls_mseg-bwart      = '601'.
        ls_mseg-matnr      = ls_good-matnr.
        ls_mseg-werks      = '1000'.
        ls_mseg-lgort      = '0001'.
        ls_mseg-shkzg      = 'H'.
        ls_mseg-menge      = lv_menge.
        ls_mseg-meins      = 'PC'.
        ls_mseg-erfmg      = lv_menge.
        ls_mseg-erfme      = 'PC'.
        ls_mseg-budat_mkpf = ls_mkpf-budat.
        ls_mseg-cpudt_mkpf = ls_mkpf-cpudt.
        ls_mseg-usnam_mkpf = ls_mkpf-usnam.
        INSERT ls_mseg INTO TABLE cs_mm-t_mseg.

        " every seventh: a tenth of it back, or a tenth more for an order
        IF lv_mblnr MOD 7 = 0.
          lv_mblnr = lv_mblnr + 1.
          ls_mkpf-mblnr = lv_mblnr.
          ls_mkpf-vgart = 'WA'.
          ls_mkpf-blart = 'WA'.
          INSERT ls_mkpf INTO TABLE cs_mm-t_mkpf.
          ls_mseg-mblnr = lv_mblnr.
          ls_mseg-bwart = COND #( WHEN lv_mblnr MOD 2 = 0 THEN '602' ELSE '261' ).
          ls_mseg-shkzg = COND #( WHEN ls_mseg-bwart = '602' THEN 'S' ELSE 'H' ).
          ls_mseg-aufnr = COND #( WHEN ls_mseg-bwart = '261' THEN '000001000101' ELSE '' ).
          ls_mseg-menge = nmax( val1 = 1
                                val2 = lv_menge / 10 ).
          ls_mseg-erfmg = ls_mseg-menge.
          INSERT ls_mseg INTO TABLE cs_mm-t_mseg.
          CLEAR ls_mseg-aufnr.
        ENDIF.

      ENDLOOP.

      lv_month = lv_month + 31.
      lv_month = |{ lv_month(6) }01|.

    ENDDO.

  ENDMETHOD.

  METHOD mm_initial_documents.

    DATA ls_mkpf TYPE zabaputil_if_bus_mm_gmvt=>ty_s_mkpf.
    DATA ls_mseg TYPE zabaputil_if_bus_mm_gmvt=>ty_s_mseg.
    DATA lt_mseg TYPE zabaputil_if_bus_mm_gmvt=>ty_t_mseg.
    DATA lv_mblnr TYPE n LENGTH 10 VALUE '4900000090'.
    DATA lv_budat TYPE d.

    DATA(lv_today) = zabaputil_cl_util_util_context=>time_get_utc_now( )-date.

    " days back, user, header text, then the items: movement type, material, storage
    " location, batch, quantity, unit, sign and what the movement type needs
    DO 9 TIMES.
      CLEAR: ls_mkpf, lt_mseg.
      lv_budat = lv_today - 10 + sy-index.
      CASE sy-index.
        WHEN 1.
          ls_mkpf-bktxt = 'Initial count warehouse'.
          lt_mseg = VALUE #( ( bwart = '561' matnr = 'P-200' lgort = '0002' menge = 60 meins = 'PC' shkzg = 'S' ) ).
        WHEN 2.
          lt_mseg = VALUE #( ( bwart = '311' matnr = 'P-100' lgort = '0001' menge = 10 meins = 'PC' shkzg = 'H'
                               umwrk = '1000' umlgo = '0002' ) ).
        WHEN 3.
          ls_mkpf-bktxt = 'Workshop supplies'.
          lt_mseg = VALUE #( ( bwart = '201' matnr = 'V-500' lgort = '0001' menge = 8 meins = 'PC' shkzg = 'H'
                               kostl = '0000004200' sgtxt = 'Replacement valves line 2' ) ).
        WHEN 4.
          lt_mseg = VALUE #( ( bwart = '261' matnr = 'C-200' lgort = '0001' charg = 'B2024001' menge = '12.5'
                               meins = 'KG' shkzg = 'H' aufnr = '000001000123' ) ).
        WHEN 5.
          ls_mkpf-bktxt = 'Complaint inspection'.
          lt_mseg = VALUE #( ( bwart = '322' matnr = 'C-200' lgort = '0001' charg = 'B2024002' menge = '40.25'
                               meins = 'KG' shkzg = 'H' ) ).
        WHEN 6.
          lt_mseg = VALUE #( ( bwart = '344' matnr = 'V-500' lgort = '0001' menge = 12 meins = 'PC' shkzg = 'H' ) ).
        WHEN 7.
          ls_mkpf-bktxt = 'Adjustment plant Vienna'.
          lt_mseg = VALUE #( ( bwart = '301' matnr = 'P-100' lgort = '0001' menge = 8 meins = 'PC' shkzg = 'H'
                               umwrk = '2000' umlgo = '0001' ) ).
        WHEN 8.
          ls_mkpf-bktxt = 'Maintenance hall 2'.
          lt_mseg = VALUE #( ( bwart = '201' matnr = 'R-300' lgort = '0002' menge = 40 meins = 'M' shkzg = 'H'
                               kostl = '0000004200' )
                             ( bwart = '201' matnr = 'P-200' lgort = '0002' menge = 15 meins = 'PC' shkzg = 'H'
                               kostl = '0000004200' ) ).
        WHEN 9.
          lt_mseg = VALUE #( ( bwart = '311' matnr = 'C-200' lgort = '0002' charg = 'B2024001' menge = 5 meins = 'KG'
                               shkzg = 'H' umwrk = '1000' umlgo = '0001' umcha = 'B2024001' ) ).
      ENDCASE.

      lv_mblnr = lv_mblnr + 1.
      ls_mkpf-mblnr = lv_mblnr.
      ls_mkpf-mjahr = lv_budat(4).
      ls_mkpf-vgart = 'WA'.
      ls_mkpf-blart = 'WA'.
      ls_mkpf-bldat = lv_budat.
      ls_mkpf-budat = lv_budat.
      ls_mkpf-cpudt = lv_budat.
      ls_mkpf-cputm = '093000'.
      ls_mkpf-usnam = COND #( WHEN sy-index MOD 3 = 0 THEN 'SCHMIDT' ELSE 'USER99' ).
      INSERT ls_mkpf INTO TABLE cs_mm-t_mkpf.
      LOOP AT lt_mseg INTO ls_mseg.
        ls_mseg-mblnr      = ls_mkpf-mblnr.
        ls_mseg-mjahr      = ls_mkpf-mjahr.
        ls_mseg-zeile      = sy-tabix.
        ls_mseg-werks      = '1000'.
        ls_mseg-erfmg      = ls_mseg-menge.
        ls_mseg-erfme      = ls_mseg-meins.
        ls_mseg-budat_mkpf = ls_mkpf-budat.
        ls_mseg-cpudt_mkpf = ls_mkpf-cpudt.
        ls_mseg-cputm_mkpf = ls_mkpf-cputm.
        ls_mseg-usnam_mkpf = ls_mkpf-usnam.
        INSERT ls_mseg INTO TABLE cs_mm-t_mseg.
      ENDLOOP.
    ENDDO.

  ENDMETHOD.

  METHOD mm_initial_stock.

    cs_mm-t_stock = VALUE #(
      " the plant's own stock
      ( matnr = 'P-100' werks = '1000' lgort = '0001' labst = 120 insme = 10 meins = 'PC' )
      ( matnr = 'P-100' werks = '1000' lgort = '0002' labst = 35 speme = 5 meins = 'PC' )
      ( matnr = 'P-100' werks = '2000' lgort = '0001' labst = 48 meins = 'PC' )
      ( matnr = 'P-109' werks = '1000' lgort = '0001' meins = 'PC' )
      ( matnr = 'P-200' werks = '1000' lgort = '0002' labst = 210 meins = 'PC' )
      ( matnr = 'C-200' werks = '1000' lgort = '0001' charg = 'B2024001' labst = '212.5' meins = 'KG' )
      ( matnr = 'C-200' werks = '1000' lgort = '0001' charg = 'B2024002' labst = 80 insme = '40.25' meins = 'KG' )
      ( matnr = 'C-200' werks = '1000' lgort = '0002' charg = 'B2024001' labst = 15 speme = 25 meins = 'KG' )
      ( matnr = 'R-300' werks = '1000' lgort = '0002' labst = 640 meins = 'M' )
      ( matnr = 'V-500' werks = '1000' lgort = '0001' labst = 310 speme = 12 meins = 'PC' )
      ( matnr = 'M-700' werks = '1000' lgort = '0001' labst = 3 meins = 'PC' )
      " sales order stock, consignment, at the vendor, project stock, at the customer
      ( matnr = 'P-100' werks = '1000' lgort = '0001' sobkz = 'E' vbeln = '0000004711' posnr = '000010' labst = 4 meins = 'PC' )
      ( matnr = 'R-300' werks = '1000' lgort = '0002' sobkz = 'K' lifnr = '0000100200' labst = 200 meins = 'M' )
      ( matnr = 'R-300' werks = '1000' sobkz = 'O' lifnr = '0000100315' labst = 60 meins = 'M' )
      ( matnr = 'S-400' werks = '1000' lgort = '0001' sobkz = 'Q' pspnr = '00012345' labst = 2 meins = 'PC' )
      ( matnr = 'V-500' werks = '1000' sobkz = 'W' kunnr = '0000300010' labst = 24 meins = 'PC' ) ).

  ENDMETHOD.

  METHOD mm_material_add.

    DATA ls_mara TYPE zabaputil_if_bus_mm_mat=>ty_s_mara.
    DATA ls_marc TYPE zabaputil_if_bus_mm_mat=>ty_s_marc.

    ls_mara-matnr = iv_matnr.
    ls_mara-mtart = iv_mtart.
    ls_mara-meins = iv_meins.
    ls_mara-xchpf = iv_xchpf.
    INSERT ls_mara INTO TABLE cs_mm-t_mara.

    ls_marc-matnr = iv_matnr.
    ls_marc-xchpf = iv_xchpf.
    ls_marc-sernp = iv_sernp.
    ls_marc-werks = '1000'.
    INSERT ls_marc INTO TABLE cs_mm-t_marc.
    ls_marc-werks = '2000'.
    INSERT ls_marc INTO TABLE cs_mm-t_marc.

  ENDMETHOD.

  METHOD mm_initial_master.

    TYPES:
      BEGIN OF ty_s_master,
        matnr TYPE c LENGTH 40,
        matkl TYPE c LENGTH 9,
        brgew TYPE p LENGTH 7 DECIMALS 3,
        ntgew TYPE p LENGTH 7 DECIMALS 3,
        groes TYPE c LENGTH 32,
        wrkst TYPE c LENGTH 48,
        dispo TYPE c LENGTH 3,
        dismm TYPE c LENGTH 2,
        beskz TYPE c LENGTH 1,
        plifz TYPE p LENGTH 2 DECIMALS 0,
        eisbe TYPE p LENGTH 7 DECIMALS 3,
        minbe TYPE p LENGTH 7 DECIMALS 3,
      END OF ty_s_master.
    DATA lt_master TYPE STANDARD TABLE OF ty_s_master WITH EMPTY KEY.

    DATA(lv_today) = zabaputil_cl_util_util_context=>time_get_utc_now( )-date.

    lt_master = VALUE #(
      ( matnr = 'P-100' matkl = '001' brgew = '38.500' ntgew = '36.000' groes = 'DN 50, 420 x 260 x 310 mm'
        wrkst = 'EN-GJL-250' dispo = '001' dismm = 'VB' beskz = 'F' plifz = 14 eisbe = 4 minbe = 8 )
      ( matnr = 'P-109' matkl = '001' brgew = '41.200' ntgew = '39.000' groes = 'DN 50, 420 x 260 x 310 mm'
        wrkst = '1.4408' dispo = '001' dismm = 'VB' beskz = 'F' plifz = 21 eisbe = 2 minbe = 4 )
      ( matnr = 'P-200' matkl = '002' brgew = '0.026' ntgew = '0.024' groes = 'M8 x 40'
        wrkst = '8.8 zinc-plated' dispo = '002' dismm = 'VB' beskz = 'F' plifz = 5 eisbe = 2000 minbe = 5000 )
      ( matnr = 'C-200' matkl = '003' brgew = '5.400' ntgew = '5.000' groes = 'Bucket 5 kg'
        dispo = '002' dismm = 'PD' beskz = 'F' plifz = 10 eisbe = 50 )
      ( matnr = 'P-300' matkl = '003' brgew = '4.800' ntgew = '4.400' groes = 'Canister 5 l'
        wrkst = 'HLP 46' dispo = '002' dismm = 'PD' beskz = 'F' plifz = 7 eisbe = 20 )
      ( matnr = 'V-500' matkl = '001' brgew = '12.500' ntgew = '11.800' groes = 'DN 50, PN 16'
        wrkst = 'EN-GJS-400' dispo = '001' dismm = 'VB' beskz = 'F' plifz = 14 eisbe = 10 minbe = 20 )
      ( matnr = 'R-300' matkl = '002' brgew = '3.100' ntgew = '3.000' groes = '60,3 x 2,9 mm'
        wrkst = 'P235GH' dispo = '002' dismm = 'PD' beskz = 'F' plifz = 10 )
      ( matnr = 'S-400' matkl = '004' brgew = '95.000' ntgew = '88.000' groes = '1200 x 800 x 400 mm'
        wrkst = 'Sheet steel RAL 7035' dispo = '003' dismm = 'PD' beskz = 'F' plifz = 28 )
      ( matnr = 'M-700' matkl = '004' brgew = '1.200' ntgew = '0.900' groes = '180 x 90 x 45 mm'
        dispo = '003' dismm = 'ND' beskz = 'E' plifz = 0 ) ).

    LOOP AT cs_mm-t_mara ASSIGNING FIELD-SYMBOL(<ls_mara>).
      DATA(ls_master) = VALUE #( lt_master[ matnr = <ls_mara>-matnr ] OPTIONAL ).
      IF ls_master IS INITIAL.
        CONTINUE.
      ENDIF.
      <ls_mara>-matkl = ls_master-matkl.
      <ls_mara>-brgew = ls_master-brgew.
      <ls_mara>-ntgew = ls_master-ntgew.
      <ls_mara>-gewei = 'KG'.
      <ls_mara>-groes = ls_master-groes.
      <ls_mara>-wrkst = ls_master-wrkst.
      <ls_mara>-mbrsh = 'M'.
      <ls_mara>-ersda = '20230315'.
      <ls_mara>-ernam = 'MUELLER'.
      <ls_mara>-laeda = lv_today - 40.
      <ls_mara>-aenam = 'SCHMIDT'.
    ENDLOOP.
    LOOP AT cs_mm-t_marc ASSIGNING FIELD-SYMBOL(<ls_marc>) WHERE werks = '1000'.
      ls_master = VALUE #( lt_master[ matnr = <ls_marc>-matnr ] OPTIONAL ).
      IF ls_master IS INITIAL.
        CONTINUE.
      ENDIF.
      <ls_marc>-dispo = ls_master-dispo.
      <ls_marc>-dismm = ls_master-dismm.
      <ls_marc>-beskz = ls_master-beskz.
      <ls_marc>-plifz = ls_master-plifz.
      <ls_marc>-eisbe = ls_master-eisbe.
      <ls_marc>-minbe = ls_master-minbe.
      <ls_marc>-ekgrp = '001'.
    ENDLOOP.

  ENDMETHOD.

  METHOD mm_inv_initial_count.

    DATA ls_ikpf TYPE zabaputil_if_bus_mm_inv=>ty_s_ikpf.
    DATA ls_iseg TYPE zabaputil_if_bus_mm_inv=>ty_s_iseg.

    DATA(lv_today) = zabaputil_cl_util_util_context=>time_get_utc_now( )-date.

    ls_ikpf-gjahr = lv_today(4).
    ls_ikpf-vgart = 'IB'.
    ls_ikpf-werks = '1000'.
    ls_ikpf-bldat = lv_today.
    ls_ikpf-gidat = lv_today.
    ls_ikpf-usnam = 'USER99'.
    ls_iseg-gjahr = ls_ikpf-gjahr.
    ls_iseg-werks = ls_ikpf-werks.
    ls_iseg-usnam = ls_ikpf-usnam.
    ls_iseg-bstar = '1'.

    " to count: the measuring devices with their serial numbers, and the valves
    ls_ikpf-iblnr = '0100000103'.
    ls_ikpf-lgort = '0001'.
    INSERT ls_ikpf INTO TABLE cs_mm_inv-t_ikpf.
    ls_iseg-iblnr = ls_ikpf-iblnr.
    ls_iseg-lgort = ls_ikpf-lgort.
    ls_iseg-zeili = 1.
    ls_iseg-matnr = 'M-700'.
    ls_iseg-meins = 'PC'.
    INSERT ls_iseg INTO TABLE cs_mm_inv-t_iseg.
    ls_iseg-zeili = 2.
    ls_iseg-matnr = 'V-500'.
    INSERT ls_iseg INTO TABLE cs_mm_inv-t_iseg.

    " counted in part: the pipes are counted, the pumps not yet
    ls_ikpf-iblnr = '0100000104'.
    ls_ikpf-lgort = '0002'.
    ls_ikpf-zstat = 'A'.
    INSERT ls_ikpf INTO TABLE cs_mm_inv-t_ikpf.
    ls_iseg-iblnr = ls_ikpf-iblnr.
    ls_iseg-lgort = ls_ikpf-lgort.
    ls_iseg-zeili = 1.
    ls_iseg-matnr = 'P-100'.
    ls_iseg-meins = 'PC'.
    INSERT ls_iseg INTO TABLE cs_mm_inv-t_iseg.
    ls_iseg-zeili = 2.
    ls_iseg-matnr = 'R-300'.
    ls_iseg-meins = 'M'.
    ls_iseg-xzael = 'X'.
    ls_iseg-buchm = 640.
    ls_iseg-menge = 640.
    ls_iseg-erfmg = 640.
    ls_iseg-erfme = 'M'.
    ls_iseg-zldat = lv_today.
    ls_iseg-usnaz = 'USER99'.
    INSERT ls_iseg INTO TABLE cs_mm_inv-t_iseg.

    " counted and posted: done
    CLEAR ls_iseg.
    ls_ikpf-iblnr = '0100000105'.
    ls_ikpf-lgort = '0001'.
    ls_ikpf-zstat = 'X'.
    ls_ikpf-dstat = 'X'.
    INSERT ls_ikpf INTO TABLE cs_mm_inv-t_ikpf.
    ls_iseg-iblnr = ls_ikpf-iblnr.
    ls_iseg-gjahr = ls_ikpf-gjahr.
    ls_iseg-werks = ls_ikpf-werks.
    ls_iseg-lgort = ls_ikpf-lgort.
    ls_iseg-usnam = ls_ikpf-usnam.
    ls_iseg-bstar = '1'.
    ls_iseg-zeili = 1.
    ls_iseg-matnr = 'P-109'.
    ls_iseg-meins = 'PC'.
    ls_iseg-xzael = 'X'.
    ls_iseg-xnull = 'X'.
    ls_iseg-zldat = lv_today.
    ls_iseg-usnaz = 'USER99'.
    INSERT ls_iseg INTO TABLE cs_mm_inv-t_iseg.


    " counted completely, the differences not posted yet: the finished goods store
    CLEAR ls_iseg.
    ls_ikpf-iblnr = '0100000106'.
    ls_ikpf-lgort = '0002'.
    ls_ikpf-zstat = 'X'.
    ls_ikpf-dstat = ' '.
    ls_ikpf-zldat = lv_today.
    ls_ikpf-invnu = 'INV-B'.
    ls_ikpf-xblni = 'Hall 2'.
    INSERT ls_ikpf INTO TABLE cs_mm_inv-t_ikpf.
    ls_iseg-iblnr = ls_ikpf-iblnr.
    ls_iseg-gjahr = ls_ikpf-gjahr.
    ls_iseg-werks = ls_ikpf-werks.
    ls_iseg-lgort = ls_ikpf-lgort.
    ls_iseg-usnam = ls_ikpf-usnam.
    ls_iseg-bstar = '1'.
    ls_iseg-xzael = 'X'.
    ls_iseg-zldat = lv_today.
    ls_iseg-usnaz = 'SCHMIDT'.
    ls_iseg-zeili = 1.
    ls_iseg-matnr = 'P-200'.
    ls_iseg-meins = 'PC'.
    ls_iseg-buchm = 210.
    ls_iseg-menge = 204.
    INSERT ls_iseg INTO TABLE cs_mm_inv-t_iseg.
    ls_iseg-zeili = 2.
    ls_iseg-matnr = 'P-100'.
    ls_iseg-buchm = 35.
    ls_iseg-menge = 33.
    INSERT ls_iseg INTO TABLE cs_mm_inv-t_iseg.
    ls_iseg-zeili = 3.
    ls_iseg-matnr = 'C-200'.
    ls_iseg-charg = 'B2024001'.
    ls_iseg-meins = 'KG'.
    ls_iseg-buchm = 15.
    ls_iseg-menge = 15.
    INSERT ls_iseg INTO TABLE cs_mm_inv-t_iseg.
    ls_iseg-zeili = 4.
    ls_iseg-matnr = 'R-300'.
    CLEAR ls_iseg-charg.
    ls_iseg-meins = 'M'.
    ls_iseg-buchm = 640.
    ls_iseg-menge = 652.
    INSERT ls_iseg INTO TABLE cs_mm_inv-t_iseg.
    LOOP AT cs_mm_inv-t_iseg ASSIGNING FIELD-SYMBOL(<ls_iseg>) WHERE iblnr = ls_ikpf-iblnr.
      <ls_iseg>-erfmg = <ls_iseg>-menge.
      <ls_iseg>-erfme = <ls_iseg>-meins.
    ENDLOOP.

  ENDMETHOD.

  METHOD mm_pur_get.

    IF mv_mm_pur_loaded = abap_false.
      TRY.
          zabaputil_cl_util_util_db=>load_by_handle(
            EXPORTING uname   = zabaputil_cl_util_util_context=>context_get_user_tech( )
                      handle  = c_handle
                      handle2 = `MM_PUR`
            IMPORTING result  = ms_mm_pur ).
        CATCH cx_root.
          " nothing stored, or no table: the initial data
          ms_mm_pur = mm_pur_initial( ).
      ENDTRY.
      mv_mm_pur_loaded = abap_true.
    ENDIF.
    result = ms_mm_pur.

  ENDMETHOD.

  METHOD mm_pur_set.

    ms_mm_pur = is_mm_pur.
    mv_mm_pur_loaded = abap_true.
    IF iv_commit = abap_true.
      TRY.
          zabaputil_cl_util_util_db=>save( uname   = zabaputil_cl_util_util_context=>context_get_user_tech( )
                                           handle  = c_handle
                                           handle2 = `MM_PUR`
                                           data    = ms_mm_pur ).
        CATCH cx_root.
          " no table: the data stay in memory
          RETURN.
      ENDTRY.
    ENDIF.

  ENDMETHOD.

  METHOD mm_pur_initial.

    DATA(lv_today) = zabaputil_cl_util_util_context=>time_get_utc_now( )-date.

    " the intervals new requisitions and orders get their numbers from
    result-last_banfn = '0010000200'.
    result-last_ebeln = '4500000200'.

    " received and invoiced
    mm_pur_po_add( EXPORTING iv_ebeln = '4500000101' iv_lifnr = '0000100010' iv_days = 60
                   CHANGING  cs_mm_pur = result ).
    mm_pur_item_add( EXPORTING iv_ebeln = '4500000101' iv_ebelp = '00010' iv_matnr = 'P-100' iv_txz01 = 'Pump, grey cast iron'
                               iv_menge = 20 iv_meins = 'PC' iv_netpr = 420 iv_received = 20 iv_invoiced = 20
                               iv_banfn = '0010000091'
                     CHANGING  cs_mm_pur = result ).
    mm_pur_item_add( EXPORTING iv_ebeln = '4500000101' iv_ebelp = '00020' iv_matnr = 'P-109' iv_txz01 = 'Pump, stainless steel'
                               iv_menge = 10 iv_meins = 'PC' iv_netpr = 780 iv_received = 10 iv_invoiced = 10
                               iv_banfn = '0010000091'
                     CHANGING  cs_mm_pur = result ).
    " received, the invoice has a higher price
    mm_pur_po_add( EXPORTING iv_ebeln = '4500000102' iv_lifnr = '0000100040' iv_days = 45
                   CHANGING  cs_mm_pur = result ).
    mm_pur_item_add( EXPORTING iv_ebeln = '4500000102' iv_ebelp = '00010' iv_matnr = 'S-400' iv_txz01 = 'Control cabinet'
                               iv_menge = 6 iv_meins = 'PC' iv_netpr = 2450 iv_received = 6 iv_invoiced = 6
                               iv_inv_price = 2520 iv_banfn = '0010000092'
                     CHANGING  cs_mm_pur = result ).
    " received, no invoice yet
    mm_pur_po_add( EXPORTING iv_ebeln = '4500000103' iv_lifnr = '0000100010' iv_days = 30
                   CHANGING  cs_mm_pur = result ).
    mm_pur_item_add( EXPORTING iv_ebeln = '4500000103' iv_ebelp = '00010' iv_matnr = 'P-100' iv_txz01 = 'Pump, grey cast iron'
                               iv_menge = 15 iv_meins = 'PC' iv_netpr = 420 iv_received = 15
                               iv_banfn = '0010000093'
                     CHANGING  cs_mm_pur = result ).
    " partly received and invoiced
    mm_pur_po_add( EXPORTING iv_ebeln = '4500000104' iv_lifnr = '0000100020' iv_days = 28
                   CHANGING  cs_mm_pur = result ).
    mm_pur_item_add( EXPORTING iv_ebeln = '4500000104' iv_ebelp = '00010' iv_matnr = 'V-500' iv_txz01 = 'Valve DN 50'
                               iv_menge = 40 iv_meins = 'PC' iv_netpr = 165 iv_received = 30 iv_invoiced = 30
                               iv_banfn = '0010000094'
                     CHANGING  cs_mm_pur = result ).
    mm_pur_po_add( EXPORTING iv_ebeln = '4500000105' iv_lifnr = '0000100030' iv_days = 21
                   CHANGING  cs_mm_pur = result ).
    mm_pur_item_add( EXPORTING iv_ebeln = '4500000105' iv_ebelp = '00010' iv_matnr = 'P-300' iv_txz01 = 'Hydraulic oil 5 l'
                               iv_menge = 120 iv_meins = 'PC' iv_netpr = '24.90' iv_received = 120 iv_invoiced = 120
                     CHANGING  cs_mm_pur = result ).
    " the invoice has more than was received
    mm_pur_po_add( EXPORTING iv_ebeln = '4500000106' iv_lifnr = '0000100060' iv_days = 20
                   CHANGING  cs_mm_pur = result ).
    mm_pur_item_add( EXPORTING iv_ebeln = '4500000106' iv_ebelp = '00010' iv_matnr = 'R-300' iv_txz01 = 'Pipe, 2 m'
                               iv_menge = 500 iv_meins = 'M' iv_netpr = '12.40' iv_received = 500 iv_invoiced = 520
                               iv_banfn = '0010000095'
                     CHANGING  cs_mm_pur = result ).
    " open
    mm_pur_po_add( EXPORTING iv_ebeln = '4500000107' iv_lifnr = '0000100050' iv_days = 14
                   CHANGING  cs_mm_pur = result ).
    mm_pur_item_add( EXPORTING iv_ebeln = '4500000107' iv_ebelp = '00010' iv_matnr = 'C-200' iv_txz01 = 'Sealant, bucket 5 kg'
                               iv_menge = 200 iv_meins = 'KG' iv_netpr = '18.50'
                               iv_banfn = '0010000096'
                     CHANGING  cs_mm_pur = result ).
    mm_pur_po_add( EXPORTING iv_ebeln = '4500000108' iv_lifnr = '0000100070' iv_days = 10
                   CHANGING  cs_mm_pur = result ).
    mm_pur_item_add( EXPORTING iv_ebeln = '4500000108' iv_ebelp = '00010' iv_matnr = 'P-200' iv_txz01 = 'Hex bolt M8 x 40'
                               iv_menge = 5000 iv_meins = 'PC' iv_netpr = '0.35' iv_received = 5000 iv_invoiced = 5000
                               iv_banfn = '0010000097'
                     CHANGING  cs_mm_pur = result ).
    mm_pur_po_add( EXPORTING iv_ebeln = '4500000109' iv_lifnr = '0000100040' iv_days = 7
                   CHANGING  cs_mm_pur = result ).
    mm_pur_item_add( EXPORTING iv_ebeln = '4500000109' iv_ebelp = '00010' iv_matnr = 'S-400' iv_txz01 = 'Control cabinet'
                               iv_menge = 4 iv_meins = 'PC' iv_netpr = 2450
                               iv_banfn = '0010000098'
                     CHANGING  cs_mm_pur = result ).
    mm_pur_po_add( EXPORTING iv_ebeln = '4500000110' iv_lifnr = '0000100010' iv_days = 5
                   CHANGING  cs_mm_pur = result ).
    mm_pur_item_add( EXPORTING iv_ebeln = '4500000110' iv_ebelp = '00010' iv_matnr = 'P-109' iv_txz01 = 'Pump, stainless steel'
                               iv_menge = 8 iv_meins = 'PC' iv_netpr = 780
                               iv_banfn = '0010000099'
                     CHANGING  cs_mm_pur = result ).
    mm_pur_item_add( EXPORTING iv_ebeln = '4500000110' iv_ebelp = '00020' iv_matnr = 'P-100' iv_txz01 = 'Pump, grey cast iron'
                               iv_menge = 5 iv_meins = 'PC' iv_netpr = 420
                               iv_banfn = '0010000099'
                     CHANGING  cs_mm_pur = result ).
    mm_pur_po_add( EXPORTING iv_ebeln = '4500000111' iv_lifnr = '0000100020' iv_days = 3
                   CHANGING  cs_mm_pur = result ).
    mm_pur_item_add( EXPORTING iv_ebeln = '4500000111' iv_ebelp = '00010' iv_matnr = 'V-500' iv_txz01 = 'Valve DN 50'
                               iv_menge = 20 iv_meins = 'PC' iv_netpr = 165
                     CHANGING  cs_mm_pur = result ).

    result-t_text_header = VALUE #( text_id = 'F01' text_form = '*'
      ( po_number = '4500000107' text_line = 'Please deliver to gate 3, Monday to Friday 7 am to 2 pm.' )
      ( po_number = '4500000109' text_line = 'Delivery date is binding - installation planned in week 2.' )
      ( po_number = '4500000109' text_line = 'Please deliver with test report and circuit diagram.' ) ).
    result-t_text_item = VALUE #( text_id = 'F01' text_form = '*'
      ( po_number = '4500000109' po_item = '00010' text_line = 'Protection class IP 54, door hinged on the right.' ) ).

    " waiting for their release
    mm_pur_preq_add( EXPORTING iv_banfn = '0010000101' iv_bnfpo = '00010' iv_matnr = 'P-100' iv_txz01 = 'Pump, grey cast iron'
                               iv_menge = 12 iv_meins = 'PC' iv_preis = 420 iv_days = 14
                     CHANGING  cs_mm_pur = result ).
    mm_pur_preq_add( EXPORTING iv_banfn = '0010000101' iv_bnfpo = '00020' iv_matnr = 'P-200' iv_txz01 = 'Hex bolt M8 x 40'
                               iv_menge = 2000 iv_meins = 'PC' iv_preis = '0.35' iv_days = 14
                     CHANGING  cs_mm_pur = result ).
    mm_pur_preq_add( EXPORTING iv_banfn = '0010000102' iv_bnfpo = '00010' iv_matnr = 'V-500' iv_txz01 = 'Valve DN 50'
                               iv_menge = 24 iv_meins = 'PC' iv_preis = 165 iv_days = 21 iv_afnam = 'MAINTENANCE'
                     CHANGING  cs_mm_pur = result ).
    mm_pur_preq_add( EXPORTING iv_banfn = '0010000103' iv_bnfpo = '00010' iv_matnr = 'P-300' iv_txz01 = 'Hydraulic oil 5 l'
                               iv_menge = 60 iv_meins = 'PC' iv_preis = '24.90' iv_days = 10 iv_afnam = 'MAINTENANCE'
                     CHANGING  cs_mm_pur = result ).
    mm_pur_preq_add( EXPORTING iv_banfn = '0010000104' iv_bnfpo = '00010' iv_matnr = 'S-400' iv_txz01 = 'Control cabinet'
                               iv_menge = 2 iv_meins = 'PC' iv_preis = 2450 iv_days = 35 iv_afnam = 'ELECTRICAL'
                               iv_flief = '0000100040'
                     CHANGING  cs_mm_pur = result ).
    " released, not ordered yet
    mm_pur_preq_add( EXPORTING iv_banfn = '0010000105' iv_bnfpo = '00010' iv_matnr = 'C-200' iv_txz01 = 'Sealant, bucket 5 kg'
                               iv_menge = 150 iv_meins = 'KG' iv_preis = '18.50' iv_days = 10 iv_released = abap_true
                               iv_flief = '0000100050'
                     CHANGING  cs_mm_pur = result ).
    mm_pur_preq_add( EXPORTING iv_banfn = '0010000105' iv_bnfpo = '00020' iv_matnr = 'R-300' iv_txz01 = 'Pipe, 2 m'
                               iv_menge = 300 iv_meins = 'M' iv_preis = '12.40' iv_days = 10 iv_released = abap_true
                               iv_flief = '0000100060'
                     CHANGING  cs_mm_pur = result ).
    mm_pur_preq_add( EXPORTING iv_banfn = '0010000106' iv_bnfpo = '00010' iv_matnr = 'P-109' iv_txz01 = 'Pump, stainless steel'
                               iv_menge = 6 iv_meins = 'PC' iv_preis = 780 iv_days = 28 iv_released = abap_true
                               iv_flief = '0000100010' iv_afnam = 'MAINTENANCE'
                     CHANGING  cs_mm_pur = result ).

    " the sealant is late: due four days ago; the last order waits for its release
    LOOP AT result-t_eket ASSIGNING FIELD-SYMBOL(<ls_eket>) WHERE ebeln = '4500000107'.
      <ls_eket>-eindt = lv_today - 4.
      <ls_eket>-slfdt = <ls_eket>-eindt.
    ENDLOOP.
    LOOP AT result-t_ekko ASSIGNING FIELD-SYMBOL(<ls_ekko>) WHERE ebeln = '4500000111'.
      <ls_ekko>-frggr = '01'.
      <ls_ekko>-frgsx = '01'.
      <ls_ekko>-frgke = 'B'.
      <ls_ekko>-frgrl = 'X'.
    ENDLOOP.

    mm_pur_initial_sa( CHANGING cs_mm_pur = result ).

    " the bank details of the vendors
    result-t_lfbk = VALUE #( banks = 'DE' bkont = '01'
      ( lifnr = '0000100010' bankl = '00000000' bankn = '0000000001' iban = 'DE09000000000000000001' swift = 'TESTDE00001'
        banka = 'Bank 001' koinh = 'Supplier 001' )
      ( lifnr = '0000100020' bankl = '00000000' bankn = '0000000002' iban = 'DE79000000000000000002' swift = 'TESTDE00002'
        banka = 'Bank 002' koinh = 'Supplier 002' )
      ( lifnr = '0000100030' bankl = '00000000' bankn = '0000000003' iban = 'DE52000000000000000003' swift = 'TESTDE00003'
        banka = 'Bank 003' koinh = 'Supplier 003' )
      ( lifnr = '0000100040' bankl = '00000000' bankn = '0000000004' iban = 'DE25000000000000000004' swift = 'TESTDE00004'
        banka = 'Bank 004' koinh = 'Supplier 004' )
      ( lifnr = '0000100050' bankl = '00000000' bankn = '0000000005' iban = 'DE95000000000000000005' swift = 'TESTDE00005'
        banka = 'Bank 005' koinh = 'Supplier 005' )
      ( lifnr = '0000100060' bankl = '00000000' bankn = '0000000006' iban = 'DE68000000000000000006' swift = 'TESTDE00006'
        banka = 'Bank 006' koinh = 'Supplier 006' )
      ( lifnr = '0000100070' bankl = '00000000' bankn = '0000000007' iban = 'DE41000000000000000007' swift = 'TESTDE00007'
        banka = 'Bank 007' koinh = 'Supplier 007' ) ).

  ENDMETHOD.

  METHOD mm_pur_initial_sa.

    DATA lt_ekko TYPE zabaputil_if_bus_mm_po=>ty_t_ekko.
    DATA lt_ekpo TYPE zabaputil_if_bus_mm_po=>ty_t_ekpo.
    DATA lt_eket TYPE zabaputil_if_bus_mm_po=>ty_t_eket.

    DATA(lv_today) = zabaputil_cl_util_util_context=>time_get_utc_now( )-date.

    " valves and pipes from the fittings vendor, bolts from the standard parts vendor
    lt_ekko = VALUE #(
      bukrs = '1000' bstyp = 'L' bsart = 'LP' ernam = 'PURCHASING' pincr = '00010' spras = 'E' zterm = '0001'
      ekorg = '1000' ekgrp = '001' waers = 'EUR' wkurs = 1 inco1 = 'FCA' inco2 = 'Plant 1000'
      ( ebeln = '5500000001' lifnr = '0000100020' aedat = lv_today - 90 bedat = lv_today - 90
        kdatb = lv_today - 90 kdate = lv_today + 275 )
      ( ebeln = '5500000002' lifnr = '0000100070' aedat = lv_today - 60 bedat = lv_today - 60
        kdatb = lv_today - 60 kdate = lv_today + 305 ) ).
    INSERT LINES OF lt_ekko INTO TABLE cs_mm_pur-t_ekko.

    lt_ekpo = VALUE #(
      bukrs = '1000' werks = '1000' lgort = '0001' matkl = '001' bpumz = 1 bpumn = 1 umrez = 1 umren = 1 peinh = 1
      mwskz = 'V1' pstyp = '0' bstyp = 'L' wepos = abap_true repos = abap_true webre = abap_true plifz = 7 mtart = 'HAWA'
      ( ebeln = '5500000001' ebelp = '00010' aedat = lv_today - 90 txz01 = 'Valve DN 50' matnr = 'V-500' ematn = 'V-500'
        ktmng = 600 menge = 600 meins = 'PC' bprme = 'PC' netpr = '158.00' netwr = '94800.00' brtwr = '94800.00' )
      ( ebeln = '5500000001' ebelp = '00020' aedat = lv_today - 90 txz01 = 'Pipe, 2 m' matnr = 'R-300' ematn = 'R-300'
        ktmng = 4000 menge = 4000 meins = 'M' bprme = 'M' netpr = '12.10' netwr = '48400.00' brtwr = '48400.00' )
      ( ebeln = '5500000002' ebelp = '00010' aedat = lv_today - 60 txz01 = 'Hex bolt M8 x 40' matnr = 'P-200'
        ematn = 'P-200' ktmng = 60000 menge = 60000 meins = 'PC' bprme = 'PC' netpr = '0.32' netwr = '19200.00'
        brtwr = '19200.00' ) ).
    INSERT LINES OF lt_ekpo INTO TABLE cs_mm_pur-t_ekpo.

    lt_eket = VALUE #(
      lpein = '1'
      ( ebeln = '5500000001' ebelp = '00010' etenr = '0001' eindt = lv_today - 14 slfdt = lv_today - 14 menge = 60 wemng = 60
        bedat = lv_today - 90 )
      ( ebeln = '5500000001' ebelp = '00010' etenr = '0002' eindt = lv_today + 7 slfdt = lv_today + 7 menge = 50
        bedat = lv_today - 90 )
      ( ebeln = '5500000001' ebelp = '00010' etenr = '0003' eindt = lv_today + 21 slfdt = lv_today + 21 menge = 50
        bedat = lv_today - 90 )
      ( ebeln = '5500000001' ebelp = '00010' etenr = '0004' eindt = lv_today + 35 slfdt = lv_today + 35 menge = 60
        bedat = lv_today - 90 )
      ( ebeln = '5500000001' ebelp = '00020' etenr = '0001' eindt = lv_today + 10 slfdt = lv_today + 10 menge = 400
        bedat = lv_today - 90 )
      ( ebeln = '5500000001' ebelp = '00020' etenr = '0002' eindt = lv_today + 38 slfdt = lv_today + 38 menge = 400
        bedat = lv_today - 90 )
      ( ebeln = '5500000002' ebelp = '00010' etenr = '0001' eindt = lv_today + 5 slfdt = lv_today + 5 menge = 5000
        bedat = lv_today - 60 )
      ( ebeln = '5500000002' ebelp = '00010' etenr = '0002' eindt = lv_today + 19 slfdt = lv_today + 19 menge = 5000
        bedat = lv_today - 60 )
      ( ebeln = '5500000002' ebelp = '00010' etenr = '0003' eindt = lv_today + 33 slfdt = lv_today + 33 menge = 5000
        bedat = lv_today - 60 ) ).
    INSERT LINES OF lt_eket INTO TABLE cs_mm_pur-t_eket.

  ENDMETHOD.

  METHOD mm_md_get.

    IF mv_mm_md_loaded = abap_false.
      TRY.
          zabaputil_cl_util_util_db=>load_by_handle(
            EXPORTING uname   = zabaputil_cl_util_util_context=>context_get_user_tech( )
                      handle  = c_handle
                      handle2 = `MM_MD`
            IMPORTING result  = ms_mm_md ).
        CATCH cx_root.
          " nothing stored, or no table: the initial data
          ms_mm_md = mm_md_initial( ).
      ENDTRY.
      mv_mm_md_loaded = abap_true.
    ENDIF.
    result = ms_mm_md.

  ENDMETHOD.

  METHOD mm_md_set.

    warehouse_pristine = abap_false.

    ms_mm_md = is_mm_md.
    mv_mm_md_loaded = abap_true.
    IF iv_commit = abap_true.
      TRY.
          zabaputil_cl_util_util_db=>save( uname   = zabaputil_cl_util_util_context=>context_get_user_tech( )
                                           handle  = c_handle
                                           handle2 = `MM_MD`
                                           data    = ms_mm_md ).
        CATCH cx_root.
          " no table: the data stay in memory
          RETURN.
      ENDTRY.
    ENDIF.

  ENDMETHOD.

  METHOD mm_md_initial.

    " the bills of material of the two pumps, valid since the first of January 2024
    result-t_mast = VALUE #( werks = '1000' stlan = '1' stlal = '01' losbs = '99999999' andat = '20240101' annam = 'ENGINEERING'
      ( matnr = 'P-100' stlnr = '00000101' )
      ( matnr = 'P-109' stlnr = '00000102' ) ).
    result-t_stko = VALUE #( stlty = 'M' stlal = '01' stkoz = '00000001' datuv = '20240101' andat = '20240101' annam = 'ENGINEERING'
                             bmein = 'PC' bmeng = 1 stlst = '01' wrkan = '1000'
      ( stlnr = '00000101' stktx = 'Pump grey cast iron, assembly' )
      ( stlnr = '00000102' stktx = 'Pump stainless steel, assembly' ) ).
    result-t_stpo = VALUE #( stlty = 'M' datuv = '20240101' andat = '20240101' annam = 'ENGINEERING' postp = 'L' sanka = 'X'
      ( stlnr = '00000101' stlkn = '00000001' stpoz = '00000002' posnr = '0010' idnrk = 'V-500' menge = 1 meins = 'PC'
        potx1 = 'Valve DN 50' )
      ( stlnr = '00000101' stlkn = '00000002' stpoz = '00000004' posnr = '0020' idnrk = 'P-200' menge = 8 meins = 'PC'
        potx1 = 'Hex bolt M8 x 40' )
      ( stlnr = '00000101' stlkn = '00000003' stpoz = '00000006' posnr = '0030' idnrk = 'C-200' menge = '0.300' meins = 'KG'
        potx1 = 'Sealant' )
      ( stlnr = '00000102' stlkn = '00000001' stpoz = '00000002' posnr = '0010' idnrk = 'V-500' menge = 2 meins = 'PC'
        potx1 = 'Valve DN 50' )
      ( stlnr = '00000102' stlkn = '00000002' stpoz = '00000004' posnr = '0020' idnrk = 'R-300' menge = '1.500' meins = 'M'
        potx1 = 'Pipe, 2 m' )
      ( stlnr = '00000102' stlkn = '00000003' stpoz = '00000006' posnr = '0030' idnrk = 'P-200' menge = 12 meins = 'PC'
        potx1 = 'Hex bolt M8 x 40' )
      ( stlnr = '00000102' stlkn = '00000004' stpoz = '00000008' posnr = '0040' idnrk = 'C-200' menge = '0.500' meins = 'KG'
        potx1 = 'Sealant' ) ).

    " the classes of materials (class type 001) and their characteristics
    result-t_class = VALUE #( klart = '001'
      ( class = 'PUMP'       kschl = 'Pumps' )
      ( class = 'VALVE'      kschl = 'Valves and fittings' )
      ( class = 'SUPPLIES' kschl = 'Operating supplies' ) ).
    result-t_char = VALUE #( klart = '001'
      ( class = 'PUMP' name_char = 'MATERIAL' descr_char = 'Material' data_type = 'CHAR' number_digits = '10'
        single_value = 'X' entry_required = 'X' )
      ( class = 'PUMP' name_char = 'POWER' descr_char = 'Power' data_type = 'NUM' number_digits = '6'
        number_decimals = '1' unit = 'KW' single_value = 'X' entry_required = 'X' )
      ( class = 'PUMP' name_char = 'PUMP_HEAD' descr_char = 'Pump head' data_type = 'NUM' number_digits = '5'
        number_decimals = '0' unit = 'M' single_value = 'X' )
      ( class = 'PUMP' name_char = 'CONNECTION' descr_char = 'Connection' data_type = 'CHAR' number_digits = '10'
        single_value = 'X' )
      ( class = 'PUMP' name_char = 'ATEX' descr_char = 'Explosion protection (ATEX)' data_type = 'CHAR' number_digits = '1'
        single_value = 'X' )
      ( class = 'VALVE' name_char = 'CONNECTION' descr_char = 'Nominal size' data_type = 'CHAR' number_digits = '10'
        single_value = 'X' entry_required = 'X' )
      ( class = 'VALVE' name_char = 'PRESSURE_RATING' descr_char = 'Pressure rating' data_type = 'CHAR' number_digits = '10'
        single_value = 'X' entry_required = 'X' )
      ( class = 'VALVE' name_char = 'MATERIAL' descr_char = 'Material' data_type = 'CHAR' number_digits = '10'
        single_value = 'X' )
      ( class = 'VALVE' name_char = 'ACTUATION' descr_char = 'Actuation' data_type = 'CHAR' number_digits = '10'
        single_value = 'X' )
      ( class = 'SUPPLIES' name_char = 'WHC' descr_char = 'Water hazard class' data_type = 'CHAR'
        number_digits = '3' single_value = 'X' entry_required = 'X' )
      ( class = 'SUPPLIES' name_char = 'FLASH_POINT' descr_char = 'Flash point' data_type = 'NUM' number_digits = '4'
        number_decimals = '0' unit = 'GRD' single_value = 'X' )
      ( class = 'SUPPLIES' name_char = 'CONTAINER' descr_char = 'Container' data_type = 'CHAR' number_digits = '20'
        single_value = 'X' ) ).
    result-t_char_value = VALUE #(
      ( name_char = 'MATERIAL' char_value = 'CI' descr_cval = 'Grey cast iron' )
      ( name_char = 'MATERIAL' char_value = 'SS' descr_cval = 'Stainless steel' )
      ( name_char = 'MATERIAL' char_value = 'BZ' descr_cval = 'Bronze' )
      ( name_char = 'CONNECTION' char_value = 'DN25' descr_cval = 'DN 25' )
      ( name_char = 'CONNECTION' char_value = 'DN50' descr_cval = 'DN 50' )
      ( name_char = 'CONNECTION' char_value = 'DN80' descr_cval = 'DN 80' )
      ( name_char = 'ATEX' char_value = 'Y' descr_cval = 'yes' )
      ( name_char = 'ATEX' char_value = 'N' descr_cval = 'no' )
      ( name_char = 'PRESSURE_RATING' char_value = 'PN10' descr_cval = 'PN 10' )
      ( name_char = 'PRESSURE_RATING' char_value = 'PN16' descr_cval = 'PN 16' )
      ( name_char = 'PRESSURE_RATING' char_value = 'PN40' descr_cval = 'PN 40' )
      ( name_char = 'ACTUATION' char_value = 'HAND' descr_cval = 'Handwheel' )
      ( name_char = 'ACTUATION' char_value = 'PNEU' descr_cval = 'pneumatic' )
      ( name_char = 'ACTUATION' char_value = 'ELEC' descr_cval = 'electric' )
      ( name_char = 'WHC' char_value = 'NWH' descr_cval = 'not hazardous to water' )
      ( name_char = 'WHC' char_value = '1' descr_cval = 'slightly hazardous to water' )
      ( name_char = 'WHC' char_value = '2' descr_cval = 'hazardous to water' )
      ( name_char = 'WHC' char_value = '3' descr_cval = 'severely hazardous to water' ) ).

    " the pumps and the valve are classified, of the operating supplies the oil
    result-t_alloc = VALUE #( obtab = 'MARA' klart = '001'
      ( objek = 'P-100' class = 'PUMP' )
      ( objek = 'P-109' class = 'PUMP' )
      ( objek = 'V-500' class = 'VALVE' )
      ( objek = 'P-300' class = 'SUPPLIES' )
      ( objek = 'C-200' class = 'SUPPLIES' ) ).
    result-t_value = VALUE #( klart = '001'
      ( objek = 'P-100' class = 'PUMP' atnam = 'MATERIAL' atwrt = 'CI' )
      ( objek = 'P-100' class = 'PUMP' atnam = 'POWER' atflv = '5.5' )
      ( objek = 'P-100' class = 'PUMP' atnam = 'PUMP_HEAD' atflv = 32 )
      ( objek = 'P-100' class = 'PUMP' atnam = 'CONNECTION' atwrt = 'DN50' )
      ( objek = 'P-100' class = 'PUMP' atnam = 'ATEX' atwrt = 'N' )
      ( objek = 'P-109' class = 'PUMP' atnam = 'MATERIAL' atwrt = 'SS' )
      ( objek = 'P-109' class = 'PUMP' atnam = 'POWER' atflv = '7.5' )
      ( objek = 'P-109' class = 'PUMP' atnam = 'PUMP_HEAD' atflv = 40 )
      ( objek = 'P-109' class = 'PUMP' atnam = 'CONNECTION' atwrt = 'DN50' )
      ( objek = 'P-109' class = 'PUMP' atnam = 'ATEX' atwrt = 'Y' )
      ( objek = 'V-500' class = 'VALVE' atnam = 'CONNECTION' atwrt = 'DN50' )
      ( objek = 'V-500' class = 'VALVE' atnam = 'PRESSURE_RATING' atwrt = 'PN16' )
      ( objek = 'V-500' class = 'VALVE' atnam = 'MATERIAL' atwrt = 'CI' )
      ( objek = 'V-500' class = 'VALVE' atnam = 'ACTUATION' atwrt = 'HAND' )
      ( objek = 'P-300' class = 'SUPPLIES' atnam = 'WHC' atwrt = '1' )
      ( objek = 'P-300' class = 'SUPPLIES' atnam = 'FLASH_POINT' atflv = 210 )
      ( objek = 'P-300' class = 'SUPPLIES' atnam = 'CONTAINER' atwrt = 'Canister 5 l' )
      ( objek = 'C-200' class = 'SUPPLIES' atnam = 'WHC' atwrt = 'NWH' ) ).

  ENDMETHOD.

  METHOD mm_pur_po_add.

    DATA(lv_bedat) = CONV d( zabaputil_cl_util_util_context=>time_get_utc_now( )-date - iv_days ).

    INSERT VALUE #( ebeln = iv_ebeln
                    bukrs = '1000'
                    bstyp = 'F'
                    bsart = 'NB'
                    aedat = lv_bedat
                    ernam = 'PURCHASING'
                    pincr = '00010'
                    lifnr = iv_lifnr
                    spras = 'E'
                    zterm = '0001'
                    ekorg = '1000'
                    ekgrp = '001'
                    waers = 'EUR'
                    wkurs = 1
                    bedat = lv_bedat
                    inco1 = 'FCA'
                    inco2 = 'Plant 1000'
                    procstat = '05' ) INTO TABLE cs_mm_pur-t_ekko.

  ENDMETHOD.

  METHOD mm_pur_item_add.

    DATA ls_ekpo TYPE zabaputil_if_bus_mm_po=>ty_s_ekpo.
    DATA ls_ekbe TYPE zabaputil_if_bus_mm_po=>ty_s_ekbe.

    DATA(ls_ekko) = cs_mm_pur-t_ekko[ ebeln = iv_ebeln ].
    DATA(lv_eindt) = CONV d( ls_ekko-bedat + 14 ).
    DATA(lv_today) = zabaputil_cl_util_util_context=>time_get_utc_now( )-date.
    DATA(lv_receipt_latest) = CONV d( lv_today - 2 ).
    DATA(lv_invoice_latest) = CONV d( lv_today - 1 ).

    ls_ekpo-ebeln = iv_ebeln.
    ls_ekpo-ebelp = iv_ebelp.
    ls_ekpo-aedat = ls_ekko-bedat.
    ls_ekpo-txz01 = iv_txz01.
    ls_ekpo-matnr = iv_matnr.
    ls_ekpo-ematn = iv_matnr.
    ls_ekpo-bukrs = '1000'.
    ls_ekpo-werks = '1000'.
    ls_ekpo-lgort = '0001'.
    ls_ekpo-matkl = '001'.
    ls_ekpo-menge = iv_menge.
    ls_ekpo-meins = iv_meins.
    ls_ekpo-bprme = iv_meins.
    ls_ekpo-bpumz = 1.
    ls_ekpo-bpumn = 1.
    ls_ekpo-umrez = 1.
    ls_ekpo-umren = 1.
    ls_ekpo-netpr = iv_netpr.
    ls_ekpo-peinh = 1.
    ls_ekpo-netwr = iv_menge * iv_netpr.
    ls_ekpo-brtwr = ls_ekpo-netwr.
    ls_ekpo-mwskz = 'V1'.
    ls_ekpo-pstyp = '0'.
    ls_ekpo-wepos = abap_true.
    ls_ekpo-repos = abap_true.
    ls_ekpo-webre = abap_true.
    ls_ekpo-bstyp = 'F'.
    ls_ekpo-plifz = 14.
    ls_ekpo-mtart = 'HAWA'.
    ls_ekpo-elikz = xsdbool( iv_received >= iv_menge ).
    ls_ekpo-erekz = xsdbool( iv_invoiced >= iv_menge ).
    IF iv_banfn IS NOT INITIAL.
      ls_ekpo-banfn = iv_banfn.
      ls_ekpo-bnfpo = iv_ebelp.
      ls_ekpo-afnam = 'WORKSHOP'.
    ENDIF.
    INSERT ls_ekpo INTO TABLE cs_mm_pur-t_ekpo.

    INSERT VALUE #( ebeln = iv_ebeln
                    ebelp = iv_ebelp
                    etenr = '0001'
                    eindt = lv_eindt
                    slfdt = lv_eindt
                    menge = iv_menge
                    wemng = iv_received
                    banfn = ls_ekpo-banfn
                    bnfpo = ls_ekpo-bnfpo
                    bedat = ls_ekko-bedat ) INTO TABLE cs_mm_pur-t_eket.

    IF iv_banfn IS NOT INITIAL.
      INSERT VALUE #( banfn = iv_banfn
                      bnfpo = iv_ebelp
                      bsart = 'NB'
                      bstyp = 'B'
                      statu = 'B'
                      frgkz = '2'
                      frgzu = 'X'
                      frggr = '01'
                      frgst = '01'
                      ekgrp = '001'
                      ernam = 'WORKSHOP'
                      erdat = ls_ekko-bedat - 5
                      afnam = 'WORKSHOP'
                      txz01 = iv_txz01
                      matnr = iv_matnr
                      ematn = iv_matnr
                      werks = '1000'
                      lgort = '0001'
                      matkl = '001'
                      menge = iv_menge
                      meins = iv_meins
                      bumng = iv_menge
                      badat = ls_ekko-bedat - 5
                      lpein = '1'
                      lfdat = lv_eindt
                      frgdt = ls_ekko-bedat - 2
                      preis = iv_netpr
                      peinh = 1
                      pstyp = '0'
                      ekorg = '1000'
                      ebeln = iv_ebeln
                      ebelp = iv_ebelp
                      bedat = ls_ekko-bedat
                      bsmng = iv_menge
                      waers = 'EUR'
                      rlwrt = iv_menge * iv_netpr
                      beswk = '1000' ) INTO TABLE cs_mm_pur-t_eban.
    ENDIF.

    ls_ekbe-ebeln = iv_ebeln.
    ls_ekbe-ebelp = iv_ebelp.
    ls_ekbe-matnr = iv_matnr.
    ls_ekbe-ematn = iv_matnr.
    ls_ekbe-werks = '1000'.
    ls_ekbe-waers = 'EUR'.
    ls_ekbe-hswae = 'EUR'.
    ls_ekbe-shkzg = 'S'.
    ls_ekbe-ernam = 'USER99'.
    IF iv_received > 0.
      ls_ekbe-vgabe = '1'.
      ls_ekbe-bewtp = 'E'.
      ls_ekbe-bwart = '101'.
      " twelve days after the order, at the latest the day before yesterday
      ls_ekbe-budat = ls_ekko-bedat + 12.
      IF ls_ekbe-budat > lv_receipt_latest.
        ls_ekbe-budat = lv_receipt_latest.
      ENDIF.
      ls_ekbe-gjahr = ls_ekbe-budat(4).
      ls_ekbe-belnr = |50000{ lines( cs_mm_pur-t_ekbe ) + 1 WIDTH = 5 ALIGN = RIGHT PAD = `0` }|.
      ls_ekbe-buzei = '0001'.
      ls_ekbe-menge = iv_received.
      ls_ekbe-bpmng = iv_received.
      ls_ekbe-dmbtr = iv_received * iv_netpr.
      ls_ekbe-wrbtr = ls_ekbe-dmbtr.
      ls_ekbe-xblnr = |LS-{ iv_ebeln+7(3) }{ iv_ebelp+3(2) }|.
      ls_ekbe-bldat = ls_ekbe-budat.
      ls_ekbe-cpudt = ls_ekbe-budat.
      ls_ekbe-lfgja = ls_ekbe-gjahr.
      ls_ekbe-lfbnr = ls_ekbe-belnr.
      ls_ekbe-lfpos = '0001'.
      INSERT ls_ekbe INTO TABLE cs_mm_pur-t_ekbe.
    ENDIF.
    IF iv_invoiced > 0.
      ls_ekbe-vgabe = '2'.
      ls_ekbe-bewtp = 'Q'.
      CLEAR: ls_ekbe-bwart, ls_ekbe-lfgja, ls_ekbe-lfbnr, ls_ekbe-lfpos.
      " sixteen days after the order, at the latest yesterday
      ls_ekbe-budat = ls_ekko-bedat + 16.
      IF ls_ekbe-budat > lv_invoice_latest.
        ls_ekbe-budat = lv_invoice_latest.
      ENDIF.
      ls_ekbe-gjahr = ls_ekbe-budat(4).
      ls_ekbe-belnr = |51056{ lines( cs_mm_pur-t_ekbe ) + 1 WIDTH = 5 ALIGN = RIGHT PAD = `0` }|.
      ls_ekbe-buzei = '0001'.
      ls_ekbe-menge = iv_invoiced.
      ls_ekbe-bpmng = iv_invoiced.
      ls_ekbe-wrbtr = iv_invoiced * COND ty_pur_price( WHEN iv_inv_price IS INITIAL THEN iv_netpr ELSE iv_inv_price ).
      ls_ekbe-dmbtr = ls_ekbe-wrbtr.
      ls_ekbe-reewr = ls_ekbe-wrbtr.
      ls_ekbe-xblnr = |RE-{ iv_ebeln+7(3) }{ iv_ebelp+3(2) }|.
      ls_ekbe-bldat = ls_ekbe-budat - 2.
      ls_ekbe-cpudt = ls_ekbe-budat.
      INSERT ls_ekbe INTO TABLE cs_mm_pur-t_ekbe.
    ENDIF.

  ENDMETHOD.

  METHOD mm_pur_preq_add.

    DATA(lv_today) = zabaputil_cl_util_util_context=>time_get_utc_now( )-date.

    INSERT VALUE #( banfn = iv_banfn
                    bnfpo = iv_bnfpo
                    bsart = 'NB'
                    bstyp = 'B'
                    statu = 'N'
                    frgkz = COND #( WHEN iv_released = abap_true THEN '2' ELSE 'X' )
                    frgzu = COND #( WHEN iv_released = abap_true THEN 'X' )
                    frggr = '01'
                    frgst = '01'
                    ekgrp = '001'
                    ernam = iv_afnam
                    erdat = lv_today - 2
                    afnam = iv_afnam
                    txz01 = iv_txz01
                    matnr = iv_matnr
                    ematn = iv_matnr
                    werks = '1000'
                    lgort = '0001'
                    matkl = '001'
                    menge = iv_menge
                    meins = iv_meins
                    badat = lv_today - 2
                    lpein = '1'
                    lfdat = lv_today + iv_days
                    frgdt = COND #( WHEN iv_released = abap_true THEN lv_today - 1 )
                    preis = iv_preis
                    peinh = 1
                    pstyp = '0'
                    flief = iv_flief
                    ekorg = '1000'
                    waers = 'EUR'
                    rlwrt = iv_menge * iv_preis
                    beswk = '1000' ) INTO TABLE cs_mm_pur-t_eban.

  ENDMETHOD.

  METHOD pp_get.

    IF mv_pp_loaded = abap_false.
      TRY.
          zabaputil_cl_util_util_db=>load_by_handle(
            EXPORTING uname   = zabaputil_cl_util_util_context=>context_get_user_tech( )
                      handle  = c_handle
                      handle2 = `PP`
            IMPORTING result  = ms_pp ).
        CATCH cx_root.
          " nothing stored, or no table: the initial data
          ms_pp = pp_initial( ).
      ENDTRY.
      mv_pp_loaded = abap_true.
    ENDIF.
    result = ms_pp.
    " Count unrestricted own stock in the same locations as Inventory Management.
    DATA(inventory) = mm_get( ).
    LOOP AT result-t_stock ASSIGNING FIELD-SYMBOL(<component>).
      DATA(found) = abap_false.
      LOOP AT inventory-t_stock INTO DATA(balance) WHERE werks = <component>-werks AND lgort = <component>-lgort
          AND matnr = <component>-matnr AND sobkz IS INITIAL.
        IF found = abap_false.
          CLEAR <component>-labst.
          found = abap_true.
        ENDIF.
        <component>-labst = <component>-labst + balance-labst.
      ENDLOOP.
    ENDLOOP.

  ENDMETHOD.

  METHOD pp_set.

    ms_pp = is_pp.
    mv_pp_loaded = abap_true.
    IF iv_commit = abap_true.
      TRY.
          zabaputil_cl_util_util_db=>save( uname   = zabaputil_cl_util_util_context=>context_get_user_tech( )
                                           handle  = c_handle
                                           handle2 = `PP`
                                           data    = ms_pp ).
        CATCH cx_root.
          " no table: the data stay in memory
          RETURN.
      ENDTRY.
    ENDIF.

  ENDMETHOD.

  METHOD pp_status_set.

    DATA ls_status TYPE ty_s_pp_status.

    ls_status-objnr = to_upper( condense( |{ iv_objnr }| ) ).
    ls_status-stat  = to_upper( condense( |{ iv_stat }| ) ).
    ls_status-txt04 = to_upper( condense( |{ iv_txt04 }| ) ).

    DELETE cs_pp-t_status WHERE objnr = ls_status-objnr AND stat = ls_status-stat.
    IF iv_inactive = abap_false.
      INSERT ls_status INTO TABLE cs_pp-t_status.
      " the order the texts of the statuses are read in: by status number
      SORT cs_pp-t_status BY objnr stat.
    ENDIF.

  ENDMETHOD.

  METHOD pp_initial.

    " the work centers of plant 1000 - OBJID is ARBID of the operations
    result-t_crhd = VALUE #( objty = 'A' werks = '1000' begda = '20240101' endda = '99991231' verwe = '0001'
      ( objid = '10000001' arbpl = 'TURN-01' )
      ( objid = '10000002' arbpl = 'ASSY-01' )
      ( objid = '10000003' arbpl = 'TEST-01' )
      ( objid = '10000004' arbpl = 'ASSY-02' )
      ( objid = '10000005' arbpl = 'WELD-01' ) ).

    " six production orders: 1000102 and 1000106 created, 1000105 completed technically
    result-t_aufk = VALUE #( auart = 'PP01' autyp = '10' bukrs = '1000' werks = '1000' kokrs = '1000'
                             waers = 'EUR' ernam = 'PLANNER' erdat = '20261116'
      ( aufnr = '000001000101' objnr = 'OR000001000101' phas1 = 'X' idat1 = '20261127' )
      ( aufnr = '000001000102' objnr = 'OR000001000102' phas0 = 'X' )
      ( aufnr = '000001000103' objnr = 'OR000001000103' phas1 = 'X' idat1 = '20261126' )
      ( aufnr = '000001000104' objnr = 'OR000001000104' phas1 = 'X' idat1 = '20261203' )
      ( aufnr = '000001000105' objnr = 'OR000001000105' phas1 = 'X' phas2 = 'X' idat1 = '20261118' idat2 = '20261127' )
      ( aufnr = '000001000106' objnr = 'OR000001000106' phas0 = 'X' ) ).

    result-t_afko = VALUE #( plnty = 'N' dispo = '001'
      ( aufnr = '000001000101' gstrp = '20261130' gltrp = '20261204' gamng = 50 gmein = 'PC' plnbez = 'P-100'
        aufpl = '0000000101' rsnum = '0000001001' fevor = '101' )
      ( aufnr = '000001000102' gstrp = '20261207' gltrp = '20261211' gamng = 20 gmein = 'PC' plnbez = 'P-109'
        aufpl = '0000000102' rsnum = '0000001002' fevor = '101' )
      ( aufnr = '000001000103' gstrp = '20261128' gltrp = '20261203' gamng = 200 gmein = 'PC' plnbez = 'V-500'
        aufpl = '0000000103' rsnum = '0000001003' fevor = '102' )
      ( aufnr = '000001000104' gstrp = '20261209' gltrp = '20261218' gamng = 2 gmein = 'PC' plnbez = 'S-400'
        aufpl = '0000000104' rsnum = '0000001004' fevor = '103' )
      ( aufnr = '000001000105' gstrp = '20261120' gltrp = '20261127' gamng = 30 gmein = 'PC' plnbez = 'P-100'
        aufpl = '0000000105' rsnum = '0000001005' fevor = '101' )
      ( aufnr = '000001000106' gstrp = '20261214' gltrp = '20261217' gamng = 80 gmein = 'PC' plnbez = 'V-500'
        aufpl = '0000000106' rsnum = '0000001006' fevor = '102' ) ).

    " the item: material, quantity, delivered so far, finish date
    result-t_afpo = VALUE #( posnr = '0001' meins = 'PC' pwerk = '1000' lgort = '0001' dauty = '10' dauat = 'PP01'
      ( aufnr = '000001000101' matnr = 'P-100' psmng = 50 wemng = 20 dgltp = '20261204' )
      ( aufnr = '000001000102' matnr = 'P-109' psmng = 20 dgltp = '20261211' )
      ( aufnr = '000001000103' matnr = 'V-500' psmng = 200 wemng = 120 dgltp = '20261203' )
      ( aufnr = '000001000104' matnr = 'S-400' psmng = 2 dgltp = '20261218' )
      ( aufnr = '000001000105' matnr = 'P-100' psmng = 30 wemng = 30 dgltp = '20261127' elikz = 'X' )
      ( aufnr = '000001000106' matnr = 'V-500' psmng = 80 dgltp = '20261217' ) ).

    " the operations - RUECK is the confirmation number of each
    result-t_afvc = VALUE #( steus = 'PP01' werks = '1000' plnty = 'N'
      ( aufpl = '0000000101' aplzl = '00000001' vornr = '0010' arbid = '10000001' ltxa1 = 'Turn housing' rueck = '0000004711' )
      ( aufpl = '0000000101' aplzl = '00000002' vornr = '0020' arbid = '10000002' ltxa1 = 'Assemble pump' rueck = '0000004712' )
      ( aufpl = '0000000101' aplzl = '00000003' vornr = '0030' arbid = '10000003' ltxa1 = 'Pressure test' rueck = '0000004713' )
      ( aufpl = '0000000102' aplzl = '00000001' vornr = '0010' arbid = '10000001' ltxa1 = 'Turn housing' rueck = '0000004721' )
      ( aufpl = '0000000102' aplzl = '00000002' vornr = '0020' arbid = '10000002' ltxa1 = 'Assemble pump' rueck = '0000004722' )
      ( aufpl = '0000000103' aplzl = '00000001' vornr = '0010' arbid = '10000004' ltxa1 = 'Assemble valve' rueck = '0000004731' )
      ( aufpl = '0000000103' aplzl = '00000002' vornr = '0020' arbid = '10000003' ltxa1 = 'Check for leaks' rueck = '0000004732' )
      ( aufpl = '0000000104' aplzl = '00000001' vornr = '0010' arbid = '10000005' ltxa1 = 'Weld frame' rueck = '0000004741' )
      ( aufpl = '0000000104' aplzl = '00000002' vornr = '0020' arbid = '10000002' ltxa1 = 'Wire' rueck = '0000004742' )
      ( aufpl = '0000000105' aplzl = '00000001' vornr = '0010' arbid = '10000001' ltxa1 = 'Turn housing' rueck = '0000004751' )
      ( aufpl = '0000000105' aplzl = '00000002' vornr = '0020' arbid = '10000002' ltxa1 = 'Assemble pump' rueck = '0000004752' )
      ( aufpl = '0000000106' aplzl = '00000001' vornr = '0010' arbid = '10000004' ltxa1 = 'Assemble valve' rueck = '0000004761' ) ).

    " the components; P-200 of 1000102 is short (see t_stock), C-200 of 1000104 has no batch yet
    result-t_resb = VALUE #( bdart = 'AR' werks = '1000' bwart = '261' postp = 'L'
      ( rsnum = '0000001001' rspos = '0001' aufnr = '000001000101' posnr = '0010' vornr = '0010' matnr = 'R-300'
        lgort = '0001' bdmng = 25 enmng = 25 meins = 'M' bdter = '20261130' kzear = 'X' )
      ( rsnum = '0000001001' rspos = '0002' aufnr = '000001000101' posnr = '0020' vornr = '0020' matnr = 'C-200'
        lgort = '0001' bdmng = '12.5' enmng = 5 meins = 'KG' charg = 'B2024001' bdter = '20261201' )
      ( rsnum = '0000001002' rspos = '0001' aufnr = '000001000102' posnr = '0010' vornr = '0010' matnr = 'R-300'
        lgort = '0001' bdmng = 10 meins = 'M' bdter = '20261207' )
      ( rsnum = '0000001002' rspos = '0002' aufnr = '000001000102' posnr = '0020' vornr = '0020' matnr = 'P-200'
        lgort = '0001' bdmng = 40 meins = 'PC' bdter = '20261208' )
      ( rsnum = '0000001003' rspos = '0001' aufnr = '000001000103' posnr = '0010' vornr = '0010' matnr = 'C-200'
        lgort = '0001' bdmng = 20 enmng = 12 meins = 'KG' charg = 'B2024002' bdter = '20261128' )
      ( rsnum = '0000001004' rspos = '0001' aufnr = '000001000104' posnr = '0010' vornr = '0010' matnr = 'R-300'
        lgort = '0002' bdmng = 16 meins = 'M' bdter = '20261209' )
      ( rsnum = '0000001004' rspos = '0002' aufnr = '000001000104' posnr = '0020' vornr = '0010' matnr = 'C-200'
        lgort = '0001' bdmng = 30 meins = 'KG' bdter = '20261209' )
      ( rsnum = '0000001005' rspos = '0001' aufnr = '000001000105' posnr = '0010' vornr = '0010' matnr = 'R-300'
        lgort = '0001' bdmng = 15 enmng = 15 meins = 'M' bdter = '20261120' kzear = 'X' )
      ( rsnum = '0000001006' rspos = '0001' aufnr = '000001000106' posnr = '0010' vornr = '0010' matnr = 'C-200'
        lgort = '0002' bdmng = 8 meins = 'KG' bdter = '20261214' ) ).

    " what the availability check counts on
    result-t_stock = VALUE #( werks = '1000'
      ( matnr = 'R-300' lgort = '0001' labst = 640 )
      ( matnr = 'R-300' lgort = '0002' labst = 100 )
      ( matnr = 'C-200' lgort = '0001' labst = 212 )
      ( matnr = 'C-200' lgort = '0002' labst = 15 )
      ( matnr = 'P-200' lgort = '0001' labst = 12 ) ).

    " the confirmations: 4713/2 is cancelled by 4713/3; 1000105 is finally confirmed
    result-t_afru = VALUE #( werks = '1000' meinh = 'PC' gmein = 'PC' ile01 = 'MIN' ile02 = 'MIN' ile03 = 'MIN'
      ( rueck = '0000004711' rmzhl = '00000001' aufnr = '000001000101' aufpl = '0000000101' vornr = '0010'
        arbid = '10000001' lmnga = 20 ism01 = 30 ism02 = 40 ism03 = 60 budat = '20261130' ersda = '20261130' ernam = 'MEIER' )
      ( rueck = '0000004711' rmzhl = '00000002' aufnr = '000001000101' aufpl = '0000000101' vornr = '0010'
        arbid = '10000001' lmnga = 15 xmnga = 1 grund = '0001' ism02 = 32 ism03 = 48 budat = '20261201' ersda = '20261201' ernam = 'MEIER' )
      ( rueck = '0000004712' rmzhl = '00000001' aufnr = '000001000101' aufpl = '0000000101' vornr = '0020'
        arbid = '10000002' lmnga = 25 ism01 = 30 ism02 = 50 ism03 = 75 budat = '20261201' ersda = '20261201' ernam = 'SCHULZ' )
      ( rueck = '0000004713' rmzhl = '00000001' aufnr = '000001000101' aufpl = '0000000101' vornr = '0030'
        arbid = '10000003' lmnga = 20 ism01 = 30 ism02 = 40 ism03 = 60 budat = '20261201' ersda = '20261201' ernam = 'SCHULZ' )
      ( rueck = '0000004713' rmzhl = '00000002' aufnr = '000001000101' aufpl = '0000000101' vornr = '0030'
        arbid = '10000003' lmnga = 5 ism02 = 10 ism03 = 15 budat = '20261201' ersda = '20261201' ernam = 'SCHULZ' stokz = 'X' )
      ( rueck = '0000004713' rmzhl = '00000003' aufnr = '000001000101' aufpl = '0000000101' vornr = '0030'
        arbid = '10000003' lmnga = 5 ism02 = 10 ism03 = 15 budat = '20261202' ersda = '20261202' ernam = 'SCHULZ' stzhl = '00000002' )
      ( rueck = '0000004731' rmzhl = '00000001' aufnr = '000001000103' aufpl = '0000000103' vornr = '0010'
        arbid = '10000004' lmnga = 140 ism01 = 30 ism02 = 280 ism03 = 420 budat = '20261201' ersda = '20261201' ernam = 'MEIER' )
      ( rueck = '0000004732' rmzhl = '00000001' aufnr = '000001000103' aufpl = '0000000103' vornr = '0020'
        arbid = '10000003' lmnga = 120 xmnga = 4 grund = '0002' ism01 = 30 ism02 = 248 ism03 = 372 budat = '20261202' ersda = '20261202' ernam = 'SCHULZ' )
      ( rueck = '0000004751' rmzhl = '00000001' aufnr = '000001000105' aufpl = '0000000105' vornr = '0010'
        arbid = '10000001' lmnga = 6 xmnga = 2 grund = '0004' ism01 = 30 ism02 = 17 ism03 = 25 budat = '20261120' ersda = '20261120' ernam = 'MEIER' )
      ( rueck = '0000004751' rmzhl = '00000002' aufnr = '000001000105' aufpl = '0000000105' vornr = '0010'
        arbid = '10000001' lmnga = 8 ism02 = 17 ism03 = 25 budat = '20261121' ersda = '20261121' ernam = 'MEIER' )
      ( rueck = '0000004751' rmzhl = '00000003' aufnr = '000001000105' aufpl = '0000000105' vornr = '0010'
        arbid = '10000001' lmnga = 7 xmnga = 1 grund = '0001' ism02 = 16 ism03 = 24 budat = '20261122' ersda = '20261122' ernam = 'MEIER' )
      ( rueck = '0000004751' rmzhl = '00000004' aufnr = '000001000105' aufpl = '0000000105' vornr = '0010'
        arbid = '10000001' lmnga = 9 aueru = 'X' ism02 = 27 ism03 = 40 budat = '20261123' ersda = '20261123' ernam = 'MEIER' )
      ( rueck = '0000004752' rmzhl = '00000001' aufnr = '000001000105' aufpl = '0000000105' vornr = '0020'
        arbid = '10000002' lmnga = 9 xmnga = 1 grund = '0003' ism01 = 30 ism02 = 18 ism03 = 27 budat = '20261124' ersda = '20261124' ernam = 'SCHULZ' )
      ( rueck = '0000004752' rmzhl = '00000002' aufnr = '000001000105' aufpl = '0000000105' vornr = '0020'
        arbid = '10000002' lmnga = 8 xmnga = 1 grund = '0001' ism02 = 19 ism03 = 28 budat = '20261125' ersda = '20261125' ernam = 'SCHULZ' )
      ( rueck = '0000004752' rmzhl = '00000003' aufnr = '000001000105' aufpl = '0000000105' vornr = '0020'
        arbid = '10000002' lmnga = 6 xmnga = 3 grund = '0002' ism02 = 26 ism03 = 39 budat = '20261126' ersda = '20261126' ernam = 'SCHULZ' )
      ( rueck = '0000004752' rmzhl = '00000004' aufnr = '000001000105' aufpl = '0000000105' vornr = '0020'
        arbid = '10000002' lmnga = 7 aueru = 'X' ism02 = 14 ism03 = 21 budat = '20261127' ersda = '20261127' ernam = 'SCHULZ' ) ).

    " the 20 pumps of 1000101 delivered so far: two pallets received from production
    result-t_hu_rec = VALUE #( aufnr = '000001000101' matnr = 'P-100' vemng = 10 vemeh = 'PC' werks = '1000' lgort = '0001'
                               ernam = 'MEIER'
      ( exidv = '340063810000006019' budat = '20261201' )
      ( exidv = '340063810000006026' budat = '20261202' ) ).

    " the reasons for scrap of plant 1000 - one text, whatever the language
    result-t_trugt = VALUE #( spras = 'E' werks = '1000'
      ( grund = '0001' grdtx = 'Material defect' )
      ( grund = '0002' grdtx = 'Machine breakdown' )
      ( grund = '0003' grdtx = 'Operating error' )
      ( grund = '0004' grdtx = 'Setup scrap' ) ).

    " the system status of the orders: I0001 CRTD, I0002 REL, I0004 MSPT, I0009 CNF,
    " I0010 PCNF, I0045 TECO, I0340 MACM
    result-t_status = VALUE #(
      ( objnr = 'OR000001000101' stat = 'I0002' txt04 = 'REL' )
      ( objnr = 'OR000001000101' stat = 'I0010' txt04 = 'PCNF' )
      ( objnr = 'OR000001000101' stat = 'I0340' txt04 = 'MACM' )
      ( objnr = 'OR000001000102' stat = 'I0001' txt04 = 'CRTD' )
      ( objnr = 'OR000001000103' stat = 'I0002' txt04 = 'REL' )
      ( objnr = 'OR000001000103' stat = 'I0010' txt04 = 'PCNF' )
      ( objnr = 'OR000001000104' stat = 'I0002' txt04 = 'REL' )
      ( objnr = 'OR000001000105' stat = 'I0002' txt04 = 'REL' )
      ( objnr = 'OR000001000105' stat = 'I0009' txt04 = 'CNF' )
      ( objnr = 'OR000001000105' stat = 'I0045' txt04 = 'TECO' )
      ( objnr = 'OR000001000106' stat = 'I0001' txt04 = 'CRTD' ) ).

    " the kanban control cycles of plant 1000: R-300 and P-200 bought from a vendor (PKSTF),
    " C-200 moved from storage location 0002 (PKSTU), V-500 made in-house (PKSTE)
    result-t_pkhd = VALUE #( werks = '1000' rksta = 'A' cre_date = '20260105' rls_date = '20260112'
      ( pknum = '0000001' matnr = 'R-300' prvbe = 'PSA-TURN' behaz = 4 behmg = 25 meins = 'M'
        pkstf = '0001' lifnr = '0000100001' ekorg = '1000' pkbht = 'Mesh box' )
      ( pknum = '0000002' matnr = 'C-200' prvbe = 'PSA-ASSY1' behaz = 3 behmg = 5 meins = 'KG'
        pkstu = '0001' umlgo = '0002' pkbht = 'Bucket' )
      ( pknum = '0000003' matnr = 'P-200' prvbe = 'PSA-ASSY1' behaz = 4 behmg = 100 meins = 'PC'
        pkstf = '0001' lifnr = '0000100002' ekorg = '1000' pkbht = 'Small load carrier' )
      ( pknum = '0000004' matnr = 'V-500' prvbe = 'PSA-ASSY2' behaz = 3 behmg = 10 meins = 'PC'
        pkste = '0001' pkbht = 'Pallet' ) ).

    " their containers: PKBST 1 waiting, 2 empty, 3 in process, 4 in transit, 5 full, 6 in use
    result-t_pkps = VALUE #(
      ( pkkey = '0000010001' pknum = '0000001' pkpos = '001' pkbst = '5' pkimg = 25 saedt = '20261201' saeuz = '101500' )
      ( pkkey = '0000010002' pknum = '0000001' pkpos = '002' pkbst = '6' pkimg = 25 saedt = '20261203' saeuz = '061000' )
      ( pkkey = '0000010003' pknum = '0000001' pkpos = '003' pkbst = '2' saedt = '20261203' saeuz = '135000' )
      ( pkkey = '0000010004' pknum = '0000001' pkpos = '004' pkbst = '4' saedt = '20261202' saeuz = '090000'
        ebeln = '4500000101' ebelp = '00010' )
      ( pkkey = '0000010005' pknum = '0000002' pkpos = '001' pkbst = '5' pkimg = 5 saedt = '20261202' saeuz = '140500' )
      ( pkkey = '0000010006' pknum = '0000002' pkpos = '002' pkbst = '6' pkimg = 5 saedt = '20261203' saeuz = '073000' )
      ( pkkey = '0000010007' pknum = '0000002' pkpos = '003' pkbst = '2' saedt = '20261203' saeuz = '112000' )
      ( pkkey = '0000010008' pknum = '0000003' pkpos = '001' pkbst = '5' pkimg = 100 saedt = '20261127' saeuz = '100000' )
      ( pkkey = '0000010009' pknum = '0000003' pkpos = '002' pkbst = '5' pkimg = 100 saedt = '20261127' saeuz = '100000' )
      ( pkkey = '0000010010' pknum = '0000003' pkpos = '003' pkbst = '6' pkimg = 100 saedt = '20261202' saeuz = '063000' )
      ( pkkey = '0000010011' pknum = '0000003' pkpos = '004' pkbst = '3' saedt = '20261203' saeuz = '081500'
        ebeln = '4500000102' ebelp = '00010' )
      ( pkkey = '0000010012' pknum = '0000004' pkpos = '001' pkbst = '6' pkimg = 10 saedt = '20261203' saeuz = '060000' )
      ( pkkey = '0000010013' pknum = '0000004' pkpos = '002' pkbst = '3' saedt = '20261202' saeuz = '150000'
        plnum = '0000020001' )
      ( pkkey = '0000010014' pknum = '0000004' pkpos = '003' pkbst = '2' saedt = '20261203' saeuz = '094500' ) ).

  ENDMETHOD.

  METHOD sd_get.

    IF mv_sd_loaded = abap_false.
      TRY.
          zabaputil_cl_util_util_db=>load_by_handle(
            EXPORTING uname   = zabaputil_cl_util_util_context=>context_get_user_tech( )
                      handle  = c_handle
                      handle2 = `SD`
            IMPORTING result  = ms_sd ).
        CATCH cx_root.
          " nothing stored, or no table: the initial data
          ms_sd = sd_initial( ).
      ENDTRY.
      mv_sd_loaded = abap_true.
    ENDIF.
    result = ms_sd.

  ENDMETHOD.

  METHOD sd_set.

    warehouse_pristine = abap_false.

    ms_sd = is_sd.
    mv_sd_loaded = abap_true.
    IF iv_commit = abap_true.
      TRY.
          zabaputil_cl_util_util_db=>save( uname   = zabaputil_cl_util_util_context=>context_get_user_tech( )
                                           handle  = c_handle
                                           handle2 = `SD`
                                           data    = ms_sd ).
        CATCH cx_root.
          " no table: the data stay in memory
          RETURN.
      ENDTRY.
    ENDIF.

  ENDMETHOD.

  METHOD sd_dlv_get.

    DATA(lv_vbeln) = plain( iv_vbeln ).
    IF lv_vbeln IS INITIAL.
      RETURN.
    ENDIF.
    LOOP AT is_sd-t_likp INTO result.
      IF plain( result-vbeln ) = lv_vbeln.
        RETURN.
      ENDIF.
    ENDLOOP.
    CLEAR result.

  ENDMETHOD.

  METHOD sd_dlv_item_get.

    DATA(ls_likp) = sd_dlv_get( is_sd    = is_sd
                                iv_vbeln = iv_vbeln ).
    DATA(lv_posnr) = plain( iv_posnr ).
    IF ls_likp IS INITIAL OR lv_posnr IS INITIAL.
      RETURN.
    ENDIF.
    LOOP AT is_sd-t_lips INTO result WHERE vbeln = ls_likp-vbeln.
      IF plain( result-posnr ) = lv_posnr.
        RETURN.
      ENDIF.
    ENDLOOP.
    CLEAR result.

  ENDMETHOD.

  METHOD sd_dlv_picked.

    LOOP AT is_sd-t_vbfa INTO DATA(ls_vbfa)
         WHERE vbelv = is_lips-vbeln AND posnv = is_lips-posnr AND vbtyp_n = 'Q'.
      result = result + ls_vbfa-rfmng.
    ENDLOOP.
    " the picking is kept in the base unit
    IF is_lips-umvkz <> 0 AND is_lips-umvkn <> 0.
      result = result * is_lips-umvkn / is_lips-umvkz.
    ENDIF.

  ENDMETHOD.

  METHOD sd_dlv_packed.

    LOOP AT is_sd-t_vepo INTO DATA(ls_vepo)
         WHERE vbeln = is_lips-vbeln AND posnr = is_lips-posnr AND velin = '1'.
      IF iv_venum IS NOT INITIAL AND plain( ls_vepo-venum ) <> plain( iv_venum ).
        CONTINUE.
      ENDIF.
      result = result + ls_vepo-vemng.
    ENDLOOP.

  ENDMETHOD.

  METHOD sd_hu_get.

    DATA(lv_exidv) = plain( iv_exidv ).
    IF lv_exidv IS INITIAL.
      RETURN.
    ENDIF.
    LOOP AT is_sd-t_vekp INTO result.
      IF plain( result-exidv ) = lv_exidv.
        RETURN.
      ENDIF.
    ENDLOOP.
    CLEAR result.

  ENDMETHOD.

  METHOD sd_hu_weigh.

    DATA lv_content TYPE decfloat34.
    DATA lv_factor  TYPE decfloat34.
    DATA lv_upper   TYPE c LENGTH 10.
    FIELD-SYMBOLS <ls_vekp> TYPE zabaputil_if_bus_sd_hu=>ty_s_vekp.

    LOOP AT cs_sd-t_vekp ASSIGNING <ls_vekp> WHERE venum = iv_venum.
      EXIT.
    ENDLOOP.
    IF sy-subrc <> 0.
      RETURN.
    ENDIF.

    " what it holds, in KG: materials by the weight of their unit, handling units by their own
    LOOP AT cs_sd-t_vepo INTO DATA(ls_vepo) WHERE venum = <ls_vekp>-venum.
      CASE ls_vepo-velin.
        WHEN '1'.
          LOOP AT cs_sd-t_marm INTO DATA(ls_marm) WHERE matnr = ls_vepo-matnr AND meinh = ls_vepo-vemeh.
            lv_content = lv_content + ls_vepo-vemng * ls_marm-brgew.
            EXIT.
          ENDLOOP.
        WHEN '3'.
          LOOP AT cs_sd-t_vekp INTO DATA(ls_lower) WHERE venum = ls_vepo-unvel.
            lv_content = lv_content + COND decfloat34( WHEN ls_lower-gewei = 'G' THEN ls_lower-brgew / 1000
                                                       ELSE ls_lower-brgew ).
            EXIT.
          ENDLOOP.
      ENDCASE.
    ENDLOOP.

    " the tare is kept in KG, the weights in the unit of the handling unit
    lv_factor = COND #( WHEN <ls_vekp>-gewei = 'G' THEN 1000 ELSE 1 ).
    <ls_vekp>-ntgew = lv_content * lv_factor.
    <ls_vekp>-brgew = ( lv_content + <ls_vekp>-tarag ) * lv_factor.
    lv_upper = <ls_vekp>-uevel.

    " the one it lies in weighs anew as well
    IF lv_upper CN '0 ' AND lv_upper <> iv_venum.
      sd_hu_weigh( EXPORTING iv_venum = lv_upper
                   CHANGING  cs_sd    = cs_sd ).
    ENDIF.

  ENDMETHOD.

  METHOD sd_initial.

    " the intervals new material documents, handling units and serial numbers come from
    result-last_mblnr = '4900031700'.
    result-last_venum = 100.
    result-last_exidv = 300.
    result-last_equnr = 10000100.

    sd_initial_partners( CHANGING cs_sd = result ).
    sd_initial_orders( CHANGING cs_sd = result ).
    sd_initial_deliveries( CHANGING cs_sd = result ).
    sd_initial_parcels( CHANGING cs_sd = result ).
    sd_initial_shipments( CHANGING cs_sd = result ).

    " the invoice of the first delivery - its flow M is there already
    result-last_fkbeln = '0090007720'.
    sd_bill_add( EXPORTING iv_vbeln_vl = '0080012001'
                           iv_vbeln    = '0090007701'
                           iv_fkdat    = CONV d( zabaputil_cl_util_util_context=>time_get_utc_now( )-date - 7 )
                 CHANGING  cs_sd       = result ).

    " every handling unit weighs what it holds
    DATA(lt_vekp) = result-t_vekp.
    LOOP AT lt_vekp INTO DATA(ls_vekp).
      sd_hu_weigh( EXPORTING iv_venum = ls_vekp-venum
                   CHANGING  cs_sd    = result ).
    ENDLOOP.

  ENDMETHOD.

  METHOD sd_initial_partners.

    cs_sd-t_kna1 = VALUE #( spras = 'E' ktokd = 'KUNA'
      ( kunnr = '0000300010' land1 = 'DE' name1 = 'Customer 001' ort01 = 'Kassel' pstlz = '34117'
        stras = 'Street 003 5' telf1 = '0000 000001' adrnr = '0000022010' )
      ( kunnr = '0000300020' land1 = 'DE' name1 = 'Customer 002' ort01 = 'Leipzig' pstlz = '04109'
        stras = 'Street 004 1' adrnr = '0000022020' )
      " the building site of a customer, a ship-to party of its own - no street yet
      ( kunnr = '0000300021' land1 = 'DE' name1 = 'Customer 002' name2 = 'Site South' ort01 = 'Leipzig'
        pstlz = '04109' adrnr = '0000022021' )
      ( kunnr = '0000300030' land1 = 'DE' name1 = 'Customer 003' ort01 = 'Flensburg' pstlz = '24937'
        stras = 'Street 005 22a' adrnr = '0000022030' )
      ( kunnr = '0000300040' land1 = 'AT' name1 = 'Customer 004' ort01 = 'Innsbruck' pstlz = '6020'
        stras = 'Street 006 14' adrnr = '0000022040' )
      " a postal code no parcel service accepts
      ( kunnr = '0000300050' land1 = 'DE' name1 = 'Test customer postal code' ort01 = 'Testville' pstlz = '00000'
        stras = 'Street 015 1' adrnr = '0000022050' ) ).

    cs_sd-t_lfa1 = VALUE #( land1 = 'DE' spras = 'E' ktokk = 'SPED' ort01 = 'Kassel' pstlz = '34123'
      ( lifnr = '0000500100' name1 = 'Carrier 001' stras = 'Street 007 3' adrnr = '0000022100' )
      ( lifnr = '0000500200' name1 = 'Carrier 002' stras = 'Street 008 9' adrnr = '0000022200' ) ).
    " the vendors of purchasing
    INSERT LINES OF VALUE zabaputil_if_bus_ca_partner=>ty_t_lfa1( land1 = 'DE' spras = 'E' ktokk = 'LIEF'
      ( lifnr = '0000100010' name1 = 'Supplier 001' ort01 = 'Kassel' pstlz = '34123' stras = 'Street 001 12' )
      ( lifnr = '0000100020' name1 = 'Supplier 002' ort01 = 'Goettingen' pstlz = '37079' stras = 'Street 012 4' )
      ( lifnr = '0000100030' name1 = 'Supplier 003' ort01 = 'Hamburg' pstlz = '21107' stras = 'Street 009 8' )
      ( lifnr = '0000100040' name1 = 'Supplier 004' ort01 = 'Augsburg' pstlz = '86159' stras = 'Street 011 21' )
      ( lifnr = '0000100050' name1 = 'Supplier 005' ort01 = 'Cologne' pstlz = '50829' stras = 'Street 010 3' )
      ( lifnr = '0000100060' name1 = 'Supplier 006' ort01 = 'Leipzig' pstlz = '04129' stras = 'Street 013 17' )
      ( lifnr = '0000100070' name1 = 'Supplier 007' ort01 = 'Hanover' pstlz = '30179' stras = 'Street 014 2' ) )
      INTO TABLE cs_sd-t_lfa1.

    cs_sd-t_adrc = VALUE #( langu = 'E'
      ( addrnumber = '0000022010' name1 = 'Customer 001' street = 'Street 003' house_num1 = '5'
        post_code1 = '34117' city1 = 'Kassel' tel_number = '0000 000001' country = 'DE' )
      ( addrnumber = '0000022020' name1 = 'Customer 002' street = 'Street 004' house_num1 = '1'
        post_code1 = '04109' city1 = 'Leipzig' country = 'DE' )
      ( addrnumber = '0000022021' name1 = 'Customer 002' name2 = 'Site South'
        post_code1 = '04109' city1 = 'Leipzig' country = 'DE' )
      ( addrnumber = '0000022030' name1 = 'Customer 003' street = 'Street 005' house_num1 = '22a'
        post_code1 = '24937' city1 = 'Flensburg' country = 'DE' )
      " the goods receipt of the customer, the address of one delivery
      ( addrnumber = '0000022031' name1 = 'Customer 003' name2 = 'Goods receipt hall 2' street = 'Street 005'
        house_num1 = '22a' post_code1 = '24937' city1 = 'Flensburg' country = 'DE' )
      ( addrnumber = '0000022040' name1 = 'Customer 004' street = 'Street 006' house_num1 = '14'
        post_code1 = '6020' city1 = 'Innsbruck' country = 'AT' )
      ( addrnumber = '0000022050' name1 = 'Test customer postal code' street = 'Street 015' house_num1 = '1'
        post_code1 = '00000' city1 = 'Testville' country = 'DE' )
      ( addrnumber = '0000022100' name1 = 'Carrier 001' street = 'Street 007' house_num1 = '3'
        post_code1 = '34123' city1 = 'Kassel' country = 'DE' )
      ( addrnumber = '0000022200' name1 = 'Carrier 002' street = 'Street 008' house_num1 = '9'
        post_code1 = '34123' city1 = 'Kassel' country = 'DE' ) ).

    " the gross weight of one sales unit, in KG - of the products and of the packaging materials
    cs_sd-t_marm = VALUE #( umrez = 1 umren = 1 gewei = 'KG'
      ( matnr = 'P-100' meinh = 'PC' brgew = 32 )
      ( matnr = 'P-109' meinh = 'PC' brgew = '38.5' )
      ( matnr = 'P-200' meinh = 'PC' brgew = '0.05' )
      ( matnr = 'P-300' meinh = 'PC' brgew = '4.6' )
      ( matnr = 'S-400' meinh = 'PC' brgew = 120 )
      ( matnr = 'V-500' meinh = 'PC' brgew = '4.2' )
      ( matnr = 'R-300' meinh = 'M' brgew = '3.1' )
      ( matnr = 'C-200' meinh = 'KG' brgew = 1 )
      ( matnr = 'PK-BOX-S' meinh = 'PC' brgew = '0.5' )
      ( matnr = 'PK-BOX-M' meinh = 'PC' brgew = '0.8' )
      ( matnr = 'PK-BAG' meinh = 'PC' brgew = '0.05' )
      ( matnr = 'PK-PALLET' meinh = 'PC' brgew = 25 )
      ( matnr = 'PK-TOTE' meinh = 'PC' brgew = '1.5' ) ).

  ENDMETHOD.

  METHOD sd_initial_orders.

    DATA(lv_today) = zabaputil_cl_util_util_context=>time_get_utc_now( )-date.

    cs_sd-t_vbak = VALUE #( vbtyp = 'C' vkorg = '1000' vtweg = '10' spart = '00' waerk = 'EUR' bukrs_vf = '1000'
                            ernam = 'USER99'
      " delivered, goods issue posted, shipped and invoiced
      ( vbeln = '0010004711' auart = 'TA' kunnr = '0000300010' audat = lv_today - 10 erdat = lv_today - 10
        netwr = '12480.00' gbstk = 'C' )
      " delivered in part: one delivery shipped, the other one waits for picking
      ( vbeln = '0010004712' auart = 'TA' kunnr = '0000300020' audat = lv_today - 8 erdat = lv_today - 8
        netwr = '48300.00' gbstk = 'B' bstnk = 'SITE SOUTH' )
      " a rush order: picked, the goods issue posted and reversed again
      ( vbeln = '0010004713' auart = 'SO' kunnr = '0000300010' audat = lv_today - 6 erdat = lv_today - 6
        netwr = '960.50' gbstk = 'B' )
      " picked in part, short of serial numbers
      ( vbeln = '0010004714' auart = 'TA' kunnr = '0000300030' audat = lv_today - 4 erdat = lv_today - 4
        netwr = '9015.00' gbstk = 'B' )
      " not delivered yet
      ( vbeln = '0010004715' auart = 'TA' kunnr = '0000300030' audat = lv_today - 3 erdat = lv_today - 3
        netwr = '1230.00' gbstk = 'A' ) ).

    cs_sd-t_vbap = VALUE #( werks = '1000' vstel = '1000' waerk = 'EUR' umvkz = 1 umvkn = 1
      ( vbeln = '0010004711' posnr = 10 matnr = 'P-100' arktx = 'Pump, cast iron' kwmeng = 8 vrkme = 'PC' meins = 'PC' lgort = '0001'
        netwr = '9600.00' )
      ( vbeln = '0010004711' posnr = 20 matnr = 'V-500' arktx = 'Valve, DN 50' kwmeng = 24 vrkme = 'PC' meins = 'PC' lgort = '0001'
        netwr = '2880.00' )
      ( vbeln = '0010004712' posnr = 10 matnr = 'S-400' arktx = 'Control cabinet' kwmeng = 3 vrkme = 'PC' meins = 'PC' lgort = '0001'
        netwr = '36000.00' )
      ( vbeln = '0010004712' posnr = 20 matnr = 'R-300' arktx = 'Pipe, 2 m' kwmeng = 410 vrkme = 'M' meins = 'M'
        netwr = '12300.00' lgort = '0002' )
      ( vbeln = '0010004713' posnr = 10 matnr = 'C-200' arktx = 'Sealant, 5 kg container' kwmeng = '42.5'
        vrkme = 'KG' meins = 'KG' charg = 'B2024002' netwr = '960.50' lgort = '0001' )
      ( vbeln = '0010004714' posnr = 10 matnr = 'P-109' arktx = 'Pump, stainless steel' kwmeng = 3 vrkme = 'PC' meins = 'PC' lgort = '0001'
        netwr = '7215.00' )
      ( vbeln = '0010004714' posnr = 20 matnr = 'V-500' arktx = 'Valve, DN 50' kwmeng = 15 vrkme = 'PC' meins = 'PC' lgort = '0001'
        netwr = '1800.00' )
      ( vbeln = '0010004715' posnr = 10 matnr = 'V-500' arktx = 'Valve, DN 50' kwmeng = 6 vrkme = 'PC' meins = 'PC' lgort = '0001'
        netwr = '720.00' )
      ( vbeln = '0010004715' posnr = 20 matnr = 'R-300' arktx = 'Pipe, 2 m' kwmeng = 17 vrkme = 'M' meins = 'M'
        netwr = '510.00' lgort = '0001' ) ).

    " the quotations (VBTYP B) - three of them became the first orders, three are still open
    INSERT LINES OF VALUE zabaputil_if_bus_sd_order=>ty_t_vbak(
        vbtyp = 'B' auart = 'AG' vkorg = '1000' vtweg = '10' spart = '00' waerk = 'EUR' bukrs_vf = '1000' ernam = 'USER99'
      ( vbeln = '0020000301' kunnr = '0000300010' audat = lv_today - 16 erdat = lv_today - 16 angdt = lv_today - 16
        bnddt = lv_today + 14 netwr = '13900.00' gbstk = 'C' )
      ( vbeln = '0020000302' kunnr = '0000300020' audat = lv_today - 14 erdat = lv_today - 14 angdt = lv_today - 14
        bnddt = lv_today + 16 netwr = '52800.00' gbstk = 'C' )
      ( vbeln = '0020000303' kunnr = '0000300040' audat = lv_today - 12 erdat = lv_today - 12 angdt = lv_today - 12
        bnddt = lv_today + 18 netwr = '18400.00' gbstk = 'A' )
      ( vbeln = '0020000304' kunnr = '0000300030' audat = lv_today - 7 erdat = lv_today - 7 angdt = lv_today - 7
        bnddt = lv_today + 23 netwr = '9015.00' gbstk = 'C' )
      ( vbeln = '0020000305' kunnr = '0000300040' audat = lv_today - 5 erdat = lv_today - 5 angdt = lv_today - 5
        bnddt = lv_today + 25 netwr = '7350.00' gbstk = 'A' )
      ( vbeln = '0020000306' kunnr = '0000300030' audat = lv_today - 2 erdat = lv_today - 2 angdt = lv_today - 2
        bnddt = lv_today + 28 netwr = '4120.00' gbstk = 'A' ) ) INTO TABLE cs_sd-t_vbak.
    INSERT LINES OF VALUE zabaputil_if_bus_sd_order=>ty_t_vbap(
        werks = '1000' vstel = '1000' waerk = 'EUR' umvkz = 1 umvkn = 1 lgort = '0001'
      ( vbeln = '0020000301' posnr = 10 matnr = 'P-100' arktx = 'Pump, cast iron' kwmeng = 9 vrkme = 'PC' meins = 'PC' netwr = '10800.00' )
      ( vbeln = '0020000301' posnr = 20 matnr = 'V-500' arktx = 'Valve, DN 50' kwmeng = 26 vrkme = 'PC' meins = 'PC' netwr = '3100.00' )
      ( vbeln = '0020000302' posnr = 10 matnr = 'S-400' arktx = 'Control cabinet' kwmeng = 3 vrkme = 'PC' meins = 'PC' netwr = '38400.00' )
      ( vbeln = '0020000302' posnr = 20 matnr = 'R-300' arktx = 'Pipe, 2 m' kwmeng = 480 vrkme = 'M' meins = 'M'
        netwr = '14400.00' )
      ( vbeln = '0020000303' posnr = 10 matnr = 'P-109' arktx = 'Pump, stainless steel' kwmeng = 6 vrkme = 'PC' meins = 'PC' netwr = '14400.00' )
      ( vbeln = '0020000303' posnr = 20 matnr = 'V-500' arktx = 'Valve, DN 50' kwmeng = 33 vrkme = 'PC' meins = 'PC' netwr = '4000.00' )
      ( vbeln = '0020000304' posnr = 10 matnr = 'P-109' arktx = 'Pump, stainless steel' kwmeng = 3 vrkme = 'PC' meins = 'PC' netwr = '7215.00' )
      ( vbeln = '0020000304' posnr = 20 matnr = 'V-500' arktx = 'Valve, DN 50' kwmeng = 15 vrkme = 'PC' meins = 'PC' netwr = '1800.00' )
      ( vbeln = '0020000305' posnr = 10 matnr = 'S-400' arktx = 'Control cabinet' kwmeng = 1 vrkme = 'PC' meins = 'PC' netwr = '7350.00' )
      ( vbeln = '0020000306' posnr = 10 matnr = 'P-100' arktx = 'Pump, cast iron' kwmeng = 3 vrkme = 'PC' meins = 'PC' netwr = '3600.00' )
      ( vbeln = '0020000306' posnr = 20 matnr = 'C-200' arktx = 'Sealant, 5 kg container' kwmeng = 25 vrkme = 'KG'
        meins = 'KG' netwr = '520.00' ) ) INTO TABLE cs_sd-t_vbap.
    " the orders that came from a quotation name it as their reference
    LOOP AT cs_sd-t_vbak ASSIGNING FIELD-SYMBOL(<ls_order>) WHERE vbtyp = 'C'.
      <ls_order>-vgtyp = 'B'.
      <ls_order>-vgbel = SWITCH #( <ls_order>-vbeln WHEN '0010004711' THEN '0020000301'
                                                    WHEN '0010004712' THEN '0020000302'
                                                    WHEN '0010004714' THEN '0020000304' ).
      IF <ls_order>-vgbel IS INITIAL.
        CLEAR <ls_order>-vgtyp.
      ENDIF.
    ENDLOOP.

    " sold-to, ship-to, bill-to party and payer of the header
    LOOP AT cs_sd-t_vbak INTO DATA(ls_vbak).
      INSERT VALUE #( vbeln = ls_vbak-vbeln parvw = 'AG' kunnr = ls_vbak-kunnr ) INTO TABLE cs_sd-t_vbpa.
      INSERT VALUE #( vbeln = ls_vbak-vbeln parvw = 'WE' kunnr = ls_vbak-kunnr ) INTO TABLE cs_sd-t_vbpa.
      INSERT VALUE #( vbeln = ls_vbak-vbeln parvw = 'RE' kunnr = ls_vbak-kunnr ) INTO TABLE cs_sd-t_vbpa.
      INSERT VALUE #( vbeln = ls_vbak-vbeln parvw = 'RG' kunnr = ls_vbak-kunnr ) INTO TABLE cs_sd-t_vbpa.
    ENDLOOP.
    " the order of the building site: goods to the site, by a forwarding agent
    LOOP AT cs_sd-t_vbpa ASSIGNING FIELD-SYMBOL(<ls_vbpa>) WHERE vbeln = '0010004712' AND parvw = 'WE'.
      <ls_vbpa>-kunnr = '0000300021'.
    ENDLOOP.
    INSERT VALUE #( vbeln = '0010004712' parvw = 'SP' lifnr = '0000500100' ) INTO TABLE cs_sd-t_vbpa.

  ENDMETHOD.

  METHOD sd_initial_deliveries.

    " delivered, its goods issue posted, shipped and invoiced
    sd_dlv_add( EXPORTING iv_vbeln = '0080012001' iv_kunag = '0000300010' iv_kunnr = '0000300010' iv_days = -8
                          iv_wbstk = 'C' iv_btgew = '381.8' iv_ntgew = '356.8'
                CHANGING  cs_sd    = cs_sd ).
    sd_dlv_item_add( EXPORTING iv_vbeln = '0080012001' iv_posnr = 10 iv_matnr = 'P-100' iv_arktx = 'Pump, cast iron'
                               iv_lfimg = 8 iv_picked = 8 iv_vgbel = '0010004711' iv_vgpos = 10
                     CHANGING  cs_sd    = cs_sd ).
    sd_dlv_item_add( EXPORTING iv_vbeln = '0080012001' iv_posnr = 20 iv_matnr = 'V-500' iv_arktx = 'Valve, DN 50'
                               iv_lfimg = 24 iv_picked = 24 iv_vgbel = '0010004711' iv_vgpos = 20
                     CHANGING  cs_sd    = cs_sd ).
    sd_flow_add( EXPORTING iv_vbelv = '0080012001' iv_vbeln = '4900031501' iv_vbtyp_n = 'R' iv_days = -8
                 CHANGING  cs_sd    = cs_sd ).
    sd_flow_add( EXPORTING iv_vbelv = '0080012001' iv_vbeln = '0000001120' iv_vbtyp_n = '8' iv_days = -8
                 CHANGING  cs_sd    = cs_sd ).
    sd_flow_add( EXPORTING iv_vbelv = '0080012001' iv_vbeln = '0090007701' iv_vbtyp_n = 'M' iv_days = -7
                 CHANGING  cs_sd    = cs_sd ).
    sd_hu_add( EXPORTING iv_vbeln = '0080012001' iv_exidv = '00112345678000000248' iv_vhilm = 'PK-PALLET'
               CHANGING  cs_sd    = cs_sd ).
    sd_hu_item_add( EXPORTING iv_exidv = '00112345678000000248' iv_posnr = 10 iv_vemng = 8
                    CHANGING  cs_sd    = cs_sd ).
    sd_hu_item_add( EXPORTING iv_exidv = '00112345678000000248' iv_posnr = 20 iv_vemng = 24
                    CHANGING  cs_sd    = cs_sd ).
    INSERT VALUE #( vbeln = '0080012001' parvw = 'SP' lifnr = '0000500100' ) INTO TABLE cs_sd-t_vbpa.

    " the first part of the building site's order: shipped, with its serial numbers
    sd_dlv_add( EXPORTING iv_vbeln = '0080012002' iv_kunag = '0000300020' iv_kunnr = '0000300021' iv_days = -6
                          iv_wbstk = 'C' iv_btgew = 240 iv_ntgew = 240
                CHANGING  cs_sd    = cs_sd ).
    sd_dlv_item_add( EXPORTING iv_vbeln = '0080012002' iv_posnr = 10 iv_matnr = 'S-400' iv_arktx = 'Control cabinet'
                               iv_lfimg = 2 iv_picked = 2 iv_serail = 'Z001' iv_vgbel = '0010004712' iv_vgpos = 10
                     CHANGING  cs_sd    = cs_sd ).
    sd_flow_add( EXPORTING iv_vbelv = '0080012002' iv_vbeln = '4900031544' iv_vbtyp_n = 'R' iv_days = -6
                 CHANGING  cs_sd    = cs_sd ).
    sd_flow_add( EXPORTING iv_vbelv = '0080012002' iv_vbeln = '0000001121' iv_vbtyp_n = '8' iv_days = -6
                 CHANGING  cs_sd    = cs_sd ).
    cs_sd-t_serial = VALUE #( ( vbeln = '0080012002' posnr = 10 matnr = 'S-400' sernr = 'SN-S4-0001' )
                              ( vbeln = '0080012002' posnr = 10 matnr = 'S-400' sernr = 'SN-S4-0002' ) ).
    INSERT VALUE #( vbeln = '0080012002' parvw = 'SP' lifnr = '0000500100' ) INTO TABLE cs_sd-t_vbpa.

    " picked and packed, the goods issue posted and reversed again
    sd_dlv_add( EXPORTING iv_vbeln = '0080012004' iv_kunag = '0000300010' iv_kunnr = '0000300010' iv_days = -4
                          iv_btgew = 43 iv_ntgew = '42.5'
                CHANGING  cs_sd    = cs_sd ).
    sd_dlv_item_add( EXPORTING iv_vbeln = '0080012004' iv_posnr = 10 iv_matnr = 'C-200' iv_arktx = 'Sealant, 5 kg container'
                               iv_lfimg = '42.5' iv_vrkme = 'KG' iv_picked = '42.5' iv_charg = 'B2024002'
                               iv_vgbel = '0010004713' iv_vgpos = 10
                     CHANGING  cs_sd    = cs_sd ).
    sd_flow_add( EXPORTING iv_vbelv = '0080012004' iv_vbeln = '4900031602' iv_vbtyp_n = 'R' iv_days = -4
                 CHANGING  cs_sd    = cs_sd ).
    sd_flow_add( EXPORTING iv_vbelv = '0080012004' iv_vbeln = '4900031610' iv_vbtyp_n = 'h' iv_days = -4
                 CHANGING  cs_sd    = cs_sd ).
    sd_hu_add( EXPORTING iv_vbeln = '0080012004' iv_exidv = '00112345678000000231' iv_vhilm = 'PK-BOX-S'
               CHANGING  cs_sd    = cs_sd ).
    sd_hu_item_add( EXPORTING iv_exidv = '00112345678000000231' iv_posnr = 10 iv_vemng = '42.5'
                    CHANGING  cs_sd    = cs_sd ).

    " the rest of the building site's order waits for picking: an empty pallet, no serial number
    sd_dlv_add( EXPORTING iv_vbeln = '0080012007' iv_kunag = '0000300020' iv_kunnr = '0000300021' iv_days = 1
                CHANGING  cs_sd    = cs_sd ).
    sd_dlv_item_add( EXPORTING iv_vbeln = '0080012007' iv_posnr = 10 iv_matnr = 'S-400' iv_arktx = 'Control cabinet'
                               iv_lfimg = 1 iv_serail = 'Z001' iv_vgbel = '0010004712' iv_vgpos = 10
                     CHANGING  cs_sd    = cs_sd ).
    sd_dlv_item_add( EXPORTING iv_vbeln = '0080012007' iv_posnr = 20 iv_matnr = 'R-300' iv_arktx = 'Pipe, 2 m'
                               iv_lfimg = 410 iv_vrkme = 'M' iv_picked = 410 iv_lgort = '0002'
                               iv_vgbel = '0010004712' iv_vgpos = 20
                     CHANGING  cs_sd    = cs_sd ).
    sd_hu_add( EXPORTING iv_vbeln = '0080012007' iv_exidv = '00112345678000000200' iv_vhilm = 'PK-PALLET'
               CHANGING  cs_sd    = cs_sd ).
    INSERT VALUE #( vbeln = '0080012007' parvw = 'SP' lifnr = '0000500100' ) INTO TABLE cs_sd-t_vbpa.

    " picked in part, packed in part into two cartons, one serial number short
    sd_dlv_add( EXPORTING iv_vbeln = '0080012008' iv_kunag = '0000300030' iv_kunnr = '0000300030' iv_days = 0
                          iv_btgew = 140 iv_ntgew = 130
                CHANGING  cs_sd    = cs_sd ).
    sd_dlv_item_add( EXPORTING iv_vbeln = '0080012008' iv_posnr = 10 iv_matnr = 'P-109' iv_arktx = 'Pump, stainless steel'
                               iv_lfimg = 3 iv_picked = 3 iv_serail = 'Z001' iv_vgbel = '0010004714' iv_vgpos = 10
                     CHANGING  cs_sd    = cs_sd ).
    sd_dlv_item_add( EXPORTING iv_vbeln = '0080012008' iv_posnr = 20 iv_matnr = 'V-500' iv_arktx = 'Valve, DN 50'
                               iv_lfimg = 15 iv_picked = 10 iv_vgbel = '0010004714' iv_vgpos = 20
                     CHANGING  cs_sd    = cs_sd ).
    sd_hu_add( EXPORTING iv_vbeln = '0080012008' iv_exidv = '00112345678000000217' iv_vhilm = 'PK-BOX-M'
               CHANGING  cs_sd    = cs_sd ).
    sd_hu_item_add( EXPORTING iv_exidv = '00112345678000000217' iv_posnr = 10 iv_vemng = 2
                    CHANGING  cs_sd    = cs_sd ).
    sd_hu_add( EXPORTING iv_vbeln = '0080012008' iv_exidv = '00112345678000000224' iv_vhilm = 'PK-BOX-M'
               CHANGING  cs_sd    = cs_sd ).
    sd_hu_item_add( EXPORTING iv_exidv = '00112345678000000224' iv_posnr = 20 iv_vemng = 10
                    CHANGING  cs_sd    = cs_sd ).
    INSERT VALUE #( vbeln = '0080012008' posnr = 10 matnr = 'P-109' sernr = 'SN-24-1001' ) INTO TABLE cs_sd-t_serial.
    INSERT VALUE #( vbeln = '0080012008' posnr = 10 matnr = 'P-109' sernr = 'SN-24-1002' ) INTO TABLE cs_sd-t_serial.

    " the master records of the serial numbers - assigned ones and some still in stock
    DATA(lv_today) = zabaputil_cl_util_util_context=>time_get_utc_now( )-date.
    DATA(lt_sernr) = VALUE string_table( ( `P-109 SN-24-1001` ) ( `P-109 SN-24-1002` ) ( `P-109 SN-24-1003` )
                                         ( `P-109 SN-24-1004` ) ( `P-109 SN-24-1005` ) ( `S-400 SN-S4-0001` )
                                         ( `S-400 SN-S4-0002` ) ( `S-400 SN-S4-0003` ) ( `S-400 SN-S4-0004` ) ).
    LOOP AT lt_sernr INTO DATA(lv_sernr).
      cs_sd-last_equnr = cs_sd-last_equnr + 1.
      SPLIT lv_sernr AT ` ` INTO DATA(lv_matnr) DATA(lv_serial).
      INSERT VALUE #( equnr = cs_sd-last_equnr matnr = lv_matnr sernr = lv_serial eqtyp = 'S' werk = '1000'
                      lager = '0001' erdat = lv_today - 30 ernam = 'USER99' ) INTO TABLE cs_sd-t_equi.
    ENDLOOP.

  ENDMETHOD.

  METHOD sd_initial_parcels.

    " packed into two cartons
    sd_dlv_add( EXPORTING iv_vbeln = '0080013001' iv_lfart = 'LO' iv_kunag = '0000300010' iv_kunnr = '0000300010'
                          iv_days = 0
                CHANGING  cs_sd    = cs_sd ).
    sd_dlv_item_add( EXPORTING iv_vbeln = '0080013001' iv_posnr = 10 iv_matnr = 'V-500' iv_arktx = 'Valve, DN 50'
                               iv_lfimg = 2 iv_picked = 2
                     CHANGING  cs_sd    = cs_sd ).
    sd_dlv_item_add( EXPORTING iv_vbeln = '0080013001' iv_posnr = 20 iv_matnr = 'P-200' iv_arktx = 'Hex bolt M8 x 40'
                               iv_lfimg = 50 iv_picked = 50
                     CHANGING  cs_sd    = cs_sd ).
    sd_hu_add( EXPORTING iv_vbeln = '0080013001' iv_exidv = '00112345678000000210' iv_vhilm = 'PK-BOX-M'
               CHANGING  cs_sd    = cs_sd ).
    sd_hu_item_add( EXPORTING iv_exidv = '00112345678000000210' iv_posnr = 10 iv_vemng = 2
                    CHANGING  cs_sd    = cs_sd ).
    sd_hu_add( EXPORTING iv_vbeln = '0080013001' iv_exidv = '00112345678000000227' iv_vhilm = 'PK-BOX-S'
               CHANGING  cs_sd    = cs_sd ).
    sd_hu_item_add( EXPORTING iv_exidv = '00112345678000000227' iv_posnr = 20 iv_vemng = 50
                    CHANGING  cs_sd    = cs_sd ).

    " not packed: one parcel of the weight of the delivery, to the goods receipt of the customer
    sd_dlv_add( EXPORTING iv_vbeln = '0080013002' iv_lfart = 'LO' iv_kunag = '0000300030' iv_kunnr = '0000300030'
                          iv_days = 0 iv_btgew = '6.8' iv_ntgew = '6.8'
                CHANGING  cs_sd    = cs_sd ).
    sd_dlv_item_add( EXPORTING iv_vbeln = '0080013002' iv_posnr = 10 iv_matnr = 'P-300' iv_arktx = 'Hydraulic oil 5 l'
                               iv_lfimg = 1 iv_picked = 1
                     CHANGING  cs_sd    = cs_sd ).
    sd_dlv_item_add( EXPORTING iv_vbeln = '0080013002' iv_posnr = 20 iv_matnr = 'P-200' iv_arktx = 'Hex bolt M8 x 40'
                               iv_lfimg = 44 iv_picked = 44
                     CHANGING  cs_sd    = cs_sd ).
    LOOP AT cs_sd-t_vbpa ASSIGNING FIELD-SYMBOL(<ls_vbpa>) WHERE vbeln = '0080013002' AND parvw = 'WE'.
      <ls_vbpa>-adrnr = '0000022031'.
    ENDLOOP.

    " abroad
    sd_dlv_add( EXPORTING iv_vbeln = '0080013003' iv_lfart = 'LO' iv_kunag = '0000300040' iv_kunnr = '0000300040'
                          iv_days = 1
                CHANGING  cs_sd    = cs_sd ).
    sd_dlv_item_add( EXPORTING iv_vbeln = '0080013003' iv_posnr = 10 iv_matnr = 'V-500' iv_arktx = 'Valve, DN 50'
                               iv_lfimg = 4 iv_picked = 4
                     CHANGING  cs_sd    = cs_sd ).
    sd_hu_add( EXPORTING iv_vbeln = '0080013003' iv_exidv = '00112345678000000234' iv_vhilm = 'PK-BOX-M'
               CHANGING  cs_sd    = cs_sd ).
    sd_hu_item_add( EXPORTING iv_exidv = '00112345678000000234' iv_posnr = 10 iv_vemng = 4
                    CHANGING  cs_sd    = cs_sd ).

    " to a building site without a street, from the other shipping point
    sd_dlv_add( EXPORTING iv_vbeln = '0080013004' iv_lfart = 'LO' iv_vstel = '2000' iv_kunag = '0000300020'
                          iv_kunnr = '0000300021' iv_days = 1
                CHANGING  cs_sd    = cs_sd ).
    sd_dlv_item_add( EXPORTING iv_vbeln = '0080013004' iv_posnr = 10 iv_matnr = 'P-300' iv_arktx = 'Hydraulic oil 5 l'
                               iv_lfimg = 2 iv_picked = 2
                     CHANGING  cs_sd    = cs_sd ).
    sd_hu_add( EXPORTING iv_vbeln = '0080013004' iv_exidv = '00112345678000000241' iv_vhilm = 'PK-BOX-M'
               CHANGING  cs_sd    = cs_sd ).
    sd_hu_item_add( EXPORTING iv_exidv = '00112345678000000241' iv_posnr = 10 iv_vemng = 2
                    CHANGING  cs_sd    = cs_sd ).

    " a postal code the parcel service refuses, a parcel weighed in gram
    sd_dlv_add( EXPORTING iv_vbeln = '0080013005' iv_lfart = 'LO' iv_kunag = '0000300050' iv_kunnr = '0000300050'
                          iv_days = 2
                CHANGING  cs_sd    = cs_sd ).
    sd_dlv_item_add( EXPORTING iv_vbeln = '0080013005' iv_posnr = 10 iv_matnr = 'P-200' iv_arktx = 'Hex bolt M8 x 40'
                               iv_lfimg = 40 iv_picked = 40
                     CHANGING  cs_sd    = cs_sd ).
    sd_hu_add( EXPORTING iv_vbeln = '0080013005' iv_exidv = '00112345678000000258' iv_vhilm = 'PK-BOX-S' iv_gewei = 'G'
               CHANGING  cs_sd    = cs_sd ).
    sd_hu_item_add( EXPORTING iv_exidv = '00112345678000000258' iv_posnr = 10 iv_vemng = 40
                    CHANGING  cs_sd    = cs_sd ).

    " shipped already: its goods issue posted, the tracking number in the bill of lading
    sd_dlv_add( EXPORTING iv_vbeln = '0080013006' iv_lfart = 'LO' iv_kunag = '0000300010' iv_kunnr = '0000300010'
                          iv_days = -6 iv_wbstk = 'C' iv_bolnr = '00340434800130060001'
                CHANGING  cs_sd    = cs_sd ).
    sd_dlv_item_add( EXPORTING iv_vbeln = '0080013006' iv_posnr = 10 iv_matnr = 'P-300' iv_arktx = 'Hydraulic oil 5 l'
                               iv_lfimg = 1 iv_picked = 1
                     CHANGING  cs_sd    = cs_sd ).
    sd_flow_add( EXPORTING iv_vbelv = '0080013006' iv_vbeln = '4900031580' iv_vbtyp_n = 'R' iv_days = -6
                 CHANGING  cs_sd    = cs_sd ).
    sd_hu_add( EXPORTING iv_vbeln = '0080013006' iv_exidv = '00112345678000000265' iv_vhilm = 'PK-BOX-M'
               CHANGING  cs_sd    = cs_sd ).
    sd_hu_item_add( EXPORTING iv_exidv = '00112345678000000265' iv_posnr = 10 iv_vemng = 1
                    CHANGING  cs_sd    = cs_sd ).

    " one parcel too heavy for a parcel service, from the other shipping point
    sd_dlv_add( EXPORTING iv_vbeln = '0080013007' iv_lfart = 'LO' iv_vstel = '2000' iv_kunag = '0000300030'
                          iv_kunnr = '0000300030' iv_days = 2
                CHANGING  cs_sd    = cs_sd ).
    sd_dlv_item_add( EXPORTING iv_vbeln = '0080013007' iv_posnr = 10 iv_matnr = 'P-100' iv_arktx = 'Pump, cast iron'
                               iv_lfimg = 1 iv_picked = 1
                     CHANGING  cs_sd    = cs_sd ).
    sd_dlv_item_add( EXPORTING iv_vbeln = '0080013007' iv_posnr = 20 iv_matnr = 'V-500' iv_arktx = 'Valve, DN 50'
                               iv_lfimg = 1 iv_picked = 1
                     CHANGING  cs_sd    = cs_sd ).
    sd_dlv_item_add( EXPORTING iv_vbeln = '0080013007' iv_posnr = 30 iv_matnr = 'P-200' iv_arktx = 'Hex bolt M8 x 40'
                               iv_lfimg = 50 iv_picked = 50
                     CHANGING  cs_sd    = cs_sd ).
    sd_hu_add( EXPORTING iv_vbeln = '0080013007' iv_exidv = '00112345678000000272' iv_vhilm = 'PK-BOX-M'
               CHANGING  cs_sd    = cs_sd ).
    sd_hu_item_add( EXPORTING iv_exidv = '00112345678000000272' iv_posnr = 10 iv_vemng = 1
                    CHANGING  cs_sd    = cs_sd ).
    sd_hu_item_add( EXPORTING iv_exidv = '00112345678000000272' iv_posnr = 20 iv_vemng = 1
                    CHANGING  cs_sd    = cs_sd ).
    sd_hu_add( EXPORTING iv_vbeln = '0080013007' iv_exidv = '00112345678000000289' iv_vhilm = 'PK-BOX-S'
               CHANGING  cs_sd    = cs_sd ).
    sd_hu_item_add( EXPORTING iv_exidv = '00112345678000000289' iv_posnr = 30 iv_vemng = 50
                    CHANGING  cs_sd    = cs_sd ).

  ENDMETHOD.

  METHOD sd_initial_shipments.

    DATA(lv_today) = zabaputil_cl_util_util_context=>time_get_utc_now( )-date.

    cs_sd-last_tknum = 1130.

    " done and on its way, a week ago
    sd_ship_add( EXPORTING iv_tknum = '0000001120' iv_tdlnr = '0000500100' iv_days = -8 iv_status = 6
                           iv_signi = 'KS-AB 1234' it_vbeln = VALUE #( ( `0080012001` ) )
                 CHANGING  cs_sd    = cs_sd ).
    sd_ship_add( EXPORTING iv_tknum = '0000001121' iv_tdlnr = '0000500100' iv_days = -6 iv_status = 7
                           iv_signi = 'KS-CD 5678' it_vbeln = VALUE #( ( `0080012002` ) )
                 CHANGING  cs_sd    = cs_sd ).
    " today: the truck has checked in, the loading has not started - one delivery still picks
    sd_ship_add( EXPORTING iv_tknum = '0000001122' iv_tdlnr = '0000500100' iv_days = 0 iv_status = 2
                           iv_signi = 'KS-EF 9012' it_vbeln = VALUE #( ( `0080012007` ) ( `0080012008` ) )
                 CHANGING  cs_sd    = cs_sd ).
    " tomorrow: only planned, without a delivery and without a forwarding agent
    sd_ship_add( EXPORTING iv_tknum = '0000001123' iv_tdlnr = '' iv_days = 1 iv_status = 1
                           it_vbeln = VALUE #( )
                 CHANGING  cs_sd    = cs_sd ).

    cs_sd-t_tvtkt = VALUE #( spras = 'E' ( shtyp = '0001' bezei = 'Single transport' )
                                         ( shtyp = '0002' bezei = 'Collective transport' ) ).
    cs_sd-t_ttdst = VALUE #( spras = 'E' ( tplst = '1000' bezei = 'Shipping Kassel' )
                                         ( tplst = '1100' bezei = 'Shipping Hamburg' ) ).
    cs_sd-t_t173t = VALUE #( spras = 'E' ( vsart = '01' bezei = 'Truck' )
                                         ( vsart = '02' bezei = 'Mail/parcel' ) ).
    cs_sd-t_tvsakt = VALUE #( spras = 'E' ( sdabw = '0001' bezei = 'Crane for unloading' ) ).

    " the loading list of every shipment, the delivery note of every delivery in one
    LOOP AT cs_sd-t_vttk INTO DATA(ls_vttk).
      INSERT VALUE #( kappl = 'V7' objky = ls_vttk-tknum kschl = 'ALTR' spras = 'E' parvw = 'SP' parnr = ls_vttk-tdlnr
                      erdat = ls_vttk-erdat eruhr = '080000' nacha = '1' anzal = 1 vsztp = '3' ldest = 'PR01'
                      usnam = 'USER99' vstat = COND #( WHEN ls_vttk-stabf = abap_true THEN '1' ELSE '0' )
                      datvr = COND #( WHEN ls_vttk-stabf = abap_true THEN ls_vttk-dtabf )
                      uhrvr = COND #( WHEN ls_vttk-stabf = abap_true THEN ls_vttk-uzabf ) ) INTO TABLE cs_sd-t_nast.
    ENDLOOP.
    LOOP AT cs_sd-t_vttp INTO DATA(ls_vttp).
      READ TABLE cs_sd-t_likp INTO DATA(ls_likp) WITH KEY vbeln = ls_vttp-vbeln.
      INSERT VALUE #( kappl = 'V2' objky = ls_vttp-vbeln kschl = 'LD00' spras = 'E' parvw = 'WE' parnr = ls_likp-kunnr
                      erdat = ls_likp-erdat eruhr = '090000' nacha = '1' anzal = 1 vsztp = '3' ldest = 'PR01'
                      usnam = 'USER99' vstat = COND #( WHEN ls_likp-wbstk = 'C' THEN '1' ELSE '0' )
                      datvr = COND #( WHEN ls_likp-wbstk = 'C' THEN ls_likp-wadat_ist ) ) INTO TABLE cs_sd-t_nast.
    ENDLOOP.
    " the copy of a delivery note that could not be printed: no output device
    INSERT VALUE #( kappl = 'V2' objky = '0080012008' kschl = 'LD00' spras = 'E' parvw = 'WE' parnr = '0000300030'
                    erdat = lv_today eruhr = '070000' nacha = '1' anzal = 1 vsztp = '4' manue = abap_true
                    usnam = 'USER99' vstat = '2' ) INTO TABLE cs_sd-t_nast.

    cs_sd-t_tsp03 = VALUE #( ( padest = 'LOCL' patype = 'SWIN' pastandort = 'Frontend' pamsg = 'Printer at workstation' )
                             ( padest = 'PR01' patype = 'POST2' pamserver = 'spool01' pastandort = 'Shipping, ramp 1'
                               pamsg = 'Shipping papers' )
                             ( padest = 'PR02' patype = 'POST2' pamserver = 'spool01' pastandort = 'Shipping, office' )
                             ( padest = 'PR09' patype = 'POST2' pamserver = 'spool01' pastandort = 'Warehouse, old'
                               padisabled = abap_true ) ).
    cs_sd-t_tsp03l = VALUE #( ( padest = 'LOCL' lname = 'LOCL' )
                              ( padest = 'PR01' lname = 'SHIPPING_RAMP1' )
                              ( padest = 'PR02' lname = 'SHIPPING_OFFICE' )
                              ( padest = 'PR09' lname = 'WAREHOUSE_OLD' ) ).

  ENDMETHOD.

  METHOD sd_bill_add.

    DATA ls_vbrp TYPE zabaputil_if_bus_sd_bill=>ty_s_vbrp.

    DATA(lv_vbeln) = plain( iv_vbeln_vl ).
    LOOP AT cs_sd-t_likp INTO DATA(ls_likp).
      IF plain( ls_likp-vbeln ) = lv_vbeln.
        EXIT.
      ENDIF.
    ENDLOOP.
    IF sy-subrc <> 0.
      RETURN.
    ENDIF.

    result-vbeln = iv_vbeln.
    result-fkart = iv_fkart.
    result-fktyp = 'L'.
    result-vbtyp = 'M'.
    result-waerk = 'EUR'.
    result-vkorg = ls_likp-vkorg.
    result-vtweg = '10'.
    result-spart = '00'.
    result-fkdat = iv_fkdat.
    result-bukrs = '1000'.
    result-kunag = ls_likp-kunag.
    result-kunrg = ls_likp-kunag.
    result-land1 = 'DE'.
    result-zterm = '0002'.
    result-xblnr = iv_vbeln.
    result-rfbsk = 'C'.
    result-ernam = 'USER99'.
    result-erdat = iv_fkdat.
    result-erzet = '120000'.

    LOOP AT cs_sd-t_lips INTO DATA(ls_lips) WHERE vbeln = ls_likp-vbeln AND lfimg > 0.
      CLEAR ls_vbrp.
      ls_vbrp-vbeln = iv_vbeln.
      ls_vbrp-posnr = ls_lips-posnr.
      ls_vbrp-fkimg = ls_lips-lfimg.
      ls_vbrp-vrkme = ls_lips-vrkme.
      ls_vbrp-meins = ls_lips-meins.
      ls_vbrp-fklmg = ls_lips-lgmng.
      ls_vbrp-vgbel = ls_lips-vbeln.
      ls_vbrp-vgpos = ls_lips-posnr.
      ls_vbrp-vgtyp = 'J'.
      ls_vbrp-aubel = ls_lips-vgbel.
      ls_vbrp-aupos = ls_lips-vgpos.
      ls_vbrp-matnr = ls_lips-matnr.
      ls_vbrp-arktx = ls_lips-arktx.
      ls_vbrp-charg = ls_lips-charg.
      ls_vbrp-werks = ls_lips-werks.
      ls_vbrp-prsdt = iv_fkdat.
      ls_vbrp-ernam = result-ernam.
      ls_vbrp-erdat = iv_fkdat.
      LOOP AT cs_sd-t_vbap INTO DATA(ls_vbap) WHERE vbeln = ls_lips-vgbel AND posnr = ls_lips-vgpos.
        IF ls_vbap-kwmeng > 0.
          ls_vbrp-netwr = round( val = ls_vbap-netwr * ls_lips-lfimg / ls_vbap-kwmeng
                                 dec = 2 ).
        ENDIF.
        IF ls_vbap-waerk IS NOT INITIAL.
          result-waerk = ls_vbap-waerk.
        ENDIF.
      ENDLOOP.
      ls_vbrp-mwsbp = round( val = ls_vbrp-netwr * 19 / 100
                             dec = 2 ).
      result-netwr = result-netwr + ls_vbrp-netwr.
      result-mwsbk = result-mwsbk + ls_vbrp-mwsbp.
      INSERT ls_vbrp INTO TABLE cs_sd-t_vbrp.
    ENDLOOP.
    INSERT result INTO TABLE cs_sd-t_vbrk.

  ENDMETHOD.

  METHOD sd_ship_add.

    DATA ls_vttk TYPE zabaputil_if_bus_sd_ship=>ty_s_vttk.
    DATA lv_tpnum TYPE n LENGTH 4.

    DATA(lv_today) = zabaputil_cl_util_util_context=>time_get_utc_now( )-date.

    ls_vttk-tknum = iv_tknum.
    ls_vttk-vbtyp = '8'.
    ls_vttk-shtyp = '0001'.
    ls_vttk-tplst = '1000'.
    ls_vttk-vsart = '01'.
    ls_vttk-route = 'R00001'.
    ls_vttk-tdlnr = iv_tdlnr.
    ls_vttk-signi = iv_signi.
    ls_vttk-ernam = 'USER99'.
    ls_vttk-erdat = lv_today + iv_days - 1.
    ls_vttk-erzet = '160000'.
    " the plan: check-in at 7, loading from 8 to 10, completion at 10:30, on the road at 11
    ls_vttk-dpreg = lv_today + iv_days.
    ls_vttk-upreg = '070000'.
    ls_vttk-dplbg = lv_today + iv_days.
    ls_vttk-uplbg = '080000'.
    ls_vttk-dplen = lv_today + iv_days.
    ls_vttk-uplen = '100000'.
    ls_vttk-dpabf = lv_today + iv_days.
    ls_vttk-upabf = '103000'.
    ls_vttk-dptbg = lv_today + iv_days.
    ls_vttk-uptbg = '110000'.
    ls_vttk-dpten = lv_today + iv_days + 1.
    ls_vttk-upten = '090000'.
    IF iv_status >= 1.
      ls_vttk-stdis = abap_true.
      ls_vttk-dtdis = ls_vttk-erdat.
      ls_vttk-uzdis = '170000'.
    ENDIF.
    IF iv_status >= 2.
      ls_vttk-streg = abap_true.
      ls_vttk-dareg = ls_vttk-dpreg.
      ls_vttk-uareg = '071500'.
    ENDIF.
    IF iv_status >= 3.
      ls_vttk-stlbg = abap_true.
      ls_vttk-dalbg = ls_vttk-dplbg.
      ls_vttk-ualbg = '081000'.
    ENDIF.
    IF iv_status >= 4.
      ls_vttk-stlad = abap_true.
      ls_vttk-dalen = ls_vttk-dplen.
      ls_vttk-ualen = '095000'.
    ENDIF.
    IF iv_status >= 5.
      ls_vttk-stabf = abap_true.
      ls_vttk-dtabf = ls_vttk-dpabf.
      ls_vttk-uzabf = '102000'.
    ENDIF.
    IF iv_status >= 6.
      ls_vttk-sttbg = abap_true.
      ls_vttk-datbg = ls_vttk-dptbg.
      ls_vttk-uatbg = '110500'.
    ENDIF.
    IF iv_status >= 7.
      ls_vttk-stten = abap_true.
      ls_vttk-daten = ls_vttk-dpten.
      ls_vttk-uaten = '084500'.
    ENDIF.
    ls_vttk-sttrg = |{ iv_status }|.
    INSERT ls_vttk INTO TABLE cs_sd-t_vttk.

    " the stage ends at the ship-to party of the first delivery
    READ TABLE it_vbeln INTO DATA(lv_first) INDEX 1.
    READ TABLE cs_sd-t_likp INTO DATA(ls_likp) WITH KEY vbeln = lv_first.
    INSERT VALUE #( tknum = iv_tknum tsnum = 1 tsrfo = 1 tstyp = '1' vsart = '01' tdlnr = iv_tdlnr vstel = '1000'
                    kunnz = ls_likp-kunnr dptbg = ls_vttk-dptbg uptbg = ls_vttk-uptbg dpten = ls_vttk-dpten upten = ls_vttk-upten
                    datbg = ls_vttk-datbg uatbg = ls_vttk-uatbg daten = ls_vttk-daten uaten = ls_vttk-uaten
                    ernam = ls_vttk-ernam erdat = ls_vttk-erdat erzet = ls_vttk-erzet ) INTO TABLE cs_sd-t_vtts.

    LOOP AT it_vbeln INTO DATA(lv_vbeln).
      lv_tpnum = lv_tpnum + 1.
      INSERT VALUE #( tknum = iv_tknum tpnum = lv_tpnum vbeln = lv_vbeln tprfo = lv_tpnum
                      ernam = ls_vttk-ernam erdat = ls_vttk-erdat erzet = ls_vttk-erzet ) INTO TABLE cs_sd-t_vttp.
      INSERT VALUE #( tknum = iv_tknum tsnum = 1 tpnum = lv_tpnum
                      ernam = ls_vttk-ernam erdat = ls_vttk-erdat erzet = ls_vttk-erzet ) INTO TABLE cs_sd-t_vtsp.
      " the flow from the delivery to its shipment - unless the deliveries already have one
      READ TABLE cs_sd-t_vbfa TRANSPORTING NO FIELDS WITH KEY vbelv = lv_vbeln vbeln = iv_tknum vbtyp_n = '8'.
      IF sy-subrc <> 0.
        sd_flow_add( EXPORTING iv_vbelv = lv_vbeln iv_vbeln = iv_tknum iv_vbtyp_n = '8' iv_days = iv_days - 1
                     CHANGING  cs_sd    = cs_sd ).
      ENDIF.
    ENDLOOP.

  ENDMETHOD.

  METHOD sd_dlv_add.

    DATA ls_likp TYPE zabaputil_if_bus_sd_dlv=>ty_s_likp.

    DATA(lv_today) = zabaputil_cl_util_util_context=>time_get_utc_now( )-date.

    ls_likp-vbeln = iv_vbeln.
    ls_likp-lfart = iv_lfart.
    ls_likp-vstel = iv_vstel.
    ls_likp-vkorg = '1000'.
    ls_likp-werks = '1000'.
    ls_likp-vbtyp = 'J'.
    ls_likp-kunag = iv_kunag.
    ls_likp-kunnr = iv_kunnr.
    ls_likp-wadat = lv_today + iv_days.
    ls_likp-lfdat = ls_likp-wadat + 1.
    ls_likp-erdat = ls_likp-wadat - 2.
    ls_likp-ernam = 'USER99'.
    ls_likp-btgew = iv_btgew.
    ls_likp-ntgew = iv_ntgew.
    ls_likp-gewei = 'KG'.
    ls_likp-bolnr = iv_bolnr.
    ls_likp-wbstk = iv_wbstk.
    IF iv_wbstk = 'C'.
      ls_likp-wadat_ist = ls_likp-wadat.
    ENDIF.
    INSERT ls_likp INTO TABLE cs_sd-t_likp.

    INSERT VALUE #( vbeln = iv_vbeln parvw = 'AG' kunnr = iv_kunag ) INTO TABLE cs_sd-t_vbpa.
    INSERT VALUE #( vbeln = iv_vbeln parvw = 'WE' kunnr = iv_kunnr ) INTO TABLE cs_sd-t_vbpa.

  ENDMETHOD.

  METHOD sd_dlv_item_add.

    DATA ls_lips TYPE zabaputil_if_bus_sd_dlv=>ty_s_lips.

    READ TABLE cs_sd-t_likp INTO DATA(ls_likp) WITH KEY vbeln = iv_vbeln.
    ls_lips-vbeln  = iv_vbeln.
    ls_lips-posnr  = iv_posnr.
    ls_lips-pstyv  = COND #( WHEN iv_vgbel IS INITIAL THEN 'DLN' ELSE 'TAN' ).
    ls_lips-matnr  = iv_matnr.
    ls_lips-arktx  = iv_arktx.
    ls_lips-werks  = '1000'.
    ls_lips-lgort  = iv_lgort.
    ls_lips-charg  = iv_charg.
    ls_lips-lfimg  = iv_lfimg.
    ls_lips-lgmng  = iv_lfimg.
    ls_lips-vrkme  = iv_vrkme.
    ls_lips-meins  = iv_vrkme.
    ls_lips-umvkz  = 1.
    ls_lips-umvkn  = 1.
    ls_lips-serail = iv_serail.
    ls_lips-vgbel  = iv_vgbel.
    ls_lips-vgpos  = iv_vgpos.
    ls_lips-erdat  = ls_likp-erdat.
    ls_lips-gewei  = 'KG'.
    LOOP AT cs_sd-t_marm INTO DATA(ls_marm) WHERE matnr = iv_matnr AND meinh = iv_vrkme.
      ls_lips-brgew = iv_lfimg * ls_marm-brgew.
      ls_lips-ntgew = ls_lips-brgew.
    ENDLOOP.
    INSERT ls_lips INTO TABLE cs_sd-t_lips.

    " the order item it delivers
    IF iv_vgbel IS NOT INITIAL.
      INSERT VALUE #( vbelv = iv_vgbel posnv = iv_vgpos vbeln = iv_vbeln posnn = iv_posnr vbtyp_n = 'J' vbtyp_v = 'C'
                      rfmng = iv_lfimg meins = iv_vrkme matnr = iv_matnr erdat = ls_likp-erdat ) INTO TABLE cs_sd-t_vbfa.
    ENDIF.
    " its picking, which keeps the number of the delivery
    IF iv_picked > 0.
      INSERT VALUE #( vbelv = iv_vbeln posnv = iv_posnr vbeln = iv_vbeln posnn = iv_posnr vbtyp_n = 'Q' vbtyp_v = 'J'
                      rfmng = iv_picked meins = iv_vrkme matnr = iv_matnr erdat = ls_likp-erdat ) INTO TABLE cs_sd-t_vbfa.
    ENDIF.

  ENDMETHOD.

  METHOD sd_flow_add.

    DATA(lv_today) = zabaputil_cl_util_util_context=>time_get_utc_now( )-date.

    " a row per item of the delivery, as the system keeps it
    LOOP AT cs_sd-t_lips INTO DATA(ls_lips) WHERE vbeln = iv_vbelv.
      INSERT VALUE #( vbelv = iv_vbelv posnv = ls_lips-posnr vbeln = iv_vbeln posnn = ls_lips-posnr
                      vbtyp_n = iv_vbtyp_n vbtyp_v = 'J' rfmng = ls_lips-lgmng meins = ls_lips-meins
                      matnr = ls_lips-matnr erdat = lv_today + iv_days
                      bwart = COND #( WHEN iv_vbtyp_n = 'R' THEN '601' WHEN iv_vbtyp_n = 'h' THEN '602' )
                      mjahr = COND #( WHEN iv_vbtyp_n = 'R' OR iv_vbtyp_n = 'h' THEN lv_today(4) ) ) INTO TABLE cs_sd-t_vbfa.
    ENDLOOP.

  ENDMETHOD.

  METHOD sd_hu_add.

    DATA ls_vekp TYPE zabaputil_if_bus_sd_hu=>ty_s_vekp.

    DATA(lv_today) = zabaputil_cl_util_util_context=>time_get_utc_now( )-date.

    cs_sd-last_venum = cs_sd-last_venum + 1.
    ls_vekp-venum      = cs_sd-last_venum.
    ls_vekp-exidv      = iv_exidv.
    ls_vekp-vhilm      = iv_vhilm.
    ls_vekp-vstel      = '1000'.
    ls_vekp-werks      = '1000'.
    ls_vekp-lgort      = '0001'.
    ls_vekp-vpobj      = '01'.
    ls_vekp-vpobjkey   = iv_vbeln.
    ls_vekp-gewei      = iv_gewei.
    ls_vekp-gewei_tare = 'KG'.
    ls_vekp-ernam      = 'USER99'.
    ls_vekp-erdat      = lv_today - 1.
    LOOP AT cs_sd-t_marm INTO DATA(ls_marm) WHERE matnr = iv_vhilm.
      ls_vekp-tarag = ls_marm-brgew.
      EXIT.
    ENDLOOP.
    INSERT ls_vekp INTO TABLE cs_sd-t_vekp.

  ENDMETHOD.

  METHOD sd_hu_item_add.

    DATA ls_vepo TYPE zabaputil_if_bus_sd_hu=>ty_s_vepo.

    READ TABLE cs_sd-t_vekp INTO DATA(ls_vekp) WITH KEY exidv = iv_exidv.
    LOOP AT cs_sd-t_lips INTO DATA(ls_lips) WHERE vbeln = ls_vekp-vpobjkey AND posnr = iv_posnr.
      EXIT.
    ENDLOOP.
    LOOP AT cs_sd-t_vepo TRANSPORTING NO FIELDS WHERE venum = ls_vekp-venum.
      ls_vepo-vepos = ls_vepo-vepos + 1.
    ENDLOOP.
    ls_vepo-venum = ls_vekp-venum.
    ls_vepo-vepos = ls_vepo-vepos + 1.
    ls_vepo-velin = '1'.
    ls_vepo-vbeln = ls_lips-vbeln.
    ls_vepo-posnr = ls_lips-posnr.
    ls_vepo-matnr = ls_lips-matnr.
    ls_vepo-charg = ls_lips-charg.
    ls_vepo-werks = ls_lips-werks.
    ls_vepo-lgort = ls_lips-lgort.
    ls_vepo-vemng = iv_vemng.
    ls_vepo-vemeh = ls_lips-vrkme.
    INSERT ls_vepo INTO TABLE cs_sd-t_vepo.

  ENDMETHOD.

  METHOD pm_get.

    IF mv_pm_loaded = abap_false.
      TRY.
          zabaputil_cl_util_util_db=>load_by_handle(
            EXPORTING uname   = zabaputil_cl_util_util_context=>context_get_user_tech( )
                      handle  = c_handle
                      handle2 = `PM`
            IMPORTING result  = ms_pm ).
        CATCH cx_root.
          " nothing stored, or no table: the initial data
          ms_pm = pm_initial( ).
      ENDTRY.
      mv_pm_loaded = abap_true.
    ENDIF.
    result = ms_pm.

  ENDMETHOD.

  METHOD pm_set.

    ms_pm = is_pm.
    mv_pm_loaded = abap_true.
    IF iv_commit = abap_true.
      TRY.
          zabaputil_cl_util_util_db=>save( uname   = zabaputil_cl_util_util_context=>context_get_user_tech( )
                                           handle  = c_handle
                                           handle2 = `PM`
                                           data    = ms_pm ).
        CATCH cx_root.
          " no table: the data stay in memory
          RETURN.
      ENDTRY.
    ENDIF.

  ENDMETHOD.

  METHOD pm_initial.

    " the functional locations of plant 1000: the plant, three systems, four units
    result-t_iflot = VALUE #( fltyp = 'M' iwerk = '1000' ingrp = '100' erdat = '20200115' ernam = 'PLANNER' rbnr = 'PM-PLANT'
      ( tplnr = '1000'        tplkz = 'PM' objnr = 'IF1000' )
      ( tplnr = '1000-CW'     tplkz = 'PM' objnr = 'IF1000-CW'     tplma = '1000' )
      ( tplnr = '1000-CW-PU1' tplkz = 'PM' objnr = 'IF1000-CW-PU1' tplma = '1000-CW' iequi = 'X' )
      ( tplnr = '1000-CW-PU2' tplkz = 'PM' objnr = 'IF1000-CW-PU2' tplma = '1000-CW' iequi = 'X' )
      ( tplnr = '1000-CA'     tplkz = 'PM' objnr = 'IF1000-CA'     tplma = '1000' )
      ( tplnr = '1000-CA-CP'  tplkz = 'PM' objnr = 'IF1000-CA-CP'  tplma = '1000-CA' iequi = 'X' )
      ( tplnr = '1000-CV'     tplkz = 'PM' objnr = 'IF1000-CV'     tplma = '1000' )
      ( tplnr = '1000-CV-B1'  tplkz = 'PM' objnr = 'IF1000-CV-B1'  tplma = '1000-CV' iequi = 'X' ) ).

    " eight equipments: two pumps with their motors, a compressor and its dryer,
    " a belt conveyor and its geared motor
    result-t_equi = VALUE #( eqtyp = 'M' erdat = '20200115' ernam = 'PLANNER' werk = '1000' waers = 'EUR'
      ( equnr = '000000000010000101' eqart = 'PUMP'    herst = 'Supplier 013'  typbz = 'KP 100-250' baujj = '2016' baumm = '04'
        serge = 'KP16-04417' objnr = 'IE000000000010000101' ansdt = '20160520' answt = '18400' brgew = '210' gewei = 'KG' )
      ( equnr = '000000000010000102' eqart = 'MOTOR'    herst = 'Supplier 016'    typbz = 'DM 132-4' baujj = '2016' baumm = '03'
        serge = 'DM16-1182' objnr = 'IE000000000010000102' ansdt = '20160520' answt = '2900' brgew = '48' gewei = 'KG' )
      ( equnr = '000000000010000103' eqart = 'PUMP'    herst = 'Supplier 013'  typbz = 'KP 100-250' baujj = '2019' baumm = '09'
        serge = 'KP19-09102' objnr = 'IE000000000010000103' ansdt = '20191015' answt = '19800' brgew = '210' gewei = 'KG' )
      ( equnr = '000000000010000104' eqart = 'MOTOR'    herst = 'Supplier 016'    typbz = 'DM 132-4' baujj = '2019' baumm = '08'
        serge = 'DM19-2245' objnr = 'IE000000000010000104' ansdt = '20191015' answt = '3100' brgew = '48' gewei = 'KG' )
      ( equnr = '000000000010000105' eqart = 'COMPR'    herst = 'Supplier 014' typbz = 'SK 45' baujj = '2018' baumm = '02'
        serge = 'SK45-0318' objnr = 'IE000000000010000105' ansdt = '20180410' answt = '42500' brgew = '1150' gewei = 'KG' )
      ( equnr = '000000000010000106' eqart = 'DRYER' herst = 'Supplier 014' typbz = 'KT 60' baujj = '2018' baumm = '02'
        serge = 'KT60-0291' objnr = 'IE000000000010000106' ansdt = '20180410' answt = '6800' brgew = '160' gewei = 'KG' )
      ( equnr = '000000000010000107' eqart = 'CONVEYOR'  herst = 'Supplier 015' typbz = 'GF 800' baujj = '2021' baumm = '06'
        serge = 'GF21-0077' objnr = 'IE000000000010000107' ansdt = '20210701' answt = '64000' brgew = '2300' gewei = 'KG' )
      ( equnr = '000000000010000108' eqart = 'GEARBOX' herst = 'Supplier 016'    typbz = 'GM 90-3' baujj = '2021' baumm = '05'
        serge = 'GM21-0815' objnr = 'IE000000000010000108' ansdt = '20210701' answt = '4700' brgew = '95' gewei = 'KG' ) ).

    result-t_object = VALUE #(
      ( kind = 'F' key = '1000'        text = 'Plant 1000'                 arbpl = 'MECH' rbnr = 'PM-PLANT' )
      ( kind = 'F' key = '1000-CW'     text = 'Cooling water supply'      arbpl = 'MECH' rbnr = 'PM-PLANT' )
      ( kind = 'F' key = '1000-CW-PU1' text = 'Pump station 1'             arbpl = 'MECH' rbnr = 'PM-PLANT' )
      ( kind = 'F' key = '1000-CW-PU2' text = 'Pump station 2'             arbpl = 'MECH' rbnr = 'PM-PLANT' )
      ( kind = 'F' key = '1000-CA'     text = 'Compressed air supply'       arbpl = 'MECH' rbnr = 'PM-PLANT' )
      ( kind = 'F' key = '1000-CA-CP'  text = 'Compressor station'         arbpl = 'MECH' rbnr = 'PM-PLANT' )
      ( kind = 'F' key = '1000-CV'     text = 'Conveyor systems'             arbpl = 'MECH' rbnr = 'PM-PLANT' )
      ( kind = 'F' key = '1000-CV-B1'  text = 'Conveyor system hall 1'        arbpl = 'MECH' rbnr = 'PM-PLANT' )
      ( kind = 'E' key = '000000000010000101' text = 'Centrifugal pump P-101'         tplnr = '1000-CW-PU1' arbpl = 'MECH' abckz = 'A' rbnr = 'PM-PUMP' )
      ( kind = 'E' key = '000000000010000102' text = 'Electric motor M-101 5.5 kW'  tplnr = '1000-CW-PU1' arbpl = 'ELEC' abckz = 'B' rbnr = 'PM-MOTOR'
        hequi = '000000000010000101' )
      ( kind = 'E' key = '000000000010000103' text = 'Centrifugal pump P-102'         tplnr = '1000-CW-PU2' arbpl = 'MECH' abckz = 'A' rbnr = 'PM-PUMP' )
      ( kind = 'E' key = '000000000010000104' text = 'Electric motor M-102 5.5 kW'  tplnr = '1000-CW-PU2' arbpl = 'ELEC' abckz = 'B' rbnr = 'PM-MOTOR'
        hequi = '000000000010000103' )
      ( kind = 'E' key = '000000000010000105' text = 'Screw compressor K-201'  tplnr = '1000-CA-CP'  arbpl = 'MECH' abckz = 'A' rbnr = 'PM-COMPR' )
      ( kind = 'E' key = '000000000010000106' text = 'Refrigeration dryer T-201'        tplnr = '1000-CA-CP'  arbpl = 'INST'  abckz = 'C' rbnr = 'PM-COMPR' )
      ( kind = 'E' key = '000000000010000107' text = 'Belt conveyor F-301'         tplnr = '1000-CV-B1'  arbpl = 'MECH' abckz = 'B' rbnr = 'PM-CONV' )
      ( kind = 'E' key = '000000000010000108' text = 'Gear motor G-301'        tplnr = '1000-CV-B1'  arbpl = 'ELEC' abckz = 'B' rbnr = 'PM-MOTOR'
        hequi = '000000000010000107' ) ).

    result-last_equnr = 10000108.

    pm_initial_measure( CHANGING cs_pm = result ).
    pm_initial_notif( CHANGING cs_pm = result ).
    pm_initial_order( CHANGING cs_pm = result ).

  ENDMETHOD.

  METHOD pm_initial_measure.

    TYPES:
      BEGIN OF ty_s_reading,
        point  TYPE c LENGTH 12,
        "! the readings of 13 weeks, from 2026-09-01 on, separated by a blank
        values TYPE string,
      END OF ty_s_reading.
    DATA lt_reading TYPE STANDARD TABLE OF ty_s_reading WITH EMPTY KEY.
    DATA lv_value   TYPE p LENGTH 10 DECIMALS 2.
    DATA lv_last    TYPE p LENGTH 10 DECIMALS 2.

    " the limits of a point are its measurement range (MRMIN, MRMAX)
    cs_pm-t_impt = VALUE #( mptyp = 'M' erdat = '20200115' ernam = 'PLANNER'
      ( point = '000000000001' mpobj = 'IE000000000010000101' psort = 'VIBRATION-DE' pttxt = 'Vibration bearing drive end'
        mrngu = 'MMS' desir = '2.8' desiri = 'X' mrmin = 0 mrmini = 'X' mrmax = '7.1' mrmaxi = 'X' decim = 1 )
      ( point = '000000000002' mpobj = 'IE000000000010000101' psort = 'TEMP-BEARING' pttxt = 'Bearing temperature'
        mrngu = 'CEL' desir = 55 desiri = 'X' mrmin = 20 mrmini = 'X' mrmax = 80 mrmaxi = 'X' )
      ( point = '000000000003' mpobj = 'IE000000000010000103' psort = 'VIBRATION-DE' pttxt = 'Vibration bearing drive end'
        mrngu = 'MMS' desir = '2.8' desiri = 'X' mrmin = 0 mrmini = 'X' mrmax = '7.1' mrmaxi = 'X' decim = 1 )
      ( point = '000000000004' mpobj = 'IE000000000010000103' psort = 'TEMP-BEARING' pttxt = 'Bearing temperature'
        mrngu = 'CEL' desir = 55 desiri = 'X' mrmin = 20 mrmini = 'X' mrmax = 80 mrmaxi = 'X' )
      ( point = '000000000005' mpobj = 'IE000000000010000105' psort = 'FINAL-PRESSURE' pttxt = 'Final pressure'
        mrngu = 'BAR' desir = '7.5' desiri = 'X' mrmin = '6.5' mrmini = 'X' mrmax = '8.5' mrmaxi = 'X' decim = 1 )
      ( point = '000000000006' mpobj = 'IE000000000010000105' psort = 'OPERATING-HOURS' pttxt = 'Operating hours'
        mrngu = 'H' indct = 'X' )
      ( point = '000000000007' mpobj = 'IE000000000010000106' psort = 'DEW-POINT' pttxt = 'Pressure dew point'
        mrngu = 'CEL' desir = '3.5' desiri = 'X' mrmin = 2 mrmini = 'X' mrmax = 8 mrmaxi = 'X' decim = 1 )
      ( point = '000000000008' mpobj = 'IE000000000010000108' psort = 'POWER' pttxt = 'Motor current'
        mrngu = 'A' desir = '9.8' desiri = 'X' mrmin = 0 mrmini = 'X' mrmax = '12.5' mrmaxi = 'X' decim = 1 )
      ( point = '000000000009' mpobj = 'IE000000000010000101' psort = 'OPERATING-HOURS' pttxt = 'Operating hours'
        mrngu = 'H' indct = 'X' )
      ( point = '000000000010' mpobj = 'IE000000000010000103' psort = 'OPERATING-HOURS' pttxt = 'Operating hours'
        mrngu = 'H' indct = 'X' )
      ( point = '000000000011' mpobj = 'IE000000000010000107' psort = 'RUN-DISTANCE' pttxt = 'Belt running distance'
        mrngu = 'KM' indct = 'X' ) ).

    " the vibration of P-101 rises with the worn coupling, K-201 lost pressure once
    lt_reading = VALUE #(
      ( point = '000000000001' values = `2.6 2.8 2.7 3.0 2.9 3.1 3.4 3.3 3.8 4.4 5.2 6.1 7.6` )
      ( point = '000000000002' values = `52 54 53 55 54 56 55 57 58 61 63 66 71` )
      ( point = '000000000003' values = `2.1 2.3 2.2 2.0 2.4 2.2 2.3 2.1 2.2 2.4 2.3 2.2 2.1` )
      ( point = '000000000004' values = `48 49 47 50 49 48 51 50 49 48 50 49 48` )
      ( point = '000000000005' values = `7.6 7.5 7.7 7.4 7.6 7.5 7.3 7.6 7.5 7.4 7.6 6.2 7.5` )
      ( point = '000000000006' values = `18200 18362 18521 18680 18843 19001 19166 19322 19480 19645 19801 19958 20120` )
      ( point = '000000000007' values = `3.4 3.5 3.3 3.6 3.4 3.5 3.7 3.4 3.5 3.6 3.4 3.5 3.6` )
      ( point = '000000000008' values = `9.6 9.9 9.7 10.1 9.8 10.0 9.9 10.2 9.7 9.8 10.0 9.9 10.1` )
      " the counters of P-101 and of the belt were not read for weeks, the one of P-102 is current
      ( point = '000000000009' values = `31250 31418 31586 31751 31920 32088 32255 32421 32590 32758` )
      ( point = '000000000010' values = `12040 12148 12251 12362 12470 12575 12681 12790 12896 13003 13110 13214 13322` )
      ( point = '000000000011' values = `84120 84655 85190 85731 86262 86801 87335 87866 88404` ) ).

    LOOP AT lt_reading INTO DATA(ls_reading).
      DATA(ls_impt) = cs_pm-t_impt[ point = ls_reading-point ].
      SPLIT ls_reading-values AT ` ` INTO TABLE DATA(lt_value).
      CLEAR lv_last.
      LOOP AT lt_value INTO DATA(lv_text).
        DATA(lv_week) = sy-tabix - 1.
        lv_value = lv_text.
        cs_pm-last_mdocm = cs_pm-last_mdocm + 1.
        DATA(ls_imrg) = VALUE zabaputil_if_bus_pm_measure=>ty_s_imrg(
                                  mdocm = |{ cs_pm-last_mdocm WIDTH = 20 ALIGN = RIGHT PAD = '0' }|
                                  point = ls_reading-point
                                  idate = CONV d( CONV d( '20260901' ) + lv_week * 7 )
                                  itime = '070000'
                                  readr = 'INSP_ROUND'
                                  recdu = ls_impt-mrngu ).
        ls_imrg-erdat = ls_imrg-idate.
        ls_imrg-eruhr = ls_imrg-itime.
        ls_imrg-ernam = 'INSP_ROUND'.
        IF ls_impt-indct = abap_true.
          " a counter: the reading and the difference to the one before
          ls_imrg-cntrr  = lv_value.
          ls_imrg-cntrri = 'X'.
          IF lv_week > 0.
            ls_imrg-cdiff  = lv_value - lv_last.
            ls_imrg-cdiffi = 'X'.
          ENDIF.
        ELSE.
          ls_imrg-recdv  = lv_value.
          ls_imrg-recdvi = 'X'.
        ENDIF.
        lv_last = lv_value.
        INSERT ls_imrg INTO TABLE cs_pm-t_imrg.
      ENDLOOP.
    ENDLOOP.

  ENDMETHOD.

  METHOD pm_initial_notif.

    TYPES:
      BEGIN OF ty_s_notif,
        qmnum TYPE c LENGTH 12,
        qmart TYPE c LENGTH 2,
        qmtxt TYPE c LENGTH 40,
        "! the last places of the equipment, or a functional location
        equnr TYPE c LENGTH 18,
        priok TYPE c LENGTH 1,
        qmdat TYPE d,
        "! the damage (code group PM-DMG)
        dcode TYPE c LENGTH 4,
        "! the object part (code group PM-PART)
        ocode TYPE c LENGTH 4,
        auszt TYPE p LENGTH 8 DECIMALS 2,
        msaus TYPE c LENGTH 1,
        aufnr TYPE c LENGTH 12,
        "! the date it was completed - initial: open
        qmdab TYPE d,
      END OF ty_s_notif.
    TYPES:
      BEGIN OF ty_s_code,
        code TYPE c LENGTH 4,
        text TYPE c LENGTH 40,
      END OF ty_s_code.
    DATA lt_notif  TYPE STANDARD TABLE OF ty_s_notif WITH EMPTY KEY.
    DATA lt_damage TYPE STANDARD TABLE OF ty_s_code WITH EMPTY KEY.
    DATA lt_part   TYPE STANDARD TABLE OF ty_s_code WITH EMPTY KEY.

    lt_damage = VALUE #( ( code = '0010' text = 'Leakage' )
                         ( code = '0020' text = 'Bearing damage' )
                         ( code = '0030' text = 'Wear' )
                         ( code = '0040' text = 'Overheating' )
                         ( code = '0050' text = 'Electrical fault' )
                         ( code = '0060' text = 'Contamination' )
                         ( code = '0070' text = 'Imbalance' ) ).
    lt_part = VALUE #( ( code = '0010' text = 'Impeller' )
                       ( code = '0020' text = 'Pump housing' )
                       ( code = '0030' text = 'Coupling' )
                       ( code = '0040' text = 'Motor' )
                       ( code = '0050' text = 'Bearing block' )
                       ( code = '0060' text = 'Suction nozzle' )
                       ( code = '0070' text = 'Discharge nozzle' )
                       ( code = '0080' text = 'Base frame' )
                       ( code = '0090' text = 'Control' )
                       ( code = '0100' text = 'Belt' )
                       ( code = '0110' text = 'Filter' ) ).

    " six open, three in process with an order, fifteen completed since September
    lt_notif = VALUE #(
      ( qmnum = '000010000001' qmart = 'M2' qmtxt = 'Coupling running rough'          equnr = '10000101' priok = '2' qmdat = '20261201'
        dcode = '0030' ocode = '0030' )
      ( qmnum = '000010000002' qmart = 'M2' qmtxt = 'Mechanical seal leaking'       equnr = '10000101' priok = '1' qmdat = '20261202'
        dcode = '0010' ocode = '0020' auszt = '3.5' msaus = 'X' )
      ( qmnum = '000010000003' qmart = 'M1' qmtxt = 'Replace intake filter'           equnr = '10000105' priok = '3' qmdat = '20261130'
        dcode = '0060' ocode = '0110' )
      ( qmnum = '000010000004' qmart = 'M2' qmtxt = 'Belt running off-track'               equnr = '10000107' priok = '2' qmdat = '20261203'
        dcode = '0030' ocode = '0100' auszt = 1 msaus = 'X' )
      ( qmnum = '000010000005' qmart = 'M2' qmtxt = 'Motor M-102 getting hot'           equnr = '10000104' priok = '2' qmdat = '20261203'
        dcode = '0040' ocode = '0040' )
      ( qmnum = '000010000006' qmart = 'M1' qmtxt = 'Condensate drain clogged'   equnr = '10000106' priok = '4' qmdat = '20261204'
        dcode = '0060' ocode = '0110' )
      ( qmnum = '000010000007' qmart = 'M2' qmtxt = 'Bearing P-102 making noise'     equnr = '10000103' priok = '2' qmdat = '20261127'
        dcode = '0020' ocode = '0050' auszt = 2 msaus = 'X' aufnr = '000004000001' )
      ( qmnum = '000010000008' qmart = 'M2' qmtxt = 'Oil loss at gear motor'      equnr = '10000108' priok = '2' qmdat = '20261126'
        dcode = '0010' ocode = '0040' aufnr = '000004000002' )
      ( qmnum = '000010000009' qmart = 'M1' qmtxt = 'Discharge nozzle dripping'             equnr = '10000103' priok = '3' qmdat = '20261125'
        dcode = '0010' ocode = '0070' aufnr = '000004000003' )
      ( qmnum = '000010000010' qmart = 'M2' qmtxt = 'Impeller worn'            equnr = '10000101' priok = '2' qmdat = '20260908'
        dcode = '0030' ocode = '0010' auszt = 6 msaus = 'X' qmdab = '20260910' )
      ( qmnum = '000010000011' qmart = 'M2' qmtxt = 'Bearing damage on the pump'       equnr = '10000101' priok = '1' qmdat = '20260922'
        dcode = '0020' ocode = '0050' auszt = 8 msaus = 'X' qmdab = '20260923' )
      ( qmnum = '000010000012' qmart = 'M2' qmtxt = 'Compressor overtemperature'       equnr = '10000105' priok = '1' qmdat = '20260929'
        dcode = '0040' ocode = '0040' auszt = 4 msaus = 'X' qmdab = '20260930' )
      ( qmnum = '000010000013' qmart = 'M2' qmtxt = 'Belt torn'                equnr = '10000107' priok = '1' qmdat = '20261006'
        dcode = '0030' ocode = '0100' auszt = 5 msaus = 'X' qmdab = '20261007' )
      ( qmnum = '000010000014' qmart = 'M2' qmtxt = 'Motor protection switch tripped'   equnr = '10000102' priok = '2' qmdat = '20261013'
        dcode = '0050' ocode = '0090' auszt = '1.5' msaus = 'X' qmdab = '20261013' )
      ( qmnum = '000010000015' qmart = 'M1' qmtxt = 'Replace coupling elements'      equnr = '10000103' priok = '3' qmdat = '20261015'
        dcode = '0030' ocode = '0030' auszt = 2 msaus = 'X' qmdab = '20261016' )
      ( qmnum = '000010000016' qmart = 'M2' qmtxt = 'Motor bearing M-101 hot'           equnr = '10000102' priok = '2' qmdat = '20261020'
        dcode = '0020' ocode = '0040' auszt = 3 msaus = 'X' qmdab = '20261021' )
      ( qmnum = '000010000017' qmart = 'M2' qmtxt = 'Leakage on the suction side'        equnr = '10000103' priok = '2' qmdat = '20261027'
        dcode = '0010' ocode = '0060' auszt = 1 msaus = 'X' qmdab = '20261027' )
      ( qmnum = '000010000018' qmart = 'M1' qmtxt = 'Idler worn'          equnr = '10000107' priok = '3' qmdat = '20261103'
        dcode = '0030' ocode = '0100' auszt = '2.5' msaus = 'X' qmdab = '20261104' )
      ( qmnum = '000010000019' qmart = 'M2' qmtxt = 'Dew point sensor faulty'          equnr = '10000106' priok = '3' qmdat = '20261105'
        dcode = '0050' ocode = '0090' auszt = 1 msaus = 'X' qmdab = '20261105' )
      ( qmnum = '000010000020' qmart = 'M2' qmtxt = 'Bearing damage in the gearbox'        equnr = '10000108' priok = '1' qmdat = '20261110'
        dcode = '0020' ocode = '0040' auszt = 7 msaus = 'X' qmdab = '20261111' )
      ( qmnum = '000010000021' qmart = 'M2' qmtxt = 'Cavitation at impeller'           equnr = '10000101' priok = '2' qmdat = '20261112'
        dcode = '0030' ocode = '0010' auszt = 4 msaus = 'X' qmdab = '20261113' )
      ( qmnum = '000010000022' qmart = 'M1' qmtxt = 'Compressor running loud'           equnr = '10000105' priok = '3' qmdat = '20261117'
        dcode = '0020' ocode = '0040' auszt = 2 qmdab = '20261118' )
      ( qmnum = '000010000023' qmart = 'M1' qmtxt = 'Vibration increased'               equnr = '10000101' priok = '3' qmdat = '20261119'
        dcode = '0070' ocode = '0030' qmdab = '20261119' )
      ( qmnum = '000010000024' qmart = 'M2' qmtxt = 'Motor M-101 overheated'           equnr = '10000102' priok = '2' qmdat = '20261124'
        dcode = '0040' ocode = '0040' auszt = 2 msaus = 'X' qmdab = '20261125' ) ).

    LOOP AT lt_notif INTO DATA(ls_notif).
      DATA(lv_equnr) = CONV zabaputil_if_bus_pm_equi=>ty_s_equi-equnr( |0000000000{ ls_notif-equnr }| ).
      DATA(ls_object) = VALUE #( cs_pm-t_object[ kind = 'E' key = lv_equnr ] OPTIONAL ).
      INSERT VALUE #( qmnum = ls_notif-qmnum
                      qmart = ls_notif-qmart
                      qmtxt = ls_notif-qmtxt
                      artpr = 'PM'
                      priok = ls_notif-priok
                      ernam = 'REPORTER'
                      erdat = ls_notif-qmdat
                      qmdat = ls_notif-qmdat
                      mzeit = '073000'
                      qmnam = 'REPORTER'
                      strmn = ls_notif-qmdat
                      ltrmn = CONV d( ls_notif-qmdat + 7 )
                      aufnr = ls_notif-aufnr
                      objnr = |QM{ ls_notif-qmnum }|
                      mawerk = '1000'
                      qmdab = ls_notif-qmdab
                      rbnr  = ls_object-rbnr
                      arbplwerk = '1000' ) INTO TABLE cs_pm-t_qmel.
      INSERT VALUE #( qmnum = ls_notif-qmnum
                      equnr = lv_equnr
                      tplnr = ls_object-tplnr
                      msaus = ls_notif-msaus
                      auszt = ls_notif-auszt ) INTO TABLE cs_pm-t_qmih.
      INSERT VALUE #( notif_no     = ls_notif-qmnum
                      item_key     = '0001'
                      item_sort_no = '0001'
                      descript     = ls_notif-qmtxt
                      d_cat_typ    = 'C'
                      d_codegrp    = 'PM-DMG'
                      d_code       = ls_notif-dcode
                      dl_cat_typ   = 'B'
                      dl_codegrp   = 'PM-PART'
                      dl_code      = ls_notif-ocode
                      stxt_grpcd   = 'Damage codes'
                      txt_probcd   = VALUE #( lt_damage[ code = ls_notif-dcode ]-text OPTIONAL )
                      txt_grpcd    = 'Object parts'
                      txt_objptcd  = VALUE #( lt_part[ code = ls_notif-ocode ]-text OPTIONAL )
                      created_by   = 'REPORTER'
                      created_date = ls_notif-qmdat ) INTO TABLE cs_pm-t_item.
    ENDLOOP.
    cs_pm-last_qmnum = 10000024.

    " the tasks (catalog 2, code group PM-TASK) of four open notifications and
    " of one in process - the first task of the leaking seal is done already
    cs_pm-t_task = VALUE #( task_cat_typ = '2' task_codegrp = 'PM-TASK' txt_taskgrp = 'Tasks'
                            status = 'TSOS' created_by = 'PLANNER'
      ( notif_no = '000010000001' task_key = '0001' task_sort_no = '0001' task_code = '0010' txt_taskcd = 'Inspect'
        task_text = 'Check coupling for play' plnd_start_date = '20261204' plnd_end_date = '20261205' created_date = '20261201' )
      ( notif_no = '000010000001' task_key = '0002' task_sort_no = '0002' task_code = '0020' txt_taskcd = 'Align'
        task_text = 'Align pump and motor' plnd_start_date = '20261205' plnd_end_date = '20261205' created_date = '20261201' )
      ( notif_no = '000010000002' task_key = '0001' task_sort_no = '0001' task_code = '0030' txt_taskcd = 'Secure'
        task_text = 'Isolate pump, collect leakage' plnd_start_date = '20261202' plnd_end_date = '20261202' created_date = '20261202'
        carried_out_by = 'REPORTER' carried_out_date = '20261202' carried_out_time = '081500' )
      ( notif_no = '000010000002' task_key = '0002' task_sort_no = '0002' task_code = '0040' txt_taskcd = 'Replace'
        task_text = 'Replace mechanical seal' plnd_start_date = '20261204' plnd_end_date = '20261204' created_date = '20261202' )
      ( notif_no = '000010000004' task_key = '0001' task_sort_no = '0001' task_code = '0020' txt_taskcd = 'Align'
        task_text = 'Adjust belt tracking' plnd_start_date = '20261204' plnd_end_date = '20261204' created_date = '20261203' )
      ( notif_no = '000010000004' task_key = '0002' task_sort_no = '0002' task_code = '0010' txt_taskcd = 'Inspect'
        task_text = 'Check idlers for wear' plnd_start_date = '20261204' plnd_end_date = '20261204' created_date = '20261203' )
      ( notif_no = '000010000005' task_key = '0001' task_sort_no = '0001' task_code = '0010' txt_taskcd = 'Inspect'
        task_text = 'Check fan and cooling fins' plnd_start_date = '20261205' plnd_end_date = '20261205' created_date = '20261203' )
      ( notif_no = '000010000007' task_key = '0001' task_sort_no = '0001' task_code = '0040' txt_taskcd = 'Replace'
        task_text = 'Replace rolling bearing' plnd_start_date = '20261208' plnd_end_date = '20261208' created_date = '20261127' ) ).
    LOOP AT cs_pm-t_task ASSIGNING FIELD-SYMBOL(<ls_task>).
      <ls_task>-object_no = |QA{ <ls_task>-notif_no }{ <ls_task>-task_key }|.
      IF <ls_task>-carried_out_date IS NOT INITIAL.
        <ls_task>-status = 'TSCO'.
      ENDIF.
    ENDLOOP.

  ENDMETHOD.

  METHOD pm_initial_catalog.

    " the texts of the codes are those of the items of the sample notifications
    INSERT LINES OF VALUE zabaputil_if_bus_qm_notif=>ty_t_qaica(
        katalogart = 'C' codegruppe = 'PM-DMG' kurztextgr = 'Damage codes'
      ( code = '0010' kurztextcd = 'Leakage' )
      ( code = '0020' kurztextcd = 'Bearing damage' )
      ( code = '0030' kurztextcd = 'Wear' )
      ( code = '0040' kurztextcd = 'Overheating' )
      ( code = '0050' kurztextcd = 'Electrical fault' )
      ( code = '0060' kurztextcd = 'Contamination' )
      ( code = '0070' kurztextcd = 'Imbalance' ) ) INTO TABLE cs_qm-t_qaica.
    INSERT LINES OF VALUE zabaputil_if_bus_qm_notif=>ty_t_qaica(
        katalogart = 'B' codegruppe = 'PM-PART' kurztextgr = 'Object parts'
      ( code = '0010' kurztextcd = 'Impeller' )
      ( code = '0020' kurztextcd = 'Pump housing' )
      ( code = '0030' kurztextcd = 'Coupling' )
      ( code = '0040' kurztextcd = 'Motor' )
      ( code = '0050' kurztextcd = 'Bearing block' )
      ( code = '0060' kurztextcd = 'Suction nozzle' )
      ( code = '0070' kurztextcd = 'Discharge nozzle' )
      ( code = '0080' kurztextcd = 'Base frame' )
      ( code = '0090' kurztextcd = 'Control' )
      ( code = '0100' kurztextcd = 'Belt' )
      ( code = '0110' kurztextcd = 'Filter' ) ) INTO TABLE cs_qm-t_qaica.
    INSERT LINES OF VALUE zabaputil_if_bus_qm_notif=>ty_t_qaica(
        katalogart = '2' codegruppe = 'PM-TASK' kurztextgr = 'Tasks'
      ( code = '0010' kurztextcd = 'Inspect' )
      ( code = '0020' kurztextcd = 'Align' )
      ( code = '0030' kurztextcd = 'Secure' )
      ( code = '0040' kurztextcd = 'Replace' )
      ( code = '0050' kurztextcd = 'Clean' ) ) INTO TABLE cs_qm-t_qaica.

  ENDMETHOD.

  METHOD pm_initial_order.

    TYPES:
      BEGIN OF ty_s_op,
        aufnr TYPE c LENGTH 12,
        vornr TYPE c LENGTH 4,
        ltxa1 TYPE c LENGTH 40,
        arbpl TYPE c LENGTH 8,
        date  TYPE d,
        from  TYPE t,
        to    TYPE t,
        pernr TYPE n LENGTH 8,
      END OF ty_s_op.
    DATA lt_op TYPE STANDARD TABLE OF ty_s_op WITH EMPTY KEY.

    " seven orders: three for notifications, two maintenance plans, two inspections
    cs_pm-t_order = VALUE #( planplant = '1000' plant = '1000' maintplant = '1000' plangroup = '100' bus_area = '1000'
                             comp_code = '1000' co_area = '1000' currency = 'EUR' entered_by = 'PLANNER' priotype = 'PM'
      ( orderid = '000004000001' order_type = 'PM01' short_text = 'Replace bearing P-102' mn_wk_ctr = 'MECH' pmacttype = '002'
        equipment = '000000000010000103' funct_loc = '1000-CW-PU2' notif_no = '000010000007' priority = '2'
        start_date = '20261208' finish_date = '20261208' enter_date = '20261127' sys_status = 'CRTD' object_no = 'OR000004000001' )
      ( orderid = '000004000002' order_type = 'PM01' short_text = 'Fix oil loss on gear motor' mn_wk_ctr = 'MECH' pmacttype = '002'
        equipment = '000000000010000108' funct_loc = '1000-CV-B1' notif_no = '000010000008' priority = '2'
        start_date = '20261203' finish_date = '20261204' enter_date = '20261126' sys_status = 'REL' object_no = 'OR000004000002' )
      ( orderid = '000004000003' order_type = 'PM01' short_text = 'Seal discharge nozzle' mn_wk_ctr = 'MECH' pmacttype = '002'
        equipment = '000000000010000103' funct_loc = '1000-CW-PU2' notif_no = '000010000009' priority = '3'
        start_date = '20261207' finish_date = '20261207' enter_date = '20261125' sys_status = 'REL' object_no = 'OR000004000003' )
      ( orderid = '000004000004' order_type = 'PM02' short_text = 'Service K-201 after 4000 h' mn_wk_ctr = 'MECH' pmacttype = '001'
        equipment = '000000000010000105' funct_loc = '1000-CA-CP' priority = '3'
        start_date = '20261209' finish_date = '20261209' enter_date = '20261120' sys_status = 'REL' object_no = 'OR000004000004' )
      ( orderid = '000004000005' order_type = 'PM02' short_text = 'Inspection conveyor system hall 1' mn_wk_ctr = 'MECH' pmacttype = '001'
        equipment = '000000000010000107' funct_loc = '1000-CV-B1' priority = '3'
        start_date = '20261210' finish_date = '20261210' enter_date = '20261120' sys_status = 'REL' object_no = 'OR000004000005' )
      ( orderid = '000004000006' order_type = 'PM03' short_text = 'Inspection of electrical installations' mn_wk_ctr = 'ELEC' pmacttype = '003'
        funct_loc = '1000-CA' priority = '4'
        start_date = '20261211' finish_date = '20261211' enter_date = '20261118' sys_status = 'CRTD' object_no = 'OR000004000006' )
      ( orderid = '000004000007' order_type = 'PM03' short_text = 'Thermography control cabinets' mn_wk_ctr = 'INST' pmacttype = '003'
        funct_loc = '1000-CW' priority = '3'
        start_date = '20261207' finish_date = '20261207' enter_date = '20261118' sys_status = 'REL' object_no = 'OR000004000007' ) ).
    cs_pm-last_aufnr = 4000007.

    lt_op = VALUE #(
      ( aufnr = '000004000001' vornr = '0010' ltxa1 = 'Disconnect motor'                 arbpl = 'ELEC' date = '20261208' from = '070000' to = '080000' pernr = '00001003' )
      ( aufnr = '000004000001' vornr = '0020' ltxa1 = 'Dismantle pump, replace bearing'  arbpl = 'MECH' date = '20261208' from = '080000' to = '120000' pernr = '00001001' )
      ( aufnr = '000004000002' vornr = '0010' ltxa1 = 'Replace shaft seal'        arbpl = 'MECH' date = '20261203' from = '130000' to = '160000' pernr = '00001002' )
      ( aufnr = '000004000002' vornr = '0020' ltxa1 = 'Test run, check oil level'       arbpl = 'MECH' date = '20261204' from = '080000' to = '090000' pernr = '00001002' )
      ( aufnr = '000004000003' vornr = '0010' ltxa1 = 'Renew flange gasket'        arbpl = 'MECH' date = '20261207' from = '100000' to = '120000' pernr = '00001001' )
      ( aufnr = '000004000004' vornr = '0010' ltxa1 = 'Change oil and filter'          arbpl = 'MECH' date = '20261209' from = '080000' to = '110000' pernr = '00001002' )
      ( aufnr = '000004000004' vornr = '0020' ltxa1 = 'Check safety valve'        arbpl = 'INST'  date = '20261209' from = '110000' to = '120000' pernr = '00001005' )
      ( aufnr = '000004000005' vornr = '0010' ltxa1 = 'Belt tension and idlers'     arbpl = 'MECH' date = '20261210' from = '070000' to = '093000' pernr = '00001001' )
      ( aufnr = '000004000005' vornr = '0020' ltxa1 = 'Measure motor current'               arbpl = 'ELEC' date = '20261210' from = '093000' to = '103000' pernr = '00001004' )
      ( aufnr = '000004000006' vornr = '0010' ltxa1 = 'Check protective measures'          arbpl = 'ELEC' date = '20261211' from = '070000' to = '150000' pernr = '00001003' )
      ( aufnr = '000004000007' vornr = '0010' ltxa1 = 'Take thermal images'           arbpl = 'INST'  date = '20261207' from = '130000' to = '160000' pernr = '00001005' ) ).

    LOOP AT lt_op INTO DATA(ls_op).
      DATA(ls_order) = cs_pm-t_order[ orderid = ls_op-aufnr ].
      INSERT VALUE #( aufnr     = ls_op-aufnr
                      operation = VALUE #( routing_no            = ls_op-aufnr+2(10)
                                           counter               = |{ sy-tabix WIDTH = 8 ALIGN = RIGHT PAD = '0' }|
                                           activity              = ls_op-vornr
                                           control_key           = 'PM01'
                                           work_cntr             = ls_op-arbpl
                                           plant                 = '1000'
                                           description           = ls_op-ltxa1
                                           pers_no               = ls_op-pernr
                                           work_activity         = ( ls_op-to - ls_op-from ) / 3600
                                           un_work               = 'H'
                                           number_of_capacities  = 1
                                           duration_normal       = ( ls_op-to - ls_op-from ) / 3600
                                           duration_normal_unit  = 'H'
                                           earl_sched_start_date = ls_op-date
                                           earl_sched_start_time = ls_op-from
                                           earl_sched_fin_date   = ls_op-date
                                           earl_sched_fin_time   = ls_op-to
                                           late_sched_start_date = ls_op-date
                                           late_sched_start_time = ls_op-from
                                           late_sched_fin_date   = ls_op-date
                                           late_sched_fin_time   = ls_op-to
                                           equipment             = ls_order-equipment
                                           funct_loc             = ls_order-funct_loc
                                           system_status_text    = ls_order-sys_status ) ) INTO TABLE cs_pm-t_operation.
    ENDLOOP.

  ENDMETHOD.

  METHOD qm_get.

    IF mv_qm_loaded = abap_false.
      TRY.
          zabaputil_cl_util_util_db=>load_by_handle(
            EXPORTING uname   = zabaputil_cl_util_util_context=>context_get_user_tech( )
                      handle  = c_handle
                      handle2 = `QM`
            IMPORTING result  = ms_qm ).
        CATCH cx_root.
          " nothing stored, or no table: the initial data
          ms_qm = qm_initial( ).
      ENDTRY.
      mv_qm_loaded = abap_true.
    ENDIF.
    result = ms_qm.

  ENDMETHOD.

  METHOD qm_set.

    ms_qm = is_qm.
    mv_qm_loaded = abap_true.
    IF iv_commit = abap_true.
      TRY.
          zabaputil_cl_util_util_db=>save( uname   = zabaputil_cl_util_util_context=>context_get_user_tech( )
                                           handle  = c_handle
                                           handle2 = `QM`
                                           data    = ms_qm ).
        CATCH cx_root.
          " no table: the data stay in memory
          RETURN.
      ENDTRY.
    ENDIF.

  ENDMETHOD.

  METHOD qm_initial.

    DATA lt_shaft   TYPE zabaputil_if_bus_qm_lot=>ty_t_qamv.
    DATA lt_seal    TYPE zabaputil_if_bus_qm_lot=>ty_t_qamv.
    DATA lt_housing TYPE zabaputil_if_bus_qm_lot=>ty_t_qamv.
    DATA ls_qals    TYPE zabaputil_if_bus_qm_lot=>ty_s_qals.
    DATA lv_date    TYPE d.
    DATA lv_drift   TYPE decfloat34.
    DATA lv_lot     TYPE i.

    qm_initial_catalog( CHANGING cs_qm = result ).
    pm_initial_catalog( CHANGING cs_qm = result ).

    " the inspection plan of the shaft: five samples per lot
    lt_shaft = VALUE #( vorglfnr = '00000001' sollstpumf = 5
      ( merknr = '0010' verwmerkm = 'QM-D20'  kurztext = 'Diameter 20 h6'
        masseinhsw = 'MM' stellen = 3 sollwert = '19.994' toleranzob = '20.000' toleranzun = '19.987' )
      ( merknr = '0020' verwmerkm = 'QM-L120' kurztext = 'Length 120 +-0.2'
        masseinhsw = 'MM' stellen = 2 sollwert = '120.00' toleranzob = '120.20' toleranzun = '119.80' )
      ( merknr = '0030' verwmerkm = 'QM-RA08' kurztext = 'Roughness Ra max. 0.8'
        masseinhsw = 'UM' stellen = 2 sollwert = '0.50' toleranzob = '0.80' toleranzun = '0.20' ) ).

    " twelve weekly lots of production, from September on: nine decided, the tenth
    " drifts, the eleventh is half measured, the twelfth is new
    lv_date = '20260907'.
    DO 12 TIMES.
      lv_lot = sy-index.
      CLEAR ls_qals.
      ls_qals-prueflos   = |040000000{ 100 + lv_lot }|.
      ls_qals-werk       = '1000'.
      ls_qals-art        = '04'.
      ls_qals-herkunft   = '04'.
      ls_qals-objnr      = |QL{ ls_qals-prueflos }|.
      ls_qals-enstehdat  = lv_date.
      ls_qals-entstezeit = '061500'.
      ls_qals-ersteller  = 'INSPECTOR'.
      ls_qals-ersteldat  = lv_date.
      ls_qals-pastrterm  = lv_date.
      ls_qals-paendterm  = lv_date + 2.
      ls_qals-plnty      = 'Q'.
      ls_qals-plnnr      = '00004711'.
      ls_qals-plnal      = '01'.
      ls_qals-aufnr      = |000001000{ 100 + lv_lot }|.
      ls_qals-matnr      = 'SHAFT-20'.
      ls_qals-charg      = |B26{ lv_lot WIDTH = 2 ALIGN = RIGHT PAD = '0' }|.
      ls_qals-lagortchrg = '0001'.
      ls_qals-ktextlos   = 'Production shaft D20'.
      ls_qals-ktextmat   = 'Shaft D20 h6, steel'.
      ls_qals-losmenge   = 500.
      ls_qals-mengeneinh = 'ST'.
      ls_qals-gesstichpr = 5.
      ls_qals-einhprobe  = 'ST'.
      ls_qals-insmk      = 'X'.
      lv_drift = SWITCH decfloat34( lv_lot WHEN 3 THEN '0.6' WHEN 6 THEN '-0.5' WHEN 8 THEN '0.4'
                                           WHEN 10 THEN '2.4' ELSE 0 ).
      qm_lot_add( EXPORTING is_qals     = ls_qals
                            it_qamv     = lt_shaft
                            iv_drift    = lv_drift
                            iv_measured = SWITCH i( lv_lot WHEN 11 THEN 3 WHEN 12 THEN 0 ELSE 5 )
                            iv_ud_code  = COND string( WHEN lv_lot >= 10 THEN ``
                                                       WHEN lv_lot = 6 THEN `A2`
                                                       ELSE `A1` )
                  CHANGING  cs_qm       = result ).
      lv_date = lv_date + 7.
    ENDDO.

    " goods receipt of a seal from a vendor: measured, the hardness of one sample is out
    lt_seal = VALUE #( vorglfnr = '00000001' sollstpumf = 5
      ( merknr = '0010' verwmerkm = 'QM-ID40' kurztext = 'Inner diameter 40 +-0.3'
        masseinhsw = 'MM' stellen = 2 sollwert = '40.00' toleranzob = '40.30' toleranzun = '39.70' )
      ( merknr = '0020' verwmerkm = 'QM-S3'   kurztext = 'Cord thickness 3 +-0.08'
        masseinhsw = 'MM' stellen = 2 sollwert = '3.00' toleranzob = '3.08' toleranzun = '2.92' )
      ( merknr = '0030' verwmerkm = 'QM-SH70' kurztext = 'Hardness 70 +-5 Shore A'
        masseinhsw = 'SHA' stellen = 0 sollwert = '70' toleranzob = '75' toleranzun = '65' ) ).
    CLEAR ls_qals.
    ls_qals = VALUE #( prueflos = '010000000201' werk = '1000' art = '01' herkunft = '01'
                       objnr = 'QL010000000201' enstehdat = '20261202' entstezeit = '093000'
                       ersteller = 'GOODSRECEIPT' ersteldat = '20261202' pastrterm = '20261202'
                       paendterm = '20261205' plnty = 'Q' plnnr = '00004712' plnal = '01'
                       lifnr = '0000100001' matnr = 'SEAL-40' charg = 'L2611-77' lagortchrg = '0001'
                       ktextlos = 'Goods receipt sealing ring' ktextmat = 'Sealing ring 40x3, NBR 70'
                       ebeln = '4500001234' ebelp = '00010' mjahr = '2026' mblnr = '5000004711' zeile = '0001'
                       budat = '20261202' bwart = '101' losmenge = 2000 mengeneinh = 'ST'
                       gesstichpr = 5 einhprobe = 'ST' insmk = 'X' ).
    qm_lot_add( EXPORTING is_qals     = ls_qals
                          it_qamv     = lt_seal
                          iv_drift    = '0.3'
                          iv_measured = 5
                CHANGING  cs_qm       = result ).
    LOOP AT result-t_qase ASSIGNING FIELD-SYMBOL(<ls_qase>)
        WHERE prueflos = '010000000201' AND merknr = '0030' AND detailerg = '0004'.
      <ls_qase>-messwert = 77.
      <ls_qase>-mbewertg = 'R'.
    ENDLOOP.

    " goods receipt of a housing: nothing measured yet - two dimensions and two coded
    " characteristics, answered with a code of their selected set (QPAC)
    lt_housing = VALUE #( vorglfnr = '00000001'
      ( merknr = '0010' verwmerkm = 'QM-W25'  kurztext = 'Wall thickness 2.5 +-0.1' sollstpumf = 3
        masseinhsw = 'MM' stellen = 2 sollwert = '2.50' toleranzob = '2.60' toleranzun = '2.40' )
      ( merknr = '0020' verwmerkm = 'QM-B12'  kurztext = 'Bore 12 H7' sollstpumf = 3
        masseinhsw = 'MM' stellen = 3 sollwert = '12.009' toleranzob = '12.018' toleranzun = '12.000' )
      ( merknr = '0030' verwmerkm = 'QM-VIS'  kurztext = 'Visual check of the surface' sollstpumf = 1
        katab1 = 'X' katalgart1 = '1' auswmenge1 = 'QM-VIS' auswmgwrk1 = '1000' )
      ( merknr = '0040' verwmerkm = 'QM-PACK' kurztext = 'Packaging' sollstpumf = 1
        katab1 = 'X' katalgart1 = '1' auswmenge1 = 'QM-PACK' auswmgwrk1 = '1000' ) ).
    CLEAR ls_qals.
    ls_qals = VALUE #( prueflos = '010000000202' werk = '1000' art = '01' herkunft = '01'
                       objnr = 'QL010000000202' enstehdat = '20261203' entstezeit = '101500'
                       ersteller = 'GOODSRECEIPT' ersteldat = '20261203' pastrterm = '20261203'
                       paendterm = '20261208' plnty = 'Q' plnnr = '00004713' plnal = '01'
                       lifnr = '0000100002' matnr = 'HOUSING-AL' charg = 'L2612-03' lagortchrg = '0001'
                       ktextlos = 'Goods receipt housing' ktextmat = 'Housing, die-cast aluminium'
                       ebeln = '4500001240' ebelp = '00010' mjahr = '2026' mblnr = '5000004730' zeile = '0001'
                       budat = '20261203' bwart = '101' losmenge = 120 mengeneinh = 'ST'
                       gesstichpr = 3 einhprobe = 'ST' insmk = 'X' ).
    qm_lot_add( EXPORTING is_qals     = ls_qals
                          it_qamv     = lt_housing
                          iv_drift    = 0
                          iv_measured = 0
                CHANGING  cs_qm       = result ).

    " quality notifications of the last weeks: Q2 against a vendor, Q3 internal
    qm_notif_add( EXPORTING is_qmel    = VALUE #( qmnum = '000200000001' qmart = 'Q3' qmtxt = 'Shaft diameter at the upper limit'
                                                  priok = '2' erdat = '20261110' qmdat = '20261110' ltrmn = '20261124'
                                                  matnr = 'SHAFT-20' charg = 'B2606' prueflos = '040000000106'
                                                  rkmng = 12 mgein = 'ST' )
                            iv_stat    = 'NOCO'
                            iv_defects = `F002/O001,F002/O001,F003/O003`
                  CHANGING  cs_qm      = result ).
    qm_notif_add( EXPORTING is_qmel    = VALUE #( qmnum = '000200000002' qmart = 'Q2' qmtxt = 'Sealing rings with burr at parting line'
                                                  priok = '3' erdat = '20261113' qmdat = '20261113' ltrmn = '20261127'
                                                  matnr = 'SEAL-40' charg = 'L2610-51' lifnum = '0000100001'
                                                  rkmng = 150 mgein = 'ST' )
                            iv_stat    = 'NOCO'
                            iv_defects = `F003/O004,F003/O004`
                  CHANGING  cs_qm      = result ).
    qm_notif_add( EXPORTING is_qmel    = VALUE #( qmnum = '000200000003' qmart = 'Q3' qmtxt = 'Scratch on bearing seat after grinding'
                                                  priok = '3' erdat = '20261117' qmdat = '20261117' ltrmn = '20261201'
                                                  matnr = 'SHAFT-20' charg = 'B2608' prueflos = '040000000108'
                                                  rkmng = 8 mgein = 'ST' )
                            iv_stat    = 'NOCO'
                            iv_defects = `F001/O001,F001/O001`
                  CHANGING  cs_qm      = result ).
    qm_notif_add( EXPORTING is_qmel    = VALUE #( qmnum = '000200000004' qmart = 'Q2' qmtxt = 'Housing with shrink holes in the wall'
                                                  priok = '2' erdat = '20261120' qmdat = '20261120' ltrmn = '20261204'
                                                  matnr = 'HOUSING-AL' charg = 'L2611-12' lifnum = '0000100002'
                                                  rkmng = 6 mgein = 'ST' )
                            iv_stat    = 'NOPR'
                            iv_defects = `F005/O001,F005/O002,F002/O002`
                  CHANGING  cs_qm      = result ).
    qm_notif_add( EXPORTING is_qmel    = VALUE #( qmnum = '000200000005' qmart = 'Q3' qmtxt = 'Length out of tolerance after changeover'
                                                  priok = '1' erdat = '20261124' qmdat = '20261124' ltrmn = '20261126'
                                                  matnr = 'SHAFT-20' charg = 'B2610' prueflos = '040000000110'
                                                  rkmng = 20 mgein = 'ST' )
                            iv_stat    = 'NOPR'
                            iv_defects = `F002/O001,F002/O001,F002/O003`
                  CHANGING  cs_qm      = result ).
    qm_notif_add( EXPORTING is_qmel    = VALUE #( qmnum = '000200000006' qmart = 'Q2' qmtxt = 'Packaging of sealing rings damaged'
                                                  priok = '4' erdat = '20261125' qmdat = '20261125' ltrmn = '20261209'
                                                  matnr = 'SEAL-40' charg = 'L2611-02' lifnum = '0000100001'
                                                  rkmng = 1 mgein = 'KAR' )
                            iv_stat    = 'NOPR'
                            iv_defects = `F006/O004`
                  CHANGING  cs_qm      = result ).
    qm_notif_add( EXPORTING is_qmel    = VALUE #( qmnum = '000200000007' qmart = 'Q3' qmtxt = 'Burr at cross bore'
                                                  priok = '3' erdat = '20261126' qmdat = '20261126' ltrmn = '20261210'
                                                  matnr = 'SHAFT-20' charg = 'B2610' prueflos = '040000000110'
                                                  rkmng = 4 mgein = 'ST' )
                            iv_stat    = 'NOPR'
                            iv_defects = `F003/O002,F001/O002`
                  CHANGING  cs_qm      = result ).
    qm_notif_add( EXPORTING is_qmel    = VALUE #( qmnum = '000200000008' qmart = 'Q3' qmtxt = 'Discoloration after hardening'
                                                  priok = '4' erdat = '20261128' qmdat = '20261128' ltrmn = '20261212'
                                                  matnr = 'SHAFT-20' charg = 'B2611' prueflos = '040000000111'
                                                  rkmng = 3 mgein = 'ST' )
                            iv_stat    = 'NOPR'
                            iv_defects = `F004/O001`
                  CHANGING  cs_qm      = result ).
    qm_notif_add( EXPORTING is_qmel    = VALUE #( qmnum = '000200000009' qmart = 'Q2' qmtxt = 'Some sealing rings too hard'
                                                  priok = '2' erdat = '20261202' qmdat = '20261202' ltrmn = '20261209'
                                                  matnr = 'SEAL-40' charg = 'L2611-77' lifnum = '0000100001'
                                                  prueflos = '010000000201' rkmng = 40 mgein = 'ST' )
                            iv_stat    = 'OSNO'
                            iv_defects = `F002/O004`
                  CHANGING  cs_qm      = result ).
    qm_notif_add( EXPORTING is_qmel    = VALUE #( qmnum = '000200000010' qmart = 'Q3' qmtxt = 'Diameter drifting, tool wear'
                                                  priok = '1' erdat = '20261203' qmdat = '20261203' ltrmn = '20261205'
                                                  matnr = 'SHAFT-20' charg = 'B2610' prueflos = '040000000110'
                                                  rkmng = 25 mgein = 'ST' )
                            iv_stat    = 'OSNO'
                            iv_defects = `F002/O001,F001/O001`
                  CHANGING  cs_qm      = result ).
    qm_notif_add( EXPORTING is_qmel    = VALUE #( qmnum = '000200000011' qmart = 'Q2' qmtxt = 'Housing bore too tight'
                                                  priok = '3' erdat = '20261203' qmdat = '20261203' ltrmn = '20261217'
                                                  matnr = 'HOUSING-AL' charg = 'L2612-03' lifnum = '0000100002'
                                                  prueflos = '010000000202' rkmng = 5 mgein = 'ST' )
                            iv_stat    = 'OSNO'
                            iv_defects = `F002/O002`
                  CHANGING  cs_qm      = result ).
    qm_notif_add( EXPORTING is_qmel    = VALUE #( qmnum = '000200000012' qmart = 'Q3' qmtxt = 'Scratch from transport container'
                                                  priok = '4' erdat = '20261204' qmdat = '20261204' ltrmn = '20261218'
                                                  matnr = 'SHAFT-20' charg = 'B2611' rkmng = 2 mgein = 'ST' )
                            iv_stat    = 'OSNO'
                            iv_defects = `F001/O001`
                  CHANGING  cs_qm      = result ).

  ENDMETHOD.

  METHOD qm_initial_catalog.

    cs_qm-t_qaica = VALUE #(
      ( katalogart = '3' codegruppe = 'QM-UD' kurztextgr = 'Usage decision'
        code = 'A1' kurztextcd = 'Accept' bewertung = 'A' )
      ( katalogart = '3' codegruppe = 'QM-UD' kurztextgr = 'Usage decision'
        code = 'A2' kurztextcd = 'Accept with deviation' bewertung = 'A' )
      ( katalogart = '3' codegruppe = 'QM-UD' kurztextgr = 'Usage decision'
        code = 'R1' kurztextcd = 'Rejection' bewertung = 'R' )
      ( katalogart = '3' codegruppe = 'QM-UD' kurztextgr = 'Usage decision'
        code = 'R2' kurztextcd = 'Rejection, rework' bewertung = 'R' )
      ( katalogart = '9' codegruppe = 'QM-DEF' kurztextgr = 'Defect types, mechanical'
        code = 'F001' kurztextcd = 'Scratch' fehlklasse = '03' )
      ( katalogart = '9' codegruppe = 'QM-DEF' kurztextgr = 'Defect types, mechanical'
        code = 'F002' kurztextcd = 'Dimensional deviation' fehlklasse = '02' )
      ( katalogart = '9' codegruppe = 'QM-DEF' kurztextgr = 'Defect types, mechanical'
        code = 'F003' kurztextcd = 'Burr' fehlklasse = '03' )
      ( katalogart = '9' codegruppe = 'QM-DEF' kurztextgr = 'Defect types, mechanical'
        code = 'F004' kurztextcd = 'Discoloration' fehlklasse = '03' )
      ( katalogart = '9' codegruppe = 'QM-DEF' kurztextgr = 'Defect types, mechanical'
        code = 'F005' kurztextcd = 'Shrink hole' fehlklasse = '01' )
      ( katalogart = '9' codegruppe = 'QM-DEF' kurztextgr = 'Defect types, mechanical'
        code = 'F006' kurztextcd = 'Packaging damaged' fehlklasse = '03' )
      ( katalogart = 'E' codegruppe = 'QM-LOC' kurztextgr = 'Defect locations'
        code = 'O001' kurztextcd = 'Surface' )
      ( katalogart = 'E' codegruppe = 'QM-LOC' kurztextgr = 'Defect locations'
        code = 'O002' kurztextcd = 'Bore' )
      ( katalogart = 'E' codegruppe = 'QM-LOC' kurztextgr = 'Defect locations'
        code = 'O003' kurztextcd = 'Thread' )
      ( katalogart = 'E' codegruppe = 'QM-LOC' kurztextgr = 'Defect locations'
        code = 'O004' kurztextcd = 'Sealing surface' ) ).

    " the selected sets of the coded characteristics of plant 1000
    cs_qm-t_qpac = VALUE #( werks = '1000' katalogart = '1'
      ( auswahlmge = 'QM-VIS' codegruppe = 'QM-VIS' code = '01' bewertung = 'A' kurztext = 'No visible defects' )
      ( auswahlmge = 'QM-VIS' codegruppe = 'QM-VIS' code = '02' bewertung = 'R' fehlklasse = '03' kurztext = 'Scratches' )
      ( auswahlmge = 'QM-VIS' codegruppe = 'QM-VIS' code = '03' bewertung = 'R' fehlklasse = '01' kurztext = 'Shrink holes' )
      ( auswahlmge = 'QM-PACK' codegruppe = 'QM-PACK' code = '01' bewertung = 'A' kurztext = 'Intact' )
      ( auswahlmge = 'QM-PACK' codegruppe = 'QM-PACK' code = '02' bewertung = 'R' fehlklasse = '03' kurztext = 'Damaged' ) ).

  ENDMETHOD.

  METHOD qm_lot_add.

    " a scatter in sixths of the tolerance - its mean is 0
    CONSTANTS lc_noise TYPE string VALUE `3,-6,9,-2,1,-10,5,7,-4,0,-8,4,11,-3,2,-7,6,-1,8,-5`.
    DATA lv_value TYPE decfloat34.
    DATA lv_round TYPE p LENGTH 16 DECIMALS 4.
    DATA lv_index TYPE i.

    SPLIT lc_noise AT `,` INTO TABLE DATA(lt_noise).
    DATA(ls_qals) = is_qals.
    INSERT ls_qals INTO TABLE cs_qm-t_qals.

    LOOP AT it_qamv INTO DATA(ls_qamv).
      ls_qamv-prueflos = ls_qals-prueflos.
      INSERT ls_qamv INTO TABLE cs_qm-t_qamv.
      IF ls_qamv-katab1 IS NOT INITIAL.
        " a coded characteristic has no measured values
        CONTINUE.
      ENDIF.
      DO iv_measured TIMES.
        " a different part of the scatter per lot and characteristic
        lv_index = ( ( ls_qals-prueflos MOD 7 ) * 5 + ls_qamv-merknr DIV 10 * 3 + sy-index ) MOD lines( lt_noise ) + 1.
        lv_value = ls_qamv-sollwert + ( ls_qamv-toleranzob - ls_qamv-toleranzun ) / 6
                   * ( iv_drift + CONV decfloat34( lt_noise[ lv_index ] ) / 10 ).
        lv_round = round( val = lv_value
                          dec = ls_qamv-stellen ).
        INSERT VALUE #( prueflos   = ls_qals-prueflos
                        vorglfnr   = ls_qamv-vorglfnr
                        merknr     = ls_qamv-merknr
                        detailerg  = sy-index
                        messwert   = lv_round
                        mbewertg   = COND #( WHEN lv_round > ls_qamv-toleranzob OR lv_round < ls_qamv-toleranzun
                                             THEN 'R' ELSE 'A' )
                        pruefer    = ls_qals-ersteller
                        pruefdatuv = ls_qals-enstehdat + 1
                        pruefzeitv = '100000' ) INTO TABLE cs_qm-t_qase.
      ENDDO.
    ENDLOOP.

    IF iv_ud_code IS NOT INITIAL.
      READ TABLE cs_qm-t_qaica INTO DATA(ls_code) WITH KEY katalogart = '3' code = iv_ud_code.
      INSERT VALUE #( prueflos   = ls_qals-prueflos
                      kzart      = 'L'
                      zaehler    = '000001'
                      vkatart    = '3'
                      vwerks     = ls_qals-werk
                      vauswahlmg = 'QM-UD'
                      vcodegrp   = 'QM-UD'
                      vcode      = iv_ud_code
                      vbewertung = ls_code-bewertung
                      vname      = ls_qals-ersteller
                      vdatum     = ls_qals-enstehdat + 2
                      vezeiterf  = '140000' ) INTO TABLE cs_qm-t_qave.
      LOOP AT cs_qm-t_qals ASSIGNING FIELD-SYMBOL(<ls_qals>) WHERE prueflos = ls_qals-prueflos.
        <ls_qals>-stat35   = 'X'.
        <ls_qals>-insmk    = ''.
        <ls_qals>-lmenge01 = <ls_qals>-losmenge - <ls_qals>-gesstichpr.
        <ls_qals>-lmenge03 = <ls_qals>-gesstichpr.
      ENDLOOP.
    ENDIF.

  ENDMETHOD.

  METHOD qm_notif_add.

    DATA lv_key TYPE n LENGTH 4.

    DATA(ls_qmel) = is_qmel.
    ls_qmel-mawerk = '1000'.
    ls_qmel-objnr  = |QM{ ls_qmel-qmnum }|.
    ls_qmel-ernam  = COND #( WHEN ls_qmel-qmart = 'Q2' THEN 'GOODSRECEIPT' ELSE 'INSPECTOR' ).
    ls_qmel-qmnam  = ls_qmel-ernam.
    ls_qmel-mzeit  = '080000'.
    INSERT ls_qmel INTO TABLE cs_qm-t_qmel.
    INSERT VALUE #( qmnum = ls_qmel-qmnum
                    stat  = iv_stat ) INTO TABLE cs_qm-t_status.

    SPLIT iv_defects AT `,` INTO TABLE DATA(lt_defect).
    LOOP AT lt_defect INTO DATA(lv_defect).
      SPLIT lv_defect AT `/` INTO DATA(lv_code) DATA(lv_place).
      READ TABLE cs_qm-t_qaica INTO DATA(ls_code) WITH KEY katalogart = '9' code = lv_code.
      READ TABLE cs_qm-t_qaica INTO DATA(ls_place) WITH KEY katalogart = 'E' code = lv_place.
      lv_key = lv_key + 1.
      INSERT VALUE #( notif_no     = ls_qmel-qmnum
                      item_key     = lv_key
                      item_sort_no = lv_key
                      descript     = ls_code-kurztextcd
                      d_cat_typ    = '9'
                      d_codegrp    = ls_code-codegruppe
                      d_code       = ls_code-code
                      dl_cat_typ   = 'E'
                      dl_codegrp   = ls_place-codegruppe
                      dl_code      = ls_place-code
                      stxt_grpcd   = ls_code-kurztextgr
                      txt_probcd   = ls_code-kurztextcd
                      txt_grpcd    = ls_place-kurztextgr
                      txt_objptcd  = ls_place-kurztextcd
                      created_by   = ls_qmel-ernam
                      created_date = ls_qmel-erdat ) INTO TABLE cs_qm-t_item.
    ENDLOOP.

  ENDMETHOD.

  METHOD co_get.

    IF mv_co_loaded = abap_false.
      TRY.
          zabaputil_cl_util_util_db=>load_by_handle(
            EXPORTING uname   = zabaputil_cl_util_util_context=>context_get_user_tech( )
                      handle  = c_handle
                      handle2 = `CO`
            IMPORTING result  = ms_co ).
        CATCH cx_root.
          " nothing stored, or no table: the initial data
          ms_co = co_initial( ).
      ENDTRY.
      mv_co_loaded = abap_true.
    ENDIF.
    result = ms_co.

  ENDMETHOD.

  METHOD co_set.

    ms_co = is_co.
    mv_co_loaded = abap_true.
    IF iv_commit = abap_true.
      TRY.
          zabaputil_cl_util_util_db=>save( uname   = zabaputil_cl_util_util_context=>context_get_user_tech( )
                                           handle  = c_handle
                                           handle2 = `CO`
                                           data    = ms_co ).
        CATCH cx_root.
          " no table: the data stay in memory
          RETURN.
      ENDTRY.
    ENDIF.

  ENDMETHOD.

  METHOD co_total_add.

    FIELD-SYMBOLS <ls_cosp>   TYPE zabaputil_if_bus_co_cctr=>ty_s_cosp.
    FIELD-SYMBOLS <lv_amount> TYPE any.

    IF iv_period < 1 OR iv_period > 12.
      RETURN.
    ENDIF.

    DATA(ls_key) = VALUE zabaputil_if_bus_co_cctr=>ty_s_cosp( objnr = iv_objnr
                                                             gjahr = iv_gjahr
                                                             wrttp = iv_wrttp
                                                             versn = iv_versn
                                                             kstar = iv_kstar
                                                             twaer = 'EUR' ).
    READ TABLE cs_co-t_cosp ASSIGNING <ls_cosp> WITH KEY objnr = ls_key-objnr
                                                         gjahr = ls_key-gjahr
                                                         wrttp = ls_key-wrttp
                                                         versn = ls_key-versn
                                                         kstar = ls_key-kstar.
    IF sy-subrc <> 0.
      INSERT ls_key INTO TABLE cs_co-t_cosp ASSIGNING <ls_cosp>.
    ENDIF.
    ASSIGN COMPONENT |WKG{ iv_period WIDTH = 3 ALIGN = RIGHT PAD = `0` }| OF STRUCTURE <ls_cosp> TO <lv_amount>.
    IF sy-subrc = 0.
      <lv_amount> = <lv_amount> + iv_amount.
    ENDIF.

  ENDMETHOD.

  METHOD co_initial.

    result-t_csks = VALUE #( kokrs = c_co_kokrs bukrs = '1000' gsber = '1000' waers = 'EUR'
                             datab = '20200101' datbi = '99991231' khinr = 'H1000'
      ( kostl = '0000004100' kosar = 'F' prctr = '0000001000' verak = 'Head of production'
        ktext = 'Production'      ltext = 'Production hall 1' )
      ( kostl = '0000004200' kosar = 'H' prctr = '0000001000' verak = 'Head of engineering'
        ktext = 'Maintenance' ltext = 'Maintenance and engineering' )
      ( kostl = '0000004300' kosar = 'H' prctr = '0000001000' verak = 'Head of quality'
        ktext = 'Quality'       ltext = 'Quality assurance' )
      ( kostl = '0000004400' kosar = 'H' prctr = '0000001000' verak = 'Head of logistics'
        ktext = 'Warehouse'          ltext = 'Warehouse and logistics' )
      ( kostl = '0000004500' kosar = 'H' prctr = '0000009000' verak = 'Head of IT'
        ktext = 'IT service'     ltext = 'IT service and applications' )
      ( kostl = '0000004600' kosar = 'H' prctr = '0000009000' verak = 'Head of engineering'
        ktext = 'Energy'        ltext = 'Energy supply' )
      ( kostl = '0000004700' kosar = 'V' prctr = '0000009000' verak = 'Commercial mgmt'
        ktext = 'Administration'     ltext = 'Commercial administration' ) ).

    result-t_csku = VALUE #( kokrs = c_co_kokrs
      ( kstar = '0000403000' katyp = '01' ktext = 'Auxiliary supplies'      ltext = 'Auxiliary and operating supplies' )
      ( kstar = '0000417000' katyp = '01' ktext = 'External services'  ltext = 'Purchased services' )
      ( kstar = '0000420000' katyp = '01' ktext = 'Wages'            ltext = 'Wages' )
      ( kstar = '0000430000' katyp = '01' ktext = 'Salaries'         ltext = 'Salaries' )
      ( kstar = '0000440000' katyp = '01' ktext = 'Social security'    ltext = 'Statutory social security' )
      ( kstar = '0000470000' katyp = '01' ktext = 'Rent'            ltext = 'Rent and leases' )
      ( kstar = '0000471000' katyp = '01' ktext = 'Energy'          ltext = 'Electricity, gas and water' )
      ( kstar = '0000473000' katyp = '01' ktext = 'Ext. maintenance'   ltext = 'Third-party maintenance' )
      ( kstar = '0000476000' katyp = '01' ktext = 'Office and software' ltext = 'Office supplies and software' )
      ( kstar = '0000481000' katyp = '01' ktext = 'Depreciation'   ltext = 'Depreciation of fixed assets' )
      ( kstar = '0000940000' katyp = '43' ktext = 'Alloc. IT hours'   ltext = 'Activity allocation IT hours' )
      ( kstar = '0000941000' katyp = '43' ktext = 'Alloc. energy'      ltext = 'Activity allocation energy' )
      ( kstar = '0000942000' katyp = '43' ktext = 'Alloc. repairs'    ltext = 'Activity allocation repair hours' )
      ( kstar = '0000943000' katyp = '43' ktext = 'Alloc. machines'    ltext = 'Activity allocation machine hours' ) ).

    result-t_price = VALUE #( co_area = c_co_kokrs fisc_year = c_co_gjahr currency = 'EUR' price_unit = 1
      ( costcenter = '0000004500' acttype = 'ITSTD'  acttype_text = 'IT hour'       activityun = 'H'
        price = '85.00'  alloc_cost_elem = '0000940000' )
      ( costcenter = '0000004600' acttype = 'POWER'  acttype_text = 'Electricity'           activityun = 'KWH'
        price = '0.21'   alloc_cost_elem = '0000941000' )
      ( costcenter = '0000004200' acttype = 'REPSTD' acttype_text = 'Repair hour' activityun = 'H'
        price = '72.00'  alloc_cost_elem = '0000942000' )
      ( costcenter = '0000004100' acttype = 'MACH'  acttype_text = 'Machine hour' activityun = 'H'
        price = '120.00' alloc_cost_elem = '0000943000' ) ).

    co_initial_totals( CHANGING cs_co = result ).
    co_initial_orders( CHANGING cs_co = result ).

  ENDMETHOD.

  METHOD co_initial_totals.

    TYPES:
      BEGIN OF ty_s_base,
        kostl TYPE c LENGTH 10,
        kstar TYPE c LENGTH 10,
        base  TYPE zabaputil_if_bus_co_cctr=>ty_amount,
      END OF ty_s_base.
    TYPES ty_t_base TYPE STANDARD TABLE OF ty_s_base WITH EMPTY KEY.
    TYPES:
      BEGIN OF ty_s_flow,
        sender   TYPE c LENGTH 10,
        receiver TYPE c LENGTH 10,
        kstar    TYPE c LENGTH 10,
        base     TYPE zabaputil_if_bus_co_cctr=>ty_amount,
      END OF ty_s_flow.
    TYPES ty_t_flow TYPE STANDARD TABLE OF ty_s_flow WITH EMPTY KEY.
    DATA lt_season TYPE STANDARD TABLE OF i WITH EMPTY KEY.
    DATA lv_plan   TYPE zabaputil_if_bus_co_cctr=>ty_amount.
    DATA lv_actual TYPE zabaputil_if_bus_co_cctr=>ty_amount.
    DATA lv_dev    TYPE i.
    DATA lv_period TYPE i.
    DATA lv_index  TYPE i.

    " the monthly plan of the primary costs per cost center
    DATA(lt_base) = VALUE ty_t_base(
      ( kostl = '0000004100' kstar = '0000403000' base = 18000 )
      ( kostl = '0000004100' kstar = '0000420000' base = 95000 )
      ( kostl = '0000004100' kstar = '0000440000' base = 19000 )
      ( kostl = '0000004100' kstar = '0000470000' base = 12000 )
      ( kostl = '0000004100' kstar = '0000471000' base = 22000 )
      ( kostl = '0000004100' kstar = '0000481000' base = 30000 )
      ( kostl = '0000004200' kstar = '0000403000' base = 4000 )
      ( kostl = '0000004200' kstar = '0000420000' base = 38000 )
      ( kostl = '0000004200' kstar = '0000440000' base = 7600 )
      ( kostl = '0000004200' kstar = '0000473000' base = 9000 )
      ( kostl = '0000004200' kstar = '0000481000' base = 3500 )
      ( kostl = '0000004300' kstar = '0000403000' base = 1500 )
      ( kostl = '0000004300' kstar = '0000420000' base = 26000 )
      ( kostl = '0000004300' kstar = '0000440000' base = 5200 )
      ( kostl = '0000004300' kstar = '0000481000' base = 2500 )
      ( kostl = '0000004400' kstar = '0000420000' base = 41000 )
      ( kostl = '0000004400' kstar = '0000440000' base = 8200 )
      ( kostl = '0000004400' kstar = '0000470000' base = 9000 )
      ( kostl = '0000004400' kstar = '0000471000' base = 3500 )
      ( kostl = '0000004400' kstar = '0000481000' base = 6000 )
      ( kostl = '0000004500' kstar = '0000430000' base = 32000 )
      ( kostl = '0000004500' kstar = '0000440000' base = 6400 )
      ( kostl = '0000004500' kstar = '0000476000' base = 14000 )
      ( kostl = '0000004500' kstar = '0000481000' base = 5000 )
      ( kostl = '0000004600' kstar = '0000420000' base = 6000 )
      ( kostl = '0000004600' kstar = '0000440000' base = 1200 )
      ( kostl = '0000004600' kstar = '0000471000' base = 31000 )
      ( kostl = '0000004600' kstar = '0000481000' base = 4000 )
      ( kostl = '0000004700' kstar = '0000430000' base = 54000 )
      ( kostl = '0000004700' kstar = '0000440000' base = 10800 )
      ( kostl = '0000004700' kstar = '0000470000' base = 7000 )
      ( kostl = '0000004700' kstar = '0000476000' base = 3000 ) ).

    " the activities allocated every month: IT hours, electricity, repair hours - by value
    DATA(lt_flow) = VALUE ty_t_flow(
      ( sender = '0000004500' receiver = '0000004100' kstar = '0000940000' base = 3400 )
      ( sender = '0000004500' receiver = '0000004200' kstar = '0000940000' base = 1700 )
      ( sender = '0000004500' receiver = '0000004300' kstar = '0000940000' base = 1275 )
      ( sender = '0000004500' receiver = '0000004400' kstar = '0000940000' base = 2125 )
      ( sender = '0000004500' receiver = '0000004700' kstar = '0000940000' base = 5100 )
      ( sender = '0000004600' receiver = '0000004100' kstar = '0000941000' base = 12600 )
      ( sender = '0000004600' receiver = '0000004200' kstar = '0000941000' base = 1680 )
      ( sender = '0000004600' receiver = '0000004400' kstar = '0000941000' base = 2520 )
      ( sender = '0000004600' receiver = '0000004700' kstar = '0000941000' base = 1050 )
      ( sender = '0000004200' receiver = '0000004100' kstar = '0000942000' base = 8640 )
      ( sender = '0000004200' receiver = '0000004400' kstar = '0000942000' base = 2160 ) ).

    " energy is used more in winter - percent of the monthly plan, January first
    lt_season = VALUE #( ( 130 ) ( 125 ) ( 110 ) ( 95 ) ( 85 ) ( 80 ) ( 80 ) ( 80 ) ( 90 ) ( 100 ) ( 115 ) ( 130 ) ).

    LOOP AT lt_base INTO DATA(ls_base).
      lv_index = sy-tabix.
      DATA(lv_objnr) = |KS{ c_co_kokrs }{ ls_base-kostl }|.
      DO 12 TIMES.
        lv_period = sy-index.
        lv_plan = ls_base-base.
        IF ls_base-kstar = '0000471000'.
          lv_plan = lv_plan * lt_season[ lv_period ] / 100.
        ENDIF.
        co_total_add( EXPORTING iv_objnr  = lv_objnr
                                iv_gjahr  = c_co_gjahr
                                iv_wrttp  = '01'
                                iv_kstar  = ls_base-kstar
                                iv_period = lv_period
                                iv_amount = lv_plan
                      CHANGING  cs_co     = cs_co ).
        " the actual up to November: a few percent around the plan, and what the year brought
        IF lv_period > 11.
          CONTINUE.
        ENDIF.
        lv_dev = ( lv_period * 7 + lv_index * 13 ) MOD 9 - 4.
        IF ls_base-kstar = '0000471000' AND lv_period >= 6.
          " the energy prices rose in the summer
          lv_dev = lv_dev + 15.
        ELSEIF ls_base-kostl = '0000004200' AND ls_base-kstar = '0000473000'
            AND ( lv_period = 3 OR lv_period = 4 OR lv_period = 9 ).
          " two compressors failed, repaired by the manufacturer
          lv_dev = lv_dev + 60.
        ELSEIF ls_base-kostl = '0000004100' AND ls_base-kstar = '0000403000'.
          lv_dev = lv_dev - 8.
        ELSEIF ls_base-kostl = '0000004400' AND ls_base-kstar = '0000420000' AND lv_period >= 10.
          " overtime in the peak season
          lv_dev = lv_dev + 12.
        ELSEIF ls_base-kostl = '0000004500' AND ls_base-kstar = '0000476000'.
          " licences cheaper than planned
          lv_dev = lv_dev - 15.
        ELSEIF ls_base-kstar = '0000430000' AND lv_period >= 7.
          " the new collective agreement
          lv_dev = lv_dev + 5.
        ENDIF.
        lv_actual = round( val = lv_plan * ( 100 + lv_dev ) / 100
                           dec = 0 ).
        co_total_add( EXPORTING iv_objnr  = lv_objnr
                                iv_gjahr  = c_co_gjahr
                                iv_wrttp  = '04'
                                iv_kstar  = ls_base-kstar
                                iv_period = lv_period
                                iv_amount = lv_actual
                      CHANGING  cs_co     = cs_co ).
      ENDDO.
    ENDLOOP.

    LOOP AT lt_flow INTO DATA(ls_flow).
      lv_index = sy-tabix.
      DO 12 TIMES.
        lv_period = sy-index.
        lv_plan = ls_flow-base.
        IF ls_flow-kstar = '0000941000'.
          lv_plan = lv_plan * lt_season[ lv_period ] / 100.
        ENDIF.
        lv_actual = round( val = lv_plan * ( 100 + ( lv_period * 5 + lv_index * 3 ) MOD 11 - 5 ) / 100
                           dec = 0 ).
        DO 2 TIMES.
          " the receiver is debited, the sender credited
          DATA(lv_kostl) = COND #( WHEN sy-index = 1 THEN ls_flow-receiver ELSE ls_flow-sender ).
          DATA(lv_sign) = COND i( WHEN sy-index = 1 THEN 1 ELSE -1 ).
          co_total_add( EXPORTING iv_objnr  = |KS{ c_co_kokrs }{ lv_kostl }|
                                  iv_gjahr  = c_co_gjahr
                                  iv_wrttp  = '01'
                                  iv_kstar  = ls_flow-kstar
                                  iv_period = lv_period
                                  iv_amount = lv_sign * lv_plan
                        CHANGING  cs_co     = cs_co ).
          IF lv_period <= 11.
            co_total_add( EXPORTING iv_objnr  = |KS{ c_co_kokrs }{ lv_kostl }|
                                    iv_gjahr  = c_co_gjahr
                                    iv_wrttp  = '04'
                                    iv_kstar  = ls_flow-kstar
                                    iv_period = lv_period
                                    iv_amount = lv_sign * lv_actual
                          CHANGING  cs_co     = cs_co ).
          ENDIF.
        ENDDO.
      ENDDO.
    ENDLOOP.

  ENDMETHOD.

  METHOD co_initial_orders.

    cs_co-t_order = VALUE #( co_area = c_co_kokrs comp_code = '1000' bus_area = '1000' plant = '1000'
                             currency = 'EUR' objectclass = 'OC' entered_by = 'CONTROLLER'
      ( order = '000000400101' order_type = '0100' order_name = 'Trade fair presence spring 2027'
        respcctr = '0000004700' profit_ctr = '0000009000' person_resp = 'Head of marketing'
        estimated_costs = 115000 application_date = '20260915' enter_date = '20260915'
        pln_release = '20260930' date_release = '20261001' date_work_begins = '20261001'
        date_work_ends = '20270331' pln_completion = '20270331' pln_close = '20270430' )
      ( order = '000000400102' order_type = '0600' order_name = 'Conversion hall 2'
        respcctr = '0000004400' profit_ctr = '0000001000' person_resp = 'Head of logistics'
        estimated_costs = 440000 application_date = '20260301' enter_date = '20260301'
        pln_release = '20260401' date_release = '20260407' date_work_begins = '20260415'
        date_work_ends = '20261130' pln_completion = '20261215' pln_close = '20270131' )
      ( order = '000000400103' order_type = '0100' order_name = 'Introduction of shift planning'
        respcctr = '0000004500' profit_ctr = '0000009000' person_resp = 'Head of IT'
        estimated_costs = 82000 application_date = '20260501' enter_date = '20260501'
        pln_release = '20260601' date_release = '20260603' date_work_begins = '20260615'
        date_work_ends = '20261231' pln_completion = '20270115' pln_close = '20270228' )
      ( order = '000000400104' order_type = '0100' order_name = 'Compressor service 2026'
        respcctr = '0000004200' profit_ctr = '0000001000' person_resp = 'Head of engineering'
        estimated_costs = 58000 application_date = '20260110' enter_date = '20260110'
        pln_release = '20260201' date_release = '20260202' date_work_begins = '20260201'
        date_work_ends = '20261031' pln_completion = '20261031' date_completion = '20261103'
        pln_close = '20261231' )
      ( order = '000000400105' order_type = '0100' order_name = 'Occupational safety training'
        respcctr = '0000004300' profit_ctr = '0000001000' person_resp = 'Head of quality'
        estimated_costs = 24000 application_date = '20261120' enter_date = '20261120'
        pln_release = '20261215' date_work_begins = '20270101' date_work_ends = '20270630'
        pln_completion = '20270630' pln_close = '20270731' )
      ( order = '000000400106' order_type = '0100' order_name = 'Energy audit 2026'
        respcctr = '0000004600' profit_ctr = '0000009000' person_resp = 'Head of engineering'
        estimated_costs = 18000 application_date = '20260201' enter_date = '20260201'
        pln_release = '20260215' date_release = '20260216' date_work_begins = '20260301'
        date_work_ends = '20260630' pln_completion = '20260715' date_completion = '20260710'
        pln_close = '20260831' date_close = '20260905' ) ).

    cs_co-t_bpge = VALUE #( wrttp = '41' versn = '000' vorga = 'KBUD' twaer = 'EUR'
      ( objnr = 'OR000000400101' wtges = 120000 )
      ( objnr = 'OR000000400102' wtges = 450000 )
      ( objnr = 'OR000000400103' wtges = 85000 )
      ( objnr = 'OR000000400104' wtges = 60000 )
      ( objnr = 'OR000000400105' wtges = 25000 )
      ( objnr = 'OR000000400106' wtges = 18000 ) ).

    " the plan of every order, and the commitments of the purchase orders still open
    cs_co-belnr = 100000.
    LOOP AT cs_co-t_order INTO DATA(ls_order).
      cs_co-belnr = cs_co-belnr + 1.
      INSERT VALUE #( kokrs  = c_co_kokrs
                      belnr  = |{ cs_co-belnr WIDTH = 10 ALIGN = RIGHT PAD = `0` }|
                      buzei  = '001'
                      objnr  = |OR{ ls_order-order }|
                      gjahr  = ls_order-enter_date(4)
                      perio  = ls_order-enter_date+4(2)
                      budat  = ls_order-enter_date
                      wrttp  = '01'
                      versn  = '000'
                      kstar  = '0000417000'
                      wkgbtr = ls_order-estimated_costs
                      twaer  = 'EUR'
                      sgtxt  = 'Plan' ) INTO TABLE cs_co-t_coep.
    ENDLOOP.
    cs_co-t_coep = VALUE #( BASE cs_co-t_coep kokrs = c_co_kokrs buzei = '001' gjahr = '2026' perio = '011'
                            wrttp = '22' versn = '000' twaer = 'EUR'
      ( belnr = '4500000811' objnr = 'OR000000400101' budat = '20261112' kstar = '0000417000'
        wkgbtr = 22000 sgtxt = 'PO booth construction' )
      ( belnr = '4500000795' objnr = 'OR000000400102' budat = '20261105' kstar = '0000417000'
        wkgbtr = 35000 sgtxt = 'PO electrical installation' )
      ( belnr = '4500000820' objnr = 'OR000000400103' budat = '20261118' kstar = '0000476000'
        wkgbtr = 9000 sgtxt = 'PO licenses' ) ).

    co_order_costs_add( EXPORTING iv_aufnr = '000000400101'
                                  iv_from  = '20261001'
                                  iv_to    = '20261204'
                                  iv_total = 38400
                                  it_kstar = VALUE #( ( `0000417000` ) ( `0000476000` ) )
                        CHANGING  cs_co    = cs_co ).
    co_order_costs_add( EXPORTING iv_aufnr = '000000400102'
                                  iv_from  = '20260415'
                                  iv_to    = '20261130'
                                  iv_total = 431500
                                  it_kstar = VALUE #( ( `0000417000` ) ( `0000403000` ) ( `0000420000` ) )
                        CHANGING  cs_co    = cs_co ).
    co_order_costs_add( EXPORTING iv_aufnr = '000000400103'
                                  iv_from  = '20260615'
                                  iv_to    = '20261204'
                                  iv_total = 52300
                                  it_kstar = VALUE #( ( `0000476000` ) ( `0000417000` ) ( `0000940000` ) )
                        CHANGING  cs_co    = cs_co ).
    co_order_costs_add( EXPORTING iv_aufnr = '000000400104'
                                  iv_from  = '20260201'
                                  iv_to    = '20261031'
                                  iv_total = 57800
                                  it_kstar = VALUE #( ( `0000473000` ) ( `0000403000` ) ( `0000942000` ) )
                        CHANGING  cs_co    = cs_co ).
    co_order_costs_add( EXPORTING iv_aufnr = '000000400106'
                                  iv_from  = '20260301'
                                  iv_to    = '20260630'
                                  iv_total = 17250
                                  it_kstar = VALUE #( ( `0000417000` ) )
                        CHANGING  cs_co    = cs_co ).

  ENDMETHOD.

  METHOD co_order_costs_add.

    DATA lt_date   TYPE STANDARD TABLE OF d WITH EMPTY KEY.
    DATA lv_date   TYPE d.
    DATA lv_year   TYPE i.
    DATA lv_month  TYPE i.
    DATA lv_amount TYPE zabaputil_if_bus_co_cctr=>ty_amount.
    DATA lv_rest   TYPE zabaputil_if_bus_co_cctr=>ty_amount.

    lv_year  = iv_from(4).
    lv_month = iv_from+4(2).
    DO 36 TIMES.
      DO 2 TIMES.
        lv_date = |{ lv_year WIDTH = 4 ALIGN = RIGHT PAD = `0` }{ lv_month WIDTH = 2 ALIGN = RIGHT PAD = `0` }| &&
                  COND string( WHEN sy-index = 1 THEN `10` ELSE `25` ).
        IF lv_date >= iv_from AND lv_date <= iv_to.
          INSERT lv_date INTO TABLE lt_date.
        ENDIF.
      ENDDO.
      lv_month = lv_month + 1.
      IF lv_month > 12.
        lv_month = 1.
        lv_year = lv_year + 1.
      ENDIF.
      IF |{ lv_year WIDTH = 4 ALIGN = RIGHT PAD = `0` }{ lv_month WIDTH = 2 ALIGN = RIGHT PAD = `0` }01| > iv_to.
        EXIT.
      ENDIF.
    ENDDO.
    IF lt_date IS INITIAL OR it_kstar IS INITIAL.
      RETURN.
    ENDIF.

    lv_amount = round( val = iv_total / lines( lt_date )
                       dec = 0 ).
    lv_rest = iv_total.
    LOOP AT lt_date INTO lv_date.
      DATA(lv_index) = sy-tabix.
      IF lv_index = lines( lt_date ).
        lv_amount = lv_rest.
      ENDIF.
      lv_rest = lv_rest - lv_amount.
      cs_co-belnr = cs_co-belnr + 1.
      INSERT VALUE #( kokrs  = c_co_kokrs
                      belnr  = |{ cs_co-belnr WIDTH = 10 ALIGN = RIGHT PAD = `0` }|
                      buzei  = '001'
                      objnr  = |OR{ iv_aufnr }|
                      gjahr  = lv_date(4)
                      perio  = lv_date+4(2)
                      budat  = lv_date
                      wrttp  = '04'
                      versn  = '000'
                      kstar  = it_kstar[ ( lv_index - 1 ) MOD lines( it_kstar ) + 1 ]
                      wkgbtr = lv_amount
                      twaer  = 'EUR'
                      sgtxt  = COND #( WHEN lv_date+6(2) = '10' THEN 'Invoice' ELSE 'Settlement of services' ) )
             INTO TABLE cs_co-t_coep.
    ENDLOOP.

  ENDMETHOD.


  METHOD wm_get.

    IF mv_wm_loaded = abap_false.
      TRY.
          zabaputil_cl_util_util_db=>load_by_handle(
            EXPORTING uname   = zabaputil_cl_util_util_context=>context_get_user_tech( )
                      handle  = c_handle
                      handle2 = `WM`
            IMPORTING result  = ms_wm ).
        CATCH cx_root.
          " nothing stored, or no table: the initial data
          ms_wm = wm_initial( ).
      ENDTRY.
      mv_wm_loaded = abap_true.
    ENDIF.
    result = ms_wm.

  ENDMETHOD.

  METHOD wm_set.

    ms_wm = is_wm.
    mv_wm_loaded = abap_true.
    IF iv_commit = abap_true.
      TRY.
          zabaputil_cl_util_util_db=>save( uname   = zabaputil_cl_util_util_context=>context_get_user_tech( )
                                           handle  = c_handle
                                           handle2 = `WM`
                                           data    = ms_wm ).
        CATCH cx_root.
          " no table: the data stay in memory
          RETURN.
      ENDTRY.
    ENDIF.

  ENDMETHOD.

  METHOD wm_initial.

    DATA ls_ltak TYPE zabaputil_if_bus_wm_to=>ty_s_ltak.

    DATA(ls_now) = zabaputil_cl_util_util_context=>time_get_utc_now( ).

    result-last_tanum = '0000000502'.
    result-last_tbnum = '0000000302'.

    " the high rack: one storage unit per bin
    wm_bin_add( EXPORTING iv_lgtyp = '001' iv_lgpla = '01-01-01' iv_maxle = 1 CHANGING cs_wm = result ).
    wm_bin_add( EXPORTING iv_lgtyp = '001' iv_lgpla = '01-01-02' iv_maxle = 1 CHANGING cs_wm = result ).
    wm_bin_add( EXPORTING iv_lgtyp = '001' iv_lgpla = '01-01-03' iv_maxle = 1 CHANGING cs_wm = result ).
    wm_bin_add( EXPORTING iv_lgtyp = '001' iv_lgpla = '01-02-01' iv_maxle = 1 CHANGING cs_wm = result ).
    wm_bin_add( EXPORTING iv_lgtyp = '001' iv_lgpla = '01-02-02' iv_maxle = 1 CHANGING cs_wm = result ).
    wm_bin_add( EXPORTING iv_lgtyp = '001' iv_lgpla = '01-02-03' iv_maxle = 1 CHANGING cs_wm = result ).
    " the shelves
    wm_bin_add( EXPORTING iv_lgtyp = '002' iv_lgpla = '02-01-01' CHANGING cs_wm = result ).
    wm_bin_add( EXPORTING iv_lgtyp = '002' iv_lgpla = '02-01-02' CHANGING cs_wm = result ).
    wm_bin_add( EXPORTING iv_lgtyp = '002' iv_lgpla = '02-01-03' CHANGING cs_wm = result ).
    wm_bin_add( EXPORTING iv_lgtyp = '002' iv_lgpla = '02-01-04' CHANGING cs_wm = result ).
    wm_bin_add( EXPORTING iv_lgtyp = '002' iv_lgpla = '02-02-01' iv_lgber = '002' CHANGING cs_wm = result ).
    wm_bin_add( EXPORTING iv_lgtyp = '002' iv_lgpla = '02-02-02' iv_lgber = '002' CHANGING cs_wm = result ).
    wm_bin_add( EXPORTING iv_lgtyp = '002' iv_lgpla = '02-02-03' iv_lgber = '002' CHANGING cs_wm = result ).
    " the production supply area of the assembly line
    wm_bin_add( EXPORTING iv_lgtyp = '100' iv_lgpla = 'SUPPLY-01' CHANGING cs_wm = result ).

    " the stock of inventory management in 1000 / 0001, on the bins
    wm_quant_add( EXPORTING iv_lgtyp = '001' iv_lgpla = '01-01-01' iv_matnr = 'P-100' iv_menge = 80 iv_meins = 'PC'
                            iv_lenum = '00000000001000000001' iv_days = 40
                  CHANGING  cs_wm    = result ).
    wm_quant_add( EXPORTING iv_lgtyp = '001' iv_lgpla = '01-01-02' iv_matnr = 'C-200' iv_charg = 'B2024001'
                            iv_menge = 200 iv_meins = 'KG' iv_lenum = '00000000001000000002' iv_days = 75
                  CHANGING  cs_wm    = result ).
    wm_quant_add( EXPORTING iv_lgtyp = '001' iv_lgpla = '01-01-03' iv_matnr = 'V-500' iv_menge = 200 iv_meins = 'PC'
                            iv_lenum = '00000000001000000003' iv_days = 30
                  CHANGING  cs_wm    = result ).
    wm_quant_add( EXPORTING iv_lgtyp = '001' iv_lgpla = '01-02-01' iv_matnr = 'V-500' iv_menge = 100 iv_meins = 'PC'
                            iv_lenum = '00000000001000000004' iv_days = 1
                  CHANGING  cs_wm    = result ).
    wm_quant_add( EXPORTING iv_lgtyp = '002' iv_lgpla = '02-01-01' iv_matnr = 'P-100' iv_menge = 40 iv_meins = 'PC'
                            iv_days = 12
                  CHANGING  cs_wm    = result ).
    wm_quant_add( EXPORTING iv_lgtyp = '002' iv_lgpla = '02-01-02' iv_matnr = 'P-100' iv_bestq = 'Q' iv_menge = 10
                            iv_meins = 'PC' iv_days = 3
                  CHANGING  cs_wm    = result ).
    wm_quant_add( EXPORTING iv_lgtyp = '002' iv_lgpla = '02-01-03' iv_matnr = 'V-500' iv_menge = 10 iv_meins = 'PC'
                            iv_days = 20
                  CHANGING  cs_wm    = result ).
    wm_quant_add( EXPORTING iv_lgtyp = '002' iv_lgpla = '02-01-03' iv_matnr = 'V-500' iv_bestq = 'S' iv_menge = 12
                            iv_meins = 'PC' iv_days = 20
                  CHANGING  cs_wm    = result ).
    wm_quant_add( EXPORTING iv_lgtyp = '002' iv_lgpla = '02-02-01' iv_matnr = 'C-200' iv_charg = 'B2024001'
                            iv_menge = '12.5' iv_meins = 'KG' iv_days = 60
                  CHANGING  cs_wm    = result ).
    wm_quant_add( EXPORTING iv_lgtyp = '002' iv_lgpla = '02-02-02' iv_matnr = 'C-200' iv_charg = 'B2024002'
                            iv_menge = 80 iv_meins = 'KG' iv_days = 25
                  CHANGING  cs_wm    = result ).
    wm_quant_add( EXPORTING iv_lgtyp = '002' iv_lgpla = '02-02-03' iv_matnr = 'M-700' iv_menge = 3 iv_meins = 'PC'
                            iv_days = 90
                  CHANGING  cs_wm    = result ).

    " yesterday's putaway of the storage unit on 01-02-01, confirmed
    ls_ltak = VALUE #( lgnum = c_wm_lgnum tanum = '0000000500' bwlvs = '101' trart = 'E' bdatu = ls_now-date - 1
                       bzeit = '141500' bname = 'WMUSER' kquit = abap_true qdatu = ls_now-date - 1 noitm = 1 ).
    INSERT ls_ltak INTO TABLE result-t_ltak.
    wm_to_item_add( EXPORTING is_ltap = VALUE #( tanum = '0000000500' tapos = '0001' matnr = 'V-500' meins = 'PC'
                                                 vltyp = '902' vlpla = '5000000188' vsolm = 100 vistm = 100
                                                 nltyp = '001' nlpla = '01-02-01' nsolm = 100 nistm = 100
                                                 nlenr = '00000000001000000004' pquit = abap_true
                                                 qdatu = ls_now-date - 1 qzeit = '143000' qname = 'WMUSER' )
                    CHANGING  cs_wm   = result ).

    " open: the replenishment of the shelf from the high rack
    ls_ltak = VALUE #( lgnum = c_wm_lgnum tanum = '0000000501' bwlvs = '319' trart = 'X' bdatu = ls_now-date
                       bzeit = '071000' bname = 'WMUSER' noitm = 1 ).
    INSERT ls_ltak INTO TABLE result-t_ltak.
    wm_to_item_add( EXPORTING is_ltap = VALUE #( tanum = '0000000501' tapos = '0001' matnr = 'P-100' meins = 'PC'
                                                 vltyp = '001' vlpla = '01-01-01' vsolm = 20
                                                 vlenr = '00000000001000000001'
                                                 nltyp = '002' nlpla = '02-01-01' nsolm = 20 )
                    CHANGING  cs_wm   = result ).
    " open: the supply of the assembly line, two items
    ls_ltak = VALUE #( lgnum = c_wm_lgnum tanum = '0000000502' bwlvs = '319' trart = 'X' bdatu = ls_now-date
                       bzeit = '073000' bname = 'WMUSER' betyp = 'F' benum = '1000123' noitm = 2 ).
    INSERT ls_ltak INTO TABLE result-t_ltak.
    wm_to_item_add( EXPORTING is_ltap = VALUE #( tanum = '0000000502' tapos = '0001' matnr = 'C-200' charg = 'B2024001'
                                                 meins = 'KG' vltyp = '002' vlpla = '02-02-01' vsolm = 10
                                                 nltyp = '100' nlpla = 'SUPPLY-01' nsolm = 10 )
                    CHANGING  cs_wm   = result ).
    wm_to_item_add( EXPORTING is_ltap = VALUE #( tanum = '0000000502' tapos = '0002' matnr = 'V-500' meins = 'PC'
                                                 vltyp = '002' vlpla = '02-01-03' vsolm = 6
                                                 nltyp = '100' nlpla = 'SUPPLY-01' nsolm = 6 )
                    CHANGING  cs_wm   = result ).

    " open requirements: the shelf 02-01-04 wants valves, the assembly line pumps
    result-t_ltbk = VALUE #(
      ( lgnum = c_wm_lgnum tbnum = '0000000301' trart = 'X' tbpri = '2' bname = 'WMUSER' bdatu = ls_now-date
        bzeit = '063000' bwlvs = '319' nltyp = '002' nlpla = '02-01-04' tbktx = 'Replenishment shelving' anzps = 1 )
      ( lgnum = c_wm_lgnum tbnum = '0000000302' trart = 'X' tbpri = '1' bname = 'WMUSER' bdatu = ls_now-date
        bzeit = '064500' betyp = 'F' benum = '1000123' bwlvs = '319' nltyp = '100' nlpla = 'SUPPLY-01'
        tbktx = 'Assembly staging' anzps = 1 ) ).
    result-t_ltbp = VALUE #(
      ( lgnum = c_wm_lgnum tbnum = '0000000301' tbpos = '0001' matnr = 'V-500' werks = c_wm_werks lgort = c_wm_lgort
        menge = 30 meins = 'PC' menga = 30 altme = 'PC' umrez = 1 umren = 1 )
      ( lgnum = c_wm_lgnum tbnum = '0000000302' tbpos = '0001' matnr = 'P-100' werks = c_wm_werks lgort = c_wm_lgort
        menge = 6 meins = 'PC' menga = 6 altme = 'PC' umrez = 1 umren = 1 ) ).

    " an active inventory of four shelves, to be counted: one item per quant, and one
    " for the empty shelf 02-01-04, which is to be confirmed empty
    result-t_link = VALUE #( ( lgnum = c_wm_lgnum ivnum = '0000000011' istat = 'N' nvers = '00' lgtyp = '002'
                               pdatu = ls_now-date irnum = 'INV-002' user_name = 'WMUSER' ) ).
    DATA(lv_ivpos) = 0.
    LOOP AT result-t_lagp INTO DATA(ls_inv_bin)
         WHERE lgtyp = '002' AND ( lgpla = '02-01-02' OR lgpla = '02-01-03' OR lgpla = '02-01-04' OR lgpla = '02-02-03' ).
      DATA(lv_quants) = 0.
      LOOP AT result-t_lqua INTO DATA(ls_inv_quant) WHERE lgtyp = ls_inv_bin-lgtyp AND lgpla = ls_inv_bin-lgpla.
        lv_ivpos = lv_ivpos + 1.
        lv_quants = lv_quants + 1.
        INSERT VALUE #( lgnum = c_wm_lgnum ivnum = '0000000011' ivpos = lv_ivpos lqnum = ls_inv_quant-lqnum
                        istat = 'N' nvers = '00' lgtyp = ls_inv_quant-lgtyp lgpla = ls_inv_quant-lgpla
                        matnr = ls_inv_quant-matnr werks = ls_inv_quant-werks charg = ls_inv_quant-charg
                        bestq = ls_inv_quant-bestq meins = ls_inv_quant-meins altme = ls_inv_quant-meins
                        umrez = 1 umren = 1 gesme = ls_inv_quant-gesme wdatu = ls_inv_quant-wdatu
                        lenum = ls_inv_quant-lenum lgort = ls_inv_quant-lgort irnum = 'INV-002' ) INTO TABLE result-t_linv.
      ENDLOOP.
      IF lv_quants = 0.
        lv_ivpos = lv_ivpos + 1.
        INSERT VALUE #( lgnum = c_wm_lgnum ivnum = '0000000011' ivpos = lv_ivpos istat = 'N' nvers = '00'
                        lgtyp = ls_inv_bin-lgtyp lgpla = ls_inv_bin-lgpla irnum = 'INV-002' ) INTO TABLE result-t_linv.
      ENDIF.
    ENDLOOP.

  ENDMETHOD.

  METHOD wm_bin_add.

    INSERT VALUE #( lgnum = c_wm_lgnum
                    lgtyp = iv_lgtyp
                    lgpla = iv_lgpla
                    lgber = iv_lgber
                    lptyp = COND #( WHEN iv_maxle > 0 THEN 'P1' ELSE 'F1' )
                    maxle = iv_maxle
                    maxqu = COND #( WHEN iv_maxle > 0 THEN 1 ELSE 9 )
                    kzler = abap_true
                    gewei = 'KG' ) INTO TABLE cs_wm-t_lagp.

  ENDMETHOD.

  METHOD wm_quant_add.

    DATA ls_lqua TYPE zabaputil_if_bus_wm_stock=>ty_s_lqua.

    DATA(lv_today) = zabaputil_cl_util_util_context=>time_get_utc_now( )-date.

    cs_wm-last_lqnum = cs_wm-last_lqnum + 1.
    ls_lqua-lgnum = c_wm_lgnum.
    ls_lqua-lqnum = cs_wm-last_lqnum.
    ls_lqua-matnr = iv_matnr.
    ls_lqua-werks = c_wm_werks.
    ls_lqua-lgort = c_wm_lgort.
    ls_lqua-charg = iv_charg.
    ls_lqua-bestq = iv_bestq.
    ls_lqua-lgtyp = iv_lgtyp.
    ls_lqua-lgpla = iv_lgpla.
    ls_lqua-meins = iv_meins.
    ls_lqua-gesme = iv_menge.
    ls_lqua-verme = iv_menge.
    ls_lqua-lenum = iv_lenum.
    ls_lqua-wdatu = lv_today - iv_days.
    ls_lqua-edatu = ls_lqua-wdatu.
    ls_lqua-bdatu = ls_lqua-wdatu.
    ls_lqua-letyp = COND #( WHEN iv_lenum IS NOT INITIAL THEN 'E1' ).
    INSERT ls_lqua INTO TABLE cs_wm-t_lqua.

    LOOP AT cs_wm-t_lagp ASSIGNING FIELD-SYMBOL(<ls_lagp>) WHERE lgtyp = iv_lgtyp AND lgpla = iv_lgpla.
      <ls_lagp>-anzqu = <ls_lagp>-anzqu + 1.
      <ls_lagp>-kzler = abap_false.
      IF iv_lenum IS NOT INITIAL.
        <ls_lagp>-anzle = <ls_lagp>-anzle + 1.
      ENDIF.
    ENDLOOP.

    IF iv_lenum IS NOT INITIAL.
      INSERT VALUE #( lenum = iv_lenum
                      lgnum = c_wm_lgnum
                      letyp = 'E1'
                      lgtyp = iv_lgtyp
                      lgpla = iv_lgpla
                      anzqu = 1
                      bdatu = ls_lqua-wdatu
                      gewei = 'KG' ) INTO TABLE cs_wm-t_lein.
    ENDIF.

  ENDMETHOD.

  METHOD wm_to_item_add.

    DATA(ls_ltap) = is_ltap.
    ls_ltap-lgnum = c_wm_lgnum.
    ls_ltap-werks = c_wm_werks.
    ls_ltap-lgort = c_wm_lgort.
    ls_ltap-altme = ls_ltap-meins.
    ls_ltap-umrez = 1.
    ls_ltap-umren = 1.
    ls_ltap-vsola = ls_ltap-vsolm.
    ls_ltap-nsola = ls_ltap-nsolm.

    IF ls_ltap-pquit = abap_false.
      " the open item reserves its quantity on the source quant
      LOOP AT cs_wm-t_lqua ASSIGNING FIELD-SYMBOL(<ls_lqua>)
           WHERE lgtyp = ls_ltap-vltyp AND lgpla = ls_ltap-vlpla AND matnr = ls_ltap-matnr AND charg = ls_ltap-charg
             AND bestq IS INITIAL.
        <ls_lqua>-ausme = <ls_lqua>-ausme + ls_ltap-vsolm.
        <ls_lqua>-verme = <ls_lqua>-gesme - <ls_lqua>-ausme.
        ls_ltap-vlqnr = <ls_lqua>-lqnum.
        EXIT.
      ENDLOOP.
    ENDIF.
    INSERT ls_ltap INTO TABLE cs_wm-t_ltap.

  ENDMETHOD.

  METHOD ca_get.

    IF mv_ca_loaded = abap_false.
      TRY.
          zabaputil_cl_util_util_db=>load_by_handle(
            EXPORTING uname   = zabaputil_cl_util_util_context=>context_get_user_tech( )
                      handle  = c_handle
                      handle2 = `CA`
            IMPORTING result  = ms_ca ).
        CATCH cx_root.
          " nothing stored, or no table: no user has parameters of their own yet
          CLEAR ms_ca.
      ENDTRY.
      mv_ca_loaded = abap_true.
    ENDIF.
    result = ms_ca.

  ENDMETHOD.

  METHOD ca_set.

    ms_ca = is_ca.
    mv_ca_loaded = abap_true.
    IF iv_commit = abap_true.
      TRY.
          zabaputil_cl_util_util_db=>save( uname   = zabaputil_cl_util_util_context=>context_get_user_tech( )
                                           handle  = c_handle
                                           handle2 = `CA`
                                           data    = ms_ca ).
        CATCH cx_root.
          " no table: the data stay in memory
          RETURN.
      ENDTRY.
    ENDIF.

  ENDMETHOD.

  METHOD ca_param_sample.

    result = VALUE #(
      ( parid = 'BUK'       parva = '1000'      partxt = 'Company code' )
      ( parid = 'WRK'       parva = c_wm_werks  partxt = 'Plant' )
      ( parid = 'LAG'       parva = c_wm_lgort  partxt = 'Storage location' )
      ( parid = '/SCWM/LGN' parva = c_ewm_lgnum partxt = 'Warehouse number (EWM)' )
      ( parid = 'LGN'       parva = c_wm_lgnum  partxt = 'Warehouse number (LE-WM)' )
      ( parid = 'VKO'       parva = '1000'      partxt = 'Sales organization' )
      ( parid = 'VTW'       parva = '10'        partxt = 'Distribution channel' )
      ( parid = 'SPA'       parva = '00'        partxt = 'Division' )
      ( parid = 'VST'       parva = '1000'      partxt = 'Shipping point' )
      ( parid = 'TDP'       parva = '1000'      partxt = 'Transportation planning point' )
      ( parid = 'EKO'       parva = '1000'      partxt = 'Purchasing organization' )
      ( parid = 'EKG'       parva = '001'       partxt = 'Purchasing group' )
      ( parid = 'CAC'       parva = c_co_kokrs  partxt = 'Controlling area' )
      ( parid = 'IWK'       parva = '1000'      partxt = 'Maintenance planning plant' ) ).

  ENDMETHOD.

  METHOD sample_label.

    result = SWITCH #( to_upper( condense( CONV string( iv_area ) ) )
      WHEN `EWM` THEN `Sample warehouse - made-up data, nothing reaches a system. What you post stays posted until you start the app again.`
      WHEN `WM`  THEN `Sample warehouse LE-WM - made-up data, nothing reaches a system. What is posted stays posted until the app restarts.`
      WHEN `PM`  THEN `Sample plant 1000 - made-up data, nothing reaches a system. What is recorded stays until the app is restarted.`
      WHEN `SD`  THEN `Sample shipments - made-up data, nothing reaches a system. What you post stays posted until you start the app again.` ).

  ENDMETHOD.

  METHOD sample_hints.

    CASE to_upper( condense( CONV string( iv_area ) ) ).
      WHEN `EWM`.
        result = VALUE #(
          ( |Warehouse { c_ewm_lgnum }| )
          ( `Resources: FORK1 (free, queue of the putaway order), HAND1 (free, queue of the pick order), FORK2 (used by USER99)` )
          ( `Bins: 01-01-01 to 01-01-04, 02-01-01 to 02-01-03, GR-ZONE, GI-ZONE` )
          ( `Handling units: 800001 to 800006 - 800003 and 800006 are empty` )
          ( `Products: P-100, P-200, P-300 (batches B2601 and B2602)` )
          ( `Physical inventory is open for the bins 02-01-01, 02-01-02 and 02-01-03` )
          ( `Stock to issue or scrap: 01-01-04 holds 60 P-200, A-01-01 12 P-100` )
          ( `Goods receipt: inbound delivery 180000103 (P-200, V-500, C-200 batch B2024003)` )
          ( `Consumption: manufacturing orders 1000103 (C-200, staged on PSA-02) and 1000102 (R-300 on PSA-01, P-200 on PSA-02)` )
          ( `Shipping: transports 1000000001 (tour TOUR-NORTH-1, arrived), 1000000002 (TOUR-SOUTH-1, planned), 1000000003 (TOUR-WEST-1, loaded at door D02) - doors D01, D03` )
          ( `Load list of 1000000001: handling units 112345678000000307 and 112345678000000314 (delivery 80004711), 112345678000000321 (80004712, not picked completely)` )
          ( `Picking: warehouse order 2000000201 (HAND1), packaging PK-TOTE` )
          ( `Clarification bin: BLOCK-01` ) ).
      WHEN `WM`.
        result = VALUE #(
          ( |Warehouse number { c_wm_lgnum } (plant { c_wm_werks }, storage location { c_wm_lgort }): high rack 001, shelving 002, production supply 100| )
          ( `Bins: 01-01-01 to 01-02-03 (high rack, 01-02-02 and 01-02-03 empty), 02-01-01 to 02-02-03, SUPPLY-01` )
          ( `Storage units: 1000000001 to 1000000004 on the high rack` )
          ( `Materials: P-100, V-500, C-200 (batches B2024001, B2024002), M-700` )
          ( `Open transfer orders: 501 (replenishment), 502 (assembly, two items); transfer requirements 301 and 302` )
          ( `Purchase orders 4500000110 and 4500000111 are open, delivery 80012008 has 5 valves to pick` )
          ( `Transfer posting: 02-01-02 has P-100 in quality inspection, 02-01-03 V-500 unrestricted and blocked` )
          ( `Kanban: containers 10001 to 10014 (plant 1000), 10002 is in use, 10003 empty` )
          ( `Physical inventory: document 11 counts 02-01-02, 02-01-03, 02-01-04 (empty) and 02-02-03` ) ).
      WHEN `PM`.
        result = VALUE #(
          ( `Plant 1000` )
          ( `Equipments: 10000101 pump P-101 and 10000103 pump P-102 (vibration, bearing temperature, operating hours)` )
          ( `10000105 screw compressor K-201 (final pressure, operating hours), 10000106 refrigeration dryer T-201 (pressure dew point)` )
          ( `10000107 belt conveyor F-301 (mileage), 10000108 geared motor G-301 (motor current) - one measuring point each` ) ).
      WHEN `SD`.
        result = VALUE #(
          ( `Shipping point 1000` )
          ( `Shipment 1122 is checked in today and waits for loading` )
          ( `Its deliveries: 80012007 with handling unit 112345678000000200, 80012008 with 112345678000000217 and 112345678000000224` )
          ( `Shipments 1120 and 1121 are loaded already, 1123 has no delivery` ) ).
      WHEN OTHERS.
        CLEAR result.
    ENDCASE.

  ENDMETHOD.

  METHOD sample_start.

    result = SWITCH #( to_upper( condense( CONV string( iv_key ) ) )
      " EWM: the high-bay rack, the vertical lifts, the packing station, an inventory document
      WHEN `EWM_RACK_STORAGE_TYPE`   THEN `0010`
      WHEN `EWM_LIFT_STORAGE_TYPE`   THEN `0030`
      WHEN `EWM_LIFT_RECEIPT_TYPE`   THEN `9010`
      WHEN `EWM_LIFT_LABEL`          THEN `K-120|L2301|12`
      WHEN `EWM_PACK_WORKSTATION`    THEN `PACK`
      WHEN `EWM_PACK_BIN`            THEN `PACK-01`
      WHEN `EWM_INVENTORY_DOCUMENT`  THEN `100000101`
      WHEN `EWM_LABEL_BIN_PATTERN`   THEN `01-*`
      WHEN `EWM_EXCEPTION_PHOTO`     THEN sample_photo_ewm( )
      " SD: the window of the order and delivery lists, the deliveries of a carrier, packing
      WHEN `SD_DAYS`                 THEN `30`
      WHEN `SD_CARRIER_DELIVERIES`   THEN `*80013*`
      WHEN `SD_PACK_HINT`            THEN `Scan a delivery - in the sample 80012007, 80012008, 80012004 or 80012001.`
      " IM: a product with stock, the plant, quantity, cost center and requester of a relocation
      WHEN `IM_MATERIAL`             THEN `P-100`
      WHEN `IM_TO_PLANT`             THEN `2000`
      WHEN `IM_QUANTITY`             THEN `5`
      WHEN `IM_COST_CENTER`          THEN `4200`
      WHEN `IM_REQUESTER`            THEN `WORKSHOP`
      WHEN `IM_GM_TEXT`              THEN `Workshop supplies`
      " PP: an order to pack and rework, an order with components and batches
      WHEN `PP_ORDER`                THEN `1000101`
      WHEN `PP_ORDER_COMPONENTS`     THEN `1000104`
      WHEN `PP_PACKAGING`            THEN `PK-PALLET`
      WHEN `PP_BIN`                  THEN `GR-01`
      " PM: the begin of the history, an order with services, equipments
      WHEN `PM_FROM`                 THEN `20260901`
      WHEN `PM_SERVICE_ORDER`        THEN `10004714`
      WHEN `PM_EQUIPMENT`            THEN `10000101`
      WHEN `PM_STRUCTURE_EQUIPMENT`  THEN `10000105`
      WHEN `PM_PHOTO`                THEN sample_photo_pm( )
      " QM: an inspection lot, a product with control charts
      WHEN `QM_LOT`                  THEN `40000000110`
      WHEN `QM_SPC_MATERIAL`         THEN `SHAFT-20`
      " CO: fiscal year, an internal order, a valuation, the date of an allocation
      WHEN `CO_YEAR`                 THEN |{ c_co_gjahr }|
      WHEN `CO_ORDER`                THEN `400102`
      WHEN `CO_VAL_MATERIAL`         THEN `C-200`
      WHEN `CO_VAL_QUANTITY`         THEN `25`
      WHEN `CO_ALLOC_DATE`           THEN `20261130`
      WHEN `CO_ALLOC_TEXT`           THEN `Activities November` ).

  ENDMETHOD.

  METHOD sample_rows.

    CASE to_upper( condense( CONV string( iv_key ) ) ).
      WHEN `IM_GM_LINES`.
        " supplies of the workshop, one of them by batch
        result = VALUE #( ( row = 1 field = `MATERIAL`    value = `V-500` )
                          ( row = 1 field = `QUANTITY`    value = `4` )
                          ( row = 1 field = `COST_CENTER` value = `4200` )
                          ( row = 1 field = `TEXT`        value = `Replacement valves` )
                          ( row = 2 field = `MATERIAL`    value = `C-200` )
                          ( row = 2 field = `QUANTITY`    value = `12.5` )
                          ( row = 2 field = `BATCH`       value = `B2024002` )
                          ( row = 2 field = `COST_CENTER` value = `4200` ) ).
      WHEN `CO_ALLOC_ROWS`.
        " a month of IT hours, electricity and repairs
        result = VALUE #( ( row = 1 field = `SENDER`          value = `4500` )
                          ( row = 1 field = `ACTIVITY_TYPE`   value = `ITSTD` )
                          ( row = 1 field = `QUANTITY`        value = `42` )
                          ( row = 1 field = `REC_COST_CENTER` value = `4100` )
                          ( row = 2 field = `SENDER`          value = `4500` )
                          ( row = 2 field = `ACTIVITY_TYPE`   value = `ITSTD` )
                          ( row = 2 field = `QUANTITY`        value = `64` )
                          ( row = 2 field = `REC_COST_CENTER` value = `4700` )
                          ( row = 3 field = `SENDER`          value = `4500` )
                          ( row = 3 field = `ACTIVITY_TYPE`   value = `ITSTD` )
                          ( row = 3 field = `QUANTITY`        value = `36` )
                          ( row = 3 field = `REC_ORDER`       value = `400103` )
                          ( row = 3 field = `TEXT`            value = `Introduction of shift planning` )
                          ( row = 4 field = `SENDER`          value = `4600` )
                          ( row = 4 field = `ACTIVITY_TYPE`   value = `POWER` )
                          ( row = 4 field = `QUANTITY`        value = `58000` )
                          ( row = 4 field = `REC_COST_CENTER` value = `4100` )
                          ( row = 5 field = `SENDER`          value = `4200` )
                          ( row = 5 field = `ACTIVITY_TYPE`   value = `REPSTD` )
                          ( row = 5 field = `QUANTITY`        value = `24` )
                          ( row = 5 field = `REC_ORDER`       value = `400102` )
                          ( row = 5 field = `TEXT`            value = `Conversion of hall 2 - electrics` ) ).
    ENDCASE.

  ENDMETHOD.

  METHOD sample_photo_ewm.

    " a PNG (32 colours), so that it can also be cut and turned by the image
    " crop of custom-controls, which takes no SVG
    result =
      `data:image/png;base64,` &&
      `iVBORw0KGgoAAAANSUhEUgAAA4QAAAJYCAMAAAANG9jpAAAAYFBMVEX////v7+/a2trW2t7N0NKys7TIoGyfoKLBmmesnoysnYub` &&
      `nJyMkpa0j16whFKqhlimgVOlgVOlgVKJiYiZdEeEblKSaECHaEGEZDyDYjqCYjqCYjlvcHFNTk48PDwbGxsamzlvAAAUIElEQVR4` &&
      `2u3d7WLaOMKA0RCkpR2zb7d1OtvJa5v7v8u1ZBnMZ0nTxCWc50c/SMAy0amFyGQelpJm7cFTIEEoQSgJQglCSRBKEEqCUIJQEoQS` &&
      `hJIglCCUBKEEoSQIJQglQShB+LNWdfgjTy7Wcblcr198FteeT1W/dEQvv4fuFGHTDJOwalbDZG4uz52m+2WEZw4Vm6Z8wrrp2nL0` &&
      `VdO2zUuOVHX9g7bttUPZnsW159N0Lz7dzpTTVQjrrsq/t11T/r5+K4QnDxWarhvo9H9q6p5hyB9q655hfCXCs/+gxDh+9DcgjN0r` &&
      `EEZUIYyDiNC1w2z82aR8BcJThwptVxWEq67OmJLM/Jnl81+BsLt4Ve9+E8L1axCuIYSwTNxVt+7iICS/wGqadch/CLFZ5yVkk39P` &&
      `k7b/aB3LorFp6jC+Iisvg0L63GHBGfrHqeOlQ4X+wlcQFg7pk+r8CWeArOo8vlheCpaRThDGMqpYd+PRYx5lqPOluFqnV4Llo3vn` &&
      `s33IvReK/d+rQmp7QqGO6TzToddtV9eTw+7fY1xol0PkJ6dabp/a8c7bZ3LywLobhE2e8P1czBeGfDlKL82GdWF/Xcov04Zb0ou0` &&
      `pqvTSrHcafzjuluN//j317a2bvPnxv51XT186rlD5SvSgLBc95K8Mn+r4VGPBly3Tb+I3Y6gjHREWI23rfqRjC8/8yJ7PRypP1B/` &&
      `kPLR6fmUS9P20cfj9avkNg9pd0IhDSI9Jf3H+5NtJofdu8fuIdp0uuOTsxyf2nLn3TM5eWDdDcLBQtsMMzg5iWWS1OmD+XXZKt+y` &&
      `SjN5mGf5U4bPC+l+E4Sr/Mpv1SYT+Uq2WyMeH2qCMGxfKcbxLquTr0+PRpBHukUY8ofD8OHtcjR/YpMPGbsqS49lObp9tGVZLOe/` &&
      `Twbd5FF1y+kJhS6PLV+rs7bJYaf3KA9RZX+hvOJu0ljLUzvg3j2T0wfWvSDMq8J0pajT173NEyos9+ZTmXx59jXD7kq+BIyLxjhF` &&
      `uN5evsqlblX2Y04eaodwdLDeIYwnX9M1A808pt1ItwjLUrbeMtu+QAtd1a6Hj0wRVpPL8Hjyu8GVswxdt3dCw7J9OFh2NDns5B7T` &&
      `ZXhasocYxvMqT22+8+SZnD6w7gVhnpDrPCmrUUJcres6zYYy7fp/tFPNdoYVj2FYNFZThLHrmlWZkOt0r9WUwtGhrkMYUnsqym/b` &&
      `kW4R9ren6v7vE4RVvsKHvPQrQx8RxuXe5XoZ0kO22ytR4Zh+m5xQuW7n8x4djYed3GNvvT2cU1X3i816+9SWO2+fyekD624Qpq93` &&
      `mpjparDO14X0rkG/dGvHq1j/j3opTrdPyixLs2mCsH/h1H9im68Qpeb8oa5bjobpo5QRlIvQONItwnY86nqKML0Mrdu8Fzm86t0h` &&
      `DPsI1/khjxCmU5uc0BHCyWEn91hOz2w5vCZsm3ZAWG0/a/JMQniXCPtL0PCV73nkKVmPl78dwmbvurmPML2pUOZMuSWu6uT1eEl1` &&
      `dKgrN2bCum91fCWcjHSCcHK43XI2vRJt+ltiHPCeQ7jKW0qT0e1dCeNyH9YU4e5QB1fCydM3bADFMwjTMwnhXSLsJ2DMX/J+yZY9` &&
      `DFMi7BBO11PN9OVhuSStDhCWxeXuWnf2UFOETbt9ATV5gXVuOzcffTLS6XL0FML+sdJw2nU9rv9OIyyHbg+/pabNL3erswib6SZw` &&
      `OLUc7V8PlnutDhFOnkkI7xNh0w2ToP/6D9uX3TAj2slMGVCs9iZtNczxNr0bkBeOMe1F1PV4XSvzKU7edDs81BThcN3LNELZLWzO` &&
      `DHe812SkW4TltVZV723MpD/nncwmP+jPEK66LcI6D2vVdcvpCe0jDHuHndxj+s9G/8hh3OeaIgx7zySE94lwNX7jWNuV2ZLeR05v` &&
      `W4UyU0J/Betv6vYRpskUQt5e7C9Gq7hqhzVbnfdw4vBAYdW24eyh+gmd9lX6X/I3z6zjui3vtNWrqj29Q9gjrNJh672R7t4nbLsq` &&
      `xHWayyFtKG2p5yP3r/iqMvWHj55ajsa67c8qbLd0Y39D2y2nJzS1kvZrwuFhyz3Gh1gPH2q7VVg16/wu5vDUjnfePZMQ3iPCfn7W` &&
      `ZXoP66a0AdH0ALtqfHsh39QeXjlCXbZgsq7e4bBZnzdm8pZKlf8Yzh8qoRgK2+OW68/4yKd2c5uyTzMZ6eQ7ZvIAmvIozf4FNA6X` &&
      `uPLad3jbfn9jJh85xHZ7z7TRlE4tTE9oaiUM/6LsDju9x3LyjJZNqzrt8Oz+fUt33j2TEN4pwqNCPJ7/8eS7x9tbw+Tjkz+HF73d` &&
      `Nf3sGM6unsPuCKdGemZUpw4Xrjr5EE4PcXe8eDDkEM4dKh4d8+jOgvBPzzeTCEIIJQglCGcsevUkCCVBKEEoCUIJQkkQShBKglCC` &&
      `UBKEEoSSIJQglAShBKEkCCUIJUEoQSgJQglCSRBKEEqCUIJQEoQShJIglCCUIJQEoQShJAglCCVBKEEoCUIJQkkQShBKglCCUBKE` &&
      `EoSSIJQglAShBKEkCCUIJUEoQSgJQglCSRBKEEqCUIJQEoQShJIglCCUBKEEoSQIJQglQShBKAlCCUJJEEoQSoJQglAShBKEkiCU` &&
      `IJQEoQShJAglCCVBKEEoCUIJQkkQShBKglCCUBKEEoSSIJQglCCUBKEEoSQIJQglQShBKAlCCUJJEEoQSoJQglAShBKEkiCUIJQE` &&
      `oQShJAglCP+U4ucbKhrwDCcA4Vv3+fmG+nxrA/7r1gZ86hmHEMJbRvgZQgivQvj09SZ62s7pGxnwj+fneFMDPvOMQ/gOCL/+6yb6` &&
      `ukV4IwPuLyS39QyfecYhhPBWEf77+fk7hBBCOGNfhn0ZCCGEcK7GV1QQQgjhTP097MtACCGEM+/LQAghhDPvy0AIIYQz78tACCGE` &&
      `M+/LQAghhDPvy0AIIYQz78tACCGEM+/LQAghhDPvy0AIIYQz78tACCGEM+/LQAghhDPvy0AIIYQz78tACCGEM+/LQAghhDPvy0AI` &&
      `IYQz78tACCGEM+/LQAghhDPvy0AIIYQz78tACCGEM+/LQAghhDPvy0AIIYQz78tACCGEM+/LQAghhDPvy0AIIYQz78tACCGEM+/L` &&
      `QAghhDPvy0AIIYQz78tACCGEM+/LXBrwl+/v2hcIIbwXhPv/h9sLA/7eVO9Y8x1CCO8F4d6+zEWE1cM7VkEI4d0g3NuXgRBCCGfe` &&
      `l4EQQghn3peBEEIIZ96XgRBCCGfel4EQQghf+QLvy6fX7ctACCGEr72u/Xh6mcODfRkIIYTw9Xudz88vcXiwLwMhhBC+tm9J4fP1` &&
      `18ODfRkIIYTwd2y0DF3n8GBfBkIIIfw9C9LrHR7sy0AIIYS/ZUH6I37+fp3Dw30ZCCGE8PcsSL8ul2F0+M8lh4f7MhBCCOFv6NNz` &&
      `mY5XODzcl7kaYXhMvz6G9Osipl/jIn8g1qv8h7CuAoQQ3ut3zPynX5CG4QkLP1mXHu7LXI2wbdOv3Sb92vS/hm6zyrdvmnbTK6zT` &&
      `7wFCCO/129aGBenyCoeH+zJXI6yStMVmky6CXfMQNzEjjOnmtuk/0n+g6iCE8F4Rfvpnf0KedXi0L3M1wsekbNU1zUMG97h4yAh7` &&
      `f0libzQtUzePEEJ4pwinC9JDh3uvD4/2Za7fmOkvfw9Nky52GdzDgLCrM9DHpt3eBCGEd4lwf0F63uHRvsz1COue3ib23srLw0Hc` &&
      `Zp2vgGFAmElCCOF9ItzukB44/Gu7Lv366dS+zPUIw+Yx9A676mFTHV0JC8JMEkII7xPhiQXp0evDv7/9+2hf5gXvE27WdS+tacNm` &&
      `sUOYXxP2t9R5TyZv20AI4Z0iPLkgPXJ4tC/zAoRN29ZpE6Yue6AZYf5L/0veJR15QgjhfSL89OPSpAyfvw4I//plhHGT3gdcbDb1` &&
      `BOHjpl7EtD7t2sVj13qLAsJ7Rph2Pk8vSPccfv5lhD2/4d35kN+vz6Wr36By0W027QJCCO8aYVqQfr/8dPYO4y8jPNf4bTKPC987` &&
      `CuG9I7y8IH35M+wbuCGE8HcvSCGEEMK37umnC1IIIYTwzRekf0EIIYQzjqJfkD4HCCGEcMZevCCFEEIIZ16QQgghhG+wII0QQgjh` &&
      `7SxIIYQQwpkXpBBCCOHMC1IIIYRw5gUphBBCOPOC9GqEsfzc0UX+hu3H8iOdyg8iDYvJb+dvKz+9ND/WY+wLEEL4IRG+aEF6NcL8` &&
      `k9TW7UPM/01vk/+jwkXbNt3iIW6abp3+295mEy7d9rhp0s+nCV3+QaVdCkIIPybClyxIX4Ww6knVTfrQYrN4zD8S+NJtbf+AbXxo` &&
      `Hsf/Ar91JYTwoyJ8wYL0VQjbVTKWpPW4qvTjZjaL87flh6iHW4ZVaeM1IYQfFeELFqTXI0yrx80Bwph/1Fq6pakGXo/nb8v20kVx` &&
      `RNg9Qgjhh0V4/YL0eoRpI6U5i7A9gbC9jDC2dkch/MAIr16Qvnw5mn/STJd/wmjTf0Ycl56rgdf52w6Xo22EEMIPjPDqBemLES7S` &&
      `D3paDf/XiXRVbNcPXUzXufR/oqjaS7c1zcOiC1uE+z8gEUIIPxrCvCANb4DwIfQvDcsP4X6oN5v+yvbYv1oM6Wcidu3i0m2LNt1x` &&
      `kX9O26L/3Zv1EH5shFcuSH/lO2YWuw2VxXA1G9+6/+ltC98xA+H9IEz/G7QrFqS+bQ1CCGdekEIIIYRvuCD97xULUgghhHDmBSmE` &&
      `EEI484IUQgghnHlBCiGEEM68IIUQQgjffEH63wAhhBDOuyCtIYQQwj94QQohhBDOvCCFEEII32NB+gVCCCH8YxeklxA21TvWQAjh` &&
      `h0V4eUF6YcBfvr9rXyCE8MMi/NelBentPMMQQnjDCC8tSCGEEML36Nv5BSmEEEI484IUQgghfJ8F6f+fW5BCCCGEMy9IIYQQwnfq` &&
      `7zMLUgghhHDmHVIIIYRw5gUphBBC+J4L0q8QQgjhjH06uSCFEEII33WIxwtSCCGEcOYFKYQQQvieC9J/jucthBBC+J7953hBCiGE` &&
      `EM68IIUQQghnXpBCCCGEMy9IIYQQwpkXpBBCCOHMC1IIIYRw5gUphBBCOPOCFEIIIXz/BemP6eyFEEII378vz88/AoQQQviHLEgh` &&
      `hBDCmRekEEII4cwLUgghhHCWnrYLUgghhHDmBSmEEEI484IUQgh/jvDp6030tEV4GwN+LgvS23mGzzzjEL4DwtvpswHPcAIQQnjL` &&
      `czotSCGE8CfFzzdUvLUBpxHf1oBPPOMQSnIldCW8o0u3K6HXhDZmvCaE0JyGEELvE36Q9wlvb8DeJ/QdMx/rO2ZucMC+YwZCCCGE` &&
      `0JyGEEIIIYQQQnMaQgghhBBCCM1pCCGEEEIIITSnIYQQQgghhNCchhBCCCGEEEJzGkIIIYQQQgjNaQghhBBCCCE0pyGEEEIIIYTQ` &&
      `nIYQQggNGEIIzWkIIYTQgCGE0JyGEEIIDRhCCM1pCCGE0IAhhNCchhBCCA0YQgjNaQghhNCAIYTQnIYQQggNGEIIzWkIIYTQgCGE` &&
      `0JyGEEIIDRhCCM1pCCGE0IAhhNCchhBCCA0YQgjNaQghhNCAIYQQQgghhNCAIYQQQgghhNCAIYQQQgghhNCAIYQQQgghhNCAIYQQ` &&
      `QgghhNCAIYQQQgghhNCAIYQQQgghhNCAIYQQQgghhNCAIYQQQgghNKcNGEIIIYQQQnPagCGEEEIIITSnDRhCCCGEEEJzGkIIIYQQ` &&
      `QgjNaQghhBBCCCE0pyGEEEIIIYTQnIYQQgghhBBCcxpCCCGEEEIIzWkIIYQQQgghNKchhBBCCCGE0JyGEEIIIYQQQnMaQgghhBBC` &&
      `CM1pCCGE0IAhhNCchhBCCA0YQgjNaQghhNCAIYTQnIYQQggNGEIIzWkIIYTQgCGE0JyGEEIIDRhCCM1pCCGE0IAhhNCchhBCCA0Y` &&
      `QgjNaQghhNCAIYTQnIYQQggNGEIIzWkIIYTQgCGE0JyGEEIIDRhCCCGEEEIIDRhCCCGEEEIIDRhCCCGEEEIIDRhCCCGEEEIIDRhC` &&
      `CCGEEEIIDRhCCCGEEEIIDRhCCCGEEEIIDRhCCCGEEEIIDRhCCCGEEEJz2oAhhBBCCCF8fvp6Ez1t57QBv+sJQPgOCG+nzwY8wwlA` &&
      `+Fb9X+nplqbEkwHPcAI5CN8Q4benG+qbAc9wAhC+NULpmiCEUBBCKAghhFAQQigIIYRQEEIoCCGEUBBCKAghhFAQQigIIYRQEEIo` &&
      `CCGEUBBCKAghhFAQQigIIYRQEEIoCCGEUBBCKAghhFAQQigIIYRQEEIoCCGEUBD++f39iy0/QM79I587hM7duUPoi+HcIfTFcO7O` &&
      `HUJfDOcOoS+Gc3fuEPpiOHcIfTGcu3OH0ER07hD6Yjh35w6hiejcIfTFcO7OHUIT0blD6Ivh3J07hCaic4fQF8O5O3cITUTnDqEv` &&
      `hnN37hCaiM4dQl8M5+7cITQRnTuEvhjO3bm/FcL1zfSrX4z1B8i5f+Rzh9C5O3cIfTGcO4S+GM7duUPoi+HcIfTFcO7OHULpPoNQ` &&
      `glCCUBKEEoSSIJQglAShBKEkCCUIJUEoQSgJQglCSRBKEEqCUIJQEoQShJIglCCUBKEEoSQIJQglQShBKAlCCUJJEEoQSoJQglAS` &&
      `hBKEkiCUIJQEoQShJAglCCVBKEEoCUIJQkkQShBKglCCUBKEEoSSIJQglAShBKEkCCUIJUEoQSgJQglCSRBKEEoQegokCCUIJUEo` &&
      `QSgJQglCSRBKEEqCUIJQEoQShJIglCCUBKEEoSQIJQglQShBKAlCCUJJEEoQSoJQglAShBKEkiCUIJQEoQShJAglCCVBKEEoCUIJ` &&
      `QkkQShBKglCCUBKEEoSSIJQglAShBKEkCCUIJUEoQSgJQglCSRBKEEqCUPqj+h+qBojyg9YXlgAAAABJRU5ErkJggg==`.

  ENDMETHOD.

  METHOD sample_photo_pm.

    " a PNG (32 colours), so that it can also be cut and turned by the image
    " crop of custom-controls, which takes no SVG
    result =
      `data:image/png;base64,` &&
      `iVBORw0KGgoAAAANSUhEUgAAAyAAAAIwCAMAAABJD/91AAAAYFBMVEXW297K0dasucWYqrx4qtx3qdqUo7RuoNKGm7KWlpaKlqOI` &&
      `lJ+PkpSMkpZ+kqiDhod4eHhjg61UZ4BZWltGWm9GWm41WogoWqAoWp42UnoeSIUeRoMeRoIdRoM0NDQdRYJjOZr8AAASHElEQVR4` &&
      `2u3daUPaygKAYRJ6FFouJKUVjvXQ//8vbxaWgKJoJivP86Gbkc15mZlAdTIBAAAAAAAAAAAAAAAAAADqm6+i7Nd48fDxofEqHvdj` &&
      `sVgYD3cgTta73Xp+49HJLgtklX3CDS3t5nVH4LqQXFzOar04/mm3LorNPKyTlh+5Gx6E9m8UgWWDPVkl2Yi//nQf76LTn/PDdrtb` &&
      `5ob6gSS7IpDsxp1uwCTK/p4c/rTO6i4+GCU3RfvVB+nyoterw2PxnmZvFO30UQ6+rJPo6hP55Ydu+6qHCCTeh5BUat0t9n+d71aH` &&
      `X7ND5g2OxfXlRRfX/JGGbxRtrK92u+OTZFw852UrmuIPqziaJ8kiKtYxq1W2o4imySLfg8RZTKvFfjcyWc3LT0seJosiiGn25+JD` &&
      `p0Cy3Ui8yo/IL7fYvUyzI/KrWKyzjUr2a/GxymFngUyiyjCbJ1G8D2Rdhpt/MMpu/dWxOM9vfXm39vui7F/yO5T9a/b3w8cqh+0H` &&
      `+DwplndRfofnlbsWZ1Nb9onlHuQhe8hWFw/ZIZB4IpChTyDzi16SbFnwkI/JPJV1/vXNlzjrbLgvsgVNvgeZ5/+QVIdnnP/DLikG` &&
      `w2nZcwpksVvlB+wW+aFJeb1xcRXFtRUfezg77DyQyTHj7IYdL+Mw+JL9BHd1LCbZ5eZXFOdX8VCmVcw8u3z7NS1+jc4OO1/BxeUd` &&
      `Pt21eblrK64wu9evH7LPTrb01fp89bTOR0eUD5+oHKfFPxQHzcuRU4zGfQnHQJI8hagYGtPiY/N8CJ8CKT83yofhWSD5AfNTN5XD` &&
      `rs8gk2Mg0b6Tw1HvBLIuslpfBJJ/XhnEKr8NlcMqS8SH/Nfi3yp3LS6WWOVzw/pwA6sPmUBGovLUXAyG1WFk7Mfkajc9BrKeXAuk` &&
      `vJTyiDg6DJhqIPvPfTgPpBxbu8PFVA673IOs3gjkMJGs9se/E8ji8GRwFkhS3OXiRudXUDns7HKPF326a6dA9jcxOd6f8iETyCgD` &&
      `yZ5I40w+dPZf7UU+yPeBrK4Fsj92/1s8X61Wl4EsDhf2KpDJ6dfKYRdnsfLPiXK3BhKdjj4bxGeBLA5plBdVOey43pyfTU7Hu3YK` &&
      `ZP8oLE7PKYuzVatAxrTEytYbpfVh/VINZP5BIOVuOT+zuV5fBjI/nHU634NcBjI/nZyqBLKIy5u62+d8wxJrnh98upjozUDml4FE` &&
      `Z4FM8r1Hefq7nOtOd60ayPGEWvUhE8hIJKcdcbFNPa4Obg0kuggkKYflmzNI/tv7gSwqR5+N1eIkU6YayHub9Dg/OP5gBpm/P4MU` &&
      `U0a5R9lvx1ensxKvAlkIZIymxy9gfj5rUcnlxkCKTep+bXUaMK/2IMnFEmv9diDJ5RIrfvvc9OE0b/nbevLRHuThYg+yezuQhzfO` &&
      `W5zuYOWuVQOJD8s8gYxzjZXs9+fZuDjsIpLohkDK0bs6jZLkFEjy5iZ9fbyKaPd2IOvzEfpBINUh/n4gySnaRXln3wwkOTtjttrP` &&
      `U8lZIMl5IPv1YHnXBDI++cnZxcNqfTiJm8TRPD/dWf1q53v36FUg2WEP8aJYkmcDbjEvV+fZOiSKkyRLJjoLJLvc1X6YreJ4fWUG` &&
      `OR12NZBspZW/TLdaFJmtHhbFWeF8SZX9bbWK3j7Nu8hfzFgVnzKPH9ZXlljHw/ZzajKNp8W8st49xNW7llUUx4dskuxfi/Pcl4G8` &&
      `e6MYikWxLU/KL+L8sC+tfrXzzWr8KpD83SnZoWUs+Zmm8sWA4gKyOHbzs016stu/o6rY+a7m2W7nrU368bCrgawPJxImxyvb35ZC` &&
      `/GYgxZUWd/Eh/4yH5MoeZH16JI4Xutp/VvWuFe9gO23ds0ucvBHIuzeKAc0i1XfdRW99Nd9+W14Unz01Hs72vj64GIvHg6++x+/8` &&
      `sBtv+g2H51EfD7z+GWeHXRxc/qFy16oHxmYI3jUvzoXOr76D78a3LdZ/d+P1kR/uMPisON+OzK+/H1gg3PkUstu99z9KBIJ9TFRz` &&
      `p3DzYZ+f4G673NheAgAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA4LOSFniUEYhAEIhAEIhA` &&
      `QCAgEBAICAQEAgIBgQgEgQgEgQgEgQgEBAICAYGAQEAgIBAQiEAQiEAQiEBAIPBl80/zmCEQgYBAQCAgEBAICAQEAgIBgYBABIJA` &&
      `BAICAYGAQEAgIBAQCAgEBAICEQgIBAQCAgGBgEBAICAQEAgIRCAIRCAgEBAICAQEAgIBgYBAQCAgEIEgEIGAQEAgIBAQCAgEBAIC` &&
      `AYEIBIEIBAQCAgGBgEBAICAQEAgIBAQiEAQiEBAICAQEAgIBgYBAQCAgEIEgEIGAQEAgIBAQCAgEBAICAYGAQASCQAQCAgGBgEBA` &&
      `ICAQ6Kl4ln4+kHQWe+S4hzg2mc8Hkn+WSBh3HUUcXw+kiEQjjFI0O+ZRJ5B8Hok8mox28qgdiGmEsZluLtQMJDP1qDKWtdVmEz6Q` &&
      `LBErLcaZRyg2Iww9j+WmURJhyGabxs08ygxUvGmFM1oMcnWVblqSWmdhb24rwnhMNy3zsghWV9ZZmD5MIpg+TCLcqXjTIYXQc7NN` &&
      `pyyzsLyyzMLyygvrOHtlmYXtR+u8f5EeWm42CoEr0k2PpL4eOH3lZBb6UAjD72PTPwpBH953gvWVOQTnr5zLQh8K4e4sNz229PWh` &&
      `W7NNr3lNnU5NNz3nnYt0KN70nne/05loMwBO9uIEllNZ2KDbhmCBZZGFPrznBBsQ25AxPR1OB/T1vnlcNPlT/KZDeiRsQ2rmsdyM` &&
      `1LKpRKJhPQ4WWXXEmxFr6IWygU24FlnjP1vZq7cjzTwKd2O6GbkGFuDR8B4Fi6yv2oze3S+wLLIssFpdXgxy0+Zdi/eyWOh+eWEi` &&
      `NYGYQka3a/NiyJ2sprtef0cm0jsP5OVoM5iPthjI0kR65+ewRhfIxgRiChFIS4EMeFHqVK9AGg9k0Kf9TCECaTqQQb+v0/fJEkjD` &&
      `gTQ0gWy3z4X/Xsrft9utKUQgAwxk1kwbL69llTiRJZChBRI8j+c/L1c10IgRL5Amh8Us9OTx8r6/z4HXWl5OF0iTgQSePV5uEDgR` &&
      `Q14gzY2KuPU8gifiTb0CaS6QtIM8ykS8WCiQ/gcShcvj78un/A2XiDO9AmkqkFDvc9/+efm0P6EKsU0XSFOBBFphPb98xd9nayyB` &&
      `9DqQKNDy6uWLAi2zrLEE0kwgs277CFWIV9MF0kwgacd9BCrEGksgjQQSdd5HoEKssQTSRCCz7vsIU4g1lkCaCCTtQR9BCrHGEkgT` &&
      `gfSijyCFGPYCCT8i6r8PK0gfWSHejyWQHgZSewuyfQmk9hRiEyKQ8IHU3YJ85f0lDS2ybEIEEj6QniywgiyyDvdp3hGBjC+QuC8L` &&
      `rBCLrFggAgkcSM0tyPY5ZCB1F1kzgQgkcCBpbxZYARZZqUAEEjiQmhPIf4EDqTmFCEQgYQOJejWB1J5CIoEIJGgg9fbo4U7xBppC` &&
      `YoEIJGggs35NIHVPZM0EIpCggSz7Fki9NdZSIAIJGkitk1jbl5eeTSGpQAQSNJC+TSB1pxCBCCRkILVOYm0FIpCRBxL3boVVc40V` &&
      `CUQgfQnkuYeBxAIRSMBAZj0MpNYaayYQgQQMZNm/FVa91wqXAhFIwEDSHgZSa42VCkQgAhGIQPofyHNTgTwLRCACEYhAGg8kqetJ` &&
      `IAIRyHXbsQWyEYhABCIQgfQ/kD9NBfJHIAIZQSAvAhGIQMwgAhFIvwKxBxGITbpABCIQgQjEC4VeKBSIQAQiEIF4N69ABCIQgQjk` &&
      `Vj8FIhCBDCuQP3UC8X/SBdKXQHzTBoEIpINAfNsfgfQmkGTTvzWWbxwnkP4Esu3dFOJbjwpEIE1NIAIRSNhAnvq2xvrrxx8IpEeB` &&
      `1Nql+wE6AhHIoAKZCkQgPQok/E8I+eOHeAqkT4HUOs/rx0ALZPSB1HvG3v4Xto//6t2cw7eaFIhAQgXy1KsppOYEkgpEIIEDqbcJ` &&
      `CbwLea45gcwEIpB+BRL2tZCafRz26AIRSLBAkrqD8rk3C6zTd7sXiECCBfJUdwr505NTvKctSC3fjiZjJpC21ljhFll1+zhuQQIF` &&
      `EglEIAECCbXIqr3AOm5B6ogEIpCwm5BAZ7Kea9+OzUQgAgkfyNOmD4UE6CMViEAaCKT+GitAIQH6CLMFqQQSC0Qg9d+OFaSQEH1s` &&
      `IoEIpIlA0s4LCdJHkBWWQATyynTTcSFB+jj8XxCBCCRwINGm20LC9BFmhVUN5JtAhh5IoAcrDVTI3y/9J/RAfaSBHgyBCORSvNl0` &&
      `NokEyiPMq4QCEcjNj1Yrk8jfYH0EeywEIpCG1lifn0TC5RFshSUQgTS3xioKufl/4f7Zhusj2AqrGkgkEIGEXWOVidw0izwHnD5C` &&
      `PhSxQATyynQTNJGPF1ph6wj1IohABNLCFPLRNJLNHdvQ1zdpIpBYIALZm2027TTy/LwNf1Vh3qd4Vy+lC+STw2LThGytVfjz8if/` &&
      `bbvdbhu5nk0kEIE0GkgTU0h7ZiGHzn2c5xVIL6aQlkQCEUjDgQR8sbB1y4lABNJ0IJEJ5NVpLIEIZARTSDppKpBIIAIZ/hQSeBhH` &&
      `AhHImE5kzUKPHYEIpJ2X09sxaS6QWCACqa6+h9hHLBCBtPXkOcB9ehp+7MQCEcho9ukNbBOiezjPK5AvmQ6tj+lEIAJpL5ChLbLS` &&
      `RgaPQAQykkVWJBCBtBrIsBZZ00nDgUQCEchwF1lpQ4MnFohAri+y0jtfYFV36bFABDLYbUhjT+8CEch7BvKerGlzo0cgAhn8NiSd` &&
      `tBDIN4EIZKCLrEggAukokCG8a7HRxU8sEIEM+9WQ6UQgAukukL5v1GfNjp5o/C+ECKSm5R33IRCBDPpUVtr48Bn/eV6BjLeQ5vsQ` &&
      `iEBuWGekd9uHQAQy2JdD0qjNQL4JRCDDKqSVbXMsEIEMcpWVtnNaSSACGWQhLfVxB/8jRCBjPJeVtjV8BCKQAb6mvpwIRCB9C6Q/` &&
      `hczaGz7j/y9TA/5xML1bcfTknYvTiUBGuTAY/pDpxbvfWx2p4//ecdE9BNLa+rj7k1lpu3uBO/jminewxkrvZ0aetf38Ov5AIhPI` &&
      `eJZZrW8E7uHb807H3se05THT2Zyctn+q9S5+DNvI9+mze3nKmXYwdu7jB3nGY+6ji9OPXUwiaScDNL6LnzI1pO+iOYhh08EkMu3o` &&
      `ufU+Asnu6GyEjaSz7r5oUasL11lX65sxBPKbTvx6aiuPp1+d3cn0FMhj9leB8An/btvIY/tvh3fxUSDUmUQaT2Tb4fRxHsg/AqFv` &&
      `iXScx+/f3yp+CoReJdJ5Hr9/CYS+JtJ9Hr9//xQIIYRPZPvUh/uVVgNJBcLXz2iFbGT79G8/7pVACLfSCtRIVsevvtynR4EQdDdS` &&
      `t5FtH3YeVwJ5FAidziN9mjten8QSCB1OJNunp1+9uyNnJ7HyVwoFQgeR9DKOV3v0b99+CYSQjeSRbD/YcTxly6pffb0HAqGFTP59` &&
      `KmxzeRRFFkUZfb/tF4H8FAiYQcAmHer7x2leuHGN5ZV0uDjD8OjdvHDTLiSbQAQCVxZZj78EAq/nkDKRtHjRRiDwKpGf6c/9a5oC` &&
      `gXcIBAQCAgGBCASBCASBCASBCASBCASBCASBCAQEAgKBD/z6mUuPHl8p3tg7jQtRRiDcQxZXcrjBP/98K1sRCCOcL76YxZupfMtD` &&
      `EQhj8DMNmMaZPJOvDeP/QQ/8WM4eGzdb/vjs7RIIPaijhTiOkfwQCIOyfGzZUiCYPcLMIgKhU98fO/FDIAzCY0cEgkAEgh16s/t0` &&
      `gXCHm5DvNumYRJzmZRy8UAgfNOKtJvDRfmTWWCWz2fcv3SSB0Lu5ZBmyk9ls+f3H12+NQOhpJz9qdlKzDIEwmFS+55NK4b0eCsus` &&
      `ih8Br1wgIBAQCAgEBAICAYGAQEAgIBBAICAQEAgIBAQCAgGBgEBAICAQQCAgEBAICAQEAgIBgYBAQCCAQEAgIBAQCAgEBAICAYGA` &&
      `QEAggEBAICAQEAgIBAQCAgGBgEAAgYBAQCAgEBAICAQEAgIBgYBAAIGAQEAgIBAQCAgEBAICAYEAAgGBgEBAICAQEAgIBAQCAgGB` &&
      `AAIBgYBAQCAgEBAICAQEAgIBBAICAYGAQEAgIBAQCAgEBAICAQQCAgGBgEBAICAQEAgIBO7B/wH13tJbjrajMgAAAABJRU5ErkJg` &&
      `gg==`.

  ENDMETHOD.

  METHOD table_sample_set.

    DATA ls_sample TYPE ty_s_table_sample.
    FIELD-SYMBOLS <lt_rows> TYPE STANDARD TABLE.

    ls_sample-name  = to_upper( condense( CONV string( iv_table ) ) ).
    ls_sample-t_key = it_key.
    LOOP AT ls_sample-t_key ASSIGNING FIELD-SYMBOL(<lv_key>).
      <lv_key> = to_upper( condense( <lv_key> ) ).
    ENDLOOP.
    CREATE DATA ls_sample-rows LIKE it_data.
    ASSIGN ls_sample-rows->* TO <lt_rows>.
    <lt_rows> = it_data.

    DELETE mt_table_sample WHERE name = ls_sample-name.
    INSERT ls_sample INTO TABLE mt_table_sample.

  ENDMETHOD.

  METHOD table_sample_lazy.

    DATA ls_sample TYPE ty_s_table_sample.

    ls_sample-name   = to_upper( condense( CONV string( iv_table ) ) ).
    ls_sample-t_key  = it_key.
    ls_sample-sample = io_sample.
    LOOP AT ls_sample-t_key ASSIGNING FIELD-SYMBOL(<lv_key>).
      <lv_key> = to_upper( condense( <lv_key> ) ).
    ENDLOOP.

    DELETE mt_table_sample WHERE name = ls_sample-name.
    INSERT ls_sample INTO TABLE mt_table_sample.

  ENDMETHOD.

  METHOD table_rows.

    DATA ls_table TYPE ty_s_table.
    FIELD-SYMBOLS <lt_sample> TYPE STANDARD TABLE.
    FIELD-SYMBOLS <lt_rows>   TYPE STANDARD TABLE.

    DATA(lv_name) = to_upper( condense( CONV string( iv_table ) ) ).
    READ TABLE mt_table_sample ASSIGNING FIELD-SYMBOL(<ls_sample>) WITH KEY name = lv_name.
    IF sy-subrc <> 0.
      RETURN.
    ENDIF.
    IF <ls_sample>-rows IS NOT BOUND AND <ls_sample>-sample IS BOUND.
      <ls_sample>-rows = <ls_sample>-sample->rows( lv_name ).
    ENDIF.
    IF <ls_sample>-rows IS NOT BOUND.
      " no rows made, not even an empty table: there is no type to keep the table in
      RETURN.
    ENDIF.
    DATA(ls_sample) = <ls_sample>.
    ASSIGN ls_sample-rows->* TO <lt_sample>.
    CREATE DATA result LIKE <lt_sample>.
    ASSIGN result->* TO <lt_rows>.

    IF mv_table_loaded = abap_false.
      TRY.
          zabaputil_cl_util_util_db=>load_by_handle(
            EXPORTING uname   = zabaputil_cl_util_util_context=>context_get_user_tech( )
                      handle  = c_handle
                      handle2 = `TABLE`
            IMPORTING result  = mt_table ).
        CATCH cx_root.
          " nothing stored, or no table: every table has its initial rows
          CLEAR mt_table.
      ENDTRY.
      mv_table_loaded = abap_true.
    ENDIF.

    READ TABLE mt_table INTO ls_table WITH KEY name = lv_name.
    IF sy-subrc = 0.
      zabaputil_cl_util_util_context=>xml_parse( EXPORTING xml = ls_table-xml
                                                 IMPORTING any = <lt_rows> ).
    ELSE.
      <lt_rows> = <lt_sample>.
    ENDIF.

  ENDMETHOD.

  METHOD table_rows_set.

    warehouse_pristine = abap_false.

    DATA ls_table TYPE ty_s_table.
    FIELD-SYMBOLS <lt_rows> TYPE STANDARD TABLE.

    ASSIGN ir_rows->* TO <lt_rows>.
    ls_table-name = to_upper( condense( CONV string( iv_table ) ) ).
    TRY.
        ls_table-xml = zabaputil_cl_util_util_context=>xml_stringify( <lt_rows> ).
      CATCH cx_root.
        RETURN.
    ENDTRY.
    DELETE mt_table WHERE name = ls_table-name.
    INSERT ls_table INTO TABLE mt_table.
    mv_table_loaded = abap_true.

    IF iv_commit = abap_true.
      TRY.
          zabaputil_cl_util_util_db=>save( uname   = zabaputil_cl_util_util_context=>context_get_user_tech( )
                                           handle  = c_handle
                                           handle2 = `TABLE`
                                           data    = mt_table ).
        CATCH cx_root.
          " no table: the data stay in memory
          RETURN.
      ENDTRY.
    ENDIF.

  ENDMETHOD.

  METHOD table_key_equal.

    result = abap_true.
    LOOP AT it_key INTO DATA(lv_key).
      ASSIGN COMPONENT lv_key OF STRUCTURE is_row TO FIELD-SYMBOL(<lv_value>).
      ASSIGN COMPONENT lv_key OF STRUCTURE is_other TO FIELD-SYMBOL(<lv_other>).
      IF <lv_value> IS NOT ASSIGNED OR <lv_other> IS NOT ASSIGNED OR <lv_value> <> <lv_other>.
        result = abap_false.
        RETURN.
      ENDIF.
      UNASSIGN: <lv_value>, <lv_other>.
    ENDLOOP.

  ENDMETHOD.

  METHOD table_get.

    FIELD-SYMBOLS <lt_rows> TYPE STANDARD TABLE.

    CLEAR: et_data, ev_known.
    DATA(lr_rows) = table_rows( iv_table ).
    IF lr_rows IS NOT BOUND.
      RETURN.
    ENDIF.
    ev_known = abap_true.
    ASSIGN lr_rows->* TO <lt_rows>.
    LOOP AT <lt_rows> ASSIGNING FIELD-SYMBOL(<ls_row>).
      APPEND INITIAL LINE TO et_data ASSIGNING FIELD-SYMBOL(<ls_out>).
      MOVE-CORRESPONDING <ls_row> TO <ls_out>.
    ENDLOOP.

  ENDMETHOD.

  METHOD table_modify.

    DATA lr_new TYPE REF TO data.
    FIELD-SYMBOLS <lt_rows> TYPE STANDARD TABLE.
    FIELD-SYMBOLS <ls_new>  TYPE any.

    CLEAR ev_known.
    DATA(lr_rows) = table_rows( iv_table ).
    IF lr_rows IS NOT BOUND.
      RETURN.
    ENDIF.
    ev_known = abap_true.
    ASSIGN lr_rows->* TO <lt_rows>.
    " the key in a variable: the 7.02 downport takes no function as a READ TABLE key
    DATA(lv_name) = to_upper( condense( CONV string( iv_table ) ) ).
    READ TABLE mt_table_sample INTO DATA(ls_sample) WITH KEY name = lv_name.

    LOOP AT it_data ASSIGNING FIELD-SYMBOL(<ls_data>).
      " the row in the registered type: a field it has not stays initial
      CREATE DATA lr_new LIKE LINE OF <lt_rows>.
      ASSIGN lr_new->* TO <ls_new>.
      MOVE-CORRESPONDING <ls_data> TO <ls_new>.
      DATA(lv_found) = abap_false.
      LOOP AT <lt_rows> ASSIGNING FIELD-SYMBOL(<ls_row>).
        IF table_key_equal( it_key   = ls_sample-t_key
                            is_row   = <ls_row>
                            is_other = <ls_new> ) = abap_true.
          <ls_row> = <ls_new>.
          lv_found = abap_true.
          EXIT.
        ENDIF.
      ENDLOOP.
      IF lv_found = abap_false.
        APPEND <ls_new> TO <lt_rows>.
      ENDIF.
    ENDLOOP.

    table_rows_set( iv_table  = iv_table
                    ir_rows   = lr_rows
                    iv_commit = iv_commit ).

  ENDMETHOD.

  METHOD table_delete.

    DATA lr_new TYPE REF TO data.
    FIELD-SYMBOLS <lt_rows> TYPE STANDARD TABLE.
    FIELD-SYMBOLS <ls_new>  TYPE any.

    CLEAR ev_known.
    DATA(lr_rows) = table_rows( iv_table ).
    IF lr_rows IS NOT BOUND.
      RETURN.
    ENDIF.
    ev_known = abap_true.
    ASSIGN lr_rows->* TO <lt_rows>.
    " the key in a variable: the 7.02 downport takes no function as a READ TABLE key
    DATA(lv_name) = to_upper( condense( CONV string( iv_table ) ) ).
    READ TABLE mt_table_sample INTO DATA(ls_sample) WITH KEY name = lv_name.

    LOOP AT it_data ASSIGNING FIELD-SYMBOL(<ls_data>).
      CREATE DATA lr_new LIKE LINE OF <lt_rows>.
      ASSIGN lr_new->* TO <ls_new>.
      MOVE-CORRESPONDING <ls_data> TO <ls_new>.
      DATA(lv_index) = lines( <lt_rows> ).
      WHILE lv_index > 0.
        READ TABLE <lt_rows> ASSIGNING FIELD-SYMBOL(<ls_row>) INDEX lv_index.
        IF table_key_equal( it_key   = ls_sample-t_key
                            is_row   = <ls_row>
                            is_other = <ls_new> ) = abap_true.
          DELETE <lt_rows> INDEX lv_index.
        ENDIF.
        lv_index = lv_index - 1.
      ENDWHILE.
    ENDLOOP.

    table_rows_set( iv_table  = iv_table
                    ir_rows   = lr_rows
                    iv_commit = iv_commit ).

  ENDMETHOD.

ENDCLASS.
