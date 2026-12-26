" What the count decides before it saves, under ABAP Unit. The screen itself
" is run on the test backend, not here.

CLASS ltcl_app DEFINITION FINAL FOR TESTING RISK LEVEL HARMLESS DURATION SHORT.

  PRIVATE SECTION.

    METHODS items
      RETURNING
        VALUE(result) TYPE zcerp_cl_im_cnt_app=>ty_t_work.

    METHODS document_with_year   FOR TESTING RAISING cx_static_check.
    METHODS document_alone       FOR TESTING RAISING cx_static_check.
    METHODS find_by_material     FOR TESTING RAISING cx_static_check.
    METHODS find_by_batch        FOR TESTING RAISING cx_static_check.
    METHODS find_needs_batch     FOR TESTING RAISING cx_static_check.
    METHODS find_not_there       FOR TESTING RAISING cx_static_check.
    METHODS progress_counted     FOR TESTING RAISING cx_static_check.
    METHODS check_ok             FOR TESTING RAISING cx_static_check.
    METHODS check_zero_quantity  FOR TESTING RAISING cx_static_check.
    METHODS check_serials        FOR TESTING RAISING cx_static_check.

ENDCLASS.


CLASS ltcl_app IMPLEMENTATION.

  METHOD items.

    result = VALUE #(
        ( item = `001` material = `P-100` unit = `ST` quantity = 12 counted = abap_true )
        ( item = `002` material = `C-200` batch = `B2024001` unit = `KG` )
        ( item = `003` material = `C-200` batch = `B2024002` unit = `KG` zero = abap_true counted = abap_true )
        ( item = `004` material = `M-700` unit = `ST` serial_required = abap_true ) ).

  ENDMETHOD.

  METHOD document_with_year.

    zcerp_cl_im_cnt_app=>document_parse( EXPORTING val      = ` 0100000101/2026 `
                                         IMPORTING document = DATA(lv_document)
                                                   year     = DATA(lv_year) ).
    cl_abap_unit_assert=>assert_equals( exp = `100000101`
                                        act = lv_document ).
    cl_abap_unit_assert=>assert_equals( exp = `2026`
                                        act = lv_year ).

  ENDMETHOD.

  METHOD document_alone.

    zcerp_cl_im_cnt_app=>document_parse( EXPORTING val      = `100000*`
                                         IMPORTING document = DATA(lv_document)
                                                   year     = DATA(lv_year) ).
    cl_abap_unit_assert=>assert_equals( exp = `100000*`
                                        act = lv_document ).
    cl_abap_unit_assert=>assert_initial( lv_year ).

    " a year that is none is dropped
    zcerp_cl_im_cnt_app=>document_parse( EXPORTING val      = `100000101/26`
                                         IMPORTING year     = lv_year ).
    cl_abap_unit_assert=>assert_initial( lv_year ).

  ENDMETHOD.

  METHOD find_by_material.

    cl_abap_unit_assert=>assert_equals( exp = 1
                                        act = zcerp_cl_im_cnt_app=>item_find( items    = items( )
                                                                              material = ` p-100` ) ).

  ENDMETHOD.

  METHOD find_by_batch.

    cl_abap_unit_assert=>assert_equals( exp = 3
                                        act = zcerp_cl_im_cnt_app=>item_find( items    = items( )
                                                                              material = `C-200`
                                                                              batch    = `b2024002` ) ).

  ENDMETHOD.

  METHOD find_needs_batch.

    cl_abap_unit_assert=>assert_equals( exp = -1
                                        act = zcerp_cl_im_cnt_app=>item_find( items    = items( )
                                                                              material = `C-200` ) ).

  ENDMETHOD.

  METHOD find_not_there.

    cl_abap_unit_assert=>assert_equals( exp = 0
                                        act = zcerp_cl_im_cnt_app=>item_find( items    = items( )
                                                                              material = `S-400` ) ).
    " the material is there, the batch is not
    cl_abap_unit_assert=>assert_equals( exp = 0
                                        act = zcerp_cl_im_cnt_app=>item_find( items    = items( )
                                                                              material = `C-200`
                                                                              batch    = `B9` ) ).

  ENDMETHOD.

  METHOD progress_counted.

    zcerp_cl_im_cnt_app=>progress_of( EXPORTING items   = items( )
                                      IMPORTING counted = DATA(lv_counted)
                                                total   = DATA(lv_total) ).
    cl_abap_unit_assert=>assert_equals( exp = 2
                                        act = lv_counted ).
    cl_abap_unit_assert=>assert_equals( exp = 4
                                        act = lv_total ).

  ENDMETHOD.

  METHOD check_ok.

    cl_abap_unit_assert=>assert_initial( zcerp_cl_im_cnt_app=>count_check( items( ) ) ).

  ENDMETHOD.

  METHOD check_zero_quantity.

    DATA(lt_item) = items( ).
    lt_item[ 3 ]-quantity = 5.
    cl_abap_unit_assert=>assert_equals( exp = 1
                                        act = lines( zcerp_cl_im_cnt_app=>count_check( lt_item ) ) ).

  ENDMETHOD.

  METHOD check_serials.

    DATA(lt_item) = items( ).
    lt_item[ 4 ]-quantity = 2.
    lt_item[ 4 ]-counted  = abap_true.
    lt_item[ 4 ]-serials  = VALUE #( ( `SN-1001` ) ).
    DATA(lt_message) = zcerp_cl_im_cnt_app=>count_check( lt_item ).
    cl_abap_unit_assert=>assert_equals( exp = `Item 004 M-700: 1 serial numbers for the quantity 2.`
                                        act = lt_message[ 1 ] ).

    lt_item[ 4 ]-serials = VALUE #( ( `SN-1001` ) ( `SN-1002` ) ).
    cl_abap_unit_assert=>assert_initial( zcerp_cl_im_cnt_app=>count_check( lt_item ) ).

    " a serial item counted as zero needs none
    lt_item[ 4 ]-zero     = abap_true.
    lt_item[ 4 ]-quantity = 0.
    CLEAR lt_item[ 4 ]-serials.
    cl_abap_unit_assert=>assert_initial( zcerp_cl_im_cnt_app=>count_check( lt_item ) ).

  ENDMETHOD.

ENDCLASS.
