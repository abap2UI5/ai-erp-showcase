"! <p class="shorttext synchronized" lang="en">Kanban board - the containers of the system</p>
"!
"! Reads and posts kanban containers through business-api:
"! <ul>
"! <li>the control cycles of the plant, supply area and material
"! (zabaputil_if_bus_pp_kanban=>read_cycles_list, PKHD), their containers
"! with status and replenishment element (read_list, PKPS) and the material
"! texts (zabaputil_if_bus_mm_mat=>read_texts)</li>
"! <li>posting: the status of one container (set_status,
"! BAPI_KANBAN_CHANGESTATUS) - one call with commit</li>
"! </ul>
"! The strategy of a control cycle comes from which of its replenishment
"! strategies is filled: in-house (PKSTE), stock transfer (PKSTU), else
"! external procurement (PKSTF). Without a system (source=demo, and the unit
"! tests) the same calls are answered by the mock of business-api: four
"! control cycles of plant 1000.
CLASS zcerp_cl_pp_kbn_source_live DEFINITION
  PUBLIC
  FINAL
  CREATE PUBLIC.

  PUBLIC SECTION.
    INTERFACES zcerp_if_pp_kbn_source.

    "! The board reads at most that many control cycles - more: narrow the filter
    CONSTANTS c_max_cycles TYPE i VALUE 200.

  PROTECTED SECTION.
  PRIVATE SECTION.
ENDCLASS.


CLASS zcerp_cl_pp_kbn_source_live IMPLEMENTATION.

  METHOD zcerp_if_pp_kbn_source~containers_read.

    DATA lt_werks   TYPE zabaputil_cl_util_util_context=>ty_t_range.
    DATA lt_prvbe   TYPE zabaputil_cl_util_util_context=>ty_t_range.
    DATA lt_matnr   TYPE zabaputil_cl_util_util_context=>ty_t_range.
    DATA lt_pknum   TYPE zabaputil_cl_util_util_context=>ty_t_range.
    DATA lt_text    TYPE zabaputil_cl_util_util_context=>ty_t_range.
    DATA lt_bapiret TYPE zabaputil_cl_util_util_context=>ty_t_bapiret.
    DATA lv_error   TYPE abap_bool.
    DATA ls_out     TYPE zcerp_if_pp_kbn_source=>ty_s_container.

    CLEAR: containers, messages.

    IF filter-plant IS INITIAL AND filter-supply_area IS INITIAL AND filter-material IS INITIAL.
      INSERT `Please enter a plant, a supply area or a material.` INTO TABLE messages.
      RETURN.
    ENDIF.

    lt_werks = CORRESPONDING #( filter-plant ).
    lt_prvbe = CORRESPONDING #( filter-supply_area ).
    lt_matnr = CORRESPONDING #( filter-material ).

    zabaputil_cl_bus_factory=>pp_kanban( )->read_cycles_list( EXPORTING it_werks    = lt_werks
                                                                        it_prvbe    = lt_prvbe
                                                                        it_matnr    = lt_matnr
                                                                        iv_max_rows = c_max_cycles + 1
                                                              IMPORTING et_pkhd     = DATA(lt_pkhd)
                                                                        ev_is_error = lv_error
                                                                        et_bapiret  = lt_bapiret ).
    IF lv_error = abap_true.
      messages = zabaputil_cl_util_util_context=>msg_get_texts( lt_bapiret ).
      RETURN.
    ENDIF.
    IF lines( lt_pkhd ) > c_max_cycles.
      INSERT |More than { c_max_cycles } control cycles - please narrow the supply area or the material.| INTO TABLE messages.
      RETURN.
    ENDIF.
    IF lt_pkhd IS INITIAL.
      RETURN.
    ENDIF.
    SORT lt_pkhd BY pknum.

    LOOP AT lt_pkhd INTO DATA(ls_pkhd).
      INSERT VALUE #( sign = `I` option = `EQ` low = ls_pkhd-pknum ) INTO TABLE lt_pknum.
      IF NOT line_exists( lt_text[ low = ls_pkhd-matnr ] ).
        INSERT VALUE #( sign = `I` option = `EQ` low = ls_pkhd-matnr ) INTO TABLE lt_text.
      ENDIF.
    ENDLOOP.

    zabaputil_cl_bus_factory=>pp_kanban( )->read_list( EXPORTING it_pknum    = lt_pknum
                                                       IMPORTING et_pkps     = DATA(lt_pkps)
                                                                 ev_is_error = lv_error
                                                                 et_bapiret  = lt_bapiret ).
    IF lv_error = abap_true.
      messages = zabaputil_cl_util_util_context=>msg_get_texts( lt_bapiret ).
      RETURN.
    ENDIF.
    SORT lt_pkps BY pknum pkpos.

    zabaputil_cl_bus_factory=>mm_mat( )->read_texts( EXPORTING it_matnr = lt_text
                                                     IMPORTING et_makt  = DATA(lt_makt) ).

    LOOP AT lt_pkps INTO DATA(ls_pkps).
      READ TABLE lt_pkhd INTO ls_pkhd WITH KEY pknum = ls_pkps-pknum BINARY SEARCH.
      IF sy-subrc <> 0.
        CONTINUE.
      ENDIF.
      CLEAR ls_out.
      ls_out-container      = zabaputil_cl_util_util_context=>conv_alpha_out( ls_pkps-pkkey ).
      ls_out-cycle          = zabaputil_cl_util_util_context=>conv_alpha_out( ls_pkps-pknum ).
      ls_out-number         = zabaputil_cl_util_util_context=>conv_alpha_out( ls_pkps-pkpos ).
      ls_out-material       = zabaputil_cl_util_util_context=>conv_alpha_out( ls_pkhd-matnr ).
      ls_out-plant          = ls_pkhd-werks.
      ls_out-supply_area    = ls_pkhd-prvbe.
      ls_out-status         = ls_pkps-pkbst.
      ls_out-quantity       = ls_pkps-pkimg.
      ls_out-cycle_quantity = ls_pkhd-behmg.
      ls_out-unit           = ls_pkhd-meins.
      ls_out-carrier        = ls_pkhd-pkbht.
      ls_out-changed_date   = ls_pkps-saedt.
      ls_out-changed_time   = ls_pkps-saeuz.
      ls_out-strategy       = COND #( WHEN ls_pkhd-pkste IS NOT INITIAL THEN zcerp_if_pp_kbn_source=>c_strategy-in_house
                                      WHEN ls_pkhd-pkstu IS NOT INITIAL THEN zcerp_if_pp_kbn_source=>c_strategy-transfer
                                      ELSE zcerp_if_pp_kbn_source=>c_strategy-external ).
      IF ls_pkps-ebeln IS NOT INITIAL.
        ls_out-element_kind = zcerp_if_pp_kbn_source=>c_element-purchase.
        ls_out-element      = ls_pkps-ebeln.
      ELSEIF ls_pkps-plnum IS NOT INITIAL.
        ls_out-element_kind = zcerp_if_pp_kbn_source=>c_element-planned_order.
        ls_out-element      = zabaputil_cl_util_util_context=>conv_alpha_out( ls_pkps-plnum ).
      ELSEIF ls_pkps-rsnum IS NOT INITIAL.
        ls_out-element_kind = zcerp_if_pp_kbn_source=>c_element-reservation.
        ls_out-element      = zabaputil_cl_util_util_context=>conv_alpha_out( ls_pkps-rsnum ).
      ENDIF.
      LOOP AT lt_makt INTO DATA(ls_makt) WHERE matnr = ls_pkhd-matnr.
        ls_out-description = ls_makt-maktx.
        EXIT.
      ENDLOOP.
      INSERT ls_out INTO TABLE containers.
    ENDLOOP.

  ENDMETHOD.

  METHOD zcerp_if_pp_kbn_source~status_set.

    DATA lt_bapiret TYPE zabaputil_cl_util_util_context=>ty_t_bapiret.

    CLEAR: messages, is_error.

    zabaputil_cl_bus_factory=>pp_kanban( )->set_status(
      EXPORTING iv_pkkey    = zabaputil_cl_util_util_context=>conv_alpha_in( iv_value  = container
                                                                             iv_length = 10 )
                iv_pkbst    = status
                iv_commit   = abap_true
      IMPORTING ev_is_error = is_error
                et_bapiret  = lt_bapiret ).
    messages = zabaputil_cl_util_util_context=>msg_get_texts( lt_bapiret ).

  ENDMETHOD.

ENDCLASS.
