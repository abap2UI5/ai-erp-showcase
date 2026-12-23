"! What the process "Forklift check" (zcerp_cl_ewm_mob_chk) needs: the
"! questions, a place for the answers and the resource to log off. The
"! process knows this interface only, so it runs under ABAP Unit with a
"! test double; the implementation is zcerp_cl_ewm_mob_chk_backend.
INTERFACE zcerp_if_ewm_mob_chk_backend
  PUBLIC.

  TYPES:
    "! one answer of a check
    BEGIN OF ty_s_answer,
      question_no TYPE i,
      question    TYPE string,
      "! the worker found nothing wrong
      is_ok       TYPE abap_bool,
      "! what is wrong, as the worker typed it
      defect      TYPE string,
    END OF ty_s_answer.
  TYPES ty_t_answer TYPE STANDARD TABLE OF ty_s_answer WITH EMPTY KEY.

  TYPES:
    "! what a posting reports
    BEGIN OF ty_s_result,
      "! nothing was posted
      is_error  TYPE abap_bool,
      "! the check was saved before - nothing was saved now
      is_known  TYPE abap_bool,
      "! the messages of the backend, as text
      t_message TYPE string_table,
    END OF ty_s_result.

  "! The type of a resource (FORK, HAND, ...).
  "! @raising z2ui5_cx_mob_error | the resource does not exist or could
  "!                                 not be read
  METHODS read_resource_type
    IMPORTING
      iv_warehouse  TYPE string
      iv_resource   TYPE string
    RETURNING
      VALUE(result) TYPE string
    RAISING
      z2ui5_cx_mob_error.

  "! The questions set up for a resource type, in their order - first those
  "! of the type, else those of the warehouse without a type.
  "! @parameter result | empty: nothing set up
  METHODS read_questions
    IMPORTING
      iv_warehouse     TYPE string
      iv_resource_type TYPE string
    RETURNING
      VALUE(result)    TYPE string_table.

  "! Saves the answers of one check - a check saved before under the same id
  "! is not saved again (is_known).
  "! @parameter iv_check_id | the id of the check: the attempt of the work
  METHODS save
    IMPORTING
      iv_warehouse     TYPE string
      iv_resource      TYPE string
      iv_resource_type TYPE string
      iv_check_id      TYPE string
      it_answer        TYPE ty_t_answer
    RETURNING
      VALUE(result)    TYPE ty_s_result.

  "! Logs the resource off, so no work is assigned to it.
  METHODS log_off
    IMPORTING
      iv_warehouse  TYPE string
      iv_resource   TYPE string
    RETURNING
      VALUE(result) TYPE ty_s_result.

ENDINTERFACE.
