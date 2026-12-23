" The process "Goods issue" under ABAP Unit: the warehouse is a test double
" of zcerp_if_ewm_mob_gi_backend, business-api is never called.

CLASS ltd_backend DEFINITION FINAL FOR TESTING.

  PUBLIC SECTION.
    INTERFACES zcerp_if_ewm_mob_gi_backend.

    " the stock of the bin, for any product scanned
    DATA t_item       TYPE zcerp_if_ewm_mob_gi_backend=>ty_t_item.
    DATA read_error   TYPE abap_bool.
    DATA issue_error  TYPE abap_bool.
    " what was asked
    DATA reads        TYPE i.
    DATA issues       TYPE i.
    DATA s_issue      TYPE zcerp_if_ewm_mob_gi_backend=>ty_s_issue.
    " the components of order 1000103
    DATA t_component  TYPE zcerp_if_ewm_mob_gi_backend=>ty_t_component.
    DATA consumes     TYPE i.
    DATA consume_error TYPE abap_bool.
    DATA s_consumed   TYPE zcerp_if_ewm_mob_gi_backend=>ty_s_component.
    DATA consumed     TYPE zcerp_if_ewm_mob_gi_backend=>ty_quantity.

ENDCLASS.


CLASS ltd_backend IMPLEMENTATION.

  METHOD zcerp_if_ewm_mob_gi_backend~read_items.

    CLEAR: et_item, ev_is_error, et_message.
    reads = reads + 1.
    IF read_error = abap_true.
      ev_is_error = abap_true.
      INSERT `Stock not readable` INTO TABLE et_message.
      RETURN.
    ENDIF.
    IF iv_bin = `A-01-01`.
      et_item = t_item.
    ENDIF.

  ENDMETHOD.

  METHOD zcerp_if_ewm_mob_gi_backend~issue.

    CLEAR: ev_document, ev_is_error, et_message.
    issues  = issues + 1.
    s_issue = is_issue.
    IF issue_error = abap_true.
      ev_is_error = abap_true.
      INSERT `Cost center 4711 is locked` INTO TABLE et_message.
      RETURN.
    ENDIF.
    ev_document = `5000001`.
    " the quantity leaves the bin
    LOOP AT t_item ASSIGNING FIELD-SYMBOL(<ls_item>) WHERE guid_stock = is_issue-guid_stock.
      <ls_item>-quantity = <ls_item>-quantity - is_issue-quantity.
    ENDLOOP.
    DELETE t_item WHERE quantity <= 0.

  ENDMETHOD.

  METHOD zcerp_if_ewm_mob_gi_backend~read_components.

    CLEAR: et_component, ev_is_error, et_message.
    reads = reads + 1.
    IF read_error = abap_true.
      ev_is_error = abap_true.
      INSERT `Order not readable` INTO TABLE et_message.
      RETURN.
    ENDIF.
    IF iv_order = `1000103`.
      et_component = t_component.
    ENDIF.

  ENDMETHOD.

  METHOD zcerp_if_ewm_mob_gi_backend~consume.

    CLEAR: ev_is_error, et_message.
    consumes   = consumes + 1.
    s_consumed = is_component.
    consumed   = iv_quantity.
    IF consume_error = abap_true.
      ev_is_error = abap_true.
      INSERT `Order 1000103 is closed` INTO TABLE et_message.
      RETURN.
    ENDIF.
    LOOP AT t_component ASSIGNING FIELD-SYMBOL(<ls_component>)
         WHERE request = is_component-request AND item = is_component-item.
      <ls_component>-staged = <ls_component>-staged - iv_quantity.
      <ls_component>-open   = <ls_component>-open - iv_quantity.
    ENDLOOP.

  ENDMETHOD.

ENDCLASS.


CLASS ltd_settings DEFINITION FINAL FOR TESTING.

  PUBLIC SECTION.
    INTERFACES z2ui5_if_mob_settings.

    " set up for warehouse 0001
    DATA account_category TYPE string.
    DATA reason           TYPE string.

ENDCLASS.


CLASS ltd_settings IMPLEMENTATION.

  METHOD z2ui5_if_mob_settings~get_profile.

    CLEAR result.

  ENDMETHOD.

  METHOD z2ui5_if_mob_settings~get_scan_config.

    CLEAR result.

  ENDMETHOD.

  METHOD z2ui5_if_mob_settings~get_parameter.

    CLEAR result.
    IF iv_warehouse <> `0001`.
      RETURN.
    ENDIF.
    CASE iv_name.
      WHEN z2ui5_if_mob_settings=>c_parameter-account_category.
        result = account_category.
      WHEN z2ui5_if_mob_settings=>c_parameter-reason.
        result = reason.
    ENDCASE.

  ENDMETHOD.

ENDCLASS.


CLASS ltcl_gi DEFINITION FINAL FOR TESTING
  DURATION SHORT
  RISK LEVEL HARMLESS.

  PRIVATE SECTION.

    DATA mo_backend  TYPE REF TO ltd_backend.
    DATA mo_settings TYPE REF TO ltd_settings.

    METHODS setup.

    METHODS cut
      IMPORTING
        iv_id         TYPE string
      RETURNING
        VALUE(result) TYPE REF TO zcerp_cl_ewm_mob_gi.

    METHODS context
      IMPORTING
        iv_quantity   TYPE string DEFAULT `5`
        iv_unit       TYPE string DEFAULT `PC`
        iv_account    TYPE string DEFAULT `4711`
      RETURNING
        VALUE(result) TYPE z2ui5_if_mob_types=>ty_s_context.

    METHODS product_step
      IMPORTING
        io_cut        TYPE REF TO zcerp_cl_ewm_mob_gi
        iv_product    TYPE string
        iv_bin        TYPE string DEFAULT `A-01-01`
      RETURNING
        VALUE(result) TYPE z2ui5_if_mob_types=>ty_s_step_result
      RAISING
        z2ui5_cx_mob_error.

    METHODS three_variants FOR TESTING RAISING z2ui5_cx_mob_error.
    METHODS product_on_the_bin_is_taken FOR TESTING RAISING z2ui5_cx_mob_error.
    METHODS product_elsewhere_is_refused FOR TESTING RAISING z2ui5_cx_mob_error.
    METHODS several_stock_items_refused FOR TESTING RAISING z2ui5_cx_mob_error.
    METHODS quantity_of_the_bin_proposed FOR TESTING RAISING z2ui5_cx_mob_error.
    METHODS issues_to_cost_center FOR TESTING RAISING z2ui5_cx_mob_error.
    METHODS issues_to_order FOR TESTING RAISING z2ui5_cx_mob_error.
    METHODS category_and_reason_set_up FOR TESTING RAISING z2ui5_cx_mob_error.
    METHODS scraps_without_account FOR TESTING RAISING z2ui5_cx_mob_error.
    METHODS repeated_post_issues_once FOR TESTING RAISING z2ui5_cx_mob_error.
    METHODS other_unit_is_refused FOR TESTING RAISING z2ui5_cx_mob_error.
    METHODS backend_error_reported FOR TESTING RAISING z2ui5_cx_mob_error.
    METHODS missing_account_raises FOR TESTING.
    METHODS unreadable_stock_raises FOR TESTING.
    METHODS production_steps FOR TESTING RAISING z2ui5_cx_mob_error.
    METHODS production_order_step FOR TESTING RAISING z2ui5_cx_mob_error.
    METHODS production_component_step FOR TESTING RAISING z2ui5_cx_mob_error.
    METHODS production_consumes FOR TESTING RAISING z2ui5_cx_mob_error.
    METHODS production_refuses_too_much FOR TESTING RAISING z2ui5_cx_mob_error.
    METHODS production_error_reported FOR TESTING RAISING z2ui5_cx_mob_error.

    METHODS production_context
      IMPORTING
        iv_product    TYPE string DEFAULT `C-200`
        iv_quantity   TYPE string DEFAULT `3`
      RETURNING
        VALUE(result) TYPE z2ui5_if_mob_types=>ty_s_context.

ENDCLASS.


CLASS ltcl_gi IMPLEMENTATION.

  METHOD setup.

    mo_backend = NEW #( ).
    mo_backend->t_item = VALUE #( ( guid_stock = '0A'
                                    product    = `P-100`
                                    quantity   = 12
                                    unit       = `PC` ) ).
    mo_backend->t_component = VALUE #( ( request = `5000000103`
                                         item    = `10`
                                         order   = `1000103`
                                         product = `C-200`
                                         batch   = `B2024002`
                                         bin     = `PSA-02`
                                         staged  = 8
                                         open    = 8
                                         unit    = `KG` )
                                       ( request = `5000000103`
                                         item    = `20`
                                         order   = `1000103`
                                         product = `R-300`
                                         bin     = `PSA-01`
                                         staged  = 0
                                         open    = 10
                                         unit    = `M` ) ).
    mo_settings = NEW #( ).

  ENDMETHOD.

  METHOD production_context.

    result = VALUE #( warehouse  = `0001`
                      process    = zcerp_cl_ewm_mob_gi=>c_id-production
                      attempt_id = `ATTEMPT1`
                      t_value    = VALUE #( ( object = z2ui5_if_mob_types=>c_object-account
                                              value  = `1000103` )
                                            ( object = z2ui5_if_mob_types=>c_object-product
                                              value  = iv_product )
                                            ( object = z2ui5_if_mob_types=>c_object-quantity
                                              value  = iv_quantity
                                              unit   = `KG` ) ) ).

  ENDMETHOD.

  METHOD cut.

    result = NEW #( iv_id       = iv_id
                    io_backend  = mo_backend
                    io_settings = mo_settings ).

  ENDMETHOD.

  METHOD context.

    result = VALUE #( warehouse  = `0001`
                      process    = zcerp_cl_ewm_mob_gi=>c_id-cost_center
                      attempt_id = `ATTEMPT1`
                      t_value    = VALUE #( ( object = z2ui5_if_mob_types=>c_object-source_bin
                                              value  = `A-01-01` )
                                            ( object = z2ui5_if_mob_types=>c_object-product
                                              value  = `P-100` )
                                            ( object = z2ui5_if_mob_types=>c_object-quantity
                                              value  = iv_quantity
                                              unit   = iv_unit )
                                            ( object = z2ui5_if_mob_types=>c_object-account
                                              value  = iv_account ) ) ).

  ENDMETHOD.

  METHOD product_step.

    DATA(lt_step) = io_cut->z2ui5_if_mob_process~get_steps( ).
    result = lt_step[ 2 ]->on_token(
        is_token   = VALUE #( kind  = z2ui5_if_mob_types=>c_kind-product
                              value = iv_product )
        is_object  = VALUE #( object = z2ui5_if_mob_types=>c_object-product
                              verify = abap_true )
        is_context = VALUE #( warehouse = `0001`
                              t_value   = VALUE #( ( object = z2ui5_if_mob_types=>c_object-source_bin
                                                     value  = iv_bin ) ) ) ).

  ENDMETHOD.

  METHOD three_variants.

    DATA(lo_cc) = cut( zcerp_cl_ewm_mob_gi=>c_id-cost_center ).
    DATA(lo_order) = cut( zcerp_cl_ewm_mob_gi=>c_id-order ).
    DATA(lo_scrap) = cut( zcerp_cl_ewm_mob_gi=>c_id-scrap ).

    cl_abap_unit_assert=>assert_equals( exp = `GI_COST_CENTER`
                                        act = lo_cc->z2ui5_if_mob_process~describe( )-id ).
    cl_abap_unit_assert=>assert_equals( exp = `GI_ORDER`
                                        act = lo_order->z2ui5_if_mob_process~describe( )-id ).
    cl_abap_unit_assert=>assert_equals( exp = `GI_SCRAP`
                                        act = lo_scrap->z2ui5_if_mob_process~describe( )-id ).
    cl_abap_unit_assert=>assert_equals( exp = z2ui5_if_mob_types=>c_process_kind-posting
                                        act = lo_cc->z2ui5_if_mob_process~describe( )-kind ).
    " bin, product, quantity - and the account where there is one
    cl_abap_unit_assert=>assert_equals( exp = 4
                                        act = lines( lo_cc->z2ui5_if_mob_process~get_steps( ) ) ).
    cl_abap_unit_assert=>assert_equals( exp = 4
                                        act = lines( lo_order->z2ui5_if_mob_process~get_steps( ) ) ).
    cl_abap_unit_assert=>assert_equals( exp = 3
                                        act = lines( lo_scrap->z2ui5_if_mob_process~get_steps( ) ) ).
    cl_abap_unit_assert=>assert_equals( exp = 3
                                        act = lines( lo_scrap->z2ui5_if_mob_process~describe( )-s_default_profile-t_object ) ).
    DATA(lt_step) = lo_order->z2ui5_if_mob_process~get_steps( ).
    DATA(ls_info) = lt_step[ 4 ]->describe( VALUE #( ) ).
    cl_abap_unit_assert=>assert_equals( exp = z2ui5_if_mob_types=>c_object-account
                                        act = ls_info-object ).
    cl_abap_unit_assert=>assert_equals( exp = VALUE z2ui5_if_mob_types=>ty_t_kind( ( z2ui5_if_mob_types=>c_kind-account ) )
                                        act = ls_info-t_kind ).
    cl_abap_unit_assert=>assert_char_cp( act = ls_info-instruction
                                         exp = `*order*` ).

  ENDMETHOD.

  METHOD product_on_the_bin_is_taken.

    DATA(ls_result) = product_step( io_cut     = cut( zcerp_cl_ewm_mob_gi=>c_id-cost_center )
                                    iv_product = `p-100` ).

    cl_abap_unit_assert=>assert_equals( exp = z2ui5_if_mob_types=>c_step_status-done
                                        act = ls_result-status ).
    cl_abap_unit_assert=>assert_equals( exp = `P-100`
                                        act = ls_result-value ).

  ENDMETHOD.

  METHOD product_elsewhere_is_refused.

    DATA(lo_cut) = cut( zcerp_cl_ewm_mob_gi=>c_id-scrap ).

    DATA(ls_result) = product_step( io_cut     = lo_cut
                                    iv_product = `P-100`
                                    iv_bin     = `B-02-03` ).
    cl_abap_unit_assert=>assert_equals( exp = z2ui5_if_mob_types=>c_step_status-error
                                        act = ls_result-status ).
    cl_abap_unit_assert=>assert_char_cp( act = ls_result-message
                                         exp = `*not on bin B-02-03*` ).

    " no bin yet
    ls_result = product_step( io_cut     = lo_cut
                              iv_product = `P-100`
                              iv_bin     = `` ).
    cl_abap_unit_assert=>assert_equals( exp = z2ui5_if_mob_types=>c_step_status-error
                                        act = ls_result-status ).

  ENDMETHOD.

  METHOD several_stock_items_refused.

    INSERT VALUE #( guid_stock = '0B'
                    product    = `P-100`
                    hu         = `800009`
                    quantity   = 4
                    unit       = `PC` ) INTO TABLE mo_backend->t_item.

    DATA(ls_result) = product_step( io_cut     = cut( zcerp_cl_ewm_mob_gi=>c_id-cost_center )
                                    iv_product = `P-100` ).

    cl_abap_unit_assert=>assert_equals( exp = z2ui5_if_mob_types=>c_step_status-error
                                        act = ls_result-status ).
    cl_abap_unit_assert=>assert_char_cp( act = ls_result-message
                                         exp = `*2 stock items*` ).

  ENDMETHOD.

  METHOD quantity_of_the_bin_proposed.

    DATA(lo_cut) = cut( zcerp_cl_ewm_mob_gi=>c_id-cost_center ).

    DATA(ls_proposal) = lo_cut->z2ui5_if_mob_proposal~get_proposal( iv_object  = z2ui5_if_mob_types=>c_object-quantity
                                                                       is_context = context( ) ).
    cl_abap_unit_assert=>assert_equals( exp = `12`
                                        act = ls_proposal-value ).
    cl_abap_unit_assert=>assert_equals( exp = `PC`
                                        act = ls_proposal-unit ).
    " read once per roundtrip
    lo_cut->z2ui5_if_mob_proposal~get_proposal( iv_object  = z2ui5_if_mob_types=>c_object-quantity
                                                   is_context = context( ) ).
    cl_abap_unit_assert=>assert_equals( exp = 1
                                        act = mo_backend->reads ).
    " the account is captured
    cl_abap_unit_assert=>assert_initial( lo_cut->z2ui5_if_mob_proposal~get_proposal(
                                             iv_object  = z2ui5_if_mob_types=>c_object-account
                                             is_context = context( ) )-value ).

  ENDMETHOD.

  METHOD issues_to_cost_center.

    DATA(ls_result) = cut( zcerp_cl_ewm_mob_gi=>c_id-cost_center )->z2ui5_if_mob_process~post( context( ) ).

    cl_abap_unit_assert=>assert_false( ls_result-is_error ).
    cl_abap_unit_assert=>assert_equals( exp = 1
                                        act = mo_backend->issues ).
    cl_abap_unit_assert=>assert_equals( exp = VALUE zcerp_if_ewm_mob_gi_backend=>ty_s_issue( guid_stock       = '0A'
                                                                                             quantity         = 5
                                                                                             unit             = `PC`
                                                                                             account_category = `CC`
                                                                                             account          = `4711` )
                                        act = mo_backend->s_issue ).
    cl_abap_unit_assert=>assert_char_cp( act = ls_result-t_message[ lines( ls_result-t_message ) ]
                                         exp = `*cost center 4711*5000001*` ).
    cl_abap_unit_assert=>assert_true( xsdbool( line_exists( ls_result-t_display[ label = `Left on bin`
                                                                                 value = `7` ] ) ) ).

  ENDMETHOD.

  METHOD issues_to_order.

    DATA(ls_result) = cut( zcerp_cl_ewm_mob_gi=>c_id-order )->z2ui5_if_mob_process~post( context( iv_account = `1000123` ) ).

    cl_abap_unit_assert=>assert_false( ls_result-is_error ).
    cl_abap_unit_assert=>assert_equals( exp = `OR`
                                        act = mo_backend->s_issue-account_category ).
    cl_abap_unit_assert=>assert_equals( exp = `1000123`
                                        act = mo_backend->s_issue-account ).
    cl_abap_unit_assert=>assert_true( xsdbool( line_exists( ls_result-t_display[ label = `To`
                                                                                 value = `order 1000123` ] ) ) ).

  ENDMETHOD.

  METHOD category_and_reason_set_up.

    mo_settings->account_category = `ko`.
    mo_settings->reason           = `0002`.

    cut( zcerp_cl_ewm_mob_gi=>c_id-cost_center )->z2ui5_if_mob_process~post( context( ) ).

    cl_abap_unit_assert=>assert_equals( exp = `KO`
                                        act = mo_backend->s_issue-account_category ).
    cl_abap_unit_assert=>assert_equals( exp = `0002`
                                        act = mo_backend->s_issue-reason ).

  ENDMETHOD.

  METHOD scraps_without_account.

    " an account in the context does not reach the scrapping
    DATA(ls_result) = cut( zcerp_cl_ewm_mob_gi=>c_id-scrap )->z2ui5_if_mob_process~post( context( iv_account = `4711` ) ).

    cl_abap_unit_assert=>assert_false( ls_result-is_error ).
    cl_abap_unit_assert=>assert_initial( mo_backend->s_issue-account_category ).
    cl_abap_unit_assert=>assert_initial( mo_backend->s_issue-account ).
    cl_abap_unit_assert=>assert_true( xsdbool( line_exists( ls_result-t_display[ label = `To`
                                                                                 value = `scrapped` ] ) ) ).

    " nor is it needed
    ls_result = cut( zcerp_cl_ewm_mob_gi=>c_id-scrap )->z2ui5_if_mob_process~post( context( iv_account = `` ) ).
    cl_abap_unit_assert=>assert_false( ls_result-is_error ).

  ENDMETHOD.

  METHOD repeated_post_issues_once.

    " all of it: the bin is empty afterwards
    cut( zcerp_cl_ewm_mob_gi=>c_id-cost_center )->z2ui5_if_mob_process~post( context( iv_quantity = `12` ) ).
    " the answer got lost, the worker posts again with the same attempt
    DATA(ls_result) = cut( zcerp_cl_ewm_mob_gi=>c_id-cost_center )->z2ui5_if_mob_process~post( context( iv_quantity = `12` ) ).

    cl_abap_unit_assert=>assert_equals( exp = 1
                                        act = mo_backend->issues ).
    cl_abap_unit_assert=>assert_true( ls_result-is_error ).
    cl_abap_unit_assert=>assert_char_cp( act = ls_result-t_message[ 1 ]
                                         exp = `*may be posted already*` ).

    " more than is left
    mo_backend->t_item = VALUE #( ( guid_stock = '0A'
                                    product    = `P-100`
                                    quantity   = 3
                                    unit       = `PC` ) ).
    ls_result = cut( zcerp_cl_ewm_mob_gi=>c_id-cost_center )->z2ui5_if_mob_process~post( context( ) ).
    cl_abap_unit_assert=>assert_true( ls_result-is_error ).
    cl_abap_unit_assert=>assert_char_cp( act = ls_result-t_message[ 1 ]
                                         exp = `Only 3 PC*` ).
    cl_abap_unit_assert=>assert_equals( exp = 1
                                        act = mo_backend->issues ).

  ENDMETHOD.

  METHOD other_unit_is_refused.

    DATA(ls_result) = cut( zcerp_cl_ewm_mob_gi=>c_id-cost_center )->z2ui5_if_mob_process~post( context( iv_unit = `CAR` ) ).

    cl_abap_unit_assert=>assert_true( ls_result-is_error ).
    cl_abap_unit_assert=>assert_char_cp( act = ls_result-t_message[ 1 ]
                                         exp = `*not converted*` ).
    cl_abap_unit_assert=>assert_equals( exp = 0
                                        act = mo_backend->issues ).

  ENDMETHOD.

  METHOD backend_error_reported.

    mo_backend->issue_error = abap_true.

    DATA(ls_result) = cut( zcerp_cl_ewm_mob_gi=>c_id-cost_center )->z2ui5_if_mob_process~post( context( ) ).

    cl_abap_unit_assert=>assert_true( ls_result-is_error ).
    cl_abap_unit_assert=>assert_equals( exp = VALUE string_table( ( `Cost center 4711 is locked` ) )
                                        act = ls_result-t_message ).
    cl_abap_unit_assert=>assert_initial( ls_result-t_display ).

  ENDMETHOD.

  METHOD missing_account_raises.

    TRY.
        cut( zcerp_cl_ewm_mob_gi=>c_id-order )->z2ui5_if_mob_process~post( context( iv_account = `` ) ).
        cl_abap_unit_assert=>fail( `the order is missing` ).
      CATCH z2ui5_cx_mob_error INTO DATA(lx_error).
        cl_abap_unit_assert=>assert_char_cp( act = lx_error->get_text( )
                                             exp = `*nothing posted*` ).
    ENDTRY.
    cl_abap_unit_assert=>assert_equals( exp = 0
                                        act = mo_backend->issues ).

  ENDMETHOD.

  METHOD unreadable_stock_raises.

    mo_backend->read_error = abap_true.

    TRY.
        product_step( io_cut     = cut( zcerp_cl_ewm_mob_gi=>c_id-scrap )
                      iv_product = `P-100` ).
        cl_abap_unit_assert=>fail( `the stock cannot be read` ).
      CATCH z2ui5_cx_mob_error INTO DATA(lx_error).
        cl_abap_unit_assert=>assert_equals( exp = `Stock not readable`
                                            act = lx_error->get_text( ) ).
    ENDTRY.

  ENDMETHOD.

  METHOD production_steps.

    DATA(lo_cut) = cut( zcerp_cl_ewm_mob_gi=>c_id-production ).
    DATA(ls_info) = lo_cut->z2ui5_if_mob_process~describe( ).

    cl_abap_unit_assert=>assert_equals( exp = `GI_PRODUCTION`
                                        act = ls_info-id ).
    cl_abap_unit_assert=>assert_char_cp( act = ls_info-title
                                         exp = `*manufacturing order*` ).
    " order, product, quantity - no bin
    cl_abap_unit_assert=>assert_equals( exp = 3
                                        act = lines( ls_info-s_default_profile-t_object ) ).
    cl_abap_unit_assert=>assert_false( xsdbool( line_exists( ls_info-s_default_profile-t_object[
                                                                 object = z2ui5_if_mob_types=>c_object-source_bin ] ) ) ).
    DATA(lt_step) = lo_cut->z2ui5_if_mob_process~get_steps( ).
    cl_abap_unit_assert=>assert_equals( exp = 3
                                        act = lines( lt_step ) ).
    cl_abap_unit_assert=>assert_equals( exp = z2ui5_if_mob_types=>c_object-account
                                        act = lt_step[ 1 ]->describe( VALUE #( ) )-object ).
    cl_abap_unit_assert=>assert_char_cp( act = lt_step[ 3 ]->describe( production_context( ) )-instruction
                                         exp = `*8 KG to consume*` ).

  ENDMETHOD.

  METHOD production_order_step.

    DATA(lt_step) = cut( zcerp_cl_ewm_mob_gi=>c_id-production )->z2ui5_if_mob_process~get_steps( ).

    DATA(ls_result) = lt_step[ 1 ]->on_token( is_token   = VALUE #( kind  = z2ui5_if_mob_types=>c_kind-account
                                                                    value = ` 1000103 ` )
                                              is_object  = VALUE #( verify = abap_true )
                                              is_context = VALUE #( warehouse = `0001` ) ).
    cl_abap_unit_assert=>assert_equals( exp = z2ui5_if_mob_types=>c_step_status-done
                                        act = ls_result-status ).
    cl_abap_unit_assert=>assert_equals( exp = `1000103`
                                        act = ls_result-value ).

    ls_result = lt_step[ 1 ]->on_token( is_token   = VALUE #( kind  = z2ui5_if_mob_types=>c_kind-account
                                                              value = `1000999` )
                                        is_object  = VALUE #( verify = abap_true )
                                        is_context = VALUE #( warehouse = `0001` ) ).
    cl_abap_unit_assert=>assert_equals( exp = z2ui5_if_mob_types=>c_step_status-error
                                        act = ls_result-status ).
    cl_abap_unit_assert=>assert_char_cp( act = ls_result-message
                                         exp = `*no components*` ).

    " nothing staged any more
    mo_backend->t_component[ 1 ]-staged = 0.
    lt_step = cut( zcerp_cl_ewm_mob_gi=>c_id-production )->z2ui5_if_mob_process~get_steps( ).
    ls_result = lt_step[ 1 ]->on_token( is_token   = VALUE #( kind  = z2ui5_if_mob_types=>c_kind-account
                                                              value = `1000103` )
                                        is_object  = VALUE #( verify = abap_true )
                                        is_context = VALUE #( warehouse = `0001` ) ).
    cl_abap_unit_assert=>assert_char_cp( act = ls_result-message
                                         exp = `*nothing staged*` ).

  ENDMETHOD.

  METHOD production_component_step.

    DATA(lt_step) = cut( zcerp_cl_ewm_mob_gi=>c_id-production )->z2ui5_if_mob_process~get_steps( ).
    DATA(ls_context) = VALUE z2ui5_if_mob_types=>ty_s_context(
                                 warehouse = `0001`
                                 t_value   = VALUE #( ( object = z2ui5_if_mob_types=>c_object-account
                                                        value  = `1000103` ) ) ).

    DATA(ls_result) = lt_step[ 2 ]->on_token( is_token   = VALUE #( kind  = z2ui5_if_mob_types=>c_kind-product
                                                                    value = `c-200` )
                                              is_object  = VALUE #( verify = abap_true )
                                              is_context = ls_context ).
    cl_abap_unit_assert=>assert_equals( exp = z2ui5_if_mob_types=>c_step_status-done
                                        act = ls_result-status ).
    cl_abap_unit_assert=>assert_equals( exp = `C-200`
                                        act = ls_result-value ).

    " a component, but nothing staged
    ls_result = lt_step[ 2 ]->on_token( is_token   = VALUE #( kind  = z2ui5_if_mob_types=>c_kind-product
                                                              value = `R-300` )
                                        is_object  = VALUE #( verify = abap_true )
                                        is_context = ls_context ).
    cl_abap_unit_assert=>assert_char_cp( act = ls_result-message
                                         exp = `*not staged*` ).

    " no component
    ls_result = lt_step[ 2 ]->on_token( is_token   = VALUE #( kind  = z2ui5_if_mob_types=>c_kind-product
                                                              value = `P-100` )
                                        is_object  = VALUE #( verify = abap_true )
                                        is_context = ls_context ).
    cl_abap_unit_assert=>assert_char_cp( act = ls_result-message
                                         exp = `*no component*` ).
    " read once per roundtrip
    cl_abap_unit_assert=>assert_equals( exp = 1
                                        act = mo_backend->reads ).

  ENDMETHOD.

  METHOD production_consumes.

    DATA(ls_result) = cut( zcerp_cl_ewm_mob_gi=>c_id-production )->z2ui5_if_mob_process~post( production_context( ) ).

    cl_abap_unit_assert=>assert_false( ls_result-is_error ).
    cl_abap_unit_assert=>assert_equals( exp = 1
                                        act = mo_backend->consumes ).
    cl_abap_unit_assert=>assert_equals( exp = `10`
                                        act = mo_backend->s_consumed-item ).
    cl_abap_unit_assert=>assert_equals( exp = 3
                                        act = mo_backend->consumed ).
    cl_abap_unit_assert=>assert_char_cp( act = ls_result-t_message[ lines( ls_result-t_message ) ]
                                         exp = `3 KG of component C-200 consumed from bin PSA-02*manufacturing order 1000103*` ).
    cl_abap_unit_assert=>assert_true( xsdbool( line_exists( ls_result-t_display[ label = `Left staged`
                                                                                 value = `5` ] ) ) ).
    " the issue of the other variants is not used
    cl_abap_unit_assert=>assert_equals( exp = 0
                                        act = mo_backend->issues ).

  ENDMETHOD.

  METHOD production_refuses_too_much.

    DATA(ls_result) = cut( zcerp_cl_ewm_mob_gi=>c_id-production )->z2ui5_if_mob_process~post(
                          production_context( iv_quantity = `9` ) ).

    cl_abap_unit_assert=>assert_true( ls_result-is_error ).
    cl_abap_unit_assert=>assert_char_cp( act = ls_result-t_message[ 1 ]
                                         exp = `Only 8 KG*` ).
    cl_abap_unit_assert=>assert_equals( exp = 0
                                        act = mo_backend->consumes ).

    " posted twice with all of it: the second finds nothing staged
    cut( zcerp_cl_ewm_mob_gi=>c_id-production )->z2ui5_if_mob_process~post( production_context( iv_quantity = `8` ) ).
    ls_result = cut( zcerp_cl_ewm_mob_gi=>c_id-production )->z2ui5_if_mob_process~post(
                    production_context( iv_quantity = `8` ) ).
    cl_abap_unit_assert=>assert_true( ls_result-is_error ).
    cl_abap_unit_assert=>assert_char_cp( act = ls_result-t_message[ 1 ]
                                         exp = `*may be posted already*` ).
    cl_abap_unit_assert=>assert_equals( exp = 1
                                        act = mo_backend->consumes ).

  ENDMETHOD.

  METHOD production_error_reported.

    mo_backend->consume_error = abap_true.

    DATA(ls_result) = cut( zcerp_cl_ewm_mob_gi=>c_id-production )->z2ui5_if_mob_process~post( production_context( ) ).

    cl_abap_unit_assert=>assert_true( ls_result-is_error ).
    cl_abap_unit_assert=>assert_equals( exp = VALUE string_table( ( `Order 1000103 is closed` ) )
                                        act = ls_result-t_message ).
    cl_abap_unit_assert=>assert_initial( ls_result-t_display ).

  ENDMETHOD.

ENDCLASS.
