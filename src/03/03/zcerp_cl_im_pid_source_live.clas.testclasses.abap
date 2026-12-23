" The live source of the physical inventory documents under ABAP Unit,
" against the mock of business-api: the same calls as on a system, answered
" by the documents of plant 1000 of the sample data - 104 in counting, 105
" posted, 106 counted with its differences open.

CLASS ltcl_mock DEFINITION FINAL FOR TESTING RISK LEVEL HARMLESS DURATION SHORT.

  PRIVATE SECTION.

    DATA mo_source TYPE REF TO zcerp_if_im_pid_source.
    DATA mv_today  TYPE d.

    METHODS setup.
    METHODS documents
      IMPORTING
        status        TYPE string OPTIONAL
      RETURNING
        VALUE(result) TYPE zcerp_if_im_pid_source=>ty_t_document.

    METHODS by_status      FOR TESTING RAISING cx_static_check.
    METHODS status_filter  FOR TESTING RAISING cx_static_check.
    METHODS items          FOR TESTING RAISING cx_static_check.
    METHODS items_unknown  FOR TESTING RAISING cx_static_check.
    METHODS stock          FOR TESTING RAISING cx_static_check.
    METHODS create         FOR TESTING RAISING cx_static_check.
    METHODS create_error   FOR TESTING RAISING cx_static_check.
    METHODS post           FOR TESTING RAISING cx_static_check.

ENDCLASS.


CLASS ltcl_mock IMPLEMENTATION.

  METHOD setup.

    zabaputil_cl_bus_mock=>reset( ).
    mo_source = NEW zcerp_cl_im_pid_source_live( ).
    mv_today = zabaputil_cl_util_util_context=>time_get_utc_now( )-date.

  ENDMETHOD.

  METHOD documents.

    mo_source->documents_read( EXPORTING filter    = VALUE #( plant  = VALUE #( ( sign = `I` option = `EQ` low = `1000` ) )
                                                              status = status )
                               IMPORTING documents = result ).

  ENDMETHOD.

  METHOD by_status.

    DATA(lt_document) = documents( ).
    cl_abap_unit_assert=>assert_equals( exp = zcerp_if_im_pid_source=>cs_status-counting
                                        act = VALUE #( lt_document[ document = `100000104` ]-status OPTIONAL ) ).
    cl_abap_unit_assert=>assert_equals( exp = zcerp_if_im_pid_source=>cs_status-posted
                                        act = VALUE #( lt_document[ document = `100000105` ]-status OPTIONAL ) ).
    DATA(ls_106) = VALUE #( lt_document[ document = `100000106` ] OPTIONAL ).
    cl_abap_unit_assert=>assert_equals( exp = zcerp_if_im_pid_source=>cs_status-counted
                                        act = ls_106-status ).
    cl_abap_unit_assert=>assert_equals( exp = 4
                                        act = ls_106-items ).
    cl_abap_unit_assert=>assert_equals( exp = 4
                                        act = ls_106-counted ).
    cl_abap_unit_assert=>assert_equals( exp = `0002`
                                        act = ls_106-location ).
    cl_abap_unit_assert=>assert_equals( exp = `Hall 2`
                                        act = ls_106-reference ).

  ENDMETHOD.

  METHOD status_filter.

    DATA(lt_document) = documents( zcerp_if_im_pid_source=>cs_status-counted ).
    cl_abap_unit_assert=>assert_not_initial( lt_document ).
    LOOP AT lt_document INTO DATA(ls_document).
      cl_abap_unit_assert=>assert_equals( exp = zcerp_if_im_pid_source=>cs_status-counted
                                          act = ls_document-status ).
    ENDLOOP.

  ENDMETHOD.

  METHOD items.

    DATA(lt_document) = documents( ).
    DATA(ls_106) = VALUE #( lt_document[ document = `100000106` ] OPTIONAL ).

    mo_source->items_read( EXPORTING document = ls_106-document
                                     year     = ls_106-year
                           IMPORTING items    = DATA(lt_item)
                                     messages = DATA(lt_message) ).
    cl_abap_unit_assert=>assert_initial( lt_message ).
    cl_abap_unit_assert=>assert_equals( exp = 4
                                        act = lines( lt_item ) ).
    DATA(ls_p100) = VALUE #( lt_item[ material = `P-100` ] OPTIONAL ).
    cl_abap_unit_assert=>assert_equals( exp = 35
                                        act = ls_p100-book ).
    cl_abap_unit_assert=>assert_equals( exp = 33
                                        act = ls_p100-counted_qty ).
    cl_abap_unit_assert=>assert_equals( exp = 185
                                        act = ls_p100-price ).
    cl_abap_unit_assert=>assert_true( ls_p100-counted ).
    cl_abap_unit_assert=>assert_false( ls_p100-posted ).
    cl_abap_unit_assert=>assert_not_initial( ls_p100-description ).
    " 12.50 per 100 pieces
    cl_abap_unit_assert=>assert_equals( exp = '0.125'
                                        act = VALUE #( lt_item[ material = `P-200` ]-price OPTIONAL ) ).

  ENDMETHOD.

  METHOD items_unknown.

    mo_source->items_read( EXPORTING document = `999`
                                     year     = `1999`
                           IMPORTING items    = DATA(lt_item)
                                     messages = DATA(lt_message) ).
    cl_abap_unit_assert=>assert_initial( lt_item ).
    cl_abap_unit_assert=>assert_not_initial( lt_message ).

  ENDMETHOD.

  METHOD stock.

    mo_source->stock_read( EXPORTING plant    = `1000`
                                     location = `0002`
                           IMPORTING stock    = DATA(lt_stock)
                                     messages = DATA(lt_message) ).
    cl_abap_unit_assert=>assert_initial( lt_message ).
    cl_abap_unit_assert=>assert_equals( exp = 210
                                        act = VALUE #( lt_stock[ material = `P-200` ]-unrestricted OPTIONAL ) ).
    " the consignment stock of R-300 is not the plant's own
    cl_abap_unit_assert=>assert_equals( exp = 640
                                        act = VALUE #( lt_stock[ material = `R-300` ]-unrestricted OPTIONAL ) ).

  ENDMETHOD.

  METHOD create.

    mo_source->create( EXPORTING header   = VALUE #( plant = `1000` location = `0001` planned = mv_today
                                                     reference = `Spot check` )
                                 items    = VALUE #( ( material = `P-100` ) ( material = `C-200` batch = `B2024001` ) )
                       IMPORTING document = DATA(lv_document)
                                 year     = DATA(lv_year)
                                 is_error = DATA(lv_error)
                                 messages = DATA(lt_message) ).
    cl_abap_unit_assert=>assert_false( act = lv_error
                                       msg = concat_lines_of( lt_message ) ).
    cl_abap_unit_assert=>assert_not_initial( lv_document ).

    DATA(lt_document) = documents( ).
    DATA(ls_new) = VALUE #( lt_document[ document = lv_document year = lv_year ] OPTIONAL ).
    cl_abap_unit_assert=>assert_equals( exp = zcerp_if_im_pid_source=>cs_status-open
                                        act = ls_new-status ).
    cl_abap_unit_assert=>assert_equals( exp = 2
                                        act = ls_new-items ).

    " the book quantity is the stock now
    mo_source->items_read( EXPORTING document = lv_document
                                     year     = lv_year
                           IMPORTING items    = DATA(lt_item) ).
    cl_abap_unit_assert=>assert_equals( exp = 120
                                        act = VALUE #( lt_item[ material = `P-100` ]-book OPTIONAL ) ).

  ENDMETHOD.

  METHOD create_error.

    mo_source->create( EXPORTING header   = VALUE #( plant = `1000` )
                                 items    = VALUE #( ( material = `P-100` ) )
                       IMPORTING document = DATA(lv_document)
                                 is_error = DATA(lv_error)
                                 messages = DATA(lt_message) ).
    cl_abap_unit_assert=>assert_true( lv_error ).
    cl_abap_unit_assert=>assert_initial( lv_document ).
    cl_abap_unit_assert=>assert_not_initial( lt_message ).

  ENDMETHOD.

  METHOD post.

    DATA(lt_document) = documents( ).
    DATA(ls_106) = VALUE #( lt_document[ document = `100000106` ] OPTIONAL ).

    mo_source->post( EXPORTING document = ls_106-document
                               year     = ls_106-year
                               date     = mv_today
                     IMPORTING mat_doc  = DATA(lv_mat_doc)
                               is_error = DATA(lv_error)
                               messages = DATA(lt_message) ).
    cl_abap_unit_assert=>assert_false( act = lv_error
                                       msg = concat_lines_of( lt_message ) ).
    cl_abap_unit_assert=>assert_not_initial( lv_mat_doc ).

    lt_document = documents( ).
    cl_abap_unit_assert=>assert_equals( exp = zcerp_if_im_pid_source=>cs_status-posted
                                        act = VALUE #( lt_document[ document = `100000106` ]-status OPTIONAL ) ).

    " once only
    mo_source->post( EXPORTING document = ls_106-document
                               year     = ls_106-year
                               date     = mv_today
                     IMPORTING is_error = lv_error ).
    cl_abap_unit_assert=>assert_true( lv_error ).

  ENDMETHOD.

ENDCLASS.
