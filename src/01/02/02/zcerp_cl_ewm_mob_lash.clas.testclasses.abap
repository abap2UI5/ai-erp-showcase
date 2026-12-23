" Load securing on the sample warehouse of business-api, with settings of
" its own: the consumption is not set up.

CLASS ltcl_settings DEFINITION FINAL FOR TESTING
  DURATION SHORT
  RISK LEVEL HARMLESS.

  PUBLIC SECTION.
    INTERFACES z2ui5_if_mob_settings.

ENDCLASS.


CLASS ltcl_settings IMPLEMENTATION.

  METHOD z2ui5_if_mob_settings~get_profile.

    CLEAR result.

  ENDMETHOD.

  METHOD z2ui5_if_mob_settings~get_scan_config.

    CLEAR result.

  ENDMETHOD.

  METHOD z2ui5_if_mob_settings~get_parameter.

    CLEAR result.

  ENDMETHOD.

ENDCLASS.


CLASS ltcl_process DEFINITION FINAL FOR TESTING
  DURATION SHORT
  RISK LEVEL HARMLESS.

  PRIVATE SECTION.

    METHODS setup.

    METHODS line_saved FOR TESTING RAISING z2ui5_cx_mob_error.
    METHODS nothing_scanned FOR TESTING.

ENDCLASS.


CLASS ltcl_process IMPLEMENTATION.

  METHOD setup.

    zabaputil_cl_bus_mock=>reset( ).

  ENDMETHOD.

  METHOD line_saved.

    DATA(lo_cut) = NEW zcerp_cl_ewm_mob_lash( io_settings = NEW ltcl_settings( ) ).
    DATA(ls_context) = VALUE z2ui5_if_mob_types=>ty_s_context(
                                 warehouse = `W100`
                                 t_value   = VALUE #( ( object = zcerp_cl_ewm_mob_ship_tu=>c_object
                                                        value  = `1000000002` )
                                                      ( object = zcerp_cl_ewm_mob_lash=>c_object_material
                                                        value  = `ls-edge` )
                                                      ( object = z2ui5_if_mob_types=>c_object-quantity
                                                        value  = `8` ) ) ).

    DATA(ls_result) = lo_cut->z2ui5_if_mob_process~post( ls_context ).
    cl_abap_unit_assert=>assert_false( ls_result-is_error ).
    cl_abap_unit_assert=>assert_equals( exp = `8 PC LS-EDGE saved for transport 1000000002`
                                        act = ls_result-t_message[ 1 ] ).
    cl_abap_unit_assert=>assert_equals( exp = `1000000002`
                                        act = ls_result-t_display[ link_kind = z2ui5_if_mob_types=>c_kind-unknown ]-link_value ).
    cl_abap_unit_assert=>assert_true( xsdbool( line_exists( ls_result-t_display[ label = `LS-EDGE` ] ) ) ).
    cl_abap_unit_assert=>assert_equals( exp = 3
                                        act = lines( lo_cut->z2ui5_if_mob_process~get_steps( ) ) ).

  ENDMETHOD.

  METHOD nothing_scanned.

    DATA(lo_cut) = NEW zcerp_cl_ewm_mob_lash( io_settings = NEW ltcl_settings( ) ).
    DATA(ls_context) = VALUE z2ui5_if_mob_types=>ty_s_context(
                                 warehouse = `W100`
                                 t_value   = VALUE #( ( object = zcerp_cl_ewm_mob_ship_tu=>c_object
                                                        value  = `1000000002` ) ) ).
    TRY.
        lo_cut->z2ui5_if_mob_process~post( ls_context ).
        cl_abap_unit_assert=>fail( `no material: nothing to save` ).
      CATCH z2ui5_cx_mob_error INTO DATA(lx_error).
        cl_abap_unit_assert=>assert_char_cp( exp = `Not everything*`
                                             act = lx_error->get_text( ) ).
    ENDTRY.

  ENDMETHOD.

ENDCLASS.
