" The process "Confirm transfer order" on the LE-WM sample warehouse of
" business-api: zcerp_cl_wm_mob_to_backend against the mock - transfer
" order 501 (P-100 20 PC from 001/01-01-01 to 002/02-01-01) and 502.

CLASS ltcl_to DEFINITION FINAL FOR TESTING
  DURATION SHORT
  RISK LEVEL HARMLESS.

  PRIVATE SECTION.

    DATA mo_cut TYPE REF TO zcerp_cl_wm_mob_to.

    METHODS setup.

    METHODS context
      IMPORTING
        it_value      TYPE z2ui5_if_mob_types=>ty_t_value OPTIONAL
      RETURNING
        VALUE(result) TYPE z2ui5_if_mob_types=>ty_s_context
      RAISING
        z2ui5_cx_mob_error.

    METHODS proposal
      IMPORTING
        is_context    TYPE z2ui5_if_mob_types=>ty_s_context
        iv_object     TYPE string
      RETURNING
        VALUE(result) TYPE string
      RAISING
        z2ui5_cx_mob_error.

    METHODS fetches_the_oldest_order FOR TESTING RAISING z2ui5_cx_mob_error.
    METHODS proposes_the_item FOR TESTING RAISING z2ui5_cx_mob_error.
    METHODS document_step_checks FOR TESTING RAISING z2ui5_cx_mob_error.
    METHODS scanned_order_is_worked FOR TESTING RAISING z2ui5_cx_mob_error.
    METHODS confirms_and_fetches_next FOR TESTING RAISING z2ui5_cx_mob_error.
    METHODS less_is_a_difference FOR TESTING RAISING z2ui5_cx_mob_error.
    METHODS other_bin_of_the_type FOR TESTING RAISING z2ui5_cx_mob_error.
    METHODS bin_of_other_type_refused FOR TESTING RAISING z2ui5_cx_mob_error.
    METHODS repeated_post_posts_nothing FOR TESTING RAISING z2ui5_cx_mob_error.

ENDCLASS.


CLASS ltcl_to IMPLEMENTATION.

  METHOD setup.

    zabaputil_cl_bus_mock=>reset( ).
    mo_cut = NEW #( ).

  ENDMETHOD.

  METHOD context.

    result = VALUE #( warehouse  = `100`
                      process    = zcerp_cl_wm_mob_to=>c_id
                      attempt_id = `ATTEMPT1` ).
    mo_cut->z2ui5_if_mob_process~fetch_work( CHANGING cs_context = result ).
    result-t_value = it_value.

  ENDMETHOD.

  METHOD proposal.

    result = mo_cut->z2ui5_if_mob_proposal~get_proposal( iv_object  = iv_object
                                                           is_context = is_context )-value.

  ENDMETHOD.

  METHOD fetches_the_oldest_order.

    cl_abap_unit_assert=>assert_equals( exp = `501`
                                        act = context( )-warehouse_order ).

  ENDMETHOD.

  METHOD proposes_the_item.

    DATA(ls_context) = context( ).
    cl_abap_unit_assert=>assert_equals( exp = `01-01-01`
                                        act = proposal( is_context = ls_context
                                                        iv_object  = z2ui5_if_mob_types=>c_object-source_bin ) ).
    cl_abap_unit_assert=>assert_equals( exp = `1000000001`
                                        act = proposal( is_context = ls_context
                                                        iv_object  = z2ui5_if_mob_types=>c_object-source_hu ) ).
    cl_abap_unit_assert=>assert_equals( exp = `P-100`
                                        act = proposal( is_context = ls_context
                                                        iv_object  = z2ui5_if_mob_types=>c_object-product ) ).
    cl_abap_unit_assert=>assert_equals( exp = `20`
                                        act = proposal( is_context = ls_context
                                                        iv_object  = z2ui5_if_mob_types=>c_object-quantity ) ).
    cl_abap_unit_assert=>assert_equals( exp = `02-01-01`
                                        act = proposal( is_context = ls_context
                                                        iv_object  = z2ui5_if_mob_types=>c_object-dest_bin ) ).
    cl_abap_unit_assert=>assert_equals( exp = 7
                                        act = lines( mo_cut->z2ui5_if_mob_process~get_steps( ) ) ).

  ENDMETHOD.

  METHOD document_step_checks.

    DATA(ls_context) = context( ).
    DATA(lo_step) = CAST z2ui5_if_mob_step( mo_cut ).
    cl_abap_unit_assert=>assert_equals(
        exp = z2ui5_if_mob_types=>c_step_status-error
        act = lo_step->on_token( is_token   = VALUE #( kind = z2ui5_if_mob_types=>c_kind-document value = `500` )
                                 is_object  = VALUE #( )
                                 is_context = ls_context )-status ).
    cl_abap_unit_assert=>assert_equals(
        exp = z2ui5_if_mob_types=>c_step_status-error
        act = lo_step->on_token( is_token   = VALUE #( kind = z2ui5_if_mob_types=>c_kind-document value = `4711` )
                                 is_object  = VALUE #( )
                                 is_context = ls_context )-status ).
    cl_abap_unit_assert=>assert_equals(
        exp = `502`
        act = lo_step->on_token( is_token   = VALUE #( kind = z2ui5_if_mob_types=>c_kind-document value = `0000000502` )
                                 is_object  = VALUE #( )
                                 is_context = ls_context )-value ).

  ENDMETHOD.

  METHOD scanned_order_is_worked.

    " 502, item 1: C-200 batch B2024001 10 KG from 002/02-02-01
    DATA(ls_context) = context( VALUE #( ( object = z2ui5_if_mob_types=>c_object-document value = `502` ) ) ).
    cl_abap_unit_assert=>assert_equals( exp = `C-200`
                                        act = proposal( is_context = ls_context
                                                        iv_object  = z2ui5_if_mob_types=>c_object-product ) ).
    cl_abap_unit_assert=>assert_equals( exp = `B2024001`
                                        act = proposal( is_context = ls_context
                                                        iv_object  = z2ui5_if_mob_types=>c_object-batch ) ).
    cl_abap_unit_assert=>assert_equals( exp = `SUPPLY-01`
                                        act = proposal( is_context = ls_context
                                                        iv_object  = z2ui5_if_mob_types=>c_object-dest_bin ) ).

  ENDMETHOD.

  METHOD confirms_and_fetches_next.

    DATA(ls_result) = mo_cut->z2ui5_if_mob_process~post( context( ) ).
    cl_abap_unit_assert=>assert_false( act = ls_result-is_error
                                       msg = concat_lines_of( table = ls_result-t_message sep = ` | ` ) ).
    cl_abap_unit_assert=>assert_true( xsdbool( line_exists( ls_result-t_display[ label = `Dest. bin`
                                                                                 value = `002/02-01-01` ] ) ) ).
    mo_cut = NEW #( ).
    cl_abap_unit_assert=>assert_equals( exp = `502`
                                        act = context( )-warehouse_order ).

  ENDMETHOD.

  METHOD less_is_a_difference.

    DATA(ls_result) = mo_cut->z2ui5_if_mob_process~post(
        context( VALUE #( ( object = z2ui5_if_mob_types=>c_object-quantity value = `18` unit = `PC` ) ) ) ).
    cl_abap_unit_assert=>assert_false( act = ls_result-is_error
                                       msg = concat_lines_of( table = ls_result-t_message sep = ` | ` ) ).
    cl_abap_unit_assert=>assert_char_cp( act = ls_result-t_message[ 1 ]
                                         exp = `*18 of 20 PC, difference 2` ).

  ENDMETHOD.

  METHOD other_bin_of_the_type.

    DATA(ls_result) = mo_cut->z2ui5_if_mob_process~post(
        context( VALUE #( ( object = z2ui5_if_mob_types=>c_object-dest_bin value = `02-01-04` ) ) ) ).
    cl_abap_unit_assert=>assert_false( act = ls_result-is_error
                                       msg = concat_lines_of( table = ls_result-t_message sep = ` | ` ) ).
    cl_abap_unit_assert=>assert_true( xsdbool( line_exists( ls_result-t_display[ label = `Dest. bin`
                                                                                 value = `002/02-01-04` ] ) ) ).

  ENDMETHOD.

  METHOD bin_of_other_type_refused.

    DATA(ls_result) = mo_cut->z2ui5_if_mob_process~post(
        context( VALUE #( ( object = z2ui5_if_mob_types=>c_object-dest_bin value = `01-02-02` ) ) ) ).
    cl_abap_unit_assert=>assert_true( ls_result-is_error ).

  ENDMETHOD.

  METHOD repeated_post_posts_nothing.

    DATA(ls_context) = context( ).
    mo_cut->z2ui5_if_mob_process~post( ls_context ).
    " 501 has one item: confirmed, the same work again posts nothing
    DATA(ls_result) = NEW zcerp_cl_wm_mob_to( )->z2ui5_if_mob_process~post( ls_context ).
    cl_abap_unit_assert=>assert_false( act = ls_result-is_error
                                       msg = concat_lines_of( table = ls_result-t_message sep = ` | ` ) ).
    cl_abap_unit_assert=>assert_char_cp( act = ls_result-t_message[ 1 ]
                                         exp = `*already confirmed*` ).

  ENDMETHOD.

ENDCLASS.
