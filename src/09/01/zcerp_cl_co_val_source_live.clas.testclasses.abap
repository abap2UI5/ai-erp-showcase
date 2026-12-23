" The source of the goods issue valuation against the mock of business-api:
" the materials of plant 1000.

CLASS ltcl_source DEFINITION FINAL FOR TESTING RISK LEVEL HARMLESS DURATION SHORT.

  PRIVATE SECTION.

    DATA mo_cut TYPE REF TO zcerp_if_co_val_source.

    METHODS setup.

    METHODS standard_price FOR TESTING RAISING cx_static_check.
    METHODS moving_price   FOR TESTING RAISING cx_static_check.
    METHODS not_valuated   FOR TESTING RAISING cx_static_check.
    METHODS no_input       FOR TESTING RAISING cx_static_check.

ENDCLASS.


CLASS ltcl_source IMPLEMENTATION.

  METHOD setup.

    zabaputil_cl_bus_mock=>reset( ).
    mo_cut = NEW zcerp_cl_co_val_source_live( ).

  ENDMETHOD.

  METHOD standard_price.

    mo_cut->material_read( EXPORTING material  = `p-100`
                                     plant     = `1000`
                           IMPORTING text      = DATA(lv_text)
                                     valuation = DATA(ls_valuation)
                                     stock     = DATA(lt_stock)
                                     messages  = DATA(lt_message) ).

    cl_abap_unit_assert=>assert_initial( lt_message ).
    cl_abap_unit_assert=>assert_not_initial( lv_text ).
    cl_abap_unit_assert=>assert_true( ls_valuation-is_valuated ).
    cl_abap_unit_assert=>assert_equals( exp = zcerp_if_co_val_source=>c_price_control-standard
                                        act = ls_valuation-price_control ).
    cl_abap_unit_assert=>assert_equals( exp = '185.00'
                                        act = ls_valuation-standard_price ).
    " two storage locations of the plant's own stock, the sales order stock left out
    cl_abap_unit_assert=>assert_equals( exp = 2
                                        act = lines( lt_stock ) ).
    cl_abap_unit_assert=>assert_equals( exp = 120
                                        act = lt_stock[ location = `0001` ]-unrestricted ).

  ENDMETHOD.

  METHOD moving_price.

    mo_cut->material_read( EXPORTING material  = `C-200`
                                     plant     = `1000`
                           IMPORTING valuation = DATA(ls_valuation)
                                     stock     = DATA(lt_stock) ).

    cl_abap_unit_assert=>assert_equals( exp = zcerp_if_co_val_source=>c_price_control-moving
                                        act = ls_valuation-price_control ).
    cl_abap_unit_assert=>assert_equals( exp = '8.40'
                                        act = ls_valuation-moving_price ).
    " the batches of a storage location added up
    cl_abap_unit_assert=>assert_equals( exp = '292.5'
                                        act = lt_stock[ location = `0001` ]-unrestricted ).

  ENDMETHOD.

  METHOD not_valuated.

    " in stock, but the plant does not valuate it - no error
    mo_cut->material_read( EXPORTING material  = `M-700`
                                     plant     = `1000`
                           IMPORTING valuation = DATA(ls_valuation)
                                     stock     = DATA(lt_stock)
                                     messages  = DATA(lt_message) ).

    cl_abap_unit_assert=>assert_initial( lt_message ).
    cl_abap_unit_assert=>assert_false( ls_valuation-is_valuated ).
    cl_abap_unit_assert=>assert_equals( exp = 1
                                        act = lines( lt_stock ) ).

  ENDMETHOD.

  METHOD no_input.

    mo_cut->material_read( EXPORTING material = ``
                                     plant    = `1000`
                           IMPORTING messages = DATA(lt_message) ).

    cl_abap_unit_assert=>assert_not_initial( lt_message ).

  ENDMETHOD.

ENDCLASS.
