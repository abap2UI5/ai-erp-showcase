" Finish shipping on the sample warehouse of business-api: transport
" 1000000003 is loaded completely, its delivery 80004710 picked.

CLASS ltcl_process DEFINITION FINAL FOR TESTING
  DURATION SHORT
  RISK LEVEL HARMLESS.

  PRIVATE SECTION.

    METHODS setup.

    METHODS departs FOR TESTING RAISING z2ui5_cx_mob_error.
    METHODS checklist_lines FOR TESTING.

ENDCLASS.


CLASS ltcl_process IMPLEMENTATION.

  METHOD setup.

    zabaputil_cl_bus_mock=>reset( ).

  ENDMETHOD.

  METHOD departs.

    DATA(lo_cut) = NEW zcerp_cl_ewm_mob_she( ).
    DATA(ls_context) = VALUE z2ui5_if_mob_types=>ty_s_context(
                                 warehouse = `W100`
                                 t_value   = VALUE #( ( object = zcerp_cl_ewm_mob_ship_tu=>c_object
                                                        value  = `1000000003` ) ) ).

    DATA(ls_result) = lo_cut->z2ui5_if_mob_process~post( ls_context ).
    cl_abap_unit_assert=>assert_false( ls_result-is_error ).
    cl_abap_unit_assert=>assert_equals( exp = `Goods issue posted - transport 1000000003 has departed`
                                        act = ls_result-t_message[ lines( ls_result-t_message ) ] ).
    cl_abap_unit_assert=>assert_equals( exp = `Goods issue`
                                        act = ls_result-t_display[ group = `Delivery 80004710` ]-label ).
    cl_abap_unit_assert=>assert_equals( exp = `1 of 1`
                                        act = ls_result-t_display[ label = `Handling units loaded` ]-value ).

  ENDMETHOD.

  METHOD checklist_lines.

    DATA(lt_display) = zcerp_cl_ewm_mob_she=>checklist(
        is_transport = VALUE #( transport  = `1`
                                t_delivery = VALUE #( ( delivery = `10` signed = abap_true signed_known = abap_true )
                                                      ( delivery = `11` signed_known = abap_true )
                                                      ( delivery = `12` ) )
                                t_hu       = VALUE #( ( hu = `A` loaded = abap_true )
                                                      ( hu = `B` ) ) )
        it_lash      = VALUE #( ( material = `LS-STRAP` ) ) ).

    cl_abap_unit_assert=>assert_equals( exp = `1 of 2`
                                        act = lt_display[ label = `Handling units loaded` ]-value ).
    cl_abap_unit_assert=>assert_equals( exp = `1 lines`
                                        act = lt_display[ label = `Load securing` ]-value ).
    cl_abap_unit_assert=>assert_equals( exp = `signed`
                                        act = lt_display[ label = `Delivery note 10` ]-value ).
    cl_abap_unit_assert=>assert_equals( exp = `not signed`
                                        act = lt_display[ label = `Delivery note 11` ]-value ).
    cl_abap_unit_assert=>assert_equals( exp = `not known`
                                        act = lt_display[ label = `Delivery note 12` ]-value ).

  ENDMETHOD.

ENDCLASS.
