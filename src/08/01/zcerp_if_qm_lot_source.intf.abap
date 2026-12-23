"! <p class="shorttext synchronized" lang="en">Inspection lots - data source</p>
"!
"! What the apps of the inspection lots (zcerp_cl_qm_lot_app, the control
"! chart zcerp_cl_qm_spc_app) need to know and do, and nothing about where it
"! comes from. <em>zcerp_cl_qm_lot_source_live</em> reads and posts through
"! business-api - in the system, or with source=demo in the sample lots of
"! its mock (zcerp_cl_99_app_source).
"!
"! The app keeps its source over the roundtrips - hence serializable.
INTERFACE zcerp_if_qm_lot_source
  PUBLIC.

  INTERFACES if_serializable_object.

  "! A quantity in the unit of the lot
  TYPES ty_quantity TYPE p LENGTH 13 DECIMALS 3.
  "! A measured value, a nominal value, a tolerance
  TYPES ty_value TYPE p LENGTH 16 DECIMALS 4.

  " The valuation of a result and of a usage decision
  CONSTANTS:
    BEGIN OF c_valuation,
      accepted TYPE string VALUE `A`,
      rejected TYPE string VALUE `R`,
    END OF c_valuation.

  " What the user is looking for - an empty range does not restrict
  TYPES:
    BEGIN OF ty_s_filter,
      plant     TYPE zabaputil_cl_util_util_context=>ty_t_range,
      material  TYPE zabaputil_cl_util_util_context=>ty_t_range,
      batch     TYPE zabaputil_cl_util_util_context=>ty_t_range,
      lot       TYPE zabaputil_cl_util_util_context=>ty_t_range,
      " abap_true: only lots without a usage decision
      open_only TYPE abap_bool,
    END OF ty_s_filter.

  " One inspection lot
  TYPES:
    BEGIN OF ty_s_lot,
      lot          TYPE string,
      plant        TYPE string,
      " 01 goods receipt, 04 production, ...
      origin       TYPE string,
      material     TYPE string,
      description  TYPE string,
      batch        TYPE string,
      " the production order or the purchase order
      reference    TYPE string,
      vendor       TYPE string,
      quantity     TYPE ty_quantity,
      unit         TYPE string,
      " the samples taken from the lot
      sample_size  TYPE ty_quantity,
      created_on   TYPE d,
      end_date     TYPE d,
      " the usage decision is made
      decided      TYPE abap_bool,
      ud_code      TYPE string,
      ud_text      TYPE string,
      " c_valuation
      ud_valuation TYPE string,
      ud_by        TYPE string,
      ud_on        TYPE d,
      " what the decision posted
      free         TYPE ty_quantity,
      scrap        TYPE ty_quantity,
      blocked      TYPE ty_quantity,
    END OF ty_s_lot.
  TYPES ty_t_lot TYPE STANDARD TABLE OF ty_s_lot WITH EMPTY KEY.

  " One inspection characteristic of a lot
  TYPES:
    BEGIN OF ty_s_char,
      lot         TYPE string,
      operation   TYPE string,
      " its number in the plan: 0010
      char        TYPE string,
      " the master characteristic, the same in every lot of a plan
      master      TYPE string,
      text        TYPE string,
      unit        TYPE string,
      decimals    TYPE i,
      target      TYPE ty_value,
      upper       TYPE ty_value,
      lower       TYPE ty_value,
      sample_size TYPE i,
      " abap_true: answered with a code of its selected set, not measured
      coded        TYPE abap_bool,
      " the selected set of a coded characteristic and its plant
      selected_set TYPE string,
      set_plant    TYPE string,
      catalog_type TYPE string,
    END OF ty_s_char.
  TYPES ty_t_char TYPE STANDARD TABLE OF ty_s_char WITH EMPTY KEY.

  " One measured value of a sample
  TYPES:
    BEGIN OF ty_s_result,
      lot       TYPE string,
      operation TYPE string,
      char      TYPE string,
      sample    TYPE i,
      value     TYPE ty_value,
      " c_valuation
      valuation TYPE string,
      inspector TYPE string,
      date      TYPE d,
      " the answer of a coded characteristic - then value is not used
      code_group TYPE string,
      code       TYPE string,
    END OF ty_s_result.
  TYPES ty_t_result TYPE STANDARD TABLE OF ty_s_result WITH EMPTY KEY.

  " A code of a selected set: an answer a coded characteristic allows
  TYPES:
    BEGIN OF ty_s_set_code,
      selected_set TYPE string,
      set_plant    TYPE string,
      group        TYPE string,
      code         TYPE string,
      text         TYPE string,
      " c_valuation
      valuation    TYPE string,
    END OF ty_s_set_code.
  TYPES ty_t_set_code TYPE STANDARD TABLE OF ty_s_set_code WITH EMPTY KEY.

  " A code of the usage decision
  TYPES:
    BEGIN OF ty_s_code,
      group     TYPE string,
      code      TYPE string,
      text      TYPE string,
      " c_valuation
      valuation TYPE string,
    END OF ty_s_code.
  TYPES ty_t_code TYPE STANDARD TABLE OF ty_s_code WITH EMPTY KEY.

  " A usage decision: the code and where the quantity of the lot goes
  TYPES:
    BEGIN OF ty_s_decision,
      group   TYPE string,
      code    TYPE string,
      free    TYPE ty_quantity,
      scrap   TYPE ty_quantity,
      blocked TYPE ty_quantity,
    END OF ty_s_decision.

  " Control limits frozen for a characteristic of a material: of the means
  " (x-bar chart) and of the standard deviations (s chart). Frozen, they are
  " no longer computed from the decided lots - new lots are judged against them.
  TYPES:
    BEGIN OF ty_s_limits,
      plant     TYPE string,
      material  TYPE string,
      master    TYPE string,
      center    TYPE ty_value,
      ucl       TYPE ty_value,
      lcl       TYPE ty_value,
      s_center  TYPE ty_value,
      s_ucl     TYPE ty_value,
      s_lcl     TYPE ty_value,
      frozen_on TYPE d,
      frozen_by TYPE string,
    END OF ty_s_limits.

  "! The lots that match the filter, the newest first
  "! @parameter messages | what went wrong, as texts - then lots is empty
  METHODS lots_read
    IMPORTING
      filter   TYPE ty_s_filter
    EXPORTING
      lots     TYPE ty_t_lot
      messages TYPE string_table.

  "! One lot with its usage decision
  "! @parameter messages | what went wrong, as texts - then header is initial
  METHODS lot_read
    IMPORTING
      lot      TYPE string
    EXPORTING
      header   TYPE ty_s_lot
      messages TYPE string_table.

  "! The characteristics and the measured values of lots - in one call
  "! @parameter lots     | the lot numbers
  "! @parameter messages | what went wrong, as texts
  METHODS results_read
    IMPORTING
      lots     TYPE string_table
    EXPORTING
      chars    TYPE ty_t_char
      results  TYPE ty_t_result
      messages TYPE string_table.

  "! Records measured values of one operation of a lot - a value of a
  "! sample that is there already is replaced; a coded characteristic is
  "! recorded with code_group and code
  "! @parameter messages | what the system said, the success as well
  "! @parameter is_error | abap_true: nothing was recorded
  METHODS results_record
    IMPORTING
      lot       TYPE string
      operation TYPE string
      results   TYPE ty_t_result
    EXPORTING
      messages  TYPE string_table
      is_error  TYPE abap_bool.

  "! The answers the coded characteristics allow: the codes of their
  "! selected sets, each set read once
  "! @parameter chars    | the characteristics - the coded ones count
  "! @parameter messages | what went wrong, as texts
  METHODS set_codes_read
    IMPORTING
      chars    TYPE ty_t_char
    EXPORTING
      codes    TYPE ty_t_set_code
      messages TYPE string_table.

  "! The codes of the usage decision
  METHODS codes_read
    EXPORTING
      codes    TYPE ty_t_code
      messages TYPE string_table.

  "! Makes the usage decision of a lot and posts its quantities
  "! @parameter messages | what the system said, the success as well
  "! @parameter is_error | abap_true: nothing was posted
  METHODS decide
    IMPORTING
      lot      TYPE string
      decision TYPE ty_s_decision
    EXPORTING
      messages TYPE string_table
      is_error TYPE abap_bool.

  "! The control limits frozen for a characteristic of a material
  "! @parameter limits   | initial: none are frozen
  "! @parameter messages | what went wrong, as texts
  METHODS limits_read
    IMPORTING
      plant    TYPE string
      material TYPE string
      master   TYPE string
    EXPORTING
      limits   TYPE ty_s_limits
      messages TYPE string_table.

  "! Freezes the control limits of a characteristic of a material - the
  "! ones frozen before are replaced
  "! @parameter messages | what happened, the success as well
  "! @parameter is_error | abap_true: nothing was saved
  METHODS limits_save
    IMPORTING
      limits   TYPE ty_s_limits
    EXPORTING
      messages TYPE string_table
      is_error TYPE abap_bool.

  "! Releases the frozen control limits - they are computed again
  "! @parameter messages | what happened, the success as well
  "! @parameter is_error | abap_true: nothing was deleted
  METHODS limits_delete
    IMPORTING
      plant    TYPE string
      material TYPE string
      master   TYPE string
    EXPORTING
      messages TYPE string_table
      is_error TYPE abap_bool.

ENDINTERFACE.
