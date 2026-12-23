" The host of PP under ABAP Unit: business-api in mock mode answers with
" the sample orders and handling units.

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
    mo_host = NEW zcerp_cl_pp_mob_host( ).

  ENDMETHOD.

  METHOD found.

    " the scanner app finds the host by the module
    cl_abap_unit_assert=>assert_true(
        xsdbool( zcerp_cl_99_mob_hosts=>host_of( zcerp_cl_99_mob_hosts=>cs_module-pp ) IS INSTANCE OF zcerp_cl_pp_mob_host ) ).

  ENDMETHOD.

  METHOD host.

    DATA(lt_process) = mo_host->get_processes( ).
    cl_abap_unit_assert=>assert_equals( exp = 1
                                        act = lines( lt_process ) ).
    DATA(ls_info) = lt_process[ 1 ]->describe( ).
    cl_abap_unit_assert=>assert_equals( exp = z2ui5_cl_mob_pp_hu_confirm=>c_id
                                        act = ls_info-id ).
    cl_abap_unit_assert=>assert_equals( exp = z2ui5_if_mob_pp_backend=>c_area
                                        act = ls_info-area ).
    cl_abap_unit_assert=>assert_not_bound( mo_host->get_resource( ) ).
    " production asks for no warehouse
    cl_abap_unit_assert=>assert_initial( mo_host->get_warehouse( ) ).
    cl_abap_unit_assert=>assert_not_initial( mo_host->get_hints( ) ).
    cl_abap_unit_assert=>assert_true( mo_host->is_allowed( z2ui5_cl_mob_pp_hu_confirm=>c_id ) ).
    cl_abap_unit_assert=>assert_equals( exp = zcerp_cl_pp_mob_host=>c_log_object
                                        act = mo_host->get_log_object( ) ).
    cl_abap_unit_assert=>assert_initial( mo_host->get_settings( )->get_profile( iv_warehouse = ``
                                                                                iv_process   = z2ui5_cl_mob_pp_hu_confirm=>c_id ) ).

  ENDMETHOD.

  METHOD identify.

    " a handling unit of the sample delivery 80012007 is a handling unit
    DATA(lt_hit) = mo_host->get_lookup( )->identify(
                       iv_warehouse = ``
                       it_value     = VALUE #( ( `112345678000000200` ) ( `4711` ) )
                       it_kind      = VALUE #( ( z2ui5_if_mob_types=>c_kind-hu ) ) ).
    cl_abap_unit_assert=>assert_equals( exp = VALUE z2ui5_if_mob_lookup=>ty_t_hit( ( value = `112345678000000200`
                                                                                    kind  = z2ui5_if_mob_types=>c_kind-hu ) )
                                        act = lt_hit ).

    " no handling unit asked: nothing looked up
    cl_abap_unit_assert=>assert_initial(
        mo_host->get_lookup( )->identify( iv_warehouse = ``
                                          it_value     = VALUE #( ( `112345678000000200` ) )
                                          it_kind      = VALUE #( ( z2ui5_if_mob_types=>c_kind-product ) ) ) ).

  ENDMETHOD.

ENDCLASS.
