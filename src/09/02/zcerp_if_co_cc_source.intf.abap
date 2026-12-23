"! <p class="shorttext synchronized" lang="en">Cost center plan and actual - data source</p>
"!
"! What the plan and actual of a cost center needs to know and do, and
"! nothing about where it comes from. <em>zcerp_cl_co_cc_source_live</em>
"! reads and posts through business-api - in the system, or with
"! source=demo in the sample controlling area 1000 of its mock
"! (zcerp_cl_99_app_source).
"!
"! The app keeps its source over the roundtrips - hence serializable.
INTERFACE zcerp_if_co_cc_source
  PUBLIC.

  INTERFACES if_serializable_object.

  "! An amount in the currency of the controlling area
  TYPES ty_amount TYPE p LENGTH 15 DECIMALS 2.
  "! The amounts of the twelve periods, January first
  TYPES ty_t_amount TYPE STANDARD TABLE OF ty_amount WITH EMPTY KEY.

  " One cost center
  TYPES:
    BEGIN OF ty_s_cost_center,
      " without leading zeros
      cost_center TYPE string,
      text        TYPE string,
      description TYPE string,
      responsible TYPE string,
    END OF ty_s_cost_center.
  TYPES ty_t_cost_center TYPE STANDARD TABLE OF ty_s_cost_center WITH EMPTY KEY.

  " The plan and actual of a cost center for one cost element
  TYPES:
    BEGIN OF ty_s_line,
      " without leading zeros
      cost_element TYPE string,
      text         TYPE string,
      " a primary cost element - planned here; a secondary one comes from
      " the allocations
      primary      TYPE abap_bool,
      " twelve periods each
      plan         TYPE ty_t_amount,
      actual       TYPE ty_t_amount,
    END OF ty_s_line.
  TYPES ty_t_line TYPE STANDARD TABLE OF ty_s_line WITH EMPTY KEY.

  "! The cost centers of a controlling area valid today, by number
  "! @parameter messages | what went wrong, as texts
  METHODS cost_centers_read
    IMPORTING
      area         TYPE string
    EXPORTING
      cost_centers TYPE ty_t_cost_center
      messages     TYPE string_table.

  "! The plan and actual of a cost center in a fiscal year, per cost
  "! element: every primary cost element of the controlling area, planned
  "! or not, and the secondary ones that carry a value
  "! @parameter messages | what went wrong, as texts - then lines is empty
  METHODS lines_read
    IMPORTING
      area        TYPE string
      year        TYPE string
      cost_center TYPE string
    EXPORTING
      lines       TYPE ty_t_line
      messages    TYPE string_table.

  "! Posts the plan of the primary cost elements given - all twelve
  "! periods, a period of 0 is planned as 0
  "! @parameter messages | what the system said, the success as well
  "! @parameter is_error | abap_true: nothing was posted
  METHODS plan_save
    IMPORTING
      area        TYPE string
      year        TYPE string
      cost_center TYPE string
      lines       TYPE ty_t_line
    EXPORTING
      messages    TYPE string_table
      is_error    TYPE abap_bool.

ENDINTERFACE.
