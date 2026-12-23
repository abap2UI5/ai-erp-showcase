" The live source of the notifications against the mock of business-api,
" under ABAP Unit: the notifications of plant 1000, and an order created,
" released and the notification closed - by the same calls as on a system.

CLASS ltcl_mock DEFINITION FINAL FOR TESTING RISK LEVEL HARMLESS DURATION SHORT.

  PRIVATE SECTION.

    DATA mo_source TYPE REF TO zcerp_if_pm_ntf_source.

    METHODS setup.
    METHODS notif_get
      IMPORTING
        notif         TYPE string
      RETURNING
        VALUE(result) TYPE zcerp_if_pm_ntf_source=>ty_s_notif.

    METHODS notifs_of_plant    FOR TESTING RAISING cx_static_check.
    METHODS notifs_no_period   FOR TESTING RAISING cx_static_check.
    METHODS notifs_plant_range FOR TESTING RAISING cx_static_check.
    METHODS order_for_notif    FOR TESTING RAISING cx_static_check.
    METHODS close_notif        FOR TESTING RAISING cx_static_check.

ENDCLASS.


CLASS ltcl_mock IMPLEMENTATION.

  METHOD setup.

    zabaputil_cl_bus_mock=>reset( ).
    mo_source = NEW zcerp_cl_pm_ntf_source_live( ).

  ENDMETHOD.

  METHOD notif_get.

    mo_source->notifs_read( EXPORTING filter = VALUE #( plant = VALUE #( ( sign = `I` option = `EQ` low = `1000` ) )
                                                        from  = '20260901' )
                            IMPORTING notifs = DATA(lt_notif) ).
    result = VALUE #( lt_notif[ notif = notif ] OPTIONAL ).

  ENDMETHOD.

  METHOD notifs_of_plant.

    mo_source->notifs_read( EXPORTING filter   = VALUE #( plant = VALUE #( ( sign = `I` option = `EQ` low = `1000` ) )
                                                          from  = '20260901' )
                            IMPORTING notifs   = DATA(lt_notif)
                                      messages = DATA(lt_message) ).

    cl_abap_unit_assert=>assert_initial( lt_message ).
    cl_abap_unit_assert=>assert_equals( exp = 24
                                        act = lines( lt_notif ) ).

    DATA(ls_notif) = lt_notif[ notif = `10000002` ].
    cl_abap_unit_assert=>assert_equals( exp = `1`
                                        act = ls_notif-priority ).
    cl_abap_unit_assert=>assert_equals( exp = abap_true
                                        act = ls_notif-breakdown ).
    cl_abap_unit_assert=>assert_equals( exp = CONV zcerp_if_pm_ntf_source=>ty_hours( '3.5' )
                                        act = ls_notif-downtime ).
    cl_abap_unit_assert=>assert_equals( exp = `Leakage`
                                        act = ls_notif-damage ).
    cl_abap_unit_assert=>assert_equals( exp = `Pump housing`
                                        act = ls_notif-part ).
    cl_abap_unit_assert=>assert_not_initial( ls_notif-equipment_text ).
    cl_abap_unit_assert=>assert_initial( ls_notif-order ).

    " with an order: created, released
    cl_abap_unit_assert=>assert_equals( exp = `4000001`
                                        act = lt_notif[ notif = `10000007` ]-order ).
    cl_abap_unit_assert=>assert_initial( lt_notif[ notif = `10000007` ]-order_released ).
    cl_abap_unit_assert=>assert_equals( exp = abap_true
                                        act = lt_notif[ notif = `10000008` ]-order_released ).
    cl_abap_unit_assert=>assert_equals( exp = abap_true
                                        act = lt_notif[ notif = `10000010` ]-completed ).

    " a period: only what was reported in it
    mo_source->notifs_read( EXPORTING filter = VALUE #( plant = VALUE #( ( sign = `I` option = `EQ` low = `1000` ) )
                                                        from  = '20261201'
                                                        to    = '20261231' )
                            IMPORTING notifs = lt_notif ).
    cl_abap_unit_assert=>assert_equals( exp = 5
                                        act = lines( lt_notif ) ).

  ENDMETHOD.

  METHOD notifs_no_period.

    mo_source->notifs_read( EXPORTING filter   = VALUE #( plant = VALUE #( ( sign = `I` option = `EQ` low = `1000` ) ) )
                            IMPORTING notifs   = DATA(lt_notif)
                                      messages = DATA(lt_message) ).
    cl_abap_unit_assert=>assert_initial( lt_notif ).
    cl_abap_unit_assert=>assert_not_initial( lt_message ).

    mo_source->notifs_read( EXPORTING filter = VALUE #( plant = VALUE #( ( sign = `I` option = `EQ` low = `9999` ) )
                                                        from  = '20260901' )
                            IMPORTING notifs = lt_notif ).
    cl_abap_unit_assert=>assert_initial( lt_notif ).

  ENDMETHOD.

  METHOD notifs_plant_range.

    mo_source->notifs_read( EXPORTING filter = VALUE #( plant = VALUE #( ( sign = `I` option = `EQ` low = `1000` ) )
                                                        from  = '20260901' )
                            IMPORTING notifs = DATA(lt_eq) ).

    " a range that brackets the sample plant: the same notifications
    mo_source->notifs_read( EXPORTING filter   = VALUE #( plant = VALUE #( ( sign = `I` option = `BT` low = `0001` high = `1000` ) )
                                                          from  = '20260901' )
                            IMPORTING notifs   = DATA(lt_bt)
                                      messages = DATA(lt_message) ).

    cl_abap_unit_assert=>assert_initial( lt_message ).
    cl_abap_unit_assert=>assert_equals( exp = 24
                                        act = lines( lt_bt ) ).
    cl_abap_unit_assert=>assert_equals( exp = lt_eq
                                        act = lt_bt ).

  ENDMETHOD.

  METHOD order_for_notif.

    mo_source->order_create( EXPORTING notif    = `10000001`
                                       start    = '20261207'
                             IMPORTING order    = DATA(lv_order)
                                       messages = DATA(lt_message)
                                       is_error = DATA(lv_error) ).

    cl_abap_unit_assert=>assert_false( lv_error ).
    cl_abap_unit_assert=>assert_not_initial( lv_order ).
    cl_abap_unit_assert=>assert_not_initial( lt_message ).
    DATA(ls_notif) = notif_get( `10000001` ).
    cl_abap_unit_assert=>assert_equals( exp = lv_order
                                        act = ls_notif-order ).
    cl_abap_unit_assert=>assert_initial( ls_notif-order_released ).

    mo_source->order_release( EXPORTING order    = lv_order
                              IMPORTING is_error = lv_error ).
    cl_abap_unit_assert=>assert_false( lv_error ).
    cl_abap_unit_assert=>assert_equals( exp = abap_true
                                        act = notif_get( `10000001` )-order_released ).

    " an order that is not there
    mo_source->order_release( EXPORTING order    = `4999999`
                              IMPORTING messages = lt_message
                                        is_error = lv_error ).
    cl_abap_unit_assert=>assert_true( lv_error ).
    cl_abap_unit_assert=>assert_not_initial( lt_message ).

  ENDMETHOD.

  METHOD close_notif.

    mo_source->notif_close( EXPORTING notif    = `10000002`
                                      date     = '20261204'
                                      time     = '120000'
                            IMPORTING is_error = DATA(lv_error) ).
    cl_abap_unit_assert=>assert_false( lv_error ).
    cl_abap_unit_assert=>assert_equals( exp = abap_true
                                        act = notif_get( `10000002` )-completed ).

    " completed once is enough
    mo_source->notif_close( EXPORTING notif    = `10000002`
                                      date     = '20261204'
                                      time     = '120000'
                            IMPORTING messages = DATA(lt_message)
                                      is_error = lv_error ).
    cl_abap_unit_assert=>assert_true( lv_error ).
    cl_abap_unit_assert=>assert_not_initial( lt_message ).

  ENDMETHOD.

ENDCLASS.
