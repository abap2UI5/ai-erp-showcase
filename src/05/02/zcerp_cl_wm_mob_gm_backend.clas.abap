"! Inventory management and LE-WM for the process "Goods receipt and
"! goods issue", reached through business-api only: mm_mat=>read (base
"! unit), mm_po=>read, sd_dlv=>read, wm_stock=>read_list (stock of a
"! material), mm_gmvt=>create (GM code 01 with 101 for the goods receipt of
"! a purchase order, GM code 03 with 201 for the goods issue to a cost
"! center), wm_to=>create (L_TO_CREATE_SINGLE) and
"! wm_to=>create_from_delivery (L_TO_CREATE_DN). Not confirmed on a system -
"! business-api itself is not.
CLASS zcerp_cl_wm_mob_gm_backend DEFINITION
  PUBLIC
  FINAL
  CREATE PUBLIC.

  PUBLIC SECTION.

    INTERFACES zcerp_if_wm_mob_gm_backend.

  PROTECTED SECTION.
  PRIVATE SECTION.

    TYPES:
      " one item of BAPI_GOODSMVT_CREATE, as far as it is filled here
      BEGIN OF ty_s_gm_item,
        material   TYPE c LENGTH 40,
        plant      TYPE c LENGTH 4,
        stge_loc   TYPE c LENGTH 4,
        batch      TYPE c LENGTH 10,
        move_type  TYPE c LENGTH 3,
        entry_qnt  TYPE p LENGTH 13 DECIMALS 3,
        entry_uom  TYPE c LENGTH 3,
        costcenter TYPE c LENGTH 10,
        po_number  TYPE c LENGTH 10,
        po_item    TYPE n LENGTH 5,
        mvt_ind    TYPE c LENGTH 1,
      END OF ty_s_gm_item.
    TYPES ty_t_gm_item TYPE STANDARD TABLE OF ty_s_gm_item WITH EMPTY KEY.

    METHODS goods_movement
      IMPORTING
        iv_code     TYPE clike
        is_item     TYPE ty_s_gm_item
      EXPORTING
        ev_document TYPE string
        ev_is_error TYPE abap_bool
        et_message  TYPE string_table.

ENDCLASS.


CLASS zcerp_cl_wm_mob_gm_backend IMPLEMENTATION.

  METHOD zcerp_if_wm_mob_gm_backend~read_unit.

    zabaputil_cl_bus_factory=>mm_mat( )->read( EXPORTING iv_matnr    = to_upper( condense( iv_material ) )
                                               IMPORTING es_mara     = DATA(ls_mara)
                                                         ev_is_error = DATA(lv_is_error) ).
    IF lv_is_error = abap_false.
      result = condense( ls_mara-meins ).
    ENDIF.

  ENDMETHOD.

  METHOD zcerp_if_wm_mob_gm_backend~read_purchase_order.

    DATA(lv_order) = condense( iv_order ).
    IF lv_order IS INITIAL OR strlen( lv_order ) > 10 OR lv_order CN `0123456789`.
      RETURN.
    ENDIF.

    zabaputil_cl_bus_factory=>mm_po( )->read( EXPORTING iv_ebeln    = zabaputil_cl_util_util_context=>conv_alpha_in( lv_order )
                                              IMPORTING et_item     = DATA(lt_item)
                                                        ev_is_error = DATA(lv_is_error) ).
    IF lv_is_error = abap_true OR lt_item IS INITIAL.
      RETURN.
    ENDIF.

    result = VALUE #( found    = abap_true
                      document = zabaputil_cl_util_util_context=>conv_alpha_out( lv_order ) ).
    LOOP AT lt_item INTO DATA(ls_item).
      INSERT VALUE #( item     = zabaputil_cl_util_util_context=>conv_alpha_out( ls_item-po_item )
                      material = zabaputil_cl_util_util_context=>conv_alpha_out(
                                     COND #( WHEN ls_item-material_long IS NOT INITIAL THEN ls_item-material_long ELSE ls_item-material ) )
                      plant    = condense( ls_item-plant )
                      quantity = zcerp_cl_wm_mob_util=>quantity_text( ls_item-quantity )
                      unit     = condense( ls_item-po_unit )
                      closed   = xsdbool( ls_item-no_more_gr IS NOT INITIAL OR ls_item-delete_ind IS NOT INITIAL ) )
             INTO TABLE result-t_item.
    ENDLOOP.

  ENDMETHOD.

  METHOD zcerp_if_wm_mob_gm_backend~read_delivery.

    DATA(lv_delivery) = condense( iv_delivery ).
    IF lv_delivery IS INITIAL OR strlen( lv_delivery ) > 10 OR lv_delivery CN `0123456789`.
      RETURN.
    ENDIF.

    zabaputil_cl_bus_factory=>sd_dlv( )->read( EXPORTING iv_vbeln    = zabaputil_cl_util_util_context=>conv_alpha_in( lv_delivery )
                                               IMPORTING es_likp     = DATA(ls_likp)
                                                         et_lips     = DATA(lt_lips)
                                                         ev_is_error = DATA(lv_is_error) ).
    IF lv_is_error = abap_true OR ls_likp IS INITIAL.
      RETURN.
    ENDIF.

    result = VALUE #( found    = abap_true
                      document = zabaputil_cl_util_util_context=>conv_alpha_out( lv_delivery ) ).
    LOOP AT lt_lips INTO DATA(ls_lips).
      INSERT VALUE #( item     = zabaputil_cl_util_util_context=>conv_alpha_out( ls_lips-posnr )
                      material = zabaputil_cl_util_util_context=>conv_alpha_out( ls_lips-matnr )
                      plant    = condense( ls_lips-werks )
                      quantity = zcerp_cl_wm_mob_util=>quantity_text( ls_lips-lfimg )
                      unit     = condense( ls_lips-vrkme )
                      closed   = xsdbool( ls_lips-kosta = 'C' ) ) INTO TABLE result-t_item.
    ENDLOOP.

  ENDMETHOD.

  METHOD zcerp_if_wm_mob_gm_backend~read_stock.

    zabaputil_cl_bus_factory=>wm_stock( )->read_list(
      EXPORTING it_lgnum = VALUE zabaputil_cl_util_util_context=>ty_t_range( ( sign = 'I' option = 'EQ' low = iv_warehouse ) )
                it_matnr = VALUE zabaputil_cl_util_util_context=>ty_t_range( ( sign = 'I' option = 'EQ' low = to_upper( condense( iv_material ) ) ) )
      IMPORTING et_lqua  = DATA(lt_lqua) ).

    SORT lt_lqua BY wdatu lqnum.
    LOOP AT lt_lqua INTO DATA(ls_lqua)
         WHERE bestq IS INITIAL AND verme > 0.
      IF ls_lqua-lgtyp(1) = '9'.
        CONTINUE.
      ENDIF.
      INSERT VALUE #( type     = condense( ls_lqua-lgtyp )
                      bin      = condense( ls_lqua-lgpla )
                      batch    = condense( ls_lqua-charg )
                      quantity = zcerp_cl_wm_mob_util=>quantity_text( ls_lqua-verme )
                      unit     = condense( ls_lqua-meins ) ) INTO TABLE result.
    ENDLOOP.

  ENDMETHOD.

  METHOD zcerp_if_wm_mob_gm_backend~post_goods_receipt.

    goods_movement( EXPORTING iv_code     = zabaputil_if_bus_mm_gmvt=>cs_code-goods_receipt_po
                              is_item     = VALUE #( material  = to_upper( iv_material )
                                                     plant     = iv_plant
                                                     stge_loc  = iv_storage_location
                                                     move_type = '101'
                                                     mvt_ind   = 'B'
                                                     entry_qnt = iv_quantity
                                                     entry_uom = iv_unit
                                                     po_number = zabaputil_cl_util_util_context=>conv_alpha_in( iv_order )
                                                     po_item   = iv_item )
                    IMPORTING ev_document = ev_document
                              ev_is_error = ev_is_error
                              et_message  = et_message ).

  ENDMETHOD.

  METHOD zcerp_if_wm_mob_gm_backend~post_goods_issue.

    goods_movement( EXPORTING iv_code     = zabaputil_if_bus_mm_gmvt=>cs_code-goods_issue
                              is_item     = VALUE #( material   = to_upper( iv_material )
                                                     plant      = iv_plant
                                                     stge_loc   = iv_storage_location
                                                     batch      = iv_batch
                                                     move_type  = '201'
                                                     entry_qnt  = iv_quantity
                                                     entry_uom  = iv_unit
                                                     costcenter = zabaputil_cl_util_util_context=>conv_alpha_in( to_upper( iv_cost_center ) ) )
                    IMPORTING ev_document = ev_document
                              ev_is_error = ev_is_error
                              et_message  = et_message ).

  ENDMETHOD.

  METHOD goods_movement.

    CLEAR: ev_document, ev_is_error, et_message.

    zabaputil_cl_bus_factory=>mm_gmvt( )->create( EXPORTING iv_code     = iv_code
                                                            it_item     = VALUE ty_t_gm_item( ( is_item ) )
                                                            iv_commit   = abap_true
                                                  IMPORTING ev_mblnr    = ev_document
                                                            ev_is_error = ev_is_error
                                                            et_bapiret  = DATA(lt_bapiret) ).
    et_message = zabaputil_cl_util_util_context=>msg_get_texts( lt_bapiret ).
    IF ev_is_error = abap_true.
      CLEAR ev_document.
    ENDIF.

  ENDMETHOD.

  METHOD zcerp_if_wm_mob_gm_backend~create_order.

    CLEAR: ev_order, ev_dest, ev_is_error, et_message.

    zabaputil_cl_bus_factory=>wm_to( )->create( EXPORTING iv_lgnum    = iv_warehouse
                                                          iv_bwlvs    = is_order-movement_type
                                                          iv_matnr    = to_upper( is_order-material )
                                                          iv_werks    = is_order-plant
                                                          iv_lgort    = is_order-storage_location
                                                          iv_charg    = is_order-batch
                                                          iv_anfme    = is_order-quantity
                                                          iv_altme    = is_order-unit
                                                          iv_vltyp    = is_order-source_type
                                                          iv_vlpla    = is_order-source_bin
                                                          iv_nltyp    = is_order-dest_type
                                                          iv_nlpla    = is_order-dest_bin
                                                          iv_squit    = is_order-confirm
                                                          iv_commit   = abap_true
                                                IMPORTING ev_tanum    = ev_order
                                                          ev_is_error = ev_is_error
                                                          et_bapiret  = DATA(lt_bapiret) ).
    et_message = zabaputil_cl_util_util_context=>msg_get_texts( lt_bapiret ).
    IF ev_is_error = abap_true.
      CLEAR ev_order.
      RETURN.
    ENDIF.

    " where the strategy put it
    zabaputil_cl_bus_factory=>wm_to( )->read( EXPORTING iv_lgnum = iv_warehouse
                                                        iv_tanum = zabaputil_cl_util_util_context=>conv_alpha_in( ev_order )
                                              IMPORTING et_ltap  = DATA(lt_ltap) ).
    IF lt_ltap IS NOT INITIAL.
      DATA(ls_ltap) = lt_ltap[ 1 ].
      ev_dest = |{ condense( ls_ltap-nltyp ) }/{ condense( ls_ltap-nlpla ) }|.
    ENDIF.
    ev_order = zabaputil_cl_util_util_context=>conv_alpha_out( ev_order ).

  ENDMETHOD.

  METHOD zcerp_if_wm_mob_gm_backend~create_delivery_order.

    CLEAR: ev_order, ev_is_error, et_message.

    zabaputil_cl_bus_factory=>wm_to( )->create_from_delivery(
      EXPORTING iv_lgnum    = iv_warehouse
                iv_vbeln    = zabaputil_cl_util_util_context=>conv_alpha_in( iv_delivery )
                iv_commit   = abap_true
      IMPORTING ev_tanum    = ev_order
                ev_is_error = ev_is_error
                et_bapiret  = DATA(lt_bapiret) ).
    et_message = zabaputil_cl_util_util_context=>msg_get_texts( lt_bapiret ).
    IF ev_is_error = abap_true.
      CLEAR ev_order.
    ELSE.
      ev_order = zabaputil_cl_util_util_context=>conv_alpha_out( ev_order ).
    ENDIF.

  ENDMETHOD.

ENDCLASS.
