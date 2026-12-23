" The live source of the warehouse network against the mock of business-api:
" the sample network around the sample warehouse W100.

CLASS ltcl_mock DEFINITION FINAL FOR TESTING RISK LEVEL HARMLESS DURATION SHORT.

  PRIVATE SECTION.

    METHODS setup.
    METHODS sample_network     FOR TESTING RAISING cx_static_check.
    METHODS work_of_the_sites  FOR TESTING RAISING cx_static_check.

ENDCLASS.


CLASS ltcl_mock IMPLEMENTATION.

  METHOD setup.

    zabaputil_cl_bus_mock=>reset( ).

  ENDMETHOD.

  METHOD sample_network.

    CAST zcerp_if_ewm_net_source( NEW zcerp_cl_ewm_net_source_live( ) )->network_read(
        IMPORTING sites    = DATA(lt_site)
                  links    = DATA(lt_link)
                  messages = DATA(lt_message) ).

    cl_abap_unit_assert=>assert_initial( lt_message ).
    cl_abap_unit_assert=>assert_equals( exp = lines( zcerp_cl_ewm_net_source_live=>sample_sites( ) )
                                        act = lines( lt_site ) ).
    cl_abap_unit_assert=>assert_equals( exp = lines( zcerp_cl_ewm_net_source_live=>sample_links( ) )
                                        act = lines( lt_link ) ).
    " every sample site lies on the map
    LOOP AT lt_site INTO DATA(ls_site).
      cl_abap_unit_assert=>assert_true( act = ls_site-located
                                        msg = ls_site-city ).
    ENDLOOP.
    cl_abap_unit_assert=>assert_equals( exp = CONV zcerp_cl_99_geo=>ty_coord( '51.31271' )
                                        act = lt_site[ site = `KS` ]-lat ).

  ENDMETHOD.

  METHOD work_of_the_sites.

    CAST zcerp_if_ewm_net_source( NEW zcerp_cl_ewm_net_source_live( ) )->network_read(
        IMPORTING sites = DATA(lt_site) ).

    DATA(ls_kassel) = lt_site[ site = `KS` ].
    cl_abap_unit_assert=>assert_true( ls_kassel-tasks_read ).
    cl_abap_unit_assert=>assert_differs( exp = 0
                                         act = ls_kassel-open_tasks ).
    " the other warehouses are empty in the mock - nothing open there
    cl_abap_unit_assert=>assert_true( lt_site[ site = `LE` ]-tasks_read ).
    cl_abap_unit_assert=>assert_equals( exp = 0
                                        act = lt_site[ site = `LE` ]-open_tasks ).
    " a site without a warehouse reads none
    cl_abap_unit_assert=>assert_false( lt_site[ site = `HH` ]-tasks_read ).

  ENDMETHOD.

ENDCLASS.
