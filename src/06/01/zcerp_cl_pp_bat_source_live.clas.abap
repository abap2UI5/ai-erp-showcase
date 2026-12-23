"! <p class="shorttext synchronized" lang="en">Batch assignment - business-api</p>
"!
"! Reads through business-api: the order (zabaputil_if_bus_pp_order=>
"! read_list, AUFK, and read_items_list, AFPO), its components
"! (read_components_list, RESB), the texts of the materials
"! (zabaputil_if_bus_mm_mat=>read_texts) and the stock of their batches
"! (read_batch_stock, MCHB). Posts the batches of a component with
"! zabaputil_if_bus_pp_order=>change_component_batch - one call with commit
"! per component, the first batch on the item, every further one a new
"! item (batch split).
"!
"! The shelf life expiration date of a batch (MCH1-VFDAT) is not read:
"! business-api has no method for it yet. Without a system (source=demo, and
"! the unit tests) the same calls are answered by the mock of business-api:
"! the sample orders of plant 1000, the batches of the sealant C-200. Not
"! confirmed on a system.
CLASS zcerp_cl_pp_bat_source_live DEFINITION
  PUBLIC
  FINAL
  CREATE PUBLIC.

  PUBLIC SECTION.
    INTERFACES zcerp_if_pp_bat_source.

  PROTECTED SECTION.
  PRIVATE SECTION.
ENDCLASS.


CLASS zcerp_cl_pp_bat_source_live IMPLEMENTATION.

  METHOD zcerp_if_pp_bat_source~order_read.

    DATA lt_aufnr   TYPE zabaputil_cl_util_util_context=>ty_t_range.
    DATA lt_matnr   TYPE zabaputil_cl_util_util_context=>ty_t_range.
    DATA lt_bapiret TYPE zabaputil_cl_util_util_context=>ty_t_bapiret.
    DATA lv_error   TYPE abap_bool.

    CLEAR: header, components, messages.

    DATA(lv_order) = condense( order ).
    IF lv_order IS INITIAL.
      INSERT `Please enter an order.` INTO TABLE messages.
      RETURN.
    ENDIF.
    INSERT VALUE #( sign = `I` option = `EQ` low = zabaputil_cl_util_util_context=>conv_alpha_in( iv_value  = lv_order
                                                                                                 iv_length = 12 ) ) INTO TABLE lt_aufnr.

    zabaputil_cl_bus_factory=>pp_order( )->read_list( EXPORTING it_aufnr    = lt_aufnr
                                                      IMPORTING et_aufk     = DATA(lt_aufk)
                                                                ev_is_error = lv_error
                                                                et_bapiret  = lt_bapiret ).
    IF lv_error = abap_true.
      messages = zabaputil_cl_util_util_context=>msg_get_texts( lt_bapiret ).
      RETURN.
    ENDIF.
    READ TABLE lt_aufk INTO DATA(ls_aufk) INDEX 1.
    IF sy-subrc <> 0.
      INSERT |Order { lv_order } does not exist.| INTO TABLE messages.
      RETURN.
    ENDIF.
    zabaputil_cl_bus_factory=>pp_order( )->read_items_list( EXPORTING it_aufnr = lt_aufnr
                                                            IMPORTING et_afpo  = DATA(lt_afpo) ).
    DATA(ls_afpo) = VALUE #( lt_afpo[ 1 ] OPTIONAL ).
    header = VALUE #( order     = zabaputil_cl_util_util_context=>conv_alpha_out( ls_aufk-aufnr )
                      material  = condense( ls_afpo-matnr )
                      plant     = ls_aufk-werks
                      quantity  = ls_afpo-psmng
                      unit      = ls_afpo-meins
                      completed = xsdbool( ls_aufk-phas2 = abap_true OR ls_aufk-phas3 = abap_true ) ).

    zabaputil_cl_bus_factory=>pp_order( )->read_components_list( EXPORTING it_aufnr    = lt_aufnr
                                                                 IMPORTING et_resb     = DATA(lt_resb)
                                                                           ev_is_error = lv_error
                                                                           et_bapiret  = lt_bapiret ).
    IF lv_error = abap_true.
      messages = zabaputil_cl_util_util_context=>msg_get_texts( lt_bapiret ).
      RETURN.
    ENDIF.
    DELETE lt_resb WHERE xloek = abap_true.
    SORT lt_resb BY posnr rspos.
    LOOP AT lt_resb INTO DATA(ls_resb).
      INSERT VALUE #( sign = `I` option = `EQ` low = ls_resb-matnr ) INTO TABLE lt_matnr.
    ENDLOOP.
    IF lt_matnr IS NOT INITIAL.
      zabaputil_cl_bus_factory=>mm_mat( )->read_texts( EXPORTING it_matnr = lt_matnr
                                                       IMPORTING et_makt  = DATA(lt_makt) ).
    ENDIF.

    LOOP AT lt_resb INTO ls_resb.
      DATA(lv_rsnum) = zabaputil_cl_util_util_context=>conv_alpha_out( ls_resb-rsnum ).
      DATA(lv_rspos) = zabaputil_cl_util_util_context=>conv_alpha_out( ls_resb-rspos ).
      INSERT VALUE #( item             = |{ lv_rsnum }/{ lv_rspos }|
                      reservation      = lv_rsnum
                      reservation_item = lv_rspos
                      position         = condense( ls_resb-posnr )
                      operation        = ls_resb-vornr
                      material         = condense( ls_resb-matnr )
                      description      = condense( VALUE #( lt_makt[ matnr = ls_resb-matnr ]-maktx OPTIONAL ) )
                      storage_location = condense( ls_resb-lgort )
                      quantity         = ls_resb-bdmng
                      unit             = condense( ls_resb-meins )
                      batch            = condense( ls_resb-charg )
                      withdrawn        = ls_resb-enmng
                      changeable       = xsdbool( ls_resb-enmng = 0 AND header-completed = abap_false ) ) INTO TABLE components.
    ENDLOOP.

  ENDMETHOD.

  METHOD zcerp_if_pp_bat_source~batches_read.

    DATA lt_matnr   TYPE zabaputil_cl_util_util_context=>ty_t_range.
    DATA lt_bapiret TYPE zabaputil_cl_util_util_context=>ty_t_bapiret.
    DATA lv_error   TYPE abap_bool.

    CLEAR: batches, messages.

    LOOP AT materials INTO DATA(lv_material).
      INSERT VALUE #( sign = `I` option = `EQ` low = to_upper( condense( lv_material ) ) ) INTO TABLE lt_matnr.
    ENDLOOP.
    IF lt_matnr IS INITIAL.
      RETURN.
    ENDIF.

    zabaputil_cl_bus_factory=>mm_mat( )->read_batch_stock( EXPORTING it_matnr    = lt_matnr
                                                                     iv_werks    = plant
                                                           IMPORTING et_mchb     = DATA(lt_mchb)
                                                                     ev_is_error = lv_error
                                                                     et_bapiret  = lt_bapiret ).
    IF lv_error = abap_true.
      messages = zabaputil_cl_util_util_context=>msg_get_texts( lt_bapiret ).
      RETURN.
    ENDIF.
    LOOP AT lt_mchb INTO DATA(ls_mchb) WHERE lvorm IS INITIAL.
      INSERT VALUE #( material         = condense( ls_mchb-matnr )
                      storage_location = condense( ls_mchb-lgort )
                      batch            = condense( ls_mchb-charg )
                      unrestricted     = ls_mchb-clabs
                      quality          = ls_mchb-cinsm
                      blocked          = ls_mchb-cspem ) INTO TABLE batches.
    ENDLOOP.

  ENDMETHOD.

  METHOD zcerp_if_pp_bat_source~batches_assign.

    DATA lt_batch   TYPE zabaputil_if_bus_pp_order=>ty_t_batch_split.
    DATA lt_bapiret TYPE zabaputil_cl_util_util_context=>ty_t_bapiret.

    CLEAR: messages, is_error.

    LOOP AT splits INTO DATA(ls_split) WHERE quantity > 0.
      INSERT VALUE #( charg = to_upper( condense( ls_split-batch ) )
                      menge = ls_split-quantity ) INTO TABLE lt_batch.
    ENDLOOP.

    zabaputil_cl_bus_factory=>pp_order( )->change_component_batch(
      EXPORTING iv_aufnr    = zabaputil_cl_util_util_context=>conv_alpha_in( iv_value  = order
                                                                             iv_length = 12 )
                iv_rsnum    = zabaputil_cl_util_util_context=>conv_alpha_in( iv_value  = component-reservation
                                                                             iv_length = 10 )
                iv_rspos    = zabaputil_cl_util_util_context=>conv_alpha_in( iv_value  = component-reservation_item
                                                                             iv_length = 4 )
                it_batch    = lt_batch
                iv_commit   = abap_true
      IMPORTING ev_is_error = is_error
                et_bapiret  = lt_bapiret ).
    messages = zabaputil_cl_util_util_context=>msg_get_texts( lt_bapiret ).

  ENDMETHOD.

ENDCLASS.
