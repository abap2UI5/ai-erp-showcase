"! <p class="shorttext synchronized" lang="en">Parcel carrier - the deliveries of the system</p>
"!
"! Reads the deliveries through business-api: the headers by range
"! (zabaputil_if_bus_sd_dlv=>read_list), one delivery (read), the
"! ship-to party of it and its address (zabaputil_if_bus_sd_order=>
"! read_partners_with_names, zabaputil_if_bus_ca_partner=>read_addresses_list) and
"! the handling units packed for it, packing object 01
"! (zabaputil_if_bus_sd_hu=>read_list) - each one parcel with its gross
"! weight. A delivery without handling units is one parcel with the gross
"! weight of the delivery.
"!
"! Only the simulated parcel service is available.
"!
"! The tracking number is kept in the bill of lading of the delivery
"! (field bolnr of the delivery header, written by
"! zabaputil_if_bus_sd_dlv=>change_bill_of_lading). The field holds
"! one number: with several parcels the first one - the others are on
"! their labels only, and tracking_save says so.
"!
"! Where a shipping point ships from is set up in the table zcerp_sd_shp,
"! where a city lies in zcerp_99_geo (zcerp_cl_99_geo) - business-api knows
"! neither. The table is read through business-api
"! (zabaputil_if_bus_ca_table); its mock answers with the rows of
"! sample_ship_points: shipping point 1000 ships from Kassel, 2000 from
"! Leipzig.
CLASS zcerp_cl_sd_car_source_live DEFINITION
  PUBLIC
  FINAL
  CREATE PUBLIC.

  PUBLIC SECTION.
    INTERFACES zcerp_if_sd_car_source.

    "! The list stops at that many deliveries
    CONSTANTS c_max_rows TYPE i VALUE 500.

    "! The table of the shipping points
    CONSTANTS c_table_ship_point TYPE string VALUE `ZCERP_SD_SHP`.
    "! Where the shipping points of the sample deliveries ship from
    CLASS-METHODS sample_ship_points
      RETURNING
        VALUE(result) TYPE zcerp_if_sd_car_source=>ty_t_ship_point.

  PROTECTED SECTION.

    "! The handling units of deliveries, packing object 01
    "! @parameter deliveries | the numbers as the system keeps them
    CLASS-METHODS handling_units_read
      IMPORTING
        deliveries    TYPE string_table
      RETURNING
        VALUE(result) TYPE zabaputil_if_bus_sd_hu=>ty_t_vekp.

  PRIVATE SECTION.

    "! Register the sample shipping points.
    CLASS-METHODS sample_register.

ENDCLASS.


CLASS zcerp_cl_sd_car_source_live IMPLEMENTATION.

  METHOD zcerp_if_sd_car_source~deliveries_read.

    DATA lt_vbeln TYPE zabaputil_cl_util_util_context=>ty_t_range.
    DATA lt_vstel TYPE zabaputil_cl_util_util_context=>ty_t_range.
    DATA lt_wadat TYPE zabaputil_cl_util_util_context=>ty_t_range.
    DATA lt_kunnr TYPE zabaputil_cl_util_util_context=>ty_t_range.
    DATA lt_key   TYPE string_table.
    DATA lv_error TYPE abap_bool.

    CLEAR: deliveries, messages.

    " delivery numbers with leading zeros to ten places, as stored
    lt_vbeln = CORRESPONDING #( zabaputil_cl_util_util_context=>range_alpha_in( filter-delivery ) ).
    lt_vstel = CORRESPONDING #( filter-shipping_point ).
    IF filter-date_to IS NOT INITIAL.
      INSERT VALUE #( sign   = `I`
                      option = `LE`
                      low    = filter-date_to ) INTO TABLE lt_wadat.
    ENDIF.

    IF lt_vbeln IS INITIAL AND lt_vstel IS INITIAL.
      INSERT `Enter a delivery or a shipping point.` INTO TABLE messages.
      RETURN.
    ENDIF.

    zabaputil_cl_bus_factory=>sd_dlv( )->read_list( EXPORTING it_vbeln    = lt_vbeln
                                                              it_vstel    = lt_vstel
                                                              it_wadat    = lt_wadat
                                                              iv_max_rows = c_max_rows
                                                    IMPORTING et_likp     = DATA(lt_likp)
                                                              ev_is_error = lv_error
                                                              et_bapiret  = DATA(lt_bapiret) ).
    IF lv_error = abap_true.
      messages = zabaputil_cl_util_util_context=>msg_get_texts( lt_bapiret ).
      RETURN.
    ENDIF.
    IF lines( lt_likp ) >= c_max_rows.
      INSERT |The list shows the first { c_max_rows } deliveries - narrow the search.| INTO TABLE messages.
    ENDIF.

    LOOP AT lt_likp INTO DATA(ls_likp).
      INSERT VALUE #( delivery       = zabaputil_cl_util_util_context=>conv_alpha_out( ls_likp-vbeln )
                      shipping_point = ls_likp-vstel
                      gi_date        = ls_likp-wadat
                      ship_to        = zabaputil_cl_util_util_context=>conv_alpha_out( ls_likp-kunnr )
                      tracking       = condense( ls_likp-bolnr ) ) INTO TABLE deliveries.
      INSERT CONV string( ls_likp-vbeln ) INTO TABLE lt_key.
      IF NOT line_exists( lt_kunnr[ low = ls_likp-kunnr ] ).
        INSERT VALUE #( sign   = `I`
                        option = `EQ`
                        low    = ls_likp-kunnr ) INTO TABLE lt_kunnr.
      ENDIF.
    ENDLOOP.

    " the name and the town of the ship-to party
    IF lt_kunnr IS NOT INITIAL.
      zabaputil_cl_bus_factory=>ca_partner( )->read_customers_list( EXPORTING it_kunnr = lt_kunnr
                                                                    IMPORTING et_kna1  = DATA(lt_kna1) ).
    ENDIF.
    " the number of handling units of each
    DATA(lt_vekp) = handling_units_read( lt_key ).

    LOOP AT deliveries ASSIGNING FIELD-SYMBOL(<ls_delivery>).
      DATA(lv_kunnr) = zabaputil_cl_util_util_context=>conv_alpha_in( iv_value = <ls_delivery>-ship_to iv_length = 10 ).
      LOOP AT lt_kna1 INTO DATA(ls_kna1) WHERE kunnr = lv_kunnr.
        <ls_delivery>-ship_to_name = ls_kna1-name1.
        <ls_delivery>-city         = ls_kna1-ort01.
        <ls_delivery>-country      = ls_kna1-land1.
        EXIT.
      ENDLOOP.
      DATA(lv_vbeln) = zabaputil_cl_util_util_context=>conv_alpha_in( iv_value = <ls_delivery>-delivery iv_length = 10 ).
      LOOP AT lt_vekp TRANSPORTING NO FIELDS WHERE vpobjkey = lv_vbeln.
        <ls_delivery>-packages = <ls_delivery>-packages + 1.
      ENDLOOP.
    ENDLOOP.

    IF filter-open_only = abap_true.
      DELETE deliveries WHERE tracking IS NOT INITIAL.
    ENDIF.
    SORT deliveries BY gi_date delivery.

  ENDMETHOD.

  METHOD zcerp_if_sd_car_source~delivery_read.

    DATA lt_vbeln TYPE zabaputil_cl_util_util_context=>ty_t_range.
    DATA lt_addr  TYPE zabaputil_cl_util_util_context=>ty_t_range.
    DATA lv_error TYPE abap_bool.

    CLEAR: detail, messages.

    DATA(lv_vbeln) = zabaputil_cl_util_util_context=>conv_alpha_in( iv_value = delivery iv_length = 10 ).
    zabaputil_cl_bus_factory=>sd_dlv( )->read( EXPORTING iv_vbeln    = lv_vbeln
                                               IMPORTING es_likp     = DATA(ls_likp)
                                                         ev_is_error = lv_error
                                                         et_bapiret  = DATA(lt_bapiret) ).
    IF lv_error = abap_true OR ls_likp IS INITIAL.
      messages = zabaputil_cl_util_util_context=>msg_get_texts( lt_bapiret ).
      IF messages IS INITIAL.
        INSERT |Delivery { delivery } does not exist.| INTO TABLE messages.
      ENDIF.
      RETURN.
    ENDIF.

    detail = VALUE #( delivery       = zabaputil_cl_util_util_context=>conv_alpha_out( ls_likp-vbeln )
                      shipping_point = ls_likp-vstel
                      gi_date        = ls_likp-wadat
                      ship_to        = zabaputil_cl_util_util_context=>conv_alpha_out( ls_likp-kunnr ) ).

    " the address of the ship-to party: the one at the delivery, else the
    " one of the customer master
    INSERT VALUE #( sign   = `I`
                    option = `EQ`
                    low    = lv_vbeln ) INTO TABLE lt_vbeln.
    zabaputil_cl_bus_factory=>sd_order( )->read_partners_with_names(
      EXPORTING it_vbeln   = lt_vbeln
                it_parvw   = VALUE zabaputil_cl_util_util_context=>ty_t_range( ( sign   = `I`
                                                                                 option = `EQ`
                                                                                 low    = `WE` ) )
                iv_header  = abap_true
      IMPORTING et_partner = DATA(lt_partner) ).
    LOOP AT lt_partner INTO DATA(ls_partner).
      DATA(lv_adrnr) = CONV string( ls_partner-adrnr ).
      EXIT.
    ENDLOOP.
    IF lv_adrnr IS NOT INITIAL.
      INSERT VALUE #( sign   = `I`
                      option = `EQ`
                      low    = lv_adrnr ) INTO TABLE lt_addr.
      zabaputil_cl_bus_factory=>ca_partner( )->read_addresses_list( EXPORTING it_addrnumber = lt_addr
                                                                    IMPORTING et_adrc       = DATA(lt_adrc) ).
      " the international versions of an address come after the plain one
      LOOP AT lt_adrc ASSIGNING FIELD-SYMBOL(<ls_adrc>) WHERE nation IS INITIAL.
        detail-consignee = VALUE #( name1       = condense( <ls_adrc>-name1 )
                                    name2       = condense( <ls_adrc>-name2 )
                                    street      = condense( <ls_adrc>-street )
                                    house       = condense( <ls_adrc>-house_num1 )
                                    postal_code = condense( <ls_adrc>-post_code1 )
                                    city        = condense( <ls_adrc>-city1 )
                                    country     = condense( <ls_adrc>-country )
                                    phone       = condense( <ls_adrc>-tel_number ) ).
        EXIT.
      ENDLOOP.
    ENDIF.
    IF detail-consignee IS INITIAL.
      INSERT `The address of the ship-to party cannot be read.` INTO TABLE messages.
    ENDIF.

    " the parcels: the handling units, else the delivery as one
    DATA(lv_tracking) = condense( ls_likp-bolnr ).
    LOOP AT handling_units_read( VALUE #( ( lv_vbeln ) ) ) ASSIGNING FIELD-SYMBOL(<ls_vekp>).
      INSERT VALUE #( handling_unit = zabaputil_cl_util_util_context=>conv_alpha_out( <ls_vekp>-exidv )
                      packaging     = zabaputil_cl_util_util_context=>conv_alpha_out( <ls_vekp>-vhilm )
                      weight        = <ls_vekp>-brgew
                      weight_unit   = <ls_vekp>-gewei ) INTO TABLE detail-t_package.
    ENDLOOP.
    IF detail-t_package IS INITIAL.
      INSERT VALUE #( weight      = ls_likp-btgew
                      weight_unit = ls_likp-gewei
                      tracking    = lv_tracking ) INTO TABLE detail-t_package.
    ELSEIF lv_tracking IS NOT INITIAL.
      " one number at the delivery: it stands for the first parcel
      detail-t_package[ 1 ]-tracking = lv_tracking.
    ENDIF.

  ENDMETHOD.

  METHOD zcerp_if_sd_car_source~carriers_read.

    DATA(carrier) = NEW zcerp_cl_sd_car_carrier_demo( ).
    INSERT carrier->zcerp_if_sd_car_carrier~describe( ) INTO TABLE result.

  ENDMETHOD.

  METHOD zcerp_if_sd_car_source~carrier_get.

    IF id = `DEMO`.
      result = NEW zcerp_cl_sd_car_carrier_demo( ).
    ENDIF.

  ENDMETHOD.

  METHOD zcerp_if_sd_car_source~tracking_save.

    DATA lv_error TYPE abap_bool.

    CLEAR: saved, messages.

    DATA(lt_tracking) = VALUE string_table( FOR ls_label IN labels WHERE ( tracking IS NOT INITIAL ) ( ls_label-tracking ) ).
    IF lt_tracking IS INITIAL.
      INSERT |No tracking number for delivery { delivery }.| INTO TABLE messages.
      RETURN.
    ENDIF.

    " the bill of lading holds one number - the first parcel's
    zabaputil_cl_bus_factory=>sd_dlv( )->change_bill_of_lading(
      EXPORTING iv_vbeln    = CONV #( zabaputil_cl_util_util_context=>conv_alpha_in( iv_value = delivery iv_length = 10 ) )
                iv_bolnr    = CONV #( lt_tracking[ 1 ] )
                iv_commit   = abap_true
      IMPORTING ev_is_error = lv_error
                et_bapiret  = DATA(lt_bapiret) ).
    IF lv_error = abap_true.
      messages = zabaputil_cl_util_util_context=>msg_get_texts( lt_bapiret ).
      INSERT |Tracking numbers { concat_lines_of( table = lt_tracking
                                                 sep   = `, ` ) }: note them - they are not in the delivery.|
             INTO TABLE messages.
      RETURN.
    ENDIF.

    saved = abap_true.
    IF lines( lt_tracking ) > 1.
      DELETE lt_tracking INDEX 1.
      INSERT |The delivery holds the first tracking number; { concat_lines_of( table = lt_tracking
                                                                                  sep   = `, ` ) } |
          && |are on their labels only.| INTO TABLE messages.
    ENDIF.

  ENDMETHOD.

  METHOD zcerp_if_sd_car_source~places_read.

    CLEAR: ship_points, cities.
    cities = zcerp_cl_99_geo=>cities( ).

    DATA lt_row TYPE STANDARD TABLE OF zcerp_sd_shp WITH EMPTY KEY.

    sample_register( ).
    zabaputil_cl_bus_factory=>ca_table( )->read( EXPORTING iv_table    = c_table_ship_point
                                                 IMPORTING et_data     = lt_row
                                                           ev_is_error = DATA(lv_error) ).
    IF lv_error = abap_true.
      RETURN.
    ENDIF.
    SORT lt_row BY ship_point.
    LOOP AT lt_row INTO DATA(ls_row).
      INSERT VALUE #( ship_point = condense( ls_row-ship_point )
                      country    = condense( ls_row-country )
                      city       = condense( ls_row-city ) ) INTO TABLE ship_points.
    ENDLOOP.

  ENDMETHOD.

  METHOD sample_register.

    DATA lt_row TYPE STANDARD TABLE OF zcerp_sd_shp WITH EMPTY KEY.

    LOOP AT sample_ship_points( ) INTO DATA(ls_point).
      INSERT VALUE #( ship_point = ls_point-ship_point
                      country    = ls_point-country
                      city       = ls_point-city ) INTO TABLE lt_row.
    ENDLOOP.
    zabaputil_cl_bus_mock=>table_sample_set( iv_table = c_table_ship_point
                                             it_key   = VALUE #( ( `SHIP_POINT` ) )
                                             it_data  = lt_row ).

  ENDMETHOD.

  METHOD sample_ship_points.

    result = VALUE #( country = `DE`
                      ( ship_point = `1000` city = `Kassel` )
                      ( ship_point = `2000` city = `Leipzig` ) ).

  ENDMETHOD.

  METHOD handling_units_read.

    DATA lt_vpobj  TYPE zabaputil_cl_util_util_context=>ty_t_range.
    DATA lt_objkey TYPE zabaputil_cl_util_util_context=>ty_t_range.

    IF deliveries IS INITIAL.
      RETURN.
    ENDIF.
    lt_vpobj = VALUE #( ( sign = `I` option = `EQ` low = `01` ) ).
    LOOP AT deliveries INTO DATA(lv_delivery).
      INSERT VALUE #( sign   = `I`
                      option = `EQ`
                      low    = lv_delivery ) INTO TABLE lt_objkey.
    ENDLOOP.
    zabaputil_cl_bus_factory=>sd_hu( )->read_list( EXPORTING it_vpobj    = lt_vpobj
                                                             it_vpobjkey = lt_objkey
                                                   IMPORTING et_vekp     = result ).

  ENDMETHOD.

ENDCLASS.
