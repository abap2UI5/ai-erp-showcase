" The backend of "Repack" against the mock of business-api: the same class,
" the same calls as on a system - only the factory of business-api returns
" its mock, so the sample warehouse W100 is read and changed and nothing
" reaches a system.

CLASS ltcl_mock DEFINITION FINAL FOR TESTING
  DURATION SHORT
  RISK LEVEL HARMLESS.

  PRIVATE SECTION.

    CONSTANTS c_warehouse TYPE string VALUE `W100`.

    DATA mo_backend TYPE REF TO zcerp_if_ewm_mob_rp_backend.

    METHODS setup.

    "! the stock item of a product in a handling unit - initial: none
    METHODS item_of
      IMPORTING
        iv_hu         TYPE string
        iv_product    TYPE string
      RETURNING
        VALUE(result) TYPE zcerp_if_ewm_mob_rp_backend=>ty_s_item.

    METHODS items_of_a_hu FOR TESTING.
    METHODS unknown_hu_is_an_error FOR TESTING.
    METHODS repack_moves_a_quantity FOR TESTING.
    METHODS repack_moves_a_batch FOR TESTING.
    METHODS repack_refuses_too_much FOR TESTING.
    METHODS locked_hu_is_refused FOR TESTING.

ENDCLASS.


CLASS ltcl_mock IMPLEMENTATION.

  METHOD setup.

    zabaputil_cl_bus_mock=>reset( ).
    mo_backend = NEW zcerp_cl_ewm_mob_rp_backend( ).

  ENDMETHOD.

  METHOD item_of.

    mo_backend->read_items( EXPORTING iv_warehouse = c_warehouse
                                      iv_hu        = iv_hu
                                      iv_fresh     = abap_true
                            IMPORTING et_item      = DATA(lt_item) ).
    LOOP AT lt_item INTO DATA(ls_item) WHERE product = iv_product.
      result = ls_item.
      EXIT.
    ENDLOOP.

  ENDMETHOD.

  METHOD items_of_a_hu.

    mo_backend->read_items( EXPORTING iv_warehouse = c_warehouse
                                      iv_hu        = `800002`
                            IMPORTING et_item      = DATA(lt_item)
                                      ev_is_error  = DATA(lv_is_error) ).

    cl_abap_unit_assert=>assert_false( lv_is_error ).
    cl_abap_unit_assert=>assert_equals( exp = 2
                                        act = lines( lt_item ) ).
    DATA(ls_item) = lt_item[ product = `P-200` ].
    cl_abap_unit_assert=>assert_equals( exp = 120
                                        act = ls_item-quantity ).
    cl_abap_unit_assert=>assert_equals( exp = `PC`
                                        act = ls_item-unit ).
    cl_abap_unit_assert=>assert_not_initial( ls_item-guid_stock ).

    " an empty handling unit exists and holds nothing
    mo_backend->read_items( EXPORTING iv_warehouse = c_warehouse
                                      iv_hu        = `800003`
                            IMPORTING et_item      = lt_item
                                      ev_is_error  = lv_is_error ).
    cl_abap_unit_assert=>assert_false( lv_is_error ).
    cl_abap_unit_assert=>assert_initial( lt_item ).

  ENDMETHOD.

  METHOD unknown_hu_is_an_error.

    mo_backend->read_items( EXPORTING iv_warehouse = c_warehouse
                                      iv_hu        = `900000`
                            IMPORTING et_item      = DATA(lt_item)
                                      ev_is_error  = DATA(lv_is_error)
                                      et_message   = DATA(lt_message) ).
    cl_abap_unit_assert=>assert_true( lv_is_error ).
    cl_abap_unit_assert=>assert_initial( lt_item ).
    cl_abap_unit_assert=>assert_not_initial( lt_message ).

  ENDMETHOD.

  METHOD repack_moves_a_quantity.

    DATA(ls_item) = item_of( iv_hu      = `800002`
                             iv_product = `P-200` ).

    mo_backend->repack( EXPORTING iv_warehouse  = c_warehouse
                                  iv_source_hu  = `800002`
                                  iv_dest_hu    = `800003`
                                  iv_guid_stock = ls_item-guid_stock
                                  iv_quantity   = 20
                                  iv_unit       = ls_item-unit
                        IMPORTING ev_is_error   = DATA(lv_is_error)
                                  et_message    = DATA(lt_message) ).

    cl_abap_unit_assert=>assert_false( act = lv_is_error
                                       msg = concat_lines_of( table = lt_message
                                                              sep   = ` ` ) ).
    cl_abap_unit_assert=>assert_equals( exp = 100
                                        act = item_of( iv_hu      = `800002`
                                                       iv_product = `P-200` )-quantity ).
    cl_abap_unit_assert=>assert_equals( exp = 20
                                        act = item_of( iv_hu      = `800003`
                                                       iv_product = `P-200` )-quantity ).
    " the other product of the source stays where it is
    cl_abap_unit_assert=>assert_equals( exp = 10
                                        act = item_of( iv_hu      = `800002`
                                                       iv_product = `P-100` )-quantity ).

  ENDMETHOD.

  METHOD repack_moves_a_batch.

    " all of it: the source is empty afterwards, the batch goes along
    DATA(ls_item) = item_of( iv_hu      = `800004`
                             iv_product = `P-300` ).
    cl_abap_unit_assert=>assert_equals( exp = `B2601`
                                        act = ls_item-batch ).

    mo_backend->repack( EXPORTING iv_warehouse  = c_warehouse
                                  iv_source_hu  = `800004`
                                  iv_dest_hu    = `800006`
                                  iv_guid_stock = ls_item-guid_stock
                                  iv_quantity   = ls_item-quantity
                                  iv_unit       = ls_item-unit
                        IMPORTING ev_is_error   = DATA(lv_is_error) ).

    cl_abap_unit_assert=>assert_false( lv_is_error ).
    cl_abap_unit_assert=>assert_initial( item_of( iv_hu      = `800004`
                                                  iv_product = `P-300` ) ).
    ls_item = item_of( iv_hu      = `800006`
                       iv_product = `P-300` ).
    cl_abap_unit_assert=>assert_equals( exp = 24
                                        act = ls_item-quantity ).
    cl_abap_unit_assert=>assert_equals( exp = `B2601`
                                        act = ls_item-batch ).

  ENDMETHOD.

  METHOD repack_refuses_too_much.

    DATA(ls_item) = item_of( iv_hu      = `800002`
                             iv_product = `P-100` ).

    mo_backend->repack( EXPORTING iv_warehouse  = c_warehouse
                                  iv_source_hu  = `800002`
                                  iv_dest_hu    = `800003`
                                  iv_guid_stock = ls_item-guid_stock
                                  iv_quantity   = 11
                                  iv_unit       = ls_item-unit
                        IMPORTING ev_is_error   = DATA(lv_is_error)
                                  et_message    = DATA(lt_message) ).
    cl_abap_unit_assert=>assert_true( lv_is_error ).
    cl_abap_unit_assert=>assert_not_initial( lt_message ).

    " into itself
    mo_backend->repack( EXPORTING iv_warehouse  = c_warehouse
                                  iv_source_hu  = `800002`
                                  iv_dest_hu    = `800002`
                                  iv_guid_stock = ls_item-guid_stock
                                  iv_quantity   = 1
                                  iv_unit       = ls_item-unit
                        IMPORTING ev_is_error   = lv_is_error ).
    cl_abap_unit_assert=>assert_true( lv_is_error ).

    " into a handling unit the warehouse does not have
    mo_backend->repack( EXPORTING iv_warehouse  = c_warehouse
                                  iv_source_hu  = `800002`
                                  iv_dest_hu    = `900000`
                                  iv_guid_stock = ls_item-guid_stock
                                  iv_quantity   = 1
                                  iv_unit       = ls_item-unit
                        IMPORTING ev_is_error   = lv_is_error ).
    cl_abap_unit_assert=>assert_true( lv_is_error ).

    cl_abap_unit_assert=>assert_equals( exp = 10
                                        act = item_of( iv_hu      = `800002`
                                                       iv_product = `P-100` )-quantity ).

  ENDMETHOD.

  METHOD locked_hu_is_refused.

    " free: locked, and released again
    mo_backend->lock( EXPORTING iv_warehouse = c_warehouse
                                iv_hu        = `800002`
                      IMPORTING ev_is_error  = DATA(lv_is_error) ).
    cl_abap_unit_assert=>assert_false( lv_is_error ).
    mo_backend->unlock( iv_warehouse = c_warehouse
                        iv_hu        = `800002` ).

    " the handling unit in quality inspection is locked by the inspector
    mo_backend->lock( EXPORTING iv_warehouse = c_warehouse
                                iv_hu        = `112345678000000118`
                      IMPORTING ev_is_error  = lv_is_error
                                et_message   = DATA(lt_message) ).
    cl_abap_unit_assert=>assert_true( lv_is_error ).
    cl_abap_unit_assert=>assert_char_cp( exp = `*USER99*`
                                         act = concat_lines_of( table = lt_message
                                                                sep   = ` ` ) ).

  ENDMETHOD.

ENDCLASS.
