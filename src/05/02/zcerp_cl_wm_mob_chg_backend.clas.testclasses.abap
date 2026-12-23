" The backend of "Posting change" against the mock of business-api: the same
" class, the same calls as on a system - only the factory of business-api
" returns its mock, so the sample warehouse 100 answers.

CLASS ltcl_mock DEFINITION FINAL FOR TESTING
  DURATION SHORT
  RISK LEVEL HARMLESS.

  PRIVATE SECTION.

    CONSTANTS c_warehouse TYPE string VALUE `100`.

    DATA mo_backend TYPE REF TO zcerp_if_wm_mob_chg_backend.

    METHODS setup.

    METHODS quants_of_a_bin FOR TESTING.
    METHODS quality_to_unrestricted FOR TESTING.

ENDCLASS.


CLASS ltcl_mock IMPLEMENTATION.

  METHOD setup.

    zabaputil_cl_bus_mock=>reset( ).
    mo_backend = NEW zcerp_cl_wm_mob_chg_backend( ).

  ENDMETHOD.

  METHOD quants_of_a_bin.

    mo_backend->read_quants( EXPORTING iv_warehouse = c_warehouse
                                       iv_bin       = `02-01-03`
                                       iv_material  = `v-500`
                             IMPORTING et_quant     = DATA(lt_quant)
                                       ev_is_error  = DATA(lv_is_error) ).

    cl_abap_unit_assert=>assert_false( lv_is_error ).
    " unrestricted and blocked
    cl_abap_unit_assert=>assert_equals( exp = 2
                                        act = lines( lt_quant ) ).
    cl_abap_unit_assert=>assert_true( xsdbool( line_exists( lt_quant[ category = `S` ] ) ) ).

  ENDMETHOD.

  METHOD quality_to_unrestricted.

    mo_backend->read_quants( EXPORTING iv_warehouse = c_warehouse
                                       iv_bin       = `02-01-02`
                                       iv_material  = `P-100`
                             IMPORTING et_quant     = DATA(lt_quant) ).
    cl_abap_unit_assert=>assert_equals( exp = 1
                                        act = lines( lt_quant ) ).
    DATA(ls_quant) = lt_quant[ 1 ].
    cl_abap_unit_assert=>assert_equals( exp = `Q`
                                        act = ls_quant-category ).

    mo_backend->transfer( EXPORTING iv_warehouse      = c_warehouse
                                    is_transfer       = VALUE #( s_quant       = ls_quant
                                                                 movement_type = `321`
                                                                 quantity      = 4 )
                          IMPORTING ev_document       = DATA(lv_document)
                                    ev_transfer_order = DATA(lv_order)
                                    ev_is_error       = DATA(lv_is_error) ).
    cl_abap_unit_assert=>assert_false( lv_is_error ).
    cl_abap_unit_assert=>assert_not_initial( lv_document ).
    cl_abap_unit_assert=>assert_not_initial( lv_order ).

    " the bin keeps 6 in quality inspection and has 4 unrestricted
    mo_backend->read_quants( EXPORTING iv_warehouse = c_warehouse
                                       iv_bin       = `02-01-02`
                                       iv_material  = `P-100`
                             IMPORTING et_quant     = lt_quant ).
    cl_abap_unit_assert=>assert_equals( exp = 2
                                        act = lines( lt_quant ) ).
    LOOP AT lt_quant INTO ls_quant.
      cl_abap_unit_assert=>assert_equals( exp = COND zcerp_if_wm_mob_chg_backend=>ty_quantity( WHEN ls_quant-category = `Q` THEN 6 ELSE 4 )
                                          act = ls_quant-available ).
    ENDLOOP.

  ENDMETHOD.

ENDCLASS.
