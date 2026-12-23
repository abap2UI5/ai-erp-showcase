" The process "Goods receipt and goods issue" on the LE-WM sample warehouse
" of business-api: zcerp_cl_wm_mob_gm_backend against the mock - purchase
" order 4500000111 (V-500 20 PC), delivery 80012008 and the stock of
" warehouse 100.

CLASS ltcl_gm DEFINITION FINAL FOR TESTING
  DURATION SHORT
  RISK LEVEL HARMLESS.

  PRIVATE SECTION.

    METHODS setup.

    METHODS value
      IMPORTING
        iv_object     TYPE string
        iv_value      TYPE string
      RETURNING
        VALUE(result) TYPE z2ui5_if_mob_types=>ty_s_value.

    METHODS three_variants FOR TESTING.
    METHODS document_step_checks FOR TESTING RAISING z2ui5_cx_mob_error.
    METHODS receipt_and_putaway FOR TESTING RAISING z2ui5_cx_mob_error.
    METHODS receipt_of_other_material FOR TESTING RAISING z2ui5_cx_mob_error.
    METHODS delivery_order FOR TESTING RAISING z2ui5_cx_mob_error.
    METHODS issue_to_cost_center FOR TESTING RAISING z2ui5_cx_mob_error.
    METHODS issue_of_a_batch FOR TESTING RAISING z2ui5_cx_mob_error.
    METHODS issue_more_than_on_bin FOR TESTING RAISING z2ui5_cx_mob_error.

ENDCLASS.


CLASS ltcl_gm IMPLEMENTATION.

  METHOD setup.

    zabaputil_cl_bus_mock=>reset( ).

  ENDMETHOD.

  METHOD value.

    result = VALUE #( object = iv_object
                      value  = iv_value ).

  ENDMETHOD.

  METHOD three_variants.

    cl_abap_unit_assert=>assert_equals( exp = `WM_GR_PO`
                                        act = NEW zcerp_cl_wm_mob_gm( )->z2ui5_if_mob_process~describe( )-id ).
    DATA(lo_cut) = NEW zcerp_cl_wm_mob_gm( iv_id = zcerp_cl_wm_mob_gm=>c_id-delivery ).
    cl_abap_unit_assert=>assert_equals( exp = 1
                                        act = lines( lo_cut->z2ui5_if_mob_process~get_steps( ) ) ).
    lo_cut = NEW zcerp_cl_wm_mob_gm( iv_id = zcerp_cl_wm_mob_gm=>c_id-cost_center ).
    cl_abap_unit_assert=>assert_equals( exp = 4
                                        act = lines( lo_cut->z2ui5_if_mob_process~get_steps( ) ) ).

  ENDMETHOD.

  METHOD document_step_checks.

    DATA(lo_step) = CAST z2ui5_if_mob_step( NEW zcerp_cl_wm_mob_gm( ) ).
    DATA(ls_context) = VALUE z2ui5_if_mob_types=>ty_s_context( warehouse = `100` ).
    cl_abap_unit_assert=>assert_equals(
        exp = `4500000111`
        act = lo_step->on_token( is_token   = VALUE #( kind = z2ui5_if_mob_types=>c_kind-document value = `4500000111` )
                                 is_object  = VALUE #( )
                                 is_context = ls_context )-value ).
    cl_abap_unit_assert=>assert_equals(
        exp = z2ui5_if_mob_types=>c_step_status-error
        act = lo_step->on_token( is_token   = VALUE #( kind = z2ui5_if_mob_types=>c_kind-document value = `4599999999` )
                                 is_object  = VALUE #( )
                                 is_context = ls_context )-status ).

  ENDMETHOD.

  METHOD receipt_and_putaway.

    DATA(lo_cut) = NEW zcerp_cl_wm_mob_gm( ).
    DATA(ls_context) = VALUE z2ui5_if_mob_types=>ty_s_context(
        warehouse = `100`
        t_value   = VALUE #( ( value( iv_object = z2ui5_if_mob_types=>c_object-document iv_value = `4500000111` ) )
                             ( value( iv_object = z2ui5_if_mob_types=>c_object-product  iv_value = `V-500` ) ) ) ).
    cl_abap_unit_assert=>assert_equals(
        exp = `20`
        act = lo_cut->z2ui5_if_mob_proposal~get_proposal( iv_object  = z2ui5_if_mob_types=>c_object-quantity
                                                            is_context = ls_context )-value ).

    INSERT value( iv_object = z2ui5_if_mob_types=>c_object-quantity iv_value = `12` ) INTO TABLE ls_context-t_value.
    DATA(ls_result) = lo_cut->z2ui5_if_mob_process~post( ls_context ).
    cl_abap_unit_assert=>assert_false( act = ls_result-is_error
                                       msg = concat_lines_of( table = ls_result-t_message sep = ` | ` ) ).
    cl_abap_unit_assert=>assert_true( xsdbool( line_exists( ls_result-t_display[ label = `Material document` ] ) ) ).
    cl_abap_unit_assert=>assert_true( xsdbool( line_exists( ls_result-t_display[ group = `Putaway`
                                                                                 label = `Transfer order` ] ) ) ).

  ENDMETHOD.

  METHOD receipt_of_other_material.

    DATA(ls_result) = NEW zcerp_cl_wm_mob_gm( )->z2ui5_if_mob_process~post( VALUE #(
        warehouse = `100`
        t_value   = VALUE #( ( value( iv_object = z2ui5_if_mob_types=>c_object-document iv_value = `4500000111` ) )
                             ( value( iv_object = z2ui5_if_mob_types=>c_object-product  iv_value = `P-100` ) )
                             ( value( iv_object = z2ui5_if_mob_types=>c_object-quantity iv_value = `1` ) ) ) ) ).
    cl_abap_unit_assert=>assert_true( ls_result-is_error ).

  ENDMETHOD.

  METHOD delivery_order.

    DATA(ls_result) = NEW zcerp_cl_wm_mob_gm( iv_id = zcerp_cl_wm_mob_gm=>c_id-delivery )->z2ui5_if_mob_process~post( VALUE #(
        warehouse = `100`
        t_value   = VALUE #( ( value( iv_object = z2ui5_if_mob_types=>c_object-document iv_value = `80012008` ) ) ) ) ).
    cl_abap_unit_assert=>assert_false( act = ls_result-is_error
                                       msg = concat_lines_of( table = ls_result-t_message sep = ` | ` ) ).
    cl_abap_unit_assert=>assert_true( xsdbool( line_exists( ls_result-t_display[ label = `Transfer order` ] ) ) ).

  ENDMETHOD.

  METHOD issue_to_cost_center.

    DATA(lo_cut) = NEW zcerp_cl_wm_mob_gm( iv_id = zcerp_cl_wm_mob_gm=>c_id-cost_center ).
    DATA(ls_context) = VALUE z2ui5_if_mob_types=>ty_s_context(
        warehouse = `100`
        t_value   = VALUE #( ( value( iv_object = z2ui5_if_mob_types=>c_object-account    iv_value = `4100` ) )
                             ( value( iv_object = z2ui5_if_mob_types=>c_object-product    iv_value = `V-500` ) )
                             ( value( iv_object = z2ui5_if_mob_types=>c_object-quantity   iv_value = `3` ) )
                             ( value( iv_object = z2ui5_if_mob_types=>c_object-source_bin iv_value = `02-01-03` ) ) ) ).
    DATA(ls_result) = lo_cut->z2ui5_if_mob_process~post( ls_context ).
    cl_abap_unit_assert=>assert_false( act = ls_result-is_error
                                       msg = concat_lines_of( table = ls_result-t_message sep = ` | ` ) ).
    cl_abap_unit_assert=>assert_true( xsdbool( line_exists( ls_result-t_display[ label = `Transfer order` ] ) ) ).

    " 02-01-03 holds 10, 6 of them reserved by transfer order 502: 3 of
    " the 4 free ones are issued, 7 stay
    zabaputil_cl_bus_factory=>wm_stock( )->read_list(
      EXPORTING it_lgnum = VALUE zabaputil_cl_util_util_context=>ty_t_range( ( sign = 'I' option = 'EQ' low = `100` ) )
                it_lgpla = VALUE zabaputil_cl_util_util_context=>ty_t_range( ( sign = 'I' option = 'EQ' low = `02-01-03` ) )
      IMPORTING et_lqua  = DATA(lt_lqua) ).
    DATA(lv_free) = REDUCE zcerp_cl_wm_mob_util=>ty_quantity( INIT lv_sum = CONV zcerp_cl_wm_mob_util=>ty_quantity( 0 )
                                                              FOR ls_lqua IN lt_lqua WHERE ( bestq IS INITIAL )
                                                              NEXT lv_sum = lv_sum + ls_lqua-gesme ).
    cl_abap_unit_assert=>assert_equals( exp = 7
                                        act = lv_free ).

  ENDMETHOD.

  METHOD issue_of_a_batch.

    " C-200 on 01-01-02 is batch B2024001
    DATA(ls_result) = NEW zcerp_cl_wm_mob_gm( iv_id = zcerp_cl_wm_mob_gm=>c_id-cost_center )->z2ui5_if_mob_process~post( VALUE #(
        warehouse = `100`
        t_value   = VALUE #( ( value( iv_object = z2ui5_if_mob_types=>c_object-account    iv_value = `4100` ) )
                             ( value( iv_object = z2ui5_if_mob_types=>c_object-product    iv_value = `C-200` ) )
                             ( value( iv_object = z2ui5_if_mob_types=>c_object-quantity   iv_value = `25` ) )
                             ( value( iv_object = z2ui5_if_mob_types=>c_object-source_bin iv_value = `01-01-02` ) ) ) ) ).
    cl_abap_unit_assert=>assert_false( act = ls_result-is_error
                                       msg = concat_lines_of( table = ls_result-t_message sep = ` | ` ) ).
    cl_abap_unit_assert=>assert_true( xsdbool( line_exists( ls_result-t_display[ label = `Batch`
                                                                                 value = `B2024001` ] ) ) ).

  ENDMETHOD.

  METHOD issue_more_than_on_bin.

    DATA(ls_result) = NEW zcerp_cl_wm_mob_gm( iv_id = zcerp_cl_wm_mob_gm=>c_id-cost_center )->z2ui5_if_mob_process~post( VALUE #(
        warehouse = `100`
        t_value   = VALUE #( ( value( iv_object = z2ui5_if_mob_types=>c_object-account    iv_value = `4100` ) )
                             ( value( iv_object = z2ui5_if_mob_types=>c_object-product    iv_value = `V-500` ) )
                             ( value( iv_object = z2ui5_if_mob_types=>c_object-quantity   iv_value = `5` ) )
                             ( value( iv_object = z2ui5_if_mob_types=>c_object-source_bin iv_value = `02-01-03` ) ) ) ) ).
    cl_abap_unit_assert=>assert_true( ls_result-is_error ).

  ENDMETHOD.

ENDCLASS.
