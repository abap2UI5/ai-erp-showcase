"! <p class="shorttext synchronized" lang="en">Organizational structure - data source</p>
"!
"! What the organization chart is drawn from: the company codes, the
"! plants with the company code of their valuation area, the storage
"! locations, the EWM warehouses with the storage locations they manage,
"! and the resources of each warehouse with the user logged on to them,
"! and every user of the system with the name.
"! <em>zcerp_cl_99_org_source_live</em> reads them through business-api -
"! in the system, or with source=demo from its mock.
"!
"! The app keeps its source over the roundtrips - hence serializable.
INTERFACE zcerp_if_99_org_source
  PUBLIC.

  INTERFACES if_serializable_object.

  TYPES:
    BEGIN OF ty_s_company,
      company  TYPE string,
      name     TYPE string,
      city     TYPE string,
      country  TYPE string,
      currency TYPE string,
    END OF ty_s_company.
  TYPES ty_t_company TYPE STANDARD TABLE OF ty_s_company WITH EMPTY KEY.

  TYPES:
    BEGIN OF ty_s_plant,
      plant   TYPE string,
      name    TYPE string,
      street  TYPE string,
      city    TYPE string,
      country TYPE string,
      " the company code of its valuation area - empty: not known
      company TYPE string,
    END OF ty_s_plant.
  TYPES ty_t_plant TYPE STANDARD TABLE OF ty_s_plant WITH EMPTY KEY.

  TYPES:
    BEGIN OF ty_s_location,
      plant     TYPE string,
      location  TYPE string,
      name      TYPE string,
      " the EWM warehouse that manages it - empty: inventory management only
      warehouse TYPE string,
    END OF ty_s_location.
  TYPES ty_t_location TYPE STANDARD TABLE OF ty_s_location WITH EMPTY KEY.

  TYPES:
    BEGIN OF ty_s_warehouse,
      warehouse TYPE string,
      name      TYPE string,
    END OF ty_s_warehouse.
  TYPES ty_t_warehouse TYPE STANDARD TABLE OF ty_s_warehouse WITH EMPTY KEY.

  TYPES:
    BEGIN OF ty_s_resource,
      warehouse TYPE string,
      resource  TYPE string,
      " FORK, HAND ...
      type      TYPE string,
      group     TYPE string,
      queue     TYPE string,
      " the user logged on - empty: nobody
      user      TYPE string,
    END OF ty_s_resource.
  TYPES ty_t_resource TYPE STANDARD TABLE OF ty_s_resource WITH EMPTY KEY.

  TYPES:
    BEGIN OF ty_s_user,
      user TYPE string,
      " first and last name - empty: the system knows none
      name TYPE string,
    END OF ty_s_user.
  TYPES ty_t_user TYPE STANDARD TABLE OF ty_s_user WITH EMPTY KEY.

  "! The organization, as far as the system knows it
  "! @parameter messages | what could not be read, as texts - what was read
  "!                       is returned all the same
  METHODS org_read
    EXPORTING
      companies  TYPE ty_t_company
      plants     TYPE ty_t_plant
      locations  TYPE ty_t_location
      warehouses TYPE ty_t_warehouse
      resources  TYPE ty_t_resource
      messages   TYPE string_table.

  "! Every user of the system with the name - also those logged on to no
  "! resource
  "! @parameter messages | what went wrong, as texts - then users is empty
  METHODS users_read
    EXPORTING
      users    TYPE ty_t_user
      messages TYPE string_table.

ENDINTERFACE.
