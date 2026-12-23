"! <p class="shorttext synchronized" lang="en">Activity allocation - data source</p>
"!
"! What the entry of an activity allocation needs to know and do, and
"! nothing about where it comes from. <em>zcerp_cl_co_alloc_source_live</em>
"! reads and posts through business-api - in the system, or with
"! source=demo in the sample controlling area 1000 of its mock
"! (zcerp_cl_99_app_source).
"!
"! The app keeps its source over the roundtrips - hence serializable.
INTERFACE zcerp_if_co_alloc_source
  PUBLIC.

  INTERFACES if_serializable_object.

  "! A quantity of an activity
  TYPES ty_quantity TYPE p LENGTH 13 DECIMALS 3.
  "! An amount in the currency of the controlling area
  TYPES ty_amount TYPE p LENGTH 15 DECIMALS 2.

  " A cost center that sends or receives
  TYPES:
    BEGIN OF ty_s_cost_center,
      " without leading zeros
      cost_center TYPE string,
      text        TYPE string,
    END OF ty_s_cost_center.
  TYPES ty_t_cost_center TYPE STANDARD TABLE OF ty_s_cost_center WITH EMPTY KEY.

  " An activity type a cost center sends, with its planned price
  TYPES:
    BEGIN OF ty_s_activity,
      cost_center   TYPE string,
      activity_type TYPE string,
      text          TYPE string,
      unit          TYPE string,
      price         TYPE ty_amount,
      " the price is for that many units
      price_unit    TYPE i,
      currency      TYPE string,
    END OF ty_s_activity.
  TYPES ty_t_activity TYPE STANDARD TABLE OF ty_s_activity WITH EMPTY KEY.

  " An internal order that can receive - released, not completed
  TYPES:
    BEGIN OF ty_s_order,
      " without leading zeros
      order TYPE string,
      text  TYPE string,
    END OF ty_s_order.
  TYPES ty_t_order TYPE STANDARD TABLE OF ty_s_order WITH EMPTY KEY.

  " The header of an allocation
  TYPES:
    BEGIN OF ty_s_header,
      posting_date TYPE d,
      text         TYPE string,
    END OF ty_s_header.

  " A line: what a cost center sends to a cost center or to an order
  TYPES:
    BEGIN OF ty_s_item,
      sender          TYPE string,
      activity_type   TYPE string,
      quantity        TYPE ty_quantity,
      unit            TYPE string,
      rec_cost_center TYPE string,
      rec_order       TYPE string,
      text            TYPE string,
    END OF ty_s_item.
  TYPES ty_t_item TYPE STANDARD TABLE OF ty_s_item WITH EMPTY KEY.

  "! What can be allocated in a controlling area and fiscal year: the cost
  "! centers, the activity types with their prices and the orders open for
  "! postings
  "! @parameter messages | what went wrong, as texts
  METHODS master_read
    IMPORTING
      area         TYPE string
      year         TYPE string
    EXPORTING
      cost_centers TYPE ty_t_cost_center
      activities   TYPE ty_t_activity
      orders       TYPE ty_t_order
      messages     TYPE string_table.

  "! Checks an allocation without posting it
  "! @parameter messages | what the system said, with their type
  "! @parameter is_error | abap_true: it cannot be posted
  METHODS check
    IMPORTING
      area     TYPE string
      header   TYPE ty_s_header
      items    TYPE ty_t_item
    EXPORTING
      messages TYPE zabaputil_cl_util_util_context=>ty_t_msg
      is_error TYPE abap_bool.

  "! Posts an allocation
  "! @parameter ignore_warnings | abap_true: posted although the check warns
  "! @parameter document        | the number of the CO document
  "! @parameter messages        | what the system said, the success as well
  "! @parameter is_error        | abap_true: nothing was posted
  METHODS post
    IMPORTING
      area            TYPE string
      header          TYPE ty_s_header
      items           TYPE ty_t_item
      ignore_warnings TYPE abap_bool DEFAULT abap_false
    EXPORTING
      document        TYPE string
      messages        TYPE zabaputil_cl_util_util_context=>ty_t_msg
      is_error        TYPE abap_bool.

ENDINTERFACE.
