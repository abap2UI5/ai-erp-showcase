"! <p class="shorttext synchronized" lang="en">Delivery rework - the deliveries of the system</p>
"!
"! Reads and posts outbound deliveries through business-api,
"! zabaputil_cl_bus_sd_dlv above all: the headers by range
"! (read_list), one delivery (read), its partners with their names
"! (zabaputil_if_bus_sd_order=>read_partners_with_names), its serial numbers
"! (zabaputil_if_bus_sd_serial=>read_by_delivery) and its picked
"! quantities - the picking is a row of the document flow (read_flow_list,
"! category Q) in the base unit. Every posting is one call of business-api
"! that commits itself (iv_commit).
"!
"! The weight: the gross weight of one unit of a material and the tare of
"! the handling units, converted into the weight unit of the delivery
"! (zabaputil_if_bus_sd_dlv=>read_weights).
"!
"! The goods issue status is read from the delivery header (field wbstk),
"! where ERP keeps it. A header that comes without it - ERP keeps the
"! status apart - is asked business-api
"! (zabaputil_if_bus_sd_dlv=>read_goods_issue_status, from the document
"! flow).
CLASS zcerp_cl_sd_dlv_source_live DEFINITION
  PUBLIC
  FINAL
  CREATE PUBLIC.

  PUBLIC SECTION.
    INTERFACES zcerp_if_sd_dlv_source.

    "! The list stops at that many deliveries
    CONSTANTS c_max_rows TYPE i VALUE 500.
    "! The equipment category a missing serial number is created with - to
    "! be confirmed on a system: it follows the serial number profile there
    CONSTANTS c_eqtyp TYPE string VALUE `S`.

  PROTECTED SECTION.

    "! The goods issue status of deliveries that do not carry it themselves
    "! (zabaputil_if_bus_sd_dlv=>read_goods_issue_status: the document flow)
    "! @parameter deliveries | the deliveries, their numbers as the user reads them
    METHODS gi_status_set
      CHANGING
        deliveries TYPE zcerp_if_sd_dlv_source=>ty_t_delivery.

    "! A posting that went through: its messages, a success when it has none
    METHODS posted
      IMPORTING
        bapiret  TYPE STANDARD TABLE
        is_error TYPE abap_bool
        text     TYPE string
      EXPORTING
        messages TYPE zcerp_if_sd_dlv_source=>ty_t_message
        error    TYPE abap_bool.

  PRIVATE SECTION.

    " a serial number as the system keeps it - the rows of add_serial_numbers
    TYPES ty_sernr TYPE c LENGTH 18.
    TYPES ty_t_sernr TYPE STANDARD TABLE OF ty_sernr WITH EMPTY KEY.
ENDCLASS.


CLASS zcerp_cl_sd_dlv_source_live IMPLEMENTATION.

  METHOD zcerp_if_sd_dlv_source~deliveries_read.

    DATA lt_vbeln TYPE zabaputil_cl_util_util_context=>ty_t_range.
    DATA lt_vstel TYPE zabaputil_cl_util_util_context=>ty_t_range.
    DATA lt_wadat TYPE zabaputil_cl_util_util_context=>ty_t_range.
    DATA lt_kunnr TYPE zabaputil_cl_util_util_context=>ty_t_range.
    DATA lv_error TYPE abap_bool.
    DATA lv_flow  TYPE abap_bool.

    CLEAR: deliveries, messages.

    " delivery numbers with leading zeros to ten places, as stored
    lt_vbeln = CORRESPONDING #( zabaputil_cl_util_util_context=>range_alpha_in( filter-delivery ) ).
    lt_vstel = CORRESPONDING #( filter-shipping_point ).
    IF filter-date_from IS NOT INITIAL OR filter-date_to IS NOT INITIAL.
      INSERT VALUE #( sign   = `I`
                      option = `BT`
                      low    = filter-date_from
                      high   = COND #( WHEN filter-date_to IS INITIAL THEN '99991231' ELSE filter-date_to ) )
             INTO TABLE lt_wadat.
    ENDIF.

    IF lt_vbeln IS INITIAL AND lt_vstel IS INITIAL AND lt_wadat IS INITIAL.
      INSERT `Enter a delivery, a shipping point or a date.` INTO TABLE messages.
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

    LOOP AT lt_likp INTO DATA(ls_likp).
      DATA(ls_delivery) = VALUE zcerp_if_sd_dlv_source=>ty_s_delivery(
          delivery       = zabaputil_cl_util_util_context=>conv_alpha_out( ls_likp-vbeln )
          delivery_type  = ls_likp-lfart
          shipping_point = ls_likp-vstel
          ship_to        = zabaputil_cl_util_util_context=>conv_alpha_out( ls_likp-kunnr )
          gi_date        = ls_likp-wadat
          gross_weight   = ls_likp-btgew
          net_weight     = ls_likp-ntgew
          weight_unit    = ls_likp-gewei ).
      " the header always has the field now: an initial one is not filled
      IF ls_likp-wbstk IS NOT INITIAL.
        ls_delivery-gi_status = ls_likp-wbstk.
      ELSE.
        lv_flow = abap_true.
      ENDIF.
      INSERT ls_delivery INTO TABLE deliveries.
      IF NOT line_exists( lt_kunnr[ low = ls_likp-kunnr ] ).
        INSERT VALUE #( sign   = `I`
                        option = `EQ`
                        low    = ls_likp-kunnr ) INTO TABLE lt_kunnr.
      ENDIF.
    ENDLOOP.

    " ERP keeps the status apart from the header: the flow says it then
    IF lv_flow = abap_true.
      gi_status_set( CHANGING deliveries = deliveries ).
    ENDIF.
    IF filter-open_only = abap_true.
      DELETE deliveries WHERE gi_status = zcerp_if_sd_dlv_source=>cs_gi_status-done.
    ENDIF.

    IF lt_kunnr IS NOT INITIAL.
      zabaputil_cl_bus_factory=>ca_partner( )->read_customers_list( EXPORTING it_kunnr = lt_kunnr
                                                                    IMPORTING et_kna1  = DATA(lt_kna1) ).
      LOOP AT deliveries ASSIGNING FIELD-SYMBOL(<ls_delivery>).
        DATA(lv_kunnr) = zabaputil_cl_util_util_context=>conv_alpha_in( iv_value = <ls_delivery>-ship_to iv_length = 10 ).
        LOOP AT lt_kna1 INTO DATA(ls_kna1) WHERE kunnr = lv_kunnr.
          <ls_delivery>-ship_to_name = ls_kna1-name1.
          EXIT.
        ENDLOOP.
      ENDLOOP.
    ENDIF.

    SORT deliveries BY gi_date delivery.

  ENDMETHOD.

  METHOD gi_status_set.

    DATA lt_vbeln TYPE string_table.

    LOOP AT deliveries INTO DATA(ls_delivery) WHERE gi_status IS INITIAL.
      INSERT zabaputil_cl_util_util_context=>conv_alpha_in( iv_value = ls_delivery-delivery iv_length = 10 ) INTO TABLE lt_vbeln.
    ENDLOOP.
    IF lt_vbeln IS INITIAL.
      RETURN.
    ENDIF.

    zabaputil_cl_bus_factory=>sd_dlv( )->read_goods_issue_status( EXPORTING it_vbeln  = lt_vbeln
                                                                  IMPORTING et_status = DATA(lt_status) ).

    LOOP AT deliveries ASSIGNING FIELD-SYMBOL(<ls_delivery>) WHERE gi_status IS INITIAL.
      DATA(lv_vbeln) = zabaputil_cl_util_util_context=>conv_alpha_in( iv_value = <ls_delivery>-delivery iv_length = 10 ).
      <ls_delivery>-gi_status = zcerp_if_sd_dlv_source=>cs_gi_status-none.
      LOOP AT lt_status INTO DATA(ls_status) WHERE vbeln = lv_vbeln.
        <ls_delivery>-gi_status = ls_status-wbstk.
        EXIT.
      ENDLOOP.
    ENDLOOP.

  ENDMETHOD.

  METHOD zcerp_if_sd_dlv_source~delivery_read.

    DATA lt_vbelv   TYPE zabaputil_cl_util_util_context=>ty_t_range.
    DATA lt_vbtyp_n TYPE zabaputil_cl_util_util_context=>ty_t_range.
    DATA lt_vbeln   TYPE zabaputil_cl_util_util_context=>ty_t_range.
    DATA lv_error   TYPE abap_bool.
    DATA lv_picked  TYPE zcerp_if_sd_dlv_source=>ty_quantity.

    CLEAR: header, items, partners, serials, messages.

    DATA(lv_vbeln) = zabaputil_cl_util_util_context=>conv_alpha_in( iv_value = delivery iv_length = 10 ).

    zabaputil_cl_bus_factory=>sd_dlv( )->read( EXPORTING iv_vbeln    = lv_vbeln
                                               IMPORTING es_likp     = DATA(ls_likp)
                                                         et_lips     = DATA(lt_lips)
                                                         ev_is_error = lv_error
                                                         et_bapiret  = DATA(lt_bapiret) ).
    IF lv_error = abap_true OR ls_likp IS INITIAL.
      messages = zabaputil_cl_util_util_context=>msg_get_texts( lt_bapiret ).
      IF messages IS INITIAL.
        INSERT |Delivery { delivery } does not exist.| INTO TABLE messages.
      ENDIF.
      RETURN.
    ENDIF.

    header = VALUE #( delivery       = zabaputil_cl_util_util_context=>conv_alpha_out( ls_likp-vbeln )
                      delivery_type  = ls_likp-lfart
                      shipping_point = ls_likp-vstel
                      ship_to        = zabaputil_cl_util_util_context=>conv_alpha_out( ls_likp-kunnr )
                      gi_date        = ls_likp-wadat
                      gross_weight   = ls_likp-btgew
                      net_weight     = ls_likp-ntgew
                      weight_unit    = ls_likp-gewei ).

    " what follows the delivery: its picking (Q)
    INSERT VALUE #( sign   = `I`
                    option = `EQ`
                    low    = lv_vbeln ) INTO TABLE lt_vbelv.
    lt_vbtyp_n = VALUE #( ( sign = `I` option = `EQ` low = `Q` ) ).
    zabaputil_cl_bus_factory=>sd_dlv( )->read_flow_list( EXPORTING it_vbelv   = lt_vbelv
                                                                   it_vbtyp_n = lt_vbtyp_n
                                                         IMPORTING et_vbfa    = DATA(lt_vbfa) ).

    " the header carries the goods issue status in ERP, ERP keeps it apart
    header-gi_status = ls_likp-wbstk.
    IF header-gi_status IS INITIAL.
      DATA(lt_delivery) = VALUE zcerp_if_sd_dlv_source=>ty_t_delivery( ( header ) ).
      gi_status_set( CHANGING deliveries = lt_delivery ).
      header-gi_status = lt_delivery[ 1 ]-gi_status.
    ENDIF.

    LOOP AT lt_lips INTO DATA(ls_lips).
      " the picked quantity is kept in the base unit
      CLEAR lv_picked.
      LOOP AT lt_vbfa INTO DATA(ls_vbfa) WHERE vbtyp_n = `Q` AND posnv = ls_lips-posnr.
        lv_picked = lv_picked + ls_vbfa-rfmng.
      ENDLOOP.
      IF ls_lips-umvkz <> 0 AND ls_lips-umvkn <> 0.
        lv_picked = lv_picked * ls_lips-umvkn / ls_lips-umvkz.
      ENDIF.
      INSERT VALUE #( item          = zabaputil_cl_util_util_context=>conv_alpha_out( ls_lips-posnr )
                      material      = zabaputil_cl_util_util_context=>conv_alpha_out( ls_lips-matnr )
                      description   = ls_lips-arktx
                      quantity      = ls_lips-lfimg
                      picked        = lv_picked
                      unit          = ls_lips-vrkme
                      batch         = ls_lips-charg
                      plant         = ls_lips-werks
                      location      = ls_lips-lgort
                      serial_needed = xsdbool( ls_lips-serail IS NOT INITIAL ) ) INTO TABLE items.
    ENDLOOP.

    " the partners of the header, with the names of customers and vendors
    INSERT VALUE #( sign   = `I`
                    option = `EQ`
                    low    = lv_vbeln ) INTO TABLE lt_vbeln.
    zabaputil_cl_bus_factory=>sd_order( )->read_partners_with_names( EXPORTING it_vbeln   = lt_vbeln
                                                                               iv_header  = abap_true
                                                                     IMPORTING et_partner = DATA(lt_vbpa) ).
    LOOP AT lt_vbpa INTO DATA(ls_vbpa).
      DATA(ls_partner) = VALUE zcerp_if_sd_dlv_source=>ty_s_partner( function = ls_vbpa-parvw
                                                                     name     = ls_vbpa-name1 ).
      ls_partner-partner = zabaputil_cl_util_util_context=>conv_alpha_out( COND string( WHEN ls_vbpa-kunnr IS NOT INITIAL THEN ls_vbpa-kunnr
                                                                                        WHEN ls_vbpa-lifnr IS NOT INITIAL THEN ls_vbpa-lifnr
                                                                                        ELSE ls_vbpa-pernr ) ).
      INSERT ls_partner INTO TABLE partners.
      IF ls_vbpa-parvw = `WE`.
        header-ship_to_name = ls_partner-name.
      ENDIF.
    ENDLOOP.

    zabaputil_cl_bus_factory=>sd_serial( )->read_by_delivery( EXPORTING iv_vbeln  = lv_vbeln
                                                              IMPORTING et_serial = DATA(lt_serial) ).
    LOOP AT lt_serial INTO DATA(ls_serial).
      INSERT VALUE #( item     = zabaputil_cl_util_util_context=>conv_alpha_out( ls_serial-posnr )
                      material = zabaputil_cl_util_util_context=>conv_alpha_out( ls_serial-matnr )
                      serial   = zabaputil_cl_util_util_context=>conv_alpha_out( ls_serial-sernr ) ) INTO TABLE serials.
    ENDLOOP.

  ENDMETHOD.

  METHOD zcerp_if_sd_dlv_source~weight_read.

    DATA lv_error TYPE abap_bool.

    CLEAR: items, hus, messages.

    DATA(lv_unit) = COND string( WHEN weight_unit IS INITIAL THEN `KG` ELSE to_upper( weight_unit ) ).

    " the items by the gross weight of one sales unit, the handling units
    " packed for the delivery by their tare - all in the unit asked for
    zabaputil_cl_bus_factory=>sd_dlv( )->read_weights( EXPORTING iv_vbeln    = zabaputil_cl_util_util_context=>conv_alpha_in( iv_value = delivery iv_length = 10 )
                                                                 iv_gewei    = lv_unit
                                                       IMPORTING et_item     = DATA(lt_item)
                                                                 et_hu       = DATA(lt_hu)
                                                                 ev_is_error = lv_error
                                                                 et_bapiret  = DATA(lt_bapiret) ).
    IF lv_error = abap_true.
      messages = zabaputil_cl_util_util_context=>msg_get_texts( lt_bapiret ).
      RETURN.
    ENDIF.

    LOOP AT lt_item INTO DATA(ls_item).
      INSERT VALUE #( item     = zabaputil_cl_util_util_context=>conv_alpha_out( ls_item-posnr )
                      material = zabaputil_cl_util_util_context=>conv_alpha_out( ls_item-matnr )
                      quantity = ls_item-lfimg
                      unit     = ls_item-vrkme
                      per_unit = ls_item-brgew_unit
                      known    = ls_item-known ) INTO TABLE items.
    ENDLOOP.

    LOOP AT lt_hu INTO DATA(ls_hu).
      INSERT VALUE #( handling_unit = zabaputil_cl_util_util_context=>conv_alpha_out( ls_hu-exidv )
                      packaging     = zabaputil_cl_util_util_context=>conv_alpha_out( ls_hu-vhilm )
                      tare          = ls_hu-tarag ) INTO TABLE hus.
    ENDLOOP.

  ENDMETHOD.

  METHOD zcerp_if_sd_dlv_source~quantity_change.

    CLEAR: messages, error.

    zabaputil_cl_bus_factory=>sd_dlv( )->change_quantity( EXPORTING iv_vbeln    = CONV #( zabaputil_cl_util_util_context=>conv_alpha_in( iv_value = delivery iv_length = 10 ) )
                                                                    iv_posnr    = CONV #( zabaputil_cl_util_util_context=>conv_alpha_in( iv_value = item iv_length = 6 ) )
                                                                    iv_lfimg    = quantity
                                                                    iv_vrkme    = unit
                                                                    iv_commit   = abap_true
                                                          IMPORTING ev_is_error = DATA(lv_error)
                                                                    et_bapiret  = DATA(lt_bapiret) ).
    posted( EXPORTING bapiret  = lt_bapiret
                      is_error = lv_error
                      text     = |Delivery { delivery }: delivery quantity of item { item } changed.|
            IMPORTING messages = messages
                      error    = error ).

  ENDMETHOD.

  METHOD zcerp_if_sd_dlv_source~pick_change.

    CLEAR: messages, error.

    zabaputil_cl_bus_factory=>sd_dlv( )->change_pick_quantity( EXPORTING iv_vbeln    = CONV #( zabaputil_cl_util_util_context=>conv_alpha_in( iv_value = delivery iv_length = 10 ) )
                                                                         iv_posnr    = CONV #( zabaputil_cl_util_util_context=>conv_alpha_in( iv_value = item iv_length = 6 ) )
                                                                         iv_pikmg    = picked
                                                                         iv_vrkme    = unit
                                                                         iv_commit   = abap_true
                                                               IMPORTING ev_is_error = DATA(lv_error)
                                                                         et_bapiret  = DATA(lt_bapiret) ).
    posted( EXPORTING bapiret  = lt_bapiret
                      is_error = lv_error
                      text     = |Delivery { delivery }: picked quantity of item { item } set.|
            IMPORTING messages = messages
                      error    = error ).

  ENDMETHOD.

  METHOD zcerp_if_sd_dlv_source~item_delete.

    CLEAR: messages, error.

    zabaputil_cl_bus_factory=>sd_dlv( )->delete_item( EXPORTING iv_vbeln    = CONV #( zabaputil_cl_util_util_context=>conv_alpha_in( iv_value = delivery iv_length = 10 ) )
                                                                iv_posnr    = CONV #( zabaputil_cl_util_util_context=>conv_alpha_in( iv_value = item iv_length = 6 ) )
                                                                iv_commit   = abap_true
                                                      IMPORTING ev_is_error = DATA(lv_error)
                                                                et_bapiret  = DATA(lt_bapiret) ).
    posted( EXPORTING bapiret  = lt_bapiret
                      is_error = lv_error
                      text     = |Delivery { delivery }: item { item } deleted.|
            IMPORTING messages = messages
                      error    = error ).

  ENDMETHOD.

  METHOD zcerp_if_sd_dlv_source~partner_change.

    CLEAR: messages, error.

    zabaputil_cl_bus_factory=>sd_dlv( )->change_partner( EXPORTING iv_vbeln    = CONV #( zabaputil_cl_util_util_context=>conv_alpha_in( iv_value = delivery iv_length = 10 ) )
                                                                   iv_parvw    = function
                                                                   iv_parnr    = zabaputil_cl_util_util_context=>conv_alpha_in( iv_value = partner iv_length = 10 )
                                                                   iv_commit   = abap_true
                                                         IMPORTING ev_is_error = DATA(lv_error)
                                                                   et_bapiret  = DATA(lt_bapiret) ).
    posted( EXPORTING bapiret  = lt_bapiret
                      is_error = lv_error
                      text     = |Delivery { delivery }: partner { partner } entered in role { function }.|
            IMPORTING messages = messages
                      error    = error ).

  ENDMETHOD.

  METHOD zcerp_if_sd_dlv_source~serials_add.

    DATA lt_sernr   TYPE ty_t_sernr.
    DATA lt_bapiret TYPE zabaputil_cl_util_util_context=>ty_t_bapiret.
    DATA lv_error   TYPE abap_bool.

    CLEAR: messages, error.

    LOOP AT serials INTO DATA(lv_serial).
      INSERT CONV #( zabaputil_cl_util_util_context=>conv_alpha_in( iv_value = lv_serial iv_length = 18 ) ) INTO TABLE lt_sernr.
    ENDLOOP.
    DATA(lv_vbeln) = zabaputil_cl_util_util_context=>conv_alpha_in( iv_value = delivery iv_length = 10 ).
    DATA(lv_posnr) = zabaputil_cl_util_util_context=>conv_alpha_in( iv_value = item iv_length = 6 ).

    IF create_missing = abap_true.
      " a serial number without a master record gets one first, each
      " committed on its own: a master record created stays when the
      " assignment fails
      zabaputil_cl_bus_factory=>sd_dlv( )->assign_serial_numbers( EXPORTING iv_vbeln    = lv_vbeln
                                                                            iv_posnr    = lv_posnr
                                                                            it_sernr    = lt_sernr
                                                                            iv_eqtyp    = c_eqtyp
                                                                            iv_date     = zabaputil_cl_util_util_context=>time_get_user_now( )-date
                                                                            iv_commit   = abap_true
                                                                  IMPORTING et_created  = DATA(lt_created)
                                                                            ev_is_error = lv_error
                                                                            et_bapiret  = lt_bapiret ).
      LOOP AT lt_created INTO DATA(lv_created).
        INSERT VALUE #( type = `Information`
                        text = |Master record for serial number { zabaputil_cl_util_util_context=>conv_alpha_out( lv_created ) } created.| ) INTO TABLE messages.
      ENDLOOP.
      " the successes are said above and by the text of the app below
      DELETE lt_bapiret WHERE type = `S`.
    ELSE.
      zabaputil_cl_bus_factory=>sd_dlv( )->add_serial_numbers( EXPORTING iv_vbeln    = lv_vbeln
                                                                         iv_posnr    = lv_posnr
                                                                         it_sernr    = lt_sernr
                                                                         iv_commit   = abap_true
                                                               IMPORTING ev_is_error = lv_error
                                                                         et_bapiret  = lt_bapiret ).
    ENDIF.

    posted( EXPORTING bapiret  = lt_bapiret
                      is_error = lv_error
                      text     = |Delivery { delivery }: { lines( serials ) } serial numbers assigned to item { item }.|
            IMPORTING messages = DATA(lt_message)
                      error    = error ).
    INSERT LINES OF lt_message INTO TABLE messages.

  ENDMETHOD.

  METHOD zcerp_if_sd_dlv_source~goods_issue_post.

    CLEAR: messages, error.

    zabaputil_cl_bus_factory=>sd_dlv( )->post_goods_issue( EXPORTING iv_vbeln    = CONV #( zabaputil_cl_util_util_context=>conv_alpha_in( iv_value = delivery iv_length = 10 ) )
                                                                     iv_commit   = abap_true
                                                           IMPORTING ev_is_error = DATA(lv_error)
                                                                     et_bapiret  = DATA(lt_bapiret) ).
    posted( EXPORTING bapiret  = lt_bapiret
                      is_error = lv_error
                      text     = |Delivery { delivery }: goods issue posted.|
            IMPORTING messages = messages
                      error    = error ).

  ENDMETHOD.

  METHOD zcerp_if_sd_dlv_source~goods_issue_reverse.

    CLEAR: messages, error.

    zabaputil_cl_bus_factory=>sd_dlv( )->reverse_goods_issue( EXPORTING iv_vbeln    = CONV #( zabaputil_cl_util_util_context=>conv_alpha_in( iv_value = delivery iv_length = 10 ) )
                                                                        iv_budat    = zabaputil_cl_util_util_context=>time_get_user_now( )-date
                                                                        iv_commit   = abap_true
                                                              IMPORTING ev_is_error = DATA(lv_error)
                                                                        et_bapiret  = DATA(lt_bapiret) ).
    posted( EXPORTING bapiret  = lt_bapiret
                      is_error = lv_error
                      text     = |Delivery { delivery }: goods issue reversed.|
            IMPORTING messages = messages
                      error    = error ).

  ENDMETHOD.

  METHOD zcerp_if_sd_dlv_source~weight_change.

    CLEAR: messages, error.

    zabaputil_cl_bus_factory=>sd_dlv( )->change_weight( EXPORTING iv_vbeln    = CONV #( zabaputil_cl_util_util_context=>conv_alpha_in( iv_value = delivery iv_length = 10 ) )
                                                                  iv_brgew    = gross_weight
                                                                  iv_ntgew    = net_weight
                                                                  iv_gewei    = weight_unit
                                                                  iv_commit   = abap_true
                                                        IMPORTING ev_is_error = DATA(lv_error)
                                                                  et_bapiret  = DATA(lt_bapiret) ).
    posted( EXPORTING bapiret  = lt_bapiret
                      is_error = lv_error
                      text     = |Delivery { delivery }: weight applied.|
            IMPORTING messages = messages
                      error    = error ).

  ENDMETHOD.

  METHOD posted.

    messages = CORRESPONDING #( zabaputil_cl_util_util_context=>ui5_get_msg_t( bapiret ) ).
    error    = is_error.
    IF is_error = abap_false AND NOT line_exists( messages[ type = `Success` ] ).
      INSERT VALUE #( type = `Success`
                      text = text ) INTO TABLE messages.
    ENDIF.

  ENDMETHOD.

ENDCLASS.
