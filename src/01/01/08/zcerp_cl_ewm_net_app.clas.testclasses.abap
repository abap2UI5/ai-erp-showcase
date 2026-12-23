" What the map of the warehouse network shows, under ABAP Unit. The screen
" itself is run on the test backend, not here.

CLASS ltcl_app DEFINITION FINAL FOR TESTING RISK LEVEL HARMLESS DURATION SHORT.

  PRIVATE SECTION.

    METHODS states_of_sites    FOR TESTING RAISING cx_static_check.
    METHODS map_of_the_network FOR TESTING RAISING cx_static_check.
    METHODS site_selected      FOR TESTING RAISING cx_static_check.
    METHODS routes_of_a_site   FOR TESTING RAISING cx_static_check.

    METHODS sites
      RETURNING
        VALUE(result) TYPE zcerp_if_ewm_net_source=>ty_t_site.
    METHODS links
      RETURNING
        VALUE(result) TYPE zcerp_if_ewm_net_source=>ty_t_link.

ENDCLASS.


CLASS ltcl_app IMPLEMENTATION.

  METHOD sites.

    result = VALUE #( ( site = `KS` name = `Central warehouse Kassel` city = `Kassel` warehouse = `W100`
                        lat = '51.31271' lon = '9.47970' located = abap_true tasks_read = abap_true open_tasks = 140 )
                      ( site = `LE` name = `Warehouse Leipzig` city = `Leipzig` warehouse = `W200`
                        lat = '51.33970' lon = '12.37307' located = abap_true )
                      ( site = `HH` name = `Transshipment Hamburg` city = `Hamburg`
                        lat = '53.55108' lon = '9.99368' located = abap_true )
                      " not set up in zcerp_99_geo
                      ( site = `XX` name = `Warehouse Test City` city = `Testville` ) ).

  ENDMETHOD.

  METHOD links.

    result = VALUE #( ( from_site = `KS` to_site = `LE` transfers = 42 )
                      ( from_site = `KS` to_site = `HH` transfers = 35 )
                      ( from_site = `HH` to_site = `XX` transfers = 5 ) ).

  ENDMETHOD.

  METHOD states_of_sites.

    cl_abap_unit_assert=>assert_initial( zcerp_cl_ewm_net_app=>site_state_of( VALUE #( warehouse = `W200` ) ) ).
    cl_abap_unit_assert=>assert_equals(
        exp = `Success`
        act = zcerp_cl_ewm_net_app=>site_state_of( VALUE #( tasks_read = abap_true open_tasks = zcerp_cl_ewm_net_app=>c_quiet ) ) ).
    cl_abap_unit_assert=>assert_equals(
        exp = `Warning`
        act = zcerp_cl_ewm_net_app=>site_state_of( VALUE #( tasks_read = abap_true open_tasks = zcerp_cl_ewm_net_app=>c_busy ) ) ).
    cl_abap_unit_assert=>assert_equals(
        exp = `Error`
        act = zcerp_cl_ewm_net_app=>site_state_of( VALUE #( tasks_read = abap_true open_tasks = zcerp_cl_ewm_net_app=>c_busy + 1 ) ) ).

    cl_abap_unit_assert=>assert_equals(
        exp = `No own warehouse`
        act = zcerp_cl_ewm_net_app=>site_work_of( VALUE #( ) ) ).
    cl_abap_unit_assert=>assert_equals(
        exp = `Warehouse W100: 7 open warehouse tasks`
        act = zcerp_cl_ewm_net_app=>site_work_of( VALUE #( warehouse = `W100` tasks_read = abap_true open_tasks = 7 ) ) ).

  ENDMETHOD.

  METHOD map_of_the_network.

    zcerp_cl_ewm_net_app=>map_build( EXPORTING sites   = sites( )
                                               links   = links( )
                                     IMPORTING markers = DATA(lt_marker)
                                               lines   = DATA(lt_line) ).

    " the site without coordinates is not on the map, nor its transfer
    cl_abap_unit_assert=>assert_equals( exp = 3
                                        act = lines( lt_marker ) ).
    cl_abap_unit_assert=>assert_equals( exp = 2
                                        act = lines( lt_line ) ).

    DATA(ls_kassel) = lt_marker[ key = `KS` ].
    cl_abap_unit_assert=>assert_equals( exp = `Error`
                                        act = ls_kassel-state ).
    cl_abap_unit_assert=>assert_initial( ls_kassel-color ).
    " the work of Leipzig is not known: grey
    cl_abap_unit_assert=>assert_not_initial( lt_marker[ key = `LE` ]-color ).
    " 6 and a tenth of its 77 transfers
    cl_abap_unit_assert=>assert_equals( exp = 13
                                        act = ls_kassel-size ).
    cl_abap_unit_assert=>assert_equals( exp = 5
                                        act = lt_line[ to = `LE` ]-width ).
    " nothing selected: nothing moves
    cl_abap_unit_assert=>assert_false( lt_line[ to = `LE` ]-animate ).
    cl_abap_unit_assert=>assert_initial( lt_line[ to = `LE` ]-color ).

  ENDMETHOD.

  METHOD site_selected.

    zcerp_cl_ewm_net_app=>map_build( EXPORTING sites    = sites( )
                                               links    = links( )
                                               selected = `LE`
                                     IMPORTING markers  = DATA(lt_marker)
                                               lines    = DATA(lt_line) ).

    cl_abap_unit_assert=>assert_true( lt_line[ to = `LE` ]-animate ).
    cl_abap_unit_assert=>assert_equals( exp = `Information`
                                        act = lt_line[ to = `LE` ]-state ).
    cl_abap_unit_assert=>assert_false( lt_line[ to = `HH` ]-animate ).
    cl_abap_unit_assert=>assert_not_initial( lt_line[ to = `HH` ]-color ).
    " the site selected is larger: 6, 4 for its 42 transfers, 4 for the click
    cl_abap_unit_assert=>assert_equals( exp = 14
                                        act = lt_marker[ key = `LE` ]-size ).

  ENDMETHOD.

  METHOD routes_of_a_site.

    DATA(lt_route) = zcerp_cl_ewm_net_app=>routes_of( site  = `HH`
                                                      sites = sites( )
                                                      links = links( ) ).

    cl_abap_unit_assert=>assert_equals( exp = 2
                                        act = lines( lt_route ) ).
    cl_abap_unit_assert=>assert_equals( exp = VALUE zcerp_cl_ewm_net_app=>ty_s_route( direction = `from`
                                                                                    site      = `Central warehouse Kassel`
                                                                                    city      = `Kassel`
                                                                                    transfers = 35 )
                                        act = lt_route[ 1 ] ).
    cl_abap_unit_assert=>assert_equals( exp = `to`
                                        act = lt_route[ 2 ]-direction ).

  ENDMETHOD.

ENDCLASS.
