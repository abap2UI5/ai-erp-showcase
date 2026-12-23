"! LE-WM for the process "Confirm transfer order", reached through
"! business-api only: zabaputil_if_bus_wm_to=>read_list (KQUIT initial) for
"! the open orders, =>read for an order and its items, =>confirm_item
"! (L_TO_CONFIRM, one item) to confirm. Not confirmed on a system -
"! business-api itself is not.
CLASS zcerp_cl_wm_mob_to_backend DEFINITION
  PUBLIC
  FINAL
  CREATE PUBLIC.

  PUBLIC SECTION.

    INTERFACES zcerp_if_wm_mob_to_backend.

  PROTECTED SECTION.
  PRIVATE SECTION.

    " the transfer order number as the database has it
    METHODS order_number
      IMPORTING
        iv_order      TYPE string
      RETURNING
        VALUE(result) TYPE string.

ENDCLASS.


CLASS zcerp_cl_wm_mob_to_backend IMPLEMENTATION.

  METHOD zcerp_if_wm_mob_to_backend~read_open_orders.

    CLEAR: et_order, ev_is_error, et_message.

    zabaputil_cl_bus_factory=>wm_to( )->read_list(
      EXPORTING it_lgnum    = VALUE zabaputil_cl_util_util_context=>ty_t_range( ( sign = 'I' option = 'EQ' low = iv_warehouse ) )
                it_kquit    = VALUE zabaputil_cl_util_util_context=>ty_t_range( ( sign = 'I' option = 'EQ' low = `` ) )
      IMPORTING et_ltak     = DATA(lt_ltak)
                ev_is_error = ev_is_error
                et_bapiret  = DATA(lt_bapiret) ).
    et_message = zabaputil_cl_util_util_context=>msg_get_texts( lt_bapiret ).
    IF ev_is_error = abap_true.
      RETURN.
    ENDIF.

    SORT lt_ltak BY bdatu bzeit tanum.
    LOOP AT lt_ltak INTO DATA(ls_ltak).
      INSERT zabaputil_cl_util_util_context=>conv_alpha_out( ls_ltak-tanum ) INTO TABLE et_order.
    ENDLOOP.

  ENDMETHOD.

  METHOD zcerp_if_wm_mob_to_backend~read_order.

    DATA(lv_order) = condense( iv_order ).
    IF lv_order IS INITIAL OR strlen( lv_order ) > 10 OR lv_order CN `0123456789`.
      RETURN.
    ENDIF.

    zabaputil_cl_bus_factory=>wm_to( )->read( EXPORTING iv_lgnum    = iv_warehouse
                                                        iv_tanum    = order_number( lv_order )
                                              IMPORTING es_ltak     = DATA(ls_ltak)
                                                        et_ltap     = DATA(lt_ltap)
                                                        ev_is_error = DATA(lv_is_error) ).
    IF lv_is_error = abap_true OR ls_ltak IS INITIAL.
      RETURN.
    ENDIF.

    result = VALUE #( found         = abap_true
                      order         = zabaputil_cl_util_util_context=>conv_alpha_out( ls_ltak-tanum )
                      movement_type = zabaputil_cl_util_util_context=>conv_alpha_out( ls_ltak-bwlvs ) ).
    SORT lt_ltap BY tapos.
    LOOP AT lt_ltap INTO DATA(ls_ltap).
      INSERT VALUE #( item        = zabaputil_cl_util_util_context=>conv_alpha_out( ls_ltap-tapos )
                      material    = zabaputil_cl_util_util_context=>conv_alpha_out( ls_ltap-matnr )
                      batch       = condense( ls_ltap-charg )
                      quantity    = zcerp_cl_wm_mob_util=>quantity_text( ls_ltap-vsolm )
                      unit        = condense( ls_ltap-meins )
                      source_type = condense( ls_ltap-vltyp )
                      source_bin  = condense( ls_ltap-vlpla )
                      source_su   = zabaputil_cl_util_util_context=>conv_alpha_out( ls_ltap-vlenr )
                      dest_type   = condense( ls_ltap-nltyp )
                      dest_bin    = condense( ls_ltap-nlpla )
                      open        = xsdbool( ls_ltap-pquit IS INITIAL AND ls_ltap-vorga <> 'ST' ) ) INTO TABLE result-t_item.
    ENDLOOP.

  ENDMETHOD.

  METHOD zcerp_if_wm_mob_to_backend~confirm_item.

    CLEAR: ev_is_error, et_message.

    zabaputil_cl_bus_factory=>wm_to( )->confirm_item( EXPORTING iv_lgnum    = iv_warehouse
                                                                iv_tanum    = order_number( iv_order )
                                                                iv_tapos    = zabaputil_cl_util_util_context=>conv_alpha_in( iv_value  = iv_item
                                                                                                                             iv_length = 4 )
                                                                iv_menge    = iv_quantity
                                                                iv_nlpla    = iv_dest_bin
                                                                iv_commit   = abap_true
                                                      IMPORTING ev_is_error = ev_is_error
                                                                et_bapiret  = DATA(lt_bapiret) ).
    et_message = zabaputil_cl_util_util_context=>msg_get_texts( lt_bapiret ).

  ENDMETHOD.

  METHOD order_number.

    result = zabaputil_cl_util_util_context=>conv_alpha_in( iv_value  = condense( iv_order )
                                                            iv_length = 10 ).

  ENDMETHOD.

ENDCLASS.
