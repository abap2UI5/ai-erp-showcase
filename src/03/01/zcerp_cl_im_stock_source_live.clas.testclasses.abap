" The live source of the stock overview under ABAP Unit, against the mock of
" business-api: the same calls as on a system, answered by the stock of plant
" 1000 of the sample data, whose storage locations 0001 and 0002 are managed
" in the sample warehouse W100.

CLASS ltcl_mock DEFINITION FINAL FOR TESTING RISK LEVEL HARMLESS DURATION SHORT.

  PRIVATE SECTION.

    DATA mo_source TYPE REF TO zcerp_if_im_stock_source.

    METHODS setup.
    METHODS read
      IMPORTING
        filter        TYPE zcerp_if_im_stock_source=>ty_s_filter
      RETURNING
        VALUE(result) TYPE zcerp_if_im_stock_source=>ty_t_stock.

    "! a range of one value, or of a pattern with *
    METHODS eq
      IMPORTING
        val           TYPE string
      RETURNING
        VALUE(result) TYPE zabaputil_cl_util_util_context=>ty_t_range.

    METHODS needs_material_or_plant FOR TESTING RAISING cx_static_check.
    METHODS all_with_stock      FOR TESTING RAISING cx_static_check.
    METHODS without_special     FOR TESTING RAISING cx_static_check.
    METHODS zero_rows           FOR TESTING RAISING cx_static_check.
    METHODS by_material_pattern FOR TESTING RAISING cx_static_check.
    METHODS by_location         FOR TESTING RAISING cx_static_check.
    METHODS by_batch            FOR TESTING RAISING cx_static_check.
    METHODS texts_and_owners    FOR TESTING RAISING cx_static_check.
    METHODS ewm_of_a_row        FOR TESTING RAISING cx_static_check.
    METHODS ewm_by_batch        FOR TESTING RAISING cx_static_check.
    METHODS ewm_nothing_there   FOR TESTING RAISING cx_static_check.
    METHODS posting_is_read     FOR TESTING RAISING cx_static_check.

ENDCLASS.


CLASS ltcl_mock IMPLEMENTATION.

  METHOD setup.

    zabaputil_cl_bus_mock=>reset( ).
    mo_source = NEW zcerp_cl_im_stock_source_live( ).

  ENDMETHOD.

  METHOD read.

    mo_source->stock_read( EXPORTING filter = filter
                           IMPORTING stock  = result ).

  ENDMETHOD.

  METHOD eq.

    result = VALUE #( ( sign   = `I`
                        option = COND #( WHEN val CA `*` THEN `CP` ELSE `EQ` )
                        low    = val ) ).

  ENDMETHOD.

  METHOD needs_material_or_plant.

    " without either the whole stock would be read
    mo_source->stock_read( EXPORTING filter   = VALUE #( special = abap_true )
                           IMPORTING stock    = DATA(lt_stock)
                                     messages = DATA(lt_message) ).
    cl_abap_unit_assert=>assert_initial( lt_stock ).
    cl_abap_unit_assert=>assert_equals( exp = `Enter a material or a plant.`
                                        act = lt_message[ 1 ] ).

  ENDMETHOD.

  METHOD all_with_stock.

    " fifteen rows in plant 1000, one of them without any quantity
    cl_abap_unit_assert=>assert_equals( exp = 14
                                        act = lines( read( VALUE #( plant   = eq( `1000` )
                                                                    special = abap_true ) ) ) ).

  ENDMETHOD.

  METHOD without_special.

    DATA(lt_stock) = read( VALUE #( plant = eq( `1000` ) ) ).
    cl_abap_unit_assert=>assert_equals( exp = 9
                                        act = lines( lt_stock ) ).
    LOOP AT lt_stock INTO DATA(ls_stock).
      cl_abap_unit_assert=>assert_initial( ls_stock-special ).
    ENDLOOP.

  ENDMETHOD.

  METHOD zero_rows.

    cl_abap_unit_assert=>assert_equals( exp = 15
                                        act = lines( read( VALUE #( plant   = eq( `1000` )
                                                                    special = abap_true
                                                                    zero    = abap_true ) ) ) ).

  ENDMETHOD.

  METHOD by_material_pattern.

    " P-100 in three storage locations of two plants, and P-109 without stock
    cl_abap_unit_assert=>assert_equals( exp = 3
                                        act = lines( read( VALUE #( material = eq( `P-1*` ) ) ) ) ).
    cl_abap_unit_assert=>assert_equals( exp = 4
                                        act = lines( read( VALUE #( material = eq( `P-1*` )
                                                                    zero     = abap_true ) ) ) ).
    cl_abap_unit_assert=>assert_initial( read( VALUE #( material = eq( `X*` ) ) ) ).

  ENDMETHOD.

  METHOD by_location.

    " stock at the vendor and at the customer is in no storage location: four
    " rows of own stock and the consignment stock
    DATA(lt_stock) = read( VALUE #( plant    = eq( `1000` )
                                    location = eq( `0002` )
                                    special  = abap_true ) ).
    cl_abap_unit_assert=>assert_equals( exp = 5
                                        act = lines( lt_stock ) ).

  ENDMETHOD.

  METHOD by_batch.

    " a batch alone is not enough: with the plant, both storage locations
    DATA(lt_stock) = read( VALUE #( plant = eq( `1000` )
                                    batch = eq( `B2024001` ) ) ).
    cl_abap_unit_assert=>assert_equals( exp = 2
                                        act = lines( lt_stock ) ).
    cl_abap_unit_assert=>assert_equals( exp = `C-200`
                                        act = lt_stock[ 1 ]-material ).
    cl_abap_unit_assert=>assert_equals( exp = CONV zcerp_if_im_stock_source=>ty_quantity( '212.5' )
                                        act = lt_stock[ 1 ]-unrestricted ).

  ENDMETHOD.

  METHOD texts_and_owners.

    DATA(lt_stock) = read( VALUE #( plant   = eq( `1000` )
                                    special = abap_true ) ).

    " the texts of the materials, the special stocks without leading zeros
    LOOP AT lt_stock INTO DATA(ls_stock).
      CASE ls_stock-special.
        WHEN ``.
          IF ls_stock-material = `M-700`.
            cl_abap_unit_assert=>assert_equals( exp = `Measuring device, digital`
                                                act = ls_stock-description ).
          ENDIF.
        WHEN `E`.
          cl_abap_unit_assert=>assert_equals( exp = `Pump, cast iron`
                                              act = ls_stock-description ).
          cl_abap_unit_assert=>assert_equals( exp = `4711`
                                              act = ls_stock-sales_order ).
          cl_abap_unit_assert=>assert_equals( exp = `10`
                                              act = ls_stock-sales_item ).
        WHEN `K`.
          cl_abap_unit_assert=>assert_equals( exp = `100200`
                                              act = ls_stock-vendor ).
        WHEN `O`.
          cl_abap_unit_assert=>assert_equals( exp = `100315`
                                              act = ls_stock-vendor ).
          cl_abap_unit_assert=>assert_initial( ls_stock-location ).
        WHEN `Q`.
          cl_abap_unit_assert=>assert_equals( exp = `12345`
                                              act = ls_stock-wbs_element ).
        WHEN `W`.
          cl_abap_unit_assert=>assert_equals( exp = `300010`
                                              act = ls_stock-customer ).
      ENDCASE.
    ENDLOOP.
    DATA(lv_special) = REDUCE i( INIT n = 0
                                 FOR s IN lt_stock WHERE ( special IS NOT INITIAL )
                                 NEXT n = n + 1 ).
    cl_abap_unit_assert=>assert_equals( exp = 5
                                        act = lv_special ).

  ENDMETHOD.

  METHOD ewm_of_a_row.

    " the storage location 0002 of plant 1000 is managed in EWM, plant 2000 is not
    DATA(lt_stock) = read( VALUE #( material = eq( `P-100` ) ) ).
    LOOP AT lt_stock INTO DATA(ls_stock).
      IF ls_stock-plant = `1000`.
        cl_abap_unit_assert=>assert_equals( exp = `W100`
                                            act = ls_stock-warehouse ).
      ELSE.
        cl_abap_unit_assert=>assert_initial( ls_stock-warehouse ).
      ENDIF.
    ENDLOOP.

    mo_source->ewm_read( EXPORTING warehouse = `W100`
                                   material  = `P-100`
                         IMPORTING quants    = DATA(lt_quant)
                                   messages  = DATA(lt_message) ).
    cl_abap_unit_assert=>assert_initial( lt_message ).
    " the quants of the warehouse: in the rack, picking, goods receipt, goods issue and blocked
    cl_abap_unit_assert=>assert_equals( exp = 13
                                        act = lines( lt_quant ) ).
    DATA(lv_sum) = REDUCE zcerp_if_im_stock_source=>ty_quantity( INIT s = 0
                                                                FOR q IN lt_quant
                                                                NEXT s = s + q-quantity ).
    cl_abap_unit_assert=>assert_equals( exp = 166
                                        act = lv_sum ).
    DATA(ls_blocked) = VALUE #( lt_quant[ bin = `BLOCK-01` ] OPTIONAL ).
    cl_abap_unit_assert=>assert_equals( exp = `B6`
                                        act = ls_blocked-stock_type ).
    cl_abap_unit_assert=>assert_equals( exp = 5
                                        act = ls_blocked-quantity ).
    " sorted by storage type
    cl_abap_unit_assert=>assert_equals( exp = `0010`
                                        act = lt_quant[ 1 ]-storage_type ).

  ENDMETHOD.

  METHOD ewm_by_batch.

    mo_source->ewm_read( EXPORTING warehouse = `W100`
                                   material  = `C-200`
                                   batch     = `B2024002`
                         IMPORTING quants    = DATA(lt_quant) ).
    cl_abap_unit_assert=>assert_equals( exp = 2
                                        act = lines( lt_quant ) ).
    LOOP AT lt_quant INTO DATA(ls_quant).
      cl_abap_unit_assert=>assert_equals( exp = `B2024002`
                                          act = ls_quant-batch ).
    ENDLOOP.

  ENDMETHOD.

  METHOD ewm_nothing_there.

    " a material the warehouse does not know, and no warehouse at all
    mo_source->ewm_read( EXPORTING warehouse = `W100`
                                   material  = `M-700`
                         IMPORTING quants    = DATA(lt_quant) ).
    cl_abap_unit_assert=>assert_initial( lt_quant ).
    mo_source->ewm_read( EXPORTING warehouse = ``
                                   material  = `P-100`
                         IMPORTING quants    = lt_quant
                                   messages  = DATA(lt_message) ).
    cl_abap_unit_assert=>assert_initial( lt_quant ).
    cl_abap_unit_assert=>assert_initial( lt_message ).

  ENDMETHOD.

  METHOD posting_is_read.

    " a posting from unrestricted to blocked stock shows in the next read
    zabaputil_cl_bus_factory=>mm_gmvt( )->transfer_stock_type( iv_bwart = `344`
                                                               iv_matnr = `V-500`
                                                               iv_werks = `1000`
                                                               iv_lgort = `0001`
                                                               iv_menge = 10
                                                               iv_meins = `PC` ).
    DATA(lt_stock) = read( VALUE #( material = eq( `V-500` )
                                    location = eq( `0001` ) ) ).
    cl_abap_unit_assert=>assert_equals( exp = 300
                                        act = lt_stock[ 1 ]-unrestricted ).
    cl_abap_unit_assert=>assert_equals( exp = 22
                                        act = lt_stock[ 1 ]-blocked ).

  ENDMETHOD.

ENDCLASS.
