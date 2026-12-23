" The host of SD under ABAP Unit: business-api in mock mode answers with
" the sample shipments and handling units.

CLASS ltcl_host DEFINITION FINAL FOR TESTING RISK LEVEL HARMLESS DURATION SHORT.

  PRIVATE SECTION.
    DATA mo_host TYPE REF TO z2ui5_if_mob_host.

    METHODS setup.
    METHODS found    FOR TESTING RAISING cx_static_check.
    METHODS host     FOR TESTING RAISING cx_static_check.
    METHODS identify FOR TESTING RAISING cx_static_check.

ENDCLASS.


CLASS ltcl_host IMPLEMENTATION.

  METHOD setup.

    zabaputil_cl_bus_mock=>reset( ).
    mo_host = NEW zcerp_cl_sd_mob_host( ).

  ENDMETHOD.

  METHOD found.

    " the scanner app finds the host by the module
    cl_abap_unit_assert=>assert_true(
        xsdbool( zcerp_cl_99_mob_hosts=>get( zcerp_cl_99_mob_hosts=>cs_module-sd ) IS INSTANCE OF zcerp_cl_sd_mob_host ) ).

  ENDMETHOD.

  METHOD host.

    DATA(lt_process) = mo_host->get_processes( ).
    cl_abap_unit_assert=>assert_equals( exp = 1
                                        act = lines( lt_process ) ).
    cl_abap_unit_assert=>assert_equals( exp = zcerp_cl_sd_mob_load=>c_id
                                        act = lt_process[ 1 ]->describe( )-id ).
    cl_abap_unit_assert=>assert_not_bound( mo_host->get_resource( ) ).
    cl_abap_unit_assert=>assert_equals( exp = `1000`
                                        act = mo_host->get_warehouse( ) ).
    cl_abap_unit_assert=>assert_not_initial( mo_host->get_label( ) ).
    cl_abap_unit_assert=>assert_not_initial( mo_host->get_hints( ) ).
    cl_abap_unit_assert=>assert_true( mo_host->is_allowed( zcerp_cl_sd_mob_load=>c_id ) ).
    cl_abap_unit_assert=>assert_initial( mo_host->get_settings( )->get_profile( iv_warehouse = `1000`
                                                                                iv_process   = zcerp_cl_sd_mob_load=>c_id ) ).

  ENDMETHOD.

  METHOD identify.

    DATA(lt_hit) = mo_host->get_lookup( )->identify(
                       iv_warehouse = `1000`
                       it_value     = VALUE #( ( `00112345678000000200` ) ( `112345678000000217` ) ( `80012007` ) )
                       it_kind      = VALUE #( ( z2ui5_if_mob_types=>c_kind-hu )
                                               ( z2ui5_if_mob_types=>c_kind-unknown ) ) ).
    cl_abap_unit_assert=>assert_equals( exp = 2
                                        act = lines( lt_hit ) ).
    cl_abap_unit_assert=>assert_equals( exp = z2ui5_if_mob_types=>c_kind-hu
                                        act = lt_hit[ 1 ]-kind ).

    " no handling unit asked: nothing looked up
    cl_abap_unit_assert=>assert_initial(
        mo_host->get_lookup( )->identify( iv_warehouse = `1000`
                                          it_value     = VALUE #( ( `00112345678000000200` ) )
                                          it_kind      = VALUE #( ( z2ui5_if_mob_types=>c_kind-unknown ) ) ) ).

  ENDMETHOD.

ENDCLASS.
