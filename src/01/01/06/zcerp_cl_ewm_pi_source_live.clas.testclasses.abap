" The live source of the physical inventory against the mock of
" business-api: the documents of the sample warehouse W100 and its bins.

CLASS ltcl_mock DEFINITION FINAL FOR TESTING RISK LEVEL HARMLESS DURATION SHORT.

  PRIVATE SECTION.

    DATA mo_source TYPE REF TO zcerp_if_ewm_pi_source.

    METHODS setup.
    METHODS items_of_w100 FOR TESTING RAISING cx_static_check.
    METHODS bins_of_w100  FOR TESTING RAISING cx_static_check.
    METHODS no_warehouse  FOR TESTING RAISING cx_static_check.

ENDCLASS.


CLASS ltcl_mock IMPLEMENTATION.

  METHOD setup.

    zabaputil_cl_bus_mock=>reset( ).
    mo_source = NEW zcerp_cl_ewm_pi_source_live( ).

  ENDMETHOD.

  METHOD items_of_w100.

    mo_source->items_read( EXPORTING warehouse = `w100`
                           IMPORTING items     = DATA(lt_item)
                                     messages  = DATA(lt_message) ).
    cl_abap_unit_assert=>assert_initial( lt_message ).
    cl_abap_unit_assert=>assert_equals( exp = 7
                                        act = lines( lt_item ) ).
    " the item counted already, by the number of its document without zeros
    DATA(ls_counted) = lt_item[ document = `4000001` item = `3` ].
    cl_abap_unit_assert=>assert_equals( exp = zcerp_if_ewm_pi_source=>cs_status-counted
                                        act = ls_counted-status ).
    cl_abap_unit_assert=>assert_equals( exp = `USER99`
                                        act = ls_counted-count_user ).
    cl_abap_unit_assert=>assert_not_initial( ls_counted-product ).
    " a handling unit counted as a whole has no product
    cl_abap_unit_assert=>assert_equals( exp = `1000000017`
                                        act = lt_item[ document = `1` item = `3` ]-hu ).

  ENDMETHOD.

  METHOD bins_of_w100.

    mo_source->bins_read( EXPORTING warehouse = `W100`
                          IMPORTING bins      = DATA(lt_bin)
                                    messages  = DATA(lt_message) ).
    cl_abap_unit_assert=>assert_initial( lt_message ).
    cl_abap_unit_assert=>assert_not_initial( lt_bin ).
    cl_abap_unit_assert=>assert_true( xsdbool( line_exists( lt_bin[ bin = `01-01-04` ] ) ) ).

  ENDMETHOD.

  METHOD no_warehouse.

    mo_source->items_read( EXPORTING warehouse = ``
                           IMPORTING items     = DATA(lt_item)
                                     messages  = DATA(lt_message) ).
    cl_abap_unit_assert=>assert_initial( lt_item ).
    cl_abap_unit_assert=>assert_not_initial( lt_message ).

  ENDMETHOD.

ENDCLASS.
