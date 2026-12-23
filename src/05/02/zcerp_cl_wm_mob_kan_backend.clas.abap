"! The system for the process "Kanban", reached through business-api only:
"! zabaputil_if_bus_pp_kanban=>read_list for the container (PKPS),
"! read_cycles_list for its control cycle (PKHD) and set_status for the
"! posting (BAPI_KANBAN_CHANGESTATUS), one call with commit.
"!
"! With <em>source=demo</em> business-api answers from its mock: the four
"! control cycles of plant 1000 and their containers 10001 to 10014.
"! Nothing of it has run on an ERP system.
CLASS zcerp_cl_wm_mob_kan_backend DEFINITION
  PUBLIC
  FINAL
  CREATE PUBLIC.

  PUBLIC SECTION.

    INTERFACES zcerp_if_wm_mob_kan_backend.

  PROTECTED SECTION.
  PRIVATE SECTION.

ENDCLASS.


CLASS zcerp_cl_wm_mob_kan_backend IMPLEMENTATION.

  METHOD zcerp_if_wm_mob_kan_backend~read_container.

    DATA lt_pkkey   TYPE zabaputil_cl_util_util_context=>ty_t_range.
    DATA lt_pknum   TYPE zabaputil_cl_util_util_context=>ty_t_range.
    DATA lt_pkps    TYPE zabaputil_if_bus_pp_kanban=>ty_t_pkps.
    DATA lt_pkhd    TYPE zabaputil_if_bus_pp_kanban=>ty_t_pkhd.
    DATA lt_bapiret TYPE zabaputil_cl_util_util_context=>ty_t_bapiret.

    CLEAR: ev_found, es_container, ev_is_error, et_message.

    DATA(lv_kanban) = condense( iv_kanban ).
    IF lv_kanban IS INITIAL OR lv_kanban CN `0123456789` OR strlen( lv_kanban ) > 10.
      " a kanban id is a number of at most ten digits: nothing else exists
      RETURN.
    ENDIF.

    INSERT VALUE #( sign   = `I`
                    option = `EQ`
                    low    = zabaputil_cl_util_util_context=>conv_alpha_in( iv_value  = lv_kanban
                                                                            iv_length = 10 ) ) INTO TABLE lt_pkkey.
    zabaputil_cl_bus_factory=>pp_kanban( )->read_list( EXPORTING it_pkkey    = lt_pkkey
                                                                 iv_max_rows = 1
                                                       IMPORTING et_pkps     = lt_pkps
                                                                 ev_is_error = ev_is_error
                                                                 et_bapiret  = lt_bapiret ).
    IF ev_is_error = abap_true.
      et_message = zabaputil_cl_util_util_context=>msg_get_texts( lt_bapiret ).
      RETURN.
    ENDIF.
    READ TABLE lt_pkps INTO DATA(ls_pkps) INDEX 1.
    IF sy-subrc <> 0.
      RETURN.
    ENDIF.

    INSERT VALUE #( sign   = `I`
                    option = `EQ`
                    low    = ls_pkps-pknum ) INTO TABLE lt_pknum.
    zabaputil_cl_bus_factory=>pp_kanban( )->read_cycles_list( EXPORTING it_pknum    = lt_pknum
                                                                        iv_max_rows = 1
                                                              IMPORTING et_pkhd     = lt_pkhd
                                                                        ev_is_error = ev_is_error
                                                                        et_bapiret  = lt_bapiret ).
    IF ev_is_error = abap_true.
      et_message = zabaputil_cl_util_util_context=>msg_get_texts( lt_bapiret ).
      RETURN.
    ENDIF.
    READ TABLE lt_pkhd INTO DATA(ls_pkhd) INDEX 1.
    IF sy-subrc <> 0.
      CLEAR ls_pkhd.
    ENDIF.

    ev_found = abap_true.
    es_container = VALUE #( kanban        = zabaputil_cl_util_util_context=>conv_alpha_out( ls_pkps-pkkey )
                            control_cycle = zabaputil_cl_util_util_context=>conv_alpha_out( ls_pkps-pknum )
                            position      = zabaputil_cl_util_util_context=>conv_alpha_out( ls_pkps-pkpos )
                            status        = condense( ls_pkps-pkbst )
                            material      = zabaputil_cl_util_util_context=>conv_alpha_out( ls_pkhd-matnr )
                            plant         = condense( ls_pkhd-werks )
                            supply_area   = condense( ls_pkhd-prvbe )
                            quantity      = ls_pkhd-behmg
                            unit          = condense( ls_pkhd-meins )
                            container     = condense( ls_pkhd-pkbht ) ).

  ENDMETHOD.

  METHOD zcerp_if_wm_mob_kan_backend~set_status.

    DATA lt_result  TYPE zabaputil_if_bus_pp_kanban=>ty_t_result.
    DATA lt_bapiret TYPE zabaputil_cl_util_util_context=>ty_t_bapiret.

    CLEAR: es_result, ev_is_error, et_message.

    DATA(lv_kanban) = zabaputil_cl_util_util_context=>conv_alpha_in( iv_value  = condense( iv_kanban )
                                                                     iv_length = 10 ).
    IF iv_quantity > 0.
      zabaputil_cl_bus_factory=>pp_kanban( )->set_status( EXPORTING iv_pkkey    = lv_kanban
                                                                    iv_pkbst    = iv_status
                                                                    iv_pkimg    = iv_quantity
                                                                    iv_meins    = iv_unit
                                                                    iv_commit   = abap_true
                                                          IMPORTING et_result   = lt_result
                                                                    ev_is_error = ev_is_error
                                                                    et_bapiret  = lt_bapiret ).
    ELSE.
      zabaputil_cl_bus_factory=>pp_kanban( )->set_status( EXPORTING iv_pkkey    = lv_kanban
                                                                    iv_pkbst    = iv_status
                                                                    iv_commit   = abap_true
                                                          IMPORTING et_result   = lt_result
                                                                    ev_is_error = ev_is_error
                                                                    et_bapiret  = lt_bapiret ).
    ENDIF.
    et_message = zabaputil_cl_util_util_context=>msg_get_texts( lt_bapiret ).
    IF ev_is_error = abap_true.
      RETURN.
    ENDIF.

    READ TABLE lt_result INTO DATA(ls_result) INDEX 1.
    IF sy-subrc <> 0.
      es_result-status = iv_status.
      RETURN.
    ENDIF.
    es_result-status = condense( ls_result-status ).
    IF ls_result-purch_no IS NOT INITIAL.
      es_result-replenishment = |Purchase order { zabaputil_cl_util_util_context=>conv_alpha_out( ls_result-purch_no ) }|.
    ELSEIF ls_result-plannedorder_num IS NOT INITIAL.
      es_result-replenishment = |Planned order { zabaputil_cl_util_util_context=>conv_alpha_out( ls_result-plannedorder_num ) }|.
    ELSEIF ls_result-reserv_no IS NOT INITIAL.
      es_result-replenishment = |Reservation { zabaputil_cl_util_util_context=>conv_alpha_out( ls_result-reserv_no ) }|.
    ELSEIF ls_result-orderid IS NOT INITIAL.
      es_result-replenishment = |Order { zabaputil_cl_util_util_context=>conv_alpha_out( ls_result-orderid ) }|.
    ENDIF.

  ENDMETHOD.

ENDCLASS.
