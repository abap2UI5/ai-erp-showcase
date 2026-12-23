" The process "Create transfer requirement" on the LE-WM sample warehouse of
" business-api: zcerp_cl_wm_mob_tr_backend against the mock.

CLASS ltcl_tr DEFINITION FINAL FOR TESTING
  DURATION SHORT
  RISK LEVEL HARMLESS.

  PRIVATE SECTION.

    METHODS setup.

    METHODS context
      IMPORTING
        iv_material   TYPE string
        iv_quantity   TYPE string
        iv_unit       TYPE string OPTIONAL
        iv_bin        TYPE string
      RETURNING
        VALUE(result) TYPE z2ui5_if_mob_types=>ty_s_context.

    METHODS two_variants FOR TESTING.
    METHODS hint_names_the_unit FOR TESTING RAISING z2ui5_cx_mob_error.
    METHODS creates_the_requirement FOR TESTING RAISING z2ui5_cx_mob_error.
    METHODS creates_its_order FOR TESTING RAISING z2ui5_cx_mob_error.
    METHODS other_unit_refused FOR TESTING RAISING z2ui5_cx_mob_error.
    METHODS unknown_material_refused FOR TESTING RAISING z2ui5_cx_mob_error.

ENDCLASS.


CLASS ltcl_tr IMPLEMENTATION.

  METHOD setup.

    zabaputil_cl_bus_mock=>reset( ).

  ENDMETHOD.

  METHOD context.

    result = VALUE #( warehouse  = `100`
                      attempt_id = `ATTEMPT1`
                      t_value    = VALUE #( ( object = z2ui5_if_mob_types=>c_object-product
                                              value  = iv_material )
                                            ( object = z2ui5_if_mob_types=>c_object-quantity
                                              value  = iv_quantity
                                              unit   = iv_unit )
                                            ( object = z2ui5_if_mob_types=>c_object-dest_bin
                                              value  = iv_bin ) ) ).

  ENDMETHOD.

  METHOD two_variants.

    cl_abap_unit_assert=>assert_equals( exp = `WM_TR_CREATE`
                                        act = NEW zcerp_cl_wm_mob_tr( )->z2ui5_if_mob_process~describe( )-id ).
    cl_abap_unit_assert=>assert_equals(
        exp = `WM_TR_CREATE_TO`
        act = NEW zcerp_cl_wm_mob_tr( iv_id = zcerp_cl_wm_mob_tr=>c_id-with_order )->z2ui5_if_mob_process~describe( )-id ).

  ENDMETHOD.

  METHOD hint_names_the_unit.

    DATA(lt_step) = NEW zcerp_cl_wm_mob_tr( )->z2ui5_if_mob_process~get_steps( ).
    cl_abap_unit_assert=>assert_equals( exp = `Enter quantity - in PC`
                                        act = lt_step[ 2 ]->describe( context( iv_material = `p-100`
                                                                               iv_quantity = ``
                                                                               iv_bin      = `` ) )-instruction ).

  ENDMETHOD.

  METHOD creates_the_requirement.

    DATA(ls_result) = NEW zcerp_cl_wm_mob_tr( )->z2ui5_if_mob_process~post( context( iv_material = `P-100`
                                                                                        iv_quantity = `6`
                                                                                        iv_bin      = `SUPPLY-01` ) ).
    cl_abap_unit_assert=>assert_false( act = ls_result-is_error
                                       msg = concat_lines_of( table = ls_result-t_message sep = ` | ` ) ).
    DATA(lv_requirement) = ls_result-t_display[ label = `Transfer requirement` ]-value.
    zabaputil_cl_bus_factory=>wm_tr( )->read( EXPORTING iv_lgnum = `100`
                                                        iv_tbnum = zabaputil_cl_util_util_context=>conv_alpha_in( lv_requirement )
                                              IMPORTING et_ltbp  = DATA(lt_ltbp) ).
    cl_abap_unit_assert=>assert_equals( exp = 1
                                        act = lines( lt_ltbp ) ).
    cl_abap_unit_assert=>assert_false( xsdbool( line_exists( ls_result-t_display[ label = `Transfer order` ] ) ) ).

  ENDMETHOD.

  METHOD creates_its_order.

    DATA(ls_result) = NEW zcerp_cl_wm_mob_tr( iv_id = zcerp_cl_wm_mob_tr=>c_id-with_order
        )->z2ui5_if_mob_process~post( context( iv_material = `V-500`
                                                  iv_quantity = `10`
                                                  iv_unit     = `PC`
                                                  iv_bin      = `02-01-04` ) ).
    cl_abap_unit_assert=>assert_false( act = ls_result-is_error
                                       msg = concat_lines_of( table = ls_result-t_message sep = ` | ` ) ).
    cl_abap_unit_assert=>assert_true( xsdbool( line_exists( ls_result-t_display[ label = `Transfer order` ] ) ) ).

  ENDMETHOD.

  METHOD other_unit_refused.

    DATA(ls_result) = NEW zcerp_cl_wm_mob_tr( )->z2ui5_if_mob_process~post( context( iv_material = `P-100`
                                                                                        iv_quantity = `6`
                                                                                        iv_unit     = `KG`
                                                                                        iv_bin      = `SUPPLY-01` ) ).
    cl_abap_unit_assert=>assert_true( ls_result-is_error ).

  ENDMETHOD.

  METHOD unknown_material_refused.

    DATA(ls_result) = NEW zcerp_cl_wm_mob_tr( )->z2ui5_if_mob_process~post( context( iv_material = `X-999`
                                                                                        iv_quantity = `6`
                                                                                        iv_bin      = `SUPPLY-01` ) ).
    cl_abap_unit_assert=>assert_true( ls_result-is_error ).

  ENDMETHOD.

ENDCLASS.
