"! Mock of zabaputil_if_bus_wm_stock, on the LE-WM sample warehouse of
"! zabaputil_cl_bus_mock (wm_get): its quants and bins as the postings left them
CLASS zabaputil_cl_bus_wm_stock_m DEFINITION
  PUBLIC
  FINAL
  CREATE PUBLIC.

  PUBLIC SECTION.

    INTERFACES zabaputil_if_bus_wm_stock.

  PROTECTED SECTION.
  PRIVATE SECTION.

ENDCLASS.


CLASS zabaputil_cl_bus_wm_stock_m IMPLEMENTATION.

  METHOD zabaputil_if_bus_wm_stock~read_list.

    CLEAR: et_lqua, ev_is_error, et_bapiret.

    LOOP AT zabaputil_cl_bus_mock=>wm_get( )-t_lqua INTO DATA(ls_lqua).
      IF iv_max_rows > 0 AND lines( et_lqua ) >= iv_max_rows.
        EXIT.
      ENDIF.
      IF zabaputil_cl_bus_mock=>range_match( iv_value = ls_lqua-lgnum
                                             it_range = it_lgnum ) = abap_false
          OR zabaputil_cl_bus_mock=>range_match( iv_value = ls_lqua-lgtyp
                                                 it_range = it_lgtyp ) = abap_false
          OR zabaputil_cl_bus_mock=>range_match( iv_value = ls_lqua-lgpla
                                                 it_range = it_lgpla ) = abap_false
          OR zabaputil_cl_bus_mock=>range_match( iv_value = ls_lqua-matnr
                                                 it_range = it_matnr ) = abap_false
          OR zabaputil_cl_bus_mock=>range_match( iv_value = ls_lqua-werks
                                                 it_range = it_werks ) = abap_false
          OR zabaputil_cl_bus_mock=>range_match( iv_value = ls_lqua-charg
                                                 it_range = it_charg ) = abap_false
          OR zabaputil_cl_bus_mock=>range_match( iv_value = ls_lqua-lenum
                                                 it_range = it_lenum ) = abap_false
          OR zabaputil_cl_bus_mock=>selopt_match( is_row    = ls_lqua
                                                  it_selopt = it_selopt ) = abap_false.
        CONTINUE.
      ENDIF.
      INSERT ls_lqua INTO TABLE et_lqua.
    ENDLOOP.

    zabaputil_cl_util_util_context=>bapi_finish( CHANGING ct_bapiret  = et_bapiret
                                                          cv_is_error = ev_is_error ).

  ENDMETHOD.

  METHOD zabaputil_if_bus_wm_stock~read_bins_list.

    CLEAR: et_lagp, ev_is_error, et_bapiret.

    LOOP AT zabaputil_cl_bus_mock=>wm_get( )-t_lagp INTO DATA(ls_lagp).
      IF iv_max_rows > 0 AND lines( et_lagp ) >= iv_max_rows.
        EXIT.
      ENDIF.
      IF zabaputil_cl_bus_mock=>range_match( iv_value = ls_lagp-lgnum
                                             it_range = it_lgnum ) = abap_false
          OR zabaputil_cl_bus_mock=>range_match( iv_value = ls_lagp-lgtyp
                                                 it_range = it_lgtyp ) = abap_false
          OR zabaputil_cl_bus_mock=>range_match( iv_value = ls_lagp-lgpla
                                                 it_range = it_lgpla ) = abap_false
          OR zabaputil_cl_bus_mock=>range_match( iv_value = ls_lagp-lgber
                                                 it_range = it_lgber ) = abap_false
          OR zabaputil_cl_bus_mock=>selopt_match( is_row    = ls_lagp
                                                  it_selopt = it_selopt ) = abap_false.
        CONTINUE.
      ENDIF.
      INSERT ls_lagp INTO TABLE et_lagp.
    ENDLOOP.

    zabaputil_cl_util_util_context=>bapi_finish( CHANGING ct_bapiret  = et_bapiret
                                                          cv_is_error = ev_is_error ).

  ENDMETHOD.

ENDCLASS.
