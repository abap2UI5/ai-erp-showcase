" The process "Stock display" under ABAP Unit: the warehouse is a test
" double of zcerp_if_wm_mob_si_backend, business-api is never called.

CLASS ltd_backend DEFINITION FINAL FOR TESTING.

  PUBLIC SECTION.
    INTERFACES zcerp_if_wm_mob_si_backend.

    DATA t_quant    TYPE zcerp_if_wm_mob_si_backend=>ty_t_quant.
    DATA read_error TYPE abap_bool.

ENDCLASS.


CLASS ltd_backend IMPLEMENTATION.

  METHOD zcerp_if_wm_mob_si_backend~read_bin_types.

    CLEAR: et_type, ev_is_error, et_message.
    IF read_error = abap_true.
      ev_is_error = abap_true.
      INSERT `Storage bins blocked` INTO TABLE et_message.
      RETURN.
    ENDIF.
    CASE iv_bin.
      WHEN `01-01-01`.
        et_type = VALUE #( ( `001` ) ).
      WHEN `EMPTY`.
        et_type = VALUE #( ( `001` ) ( `002` ) ).
    ENDCASE.

  ENDMETHOD.

  METHOD zcerp_if_wm_mob_si_backend~read_quants.

    CLEAR: et_quant, ev_is_error, et_message.
    LOOP AT t_quant INTO DATA(ls_quant)
         WHERE ( bin = iv_bin AND bin IS NOT INITIAL ) OR ( material = iv_material AND material IS NOT INITIAL ).
      INSERT ls_quant INTO TABLE et_quant.
    ENDLOOP.

  ENDMETHOD.

  METHOD zcerp_if_wm_mob_si_backend~read_su.

    CLEAR: ev_found, ev_storage_type, ev_bin, et_quant.
    LOOP AT t_quant INTO DATA(ls_quant) WHERE su = iv_su.
      ev_found        = abap_true.
      ev_storage_type = ls_quant-storage_type.
      ev_bin          = ls_quant-bin.
      INSERT ls_quant INTO TABLE et_quant.
    ENDLOOP.

  ENDMETHOD.

ENDCLASS.


CLASS ltcl_process DEFINITION FINAL FOR TESTING
  DURATION SHORT
  RISK LEVEL HARMLESS.

  PRIVATE SECTION.

    DATA mo_backend TYPE REF TO ltd_backend.
    DATA mo_process TYPE REF TO zcerp_cl_wm_mob_si.

    METHODS setup.

    METHODS query
      IMPORTING
        iv_kind       TYPE string
        iv_value      TYPE string
      RETURNING
        VALUE(result) TYPE z2ui5_if_mob_types=>ty_s_post_result
      RAISING
        z2ui5_cx_mob_error.

    METHODS bin_shows_its_quants FOR TESTING RAISING z2ui5_cx_mob_error.
    METHODS empty_bin_in_two_types FOR TESTING RAISING z2ui5_cx_mob_error.
    METHODS material_sums_by_category FOR TESTING RAISING z2ui5_cx_mob_error.
    METHODS su_shows_bin_and_content FOR TESTING RAISING z2ui5_cx_mob_error.
    METHODS unknown_bin_is_refused FOR TESTING RAISING z2ui5_cx_mob_error.
    METHODS read_error_raises FOR TESTING.

ENDCLASS.


CLASS ltcl_process IMPLEMENTATION.

  METHOD setup.

    mo_backend = NEW #( ).
    mo_backend->t_quant = VALUE #(
        ( storage_type = `001` bin = `01-01-01` su = `1000001` material = `P-100` quantity = 40 available = 40 unit = `ST` )
        ( storage_type = `001` bin = `01-01-01` material = `P-200` batch = `B1` stock_category = `Q`
          quantity = 10 available = 6 unit = `ST` )
        ( storage_type = `002` bin = `02-01-01` material = `P-100` quantity = 5 available = 5 unit = `ST` )
        ( storage_type = `002` bin = `02-01-02` material = `P-100` stock_category = `S` quantity = 2 available = 2 unit = `ST` ) ).
    mo_process = NEW #( mo_backend ).

  ENDMETHOD.

  METHOD query.

    DATA(ls_step) = CAST z2ui5_if_mob_step( mo_process )->on_token(
                        is_token   = VALUE #( kind = iv_kind value = iv_value )
                        is_object  = VALUE #( )
                        is_context = VALUE #( warehouse = `100` ) ).
    IF ls_step-status <> z2ui5_if_mob_types=>c_step_status-done.
      result = VALUE #( is_error  = abap_true
                        t_message = VALUE #( ( ls_step-message ) ) ).
      RETURN.
    ENDIF.
    result = CAST z2ui5_if_mob_process( mo_process )->post( VALUE #( warehouse = `100` ) ).

  ENDMETHOD.

  METHOD bin_shows_its_quants.

    DATA(ls_result) = query( iv_kind  = z2ui5_if_mob_types=>c_kind-bin
                             iv_value = `01-01-01` ).

    cl_abap_unit_assert=>assert_false( ls_result-is_error ).
    cl_abap_unit_assert=>assert_equals( exp = 2
                                        act = lines( ls_result-t_display ) ).
    cl_abap_unit_assert=>assert_equals( exp = `P-100 in LE 1000001`
                                        act = ls_result-t_display[ 1 ]-label ).
    cl_abap_unit_assert=>assert_equals( exp = `P-200, batch B1, in quality inspection, available 6`
                                        act = ls_result-t_display[ 2 ]-label ).
    cl_abap_unit_assert=>assert_equals( exp = z2ui5_if_mob_types=>c_kind-product
                                        act = ls_result-t_display[ 2 ]-link_kind ).

  ENDMETHOD.

  METHOD empty_bin_in_two_types.

    DATA(ls_result) = query( iv_kind  = z2ui5_if_mob_types=>c_kind-bin
                             iv_value = `EMPTY` ).

    cl_abap_unit_assert=>assert_equals( exp = 2
                                        act = lines( ls_result-t_display ) ).
    cl_abap_unit_assert=>assert_equals( exp = `The bin is empty`
                                        act = ls_result-t_display[ 2 ]-label ).

  ENDMETHOD.

  METHOD material_sums_by_category.

    DATA(ls_result) = query( iv_kind  = z2ui5_if_mob_types=>c_kind-product
                             iv_value = `P-100` ).

    DATA(lt_sum) = VALUE z2ui5_if_mob_types=>ty_t_display( FOR ls IN ls_result-t_display
                                                              WHERE ( group = `Total of material P-100` ) ( ls ) ).
    cl_abap_unit_assert=>assert_equals( exp = 2
                                        act = lines( lt_sum ) ).
    cl_abap_unit_assert=>assert_equals( exp = `45`
                                        act = lt_sum[ label = `unrestricted` ]-value ).
    cl_abap_unit_assert=>assert_equals( exp = `2`
                                        act = lt_sum[ label = `blocked` ]-value ).

  ENDMETHOD.

  METHOD su_shows_bin_and_content.

    DATA(ls_result) = query( iv_kind  = z2ui5_if_mob_types=>c_kind-hu
                             iv_value = `1000001` ).

    cl_abap_unit_assert=>assert_equals( exp = `01-01-01`
                                        act = ls_result-t_display[ 1 ]-value ).
    cl_abap_unit_assert=>assert_equals( exp = z2ui5_if_mob_types=>c_kind-bin
                                        act = ls_result-t_display[ 1 ]-link_kind ).
    cl_abap_unit_assert=>assert_equals( exp = `P-100`
                                        act = ls_result-t_display[ 2 ]-label ).

  ENDMETHOD.

  METHOD unknown_bin_is_refused.

    DATA(ls_result) = query( iv_kind  = z2ui5_if_mob_types=>c_kind-bin
                             iv_value = `99-99-99` ).

    cl_abap_unit_assert=>assert_true( ls_result-is_error ).
    cl_abap_unit_assert=>assert_equals( exp = `Bin 99-99-99 is not known`
                                        act = ls_result-t_message[ 1 ] ).

  ENDMETHOD.

  METHOD read_error_raises.

    mo_backend->read_error = abap_true.
    TRY.
        query( iv_kind  = z2ui5_if_mob_types=>c_kind-bin
               iv_value = `01-01-01` ).
        cl_abap_unit_assert=>fail( `no exception` ).
      CATCH z2ui5_cx_mob_error INTO DATA(lx_error).
        cl_abap_unit_assert=>assert_equals( exp = `Storage bins blocked`
                                            act = lx_error->get_text( ) ).
    ENDTRY.

  ENDMETHOD.

ENDCLASS.
