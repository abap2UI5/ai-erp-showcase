"! The warehouse for the process "Physical inventory count", reached through
"! business-api only: zabaputil_if_bus_wm_inv=>read_items_list for the items
"! of the bin (LINV), read_list for their documents (LINK) - only the items
"! of an active document count - and count for the posting
"! (L_INV_COUNT_EXT), one call with commit.
"!
"! An item is counted when its status (ISTAT) is no longer N (not counted).
"! With <em>source=demo</em> business-api answers from its sample LE-WM
"! warehouse. Nothing of it has run on an ERP system.
CLASS zcerp_cl_wm_mob_pi_backend DEFINITION
  PUBLIC
  FINAL
  CREATE PUBLIC.

  PUBLIC SECTION.

    INTERFACES zcerp_if_wm_mob_pi_backend.

    CONSTANTS:
      "! the status of an inventory document and its item (ISTAT)
      BEGIN OF c_status,
        not_counted TYPE string VALUE `N`,
      END OF c_status.

  PROTECTED SECTION.
  PRIVATE SECTION.

ENDCLASS.


CLASS zcerp_cl_wm_mob_pi_backend IMPLEMENTATION.

  METHOD zcerp_if_wm_mob_pi_backend~read_items.

    DATA lt_lgnum   TYPE zabaputil_cl_util_util_context=>ty_t_range.
    DATA lt_lgpla   TYPE zabaputil_cl_util_util_context=>ty_t_range.
    DATA lt_ivnum   TYPE zabaputil_cl_util_util_context=>ty_t_range.
    DATA lt_linv    TYPE zabaputil_if_bus_wm_inv=>ty_t_linv.
    DATA lt_link    TYPE zabaputil_if_bus_wm_inv=>ty_t_link.
    DATA lt_bapiret TYPE zabaputil_cl_util_util_context=>ty_t_bapiret.

    CLEAR: et_item, ev_is_error, et_message.

    INSERT VALUE #( sign = `I` option = `EQ` low = to_upper( condense( iv_warehouse ) ) ) INTO TABLE lt_lgnum.
    INSERT VALUE #( sign = `I` option = `EQ` low = to_upper( condense( iv_bin ) ) ) INTO TABLE lt_lgpla.
    zabaputil_cl_bus_factory=>wm_inv( )->read_items_list( EXPORTING it_lgnum    = lt_lgnum
                                                                    it_lgpla    = lt_lgpla
                                                                    iv_max_rows = 500
                                                          IMPORTING et_linv     = lt_linv
                                                                    ev_is_error = ev_is_error
                                                                    et_bapiret  = lt_bapiret ).
    IF ev_is_error = abap_true.
      et_message = zabaputil_cl_util_util_context=>msg_get_texts( lt_bapiret ).
      RETURN.
    ENDIF.
    IF lt_linv IS INITIAL.
      RETURN.
    ENDIF.

    LOOP AT lt_linv INTO DATA(ls_linv).
      IF NOT line_exists( lt_ivnum[ low = ls_linv-ivnum ] ).
        INSERT VALUE #( sign = `I` option = `EQ` low = ls_linv-ivnum ) INTO TABLE lt_ivnum.
      ENDIF.
    ENDLOOP.
    zabaputil_cl_bus_factory=>wm_inv( )->read_list( EXPORTING it_lgnum    = lt_lgnum
                                                              it_ivnum    = lt_ivnum
                                                    IMPORTING et_link     = lt_link
                                                              ev_is_error = ev_is_error
                                                              et_bapiret  = lt_bapiret ).
    IF ev_is_error = abap_true.
      et_message = zabaputil_cl_util_util_context=>msg_get_texts( lt_bapiret ).
      RETURN.
    ENDIF.

    LOOP AT lt_linv INTO ls_linv.
      READ TABLE lt_link INTO DATA(ls_link) WITH KEY ivnum = ls_linv-ivnum.
      " only an active document is counted: not yet cleared (DSTAT)
      IF sy-subrc <> 0 OR ls_link-dstat IS NOT INITIAL.
        CONTINUE.
      ENDIF.
      INSERT VALUE #( document     = zabaputil_cl_util_util_context=>conv_alpha_out( ls_linv-ivnum )
                      item         = zabaputil_cl_util_util_context=>conv_alpha_out( ls_linv-ivpos )
                      storage_type = condense( ls_linv-lgtyp )
                      bin          = condense( ls_linv-lgpla )
                      material     = zabaputil_cl_util_util_context=>conv_alpha_out( ls_linv-matnr )
                      plant        = condense( ls_linv-werks )
                      batch        = condense( ls_linv-charg )
                      category     = condense( ls_linv-bestq )
                      su           = zabaputil_cl_util_util_context=>conv_alpha_out( ls_linv-lenum )
                      book         = ls_linv-gesme
                      unit         = condense( ls_linv-meins )
                      counted      = xsdbool( ls_linv-istat <> c_status-not_counted ) ) INTO TABLE et_item.
    ENDLOOP.

  ENDMETHOD.

  METHOD zcerp_if_wm_mob_pi_backend~count.

    " a row of the count as L_INV_COUNT_EXT takes it - fields of E1LINVX
    TYPES:
      BEGIN OF ty_s_e1linvx,
        lgnum TYPE c LENGTH 3,
        ivnum TYPE c LENGTH 10,
        ivpos TYPE n LENGTH 4,
        matnr TYPE c LENGTH 40,
        werks TYPE c LENGTH 4,
        charg TYPE c LENGTH 10,
        bestq TYPE c LENGTH 1,
        lenum TYPE c LENGTH 20,
        menga TYPE p LENGTH 13 DECIMALS 3,
        altme TYPE c LENGTH 3,
        kznul TYPE c LENGTH 1,
      END OF ty_s_e1linvx.
    DATA lt_count   TYPE STANDARD TABLE OF ty_s_e1linvx WITH EMPTY KEY.
    DATA lt_bapiret TYPE zabaputil_cl_util_util_context=>ty_t_bapiret.

    CLEAR: ev_is_error, et_message.

    INSERT VALUE #( lgnum = to_upper( condense( iv_warehouse ) )
                    ivnum = zabaputil_cl_util_util_context=>conv_alpha_in( iv_value  = is_count-document
                                                                           iv_length = 10 )
                    ivpos = is_count-item
                    matnr = to_upper( is_count-material )
                    werks = is_count-plant
                    charg = is_count-batch
                    bestq = is_count-category
                    lenum = COND #( WHEN is_count-su IS NOT INITIAL
                                    THEN zabaputil_cl_util_util_context=>conv_alpha_in( iv_value  = is_count-su
                                                                                        iv_length = 20 ) )
                    menga = is_count-quantity
                    altme = to_upper( is_count-unit )
                    kznul = is_count-zero ) INTO TABLE lt_count.

    zabaputil_cl_bus_factory=>wm_inv( )->count( EXPORTING it_count    = lt_count
                                                          iv_commit   = abap_true
                                                IMPORTING ev_is_error = ev_is_error
                                                          et_bapiret  = lt_bapiret ).
    et_message = zabaputil_cl_util_util_context=>msg_get_texts( lt_bapiret ).

  ENDMETHOD.

ENDCLASS.
