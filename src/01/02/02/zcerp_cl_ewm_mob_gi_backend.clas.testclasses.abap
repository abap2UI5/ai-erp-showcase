" The backend of "Goods issue" against the mock of business-api: the same
" class, the same calls as on a system - only the factory of business-api
" returns its mock, so the sample warehouse W100 is read and changed and
" nothing reaches a system.

CLASS ltcl_mock DEFINITION FINAL FOR TESTING
  DURATION SHORT
  RISK LEVEL HARMLESS.

  PRIVATE SECTION.

    CONSTANTS c_warehouse TYPE string VALUE `W100`.

    DATA mo_backend TYPE REF TO zcerp_if_ewm_mob_gi_backend.

    METHODS setup.

    METHODS items
      IMPORTING
        iv_bin        TYPE string
        iv_product    TYPE string
      RETURNING
        VALUE(result) TYPE zcerp_if_ewm_mob_gi_backend=>ty_t_item.

    " the one stock item of a product on a bin - initial when there is none
    METHODS item
      IMPORTING
        iv_bin        TYPE string
        iv_product    TYPE string
      RETURNING
        VALUE(result) TYPE zcerp_if_ewm_mob_gi_backend=>ty_s_item.

    METHODS stock_of_a_product_on_a_bin FOR TESTING.
    METHODS unknown_product_is_an_error FOR TESTING.
    METHODS issues_to_a_cost_center FOR TESTING.
    METHODS scraps FOR TESTING.
    METHODS account_category_needs_object FOR TESTING.
    METHODS more_than_there_is_refused FOR TESTING.
    METHODS components_of_an_order FOR TESTING.
    METHODS consumes_for_an_order FOR TESTING.

ENDCLASS.


CLASS ltcl_mock IMPLEMENTATION.

  METHOD setup.

    zabaputil_cl_bus_mock=>reset( ).
    mo_backend = NEW zcerp_cl_ewm_mob_gi_backend( ).

  ENDMETHOD.

  METHOD items.

    mo_backend->read_items( EXPORTING iv_warehouse = c_warehouse
                                      iv_bin       = iv_bin
                                      iv_product   = iv_product
                            IMPORTING et_item      = result ).

  ENDMETHOD.

  METHOD item.

    DATA(lt_item) = items( iv_bin     = iv_bin
                           iv_product = iv_product ).
    READ TABLE lt_item INTO result INDEX 1.
    IF sy-subrc <> 0.
      CLEAR result.
    ENDIF.

  ENDMETHOD.

  METHOD stock_of_a_product_on_a_bin.

    DATA(lt_item) = items( iv_bin     = `01-01-04`
                           iv_product = `P-200` ).

    cl_abap_unit_assert=>assert_equals( exp = 1
                                        act = lines( lt_item ) ).
    cl_abap_unit_assert=>assert_equals( exp = `P-200`
                                        act = lt_item[ 1 ]-product ).
    cl_abap_unit_assert=>assert_equals( exp = 60
                                        act = lt_item[ 1 ]-quantity ).
    cl_abap_unit_assert=>assert_initial( lt_item[ 1 ]-hu ).
    cl_abap_unit_assert=>assert_not_initial( lt_item[ 1 ]-unit ).

    " in a handling unit on the bin, beside another product
    lt_item = items( iv_bin     = `01-01-02`
                     iv_product = `p-100` ).
    cl_abap_unit_assert=>assert_equals( exp = 1
                                        act = lines( lt_item ) ).
    cl_abap_unit_assert=>assert_equals( exp = `800002`
                                        act = lt_item[ 1 ]-hu ).

    " not on that bin
    cl_abap_unit_assert=>assert_initial( items( iv_bin     = `01-01-04`
                                                iv_product = `P-300` ) ).

  ENDMETHOD.

  METHOD unknown_product_is_an_error.

    mo_backend->read_items( EXPORTING iv_warehouse = c_warehouse
                                      iv_bin       = `01-01-04`
                                      iv_product   = `NOTHING`
                            IMPORTING et_item      = DATA(lt_item)
                                      ev_is_error  = DATA(lv_is_error)
                                      et_message   = DATA(lt_message) ).

    cl_abap_unit_assert=>assert_true( lv_is_error ).
    cl_abap_unit_assert=>assert_initial( lt_item ).
    cl_abap_unit_assert=>assert_not_initial( lt_message ).

  ENDMETHOD.

  METHOD issues_to_a_cost_center.

    DATA(ls_item) = item( iv_bin     = `01-01-04`
                           iv_product = `P-200` ).

    mo_backend->issue( EXPORTING iv_warehouse = c_warehouse
                                 iv_product   = `P-200`
                                 is_issue     = VALUE #( guid_stock       = ls_item-guid_stock
                                                         quantity         = 5
                                                         unit             = ls_item-unit
                                                         account_category = `CC`
                                                         account          = `4711` )
                       IMPORTING ev_document  = DATA(lv_document)
                                 ev_is_error  = DATA(lv_is_error) ).

    cl_abap_unit_assert=>assert_false( lv_is_error ).
    cl_abap_unit_assert=>assert_not_initial( lv_document ).
    cl_abap_unit_assert=>assert_equals( exp = 55
                                        act = item( iv_bin     = `01-01-04`
                                                     iv_product = `P-200` )-quantity ).

  ENDMETHOD.

  METHOD scraps.

    DATA(ls_item) = item( iv_bin     = `A-01-01`
                           iv_product = `P-100` ).

    mo_backend->issue( EXPORTING iv_warehouse = c_warehouse
                                 iv_product   = `P-100`
                                 is_issue     = VALUE #( guid_stock = ls_item-guid_stock
                                                         quantity   = ls_item-quantity
                                                         unit       = ls_item-unit
                                                         account    = `4711` )
                       IMPORTING ev_document  = DATA(lv_document)
                                 ev_is_error  = DATA(lv_is_error) ).

    cl_abap_unit_assert=>assert_false( lv_is_error ).
    cl_abap_unit_assert=>assert_not_initial( lv_document ).
    " all of it: the bin holds no P-100 any more
    cl_abap_unit_assert=>assert_initial( items( iv_bin     = `A-01-01`
                                                iv_product = `P-100` ) ).

  ENDMETHOD.

  METHOD account_category_needs_object.

    DATA(ls_item) = item( iv_bin     = `01-01-04`
                           iv_product = `P-200` ).

    mo_backend->issue( EXPORTING iv_warehouse = c_warehouse
                                 iv_product   = `P-200`
                                 is_issue     = VALUE #( guid_stock       = ls_item-guid_stock
                                                         quantity         = 5
                                                         unit             = ls_item-unit
                                                         account_category = `CC` )
                       IMPORTING ev_document  = DATA(lv_document)
                                 ev_is_error  = DATA(lv_is_error)
                                 et_message   = DATA(lt_message) ).

    cl_abap_unit_assert=>assert_true( lv_is_error ).
    cl_abap_unit_assert=>assert_initial( lv_document ).
    cl_abap_unit_assert=>assert_not_initial( lt_message ).
    cl_abap_unit_assert=>assert_equals( exp = 60
                                        act = item( iv_bin     = `01-01-04`
                                                     iv_product = `P-200` )-quantity ).

  ENDMETHOD.

  METHOD more_than_there_is_refused.

    DATA(ls_item) = item( iv_bin     = `01-01-04`
                           iv_product = `P-200` ).

    mo_backend->issue( EXPORTING iv_warehouse = c_warehouse
                                 iv_product   = `P-200`
                                 is_issue     = VALUE #( guid_stock       = ls_item-guid_stock
                                                         quantity         = 61
                                                         unit             = ls_item-unit
                                                         account_category = `CC`
                                                         account          = `4711` )
                       IMPORTING ev_is_error  = DATA(lv_is_error) ).

    cl_abap_unit_assert=>assert_true( lv_is_error ).
    cl_abap_unit_assert=>assert_equals( exp = 60
                                        act = item( iv_bin     = `01-01-04`
                                                     iv_product = `P-200` )-quantity ).

  ENDMETHOD.

  METHOD components_of_an_order.

    mo_backend->read_components( EXPORTING iv_warehouse = c_warehouse
                                           iv_order     = `1000103`
                                 IMPORTING et_component = DATA(lt_component)
                                           ev_is_error  = DATA(lv_is_error) ).

    cl_abap_unit_assert=>assert_false( lv_is_error ).
    cl_abap_unit_assert=>assert_equals( exp = 1
                                        act = lines( lt_component ) ).
    cl_abap_unit_assert=>assert_equals( exp = VALUE zcerp_if_ewm_mob_gi_backend=>ty_s_component( request = `5000000103`
                                                                                                 item    = `10`
                                                                                                 order   = `1000103`
                                                                                                 product = `C-200`
                                                                                                 batch   = `B2024006`
                                                                                                 bin     = `PSA-02`
                                                                                                 staged  = 8
                                                                                                 open    = 8
                                                                                                 unit    = `KG` )
                                        act = lt_component[ 1 ] ).

    " an order of nothing in the warehouse
    mo_backend->read_components( EXPORTING iv_warehouse = c_warehouse
                                           iv_order     = `4711`
                                 IMPORTING et_component = lt_component ).
    cl_abap_unit_assert=>assert_initial( lt_component ).

  ENDMETHOD.

  METHOD consumes_for_an_order.

    mo_backend->read_components( EXPORTING iv_warehouse = c_warehouse
                                           iv_order     = `1000103`
                                 IMPORTING et_component = DATA(lt_component) ).

    mo_backend->consume( EXPORTING iv_warehouse = c_warehouse
                                   is_component = lt_component[ 1 ]
                                   iv_quantity  = 3
                         IMPORTING ev_is_error  = DATA(lv_is_error)
                                   et_message   = DATA(lt_message) ).
    cl_abap_unit_assert=>assert_false( act = lv_is_error
                                       msg = concat_lines_of( table = lt_message
                                                              sep   = ` ` ) ).

    mo_backend->read_components( EXPORTING iv_warehouse = c_warehouse
                                           iv_order     = `1000103`
                                 IMPORTING et_component = lt_component ).
    cl_abap_unit_assert=>assert_equals( exp = 5
                                        act = lt_component[ 1 ]-staged ).
    cl_abap_unit_assert=>assert_equals( exp = 5
                                        act = lt_component[ 1 ]-open ).

    " more than staged
    mo_backend->consume( EXPORTING iv_warehouse = c_warehouse
                                   is_component = lt_component[ 1 ]
                                   iv_quantity  = 6
                         IMPORTING ev_is_error  = lv_is_error
                                   et_message   = lt_message ).
    cl_abap_unit_assert=>assert_true( lv_is_error ).
    cl_abap_unit_assert=>assert_not_initial( lt_message ).

  ENDMETHOD.

ENDCLASS.
