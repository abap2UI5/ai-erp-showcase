" The warehouse of the EWM apps of mobile-sdk against the mock of
" business-api: the same class, the same calls as on a system - only the
" factory of business-api returns its mock, so the sample warehouse W100
" is read and changed and nothing reaches a system.

CLASS ltd_settings DEFINITION FINAL FOR TESTING.

  PUBLIC SECTION.
    INTERFACES z2ui5_if_mob_settings.

ENDCLASS.


CLASS ltd_settings IMPLEMENTATION.

  METHOD z2ui5_if_mob_settings~get_profile.

    CLEAR result.

  ENDMETHOD.

  METHOD z2ui5_if_mob_settings~get_scan_config.

    CLEAR result.

  ENDMETHOD.

  METHOD z2ui5_if_mob_settings~get_parameter.

    " nothing is set up
    CLEAR result.

  ENDMETHOD.

ENDCLASS.


CLASS ltcl_mock DEFINITION FINAL FOR TESTING
  DURATION SHORT
  RISK LEVEL HARMLESS.

  PRIVATE SECTION.

    CONSTANTS c_warehouse TYPE string VALUE `W100`.

    DATA mo_cut     TYPE REF TO zcerp_cl_ewm_mob_sdk_backend.
    DATA mi_backend TYPE REF TO z2ui5_if_mob_ewm_backend.
    DATA mi_stock   TYPE REF TO z2ui5_if_mob_ewm_stock.

    METHODS setup.

    METHODS bin_of
      IMPORTING
        iv_hu         TYPE string
      RETURNING
        VALUE(result) TYPE string
      RAISING
        z2ui5_cx_mob_error.

    METHODS bin_exists FOR TESTING RAISING z2ui5_cx_mob_error.
    METHODS product_text FOR TESTING RAISING z2ui5_cx_mob_error.
    METHODS hu_is_read_as_scanned FOR TESTING RAISING z2ui5_cx_mob_error.
    METHODS hus_on_a_bin FOR TESTING RAISING z2ui5_cx_mob_error.
    METHODS hus_with_a_product FOR TESTING RAISING z2ui5_cx_mob_error.
    METHODS stock_of_a_bin FOR TESTING RAISING z2ui5_cx_mob_error.
    METHODS stock_of_a_hu FOR TESTING RAISING z2ui5_cx_mob_error.
    METHODS stock_of_a_product FOR TESTING RAISING z2ui5_cx_mob_error.
    METHODS hu_moves_once FOR TESTING RAISING z2ui5_cx_mob_error.
    METHODS open_task_no_second_task FOR TESTING RAISING z2ui5_cx_mob_error.
    METHODS no_process_type_no_move FOR TESTING RAISING z2ui5_cx_mob_error.
    METHODS no_move_to_no_bin FOR TESTING RAISING z2ui5_cx_mob_error.
    METHODS no_move_of_no_hu FOR TESTING RAISING z2ui5_cx_mob_error.
    METHODS apps_of_mobile_sdk FOR TESTING RAISING z2ui5_cx_mob_error.

ENDCLASS.


CLASS ltcl_mock IMPLEMENTATION.

  METHOD setup.

    zabaputil_cl_bus_mock=>reset( ).
    mo_cut     = NEW #( ).
    mi_backend = mo_cut.
    mi_stock   = mo_cut.

  ENDMETHOD.

  METHOD bin_of.

    result = mi_backend->hu_read( iv_warehouse = c_warehouse
                                  iv_hu        = iv_hu )-bin.

  ENDMETHOD.

  METHOD bin_exists.

    cl_abap_unit_assert=>assert_true( mi_backend->bin_exists( iv_warehouse = c_warehouse
                                                              iv_bin       = `gr-zone` ) ).
    cl_abap_unit_assert=>assert_false( mi_backend->bin_exists( iv_warehouse = c_warehouse
                                                               iv_bin       = `09-09-09` ) ).
    " a bin of another warehouse is none of this one
    cl_abap_unit_assert=>assert_false( mi_backend->bin_exists( iv_warehouse = `XXXX`
                                                               iv_bin       = `GR-ZONE` ) ).

  ENDMETHOD.

  METHOD product_text.

    DATA(lv_text) = mi_backend->product_text( iv_warehouse = c_warehouse
                                              iv_product   = `p-100` ).

    cl_abap_unit_assert=>assert_not_initial( lv_text ).
    " asked again, the same
    cl_abap_unit_assert=>assert_equals( exp = lv_text
                                        act = mi_backend->product_text( iv_warehouse = c_warehouse
                                                                        iv_product   = `P-100` ) ).
    cl_abap_unit_assert=>assert_initial( mi_backend->product_text( iv_warehouse = c_warehouse
                                                                   iv_product   = `P-999` ) ).

  ENDMETHOD.

  METHOD hu_is_read_as_scanned.

    " with the leading zeros of a label, and without
    DATA(ls_hu) = mi_backend->hu_read( iv_warehouse = c_warehouse
                                       iv_hu        = `000800002` ).

    cl_abap_unit_assert=>assert_equals( exp = `800002`
                                        act = ls_hu-hu ).
    cl_abap_unit_assert=>assert_equals( exp = `01-01-02`
                                        act = ls_hu-bin ).
    cl_abap_unit_assert=>assert_not_initial( ls_hu-product ).
    cl_abap_unit_assert=>assert_not_initial( ls_hu-quantity ).
    cl_abap_unit_assert=>assert_equals( exp = `01-01-01`
                                        act = bin_of( `800001` ) ).

    cl_abap_unit_assert=>assert_initial( mi_backend->hu_read( iv_warehouse = c_warehouse
                                                              iv_hu        = `900000` ) ).

  ENDMETHOD.

  METHOD hus_on_a_bin.

    DATA(lt_hu) = mi_backend->hus_where( iv_warehouse = c_warehouse
                                         iv_bin       = `01-01-02` ).

    " one row per product of 800002
    cl_abap_unit_assert=>assert_equals( exp = 2
                                        act = lines( lt_hu ) ).
    LOOP AT lt_hu INTO DATA(ls_hu).
      cl_abap_unit_assert=>assert_equals( exp = `800002`
                                          act = ls_hu-hu ).
      cl_abap_unit_assert=>assert_not_initial( ls_hu-product ).
    ENDLOOP.

    " an empty handling unit is on its bin all the same, without a product
    DATA(lv_bin) = bin_of( `800003` ).
    cl_abap_unit_assert=>assert_not_initial( lv_bin ).
    lt_hu = mi_backend->hus_where( iv_warehouse = c_warehouse
                                   iv_bin       = lv_bin ).
    cl_abap_unit_assert=>assert_initial( lt_hu[ hu = `800003` ]-product ).

    " loose stock is no handling unit
    cl_abap_unit_assert=>assert_initial( mi_backend->hus_where( iv_warehouse = c_warehouse
                                                                iv_bin       = `01-01-04` ) ).

  ENDMETHOD.

  METHOD hus_with_a_product.

    " P-300: a batch in a handling unit, another loose on a bin
    DATA(lt_hu) = mi_backend->hus_where( iv_warehouse = c_warehouse
                                         iv_product   = `P-300` ).

    cl_abap_unit_assert=>assert_equals( exp = 1
                                        act = lines( lt_hu ) ).
    cl_abap_unit_assert=>assert_equals( exp = `800004`
                                        act = lt_hu[ 1 ]-hu ).
    cl_abap_unit_assert=>assert_equals( exp = `02-01-02`
                                        act = lt_hu[ 1 ]-bin ).
    cl_abap_unit_assert=>assert_equals( exp = `24`
                                        act = lt_hu[ 1 ]-quantity ).

    " not the whole warehouse
    cl_abap_unit_assert=>assert_initial( mi_backend->hus_where( c_warehouse ) ).

  ENDMETHOD.

  METHOD stock_of_a_bin.

    DATA(lt_stock) = mi_stock->stock_where( iv_warehouse = c_warehouse
                                            iv_bin       = `01-01-04` ).

    cl_abap_unit_assert=>assert_equals( exp = 1
                                        act = lines( lt_stock ) ).
    cl_abap_unit_assert=>assert_equals( exp = VALUE z2ui5_if_mob_ewm_stock=>ty_s_stock( bin      = `01-01-04`
                                                                                         product  = `P-200`
                                                                                         quantity = `60`
                                                                                         unit     = `PC` )
                                        act = lt_stock[ 1 ] ).

    " decimals stay
    lt_stock = mi_stock->stock_where( iv_warehouse = c_warehouse
                                      iv_bin       = `A-01-02` ).
    cl_abap_unit_assert=>assert_equals( exp = `7.5`
                                        act = lt_stock[ 1 ]-quantity ).
    cl_abap_unit_assert=>assert_equals( exp = `KG`
                                        act = lt_stock[ 1 ]-unit ).

    cl_abap_unit_assert=>assert_initial( mi_stock->stock_where( iv_warehouse = c_warehouse
                                                                iv_bin       = `02-01-03` ) ).

  ENDMETHOD.

  METHOD stock_of_a_hu.

    DATA(lt_stock) = mi_stock->stock_where( iv_warehouse = c_warehouse
                                            iv_hu        = `800002` ).

    cl_abap_unit_assert=>assert_equals( exp = 2
                                        act = lines( lt_stock ) ).
    DATA(ls_stock) = lt_stock[ product = `P-200` ].
    cl_abap_unit_assert=>assert_equals( exp = `120`
                                        act = ls_stock-quantity ).
    cl_abap_unit_assert=>assert_equals( exp = `800002`
                                        act = ls_stock-hu ).
    cl_abap_unit_assert=>assert_equals( exp = `01-01-02`
                                        act = ls_stock-bin ).

  ENDMETHOD.

  METHOD stock_of_a_product.

    DATA(lt_stock) = mi_stock->stock_where( iv_warehouse = c_warehouse
                                            iv_product   = `p-300` ).

    cl_abap_unit_assert=>assert_equals( exp = 2
                                        act = lines( lt_stock ) ).
    DATA(ls_loose) = lt_stock[ bin = `02-01-01` ].
    cl_abap_unit_assert=>assert_equals( exp = `18`
                                        act = ls_loose-quantity ).
    cl_abap_unit_assert=>assert_initial( ls_loose-hu ).
    cl_abap_unit_assert=>assert_equals( exp = `800004`
                                        act = lt_stock[ bin = `02-01-02` ]-hu ).

  ENDMETHOD.

  METHOD hu_moves_once.

    DATA(lv_task) = mi_backend->hu_move( iv_warehouse = c_warehouse
                                         iv_hu        = `800002`
                                         iv_bin       = `02-01-03`
                                         iv_attempt   = `ATTEMPT1` ).

    cl_abap_unit_assert=>assert_not_initial( lv_task ).
    cl_abap_unit_assert=>assert_equals( exp = `02-01-03`
                                        act = bin_of( `800002` ) ).
    " its stock went along
    cl_abap_unit_assert=>assert_equals( exp = 2
                                        act = lines( mi_stock->stock_where( iv_warehouse = c_warehouse
                                                                            iv_bin       = `02-01-03` ) ) ).

    " the same attempt again - the answer got lost: the task that moved it,
    " no second one
    cl_abap_unit_assert=>assert_equals( exp = lv_task
                                        act = NEW zcerp_cl_ewm_mob_sdk_backend( )->z2ui5_if_mob_ewm_backend~hu_move(
                                                  iv_warehouse = c_warehouse
                                                  iv_hu        = `000800002`
                                                  iv_bin       = `02-01-03`
                                                  iv_attempt   = `ATTEMPT1` ) ).

  ENDMETHOD.

  METHOD open_task_no_second_task.

    " 800005 is in goods receipt, its putaway task is open
    TRY.
        mi_backend->hu_move( iv_warehouse = c_warehouse
                             iv_hu        = `800005`
                             iv_bin       = `02-01-03`
                             iv_attempt   = `ATTEMPT1` ).
        cl_abap_unit_assert=>fail( `A handling unit with an open task gets no second one` ).
      CATCH z2ui5_cx_mob_error INTO DATA(lx_error).
        cl_abap_unit_assert=>assert_char_cp( exp = `*3000001*no second task*`
                                             act = lx_error->get_text( ) ).
    ENDTRY.
    cl_abap_unit_assert=>assert_differs( exp = `02-01-03`
                                         act = bin_of( `800005` ) ).

  ENDMETHOD.

  METHOD no_process_type_no_move.

    DATA(lo_cut) = NEW zcerp_cl_ewm_mob_sdk_backend( NEW ltd_settings( ) ).

    TRY.
        lo_cut->z2ui5_if_mob_ewm_backend~hu_move( iv_warehouse = c_warehouse
                                                  iv_hu        = `800002`
                                                  iv_bin       = `02-01-03`
                                                  iv_attempt   = `ATTEMPT1` ).
        cl_abap_unit_assert=>fail( `Without a warehouse process type nothing is moved` ).
      CATCH z2ui5_cx_mob_error INTO DATA(lx_error).
        cl_abap_unit_assert=>assert_char_cp( exp = `*process type*W100*nothing posted`
                                             act = lx_error->get_text( ) ).
    ENDTRY.
    cl_abap_unit_assert=>assert_equals( exp = `01-01-02`
                                        act = bin_of( `800002` ) ).

  ENDMETHOD.

  METHOD no_move_to_no_bin.

    TRY.
        mi_backend->hu_move( iv_warehouse = c_warehouse
                             iv_hu        = `800002`
                             iv_bin       = `09-09-09`
                             iv_attempt   = `ATTEMPT1` ).
        cl_abap_unit_assert=>fail( `A bin the warehouse does not have takes nothing` ).
      CATCH z2ui5_cx_mob_error INTO DATA(lx_error).
        cl_abap_unit_assert=>assert_char_cp( exp = `*800002 was not moved*`
                                             act = lx_error->get_text( ) ).
    ENDTRY.
    cl_abap_unit_assert=>assert_equals( exp = `01-01-02`
                                        act = bin_of( `800002` ) ).

  ENDMETHOD.

  METHOD no_move_of_no_hu.

    TRY.
        mi_backend->hu_move( iv_warehouse = c_warehouse
                             iv_hu        = `900000`
                             iv_bin       = `02-01-03`
                             iv_attempt   = `ATTEMPT1` ).
        cl_abap_unit_assert=>fail( `A handling unit the warehouse does not have is not moved` ).
      CATCH z2ui5_cx_mob_error INTO DATA(lx_error).
        cl_abap_unit_assert=>assert_char_cp( exp = `*900000 is not known*`
                                             act = lx_error->get_text( ) ).
    ENDTRY.

  ENDMETHOD.

  METHOD apps_of_mobile_sdk.

    " the move through the process of mobile-sdk, posted twice
    DATA(ls_context) = VALUE z2ui5_if_mob_types=>ty_s_context(
        warehouse  = c_warehouse
        process    = z2ui5_cl_mob_ewm_hu_move=>c_id
        attempt_id = `ATTEMPT1`
        t_value    = VALUE #( ( object = z2ui5_if_mob_types=>c_object-source_hu value = `800002` )
                              ( object = z2ui5_if_mob_types=>c_object-dest_bin  value = `02-01-03` ) ) ).
    DATA(ls_post) = CAST z2ui5_if_mob_process( NEW z2ui5_cl_mob_ewm_hu_move( mo_cut ) )->post( ls_context ).
    cl_abap_unit_assert=>assert_false( ls_post-is_error ).
    cl_abap_unit_assert=>assert_equals( exp = `01-01-02`
                                        act = ls_post-t_display[ label = `From bin` ]-value ).
    ls_post = CAST z2ui5_if_mob_process( NEW z2ui5_cl_mob_ewm_hu_move( NEW zcerp_cl_ewm_mob_sdk_backend( ) ) )->post( ls_context ).
    cl_abap_unit_assert=>assert_char_cp( exp = `*already*nothing posted`
                                         act = ls_post-t_message[ 1 ] ).

    " the stock information of mobile-sdk shows the loose stock of a bin
    DATA(lo_query) = NEW z2ui5_cl_mob_ewm_stock_info( mo_cut ).
    DATA(ls_result) = CAST z2ui5_if_mob_step( lo_query )->on_token(
                          is_token   = VALUE #( kind = z2ui5_if_mob_types=>c_kind-bin value = `01-01-04` )
                          is_object  = VALUE #( )
                          is_context = VALUE #( warehouse = c_warehouse ) ).
    cl_abap_unit_assert=>assert_equals( exp = z2ui5_if_mob_types=>c_step_status-done
                                        act = ls_result-status
                                        msg = ls_result-message ).
    DATA(lt_display) = CAST z2ui5_if_mob_process( lo_query )->post( VALUE #( warehouse = c_warehouse ) )-t_display.
    cl_abap_unit_assert=>assert_equals( exp = `P-200 60`
                                        act = lt_display[ label = `Loose on 01-01-04` ]-value ).

  ENDMETHOD.

ENDCLASS.
