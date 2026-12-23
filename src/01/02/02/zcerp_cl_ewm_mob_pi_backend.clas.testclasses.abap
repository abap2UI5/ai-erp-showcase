" The backend of the physical inventory count against the mock of
" business-api: the same class, the same calls as on a system - only the
" factory of business-api returns its mock, so nothing is read or posted.

CLASS ltcl_mock DEFINITION FINAL FOR TESTING
  DURATION SHORT
  RISK LEVEL HARMLESS.

  PRIVATE SECTION.

    DATA mo_backend TYPE REF TO zcerp_if_ewm_mob_pi_backend.

    METHODS setup.
    METHODS read_items FOR TESTING RAISING z2ui5_cx_mob_error.
    METHODS read_items_no_document FOR TESTING RAISING z2ui5_cx_mob_error.
    METHODS count_product FOR TESTING RAISING z2ui5_cx_mob_error.
    METHODS count_base_unit FOR TESTING RAISING z2ui5_cx_mob_error.
    METHODS count_twice FOR TESTING RAISING z2ui5_cx_mob_error.
    METHODS count_hu_complete FOR TESTING RAISING z2ui5_cx_mob_error.
    METHODS counted_is_not_counted_again FOR TESTING RAISING z2ui5_cx_mob_error.
    METHODS another_product_is_refused FOR TESTING RAISING z2ui5_cx_mob_error.
    METHODS no_quantity_is_not_counted FOR TESTING RAISING z2ui5_cx_mob_error.

ENDCLASS.


CLASS ltcl_mock IMPLEMENTATION.

  METHOD setup.

    zabaputil_cl_bus_mock=>reset( ).
    mo_backend = NEW zcerp_cl_ewm_mob_pi_backend( ).

  ENDMETHOD.

  METHOD read_items.

    DATA(lt_item) = mo_backend->read_items( iv_warehouse = `W100`
                                            iv_bin       = `A-01-01` ).

    cl_abap_unit_assert=>assert_equals( exp = 1
                                        act = lines( lt_item ) ).
    cl_abap_unit_assert=>assert_equals( exp = `P-100`
                                        act = lt_item[ 1 ]-product ).
    cl_abap_unit_assert=>assert_equals( exp = zcerp_if_ewm_mob_pi_backend=>c_status-active
                                        act = lt_item[ 1 ]-status ).

  ENDMETHOD.

  METHOD read_items_no_document.

    cl_abap_unit_assert=>assert_initial( mo_backend->read_items( iv_warehouse = `W100`
                                                                 iv_bin       = `Z-99-99` ) ).

  ENDMETHOD.

  METHOD count_product.

    DATA(lt_item) = mo_backend->read_items( iv_warehouse = `W100`
                                            iv_bin       = `A-01-01` ).

    DATA(ls_result) = mo_backend->enter_count( iv_warehouse = `W100`
                                               is_item      = lt_item[ 1 ]
                                               is_count     = VALUE #( product  = `P-100`
                                                                       quantity = `12`
                                                                       unit     = `PC` ) ).
    cl_abap_unit_assert=>assert_false( ls_result-is_error ).

    " the next read of the bin shows the item counted
    lt_item = mo_backend->read_items( iv_warehouse = `W100`
                                      iv_bin       = `A-01-01` ).
    cl_abap_unit_assert=>assert_equals( exp = zcerp_if_ewm_mob_pi_backend=>c_status-counted
                                        act = lt_item[ 1 ]-status ).

  ENDMETHOD.

  METHOD count_base_unit.

    " no unit given: the base unit of the product is read
    DATA(lt_item) = mo_backend->read_items( iv_warehouse = `W100`
                                            iv_bin       = `A-01-02` ).

    DATA(ls_result) = mo_backend->enter_count( iv_warehouse = `W100`
                                               is_item      = lt_item[ 1 ]
                                               is_count     = VALUE #( product  = `C-200`
                                                                       quantity = `7.5` ) ).
    cl_abap_unit_assert=>assert_false( ls_result-is_error ).

  ENDMETHOD.

  METHOD count_twice.

    DATA(lt_item) = mo_backend->read_items( iv_warehouse = `W100`
                                            iv_bin       = `A-01-01` ).
    DATA(ls_count) = VALUE zcerp_if_ewm_mob_pi_backend=>ty_s_count( product  = `P-100`
                                                                    quantity = `3`
                                                                    unit     = `PC` ).

    mo_backend->enter_count( iv_warehouse = `W100`
                             is_item      = lt_item[ 1 ]
                             is_count     = ls_count ).
    DATA(ls_result) = mo_backend->enter_count( iv_warehouse = `W100`
                                               is_item      = lt_item[ 1 ]
                                               is_count     = ls_count ).

    cl_abap_unit_assert=>assert_true( ls_result-is_error ).
    cl_abap_unit_assert=>assert_not_initial( ls_result-t_message ).

  ENDMETHOD.

  METHOD count_hu_complete.

    " a handling unit found complete on the bin the books have it on
    DATA(lt_item) = mo_backend->read_items( iv_warehouse = `W100`
                                            iv_bin       = `02-01-02` ).
    cl_abap_unit_assert=>assert_equals( exp = 1
                                        act = lines( lt_item ) ).
    cl_abap_unit_assert=>assert_char_cp( exp = `*800004`
                                         act = lt_item[ 1 ]-hu ).
    cl_abap_unit_assert=>assert_initial( lt_item[ 1 ]-product ).

    DATA(ls_result) = mo_backend->enter_count( iv_warehouse = `W100`
                                               is_item      = lt_item[ 1 ]
                                               is_count     = VALUE #( hu = `800004` ) ).
    cl_abap_unit_assert=>assert_false( ls_result-is_error ).
    cl_abap_unit_assert=>assert_not_initial( ls_result-t_message ).

    lt_item = mo_backend->read_items( iv_warehouse = `W100`
                                      iv_bin       = `02-01-02` ).
    cl_abap_unit_assert=>assert_equals( exp = zcerp_if_ewm_mob_pi_backend=>c_status-counted
                                        act = lt_item[ 1 ]-status ).

    " another handling unit than the one of the item is not counted for it
    lt_item = mo_backend->read_items( iv_warehouse = `W100`
                                      iv_bin       = `A-01-03` ).
    ls_result = mo_backend->enter_count( iv_warehouse = `W100`
                                         is_item      = lt_item[ 1 ]
                                         is_count     = VALUE #( hu = `800001` ) ).
    cl_abap_unit_assert=>assert_true( ls_result-is_error ).

  ENDMETHOD.

  METHOD counted_is_not_counted_again.

    " the item of bin 01-01-04 is counted in the sample data
    DATA(lt_item) = mo_backend->read_items( iv_warehouse = `W100`
                                            iv_bin       = `01-01-04` ).
    cl_abap_unit_assert=>assert_equals( exp = zcerp_if_ewm_mob_pi_backend=>c_status-counted
                                        act = lt_item[ 1 ]-status ).

    DATA(ls_count) = VALUE zcerp_if_ewm_mob_pi_backend=>ty_s_count( product  = `P-200`
                                                                    quantity = `60`
                                                                    unit     = `PC` ).
    cl_abap_unit_assert=>assert_true( mo_backend->enter_count( iv_warehouse = `W100`
                                                               is_item      = lt_item[ 1 ]
                                                               is_count     = ls_count )-is_error ).

    " an item the document does not have
    DATA(ls_item) = lt_item[ 1 ].
    ls_item-item_no = `9`.
    cl_abap_unit_assert=>assert_true( mo_backend->enter_count( iv_warehouse = `W100`
                                                               is_item      = ls_item
                                                               is_count     = ls_count )-is_error ).

  ENDMETHOD.

  METHOD another_product_is_refused.

    " the books have P-300 on the bin
    DATA(lt_item) = mo_backend->read_items( iv_warehouse = `W100`
                                            iv_bin       = `02-01-01` ).
    cl_abap_unit_assert=>assert_equals( exp = `P-300`
                                        act = lt_item[ 1 ]-product ).

    cl_abap_unit_assert=>assert_true( mo_backend->enter_count( iv_warehouse = `W100`
                                                               is_item      = lt_item[ 1 ]
                                                               is_count     = VALUE #( product  = `P-100`
                                                                                       quantity = `1`
                                                                                       unit     = `PC` ) )-is_error ).
    " a product nobody knows has no base unit to count in
    TRY.
        mo_backend->enter_count( iv_warehouse = `W100`
                                 is_item      = lt_item[ 1 ]
                                 is_count     = VALUE #( product  = `P-999`
                                                         quantity = `1` ) ).
        cl_abap_unit_assert=>fail( `An unknown product must raise` ).
      CATCH z2ui5_cx_mob_error INTO DATA(lx_error).
        cl_abap_unit_assert=>assert_not_initial( lx_error->get_text( ) ).
    ENDTRY.

    " the item is still open, and a count less than the books is taken
    DATA(ls_result) = mo_backend->enter_count( iv_warehouse = `W100`
                                               is_item      = lt_item[ 1 ]
                                               is_count     = VALUE #( product  = `P-300`
                                                                       quantity = `17` ) ).
    cl_abap_unit_assert=>assert_false( ls_result-is_error ).

  ENDMETHOD.

  METHOD no_quantity_is_not_counted.

    DATA(lt_item) = mo_backend->read_items( iv_warehouse = `W100`
                                            iv_bin       = `A-01-01` ).

    TRY.
        mo_backend->enter_count( iv_warehouse = `W100`
                                 is_item      = lt_item[ 1 ]
                                 is_count     = VALUE #( product  = `P-100`
                                                         quantity = `many`
                                                         unit     = `PC` ) ).
        cl_abap_unit_assert=>fail( `What is no number must raise` ).
      CATCH z2ui5_cx_mob_error INTO DATA(lx_error).
        cl_abap_unit_assert=>assert_not_initial( lx_error->get_text( ) ).
    ENDTRY.

    lt_item = mo_backend->read_items( iv_warehouse = `W100`
                                      iv_bin       = `A-01-01` ).
    cl_abap_unit_assert=>assert_equals( exp = zcerp_if_ewm_mob_pi_backend=>c_status-active
                                        act = lt_item[ 1 ]-status ).

  ENDMETHOD.

ENDCLASS.
