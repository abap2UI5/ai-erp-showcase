" The host of LE-WM on the sample data: the mock of business-api, reached by
" the same lookup as a system.

CLASS ltcl_host DEFINITION FINAL FOR TESTING
  DURATION SHORT
  RISK LEVEL HARMLESS.

  PRIVATE SECTION.

    METHODS setup.

    METHODS sample_host_says_what_it_is FOR TESTING.
    METHODS lookup_knows_the_warehouse FOR TESTING RAISING z2ui5_cx_mob_error.

ENDCLASS.


CLASS ltcl_host IMPLEMENTATION.

  METHOD setup.

    zabaputil_cl_bus_mock=>reset( ).

  ENDMETHOD.

  METHOD sample_host_says_what_it_is.

    DATA lo_host TYPE REF TO zcerp_cl_wm_mob_host.

    DATA(li_host) = zcerp_cl_99_mob_hosts=>get( zcerp_cl_99_mob_hosts=>cs_module-wm ).
    lo_host ?= li_host.
    cl_abap_unit_assert=>assert_bound( lo_host ).

    cl_abap_unit_assert=>assert_not_initial( li_host->get_label( ) ).
    cl_abap_unit_assert=>assert_equals( exp = `100`
                                        act = li_host->get_warehouse( ) ).
    cl_abap_unit_assert=>assert_not_initial( li_host->get_hints( ) ).
    " no resources in LE-WM; the postings are logged as on a system
    cl_abap_unit_assert=>assert_not_bound( li_host->get_resource( ) ).
    cl_abap_unit_assert=>assert_equals( exp = zcerp_cl_wm_mob_host=>c_log_object
                                        act = li_host->get_log_object( ) ).
    cl_abap_unit_assert=>assert_true( li_host->is_allowed( `ANY` ) ).

  ENDMETHOD.

  METHOD lookup_knows_the_warehouse.

    DATA(li_lookup) = zcerp_cl_99_mob_hosts=>get( zcerp_cl_99_mob_hosts=>cs_module-wm )->get_lookup( ).

    DATA(lt_hit) = li_lookup->identify( iv_warehouse = `100`
                                        it_value     = VALUE #( ( `01-01-01` ) ( `1000000003` ) ( `p-100` ) ( `NOTHING` ) )
                                        it_kind      = VALUE #( ( z2ui5_if_mob_types=>c_kind-bin )
                                                                ( z2ui5_if_mob_types=>c_kind-hu )
                                                                ( z2ui5_if_mob_types=>c_kind-product ) ) ).

    cl_abap_unit_assert=>assert_true( xsdbool( line_exists( lt_hit[ value = `01-01-01`
                                                                    kind  = z2ui5_if_mob_types=>c_kind-bin ] ) ) ).
    cl_abap_unit_assert=>assert_true( xsdbool( line_exists( lt_hit[ value = `1000000003`
                                                                    kind  = z2ui5_if_mob_types=>c_kind-hu ] ) ) ).
    cl_abap_unit_assert=>assert_true( xsdbool( line_exists( lt_hit[ value = `p-100`
                                                                    kind  = z2ui5_if_mob_types=>c_kind-product ] ) ) ).
    cl_abap_unit_assert=>assert_false( xsdbool( line_exists( lt_hit[ value = `NOTHING` ] ) ) ).

  ENDMETHOD.

ENDCLASS.
