"! What the process "Create pick handling unit" (zcerp_cl_ewm_mob_phu)
"! needs of the warehouse. The process knows this interface only, so it
"! runs under ABAP Unit with a test double; the implementation that asks
"! EWM through business-api is zcerp_cl_ewm_mob_phu_backend.
INTERFACE zcerp_if_ewm_mob_phu_backend
  PUBLIC.

  TYPES:
    "! an open product task of a warehouse order
    BEGIN OF ty_s_task,
      task       TYPE string,
      source_bin TYPE string,
      "! the destination handling unit - the pick handling unit; initial: none yet
      dest_hu    TYPE string,
    END OF ty_s_task.
  TYPES ty_t_task TYPE STANDARD TABLE OF ty_s_task WITH EMPTY KEY.

  TYPES:
    "! a warehouse order
    BEGIN OF ty_s_order,
      order     TYPE string,
      "! the status of the order - C: completed
      status    TYPE string,
      "! the open product tasks
      t_task    TYPE ty_t_task,
      "! the handling units of the order
      t_hu      TYPE string_table,
    END OF ty_s_order.

  TYPES:
    "! what a posting reports
    BEGIN OF ty_s_result,
      "! nothing was posted
      is_error  TYPE abap_bool,
      "! the handling unit created
      hu        TYPE string,
      "! the messages of the backend, as text
      t_message TYPE string_table,
    END OF ty_s_result.

  "! A warehouse order with its open product tasks and its handling units.
  "! @raising z2ui5_cx_mob_error | the order does not exist or could not
  "!                                 be read
  METHODS read_order
    IMPORTING
      iv_warehouse  TYPE string
      iv_order      TYPE string
    RETURNING
      VALUE(result) TYPE ty_s_order
    RAISING
      z2ui5_cx_mob_error.

  "! The warehouse orders assigned to a resource.
  "! @raising z2ui5_cx_mob_error | they could not be read
  METHODS read_assigned_orders
    IMPORTING
      iv_warehouse  TYPE string
      iv_resource   TYPE string
    RETURNING
      VALUE(result) TYPE string_table
    RAISING
      z2ui5_cx_mob_error.

  "! Creates a handling unit of the packaging material on the bin and makes
  "! it the pick handling unit of the order - one commit; on an error
  "! nothing stays, not even the handling unit.
  "! @parameter iv_hu        | the number of the handling unit - initial: EWM
  "!                           assigns one
  "! @parameter iv_bin       | where the handling unit is created: where the
  "!                           picking starts
  METHODS create_pick_hu
    IMPORTING
      iv_warehouse  TYPE string
      iv_order      TYPE string
      iv_packaging  TYPE string
      iv_hu         TYPE string OPTIONAL
      iv_bin        TYPE string
    RETURNING
      VALUE(result) TYPE ty_s_result.

ENDINTERFACE.
