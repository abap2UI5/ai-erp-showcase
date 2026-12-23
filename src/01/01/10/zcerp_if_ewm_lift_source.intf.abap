"! <p class="shorttext synchronized" lang="en">Vertical lifts - data source</p>
"!
"! What the apps of the vertical lifts need to know and to post, and nothing
"! about where it comes from. A lift is a storage type of EWM, a tray one of
"! its storage bins with lift (aisle), column (stack) and tray (level); the
"! openings of a lift are its bins without them, a work center of the
"! warehouse stands at each. The stock and the work come from EWM. What EWM
"! does not know - the height of a tray and the compartments on it, with the
"! product each one holds, and the templates of compartments - is kept in
"! the own tables zcerp_ewm_ltray, zcerp_ewm_ltcmp and zcerp_ewm_lttpl.
"! <em>zcerp_cl_ewm_lift_source_live</em> implements it with business-api.
INTERFACE zcerp_if_ewm_lift_source
  PUBLIC.

  "! A quantity, a weight or a volume
  TYPES ty_amount TYPE p LENGTH 13 DECIMALS 3.

  " One tray: a storage bin of a lift
  TYPES:
    BEGIN OF ty_s_tray,
      bin           TYPE string,
      lift          TYPE string,
      " 01 at the front, 02 at the back
      column        TYPE string,
      tray          TYPE string,
      " in mm - 0: not maintained
      height        TYPE i,
      " the template its compartments were made from - initial: drawn by hand
      template      TYPE string,
      max_weight    TYPE ty_amount,
      weight        TYPE ty_amount,
      weight_unit   TYPE string,
      max_volume    TYPE ty_amount,
      volume        TYPE ty_amount,
      volume_unit   TYPE string,
      putaway_block TYPE abap_bool,
      removal_block TYPE abap_bool,
    END OF ty_s_tray.
  TYPES ty_t_tray TYPE STANDARD TABLE OF ty_s_tray WITH EMPTY KEY.

  " One compartment of a tray on its grid of 12 x 4 cells
  TYPES:
    BEGIN OF ty_s_compartment,
      bin     TYPE string,
      " A01, A02 ... - unique on the tray
      id      TYPE string,
      x       TYPE i,
      y       TYPE i,
      width   TYPE i,
      depth   TYPE i,
      " stays where it is when a template is applied or the tray is edited
      locked  TYPE abap_bool,
      " the product the compartment holds - initial: free
      product TYPE string,
    END OF ty_s_compartment.
  TYPES ty_t_compartment TYPE STANDARD TABLE OF ty_s_compartment WITH EMPTY KEY.

  " One quant on a tray - loose, a lift holds no handling units
  TYPES:
    BEGIN OF ty_s_stock,
      bin         TYPE string,
      product     TYPE string,
      description TYPE string,
      batch       TYPE string,
      quantity    TYPE ty_amount,
      unit        TYPE string,
      weight      TYPE ty_amount,
      weight_unit TYPE string,
      " days since the goods receipt
      age         TYPE i,
    END OF ty_s_stock.
  TYPES ty_t_stock TYPE STANDARD TABLE OF ty_s_stock WITH EMPTY KEY.

  " One open warehouse task of a lift: from a tray or onto one
  TYPES:
    BEGIN OF ty_s_task,
      task          TYPE string,
      warehouse_order TYPE string,
      " PICK out of a tray, PUTAWAY onto one, MOVE (a replenishment) out of one
      kind          TYPE string,
      process_type  TYPE string,
      product       TYPE string,
      description   TYPE string,
      batch         TYPE string,
      quantity      TYPE ty_amount,
      unit          TYPE string,
      source_bin    TYPE string,
      dest_bin      TYPE string,
      dest_hu       TYPE string,
      " the tray the task is about and its lift
      tray          TYPE string,
      lift          TYPE string,
      " minutes since it was created
      age           TYPE i,
    END OF ty_s_task.
  TYPES ty_t_task TYPE STANDARD TABLE OF ty_s_task WITH EMPTY KEY.

  " One work center at the opening of a lift
  TYPES:
    BEGIN OF ty_s_workplace,
      workplace TYPE string,
      lift      TYPE string,
      opening   TYPE string,
    END OF ty_s_workplace.
  TYPES ty_t_workplace TYPE STANDARD TABLE OF ty_s_workplace WITH EMPTY KEY.

  " One compartment of a template
  TYPES:
    BEGIN OF ty_s_template,
      template TYPE string,
      text     TYPE string,
      id       TYPE string,
      x        TYPE i,
      y        TYPE i,
      width    TYPE i,
      depth    TYPE i,
    END OF ty_s_template.
  TYPES ty_t_template TYPE STANDARD TABLE OF ty_s_template WITH EMPTY KEY.

  " What is known of a product for the choice of a tray
  TYPES:
    BEGIN OF ty_s_product,
      product     TYPE string,
      description TYPE string,
      unit        TYPE string,
      " per piece of the base unit
      weight      TYPE ty_amount,
      weight_unit TYPE string,
      volume      TYPE ty_amount,
      volume_unit TYPE string,
    END OF ty_s_product.

  "! The trays of the lifts of a storage type, their compartments, the stock on
  "! them and the work centers at the openings
  "! @parameter title    | the description of the storage type
  "! @parameter messages | what went wrong, as texts - then trays is empty
  METHODS lifts_read
    IMPORTING
      warehouse    TYPE string
      storage_type TYPE string
    EXPORTING
      title        TYPE string
      trays        TYPE ty_t_tray
      compartments TYPE ty_t_compartment
      stock        TYPE ty_t_stock
      workplaces   TYPE ty_t_workplace
      messages     TYPE string_table.

  "! The open warehouse tasks that take goods out of a tray of the storage type
  "! or bring them onto one, the oldest first
  METHODS tasks_read
    IMPORTING
      warehouse    TYPE string
      storage_type TYPE string
    EXPORTING
      tasks        TYPE ty_t_task
      messages     TYPE string_table.

  "! Confirms a warehouse task - with less than planned the difference is
  "! posted with the exception code of the warehouse for a difference; 0 when
  "! the compartment was empty, EWM then looks for the goods elsewhere
  "! @parameter quantity | what was moved
  "! @parameter dest_hu  | the tote the goods went into - initial: as planned
  METHODS task_confirm
    IMPORTING
      warehouse TYPE string
      task      TYPE ty_s_task
      quantity  TYPE ty_amount
      dest_hu   TYPE string OPTIONAL
    EXPORTING
      messages  TYPE string_table.

  "! Puts goods away onto a tray: a warehouse task from the bin they wait on,
  "! confirmed at once
  "! @parameter task | the number of the warehouse task
  METHODS putaway
    IMPORTING
      warehouse TYPE string
      product   TYPE string
      batch     TYPE string OPTIONAL
      quantity  TYPE ty_amount
      unit      TYPE string
      from_bin  TYPE string
      to_bin    TYPE string
    EXPORTING
      task      TYPE string
      messages  TYPE string_table.

  "! Where goods of a product wait to be put away: the bins of the storage
  "! type given with its stock, the most first
  METHODS waiting_read
    IMPORTING
      warehouse    TYPE string
      storage_type TYPE string
      product      TYPE string
      batch        TYPE string OPTIONAL
    EXPORTING
      stock        TYPE ty_t_stock
      messages     TYPE string_table.

  "! Weight and volume of a product
  METHODS product_read
    IMPORTING
      warehouse TYPE string
      product   TYPE string
    EXPORTING
      result    TYPE ty_s_product
      messages  TYPE string_table.

  "! Saves the height and the compartments of trays: the compartments given
  "! replace those of their trays
  METHODS trays_save
    IMPORTING
      warehouse    TYPE string
      trays        TYPE ty_t_tray
      compartments TYPE ty_t_compartment
    EXPORTING
      messages     TYPE string_table.

  "! The templates of compartments
  METHODS templates_read
    EXPORTING
      templates TYPE ty_t_template
      messages  TYPE string_table.

  "! Saves a template: its compartments replace those it had
  METHODS template_save
    IMPORTING
      template     TYPE string
      compartments TYPE ty_t_template
    EXPORTING
      messages     TYPE string_table.

ENDINTERFACE.
