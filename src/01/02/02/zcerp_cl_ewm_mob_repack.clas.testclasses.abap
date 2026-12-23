" The process "Repack" under ABAP Unit: the warehouse is a test double of
" zcerp_if_ewm_mob_rp_backend that keeps the contents of the handling units and
" repacks in memory - business-api is never called.

CLASS ltd_backend DEFINITION FINAL FOR TESTING.

  PUBLIC SECTION.
    INTERFACES zcerp_if_ewm_mob_rp_backend.

    TYPES:
      BEGIN OF ty_s_hu,
        hu     TYPE string,
        t_item TYPE zcerp_if_ewm_mob_rp_backend=>ty_t_item,
      END OF ty_s_hu.
    TYPES ty_t_hu TYPE STANDARD TABLE OF ty_s_hu WITH EMPTY KEY.

    DATA t_hu       TYPE ty_t_hu.
    DATA reads      TYPE i.
    DATA repacks    TYPE i.
    DATA locked     TYPE string_table.
    DATA unlocks    TYPE i.
    DATA lock_error TYPE abap_bool.
    " what repack was asked last
    DATA guid_stock TYPE zcerp_if_ewm_mob_rp_backend=>ty_guid.
    DATA quantity   TYPE zcerp_if_ewm_mob_rp_backend=>ty_quantity.

ENDCLASS.


CLASS ltd_backend IMPLEMENTATION.

  METHOD zcerp_if_ewm_mob_rp_backend~read_items.

    CLEAR: et_item, ev_is_error, et_message.
    reads = reads + 1.
    READ TABLE t_hu INTO DATA(ls_hu) WITH KEY hu = iv_hu.
    IF sy-subrc <> 0.
      ev_is_error = abap_true.
      INSERT |Handling unit { iv_hu } not found| INTO TABLE et_message.
      RETURN.
    ENDIF.
    et_item = ls_hu-t_item.

  ENDMETHOD.

  METHOD zcerp_if_ewm_mob_rp_backend~lock.

    CLEAR: ev_is_error, et_message.
    IF lock_error = abap_true.
      ev_is_error = abap_true.
      INSERT |Handling unit { iv_hu } is locked by another user| INTO TABLE et_message.
      RETURN.
    ENDIF.
    INSERT iv_hu INTO TABLE locked.

  ENDMETHOD.

  METHOD zcerp_if_ewm_mob_rp_backend~unlock.

    unlocks = unlocks + 1.
    DELETE locked WHERE table_line = iv_hu.

  ENDMETHOD.

  METHOD zcerp_if_ewm_mob_rp_backend~repack.

    FIELD-SYMBOLS <ls_source> TYPE ty_s_hu.
    FIELD-SYMBOLS <ls_dest>   TYPE ty_s_hu.

    CLEAR: ev_is_error, et_message.
    repacks    = repacks + 1.
    guid_stock = iv_guid_stock.
    quantity   = iv_quantity.

    ASSIGN t_hu[ hu = iv_source_hu ] TO <ls_source>.
    ASSIGN t_hu[ hu = iv_dest_hu ] TO <ls_dest>.
    READ TABLE <ls_source>-t_item ASSIGNING FIELD-SYMBOL(<ls_item>) WITH KEY guid_stock = iv_guid_stock.
    IF sy-subrc <> 0.
      ev_is_error = abap_true.
      RETURN.
    ENDIF.
    DATA(ls_moved) = <ls_item>.
    ls_moved-quantity = iv_quantity.
    <ls_item>-quantity = <ls_item>-quantity - iv_quantity.
    IF <ls_item>-quantity <= 0.
      DELETE <ls_source>-t_item WHERE guid_stock = iv_guid_stock.
    ENDIF.
    INSERT ls_moved INTO TABLE <ls_dest>-t_item.

  ENDMETHOD.

ENDCLASS.


CLASS ltcl_repack DEFINITION FINAL FOR TESTING
  DURATION SHORT
  RISK LEVEL HARMLESS.

  PRIVATE SECTION.

    CONSTANTS c_guid TYPE zcerp_if_ewm_mob_rp_backend=>ty_guid VALUE '0A0B0C0D0E0F00010203040506070809'.

    DATA mo_backend TYPE REF TO ltd_backend.
    DATA mo_cut     TYPE REF TO zcerp_cl_ewm_mob_repack.

    METHODS setup.

    " source 1000000001 with 10 ST of product 4711, destination 1000000002 empty
    METHODS context
      IMPORTING
        iv_quantity   TYPE string
      RETURNING
        VALUE(result) TYPE z2ui5_if_mob_types=>ty_s_context.

    METHODS product_step
      RETURNING
        VALUE(result) TYPE REF TO z2ui5_if_mob_step
      RAISING
        z2ui5_cx_mob_error.

    METHODS describes_itself FOR TESTING.
    METHODS quantity_proposed_from_hu FOR TESTING RAISING z2ui5_cx_mob_error.
    METHODS product_in_hu_taken FOR TESTING RAISING z2ui5_cx_mob_error.
    METHODS product_not_in_hu_refused FOR TESTING RAISING z2ui5_cx_mob_error.
    METHODS product_before_hu_refused FOR TESTING RAISING z2ui5_cx_mob_error.
    METHODS reads_once_per_roundtrip FOR TESTING RAISING z2ui5_cx_mob_error.
    METHODS repack_partial_quantity FOR TESTING RAISING z2ui5_cx_mob_error.
    METHODS repeated_post_no_second_repack FOR TESTING RAISING z2ui5_cx_mob_error.
    METHODS more_than_left_refused FOR TESTING RAISING z2ui5_cx_mob_error.
    METHODS same_hu_refused FOR TESTING RAISING z2ui5_cx_mob_error.
    METHODS lock_error_nothing_posted FOR TESTING RAISING z2ui5_cx_mob_error.

ENDCLASS.


CLASS ltcl_repack IMPLEMENTATION.

  METHOD setup.

    mo_backend = NEW #( ).
    mo_backend->t_hu = VALUE #( ( hu     = `1000000001`
                                  t_item = VALUE #( ( guid_stock = c_guid
                                                      product    = `000000000000004711`
                                                      quantity   = 10
                                                      unit       = `ST` ) ) )
                                ( hu = `1000000002` ) ).
    mo_cut = NEW #( io_backend = mo_backend ).

  ENDMETHOD.

  METHOD context.

    result = VALUE #( warehouse  = `0001`
                      process    = `REPACK`
                      attempt_id = `ATTEMPT1`
                      t_value    = VALUE #( ( object = z2ui5_if_mob_types=>c_object-source_hu
                                              value  = `1000000001` )
                                            ( object = z2ui5_if_mob_types=>c_object-product
                                              value  = `000000000000004711` )
                                            ( object = z2ui5_if_mob_types=>c_object-quantity
                                              value  = iv_quantity
                                              unit   = `ST` )
                                            ( object = z2ui5_if_mob_types=>c_object-dest_hu
                                              value  = `1000000002` ) ) ).

  ENDMETHOD.

  METHOD product_step.

    LOOP AT mo_cut->z2ui5_if_mob_process~get_steps( ) INTO result.
      IF result->describe( VALUE #( ) )-object = z2ui5_if_mob_types=>c_object-product.
        RETURN.
      ENDIF.
    ENDLOOP.
    cl_abap_unit_assert=>fail( `The process has no product step` ).

  ENDMETHOD.

  METHOD describes_itself.

    DATA(ls_info) = mo_cut->z2ui5_if_mob_process~describe( ).
    cl_abap_unit_assert=>assert_equals( act = ls_info-id
                                        exp = `REPACK` ).
    cl_abap_unit_assert=>assert_equals( act = ls_info-kind
                                        exp = z2ui5_if_mob_types=>c_process_kind-posting ).
    cl_abap_unit_assert=>assert_false( ls_info-needs_resource ).
    cl_abap_unit_assert=>assert_equals( act = lines( mo_cut->z2ui5_if_mob_process~get_steps( ) )
                                        exp = 4 ).

  ENDMETHOD.

  METHOD quantity_proposed_from_hu.

    DATA(ls_context) = context( `4` ).
    DELETE ls_context-t_value WHERE object = z2ui5_if_mob_types=>c_object-quantity.

    DATA(ls_proposal) = mo_cut->z2ui5_if_mob_proposal~get_proposal( iv_object  = z2ui5_if_mob_types=>c_object-quantity
                                                                       is_context = ls_context ).
    cl_abap_unit_assert=>assert_equals( act = ls_proposal-value
                                        exp = `10` ).
    cl_abap_unit_assert=>assert_equals( act = ls_proposal-unit
                                        exp = `ST` ).

  ENDMETHOD.

  METHOD product_in_hu_taken.

    " scanned without leading zeros: the number as the stock holds it is kept
    DATA(ls_result) = product_step( )->on_token( is_token   = VALUE #( kind  = z2ui5_if_mob_types=>c_kind-product
                                                                       value = `4711` )
                                                 is_object  = VALUE #( object = z2ui5_if_mob_types=>c_object-product
                                                                       verify = abap_true )
                                                 is_context = context( `` ) ).
    cl_abap_unit_assert=>assert_equals( act = ls_result-status
                                        exp = z2ui5_if_mob_types=>c_step_status-done ).
    cl_abap_unit_assert=>assert_equals( act = ls_result-value
                                        exp = `000000000000004711` ).

  ENDMETHOD.

  METHOD product_not_in_hu_refused.

    DATA(ls_result) = product_step( )->on_token( is_token   = VALUE #( kind  = z2ui5_if_mob_types=>c_kind-product
                                                                       value = `4712` )
                                                 is_object  = VALUE #( object = z2ui5_if_mob_types=>c_object-product
                                                                       verify = abap_true )
                                                 is_context = context( `` ) ).
    cl_abap_unit_assert=>assert_equals( act = ls_result-status
                                        exp = z2ui5_if_mob_types=>c_step_status-error ).
    cl_abap_unit_assert=>assert_equals( act = ls_result-message
                                        exp = `Product 4712 is not in handling unit 1000000001` ).

  ENDMETHOD.

  METHOD product_before_hu_refused.

    DATA(ls_result) = product_step( )->on_token( is_token   = VALUE #( kind  = z2ui5_if_mob_types=>c_kind-product
                                                                       value = `4711` )
                                                 is_object  = VALUE #( object = z2ui5_if_mob_types=>c_object-product
                                                                       verify = abap_true )
                                                 is_context = VALUE #( warehouse = `0001` ) ).
    cl_abap_unit_assert=>assert_equals( act = ls_result-status
                                        exp = z2ui5_if_mob_types=>c_step_status-error ).
    cl_abap_unit_assert=>assert_equals( act = mo_backend->reads
                                        exp = 0 ).

  ENDMETHOD.

  METHOD reads_once_per_roundtrip.

    DATA(ls_context) = context( `` ).
    DATA(lo_step) = product_step( ).
    DO 3 TIMES.
      lo_step->on_token( is_token   = VALUE #( kind  = z2ui5_if_mob_types=>c_kind-product
                                               value = `4711` )
                         is_object  = VALUE #( object = z2ui5_if_mob_types=>c_object-product
                                               verify = abap_true )
                         is_context = ls_context ).
      mo_cut->z2ui5_if_mob_proposal~get_proposal( iv_object  = z2ui5_if_mob_types=>c_object-quantity
                                                     is_context = ls_context ).
    ENDDO.

    cl_abap_unit_assert=>assert_equals( act = mo_backend->reads
                                        exp = 1 ).

  ENDMETHOD.

  METHOD repack_partial_quantity.

    DATA(ls_result) = mo_cut->z2ui5_if_mob_process~post( context( `4` ) ).

    cl_abap_unit_assert=>assert_false( ls_result-is_error ).
    cl_abap_unit_assert=>assert_equals( act = mo_backend->repacks
                                        exp = 1 ).
    cl_abap_unit_assert=>assert_equals( act = mo_backend->quantity
                                        exp = 4 ).
    cl_abap_unit_assert=>assert_equals( act = mo_backend->guid_stock
                                        exp = c_guid ).
    " both locks released again
    cl_abap_unit_assert=>assert_initial( mo_backend->locked ).
    cl_abap_unit_assert=>assert_equals( act = mo_backend->unlocks
                                        exp = 2 ).
    " the display shows both handling units as they are after the posting
    cl_abap_unit_assert=>assert_true( xsdbool( line_exists( ls_result-t_display[ group = `Source handling unit 1000000001`
                                                                                 value = `6`
                                                                                 unit  = `ST` ] ) ) ).
    cl_abap_unit_assert=>assert_true( xsdbool( line_exists( ls_result-t_display[ group = `Destination handling unit 1000000002`
                                                                                 value = `4`
                                                                                 unit  = `ST` ] ) ) ).

  ENDMETHOD.

  METHOD repeated_post_no_second_repack.

    mo_cut->z2ui5_if_mob_process~post( context( `10` ) ).
    " the answer got lost: the next roundtrip posts the same attempt again
    DATA(ls_result) = NEW zcerp_cl_ewm_mob_repack( io_backend = mo_backend )->z2ui5_if_mob_process~post( context( `10` ) ).

    cl_abap_unit_assert=>assert_equals( act = mo_backend->repacks
                                        exp = 1 ).
    cl_abap_unit_assert=>assert_true( ls_result-is_error ).
    cl_abap_unit_assert=>assert_char_cp( act = ls_result-t_message[ 1 ]
                                         exp = `*no longer in handling unit*Nothing posted*` ).
    cl_abap_unit_assert=>assert_initial( mo_backend->locked ).

  ENDMETHOD.

  METHOD more_than_left_refused.

    mo_cut->z2ui5_if_mob_process~post( context( `6` ) ).
    " 4 are left, the same 6 come again
    DATA(ls_result) = NEW zcerp_cl_ewm_mob_repack( io_backend = mo_backend )->z2ui5_if_mob_process~post( context( `6` ) ).

    cl_abap_unit_assert=>assert_equals( act = mo_backend->repacks
                                        exp = 1 ).
    cl_abap_unit_assert=>assert_true( ls_result-is_error ).
    cl_abap_unit_assert=>assert_char_cp( act = ls_result-t_message[ 1 ]
                                         exp = `Only 4 ST*6 were to be repacked*` ).

  ENDMETHOD.

  METHOD same_hu_refused.

    DATA(ls_context) = context( `4` ).
    ls_context-t_value[ object = z2ui5_if_mob_types=>c_object-dest_hu ]-value = `1000000001`.

    DATA(ls_result) = mo_cut->z2ui5_if_mob_process~post( ls_context ).

    cl_abap_unit_assert=>assert_true( ls_result-is_error ).
    cl_abap_unit_assert=>assert_equals( act = mo_backend->repacks
                                        exp = 0 ).

  ENDMETHOD.

  METHOD lock_error_nothing_posted.

    mo_backend->lock_error = abap_true.

    DATA(ls_result) = mo_cut->z2ui5_if_mob_process~post( context( `4` ) ).

    cl_abap_unit_assert=>assert_true( ls_result-is_error ).
    cl_abap_unit_assert=>assert_equals( act = mo_backend->repacks
                                        exp = 0 ).
    cl_abap_unit_assert=>assert_char_cp( act = ls_result-t_message[ 1 ]
                                         exp = `*locked by another user*` ).

  ENDMETHOD.

ENDCLASS.
