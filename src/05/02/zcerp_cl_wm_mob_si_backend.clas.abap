"! The warehouse for the process "Stock display", reached through business-api
"! only: zabaputil_if_bus_wm_stock=>read_bins_list for the bins (LAGP),
"! read_list for the quants (LQUA) of a bin or a material, and
"! zabaputil_if_bus_wm_su=>read for a storage unit (LEIN with its quants).
"!
"! A value is asked for as scanned and with leading zeros where it is a
"! number, so a numeric material or storage unit is found either way. With
"! <em>source=demo</em> business-api answers from its sample LE-WM
"! warehouse. Nothing of it has run on an ERP system.
CLASS zcerp_cl_wm_mob_si_backend DEFINITION
  PUBLIC
  FINAL
  CREATE PUBLIC.

  PUBLIC SECTION.

    INTERFACES zcerp_if_wm_mob_si_backend.

    "! at most this many quants are read for one query
    CONSTANTS c_max_rows TYPE i VALUE 1000.

  PROTECTED SECTION.
  PRIVATE SECTION.

    " a range for a scanned value: as scanned and, for a number, with
    " leading zeros up to iv_length
    METHODS range_of
      IMPORTING
        iv_value      TYPE string
        iv_length     TYPE i
      RETURNING
        VALUE(result) TYPE zabaputil_cl_util_util_context=>ty_t_range.

    METHODS quants_map
      IMPORTING
        it_lqua       TYPE zabaputil_if_bus_wm_stock=>ty_t_lqua
      RETURNING
        VALUE(result) TYPE zcerp_if_wm_mob_si_backend=>ty_t_quant.

ENDCLASS.


CLASS zcerp_cl_wm_mob_si_backend IMPLEMENTATION.

  METHOD zcerp_if_wm_mob_si_backend~read_bin_types.

    DATA lt_lgnum   TYPE zabaputil_cl_util_util_context=>ty_t_range.
    DATA lt_lagp    TYPE zabaputil_if_bus_wm_stock=>ty_t_lagp.
    DATA lt_bapiret TYPE zabaputil_cl_util_util_context=>ty_t_bapiret.

    CLEAR: et_type, ev_is_error, et_message.

    INSERT VALUE #( sign = `I` option = `EQ` low = to_upper( condense( iv_warehouse ) ) ) INTO TABLE lt_lgnum.
    zabaputil_cl_bus_factory=>wm_stock( )->read_bins_list(
      EXPORTING it_lgnum    = lt_lgnum
                it_lgpla    = range_of( iv_value  = iv_bin
                                        iv_length = 10 )
                iv_max_rows = 50
      IMPORTING et_lagp     = lt_lagp
                ev_is_error = ev_is_error
                et_bapiret  = lt_bapiret ).
    IF ev_is_error = abap_true.
      et_message = zabaputil_cl_util_util_context=>msg_get_texts( lt_bapiret ).
      RETURN.
    ENDIF.

    LOOP AT lt_lagp INTO DATA(ls_lagp).
      DATA(lv_type) = condense( CONV string( ls_lagp-lgtyp ) ).
      IF NOT line_exists( et_type[ table_line = lv_type ] ).
        INSERT lv_type INTO TABLE et_type.
      ENDIF.
    ENDLOOP.

  ENDMETHOD.

  METHOD zcerp_if_wm_mob_si_backend~read_quants.

    DATA lt_lgnum   TYPE zabaputil_cl_util_util_context=>ty_t_range.
    DATA lt_lgpla   TYPE zabaputil_cl_util_util_context=>ty_t_range.
    DATA lt_matnr   TYPE zabaputil_cl_util_util_context=>ty_t_range.
    DATA lt_lqua    TYPE zabaputil_if_bus_wm_stock=>ty_t_lqua.
    DATA lt_bapiret TYPE zabaputil_cl_util_util_context=>ty_t_bapiret.

    CLEAR: et_quant, ev_is_error, et_message.

    IF iv_bin IS INITIAL AND iv_material IS INITIAL.
      " never the whole warehouse
      RETURN.
    ENDIF.
    INSERT VALUE #( sign = `I` option = `EQ` low = to_upper( condense( iv_warehouse ) ) ) INTO TABLE lt_lgnum.
    IF iv_bin IS NOT INITIAL.
      lt_lgpla = range_of( iv_value  = iv_bin
                           iv_length = 10 ).
    ENDIF.
    IF iv_material IS NOT INITIAL.
      lt_matnr = range_of( iv_value  = iv_material
                           iv_length = 18 ).
    ENDIF.

    zabaputil_cl_bus_factory=>wm_stock( )->read_list( EXPORTING it_lgnum    = lt_lgnum
                                                                it_lgpla    = lt_lgpla
                                                                it_matnr    = lt_matnr
                                                                iv_max_rows = c_max_rows
                                                      IMPORTING et_lqua     = lt_lqua
                                                                ev_is_error = ev_is_error
                                                                et_bapiret  = lt_bapiret ).
    IF ev_is_error = abap_true.
      et_message = zabaputil_cl_util_util_context=>msg_get_texts( lt_bapiret ).
      RETURN.
    ENDIF.
    et_quant = quants_map( lt_lqua ).

  ENDMETHOD.

  METHOD zcerp_if_wm_mob_si_backend~read_su.

    DATA ls_lein    TYPE zabaputil_if_bus_wm_su=>ty_s_lein.
    DATA lt_lqua    TYPE zabaputil_if_bus_wm_su=>ty_t_lqua.
    DATA lv_error   TYPE abap_bool.
    DATA lt_bapiret TYPE zabaputil_cl_util_util_context=>ty_t_bapiret.

    CLEAR: ev_found, ev_storage_type, ev_bin, et_quant.

    zabaputil_cl_bus_factory=>wm_su( )->read( EXPORTING iv_lenum    = zabaputil_cl_util_util_context=>conv_alpha_in(
                                                                          iv_value  = to_upper( condense( iv_su ) )
                                                                          iv_length = 20 )
                                              IMPORTING es_lein     = ls_lein
                                                        et_lqua     = lt_lqua
                                                        ev_is_error = lv_error
                                                        et_bapiret  = lt_bapiret ).
    IF lv_error = abap_true OR ls_lein-lenum IS INITIAL
        OR to_upper( condense( ls_lein-lgnum ) ) <> to_upper( condense( iv_warehouse ) ).
      RETURN.
    ENDIF.

    ev_found        = abap_true.
    ev_storage_type = condense( ls_lein-lgtyp ).
    ev_bin          = condense( ls_lein-lgpla ).
    et_quant        = quants_map( CORRESPONDING #( lt_lqua ) ).

  ENDMETHOD.

  METHOD range_of.

    DATA(lv_value) = to_upper( condense( iv_value ) ).
    INSERT VALUE #( sign = `I` option = `EQ` low = lv_value ) INTO TABLE result.
    DATA(lv_internal) = zabaputil_cl_util_util_context=>conv_alpha_in( iv_value  = lv_value
                                                                       iv_length = iv_length ).
    IF lv_internal <> lv_value.
      INSERT VALUE #( sign = `I` option = `EQ` low = lv_internal ) INTO TABLE result.
    ENDIF.

  ENDMETHOD.

  METHOD quants_map.

    LOOP AT it_lqua INTO DATA(ls_lqua).
      INSERT VALUE #( storage_type   = condense( ls_lqua-lgtyp )
                      bin            = condense( ls_lqua-lgpla )
                      su             = zabaputil_cl_util_util_context=>conv_alpha_out( ls_lqua-lenum )
                      material       = zabaputil_cl_util_util_context=>conv_alpha_out( ls_lqua-matnr )
                      plant          = condense( ls_lqua-werks )
                      batch          = condense( ls_lqua-charg )
                      stock_category = condense( ls_lqua-bestq )
                      quantity       = ls_lqua-gesme
                      available      = ls_lqua-verme
                      unit           = condense( ls_lqua-meins ) ) INTO TABLE result.
    ENDLOOP.

  ENDMETHOD.

ENDCLASS.
