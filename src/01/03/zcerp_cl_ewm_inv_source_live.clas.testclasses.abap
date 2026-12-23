" The live source of the physical inventory copy against the mock of
" business-api: the same class, the same calls as on a system - only the
" factory of business-api returns its mock with two sample documents, and
" a copy is a new document there.

CLASS ltcl_mock DEFINITION FINAL FOR TESTING RISK LEVEL HARMLESS DURATION SHORT.

  PRIVATE SECTION.
    DATA mo_source TYPE REF TO zcerp_if_ewm_inv_source.
    DATA mv_year   TYPE string.

    METHODS setup.

    METHODS read_document      FOR TESTING RAISING cx_static_check.
    METHODS read_leading_zeros FOR TESTING RAISING cx_static_check.
    METHODS read_unknown       FOR TESTING RAISING cx_static_check.
    METHODS copy_document      FOR TESTING RAISING cx_static_check.
    METHODS copy_twice         FOR TESTING RAISING cx_static_check.
    METHODS copy_of_a_copy     FOR TESTING RAISING cx_static_check.
    METHODS copy_unknown       FOR TESTING RAISING cx_static_check.

ENDCLASS.


CLASS ltcl_mock IMPLEMENTATION.

  METHOD setup.

    zabaputil_cl_bus_mock=>reset( ).
    mo_source = NEW zcerp_cl_ewm_inv_source_live( ).
    " the sample documents are of this year
    DATA(ls_now) = zabaputil_cl_util_util_context=>time_get_utc_now( ).
    mv_year = ls_now-date(4).

  ENDMETHOD.

  METHOD read_document.

    mo_source->document_read( EXPORTING document = zabaputil_cl_bus_mock=>sample_start( `EWM_INVENTORY_DOCUMENT` )
                                        year     = mv_year
                              IMPORTING header   = DATA(ls_header)
                                        items    = DATA(lt_items)
                                        failed   = DATA(lv_failed)
                                        messages = DATA(lt_messages) ).

    cl_abap_unit_assert=>assert_false( lv_failed ).
    cl_abap_unit_assert=>assert_initial( lt_messages ).
    cl_abap_unit_assert=>assert_equals( exp = `100000101`
                                        act = ls_header-document ).
    cl_abap_unit_assert=>assert_equals( exp = mv_year
                                        act = ls_header-year ).
    cl_abap_unit_assert=>assert_equals( exp = `1000`
                                        act = ls_header-plant ).
    cl_abap_unit_assert=>assert_equals( exp = `0001`
                                        act = ls_header-location ).
    cl_abap_unit_assert=>assert_equals( exp = `INV-A`
                                        act = ls_header-inventory_number ).
    cl_abap_unit_assert=>assert_equals( exp = `Hall 1`
                                        act = ls_header-reference ).
    cl_abap_unit_assert=>assert_false( ls_header-posting_block ).
    cl_abap_unit_assert=>assert_equals( exp = 3
                                        act = lines( lt_items ) ).
    cl_abap_unit_assert=>assert_equals( exp = `1`
                                        act = lt_items[ 1 ]-item ).
    cl_abap_unit_assert=>assert_equals( exp = `P-100`
                                        act = lt_items[ 1 ]-material ).
    cl_abap_unit_assert=>assert_equals( exp = `PC`
                                        act = lt_items[ 1 ]-unit ).
    cl_abap_unit_assert=>assert_equals( exp = `B2024001`
                                        act = lt_items[ 2 ]-batch ).
    cl_abap_unit_assert=>assert_equals( exp = `2`
                                        act = lt_items[ 3 ]-stock_type ).
    " an item of own stock names no sales order
    cl_abap_unit_assert=>assert_initial( lt_items[ 1 ]-sales_order ).
    cl_abap_unit_assert=>assert_initial( lt_items[ 1 ]-sales_item ).

  ENDMETHOD.

  METHOD read_leading_zeros.

    mo_source->document_read( EXPORTING document = ` 0100000102 `
                                        year     = mv_year
                              IMPORTING header   = DATA(ls_header)
                                        items    = DATA(lt_items) ).

    cl_abap_unit_assert=>assert_equals( exp = `100000102`
                                        act = ls_header-document ).
    cl_abap_unit_assert=>assert_true( ls_header-posting_block ).
    cl_abap_unit_assert=>assert_equals( exp = `4711`
                                        act = lt_items[ 1 ]-sales_order ).
    cl_abap_unit_assert=>assert_equals( exp = `10`
                                        act = lt_items[ 1 ]-sales_item ).

  ENDMETHOD.

  METHOD read_unknown.

    mo_source->document_read( EXPORTING document = `999`
                                        year     = mv_year
                              IMPORTING header   = DATA(ls_header)
                                        items    = DATA(lt_items)
                                        failed   = DATA(lv_failed)
                                        messages = DATA(lt_messages) ).

    cl_abap_unit_assert=>assert_true( lv_failed ).
    cl_abap_unit_assert=>assert_initial( ls_header ).
    cl_abap_unit_assert=>assert_initial( lt_items ).
    cl_abap_unit_assert=>assert_equals( exp = `E`
                                        act = lt_messages[ 1 ]-type ).
    cl_abap_unit_assert=>assert_not_initial( lt_messages[ 1 ]-text ).

  ENDMETHOD.

  METHOD copy_document.

    mo_source->document_copy( EXPORTING document     = `100000102`
                                        year         = mv_year
                              IMPORTING new_document = DATA(lv_new)
                                        new_year     = DATA(lv_new_year)
                                        failed       = DATA(lv_failed)
                                        messages     = DATA(lt_messages) ).

    cl_abap_unit_assert=>assert_false( lv_failed ).
    cl_abap_unit_assert=>assert_equals( exp = `100000201`
                                        act = lv_new ).
    cl_abap_unit_assert=>assert_equals( exp = mv_year
                                        act = lv_new_year ).
    cl_abap_unit_assert=>assert_equals( exp = `S`
                                        act = lt_messages[ 1 ]-type ).

    " the copy has the header and the items of the original - read by another
    " instance, as in the next roundtrip
    mo_source = NEW zcerp_cl_ewm_inv_source_live( ).
    mo_source->document_read( EXPORTING document = lv_new
                                        year     = lv_new_year
                              IMPORTING header   = DATA(ls_header)
                                        items    = DATA(lt_items)
                                        failed   = lv_failed ).

    cl_abap_unit_assert=>assert_false( lv_failed ).
    cl_abap_unit_assert=>assert_equals( exp = `1000`
                                        act = ls_header-plant ).
    cl_abap_unit_assert=>assert_equals( exp = `0002`
                                        act = ls_header-location ).
    cl_abap_unit_assert=>assert_equals( exp = `E`
                                        act = ls_header-special_stock ).
    cl_abap_unit_assert=>assert_true( ls_header-posting_block ).
    cl_abap_unit_assert=>assert_true( ls_header-book_frozen ).
    cl_abap_unit_assert=>assert_equals( exp = 1
                                        act = lines( lt_items ) ).
    cl_abap_unit_assert=>assert_equals( exp = `S-400`
                                        act = lt_items[ 1 ]-material ).
    cl_abap_unit_assert=>assert_equals( exp = `PC`
                                        act = lt_items[ 1 ]-unit ).
    cl_abap_unit_assert=>assert_equals( exp = `4711`
                                        act = lt_items[ 1 ]-sales_order ).
    cl_abap_unit_assert=>assert_equals( exp = `10`
                                        act = lt_items[ 1 ]-sales_item ).

    " the original is as it was
    mo_source->document_read( EXPORTING document = `100000102`
                                        year     = mv_year
                              IMPORTING items    = lt_items ).
    cl_abap_unit_assert=>assert_equals( exp = 1
                                        act = lines( lt_items ) ).

  ENDMETHOD.

  METHOD copy_twice.

    mo_source->document_copy( EXPORTING document     = `100000101`
                                        year         = mv_year
                              IMPORTING new_document = DATA(lv_first) ).
    mo_source->document_copy( EXPORTING document     = `100000101`
                                        year         = mv_year
                              IMPORTING new_document = DATA(lv_second) ).

    cl_abap_unit_assert=>assert_not_initial( lv_first ).
    cl_abap_unit_assert=>assert_not_initial( lv_second ).
    cl_abap_unit_assert=>assert_differs( exp = lv_first
                                         act = lv_second ).

  ENDMETHOD.

  METHOD copy_of_a_copy.

    " a copy is a document like any other: with its batches and stock types, and it can be copied again
    mo_source->document_copy( EXPORTING document     = `100000101`
                                        year         = mv_year
                              IMPORTING new_document = DATA(lv_first)
                                        new_year     = DATA(lv_year) ).
    mo_source->document_copy( EXPORTING document     = lv_first
                                        year         = lv_year
                              IMPORTING new_document = DATA(lv_second)
                                        failed       = DATA(lv_failed) ).
    cl_abap_unit_assert=>assert_false( lv_failed ).

    mo_source->document_read( EXPORTING document = lv_second
                                        year     = lv_year
                              IMPORTING header   = DATA(ls_header)
                                        items    = DATA(lt_items) ).
    cl_abap_unit_assert=>assert_equals( exp = `INV-A`
                                        act = ls_header-inventory_number ).
    cl_abap_unit_assert=>assert_equals( exp = `Hall 1`
                                        act = ls_header-reference ).
    cl_abap_unit_assert=>assert_equals( exp = 3
                                        act = lines( lt_items ) ).
    cl_abap_unit_assert=>assert_equals( exp = `C-200`
                                        act = lt_items[ 3 ]-material ).
    cl_abap_unit_assert=>assert_equals( exp = `B2024002`
                                        act = lt_items[ 3 ]-batch ).
    cl_abap_unit_assert=>assert_equals( exp = `2`
                                        act = lt_items[ 3 ]-stock_type ).
    cl_abap_unit_assert=>assert_equals( exp = `KG`
                                        act = lt_items[ 3 ]-unit ).

  ENDMETHOD.

  METHOD copy_unknown.

    mo_source->document_copy( EXPORTING document     = `999`
                                        year         = mv_year
                              IMPORTING new_document = DATA(lv_new)
                                        failed       = DATA(lv_failed)
                                        messages     = DATA(lt_messages) ).

    cl_abap_unit_assert=>assert_true( lv_failed ).
    cl_abap_unit_assert=>assert_initial( lv_new ).
    cl_abap_unit_assert=>assert_not_initial( lt_messages ).

  ENDMETHOD.

ENDCLASS.
