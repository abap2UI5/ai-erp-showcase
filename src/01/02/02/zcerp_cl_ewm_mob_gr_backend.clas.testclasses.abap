" The backend of "Goods receipt" against the mock of business-api: the same
" class, the same calls as on a system - only the factory of business-api
" returns its mock, so the sample warehouse W100 is read and changed and
" nothing reaches a system.

CLASS ltcl_mock DEFINITION FINAL FOR TESTING
  DURATION SHORT
  RISK LEVEL HARMLESS.

  PRIVATE SECTION.

    CONSTANTS c_warehouse TYPE string VALUE `W100`.
    CONSTANTS c_delivery  TYPE string VALUE `180000103`.

    DATA mo_backend TYPE REF TO zcerp_if_ewm_mob_gr_backend.

    METHODS setup.

    METHODS item
      IMPORTING
        iv_item       TYPE string
      RETURNING
        VALUE(result) TYPE zcerp_if_ewm_mob_gr_backend=>ty_s_item.

    METHODS reads_the_delivery FOR TESTING.
    METHODS unknown_delivery_is_initial FOR TESTING.
    METHODS receives_and_puts_away FOR TESTING.
    METHODS more_than_notified_refused FOR TESTING.

ENDCLASS.


CLASS ltcl_mock IMPLEMENTATION.

  METHOD setup.

    zabaputil_cl_bus_mock=>reset( ).
    mo_backend = NEW zcerp_cl_ewm_mob_gr_backend( ).

  ENDMETHOD.

  METHOD item.

    DATA lt_item TYPE zcerp_if_ewm_mob_gr_backend=>ty_t_item.

    mo_backend->read_delivery( EXPORTING iv_warehouse = c_warehouse
                                         iv_delivery  = c_delivery
                               IMPORTING et_item      = lt_item ).
    READ TABLE lt_item INTO result WITH KEY item = iv_item.
    IF sy-subrc <> 0.
      CLEAR result.
    ENDIF.

  ENDMETHOD.

  METHOD reads_the_delivery.

    mo_backend->read_delivery( EXPORTING iv_warehouse = c_warehouse
                                         iv_delivery  = c_delivery
                               IMPORTING es_delivery  = DATA(ls_delivery)
                                         et_item      = DATA(lt_item)
                                         ev_is_error  = DATA(lv_is_error) ).

    cl_abap_unit_assert=>assert_false( lv_is_error ).
    cl_abap_unit_assert=>assert_equals( exp = c_delivery
                                        act = ls_delivery-delivery ).
    cl_abap_unit_assert=>assert_equals( exp = `GR-02`
                                        act = ls_delivery-stage_bin ).
    cl_abap_unit_assert=>assert_not_initial( ls_delivery-supplier ).
    cl_abap_unit_assert=>assert_equals( exp = 3
                                        act = lines( lt_item ) ).
    cl_abap_unit_assert=>assert_equals( exp = VALUE zcerp_if_ewm_mob_gr_backend=>ty_s_item( item     = `10`
                                                                                            product  = `P-200`
                                                                                            quantity = 200
                                                                                            unit     = `PC` )
                                        act = lt_item[ 1 ] ).
    cl_abap_unit_assert=>assert_equals( exp = `B2024003`
                                        act = lt_item[ 3 ]-batch ).

  ENDMETHOD.

  METHOD unknown_delivery_is_initial.

    mo_backend->read_delivery( EXPORTING iv_warehouse = c_warehouse
                                         iv_delivery  = `999999`
                               IMPORTING es_delivery  = DATA(ls_delivery)
                                         ev_is_error  = DATA(lv_is_error) ).

    cl_abap_unit_assert=>assert_false( lv_is_error ).
    cl_abap_unit_assert=>assert_initial( ls_delivery ).

    mo_backend->read_hu( EXPORTING iv_warehouse = c_warehouse
                                   iv_hu        = `900001`
                         IMPORTING ev_exists    = DATA(lv_exists)
                                   ev_is_error  = lv_is_error ).
    cl_abap_unit_assert=>assert_false( lv_is_error ).
    cl_abap_unit_assert=>assert_false( lv_exists ).

  ENDMETHOD.

  METHOD receives_and_puts_away.

    mo_backend->create_hu( EXPORTING iv_warehouse          = c_warehouse
                                     iv_hu                 = `900001`
                                     iv_packaging_material = `PK-PALLET`
                                     iv_bin                = `GR-02`
                           IMPORTING ev_is_error           = DATA(lv_is_error) ).
    cl_abap_unit_assert=>assert_false( lv_is_error ).
    mo_backend->read_hu( EXPORTING iv_warehouse = c_warehouse
                                   iv_hu        = `900001`
                         IMPORTING ev_exists    = DATA(lv_exists)
                                   ev_bin       = DATA(lv_bin) ).
    cl_abap_unit_assert=>assert_true( lv_exists ).
    cl_abap_unit_assert=>assert_equals( exp = `GR-02`
                                        act = lv_bin ).

    mo_backend->receive( EXPORTING iv_warehouse = c_warehouse
                                   iv_delivery  = c_delivery
                                   is_receipt   = VALUE #( item     = `10`
                                                           quantity = 150
                                                           unit     = `PC`
                                                           hu       = `900001` )
                         IMPORTING ev_is_error  = lv_is_error
                                   et_message   = DATA(lt_message) ).
    cl_abap_unit_assert=>assert_false( act = lv_is_error
                                       msg = concat_lines_of( table = lt_message
                                                              sep   = ` ` ) ).
    cl_abap_unit_assert=>assert_equals( exp = 150
                                        act = item( `10` )-received ).

    mo_backend->put_away( EXPORTING iv_warehouse    = c_warehouse
                                    iv_hu           = `900001`
                                    iv_process_type = `1010`
                                    iv_bin          = `01-09-01`
                          IMPORTING ev_task         = DATA(lv_task)
                                    ev_is_error     = lv_is_error
                                    et_message      = lt_message ).
    cl_abap_unit_assert=>assert_false( act = lv_is_error
                                       msg = concat_lines_of( table = lt_message
                                                              sep   = ` ` ) ).
    cl_abap_unit_assert=>assert_not_initial( lv_task ).
    mo_backend->read_hu( EXPORTING iv_warehouse = c_warehouse
                                   iv_hu        = `900001`
                         IMPORTING ev_bin       = lv_bin ).
    cl_abap_unit_assert=>assert_equals( exp = `01-09-01`
                                        act = lv_bin ).

  ENDMETHOD.

  METHOD more_than_notified_refused.

    mo_backend->create_hu( iv_warehouse          = c_warehouse
                           iv_hu                 = `900002`
                           iv_packaging_material = `PK-PALLET`
                           iv_bin                = `GR-02` ).

    mo_backend->receive( EXPORTING iv_warehouse = c_warehouse
                                   iv_delivery  = c_delivery
                                   is_receipt   = VALUE #( item     = `10`
                                                           quantity = 201
                                                           unit     = `PC`
                                                           hu       = `900002` )
                         IMPORTING ev_is_error  = DATA(lv_is_error)
                                   et_message   = DATA(lt_message) ).

    cl_abap_unit_assert=>assert_true( lv_is_error ).
    cl_abap_unit_assert=>assert_not_initial( lt_message ).
    cl_abap_unit_assert=>assert_initial( item( `10` )-received ).

  ENDMETHOD.

ENDCLASS.
