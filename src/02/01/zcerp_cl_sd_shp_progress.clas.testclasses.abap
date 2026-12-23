" Stage, progress, traffic light and key figures of shipments under ABAP
" Unit - made-up rows, nothing is read.

CLASS ltcl_progress DEFINITION FINAL FOR TESTING RISK LEVEL HARMLESS DURATION SHORT.

  PRIVATE SECTION.
    METHODS shipment
      IMPORTING
        stage         TYPE i
      RETURNING
        VALUE(result) TYPE zcerp_if_sd_shp_source=>ty_s_shipment.
    METHODS deliveries
      RETURNING
        VALUE(result) TYPE zcerp_if_sd_shp_source=>ty_t_delivery.

    METHODS stage    FOR TESTING RAISING cx_static_check.
    METHODS picking  FOR TESTING RAISING cx_static_check.
    METHODS progress FOR TESTING RAISING cx_static_check.
    METHODS light    FOR TESTING RAISING cx_static_check.
    METHODS kpis     FOR TESTING RAISING cx_static_check.

ENDCLASS.


CLASS ltcl_progress IMPLEMENTATION.

  METHOD shipment.

    " loading planned today from 8 to 10
    result = VALUE #( shipment           = `1122`
                      stage              = stage
                      planned_start_date = '20261204'
                      planned_start_time = '080000'
                      planned_end_date   = '20261204'
                      planned_end_time   = '100000' ).

  ENDMETHOD.

  METHOD deliveries.

    " a heavy one picked in full, a light one not at all
    result = VALUE #( ( shipment = `1122` delivery = `80012007` gross_weight = 300 weight_unit = `KG`
                        quantity = 10 picked = 10 )
                      ( shipment = `1122` delivery = `80012008` gross_weight = 100 weight_unit = `KG`
                        quantity = 4 picked = 0 )
                      ( shipment = `1121` delivery = `80012002` gross_weight = 240 weight_unit = `KG`
                        quantity = 2 picked = 2 goods_issue = abap_true ) ).

  ENDMETHOD.

  METHOD stage.

    cl_abap_unit_assert=>assert_equals(
        exp = 2
        act = zcerp_cl_sd_shp_progress=>stage_of( VALUE #( ( abap_true ) ( abap_true ) ( abap_false ) ) ) ).
    cl_abap_unit_assert=>assert_equals( exp = 0
                                        act = zcerp_cl_sd_shp_progress=>stage_of( VALUE #( ) ) ).
    cl_abap_unit_assert=>assert_equals( exp = `Checked in`
                                        act = zcerp_cl_sd_shp_progress=>stage_text( 2 ) ).
    cl_abap_unit_assert=>assert_equals( exp = zabaputil_if_bus_sd_ship=>cs_status-loading_start
                                        act = zcerp_cl_sd_shp_progress=>status_of( 3 ) ).
    cl_abap_unit_assert=>assert_initial( zcerp_cl_sd_shp_progress=>status_of( 8 ) ).

  ENDMETHOD.

  METHOD picking.

    DATA(lt_delivery) = deliveries( ).
    DELETE lt_delivery WHERE shipment <> `1122`.
    " 300 of 400 kg picked
    cl_abap_unit_assert=>assert_equals( exp = 75
                                        act = zcerp_cl_sd_shp_progress=>picking_of( lt_delivery ) ).
    " without weights: by number
    LOOP AT lt_delivery ASSIGNING FIELD-SYMBOL(<ls_delivery>).
      CLEAR <ls_delivery>-gross_weight.
    ENDLOOP.
    cl_abap_unit_assert=>assert_equals( exp = 50
                                        act = zcerp_cl_sd_shp_progress=>picking_of( lt_delivery ) ).
    cl_abap_unit_assert=>assert_equals( exp = 0
                                        act = zcerp_cl_sd_shp_progress=>picking_of( VALUE #( ) ) ).
    " one without a weight: by number; nearly all is not all
    cl_abap_unit_assert=>assert_equals(
        exp = 99
        act = zcerp_cl_sd_shp_progress=>picking_of( VALUE #( ( quantity = 411 picked = 410 )
                                                             ( quantity = 1 picked = 1 gross_weight = 100 ) ) ) ).

  ENDMETHOD.

  METHOD progress.

    DATA(ls_progress) = zcerp_cl_sd_shp_progress=>progress_of( shipment   = shipment( 3 )
                                                               deliveries = deliveries( )
                                                               now_date   = '20261204'
                                                               now_time   = '083000' ).
    cl_abap_unit_assert=>assert_equals( exp = 2
                                        act = ls_progress-deliveries ).
    cl_abap_unit_assert=>assert_equals( exp = CONV zcerp_if_sd_shp_source=>ty_quantity( 400 )
                                        act = ls_progress-gross_weight ).
    cl_abap_unit_assert=>assert_equals( exp = 75
                                        act = ls_progress-picking ).
    cl_abap_unit_assert=>assert_equals( exp = 50
                                        act = ls_progress-loading ).
    cl_abap_unit_assert=>assert_equals( exp = 0
                                        act = ls_progress-goods_issue ).
    cl_abap_unit_assert=>assert_equals( exp = zcerp_cl_sd_shp_progress=>cs_light-green
                                        act = ls_progress-light ).

  ENDMETHOD.

  METHOD light.

    " checked in, 7:30, the picking not done: the loading starts within the hour
    cl_abap_unit_assert=>assert_equals( exp = zcerp_cl_sd_shp_progress=>cs_light-yellow
                                        act = zcerp_cl_sd_shp_progress=>light_of( shipment = shipment( 2 )
                                                                                  picking  = 75
                                                                                  now_date = '20261204'
                                                                                  now_time = '073000' ) ).
    " picked: green
    cl_abap_unit_assert=>assert_equals( exp = zcerp_cl_sd_shp_progress=>cs_light-green
                                        act = zcerp_cl_sd_shp_progress=>light_of( shipment = shipment( 2 )
                                                                                  picking  = 100
                                                                                  now_date = '20261204'
                                                                                  now_time = '073000' ) ).
    " 8:15 and the loading has not started
    cl_abap_unit_assert=>assert_equals( exp = zcerp_cl_sd_shp_progress=>cs_light-red
                                        act = zcerp_cl_sd_shp_progress=>light_of( shipment = shipment( 2 )
                                                                                  picking  = 100
                                                                                  now_date = '20261204'
                                                                                  now_time = '081500' ) ).
    " 10:30, loaded, not completed
    cl_abap_unit_assert=>assert_equals( exp = zcerp_cl_sd_shp_progress=>cs_light-red
                                        act = zcerp_cl_sd_shp_progress=>light_of( shipment = shipment( 4 )
                                                                                  picking  = 100
                                                                                  now_date = '20261204'
                                                                                  now_time = '103000' ) ).
    " completed: green, whenever
    cl_abap_unit_assert=>assert_equals( exp = zcerp_cl_sd_shp_progress=>cs_light-green
                                        act = zcerp_cl_sd_shp_progress=>light_of( shipment = shipment( 5 )
                                                                                  picking  = 0
                                                                                  now_date = '20261210'
                                                                                  now_time = '120000' ) ).

  ENDMETHOD.

  METHOD kpis.

    DATA(lt_shipment) = VALUE zcerp_if_sd_shp_source=>ty_t_shipment( ( shipment( 1 ) ) ( shipment( 2 ) )
                                                                     ( shipment( 3 ) ) ( shipment( 6 ) ) ).
    DATA(ls_kpi) = zcerp_cl_sd_shp_progress=>kpis( shipments  = lt_shipment
                                                   deliveries = deliveries( )
                                                   now_date   = '20261204'
                                                   now_time   = '090000' ).
    cl_abap_unit_assert=>assert_equals( exp = 1
                                        act = ls_kpi-planned ).
    cl_abap_unit_assert=>assert_equals( exp = 1
                                        act = ls_kpi-checked_in ).
    cl_abap_unit_assert=>assert_equals( exp = 1
                                        act = ls_kpi-loading ).
    cl_abap_unit_assert=>assert_equals( exp = 1
                                        act = ls_kpi-completed ).
    " planned and checked in at 9:00: their loading should have started
    cl_abap_unit_assert=>assert_equals( exp = 2
                                        act = ls_kpi-late ).

  ENDMETHOD.

ENDCLASS.
