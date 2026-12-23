"! EWM physical inventory. All /SCWM/ and /LIME/ objects are reached dynamically,
"! so the class activates in systems without EWM and fails only when it is called there.
"! A posting sets the warehouse number of its header in the EWM transaction manager before
"! the module (ewm_set_lgnum( )) and cleans the manager up after a commit (ewm_finish( )).
INTERFACE zabaputil_if_bus_ewm_pi
  PUBLIC.

    TYPES:
      "! The location of a physical inventory document item: fields of the component LOC_PARENT
      BEGIN OF ty_s_pi_loc,
        lgnum TYPE c LENGTH 4,
        lgtyp TYPE c LENGTH 4,
        lgpla TYPE c LENGTH 18,
      END OF ty_s_pi_loc.

    TYPES:
      "! The stock of a physical inventory document item: fields of the component STOCK_ITEM
      BEGIN OF ty_s_pi_stock,
        matid         TYPE x LENGTH 16,
        batchid       TYPE x LENGTH 16,
        charg         TYPE c LENGTH 10,
        cat           TYPE c LENGTH 2,
        owner         TYPE c LENGTH 10,
        owner_role    TYPE c LENGTH 2,
        entitled      TYPE c LENGTH 10,
        entitled_role TYPE c LENGTH 2,
        stock_usage   TYPE c LENGTH 1,
        stock_doccat  TYPE c LENGTH 3,
        stock_docno   TYPE c LENGTH 35,
        stock_itmno   TYPE n LENGTH 10,
      END OF ty_s_pi_stock.

    TYPES:
      "! The handling unit of a physical inventory document item: fields of the component HU_ITEM
      BEGIN OF ty_s_pi_hu,
        huident  TYPE c LENGTH 20,
        lgnum_hu TYPE c LENGTH 4,
      END OF ty_s_pi_hu.

    TYPES:
      "! The data of a physical inventory document item: fields of the component DATA of a row of /LIME/PI_T_ITEM_READ_GETSINGLE
      BEGIN OF ty_s_pi_item_data,
        guid_doc     TYPE x LENGTH 16,
        doc_number   TYPE c LENGTH 20,
        doc_year     TYPE n LENGTH 4,
        item_no      TYPE n LENGTH 6,
        process_type TYPE c LENGTH 2,
        lgnum        TYPE c LENGTH 4,
        doc_type     TYPE c LENGTH 2,
        doc_status   TYPE c LENGTH 4,
        reason       TYPE c LENGTH 4,
        priority     TYPE c LENGTH 1,
        count_date   TYPE p LENGTH 15 DECIMALS 0,
        count_user   TYPE c LENGTH 12,
        type_parent  TYPE c LENGTH 1,
        loc_parent   TYPE ty_s_pi_loc,
        type_item    TYPE c LENGTH 1,
        idx_item     TYPE c LENGTH 2,
        stock_item   TYPE ty_s_pi_stock,
        hu_item      TYPE ty_s_pi_hu,
      END OF ty_s_pi_item_data.

    TYPES:
      "! An item of a physical inventory document: a row of /LIME/PI_T_ITEM_READ_GETSINGLE, its data in the component DATA
      BEGIN OF ty_s_pi_item_read,
        data TYPE ty_s_pi_item_data,
      END OF ty_s_pi_item_read.
    "! Items of physical inventory documents
    TYPES ty_t_pi_item_read TYPE STANDARD TABLE OF ty_s_pi_item_read WITH EMPTY KEY.

    TYPES:
      "! A log entry of a physical inventory document header: fields of the rows of the parameter ET_LOGHEAD_READ of /LIME/PI_QUERY_DOC_IT_HEAD
      BEGIN OF ty_s_pi_loghead,
        guid_doc     TYPE x LENGTH 16,
        doc_number   TYPE c LENGTH 20,
        doc_year     TYPE n LENGTH 4,
        process_type TYPE c LENGTH 2,
        lgnum        TYPE c LENGTH 4,
      END OF ty_s_pi_loghead.
    "! Log entries of physical inventory document headers
    TYPES ty_t_pi_loghead TYPE STANDARD TABLE OF ty_s_pi_loghead WITH EMPTY KEY.

    TYPES:
      "! A log entry of a physical inventory document item: fields of the rows of the parameter ET_LOGITEM_READ of /LIME/PI_QUERY_DOC_IT_HEAD
      BEGIN OF ty_s_pi_logitem,
        guid_doc     TYPE x LENGTH 16,
        doc_number   TYPE c LENGTH 20,
        doc_year     TYPE n LENGTH 4,
        item_no      TYPE n LENGTH 6,
        process_type TYPE c LENGTH 2,
        lgnum        TYPE c LENGTH 4,
      END OF ty_s_pi_logitem.
    "! Log entries of physical inventory document items
    TYPES ty_t_pi_logitem TYPE STANDARD TABLE OF ty_s_pi_logitem WITH EMPTY KEY.

    TYPES:
      "! A row of the history of physical inventory documents: fields of the rows of the parameter ET_DATA of /SCWM/PI_DOC_HIST
      BEGIN OF ty_s_pi_doc_hist,
        lgnum      TYPE c LENGTH 4,
        doc_number TYPE c LENGTH 20,
        doc_year   TYPE n LENGTH 4,
        item_no    TYPE n LENGTH 6,
        doc_type   TYPE c LENGTH 2,
        doc_status TYPE c LENGTH 4,
        reason     TYPE c LENGTH 4,
        priority   TYPE c LENGTH 1,
        lgtyp      TYPE c LENGTH 4,
        lgpla      TYPE c LENGTH 18,
        matnr      TYPE c LENGTH 40,
        charg      TYPE c LENGTH 10,
        cat        TYPE c LENGTH 2,
        owner      TYPE c LENGTH 10,
        entitled   TYPE c LENGTH 10,
        huident    TYPE c LENGTH 20,
        count_date TYPE p LENGTH 15 DECIMALS 0,
        count_user TYPE c LENGTH 12,
      END OF ty_s_pi_doc_hist.
    "! History of physical inventory documents
    TYPES ty_t_pi_doc_hist TYPE STANDARD TABLE OF ty_s_pi_doc_hist WITH EMPTY KEY.

    TYPES:
      "! The text of a physical inventory document type: fields of /LIME/PI_DCTYTXT
      BEGIN OF ty_s_pi_dctytxt,
        spras        TYPE c LENGTH 1,
        process_type TYPE c LENGTH 2,
        doc_type     TYPE c LENGTH 2,
        text         TYPE c LENGTH 40,
      END OF ty_s_pi_dctytxt.
    "! Texts of physical inventory document types
    TYPES ty_t_pi_dctytxt TYPE STANDARD TABLE OF ty_s_pi_dctytxt WITH EMPTY KEY.

    "! Enters the count of physical inventory documents (/SCWM/PI_CALL_DOCUMENT_COUNT)
    "! @parameter is_head     | header data, the structure of the parameter IS_HEAD
    "! @parameter it_item     | counted items, the table type of the parameter IT_ITEM
    "! @parameter iv_simulate | abap_true: check only, nothing is counted
    METHODS count
      IMPORTING
        is_head     TYPE any
        it_item     TYPE STANDARD TABLE
        iv_simulate TYPE abap_bool DEFAULT abap_false
        iv_commit   TYPE abap_bool DEFAULT abap_false
      EXPORTING
        ev_is_error TYPE abap_bool
        et_bapiret  TYPE bapirettab.

    "! Activates or deactivates items of physical inventory documents
    "! (/SCWM/PI_CHANGE_CREATE_STATUS)
    "! @parameter is_head | the structure of the parameter IS_HEAD
    "! @parameter it_item | rows of the table of the parameter IT_ITEM
    METHODS change_status
      IMPORTING
        is_head   TYPE any
        it_item   TYPE STANDARD TABLE
        iv_commit TYPE abap_bool DEFAULT abap_false
      EXPORTING
        ev_is_error TYPE abap_bool
        et_bapiret  TYPE bapirettab.

    "! Reads physical inventory documents with their items by selection
    "! (/LIME/PI_QUERY_DOC_IT_HEAD)
    "! @parameter is_head    | selection of the document headers, the structure of the parameter IS_HEAD
    "! @parameter is_item    | selection of the document items, the structure of the parameter IS_ITEM
    "! @parameter et_loghead | the log of the headers (parameter ET_LOGHEAD_READ)
    "! @parameter et_item    | the items (parameter ET_ITEM_READ)
    "! @parameter et_logitem | the log of the items (parameter ET_LOGITEM_READ)
    METHODS read_documents
      IMPORTING
        is_head     TYPE any
        is_item     TYPE any
      EXPORTING
        et_loghead  TYPE ty_t_pi_loghead
        et_item     TYPE ty_t_pi_item_read
        et_logitem  TYPE ty_t_pi_logitem
        ev_is_error TYPE abap_bool
        et_bapiret  TYPE bapirettab.

    "! Reads the items of the physical inventory documents of a storage bin
    "! (/LIME/PI_QUERY_DOC_IT_HEAD): the selection is built here, a range of
    "! the bin where the selection of the system has one - the rows may hold
    "! other bins where it has none
    "! @parameter iv_lgpla | the storage bin - initial: all bins of the warehouse
    "! @parameter et_item  | the items (parameter ET_ITEM_READ)
    METHODS read_by_bin
      IMPORTING
        iv_lgnum    TYPE clike
        iv_lgpla    TYPE clike OPTIONAL
      EXPORTING
        et_item     TYPE ty_t_pi_item_read
        ev_is_error TYPE abap_bool
        et_bapiret  TYPE bapirettab.

    "! Reads the history of physical inventory documents as the warehouse
    "! monitor reads it (/SCWM/PI_DOC_HIST), without its selection screen
    "! @parameter it_tab_range | the selection, rows of the table of the parameter CT_TAB_RANGE
    "! @parameter et_data      | the history (parameter ET_DATA)
    METHODS read_history
      IMPORTING
        iv_lgnum     TYPE clike
        it_tab_range TYPE STANDARD TABLE
      EXPORTING
        et_data      TYPE ty_t_pi_doc_hist
        ev_is_error  TYPE abap_bool
        et_bapiret   TYPE bapirettab.

    "! Enters the count of one item of a physical inventory document with plain
    "! values (/SCWM/PI_CALL_DOCUMENT_COUNT): the item is read first
    "! (/LIME/PI_QUERY_DOC_IT_HEAD), and its process type, document type, stock
    "! data (owner, party entitled, stock type, product, batch) and location are
    "! taken from there. Counts either the stock of the item's product
    "! (iv_quantity in iv_unit, or iv_zero_count) or a handling unit as complete
    "! (iv_huident with iv_hu_complete). The item has to be active - see
    "! change_status( ).
    "! @parameter iv_doc_number  | the physical inventory document number
    "! @parameter iv_doc_year    | its year
    "! @parameter iv_item_no     | the item
    "! @parameter iv_quantity    | the counted quantity
    "! @parameter iv_unit        | its unit of measure (internal format)
    "! @parameter iv_matid       | the counted product - initial: that of the item;
    "!                             a product other than the item's is an error
    "! @parameter iv_matnr       | the counted product by its number - used when iv_matid is initial
    "! @parameter iv_charg       | the counted batch - initial: that of the item;
    "!                             a batch other than the item's is an error
    "! @parameter iv_huident     | the handling unit counted as complete
    "! @parameter iv_hu_complete | abap_true: iv_huident is counted as complete
    "! @parameter iv_zero_count  | abap_true: zero is counted, iv_quantity is ignored
    METHODS count_item
      IMPORTING
        iv_lgnum       TYPE clike
        iv_doc_number  TYPE clike
        iv_doc_year    TYPE clike
        iv_item_no     TYPE clike
        iv_quantity    TYPE numeric OPTIONAL
        iv_unit        TYPE clike OPTIONAL
        iv_matid       TYPE zabaputil_if_bus_ewm_stock=>ty_matid OPTIONAL
        iv_matnr       TYPE clike OPTIONAL
        iv_charg       TYPE clike OPTIONAL
        iv_huident     TYPE clike OPTIONAL
        iv_hu_complete TYPE abap_bool DEFAULT abap_false
        iv_zero_count  TYPE abap_bool DEFAULT abap_false
        iv_commit      TYPE abap_bool DEFAULT abap_false
      EXPORTING
        ev_is_error    TYPE abap_bool
        et_bapiret     TYPE bapirettab.

    "! Reads texts of physical inventory document types (/LIME/PI_DCTYTXT) by ranges - an empty range does not restrict its field
    "! @parameter it_selopt   | ranges for any other field of /LIME/PI_DCTYTXT, by field name
    "! @parameter iv_max_rows | at most that many rows - 0: all, then a range is required
    "! @parameter et_data     | the texts
    METHODS read_doc_type_texts_list
      IMPORTING
        it_spras     TYPE STANDARD TABLE OPTIONAL
        it_selopt    TYPE zabaputil_cl_util_util_context=>ty_t_filter_multi OPTIONAL
        iv_max_rows  TYPE i DEFAULT 0
      EXPORTING
        et_data      TYPE ty_t_pi_dctytxt
        ev_is_error  TYPE abap_bool
        et_bapiret   TYPE bapirettab.

    "! Reads a physical inventory document by the GUID of one of its items: the key of the
    "! item (/LIME/PI_DOCUMENT_GET_ITEM_KEY), then the document it belongs to
    "! (/LIME/PI_DOCUMENT_READ_SINGLE)
    "! @parameter iv_item_guid | the GUID of the document item
    "! @parameter et_item_read | the items of the document (parameter ET_ITEM_READ) - empty
    "!                          when the item is not found (an error message)
    METHODS read_by_item_guid
      IMPORTING
        iv_item_guid TYPE simple
      EXPORTING
        et_item_read TYPE ty_t_pi_item_read
        ev_is_error  TYPE abap_bool
        et_bapiret   TYPE bapirettab.


    "! Creates a physical inventory document with one item for a storage bin and activates
    "! it - the ad-hoc count of one bin, as the zero stock and the low stock check create it
    "! (/LIME/PI_DOCUMENT_CREATE, the item active at once). The item counts one product on
    "! the bin, or the bin as a whole. A bin that has an active item for the same product is
    "! an error. Commits with iv_commit, rolls back on an error.
    "! @parameter iv_lgpla        | the storage bin
    "! @parameter iv_matnr        | the product the item counts - initial: the whole bin
    "! @parameter iv_process_type | the physical inventory procedure, e.g. HL (ad hoc,
    "!                             storage-bin-specific)
    "! @parameter iv_reason       | the reason of the count - initial: none
    "! @parameter ev_doc_number   | the new document
    "! @parameter ev_doc_year     | its year
    "! @parameter ev_item_no      | its item
    METHODS create_for_bin
      IMPORTING
        iv_lgnum        TYPE clike
        iv_lgpla        TYPE clike
        iv_matnr        TYPE clike OPTIONAL
        iv_process_type TYPE clike
        iv_reason       TYPE clike OPTIONAL
        iv_commit       TYPE abap_bool DEFAULT abap_false
      EXPORTING
        ev_doc_number   TYPE string
        ev_doc_year     TYPE string
        ev_item_no      TYPE string
        ev_is_error     TYPE abap_bool
        et_bapiret      TYPE bapirettab.

ENDINTERFACE.
