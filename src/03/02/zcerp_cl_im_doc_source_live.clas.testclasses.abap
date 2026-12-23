" The live source of the material documents under ABAP Unit, against the
" mock of business-api: the same calls as on a system, answered by the
" documents of plant 1000 of the sample data - nine of them in the nine
" days before today, 4900000091 the oldest.

CLASS ltcl_mock DEFINITION FINAL FOR TESTING RISK LEVEL HARMLESS DURATION SHORT.

  PRIVATE SECTION.

    DATA mo_source TYPE REF TO zcerp_if_im_doc_source.
    DATA mv_today  TYPE d.

    METHODS setup.
    "! The documents of the storage location 0001 and 0002 of plant 1000
    "! of the last ten days
    METHODS recent
      RETURNING
        VALUE(result) TYPE zcerp_if_im_doc_source=>ty_t_document.

    METHODS needs_a_filter    FOR TESTING RAISING cx_static_check.
    METHODS by_date_and_plant FOR TESTING RAISING cx_static_check.
    METHODS by_material       FOR TESTING RAISING cx_static_check.
    METHODS by_user           FOR TESTING RAISING cx_static_check.
    METHODS one_document      FOR TESTING RAISING cx_static_check.
    METHODS items             FOR TESTING RAISING cx_static_check.
    METHODS items_unknown     FOR TESTING RAISING cx_static_check.
    METHODS cancel            FOR TESTING RAISING cx_static_check.
    METHODS cancel_twice      FOR TESTING RAISING cx_static_check.

ENDCLASS.


CLASS ltcl_mock IMPLEMENTATION.

  METHOD setup.

    zabaputil_cl_bus_mock=>reset( ).
    mo_source = NEW zcerp_cl_im_doc_source_live( ).
    mv_today = zabaputil_cl_util_util_context=>time_get_utc_now( )-date.

  ENDMETHOD.

  METHOD recent.

    mo_source->documents_read( EXPORTING filter    = VALUE #( plant     = VALUE #( ( sign = `I` option = `EQ` low = `1000` ) )
                                                              date_from = CONV d( mv_today - 10 )
                                                              date_to   = mv_today )
                               IMPORTING documents = DATA(lt_document) ).
    LOOP AT lt_document INTO DATA(ls_document) WHERE document CP `49*`.
      INSERT ls_document INTO TABLE result.
    ENDLOOP.

  ENDMETHOD.

  METHOD needs_a_filter.

    mo_source->documents_read( EXPORTING filter    = VALUE #( )
                               IMPORTING documents = DATA(lt_document)
                                         messages  = DATA(lt_message) ).
    cl_abap_unit_assert=>assert_initial( lt_document ).
    cl_abap_unit_assert=>assert_not_initial( lt_message ).

  ENDMETHOD.

  METHOD by_date_and_plant.

    DATA(lt_document) = recent( ).
    cl_abap_unit_assert=>assert_equals( exp = 9
                                        act = lines( lt_document ) ).
    " the newest first
    cl_abap_unit_assert=>assert_equals( exp = `4900000099`
                                        act = lt_document[ 1 ]-document ).
    cl_abap_unit_assert=>assert_equals( exp = `4900000091`
                                        act = lt_document[ 9 ]-document ).
    " the document with two items
    DATA(ls_two) = VALUE #( lt_document[ document = `4900000098` ] OPTIONAL ).
    cl_abap_unit_assert=>assert_equals( exp = 2
                                        act = ls_two-items ).
    cl_abap_unit_assert=>assert_equals( exp = `201`
                                        act = ls_two-movement_types ).
    cl_abap_unit_assert=>assert_equals( exp = `Maintenance hall 2`
                                        act = ls_two-text ).
    cl_abap_unit_assert=>assert_initial( ls_two-cancelled_by ).

  ENDMETHOD.

  METHOD by_material.

    mo_source->documents_read( EXPORTING filter    = VALUE #( material  = VALUE #( ( sign = `I` option = `EQ` low = `C-200` ) )
                                                              date_from = CONV d( mv_today - 10 ) )
                               IMPORTING documents = DATA(lt_document) ).
    " issue to an order, to quality, transfer
    cl_abap_unit_assert=>assert_equals( exp = 3
                                        act = lines( lt_document ) ).

    mo_source->documents_read( EXPORTING filter    = VALUE #( material      = VALUE #( ( sign = `I` option = `EQ` low = `C-200` ) )
                                                              movement_type = VALUE #( ( sign = `I` option = `EQ` low = `261` ) )
                                                              date_from     = CONV d( mv_today - 10 ) )
                               IMPORTING documents = lt_document ).
    cl_abap_unit_assert=>assert_equals( exp = 1
                                        act = lines( lt_document ) ).

  ENDMETHOD.

  METHOD by_user.

    mo_source->documents_read( EXPORTING filter    = VALUE #( plant     = VALUE #( ( sign = `I` option = `EQ` low = `1000` ) )
                                                              user      = VALUE #( ( sign = `I` option = `EQ` low = `SCHMIDT` ) )
                                                              date_from = CONV d( mv_today - 10 ) )
                               IMPORTING documents = DATA(lt_document) ).
    cl_abap_unit_assert=>assert_not_initial( lt_document ).
    LOOP AT lt_document INTO DATA(ls_document).
      cl_abap_unit_assert=>assert_equals( exp = `SCHMIDT`
                                          act = ls_document-user ).
    ENDLOOP.

  ENDMETHOD.

  METHOD one_document.

    DATA(lt_recent) = recent( ).
    DATA(ls_recent) = lt_recent[ 1 ].

    mo_source->documents_read( EXPORTING filter    = VALUE #( document = ls_recent-document
                                                              year     = ls_recent-year )
                               IMPORTING documents = DATA(lt_document) ).
    cl_abap_unit_assert=>assert_equals( exp = 1
                                        act = lines( lt_document ) ).
    cl_abap_unit_assert=>assert_equals( exp = ls_recent-posting_date
                                        act = lt_document[ 1 ]-posting_date ).

  ENDMETHOD.

  METHOD items.

    DATA(lt_recent) = recent( ).
    DATA(ls_two) = VALUE #( lt_recent[ document = `4900000098` ] OPTIONAL ).

    mo_source->items_read( EXPORTING document = ls_two-document
                                     year     = ls_two-year
                           IMPORTING items    = DATA(lt_item)
                                     messages = DATA(lt_message) ).
    cl_abap_unit_assert=>assert_initial( lt_message ).
    cl_abap_unit_assert=>assert_equals( exp = 2
                                        act = lines( lt_item ) ).
    DATA(ls_item) = lt_item[ 1 ].
    cl_abap_unit_assert=>assert_equals( exp = `R-300`
                                        act = ls_item-material ).
    cl_abap_unit_assert=>assert_equals( exp = 40
                                        act = ls_item-quantity ).
    cl_abap_unit_assert=>assert_equals( exp = `H`
                                        act = ls_item-sign ).
    cl_abap_unit_assert=>assert_not_initial( ls_item-description ).
    cl_abap_unit_assert=>assert_not_initial( ls_item-movement_text ).

  ENDMETHOD.

  METHOD items_unknown.

    mo_source->items_read( EXPORTING document = `1`
                                     year     = `1999`
                           IMPORTING items    = DATA(lt_item)
                                     messages = DATA(lt_message) ).
    cl_abap_unit_assert=>assert_initial( lt_item ).
    cl_abap_unit_assert=>assert_not_initial( lt_message ).

  ENDMETHOD.

  METHOD cancel.

    DATA(lt_recent) = recent( ).
    DATA(ls_issue) = VALUE #( lt_recent[ document = `4900000093` ] OPTIONAL ).

    mo_source->cancel( EXPORTING document = ls_issue-document
                                 year     = ls_issue-year
                                 date     = mv_today
                       IMPORTING reversal = DATA(lv_reversal)
                                 is_error = DATA(lv_error)
                                 messages = DATA(lt_message) ).
    cl_abap_unit_assert=>assert_false( act = lv_error
                                       msg = concat_lines_of( lt_message ) ).
    cl_abap_unit_assert=>assert_not_initial( lv_reversal ).

    " the list knows both now
    lt_recent = recent( ).
    cl_abap_unit_assert=>assert_equals( exp = lv_reversal
                                        act = VALUE #( lt_recent[ document = `4900000093` ]-cancelled_by OPTIONAL ) ).
    cl_abap_unit_assert=>assert_equals( exp = `4900000093`
                                        act = VALUE #( lt_recent[ document = lv_reversal ]-cancels OPTIONAL ) ).

  ENDMETHOD.

  METHOD cancel_twice.

    DATA(lt_recent) = recent( ).
    DATA(ls_issue) = VALUE #( lt_recent[ document = `4900000093` ] OPTIONAL ).

    mo_source->cancel( EXPORTING document = ls_issue-document
                                 year     = ls_issue-year
                                 date     = mv_today ).
    mo_source->cancel( EXPORTING document = ls_issue-document
                                 year     = ls_issue-year
                                 date     = mv_today
                       IMPORTING reversal = DATA(lv_reversal)
                                 is_error = DATA(lv_error)
                                 messages = DATA(lt_message) ).
    cl_abap_unit_assert=>assert_true( lv_error ).
    cl_abap_unit_assert=>assert_initial( lv_reversal ).
    cl_abap_unit_assert=>assert_not_initial( lt_message ).

  ENDMETHOD.

ENDCLASS.
