" The process "Posting change" under ABAP Unit: the warehouse is a test
" double of zcerp_if_wm_mob_chg_backend, business-api is never called.

CLASS ltd_backend DEFINITION FINAL FOR TESTING.

  PUBLIC SECTION.
    INTERFACES zcerp_if_wm_mob_chg_backend.

    DATA t_quant    TYPE zcerp_if_wm_mob_chg_backend=>ty_t_quant.
    DATA to_error   TYPE abap_bool.
    DATA transfers  TYPE i.
    DATA s_transfer TYPE zcerp_if_wm_mob_chg_backend=>ty_s_transfer.

ENDCLASS.


CLASS ltd_backend IMPLEMENTATION.

  METHOD zcerp_if_wm_mob_chg_backend~read_quants.

    CLEAR: et_quant, ev_is_error, et_message.
    LOOP AT t_quant INTO DATA(ls_quant) WHERE bin = iv_bin.
      INSERT ls_quant INTO TABLE et_quant.
    ENDLOOP.

  ENDMETHOD.

  METHOD zcerp_if_wm_mob_chg_backend~transfer.

    CLEAR: ev_document, ev_transfer_order, ev_is_error, et_message.
    transfers  = transfers + 1.
    s_transfer = is_transfer.
    ev_document = `4900000001`.
    " the quantity leaves the old category
    LOOP AT t_quant ASSIGNING FIELD-SYMBOL(<ls_quant>)
         WHERE bin = is_transfer-s_quant-bin AND material = is_transfer-s_quant-material
           AND category = is_transfer-s_quant-category.
      <ls_quant>-available = <ls_quant>-available - is_transfer-quantity.
    ENDLOOP.
    IF to_error = abap_true.
      INSERT `Storage type 002 blocked` INTO TABLE et_message.
      RETURN.
    ENDIF.
    ev_transfer_order = `503`.

  ENDMETHOD.

ENDCLASS.


CLASS ltcl_process DEFINITION FINAL FOR TESTING
  DURATION SHORT
  RISK LEVEL HARMLESS.

  PRIVATE SECTION.

    DATA mo_backend TYPE REF TO ltd_backend.
    DATA mo_process TYPE REF TO zcerp_cl_wm_mob_chg.

    METHODS setup.

    METHODS token
      IMPORTING
        iv_step       TYPE string
        iv_value      TYPE string
        is_context    TYPE z2ui5_if_mob_types=>ty_s_context
      RETURNING
        VALUE(result) TYPE z2ui5_if_mob_types=>ty_s_step_result
      RAISING
        z2ui5_cx_mob_error.

    METHODS context
      IMPORTING
        iv_bin        TYPE string
        iv_material   TYPE string OPTIONAL
        iv_category   TYPE string OPTIONAL
        iv_quantity   TYPE string OPTIONAL
      RETURNING
        VALUE(result) TYPE z2ui5_if_mob_types=>ty_s_context.

    METHODS bin_and_material_checked FOR TESTING RAISING z2ui5_cx_mob_error.
    METHODS category_finds_the_quant FOR TESTING RAISING z2ui5_cx_mob_error.
    METHODS release_from_quality FOR TESTING RAISING z2ui5_cx_mob_error.
    METHODS block_and_unblock FOR TESTING RAISING z2ui5_cx_mob_error.
    METHODS repeated_post_posts_nothing FOR TESTING RAISING z2ui5_cx_mob_error.
    METHODS failed_to_is_reported FOR TESTING RAISING z2ui5_cx_mob_error.

ENDCLASS.


CLASS ltcl_process IMPLEMENTATION.

  METHOD setup.

    mo_backend = NEW #( ).
    mo_backend->t_quant = VALUE #(
        ( storage_type = `002` bin = `02-01-01` material = `P-100` plant = `1000` storage_location = `0001`
          available = 40 unit = `PC` )
        ( storage_type = `002` bin = `02-01-02` material = `P-100` plant = `1000` storage_location = `0001`
          category = `Q` available = 10 unit = `PC` )
        ( storage_type = `002` bin = `02-01-03` material = `V-500` plant = `1000` storage_location = `0001`
          available = 10 unit = `PC` )
        ( storage_type = `002` bin = `02-01-03` material = `V-500` plant = `1000` storage_location = `0001`
          category = `S` available = 12 unit = `PC` ) ).
    mo_process = NEW #( mo_backend ).

  ENDMETHOD.

  METHOD token.

    result = CAST z2ui5_if_mob_step_logic( mo_process )->step_on_token( iv_step    = iv_step
                                                                           is_token   = VALUE #( value = iv_value )
                                                                           is_object  = VALUE #( )
                                                                           is_context = is_context ).

  ENDMETHOD.

  METHOD context.

    result-warehouse = `100`.
    INSERT VALUE #( object = z2ui5_if_mob_types=>c_object-source_bin value = iv_bin ) INTO TABLE result-t_value.
    IF iv_material IS NOT INITIAL.
      INSERT VALUE #( object = z2ui5_if_mob_types=>c_object-product value = iv_material ) INTO TABLE result-t_value.
    ENDIF.
    IF iv_category IS NOT INITIAL.
      INSERT VALUE #( object = zcerp_cl_wm_mob_chg=>c_object_category value = iv_category ) INTO TABLE result-t_value.
    ENDIF.
    IF iv_quantity IS NOT INITIAL.
      INSERT VALUE #( object = z2ui5_if_mob_types=>c_object-quantity value = iv_quantity unit = `PC` ) INTO TABLE result-t_value.
    ENDIF.

  ENDMETHOD.

  METHOD bin_and_material_checked.

    cl_abap_unit_assert=>assert_equals( exp = z2ui5_if_mob_types=>c_step_status-error
                                        act = token( iv_step    = zcerp_cl_wm_mob_chg=>c_step-bin
                                                     iv_value   = `02-01-04`
                                                     is_context = VALUE #( warehouse = `100` ) )-status ).
    cl_abap_unit_assert=>assert_equals( exp = z2ui5_if_mob_types=>c_step_status-done
                                        act = token( iv_step    = zcerp_cl_wm_mob_chg=>c_step-bin
                                                     iv_value   = `02-01-02`
                                                     is_context = VALUE #( warehouse = `100` ) )-status ).
    cl_abap_unit_assert=>assert_equals( exp = z2ui5_if_mob_types=>c_step_status-error
                                        act = token( iv_step    = zcerp_cl_wm_mob_chg=>c_step-material
                                                     iv_value   = `V-500`
                                                     is_context = context( `02-01-02` ) )-status ).
    cl_abap_unit_assert=>assert_equals( exp = z2ui5_if_mob_types=>c_step_status-done
                                        act = token( iv_step    = zcerp_cl_wm_mob_chg=>c_step-material
                                                     iv_value   = `p-100`
                                                     is_context = context( `02-01-02` ) )-status ).

  ENDMETHOD.

  METHOD category_finds_the_quant.

    DATA(ls_context) = context( iv_bin      = `02-01-02`
                                iv_material = `P-100` ).

    DATA(ls_result) = token( iv_step    = zcerp_cl_wm_mob_chg=>c_step-category
                             iv_value   = `free`
                             is_context = ls_context ).
    cl_abap_unit_assert=>assert_equals( exp = z2ui5_if_mob_types=>c_step_status-done
                                        act = ls_result-status ).
    cl_abap_unit_assert=>assert_equals( exp = `F`
                                        act = ls_result-value ).
    " nothing unrestricted on the bin to block
    cl_abap_unit_assert=>assert_equals( exp = z2ui5_if_mob_types=>c_step_status-error
                                        act = token( iv_step    = zcerp_cl_wm_mob_chg=>c_step-category
                                                     iv_value   = `S`
                                                     is_context = ls_context )-status ).
    cl_abap_unit_assert=>assert_equals( exp = z2ui5_if_mob_types=>c_step_status-error
                                        act = token( iv_step    = zcerp_cl_wm_mob_chg=>c_step-category
                                                     iv_value   = `X`
                                                     is_context = ls_context )-status ).

    DATA(ls_proposal) = CAST z2ui5_if_mob_proposal( mo_process )->get_proposal(
                            iv_object  = z2ui5_if_mob_types=>c_object-quantity
                            is_context = context( iv_bin      = `02-01-02`
                                                  iv_material = `P-100`
                                                  iv_category = `F` ) ).
    cl_abap_unit_assert=>assert_equals( exp = `10`
                                        act = ls_proposal-value ).

  ENDMETHOD.

  METHOD release_from_quality.

    DATA(ls_post) = CAST z2ui5_if_mob_process( mo_process )->post( context( iv_bin      = `02-01-02`
                                                                               iv_material = `P-100`
                                                                               iv_category = `F`
                                                                               iv_quantity = `4` ) ).
    cl_abap_unit_assert=>assert_false( ls_post-is_error ).
    cl_abap_unit_assert=>assert_equals( exp = `321`
                                        act = mo_backend->s_transfer-movement_type ).
    cl_abap_unit_assert=>assert_equals( exp = `503`
                                        act = ls_post-t_display[ label = `Transfer order` ]-value ).

  ENDMETHOD.

  METHOD block_and_unblock.

    " the unrestricted quant of the bin is blocked
    CAST z2ui5_if_mob_process( mo_process )->post( context( iv_bin      = `02-01-01`
                                                               iv_material = `P-100`
                                                               iv_category = `S`
                                                               iv_quantity = `5` ) ).
    cl_abap_unit_assert=>assert_equals( exp = `344`
                                        act = mo_backend->s_transfer-movement_type ).
    " blocked stock is released
    CAST z2ui5_if_mob_process( mo_process )->post( context( iv_bin      = `02-01-03`
                                                               iv_material = `V-500`
                                                               iv_category = `F`
                                                               iv_quantity = `12` ) ).
    cl_abap_unit_assert=>assert_equals( exp = `343`
                                        act = mo_backend->s_transfer-movement_type ).
    cl_abap_unit_assert=>assert_equals( exp = `S`
                                        act = mo_backend->s_transfer-s_quant-category ).

  ENDMETHOD.

  METHOD repeated_post_posts_nothing.

    DATA(ls_context) = context( iv_bin      = `02-01-02`
                                iv_material = `P-100`
                                iv_category = `F`
                                iv_quantity = `10` ).
    CAST z2ui5_if_mob_process( mo_process )->post( ls_context ).
    DATA(ls_post) = CAST z2ui5_if_mob_process( mo_process )->post( ls_context ).

    cl_abap_unit_assert=>assert_true( ls_post-is_error ).
    cl_abap_unit_assert=>assert_equals( exp = 1
                                        act = mo_backend->transfers ).

  ENDMETHOD.

  METHOD failed_to_is_reported.

    mo_backend->to_error = abap_true.
    DATA(ls_post) = CAST z2ui5_if_mob_process( mo_process )->post( context( iv_bin      = `02-01-02`
                                                                               iv_material = `P-100`
                                                                               iv_category = `F`
                                                                               iv_quantity = `1` ) ).
    cl_abap_unit_assert=>assert_false( ls_post-is_error ).
    cl_abap_unit_assert=>assert_equals( exp = `not created`
                                        act = ls_post-t_display[ label = `Transfer order` ]-value ).
    cl_abap_unit_assert=>assert_true( xsdbool( line_exists( ls_post-t_message[ table_line = `Storage type 002 blocked` ] ) ) ).

  ENDMETHOD.

ENDCLASS.
