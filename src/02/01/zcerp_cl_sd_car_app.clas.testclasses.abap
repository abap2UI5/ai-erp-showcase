" What the app makes of a delivery before it goes to a parcel service: the
" weights as typed, in kilogram, the product for the country, the rows of
" the list. The screen itself is run on the test backend, not here.

CLASS ltcl_app DEFINITION FINAL FOR TESTING RISK LEVEL HARMLESS DURATION SHORT.

  PRIVATE SECTION.

    METHODS label_canvas FOR TESTING RAISING cx_static_check.
    METHODS weights_typed   FOR TESTING RAISING cx_static_check.
    METHODS weights_in_kg   FOR TESTING RAISING cx_static_check.
    METHODS parcels         FOR TESTING RAISING cx_static_check.
    METHODS product_country FOR TESTING RAISING cx_static_check.
    METHODS rows_of_list    FOR TESTING RAISING cx_static_check.
    METHODS shipments_map   FOR TESTING RAISING cx_static_check.

ENDCLASS.


CLASS ltcl_app IMPLEMENTATION.

  METHOD label_canvas.
    DATA(app) = NEW zcerp_cl_sd_car_app( ).
    app->design_rows = VALUE #( ( type = `TEXT` x = 7 y = 16 w = 88 h = 8 size = 12 text = `Delivery 80012008` )
                                ( type = `BARCODE` x = 7 y = 97 w = 88 h = 25 symbology = `CODE128` text = `DEMO-80012008-1` ) ).
    DATA(first) = app->render_label( ).
    cl_abap_unit_assert=>assert_true( xsdbool( first CP `JVBER*` ) ).
    app->design_rows[ 1 ]-x = 12.
    cl_abap_unit_assert=>assert_differs( exp = first act = app->render_label( ) ).
  ENDMETHOD.

  METHOD weights_typed.

    cl_abap_unit_assert=>assert_equals( exp = '12.4'
                                        act = zcerp_cl_sd_car_app=>weight_of_text( `12,4` ) ).
    cl_abap_unit_assert=>assert_equals( exp = '12.4'
                                        act = zcerp_cl_sd_car_app=>weight_of_text( ` 12.4 ` ) ).
    cl_abap_unit_assert=>assert_equals( exp = 7
                                        act = zcerp_cl_sd_car_app=>weight_of_text( `7` ) ).
    cl_abap_unit_assert=>assert_equals( exp = -1
                                        act = zcerp_cl_sd_car_app=>weight_of_text( `abc` ) ).
    cl_abap_unit_assert=>assert_equals( exp = -1
                                        act = zcerp_cl_sd_car_app=>weight_of_text( `1,2.3.4` ) ).
    cl_abap_unit_assert=>assert_equals( exp = '1000.5'
                                        act = zcerp_cl_sd_car_app=>weight_of_text( `1.000,5` ) ).
    cl_abap_unit_assert=>assert_equals( exp = -1
                                        act = zcerp_cl_sd_car_app=>weight_of_text( `` ) ).

  ENDMETHOD.

  METHOD weights_in_kg.

    cl_abap_unit_assert=>assert_equals( exp = '2.5'
                                        act = zcerp_cl_sd_car_app=>weight_in_kg( weight = 2500
                                                                                 unit   = `G` ) ).
    cl_abap_unit_assert=>assert_equals( exp = 3
                                        act = zcerp_cl_sd_car_app=>weight_in_kg( weight = 3
                                                                                 unit   = `kg` ) ).
    cl_abap_unit_assert=>assert_equals( exp = '4.536'
                                        act = zcerp_cl_sd_car_app=>weight_in_kg( weight = 10
                                                                                 unit   = `LB` ) ).
    cl_abap_unit_assert=>assert_equals( exp = -1
                                        act = zcerp_cl_sd_car_app=>weight_in_kg( weight = 1
                                                                                 unit   = `ST` ) ).

  ENDMETHOD.

  METHOD parcels.

    zcerp_cl_sd_car_app=>parcels_of( EXPORTING packages = VALUE #( ( handling_unit = `(whole delivery)` weight = `6,8` unit = `KG` )
                                                                   ( handling_unit = `HU2` weight = `2500` unit = `G` )
                                                                   ( handling_unit = `HU3` weight = `heavy` unit = `KG` )
                                                                   ( handling_unit = `HU4` weight = `1` unit = `ST` ) )
                                     IMPORTING parcels  = DATA(lt_parcel)
                                               messages = DATA(lt_message) ).

    " the delivery itself has no handling unit
    cl_abap_unit_assert=>assert_equals( exp = VALUE zcerp_if_sd_car_carrier=>ty_t_parcel( ( weight = '6.8' )
                                                                                         ( handling_unit = `HU2` weight = '2.5' ) )
                                        act = lt_parcel ).
    cl_abap_unit_assert=>assert_equals( exp = VALUE string_table( ( `Package HU3: "heavy" is not a weight.` )
                                                                  ( `Package HU4: the weight unit ST cannot be converted to kg.` ) )
                                        act = lt_message ).

  ENDMETHOD.

  METHOD product_country.

    DATA(lt_product) = zcerp_cl_sd_car_carrier_sim=>products( ).
    cl_abap_unit_assert=>assert_equals( exp = `S01STD`
                                        act = zcerp_cl_sd_car_app=>product_default( products = lt_product
                                                                                    country  = `DE` ) ).
    cl_abap_unit_assert=>assert_equals( exp = `S54REG`
                                        act = zcerp_cl_sd_car_app=>product_default( products = lt_product
                                                                                    country  = `at` ) ).
    cl_abap_unit_assert=>assert_equals( exp = `X`
                                        act = zcerp_cl_sd_car_app=>product_default( products = VALUE #( ( code = `X` ) )
                                                                                    country  = `DE` ) ).
    cl_abap_unit_assert=>assert_initial( zcerp_cl_sd_car_app=>product_default( products = VALUE #( )
                                                                               country  = `DE` ) ).

  ENDMETHOD.

  METHOD rows_of_list.

    DATA(lt_row) = zcerp_cl_sd_car_app=>rows_map( VALUE #(
        ( delivery = `80013002` ship_to_name = `Customer 003` city = `Flensburg` country = `DE` gi_date = '20261203' )
        ( delivery = `80013006` city = `Kassel` packages = 1 tracking = `T1` ) ) ).

    cl_abap_unit_assert=>assert_equals( exp = `1 (unpacked)`
                                        act = lt_row[ 1 ]-packages ).
    cl_abap_unit_assert=>assert_equals( exp = `Flensburg, DE`
                                        act = lt_row[ 1 ]-place ).
    cl_abap_unit_assert=>assert_equals( exp = `03.12.2026`
                                        act = lt_row[ 1 ]-gi_date ).
    " the state of a row is never empty
    cl_abap_unit_assert=>assert_equals( exp = `None`
                                        act = lt_row[ 1 ]-shipment-state ).
    cl_abap_unit_assert=>assert_equals( exp = `Success`
                                        act = lt_row[ 2 ]-shipment-state ).
    cl_abap_unit_assert=>assert_equals( exp = `registered`
                                        act = lt_row[ 2 ]-shipment-text ).

  ENDMETHOD.

  METHOD shipments_map.

    zcerp_cl_sd_car_app=>shipment_map(
      EXPORTING deliveries  = VALUE #( ( delivery = `80013001` shipping_point = `1000` country = `DE` city = `Flensburg` )
                                       ( delivery = `80013002` shipping_point = `1000` country = `DE` city = `flensburg`
                                         tracking = `00340434161094042557` )
                                       ( delivery = `80013003` shipping_point = `1000` country = `DE` city = `Leipzig`
                                         tracking = `00340434161094042558` )
                                       " no place on the map: an unknown city, an unknown shipping point
                                       ( delivery = `80013004` shipping_point = `1000` country = `DE` city = `Testville` )
                                       ( delivery = `80013005` shipping_point = `9999` country = `DE` city = `Leipzig` ) )
                ship_points = VALUE #( ( ship_point = `1000` country = `DE` city = `Kassel` ) )
                cities      = zcerp_cl_99_geo=>sample( )
      IMPORTING markers     = DATA(lt_marker)
                lines       = DATA(lt_line)
                unplaced    = DATA(lv_unplaced) ).

    cl_abap_unit_assert=>assert_equals( exp = 2
                                        act = lv_unplaced ).
    " the shipping point and two cities
    cl_abap_unit_assert=>assert_equals( exp = 3
                                        act = lines( lt_marker ) ).
    cl_abap_unit_assert=>assert_equals( exp = `Information`
                                        act = lt_marker[ key = `VST_1000` ]-state ).
    cl_abap_unit_assert=>assert_equals( exp = `Warning`
                                        act = lt_marker[ key = `DE_FLENSBURG` ]-state ).
    cl_abap_unit_assert=>assert_equals( exp = 10
                                        act = lt_marker[ key = `DE_FLENSBURG` ]-size ).
    cl_abap_unit_assert=>assert_equals( exp = `Success`
                                        act = lt_marker[ key = `DE_LEIPZIG` ]-state ).

    cl_abap_unit_assert=>assert_equals( exp = 2
                                        act = lines( lt_line ) ).
    DATA(ls_open) = lt_line[ to = `DE_FLENSBURG` ].
    cl_abap_unit_assert=>assert_equals( exp = `VST_1000`
                                        act = ls_open-from ).
    cl_abap_unit_assert=>assert_equals( exp = 3
                                        act = ls_open-width ).
    cl_abap_unit_assert=>assert_false( ls_open-animate ).
    cl_abap_unit_assert=>assert_not_initial( ls_open-dash ).
    cl_abap_unit_assert=>assert_true( lt_line[ to = `DE_LEIPZIG` ]-animate ).

  ENDMETHOD.

ENDCLASS.
