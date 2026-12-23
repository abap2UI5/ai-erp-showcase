"! EWM deliveries, read through the delivery management of production
"! deliveries (/SCWM/CL_DLV_MANAGEMENT_PRD->QUERY). All /SCWM/ objects are
"! reached dynamically, so the class activates in systems without EWM and
"! fails only when it is called there.
INTERFACE zabaputil_if_bus_ewm_dlv
  PUBLIC.

    TYPES:
      "! The header of a delivery as the query returns it: the fields of a row of ET_HEADERS of /SCWM/CL_DLV_MANAGEMENT_PRD->QUERY that are not structures or tables
      BEGIN OF ty_s_dlv_header,
        docid   TYPE x LENGTH 16,
        docno   TYPE c LENGTH 35,
        doccat  TYPE c LENGTH 3,
        doctype TYPE c LENGTH 4,
        manual  TYPE c LENGTH 1,
      END OF ty_s_dlv_header.
    "! Headers of deliveries as the query returns them
    TYPES ty_t_dlv_header TYPE STANDARD TABLE OF ty_s_dlv_header WITH EMPTY KEY.

    TYPES:
      "! An item of a delivery as the query returns it: the fields of a row of ET_ITEMS of /SCWM/CL_DLV_MANAGEMENT_PRD->QUERY and of its parts PRODUCT, QTY and STOCK, in one row
      BEGIN OF ty_s_dlv_item,
        docid          TYPE x LENGTH 16,
        itemid         TYPE x LENGTH 16,
        docno          TYPE c LENGTH 35,
        itemno         TYPE n LENGTH 10,
        doccat         TYPE c LENGTH 3,
        itemcat        TYPE c LENGTH 3,
        itemtype       TYPE c LENGTH 4,
        manual         TYPE c LENGTH 1,
        productid      TYPE x LENGTH 16,
        productno      TYPE c LENGTH 40,
        batchno        TYPE c LENGTH 10,
        qty            TYPE p LENGTH 16 DECIMALS 14,
        uom            TYPE c LENGTH 3,
        stock_category TYPE c LENGTH 2,
        stock_usage    TYPE c LENGTH 1,
        stock_owner    TYPE c LENGTH 10,
      END OF ty_s_dlv_item.
    "! Items of deliveries as the query returns them
    TYPES ty_t_dlv_item TYPE STANDARD TABLE OF ty_s_dlv_item WITH EMPTY KEY.

    TYPES:
      "! The header of an outbound delivery order as the warehouse monitor shows it: fields of the rows of ET_DATA of /SCWM/WHRHEAD_MON_OUT_COMMON
      BEGIN OF ty_s_whrhead_out,
        docid   TYPE x LENGTH 16,
        docno   TYPE c LENGTH 35,
        doccat  TYPE c LENGTH 3,
        doctype TYPE c LENGTH 4,
        manual  TYPE c LENGTH 1,
      END OF ty_s_whrhead_out.
    "! Headers of outbound delivery orders as the warehouse monitor shows them
    TYPES ty_t_whrhead_out TYPE STANDARD TABLE OF ty_s_whrhead_out WITH EMPTY KEY.

    TYPES:
      "! An item of an outbound delivery order as the warehouse monitor shows it: fields of the rows of ET_DATA of /SCWM/WHRITEM_MON_OUT_COMMON
      BEGIN OF ty_s_whritem_out,
        docid          TYPE x LENGTH 16,
        itemid         TYPE x LENGTH 16,
        docno          TYPE c LENGTH 35,
        itemno         TYPE n LENGTH 10,
        doccat         TYPE c LENGTH 3,
        itemcat        TYPE c LENGTH 3,
        itemtype       TYPE c LENGTH 4,
        manual         TYPE c LENGTH 1,
        productid      TYPE x LENGTH 16,
        productno      TYPE c LENGTH 40,
        batchno        TYPE c LENGTH 10,
        qty            TYPE p LENGTH 16 DECIMALS 14,
        uom            TYPE c LENGTH 3,
        stock_category TYPE c LENGTH 2,
        stock_usage    TYPE c LENGTH 1,
        stock_owner    TYPE c LENGTH 10,
      END OF ty_s_whritem_out.
    "! Items of outbound delivery orders as the warehouse monitor shows them
    TYPES ty_t_whritem_out TYPE STANDARD TABLE OF ty_s_whritem_out WITH EMPTY KEY.

    TYPES:
      "! The header of an outbound delivery order: fields of /SCDL/DB_PROCH_O
      BEGIN OF ty_s_proch_o,
        docid   TYPE x LENGTH 16,
        docno   TYPE c LENGTH 35,
        doccat  TYPE c LENGTH 3,
        doctype TYPE c LENGTH 4,
        manual  TYPE c LENGTH 1,
      END OF ty_s_proch_o.
    "! Headers of outbound delivery orders
    TYPES ty_t_proch_o TYPE STANDARD TABLE OF ty_s_proch_o WITH EMPTY KEY.

    TYPES:
      "! An item of an outbound delivery order: fields of /SCDL/DB_PROCI_O
      BEGIN OF ty_s_proci_o,
        docid          TYPE x LENGTH 16,
        itemid         TYPE x LENGTH 16,
        docno          TYPE c LENGTH 35,
        itemno         TYPE n LENGTH 10,
        doccat         TYPE c LENGTH 3,
        itemcat        TYPE c LENGTH 3,
        itemtype       TYPE c LENGTH 4,
        manual         TYPE c LENGTH 1,
        productid      TYPE x LENGTH 16,
        productno      TYPE c LENGTH 40,
        batchno        TYPE c LENGTH 10,
        qty            TYPE p LENGTH 16 DECIMALS 14,
        uom            TYPE c LENGTH 3,
        stock_category TYPE c LENGTH 2,
        stock_usage    TYPE c LENGTH 1,
        stock_owner    TYPE c LENGTH 10,
      END OF ty_s_proci_o.
    "! Items of outbound delivery orders
    TYPES ty_t_proci_o TYPE STANDARD TABLE OF ty_s_proci_o WITH EMPTY KEY.

    TYPES:
      "! The header of an inbound delivery: fields of /SCDL/DB_PROCH_I
      BEGIN OF ty_s_proch_i,
        docid   TYPE x LENGTH 16,
        docno   TYPE c LENGTH 35,
        doccat  TYPE c LENGTH 3,
        doctype TYPE c LENGTH 4,
        manual  TYPE c LENGTH 1,
      END OF ty_s_proch_i.
    "! Headers of inbound deliveries
    TYPES ty_t_proch_i TYPE STANDARD TABLE OF ty_s_proch_i WITH EMPTY KEY.

    TYPES:
      "! An item of an inbound delivery: fields of /SCDL/DB_PROCI_I
      BEGIN OF ty_s_proci_i,
        docid          TYPE x LENGTH 16,
        itemid         TYPE x LENGTH 16,
        docno          TYPE c LENGTH 35,
        itemno         TYPE n LENGTH 10,
        doccat         TYPE c LENGTH 3,
        itemcat        TYPE c LENGTH 3,
        itemtype       TYPE c LENGTH 4,
        manual         TYPE c LENGTH 1,
        productid      TYPE x LENGTH 16,
        productno      TYPE c LENGTH 40,
        batchno        TYPE c LENGTH 10,
        qty            TYPE p LENGTH 16 DECIMALS 14,
        uom            TYPE c LENGTH 3,
        stock_category TYPE c LENGTH 2,
        stock_usage    TYPE c LENGTH 1,
        stock_owner    TYPE c LENGTH 10,
      END OF ty_s_proci_i.
    "! Items of inbound deliveries
    TYPES ty_t_proci_i TYPE STANDARD TABLE OF ty_s_proci_i WITH EMPTY KEY.

    "! A time stamp (UTC, YYYYMMDDhhmmss)
    TYPES ty_timestamp TYPE p LENGTH 8 DECIMALS 0.

    TYPES:
      "! An inbound delivery with its partner, dates and status, as the warehouse monitor shows it: the
      "! fields of the header of the query of the delivery management with the parts HEAD_PARTYLOC,
      "! HEAD_DATE and HEAD_STATUS, in one row. A status is a value of /SCDL/DL_STATUS_VALUE: space not
      "! relevant, 1 not started, 2 partly done, 9 done
      BEGIN OF ty_s_whrhead_in,
        docid        TYPE x LENGTH 16,
        docno        TYPE c LENGTH 35,
        doccat       TYPE c LENGTH 3,
        doctype      TYPE c LENGTH 4,
        manual       TYPE c LENGTH 1,
        "! the warehouse number
        whno         TYPE c LENGTH 4,
        "! the ship-from party, a business partner (party role SFPRT)
        partyno      TYPE c LENGTH 10,
        "! its name
        partyname    TYPE c LENGTH 40,
        "! the door the delivery is unloaded at
        door         TYPE c LENGTH 4,
        "! the staging bay of the goods receipt, a storage bin
        lgpla        TYPE c LENGTH 18,
        "! the planned delivery (date type TDELIVERY, TSTFR)
        tst_planned  TYPE ty_timestamp,
        "! the arrival at the checkpoint (TSTFR of its date type) - initial: not arrived yet
        tst_arrival  TYPE ty_timestamp,
        "! the status of the goods receipt (status type DGR)
        stat_gr      TYPE c LENGTH 1,
        "! the status of the putaway
        stat_putaway TYPE c LENGTH 1,
      END OF ty_s_whrhead_in.
    "! Inbound deliveries with their partner, dates and status
    TYPES ty_t_whrhead_in TYPE STANDARD TABLE OF ty_s_whrhead_in WITH EMPTY KEY.

    TYPES:
      "! An item of an inbound delivery with its quantities, as the warehouse monitor shows it: the
      "! fields of an item of the query of the delivery management with the parts PRODUCT, QTY and
      "! ITEM_STATUS, the quantity received and the quantity put away, in one row
      BEGIN OF ty_s_whritem_in,
        docid        TYPE x LENGTH 16,
        itemid       TYPE x LENGTH 16,
        docno        TYPE c LENGTH 35,
        itemno       TYPE n LENGTH 10,
        doccat       TYPE c LENGTH 3,
        itemcat      TYPE c LENGTH 3,
        itemtype     TYPE c LENGTH 4,
        productid    TYPE x LENGTH 16,
        productno    TYPE c LENGTH 40,
        batchno      TYPE c LENGTH 10,
        "! the quantity of the item, as notified
        qty          TYPE p LENGTH 16 DECIMALS 14,
        uom          TYPE c LENGTH 3,
        "! the quantity of the goods receipt posted (document flow of the item to its goods movements)
        qty_gr       TYPE p LENGTH 16 DECIMALS 14,
        "! the quantity put away: received and no longer in the goods receipt area
        qty_putaway  TYPE p LENGTH 16 DECIMALS 14,
        "! the status of the goods receipt of the item (status type DGR)
        stat_gr      TYPE c LENGTH 1,
        "! the status of the putaway of the item
        stat_putaway TYPE c LENGTH 1,
      END OF ty_s_whritem_in.
    "! Items of inbound deliveries with their quantities
    TYPES ty_t_whritem_in TYPE STANDARD TABLE OF ty_s_whritem_in WITH EMPTY KEY.

    TYPES:
      "! A quantity of an item of an inbound delivery to receive: what post_goods_receipt( ) takes
      "! by field name
      BEGIN OF ty_s_gr_item,
        "! the item of the delivery
        itemno  TYPE n LENGTH 10,
        "! the quantity received, greater than zero
        qty     TYPE p LENGTH 16 DECIMALS 14,
        "! its unit - initial: the unit of the item
        uom     TYPE c LENGTH 3,
        "! the batch - initial: the batch of the item
        batchno TYPE c LENGTH 10,
        "! the handling unit the quantity is packed into - initial: loose on the staging bay
        huident TYPE c LENGTH 20,
      END OF ty_s_gr_item.
    "! Quantities of items of an inbound delivery to receive
    TYPES ty_t_gr_item TYPE STANDARD TABLE OF ty_s_gr_item WITH EMPTY KEY.

    TYPES:
      "! An item of the service provider of the delivery: fields of /SCDL/S_SP_A_ITEM
      BEGIN OF ty_s_sp_a_item,
        docid          TYPE x LENGTH 16,
        itemid         TYPE x LENGTH 16,
        docno          TYPE c LENGTH 35,
        itemno         TYPE n LENGTH 10,
        doccat         TYPE c LENGTH 3,
        itemcat        TYPE c LENGTH 3,
        itemtype       TYPE c LENGTH 4,
        manual         TYPE c LENGTH 1,
        productid      TYPE x LENGTH 16,
        productno      TYPE c LENGTH 40,
        batchno        TYPE c LENGTH 10,
        qty            TYPE p LENGTH 16 DECIMALS 14,
        uom            TYPE c LENGTH 3,
        stock_category TYPE c LENGTH 2,
        stock_usage    TYPE c LENGTH 1,
        stock_owner    TYPE c LENGTH 10,
      END OF ty_s_sp_a_item.
    "! Items of the service provider of the delivery (/SCDL/T_SP_A_ITEM)
    TYPES ty_t_sp_a_item TYPE STANDARD TABLE OF ty_s_sp_a_item WITH EMPTY KEY.

    TYPES:
      "! A record of an aspect of the service provider of the delivery: the key and the fields of /SCDL/S_SP_A_HEAD and /SCDL/S_SP_A_ITEM - a field the aspect does not have stays initial
      BEGIN OF ty_s_sp_record,
        docid          TYPE x LENGTH 16,
        itemid         TYPE x LENGTH 16,
        docno          TYPE c LENGTH 35,
        itemno         TYPE n LENGTH 10,
        doccat         TYPE c LENGTH 3,
        doctype        TYPE c LENGTH 4,
        itemcat        TYPE c LENGTH 3,
        itemtype       TYPE c LENGTH 4,
        manual         TYPE c LENGTH 1,
        productid      TYPE x LENGTH 16,
        productno      TYPE c LENGTH 40,
        batchno        TYPE c LENGTH 10,
        qty            TYPE p LENGTH 16 DECIMALS 14,
        uom            TYPE c LENGTH 3,
        stock_category TYPE c LENGTH 2,
        stock_usage    TYPE c LENGTH 1,
        stock_owner    TYPE c LENGTH 10,
      END OF ty_s_sp_record.
    "! Records of an aspect of the service provider of the delivery
    TYPES ty_t_sp_record TYPE STANDARD TABLE OF ty_s_sp_record WITH EMPTY KEY.

    TYPES:
      "! A status of an outbound delivery order: the key of its header and a row of the part STATUS of a header the query returns (/SCDL/DL_STATUS_STR)
      BEGIN OF ty_s_dlv_status,
        docid        TYPE x LENGTH 16,
        docno        TYPE c LENGTH 35,
        status_type  TYPE c LENGTH 3,
        status_value TYPE c LENGTH 1,
      END OF ty_s_dlv_status.
    "! Status of outbound delivery orders, one row per delivery and status type
    TYPES ty_t_dlv_status TYPE STANDARD TABLE OF ty_s_dlv_status WITH EMPTY KEY.

    CONSTANTS:
      "! Status types of a delivery (STATUS_TYPE, constants of /SCDL/IF_DL_STATUS_C)
      BEGIN OF cs_status_type,
        wave        TYPE c LENGTH 3 VALUE 'DWA',
        picking     TYPE c LENGTH 3 VALUE 'DPI',
        packing     TYPE c LENGTH 3 VALUE 'DPA',
        loading     TYPE c LENGTH 3 VALUE 'DLO',
        goods_issue TYPE c LENGTH 3 VALUE 'DGI',
      END OF cs_status_type.

    CONSTANTS:
      "! Values of a status (STATUS_VALUE)
      BEGIN OF cs_status_value,
        not_relevant TYPE c LENGTH 1 VALUE '0',
        not_started  TYPE c LENGTH 1 VALUE '1',
        partly       TYPE c LENGTH 1 VALUE '2',
        completed    TYPE c LENGTH 1 VALUE '9',
      END OF cs_status_value.

    "! Reads deliveries by their numbers
    "! @parameter iv_doccat  | the document category of the deliveries
    "! @parameter it_docno   | the delivery numbers
    "! @parameter is_read_options | fields of the parameter IS_READ_OPTIONS (DATA_RETRIVAL_ONLY,
    "!                             MIX_IN_OBJECT_INSTANCES, HEAD_PART_SELECT, ...). Not supplied:
    "!                             DATA_RETRIVAL_ONLY is set - the data is read, no delivery
    "!                             object is instantiated and nothing is locked
    "! @parameter is_include_data | fields of the parameter IS_INCLUDE_DATA: which parts of header and
    "!                             item are read (HEAD_TRANSPORT, ITEM_STATUS, ITEM_HIERARCHY, ...).
    "!                             Not supplied: what the method reads by default
    "! @parameter et_headers | the headers (ET_HEADERS of the method)
    "! @parameter et_items   | the items (ET_ITEMS of the method), each with its product, quantity and stock in one row
    METHODS query_by_docno
      IMPORTING
        iv_doccat       TYPE clike
        it_docno        TYPE string_table
        is_read_options TYPE any OPTIONAL
        is_include_data TYPE any OPTIONAL
      EXPORTING
        et_headers  TYPE ty_t_dlv_header
        et_items    TYPE ty_t_dlv_item
        ev_is_error TYPE abap_bool
        et_bapiret  TYPE bapirettab.

    "! Reads deliveries by their document ids
    "! @parameter it_docid   | rows of the table of the parameter IT_DOCID
    "!                         (document category, document id, item id)
    "! @parameter is_read_options | fields of the parameter IS_READ_OPTIONS (DATA_RETRIVAL_ONLY,
    "!                             MIX_IN_OBJECT_INSTANCES, HEAD_PART_SELECT, ...). Not supplied:
    "!                             DATA_RETRIVAL_ONLY is set - the data is read, no delivery
    "!                             object is instantiated and nothing is locked
    "! @parameter is_include_data | fields of the parameter IS_INCLUDE_DATA: which parts of header and
    "!                             item are read (HEAD_TRANSPORT, ITEM_STATUS, ITEM_HIERARCHY, ...).
    "!                             Not supplied: what the method reads by default
    "! @parameter et_headers | the headers (ET_HEADERS of the method)
    "! @parameter et_items   | the items (ET_ITEMS of the method), each with its product, quantity and stock in one row
    METHODS query_by_docid
      IMPORTING
        it_docid        TYPE STANDARD TABLE
        is_read_options TYPE any OPTIONAL
        is_include_data TYPE any OPTIONAL
      EXPORTING
        et_headers  TYPE ty_t_dlv_header
        et_items    TYPE ty_t_dlv_item
        ev_is_error TYPE abap_bool
        et_bapiret  TYPE bapirettab.

    "! Reads deliveries by selection conditions on logical field names
    "! @parameter iv_doccat    | the document category of the deliveries (PDO, PDI, ...)
    "! @parameter it_selection | the conditions, rows of the table of the parameter IT_SELECTION:
    "!                          FIELDNAME (a logical field name of the delivery, e.g. the
    "!                          constant SC_REFDOCNO_ERP_H of /SCDL/IF_DL_LOGFNAME_C for the
    "!                          ERP delivery number), SIGN, OPTION, LOW, HIGH
    "! @parameter is_read_options | as in query_by_docno( )
    "! @parameter is_include_data | as in query_by_docno( )
    "! @parameter et_headers   | the headers (ET_HEADERS of the method)
    "! @parameter et_items     | the items (ET_ITEMS of the method), each with its product, quantity and stock in one row
    METHODS query_by_selection
      IMPORTING
        iv_doccat       TYPE clike
        it_selection    TYPE STANDARD TABLE
        is_read_options TYPE any OPTIONAL
        is_include_data TYPE any OPTIONAL
      EXPORTING
        et_headers      TYPE ty_t_dlv_header
        et_items        TYPE ty_t_dlv_item
        ev_is_error     TYPE abap_bool
        et_bapiret      TYPE bapirettab.

    "! Reads the headers of outbound delivery orders as the warehouse monitor
    "! reads them (/SCWM/WHRHEAD_MON_OUT_COMMON)
    "! @parameter it_selection | rows of the table of the parameter IT_SELECTION
    "! @parameter et_data      | the headers (ET_DATA of the module)
    METHODS read_monitor_headers
      IMPORTING
        iv_lgnum     TYPE clike
        it_selection TYPE STANDARD TABLE
      EXPORTING
        et_data      TYPE ty_t_whrhead_out
        ev_is_error  TYPE abap_bool
        et_bapiret   TYPE bapirettab.

    "! Reads the items of outbound delivery orders as the warehouse monitor
    "! reads them (/SCWM/WHRITEM_MON_OUT_COMMON)
    "! @parameter it_selection | rows of the table of the parameter IT_SELECTION
    "! @parameter et_data      | the items (ET_DATA of the module)
    METHODS read_monitor_items
      IMPORTING
        iv_lgnum     TYPE clike
        it_selection TYPE STANDARD TABLE
      EXPORTING
        et_data      TYPE ty_t_whritem_out
        ev_is_error  TYPE abap_bool
        et_bapiret   TYPE bapirettab.

    "! Reads outbound delivery order headers (/SCDL/DB_PROCH_O) by ranges - an empty range does not restrict its field
    "! @parameter it_selopt   | ranges for any other field of /SCDL/DB_PROCH_O, by field name
    "! @parameter iv_max_rows | at most that many rows - 0: all, then a range is required
    "! @parameter et_data     | the headers
    METHODS read_out_headers_list
      IMPORTING
        it_docid     TYPE STANDARD TABLE OPTIONAL
        it_docno     TYPE STANDARD TABLE OPTIONAL
        it_selopt    TYPE zabaputil_cl_util_util_context=>ty_t_filter_multi OPTIONAL
        iv_max_rows  TYPE i DEFAULT 0
      EXPORTING
        et_data      TYPE ty_t_proch_o
        ev_is_error  TYPE abap_bool
        et_bapiret   TYPE bapirettab.

    "! Reads outbound delivery order items (/SCDL/DB_PROCI_O) by ranges - an empty range does not restrict its field
    "! @parameter it_selopt   | ranges for any other field of /SCDL/DB_PROCI_O, by field name
    "! @parameter iv_max_rows | at most that many rows - 0: all, then a range is required
    "! @parameter et_data     | the items
    METHODS read_out_items_list
      IMPORTING
        it_docid     TYPE STANDARD TABLE OPTIONAL
        it_itemid    TYPE STANDARD TABLE OPTIONAL
        it_docno     TYPE STANDARD TABLE OPTIONAL
        it_doccat    TYPE STANDARD TABLE OPTIONAL
        it_selopt    TYPE zabaputil_cl_util_util_context=>ty_t_filter_multi OPTIONAL
        iv_max_rows  TYPE i DEFAULT 0
      EXPORTING
        et_data      TYPE ty_t_proci_o
        ev_is_error  TYPE abap_bool
        et_bapiret   TYPE bapirettab.

    "! Reads inbound delivery headers (/SCDL/DB_PROCH_I) by ranges - an empty range does not restrict its field
    "! @parameter it_selopt   | ranges for any other field of /SCDL/DB_PROCH_I, by field name
    "! @parameter iv_max_rows | at most that many rows - 0: all, then a range is required
    "! @parameter et_data     | the headers
    METHODS read_in_headers_list
      IMPORTING
        it_docid     TYPE STANDARD TABLE OPTIONAL
        it_docno     TYPE STANDARD TABLE OPTIONAL
        it_selopt    TYPE zabaputil_cl_util_util_context=>ty_t_filter_multi OPTIONAL
        iv_max_rows  TYPE i DEFAULT 0
      EXPORTING
        et_data      TYPE ty_t_proch_i
        ev_is_error  TYPE abap_bool
        et_bapiret   TYPE bapirettab.
    "! Reads inbound delivery items (/SCDL/DB_PROCI_I) by ranges - an empty range does not restrict its field
    "! @parameter it_selopt   | ranges for any other field of /SCDL/DB_PROCI_I, by field name
    "! @parameter iv_max_rows | at most that many rows - 0: all, then a range is required
    "! @parameter et_data     | the items
    METHODS read_in_items_list
      IMPORTING
        it_docid     TYPE STANDARD TABLE OPTIONAL
        it_itemid    TYPE STANDARD TABLE OPTIONAL
        it_docno     TYPE STANDARD TABLE OPTIONAL
        it_doccat    TYPE STANDARD TABLE OPTIONAL
        it_selopt    TYPE zabaputil_cl_util_util_context=>ty_t_filter_multi OPTIONAL
        iv_max_rows  TYPE i DEFAULT 0
      EXPORTING
        et_data      TYPE ty_t_proci_i
        ev_is_error  TYPE abap_bool
        et_bapiret   TYPE bapirettab.

    "! Reads the inbound deliveries of a warehouse with their ship-from party, dates and status
    "! (/SCWM/CL_DLV_MANAGEMENT_PRD-&gt;QUERY for the document category PDI, with the header parts
    "! HEAD_PARTYLOC, HEAD_DATE and HEAD_STATUS) - an empty range does not restrict its field
    "! @parameter iv_lgnum  | the warehouse number
    "! @parameter it_docno  | range of the delivery numbers
    "! @parameter it_selopt | ranges for any other field of ty_s_whrhead_in, by field name
    "! @parameter et_data   | the deliveries, ordered by the planned delivery
    METHODS read_in_monitor_headers
      IMPORTING
        iv_lgnum     TYPE clike
        it_docno     TYPE STANDARD TABLE OPTIONAL
        it_selopt    TYPE zabaputil_cl_util_util_context=>ty_t_filter_multi OPTIONAL
      EXPORTING
        et_data      TYPE ty_t_whrhead_in
        ev_is_error  TYPE abap_bool
        et_bapiret   TYPE bapirettab.

    "! Reads the items of inbound deliveries of a warehouse with the quantities received and put away
    "! (/SCWM/CL_DLV_MANAGEMENT_PRD-&gt;QUERY for the document category PDI with the item parts PRODUCT,
    "! QTY and ITEM_STATUS; the quantity received from the document flow of the item, the quantity put
    "! away from the handling units of the delivery that left the goods receipt area)
    "! @parameter iv_lgnum | the warehouse number
    "! @parameter it_docno | range of the delivery numbers - empty: every inbound delivery of the warehouse
    "! @parameter et_data  | the items, by delivery and item number
    METHODS read_in_monitor_items
      IMPORTING
        iv_lgnum     TYPE clike
        it_docno     TYPE STANDARD TABLE OPTIONAL
      EXPORTING
        et_data      TYPE ty_t_whritem_in
        ev_is_error  TYPE abap_bool
        et_bapiret   TYPE bapirettab.

    "! Posts the goods receipt of quantities of items of an inbound delivery, each packed into a
    "! handling unit on the staging bay of the delivery or loose there (/SCWM/CL_DLV_MANAGEMENT_PRD:
    "! the quantities are packed with the packing of the delivery, /SCWM/CL_DLV_PACK_IBDL, then the
    "! goods receipt is posted with the action of the service provider of the inbound delivery,
    "! /SCWM/CL_SP_PRD_INB, POST_GR). Either every row is posted or none.
    "! @parameter iv_lgnum | the warehouse number
    "! @parameter iv_docno | the delivery number
    "! @parameter it_item  | the quantities, rows with the components of ty_s_gr_item by field name
    METHODS post_goods_receipt
      IMPORTING
        iv_lgnum     TYPE clike
        iv_docno     TYPE clike
        it_item      TYPE STANDARD TABLE
        iv_commit    TYPE abap_bool DEFAULT abap_false
      EXPORTING
        ev_is_error  TYPE abap_bool
        et_bapiret   TYPE bapirettab.

    "! Finds the document id of a delivery by its number (/SCWM/RF_DOCNO_TO_DOCID)
    "! @parameter iv_docno  | the delivery number
    "! @parameter iv_doccat | the document category of the delivery (PDI, PDO, ...)
    "! @parameter ev_docid  | the parameter EV_RDOCID, the GUID of the document
    METHODS read_docid
      IMPORTING
        iv_docno    TYPE clike
        iv_doccat   TYPE clike
      EXPORTING
        ev_docid    TYPE xstring
        ev_is_error TYPE abap_bool
        et_bapiret  TYPE bapirettab.

    "! Reads items of outbound delivery orders with the service provider of the delivery
    "! (/SCDL/CL_SP_PRD_OUT, QUERY with the query SC_QRY_ITEM of /SCDL/IF_SP_C). The rows
    "! carry DOCID and ITEMID, the key for sp_select_outbound( ).
    "! @parameter it_selection | the conditions, rows of a /SCDL/T_SP_SELECTION: FIELDNAME (a logical
    "!                          field name, see query_by_selection), SIGN, OPTION, LOW, HIGH
    "! @parameter et_items     | the items (rows of a /SCDL/T_SP_A_ITEM)
    METHODS sp_query_outbound_items
      IMPORTING
        it_selection TYPE STANDARD TABLE
      EXPORTING
        et_items     TYPE ty_t_sp_a_item
        ev_is_error  TYPE abap_bool
        et_bapiret   TYPE bapirettab.

    "! Reads one aspect of outbound delivery orders with the service provider of the
    "! delivery (/SCDL/CL_SP_PRD_OUT, SELECT) - for example the delivery terms of items
    "! or the customer fields of an item (aspect SC_ASP_ITEM_EEW_PRD).
    "! @parameter iv_aspect      | the aspect: name of a constant of /SCDL/IF_SP_C, e.g. SC_ASP_ITEM_DELTERM
    "! @parameter it_keys        | the keys, moved by field name into a table of iv_key_type
    "! @parameter iv_key_type    | table type of the keys of the aspect
    "! @parameter iv_record_type | table type of the aspect, e.g. /SCDL/T_SP_A_ITEM_DELTERM
    "! @parameter et_records     | the records of the aspect (rows of iv_record_type, by field name)
    METHODS sp_select_outbound
      IMPORTING
        iv_aspect      TYPE clike
        it_keys        TYPE STANDARD TABLE
        iv_key_type    TYPE clike DEFAULT '/SCDL/T_SP_K_ITEM'
        iv_record_type TYPE clike
      EXPORTING
        et_records     TYPE ty_t_sp_record
        ev_is_error    TYPE abap_bool
        et_bapiret     TYPE bapirettab.

    "! Reads the records that are related to others with the service provider of the delivery
    "! (/SCDL/CL_SP_PRD_OUT, SELECT_BY_RELATION) - for example the items of delivery headers
    "! @parameter iv_relation    | the relation: name of a constant of /SCDL/IF_SP_C, e.g. SC_REL_HEAD_TO_ITEM
    "! @parameter iv_aspect      | the aspect the records in it_records belong to: name of a constant
    "!                            of /SCDL/IF_SP_C, e.g. SC_ASP_HEAD
    "! @parameter it_records     | the records to start from, moved by field name into a table of iv_in_type
    "! @parameter iv_in_type     | table type of it_records, e.g. /SCDL/T_SP_K_HEAD
    "! @parameter iv_record_type | table type of the related records, e.g. /SCDL/T_SP_A_ITEM
    "! @parameter et_records     | the related records (rows of iv_record_type, by field name)
    METHODS sp_select_outbound_by_relation
      IMPORTING
        iv_relation    TYPE clike
        iv_aspect      TYPE clike
        it_records     TYPE STANDARD TABLE
        iv_in_type     TYPE clike DEFAULT '/SCDL/T_SP_K_HEAD'
        iv_record_type TYPE clike DEFAULT '/SCDL/T_SP_A_ITEM'
      EXPORTING
        et_records     TYPE ty_t_sp_record
        ev_is_error    TYPE abap_bool
        et_bapiret     TYPE bapirettab.

    "! Reads the status of outbound delivery orders - wave, picking, packing, loading and goods
    "! issue (/SCWM/CL_DLV_MANAGEMENT_PRD->QUERY with the status of the header, the part STATUS
    "! of each header). A delivery that does not exist is not in the result.
    "! @parameter it_docno | the delivery numbers, with or without leading zeros
    "! @parameter et_data  | one row per delivery and status type; a status type the delivery
    "!                       does not carry has no row
    METHODS read_out_status_list
      IMPORTING
        it_docno    TYPE string_table
      EXPORTING
        et_data     TYPE ty_t_dlv_status
        ev_is_error TYPE abap_bool
        et_bapiret  TYPE bapirettab.

    "! Posts the goods issue of outbound delivery orders (/SCWM/CL_SP_PRD_OUT, EXECUTE of the
    "! action goods issue, SAVE). All or nothing: when one delivery cannot be posted, none is.
    "! @parameter iv_lgnum | the warehouse number
    "! @parameter it_docno | the delivery numbers, with or without leading zeros
    METHODS post_goods_issue
      IMPORTING
        iv_lgnum    TYPE clike
        it_docno    TYPE string_table
        iv_commit   TYPE abap_bool DEFAULT abap_false
      EXPORTING
        ev_is_error TYPE abap_bool
        et_bapiret  TYPE bapirettab.

ENDINTERFACE.
