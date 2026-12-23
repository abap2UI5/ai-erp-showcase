" Reading and posting against business-api in mock mode: the sample deliveries
" of plant 1000 (zabaputil_cl_bus_mock, area SD), each test from the start.

CLASS ltcl_mock DEFINITION FINAL FOR TESTING RISK LEVEL HARMLESS DURATION SHORT.

  PRIVATE SECTION.
    "! a range of one value, or of a pattern with *
    METHODS eq
      IMPORTING
        val           TYPE string
      RETURNING
        VALUE(result) TYPE zabaputil_cl_util_util_context=>ty_t_range.

    "! today plus some days
    METHODS day
      IMPORTING
        offset        TYPE i
      RETURNING
        VALUE(result) TYPE d.

    DATA mo_source TYPE REF TO zcerp_if_sd_dlv_source.

    METHODS setup.
    METHODS item
      IMPORTING
        delivery      TYPE string
        item          TYPE string
      RETURNING
        VALUE(result) TYPE zcerp_if_sd_dlv_source=>ty_s_item.

    METHODS list_and_filter       FOR TESTING RAISING cx_static_check.
    METHODS no_filter             FOR TESTING RAISING cx_static_check.
    METHODS detail                FOR TESTING RAISING cx_static_check.
    METHODS goods_issue_waits     FOR TESTING RAISING cx_static_check.
    METHODS goods_issue_after_fix FOR TESTING RAISING cx_static_check.
    METHODS no_change_after_gi    FOR TESTING RAISING cx_static_check.
    METHODS quantities            FOR TESTING RAISING cx_static_check.
    METHODS item_deleted          FOR TESTING RAISING cx_static_check.
    METHODS partner_swapped       FOR TESTING RAISING cx_static_check.
    METHODS serials_checked       FOR TESTING RAISING cx_static_check.
    METHODS serial_created        FOR TESTING RAISING cx_static_check.
    METHODS weight_of_delivery    FOR TESTING RAISING cx_static_check.

ENDCLASS.


CLASS ltcl_mock IMPLEMENTATION.

  METHOD eq.

    result = VALUE #( ( sign   = `I`
                        option = COND #( WHEN val CA `*` THEN `CP` ELSE `EQ` )
                        low    = val ) ).

  ENDMETHOD.

  METHOD day.

    result = zabaputil_cl_util_util_context=>time_get_utc_now( )-date + offset.

  ENDMETHOD.

  METHOD setup.

    zabaputil_cl_bus_mock=>reset( ).
    mo_source = NEW zcerp_cl_sd_dlv_source_live( ).

  ENDMETHOD.

  METHOD item.

    mo_source->delivery_read( EXPORTING delivery = delivery
                              IMPORTING items    = DATA(lt_item) ).
    LOOP AT lt_item INTO result WHERE item = item.
      EXIT.
    ENDLOOP.

  ENDMETHOD.

  METHOD list_and_filter.

    " the deliveries of the orders and the parcels
    mo_source->deliveries_read( EXPORTING filter     = VALUE #( date_from = day( -30 ) )
                                IMPORTING deliveries = DATA(lt_delivery) ).
    cl_abap_unit_assert=>assert_equals( exp = 12
                                        act = lines( lt_delivery ) ).
    " the oldest goods issue date first
    cl_abap_unit_assert=>assert_equals( exp = `80012001`
                                        act = lt_delivery[ 1 ]-delivery ).
    cl_abap_unit_assert=>assert_equals( exp = `Customer 001`
                                        act = lt_delivery[ 1 ]-ship_to_name ).

    " three with their goods issue posted
    mo_source->deliveries_read( EXPORTING filter     = VALUE #( date_from = day( -30 )
                                                                open_only = abap_true )
                                IMPORTING deliveries = lt_delivery ).
    cl_abap_unit_assert=>assert_equals( exp = 9
                                        act = lines( lt_delivery ) ).

    mo_source->deliveries_read( EXPORTING filter     = VALUE #( delivery  = eq( `*08` )
                                                                date_from = day( 0 ) )
                                IMPORTING deliveries = lt_delivery ).
    cl_abap_unit_assert=>assert_equals( exp = 1
                                        act = lines( lt_delivery ) ).

    mo_source->deliveries_read( EXPORTING filter     = VALUE #( shipping_point = eq( `2000` ) )
                                IMPORTING deliveries = lt_delivery ).
    cl_abap_unit_assert=>assert_equals( exp = 2
                                        act = lines( lt_delivery ) ).

  ENDMETHOD.

  METHOD no_filter.

    " the system is not read without a delivery, a shipping point or a date
    mo_source->deliveries_read( EXPORTING filter     = VALUE #( )
                                IMPORTING deliveries = DATA(lt_delivery)
                                          messages   = DATA(lt_message) ).
    cl_abap_unit_assert=>assert_initial( lt_delivery ).
    cl_abap_unit_assert=>assert_not_initial( lt_message ).

  ENDMETHOD.

  METHOD detail.

    mo_source->delivery_read( EXPORTING delivery = `80012008`
                              IMPORTING header   = DATA(ls_header)
                                        items    = DATA(lt_item)
                                        partners = DATA(lt_partner)
                                        serials  = DATA(lt_serial)
                                        messages = DATA(lt_message) ).
    cl_abap_unit_assert=>assert_initial( lt_message ).
    cl_abap_unit_assert=>assert_equals( exp = `Customer 003`
                                        act = ls_header-ship_to_name ).
    cl_abap_unit_assert=>assert_equals( exp = zcerp_if_sd_dlv_source=>cs_gi_status-none
                                        act = ls_header-gi_status ).
    cl_abap_unit_assert=>assert_equals( exp = 2
                                        act = lines( lt_item ) ).
    " the picked quantity from the flow
    cl_abap_unit_assert=>assert_equals( exp = 10
                                        act = lt_item[ 2 ]-picked ).
    cl_abap_unit_assert=>assert_true( lt_item[ 1 ]-serial_needed ).
    cl_abap_unit_assert=>assert_equals( exp = 2
                                        act = lines( lt_partner ) ).
    cl_abap_unit_assert=>assert_equals( exp = 2
                                        act = lines( lt_serial ) ).

    mo_source->delivery_read( EXPORTING delivery = `1`
                              IMPORTING messages = lt_message ).
    cl_abap_unit_assert=>assert_not_initial( lt_message ).

  ENDMETHOD.

  METHOD goods_issue_waits.

    " item 20 is short of picking
    mo_source->goods_issue_post( EXPORTING delivery = `80012008`
                                 IMPORTING messages = DATA(lt_message)
                                           error    = DATA(lv_error) ).
    cl_abap_unit_assert=>assert_true( lv_error ).
    cl_abap_unit_assert=>assert_equals( exp = `Error`
                                        act = lt_message[ 1 ]-type ).

    " picked in full, item 10 still misses a serial number
    mo_source->pick_change( EXPORTING delivery = `80012008`
                                      item     = `20`
                                      picked   = 15
                                      unit     = `PC`
                            IMPORTING error    = lv_error ).
    cl_abap_unit_assert=>assert_false( lv_error ).
    mo_source->goods_issue_post( EXPORTING delivery = `80012008`
                                 IMPORTING messages = lt_message
                                           error    = lv_error ).
    cl_abap_unit_assert=>assert_true( lv_error ).
    cl_abap_unit_assert=>assert_char_cp( exp = `*serial numbers*`
                                         act = lt_message[ 1 ]-text ).

  ENDMETHOD.

  METHOD goods_issue_after_fix.

    mo_source->pick_change( EXPORTING delivery = `80012008`
                                      item     = `20`
                                      picked   = 15
                                      unit     = `PC` ).
    mo_source->serials_add( EXPORTING delivery = `80012008`
                                      item     = `10`
                                      material = `P-109`
                                      serials  = VALUE #( ( `SN-24-1003` ) )
                            IMPORTING error    = DATA(lv_error) ).
    cl_abap_unit_assert=>assert_false( lv_error ).

    mo_source->goods_issue_post( EXPORTING delivery = `80012008`
                                 IMPORTING messages = DATA(lt_message)
                                           error    = lv_error ).
    cl_abap_unit_assert=>assert_false( lv_error ).
    " the text of the app, the mock says nothing on success
    cl_abap_unit_assert=>assert_equals( exp = `Delivery 80012008: goods issue posted.`
                                        act = lt_message[ 1 ]-text ).
    mo_source->delivery_read( EXPORTING delivery = `80012008`
                              IMPORTING header   = DATA(ls_header) ).
    cl_abap_unit_assert=>assert_equals( exp = zcerp_if_sd_dlv_source=>cs_gi_status-done
                                        act = ls_header-gi_status ).

    " and back again
    mo_source->goods_issue_reverse( EXPORTING delivery = `80012008`
                                    IMPORTING error    = lv_error ).
    cl_abap_unit_assert=>assert_false( lv_error ).
    mo_source->goods_issue_reverse( EXPORTING delivery = `80012008`
                                    IMPORTING error    = lv_error ).
    cl_abap_unit_assert=>assert_true( lv_error ).

  ENDMETHOD.

  METHOD no_change_after_gi.

    mo_source->quantity_change( EXPORTING delivery = `80012001`
                                          item     = `10`
                                          quantity = 7
                                          unit     = `PC`
                                IMPORTING messages = DATA(lt_message)
                                          error    = DATA(lv_error) ).
    cl_abap_unit_assert=>assert_true( lv_error ).
    cl_abap_unit_assert=>assert_char_cp( exp = `*reverse it first*`
                                         act = lt_message[ 1 ]-text ).
    cl_abap_unit_assert=>assert_equals( exp = 8
                                        act = item( delivery = `80012001`
                                                    item     = `10` )-quantity ).

  ENDMETHOD.

  METHOD quantities.

    " not below the picked quantity, not in another unit
    mo_source->quantity_change( EXPORTING delivery = `80012007`
                                          item     = `20`
                                          quantity = 400
                                          unit     = `M`
                                IMPORTING error    = DATA(lv_error) ).
    cl_abap_unit_assert=>assert_true( lv_error ).
    mo_source->quantity_change( EXPORTING delivery = `80012007`
                                          item     = `20`
                                          quantity = 420
                                          unit     = `PC`
                                IMPORTING error    = lv_error ).
    cl_abap_unit_assert=>assert_true( lv_error ).

    mo_source->quantity_change( EXPORTING delivery = `80012007`
                                          item     = `20`
                                          quantity = 420
                                          unit     = `M`
                                IMPORTING error    = lv_error ).
    cl_abap_unit_assert=>assert_false( lv_error ).
    cl_abap_unit_assert=>assert_equals( exp = 420
                                        act = item( delivery = `80012007`
                                                    item     = `20` )-quantity ).

    " the picked quantity not above the delivery quantity
    mo_source->pick_change( EXPORTING delivery = `80012007`
                                      item     = `20`
                                      picked   = 421
                                      unit     = `M`
                            IMPORTING error    = lv_error ).
    cl_abap_unit_assert=>assert_true( lv_error ).
    mo_source->pick_change( EXPORTING delivery = `80012007`
                                      item     = `20`
                                      picked   = 420
                                      unit     = `M`
                            IMPORTING error    = lv_error ).
    cl_abap_unit_assert=>assert_false( lv_error ).
    cl_abap_unit_assert=>assert_equals( exp = 420
                                        act = item( delivery = `80012007`
                                                    item     = `20` )-picked ).

  ENDMETHOD.

  METHOD item_deleted.

    mo_source->item_delete( EXPORTING delivery = `80012008`
                                      item     = `10`
                            IMPORTING error    = DATA(lv_error) ).
    cl_abap_unit_assert=>assert_false( lv_error ).
    mo_source->delivery_read( EXPORTING delivery = `80012008`
                              IMPORTING items    = DATA(lt_item)
                                        serials  = DATA(lt_serial) ).
    cl_abap_unit_assert=>assert_equals( exp = 1
                                        act = lines( lt_item ) ).
    " its serial numbers go with it
    cl_abap_unit_assert=>assert_initial( lt_serial ).

  ENDMETHOD.

  METHOD partner_swapped.

    mo_source->partner_change( EXPORTING delivery = `80012007`
                                         function = `SP`
                                         partner  = `500200`
                               IMPORTING error    = DATA(lv_error) ).
    cl_abap_unit_assert=>assert_false( lv_error ).
    mo_source->delivery_read( EXPORTING delivery = `80012007`
                              IMPORTING partners = DATA(lt_partner) ).
    cl_abap_unit_assert=>assert_equals( exp = `Carrier 002`
                                        act = lt_partner[ function = `SP` ]-name ).

    " a partner the system does not know, a function the delivery does not have
    mo_source->partner_change( EXPORTING delivery = `80012007`
                                         function = `SP`
                                         partner  = `999999`
                               IMPORTING error    = lv_error ).
    cl_abap_unit_assert=>assert_true( lv_error ).
    mo_source->partner_change( EXPORTING delivery = `80012007`
                                         function = `ZZ`
                                         partner  = `300010`
                               IMPORTING error    = lv_error ).
    cl_abap_unit_assert=>assert_true( lv_error ).

  ENDMETHOD.

  METHOD serials_checked.

    " one serial number already in use, then more than the delivery quantity
    mo_source->serials_add( EXPORTING delivery = `80012008`
                                      item     = `10`
                                      material = `P-109`
                                      serials  = VALUE #( ( `SN-24-1002` ) )
                            IMPORTING error    = DATA(lv_error) ).
    cl_abap_unit_assert=>assert_true( lv_error ).
    mo_source->serials_add( EXPORTING delivery = `80012008`
                                      item     = `10`
                                      material = `P-109`
                                      serials  = VALUE #( ( `SN-24-1003` ) ( `SN-24-1004` ) )
                            IMPORTING error    = lv_error ).
    cl_abap_unit_assert=>assert_true( lv_error ).
    mo_source->serials_add( EXPORTING delivery = `80012008`
                                      item     = `10`
                                      material = `P-109`
                                      serials  = VALUE #( )
                            IMPORTING error    = lv_error ).
    cl_abap_unit_assert=>assert_true( lv_error ).

  ENDMETHOD.

  METHOD serial_created.

    " a serial number without a master record: refused, unless it is created first
    mo_source->serials_add( EXPORTING delivery = `80012008`
                                      item     = `10`
                                      material = `P-109`
                                      serials  = VALUE #( ( `SN-24-2001` ) )
                            IMPORTING error    = DATA(lv_error) ).
    cl_abap_unit_assert=>assert_true( lv_error ).
    mo_source->serials_add( EXPORTING delivery       = `80012008`
                                      item           = `10`
                                      material       = `P-109`
                                      serials        = VALUE #( ( `SN-24-2001` ) )
                                      create_missing = abap_true
                            IMPORTING messages       = DATA(lt_message)
                                      error          = lv_error ).
    cl_abap_unit_assert=>assert_false( lv_error ).
    cl_abap_unit_assert=>assert_equals( exp = 2
                                        act = lines( lt_message ) ).
    mo_source->delivery_read( EXPORTING delivery = `80012008`
                              IMPORTING serials  = DATA(lt_serial) ).
    cl_abap_unit_assert=>assert_equals( exp = 3
                                        act = lines( lt_serial ) ).

  ENDMETHOD.

  METHOD weight_of_delivery.

    mo_source->weight_read( EXPORTING delivery    = `80012008`
                                      weight_unit = `KG`
                            IMPORTING items       = DATA(lt_item)
                                      hus         = DATA(lt_hu) ).
    DATA(ls_weight) = zcerp_cl_sd_dlv_weight=>calculate( items          = lt_item
                                                         hus            = lt_hu
                                                         delivery_gross = 140
                                                         delivery_net   = 130 ).
    " three pumps, fifteen valves and two cartons
    cl_abap_unit_assert=>assert_equals( exp = '180.1'
                                        act = ls_weight-gross ).
    cl_abap_unit_assert=>assert_false( ls_weight-matches ).

    " in grams the same delivery weighs a thousand times as much
    mo_source->weight_read( EXPORTING delivery    = `80012008`
                                      weight_unit = `G`
                            IMPORTING items       = lt_item
                                      hus         = lt_hu ).
    cl_abap_unit_assert=>assert_equals( exp = 180100
                                        act = zcerp_cl_sd_dlv_weight=>calculate( items = lt_item
                                                                                 hus   = lt_hu )-gross ).

    " written to the delivery, it matches
    mo_source->weight_change( EXPORTING delivery     = `80012008`
                                        gross_weight = '180.1'
                                        net_weight   = '178.5'
                                        weight_unit  = `KG`
                              IMPORTING error        = DATA(lv_error) ).
    cl_abap_unit_assert=>assert_false( lv_error ).
    mo_source->delivery_read( EXPORTING delivery = `80012008`
                              IMPORTING header   = DATA(ls_header) ).
    cl_abap_unit_assert=>assert_equals( exp = '180.1'
                                        act = ls_header-gross_weight ).

  ENDMETHOD.

ENDCLASS.
