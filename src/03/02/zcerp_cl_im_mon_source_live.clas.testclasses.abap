" The live source of the stock monitor under ABAP Unit, against the mock of
" business-api: the same calls as on a system, answered by the stock and the
" documents of plant 1000 of the sample data.

CLASS ltcl_mock DEFINITION FINAL FOR TESTING RISK LEVEL HARMLESS DURATION SHORT.

  PRIVATE SECTION.

    DATA mo_source TYPE REF TO zcerp_if_im_mon_source.
    DATA mv_from   TYPE d.

    METHODS setup.

    METHODS locations         FOR TESTING RAISING cx_static_check.
    METHODS needs_a_place     FOR TESTING RAISING cx_static_check.
    METHODS stock_with_prices FOR TESTING RAISING cx_static_check.
    METHODS movements_0002    FOR TESTING RAISING cx_static_check.
    METHODS movements_0001    FOR TESTING RAISING cx_static_check.
    METHODS movements_to_2000 FOR TESTING RAISING cx_static_check.

ENDCLASS.


CLASS ltcl_mock IMPLEMENTATION.

  METHOD setup.

    zabaputil_cl_bus_mock=>reset( ).
    mo_source = NEW zcerp_cl_im_mon_source_live( ).
    mv_from = zabaputil_cl_util_util_context=>time_get_utc_now( )-date - 9.

  ENDMETHOD.

  METHOD locations.

    mo_source->locations_read( EXPORTING plant     = `1000`
                               IMPORTING locations = DATA(lt_location) ).
    cl_abap_unit_assert=>assert_true( xsdbool( line_exists( lt_location[ location = `0001` ] ) ) ).
    cl_abap_unit_assert=>assert_true( xsdbool( line_exists( lt_location[ location = `0002` ] ) ) ).

  ENDMETHOD.

  METHOD needs_a_place.

    mo_source->stock_read( EXPORTING plant    = `1000`
                                     location = ``
                           IMPORTING stock    = DATA(lt_stock)
                                     messages = DATA(lt_message) ).
    cl_abap_unit_assert=>assert_initial( lt_stock ).
    cl_abap_unit_assert=>assert_not_initial( lt_message ).

  ENDMETHOD.

  METHOD stock_with_prices.

    mo_source->stock_read( EXPORTING plant    = `1000`
                                     location = `0001`
                           IMPORTING stock    = DATA(lt_stock)
                                     messages = DATA(lt_message) ).
    cl_abap_unit_assert=>assert_initial( lt_message ).
    DATA(ls_p100) = VALUE #( lt_stock[ material = `P-100` ] OPTIONAL ).
    cl_abap_unit_assert=>assert_equals( exp = 120
                                        act = ls_p100-unrestricted ).
    cl_abap_unit_assert=>assert_equals( exp = 10
                                        act = ls_p100-inspection ).
    cl_abap_unit_assert=>assert_equals( exp = 185
                                        act = ls_p100-price ).
    cl_abap_unit_assert=>assert_not_initial( ls_p100-currency ).
    " the batches of C-200, and no special stock
    cl_abap_unit_assert=>assert_true( xsdbool( line_exists( lt_stock[ material = `C-200` batch = `B2024002` ] ) ) ).
    cl_abap_unit_assert=>assert_false( xsdbool( line_exists( lt_stock[ material = `S-400` ] ) ) ).
    " without stock: not there
    cl_abap_unit_assert=>assert_false( xsdbool( line_exists( lt_stock[ material = `P-109` ] ) ) ).

  ENDMETHOD.

  METHOD movements_0002.

    mo_source->movements_read( EXPORTING plant     = `1000`
                                         location  = `0002`
                                         date_from = mv_from
                               IMPORTING movements = DATA(lt_movement)
                                         messages  = DATA(lt_message) ).
    cl_abap_unit_assert=>assert_initial( lt_message ).
    " 561 P-200, 311 P-100 in, 201 R-300 and P-200, 311 C-200 out
    cl_abap_unit_assert=>assert_equals( exp = 5
                                        act = lines( lt_movement ) ).
    DATA(ls_in) = VALUE #( lt_movement[ material = `P-100` ] OPTIONAL ).
    cl_abap_unit_assert=>assert_equals( exp = zcerp_if_im_mon_source=>cs_direction-in
                                        act = ls_in-direction ).
    cl_abap_unit_assert=>assert_equals( exp = `311`
                                        act = ls_in-movement_type ).
    cl_abap_unit_assert=>assert_equals( exp = 10
                                        act = ls_in-quantity ).
    DATA(ls_out) = VALUE #( lt_movement[ material = `R-300` ] OPTIONAL ).
    cl_abap_unit_assert=>assert_equals( exp = zcerp_if_im_mon_source=>cs_direction-out
                                        act = ls_out-direction ).
    cl_abap_unit_assert=>assert_not_initial( ls_out-description ).
    cl_abap_unit_assert=>assert_not_initial( ls_out-movement_text ).
    " the newest first
    cl_abap_unit_assert=>assert_true( xsdbool( lt_movement[ 1 ]-posting_date >= lt_movement[ 5 ]-posting_date ) ).

  ENDMETHOD.

  METHOD movements_0001.

    mo_source->movements_read( EXPORTING plant     = `1000`
                                         location  = `0001`
                                         date_from = mv_from
                               IMPORTING movements = DATA(lt_movement) ).
    " to quality: the stock type changes, nothing leaves
    DATA(ls_322) = VALUE #( lt_movement[ movement_type = `322` ] OPTIONAL ).
    cl_abap_unit_assert=>assert_equals( exp = zcerp_if_im_mon_source=>cs_direction-stock_type
                                        act = ls_322-direction ).
    " the batch transfer from 0002 comes in here
    DATA(ls_311) = VALUE #( lt_movement[ material = `C-200` movement_type = `311` ] OPTIONAL ).
    cl_abap_unit_assert=>assert_equals( exp = zcerp_if_im_mon_source=>cs_direction-in
                                        act = ls_311-direction ).
    " to plant 2000: out
    DATA(ls_301) = VALUE #( lt_movement[ movement_type = `301` ] OPTIONAL ).
    cl_abap_unit_assert=>assert_equals( exp = zcerp_if_im_mon_source=>cs_direction-out
                                        act = ls_301-direction ).

  ENDMETHOD.

  METHOD movements_to_2000.

    mo_source->movements_read( EXPORTING plant     = `2000`
                                         location  = `0001`
                                         date_from = mv_from
                               IMPORTING movements = DATA(lt_movement) ).
    cl_abap_unit_assert=>assert_equals( exp = 1
                                        act = lines( lt_movement ) ).
    cl_abap_unit_assert=>assert_equals( exp = zcerp_if_im_mon_source=>cs_direction-in
                                        act = lt_movement[ 1 ]-direction ).
    cl_abap_unit_assert=>assert_equals( exp = `P-100`
                                        act = lt_movement[ 1 ]-material ).

  ENDMETHOD.

ENDCLASS.
