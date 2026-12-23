"! <p class="shorttext synchronized" lang="en">Places on the map - the coordinates of a city</p>
"!
"! business-api knows no coordinates. Where a city lies on the map is set up
"! in zcerp_99_geo, one row per country and city. The warehouse network and the
"! map of the shipments place their sites and their consignees with it.
"!
"! The table is reached through zabaputil_if_bus_ca_table; in the mock of
"! business-api it starts with the cities of the samples, sample( ).
CLASS zcerp_cl_99_geo DEFINITION
  PUBLIC
  FINAL
  CREATE PUBLIC.

  PUBLIC SECTION.

    "! A latitude or a longitude in degrees - as the world map takes it
    TYPES ty_coord TYPE p LENGTH 8 DECIMALS 5.
    TYPES:
      BEGIN OF ty_s_city,
        " ISO code: DE, AT
        country TYPE string,
        city    TYPE string,
        lat     TYPE ty_coord,
        lon     TYPE ty_coord,
      END OF ty_s_city.
    TYPES ty_t_city TYPE STANDARD TABLE OF ty_s_city WITH EMPTY KEY.

    "! the table of the cities
    CONSTANTS c_table TYPE string VALUE `ZCERP_99_GEO`.

    "! Every city set up - in the mock the cities of the samples
    CLASS-METHODS cities
      RETURNING
        VALUE(result) TYPE ty_t_city.

    "! The cities of the samples: the sites of the sample network and the
    "! consignees of the sample deliveries of business-api
    CLASS-METHODS sample
      RETURNING
        VALUE(result) TYPE ty_t_city.

    "! One city of a list, the case of the letters aside; an empty country
    "! takes the first city of that name
    "! @parameter result | initial when the city is not in the list
    CLASS-METHODS city_find
      IMPORTING
        cities        TYPE ty_t_city
        country       TYPE clike OPTIONAL
        city          TYPE clike
      RETURNING
        VALUE(result) TYPE ty_s_city.

  PROTECTED SECTION.
  PRIVATE SECTION.
    TYPES ty_t_row TYPE STANDARD TABLE OF zcerp_99_geo WITH EMPTY KEY.

    "! The mock of the table starts with sample( )
    CLASS-METHODS sample_register.
ENDCLASS.


CLASS zcerp_cl_99_geo IMPLEMENTATION.

  METHOD cities.

    DATA lt_row TYPE ty_t_row.

    sample_register( ).
    zabaputil_cl_bus_factory=>ca_table( )->read( EXPORTING iv_table    = c_table
                                                 IMPORTING et_data     = lt_row
                                                           ev_is_error = DATA(lv_error) ).
    IF lv_error = abap_true.
      RETURN.
    ENDIF.
    SORT lt_row BY country city.

    LOOP AT lt_row INTO DATA(ls_row).
      INSERT VALUE #( country = condense( ls_row-country )
                      city    = condense( ls_row-city )
                      lat     = ls_row-lat
                      lon     = ls_row-lon ) INTO TABLE result.
    ENDLOOP.

  ENDMETHOD.

  METHOD sample.

    result = VALUE #( ( country = `DE` city = `Berlin`            lat = '52.52001' lon = '13.40495' )
                      ( country = `DE` city = `Bremen`            lat = '53.07930' lon = '8.80169' )
                      ( country = `DE` city = `Dortmund`          lat = '51.51359' lon = '7.46530' )
                      ( country = `DE` city = `Dresden`           lat = '51.05041' lon = '13.73726' )
                      ( country = `DE` city = `Flensburg`         lat = '54.79374' lon = '9.44685' )
                      ( country = `DE` city = `Frankfurt am Main` lat = '50.11092' lon = '8.68213' )
                      ( country = `DE` city = `Hamburg`           lat = '53.55108' lon = '9.99368' )
                      ( country = `DE` city = `Hanover`           lat = '52.37589' lon = '9.73201' )
                      ( country = `DE` city = `Kassel`            lat = '51.31271' lon = '9.47970' )
                      ( country = `DE` city = `Cologne`           lat = '50.93753' lon = '6.96028' )
                      ( country = `DE` city = `Leipzig`           lat = '51.33970' lon = '12.37307' )
                      ( country = `DE` city = `Munich`            lat = '48.13513' lon = '11.58198' )
                      ( country = `DE` city = `Nuremberg`         lat = '49.45203' lon = '11.07675' )
                      ( country = `DE` city = `Stuttgart`         lat = '48.77585' lon = '9.18293' )
                      ( country = `AT` city = `Innsbruck`         lat = '47.26921' lon = '11.40410' ) ).
    " in the order the table is read
    SORT result BY country city.

  ENDMETHOD.

  METHOD sample_register.

    DATA lt_row TYPE ty_t_row.

    LOOP AT sample( ) INTO DATA(ls_city).
      INSERT VALUE #( country = ls_city-country
                      city    = ls_city-city
                      lat     = ls_city-lat
                      lon     = ls_city-lon ) INTO TABLE lt_row.
    ENDLOOP.
    zabaputil_cl_bus_mock=>table_sample_set( iv_table = c_table
                                             it_key   = VALUE #( ( `COUNTRY` ) ( `CITY` ) )
                                             it_data  = lt_row ).

  ENDMETHOD.

  METHOD city_find.

    DATA(lv_country) = to_upper( condense( country ) ).
    DATA(lv_city)    = to_upper( condense( city ) ).
    IF lv_city IS INITIAL.
      RETURN.
    ENDIF.

    LOOP AT cities INTO DATA(ls_city).
      IF to_upper( ls_city-city ) = lv_city
          AND ( lv_country IS INITIAL OR to_upper( ls_city-country ) = lv_country ).
        result = ls_city.
        RETURN.
      ENDIF.
    ENDLOOP.

  ENDMETHOD.

ENDCLASS.
