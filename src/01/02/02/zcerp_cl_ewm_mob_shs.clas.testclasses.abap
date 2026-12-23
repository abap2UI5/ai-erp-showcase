" Start shipping on the sample warehouse of business-api.

CLASS ltcl_process DEFINITION FINAL FOR TESTING
  DURATION SHORT
  RISK LEVEL HARMLESS.

  PRIVATE SECTION.

    METHODS setup.

    METHODS proposes_door FOR TESTING RAISING z2ui5_cx_mob_error.
    METHODS starts_loading FOR TESTING RAISING z2ui5_cx_mob_error.

ENDCLASS.


CLASS ltcl_process IMPLEMENTATION.

  METHOD setup.

    zabaputil_cl_bus_mock=>reset( ).

  ENDMETHOD.

  METHOD proposes_door.

    DATA(lo_cut) = NEW zcerp_cl_ewm_mob_shs( ).
    DATA(ls_context) = VALUE z2ui5_if_mob_types=>ty_s_context(
                                 warehouse = `W100`
                                 t_value   = VALUE #( ( object = zcerp_cl_ewm_mob_ship_tu=>c_object
                                                        value  = `1000000003` ) ) ).

    cl_abap_unit_assert=>assert_equals( exp = `D02`
                                        act = lo_cut->z2ui5_if_mob_proposal~get_proposal(
                                                  iv_object  = zcerp_cl_ewm_mob_shs=>c_object-door
                                                  is_context = ls_context )-value ).
    cl_abap_unit_assert=>assert_equals( exp = 3
                                        act = lines( lo_cut->z2ui5_if_mob_process~get_steps( ) ) ).
    cl_abap_unit_assert=>assert_equals( exp = zcerp_cl_ewm_mob_shs=>c_id
                                        act = lo_cut->z2ui5_if_mob_process~describe( )-id ).

  ENDMETHOD.

  METHOD starts_loading.

    DATA(lo_cut) = NEW zcerp_cl_ewm_mob_shs( ).
    DATA(ls_context) = VALUE z2ui5_if_mob_types=>ty_s_context(
                                 warehouse = `W100`
                                 t_value   = VALUE #( ( object = zcerp_cl_ewm_mob_ship_tu=>c_object
                                                        value  = `1000000001` )
                                                      ( object = zcerp_cl_ewm_mob_shs=>c_object-door
                                                        value  = `D01` )
                                                      ( object = zcerp_cl_ewm_mob_shs=>c_object-vehicle
                                                        value  = `XX-CD 99` ) ) ).

    DATA(ls_result) = lo_cut->z2ui5_if_mob_process~post( ls_context ).
    cl_abap_unit_assert=>assert_false( ls_result-is_error ).
    cl_abap_unit_assert=>assert_char_cp( exp = `Loading of transport 1000000001 started at door D01*`
                                         act = ls_result-t_message[ 1 ] ).
    cl_abap_unit_assert=>assert_equals( exp = `loading`
                                        act = ls_result-t_display[ label = `Status` ]-value ).
    cl_abap_unit_assert=>assert_equals( exp = `3`
                                        act = ls_result-t_display[ label = `Handling units to load` ]-value ).

    " posted again: nothing done twice
    ls_result = lo_cut->z2ui5_if_mob_process~post( ls_context ).
    cl_abap_unit_assert=>assert_false( ls_result-is_error ).

  ENDMETHOD.

ENDCLASS.
