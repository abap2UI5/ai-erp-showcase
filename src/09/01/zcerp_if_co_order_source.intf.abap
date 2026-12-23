"! <p class="shorttext synchronized" lang="en">Internal orders - data source</p>
"!
"! What the internal orders of a controlling area need to know and do, and
"! nothing about where it comes from. <em>zcerp_cl_co_order_source_live</em>
"! reads and creates through business-api - in the system, or with
"! source=demo in the sample controlling area 1000 of its mock
"! (zcerp_cl_99_app_source).
"!
"! The app keeps its source over the roundtrips - hence serializable.
INTERFACE zcerp_if_co_order_source
  PUBLIC.

  INTERFACES if_serializable_object.

  "! An amount in the currency of the controlling area
  TYPES ty_amount TYPE p LENGTH 15 DECIMALS 2.

  " An internal order with its dates and what it costs
  TYPES:
    BEGIN OF ty_s_order,
      " without leading zeros
      order           TYPE string,
      order_type      TYPE string,
      text            TYPE string,
      " the responsible cost center, without leading zeros
      cost_center     TYPE string,
      " CRTD, REL, TECO or CLSD - and its text
      status          TYPE string,
      status_text     TYPE string,
      entered         TYPE d,
      " the dates planned for the steps, and those reached (initial: not yet)
      release_plan    TYPE d,
      release         TYPE d,
      work_begin      TYPE d,
      work_end        TYPE d,
      completion_plan TYPE d,
      completion      TYPE d,
      close_plan      TYPE d,
      close           TYPE d,
      budget          TYPE ty_amount,
      plan            TYPE ty_amount,
      actual          TYPE ty_amount,
      " what open purchase orders will cost
      commitment      TYPE ty_amount,
      currency        TYPE string,
    END OF ty_s_order.
  TYPES ty_t_order TYPE STANDARD TABLE OF ty_s_order WITH EMPTY KEY.

  " A posting on an order: an actual cost or a commitment
  TYPES:
    BEGIN OF ty_s_cost,
      date         TYPE d,
      " abap_true: a commitment, abap_false: an actual cost
      commitment   TYPE abap_bool,
      cost_element TYPE string,
      element_text TYPE string,
      text         TYPE string,
      value        TYPE ty_amount,
    END OF ty_s_cost.
  TYPES ty_t_cost TYPE STANDARD TABLE OF ty_s_cost WITH EMPTY KEY.

  " A cost center that can be responsible for an order
  TYPES:
    BEGIN OF ty_s_cost_center,
      " without leading zeros
      cost_center TYPE string,
      text        TYPE string,
    END OF ty_s_cost_center.
  TYPES ty_t_cost_center TYPE STANDARD TABLE OF ty_s_cost_center WITH EMPTY KEY.

  " What a new order needs
  TYPES:
    BEGIN OF ty_s_new,
      order_type   TYPE string,
      text         TYPE string,
      company_code TYPE string,
      cost_center  TYPE string,
      work_begin   TYPE d,
      work_end     TYPE d,
      " the costs estimated when it is applied for
      estimated    TYPE ty_amount,
    END OF ty_s_new.

  "! The internal orders of a controlling area, with budget, plan, actual
  "! and commitment
  "! @parameter messages | what went wrong, as texts
  METHODS orders_read
    IMPORTING
      area     TYPE string
    EXPORTING
      orders   TYPE ty_t_order
      messages TYPE string_table.

  "! The actual costs and commitments of an order, the oldest first
  "! @parameter order    | without leading zeros
  "! @parameter messages | what went wrong, as texts
  METHODS costs_read
    IMPORTING
      area     TYPE string
      order    TYPE string
    EXPORTING
      costs    TYPE ty_t_cost
      messages TYPE string_table.

  "! The cost centers of a controlling area
  "! @parameter messages | what went wrong, as texts
  METHODS cost_centers_read
    IMPORTING
      area         TYPE string
    EXPORTING
      cost_centers TYPE ty_t_cost_center
      messages     TYPE string_table.

  "! Creates an order - or only checks it
  "! @parameter testrun  | abap_true: only checked, nothing created
  "! @parameter order    | the number of the new order, without leading zeros
  "! @parameter messages | what the system said, the success as well
  "! @parameter is_error | abap_true: nothing was created
  METHODS create
    IMPORTING
      area     TYPE string
      new      TYPE ty_s_new
      testrun  TYPE abap_bool DEFAULT abap_false
    EXPORTING
      order    TYPE string
      messages TYPE zabaputil_cl_util_util_context=>ty_t_msg
      is_error TYPE abap_bool.

ENDINTERFACE.
