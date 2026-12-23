"! What the process "Kanban" (zcerp_cl_wm_mob_kan) needs of the system. The
"! process knows this interface only, so it runs under ABAP Unit with a test
"! double; the implementation that reaches the system through business-api
"! is zcerp_cl_wm_mob_kan_backend.
INTERFACE zcerp_if_wm_mob_kan_backend
  PUBLIC.

  "! a quantity: up to 15 digits before and 6 after the decimal point
  TYPES ty_quantity TYPE p LENGTH 16 DECIMALS 6.

  CONSTANTS:
    "! the status of a kanban container (PKBST)
    BEGIN OF c_status,
      waiting    TYPE string VALUE `1`,
      empty      TYPE string VALUE `2`,
      in_process TYPE string VALUE `3`,
      in_transit TYPE string VALUE `4`,
      full       TYPE string VALUE `5`,
      in_use     TYPE string VALUE `6`,
    END OF c_status.

  TYPES:
    "! a kanban container with what its control cycle says about it
    BEGIN OF ty_s_container,
      "! the kanban id as it is printed on the card, without leading zeros
      kanban        TYPE string,
      "! the control cycle, without leading zeros
      control_cycle TYPE string,
      "! the number of the container within its control cycle
      position      TYPE string,
      "! a value of c_status
      status        TYPE string,
      material      TYPE string,
      plant         TYPE string,
      supply_area   TYPE string,
      "! the kanban quantity of the control cycle
      quantity      TYPE ty_quantity,
      unit          TYPE string,
      "! what the container is - box, pallet ...
      container     TYPE string,
    END OF ty_s_container.

  TYPES:
    "! what the status change brought about
    BEGIN OF ty_s_result,
      status        TYPE string,
      "! the replenishment element an empty container triggered - purchase
      "! order, planned order or reservation, as text; initial: none
      replenishment TYPE string,
    END OF ty_s_result.

  "! Reads a kanban container and its control cycle.
  "! @parameter iv_kanban   | the kanban id as scanned
  "! @parameter ev_found    | abap_false: the container does not exist
  "! @parameter es_container | the container - initial when not found
  "! @parameter ev_is_error | the container could not be read
  "! @parameter et_message  | the messages of the backend, as text
  METHODS read_container
    IMPORTING
      iv_kanban    TYPE string
    EXPORTING
      ev_found     TYPE abap_bool
      es_container TYPE ty_s_container
      ev_is_error  TYPE abap_bool
      et_message   TYPE string_table.

  "! Sets the status of a kanban container and commits.
  "! @parameter iv_kanban   | the kanban id
  "! @parameter iv_status   | a value of c_status
  "! @parameter iv_quantity | full only: the actual quantity, when it is not
  "!                          the kanban quantity - 0: the kanban quantity
  "! @parameter iv_unit     | the unit of iv_quantity
  "! @parameter es_result   | the new status and the replenishment element
  "! @parameter ev_is_error | nothing was changed
  "! @parameter et_message  | the messages of the backend, as text
  METHODS set_status
    IMPORTING
      iv_kanban   TYPE string
      iv_status   TYPE string
      iv_quantity TYPE ty_quantity OPTIONAL
      iv_unit     TYPE string OPTIONAL
    EXPORTING
      es_result   TYPE ty_s_result
      ev_is_error TYPE abap_bool
      et_message  TYPE string_table.

ENDINTERFACE.
