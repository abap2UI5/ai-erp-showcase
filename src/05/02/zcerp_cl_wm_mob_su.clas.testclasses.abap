" The process "Move storage unit" on the LE-WM sample warehouse of
" business-api: zcerp_cl_wm_mob_su_backend against the mock.

CLASS ltcl_su DEFINITION FINAL FOR TESTING
  DURATION SHORT
  RISK LEVEL HARMLESS.

  PRIVATE SECTION.

    DATA mo_cut TYPE REF TO zcerp_cl_wm_mob_su.

    METHODS setup.

    METHODS context
      IMPORTING
        iv_su         TYPE string
        iv_bin        TYPE string
      RETURNING
        VALUE(result) TYPE z2ui5_if_mob_types=>ty_s_context.

    METHODS describes_itself FOR TESTING.
    METHODS hint_shows_the_content FOR TESTING RAISING z2ui5_cx_mob_error.
    METHODS moves_the_su FOR TESTING RAISING z2ui5_cx_mob_error.
    METHODS repeated_post_posts_nothing FOR TESTING RAISING z2ui5_cx_mob_error.
    METHODS open_order_refused FOR TESTING RAISING z2ui5_cx_mob_error.
    METHODS full_bin_refused FOR TESTING RAISING z2ui5_cx_mob_error.
    METHODS unknown_bin_raises FOR TESTING.

ENDCLASS.


CLASS ltcl_su IMPLEMENTATION.

  METHOD setup.

    zabaputil_cl_bus_mock=>reset( ).
    mo_cut = NEW #( ).

  ENDMETHOD.

  METHOD context.

    result = VALUE #( warehouse  = `100`
                      process    = zcerp_cl_wm_mob_su=>c_id
                      attempt_id = `ATTEMPT1`
                      t_value    = VALUE #( ( object = z2ui5_if_mob_types=>c_object-source_hu
                                              value  = iv_su )
                                            ( object = z2ui5_if_mob_types=>c_object-dest_bin
                                              value  = iv_bin ) ) ).

  ENDMETHOD.

  METHOD describes_itself.

    DATA(ls_info) = mo_cut->z2ui5_if_mob_process~describe( ).
    cl_abap_unit_assert=>assert_equals( exp = `WM_SU_MOVE`
                                        act = ls_info-id ).
    cl_abap_unit_assert=>assert_false( ls_info-needs_resource ).
    cl_abap_unit_assert=>assert_equals( exp = 2
                                        act = lines( mo_cut->z2ui5_if_mob_process~get_steps( ) ) ).

  ENDMETHOD.

  METHOD hint_shows_the_content.

    DATA(lt_step) = mo_cut->z2ui5_if_mob_process~get_steps( ).
    DATA(ls_info) = lt_step[ 2 ]->describe( context( iv_su  = `1000000003`
                                                     iv_bin = `` ) ).
    cl_abap_unit_assert=>assert_equals( exp = `Scan destination bin - SU 1000000003 on 001/01-01-03: 200 PC V-500`
                                        act = ls_info-instruction ).

  ENDMETHOD.

  METHOD moves_the_su.

    DATA(ls_result) = mo_cut->z2ui5_if_mob_process~post( context( iv_su  = `1000000003`
                                                                     iv_bin = `01-02-02` ) ).
    cl_abap_unit_assert=>assert_false( act = ls_result-is_error
                                       msg = concat_lines_of( table = ls_result-t_message sep = ` | ` ) ).
    cl_abap_unit_assert=>assert_true( xsdbool( line_exists( ls_result-t_display[ label = `Dest. bin`
                                                                                 value = `001/01-02-02` ] ) ) ).

    zabaputil_cl_bus_factory=>wm_su( )->read( EXPORTING iv_lenum = `00000000001000000003`
                                              IMPORTING es_lein  = DATA(ls_lein) ).
    cl_abap_unit_assert=>assert_equals( exp = `01-02-02`
                                        act = condense( ls_lein-lgpla ) ).

  ENDMETHOD.

  METHOD repeated_post_posts_nothing.

    mo_cut->z2ui5_if_mob_process~post( context( iv_su  = `1000000003`
                                                   iv_bin = `01-02-02` ) ).
    DATA(ls_result) = NEW zcerp_cl_wm_mob_su( )->z2ui5_if_mob_process~post( context( iv_su  = `1000000003`
                                                                                         iv_bin = `01-02-02` ) ).
    cl_abap_unit_assert=>assert_false( act = ls_result-is_error
                                       msg = concat_lines_of( table = ls_result-t_message sep = ` | ` ) ).
    cl_abap_unit_assert=>assert_char_cp( act = ls_result-t_message[ 1 ]
                                         exp = `*is already on 001/01-02-02*` ).

  ENDMETHOD.

  METHOD open_order_refused.

    " transfer order 501 takes from storage unit 1000000001
    DATA(ls_result) = mo_cut->z2ui5_if_mob_process~post( context( iv_su  = `1000000001`
                                                                     iv_bin = `01-02-02` ) ).
    cl_abap_unit_assert=>assert_true( ls_result-is_error ).

  ENDMETHOD.

  METHOD full_bin_refused.

    " 01-02-01 holds storage unit 1000000004, one fits
    DATA(ls_result) = mo_cut->z2ui5_if_mob_process~post( context( iv_su  = `1000000003`
                                                                     iv_bin = `01-02-01` ) ).
    cl_abap_unit_assert=>assert_true( ls_result-is_error ).

  ENDMETHOD.

  METHOD unknown_bin_raises.

    TRY.
        mo_cut->z2ui5_if_mob_process~post( context( iv_su  = `1000000003`
                                                       iv_bin = `99-99-99` ) ).
        cl_abap_unit_assert=>fail( `no such bin` ).
      CATCH z2ui5_cx_mob_error.
    ENDTRY.

  ENDMETHOD.

ENDCLASS.
