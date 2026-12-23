"! What the inventory apps need from the system. The application
"! implements it on its inventory management; the apps know this
"! interface only, so they run under ABAP Unit and on the sample data
"! without any system.
"!
"! Inventory asks for no warehouse number (c_area is an area without one):
"! in which plant the user works, which movement is posted and where the
"! goods are taken from is set up in the application - per user, for
"! example.
INTERFACE z2ui5_if_mob_mm_backend
  PUBLIC.

  "! the area of the start screen the inventory apps belong to
  CONSTANTS c_area TYPE string VALUE `MM`.

  "! the token kind of a storage location - a kind of these apps, not of
  "! the framework: it is taken on trust and checked with sloc_exists
  CONSTANTS c_kind_sloc TYPE string VALUE `STORAGE_LOCATION`.

  "! the object of the step that takes the receiving storage location
  CONSTANTS c_object_dest_sloc TYPE string VALUE `DEST_SLOC`.

  TYPES:
    "! what is set up for the transfer postings of the user
    BEGIN OF ty_s_setup,
      plant       TYPE string,
      "! the storage location the goods are taken from
      source_sloc TYPE string,
    END OF ty_s_setup.

  TYPES:
    "! what there is of a product in the storage location the goods are
    "! taken from
    BEGIN OF ty_s_stock,
      product      TYPE string,
      product_text TYPE string,
      "! unrestricted stock in plain notation with a decimal point
      quantity     TYPE string,
      "! the base unit of the product
      unit         TYPE string,
    END OF ty_s_stock.

  TYPES:
    BEGIN OF ty_s_item,
      product  TYPE string,
      "! in plain notation with a decimal point
      quantity TYPE string,
      unit     TYPE string,
    END OF ty_s_item.
  TYPES ty_t_item TYPE STANDARD TABLE OF ty_s_item WITH EMPTY KEY.

  "! What is set up for the user.
  "! @raising z2ui5_cx_mob_error | nothing is set up - no transfer can be
  "!                          posted
  METHODS setup_read
    RETURNING
      VALUE(result) TYPE ty_s_setup
    RAISING
      z2ui5_cx_mob_error.

  "! Whether the storage location exists in the plant.
  METHODS sloc_exists
    IMPORTING
      iv_sloc       TYPE clike
    RETURNING
      VALUE(result) TYPE abap_bool
    RAISING
      z2ui5_cx_mob_error.

  "! The stock of a product in the storage location the goods are taken
  "! from.
  "! @parameter result | product initial: the plant does not keep it
  METHODS stock_read
    IMPORTING
      iv_product    TYPE clike
    RETURNING
      VALUE(result) TYPE ty_s_stock
    RAISING
      z2ui5_cx_mob_error.

  "! Posts the transfer: one material document with one item per line,
  "! all of them or none, and its COMMIT. Safe to call again with the same
  "! attempt id - the document of that attempt comes back, nothing is
  "! posted twice.
  "! @parameter iv_dest_sloc | the receiving storage location
  "! @parameter iv_attempt   | z2ui5_if_mob_types=>ty_s_context-attempt_id
  "! @parameter result       | the number of the material document
  "! @raising z2ui5_cx_mob_error  | nothing was posted, and why
  METHODS transfer_post
    IMPORTING
      iv_dest_sloc  TYPE clike
      it_item       TYPE ty_t_item
      iv_attempt    TYPE clike
    RETURNING
      VALUE(result) TYPE string
    RAISING
      z2ui5_cx_mob_error.

ENDINTERFACE.
