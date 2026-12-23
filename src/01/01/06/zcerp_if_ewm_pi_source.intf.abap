"! <p class="shorttext synchronized" lang="en">Physical inventory - data source</p>
"!
"! What the physical inventory desk needs to know about a warehouse: the
"! items of its physical inventory documents with their status and book
"! quantity, and its storage bins with the date they were last counted.
"! <em>zcerp_cl_ewm_pi_source_live</em> reads EWM through business-api - the
"! system, or with source=demo the sample warehouse of its mock. A test puts
"! its own double behind the interface.
INTERFACE zcerp_if_ewm_pi_source
  PUBLIC.

  INTERFACES if_serializable_object.

  "! A quantity in the base unit of a product
  TYPES ty_quantity TYPE p LENGTH 13 DECIMALS 3.

  CONSTANTS:
    "! The status of a document item (DOC_STATUS)
    BEGIN OF cs_status,
      active    TYPE string VALUE `ACTI`,
      counted   TYPE string VALUE `COUN`,
      posted    TYPE string VALUE `POST`,
      recounted TYPE string VALUE `RECO`,
      inactive  TYPE string VALUE `INAC`,
    END OF cs_status.

  " An item of a physical inventory document
  TYPES:
    BEGIN OF ty_s_item,
      document      TYPE string,
      year          TYPE string,
      item          TYPE string,
      " the document type and the inventory procedure
      doc_type      TYPE string,
      process_type  TYPE string,
      " a value of cs_status
      status        TYPE string,
      storage_type  TYPE string,
      bin           TYPE string,
      " product number and text - empty for a handling unit counted as a whole
      product       TYPE string,
      description   TYPE string,
      hu            TYPE string,
      count_user    TYPE string,
      " the stock of the product on the bin in the system now
      book_quantity TYPE ty_quantity,
      unit          TYPE string,
    END OF ty_s_item.
  TYPES ty_t_item TYPE STANDARD TABLE OF ty_s_item WITH EMPTY KEY.

  " A storage bin and when it was counted last
  TYPES:
    BEGIN OF ty_s_bin,
      bin          TYPE string,
      storage_type TYPE string,
      " initial: never
      last_count   TYPE d,
    END OF ty_s_bin.
  TYPES ty_t_bin TYPE STANDARD TABLE OF ty_s_bin WITH EMPTY KEY.

  "! The items of the physical inventory documents of a warehouse
  "! @parameter messages | what went wrong or is incomplete, as texts
  METHODS items_read
    IMPORTING
      warehouse TYPE string
    EXPORTING
      items     TYPE ty_t_item
      messages  TYPE string_table.

  "! The storage bins of a warehouse with their last count
  "! @parameter messages | what went wrong or is incomplete, as texts
  METHODS bins_read
    IMPORTING
      warehouse TYPE string
    EXPORTING
      bins      TYPE ty_t_bin
      messages  TYPE string_table.

ENDINTERFACE.
