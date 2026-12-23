"! What the process "Faulty handling unit" (zcerp_cl_ewm_mob_err) needs of
"! the warehouse. The process knows this interface only, so it runs under
"! ABAP Unit with a test double; the implementation that asks EWM through
"! business-api is zcerp_cl_ewm_mob_err_backend.
INTERFACE zcerp_if_ewm_mob_err_backend
  PUBLIC.

  TYPES:
    "! what a posting reports
    BEGIN OF ty_s_result,
      "! nothing was posted
      is_error  TYPE abap_bool,
      "! the warehouse task - initial on an error
      task      TYPE string,
      "! the messages of the backend, as text
      t_message TYPE string_table,
    END OF ty_s_result.

  "! The storage bin a handling unit is on, read from the database.
  "! @parameter result | initial: the handling unit is on no bin
  "! @raising z2ui5_cx_mob_error | the handling unit does not exist or
  "!                                 could not be read
  METHODS read_hu_bin
    IMPORTING
      iv_warehouse  TYPE string
      iv_hu         TYPE string
    RETURNING
      VALUE(result) TYPE string
    RAISING
      z2ui5_cx_mob_error.

  "! The open warehouse tasks that take the handling unit as their source.
  "! @parameter result | the task numbers - empty: none
  "! @raising z2ui5_cx_mob_error | they could not be read
  METHODS read_open_tasks
    IMPORTING
      iv_warehouse  TYPE string
      iv_hu         TYPE string
    RETURNING
      VALUE(result) TYPE string_table
    RAISING
      z2ui5_cx_mob_error.

  "! Moves the handling unit to the bin with a warehouse task that is
  "! confirmed at once, under an exclusive lock of the handling unit; one
  "! commit, rolled back on an error.
  METHODS move
    IMPORTING
      iv_warehouse    TYPE string
      iv_hu           TYPE string
      iv_process_type TYPE string
      iv_dest_bin     TYPE string
    RETURNING
      VALUE(result)   TYPE ty_s_result.

ENDINTERFACE.
