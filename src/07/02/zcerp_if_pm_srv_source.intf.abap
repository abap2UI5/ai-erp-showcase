"! <p class="shorttext synchronized" lang="en">Create service orders - data source</p>
"!
"! What the app to create service orders for a sales order
"! (zcerp_cl_pm_srv_app) needs to read and post, and nothing about where it
"! comes from. <em>zcerp_cl_pm_srv_source_live</em> reads and posts through
"! business-api - in the system, or with source=demo in the sample plant
"! 1000 of its mock (zcerp_cl_99_app_source).
"!
"! The app keeps its source over the roundtrips - hence serializable.
INTERFACE zcerp_if_pm_srv_source
  PUBLIC.

  INTERFACES if_serializable_object.

  " A sales order (the solution order) to choose from
  TYPES:
    BEGIN OF ty_s_order,
      " without leading zeros
      order         TYPE string,
      order_type    TYPE string,
      date          TYPE d,
      customer      TYPE string,
      customer_name TYPE string,
      " the purchase order of the customer
      reference     TYPE string,
      net_value     TYPE p LENGTH 15 DECIMALS 2,
      currency      TYPE string,
    END OF ty_s_order.
  TYPES ty_t_order TYPE STANDARD TABLE OF ty_s_order WITH EMPTY KEY.

  " An item of the sales order
  TYPES:
    BEGIN OF ty_s_item,
      " without leading zeros
      item      TYPE string,
      material  TYPE string,
      text      TYPE string,
      quantity  TYPE p LENGTH 15 DECIMALS 3,
      unit      TYPE string,
      " the item category - initial when the system does not say
      category  TYPE string,
      plant     TYPE string,
    END OF ty_s_item.
  TYPES ty_t_item TYPE STANDARD TABLE OF ty_s_item WITH EMPTY KEY.

  " A service order for an item of the sales order
  TYPES:
    BEGIN OF ty_s_service,
      " without leading zeros
      service        TYPE string,
      " the item of the sales order it is for, without leading zeros
      item           TYPE string,
      order_type     TYPE string,
      " the maintenance plant, from the item
      plant          TYPE string,
      text           TYPE string,
      " without leading zeros
      equipment      TYPE string,
      start          TYPE d,
      finish         TYPE d,
      " the system status: CRTD, REL, TECO ...
      status         TYPE string,
    END OF ty_s_service.
  TYPES ty_t_service TYPE STANDARD TABLE OF ty_s_service WITH EMPTY KEY.

  " An equipment as typed for a service order
  TYPES:
    BEGIN OF ty_s_equipment,
      " without leading zeros
      equipment TYPE string,
      text      TYPE string,
      funct_loc TYPE string,
    END OF ty_s_equipment.

  "! The sales orders of a time, the newest first
  "! @parameter from     | ordered on or after
  "! @parameter messages | what went wrong, as texts
  METHODS orders_read
    IMPORTING
      from     TYPE d
    EXPORTING
      orders   TYPE ty_t_order
      messages TYPE string_table.

  "! A sales order with its items
  "! @parameter messages | what went wrong, as texts - then header is initial
  METHODS order_read
    IMPORTING
      order    TYPE string
    EXPORTING
      header   TYPE ty_s_order
      items    TYPE ty_t_item
      messages TYPE string_table.

  "! The service orders created for a sales order
  "! @parameter messages | what went wrong, as texts
  METHODS services_read
    IMPORTING
      order    TYPE string
    EXPORTING
      services TYPE ty_t_service
      messages TYPE string_table.

  "! An equipment by its number
  "! @parameter messages | what went wrong, as texts - then equipment is initial
  METHODS equipment_read
    IMPORTING
      number    TYPE string
    EXPORTING
      equipment TYPE ty_s_equipment
      messages  TYPE string_table.

  "! Creates and saves a service order for an item of a sales order
  "! @parameter order    | the sales order
  "! @parameter new      | what the service order gets - service and status are ignored
  "! @parameter service  | its number without leading zeros - initial on an error
  "! @parameter messages | what the system said, as texts
  METHODS service_create
    IMPORTING
      order    TYPE string
      new      TYPE ty_s_service
    EXPORTING
      service  TYPE string
      is_error TYPE abap_bool
      messages TYPE string_table.

  "! Changes short text, equipment and dates of a service order
  "! @parameter changed  | the service order as it is to be
  "! @parameter messages | what the system said, as texts
  METHODS service_change
    IMPORTING
      changed  TYPE ty_s_service
    EXPORTING
      is_error TYPE abap_bool
      messages TYPE string_table.

ENDINTERFACE.
