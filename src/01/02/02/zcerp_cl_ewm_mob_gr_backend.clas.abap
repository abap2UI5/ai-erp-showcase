"! The warehouse for the process "Goods receipt", reached through
"! business-api only: zabaputil_if_bus_ewm_dlv=>read_in_monitor_headers and
"! read_in_monitor_items for the inbound delivery with the quantities
"! received, zabaputil_if_bus_ewm_hu=>read and create for the handling unit,
"! zabaputil_if_bus_ewm_dlv=>post_goods_receipt for the goods receipt and
"! zabaputil_if_bus_ewm_wt=>create_hu for the putaway, confirmed at once.
"! Every posting is one call with its own commit. Nothing of it has run on
"! an ERP system.
CLASS zcerp_cl_ewm_mob_gr_backend DEFINITION
  PUBLIC
  FINAL
  CREATE PUBLIC.

  PUBLIC SECTION.

    INTERFACES zcerp_if_ewm_mob_gr_backend.

  PROTECTED SECTION.
  PRIVATE SECTION.

ENDCLASS.


CLASS zcerp_cl_ewm_mob_gr_backend IMPLEMENTATION.

  METHOD zcerp_if_ewm_mob_gr_backend~read_delivery.

    DATA lt_header  TYPE zabaputil_if_bus_ewm_dlv=>ty_t_whrhead_in.
    DATA lt_item    TYPE zabaputil_if_bus_ewm_dlv=>ty_t_whritem_in.
    DATA lt_range   TYPE zabaputil_cl_util_util_context=>ty_t_range.
    DATA lt_bapiret TYPE zabaputil_cl_util_util_context=>ty_t_bapiret.

    CLEAR: es_delivery, et_item, ev_is_error, et_message.

    DATA(lv_delivery) = to_upper( condense( iv_delivery ) ).
    IF lv_delivery IS INITIAL.
      RETURN.
    ENDIF.
    lt_range = VALUE #( ( sign   = 'I'
                          option = 'EQ'
                          low    = zabaputil_cl_util_util_context=>conv_alpha_in( iv_value  = lv_delivery
                                                                                  iv_length = 35 ) ) ).

    DATA(lo_dlv) = zabaputil_cl_bus_factory=>ewm_dlv( ).
    lo_dlv->read_in_monitor_headers( EXPORTING iv_lgnum    = iv_warehouse
                                               it_docno    = lt_range
                                     IMPORTING et_data     = lt_header
                                               ev_is_error = ev_is_error
                                               et_bapiret  = lt_bapiret ).
    et_message = zabaputil_cl_util_util_context=>msg_get_texts( lt_bapiret ).
    IF ev_is_error = abap_true OR lt_header IS INITIAL.
      RETURN.
    ENDIF.

    DATA(ls_header) = lt_header[ 1 ].
    es_delivery = VALUE #( delivery  = zabaputil_cl_util_util_context=>conv_alpha_out( ls_header-docno )
                           supplier  = condense( ls_header-partyname )
                           door      = condense( ls_header-door )
                           stage_bin = condense( ls_header-lgpla ) ).

    lo_dlv->read_in_monitor_items( EXPORTING iv_lgnum    = iv_warehouse
                                             it_docno    = lt_range
                                   IMPORTING et_data     = lt_item
                                             ev_is_error = ev_is_error
                                             et_bapiret  = lt_bapiret ).
    et_message = zabaputil_cl_util_util_context=>msg_get_texts( lt_bapiret ).
    IF ev_is_error = abap_true.
      CLEAR es_delivery.
      RETURN.
    ENDIF.

    LOOP AT lt_item INTO DATA(ls_item).
      INSERT VALUE #( item     = zabaputil_cl_util_util_context=>conv_alpha_out( ls_item-itemno )
                      product  = zabaputil_cl_util_util_context=>conv_alpha_out( ls_item-productno )
                      batch    = condense( ls_item-batchno )
                      quantity = ls_item-qty
                      received = ls_item-qty_gr
                      unit     = condense( ls_item-uom ) ) INTO TABLE et_item.
    ENDLOOP.

  ENDMETHOD.

  METHOD zcerp_if_ewm_mob_gr_backend~read_hu.

    DATA ls_header  TYPE zabaputil_if_bus_ewm_hu=>ty_s_huhdr.
    DATA lt_bapiret TYPE zabaputil_cl_util_util_context=>ty_t_bapiret.

    CLEAR: ev_exists, ev_bin, ev_is_error, et_message.

    zabaputil_cl_bus_factory=>ewm_hu( )->read( EXPORTING iv_lgnum    = iv_warehouse
                                                         iv_huident  = iv_hu
                                               IMPORTING es_header   = ls_header
                                                         ev_is_error = ev_is_error
                                                         et_bapiret  = lt_bapiret ).
    " "not found" is an initial header - for a new label that is the answer
    IF ls_header IS INITIAL.
      CLEAR ev_is_error.
      RETURN.
    ENDIF.
    et_message = zabaputil_cl_util_util_context=>msg_get_texts( lt_bapiret ).
    IF ev_is_error = abap_true.
      RETURN.
    ENDIF.
    ev_exists = abap_true.
    ev_bin    = condense( ls_header-lgpla ).

  ENDMETHOD.

  METHOD zcerp_if_ewm_mob_gr_backend~create_hu.

    DATA lt_bapiret TYPE zabaputil_cl_util_util_context=>ty_t_bapiret.

    CLEAR: ev_is_error, et_message.

    zabaputil_cl_bus_factory=>ewm_hu( )->create( EXPORTING iv_lgnum    = iv_warehouse
                                                           iv_pmat     = iv_packaging_material
                                                           iv_huident  = iv_hu
                                                           iv_lgpla    = iv_bin
                                                           iv_commit   = abap_true
                                                 IMPORTING ev_is_error = ev_is_error
                                                           et_bapiret  = lt_bapiret ).
    IF ev_is_error = abap_true.
      et_message = zabaputil_cl_util_util_context=>msg_get_texts( lt_bapiret ).
    ENDIF.

  ENDMETHOD.

  METHOD zcerp_if_ewm_mob_gr_backend~receive.

    DATA lt_bapiret TYPE zabaputil_cl_util_util_context=>ty_t_bapiret.

    CLEAR: ev_is_error, et_message.

    DATA(lt_item) = VALUE zabaputil_if_bus_ewm_dlv=>ty_t_gr_item(
                        ( itemno  = condense( is_receipt-item )
                          qty     = is_receipt-quantity
                          uom     = to_upper( is_receipt-unit )
                          batchno = to_upper( is_receipt-batch )
                          huident = zabaputil_cl_util_util_context=>conv_alpha_in( iv_value  = condense( is_receipt-hu )
                                                                                   iv_length = 20 ) ) ).
    zabaputil_cl_bus_factory=>ewm_dlv( )->post_goods_receipt(
      EXPORTING iv_lgnum    = iv_warehouse
                iv_docno    = zabaputil_cl_util_util_context=>conv_alpha_in( iv_value  = iv_delivery
                                                                             iv_length = 35 )
                it_item     = lt_item
                iv_commit   = abap_true
      IMPORTING ev_is_error = ev_is_error
                et_bapiret  = lt_bapiret ).
    IF ev_is_error = abap_true.
      et_message = zabaputil_cl_util_util_context=>msg_get_texts( lt_bapiret ).
    ENDIF.

  ENDMETHOD.

  METHOD zcerp_if_ewm_mob_gr_backend~put_away.

    DATA lt_bapiret TYPE zabaputil_cl_util_util_context=>ty_t_bapiret.

    CLEAR: ev_task, ev_is_error, et_message.

    " created and confirmed in one call with one commit
    zabaputil_cl_bus_factory=>ewm_wt( )->create_hu( EXPORTING iv_lgnum    = iv_warehouse
                                                              iv_huident  = iv_hu
                                                              iv_procty   = iv_process_type
                                                              iv_nlpla    = iv_bin
                                                              iv_squit    = abap_true
                                                              iv_commit   = abap_true
                                                    IMPORTING ev_tanum    = ev_task
                                                              ev_is_error = ev_is_error
                                                              et_bapiret  = lt_bapiret ).
    IF ev_is_error = abap_true.
      CLEAR ev_task.
      et_message = zabaputil_cl_util_util_context=>msg_get_texts( lt_bapiret ).
    ELSE.
      ev_task = zabaputil_cl_util_util_context=>conv_alpha_out( ev_task ).
    ENDIF.

  ENDMETHOD.

ENDCLASS.
