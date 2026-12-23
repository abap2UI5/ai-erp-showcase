"! Mock of zabaputil_if_bus_sd_ship
CLASS zabaputil_cl_bus_sd_ship_m DEFINITION
  PUBLIC
  FINAL
  CREATE PUBLIC.

  PUBLIC SECTION.

    INTERFACES zabaputil_if_bus_sd_ship.

  PROTECTED SECTION.
  PRIVATE SECTION.

    TYPES:
      "! A status of a shipment: the field of BAPISHIPMENTHEADER and the fields of VTTK it sets
      BEGIN OF ty_s_status,
        name TYPE string,
        flag TYPE string,
        date TYPE string,
        time TYPE string,
      END OF ty_s_status.
    TYPES ty_t_status TYPE STANDARD TABLE OF ty_s_status WITH EMPTY KEY.

    "! The statuses of a shipment in their order
    METHODS statuses
      RETURNING
        VALUE(result) TYPE ty_t_status.

    "! A shipment, found with or without its leading zeros
    "! @parameter result | initial: no such shipment - the message is in ct_bapiret
    METHODS ship_find
      IMPORTING
        is_sd         TYPE zabaputil_cl_bus_mock=>ty_s_sd
        iv_tknum      TYPE clike
      CHANGING
        ct_bapiret    TYPE bapirettab
      RETURNING
        VALUE(result) TYPE zabaputil_if_bus_sd_ship=>ty_s_vttk.

    "! A shipment that can still take or give deliveries: not completed
    "! @parameter result | initial: no such shipment or completed - the message is in ct_bapiret
    METHODS ship_open
      IMPORTING
        is_sd         TYPE zabaputil_cl_bus_mock=>ty_s_sd
        iv_tknum      TYPE clike
      CHANGING
        ct_bapiret    TYPE bapirettab
      RETURNING
        VALUE(result) TYPE zabaputil_if_bus_sd_ship=>ty_s_vttk.

    "! The deliveries of a generic table: rows with a field VBELN, or the numbers themselves
    METHODS deliveries
      IMPORTING
        it_vbeln      TYPE STANDARD TABLE
      RETURNING
        VALUE(result) TYPE string_table.

    "! The overall status (STTRG): the number of the last status that is set, 0 for none
    METHODS overall_status
      IMPORTING
        is_vttk       TYPE zabaputil_if_bus_sd_ship=>ty_s_vttk
      RETURNING
        VALUE(result) TYPE string.

    "! Puts the deliveries into a shipment: an item, the delivery in its first stage and the
    "! flow 8 per delivery item. A delivery that does not exist, that has its goods issue
    "! posted or that is in a shipment already is an error message; nothing is changed then.
    METHODS deliveries_add
      IMPORTING
        iv_tknum   TYPE clike
        it_vbeln   TYPE string_table
      CHANGING
        cs_sd      TYPE zabaputil_cl_bus_mock=>ty_s_sd
        ct_bapiret TYPE bapirettab.

    "! The value of a field of a structure as text - initial when it has no such field
    METHODS field_get
      IMPORTING
        is_data       TYPE any
        iv_name       TYPE clike
      RETURNING
        VALUE(result) TYPE string.

ENDCLASS.


CLASS zabaputil_cl_bus_sd_ship_m IMPLEMENTATION.

  METHOD statuses.

    result = VALUE #(
      ( name = zabaputil_if_bus_sd_ship=>cs_status-planned        flag = `STDIS` date = `DTDIS` time = `UZDIS` )
      ( name = zabaputil_if_bus_sd_ship=>cs_status-checked_in     flag = `STREG` date = `DAREG` time = `UAREG` )
      ( name = zabaputil_if_bus_sd_ship=>cs_status-loading_start  flag = `STLBG` date = `DALBG` time = `UALBG` )
      ( name = zabaputil_if_bus_sd_ship=>cs_status-loading_end    flag = `STLAD` date = `DALEN` time = `UALEN` )
      ( name = zabaputil_if_bus_sd_ship=>cs_status-completed      flag = `STABF` date = `DTABF` time = `UZABF` )
      ( name = zabaputil_if_bus_sd_ship=>cs_status-shipment_start flag = `STTBG` date = `DATBG` time = `UATBG` )
      ( name = zabaputil_if_bus_sd_ship=>cs_status-shipment_end   flag = `STTEN` date = `DATEN` time = `UATEN` ) ).

  ENDMETHOD.

  METHOD ship_find.

    DATA(lv_tknum) = zabaputil_cl_bus_mock=>plain( iv_tknum ).
    LOOP AT is_sd-t_vttk INTO DATA(ls_vttk).
      IF zabaputil_cl_bus_mock=>plain( ls_vttk-tknum ) = lv_tknum.
        result = ls_vttk.
        RETURN.
      ENDIF.
    ENDLOOP.
    zabaputil_cl_util_util_context=>bapi_msg_add_text( EXPORTING iv_text    = |Shipment { lv_tknum } does not exist|
                                                       CHANGING  ct_bapiret = ct_bapiret ).

  ENDMETHOD.

  METHOD ship_open.

    result = ship_find( EXPORTING is_sd      = is_sd
                                  iv_tknum   = iv_tknum
                        CHANGING  ct_bapiret = ct_bapiret ).
    IF result IS NOT INITIAL AND result-stabf = abap_true.
      zabaputil_cl_util_util_context=>bapi_msg_add_text(
        EXPORTING iv_text    = |Shipment { zabaputil_cl_bus_mock=>plain( iv_tknum ) } is completed - take the completion back first|
        CHANGING  ct_bapiret = ct_bapiret ).
      CLEAR result.
    ENDIF.

  ENDMETHOD.

  METHOD deliveries.

    FIELD-SYMBOLS <ls_row>   TYPE any.
    FIELD-SYMBOLS <lv_vbeln> TYPE any.

    LOOP AT it_vbeln ASSIGNING <ls_row>.
      IF cl_abap_typedescr=>describe_by_data( <ls_row> )->kind = cl_abap_typedescr=>kind_struct.
        ASSIGN COMPONENT 'VBELN' OF STRUCTURE <ls_row> TO <lv_vbeln>.
        IF sy-subrc <> 0.
          CONTINUE.
        ENDIF.
      ELSE.
        ASSIGN <ls_row> TO <lv_vbeln>.
      ENDIF.
      DATA(lv_vbeln) = zabaputil_cl_bus_mock=>plain( <lv_vbeln> ).
      IF lv_vbeln IS NOT INITIAL AND NOT line_exists( result[ table_line = lv_vbeln ] ).
        INSERT lv_vbeln INTO TABLE result.
      ENDIF.
    ENDLOOP.

  ENDMETHOD.

  METHOD overall_status.

    FIELD-SYMBOLS <lv_flag> TYPE any.

    result = `0`.
    LOOP AT statuses( ) INTO DATA(ls_status).
      DATA(lv_index) = sy-tabix.
      ASSIGN COMPONENT ls_status-flag OF STRUCTURE is_vttk TO <lv_flag>.
      IF <lv_flag> = abap_true.
        result = |{ lv_index }|.
      ENDIF.
    ENDLOOP.

  ENDMETHOD.

  METHOD field_get.

    FIELD-SYMBOLS <lv_field> TYPE any.

    ASSIGN COMPONENT iv_name OF STRUCTURE is_data TO <lv_field>.
    IF sy-subrc = 0.
      result = condense( |{ <lv_field> }| ).
    ENDIF.

  ENDMETHOD.

  METHOD deliveries_add.

    DATA lv_tpnum TYPE n LENGTH 4.
    DATA ls_likp  TYPE zabaputil_if_bus_sd_dlv=>ty_s_likp.

    DATA(ls_now) = zabaputil_cl_util_util_context=>time_get_utc_now( ).
    DATA(lv_user) = zabaputil_cl_util_util_context=>context_get_user_tech( ).

    IF it_vbeln IS INITIAL.
      zabaputil_cl_util_util_context=>bapi_msg_add_text( EXPORTING iv_text    = `No delivery given`
                                                         CHANGING  ct_bapiret = ct_bapiret ).
      RETURN.
    ENDIF.

    LOOP AT it_vbeln INTO DATA(lv_vbeln).
      ls_likp = zabaputil_cl_bus_mock=>sd_dlv_get( is_sd    = cs_sd
                                                   iv_vbeln = lv_vbeln ).
      IF ls_likp IS INITIAL.
        zabaputil_cl_util_util_context=>bapi_msg_add_text( EXPORTING iv_text    = |Delivery { lv_vbeln } does not exist|
                                                           CHANGING  ct_bapiret = ct_bapiret ).
        CONTINUE.
      ENDIF.
      IF ls_likp-wbstk = 'C'.
        zabaputil_cl_util_util_context=>bapi_msg_add_text(
          EXPORTING iv_text    = |Delivery { lv_vbeln }: the goods issue is posted|
          CHANGING  ct_bapiret = ct_bapiret ).
      ENDIF.
      LOOP AT cs_sd-t_vttp INTO DATA(ls_vttp) WHERE vbeln = ls_likp-vbeln.
        zabaputil_cl_util_util_context=>bapi_msg_add_text(
          EXPORTING iv_text    = |Delivery { lv_vbeln } is in shipment { zabaputil_cl_bus_mock=>plain( ls_vttp-tknum ) } already|
          CHANGING  ct_bapiret = ct_bapiret ).
      ENDLOOP.
    ENDLOOP.
    IF zabaputil_cl_util_util_context=>bapi_check_is_error( ct_bapiret ) = abap_true.
      RETURN.
    ENDIF.

    LOOP AT cs_sd-t_vttp INTO ls_vttp WHERE tknum = iv_tknum.
      IF ls_vttp-tpnum > lv_tpnum.
        lv_tpnum = ls_vttp-tpnum.
      ENDIF.
    ENDLOOP.
    READ TABLE cs_sd-t_vtts INTO DATA(ls_vtts) WITH KEY tknum = iv_tknum.

    LOOP AT it_vbeln INTO lv_vbeln.
      ls_likp = zabaputil_cl_bus_mock=>sd_dlv_get( is_sd    = cs_sd
                                                   iv_vbeln = lv_vbeln ).
      lv_tpnum = lv_tpnum + 1.
      INSERT VALUE #( tknum = iv_tknum tpnum = lv_tpnum vbeln = ls_likp-vbeln tprfo = lv_tpnum
                      ernam = lv_user erdat = ls_now-date erzet = ls_now-time ) INTO TABLE cs_sd-t_vttp.
      IF ls_vtts IS NOT INITIAL.
        INSERT VALUE #( tknum = iv_tknum tsnum = ls_vtts-tsnum tpnum = lv_tpnum
                        ernam = lv_user erdat = ls_now-date erzet = ls_now-time ) INTO TABLE cs_sd-t_vtsp.
      ENDIF.
      LOOP AT cs_sd-t_lips INTO DATA(ls_lips) WHERE vbeln = ls_likp-vbeln.
        INSERT VALUE #( vbelv = ls_likp-vbeln posnv = ls_lips-posnr vbeln = iv_tknum vbtyp_n = '8' vbtyp_v = 'J'
                        rfmng = ls_lips-lgmng meins = ls_lips-meins matnr = ls_lips-matnr
                        erdat = ls_now-date ) INTO TABLE cs_sd-t_vbfa.
      ENDLOOP.
    ENDLOOP.

  ENDMETHOD.

  METHOD zabaputil_if_bus_sd_ship~create.

    DATA ls_vttk TYPE zabaputil_if_bus_sd_ship=>ty_s_vttk.

    CLEAR: ev_tknum, ev_is_error, et_bapiret.

    DATA(ls_sd) = zabaputil_cl_bus_mock=>sd_get( ).
    DATA(ls_now) = zabaputil_cl_util_util_context=>time_get_utc_now( ).

    ls_vttk-shtyp = to_upper( condense( iv_shtyp ) ).
    ls_vttk-tplst = to_upper( condense( iv_tplst ) ).
    IF NOT line_exists( ls_sd-t_tvtkt[ shtyp = ls_vttk-shtyp ] ).
      zabaputil_cl_util_util_context=>bapi_msg_add_text( EXPORTING iv_text    = |Shipment type { ls_vttk-shtyp } does not exist|
                                                         CHANGING  ct_bapiret = et_bapiret ).
    ENDIF.
    IF NOT line_exists( ls_sd-t_ttdst[ tplst = ls_vttk-tplst ] ).
      zabaputil_cl_util_util_context=>bapi_msg_add_text(
        EXPORTING iv_text    = |Transportation planning point { ls_vttk-tplst } does not exist|
        CHANGING  ct_bapiret = et_bapiret ).
    ENDIF.

    IF zabaputil_cl_util_util_context=>bapi_check_is_error( et_bapiret ) = abap_false.
      ls_sd-last_tknum = ls_sd-last_tknum + 1.
      ls_vttk-tknum = ls_sd-last_tknum.
      ls_vttk-vbtyp = '8'.
      ls_vttk-ernam = zabaputil_cl_util_util_context=>context_get_user_tech( ).
      ls_vttk-erdat = ls_now-date.
      ls_vttk-erzet = ls_now-time.
      ls_vttk-sttrg = overall_status( ls_vttk ).
      INSERT ls_vttk INTO TABLE ls_sd-t_vttk.
      INSERT VALUE #( tknum = ls_vttk-tknum tsnum = 1 tsrfo = 1 tstyp = '1' vstel = ls_vttk-tplst
                      ernam = ls_vttk-ernam erdat = ls_vttk-erdat erzet = ls_vttk-erzet ) INTO TABLE ls_sd-t_vtts.
      IF it_vbeln IS NOT INITIAL.
        deliveries_add( EXPORTING iv_tknum   = ls_vttk-tknum
                                  it_vbeln   = deliveries( it_vbeln )
                        CHANGING  cs_sd      = ls_sd
                                  ct_bapiret = et_bapiret ).
      ENDIF.
    ENDIF.

    IF zabaputil_cl_util_util_context=>bapi_check_is_error( et_bapiret ) = abap_false.
      zabaputil_cl_bus_mock=>sd_set( is_sd     = ls_sd
                                     iv_commit = iv_commit ).
      ev_tknum = ls_vttk-tknum.
    ENDIF.

    zabaputil_cl_util_util_context=>bapi_finish( CHANGING ct_bapiret  = et_bapiret
                                                          cv_is_error = ev_is_error ).

  ENDMETHOD.

  METHOD zabaputil_if_bus_sd_ship~read.

    CLEAR: es_vttk, et_vttp, ev_is_error, et_bapiret.

    DATA(ls_sd) = zabaputil_cl_bus_mock=>sd_get( ).
    es_vttk = ship_find( EXPORTING is_sd      = ls_sd
                                   iv_tknum   = iv_tknum
                         CHANGING  ct_bapiret = et_bapiret ).
    IF es_vttk IS NOT INITIAL.
      LOOP AT ls_sd-t_vttp INTO DATA(ls_vttp) WHERE tknum = es_vttk-tknum.
        INSERT ls_vttp INTO TABLE et_vttp.
      ENDLOOP.
      SORT et_vttp BY tpnum.
    ENDIF.

    zabaputil_cl_util_util_context=>bapi_finish( CHANGING ct_bapiret  = et_bapiret
                                                          cv_is_error = ev_is_error ).

  ENDMETHOD.

  METHOD zabaputil_if_bus_sd_ship~set_status.

    FIELD-SYMBOLS <ls_vttk> TYPE zabaputil_if_bus_sd_ship=>ty_s_vttk.
    FIELD-SYMBOLS <lv_flag> TYPE any.
    FIELD-SYMBOLS <lv_date> TYPE any.
    FIELD-SYMBOLS <lv_time> TYPE any.

    CLEAR: ev_is_error, et_bapiret.

    DATA(ls_sd) = zabaputil_cl_bus_mock=>sd_get( ).
    DATA(ls_now) = zabaputil_cl_util_util_context=>time_get_utc_now( ).
    DATA(lt_status) = statuses( ).
    DATA(lv_name) = to_upper( condense( iv_status ) ).

    DATA(ls_vttk) = ship_find( EXPORTING is_sd      = ls_sd
                                         iv_tknum   = iv_tknum
                               CHANGING  ct_bapiret = et_bapiret ).
    READ TABLE lt_status INTO DATA(ls_status) WITH KEY name = lv_name.
    DATA(lv_index) = sy-tabix.
    IF sy-subrc <> 0.
      zabaputil_cl_util_util_context=>bapi_msg_add_text( EXPORTING iv_text    = |Unknown shipment status { lv_name }|
                                                         CHANGING  ct_bapiret = et_bapiret ).
    ELSEIF ls_vttk IS NOT INITIAL AND field_get( is_data = ls_vttk
                                                 iv_name = ls_status-flag ) = abap_true.
      zabaputil_cl_util_util_context=>bapi_msg_add_text(
        EXPORTING iv_text    = |Shipment { zabaputil_cl_bus_mock=>plain( iv_tknum ) }: status { lv_name } is set already|
        CHANGING  ct_bapiret = et_bapiret ).
    ENDIF.

    IF zabaputil_cl_util_util_context=>bapi_check_is_error( et_bapiret ) = abap_false.
      LOOP AT ls_sd-t_vttk ASSIGNING <ls_vttk> WHERE tknum = ls_vttk-tknum.
        " the statuses before it are set with it
        LOOP AT lt_status INTO ls_status TO lv_index.
          ASSIGN COMPONENT ls_status-flag OF STRUCTURE <ls_vttk> TO <lv_flag>.
          ASSIGN COMPONENT ls_status-date OF STRUCTURE <ls_vttk> TO <lv_date>.
          ASSIGN COMPONENT ls_status-time OF STRUCTURE <ls_vttk> TO <lv_time>.
          IF <lv_flag> <> abap_true.
            <lv_flag> = abap_true.
            <lv_date> = ls_now-date.
            <lv_time> = ls_now-time.
          ENDIF.
        ENDLOOP.
        <ls_vttk>-sttrg = overall_status( <ls_vttk> ).
        <ls_vttk>-aenam = zabaputil_cl_util_util_context=>context_get_user_tech( ).
        <ls_vttk>-aedat = ls_now-date.
        <ls_vttk>-aezet = ls_now-time.
      ENDLOOP.
      zabaputil_cl_bus_mock=>sd_set( is_sd     = ls_sd
                                     iv_commit = iv_commit ).
    ENDIF.

    zabaputil_cl_util_util_context=>bapi_finish( CHANGING ct_bapiret  = et_bapiret
                                                          cv_is_error = ev_is_error ).

  ENDMETHOD.

  METHOD zabaputil_if_bus_sd_ship~reset_status.

    FIELD-SYMBOLS <ls_vttk> TYPE zabaputil_if_bus_sd_ship=>ty_s_vttk.
    FIELD-SYMBOLS <lv_flag> TYPE any.
    FIELD-SYMBOLS <lv_date> TYPE any.
    FIELD-SYMBOLS <lv_time> TYPE any.

    CLEAR: ev_is_error, et_bapiret.

    DATA(ls_sd) = zabaputil_cl_bus_mock=>sd_get( ).
    DATA(ls_now) = zabaputil_cl_util_util_context=>time_get_utc_now( ).
    DATA(lt_status) = statuses( ).
    DATA(lv_name) = to_upper( condense( iv_status ) ).

    DATA(ls_vttk) = ship_find( EXPORTING is_sd      = ls_sd
                                         iv_tknum   = iv_tknum
                               CHANGING  ct_bapiret = et_bapiret ).
    READ TABLE lt_status INTO DATA(ls_status) WITH KEY name = lv_name.
    DATA(lv_index) = sy-tabix.
    IF sy-subrc <> 0.
      zabaputil_cl_util_util_context=>bapi_msg_add_text( EXPORTING iv_text    = |Unknown shipment status { lv_name }|
                                                         CHANGING  ct_bapiret = et_bapiret ).
    ELSEIF ls_vttk IS NOT INITIAL.
      IF field_get( is_data = ls_vttk
                    iv_name = ls_status-flag ) <> abap_true.
        zabaputil_cl_util_util_context=>bapi_msg_add_text(
          EXPORTING iv_text    = |Shipment { zabaputil_cl_bus_mock=>plain( iv_tknum ) }: status { lv_name } is not set|
          CHANGING  ct_bapiret = et_bapiret ).
      ENDIF.
      " a later status has to be taken back first
      LOOP AT lt_status INTO DATA(ls_later) FROM lv_index + 1.
        IF field_get( is_data = ls_vttk
                      iv_name = ls_later-flag ) = abap_true.
          zabaputil_cl_util_util_context=>bapi_msg_add_text(
            EXPORTING iv_text    = |Shipment { zabaputil_cl_bus_mock=>plain( iv_tknum ) }: take status { ls_later-name } back first|
            CHANGING  ct_bapiret = et_bapiret ).
          EXIT.
        ENDIF.
      ENDLOOP.
    ENDIF.

    IF zabaputil_cl_util_util_context=>bapi_check_is_error( et_bapiret ) = abap_false.
      LOOP AT ls_sd-t_vttk ASSIGNING <ls_vttk> WHERE tknum = ls_vttk-tknum.
        ASSIGN COMPONENT ls_status-flag OF STRUCTURE <ls_vttk> TO <lv_flag>.
        ASSIGN COMPONENT ls_status-date OF STRUCTURE <ls_vttk> TO <lv_date>.
        ASSIGN COMPONENT ls_status-time OF STRUCTURE <ls_vttk> TO <lv_time>.
        CLEAR: <lv_flag>, <lv_date>, <lv_time>.
        <ls_vttk>-sttrg = overall_status( <ls_vttk> ).
        <ls_vttk>-aenam = zabaputil_cl_util_util_context=>context_get_user_tech( ).
        <ls_vttk>-aedat = ls_now-date.
        <ls_vttk>-aezet = ls_now-time.
      ENDLOOP.
      zabaputil_cl_bus_mock=>sd_set( is_sd     = ls_sd
                                     iv_commit = iv_commit ).
    ENDIF.

    zabaputil_cl_util_util_context=>bapi_finish( CHANGING ct_bapiret  = et_bapiret
                                                          cv_is_error = ev_is_error ).

  ENDMETHOD.

  METHOD zabaputil_if_bus_sd_ship~add_deliveries.

    CLEAR: ev_is_error, et_bapiret.

    DATA(ls_sd) = zabaputil_cl_bus_mock=>sd_get( ).
    DATA(ls_vttk) = ship_open( EXPORTING is_sd      = ls_sd
                                         iv_tknum   = iv_tknum
                               CHANGING  ct_bapiret = et_bapiret ).
    IF ls_vttk IS NOT INITIAL.
      deliveries_add( EXPORTING iv_tknum   = ls_vttk-tknum
                                it_vbeln   = deliveries( it_vbeln )
                      CHANGING  cs_sd      = ls_sd
                                ct_bapiret = et_bapiret ).
    ENDIF.

    IF zabaputil_cl_util_util_context=>bapi_check_is_error( et_bapiret ) = abap_false.
      zabaputil_cl_bus_mock=>sd_set( is_sd     = ls_sd
                                     iv_commit = iv_commit ).
    ENDIF.

    zabaputil_cl_util_util_context=>bapi_finish( CHANGING ct_bapiret  = et_bapiret
                                                          cv_is_error = ev_is_error ).

  ENDMETHOD.

  METHOD zabaputil_if_bus_sd_ship~remove_deliveries.

    DATA lt_tpnum TYPE STANDARD TABLE OF zabaputil_if_bus_sd_ship=>ty_s_vttp-tpnum WITH EMPTY KEY.
    DATA lt_vbeln TYPE STANDARD TABLE OF zabaputil_if_bus_sd_ship=>ty_s_vttp-vbeln WITH EMPTY KEY.

    CLEAR: ev_is_error, et_bapiret.

    DATA(ls_sd) = zabaputil_cl_bus_mock=>sd_get( ).
    DATA(ls_vttk) = ship_open( EXPORTING is_sd      = ls_sd
                                         iv_tknum   = iv_tknum
                               CHANGING  ct_bapiret = et_bapiret ).
    DATA(lt_given) = deliveries( it_vbeln ).
    IF lt_given IS INITIAL.
      zabaputil_cl_util_util_context=>bapi_msg_add_text( EXPORTING iv_text    = `No delivery given`
                                                         CHANGING  ct_bapiret = et_bapiret ).
    ENDIF.

    IF ls_vttk IS NOT INITIAL.
      LOOP AT lt_given INTO DATA(lv_given).
        DATA(lv_found) = abap_false.
        LOOP AT ls_sd-t_vttp INTO DATA(ls_vttp) WHERE tknum = ls_vttk-tknum.
          IF zabaputil_cl_bus_mock=>plain( ls_vttp-vbeln ) = lv_given.
            lv_found = abap_true.
            INSERT ls_vttp-tpnum INTO TABLE lt_tpnum.
            INSERT ls_vttp-vbeln INTO TABLE lt_vbeln.
          ENDIF.
        ENDLOOP.
        IF lv_found = abap_false.
          zabaputil_cl_util_util_context=>bapi_msg_add_text(
            EXPORTING iv_text    = |Delivery { lv_given } is not in shipment { zabaputil_cl_bus_mock=>plain( iv_tknum ) }|
            CHANGING  ct_bapiret = et_bapiret ).
        ENDIF.
      ENDLOOP.
    ENDIF.

    IF zabaputil_cl_util_util_context=>bapi_check_is_error( et_bapiret ) = abap_false.
      LOOP AT lt_tpnum INTO DATA(lv_tpnum).
        DELETE ls_sd-t_vttp WHERE tknum = ls_vttk-tknum AND tpnum = lv_tpnum.
        DELETE ls_sd-t_vtsp WHERE tknum = ls_vttk-tknum AND tpnum = lv_tpnum.
      ENDLOOP.
      LOOP AT lt_vbeln INTO DATA(lv_vbeln).
        DELETE ls_sd-t_vbfa WHERE vbelv = lv_vbeln AND vbeln = ls_vttk-tknum AND vbtyp_n = '8'.
      ENDLOOP.
      zabaputil_cl_bus_mock=>sd_set( is_sd     = ls_sd
                                     iv_commit = iv_commit ).
    ENDIF.

    zabaputil_cl_util_util_context=>bapi_finish( CHANGING ct_bapiret  = et_bapiret
                                                          cv_is_error = ev_is_error ).

  ENDMETHOD.

  METHOD zabaputil_if_bus_sd_ship~change_carrier.

    DATA lv_tdlnr TYPE zabaputil_if_bus_sd_ship=>ty_s_vttk-tdlnr.

    CLEAR: ev_is_error, et_bapiret.

    DATA(ls_sd) = zabaputil_cl_bus_mock=>sd_get( ).
    DATA(ls_vttk) = ship_find( EXPORTING is_sd      = ls_sd
                                         iv_tknum   = iv_tknum
                               CHANGING  ct_bapiret = et_bapiret ).
    LOOP AT ls_sd-t_lfa1 INTO DATA(ls_lfa1).
      IF zabaputil_cl_bus_mock=>plain( ls_lfa1-lifnr ) = zabaputil_cl_bus_mock=>plain( iv_tdlnr ).
        lv_tdlnr = ls_lfa1-lifnr.
      ENDIF.
    ENDLOOP.
    IF lv_tdlnr IS INITIAL.
      zabaputil_cl_util_util_context=>bapi_msg_add_text(
        EXPORTING iv_text    = |Forwarding agent { zabaputil_cl_bus_mock=>plain( iv_tdlnr ) } does not exist|
        CHANGING  ct_bapiret = et_bapiret ).
    ENDIF.

    IF zabaputil_cl_util_util_context=>bapi_check_is_error( et_bapiret ) = abap_false.
      LOOP AT ls_sd-t_vttk ASSIGNING FIELD-SYMBOL(<ls_vttk>) WHERE tknum = ls_vttk-tknum.
        <ls_vttk>-tdlnr = lv_tdlnr.
      ENDLOOP.
      LOOP AT ls_sd-t_vtts ASSIGNING FIELD-SYMBOL(<ls_vtts>) WHERE tknum = ls_vttk-tknum.
        <ls_vtts>-tdlnr = lv_tdlnr.
      ENDLOOP.
      zabaputil_cl_bus_mock=>sd_set( is_sd     = ls_sd
                                     iv_commit = iv_commit ).
    ENDIF.

    zabaputil_cl_util_util_context=>bapi_finish( CHANGING ct_bapiret  = et_bapiret
                                                          cv_is_error = ev_is_error ).

  ENDMETHOD.

  METHOD zabaputil_if_bus_sd_ship~change_header.

    TYPES:
      BEGIN OF ty_s_map,
        bapi TYPE string,
        vttk TYPE string,
      END OF ty_s_map.
    DATA lt_map    TYPE STANDARD TABLE OF ty_s_map WITH EMPTY KEY.
    DATA lt_change TYPE STANDARD TABLE OF ty_s_map WITH EMPTY KEY.
    DATA lo_struct TYPE REF TO cl_abap_structdescr.
    FIELD-SYMBOLS <lv_value> TYPE any.
    FIELD-SYMBOLS <lv_field> TYPE any.

    CLEAR: ev_is_error, et_bapiret.

    " the fields of BAPISHIPMENTHEADER the mock knows, and the field of VTTK each one changes
    lt_map = VALUE #( ( bapi = `CONTAINER_ID`     vttk = `SIGNI` )
                      ( bapi = `EXTERNAL_ID_1`    vttk = `EXTI1` )
                      ( bapi = `EXTERNAL_ID_2`    vttk = `EXTI2` )
                      ( bapi = `DESCRIPTION`      vttk = `TPBEZ` )
                      ( bapi = `TEXT_1`           vttk = `TEXT1` )
                      ( bapi = `TEXT_2`           vttk = `TEXT2` )
                      ( bapi = `TEXT_3`           vttk = `TEXT3` )
                      ( bapi = `TEXT_4`           vttk = `TEXT4` )
                      ( bapi = `SHIPMENT_ROUTE`   vttk = `ROUTE` )
                      ( bapi = `SHIPPING_TYPE`    vttk = `VSART` ) ).

    DATA(ls_sd) = zabaputil_cl_bus_mock=>sd_get( ).
    DATA(ls_now) = zabaputil_cl_util_util_context=>time_get_utc_now( ).
    DATA(ls_vttk) = ship_find( EXPORTING is_sd      = ls_sd
                                         iv_tknum   = iv_tknum
                               CHANGING  ct_bapiret = et_bapiret ).

    IF cl_abap_typedescr=>describe_by_data( is_header )->kind <> cl_abap_typedescr=>kind_struct.
      zabaputil_cl_util_util_context=>bapi_msg_add_text( EXPORTING iv_text    = `The header has to be a structure`
                                                         CHANGING  ct_bapiret = et_bapiret ).
    ELSE.
      lo_struct ?= cl_abap_typedescr=>describe_by_data( is_header ).
      LOOP AT lo_struct->components INTO DATA(ls_comp).
        ASSIGN COMPONENT ls_comp-name OF STRUCTURE is_header TO <lv_value>.
        IF <lv_value> IS INITIAL OR ls_comp-name = `SHIPMENT_NUM`.
          CONTINUE.
        ENDIF.
        IF ls_comp-name CP `STATUS_*`.
          zabaputil_cl_util_util_context=>bapi_msg_add_text(
            EXPORTING iv_text    = |{ ls_comp-name } is a status - set it with set_status( )|
            CHANGING  ct_bapiret = et_bapiret ).
          CONTINUE.
        ENDIF.
        READ TABLE lt_map INTO DATA(ls_map) WITH KEY bapi = ls_comp-name.
        IF sy-subrc <> 0.
          zabaputil_cl_util_util_context=>bapi_msg_add_text(
            EXPORTING iv_text    = |The field { ls_comp-name } of the header is not mocked|
            CHANGING  ct_bapiret = et_bapiret ).
          CONTINUE.
        ENDIF.
        INSERT ls_map INTO TABLE lt_change.
      ENDLOOP.
      IF lt_change IS INITIAL AND zabaputil_cl_util_util_context=>bapi_check_is_error( et_bapiret ) = abap_false.
        zabaputil_cl_util_util_context=>bapi_msg_add_text( EXPORTING iv_text    = `Nothing to change`
                                                           CHANGING  ct_bapiret = et_bapiret ).
      ENDIF.
    ENDIF.

    IF zabaputil_cl_util_util_context=>bapi_check_is_error( et_bapiret ) = abap_false.
      LOOP AT ls_sd-t_vttk ASSIGNING FIELD-SYMBOL(<ls_vttk>) WHERE tknum = ls_vttk-tknum.
        LOOP AT lt_change INTO ls_map.
          ASSIGN COMPONENT ls_map-bapi OF STRUCTURE is_header TO <lv_value>.
          ASSIGN COMPONENT ls_map-vttk OF STRUCTURE <ls_vttk> TO <lv_field>.
          <lv_field> = <lv_value>.
        ENDLOOP.
        <ls_vttk>-aenam = zabaputil_cl_util_util_context=>context_get_user_tech( ).
        <ls_vttk>-aedat = ls_now-date.
        <ls_vttk>-aezet = ls_now-time.
      ENDLOOP.
      zabaputil_cl_bus_mock=>sd_set( is_sd     = ls_sd
                                     iv_commit = iv_commit ).
    ENDIF.

    zabaputil_cl_util_util_context=>bapi_finish( CHANGING ct_bapiret  = et_bapiret
                                                          cv_is_error = ev_is_error ).

  ENDMETHOD.

  METHOD zabaputil_if_bus_sd_ship~lock.

    " the mock has no lock table: every shipment that exists can be locked
    CLEAR: ev_is_error, et_bapiret.

    ship_find( EXPORTING is_sd      = zabaputil_cl_bus_mock=>sd_get( )
                         iv_tknum   = iv_tknum
               CHANGING  ct_bapiret = et_bapiret ).

    zabaputil_cl_util_util_context=>bapi_finish( CHANGING ct_bapiret  = et_bapiret
                                                          cv_is_error = ev_is_error ).

  ENDMETHOD.

  METHOD zabaputil_if_bus_sd_ship~unlock.

    CLEAR: ev_is_error, et_bapiret.

    zabaputil_cl_util_util_context=>bapi_finish( CHANGING ct_bapiret  = et_bapiret
                                                          cv_is_error = ev_is_error ).

  ENDMETHOD.

  METHOD zabaputil_if_bus_sd_ship~lock_delivery.

    " the mock has no lock table: every delivery that exists can be locked
    CLEAR: ev_is_error, et_bapiret.

    IF zabaputil_cl_bus_mock=>sd_dlv_get( is_sd    = zabaputil_cl_bus_mock=>sd_get( )
                                          iv_vbeln = iv_vbeln ) IS INITIAL.
      zabaputil_cl_util_util_context=>bapi_msg_add_text(
        EXPORTING iv_text    = |Delivery { zabaputil_cl_bus_mock=>plain( iv_vbeln ) } does not exist|
        CHANGING  ct_bapiret = et_bapiret ).
    ENDIF.

    zabaputil_cl_util_util_context=>bapi_finish( CHANGING ct_bapiret  = et_bapiret
                                                          cv_is_error = ev_is_error ).

  ENDMETHOD.

  METHOD zabaputil_if_bus_sd_ship~unlock_delivery.

    CLEAR: ev_is_error, et_bapiret.

    zabaputil_cl_util_util_context=>bapi_finish( CHANGING ct_bapiret  = et_bapiret
                                                          cv_is_error = ev_is_error ).

  ENDMETHOD.

  METHOD zabaputil_if_bus_sd_ship~read_list.

    CLEAR: et_vttk, ev_is_error, et_bapiret.

    LOOP AT zabaputil_cl_bus_mock=>sd_get( )-t_vttk INTO DATA(ls_vttk).
      IF iv_max_rows > 0 AND lines( et_vttk ) >= iv_max_rows.
        EXIT.
      ENDIF.
      IF zabaputil_cl_bus_mock=>range_match( iv_value = ls_vttk-tknum
                                             it_range = it_tknum ) = abap_false
          OR zabaputil_cl_bus_mock=>range_match( iv_value = ls_vttk-shtyp
                                                 it_range = it_shtyp ) = abap_false
          OR zabaputil_cl_bus_mock=>range_match( iv_value = ls_vttk-tplst
                                                 it_range = it_tplst ) = abap_false
          OR zabaputil_cl_bus_mock=>range_match( iv_value = ls_vttk-tdlnr
                                                 it_range = it_tdlnr ) = abap_false
          OR zabaputil_cl_bus_mock=>range_match( iv_value = ls_vttk-signi
                                                 it_range = it_signi ) = abap_false
          OR zabaputil_cl_bus_mock=>range_match( iv_value = ls_vttk-exti1
                                                 it_range = it_exti1 ) = abap_false
          OR zabaputil_cl_bus_mock=>range_match( iv_value = ls_vttk-sttrg
                                                 it_range = it_sttrg ) = abap_false
          OR zabaputil_cl_bus_mock=>range_match( iv_value = ls_vttk-dplbg
                                                 it_range = it_dplbg ) = abap_false
          OR zabaputil_cl_bus_mock=>range_match( iv_value = ls_vttk-erdat
                                                 it_range = it_erdat ) = abap_false
          OR zabaputil_cl_bus_mock=>selopt_match( is_row    = ls_vttk
                                                  it_selopt = it_selopt ) = abap_false.
        CONTINUE.
      ENDIF.
      INSERT ls_vttk INTO TABLE et_vttk.
    ENDLOOP.

    zabaputil_cl_util_util_context=>bapi_finish( CHANGING ct_bapiret  = et_bapiret
                                                          cv_is_error = ev_is_error ).

  ENDMETHOD.

  METHOD zabaputil_if_bus_sd_ship~read_items_list.

    CLEAR: et_vttp, ev_is_error, et_bapiret.

    LOOP AT zabaputil_cl_bus_mock=>sd_get( )-t_vttp INTO DATA(ls_vttp).
      IF iv_max_rows > 0 AND lines( et_vttp ) >= iv_max_rows.
        EXIT.
      ENDIF.
      IF zabaputil_cl_bus_mock=>range_match( iv_value = ls_vttp-tknum
                                             it_range = it_tknum ) = abap_false
          OR zabaputil_cl_bus_mock=>range_match( iv_value = ls_vttp-vbeln
                                                 it_range = it_vbeln ) = abap_false
          OR zabaputil_cl_bus_mock=>selopt_match( is_row    = ls_vttp
                                                  it_selopt = it_selopt ) = abap_false.
        CONTINUE.
      ENDIF.
      INSERT ls_vttp INTO TABLE et_vttp.
    ENDLOOP.

    zabaputil_cl_util_util_context=>bapi_finish( CHANGING ct_bapiret  = et_bapiret
                                                          cv_is_error = ev_is_error ).

  ENDMETHOD.

  METHOD zabaputil_if_bus_sd_ship~read_stages_list.

    CLEAR: et_vtts, ev_is_error, et_bapiret.

    LOOP AT zabaputil_cl_bus_mock=>sd_get( )-t_vtts INTO DATA(ls_vtts).
      IF iv_max_rows > 0 AND lines( et_vtts ) >= iv_max_rows.
        EXIT.
      ENDIF.
      IF zabaputil_cl_bus_mock=>range_match( iv_value = ls_vtts-tknum
                                             it_range = it_tknum ) = abap_false
          OR zabaputil_cl_bus_mock=>range_match( iv_value = ls_vtts-tsnum
                                                 it_range = it_tsnum ) = abap_false
          OR zabaputil_cl_bus_mock=>selopt_match( is_row    = ls_vtts
                                                  it_selopt = it_selopt ) = abap_false.
        CONTINUE.
      ENDIF.
      INSERT ls_vtts INTO TABLE et_vtts.
    ENDLOOP.

    zabaputil_cl_util_util_context=>bapi_finish( CHANGING ct_bapiret  = et_bapiret
                                                          cv_is_error = ev_is_error ).

  ENDMETHOD.

  METHOD zabaputil_if_bus_sd_ship~read_stage_items_list.

    CLEAR: et_vtsp, ev_is_error, et_bapiret.

    LOOP AT zabaputil_cl_bus_mock=>sd_get( )-t_vtsp INTO DATA(ls_vtsp).
      IF iv_max_rows > 0 AND lines( et_vtsp ) >= iv_max_rows.
        EXIT.
      ENDIF.
      IF zabaputil_cl_bus_mock=>range_match( iv_value = ls_vtsp-tknum
                                             it_range = it_tknum ) = abap_false
          OR zabaputil_cl_bus_mock=>range_match( iv_value = ls_vtsp-tsnum
                                                 it_range = it_tsnum ) = abap_false
          OR zabaputil_cl_bus_mock=>selopt_match( is_row    = ls_vtsp
                                                  it_selopt = it_selopt ) = abap_false.
        CONTINUE.
      ENDIF.
      INSERT ls_vtsp INTO TABLE et_vtsp.
    ENDLOOP.

    zabaputil_cl_util_util_context=>bapi_finish( CHANGING ct_bapiret  = et_bapiret
                                                          cv_is_error = ev_is_error ).

  ENDMETHOD.

  METHOD zabaputil_if_bus_sd_ship~read_shipping_types_list.

    CLEAR: et_t173t, ev_is_error, et_bapiret.

    LOOP AT zabaputil_cl_bus_mock=>sd_get( )-t_t173t INTO DATA(ls_t173t).
      IF iv_max_rows > 0 AND lines( et_t173t ) >= iv_max_rows.
        EXIT.
      ENDIF.
      IF zabaputil_cl_bus_mock=>range_match( iv_value = ls_t173t-spras
                                             it_range = it_spras ) = abap_false
          OR zabaputil_cl_bus_mock=>range_match( iv_value = ls_t173t-vsart
                                                 it_range = it_vsart ) = abap_false
          OR zabaputil_cl_bus_mock=>selopt_match( is_row    = ls_t173t
                                                  it_selopt = it_selopt ) = abap_false.
        CONTINUE.
      ENDIF.
      INSERT ls_t173t INTO TABLE et_t173t.
    ENDLOOP.

    zabaputil_cl_util_util_context=>bapi_finish( CHANGING ct_bapiret  = et_bapiret
                                                          cv_is_error = ev_is_error ).

  ENDMETHOD.

  METHOD zabaputil_if_bus_sd_ship~read_processing_list.

    CLEAR: et_tvsakt, ev_is_error, et_bapiret.

    LOOP AT zabaputil_cl_bus_mock=>sd_get( )-t_tvsakt INTO DATA(ls_tvsakt).
      IF iv_max_rows > 0 AND lines( et_tvsakt ) >= iv_max_rows.
        EXIT.
      ENDIF.
      IF zabaputil_cl_bus_mock=>range_match( iv_value = ls_tvsakt-spras
                                             it_range = it_spras ) = abap_false
          OR zabaputil_cl_bus_mock=>range_match( iv_value = ls_tvsakt-sdabw
                                                 it_range = it_sdabw ) = abap_false
          OR zabaputil_cl_bus_mock=>selopt_match( is_row    = ls_tvsakt
                                                  it_selopt = it_selopt ) = abap_false.
        CONTINUE.
      ENDIF.
      INSERT ls_tvsakt INTO TABLE et_tvsakt.
    ENDLOOP.

    zabaputil_cl_util_util_context=>bapi_finish( CHANGING ct_bapiret  = et_bapiret
                                                          cv_is_error = ev_is_error ).

  ENDMETHOD.

  METHOD zabaputil_if_bus_sd_ship~read_shipment_types_list.

    CLEAR: et_tvtkt, ev_is_error, et_bapiret.

    LOOP AT zabaputil_cl_bus_mock=>sd_get( )-t_tvtkt INTO DATA(ls_tvtkt).
      IF iv_max_rows > 0 AND lines( et_tvtkt ) >= iv_max_rows.
        EXIT.
      ENDIF.
      IF zabaputil_cl_bus_mock=>range_match( iv_value = ls_tvtkt-spras
                                             it_range = it_spras ) = abap_false
          OR zabaputil_cl_bus_mock=>range_match( iv_value = ls_tvtkt-shtyp
                                                 it_range = it_shtyp ) = abap_false
          OR zabaputil_cl_bus_mock=>selopt_match( is_row    = ls_tvtkt
                                                  it_selopt = it_selopt ) = abap_false.
        CONTINUE.
      ENDIF.
      INSERT ls_tvtkt INTO TABLE et_tvtkt.
    ENDLOOP.

    zabaputil_cl_util_util_context=>bapi_finish( CHANGING ct_bapiret  = et_bapiret
                                                          cv_is_error = ev_is_error ).

  ENDMETHOD.

  METHOD zabaputil_if_bus_sd_ship~read_planning_points_list.

    CLEAR: et_ttdst, ev_is_error, et_bapiret.

    LOOP AT zabaputil_cl_bus_mock=>sd_get( )-t_ttdst INTO DATA(ls_ttdst).
      IF iv_max_rows > 0 AND lines( et_ttdst ) >= iv_max_rows.
        EXIT.
      ENDIF.
      IF zabaputil_cl_bus_mock=>range_match( iv_value = ls_ttdst-spras
                                             it_range = it_spras ) = abap_false
          OR zabaputil_cl_bus_mock=>range_match( iv_value = ls_ttdst-tplst
                                                 it_range = it_tplst ) = abap_false
          OR zabaputil_cl_bus_mock=>selopt_match( is_row    = ls_ttdst
                                                  it_selopt = it_selopt ) = abap_false.
        CONTINUE.
      ENDIF.
      INSERT ls_ttdst INTO TABLE et_ttdst.
    ENDLOOP.

    zabaputil_cl_util_util_context=>bapi_finish( CHANGING ct_bapiret  = et_bapiret
                                                          cv_is_error = ev_is_error ).

  ENDMETHOD.

ENDCLASS.
