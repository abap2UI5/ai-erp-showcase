" The live source of the storage bins against the mock of business-api -
" the same calls as on a system, answered by the bins of the sample
" warehouse W100.

CLASS ltcl_mock DEFINITION FINAL FOR TESTING RISK LEVEL HARMLESS DURATION SHORT.

  PRIVATE SECTION.

    DATA mo_source    TYPE REF TO zcerp_if_ewm_bin_source.
    DATA mv_warehouse TYPE string.

    METHODS setup.

    METHODS all_bins           FOR TESTING RAISING cx_static_check.
    METHODS by_type_and_bin    FOR TESTING RAISING cx_static_check.
    METHODS types_of_the_bins  FOR TESTING RAISING cx_static_check.
    METHODS no_warehouse       FOR TESTING RAISING cx_static_check.
    METHODS block_and_free     FOR TESTING RAISING cx_static_check.
    METHODS create_and_change  FOR TESTING RAISING cx_static_check.
    METHODS row_as_bin         FOR TESTING RAISING cx_static_check.

ENDCLASS.


CLASS ltcl_mock IMPLEMENTATION.

  METHOD setup.

    zabaputil_cl_bus_mock=>reset( ).
    mo_source = NEW zcerp_cl_ewm_bin_source_live( ).
    mv_warehouse = zabaputil_cl_bus_mock=>c_ewm_lgnum.

  ENDMETHOD.

  METHOD all_bins.

    mo_source->bins_read( EXPORTING warehouse = mv_warehouse
                          IMPORTING bins      = DATA(lt_bin)
                                    messages  = DATA(lt_message) ).

    cl_abap_unit_assert=>assert_initial( lt_message ).
    cl_abap_unit_assert=>assert_not_initial( lt_bin ).
    cl_abap_unit_assert=>assert_true( xsdbool( line_exists( lt_bin[ bin = `01-01-02` ] ) ) ).
    cl_abap_unit_assert=>assert_equals( exp = `0010`
                                        act = lt_bin[ bin = `01-01-02` ]-storage_type ).

  ENDMETHOD.

  METHOD by_type_and_bin.

    mo_source->bins_read( EXPORTING warehouse = mv_warehouse
                                    filter    = VALUE #( storage_type = VALUE #( ( sign = `I` option = `EQ` low = `0010` ) )
                                                         bin          = VALUE #( ( sign = `I` option = `EQ` low = `01-01-*` ) ) )
                          IMPORTING bins      = DATA(lt_bin) ).

    cl_abap_unit_assert=>assert_not_initial( lt_bin ).
    LOOP AT lt_bin INTO DATA(ls_bin).
      cl_abap_unit_assert=>assert_char_cp( exp = `01-01-*`
                                           act = ls_bin-bin ).
      cl_abap_unit_assert=>assert_equals( exp = `0010`
                                          act = ls_bin-storage_type ).
    ENDLOOP.

  ENDMETHOD.

  METHOD types_of_the_bins.

    mo_source->types_read( EXPORTING warehouse = mv_warehouse
                           IMPORTING types     = DATA(lt_type)
                                     messages  = DATA(lt_message) ).

    " every storage type once, with its text
    cl_abap_unit_assert=>assert_initial( lt_message ).
    cl_abap_unit_assert=>assert_equals( exp = `High rack storage`
                                        act = lt_type[ storage_type = `0010` ]-text ).
    DATA(lt_unique) = lt_type.
    SORT lt_unique BY storage_type.
    DELETE ADJACENT DUPLICATES FROM lt_unique COMPARING storage_type.
    cl_abap_unit_assert=>assert_equals( exp = lines( lt_unique )
                                        act = lines( lt_type ) ).

  ENDMETHOD.

  METHOD no_warehouse.

    mo_source->bins_read( EXPORTING warehouse = ``
                          IMPORTING bins      = DATA(lt_bin)
                                    messages  = DATA(lt_message) ).

    cl_abap_unit_assert=>assert_initial( lt_bin ).
    cl_abap_unit_assert=>assert_initial( lt_message ).

  ENDMETHOD.

  METHOD block_and_free.

    mo_source->block_set( EXPORTING warehouse = mv_warehouse
                                    bins      = VALUE #( ( `01-01-02` ) )
                                    block     = abap_true
                          IMPORTING messages  = DATA(lt_message)
                                    is_error  = DATA(lv_error) ).
    cl_abap_unit_assert=>assert_false( lv_error ).
    cl_abap_unit_assert=>assert_not_initial( lt_message ).

    " the next read shows the block
    mo_source->bins_read( EXPORTING warehouse = mv_warehouse
                                    filter    = VALUE #( bin = VALUE #( ( sign = `I` option = `EQ` low = `01-01-02` ) ) )
                          IMPORTING bins      = DATA(lt_bin) ).
    cl_abap_unit_assert=>assert_true( lt_bin[ 1 ]-putaway_block ).

    mo_source->block_set( EXPORTING warehouse = mv_warehouse
                                    bins      = VALUE #( ( `01-01-02` ) )
                                    block     = abap_false
                          IMPORTING is_error  = lv_error ).
    cl_abap_unit_assert=>assert_false( lv_error ).
    mo_source->bins_read( EXPORTING warehouse = mv_warehouse
                                    filter    = VALUE #( bin = VALUE #( ( sign = `I` option = `EQ` low = `01-01-02` ) ) )
                          IMPORTING bins      = lt_bin ).
    cl_abap_unit_assert=>assert_false( lt_bin[ 1 ]-putaway_block ).

    " a bin that does not exist: nothing is blocked
    mo_source->block_set( EXPORTING warehouse = mv_warehouse
                                    bins      = VALUE #( ( `01-01-02` ) ( `NO-BIN` ) )
                                    block     = abap_true
                          IMPORTING messages  = lt_message
                                    is_error  = lv_error ).
    cl_abap_unit_assert=>assert_true( lv_error ).
    cl_abap_unit_assert=>assert_not_initial( lt_message ).

  ENDMETHOD.

  METHOD create_and_change.

    DATA(ls_new) = VALUE zcerp_if_ewm_bin_source=>ty_s_bin( bin          = `09-01-01`
                                                            storage_type = `0010`
                                                            aisle        = `09`
                                                            x            = 1
                                                            y            = 2 ).

    mo_source->bins_create( EXPORTING warehouse = mv_warehouse
                                      bins      = VALUE #( ( ls_new ) )
                            IMPORTING messages  = DATA(lt_message)
                                      is_error  = DATA(lv_error) ).
    cl_abap_unit_assert=>assert_false( lv_error ).
    cl_abap_unit_assert=>assert_not_initial( lt_message ).

    mo_source->bins_read( EXPORTING warehouse = mv_warehouse
                                    filter    = VALUE #( bin = VALUE #( ( sign = `I` option = `EQ` low = `09-01-01` ) ) )
                          IMPORTING bins      = DATA(lt_bin) ).
    cl_abap_unit_assert=>assert_equals( exp = `09`
                                        act = lt_bin[ 1 ]-aisle ).
    cl_abap_unit_assert=>assert_false( lt_bin[ 1 ]-occupied ).

    " the same bin a second time
    mo_source->bins_create( EXPORTING warehouse = mv_warehouse
                                      bins      = VALUE #( ( ls_new ) )
                            IMPORTING is_error  = lv_error ).
    cl_abap_unit_assert=>assert_true( lv_error ).

    " aisle and coordinates changed
    ls_new-aisle = `10`.
    ls_new-x     = 5.
    mo_source->bins_change( EXPORTING warehouse = mv_warehouse
                                      bins      = VALUE #( ( ls_new ) )
                            IMPORTING is_error  = lv_error ).
    cl_abap_unit_assert=>assert_false( lv_error ).
    mo_source->bins_read( EXPORTING warehouse = mv_warehouse
                                    filter    = VALUE #( bin = VALUE #( ( sign = `I` option = `EQ` low = `09-01-01` ) ) )
                          IMPORTING bins      = lt_bin ).
    cl_abap_unit_assert=>assert_equals( exp = `10`
                                        act = lt_bin[ 1 ]-aisle ).
    cl_abap_unit_assert=>assert_equals( exp = CONV zcerp_if_ewm_bin_source=>ty_coordinate( 5 )
                                        act = lt_bin[ 1 ]-x ).

  ENDMETHOD.

  METHOD row_as_bin.

    DATA(ls_bin) = zcerp_cl_ewm_bin_source_live=>bin_of_row( VALUE #( lgpla  = `01-01-01`
                                                                      lgtyp  = `0010`
                                                                      lgber  = `001`
                                                                      aisle  = `01`
                                                                      x_cord = `1.5`
                                                                      skzue  = `X` ) ).

    cl_abap_unit_assert=>assert_equals( exp = `01-01-01`
                                        act = ls_bin-bin ).
    cl_abap_unit_assert=>assert_equals( exp = `001`
                                        act = ls_bin-section ).
    cl_abap_unit_assert=>assert_equals( exp = CONV zcerp_if_ewm_bin_source=>ty_coordinate( `1.5` )
                                        act = ls_bin-x ).
    cl_abap_unit_assert=>assert_true( ls_bin-putaway_block ).
    cl_abap_unit_assert=>assert_false( ls_bin-removal_block ).
    " KZLER not set: something lies there
    cl_abap_unit_assert=>assert_true( ls_bin-occupied ).

  ENDMETHOD.

ENDCLASS.
