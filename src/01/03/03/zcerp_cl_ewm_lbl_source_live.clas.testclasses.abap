" The live source of the labels against the mock of business-api: the
" handling units on the packing bin of the sample warehouse W100, the bins
" of a storage type and the print on the printer of a work center.

CLASS ltcl_mock DEFINITION FINAL FOR TESTING RISK LEVEL HARMLESS DURATION SHORT.

  PRIVATE SECTION.

    METHODS setup.
    METHODS hus_on_bin       FOR TESTING RAISING cx_static_check.
    METHODS hu_unknown       FOR TESTING RAISING cx_static_check.
    METHODS bins_by_pattern  FOR TESTING RAISING cx_static_check.
    METHODS print_ok         FOR TESTING RAISING cx_static_check.
    METHODS print_no_center  FOR TESTING RAISING cx_static_check.

    DATA mo_source TYPE REF TO zcerp_if_ewm_lbl_source.

ENDCLASS.


CLASS ltcl_mock IMPLEMENTATION.

  METHOD setup.

    zabaputil_cl_bus_mock=>reset( ).
    mo_source = NEW zcerp_cl_ewm_lbl_source_live( ).

  ENDMETHOD.

  METHOD hus_on_bin.

    mo_source->hus_read( EXPORTING warehouse = `W100`
                                   bin       = `pack-01`
                         IMPORTING result    = DATA(lt_hu)
                                   messages  = DATA(lt_message) ).
    cl_abap_unit_assert=>assert_initial( lt_message ).
    cl_abap_unit_assert=>assert_equals( exp = 3
                                        act = lines( lt_hu ) ).
    cl_abap_unit_assert=>assert_true( xsdbool( line_exists( lt_hu[ hu = `340063810000005013` ] ) ) ).
    cl_abap_unit_assert=>assert_equals( exp = `PACK-01`
                                        act = lt_hu[ 1 ]-bin ).
    " the packaging material by its number
    cl_abap_unit_assert=>assert_equals( exp = `PK-TOTE`
                                        act = lt_hu[ 1 ]-packaging ).

  ENDMETHOD.

  METHOD hu_unknown.

    mo_source->hus_read( EXPORTING warehouse = `W100`
                                   bin       = ``
                                   hus       = VALUE #( ( `999999` ) )
                         IMPORTING result    = DATA(lt_hu)
                                   messages  = DATA(lt_message) ).
    cl_abap_unit_assert=>assert_initial( lt_hu ).
    cl_abap_unit_assert=>assert_not_initial( lt_message ).

  ENDMETHOD.

  METHOD bins_by_pattern.

    mo_source->bins_read( EXPORTING warehouse    = `W100`
                                    storage_type = VALUE #( ( sign = `I` option = `EQ` low = `0010` ) )
                                    pattern      = VALUE #( ( sign = `I` option = `EQ` low = `01-01-*` ) )
                          IMPORTING result       = DATA(lt_bin)
                                    messages     = DATA(lt_message) ).
    cl_abap_unit_assert=>assert_initial( lt_message ).
    cl_abap_unit_assert=>assert_true( xsdbool( line_exists( lt_bin[ bin = `01-01-02` ] ) ) ).
    cl_abap_unit_assert=>assert_false( xsdbool( line_exists( lt_bin[ bin = `01-02-03` ] ) ) ).

  ENDMETHOD.

  METHOD print_ok.

    mo_source->hu_print( EXPORTING warehouse   = `W100`
                                   hu          = `340063810000005013`
                                   workstation = `PACK`
                         IMPORTING messages    = DATA(lt_message)
                                   is_error    = DATA(lv_error) ).
    cl_abap_unit_assert=>assert_false( lv_error ).
    cl_abap_unit_assert=>assert_not_initial( lt_message ).

  ENDMETHOD.

  METHOD print_no_center.

    mo_source->hu_print( EXPORTING warehouse   = `W100`
                                   hu          = `340063810000005013`
                                   workstation = `NOPE`
                         IMPORTING is_error    = DATA(lv_error) ).
    cl_abap_unit_assert=>assert_true( lv_error ).

  ENDMETHOD.

ENDCLASS.
