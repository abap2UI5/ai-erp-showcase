"! The warehouse for the process "Posting change", reached through
"! business-api only: zabaputil_if_bus_wm_stock=>read_list for the quants
"! (LQUA), zabaputil_if_bus_mm_gmvt=>transfer_stock_type for the posting in
"! inventory management (321 / 322 / 343 / 344, BAPI_GOODSMVT_CREATE) and
"! zabaputil_if_bus_wm_to=>create for the transfer order of the posting
"! change on the same bin (L_TO_CREATE_SINGLE). Each is one call with its
"! own commit: the modules of LE-WM do not share a LUW with another
"! posting.
"!
"! With <em>source=demo</em> business-api answers from its sample LE-WM
"! warehouse. Nothing of it has run on an ERP system - whether
"! L_TO_CREATE_SINGLE takes the posting change with source and destination
"! on the same bin, or the posting change notice of the goods movement
"! wants its own module, is to be checked there.
CLASS zcerp_cl_wm_mob_chg_backend DEFINITION
  PUBLIC
  FINAL
  CREATE PUBLIC.

  PUBLIC SECTION.

    INTERFACES zcerp_if_wm_mob_chg_backend.

  PROTECTED SECTION.
  PRIVATE SECTION.

ENDCLASS.


CLASS zcerp_cl_wm_mob_chg_backend IMPLEMENTATION.

  METHOD zcerp_if_wm_mob_chg_backend~read_quants.

    DATA lt_lgnum   TYPE zabaputil_cl_util_util_context=>ty_t_range.
    DATA lt_lgpla   TYPE zabaputil_cl_util_util_context=>ty_t_range.
    DATA lt_matnr   TYPE zabaputil_cl_util_util_context=>ty_t_range.
    DATA lt_lqua    TYPE zabaputil_if_bus_wm_stock=>ty_t_lqua.
    DATA lt_bapiret TYPE zabaputil_cl_util_util_context=>ty_t_bapiret.

    CLEAR: et_quant, ev_is_error, et_message.

    INSERT VALUE #( sign = `I` option = `EQ` low = to_upper( condense( iv_warehouse ) ) ) INTO TABLE lt_lgnum.
    INSERT VALUE #( sign = `I` option = `EQ` low = to_upper( condense( iv_bin ) ) ) INTO TABLE lt_lgpla.
    IF iv_material IS NOT INITIAL.
      DATA(lv_material) = to_upper( condense( iv_material ) ).
      INSERT VALUE #( sign = `I` option = `EQ` low = lv_material ) INTO TABLE lt_matnr.
      DATA(lv_internal) = zabaputil_cl_util_util_context=>conv_alpha_in( iv_value  = lv_material
                                                                         iv_length = 18 ).
      IF lv_internal <> lv_material.
        INSERT VALUE #( sign = `I` option = `EQ` low = lv_internal ) INTO TABLE lt_matnr.
      ENDIF.
    ENDIF.

    zabaputil_cl_bus_factory=>wm_stock( )->read_list( EXPORTING it_lgnum    = lt_lgnum
                                                                it_lgpla    = lt_lgpla
                                                                it_matnr    = lt_matnr
                                                                iv_max_rows = 500
                                                      IMPORTING et_lqua     = lt_lqua
                                                                ev_is_error = ev_is_error
                                                                et_bapiret  = lt_bapiret ).
    IF ev_is_error = abap_true.
      et_message = zabaputil_cl_util_util_context=>msg_get_texts( lt_bapiret ).
      RETURN.
    ENDIF.

    LOOP AT lt_lqua INTO DATA(ls_lqua).
      INSERT VALUE #( storage_type     = condense( ls_lqua-lgtyp )
                      bin              = condense( ls_lqua-lgpla )
                      su               = zabaputil_cl_util_util_context=>conv_alpha_out( ls_lqua-lenum )
                      material         = zabaputil_cl_util_util_context=>conv_alpha_out( ls_lqua-matnr )
                      plant            = condense( ls_lqua-werks )
                      storage_location = condense( ls_lqua-lgort )
                      batch            = condense( ls_lqua-charg )
                      category         = condense( ls_lqua-bestq )
                      available        = ls_lqua-verme
                      unit             = condense( ls_lqua-meins ) ) INTO TABLE et_quant.
    ENDLOOP.

  ENDMETHOD.

  METHOD zcerp_if_wm_mob_chg_backend~transfer.

    DATA lt_bapiret TYPE zabaputil_cl_util_util_context=>ty_t_bapiret.
    DATA lv_mjahr   TYPE string.
    DATA lv_error   TYPE abap_bool.

    CLEAR: ev_document, ev_transfer_order, ev_is_error, et_message.

    DATA(ls_quant) = is_transfer-s_quant.
    DATA(lv_material) = zabaputil_cl_util_util_context=>conv_alpha_in( iv_value  = to_upper( ls_quant-material )
                                                                       iv_length = 18 ).

    zabaputil_cl_bus_factory=>mm_gmvt( )->transfer_stock_type( EXPORTING iv_bwart    = is_transfer-movement_type
                                                                         iv_matnr    = lv_material
                                                                         iv_werks    = ls_quant-plant
                                                                         iv_lgort    = ls_quant-storage_location
                                                                         iv_menge    = is_transfer-quantity
                                                                         iv_meins    = ls_quant-unit
                                                                         iv_charg    = ls_quant-batch
                                                                         iv_commit   = abap_true
                                                               IMPORTING ev_mblnr    = ev_document
                                                                         ev_mjahr    = lv_mjahr
                                                                         ev_is_error = ev_is_error
                                                                         et_bapiret  = lt_bapiret ).
    IF ev_is_error = abap_true.
      CLEAR ev_document.
      et_message = zabaputil_cl_util_util_context=>msg_get_texts( lt_bapiret ).
      RETURN.
    ENDIF.

    " the quant follows on its bin: source and destination are the same
    zabaputil_cl_bus_factory=>wm_to( )->create( EXPORTING iv_lgnum    = to_upper( condense( iv_warehouse ) )
                                                          iv_bwlvs    = is_transfer-movement_type
                                                          iv_matnr    = lv_material
                                                          iv_werks    = ls_quant-plant
                                                          iv_lgort    = ls_quant-storage_location
                                                          iv_charg    = ls_quant-batch
                                                          iv_anfme    = is_transfer-quantity
                                                          iv_altme    = ls_quant-unit
                                                          iv_vltyp    = ls_quant-storage_type
                                                          iv_vlpla    = ls_quant-bin
                                                          iv_nltyp    = ls_quant-storage_type
                                                          iv_nlpla    = ls_quant-bin
                                                          iv_squit    = abap_true
                                                          iv_commit   = abap_true
                                                IMPORTING ev_tanum    = ev_transfer_order
                                                          ev_is_error = lv_error
                                                          et_bapiret  = lt_bapiret ).
    IF lv_error = abap_true.
      " the goods movement stands: the posting change notice waits in the warehouse
      CLEAR ev_transfer_order.
      et_message = zabaputil_cl_util_util_context=>msg_get_texts( lt_bapiret ).
      RETURN.
    ENDIF.
    ev_transfer_order = zabaputil_cl_util_util_context=>conv_alpha_out( ev_transfer_order ).

  ENDMETHOD.

ENDCLASS.
