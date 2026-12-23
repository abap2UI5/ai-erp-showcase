"! <p class="shorttext synchronized" lang="en">Shipments - the shipments of the system</p>
"!
"! Reads and posts the shipments through business-api:
"! <ul>
"! <li>the planning points and the shipment types with their texts, the
"! shipments of a planning point by the planned loading start
"! (zabaputil_if_bus_sd_ship=>read_list) and their deliveries
"! (read_items_list)</li>
"! <li>of every delivery the header (zabaputil_if_bus_sd_dlv=>read_list),
"! the quantity of its items (read_items_list), how much of it is picked
"! (the document flow to the picking requests, category Q), the goods
"! issue (WBSTK C), the ship-to party (zabaputil_if_bus_ca_partner=>
"! read_customers_list) and its handling units, packing object 01
"! (zabaputil_if_bus_sd_hu=>read_list)</li>
"! <li>the stages (read_stages_list) and the output messages of the
"! shipment (V7) and of its deliveries (V2) (zabaputil_if_bus_ca_output=>
"! read_list)</li>
"! <li>the forwarding agents: the vendors of the account group SPED
"! (zabaputil_if_bus_ca_partner=>read_vendors_list), the output devices
"! (read_printers_list) and the default printer of the user
"! (zabaputil_if_bus_ca_user=>read_defaults)</li>
"! </ul>
"! Every posting locks the shipment (lock), posts with commit and unlocks
"! it again - also when the posting fails.
"!
"! The open deliveries of a planning point are those of the shipping point
"! of the same key: the planning point and the shipping point of a
"! warehouse mostly share it - there is no setting for it yet.
CLASS zcerp_cl_sd_shp_source_live DEFINITION
  PUBLIC
  FINAL
  CREATE PUBLIC.

  PUBLIC SECTION.
    INTERFACES zcerp_if_sd_shp_source.

    "! A list stops at that many rows
    CONSTANTS c_max_rows TYPE i VALUE 500.

    "! The account group of the forwarding agents
    CONSTANTS c_carrier_group TYPE string VALUE `SPED`.

    "! The key of an output message (ty_s_output-key) - and back
    CLASS-METHODS output_key
      IMPORTING
        nast          TYPE zabaputil_if_bus_ca_output=>ty_s_nast
      RETURNING
        VALUE(result) TYPE string.

    CLASS-METHODS nast_of_key
      IMPORTING
        key           TYPE string
      RETURNING
        VALUE(result) TYPE zabaputil_if_bus_ca_output=>ty_s_nast.

  PROTECTED SECTION.
  PRIVATE SECTION.

    " the fields of BAPISHIPMENTHEADER that header_change changes
    TYPES:
      BEGIN OF ty_s_header,
        container_id  TYPE string,
        external_id_1 TYPE string,
        external_id_2 TYPE string,
        description   TYPE string,
        text_1        TYPE string,
        text_2        TYPE string,
        text_3        TYPE string,
        text_4        TYPE string,
      END OF ty_s_header.

    "! A range of single values
    CLASS-METHODS range_of
      IMPORTING
        values        TYPE string_table
      RETURNING
        VALUE(result) TYPE zabaputil_cl_util_util_context=>ty_t_range.

    "! A shipment number as the system keeps it
    CLASS-METHODS tknum_of
      IMPORTING
        shipment      TYPE string
      RETURNING
        VALUE(result) TYPE string.

    CLASS-METHODS shipment_of
      IMPORTING
        vttk          TYPE zabaputil_if_bus_sd_ship=>ty_s_vttk
      RETURNING
        VALUE(result) TYPE zcerp_if_sd_shp_source=>ty_s_shipment.

    "! The deliveries with their progress
    "! @parameter deliveries | the numbers as the system keeps them
    "! @parameter items      | the shipment each one is in
    CLASS-METHODS deliveries_of
      IMPORTING
        deliveries    TYPE string_table
        items         TYPE zabaputil_if_bus_sd_ship=>ty_t_vttp OPTIONAL
      RETURNING
        VALUE(result) TYPE zcerp_if_sd_shp_source=>ty_t_delivery.

    "! The names of the forwarding agents of shipments
    CLASS-METHODS carrier_names
      CHANGING
        shipments TYPE zcerp_if_sd_shp_source=>ty_t_shipment.

    "! Locks a shipment
    CLASS-METHODS lock
      IMPORTING
        tknum    TYPE string
      EXPORTING
        messages TYPE string_table
        error    TYPE abap_bool.

    CLASS-METHODS unlock
      IMPORTING
        tknum TYPE string.

    "! The texts of messages - or a text of its own when there are none
    CLASS-METHODS texts_of
      IMPORTING
        bapiret       TYPE bapirettab
        fallback      TYPE string
      RETURNING
        VALUE(result) TYPE string_table.

ENDCLASS.


CLASS zcerp_cl_sd_shp_source_live IMPLEMENTATION.

  METHOD zcerp_if_sd_shp_source~planning_points_read.

    CLEAR: points, messages.

    zabaputil_cl_bus_factory=>sd_ship( )->read_planning_points_list( EXPORTING iv_max_rows = c_max_rows
                                                                     IMPORTING et_ttdst    = DATA(lt_ttdst)
                                                                               ev_is_error = DATA(lv_error)
                                                                               et_bapiret  = DATA(lt_bapiret) ).
    IF lv_error = abap_true.
      messages = zabaputil_cl_util_util_context=>msg_get_texts( lt_bapiret ).
      RETURN.
    ENDIF.

    " in the language of the user if there, else the first text
    SORT lt_ttdst BY tplst spras.
    LOOP AT lt_ttdst INTO DATA(ls_ttdst).
      READ TABLE points ASSIGNING FIELD-SYMBOL(<ls_point>) WITH KEY key = ls_ttdst-tplst.
      IF sy-subrc <> 0.
        INSERT VALUE #( key  = ls_ttdst-tplst
                        text = ls_ttdst-bezei ) INTO TABLE points.
      ELSEIF ls_ttdst-spras = sy-langu.
        <ls_point>-text = ls_ttdst-bezei.
      ENDIF.
    ENDLOOP.

  ENDMETHOD.

  METHOD zcerp_if_sd_shp_source~shipments_read.

    DATA lt_tplst TYPE zabaputil_cl_util_util_context=>ty_t_range.
    DATA lt_dplbg TYPE zabaputil_cl_util_util_context=>ty_t_range.
    DATA lt_older TYPE zabaputil_cl_util_util_context=>ty_t_range.
    DATA lt_tknum TYPE string_table.
    DATA lt_vbeln TYPE string_table.
    DATA lt_shtyp TYPE string_table.

    CLEAR: shipments, deliveries, messages.

    IF planning_point IS INITIAL.
      INSERT `Choose a transportation planning point.` INTO TABLE messages.
      RETURN.
    ENDIF.
    lt_tplst = range_of( VALUE #( ( planning_point ) ) ).
    lt_dplbg = VALUE #( ( sign = `I` option = `BT` low = CONV string( date_from ) high = CONV string( date_to ) ) ).
    lt_older = VALUE #( ( sign = `I` option = `LT` low = CONV string( date_from ) ) ).

    DATA(lo_ship) = zabaputil_cl_bus_factory=>sd_ship( ).
    lo_ship->read_list( EXPORTING it_tplst    = lt_tplst
                                  it_dplbg    = lt_dplbg
                                  iv_max_rows = c_max_rows
                        IMPORTING et_vttk     = DATA(lt_vttk)
                                  ev_is_error = DATA(lv_error)
                                  et_bapiret  = DATA(lt_bapiret) ).
    IF lv_error = abap_true.
      messages = zabaputil_cl_util_util_context=>msg_get_texts( lt_bapiret ).
      RETURN.
    ENDIF.
    IF lines( lt_vttk ) >= c_max_rows.
      INSERT |The list shows the first { c_max_rows } shipments - narrow the search.| INTO TABLE messages.
    ENDIF.
    " the older ones whose loading is not completed yet
    lo_ship->read_list( EXPORTING it_tplst    = lt_tplst
                                  it_dplbg    = lt_older
                                  iv_max_rows = c_max_rows
                        IMPORTING et_vttk     = DATA(lt_older_vttk) ).
    LOOP AT lt_older_vttk INTO DATA(ls_vttk) WHERE stabf = abap_false.
      INSERT ls_vttk INTO TABLE lt_vttk.
    ENDLOOP.

    LOOP AT lt_vttk INTO ls_vttk.
      INSERT shipment_of( ls_vttk ) INTO TABLE shipments.
      INSERT CONV string( ls_vttk-tknum ) INTO TABLE lt_tknum.
      IF NOT line_exists( lt_shtyp[ table_line = ls_vttk-shtyp ] ).
        INSERT CONV string( ls_vttk-shtyp ) INTO TABLE lt_shtyp.
      ENDIF.
    ENDLOOP.
    IF shipments IS INITIAL.
      RETURN.
    ENDIF.

    " the texts of the shipment types
    lo_ship->read_shipment_types_list( EXPORTING it_shtyp = range_of( lt_shtyp )
                                       IMPORTING et_tvtkt = DATA(lt_tvtkt) ).
    SORT lt_tvtkt BY shtyp spras.
    LOOP AT shipments ASSIGNING FIELD-SYMBOL(<ls_shipment>).
      LOOP AT lt_tvtkt INTO DATA(ls_tvtkt) WHERE shtyp = <ls_shipment>-shipment_type.
        IF <ls_shipment>-shipment_type_text IS INITIAL OR ls_tvtkt-spras = sy-langu.
          <ls_shipment>-shipment_type_text = ls_tvtkt-bezei.
        ENDIF.
      ENDLOOP.
    ENDLOOP.
    carrier_names( CHANGING shipments = shipments ).

    " the deliveries
    lo_ship->read_items_list( EXPORTING it_tknum = range_of( lt_tknum )
                              IMPORTING et_vttp  = DATA(lt_vttp) ).
    LOOP AT lt_vttp INTO DATA(ls_vttp).
      INSERT CONV string( ls_vttp-vbeln ) INTO TABLE lt_vbeln.
    ENDLOOP.
    deliveries = deliveries_of( deliveries = lt_vbeln
                                items      = lt_vttp ).

    SORT shipments BY planned_start_date planned_start_time shipment.

  ENDMETHOD.

  METHOD zcerp_if_sd_shp_source~detail_read.

    DATA lt_objky TYPE string_table.

    CLEAR: stages, outputs, messages.

    DATA(lv_tknum) = tknum_of( shipment ).
    DATA(lo_ship) = zabaputil_cl_bus_factory=>sd_ship( ).
    lo_ship->read_stages_list( EXPORTING it_tknum    = range_of( VALUE #( ( lv_tknum ) ) )
                               IMPORTING et_vtts     = DATA(lt_vtts)
                                         ev_is_error = DATA(lv_error)
                                         et_bapiret  = DATA(lt_bapiret) ).
    IF lv_error = abap_true.
      messages = zabaputil_cl_util_util_context=>msg_get_texts( lt_bapiret ).
      RETURN.
    ENDIF.
    SORT lt_vtts BY tsrfo tsnum.
    LOOP AT lt_vtts INTO DATA(ls_vtts).
      INSERT VALUE #( stage        = zabaputil_cl_util_util_context=>conv_alpha_out( ls_vtts-tsnum )
                      departure    = COND #( WHEN ls_vtts-vstel IS NOT INITIAL THEN |Shipping point { ls_vtts-vstel }|
                                             WHEN ls_vtts-werka IS NOT INITIAL THEN |Plant { ls_vtts-werka }|
                                             ELSE zabaputil_cl_util_util_context=>conv_alpha_out( ls_vtts-knota ) )
                      destination  = COND #( WHEN ls_vtts-kunnz IS NOT INITIAL
                                             THEN |Customer { zabaputil_cl_util_util_context=>conv_alpha_out( ls_vtts-kunnz ) }|
                                             WHEN ls_vtts-werkz IS NOT INITIAL THEN |Plant { ls_vtts-werkz }|
                                             ELSE zabaputil_cl_util_util_context=>conv_alpha_out( ls_vtts-knotz ) )
                      carrier      = zabaputil_cl_util_util_context=>conv_alpha_out( ls_vtts-tdlnr )
                      planned_date = ls_vtts-dptbg
                      planned_time = ls_vtts-uptbg ) INTO TABLE stages.
    ENDLOOP.

    " the papers: the shipment's and its deliveries'
    DATA(lo_output) = zabaputil_cl_bus_factory=>ca_output( ).
    lo_output->read_list( EXPORTING it_kappl = range_of( VALUE #( ( `V7` ) ) )
                                    it_objky = range_of( VALUE #( ( lv_tknum ) ) )
                          IMPORTING et_nast  = DATA(lt_nast) ).
    lo_ship->read_items_list( EXPORTING it_tknum = range_of( VALUE #( ( lv_tknum ) ) )
                              IMPORTING et_vttp  = DATA(lt_vttp) ).
    LOOP AT lt_vttp INTO DATA(ls_vttp).
      INSERT CONV string( ls_vttp-vbeln ) INTO TABLE lt_objky.
    ENDLOOP.
    IF lt_objky IS NOT INITIAL.
      lo_output->read_list( EXPORTING it_kappl = range_of( VALUE #( ( `V2` ) ) )
                                      it_objky = range_of( lt_objky )
                            IMPORTING et_nast  = DATA(lt_nast_dlv) ).
      INSERT LINES OF lt_nast_dlv INTO TABLE lt_nast.
    ENDIF.

    LOOP AT lt_nast INTO DATA(ls_nast).
      INSERT VALUE #( key          = output_key( ls_nast )
                      application  = ls_nast-kappl
                      object       = zabaputil_cl_util_util_context=>conv_alpha_out( ls_nast-objky )
                      output_type  = ls_nast-kschl
                      status       = ls_nast-vstat
                      printer      = ls_nast-ldest
                      created_on   = ls_nast-erdat
                      created_at   = ls_nast-eruhr
                      processed_on = ls_nast-datvr ) INTO TABLE outputs.
    ENDLOOP.
    SORT outputs BY application DESCENDING object created_on DESCENDING created_at DESCENDING.

  ENDMETHOD.

  METHOD zcerp_if_sd_shp_source~status_change.

    DATA lt_bapiret TYPE bapirettab.

    CLEAR: messages, error.

    DATA(lv_tknum) = tknum_of( shipment ).
    lock( EXPORTING tknum    = lv_tknum
          IMPORTING messages = messages
                    error    = error ).
    IF error = abap_true.
      RETURN.
    ENDIF.

    DATA(lo_ship) = zabaputil_cl_bus_factory=>sd_ship( ).
    IF reset = abap_true.
      lo_ship->reset_status( EXPORTING iv_tknum    = lv_tknum
                                       iv_status   = status
                                       iv_commit   = abap_true
                             IMPORTING ev_is_error = error
                                       et_bapiret  = lt_bapiret ).
    ELSE.
      lo_ship->set_status( EXPORTING iv_tknum    = lv_tknum
                                     iv_status   = status
                                     iv_commit   = abap_true
                           IMPORTING ev_is_error = error
                                     et_bapiret  = lt_bapiret ).
    ENDIF.
    unlock( lv_tknum ).

    IF error = abap_true.
      messages = texts_of( bapiret  = lt_bapiret
                           fallback = |The status of shipment { shipment } was not changed.| ).
    ENDIF.

  ENDMETHOD.

  METHOD zcerp_if_sd_shp_source~open_deliveries_read.

    DATA lt_vbeln TYPE string_table.

    CLEAR: deliveries, messages.

    zabaputil_cl_bus_factory=>sd_dlv( )->read_list( EXPORTING it_vstel    = range_of( VALUE #( ( planning_point ) ) )
                                                              iv_max_rows = c_max_rows
                                                    IMPORTING et_likp     = DATA(lt_likp)
                                                              ev_is_error = DATA(lv_error)
                                                              et_bapiret  = DATA(lt_bapiret) ).
    IF lv_error = abap_true.
      messages = zabaputil_cl_util_util_context=>msg_get_texts( lt_bapiret ).
      RETURN.
    ENDIF.
    LOOP AT lt_likp INTO DATA(ls_likp) WHERE wbstk <> 'C'.
      INSERT CONV string( ls_likp-vbeln ) INTO TABLE lt_vbeln.
    ENDLOOP.
    IF lt_vbeln IS INITIAL.
      RETURN.
    ENDIF.

    " without those in a shipment already
    zabaputil_cl_bus_factory=>sd_ship( )->read_items_list( EXPORTING it_vbeln = range_of( lt_vbeln )
                                                           IMPORTING et_vttp  = DATA(lt_vttp) ).
    LOOP AT lt_vttp INTO DATA(ls_vttp).
      DELETE lt_vbeln WHERE table_line = ls_vttp-vbeln.
    ENDLOOP.

    deliveries = deliveries_of( lt_vbeln ).
    SORT deliveries BY issue_date delivery.

  ENDMETHOD.

  METHOD zcerp_if_sd_shp_source~deliveries_change.

    DATA lt_vbeln   TYPE string_table.
    DATA lt_bapiret TYPE bapirettab.

    CLEAR: messages, error.

    IF deliveries IS INITIAL.
      error = abap_true.
      INSERT `Choose deliveries.` INTO TABLE messages.
      RETURN.
    ENDIF.
    LOOP AT deliveries INTO DATA(lv_delivery).
      INSERT zabaputil_cl_util_util_context=>conv_alpha_in( lv_delivery ) INTO TABLE lt_vbeln.
    ENDLOOP.

    DATA(lv_tknum) = tknum_of( shipment ).
    lock( EXPORTING tknum    = lv_tknum
          IMPORTING messages = messages
                    error    = error ).
    IF error = abap_true.
      RETURN.
    ENDIF.

    DATA(lo_ship) = zabaputil_cl_bus_factory=>sd_ship( ).
    IF remove = abap_true.
      lo_ship->remove_deliveries( EXPORTING iv_tknum    = lv_tknum
                                            it_vbeln    = lt_vbeln
                                            iv_commit   = abap_true
                                  IMPORTING ev_is_error = error
                                            et_bapiret  = lt_bapiret ).
    ELSE.
      lo_ship->add_deliveries( EXPORTING iv_tknum    = lv_tknum
                                         it_vbeln    = lt_vbeln
                                         iv_commit   = abap_true
                               IMPORTING ev_is_error = error
                                         et_bapiret  = lt_bapiret ).
    ENDIF.
    unlock( lv_tknum ).

    IF error = abap_true.
      messages = texts_of( bapiret  = lt_bapiret
                           fallback = |The deliveries of shipment { shipment } were not changed.| ).
    ENDIF.

  ENDMETHOD.

  METHOD zcerp_if_sd_shp_source~carriers_read.

    CLEAR: carriers, messages.

    zabaputil_cl_bus_factory=>ca_partner( )->read_vendors_list(
      EXPORTING it_ktokk    = range_of( VALUE #( ( c_carrier_group ) ) )
                iv_max_rows = c_max_rows
      IMPORTING et_lfa1     = DATA(lt_lfa1)
                ev_is_error = DATA(lv_error)
                et_bapiret  = DATA(lt_bapiret) ).
    IF lv_error = abap_true.
      messages = zabaputil_cl_util_util_context=>msg_get_texts( lt_bapiret ).
      RETURN.
    ENDIF.
    LOOP AT lt_lfa1 INTO DATA(ls_lfa1).
      INSERT VALUE #( key  = zabaputil_cl_util_util_context=>conv_alpha_out( ls_lfa1-lifnr )
                      text = ls_lfa1-name1 ) INTO TABLE carriers.
    ENDLOOP.
    SORT carriers BY text.

  ENDMETHOD.

  METHOD zcerp_if_sd_shp_source~carrier_change.

    DATA lt_bapiret TYPE bapirettab.

    CLEAR: messages, error.

    IF carrier IS INITIAL.
      error = abap_true.
      INSERT `Choose a carrier.` INTO TABLE messages.
      RETURN.
    ENDIF.

    DATA(lv_tknum) = tknum_of( shipment ).
    lock( EXPORTING tknum    = lv_tknum
          IMPORTING messages = messages
                    error    = error ).
    IF error = abap_true.
      RETURN.
    ENDIF.
    zabaputil_cl_bus_factory=>sd_ship( )->change_carrier(
      EXPORTING iv_tknum    = lv_tknum
                iv_tdlnr    = zabaputil_cl_util_util_context=>conv_alpha_in( carrier )
                iv_commit   = abap_true
      IMPORTING ev_is_error = error
                et_bapiret  = lt_bapiret ).
    unlock( lv_tknum ).

    IF error = abap_true.
      messages = texts_of( bapiret  = lt_bapiret
                           fallback = |The carrier of shipment { shipment } was not changed.| ).
    ENDIF.

  ENDMETHOD.

  METHOD zcerp_if_sd_shp_source~header_change.

    DATA lt_bapiret TYPE bapirettab.

    CLEAR: messages, error.

    DATA(ls_header) = VALUE ty_s_header( container_id  = header-plate
                                         external_id_1 = header-external_id
                                         external_id_2 = header-external_id2
                                         description   = header-description
                                         text_1        = header-text1
                                         text_2        = header-text2
                                         text_3        = header-text3
                                         text_4        = header-text4 ).
    IF ls_header IS INITIAL.
      error = abap_true.
      INSERT `There is nothing to change.` INTO TABLE messages.
      RETURN.
    ENDIF.

    DATA(lv_tknum) = tknum_of( shipment ).
    lock( EXPORTING tknum    = lv_tknum
          IMPORTING messages = messages
                    error    = error ).
    IF error = abap_true.
      RETURN.
    ENDIF.
    zabaputil_cl_bus_factory=>sd_ship( )->change_header( EXPORTING iv_tknum    = lv_tknum
                                                                   is_header   = ls_header
                                                                   iv_commit   = abap_true
                                                         IMPORTING ev_is_error = error
                                                                   et_bapiret  = lt_bapiret ).
    unlock( lv_tknum ).

    IF error = abap_true.
      messages = texts_of( bapiret  = lt_bapiret
                           fallback = |The header of shipment { shipment } was not changed.| ).
    ENDIF.

  ENDMETHOD.

  METHOD zcerp_if_sd_shp_source~printers_read.

    CLEAR: printers, default_printer, messages.

    zabaputil_cl_bus_factory=>ca_output( )->read_printers_list( EXPORTING iv_max_rows = c_max_rows
                                                                IMPORTING et_tsp03    = DATA(lt_tsp03)
                                                                          ev_is_error = DATA(lv_error)
                                                                          et_bapiret  = DATA(lt_bapiret) ).
    IF lv_error = abap_true.
      messages = zabaputil_cl_util_util_context=>msg_get_texts( lt_bapiret ).
      RETURN.
    ENDIF.
    " the frontend printer prints at nobody's desk from a background posting
    LOOP AT lt_tsp03 INTO DATA(ls_tsp03) WHERE padest <> 'LOCL' AND padisabled = abap_false.
      INSERT VALUE #( key  = ls_tsp03-padest
                      text = condense( |{ ls_tsp03-pastandort } { ls_tsp03-pamsg }| ) ) INTO TABLE printers.
    ENDLOOP.
    SORT printers BY key.

    zabaputil_cl_bus_factory=>ca_user( )->read_defaults( IMPORTING es_defaults = DATA(ls_defaults) ).
    IF line_exists( printers[ key = ls_defaults-spld ] ).
      default_printer = ls_defaults-spld.
    ENDIF.

  ENDMETHOD.

  METHOD zcerp_if_sd_shp_source~outputs_repeat.

    CLEAR: messages, error.

    IF keys IS INITIAL.
      error = abap_true.
      INSERT `Choose papers.` INTO TABLE messages.
      RETURN.
    ENDIF.

    DATA(lo_output) = zabaputil_cl_bus_factory=>ca_output( ).
    LOOP AT keys INTO DATA(lv_key).
      DATA(ls_nast) = nast_of_key( lv_key ).
      lo_output->repeat_message( EXPORTING is_nast     = ls_nast
                                           iv_ldest    = printer
                                           iv_commit   = abap_true
                                 IMPORTING es_nast     = DATA(ls_new)
                                           ev_rcode    = DATA(lv_rcode)
                                           ev_is_error = DATA(lv_error)
                                           et_bapiret  = DATA(lt_bapiret) ).
      DATA(lv_object) = zabaputil_cl_util_util_context=>conv_alpha_out( ls_nast-objky ).
      IF lv_error = abap_true OR lv_rcode <> 0 OR ls_new-vstat = '2'.
        error = abap_true.
        INSERT LINES OF texts_of( bapiret  = lt_bapiret
                                  fallback = |{ ls_nast-kschl } for { lv_object } was not printed.| )
               INTO TABLE messages.
      ENDIF.
    ENDLOOP.

  ENDMETHOD.

  METHOD output_key.

    result = |{ nast-kappl };{ nast-objky };{ nast-kschl };{ nast-spras };{ nast-parvw };{ nast-parnr };| &&
             |{ nast-erdat };{ nast-eruhr }|.

  ENDMETHOD.

  METHOD nast_of_key.

    SPLIT key AT `;` INTO DATA(lv_kappl) DATA(lv_objky) DATA(lv_kschl) DATA(lv_spras)
                          DATA(lv_parvw) DATA(lv_parnr) DATA(lv_erdat) DATA(lv_eruhr).
    result-kappl = lv_kappl.
    result-objky = lv_objky.
    result-kschl = lv_kschl.
    result-spras = lv_spras.
    result-parvw = lv_parvw.
    result-parnr = lv_parnr.
    result-erdat = lv_erdat.
    result-eruhr = lv_eruhr.

  ENDMETHOD.

  METHOD range_of.

    LOOP AT values INTO DATA(lv_value).
      INSERT VALUE #( sign   = `I`
                      option = `EQ`
                      low    = lv_value ) INTO TABLE result.
    ENDLOOP.

  ENDMETHOD.

  METHOD tknum_of.

    result = zabaputil_cl_util_util_context=>conv_alpha_in( shipment ).

  ENDMETHOD.

  METHOD shipment_of.

    DATA(lt_flag) = VALUE zcerp_cl_sd_shp_progress=>ty_t_flag( ( vttk-stdis ) ( vttk-streg ) ( vttk-stlbg )
                                                               ( vttk-stlad ) ( vttk-stabf ) ( vttk-sttbg )
                                                               ( vttk-stten ) ).
    result = VALUE #( shipment           = zabaputil_cl_util_util_context=>conv_alpha_out( vttk-tknum )
                      shipment_type      = vttk-shtyp
                      planning_point     = vttk-tplst
                      carrier            = zabaputil_cl_util_util_context=>conv_alpha_out( vttk-tdlnr )
                      plate              = condense( vttk-signi )
                      external_id        = condense( vttk-exti1 )
                      external_id2       = condense( vttk-exti2 )
                      description        = condense( vttk-tpbez )
                      text1              = condense( vttk-text1 )
                      text2              = condense( vttk-text2 )
                      text3              = condense( vttk-text3 )
                      text4              = condense( vttk-text4 )
                      stage              = zcerp_cl_sd_shp_progress=>stage_of( lt_flag )
                      planned_start_date = vttk-dplbg
                      planned_start_time = vttk-uplbg
                      actual_start_date  = vttk-dalbg
                      actual_start_time  = vttk-ualbg
                      planned_end_date   = vttk-dplen
                      planned_end_time   = vttk-uplen ).

  ENDMETHOD.

  METHOD carrier_names.

    DATA lt_lifnr TYPE string_table.

    LOOP AT shipments INTO DATA(ls_shipment) WHERE carrier IS NOT INITIAL.
      DATA(lv_lifnr) = zabaputil_cl_util_util_context=>conv_alpha_in( ls_shipment-carrier ).
      IF NOT line_exists( lt_lifnr[ table_line = lv_lifnr ] ).
        INSERT lv_lifnr INTO TABLE lt_lifnr.
      ENDIF.
    ENDLOOP.
    IF lt_lifnr IS INITIAL.
      RETURN.
    ENDIF.

    zabaputil_cl_bus_factory=>ca_partner( )->read_vendors_list( EXPORTING it_lifnr = range_of( lt_lifnr )
                                                                IMPORTING et_lfa1  = DATA(lt_lfa1) ).
    LOOP AT shipments ASSIGNING FIELD-SYMBOL(<ls_shipment>) WHERE carrier IS NOT INITIAL.
      lv_lifnr = zabaputil_cl_util_util_context=>conv_alpha_in( <ls_shipment>-carrier ).
      LOOP AT lt_lfa1 INTO DATA(ls_lfa1) WHERE lifnr = lv_lifnr.
        <ls_shipment>-carrier_name = ls_lfa1-name1.
        EXIT.
      ENDLOOP.
    ENDLOOP.

  ENDMETHOD.

  METHOD deliveries_of.

    DATA lt_kunnr TYPE string_table.

    IF deliveries IS INITIAL.
      RETURN.
    ENDIF.
    DATA(lt_vbeln) = range_of( deliveries ).

    DATA(lo_dlv) = zabaputil_cl_bus_factory=>sd_dlv( ).
    lo_dlv->read_list( EXPORTING it_vbeln = lt_vbeln
                       IMPORTING et_likp  = DATA(lt_likp) ).
    lo_dlv->read_items_list( EXPORTING it_vbeln = lt_vbeln
                             IMPORTING et_lips  = DATA(lt_lips) ).
    " picked: the quantity of the picking requests
    lo_dlv->read_flow_list( EXPORTING it_vbelv   = lt_vbeln
                                      it_vbtyp_n = range_of( VALUE #( ( `Q` ) ) )
                            IMPORTING et_vbfa    = DATA(lt_vbfa) ).
    zabaputil_cl_bus_factory=>sd_hu( )->read_list( EXPORTING it_vpobj    = range_of( VALUE #( ( `01` ) ) )
                                                             it_vpobjkey = lt_vbeln
                                                   IMPORTING et_vekp     = DATA(lt_vekp) ).

    LOOP AT lt_likp INTO DATA(ls_likp).
      IF NOT line_exists( lt_kunnr[ table_line = ls_likp-kunnr ] ).
        INSERT CONV string( ls_likp-kunnr ) INTO TABLE lt_kunnr.
      ENDIF.
    ENDLOOP.
    IF lt_kunnr IS NOT INITIAL.
      zabaputil_cl_bus_factory=>ca_partner( )->read_customers_list( EXPORTING it_kunnr = range_of( lt_kunnr )
                                                                    IMPORTING et_kna1  = DATA(lt_kna1) ).
    ENDIF.

    LOOP AT lt_likp INTO ls_likp.
      DATA(ls_delivery) = VALUE zcerp_if_sd_shp_source=>ty_s_delivery(
                                    delivery     = zabaputil_cl_util_util_context=>conv_alpha_out( ls_likp-vbeln )
                                    ship_to      = zabaputil_cl_util_util_context=>conv_alpha_out( ls_likp-kunnr )
                                    issue_date   = ls_likp-wadat
                                    gross_weight = ls_likp-btgew
                                    weight_unit  = ls_likp-gewei
                                    goods_issue  = xsdbool( ls_likp-wbstk = 'C' ) ).
      LOOP AT items INTO DATA(ls_vttp) WHERE vbeln = ls_likp-vbeln.
        ls_delivery-shipment = zabaputil_cl_util_util_context=>conv_alpha_out( ls_vttp-tknum ).
        EXIT.
      ENDLOOP.
      LOOP AT lt_kna1 INTO DATA(ls_kna1) WHERE kunnr = ls_likp-kunnr.
        ls_delivery-ship_to_name = ls_kna1-name1.
        EXIT.
      ENDLOOP.
      LOOP AT lt_lips INTO DATA(ls_lips) WHERE vbeln = ls_likp-vbeln.
        ls_delivery-quantity = ls_delivery-quantity + ls_lips-lgmng.
        IF ls_delivery-sales_order IS INITIAL AND ls_lips-vgbel IS NOT INITIAL.
          ls_delivery-sales_order = zabaputil_cl_util_util_context=>conv_alpha_out( ls_lips-vgbel ).
        ENDIF.
      ENDLOOP.
      LOOP AT lt_vbfa INTO DATA(ls_vbfa) WHERE vbelv = ls_likp-vbeln.
        ls_delivery-picked = ls_delivery-picked + ls_vbfa-rfmng.
      ENDLOOP.
      LOOP AT lt_vekp TRANSPORTING NO FIELDS WHERE vpobjkey = ls_likp-vbeln.
        ls_delivery-hus = ls_delivery-hus + 1.
      ENDLOOP.
      INSERT ls_delivery INTO TABLE result.
    ENDLOOP.

  ENDMETHOD.

  METHOD lock.

    CLEAR: messages, error.

    zabaputil_cl_bus_factory=>sd_ship( )->lock( EXPORTING iv_tknum    = tknum
                                                IMPORTING ev_is_error = error
                                                          et_bapiret  = DATA(lt_bapiret) ).
    IF error = abap_true.
      messages = texts_of( bapiret  = lt_bapiret
                           fallback = |Shipment { zabaputil_cl_util_util_context=>conv_alpha_out( tknum ) } is locked.| ).
    ENDIF.

  ENDMETHOD.

  METHOD unlock.

    zabaputil_cl_bus_factory=>sd_ship( )->unlock( tknum ).

  ENDMETHOD.

  METHOD texts_of.

    result = zabaputil_cl_util_util_context=>msg_get_texts( bapiret ).
    IF result IS INITIAL.
      INSERT fallback INTO TABLE result.
    ENDIF.

  ENDMETHOD.

ENDCLASS.
