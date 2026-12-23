"! <p class="shorttext synchronized" lang="en">Copy a scheduling agreement - data source</p>
"!
"! What the copy of a scheduling agreement reads and posts: the agreements
"! to choose from (purchasing documents of category L), one agreement with
"! its items and schedule lines, the vendors - and the new agreement with
"! its schedule lines. <em>zcerp_cl_mm_sac_source_live</em> does it through
"! business-api - in the system, or with source=demo on the purchasing data
"! of its mock.
"!
"! The app keeps its source over the roundtrips - hence serializable.
INTERFACE zcerp_if_mm_sac_source
  PUBLIC.

  INTERFACES if_serializable_object.

  TYPES ty_quantity TYPE p LENGTH 13 DECIMALS 3.
  TYPES ty_amount TYPE p LENGTH 15 DECIMALS 2.

  " An agreement to choose from
  TYPES:
    BEGIN OF ty_s_agreement,
      " without leading zeros
      number      TYPE string,
      vendor      TYPE string,
      vendor_name TYPE string,
      valid_from  TYPE d,
      valid_to    TYPE d,
      doc_type    TYPE string,
      currency    TYPE string,
    END OF ty_s_agreement.
  TYPES ty_t_agreement TYPE STANDARD TABLE OF ty_s_agreement WITH EMPTY KEY.

  " The header of an agreement
  TYPES:
    BEGIN OF ty_s_header,
      number      TYPE string,
      vendor      TYPE string,
      doc_type    TYPE string,
      comp_code   TYPE string,
      purch_org   TYPE string,
      purch_group TYPE string,
      currency    TYPE string,
      valid_from  TYPE d,
      valid_to    TYPE d,
    END OF ty_s_header.

  " An item of an agreement
  TYPES:
    BEGIN OF ty_s_item,
      item       TYPE string,
      material   TYPE string,
      text       TYPE string,
      target_qty TYPE ty_quantity,
      unit       TYPE string,
      " the net price per unit
      price      TYPE ty_amount,
      plant      TYPE string,
      stge_loc   TYPE string,
    END OF ty_s_item.
  TYPES ty_t_item TYPE STANDARD TABLE OF ty_s_item WITH EMPTY KEY.

  " A schedule line of an item
  TYPES:
    BEGIN OF ty_s_schedule,
      item       TYPE string,
      sched_line TYPE string,
      delivery   TYPE d,
      quantity   TYPE ty_quantity,
    END OF ty_s_schedule.
  TYPES ty_t_schedule TYPE STANDARD TABLE OF ty_s_schedule WITH EMPTY KEY.

  " A vendor
  TYPES:
    BEGIN OF ty_s_vendor,
      vendor TYPE string,
      name   TYPE string,
      city   TYPE string,
    END OF ty_s_vendor.
  TYPES ty_t_vendor TYPE STANDARD TABLE OF ty_s_vendor WITH EMPTY KEY.

  TYPES:
    BEGIN OF ty_s_message,
      " Error, Warning, Success, Information
      type TYPE string,
      text TYPE string,
    END OF ty_s_message.
  TYPES ty_t_message TYPE STANDARD TABLE OF ty_s_message WITH EMPTY KEY.

  "! The scheduling agreements that are not deleted
  "! @parameter vendor   | the vendors, as typed (without leading zeros) -
  "!                       initial: every vendor
  "! @parameter messages | what went wrong, as texts
  METHODS agreements_read
    IMPORTING
      vendor     TYPE zabaputil_cl_util_util_context=>ty_t_range
    EXPORTING
      agreements TYPE ty_t_agreement
      messages   TYPE string_table.

  "! One agreement with its items and schedule lines
  METHODS agreement_read
    IMPORTING
      number    TYPE string
    EXPORTING
      header    TYPE ty_s_header
      items     TYPE ty_t_item
      schedules TYPE ty_t_schedule
      messages  TYPE string_table.

  "! The vendors an agreement can go to
  METHODS vendors_read
    EXPORTING
      vendors  TYPE ty_t_vendor
      messages TYPE string_table.

  "! A new agreement from header and items, then its schedule lines - the
  "! agreement with all items or none; when the schedule lines are not
  "! taken the agreement stays, with the messages
  "! @parameter number | the number of the new agreement, without leading zeros
  METHODS agreement_create
    IMPORTING
      header    TYPE ty_s_header
      items     TYPE ty_t_item
      schedules TYPE ty_t_schedule
    EXPORTING
      number    TYPE string
      messages  TYPE ty_t_message
      is_error  TYPE abap_bool.

ENDINTERFACE.
