"! EWM handling units. All /SCWM/ objects are reached dynamically, so the
"! class activates in systems without EWM and fails only when it is called there.
"! A posting sets the warehouse number in the transaction manager first
"! (zabaputil_cl_bus_ca_bapi=&gt;ewm_set_lgnum( )) and ends with ewm_finish( ).
INTERFACE zabaputil_if_bus_ewm_hu
  PUBLIC.

    TYPES:
      "! The header of a handling unit: fields of /SCWM/HUHDR, which its internal form /SCWM/S_HUHDR_INT has as well
      BEGIN OF ty_s_huhdr,
        guid_hu        TYPE x LENGTH 16,
        huident        TYPE c LENGTH 20,
        lgnum          TYPE c LENGTH 4,
        lgtyp          TYPE c LENGTH 4,
        lgber          TYPE c LENGTH 4,
        lgpla          TYPE c LENGTH 18,
        rsrc           TYPE c LENGTH 18,
        vhi            TYPE c LENGTH 1,
        top            TYPE c LENGTH 1,
        bottom         TYPE c LENGTH 1,
        higher_guid    TYPE x LENGTH 16,
        letyp          TYPE c LENGTH 4,
        hutyp          TYPE c LENGTH 4,
        hutypgrp       TYPE c LENGTH 4,
        pmat_guid      TYPE x LENGTH 16,
        pmtyp          TYPE c LENGTH 4,
        g_weight       TYPE p LENGTH 8 DECIMALS 3,
        n_weight       TYPE p LENGTH 8 DECIMALS 3,
        unit_gw        TYPE c LENGTH 3,
        t_weight       TYPE p LENGTH 8 DECIMALS 3,
        unit_tw        TYPE c LENGTH 3,
        g_volume       TYPE p LENGTH 8 DECIMALS 3,
        n_volume       TYPE p LENGTH 8 DECIMALS 3,
        unit_gv        TYPE c LENGTH 3,
        t_volume       TYPE p LENGTH 8 DECIMALS 3,
        unit_tv        TYPE c LENGTH 3,
        length         TYPE p LENGTH 8 DECIMALS 3,
        width          TYPE p LENGTH 8 DECIMALS 3,
        height         TYPE p LENGTH 8 DECIMALS 3,
        unit_lwh       TYPE c LENGTH 3,
        max_weight     TYPE p LENGTH 8 DECIMALS 3,
        max_volume     TYPE p LENGTH 8 DECIMALS 3,
        closed_package TYPE c LENGTH 1,
        dstgrp         TYPE c LENGTH 4,
        copst          TYPE c LENGTH 1,
        procs          TYPE c LENGTH 4,
        prces          TYPE c LENGTH 4,
        phystat        TYPE c LENGTH 1,
        flgmove        TYPE c LENGTH 1,
        created_by     TYPE c LENGTH 12,
        created_at     TYPE p LENGTH 15 DECIMALS 0,
        changed_by     TYPE c LENGTH 12,
        changed_at     TYPE p LENGTH 15 DECIMALS 0,
      END OF ty_s_huhdr.
    "! Headers of handling units
    TYPES ty_t_huhdr TYPE STANDARD TABLE OF ty_s_huhdr WITH EMPTY KEY.

    TYPES:
      "! An item of a handling unit: fields of /SCWM/S_HUITM_INT
      BEGIN OF ty_s_huitm,
        guid_parent   TYPE x LENGTH 16,
        guid_stock    TYPE x LENGTH 16,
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
        charg         TYPE c LENGTH 10,
        wdatu         TYPE p LENGTH 15 DECIMALS 0,
        vfdat         TYPE d,
        coo           TYPE c LENGTH 3,
        idplate       TYPE c LENGTH 20,
        quan          TYPE p LENGTH 16 DECIMALS 14,
        meins         TYPE c LENGTH 3,
        quana         TYPE p LENGTH 16 DECIMALS 14,
        altme         TYPE c LENGTH 3,
      END OF ty_s_huitm.
    "! Items of handling units
    TYPES ty_t_huitm TYPE STANDARD TABLE OF ty_s_huitm WITH EMPTY KEY.

    TYPES:
      "! A node of the hierarchy of a handling unit: fields of /SCWM/S_HUTREE
      BEGIN OF ty_s_hutree,
        guid        TYPE x LENGTH 16,
        guid_parent TYPE x LENGTH 16,
      END OF ty_s_hutree.
    "! The hierarchy of a handling unit
    TYPES ty_t_hutree TYPE STANDARD TABLE OF ty_s_hutree WITH EMPTY KEY.

    TYPES:
      "! An alternative identification of a handling unit: fields of /SCWM/HU_IDENT
      BEGIN OF ty_s_hu_ident,
        guid_hu TYPE x LENGTH 16,
        idart   TYPE c LENGTH 1,
        huident TYPE c LENGTH 255,
      END OF ty_s_hu_ident.
    "! Alternative identifications of handling units
    TYPES ty_t_hu_ident TYPE STANDARD TABLE OF ty_s_hu_ident WITH EMPTY KEY.

    TYPES:
      "! The reference of a handling unit to a document: fields of /SCWM/HUREF
      BEGIN OF ty_s_huref,
        guid_hu TYPE x LENGTH 16,
        doccat  TYPE c LENGTH 3,
        docid   TYPE x LENGTH 16,
      END OF ty_s_huref.
    "! References of handling units to documents
    TYPES ty_t_huref TYPE STANDARD TABLE OF ty_s_huref WITH EMPTY KEY.

    "! Creates a handling unit with the packing class (/SCWM/CL_WM_PACKING) and
    "! saves it. The warehouse number is set in the transaction manager (/SCWM/CL_TM),
    "! and with iv_commit = abap_true its buffers are cleaned up after the commit or rollback.
    "! @parameter iv_pmat    | packaging material, a product number
    "! @parameter iv_huident | handling unit number; initial: the number range of the packaging material
    "! @parameter iv_lgpla   | storage bin the handling unit is created on
    "! @parameter is_hu_create | further attributes of the new handling unit, fields named like those
    "!                          of the parameter IS_HU_CREATE (HUTYP, the handling unit type, ...)
    "! @parameter es_header  | the header of the new handling unit
    METHODS create
      IMPORTING
        iv_lgnum    TYPE clike
        iv_pmat     TYPE clike
        iv_huident  TYPE clike OPTIONAL
        iv_lgpla    TYPE clike OPTIONAL
        is_hu_create TYPE any OPTIONAL
        iv_commit   TYPE abap_bool DEFAULT abap_false
      EXPORTING
        ev_huident  TYPE string
        es_header   TYPE ty_s_huhdr
        ev_is_error TYPE abap_bool
        et_bapiret  TYPE bapirettab.

    "! Reads the header of a handling unit (/SCWM/HUHDR)
    "! @parameter es_header | the header - initial when the handling unit is not found
    METHODS read
      IMPORTING
        iv_lgnum    TYPE clike
        iv_huident  TYPE clike
      EXPORTING
        es_header   TYPE ty_s_huhdr
        ev_is_error TYPE abap_bool
        et_bapiret  TYPE bapirettab.

    "! Reads the handling units on a storage bin (/SCWM/HUHDR)
    "! @parameter et_headers | the headers of the handling units
    METHODS read_by_bin
      IMPORTING
        iv_lgnum    TYPE clike
        iv_lgpla    TYPE clike
      EXPORTING
        et_headers  TYPE ty_t_huhdr
        ev_is_error TYPE abap_bool
        et_bapiret  TYPE bapirettab.

    "! Reads the headers of several handling units (/SCWM/HU_READ_MULT)
    "! @parameter it_huident | the handling unit identifications
    "! @parameter et_headers | the headers of the handling units found
    METHODS read_multi
      IMPORTING
        iv_lgnum    TYPE clike
        it_huident  TYPE string_table
      EXPORTING
        et_headers  TYPE ty_t_huhdr
        ev_is_error TYPE abap_bool
        et_bapiret  TYPE bapirettab.

    "! Selects handling units by identification, storage type, storage bin, identification
    "! plate and consolidation group (/SCWM/HU_SELECT_GEN)
    "! @parameter it_huident | the handling units - empty: no restriction
    "! @parameter it_lgtyp   | the storage types - empty: no restriction
    "! @parameter it_lgpla   | the storage bins - empty: no restriction
    "! @parameter it_idplate | the identification plates - empty: no restriction
    "! @parameter it_dstgrp  | the consolidation groups - empty: no restriction
    "! @parameter iv_filter_items | abap_true: the parameter IV_FILTER_ITEMS is set
    "! @parameter et_headers | the headers, the parameter ET_HUHDR
    "! @parameter et_items   | the items, the parameter ET_HUITM
    METHODS select
      IMPORTING
        iv_lgnum   TYPE clike
        it_huident TYPE string_table OPTIONAL
        it_lgtyp   TYPE string_table OPTIONAL
        it_lgpla   TYPE string_table OPTIONAL
        it_idplate TYPE string_table OPTIONAL
        it_dstgrp  TYPE string_table OPTIONAL
        iv_filter_items TYPE abap_bool DEFAULT abap_false
      EXPORTING
        et_headers  TYPE ty_t_huhdr
        et_items    TYPE ty_t_huitm
        ev_is_error TYPE abap_bool
        et_bapiret  TYPE bapirettab.

    "! a GUID of EWM (RAW 16): handling unit (GUID_HU), stock (GUID_STOCK)
    TYPES ty_guid TYPE x LENGTH 16.

    "! Moves stock from one handling unit into another with the packing class
    "! (/SCWM/CL_WM_PACKING, interface method /SCWM/IF_PACK_BAS~REPACK_STOCK) and saves it.
    "! Both handling units are read with GET_HU of the packing class first.
    "! @parameter iv_source_hu   | identification of the handling unit the stock is taken from
    "! @parameter iv_dest_hu     | identification of the handling unit the stock is packed into
    "! @parameter iv_guid_stock  | the stock item of the source handling unit (GUID_STOCK of its item, see read_items)
    "! @parameter iv_quan        | quantity to move
    "! @parameter iv_unit        | its unit of measure, internal format
    "! @parameter iv_workstation | work center: the packing class is initialized with INIT_BY_WORKSTATION
    "!                             for its row of /SCWM/TWORKST; initial: with INIT for the warehouse number
    METHODS repack_stock
      IMPORTING
        iv_lgnum       TYPE clike
        iv_source_hu   TYPE clike
        iv_dest_hu     TYPE clike
        iv_guid_stock  TYPE ty_guid
        iv_quan        TYPE numeric
        iv_unit        TYPE clike
        iv_workstation TYPE clike OPTIONAL
        iv_commit      TYPE abap_bool DEFAULT abap_false
      EXPORTING
        ev_is_error    TYPE abap_bool
        et_bapiret     TYPE bapirettab.

    "! Packs a handling unit into another handling unit with the packing class
    "! (/SCWM/CL_WM_PACKING, PACK_HU) and saves it.
    "! Both handling units are read with GET_HU of the packing class first.
    "! @parameter iv_source_hu   | identification of the handling unit that is packed
    "! @parameter iv_dest_hu     | identification of the handling unit it is packed into
    "! @parameter iv_workstation | work center: the packing class is initialized with INIT_BY_WORKSTATION
    "!                             for its row of /SCWM/TWORKST; initial: with INIT for the warehouse number
    METHODS pack_hu
      IMPORTING
        iv_lgnum       TYPE clike
        iv_source_hu   TYPE clike
        iv_dest_hu     TYPE clike
        iv_workstation TYPE clike OPTIONAL
        iv_commit      TYPE abap_bool DEFAULT abap_false
      EXPORTING
        ev_is_error    TYPE abap_bool
        et_bapiret     TYPE bapirettab.

    "! Changes the header of a handling unit with the packing class
    "! (/SCWM/CL_WM_PACKING, CHANGE_HUHDR) and saves it.
    "! The handling unit is read with GET_HU of the packing class first.
    "! @parameter is_header      | the header with the changed fields - the header read_items returns, changed.
    "!                             Its fields are taken over by name; a field it does not have keeps its value
    "! @parameter iv_workstation | work center: the packing class is initialized with INIT_BY_WORKSTATION
    "!                             for its row of /SCWM/TWORKST; initial: with INIT for the warehouse number
    "! @parameter es_header      | the changed header
    METHODS change_header
      IMPORTING
        iv_lgnum       TYPE clike
        is_header      TYPE any
        iv_workstation TYPE clike OPTIONAL
        iv_commit      TYPE abap_bool DEFAULT abap_false
      EXPORTING
        es_header      TYPE ty_s_huhdr
        ev_is_error    TYPE abap_bool
        et_bapiret     TYPE bapirettab.

    "! Completes the process step of a handling unit with the packing class
    "! (/SCWM/CL_WM_PACKING, HU_PROCESS_COMPLETED) and saves it.
    "! The handling unit is read with GET_HU of the packing class first.
    "! @parameter iv_workstation | work center: the packing class is initialized with INIT_BY_WORKSTATION
    "!                             for its row of /SCWM/TWORKST; initial: with INIT for the warehouse number
    METHODS complete
      IMPORTING
        iv_lgnum       TYPE clike
        iv_huident     TYPE clike
        iv_workstation TYPE clike OPTIONAL
        iv_commit      TYPE abap_bool DEFAULT abap_false
      EXPORTING
        ev_is_error    TYPE abap_bool
        et_bapiret     TYPE bapirettab.

    "! Prints the label of a handling unit with the packing class
    "! (/SCWM/CL_WM_PACKING, PRINT_HU_LABEL) and saves it.
    "! The handling unit is read with GET_HU of the packing class first.
    "! @parameter iv_workstation | work center - mandatory here: its row of /SCWM/TWORKST initializes the
    "!                             packing class (INIT_BY_WORKSTATION) and is the data the label is printed with
    METHODS print_label
      IMPORTING
        iv_lgnum       TYPE clike
        iv_huident     TYPE clike
        iv_workstation TYPE clike
        iv_commit      TYPE abap_bool DEFAULT abap_false
      EXPORTING
        ev_is_error    TYPE abap_bool
        et_bapiret     TYPE bapirettab.

    "! Reads a handling unit with its header, items and hierarchy (/SCWM/HU_READ),
    "! by its identification or by its GUID - one of the two is needed.
    "! The module reads through the handling unit buffer of the session (see refresh_buffer).
    "! @parameter iv_guid_hu | GUID of the handling unit, instead of iv_huident
    "! @parameter iv_top     | abap_true: read from the top handling unit of the hierarchy down
    "! @parameter iv_appl    | application of the handling unit, WME is warehouse management
    "! @parameter es_header  | the header of the handling unit, the parameter ES_HUHDR
    "! @parameter et_headers | the headers of the hierarchy, the parameter ET_HUHDR
    "! @parameter et_items   | the items, the parameter ET_HUITM
    "! @parameter et_tree    | the hierarchy, the parameter ET_HUTREE
    METHODS read_items
      IMPORTING
        iv_lgnum    TYPE clike
        iv_huident  TYPE clike OPTIONAL
        iv_guid_hu  TYPE ty_guid OPTIONAL
        iv_top      TYPE abap_bool DEFAULT abap_false
        iv_appl     TYPE clike DEFAULT 'WME'
      EXPORTING
        es_header   TYPE ty_s_huhdr
        et_headers  TYPE ty_t_huhdr
        et_items    TYPE ty_t_huitm
        et_tree     TYPE ty_t_hutree
        ev_is_error TYPE abap_bool
        et_bapiret  TYPE bapirettab.

    "! Locks a handling unit exclusively (ENQUEUE_/SCWM/EHU). A lock is no database change:
    "! there is no iv_commit, and the method neither commits nor rolls back.
    "! A lock held by someone else comes back as an error message.
    "! @parameter iv_scope | owner of the lock, the _SCOPE of the lock module: 1 the dialog, 2 the update
    "!                       task once the LUW is committed (the default of the module), 3 both
    "! @parameter iv_wait  | abap_true: wait for a lock held by someone else (_WAIT)
    METHODS lock
      IMPORTING
        iv_lgnum    TYPE clike
        iv_huident  TYPE clike
        iv_scope    TYPE clike DEFAULT '2'
        iv_wait     TYPE abap_bool DEFAULT abap_false
      EXPORTING
        ev_is_error TYPE abap_bool
        et_bapiret  TYPE bapirettab.

    "! Releases the exclusive lock of a handling unit (DEQUEUE_/SCWM/EHU). No database change:
    "! there is no iv_commit, and the method neither commits nor rolls back.
    "! @parameter iv_scope | the _SCOPE the lock was set with (see lock)
    METHODS unlock
      IMPORTING
        iv_lgnum    TYPE clike
        iv_huident  TYPE clike
        iv_scope    TYPE clike DEFAULT '2'
      EXPORTING
        ev_is_error TYPE abap_bool
        et_bapiret  TYPE bapirettab.

    "! Resets the handling unit buffer of the session (/SCWM/HUMAIN_REFRESH), so the next
    "! read comes from the database. No database change, no iv_commit.
    "! The buffer also holds what the open LUW has changed and not saved yet: call this
    "! only when no LUW is open - after a commit or rollback, or before the first call.
    "! Inside a LUW (the calls before were made with iv_commit = abap_false) the reset
    "! drops those changes, and the following calls no longer find them.
    METHODS refresh_buffer
      EXPORTING
        ev_is_error TYPE abap_bool
        et_bapiret  TYPE bapirettab.

    "! Reads handling unit headers (/SCWM/HUHDR) by ranges - an empty range does not restrict its field
    "! @parameter iv_lgnum    | the warehouse number - alone it selects the whole warehouse: add a range or iv_max_rows
    "! @parameter it_selopt   | ranges for any other field of /SCWM/HUHDR, by field name
    "! @parameter iv_max_rows | at most that many rows - 0: all, then a range is required
    "! @parameter et_data     | the headers
    METHODS read_list
      IMPORTING
        iv_lgnum     TYPE clike
        it_huident   TYPE STANDARD TABLE OPTIONAL
        it_lgtyp     TYPE STANDARD TABLE OPTIONAL
        it_lgpla     TYPE STANDARD TABLE OPTIONAL
        it_selopt    TYPE zabaputil_cl_util_util_context=>ty_t_filter_multi OPTIONAL
        iv_max_rows  TYPE i DEFAULT 0
      EXPORTING
        et_data      TYPE ty_t_huhdr
        ev_is_error  TYPE abap_bool
        et_bapiret   TYPE bapirettab.

    "! Reads alternative identifications of handling units (/SCWM/HU_IDENT) by ranges - an empty range does not restrict its field
    "! @parameter it_selopt   | ranges for any other field of /SCWM/HU_IDENT, by field name
    "! @parameter iv_max_rows | at most that many rows - 0: all, then a range is required
    "! @parameter et_data     | the alternative identifications
    METHODS read_idents_list
      IMPORTING
        it_idart     TYPE STANDARD TABLE OPTIONAL
        it_huident   TYPE STANDARD TABLE OPTIONAL
        it_selopt    TYPE zabaputil_cl_util_util_context=>ty_t_filter_multi OPTIONAL
        iv_max_rows  TYPE i DEFAULT 0
      EXPORTING
        et_data      TYPE ty_t_hu_ident
        ev_is_error  TYPE abap_bool
        et_bapiret   TYPE bapirettab.

    "! Reads the references of handling units to documents (/SCWM/HUREF) by ranges - an empty range does not restrict its field
    "! @parameter it_selopt   | ranges for any other field of /SCWM/HUREF, by field name
    "! @parameter iv_max_rows | at most that many rows - 0: all, then a range is required
    "! @parameter et_data     | the references
    METHODS read_refs_list
      IMPORTING
        it_docid     TYPE STANDARD TABLE OPTIONAL
        it_guid_hu   TYPE STANDARD TABLE OPTIONAL
        it_selopt    TYPE zabaputil_cl_util_util_context=>ty_t_filter_multi OPTIONAL
        iv_max_rows  TYPE i DEFAULT 0
      EXPORTING
        et_data      TYPE ty_t_huref
        ev_is_error  TYPE abap_bool
        et_bapiret   TYPE bapirettab.

    "! Selects the stock items of handling units by their stock identification
    "! (/SCWM/HU_SELECT_QUAN)
    "! @parameter it_idplate | range of the stock identification (IR_IDPLATE)
    "! @parameter et_huitm   | the items, the parameter ET_HUITM
    METHODS select_stock_items
      IMPORTING
        iv_lgnum    TYPE clike
        it_idplate  TYPE STANDARD TABLE
      EXPORTING
        et_huitm    TYPE ty_t_huitm
        ev_is_error TYPE abap_bool
        et_bapiret  TYPE bapirettab.

    "! Packs a product quantity that is not in a handling unit yet into a handling unit with
    "! the packing class (/SCWM/CL_WM_PACKING, PACK_STOCK) and saves it. The handling unit is
    "! read with GET_HU of the packing class first.
    "! @parameter iv_dest_hu     | identification of the handling unit the stock is packed into
    "! @parameter is_material    | the stock to pack, fields named like those of the parameter
    "!                            IS_MATERIAL (/SCWM/S_PACK_STOCK: MATID, BATCHID, CAT, OWNER, ...)
    "! @parameter iv_quan        | quantity to pack
    "! @parameter iv_unit        | its unit of measure, internal format
    "! @parameter iv_workstation | work center, as in repack_stock( )
    METHODS pack_stock
      IMPORTING
        iv_lgnum       TYPE clike
        iv_dest_hu     TYPE clike
        is_material    TYPE any
        iv_quan        TYPE numeric
        iv_unit        TYPE clike
        iv_workstation TYPE clike OPTIONAL
        iv_commit      TYPE abap_bool DEFAULT abap_false
      EXPORTING
        ev_is_error    TYPE abap_bool
        et_bapiret     TYPE bapirettab.

    "! Reads one stock item of a handling unit with the packing class
    "! (/SCWM/CL_WM_PACKING, GET_HU_ITEM)
    "! @parameter iv_huident    | identification of the handling unit
    "! @parameter iv_guid_stock | the stock item (GUID_STOCK, see read_items)
    "! @parameter es_item       | the item, the parameter ES_HUITM
    METHODS read_stock_item
      IMPORTING
        iv_lgnum      TYPE clike
        iv_huident    TYPE clike
        iv_guid_stock TYPE ty_guid
      EXPORTING
        es_item       TYPE ty_s_huitm
        ev_is_error   TYPE abap_bool
        et_bapiret    TYPE bapirettab.

    "! Loads a handling unit onto a transportation unit and saves it - the loading without a
    "! warehouse task (/SCWM/CL_SR_BO_TU, LOAD_HU, SAVE of the object manager). The handling unit
    "! has to belong to a delivery of the transportation unit, and the loading has to be started.
    "! @parameter iv_huident       | identification of the handling unit
    "! @parameter iv_tu_num        | number of the transportation unit - initial: by the activity alone
    "! @parameter iv_tu_sr_act_num | number of the shipping and receiving activity
    METHODS load
      IMPORTING
        iv_lgnum         TYPE clike
        iv_huident       TYPE clike
        iv_tu_num        TYPE clike OPTIONAL
        iv_tu_sr_act_num TYPE clike
        iv_commit        TYPE abap_bool DEFAULT abap_false
      EXPORTING
        ev_is_error      TYPE abap_bool
        et_bapiret       TYPE bapirettab.

ENDINTERFACE.
