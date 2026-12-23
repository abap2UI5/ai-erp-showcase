" The backend of the MM scanner process under ABAP Unit, against the mock of
" business-api: plant 1000 with the storage locations 0001 and 0002, the
" user parameters WRK 1000 and LAG 0001 of the sample user, P-100 with 120
" PC and V-500 with 310 PC unrestricted in 0001, P-200 only in 0002, C-200
" managed in batches.

CLASS ltcl_backend DEFINITION FINAL FOR TESTING RISK LEVEL HARMLESS DURATION SHORT.

  PRIVATE SECTION.
    " an attempt id as the app draws it: 32 characters
    CONSTANTS c_attempt   TYPE string VALUE `0A1B2C3D4E5F60718293A4B5C6D7E8F9`.
    CONSTANTS c_attempt_2 TYPE string VALUE `0A1B2C3D4E5F6071FFFFFFFFFFFFFFFF`.

    DATA mo_cut     TYPE REF TO zcerp_cl_mm_mob_backend.
    DATA mo_backend TYPE REF TO z2ui5_if_mob_mm_backend.

    METHODS setup.
    METHODS setup_read       FOR TESTING RAISING cx_static_check.
    METHODS not_set_up       FOR TESTING RAISING cx_static_check.
    METHODS sloc_exists      FOR TESTING RAISING cx_static_check.
    METHODS stock_read       FOR TESTING RAISING cx_static_check.
    METHODS batch_refused    FOR TESTING RAISING cx_static_check.
    METHODS transfer         FOR TESTING RAISING cx_static_check.
    METHODS posted_twice     FOR TESTING RAISING cx_static_check.
    METHODS transfer_refused FOR TESTING RAISING cx_static_check.
    METHODS lookup           FOR TESTING RAISING cx_static_check.

    METHODS documents
      RETURNING
        VALUE(result) TYPE i.

    " the transfer refused, and nothing posted
    METHODS assert_refused
      IMPORTING
        iv_dest TYPE string
        it_item TYPE z2ui5_if_mob_mm_backend=>ty_t_item.

ENDCLASS.


CLASS ltcl_backend IMPLEMENTATION.

  METHOD setup.

    zabaputil_cl_bus_mock=>reset( ).
    mo_cut = NEW zcerp_cl_mm_mob_backend( ).
    mo_backend = mo_cut.

  ENDMETHOD.

  METHOD documents.

    result = lines( zabaputil_cl_bus_mock=>mm_get( )-t_mkpf ).

  ENDMETHOD.

  METHOD setup_read.

    cl_abap_unit_assert=>assert_equals( exp = VALUE z2ui5_if_mob_mm_backend=>ty_s_setup( plant       = `1000`
                                                                                        source_sloc = `0001` )
                                        act = mo_backend->setup_read( ) ).

  ENDMETHOD.

  METHOD not_set_up.

    TYPES:
      BEGIN OF ty_s_param,
        parid TYPE c LENGTH 20,
        parva TYPE c LENGTH 18,
      END OF ty_s_param.
    DATA lt_param TYPE STANDARD TABLE OF ty_s_param WITH EMPTY KEY.

    DATA(lv_count) = documents( ).
    " a user with a plant but no storage location
    INSERT VALUE #( parid = 'WRK' parva = '1000' ) INTO TABLE lt_param.
    zabaputil_cl_bus_factory=>ca_user( )->change_parameters( it_parameter = lt_param ).

    TRY.
        mo_backend->setup_read( ).
        cl_abap_unit_assert=>fail( `set up without a storage location` ).
      CATCH z2ui5_cx_mob_error INTO DATA(lx_error).
        cl_abap_unit_assert=>assert_char_cp( exp = `*LAG*`
                                             act = lx_error->get_text( ) ).
    ENDTRY.
    TRY.
        mo_backend->transfer_post( iv_dest_sloc = `0002`
                                   it_item      = VALUE #( ( product = `P-100` quantity = `1` unit = `PC` ) )
                                   iv_attempt   = c_attempt ).
        cl_abap_unit_assert=>fail( `posted without a storage location` ).
      CATCH z2ui5_cx_mob_error ##NO_HANDLER.
    ENDTRY.
    cl_abap_unit_assert=>assert_equals( exp = lv_count
                                        act = documents( ) ).

  ENDMETHOD.

  METHOD sloc_exists.

    cl_abap_unit_assert=>assert_true( mo_backend->sloc_exists( `0002` ) ).
    cl_abap_unit_assert=>assert_true( mo_backend->sloc_exists( ` 0001 ` ) ).
    cl_abap_unit_assert=>assert_false( mo_backend->sloc_exists( `0003` ) ).
    cl_abap_unit_assert=>assert_false( mo_backend->sloc_exists( `` ) ).
    cl_abap_unit_assert=>assert_false( mo_backend->sloc_exists( `00020` ) ).

  ENDMETHOD.

  METHOD stock_read.

    DATA(ls_stock) = mo_backend->stock_read( `p-100` ).
    cl_abap_unit_assert=>assert_equals( exp = `P-100`
                                        act = ls_stock-product ).
    cl_abap_unit_assert=>assert_equals( exp = `120`
                                        act = ls_stock-quantity ).
    cl_abap_unit_assert=>assert_equals( exp = `PC`
                                        act = ls_stock-unit ).

    " kept in the plant, but nothing in the storage location the goods
    " come from
    ls_stock = mo_backend->stock_read( `P-200` ).
    cl_abap_unit_assert=>assert_equals( exp = `P-200`
                                        act = ls_stock-product ).
    cl_abap_unit_assert=>assert_equals( exp = `0`
                                        act = ls_stock-quantity ).

    " not known
    cl_abap_unit_assert=>assert_initial( mo_backend->stock_read( `NO-SUCH` ) ).
    cl_abap_unit_assert=>assert_initial( mo_backend->stock_read( `` ) ).

  ENDMETHOD.

  METHOD batch_refused.

    TRY.
        mo_backend->stock_read( `C-200` ).
        cl_abap_unit_assert=>fail( `a material managed in batches is taken` ).
      CATCH z2ui5_cx_mob_error INTO DATA(lx_error).
        cl_abap_unit_assert=>assert_char_cp( exp = `*batches*`
                                             act = lx_error->get_text( ) ).
    ENDTRY.

  ENDMETHOD.

  METHOD transfer.

    DATA(lv_count) = documents( ).
    DATA(lv_document) = mo_backend->transfer_post(
                            iv_dest_sloc = `0002`
                            it_item      = VALUE #( ( product = `P-100` quantity = `5` unit = `PC` )
                                                    ( product = `V-500` quantity = `2.5` unit = `PC` ) )
                            iv_attempt   = c_attempt ).
    cl_abap_unit_assert=>assert_not_initial( lv_document ).
    cl_abap_unit_assert=>assert_equals( exp = lv_count + 1
                                        act = documents( ) ).
    " one document with an item per line, movement 311 to 0002
    DATA(lt_mseg) = zabaputil_cl_bus_mock=>mm_get( )-t_mseg.
    DELETE lt_mseg WHERE mblnr <> lv_document.
    cl_abap_unit_assert=>assert_equals( exp = 2
                                        act = lines( lt_mseg ) ).
    LOOP AT lt_mseg INTO DATA(ls_mseg).
      cl_abap_unit_assert=>assert_equals( exp = `311`
                                          act = condense( ls_mseg-bwart ) ).
      cl_abap_unit_assert=>assert_equals( exp = `0002`
                                          act = condense( ls_mseg-umlgo ) ).
    ENDLOOP.

    cl_abap_unit_assert=>assert_equals( exp = `115`
                                        act = mo_backend->stock_read( `P-100` )-quantity ).
    cl_abap_unit_assert=>assert_equals( exp = `307.5`
                                        act = mo_backend->stock_read( `V-500` )-quantity ).

  ENDMETHOD.

  METHOD posted_twice.

    DATA(lt_item) = VALUE z2ui5_if_mob_mm_backend=>ty_t_item( ( product = `P-100` quantity = `5` unit = `PC` ) ).
    DATA(lv_document) = mo_backend->transfer_post( iv_dest_sloc = `0002`
                                                   it_item      = lt_item
                                                   iv_attempt   = c_attempt ).
    DATA(lv_count) = documents( ).

    " the same attempt again: its document, nothing posted
    cl_abap_unit_assert=>assert_equals( exp = lv_document
                                        act = mo_backend->transfer_post( iv_dest_sloc = `0002`
                                                                         it_item      = lt_item
                                                                         iv_attempt   = to_lower( c_attempt ) ) ).
    cl_abap_unit_assert=>assert_equals( exp = lv_count
                                        act = documents( ) ).
    cl_abap_unit_assert=>assert_equals( exp = `115`
                                        act = mo_backend->stock_read( `P-100` )-quantity ).

    " another attempt - with the same reference - is posted anew
    DATA(lv_second) = mo_backend->transfer_post( iv_dest_sloc = `0002`
                                                 it_item      = lt_item
                                                 iv_attempt   = c_attempt_2 ).
    cl_abap_unit_assert=>assert_differs( exp = lv_document
                                         act = lv_second ).
    cl_abap_unit_assert=>assert_equals( exp = `110`
                                        act = mo_backend->stock_read( `P-100` )-quantity ).

  ENDMETHOD.

  METHOD transfer_refused.

    DATA(lt_item) = VALUE z2ui5_if_mob_mm_backend=>ty_t_item( ( product = `P-100` quantity = `5` unit = `PC` ) ).

    " the storage location the goods come from, one the plant does not have,
    " no item
    assert_refused( iv_dest = `0001`
                    it_item = lt_item ).
    assert_refused( iv_dest = `0003`
                    it_item = lt_item ).
    assert_refused( iv_dest = `0002`
                    it_item = VALUE #( ) ).
    " more than there is - all items or none
    assert_refused( iv_dest = `0002`
                    it_item = VALUE #( ( product = `V-500` quantity = `1` unit = `PC` )
                                       ( product = `P-100` quantity = `500` unit = `PC` ) ) ).
    " a material managed in batches, without a batch
    assert_refused( iv_dest = `0002`
                    it_item = VALUE #( ( product = `C-200` quantity = `1` unit = `KG` ) ) ).

    cl_abap_unit_assert=>assert_equals( exp = `120`
                                        act = mo_backend->stock_read( `P-100` )-quantity ).
    cl_abap_unit_assert=>assert_equals( exp = `310`
                                        act = mo_backend->stock_read( `V-500` )-quantity ).

  ENDMETHOD.

  METHOD assert_refused.

    DATA(lv_count) = documents( ).
    TRY.
        mo_backend->transfer_post( iv_dest_sloc = iv_dest
                                   it_item      = it_item
                                   iv_attempt   = c_attempt ).
        cl_abap_unit_assert=>fail( |the transfer to { iv_dest } is posted| ).
      CATCH z2ui5_cx_mob_error INTO DATA(lx_error).
        cl_abap_unit_assert=>assert_not_initial( lx_error->get_text( ) ).
    ENDTRY.
    cl_abap_unit_assert=>assert_equals( exp = lv_count
                                        act = documents( ) ).

  ENDMETHOD.

  METHOD lookup.

    cl_abap_unit_assert=>assert_equals( exp = VALUE string_table( ( `P-100` ) ( `v-500` ) )
                                        act = mo_cut->find_products( VALUE #( ( `P-100` ) ( `v-500` ) ( `NO-SUCH` ) ( `` ) ) ) ).
    cl_abap_unit_assert=>assert_initial( mo_cut->find_products( VALUE #( ) ) ).

  ENDMETHOD.

ENDCLASS.
