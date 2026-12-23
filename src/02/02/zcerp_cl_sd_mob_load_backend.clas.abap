"! <p class="shorttext synchronized" lang="en">Load shipment - the shipments of the system</p>
"!
"! The backend of the scanner process "Load shipment" through business-api:
"! the shipment and its deliveries (zabaputil_if_bus_sd_ship=>read), the
"! forwarding agent (zabaputil_if_bus_ca_partner=>read_vendors_list), the
"! handling units packed for the deliveries (zabaputil_if_bus_sd_hu=>
"! read_list, packing object 01) and the status "loading end"
"! (set_status between lock and unlock). With source=demo business-api
"! answers with its mock.
CLASS zcerp_cl_sd_mob_load_backend DEFINITION
  PUBLIC
  FINAL
  CREATE PUBLIC.

  PUBLIC SECTION.
    INTERFACES zcerp_if_sd_mob_load_backend.

  PROTECTED SECTION.
  PRIVATE SECTION.

    "! A range of single values
    CLASS-METHODS range_of
      IMPORTING
        values        TYPE string_table
      RETURNING
        VALUE(result) TYPE zabaputil_cl_util_util_context=>ty_t_range.

ENDCLASS.


CLASS zcerp_cl_sd_mob_load_backend IMPLEMENTATION.

  METHOD zcerp_if_sd_mob_load_backend~read_shipment.

    DATA lt_vbeln TYPE string_table.

    CLEAR: es_shipment, ev_is_error, et_message.

    DATA(lv_tknum) = zabaputil_cl_util_util_context=>conv_alpha_in( condense( CONV string( iv_shipment ) ) ).
    zabaputil_cl_bus_factory=>sd_ship( )->read( EXPORTING iv_tknum    = lv_tknum
                                                IMPORTING es_vttk     = DATA(ls_vttk)
                                                          et_vttp     = DATA(lt_vttp)
                                                          ev_is_error = ev_is_error
                                                          et_bapiret  = DATA(lt_bapiret) ).
    IF ev_is_error = abap_true OR ls_vttk IS INITIAL.
      ev_is_error = abap_true.
      et_message = zabaputil_cl_util_util_context=>msg_get_texts( lt_bapiret ).
      IF et_message IS INITIAL OR ls_vttk IS INITIAL.
        et_message = VALUE #( ( |Shipment { zabaputil_cl_util_util_context=>conv_alpha_out( lv_tknum ) } does not exist| ) ).
      ENDIF.
      RETURN.
    ENDIF.

    es_shipment = VALUE #( shipment = zabaputil_cl_util_util_context=>conv_alpha_out( ls_vttk-tknum )
                           stage    = zcerp_cl_sd_shp_progress=>stage_of(
                                          VALUE #( ( ls_vttk-stdis ) ( ls_vttk-streg ) ( ls_vttk-stlbg )
                                                   ( ls_vttk-stlad ) ( ls_vttk-stabf ) ( ls_vttk-sttbg )
                                                   ( ls_vttk-stten ) ) )
                           plate    = condense( ls_vttk-signi ) ).

    IF ls_vttk-tdlnr IS NOT INITIAL.
      zabaputil_cl_bus_factory=>ca_partner( )->read_vendors_list(
        EXPORTING it_lifnr = range_of( VALUE #( ( CONV string( ls_vttk-tdlnr ) ) ) )
        IMPORTING et_lfa1  = DATA(lt_lfa1) ).
      es_shipment-carrier_name = VALUE #( lt_lfa1[ 1 ]-name1 OPTIONAL ).
    ENDIF.

    SORT lt_vttp BY tprfo tpnum.
    LOOP AT lt_vttp INTO DATA(ls_vttp).
      INSERT CONV string( ls_vttp-vbeln ) INTO TABLE lt_vbeln.
    ENDLOOP.
    IF lt_vbeln IS INITIAL.
      RETURN.
    ENDIF.

    zabaputil_cl_bus_factory=>sd_hu( )->read_list( EXPORTING it_vpobj    = range_of( VALUE #( ( `01` ) ) )
                                                             it_vpobjkey = range_of( lt_vbeln )
                                                   IMPORTING et_vekp     = DATA(lt_vekp) ).
    SORT lt_vekp BY exidv.

    " a handling unit is loaded one by one, a delivery without one as a whole
    LOOP AT lt_vbeln INTO DATA(lv_vbeln).
      DATA(lv_delivery) = zabaputil_cl_util_util_context=>conv_alpha_out( lv_vbeln ).
      LOOP AT lt_vekp INTO DATA(ls_vekp) WHERE vpobjkey = lv_vbeln.
        INSERT VALUE #( unit     = zabaputil_cl_util_util_context=>conv_alpha_out( ls_vekp-exidv )
                        delivery = lv_delivery
                        is_hu    = abap_true ) INTO TABLE es_shipment-t_unit.
      ENDLOOP.
      IF sy-subrc <> 0.
        INSERT VALUE #( unit     = lv_delivery
                        delivery = lv_delivery ) INTO TABLE es_shipment-t_unit.
      ENDIF.
    ENDLOOP.

  ENDMETHOD.

  METHOD zcerp_if_sd_mob_load_backend~set_loading_end.

    DATA lt_bapiret TYPE bapirettab.

    CLEAR: ev_is_error, et_message.

    DATA(lv_tknum) = zabaputil_cl_util_util_context=>conv_alpha_in( condense( CONV string( iv_shipment ) ) ).
    DATA(lo_ship) = zabaputil_cl_bus_factory=>sd_ship( ).
    lo_ship->lock( EXPORTING iv_tknum    = lv_tknum
                   IMPORTING ev_is_error = ev_is_error
                             et_bapiret  = lt_bapiret ).
    IF ev_is_error = abap_false.
      lo_ship->set_status( EXPORTING iv_tknum    = lv_tknum
                                     iv_status   = zabaputil_if_bus_sd_ship=>cs_status-loading_end
                                     iv_commit   = abap_true
                           IMPORTING ev_is_error = ev_is_error
                                     et_bapiret  = lt_bapiret ).
      lo_ship->unlock( lv_tknum ).
    ENDIF.

    IF ev_is_error = abap_true.
      et_message = zabaputil_cl_util_util_context=>msg_get_texts( lt_bapiret ).
      IF et_message IS INITIAL.
        INSERT |Shipment { zabaputil_cl_util_util_context=>conv_alpha_out( lv_tknum ) }: loading end not set| INTO TABLE et_message.
      ENDIF.
    ENDIF.

  ENDMETHOD.

  METHOD zcerp_if_sd_mob_load_backend~find_hus.

    DATA lt_exidv TYPE string_table.

    " the number as scanned and with leading zeros to twenty places
    LOOP AT it_value INTO DATA(lv_value).
      DATA(lv_plain) = condense( lv_value ).
      IF lv_plain IS INITIAL.
        CONTINUE.
      ENDIF.
      INSERT lv_plain INTO TABLE lt_exidv.
      IF lv_plain CO `0123456789`.
        INSERT zabaputil_cl_util_util_context=>conv_alpha_in( iv_value  = lv_plain
                                                              iv_length = 20 ) INTO TABLE lt_exidv.
      ENDIF.
    ENDLOOP.
    IF lt_exidv IS INITIAL.
      RETURN.
    ENDIF.

    zabaputil_cl_bus_factory=>sd_hu( )->read_list( EXPORTING it_exidv = range_of( lt_exidv )
                                                   IMPORTING et_vekp  = DATA(lt_vekp) ).
    LOOP AT it_value INTO lv_value.
      DATA(lv_raw) = condense( lv_value ).
      DATA(lv_long) = zabaputil_cl_util_util_context=>conv_alpha_in(
                          iv_value  = zabaputil_cl_util_util_context=>conv_alpha_out( lv_raw )
                          iv_length = 20 ).
      LOOP AT lt_vekp TRANSPORTING NO FIELDS WHERE exidv = lv_raw OR exidv = lv_long.
        INSERT lv_value INTO TABLE result.
        EXIT.
      ENDLOOP.
    ENDLOOP.

  ENDMETHOD.

  METHOD range_of.

    LOOP AT values INTO DATA(lv_value).
      INSERT VALUE #( sign   = `I`
                      option = `EQ`
                      low    = lv_value ) INTO TABLE result.
    ENDLOOP.

  ENDMETHOD.

ENDCLASS.
