" Where the sample cities lie, and how a city is found in a list.

CLASS ltcl_geo DEFINITION FINAL FOR TESTING RISK LEVEL HARMLESS DURATION SHORT.

  PRIVATE SECTION.

    METHODS cities_of_the_samples FOR TESTING RAISING cx_static_check.
    METHODS city_found            FOR TESTING RAISING cx_static_check.
    METHODS city_not_found        FOR TESTING RAISING cx_static_check.

ENDCLASS.


CLASS ltcl_geo IMPLEMENTATION.

  METHOD cities_of_the_samples.

    DATA(lt_city) = zcerp_cl_99_geo=>cities( ).

    cl_abap_unit_assert=>assert_equals( exp = zcerp_cl_99_geo=>sample( )
                                        act = lt_city ).
    " the consignees of the sample deliveries of business-api lie on the map
    cl_abap_unit_assert=>assert_not_initial( zcerp_cl_99_geo=>city_find( cities  = lt_city
                                                                    country = `DE`
                                                                    city    = `Flensburg` ) ).
    cl_abap_unit_assert=>assert_not_initial( zcerp_cl_99_geo=>city_find( cities  = lt_city
                                                                    country = `AT`
                                                                    city    = `Innsbruck` ) ).

  ENDMETHOD.

  METHOD city_found.

    DATA(ls_city) = zcerp_cl_99_geo=>city_find( cities = zcerp_cl_99_geo=>sample( )
                                           city   = ` kassel ` ).

    cl_abap_unit_assert=>assert_equals( exp = `Kassel`
                                        act = ls_city-city ).
    cl_abap_unit_assert=>assert_equals( exp = CONV zcerp_cl_99_geo=>ty_coord( '51.31271' )
                                        act = ls_city-lat ).
    cl_abap_unit_assert=>assert_equals( exp = CONV zcerp_cl_99_geo=>ty_coord( '9.47970' )
                                        act = ls_city-lon ).

  ENDMETHOD.

  METHOD city_not_found.

    " a city of another country
    cl_abap_unit_assert=>assert_initial( zcerp_cl_99_geo=>city_find( cities  = zcerp_cl_99_geo=>sample( )
                                                                country = `AT`
                                                                city    = `Kassel` ) ).
    cl_abap_unit_assert=>assert_initial( zcerp_cl_99_geo=>city_find( cities = zcerp_cl_99_geo=>sample( )
                                                                city   = `Testville` ) ).
    cl_abap_unit_assert=>assert_initial( zcerp_cl_99_geo=>city_find( cities = zcerp_cl_99_geo=>sample( )
                                                                city   = `` ) ).

  ENDMETHOD.

ENDCLASS.
