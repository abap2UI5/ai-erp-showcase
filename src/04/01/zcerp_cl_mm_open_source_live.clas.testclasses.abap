" The live source of the open purchase orders against the mock of
" business-api: the orders of plant 1000, one late, one not released.

CLASS ltcl_mock DEFINITION FINAL FOR TESTING RISK LEVEL HARMLESS DURATION SHORT.

  PRIVATE SECTION.

    DATA mo_source TYPE REF TO zcerp_if_mm_open_source.

    METHODS setup.
    METHODS lines_all     FOR TESTING RAISING cx_static_check.
    METHODS lines_vendor  FOR TESTING RAISING cx_static_check.
    METHODS confirm       FOR TESTING RAISING cx_static_check.
    METHODS confirm_error FOR TESTING RAISING cx_static_check.

ENDCLASS.


CLASS ltcl_mock IMPLEMENTATION.

  METHOD setup.

    zabaputil_cl_bus_mock=>reset( ).
    mo_source = NEW zcerp_cl_mm_open_source_live( ).

  ENDMETHOD.

  METHOD lines_all.

    DATA(lv_today) = zabaputil_cl_util_util_context=>time_get_utc_now( )-date.

    mo_source->lines_read( EXPORTING vendor   = VALUE #( )
                           IMPORTING lines    = DATA(lt_line)
                                     messages = DATA(lt_message) ).

    cl_abap_unit_assert=>assert_initial( lt_message ).
    " no scheduling agreement, nothing received in full
    cl_abap_unit_assert=>assert_equals( exp = 6
                                        act = lines( lt_line ) ).
    DATA(ls_late) = lt_line[ order = `4500000107` ].
    cl_abap_unit_assert=>assert_equals( exp = CONV d( lv_today - 4 )
                                        act = ls_late-delivery ).
    cl_abap_unit_assert=>assert_equals( exp = `1`
                                        act = ls_late-sched_line ).
    DATA(ls_part) = lt_line[ order = `4500000104` ].
    cl_abap_unit_assert=>assert_equals( exp = 30
                                        act = ls_part-received ).
    DATA(ls_blocked) = lt_line[ order = `4500000111` ].
    cl_abap_unit_assert=>assert_true( ls_blocked-blocked ).
    cl_abap_unit_assert=>assert_equals( exp = `Release missing`
                                        act = ls_blocked-block_text ).
    cl_abap_unit_assert=>assert_false( lt_line[ order = `4500000109` ]-blocked ).

  ENDMETHOD.

  METHOD lines_vendor.

    mo_source->lines_read( EXPORTING vendor = VALUE #( ( sign = `I` option = `EQ` low = `100010` ) )
                           IMPORTING lines  = DATA(lt_line) ).

    cl_abap_unit_assert=>assert_equals( exp = 2
                                        act = lines( lt_line ) ).
    cl_abap_unit_assert=>assert_equals( exp = `Supplier 001`
                                        act = lt_line[ 1 ]-vendor_name ).

  ENDMETHOD.

  METHOD confirm.

    mo_source->lines_read( EXPORTING vendor = VALUE #( )
                           IMPORTING lines  = DATA(lt_line) ).
    DATA(ls_before) = lt_line[ order = `4500000109` ].

    mo_source->delivery_confirm( EXPORTING order        = `4500000109`
                                           item         = `10`
                                           sched_line   = ls_before-sched_line
                                           delivery     = '20310115'
                                           confirmation = `AB-4711`
                                 IMPORTING is_error     = DATA(lv_error) ).

    cl_abap_unit_assert=>assert_false( lv_error ).
    mo_source->lines_read( EXPORTING vendor = VALUE #( )
                           IMPORTING lines  = lt_line ).
    DATA(ls_after) = lt_line[ order = `4500000109` ].
    cl_abap_unit_assert=>assert_equals( exp = '20310115'
                                        act = ls_after-delivery ).
    cl_abap_unit_assert=>assert_equals( exp = ls_before-delivery
                                        act = ls_after-previous ).
    cl_abap_unit_assert=>assert_equals( exp = `AB-4711`
                                        act = ls_after-confirmation ).

  ENDMETHOD.

  METHOD confirm_error.

    mo_source->delivery_confirm( EXPORTING order        = `4500000109`
                                           item         = `10`
                                           sched_line   = `1`
                                           delivery     = '00000000'
                                           confirmation = ``
                                 IMPORTING messages     = DATA(lt_message)
                                           is_error     = DATA(lv_error) ).

    cl_abap_unit_assert=>assert_true( lv_error ).
    cl_abap_unit_assert=>assert_not_initial( lt_message ).

    mo_source->delivery_confirm( EXPORTING order        = `4500009999`
                                           item         = `10`
                                           sched_line   = `1`
                                           delivery     = '20310115'
                                           confirmation = ``
                                 IMPORTING is_error     = lv_error ).

    cl_abap_unit_assert=>assert_true( lv_error ).

  ENDMETHOD.

ENDCLASS.
