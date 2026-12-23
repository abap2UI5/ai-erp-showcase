" What the label app works out, under ABAP Unit. The screen is run on the
" test backend, not here.

CLASS ltcl_app DEFINITION FINAL FOR TESTING RISK LEVEL HARMLESS DURATION SHORT.

  PRIVATE SECTION.

    METHODS content_with_batch  FOR TESTING RAISING cx_static_check.
    METHODS content_empty       FOR TESTING RAISING cx_static_check.

ENDCLASS.


CLASS ltcl_app IMPLEMENTATION.

  METHOD content_with_batch.

    DATA(lt_item) = VALUE zcerp_if_ewm_lbl_source=>ty_t_item(
        ( hu = `1` product = `P-100` quantity = `12` unit = `ST` batch = `B1` )
        ( hu = `1` product = `P-200` quantity = `3` unit = `KG` )
        ( hu = `2` product = `P-300` quantity = `1` unit = `ST` ) ).
    cl_abap_unit_assert=>assert_equals( exp = `12 ST P-100 (B1), 3 KG P-200`
                                        act = zcerp_cl_ewm_lbl_app=>content_of( hu    = `1`
                                                                                items = lt_item ) ).

  ENDMETHOD.

  METHOD content_empty.

    cl_abap_unit_assert=>assert_equals( exp = `empty`
                                        act = zcerp_cl_ewm_lbl_app=>content_of( hu    = `9`
                                                                                items = VALUE #( ) ) ).

  ENDMETHOD.

ENDCLASS.
