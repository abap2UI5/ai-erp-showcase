" The live source of the EDI check against the mock of business-api: the
" agreements 5500000001 and 5500000002 and the inbox of the sample data.

CLASS ltcl_mock DEFINITION FINAL FOR TESTING RISK LEVEL HARMLESS DURATION SHORT.

  PRIVATE SECTION.

    DATA mo_source TYPE REF TO zcerp_if_mm_edi_source.

    METHODS setup.
    METHODS planned       FOR TESTING RAISING cx_static_check.
    METHODS sample_inbox  FOR TESTING RAISING cx_static_check.
    METHODS add_and_set   FOR TESTING RAISING cx_static_check.
    METHODS post_change   FOR TESTING RAISING cx_static_check.
    METHODS post_new      FOR TESTING RAISING cx_static_check.
    METHODS post_error    FOR TESTING RAISING cx_static_check.

ENDCLASS.


CLASS ltcl_mock IMPLEMENTATION.

  METHOD setup.

    zabaputil_cl_bus_mock=>reset( ).
    mo_source = NEW zcerp_cl_mm_edi_source_live( ).

  ENDMETHOD.

  METHOD planned.

    DATA(lv_today) = zabaputil_cl_util_util_context=>time_get_utc_now( )-date.

    mo_source->planned_read( EXPORTING agreements = VALUE #( ( `5500000001` ) )
                             IMPORTING planned    = DATA(lt_planned)
                                       messages   = DATA(lt_message) ).

    cl_abap_unit_assert=>assert_initial( lt_message ).
    cl_abap_unit_assert=>assert_equals( exp = 6
                                        act = lines( lt_planned ) ).
    " the line of two weeks ago is received
    DATA(ls_past) = lt_planned[ item = `10` delivery = CONV d( lv_today - 14 ) ].
    cl_abap_unit_assert=>assert_equals( exp = 60
                                        act = ls_past-received ).
    cl_abap_unit_assert=>assert_equals( exp = `V-500`
                                        act = ls_past-material ).

  ENDMETHOD.

  METHOD sample_inbox.

    DATA(lv_today) = zabaputil_cl_util_util_context=>time_get_utc_now( )-date.

    mo_source->inbound_read( IMPORTING inbound  = DATA(lt_inbound)
                                       messages = DATA(lt_message) ).

    cl_abap_unit_assert=>assert_initial( lt_message ).
    cl_abap_unit_assert=>assert_equals( exp = 5
                                        act = lines( lt_inbound ) ).
    " two days after the line planned in a week
    DATA(ls_late) = lt_inbound[ id = `SAMPLE0001` ].
    cl_abap_unit_assert=>assert_equals( exp = CONV d( lv_today + 9 )
                                        act = ls_late-delivery ).
    cl_abap_unit_assert=>assert_equals( exp = zcerp_if_mm_edi_source=>cs_status-new
                                        act = ls_late-status ).
    cl_abap_unit_assert=>assert_equals( exp = `90`
                                        act = lt_inbound[ id = `SAMPLE0099` ]-item ).

  ENDMETHOD.

  METHOD add_and_set.

    mo_source->inbound_add( EXPORTING inbound  = VALUE #( ( agreement = `5500000002` item = `10` delivery = '20301231'
                                                            quantity = 100 unit = `PC` reference = `TEST` ) )
                            IMPORTING is_error = DATA(lv_error) ).
    cl_abap_unit_assert=>assert_false( lv_error ).

    mo_source->inbound_read( IMPORTING inbound = DATA(lt_inbound) ).
    cl_abap_unit_assert=>assert_equals( exp = 6
                                        act = lines( lt_inbound ) ).
    DATA(ls_new) = lt_inbound[ reference = `TEST` ].

    mo_source->status_set( EXPORTING id       = ls_new-id
                                     status   = zcerp_if_mm_edi_source=>cs_status-rejected
                                     note     = `too late`
                           IMPORTING is_error = lv_error ).
    cl_abap_unit_assert=>assert_false( lv_error ).
    mo_source->inbound_read( IMPORTING inbound = lt_inbound ).
    cl_abap_unit_assert=>assert_equals( exp = zcerp_if_mm_edi_source=>cs_status-rejected
                                        act = lt_inbound[ id = ls_new-id ]-status ).

    mo_source->status_set( EXPORTING id       = `UNKNOWN`
                                     status   = zcerp_if_mm_edi_source=>cs_status-done
                           IMPORTING is_error = lv_error ).
    cl_abap_unit_assert=>assert_true( lv_error ).

  ENDMETHOD.

  METHOD post_change.

    mo_source->planned_read( EXPORTING agreements = VALUE #( ( `5500000002` ) )
                             IMPORTING planned    = DATA(lt_planned) ).
    DATA(ls_first) = lt_planned[ 1 ].

    mo_source->schedule_post( EXPORTING agreement  = `5500000002`
                                        item       = `10`
                                        sched_line = ls_first-sched_line
                                        delivery   = CONV d( ls_first-delivery + 2 )
                                        quantity   = 4500
                              IMPORTING is_error   = DATA(lv_error) ).

    cl_abap_unit_assert=>assert_false( lv_error ).
    mo_source->planned_read( EXPORTING agreements = VALUE #( ( `5500000002` ) )
                             IMPORTING planned    = lt_planned ).
    DATA(ls_after) = lt_planned[ sched_line = ls_first-sched_line ].
    cl_abap_unit_assert=>assert_equals( exp = CONV d( ls_first-delivery + 2 )
                                        act = ls_after-delivery ).
    cl_abap_unit_assert=>assert_equals( exp = 4500
                                        act = ls_after-quantity ).

  ENDMETHOD.

  METHOD post_new.

    mo_source->planned_read( EXPORTING agreements = VALUE #( ( `5500000002` ) )
                             IMPORTING planned    = DATA(lt_planned) ).
    DATA(lv_lines) = lines( lt_planned ).

    mo_source->schedule_post( EXPORTING agreement = `5500000002`
                                        item      = `10`
                                        delivery  = CONV d( lt_planned[ lv_lines ]-delivery + 28 )
                                        quantity  = 5000
                              IMPORTING is_error  = DATA(lv_error) ).

    cl_abap_unit_assert=>assert_false( lv_error ).
    mo_source->planned_read( EXPORTING agreements = VALUE #( ( `5500000002` ) )
                             IMPORTING planned    = lt_planned ).
    cl_abap_unit_assert=>assert_equals( exp = lv_lines + 1
                                        act = lines( lt_planned ) ).

  ENDMETHOD.

  METHOD post_error.

    mo_source->schedule_post( EXPORTING agreement = `5500000002`
                                        item      = `90`
                                        delivery  = '20301231'
                                        quantity  = 1
                              IMPORTING messages  = DATA(lt_message)
                                        is_error  = DATA(lv_error) ).

    cl_abap_unit_assert=>assert_true( lv_error ).
    cl_abap_unit_assert=>assert_not_initial( lt_message ).

  ENDMETHOD.

ENDCLASS.
