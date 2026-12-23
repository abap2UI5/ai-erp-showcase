"! <p class="shorttext synchronized" lang="en">Warehouse network - sites, transfers, open work</p>
"!
"! The sites of the network come from the table zcerp_ewm_net, the transfers
"! between them from zcerp_ewm_netl,
"! as business-api knows neither. Where a site lies is the coordinate of its
"! city (zcerp_cl_99_geo). How much open work a warehouse has is read
"! through business-api: the open warehouse tasks
"! (zcerp_cl_ewm_queue_source_live=>open_tasks_read).
"!
"! The tables are read through business-api (zabaputil_if_bus_ca_table). Its
"! mock answers with the sample network (sample_sites( ), sample_links( )):
"! it lies around the sample warehouse W100 of plant 1000 in Kassel - the
"! warehouses of the other sites are empty in the mock.
CLASS zcerp_cl_ewm_net_source_live DEFINITION
  PUBLIC
  FINAL
  CREATE PUBLIC.

  PUBLIC SECTION.
    INTERFACES zcerp_if_ewm_net_source.

    CONSTANTS:
      "! The tables of the sites and of the transfers
      BEGIN OF cs_table,
        site TYPE string VALUE `ZCERP_EWM_NET`,
        link TYPE string VALUE `ZCERP_EWM_NETL`,
      END OF cs_table.

    "! The sample network: six sites of plant 1000
    CLASS-METHODS sample_sites
      RETURNING
        VALUE(result) TYPE zcerp_if_ewm_net_source=>ty_t_site.

    "! The transfers of the sample network, a week
    CLASS-METHODS sample_links
      RETURNING
        VALUE(result) TYPE zcerp_if_ewm_net_source=>ty_t_link.

  PROTECTED SECTION.
    "! The sites and transfers set up in the tables
    METHODS tables_read
      EXPORTING
        sites TYPE zcerp_if_ewm_net_source=>ty_t_site
        links TYPE zcerp_if_ewm_net_source=>ty_t_link.

  PRIVATE SECTION.
    TYPES ty_t_site_row TYPE STANDARD TABLE OF zcerp_ewm_net WITH EMPTY KEY.
    TYPES ty_t_link_row TYPE STANDARD TABLE OF zcerp_ewm_netl WITH EMPTY KEY.

    "! The rows of the sample network for the mock of the tables
    CLASS-METHODS sample_register.
ENDCLASS.


CLASS zcerp_cl_ewm_net_source_live IMPLEMENTATION.

  METHOD zcerp_if_ewm_net_source~network_read.

    CLEAR: sites, links, messages.

    tables_read( IMPORTING sites = sites
                           links = links ).

    IF sites IS INITIAL.
      INSERT `No site is set up yet (table ZCERP_EWM_NET).` INTO TABLE messages.
      RETURN.
    ENDIF.

    DATA(lt_city)  = zcerp_cl_99_geo=>cities( ).
    DATA(lo_queue) = NEW zcerp_cl_ewm_queue_source_live( ).
    LOOP AT sites REFERENCE INTO DATA(lr_site).
      DATA(ls_city) = zcerp_cl_99_geo=>city_find( cities  = lt_city
                                                  country = lr_site->country
                                                  city    = lr_site->city ).
      IF ls_city IS NOT INITIAL.
        lr_site->lat     = ls_city-lat.
        lr_site->lon     = ls_city-lon.
        lr_site->located = abap_true.
      ENDIF.

      IF lr_site->warehouse IS INITIAL.
        CONTINUE.
      ENDIF.
      TRY.
          lo_queue->open_tasks_read( EXPORTING warehouse = lr_site->warehouse
                                     IMPORTING tasks     = DATA(lt_task)
                                               is_error  = DATA(lv_error) ).
          IF lv_error = abap_false.
            lr_site->tasks_read = abap_true.
            lr_site->open_tasks = lines( lt_task ).
          ENDIF.
        CATCH cx_root.
          " the work of this warehouse stays unknown - the map shows the rest
          lr_site->tasks_read = abap_false.
      ENDTRY.
    ENDLOOP.

    " a transfer from or to a site that is not set up has no place on the map
    DATA(lt_link) = links.
    CLEAR links.
    LOOP AT lt_link INTO DATA(ls_link).
      IF ls_link-from_site <> ls_link-to_site
          AND line_exists( sites[ site = ls_link-from_site ] ) AND line_exists( sites[ site = ls_link-to_site ] ).
        INSERT ls_link INTO TABLE links.
      ENDIF.
    ENDLOOP.

  ENDMETHOD.

  METHOD tables_read.

    DATA lt_site TYPE ty_t_site_row.
    DATA lt_link TYPE ty_t_link_row.

    CLEAR: sites, links.

    sample_register( ).
    DATA(li_table) = zabaputil_cl_bus_factory=>ca_table( ).
    li_table->read( EXPORTING iv_table = cs_table-site
                    IMPORTING et_data  = lt_site ).
    SORT lt_site BY site.
    LOOP AT lt_site INTO DATA(ls_site).
      INSERT VALUE #( site       = condense( ls_site-site )
                      name       = condense( ls_site-name )
                      country    = condense( ls_site-country )
                      city       = condense( ls_site-city )
                      plant      = condense( ls_site-plant )
                      warehouse  = condense( ls_site-warehouse )
                      ship_point = condense( ls_site-ship_point ) ) INTO TABLE sites.
    ENDLOOP.
    IF sites IS INITIAL.
      RETURN.
    ENDIF.

    li_table->read( EXPORTING iv_table = cs_table-link
                    IMPORTING et_data  = lt_link ).
    SORT lt_link BY site_from site_to.
    LOOP AT lt_link INTO DATA(ls_row).
      INSERT VALUE #( from_site = condense( ls_row-site_from )
                      to_site   = condense( ls_row-site_to )
                      transfers = ls_row-transfers ) INTO TABLE links.
    ENDLOOP.

  ENDMETHOD.

  METHOD sample_register.

    DATA lt_site TYPE ty_t_site_row.
    DATA lt_link TYPE ty_t_link_row.

    LOOP AT sample_sites( ) INTO DATA(ls_site).
      INSERT VALUE #( site       = ls_site-site
                      name       = ls_site-name
                      country    = ls_site-country
                      city       = ls_site-city
                      plant      = ls_site-plant
                      warehouse  = ls_site-warehouse
                      ship_point = ls_site-ship_point ) INTO TABLE lt_site.
    ENDLOOP.
    LOOP AT sample_links( ) INTO DATA(ls_link).
      INSERT VALUE #( site_from = ls_link-from_site
                      site_to   = ls_link-to_site
                      transfers = ls_link-transfers ) INTO TABLE lt_link.
    ENDLOOP.
    zabaputil_cl_bus_mock=>table_sample_set( iv_table = cs_table-site
                                             it_key   = VALUE #( ( `SITE` ) )
                                             it_data  = lt_site ).
    zabaputil_cl_bus_mock=>table_sample_set( iv_table = cs_table-link
                                             it_key   = VALUE #( ( `SITE_FROM` ) ( `SITE_TO` ) )
                                             it_data  = lt_link ).

  ENDMETHOD.

  METHOD sample_sites.

    result = VALUE #( plant = `1000` country = `DE`
                      ( site = `KS` name = `Central warehouse Kassel` city = `Kassel`    warehouse = `W100` ship_point = `1000` )
                      ( site = `LE` name = `Warehouse Leipzig`        city = `Leipzig`   warehouse = `W200` ship_point = `2000` )
                      ( site = `HH` name = `Transshipment Hamburg`    city = `Hamburg` )
                      ( site = `DO` name = `Warehouse Dortmund`       city = `Dortmund`  warehouse = `W300` )
                      ( site = `MU` name = `Warehouse Munich`         city = `Munich`    warehouse = `W400` )
                      ( site = `BE` name = `Cross-Dock Berlin`        city = `Berlin` ) ).

  ENDMETHOD.

  METHOD sample_links.

    result = VALUE #( ( from_site = `KS` to_site = `LE` transfers = 42 )
                      ( from_site = `KS` to_site = `HH` transfers = 35 )
                      ( from_site = `KS` to_site = `DO` transfers = 28 )
                      ( from_site = `KS` to_site = `MU` transfers = 31 )
                      ( from_site = `HH` to_site = `BE` transfers = 12 )
                      ( from_site = `LE` to_site = `BE` transfers = 18 )
                      ( from_site = `DO` to_site = `HH` transfers = 7 ) ).

  ENDMETHOD.

ENDCLASS.
