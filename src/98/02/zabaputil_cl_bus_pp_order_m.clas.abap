"! Mock of zabaputil_if_bus_pp_order - the production orders of plant 1000 in
"! zabaputil_cl_bus_mock=>pp_get( ): reading, release, availability check,
"! technical completion, rescheduling an operation, the batches of a component
"! and the goods receipt of handling units. Creating an order is not mocked.
CLASS zabaputil_cl_bus_pp_order_m DEFINITION
  PUBLIC
  FINAL
  CREATE PUBLIC.

  PUBLIC SECTION.

    INTERFACES zabaputil_if_bus_pp_order.

  PROTECTED SECTION.
  PRIVATE SECTION.

    "! The master data of an order, found with or without its leading zeros
    "! @parameter result | initial: no such order
    METHODS order_get
      IMPORTING
        is_pp         TYPE zabaputil_cl_bus_mock=>ty_s_pp
        iv_aufnr      TYPE clike
      RETURNING
        VALUE(result) TYPE zabaputil_if_bus_pp_order=>ty_s_aufk.

    "! The system status of an object as text: the short texts by status number
    METHODS status_text
      IMPORTING
        is_pp         TYPE zabaputil_cl_bus_mock=>ty_s_pp
        iv_objnr      TYPE clike
      RETURNING
        VALUE(result) TYPE string.

    "! An operation of an order by its number
    "! @parameter es_aufk | the order - initial: no such order
    "! @parameter es_afko | its header
    "! @parameter ev_index | the line of the operation in is_pp-t_afvc - 0: no such operation
    METHODS operation_find
      IMPORTING
        is_pp    TYPE zabaputil_cl_bus_mock=>ty_s_pp
        iv_aufnr TYPE clike
        iv_vornr TYPE clike
      EXPORTING
        es_aufk  TYPE zabaputil_if_bus_pp_order=>ty_s_aufk
        es_afko  TYPE zabaputil_if_bus_pp_order=>ty_s_afko
        ev_index TYPE i.

    "! A quantity as text, without zeros after the decimal point
    METHODS quan_text
      IMPORTING
        iv_quan       TYPE p
      RETURNING
        VALUE(result) TYPE string.

ENDCLASS.


CLASS zabaputil_cl_bus_pp_order_m IMPLEMENTATION.

  METHOD order_get.

    DATA(lv_aufnr) = zabaputil_cl_bus_mock=>plain( iv_aufnr ).
    IF lv_aufnr IS INITIAL.
      RETURN.
    ENDIF.
    LOOP AT is_pp-t_aufk INTO DATA(ls_aufk).
      IF zabaputil_cl_bus_mock=>plain( ls_aufk-aufnr ) = lv_aufnr.
        result = ls_aufk.
        RETURN.
      ENDIF.
    ENDLOOP.

  ENDMETHOD.

  METHOD status_text.

    DATA(lv_objnr) = to_upper( condense( |{ iv_objnr }| ) ).
    LOOP AT is_pp-t_status INTO DATA(ls_status) WHERE objnr = lv_objnr.
      IF result IS INITIAL.
        result = ls_status-txt04.
      ELSE.
        result = |{ result }  { ls_status-txt04 }|.
      ENDIF.
    ENDLOOP.

  ENDMETHOD.

  METHOD operation_find.

    CLEAR: es_aufk, es_afko, ev_index.

    es_aufk = order_get( is_pp    = is_pp
                         iv_aufnr = iv_aufnr ).
    IF es_aufk IS INITIAL.
      RETURN.
    ENDIF.
    READ TABLE is_pp-t_afko INTO es_afko WITH KEY aufnr = es_aufk-aufnr.
    DATA(lv_vornr) = zabaputil_cl_bus_mock=>plain( iv_vornr ).
    LOOP AT is_pp-t_afvc INTO DATA(ls_afvc) WHERE aufpl = es_afko-aufpl.
      IF zabaputil_cl_bus_mock=>plain( ls_afvc-vornr ) = lv_vornr.
        ev_index = sy-tabix.
        RETURN.
      ENDIF.
    ENDLOOP.

  ENDMETHOD.

  METHOD quan_text.

    DATA lv_int TYPE i.

    IF frac( iv_quan ) = 0.
      lv_int = iv_quan.
      result = |{ lv_int }|.
    ELSE.
      result = condense( |{ iv_quan }| ).
      SHIFT result RIGHT DELETING TRAILING `0`.
      result = condense( result ).
    ENDIF.

  ENDMETHOD.

  METHOD zabaputil_if_bus_pp_order~read.

    DATA ls_operation TYPE zabaputil_if_bus_pp_order=>ty_s_operation.
    DATA ls_component TYPE zabaputil_if_bus_pp_order=>ty_s_component.
    DATA lv_count     TYPE i.
    DATA lv_days      TYPE i.
    DATA lv_index     TYPE i.
    DATA lv_first     TYPE i.
    DATA lv_last      TYPE i.

    CLEAR: es_header, et_position, et_component, et_operation, ev_is_error, et_bapiret.

    DATA(ls_pp) = zabaputil_cl_bus_mock=>pp_get( ).
    DATA(ls_aufk) = order_get( is_pp    = ls_pp
                               iv_aufnr = iv_aufnr ).
    IF ls_aufk IS INITIAL.
      zabaputil_cl_util_util_context=>bapi_msg_add_text(
        EXPORTING iv_text    = |Production order { zabaputil_cl_bus_mock=>plain( iv_aufnr ) } does not exist|
        CHANGING  ct_bapiret = et_bapiret ).
    ELSE.
      READ TABLE ls_pp-t_afko INTO DATA(ls_afko) WITH KEY aufnr = ls_aufk-aufnr.
      READ TABLE ls_pp-t_afpo INTO DATA(ls_afpo) WITH KEY aufnr = ls_aufk-aufnr.

      es_header-order_number         = ls_aufk-aufnr.
      es_header-order_type           = ls_aufk-auart.
      es_header-production_plant     = ls_aufk-werks.
      es_header-plan_plant           = ls_aufk-werks.
      es_header-entered_by           = ls_aufk-ernam.
      es_header-enter_date           = ls_aufk-erdat.
      es_header-actual_release_date  = ls_aufk-idat1.
      es_header-mrp_controller       = ls_afko-dispo.
      es_header-production_scheduler = ls_afko-fevor.
      es_header-routing_no           = ls_afko-aufpl.
      es_header-reservation_number   = ls_afko-rsnum.
      es_header-start_date           = ls_afko-gstrp.
      es_header-finish_date          = ls_afko-gltrp.
      es_header-target_quantity      = ls_afko-gamng.
      es_header-unit                 = ls_afko-gmein.
      es_header-material             = ls_afpo-matnr.
      es_header-material_long        = ls_afpo-matnr.
      es_header-confirmed_quantity   = ls_afpo-wemng.
      es_header-system_status        = status_text( is_pp    = ls_pp
                                                    iv_objnr = ls_aufk-objnr ).

      LOOP AT ls_pp-t_afpo INTO ls_afpo WHERE aufnr = ls_aufk-aufnr.
        INSERT VALUE #( order_number          = ls_afpo-aufnr
                        order_item_number     = ls_afpo-posnr
                        quantity              = ls_afpo-psmng
                        delivered_quantity    = ls_afpo-wemng
                        base_unit             = ls_afpo-meins
                        material              = ls_afpo-matnr
                        material_long         = ls_afpo-matnr
                        plan_plant            = ls_afpo-pwerk
                        prod_plant            = ls_afpo-pwerk
                        storage_location      = ls_afpo-lgort
                        delivery_compl        = ls_afpo-elikz
                        order_type            = ls_afpo-dauat
                        finish_date           = ls_afpo-dgltp
                        planned_delivery_date = ls_afpo-dgltp
                        batch                 = ls_afpo-charg ) INTO TABLE et_position.
      ENDLOOP.

      LOOP AT ls_pp-t_resb INTO DATA(ls_resb) WHERE aufnr = ls_aufk-aufnr.
        CLEAR ls_component.
        ls_component-reservation_number = ls_resb-rsnum.
        ls_component-reservation_item   = ls_resb-rspos.
        ls_component-reservation_type   = ls_resb-rsart.
        ls_component-deletion_indicator = ls_resb-xloek.
        ls_component-material           = ls_resb-matnr.
        ls_component-material_long      = ls_resb-matnr.
        ls_component-prod_plant         = ls_resb-werks.
        ls_component-storage_location   = ls_resb-lgort.
        ls_component-batch              = ls_resb-charg.
        ls_component-req_date           = ls_resb-bdter.
        ls_component-req_quan           = ls_resb-bdmng.
        ls_component-base_uom           = ls_resb-meins.
        ls_component-entry_quantity     = ls_resb-bdmng.
        ls_component-entry_uom          = ls_resb-meins.
        ls_component-withdrawn_quantity = ls_resb-enmng.
        ls_component-commited_quantity  = ls_resb-vmeng.
        ls_component-order_number       = ls_resb-aufnr.
        ls_component-movement_type      = ls_resb-bwart.
        ls_component-item_category      = ls_resb-postp.
        ls_component-item_number        = ls_resb-posnr.
        ls_component-operation          = ls_resb-vornr.
        IF ls_resb-xfehl = abap_true.
          ls_component-shortage = ls_resb-bdmng - ls_resb-enmng - ls_resb-vmeng.
        ENDIF.
        INSERT ls_component INTO TABLE et_component.
      ENDLOOP.

      " every operation is for the whole quantity of the order; the operations are
      " scheduled one after the other between the basic dates, a share of the days
      " each, in the shift from 06:00 to 14:00
      LOOP AT ls_pp-t_afvc TRANSPORTING NO FIELDS WHERE aufpl = ls_afko-aufpl.
        lv_count = lv_count + 1.
      ENDLOOP.
      IF ls_afko-gstrp IS NOT INITIAL AND ls_afko-gltrp >= ls_afko-gstrp.
        lv_days = ls_afko-gltrp - ls_afko-gstrp + 1.
      ENDIF.
      LOOP AT ls_pp-t_afvc INTO DATA(ls_afvc) WHERE aufpl = ls_afko-aufpl.
        CLEAR ls_operation.
        IF lv_days > 0.
          lv_first = lv_index * lv_days DIV lv_count.
          lv_last  = nmax( val1 = lv_first
                           val2 = ( lv_index + 1 ) * lv_days DIV lv_count - 1 ).
          ls_operation-earl_sched_start_date_exec = ls_afko-gstrp + lv_first.
          ls_operation-earl_sched_start_time_exec = '060000'.
          ls_operation-earl_sched_fin_date_exec   = ls_afko-gstrp + lv_last.
          ls_operation-earl_sched_fin_time_exec   = '140000'.
        ENDIF.
        lv_index = lv_index + 1.
        " an operation that was rescheduled keeps its own dates
        READ TABLE ls_pp-t_afvv INTO DATA(ls_afvv) WITH KEY aufpl = ls_afvc-aufpl aplzl = ls_afvc-aplzl.
        IF sy-subrc = 0.
          ls_operation-earl_sched_start_date_exec = ls_afvv-fsavd.
          ls_operation-earl_sched_start_time_exec = ls_afvv-fsavz.
          ls_operation-earl_sched_fin_date_exec   = ls_afvv-fsedd.
          ls_operation-earl_sched_fin_time_exec   = ls_afvv-fsedz.
        ENDIF.
        ls_operation-routing_no             = ls_afvc-aufpl.
        ls_operation-counter                = ls_afvc-aplzl.
        ls_operation-conf_no                = ls_afvc-rueck.
        ls_operation-operation_number       = ls_afvc-vornr.
        ls_operation-opr_cntrl_key          = ls_afvc-steus.
        ls_operation-prod_plant             = ls_afvc-werks.
        ls_operation-description            = ls_afvc-ltxa1.
        ls_operation-quantity               = ls_afko-gamng.
        ls_operation-operation_measure_unit = ls_afko-gmein.
        LOOP AT ls_pp-t_crhd INTO DATA(ls_crhd) WHERE objid = ls_afvc-arbid.
          ls_operation-work_center = ls_crhd-arbpl.
          EXIT.
        ENDLOOP.
        INSERT ls_operation INTO TABLE et_operation.
      ENDLOOP.
    ENDIF.

    zabaputil_cl_util_util_context=>bapi_finish( CHANGING ct_bapiret  = et_bapiret
                                                          cv_is_error = ev_is_error ).

  ENDMETHOD.

  METHOD zabaputil_if_bus_pp_order~release.

    CLEAR: ev_is_error, et_bapiret.

    DATA(ls_pp) = zabaputil_cl_bus_mock=>pp_get( ).
    DATA(ls_aufk) = order_get( is_pp    = ls_pp
                               iv_aufnr = iv_aufnr ).
    DATA(lv_order) = zabaputil_cl_bus_mock=>plain( iv_aufnr ).

    IF ls_aufk IS INITIAL.
      zabaputil_cl_util_util_context=>bapi_msg_add_text( EXPORTING iv_text    = |Production order { lv_order } does not exist|
                                                         CHANGING  ct_bapiret = et_bapiret ).
    ELSEIF ls_aufk-phas2 = abap_true OR ls_aufk-phas3 = abap_true.
      zabaputil_cl_util_util_context=>bapi_msg_add_text( EXPORTING iv_text    = |Order { lv_order } is completed technically|
                                                         CHANGING  ct_bapiret = et_bapiret ).
    ELSEIF ls_aufk-phas1 = abap_true.
      zabaputil_cl_util_util_context=>bapi_msg_add_text( EXPORTING iv_text    = |Order { lv_order } is already released|
                                                         CHANGING  ct_bapiret = et_bapiret ).
    ELSE.
      LOOP AT ls_pp-t_aufk ASSIGNING FIELD-SYMBOL(<ls_aufk>) WHERE aufnr = ls_aufk-aufnr.
        <ls_aufk>-phas0 = abap_false.
        <ls_aufk>-phas1 = abap_true.
        <ls_aufk>-idat1 = zabaputil_cl_util_util_context=>time_get_utc_now( )-date.
      ENDLOOP.
      zabaputil_cl_bus_mock=>pp_status_set( EXPORTING iv_objnr    = ls_aufk-objnr
                                                      iv_stat     = 'I0001'
                                                      iv_inactive = abap_true
                                            CHANGING  cs_pp       = ls_pp ).
      zabaputil_cl_bus_mock=>pp_status_set( EXPORTING iv_objnr = ls_aufk-objnr
                                                      iv_stat  = 'I0002'
                                                      iv_txt04 = 'REL'
                                            CHANGING  cs_pp    = ls_pp ).
      zabaputil_cl_bus_mock=>pp_set( is_pp     = ls_pp
                                     iv_commit = iv_commit ).
    ENDIF.

    zabaputil_cl_util_util_context=>bapi_finish( CHANGING ct_bapiret  = et_bapiret
                                                          cv_is_error = ev_is_error ).

  ENDMETHOD.

  METHOD zabaputil_if_bus_pp_order~check_availability.

    DATA lv_stock   TYPE p LENGTH 13 DECIMALS 3.
    DATA lv_open    TYPE p LENGTH 13 DECIMALS 3.
    DATA lv_missing TYPE abap_bool.

    CLEAR: ev_is_error, et_bapiret.

    DATA(ls_pp) = zabaputil_cl_bus_mock=>pp_get( ).
    DATA(ls_aufk) = order_get( is_pp    = ls_pp
                               iv_aufnr = iv_aufnr ).
    DATA(lv_order) = zabaputil_cl_bus_mock=>plain( iv_aufnr ).

    IF ls_aufk IS INITIAL.
      zabaputil_cl_util_util_context=>bapi_msg_add_text( EXPORTING iv_text    = |Production order { lv_order } does not exist|
                                                         CHANGING  ct_bapiret = et_bapiret ).
    ELSEIF ls_aufk-phas2 = abap_true OR ls_aufk-phas3 = abap_true.
      zabaputil_cl_util_util_context=>bapi_msg_add_text( EXPORTING iv_text    = |Order { lv_order } is completed technically|
                                                         CHANGING  ct_bapiret = et_bapiret ).
    ELSE.
      " what is still to be withdrawn against the stock of the storage location
      LOOP AT ls_pp-t_resb ASSIGNING FIELD-SYMBOL(<ls_resb>) WHERE aufnr = ls_aufk-aufnr AND xloek IS INITIAL.
        lv_open = <ls_resb>-bdmng - <ls_resb>-enmng.
        CLEAR lv_stock.
        LOOP AT ls_pp-t_stock INTO DATA(ls_stock)
             WHERE matnr = <ls_resb>-matnr AND werks = <ls_resb>-werks AND lgort = <ls_resb>-lgort.
          lv_stock = lv_stock + ls_stock-labst.
        ENDLOOP.
        IF lv_open <= lv_stock.
          <ls_resb>-xfehl = abap_false.
          <ls_resb>-vmeng = lv_open.
          CONTINUE.
        ENDIF.
        lv_missing = abap_true.
        <ls_resb>-xfehl = abap_true.
        <ls_resb>-vmeng = lv_stock.
        zabaputil_cl_util_util_context=>bapi_msg_add_text(
          EXPORTING iv_text    = |Missing part { condense( <ls_resb>-matnr ) }: { quan_text( lv_open - lv_stock ) } { condense( <ls_resb>-meins ) } short|
                    iv_type    = 'W'
          CHANGING  ct_bapiret = et_bapiret ).
      ENDLOOP.

      " MSPT missing parts or MACM material committed - the one or the other
      zabaputil_cl_bus_mock=>pp_status_set( EXPORTING iv_objnr    = ls_aufk-objnr
                                                      iv_stat     = 'I0004'
                                                      iv_txt04    = 'MSPT'
                                                      iv_inactive = xsdbool( lv_missing = abap_false )
                                            CHANGING  cs_pp       = ls_pp ).
      zabaputil_cl_bus_mock=>pp_status_set( EXPORTING iv_objnr    = ls_aufk-objnr
                                                      iv_stat     = 'I0340'
                                                      iv_txt04    = 'MACM'
                                                      iv_inactive = lv_missing
                                            CHANGING  cs_pp       = ls_pp ).
      zabaputil_cl_bus_mock=>pp_set( is_pp     = ls_pp
                                     iv_commit = iv_commit ).
    ENDIF.

    zabaputil_cl_util_util_context=>bapi_finish( CHANGING ct_bapiret  = et_bapiret
                                                          cv_is_error = ev_is_error ).

  ENDMETHOD.

  METHOD zabaputil_if_bus_pp_order~complete_technically.

    CLEAR: ev_is_error, et_bapiret.

    DATA(ls_pp) = zabaputil_cl_bus_mock=>pp_get( ).
    DATA(ls_aufk) = order_get( is_pp    = ls_pp
                               iv_aufnr = iv_aufnr ).
    DATA(lv_order) = zabaputil_cl_bus_mock=>plain( iv_aufnr ).

    IF ls_aufk IS INITIAL.
      zabaputil_cl_util_util_context=>bapi_msg_add_text( EXPORTING iv_text    = |Production order { lv_order } does not exist|
                                                         CHANGING  ct_bapiret = et_bapiret ).
    ELSEIF ls_aufk-phas2 = abap_true OR ls_aufk-phas3 = abap_true.
      zabaputil_cl_util_util_context=>bapi_msg_add_text( EXPORTING iv_text    = |Order { lv_order } is already completed technically|
                                                         CHANGING  ct_bapiret = et_bapiret ).
    ELSEIF ls_aufk-phas1 = abap_false.
      zabaputil_cl_util_util_context=>bapi_msg_add_text( EXPORTING iv_text    = |Order { lv_order } is not released|
                                                         CHANGING  ct_bapiret = et_bapiret ).
    ELSE.
      LOOP AT ls_pp-t_aufk ASSIGNING FIELD-SYMBOL(<ls_aufk>) WHERE aufnr = ls_aufk-aufnr.
        <ls_aufk>-phas2 = abap_true.
        <ls_aufk>-idat2 = zabaputil_cl_util_util_context=>time_get_utc_now( )-date.
      ENDLOOP.
      zabaputil_cl_bus_mock=>pp_status_set( EXPORTING iv_objnr = ls_aufk-objnr
                                                      iv_stat  = 'I0045'
                                                      iv_txt04 = 'TECO'
                                            CHANGING  cs_pp    = ls_pp ).
      zabaputil_cl_bus_mock=>pp_set( is_pp     = ls_pp
                                     iv_commit = iv_commit ).
    ENDIF.

    zabaputil_cl_util_util_context=>bapi_finish( CHANGING ct_bapiret  = et_bapiret
                                                          cv_is_error = ev_is_error ).

  ENDMETHOD.

  METHOD zabaputil_if_bus_pp_order~read_list.

    CLEAR: et_aufk, ev_is_error, et_bapiret.

    LOOP AT zabaputil_cl_bus_mock=>pp_get( )-t_aufk INTO DATA(ls_aufk).
      IF zabaputil_cl_bus_mock=>range_match( iv_value = ls_aufk-aufnr it_range = it_aufnr ) = abap_false
          OR zabaputil_cl_bus_mock=>range_match( iv_value = ls_aufk-auart it_range = it_auart ) = abap_false
          OR zabaputil_cl_bus_mock=>range_match( iv_value = ls_aufk-autyp it_range = it_autyp ) = abap_false
          OR zabaputil_cl_bus_mock=>range_match( iv_value = ls_aufk-werks it_range = it_werks ) = abap_false
          OR zabaputil_cl_bus_mock=>range_match( iv_value = ls_aufk-erdat it_range = it_erdat ) = abap_false
          OR zabaputil_cl_bus_mock=>selopt_match( is_row = ls_aufk it_selopt = it_selopt ) = abap_false.
        CONTINUE.
      ENDIF.
      INSERT ls_aufk INTO TABLE et_aufk.
      IF iv_max_rows > 0 AND lines( et_aufk ) >= iv_max_rows.
        EXIT.
      ENDIF.
    ENDLOOP.

    zabaputil_cl_util_util_context=>bapi_finish( CHANGING ct_bapiret  = et_bapiret
                                                          cv_is_error = ev_is_error ).

  ENDMETHOD.

  METHOD zabaputil_if_bus_pp_order~read_items_list.

    CLEAR: et_afpo, ev_is_error, et_bapiret.

    LOOP AT zabaputil_cl_bus_mock=>pp_get( )-t_afpo INTO DATA(ls_afpo).
      IF zabaputil_cl_bus_mock=>range_match( iv_value = ls_afpo-aufnr it_range = it_aufnr ) = abap_false
          OR zabaputil_cl_bus_mock=>range_match( iv_value = ls_afpo-matnr it_range = it_matnr ) = abap_false
          OR zabaputil_cl_bus_mock=>selopt_match( is_row = ls_afpo it_selopt = it_selopt ) = abap_false.
        CONTINUE.
      ENDIF.
      INSERT ls_afpo INTO TABLE et_afpo.
      IF iv_max_rows > 0 AND lines( et_afpo ) >= iv_max_rows.
        EXIT.
      ENDIF.
    ENDLOOP.

    zabaputil_cl_util_util_context=>bapi_finish( CHANGING ct_bapiret  = et_bapiret
                                                          cv_is_error = ev_is_error ).

  ENDMETHOD.

  METHOD zabaputil_if_bus_pp_order~read_components_list.

    CLEAR: et_resb, ev_is_error, et_bapiret.

    LOOP AT zabaputil_cl_bus_mock=>pp_get( )-t_resb INTO DATA(ls_resb).
      IF zabaputil_cl_bus_mock=>range_match( iv_value = ls_resb-rsnum it_range = it_rsnum ) = abap_false
          OR zabaputil_cl_bus_mock=>range_match( iv_value = ls_resb-aufnr it_range = it_aufnr ) = abap_false
          OR zabaputil_cl_bus_mock=>range_match( iv_value = ls_resb-matnr it_range = it_matnr ) = abap_false
          OR zabaputil_cl_bus_mock=>range_match( iv_value = ls_resb-werks it_range = it_werks ) = abap_false
          OR zabaputil_cl_bus_mock=>selopt_match( is_row = ls_resb it_selopt = it_selopt ) = abap_false.
        CONTINUE.
      ENDIF.
      INSERT ls_resb INTO TABLE et_resb.
      IF iv_max_rows > 0 AND lines( et_resb ) >= iv_max_rows.
        EXIT.
      ENDIF.
    ENDLOOP.

    zabaputil_cl_util_util_context=>bapi_finish( CHANGING ct_bapiret  = et_bapiret
                                                          cv_is_error = ev_is_error ).

  ENDMETHOD.

  METHOD zabaputil_if_bus_pp_order~read_operations_list.

    CLEAR: et_afvc, ev_is_error, et_bapiret.

    LOOP AT zabaputil_cl_bus_mock=>pp_get( )-t_afvc INTO DATA(ls_afvc).
      IF zabaputil_cl_bus_mock=>range_match( iv_value = ls_afvc-aufpl it_range = it_aufpl ) = abap_false
          OR zabaputil_cl_bus_mock=>range_match( iv_value = ls_afvc-aplzl it_range = it_aplzl ) = abap_false
          OR zabaputil_cl_bus_mock=>range_match( iv_value = ls_afvc-vornr it_range = it_vornr ) = abap_false
          OR zabaputil_cl_bus_mock=>range_match( iv_value = ls_afvc-arbid it_range = it_arbid ) = abap_false
          OR zabaputil_cl_bus_mock=>range_match( iv_value = ls_afvc-steus it_range = it_steus ) = abap_false
          OR zabaputil_cl_bus_mock=>selopt_match( is_row = ls_afvc it_selopt = it_selopt ) = abap_false.
        CONTINUE.
      ENDIF.
      INSERT ls_afvc INTO TABLE et_afvc.
      IF iv_max_rows > 0 AND lines( et_afvc ) >= iv_max_rows.
        EXIT.
      ENDIF.
    ENDLOOP.

    zabaputil_cl_util_util_context=>bapi_finish( CHANGING ct_bapiret  = et_bapiret
                                                          cv_is_error = ev_is_error ).

  ENDMETHOD.

  METHOD zabaputil_if_bus_pp_order~read_headers_list.

    CLEAR: et_afko, ev_is_error, et_bapiret.

    LOOP AT zabaputil_cl_bus_mock=>pp_get( )-t_afko INTO DATA(ls_afko).
      IF zabaputil_cl_bus_mock=>range_match( iv_value = ls_afko-aufnr it_range = it_aufnr ) = abap_false
          OR zabaputil_cl_bus_mock=>range_match( iv_value = ls_afko-fevor it_range = it_fevor ) = abap_false
          OR zabaputil_cl_bus_mock=>range_match( iv_value = ls_afko-gltrp it_range = it_gltrp ) = abap_false
          OR zabaputil_cl_bus_mock=>range_match( iv_value = ls_afko-gstrp it_range = it_gstrp ) = abap_false
          OR zabaputil_cl_bus_mock=>range_match( iv_value = ls_afko-aufpl it_range = it_aufpl ) = abap_false
          OR zabaputil_cl_bus_mock=>selopt_match( is_row = ls_afko it_selopt = it_selopt ) = abap_false.
        CONTINUE.
      ENDIF.
      INSERT ls_afko INTO TABLE et_afko.
      IF iv_max_rows > 0 AND lines( et_afko ) >= iv_max_rows.
        EXIT.
      ENDIF.
    ENDLOOP.

    zabaputil_cl_util_util_context=>bapi_finish( CHANGING ct_bapiret  = et_bapiret
                                                          cv_is_error = ev_is_error ).

  ENDMETHOD.

  METHOD zabaputil_if_bus_pp_order~read_work_centers_list.

    CLEAR: et_crhd, ev_is_error, et_bapiret.

    LOOP AT zabaputil_cl_bus_mock=>pp_get( )-t_crhd INTO DATA(ls_crhd).
      IF zabaputil_cl_bus_mock=>range_match( iv_value = ls_crhd-objid it_range = it_objid ) = abap_false
          OR zabaputil_cl_bus_mock=>range_match( iv_value = ls_crhd-arbpl it_range = it_arbpl ) = abap_false
          OR zabaputil_cl_bus_mock=>range_match( iv_value = ls_crhd-werks it_range = it_werks ) = abap_false
          OR zabaputil_cl_bus_mock=>selopt_match( is_row = ls_crhd it_selopt = it_selopt ) = abap_false.
        CONTINUE.
      ENDIF.
      INSERT ls_crhd INTO TABLE et_crhd.
      IF iv_max_rows > 0 AND lines( et_crhd ) >= iv_max_rows.
        EXIT.
      ENDIF.
    ENDLOOP.

    zabaputil_cl_util_util_context=>bapi_finish( CHANGING ct_bapiret  = et_bapiret
                                                          cv_is_error = ev_is_error ).

  ENDMETHOD.

  METHOD zabaputil_if_bus_pp_order~create.

    CLEAR: ev_aufnr, ev_is_error, et_bapiret.

    zabaputil_cl_util_util_context=>bapi_msg_add_text( EXPORTING iv_text    = `create( ) of pp_order is not mocked`
                                                       CHANGING  ct_bapiret = et_bapiret ).
    ev_is_error = abap_true.

  ENDMETHOD.

  METHOD zabaputil_if_bus_pp_order~read_availability.

    DATA ls_availability TYPE zabaputil_if_bus_pp_order=>ty_s_availability.

    CLEAR: et_availability, ev_is_error, et_bapiret.

    IF it_aufnr IS INITIAL.
      zabaputil_cl_util_util_context=>bapi_msg_add_text( EXPORTING iv_text    = `No order number given`
                                                         CHANGING  ct_bapiret = et_bapiret ).
    ELSE.
      DATA(ls_pp) = zabaputil_cl_bus_mock=>pp_get( ).
      LOOP AT ls_pp-t_aufk INTO DATA(ls_aufk).
        IF zabaputil_cl_bus_mock=>range_match( iv_value = ls_aufk-aufnr
                                               it_range = it_aufnr ) = abap_false.
          CONTINUE.
        ENDIF.
        CLEAR ls_availability.
        ls_availability-aufnr = ls_aufk-aufnr.
        ls_availability-objnr = ls_aufk-objnr.
        " missing parts outweigh a commitment
        LOOP AT ls_pp-t_status INTO DATA(ls_status) WHERE objnr = ls_aufk-objnr AND ( stat = 'I0004' OR stat = 'I0340' ).
          IF ls_availability-stat <> 'I0004'.
            ls_availability-stat  = ls_status-stat.
            ls_availability-txt04 = ls_status-txt04.
          ENDIF.
        ENDLOOP.
        INSERT ls_availability INTO TABLE et_availability.
      ENDLOOP.
    ENDIF.

    zabaputil_cl_util_util_context=>bapi_finish( CHANGING ct_bapiret  = et_bapiret
                                                          cv_is_error = ev_is_error ).

  ENDMETHOD.

  METHOD zabaputil_if_bus_pp_order~change_operation.

    DATA ls_afvv      TYPE zabaputil_cl_bus_mock=>ty_s_pp_afvv.
    DATA ls_operation TYPE zabaputil_if_bus_pp_order=>ty_s_operation.
    DATA lt_operation TYPE zabaputil_if_bus_pp_order=>ty_t_operation.
    DATA lv_objid     TYPE n LENGTH 8.

    CLEAR: ev_is_error, et_bapiret.

    DATA(ls_pp) = zabaputil_cl_bus_mock=>pp_get( ).
    DATA(lv_order) = zabaputil_cl_bus_mock=>plain( iv_aufnr ).
    operation_find( EXPORTING is_pp    = ls_pp
                              iv_aufnr = iv_aufnr
                              iv_vornr = iv_vornr
                    IMPORTING es_aufk  = DATA(ls_aufk)
                              ev_index = DATA(lv_index) ).

    IF ls_aufk IS INITIAL.
      zabaputil_cl_util_util_context=>bapi_msg_add_text( EXPORTING iv_text    = |Production order { lv_order } does not exist|
                                                         CHANGING  ct_bapiret = et_bapiret ).
    ELSEIF ls_aufk-phas2 = abap_true OR ls_aufk-phas3 = abap_true.
      zabaputil_cl_util_util_context=>bapi_msg_add_text( EXPORTING iv_text    = |Order { lv_order } is completed technically|
                                                         CHANGING  ct_bapiret = et_bapiret ).
    ELSEIF lv_index = 0.
      zabaputil_cl_util_util_context=>bapi_msg_add_text( EXPORTING iv_text    = |Operation { iv_vornr } does not exist in order { lv_order }|
                                                         CHANGING  ct_bapiret = et_bapiret ).
    ELSE.
      DATA(ls_afvc) = ls_pp-t_afvc[ lv_index ].

      " the new work center, of the plant of the operation
      IF iv_arbpl IS NOT INITIAL.
        DATA(lv_arbpl) = to_upper( condense( |{ iv_arbpl }| ) ).
        LOOP AT ls_pp-t_crhd INTO DATA(ls_crhd) WHERE werks = ls_afvc-werks.
          IF condense( ls_crhd-arbpl ) = lv_arbpl.
            lv_objid = ls_crhd-objid.
            EXIT.
          ENDIF.
        ENDLOOP.
        IF lv_objid IS INITIAL.
          zabaputil_cl_util_util_context=>bapi_msg_add_text(
            EXPORTING iv_text    = |Work center { lv_arbpl } does not exist in plant { ls_afvc-werks }|
            CHANGING  ct_bapiret = et_bapiret ).
        ENDIF.
      ENDIF.

      " the dates as they are now - those read( ) works out, or those rescheduled before
      zabaputil_if_bus_pp_order~read( EXPORTING iv_aufnr     = ls_aufk-aufnr
                                      IMPORTING et_operation = lt_operation ).
      LOOP AT lt_operation INTO ls_operation WHERE counter = ls_afvc-aplzl.
        EXIT.
      ENDLOOP.
      ls_afvv-aufpl = ls_afvc-aufpl.
      ls_afvv-aplzl = ls_afvc-aplzl.
      ls_afvv-fsavd = ls_operation-earl_sched_start_date_exec.
      ls_afvv-fsavz = ls_operation-earl_sched_start_time_exec.
      ls_afvv-fsedd = ls_operation-earl_sched_fin_date_exec.
      ls_afvv-fsedz = ls_operation-earl_sched_fin_time_exec.
      IF iv_start_date IS NOT INITIAL.
        ls_afvv-fsavd = iv_start_date.
      ENDIF.
      IF iv_start_time IS NOT INITIAL.
        ls_afvv-fsavz = iv_start_time.
      ENDIF.
      IF iv_finish_date IS NOT INITIAL.
        ls_afvv-fsedd = iv_finish_date.
      ENDIF.
      IF iv_finish_time IS NOT INITIAL.
        ls_afvv-fsedz = iv_finish_time.
      ENDIF.
      IF ls_afvv-fsavd IS INITIAL OR ls_afvv-fsedd IS INITIAL.
        zabaputil_cl_util_util_context=>bapi_msg_add_text(
          EXPORTING iv_text    = |Operation { ls_afvc-vornr } of order { lv_order } has no start or finish date|
          CHANGING  ct_bapiret = et_bapiret ).
      ELSEIF ls_afvv-fsedd < ls_afvv-fsavd OR ( ls_afvv-fsedd = ls_afvv-fsavd AND ls_afvv-fsedz < ls_afvv-fsavz ).
        zabaputil_cl_util_util_context=>bapi_msg_add_text(
          EXPORTING iv_text    = |Operation { ls_afvc-vornr } of order { lv_order } would finish before it starts|
          CHANGING  ct_bapiret = et_bapiret ).
      ENDIF.

      IF zabaputil_cl_util_util_context=>bapi_check_is_error( et_bapiret ) = abap_false.
        IF lv_objid IS NOT INITIAL.
          ls_pp-t_afvc[ lv_index ]-arbid = lv_objid.
        ENDIF.
        DELETE ls_pp-t_afvv WHERE aufpl = ls_afvv-aufpl AND aplzl = ls_afvv-aplzl.
        INSERT ls_afvv INTO TABLE ls_pp-t_afvv.
        zabaputil_cl_bus_mock=>pp_set( is_pp     = ls_pp
                                       iv_commit = iv_commit ).
        zabaputil_cl_util_util_context=>bapi_msg_add_text(
          EXPORTING iv_text    = |Operation { ls_afvc-vornr } of order { lv_order } changed|
                    iv_type    = 'S'
          CHANGING  ct_bapiret = et_bapiret ).
      ENDIF.
    ENDIF.

    zabaputil_cl_util_util_context=>bapi_finish( CHANGING ct_bapiret  = et_bapiret
                                                          cv_is_error = ev_is_error ).

  ENDMETHOD.

  METHOD zabaputil_if_bus_pp_order~change_component_batch.

    DATA lt_split TYPE zabaputil_if_bus_pp_order=>ty_t_batch_split.
    DATA ls_split TYPE zabaputil_if_bus_pp_order=>ty_s_batch_split.
    DATA lv_sum   TYPE p LENGTH 13 DECIMALS 3.
    DATA lv_index TYPE i.
    DATA lv_rspos TYPE i.
    FIELD-SYMBOLS <ls_in>  TYPE any.
    FIELD-SYMBOLS <lv_val> TYPE any.

    CLEAR: ev_is_error, et_bapiret.

    DATA(ls_pp) = zabaputil_cl_bus_mock=>pp_get( ).
    DATA(lv_order) = zabaputil_cl_bus_mock=>plain( iv_aufnr ).
    DATA(ls_aufk) = order_get( is_pp    = ls_pp
                               iv_aufnr = iv_aufnr ).
    DATA(lv_rsnum) = zabaputil_cl_bus_mock=>plain( iv_rsnum ).
    DATA(lv_item)  = zabaputil_cl_bus_mock=>plain( iv_rspos ).
    LOOP AT ls_pp-t_resb INTO DATA(ls_resb) WHERE aufnr = ls_aufk-aufnr.
      IF zabaputil_cl_bus_mock=>plain( ls_resb-rsnum ) = lv_rsnum AND zabaputil_cl_bus_mock=>plain( ls_resb-rspos ) = lv_item.
        lv_index = sy-tabix.
        EXIT.
      ENDIF.
    ENDLOOP.

    " the batches by name, whatever structure the caller has
    LOOP AT it_batch ASSIGNING <ls_in>.
      CLEAR ls_split.
      ASSIGN COMPONENT 'CHARG' OF STRUCTURE <ls_in> TO <lv_val>.
      IF sy-subrc = 0.
        ls_split-charg = to_upper( condense( |{ <lv_val> }| ) ).
      ENDIF.
      ASSIGN COMPONENT 'MENGE' OF STRUCTURE <ls_in> TO <lv_val>.
      IF sy-subrc = 0.
        ls_split-menge = <lv_val>.
      ENDIF.
      IF ls_split-menge = 0.
        CONTINUE.
      ENDIF.
      INSERT ls_split INTO TABLE lt_split.
      lv_sum = lv_sum + ls_split-menge.
    ENDLOOP.

    IF ls_aufk IS INITIAL.
      zabaputil_cl_util_util_context=>bapi_msg_add_text( EXPORTING iv_text    = |Production order { lv_order } does not exist|
                                                         CHANGING  ct_bapiret = et_bapiret ).
    ELSEIF ls_aufk-phas2 = abap_true OR ls_aufk-phas3 = abap_true.
      zabaputil_cl_util_util_context=>bapi_msg_add_text( EXPORTING iv_text    = |Order { lv_order } is completed technically|
                                                         CHANGING  ct_bapiret = et_bapiret ).
    ELSEIF lv_index = 0.
      zabaputil_cl_util_util_context=>bapi_msg_add_text( EXPORTING iv_text    = |Component { lv_rsnum }/{ lv_item } does not exist in order { lv_order }|
                                                         CHANGING  ct_bapiret = et_bapiret ).
    ELSEIF ls_resb-enmng > 0.
      zabaputil_cl_util_util_context=>bapi_msg_add_text(
        EXPORTING iv_text    = |Component { condense( ls_resb-matnr ) } is already withdrawn - the batch cannot change|
        CHANGING  ct_bapiret = et_bapiret ).
    ELSEIF lt_split IS INITIAL.
      zabaputil_cl_util_util_context=>bapi_msg_add_text( EXPORTING iv_text    = `No batch given`
                                                         CHANGING  ct_bapiret = et_bapiret ).
    ELSE.
      LOOP AT lt_split INTO ls_split.
        IF ls_split-charg IS INITIAL OR ls_split-menge < 0.
          zabaputil_cl_util_util_context=>bapi_msg_add_text( EXPORTING iv_text    = `Every part of the split needs a batch and a quantity`
                                                             CHANGING  ct_bapiret = et_bapiret ).
          EXIT.
        ENDIF.
        LOOP AT lt_split TRANSPORTING NO FIELDS WHERE charg = ls_split-charg.
          lv_rspos = lv_rspos + 1.
        ENDLOOP.
        IF lv_rspos > 1.
          zabaputil_cl_util_util_context=>bapi_msg_add_text( EXPORTING iv_text    = |Batch { ls_split-charg } is given twice|
                                                             CHANGING  ct_bapiret = et_bapiret ).
          EXIT.
        ENDIF.
        lv_rspos = 0.
      ENDLOOP.
      IF lv_sum <> ls_resb-bdmng.
        zabaputil_cl_util_util_context=>bapi_msg_add_text(
          EXPORTING iv_text    = |The batches add up to { quan_text( lv_sum ) }, the requirement is { quan_text( ls_resb-bdmng ) } { condense( ls_resb-meins ) }|
          CHANGING  ct_bapiret = et_bapiret ).
      ENDIF.
    ENDIF.

    IF zabaputil_cl_util_util_context=>bapi_check_is_error( et_bapiret ) = abap_false.
      " the next item of the reservation
      lv_rspos = 0.
      LOOP AT ls_pp-t_resb INTO DATA(ls_other) WHERE rsnum = ls_resb-rsnum.
        lv_rspos = nmax( val1 = lv_rspos
                         val2 = CONV i( ls_other-rspos ) ).
      ENDLOOP.
      LOOP AT lt_split INTO ls_split.
        IF sy-tabix = 1.
          ls_pp-t_resb[ lv_index ]-charg = ls_split-charg.
          ls_pp-t_resb[ lv_index ]-bdmng = ls_split-menge.
          ls_pp-t_resb[ lv_index ]-erfmg = ls_split-menge.
          CONTINUE.
        ENDIF.
        lv_rspos = lv_rspos + 1.
        ls_other = ls_resb.
        ls_other-rspos = lv_rspos.
        ls_other-charg = ls_split-charg.
        ls_other-bdmng = ls_split-menge.
        ls_other-erfmg = ls_split-menge.
        CLEAR: ls_other-vmeng, ls_other-xfehl.
        INSERT ls_other INTO TABLE ls_pp-t_resb.
      ENDLOOP.
      zabaputil_cl_bus_mock=>pp_set( is_pp     = ls_pp
                                     iv_commit = iv_commit ).
      zabaputil_cl_util_util_context=>bapi_msg_add_text(
        EXPORTING iv_text    = |Component { condense( ls_resb-matnr ) } of order { lv_order }: { lines( lt_split ) } batch(es) assigned|
                  iv_type    = 'S'
        CHANGING  ct_bapiret = et_bapiret ).
    ENDIF.

    zabaputil_cl_util_util_context=>bapi_finish( CHANGING ct_bapiret  = et_bapiret
                                                          cv_is_error = ev_is_error ).

  ENDMETHOD.

  METHOD zabaputil_if_bus_pp_order~read_hu_receipts.

    CLEAR: et_receipt, ev_is_error, et_bapiret.

    IF it_aufnr IS INITIAL.
      zabaputil_cl_util_util_context=>bapi_msg_add_text( EXPORTING iv_text    = `No order number given`
                                                         CHANGING  ct_bapiret = et_bapiret ).
    ELSE.
      LOOP AT zabaputil_cl_bus_mock=>pp_get( )-t_hu_rec INTO DATA(ls_receipt).
        IF zabaputil_cl_bus_mock=>range_match( iv_value = ls_receipt-aufnr
                                               it_range = it_aufnr ) = abap_true.
          INSERT ls_receipt INTO TABLE et_receipt.
        ENDIF.
      ENDLOOP.
    ENDIF.

    zabaputil_cl_util_util_context=>bapi_finish( CHANGING ct_bapiret  = et_bapiret
                                                          cv_is_error = ev_is_error ).

  ENDMETHOD.

  METHOD zabaputil_if_bus_pp_order~post_hu_receipt.

    DATA ls_receipt TYPE zabaputil_if_bus_pp_order=>ty_s_hu_receipt.
    DATA lv_quan    TYPE p LENGTH 13 DECIMALS 3.
    DATA lv_open    TYPE p LENGTH 13 DECIMALS 3.

    CLEAR: ev_is_error, et_bapiret.

    DATA(ls_pp) = zabaputil_cl_bus_mock=>pp_get( ).
    DATA(lv_order) = zabaputil_cl_bus_mock=>plain( iv_aufnr ).
    DATA(ls_aufk) = order_get( is_pp    = ls_pp
                               iv_aufnr = iv_aufnr ).
    DATA(lv_exidv) = zabaputil_cl_bus_mock=>plain( iv_exidv ).
    lv_quan = iv_quantity.
    READ TABLE ls_pp-t_afpo INTO DATA(ls_afpo) WITH KEY aufnr = ls_aufk-aufnr.
    lv_open = ls_afpo-psmng - ls_afpo-wemng.
    IF lv_open < 0 OR ls_afpo-elikz = abap_true.
      lv_open = 0.
    ENDIF.

    IF ls_aufk IS INITIAL.
      zabaputil_cl_util_util_context=>bapi_msg_add_text( EXPORTING iv_text    = |Production order { lv_order } does not exist|
                                                         CHANGING  ct_bapiret = et_bapiret ).
    ELSEIF ls_aufk-phas2 = abap_true OR ls_aufk-phas3 = abap_true.
      zabaputil_cl_util_util_context=>bapi_msg_add_text( EXPORTING iv_text    = |Order { lv_order } is completed technically|
                                                         CHANGING  ct_bapiret = et_bapiret ).
    ELSEIF ls_aufk-phas1 = abap_false.
      zabaputil_cl_util_util_context=>bapi_msg_add_text( EXPORTING iv_text    = |Order { lv_order } is not released|
                                                         CHANGING  ct_bapiret = et_bapiret ).
    ELSEIF lv_exidv IS INITIAL.
      zabaputil_cl_util_util_context=>bapi_msg_add_text( EXPORTING iv_text    = `No handling unit given`
                                                         CHANGING  ct_bapiret = et_bapiret ).
    ELSEIF lv_quan <= 0.
      zabaputil_cl_util_util_context=>bapi_msg_add_text( EXPORTING iv_text    = `Enter a quantity`
                                                         CHANGING  ct_bapiret = et_bapiret ).
    ELSEIF iv_unit IS NOT INITIAL AND to_upper( condense( |{ iv_unit }| ) ) <> condense( ls_afpo-meins ).
      zabaputil_cl_util_util_context=>bapi_msg_add_text( EXPORTING iv_text    = |Unit { iv_unit } is not the unit of order { lv_order }|
                                                         CHANGING  ct_bapiret = et_bapiret ).
    ELSEIF lv_quan > lv_open.
      zabaputil_cl_util_util_context=>bapi_msg_add_text(
        EXPORTING iv_text    = |Only { quan_text( lv_open ) } { condense( ls_afpo-meins ) } of order { lv_order } are still open|
        CHANGING  ct_bapiret = et_bapiret ).
    ELSE.
      LOOP AT ls_pp-t_hu_rec INTO ls_receipt.
        IF zabaputil_cl_bus_mock=>plain( ls_receipt-exidv ) = lv_exidv.
          zabaputil_cl_util_util_context=>bapi_msg_add_text(
            EXPORTING iv_text    = |Handling unit { lv_exidv } is already received for order { zabaputil_cl_bus_mock=>plain( ls_receipt-aufnr ) }|
            CHANGING  ct_bapiret = et_bapiret ).
          EXIT.
        ENDIF.
      ENDLOOP.
    ENDIF.

    IF zabaputil_cl_util_util_context=>bapi_check_is_error( et_bapiret ) = abap_false.
      CLEAR ls_receipt.
      ls_receipt-exidv = lv_exidv.
      ls_receipt-aufnr = ls_aufk-aufnr.
      ls_receipt-matnr = ls_afpo-matnr.
      ls_receipt-vemng = lv_quan.
      ls_receipt-vemeh = ls_afpo-meins.
      ls_receipt-werks = ls_afpo-pwerk.
      ls_receipt-lgort = COND #( WHEN iv_lgort IS NOT INITIAL THEN to_upper( condense( |{ iv_lgort }| ) ) ELSE ls_afpo-lgort ).
      ls_receipt-budat = COND #( WHEN iv_budat IS NOT INITIAL THEN iv_budat ELSE zabaputil_cl_util_util_context=>time_get_utc_now( )-date ).
      ls_receipt-ernam = zabaputil_cl_util_util_context=>context_get_user_tech( ).
      INSERT ls_receipt INTO TABLE ls_pp-t_hu_rec.
      LOOP AT ls_pp-t_afpo ASSIGNING FIELD-SYMBOL(<ls_afpo>) WHERE aufnr = ls_aufk-aufnr.
        <ls_afpo>-wemng = <ls_afpo>-wemng + lv_quan.
        EXIT.
      ENDLOOP.
      zabaputil_cl_bus_mock=>pp_set( is_pp     = ls_pp
                                     iv_commit = iv_commit ).
      zabaputil_cl_util_util_context=>bapi_msg_add_text(
        EXPORTING iv_text    = |Goods receipt of handling unit { lv_exidv } for order { lv_order } posted: { quan_text( lv_quan ) } { condense( ls_afpo-meins ) }|
                  iv_type    = 'S'
        CHANGING  ct_bapiret = et_bapiret ).
    ENDIF.

    zabaputil_cl_util_util_context=>bapi_finish( CHANGING ct_bapiret  = et_bapiret
                                                          cv_is_error = ev_is_error ).

  ENDMETHOD.

ENDCLASS.
