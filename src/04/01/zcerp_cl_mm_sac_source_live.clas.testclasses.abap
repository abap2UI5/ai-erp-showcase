" The live source of the copy of a scheduling agreement against the mock of
" business-api: the agreements 5500000001 and 5500000002.

CLASS ltcl_mock DEFINITION FINAL FOR TESTING RISK LEVEL HARMLESS DURATION SHORT.

  PRIVATE SECTION.

    DATA mo_source TYPE REF TO zcerp_if_mm_sac_source.

    METHODS setup.
    METHODS agreements   FOR TESTING RAISING cx_static_check.
    METHODS agreement    FOR TESTING RAISING cx_static_check.
    METHODS create       FOR TESTING RAISING cx_static_check.
    METHODS create_error FOR TESTING RAISING cx_static_check.

ENDCLASS.


CLASS ltcl_mock IMPLEMENTATION.

  METHOD setup.

    zabaputil_cl_bus_mock=>reset( ).
    mo_source = NEW zcerp_cl_mm_sac_source_live( ).

  ENDMETHOD.

  METHOD agreements.

    mo_source->agreements_read( EXPORTING vendor     = VALUE #( )
                                IMPORTING agreements = DATA(lt_agreement)
                                          messages   = DATA(lt_message) ).

    cl_abap_unit_assert=>assert_initial( lt_message ).
    cl_abap_unit_assert=>assert_equals( exp = 2
                                        act = lines( lt_agreement ) ).
    cl_abap_unit_assert=>assert_equals( exp = `5500000002`
                                        act = lt_agreement[ 1 ]-number ).
    cl_abap_unit_assert=>assert_not_initial( lt_agreement[ 2 ]-vendor_name ).

    mo_source->agreements_read( EXPORTING vendor     = VALUE #( ( sign = `I` option = `EQ` low = `100020` ) )
                                IMPORTING agreements = lt_agreement ).
    cl_abap_unit_assert=>assert_equals( exp = 1
                                        act = lines( lt_agreement ) ).

  ENDMETHOD.

  METHOD agreement.

    DATA(lv_today) = zabaputil_cl_util_util_context=>time_get_utc_now( )-date.

    mo_source->agreement_read( EXPORTING number    = `5500000001`
                               IMPORTING header    = DATA(ls_header)
                                         items     = DATA(lt_item)
                                         schedules = DATA(lt_schedule)
                                         messages  = DATA(lt_message) ).

    cl_abap_unit_assert=>assert_initial( lt_message ).
    cl_abap_unit_assert=>assert_equals( exp = `100020`
                                        act = ls_header-vendor ).
    cl_abap_unit_assert=>assert_equals( exp = CONV d( lv_today - 90 )
                                        act = ls_header-valid_from ).
    cl_abap_unit_assert=>assert_equals( exp = 2
                                        act = lines( lt_item ) ).
    cl_abap_unit_assert=>assert_equals( exp = 600
                                        act = lt_item[ 1 ]-target_qty ).
    cl_abap_unit_assert=>assert_equals( exp = 6
                                        act = lines( lt_schedule ) ).
    cl_abap_unit_assert=>assert_true( xsdbool( line_exists( lt_schedule[ item     = `10`
                                                                          delivery = CONV d( lv_today + 7 ) ] ) ) ).

  ENDMETHOD.

  METHOD create.

    DATA(lv_today) = zabaputil_cl_util_util_context=>time_get_utc_now( )-date.
    mo_source->agreement_read( EXPORTING number    = `5500000002`
                               IMPORTING header    = DATA(ls_header)
                                         items     = DATA(lt_item)
                                         schedules = DATA(lt_schedule) ).
    ls_header-vendor     = `100030`.
    ls_header-valid_from = lv_today.
    ls_header-valid_to   = lv_today + 365.

    mo_source->agreement_create( EXPORTING header    = ls_header
                                           items     = lt_item
                                           schedules = lt_schedule
                                 IMPORTING number    = DATA(lv_number)
                                           messages  = DATA(lt_message)
                                           is_error  = DATA(lv_error) ).

    cl_abap_unit_assert=>assert_false( lv_error ).
    cl_abap_unit_assert=>assert_equals( exp = `5500000003`
                                        act = lv_number ).
    cl_abap_unit_assert=>assert_false( xsdbool( line_exists( lt_message[ type = `Warning` ] ) ) ).
    mo_source->agreement_read( EXPORTING number    = lv_number
                               IMPORTING header    = DATA(ls_new)
                                         schedules = DATA(lt_new) ).
    cl_abap_unit_assert=>assert_equals( exp = `100030`
                                        act = ls_new-vendor ).
    cl_abap_unit_assert=>assert_equals( exp = lines( lt_schedule )
                                        act = lines( lt_new ) ).

  ENDMETHOD.

  METHOD create_error.

    mo_source->agreement_create( EXPORTING header    = VALUE #( vendor = `100030` )
                                           items     = VALUE #( ( item = `10` material = `P-200` unit = `PC` ) )
                                           schedules = VALUE #( )
                                 IMPORTING messages  = DATA(lt_message)
                                           is_error  = DATA(lv_error) ).

    cl_abap_unit_assert=>assert_true( lv_error ).
    cl_abap_unit_assert=>assert_not_initial( lt_message ).

  ENDMETHOD.

ENDCLASS.
