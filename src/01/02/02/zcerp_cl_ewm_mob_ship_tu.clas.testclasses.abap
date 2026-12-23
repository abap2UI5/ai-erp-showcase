" The transport step on the sample warehouse of business-api: 1000000001
" arrived, 1000000002 planned, 1000000003 loaded with every handling unit
" on board and no load securing material.

CLASS ltcl_step DEFINITION FINAL FOR TESTING
  DURATION SHORT
  RISK LEVEL HARMLESS.

  PRIVATE SECTION.

    METHODS setup.

    METHODS start_refuses_loaded FOR TESTING RAISING z2ui5_cx_mob_error.
    METHODS unknown_lists_the_open FOR TESTING RAISING z2ui5_cx_mob_error.
    METHODS load_needs_loading FOR TESTING RAISING z2ui5_cx_mob_error.
    METHODS finish_asks FOR TESTING RAISING z2ui5_cx_mob_error.
    METHODS status_words FOR TESTING.

    METHODS scan
      IMPORTING
        iv_mode       TYPE string
        iv_value      TYPE string
        iv_answer     TYPE string OPTIONAL
      RETURNING
        VALUE(result) TYPE z2ui5_if_mob_types=>ty_s_step_result
      RAISING
        z2ui5_cx_mob_error.

ENDCLASS.


CLASS ltcl_step IMPLEMENTATION.

  METHOD setup.

    zabaputil_cl_bus_mock=>reset( ).

  ENDMETHOD.

  METHOD scan.

    DATA(lo_step) = NEW zcerp_cl_ewm_mob_ship_tu( iv_mode    = iv_mode
                                                  io_backend = NEW zcerp_cl_ewm_mob_ship_backend( ) ).
    DATA(li_step) = CAST z2ui5_if_mob_step( lo_step ).
    DATA(ls_context) = VALUE z2ui5_if_mob_types=>ty_s_context( warehouse = `W100` ).
    result = li_step->on_token( is_token   = VALUE #( kind  = z2ui5_if_mob_types=>c_kind-unknown
                                                      value = iv_value )
                                is_object  = VALUE #( object     = zcerp_cl_ewm_mob_ship_tu=>c_object
                                                      verify     = abap_true
                                                      changeable = abap_true )
                                iv_answer  = iv_answer
                                is_context = ls_context ).

  ENDMETHOD.

  METHOD start_refuses_loaded.

    DATA(ls_result) = scan( iv_mode  = zcerp_cl_ewm_mob_ship_tu=>c_mode-start
                            iv_value = `1000000003` ).
    cl_abap_unit_assert=>assert_equals( exp = z2ui5_if_mob_types=>c_step_status-error
                                        act = ls_result-status ).

    " by its tour: the number of the transportation unit is kept
    ls_result = scan( iv_mode  = zcerp_cl_ewm_mob_ship_tu=>c_mode-start
                      iv_value = `TOUR-SOUTH-1` ).
    cl_abap_unit_assert=>assert_equals( exp = z2ui5_if_mob_types=>c_step_status-done
                                        act = ls_result-status ).
    cl_abap_unit_assert=>assert_equals( exp = `1000000002`
                                        act = ls_result-value ).

  ENDMETHOD.

  METHOD unknown_lists_the_open.

    DATA(ls_result) = scan( iv_mode  = zcerp_cl_ewm_mob_ship_tu=>c_mode-start
                            iv_value = `NOTHING` ).
    cl_abap_unit_assert=>assert_equals( exp = z2ui5_if_mob_types=>c_step_status-error
                                        act = ls_result-status ).
    cl_abap_unit_assert=>assert_char_cp( exp = `*Open: *1000000001 (TOUR-NORTH-1, arrived)*`
                                         act = ls_result-message ).

  ENDMETHOD.

  METHOD load_needs_loading.

    DATA(ls_result) = scan( iv_mode  = zcerp_cl_ewm_mob_ship_tu=>c_mode-load
                            iv_value = `1000000001` ).
    cl_abap_unit_assert=>assert_equals( exp = z2ui5_if_mob_types=>c_step_status-error
                                        act = ls_result-status ).
    cl_abap_unit_assert=>assert_char_cp( exp = `*start shipping first*`
                                         act = ls_result-message ).

  ENDMETHOD.

  METHOD finish_asks.

    " not loaded: refused
    DATA(ls_result) = scan( iv_mode  = zcerp_cl_ewm_mob_ship_tu=>c_mode-finish
                            iv_value = `1000000002` ).
    cl_abap_unit_assert=>assert_equals( exp = z2ui5_if_mob_types=>c_step_status-error
                                        act = ls_result-status ).

    " loaded without load securing: asked
    ls_result = scan( iv_mode  = zcerp_cl_ewm_mob_ship_tu=>c_mode-finish
                      iv_value = `1000000003` ).
    cl_abap_unit_assert=>assert_equals( exp = z2ui5_if_mob_types=>c_step_status-question
                                        act = ls_result-status ).
    cl_abap_unit_assert=>assert_char_cp( exp = `*no load securing material*`
                                         act = ls_result-s_question-text ).

    ls_result = scan( iv_mode   = zcerp_cl_ewm_mob_ship_tu=>c_mode-finish
                      iv_value  = `1000000003`
                      iv_answer = z2ui5_if_mob_types=>c_answer-yes ).
    cl_abap_unit_assert=>assert_equals( exp = z2ui5_if_mob_types=>c_step_status-done
                                        act = ls_result-status ).

    ls_result = scan( iv_mode   = zcerp_cl_ewm_mob_ship_tu=>c_mode-finish
                      iv_value  = `1000000003`
                      iv_answer = z2ui5_if_mob_types=>c_answer-no ).
    cl_abap_unit_assert=>assert_equals( exp = z2ui5_if_mob_types=>c_step_status-error
                                        act = ls_result-status ).

  ENDMETHOD.

  METHOD status_words.

    cl_abap_unit_assert=>assert_equals( exp = `loading`
                                        act = zcerp_cl_ewm_mob_ship_tu=>status_text(
                                                  zcerp_if_ewm_mob_ship_backend=>c_status-loading ) ).
    cl_abap_unit_assert=>assert_true( xsdbool( zcerp_cl_ewm_mob_ship_tu=>status_rank(
                                                   zcerp_if_ewm_mob_ship_backend=>c_status-departed )
                                               > zcerp_cl_ewm_mob_ship_tu=>status_rank(
                                                   zcerp_if_ewm_mob_ship_backend=>c_status-loaded ) ) ).

  ENDMETHOD.

ENDCLASS.
