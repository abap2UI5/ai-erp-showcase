"! <p class="shorttext synchronized" lang="en">Warehouse network - data source</p>
"!
"! What the map of the warehouse network needs: the sites with where they
"! lie and how much open work their warehouse has, and the transfers between
"! them. <em>zcerp_cl_ewm_net_source_live</em> reads the sites and the
"! transfers from its own tables, the coordinates from zcerp_cl_99_geo and
"! the open work through business-api - in the system, or with source=demo
"! the sample network around the sample warehouse W100.
"!
"! The app keeps its source over the roundtrips - hence serializable.
INTERFACE zcerp_if_ewm_net_source
  PUBLIC.

  INTERFACES if_serializable_object.

  " One site of the network: a warehouse, a hub, a plant
  TYPES:
    BEGIN OF ty_s_site,
      site       TYPE string,
      name       TYPE string,
      country    TYPE string,
      city       TYPE string,
      plant      TYPE string,
      " the EWM warehouse number - empty: a site without a warehouse of its own
      warehouse  TYPE string,
      ship_point TYPE string,
      lat        TYPE zcerp_cl_99_geo=>ty_coord,
      lon        TYPE zcerp_cl_99_geo=>ty_coord,
      " abap_false: the city is not set up in zcerp_99_geo - not on the map
      located    TYPE abap_bool,
      " abap_true: the open tasks of the warehouse could be read
      tasks_read TYPE abap_bool,
      open_tasks TYPE i,
    END OF ty_s_site.
  TYPES ty_t_site TYPE STANDARD TABLE OF ty_s_site WITH EMPTY KEY.

  " Goods moved from one site to another
  TYPES:
    BEGIN OF ty_s_link,
      from_site TYPE string,
      to_site   TYPE string,
      " transfers a week, as planned
      transfers TYPE i,
    END OF ty_s_link.
  TYPES ty_t_link TYPE STANDARD TABLE OF ty_s_link WITH EMPTY KEY.

  "! The sites, by site, and the transfers between them
  "! @parameter messages | what went wrong, as texts - then sites is empty
  METHODS network_read
    EXPORTING
      sites    TYPE ty_t_site
      links    TYPE ty_t_link
      messages TYPE string_table.

ENDINTERFACE.
