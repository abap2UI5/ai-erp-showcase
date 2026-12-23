" The live source of the stock search under ABAP Unit: the whole class
" against the mock of business-api - the same calls as on a system, answered by the stock of the
" sample warehouse W100 (ltcl_mock).

CLASS ltcl_mock DEFINITION FINAL FOR TESTING RISK LEVEL HARMLESS DURATION SHORT.

  PRIVATE SECTION.

    "! The GTIN of a bucket of sealant, as a GS1 label carries it
    CONSTANTS c_gtin TYPE string VALUE `04012345000016`.

    DATA mo_source TYPE REF TO zcerp_if_ewm_stk_source.

    METHODS setup.

    METHODS by_product         FOR TESTING RAISING cx_static_check.
    METHODS by_product_batch   FOR TESTING RAISING cx_static_check.
    METHODS unknown_product    FOR TESTING RAISING cx_static_check.
    METHODS by_batch           FOR TESTING RAISING cx_static_check.
    METHODS by_hu              FOR TESTING RAISING cx_static_check.
    METHODS unknown_hu         FOR TESTING RAISING cx_static_check.
    METHODS by_bin             FOR TESTING RAISING cx_static_check.
    METHODS by_bin_with_hu     FOR TESTING RAISING cx_static_check.
    METHODS unknown_warehouse  FOR TESTING RAISING cx_static_check.
    METHODS lookup_identifies  FOR TESTING RAISING cx_static_check.
    METHODS lookup_gtin        FOR TESTING RAISING cx_static_check.
    METHODS same_quant         FOR TESTING RAISING cx_static_check.
    METHODS quant_gone         FOR TESTING RAISING cx_static_check.
    METHODS serials_of_quant   FOR TESTING RAISING cx_static_check.
    METHODS issue_with_serials FOR TESTING RAISING cx_static_check.
    METHODS issue_too_much     FOR TESTING RAISING cx_static_check.

ENDCLASS.


CLASS ltcl_mock IMPLEMENTATION.

  METHOD setup.

    zabaputil_cl_bus_mock=>reset( ).
    mo_source = NEW zcerp_cl_ewm_stk_source_live( ).

  ENDMETHOD.

  METHOD by_product.

    mo_source->product_read( EXPORTING warehouse = `W100`
                                       product   = `p-100`
                             IMPORTING quants    = DATA(lt_quant)
                                       messages  = DATA(lt_message) ).

    cl_abap_unit_assert=>assert_initial( lt_message ).
    cl_abap_unit_assert=>assert_equals( exp = 13
                                        act = lines( lt_quant ) ).

    " a quant in a handling unit: where, what, whose and how much
    DATA(ls_quant) = lt_quant[ handling_unit = `112345678000000017` ].
    cl_abap_unit_assert=>assert_equals( exp = `0010`
                                        act = ls_quant-storage_type ).
    cl_abap_unit_assert=>assert_equals( exp = `01-02-03`
                                        act = ls_quant-bin ).
    cl_abap_unit_assert=>assert_equals( exp = `P-100`
                                        act = ls_quant-product ).
    cl_abap_unit_assert=>assert_equals( exp = `Pump, cast iron`
                                        act = ls_quant-description ).
    cl_abap_unit_assert=>assert_equals( exp = `F2`
                                        act = ls_quant-stock_type ).
    cl_abap_unit_assert=>assert_equals( exp = `1000`
                                        act = ls_quant-owner ).
    cl_abap_unit_assert=>assert_true( xsdbool( ls_quant-quantity = 20 ) ).
    cl_abap_unit_assert=>assert_equals( exp = `PC`
                                        act = ls_quant-unit ).

    " the blocked stock is among them, loose on its bin
    ls_quant = lt_quant[ bin = `BLOCK-01` ].
    cl_abap_unit_assert=>assert_equals( exp = `B6`
                                        act = ls_quant-stock_type ).
    cl_abap_unit_assert=>assert_initial( ls_quant-handling_unit ).

  ENDMETHOD.

  METHOD by_product_batch.

    mo_source->product_read( EXPORTING warehouse = `W100`
                                       product   = `C-200`
                                       batch     = `B2024001`
                             IMPORTING quants    = DATA(lt_quant) ).

    cl_abap_unit_assert=>assert_equals( exp = 5
                                        act = lines( lt_quant ) ).
    LOOP AT lt_quant INTO DATA(ls_quant).
      cl_abap_unit_assert=>assert_equals( exp = `B2024001`
                                          act = ls_quant-batch ).
      cl_abap_unit_assert=>assert_equals( exp = CONV d( `20270630` )
                                          act = ls_quant-best_before ).
    ENDLOOP.

  ENDMETHOD.

  METHOD unknown_product.

    mo_source->product_read( EXPORTING warehouse = `W100`
                                       product   = `NOTHING`
                             IMPORTING quants    = DATA(lt_quant)
                                       messages  = DATA(lt_message) ).

    cl_abap_unit_assert=>assert_initial( lt_quant ).
    cl_abap_unit_assert=>assert_not_initial( lt_message ).

  ENDMETHOD.

  METHOD by_batch.

    mo_source->batch_read( EXPORTING warehouse = `W100`
                                     batch     = `b2024002`
                           IMPORTING quants    = DATA(lt_quant) ).

    " in quality inspection in the batch storage, and packed for a delivery
    cl_abap_unit_assert=>assert_equals( exp = 2
                                        act = lines( lt_quant ) ).
    DATA(ls_quant) = lt_quant[ bin = `05-01-03` ].
    cl_abap_unit_assert=>assert_equals( exp = `Q4`
                                        act = ls_quant-stock_type ).
    cl_abap_unit_assert=>assert_equals( exp = CONV d( `20270915` )
                                        act = ls_quant-best_before ).
    cl_abap_unit_assert=>assert_true( xsdbool( ls_quant-quantity = '40.25' ) ).
    cl_abap_unit_assert=>assert_equals( exp = `KG`
                                        act = ls_quant-unit ).

  ENDMETHOD.

  METHOD by_hu.

    " a mixed handling unit: two products
    mo_source->hu_read( EXPORTING warehouse     = `W100`
                                  handling_unit = `112345678000000024`
                        IMPORTING quants        = DATA(lt_quant)
                                  messages      = DATA(lt_message) ).

    cl_abap_unit_assert=>assert_initial( lt_message ).
    cl_abap_unit_assert=>assert_equals( exp = 2
                                        act = lines( lt_quant ) ).
    " each on the bin of the handling unit, with number and text of its product
    DATA(ls_quant) = lt_quant[ product = `V-500` ].
    cl_abap_unit_assert=>assert_equals( exp = `01-04-01`
                                        act = ls_quant-bin ).
    cl_abap_unit_assert=>assert_equals( exp = `112345678000000024`
                                        act = ls_quant-handling_unit ).
    cl_abap_unit_assert=>assert_equals( exp = `Valve, DN 50`
                                        act = ls_quant-description ).
    cl_abap_unit_assert=>assert_true( xsdbool( ls_quant-quantity = 24 ) ).

  ENDMETHOD.

  METHOD unknown_hu.

    mo_source->hu_read( EXPORTING warehouse     = `W100`
                                  handling_unit = `999`
                        IMPORTING quants        = DATA(lt_quant)
                                  messages      = DATA(lt_message) ).

    cl_abap_unit_assert=>assert_initial( lt_quant ).
    cl_abap_unit_assert=>assert_not_initial( lt_message ).

  ENDMETHOD.

  METHOD by_bin.

    mo_source->bin_read( EXPORTING warehouse = `W100`
                                   bin       = `pick-07`
                         IMPORTING quants    = DATA(lt_quant)
                                   messages  = DATA(lt_message) ).

    cl_abap_unit_assert=>assert_initial( lt_message ).
    cl_abap_unit_assert=>assert_equals( exp = 2
                                        act = lines( lt_quant ) ).
    " loose stock, sorted by product
    cl_abap_unit_assert=>assert_equals( exp = `P-100`
                                        act = lt_quant[ 1 ]-product ).
    cl_abap_unit_assert=>assert_equals( exp = `V-500`
                                        act = lt_quant[ 2 ]-product ).
    cl_abap_unit_assert=>assert_equals( exp = `0020`
                                        act = lt_quant[ 2 ]-storage_type ).
    cl_abap_unit_assert=>assert_initial( lt_quant[ 2 ]-handling_unit ).
    cl_abap_unit_assert=>assert_true( xsdbool( lt_quant[ 2 ]-quantity = 36 ) ).

  ENDMETHOD.

  METHOD by_bin_with_hu.

    " a quant in a handling unit on the bin names it
    mo_source->bin_read( EXPORTING warehouse = `W100`
                                   bin       = `05-01-03`
                         IMPORTING quants    = DATA(lt_quant) ).

    cl_abap_unit_assert=>assert_equals( exp = 1
                                        act = lines( lt_quant ) ).
    cl_abap_unit_assert=>assert_equals( exp = `112345678000000118`
                                        act = lt_quant[ 1 ]-handling_unit ).
    cl_abap_unit_assert=>assert_equals( exp = `C-200`
                                        act = lt_quant[ 1 ]-product ).
    cl_abap_unit_assert=>assert_equals( exp = `Q4`
                                        act = lt_quant[ 1 ]-stock_type ).
    cl_abap_unit_assert=>assert_equals( exp = CONV d( `20270915` )
                                        act = lt_quant[ 1 ]-best_before ).

  ENDMETHOD.

  METHOD unknown_warehouse.

    " a warehouse number nobody knows holds nothing - that is no error
    mo_source->bin_read( EXPORTING warehouse = `W999`
                                   bin       = `PICK-07`
                         IMPORTING quants    = DATA(lt_quant)
                                   messages  = DATA(lt_message) ).

    cl_abap_unit_assert=>assert_initial( lt_quant ).
    cl_abap_unit_assert=>assert_initial( lt_message ).

    " but a handling unit is not found there
    mo_source->hu_read( EXPORTING warehouse     = `W999`
                                  handling_unit = `112345678000000024`
                        IMPORTING quants        = lt_quant
                                  messages      = lt_message ).
    cl_abap_unit_assert=>assert_initial( lt_quant ).
    cl_abap_unit_assert=>assert_not_initial( lt_message ).

  ENDMETHOD.

  METHOD lookup_identifies.

    DATA(lt_hit) = mo_source->lookup( )->identify(
        iv_warehouse = `W100`
        it_value     = VALUE #( ( `PICK-07` ) ( `112345678000000017` ) ( `P-100` ) ( `NOTHING` ) )
        it_kind      = VALUE #( ( z2ui5_if_mob_types=>c_kind-bin )
                                ( z2ui5_if_mob_types=>c_kind-hu )
                                ( z2ui5_if_mob_types=>c_kind-product ) ) ).

    cl_abap_unit_assert=>assert_equals( exp = 3
                                        act = lines( lt_hit ) ).
    cl_abap_unit_assert=>assert_equals( exp = z2ui5_if_mob_types=>c_kind-bin
                                        act = lt_hit[ value = `PICK-07` ]-kind ).
    cl_abap_unit_assert=>assert_equals( exp = z2ui5_if_mob_types=>c_kind-hu
                                        act = lt_hit[ value = `112345678000000017` ]-kind ).
    cl_abap_unit_assert=>assert_equals( exp = z2ui5_if_mob_types=>c_kind-product
                                        act = lt_hit[ value = `P-100` ]-kind ).

  ENDMETHOD.

  METHOD lookup_gtin.

    DATA(lo_lookup) = mo_source->lookup( ).
    cl_abap_unit_assert=>assert_equals( exp = `C-200`
                                        act = lo_lookup->resolve_gtin( c_gtin ) ).
    cl_abap_unit_assert=>assert_equals( exp = `KG`
                                        act = lo_lookup->resolve_gtin_unit( c_gtin ) ).
    cl_abap_unit_assert=>assert_initial( lo_lookup->resolve_gtin( `00000000000000` ) ).

  ENDMETHOD.

  METHOD same_quant.

    DATA(ls_quant) = VALUE zcerp_if_ewm_stk_source=>ty_s_quant( bin           = `01-01-01`
                                                                 handling_unit = ` 800001`
                                                                 product       = `p-100`
                                                                 stock_type    = `F2` ).
    DATA(ls_other) = ls_quant.
    ls_other-product = `P-100`.

    cl_abap_unit_assert=>assert_true( zcerp_cl_ewm_stk_source_live=>is_same_quant( a = ls_quant
                                                                                    b = ls_other ) ).
    ls_other-batch = `B1`.
    cl_abap_unit_assert=>assert_false( zcerp_cl_ewm_stk_source_live=>is_same_quant( a = ls_quant
                                                                                     b = ls_other ) ).

  ENDMETHOD.

  METHOD quant_gone.

    " a quant the warehouse does not hold: nothing goes out
    mo_source->issue_post( EXPORTING warehouse = `W100`
                                     quant     = VALUE #( bin        = `NOWHERE`
                                                          product    = `P-100`
                                                          stock_type = `F2` )
                                     issue     = VALUE #( target   = zcerp_if_ewm_stk_source=>c_target-consumption
                                                          quantity = 1 )
                           IMPORTING messages  = DATA(lt_message)
                                     is_error  = DATA(lv_error) ).

    cl_abap_unit_assert=>assert_true( lv_error ).
    cl_abap_unit_assert=>assert_not_initial( lt_message ).

  ENDMETHOD.

  METHOD serials_of_quant.

    mo_source->product_read( EXPORTING warehouse = `W100`
                                       product   = `P-100`
                             IMPORTING quants    = DATA(lt_quant) ).
    mo_source->serials_read( EXPORTING warehouse = `W100`
                                       quant     = lt_quant[ bin = `01-02-03` ]
                             IMPORTING serials   = DATA(lt_serial)
                                       messages  = DATA(lt_message) ).

    cl_abap_unit_assert=>assert_initial( lt_message ).
    cl_abap_unit_assert=>assert_equals( exp = 20
                                        act = lines( lt_serial ) ).
    cl_abap_unit_assert=>assert_equals( exp = `PU00001`
                                        act = lt_serial[ 1 ] ).

    " stock without serial numbers
    mo_source->serials_read( EXPORTING warehouse = `W100`
                                       quant     = lt_quant[ bin = `01-01-01` ]
                             IMPORTING serials   = lt_serial
                                       messages  = lt_message ).
    cl_abap_unit_assert=>assert_initial( lt_message ).
    cl_abap_unit_assert=>assert_initial( lt_serial ).

  ENDMETHOD.

  METHOD issue_with_serials.

    mo_source->product_read( EXPORTING warehouse = `W100`
                                       product   = `P-100`
                             IMPORTING quants    = DATA(lt_quant) ).
    DATA(ls_quant) = lt_quant[ bin = `01-02-03` ].

    " without the serial numbers nothing goes out
    mo_source->issue_post( EXPORTING warehouse = `W100`
                                     quant     = ls_quant
                                     issue     = VALUE #( target   = zcerp_if_ewm_stk_source=>c_target-cost_center
                                                          object   = `4711`
                                                          quantity = 2 )
                           IMPORTING is_error  = DATA(lv_error) ).
    cl_abap_unit_assert=>assert_true( lv_error ).

    mo_source->issue_post( EXPORTING warehouse = `W100`
                                     quant     = ls_quant
                                     issue     = VALUE #( target   = zcerp_if_ewm_stk_source=>c_target-cost_center
                                                          object   = `4711`
                                                          quantity = 2
                                                          serials  = VALUE #( ( `PU00001` ) ( `PU00002` ) ) )
                           IMPORTING document  = DATA(lv_document)
                                     is_error  = lv_error ).
    cl_abap_unit_assert=>assert_false( lv_error ).
    cl_abap_unit_assert=>assert_not_initial( lv_document ).

    " the next read: two less, and their serial numbers are gone
    mo_source->product_read( EXPORTING warehouse = `W100`
                                       product   = `P-100`
                             IMPORTING quants    = lt_quant ).
    cl_abap_unit_assert=>assert_equals( exp = 18
                                        act = lt_quant[ bin = `01-02-03` ]-quantity ).
    mo_source->serials_read( EXPORTING warehouse = `W100`
                                       quant     = lt_quant[ bin = `01-02-03` ]
                             IMPORTING serials   = DATA(lt_serial) ).
    cl_abap_unit_assert=>assert_equals( exp = 18
                                        act = lines( lt_serial ) ).
    cl_abap_unit_assert=>assert_false( xsdbool( line_exists( lt_serial[ table_line = `PU00001` ] ) ) ).

  ENDMETHOD.

  METHOD issue_too_much.

    mo_source->product_read( EXPORTING warehouse = `W100`
                                       product   = `P-200`
                             IMPORTING quants    = DATA(lt_quant) ).
    DATA(ls_quant) = lt_quant[ bin = `01-01-04` ].

    mo_source->issue_post( EXPORTING warehouse = `W100`
                                     quant     = ls_quant
                                     issue     = VALUE #( target   = zcerp_if_ewm_stk_source=>c_target-location
                                                          object   = `0002`
                                                          quantity = ls_quant-quantity + 1 )
                           IMPORTING messages  = DATA(lt_message)
                                     is_error  = DATA(lv_error) ).
    cl_abap_unit_assert=>assert_true( lv_error ).
    cl_abap_unit_assert=>assert_not_initial( lt_message ).

    " all of it goes to another storage location
    mo_source->issue_post( EXPORTING warehouse = `W100`
                                     quant     = ls_quant
                                     issue     = VALUE #( target   = zcerp_if_ewm_stk_source=>c_target-location
                                                          object   = `0002`
                                                          quantity = ls_quant-quantity )
                           IMPORTING is_error  = lv_error ).
    cl_abap_unit_assert=>assert_false( lv_error ).
    mo_source->product_read( EXPORTING warehouse = `W100`
                                       product   = `P-200`
                             IMPORTING quants    = lt_quant ).
    cl_abap_unit_assert=>assert_false( xsdbool( line_exists( lt_quant[ bin = `01-01-04` ] ) ) ).

  ENDMETHOD.

ENDCLASS.
