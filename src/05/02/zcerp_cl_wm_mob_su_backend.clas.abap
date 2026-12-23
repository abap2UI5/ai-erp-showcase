"! LE-WM for the process "Move storage unit", reached through
"! business-api only: zabaputil_if_bus_wm_su=>read for the storage unit and
"! its quants, zabaputil_if_bus_wm_su=>move (L_TO_CREATE_MOVE_SU, confirmed
"! at once) to move it. Not confirmed on a system - business-api itself is
"! not.
CLASS zcerp_cl_wm_mob_su_backend DEFINITION
  PUBLIC
  FINAL
  CREATE PUBLIC.

  PUBLIC SECTION.

    INTERFACES zcerp_if_wm_mob_su_backend.

  PROTECTED SECTION.
  PRIVATE SECTION.
ENDCLASS.


CLASS zcerp_cl_wm_mob_su_backend IMPLEMENTATION.

  METHOD zcerp_if_wm_mob_su_backend~read_su.

    CLEAR: es_su, ev_is_error, et_message.

    zabaputil_cl_bus_factory=>wm_su( )->read( EXPORTING iv_lenum    = zcerp_cl_wm_mob_util=>su_number( iv_su )
                                              IMPORTING es_lein     = DATA(ls_lein)
                                                        et_lqua     = DATA(lt_lqua)
                                                        ev_is_error = ev_is_error
                                                        et_bapiret  = DATA(lt_bapiret) ).
    et_message = zabaputil_cl_util_util_context=>msg_get_texts( lt_bapiret ).
    IF ev_is_error = abap_true.
      RETURN.
    ENDIF.
    IF ls_lein IS INITIAL OR condense( ls_lein-lgnum ) <> iv_warehouse.
      ev_is_error = abap_true.
      INSERT |Storage unit { iv_su } does not exist in warehouse number { iv_warehouse }| INTO TABLE et_message.
      RETURN.
    ENDIF.

    es_su = VALUE #( su     = zabaputil_cl_util_util_context=>conv_alpha_out( ls_lein-lenum )
                     type   = condense( ls_lein-lgtyp )
                     bin    = condense( ls_lein-lgpla )
                     moving = xsdbool( ls_lein-skzua IS NOT INITIAL OR ls_lein-skzue IS NOT INITIAL ) ).
    LOOP AT lt_lqua INTO DATA(ls_lqua).
      IF ls_lqua-ausme > 0 OR ls_lqua-einme > 0.
        es_su-moving = abap_true.
      ENDIF.
      INSERT VALUE #( material = zabaputil_cl_util_util_context=>conv_alpha_out( ls_lqua-matnr )
                      batch    = condense( ls_lqua-charg )
                      quantity = zcerp_cl_wm_mob_util=>quantity_text( ls_lqua-gesme )
                      unit     = condense( ls_lqua-meins ) ) INTO TABLE es_su-t_content.
    ENDLOOP.

  ENDMETHOD.

  METHOD zcerp_if_wm_mob_su_backend~move.

    CLEAR: ev_order, ev_is_error, et_message.

    " created and confirmed in one call with one commit: a separate
    " confirmation would leave an open order behind when it fails
    zabaputil_cl_bus_factory=>wm_su( )->move( EXPORTING iv_lenum    = zcerp_cl_wm_mob_util=>su_number( iv_su )
                                                        iv_bwlvs    = iv_movement_type
                                                        iv_nltyp    = iv_dest_type
                                                        iv_nlpla    = iv_dest_bin
                                                        iv_squit    = abap_true
                                                        iv_commit   = abap_true
                                              IMPORTING ev_tanum    = ev_order
                                                        ev_is_error = ev_is_error
                                                        et_bapiret  = DATA(lt_bapiret) ).
    et_message = zabaputil_cl_util_util_context=>msg_get_texts( lt_bapiret ).
    IF ev_is_error = abap_true.
      CLEAR ev_order.
    ENDIF.

  ENDMETHOD.

ENDCLASS.
