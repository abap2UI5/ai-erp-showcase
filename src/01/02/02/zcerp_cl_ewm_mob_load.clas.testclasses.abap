" Load list on the sample warehouse of business-api: transport 1000000001
" is started first, then its handling units are loaded.

CLASS ltcl_process DEFINITION FINAL FOR TESTING
  DURATION SHORT
  RISK LEVEL HARMLESS.

  PRIVATE SECTION.

    DATA mo_cut     TYPE REF TO zcerp_cl_ewm_mob_load.
    DATA ms_context TYPE z2ui5_if_mob_types=>ty_s_context.

    METHODS setup RAISING z2ui5_cx_mob_error.

    METHODS foreign_hu_refused FOR TESTING RAISING z2ui5_cx_mob_error.
    METHODS hu_loaded FOR TESTING RAISING z2ui5_cx_mob_error.

    METHODS hu_scan
      IMPORTING
        iv_hu         TYPE string
      RETURNING
        VALUE(result) TYPE z2ui5_if_mob_types=>ty_s_step_result
      RAISING
        z2ui5_cx_mob_error.

ENDCLASS.


CLASS ltcl_process IMPLEMENTATION.

  METHOD setup.

    zabaputil_cl_bus_mock=>reset( ).

    ms_context = VALUE #( warehouse = `W100`
                          t_value   = VALUE #( ( object = zcerp_cl_ewm_mob_ship_tu=>c_object
                                                 value  = `1000000001` )
                                               ( object = zcerp_cl_ewm_mob_shs=>c_object-door
                                                 value  = `D01` ) ) ).
    DATA(ls_start) = NEW zcerp_cl_ewm_mob_shs( )->z2ui5_if_mob_process~post( ms_context ).
    cl_abap_unit_assert=>assert_false( ls_start-is_error ).
    mo_cut = NEW #( ).

  ENDMETHOD.

  METHOD hu_scan.

    result = mo_cut->z2ui5_if_mob_step~on_token( is_token   = VALUE #( kind  = z2ui5_if_mob_types=>c_kind-hu
                                                                          value = iv_hu )
                                                    is_object  = VALUE #( )
                                                    is_context = ms_context ).

  ENDMETHOD.

  METHOD foreign_hu_refused.

    " a handling unit of transport 1000000003
    DATA(ls_result) = hu_scan( `112345678000000338` ).
    cl_abap_unit_assert=>assert_equals( exp = z2ui5_if_mob_types=>c_step_status-error
                                        act = ls_result-status ).
    cl_abap_unit_assert=>assert_char_cp( exp = `*does not belong to transport 1000000001*`
                                         act = ls_result-message ).

  ENDMETHOD.

  METHOD hu_loaded.

    DATA(ls_result) = hu_scan( `112345678000000307` ).
    cl_abap_unit_assert=>assert_equals( exp = z2ui5_if_mob_types=>c_step_status-done
                                        act = ls_result-status ).

    INSERT VALUE #( object = z2ui5_if_mob_types=>c_object-source_hu
                    value  = ls_result-value ) INTO TABLE ms_context-t_value.
    DATA(ls_post) = mo_cut->z2ui5_if_mob_process~post( ms_context ).
    cl_abap_unit_assert=>assert_false( ls_post-is_error ).
    cl_abap_unit_assert=>assert_char_cp( exp = `*1 of 3 on transport 1000000001`
                                         act = ls_post-t_message[ 1 ] ).
    " the transport to tap for the next one, and what is loaded
    cl_abap_unit_assert=>assert_equals( exp = `1000000001`
                                        act = ls_post-t_display[ link_kind = z2ui5_if_mob_types=>c_kind-unknown ]-link_value ).
    cl_abap_unit_assert=>assert_equals( exp = `loaded`
                                        act = ls_post-t_display[ label = `112345678000000307` ]-value ).

    " a second time: refused by the step
    ls_result = hu_scan( `112345678000000307` ).
    cl_abap_unit_assert=>assert_equals( exp = z2ui5_if_mob_types=>c_step_status-error
                                        act = ls_result-status ).

  ENDMETHOD.

ENDCLASS.
