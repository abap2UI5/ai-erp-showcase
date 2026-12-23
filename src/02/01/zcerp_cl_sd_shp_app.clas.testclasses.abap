" The lines of the shipment cockpit under ABAP Unit - made-up shipments,
" nothing is read. Stage, progress and traffic light are tested with
" zcerp_cl_sd_shp_progress, the source with zcerp_cl_sd_shp_source_live.

CLASS ltcl_app DEFINITION FINAL FOR TESTING RISK LEVEL HARMLESS DURATION SHORT.

  PRIVATE SECTION.
    METHODS shipments
      RETURNING
        VALUE(result) TYPE zcerp_if_sd_shp_source=>ty_t_shipment.

    METHODS rows    FOR TESTING RAISING cx_static_check.
    METHODS filter  FOR TESTING RAISING cx_static_check.
    METHODS kpis    FOR TESTING RAISING cx_static_check.
    METHODS outputs FOR TESTING RAISING cx_static_check.
    METHODS no_date FOR TESTING RAISING cx_static_check.

ENDCLASS.


CLASS ltcl_app IMPLEMENTATION.

  METHOD shipments.

    result = VALUE #( planned_start_date = '20261204' planned_start_time = '080000'
                      planned_end_date   = '20261204' planned_end_time   = '100000'
                      ( shipment = `1122` stage = 2 carrier = `500100` carrier_name = `Forwarder A` plate = `KS-EF 9012` )
                      ( shipment = `1123` stage = 1 )
                      ( shipment = `1120` stage = 6 carrier = `500100` ) ).

  ENDMETHOD.

  METHOD rows.

    DATA(lt_row) = zcerp_cl_sd_shp_app=>rows_of(
        shipments  = shipments( )
        deliveries = VALUE #( ( shipment = `1122` delivery = `1` gross_weight = 300 weight_unit = `KG`
                                quantity = 10 picked = 10 )
                              ( shipment = `1122` delivery = `2` gross_weight = 100 weight_unit = `KG`
                                quantity = 4 ) )
        now_date   = '20261204'
        now_time   = '073000' ).

    cl_abap_unit_assert=>assert_equals( exp = 3
                                        act = lines( lt_row ) ).
    DATA(ls_row) = lt_row[ shipment = `1122` ].
    cl_abap_unit_assert=>assert_equals( exp = `Checked in`
                                        act = ls_row-stage_text ).
    cl_abap_unit_assert=>assert_equals( exp = `04.12.2026 08:00`
                                        act = ls_row-planned_start ).
    cl_abap_unit_assert=>assert_equals( exp = `400 KG`
                                        act = ls_row-gross_weight ).
    cl_abap_unit_assert=>assert_equals( exp = 75
                                        act = ls_row-picking ).
    cl_abap_unit_assert=>assert_equals( exp = `0 / 2`
                                        act = ls_row-goods_issue ).
    " loading within the hour, picking not done
    cl_abap_unit_assert=>assert_equals( exp = `tight`
                                        act = ls_row-light_text ).
    cl_abap_unit_assert=>assert_equals( exp = `no carrier`
                                        act = lt_row[ shipment = `1123` ]-carrier_name ).
    cl_abap_unit_assert=>assert_equals( exp = `500100`
                                        act = lt_row[ shipment = `1120` ]-carrier_name ).

  ENDMETHOD.

  METHOD filter.

    " 9:00: the planned and the checked-in one are late
    DATA(lt_row) = zcerp_cl_sd_shp_app=>rows_of( shipments  = shipments( )
                                                 deliveries = VALUE #( )
                                                 category   = zcerp_cl_sd_shp_progress=>cs_category-late
                                                 now_date   = '20261204'
                                                 now_time   = '090000' ).
    cl_abap_unit_assert=>assert_equals( exp = 2
                                        act = lines( lt_row ) ).

    lt_row = zcerp_cl_sd_shp_app=>rows_of( shipments  = shipments( )
                                           deliveries = VALUE #( )
                                           category   = zcerp_cl_sd_shp_progress=>cs_category-completed
                                           now_date   = '20261204'
                                           now_time   = '090000' ).
    cl_abap_unit_assert=>assert_equals( exp = 1
                                        act = lines( lt_row ) ).
    cl_abap_unit_assert=>assert_equals( exp = `1120`
                                        act = lt_row[ 1 ]-shipment ).

  ENDMETHOD.

  METHOD kpis.

    DATA(lt_kpi) = zcerp_cl_sd_shp_app=>kpis_of( VALUE #( planned = 1 late = 2 ) ).
    cl_abap_unit_assert=>assert_equals( exp = 5
                                        act = lines( lt_kpi ) ).
    cl_abap_unit_assert=>assert_equals( exp = `Error`
                                        act = lt_kpi[ key = zcerp_cl_sd_shp_progress=>cs_category-late ]-color ).
    cl_abap_unit_assert=>assert_equals( exp = `1`
                                        act = lt_kpi[ key = zcerp_cl_sd_shp_progress=>cs_category-planned ]-value ).

  ENDMETHOD.

  METHOD outputs.

    DATA(lt_row) = zcerp_cl_sd_shp_app=>output_rows_of(
        VALUE #( ( key = `K1` application = `V7` output_type = `ALTR` object = `1122` status = `1` )
                 ( key = `K2` application = `V2` output_type = `LD00` object = `80012008` status = `2` ) ) ).
    cl_abap_unit_assert=>assert_equals( exp = `Shipment ALTR`
                                        act = lt_row[ 1 ]-paper ).
    cl_abap_unit_assert=>assert_equals( exp = `Error`
                                        act = lt_row[ 2 ]-state ).

  ENDMETHOD.

  METHOD no_date.

    cl_abap_unit_assert=>assert_initial( zcerp_cl_sd_shp_app=>date_time_text( VALUE #( ) ) ).

  ENDMETHOD.

ENDCLASS.
