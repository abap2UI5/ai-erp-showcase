"! Mock of zabaputil_if_bus_ca_org
CLASS zabaputil_cl_bus_ca_org_m DEFINITION
  PUBLIC
  FINAL
  CREATE PUBLIC.

  PUBLIC SECTION.

    INTERFACES zabaputil_if_bus_ca_org.

  PROTECTED SECTION.
  PRIVATE SECTION.

ENDCLASS.


CLASS zabaputil_cl_bus_ca_org_m IMPLEMENTATION.

  METHOD zabaputil_if_bus_ca_org~read_plants_list.

    CLEAR: et_t001w, ev_is_error, et_bapiret.

    " the plants of the test data
    LOOP AT zabaputil_cl_bus_mock=>mm_get( )-t_t001w INTO DATA(ls_t001w).
      IF iv_max_rows > 0 AND lines( et_t001w ) >= iv_max_rows.
        EXIT.
      ENDIF.
      IF zabaputil_cl_bus_mock=>range_match( iv_value = ls_t001w-werks
                                             it_range = it_werks ) = abap_false
          OR zabaputil_cl_bus_mock=>range_match( iv_value = ls_t001w-bwkey
                                                 it_range = it_bwkey ) = abap_false
          OR zabaputil_cl_bus_mock=>range_match( iv_value = ls_t001w-land1
                                                 it_range = it_land1 ) = abap_false
          OR zabaputil_cl_bus_mock=>selopt_match( is_row    = ls_t001w
                                                  it_selopt = it_selopt ) = abap_false.
        CONTINUE.
      ENDIF.
      INSERT ls_t001w INTO TABLE et_t001w.
    ENDLOOP.

    zabaputil_cl_util_util_context=>bapi_finish( CHANGING ct_bapiret  = et_bapiret
                                                          cv_is_error = ev_is_error ).

  ENDMETHOD.

  METHOD zabaputil_if_bus_ca_org~read_storage_locs_list.

    CLEAR: et_t001l, ev_is_error, et_bapiret.

    " the storage locations of inventory management in the test data
    LOOP AT zabaputil_cl_bus_mock=>mm_get( )-t_t001l INTO DATA(ls_t001l).
      IF iv_max_rows > 0 AND lines( et_t001l ) >= iv_max_rows.
        EXIT.
      ENDIF.
      IF zabaputil_cl_bus_mock=>range_match( iv_value = ls_t001l-werks
                                             it_range = it_werks ) = abap_false
          OR zabaputil_cl_bus_mock=>range_match( iv_value = ls_t001l-lgort
                                                 it_range = it_lgort ) = abap_false
          OR zabaputil_cl_bus_mock=>selopt_match( is_row    = ls_t001l
                                                  it_selopt = it_selopt ) = abap_false.
        CONTINUE.
      ENDIF.
      INSERT ls_t001l INTO TABLE et_t001l.
    ENDLOOP.

    zabaputil_cl_util_util_context=>bapi_finish( CHANGING ct_bapiret  = et_bapiret
                                                          cv_is_error = ev_is_error ).

  ENDMETHOD.

  METHOD zabaputil_if_bus_ca_org~read_valuation_areas_list.

    CLEAR: et_t001k, ev_is_error, et_bapiret.

    " the valuation areas of the test data - one per plant
    LOOP AT zabaputil_cl_bus_mock=>mm_get( )-t_t001k INTO DATA(ls_t001k).
      IF iv_max_rows > 0 AND lines( et_t001k ) >= iv_max_rows.
        EXIT.
      ENDIF.
      IF zabaputil_cl_bus_mock=>range_match( iv_value = ls_t001k-bwkey
                                             it_range = it_bwkey ) = abap_false
          OR zabaputil_cl_bus_mock=>range_match( iv_value = ls_t001k-bukrs
                                                 it_range = it_bukrs ) = abap_false
          OR zabaputil_cl_bus_mock=>selopt_match( is_row    = ls_t001k
                                                  it_selopt = it_selopt ) = abap_false.
        CONTINUE.
      ENDIF.
      INSERT ls_t001k INTO TABLE et_t001k.
    ENDLOOP.

    zabaputil_cl_util_util_context=>bapi_finish( CHANGING ct_bapiret  = et_bapiret
                                                          cv_is_error = ev_is_error ).

  ENDMETHOD.

  METHOD zabaputil_if_bus_ca_org~read_company_codes_list.

    CLEAR: et_t001, ev_is_error, et_bapiret.

    " the company codes of the test data
    LOOP AT zabaputil_cl_bus_mock=>mm_get( )-t_t001 INTO DATA(ls_t001).
      IF iv_max_rows > 0 AND lines( et_t001 ) >= iv_max_rows.
        EXIT.
      ENDIF.
      IF zabaputil_cl_bus_mock=>range_match( iv_value = ls_t001-bukrs
                                             it_range = it_bukrs ) = abap_false
          OR zabaputil_cl_bus_mock=>range_match( iv_value = ls_t001-land1
                                                 it_range = it_land1 ) = abap_false
          OR zabaputil_cl_bus_mock=>range_match( iv_value = ls_t001-waers
                                                 it_range = it_waers ) = abap_false
          OR zabaputil_cl_bus_mock=>selopt_match( is_row    = ls_t001
                                                  it_selopt = it_selopt ) = abap_false.
        CONTINUE.
      ENDIF.
      INSERT ls_t001 INTO TABLE et_t001.
    ENDLOOP.

    zabaputil_cl_util_util_context=>bapi_finish( CHANGING ct_bapiret  = et_bapiret
                                                          cv_is_error = ev_is_error ).

  ENDMETHOD.

  METHOD zabaputil_if_bus_ca_org~read_units_list.

    CLEAR: et_t006, ev_is_error, et_bapiret.

    zabaputil_cl_util_util_context=>bapi_msg_add_text( EXPORTING iv_text    = `read_units_list( ) of ca_org is not mocked`
                                                       CHANGING  ct_bapiret = et_bapiret ).
    ev_is_error = abap_true.

  ENDMETHOD.

  METHOD zabaputil_if_bus_ca_org~read_movement_texts_list.

    CLEAR: et_t156t, ev_is_error, et_bapiret.

    " the movement types of inventory management in the test data
    LOOP AT zabaputil_cl_bus_mock=>mm_get( )-t_t156t INTO DATA(ls_t156t).
      IF iv_max_rows > 0 AND lines( et_t156t ) >= iv_max_rows.
        EXIT.
      ENDIF.
      IF zabaputil_cl_bus_mock=>range_match( iv_value = ls_t156t-spras
                                             it_range = it_spras ) = abap_false
          OR zabaputil_cl_bus_mock=>range_match( iv_value = ls_t156t-bwart
                                                 it_range = it_bwart ) = abap_false
          OR zabaputil_cl_bus_mock=>selopt_match( is_row    = ls_t156t
                                                  it_selopt = it_selopt ) = abap_false.
        CONTINUE.
      ENDIF.
      INSERT ls_t156t INTO TABLE et_t156t.
    ENDLOOP.

    zabaputil_cl_util_util_context=>bapi_finish( CHANGING ct_bapiret  = et_bapiret
                                                          cv_is_error = ev_is_error ).

  ENDMETHOD.

  METHOD zabaputil_if_bus_ca_org~read_country_texts_list.

    CLEAR: et_t005t, ev_is_error, et_bapiret.

    zabaputil_cl_util_util_context=>bapi_msg_add_text( EXPORTING iv_text    = `read_country_texts_list( ) of ca_org is not mocked`
                                                       CHANGING  ct_bapiret = et_bapiret ).
    ev_is_error = abap_true.

  ENDMETHOD.

  METHOD zabaputil_if_bus_ca_org~read_activity_texts_list.

    CLEAR: et_cslt, ev_is_error, et_bapiret.

    zabaputil_cl_util_util_context=>bapi_msg_add_text( EXPORTING iv_text    = `read_activity_texts_list( ) of ca_org is not mocked`
                                                       CHANGING  ct_bapiret = et_bapiret ).
    ev_is_error = abap_true.

  ENDMETHOD.

ENDCLASS.
