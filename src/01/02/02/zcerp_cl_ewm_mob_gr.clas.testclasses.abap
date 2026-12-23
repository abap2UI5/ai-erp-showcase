" The process "Goods receipt" under ABAP Unit: the warehouse is a test
" double of zcerp_if_ewm_mob_gr_backend, business-api is never called.

CLASS ltd_backend DEFINITION FINAL FOR TESTING.

  PUBLIC SECTION.
    INTERFACES zcerp_if_ewm_mob_gr_backend.

    " inbound delivery 180000103 of warehouse 0001
    DATA s_delivery     TYPE zcerp_if_ewm_mob_gr_backend=>ty_s_delivery.
    DATA t_item         TYPE zcerp_if_ewm_mob_gr_backend=>ty_t_item.
    " the handling units there are, with their bin
    DATA t_hu           TYPE string_table.
    DATA read_error     TYPE abap_bool.
    DATA receive_error  TYPE abap_bool.
    DATA put_away_error TYPE abap_bool.
    " what was asked
    DATA reads          TYPE i.
    DATA creates        TYPE i.
    DATA receipts       TYPE i.
    DATA putaways       TYPE i.
    DATA packaging      TYPE string.
    DATA create_bin     TYPE string.
    DATA process_type   TYPE string.
    DATA s_receipt      TYPE zcerp_if_ewm_mob_gr_backend=>ty_s_receipt.

ENDCLASS.


CLASS ltd_backend IMPLEMENTATION.

  METHOD zcerp_if_ewm_mob_gr_backend~read_delivery.

    CLEAR: es_delivery, et_item, ev_is_error, et_message.
    reads = reads + 1.
    IF read_error = abap_true.
      ev_is_error = abap_true.
      INSERT `Delivery not readable` INTO TABLE et_message.
      RETURN.
    ENDIF.
    IF iv_warehouse = `0001` AND iv_delivery = s_delivery-delivery.
      es_delivery = s_delivery.
      et_item     = t_item.
    ENDIF.

  ENDMETHOD.

  METHOD zcerp_if_ewm_mob_gr_backend~read_hu.

    CLEAR: ev_exists, ev_bin, ev_is_error, et_message.
    IF line_exists( t_hu[ table_line = iv_hu ] ).
      ev_exists = abap_true.
      ev_bin    = `GR-02`.
    ENDIF.

  ENDMETHOD.

  METHOD zcerp_if_ewm_mob_gr_backend~create_hu.

    CLEAR: ev_is_error, et_message.
    creates    = creates + 1.
    packaging  = iv_packaging_material.
    create_bin = iv_bin.
    INSERT iv_hu INTO TABLE t_hu.

  ENDMETHOD.

  METHOD zcerp_if_ewm_mob_gr_backend~receive.

    CLEAR: ev_is_error, et_message.
    receipts  = receipts + 1.
    s_receipt = is_receipt.
    IF receive_error = abap_true.
      ev_is_error = abap_true.
      INSERT `Goods receipt refused` INTO TABLE et_message.
      RETURN.
    ENDIF.
    LOOP AT t_item ASSIGNING FIELD-SYMBOL(<ls_item>) WHERE item = is_receipt-item.
      <ls_item>-received = <ls_item>-received + is_receipt-quantity.
    ENDLOOP.

  ENDMETHOD.

  METHOD zcerp_if_ewm_mob_gr_backend~put_away.

    CLEAR: ev_task, ev_is_error, et_message.
    putaways     = putaways + 1.
    process_type = iv_process_type.
    IF put_away_error = abap_true.
      ev_is_error = abap_true.
      INSERT |Bin { iv_bin } is blocked| INTO TABLE et_message.
      RETURN.
    ENDIF.
    ev_task = `4711`.

  ENDMETHOD.

ENDCLASS.


CLASS ltd_settings DEFINITION FINAL FOR TESTING.

  PUBLIC SECTION.
    INTERFACES z2ui5_if_mob_settings.

    " set up for warehouse 0001
    DATA process_type TYPE string.
    DATA packaging    TYPE string.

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
      WHEN z2ui5_if_mob_settings=>c_parameter-process_type.
        result = process_type.
      WHEN zcerp_cl_ewm_mob_gr=>c_parameter_packaging.
        result = packaging.
    ENDCASE.

  ENDMETHOD.

ENDCLASS.


CLASS ltcl_gr DEFINITION FINAL FOR TESTING
  DURATION SHORT
  RISK LEVEL HARMLESS.

  PRIVATE SECTION.

    DATA mo_backend  TYPE REF TO ltd_backend.
    DATA mo_settings TYPE REF TO ltd_settings.

    METHODS setup.

    METHODS cut
      RETURNING
        VALUE(result) TYPE REF TO zcerp_cl_ewm_mob_gr.

    METHODS context
      IMPORTING
        iv_product    TYPE string DEFAULT `P-200`
        iv_batch      TYPE string OPTIONAL
        iv_quantity   TYPE string DEFAULT `150`
        iv_unit       TYPE string DEFAULT `PC`
        iv_hu         TYPE string DEFAULT `900001`
      RETURNING
        VALUE(result) TYPE z2ui5_if_mob_types=>ty_s_context.

    METHODS on_token
      IMPORTING
        io_cut        TYPE REF TO zcerp_cl_ewm_mob_gr
        iv_step       TYPE i
        iv_value      TYPE string
        is_context    TYPE z2ui5_if_mob_types=>ty_s_context
      RETURNING
        VALUE(result) TYPE z2ui5_if_mob_types=>ty_s_step_result
      RAISING
        z2ui5_cx_mob_error.

    METHODS describes_itself FOR TESTING RAISING z2ui5_cx_mob_error.
    METHODS delivery_step FOR TESTING RAISING z2ui5_cx_mob_error.
    METHODS product_step FOR TESTING RAISING z2ui5_cx_mob_error.
    METHODS proposals FOR TESTING RAISING z2ui5_cx_mob_error.
    METHODS receives_into_new_hu FOR TESTING RAISING z2ui5_cx_mob_error.
    METHODS receives_into_existing_hu FOR TESTING RAISING z2ui5_cx_mob_error.
    METHODS settings_used FOR TESTING RAISING z2ui5_cx_mob_error.
    METHODS more_than_open_refused FOR TESTING RAISING z2ui5_cx_mob_error.
    METHODS other_unit_refused FOR TESTING RAISING z2ui5_cx_mob_error.
    METHODS receipt_error_reported FOR TESTING RAISING z2ui5_cx_mob_error.
    METHODS putaway_error_keeps_receipt FOR TESTING RAISING z2ui5_cx_mob_error.
    METHODS missing_value_raises FOR TESTING.
    METHODS unreadable_delivery_raises FOR TESTING.

ENDCLASS.


CLASS ltcl_gr IMPLEMENTATION.

  METHOD setup.

    mo_backend = NEW #( ).
    mo_backend->s_delivery = VALUE #( delivery  = `180000103`
                                      supplier  = `Supplier 008`
                                      door      = `D02`
                                      stage_bin = `GR-02` ).
    mo_backend->t_item = VALUE #( ( item     = `10`
                                    product  = `P-200`
                                    quantity = 200
                                    unit     = `PC` )
                                  ( item     = `20`
                                    product  = `V-500`
                                    quantity = 24
                                    received = 24
                                    unit     = `PC` )
                                  ( item     = `30`
                                    product  = `C-200`
                                    batch    = `B2024003`
                                    quantity = 20
                                    received = 5
                                    unit     = `KG` ) ).
    mo_backend->t_hu = VALUE #( ( `800001` ) ).
    mo_settings = NEW #( ).

  ENDMETHOD.

  METHOD cut.

    result = NEW #( io_backend  = mo_backend
                    io_settings = mo_settings ).

  ENDMETHOD.

  METHOD context.

    result = VALUE #( warehouse  = `0001`
                      process    = zcerp_cl_ewm_mob_gr=>c_id
                      attempt_id = `ATTEMPT1`
                      t_value    = VALUE #( ( object = zcerp_cl_ewm_mob_gr=>c_object_delivery
                                              value  = `180000103` )
                                            ( object = z2ui5_if_mob_types=>c_object-product
                                              value  = iv_product )
                                            ( object = z2ui5_if_mob_types=>c_object-batch
                                              value  = iv_batch )
                                            ( object = z2ui5_if_mob_types=>c_object-quantity
                                              value  = iv_quantity
                                              unit   = iv_unit )
                                            ( object = z2ui5_if_mob_types=>c_object-dest_hu
                                              value  = iv_hu )
                                            ( object = z2ui5_if_mob_types=>c_object-dest_bin
                                              value  = `01-09-01` ) ) ).

  ENDMETHOD.

  METHOD on_token.

    DATA(lt_step) = io_cut->z2ui5_if_mob_process~get_steps( ).
    result = lt_step[ iv_step ]->on_token( is_token   = VALUE #( kind  = z2ui5_if_mob_types=>c_kind-unknown
                                                                 value = iv_value )
                                           is_object  = VALUE #( verify = abap_true )
                                           is_context = is_context ).

  ENDMETHOD.

  METHOD describes_itself.

    DATA(lo_cut) = cut( ).
    DATA(ls_info) = lo_cut->z2ui5_if_mob_process~describe( ).

    cl_abap_unit_assert=>assert_equals( exp = `GOODS_RECEIPT`
                                        act = ls_info-id ).
    cl_abap_unit_assert=>assert_equals( exp = z2ui5_if_mob_types=>c_process_kind-posting
                                        act = ls_info-kind ).
    cl_abap_unit_assert=>assert_false( ls_info-needs_resource ).
    cl_abap_unit_assert=>assert_equals( exp = 6
                                        act = lines( ls_info-s_default_profile-t_object ) ).

    DATA(lt_step) = lo_cut->z2ui5_if_mob_process~get_steps( ).
    cl_abap_unit_assert=>assert_equals( exp = 6
                                        act = lines( lt_step ) ).
    " a delivery number is nothing the lookup knows
    cl_abap_unit_assert=>assert_equals( exp = VALUE z2ui5_if_mob_types=>ty_t_kind( ( z2ui5_if_mob_types=>c_kind-unknown ) )
                                        act = lt_step[ 1 ]->describe( VALUE #( ) )-t_kind ).
    " nor is a new label
    DATA(lt_kind) = lt_step[ 5 ]->describe( VALUE #( ) )-t_kind.
    cl_abap_unit_assert=>assert_true( xsdbool( line_exists( lt_kind[ table_line = z2ui5_if_mob_types=>c_kind-unknown ] ) ) ).

  ENDMETHOD.

  METHOD delivery_step.

    DATA(lo_cut) = cut( ).

    DATA(ls_result) = on_token( io_cut     = lo_cut
                                iv_step    = 1
                                iv_value   = ` 180000103 `
                                is_context = VALUE #( warehouse = `0001` ) ).
    cl_abap_unit_assert=>assert_equals( exp = z2ui5_if_mob_types=>c_step_status-done
                                        act = ls_result-status ).
    cl_abap_unit_assert=>assert_equals( exp = `180000103`
                                        act = ls_result-value ).

    ls_result = on_token( io_cut     = lo_cut
                          iv_step    = 1
                          iv_value   = `180000999`
                          is_context = VALUE #( warehouse = `0001` ) ).
    cl_abap_unit_assert=>assert_equals( exp = z2ui5_if_mob_types=>c_step_status-error
                                        act = ls_result-status ).
    cl_abap_unit_assert=>assert_char_cp( act = ls_result-message
                                         exp = `*no inbound delivery*` ).

    " received completely
    LOOP AT mo_backend->t_item ASSIGNING FIELD-SYMBOL(<ls_item>).
      <ls_item>-received = <ls_item>-quantity.
    ENDLOOP.
    ls_result = on_token( io_cut     = cut( )
                          iv_step    = 1
                          iv_value   = `180000103`
                          is_context = VALUE #( warehouse = `0001` ) ).
    cl_abap_unit_assert=>assert_char_cp( act = ls_result-message
                                         exp = `*received completely*` ).

  ENDMETHOD.

  METHOD product_step.

    DATA(lo_cut) = cut( ).
    DATA(ls_context) = VALUE z2ui5_if_mob_types=>ty_s_context(
                                 warehouse = `0001`
                                 t_value   = VALUE #( ( object = zcerp_cl_ewm_mob_gr=>c_object_delivery
                                                        value  = `180000103` ) ) ).

    DATA(ls_result) = on_token( io_cut     = lo_cut
                                iv_step    = 2
                                iv_value   = `p-200`
                                is_context = ls_context ).
    cl_abap_unit_assert=>assert_equals( exp = z2ui5_if_mob_types=>c_step_status-done
                                        act = ls_result-status ).
    cl_abap_unit_assert=>assert_equals( exp = `P-200`
                                        act = ls_result-value ).

    ls_result = on_token( io_cut     = lo_cut
                          iv_step    = 2
                          iv_value   = `V-500`
                          is_context = ls_context ).
    cl_abap_unit_assert=>assert_char_cp( act = ls_result-message
                                         exp = `*received completely*` ).

    ls_result = on_token( io_cut     = lo_cut
                          iv_step    = 2
                          iv_value   = `R-300`
                          is_context = ls_context ).
    cl_abap_unit_assert=>assert_char_cp( act = ls_result-message
                                         exp = `*not in inbound delivery*` ).

    " no delivery yet
    ls_result = on_token( io_cut     = lo_cut
                          iv_step    = 2
                          iv_value   = `P-200`
                          is_context = VALUE #( warehouse = `0001` ) ).
    cl_abap_unit_assert=>assert_equals( exp = z2ui5_if_mob_types=>c_step_status-error
                                        act = ls_result-status ).

    " read once per roundtrip
    cl_abap_unit_assert=>assert_equals( exp = 1
                                        act = mo_backend->reads ).

  ENDMETHOD.

  METHOD proposals.

    DATA(lo_cut) = cut( ).

    DATA(ls_proposal) = lo_cut->z2ui5_if_mob_proposal~get_proposal( iv_object  = z2ui5_if_mob_types=>c_object-quantity
                                                                       is_context = context( iv_product = `C-200` ) ).
    cl_abap_unit_assert=>assert_equals( exp = `15`
                                        act = ls_proposal-value ).
    cl_abap_unit_assert=>assert_equals( exp = `KG`
                                        act = ls_proposal-unit ).
    cl_abap_unit_assert=>assert_equals( exp = `B2024003`
                                        act = lo_cut->z2ui5_if_mob_proposal~get_proposal(
                                                  iv_object  = z2ui5_if_mob_types=>c_object-batch
                                                  is_context = context( iv_product = `C-200` ) )-value ).

    " no batch for P-200: the batch step is not needed
    DATA(lt_step) = lo_cut->z2ui5_if_mob_process~get_steps( ).
    cl_abap_unit_assert=>assert_false( lt_step[ 3 ]->is_needed( context( ) ) ).
    cl_abap_unit_assert=>assert_true( lt_step[ 3 ]->is_needed( context( iv_product = `C-200` ) ) ).
    cl_abap_unit_assert=>assert_char_cp( act = lt_step[ 4 ]->describe( context( ) )-instruction
                                         exp = `*200 PC open*` ).
    " label and bin are captured
    cl_abap_unit_assert=>assert_initial( lo_cut->z2ui5_if_mob_proposal~get_proposal(
                                             iv_object  = z2ui5_if_mob_types=>c_object-dest_hu
                                             is_context = context( ) )-value ).

  ENDMETHOD.

  METHOD receives_into_new_hu.

    DATA(ls_result) = cut( )->z2ui5_if_mob_process~post( context( ) ).

    cl_abap_unit_assert=>assert_false( ls_result-is_error ).
    cl_abap_unit_assert=>assert_equals( exp = 1
                                        act = mo_backend->creates ).
    cl_abap_unit_assert=>assert_equals( exp = `GR-02`
                                        act = mo_backend->create_bin ).
    cl_abap_unit_assert=>assert_equals( exp = zcerp_cl_ewm_mob_gr=>c_packaging_material
                                        act = mo_backend->packaging ).
    cl_abap_unit_assert=>assert_equals( exp = VALUE zcerp_if_ewm_mob_gr_backend=>ty_s_receipt( item     = `10`
                                                                                               quantity = 150
                                                                                               unit     = `PC`
                                                                                               hu       = `900001` )
                                        act = mo_backend->s_receipt ).
    cl_abap_unit_assert=>assert_equals( exp = 1
                                        act = mo_backend->putaways ).
    cl_abap_unit_assert=>assert_equals( exp = zcerp_cl_ewm_mob_gr=>c_process_type
                                        act = mo_backend->process_type ).
    cl_abap_unit_assert=>assert_char_cp( act = ls_result-t_message[ lines( ls_result-t_message ) ]
                                         exp = `*put away to bin 01-09-01*4711*` ).
    cl_abap_unit_assert=>assert_true( xsdbool( line_exists( ls_result-t_display[ label = `Still open`
                                                                                 value = `50` ] ) ) ).

  ENDMETHOD.

  METHOD receives_into_existing_hu.

    DATA(ls_result) = cut( )->z2ui5_if_mob_process~post( context( iv_product  = `C-200`
                                                                     iv_batch    = `b2024003`
                                                                     iv_quantity = `15`
                                                                     iv_unit     = `KG`
                                                                     iv_hu       = `800001` ) ).

    cl_abap_unit_assert=>assert_false( ls_result-is_error ).
    cl_abap_unit_assert=>assert_equals( exp = 0
                                        act = mo_backend->creates ).
    cl_abap_unit_assert=>assert_equals( exp = `30`
                                        act = mo_backend->s_receipt-item ).
    cl_abap_unit_assert=>assert_equals( exp = `B2024003`
                                        act = mo_backend->s_receipt-batch ).

  ENDMETHOD.

  METHOD settings_used.

    mo_settings->process_type = `9010`.
    mo_settings->packaging    = `PK-BOX`.

    cut( )->z2ui5_if_mob_process~post( context( ) ).

    cl_abap_unit_assert=>assert_equals( exp = `9010`
                                        act = mo_backend->process_type ).
    cl_abap_unit_assert=>assert_equals( exp = `PK-BOX`
                                        act = mo_backend->packaging ).

  ENDMETHOD.

  METHOD more_than_open_refused.

    DATA(ls_result) = cut( )->z2ui5_if_mob_process~post( context( iv_quantity = `201` ) ).

    cl_abap_unit_assert=>assert_true( ls_result-is_error ).
    cl_abap_unit_assert=>assert_char_cp( act = ls_result-t_message[ 1 ]
                                         exp = `Only 200 PC*` ).

    " posted twice: the second finds nothing open
    cut( )->z2ui5_if_mob_process~post( context( iv_quantity = `200` ) ).
    ls_result = cut( )->z2ui5_if_mob_process~post( context( iv_quantity = `200` ) ).
    cl_abap_unit_assert=>assert_true( ls_result-is_error ).
    cl_abap_unit_assert=>assert_char_cp( act = ls_result-t_message[ 1 ]
                                         exp = `*may be posted already*` ).
    cl_abap_unit_assert=>assert_equals( exp = 1
                                        act = mo_backend->receipts ).

  ENDMETHOD.

  METHOD other_unit_refused.

    DATA(ls_result) = cut( )->z2ui5_if_mob_process~post( context( iv_unit = `CAR` ) ).

    cl_abap_unit_assert=>assert_true( ls_result-is_error ).
    cl_abap_unit_assert=>assert_char_cp( act = ls_result-t_message[ 1 ]
                                         exp = `*not converted*` ).
    cl_abap_unit_assert=>assert_equals( exp = 0
                                        act = mo_backend->receipts ).

  ENDMETHOD.

  METHOD receipt_error_reported.

    mo_backend->receive_error = abap_true.

    DATA(ls_result) = cut( )->z2ui5_if_mob_process~post( context( ) ).

    cl_abap_unit_assert=>assert_true( ls_result-is_error ).
    cl_abap_unit_assert=>assert_equals( exp = VALUE string_table( ( `Goods receipt refused` ) )
                                        act = ls_result-t_message ).
    cl_abap_unit_assert=>assert_equals( exp = 0
                                        act = mo_backend->putaways ).

  ENDMETHOD.

  METHOD putaway_error_keeps_receipt.

    mo_backend->put_away_error = abap_true.

    DATA(ls_result) = cut( )->z2ui5_if_mob_process~post( context( ) ).

    cl_abap_unit_assert=>assert_false( ls_result-is_error ).
    cl_abap_unit_assert=>assert_equals( exp = 1
                                        act = mo_backend->receipts ).
    cl_abap_unit_assert=>assert_char_cp( act = ls_result-t_message[ lines( ls_result-t_message ) ]
                                         exp = `*waits on GR-02*` ).
    cl_abap_unit_assert=>assert_true( xsdbool( line_exists( ls_result-t_display[ label = `Waits on`
                                                                                 value = `GR-02` ] ) ) ).

  ENDMETHOD.

  METHOD missing_value_raises.

    DATA(ls_context) = context( ).
    DELETE ls_context-t_value WHERE object = z2ui5_if_mob_types=>c_object-dest_bin.

    TRY.
        cut( )->z2ui5_if_mob_process~post( ls_context ).
        cl_abap_unit_assert=>fail( `the bin is missing` ).
      CATCH z2ui5_cx_mob_error INTO DATA(lx_error).
        cl_abap_unit_assert=>assert_char_cp( act = lx_error->get_text( )
                                             exp = `*nothing posted*` ).
    ENDTRY.
    cl_abap_unit_assert=>assert_equals( exp = 0
                                        act = mo_backend->receipts ).

  ENDMETHOD.

  METHOD unreadable_delivery_raises.

    mo_backend->read_error = abap_true.

    TRY.
        on_token( io_cut     = cut( )
                  iv_step    = 1
                  iv_value   = `180000103`
                  is_context = VALUE #( warehouse = `0001` ) ).
        cl_abap_unit_assert=>fail( `the delivery cannot be read` ).
      CATCH z2ui5_cx_mob_error INTO DATA(lx_error).
        cl_abap_unit_assert=>assert_equals( exp = `Delivery not readable`
                                            act = lx_error->get_text( ) ).
    ENDTRY.

  ENDMETHOD.

ENDCLASS.
