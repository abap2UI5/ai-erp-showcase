" The live source of the organizational structure against the mock of
" business-api: two company codes, a plant each, the sample warehouse W100.

CLASS ltcl_mock DEFINITION FINAL FOR TESTING RISK LEVEL HARMLESS DURATION SHORT.

  PRIVATE SECTION.

    METHODS setup.
    METHODS sample_organization FOR TESTING RAISING cx_static_check.
    METHODS users_of_the_system FOR TESTING RAISING cx_static_check.

ENDCLASS.


CLASS ltcl_mock IMPLEMENTATION.

  METHOD setup.

    zabaputil_cl_bus_mock=>reset( ).

  ENDMETHOD.

  METHOD sample_organization.

    CAST zcerp_if_99_org_source( NEW zcerp_cl_99_org_source_live( ) )->org_read(
        IMPORTING companies  = DATA(lt_company)
                  plants     = DATA(lt_plant)
                  locations  = DATA(lt_location)
                  warehouses = DATA(lt_warehouse)
                  resources  = DATA(lt_resource)
                  messages   = DATA(lt_message) ).

    cl_abap_unit_assert=>assert_initial( lt_message ).
    cl_abap_unit_assert=>assert_equals( exp = 2
                                        act = lines( lt_company ) ).
    " the company code of a plant is that of its valuation area
    cl_abap_unit_assert=>assert_equals( exp = `2000`
                                        act = lt_plant[ plant = `2000` ]-company ).
    " the storage locations of plant 1000 are managed by W100, that of 2000 is not
    cl_abap_unit_assert=>assert_equals( exp = `W100`
                                        act = lt_location[ plant = `1000` location = `0002` ]-warehouse ).
    cl_abap_unit_assert=>assert_initial( lt_location[ plant = `2000` location = `0001` ]-warehouse ).
    cl_abap_unit_assert=>assert_equals( exp = 1
                                        act = lines( lt_warehouse ) ).
    cl_abap_unit_assert=>assert_equals( exp = `Central warehouse Kassel`
                                        act = lt_warehouse[ 1 ]-name ).
    cl_abap_unit_assert=>assert_true( xsdbool( lines( lt_resource ) > 5 ) ).
    cl_abap_unit_assert=>assert_equals( exp = `USER99`
                                        act = lt_resource[ resource = `FORK2` ]-user ).

  ENDMETHOD.

  METHOD users_of_the_system.

    CAST zcerp_if_99_org_source( NEW zcerp_cl_99_org_source_live( ) )->users_read(
        IMPORTING users    = DATA(lt_user)
                  messages = DATA(lt_message) ).

    cl_abap_unit_assert=>assert_initial( lt_message ).
    " also the users logged on to no resource
    cl_abap_unit_assert=>assert_equals( exp = `User 01`
                                        act = lt_user[ user = `CLERK01` ]-name ).
    cl_abap_unit_assert=>assert_equals( exp = `CLERK01`
                                        act = lt_user[ 1 ]-user ).

  ENDMETHOD.

ENDCLASS.
