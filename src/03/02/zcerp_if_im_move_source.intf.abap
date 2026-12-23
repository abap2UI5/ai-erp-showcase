"! <p class="shorttext synchronized" lang="en">Transfer posting - data source</p>
"!
"! What the transfer posting needs to read and post, and nothing about where
"! it comes from. <em>zcerp_cl_im_move_source_live</em> reads and posts
"! through business-api - in the system, or in the sample data of its mock.
"! The app holds its source between roundtrips, so a source is
"! serializable.
"!
"! The movement types of cs_movement name the kind of a posting. Which
"! movement type is posted for it is a setting (the demo configuration, read by
"! zcerp_cl_im_move_settings) - a system may post 311 as a movement type of
"! its own, a copy with other account determination or texts.
INTERFACE zcerp_if_im_move_source
  PUBLIC.

  INTERFACES if_serializable_object.

  "! A quantity in the unit of the stock row
  TYPES ty_quantity TYPE p LENGTH 13 DECIMALS 3.

  CONSTANTS:
    "! The movement types this app posts
    BEGIN OF cs_movement,
      " storage location to storage location
      location        TYPE string VALUE `311`,
      " plant to plant
      plant           TYPE string VALUE `301`,
      " quality inspection to unrestricted, and back
      from_inspection TYPE string VALUE `321`,
      to_inspection   TYPE string VALUE `322`,
      " blocked to unrestricted, and back
      from_blocked    TYPE string VALUE `343`,
      to_blocked      TYPE string VALUE `344`,
      " goods issue to a cost center
      cost_center     TYPE string VALUE `201`,
      " goods issue to a production or maintenance order
      order_issue     TYPE string VALUE `261`,
      " goods issue to a reservation - no movement type of its own: the
      " reservation brings it
      reservation     TYPE string VALUE `RES`,
    END OF cs_movement.

  " The movement type that is posted for a kind of posting
  TYPES:
    BEGIN OF ty_s_movement_set,
      " the kind of posting: a value of cs_movement
      movement_type TYPE string,
      " the movement type posted for it
      posted_type   TYPE string,
    END OF ty_s_movement_set.
  TYPES ty_t_movement_set TYPE STANDARD TABLE OF ty_s_movement_set WITH EMPTY KEY.

  " One row of stock of the plant: storage location and batch, the three
  " stock types
  TYPES:
    BEGIN OF ty_s_stock,
      material     TYPE string,
      description  TYPE string,
      plant        TYPE string,
      location     TYPE string,
      batch        TYPE string,
      unrestricted TYPE ty_quantity,
      inspection   TYPE ty_quantity,
      blocked      TYPE ty_quantity,
      unit         TYPE string,
    END OF ty_s_stock.
  TYPES ty_t_stock TYPE STANDARD TABLE OF ty_s_stock WITH EMPTY KEY.

  " One storage location of a plant
  TYPES:
    BEGIN OF ty_s_location,
      plant    TYPE string,
      location TYPE string,
      name     TYPE string,
    END OF ty_s_location.
  TYPES ty_t_location TYPE STANDARD TABLE OF ty_s_location WITH EMPTY KEY.

  " One movement type and its text
  TYPES:
    BEGIN OF ty_s_movement,
      movement_type TYPE string,
      text          TYPE string,
    END OF ty_s_movement.
  TYPES ty_t_movement TYPE STANDARD TABLE OF ty_s_movement WITH EMPTY KEY.

  " One posting: from where, how much, to where - the movement type says
  " which of the targets counts
  TYPES:
    BEGIN OF ty_s_posting,
      movement_type    TYPE string,
      material         TYPE string,
      plant            TYPE string,
      location         TYPE string,
      batch            TYPE string,
      quantity         TYPE ty_quantity,
      unit             TYPE string,
      " 311: the receiving storage location; 301: plant and storage location
      to_plant         TYPE string,
      to_location      TYPE string,
      " 201
      cost_center      TYPE string,
      " 261
      order_id         TYPE string,
      " RES: the reservation and its item
      reservation      TYPE string,
      reservation_item TYPE string,
      " the movement type posted - initial: movement_type itself
      posted_type      TYPE string,
      " the serial numbers of the quantity, for a material that has them
      serials          TYPE string_table,
    END OF ty_s_posting.

  "! The stock of a material in a plant, per storage location and batch -
  "! the plant's own stock, no special stock
  "! the plant's own stock, no special stock. Material, plant, storage
  "! location and batch are ranges of a select-option, each line in upper
  "! case
  "! @parameter material | required - initial: a message, no stock
  "! @parameter plant    | required - initial: a message, no stock
  "! @parameter location | initial: every storage location
  "! @parameter batch    | initial: every batch
  "! @parameter messages | what went wrong, as texts - then stock is empty
  METHODS stock_read
    IMPORTING
      material TYPE zabaputil_cl_util_util_context=>ty_t_range
      plant    TYPE zabaputil_cl_util_util_context=>ty_t_range
      location TYPE zabaputil_cl_util_util_context=>ty_t_range OPTIONAL
      batch    TYPE zabaputil_cl_util_util_context=>ty_t_range OPTIONAL
    EXPORTING
      stock    TYPE ty_t_stock
      messages TYPE string_table.

  "! The storage locations of a plant
  METHODS locations_read
    IMPORTING
      plant     TYPE string
    EXPORTING
      locations TYPE ty_t_location
      messages  TYPE string_table.

  "! The texts of the movement types in cs_movement, in the language of
  "! the user - a movement type without a text is left out
  METHODS movements_read
    EXPORTING
      movements TYPE ty_t_movement
      messages  TYPE string_table.

  "! The movement type posted for each kind of posting in cs_movement -
  "! one row per kind, the movement type itself where nothing is set up
  METHODS movement_sets_read
    EXPORTING
      movement_sets TYPE ty_t_movement_set
      messages      TYPE string_table.

  "! Posts one transfer posting or goods issue and commits it
  "! @parameter document | the material document - initial on an error
  "! @parameter year     | its year
  "! @parameter is_error | abap_true: nothing was posted, messages say why
  METHODS post
    IMPORTING
      posting  TYPE ty_s_posting
    EXPORTING
      document TYPE string
      year     TYPE string
      is_error TYPE abap_bool
      messages TYPE string_table.

ENDINTERFACE.
