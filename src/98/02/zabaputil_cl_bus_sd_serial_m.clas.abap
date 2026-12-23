"! Mock of zabaputil_if_bus_sd_serial
CLASS zabaputil_cl_bus_sd_serial_m DEFINITION
  PUBLIC
  FINAL
  CREATE PUBLIC.

  PUBLIC SECTION.

    INTERFACES zabaputil_if_bus_sd_serial.

  PROTECTED SECTION.
  PRIVATE SECTION.

ENDCLASS.


CLASS zabaputil_cl_bus_sd_serial_m IMPLEMENTATION.

  METHOD zabaputil_if_bus_sd_serial~read.

    CLEAR: es_equi, ev_is_error, et_bapiret.

    " a serial number that does not exist is no error: the result is initial
    LOOP AT zabaputil_cl_bus_mock=>sd_get( )-t_equi INTO DATA(ls_equi).
      IF zabaputil_cl_bus_mock=>plain( ls_equi-matnr ) = zabaputil_cl_bus_mock=>plain( iv_matnr )
          AND zabaputil_cl_bus_mock=>plain( ls_equi-sernr ) = zabaputil_cl_bus_mock=>plain( iv_sernr ).
        es_equi = ls_equi.
        EXIT.
      ENDIF.
    ENDLOOP.

    zabaputil_cl_util_util_context=>bapi_finish( CHANGING ct_bapiret  = et_bapiret
                                                          cv_is_error = ev_is_error ).

  ENDMETHOD.

  METHOD zabaputil_if_bus_sd_serial~read_by_delivery.

    CLEAR: et_serial, ev_is_error, et_bapiret.

    LOOP AT zabaputil_cl_bus_mock=>sd_get( )-t_serial INTO DATA(ls_serial).
      IF zabaputil_cl_bus_mock=>plain( ls_serial-vbeln ) <> zabaputil_cl_bus_mock=>plain( iv_vbeln )
          OR ( iv_posnr IS NOT INITIAL
               AND zabaputil_cl_bus_mock=>plain( ls_serial-posnr ) <> zabaputil_cl_bus_mock=>plain( iv_posnr ) ).
        CONTINUE.
      ENDIF.
      INSERT VALUE #( posnr = ls_serial-posnr
                      matnr = ls_serial-matnr
                      sernr = ls_serial-sernr ) INTO TABLE et_serial.
    ENDLOOP.

    zabaputil_cl_util_util_context=>bapi_finish( CHANGING ct_bapiret  = et_bapiret
                                                          cv_is_error = ev_is_error ).

  ENDMETHOD.

  METHOD zabaputil_if_bus_sd_serial~create.

    DATA ls_equi TYPE zabaputil_if_bus_sd_serial=>ty_s_equi.

    CLEAR: ev_equnr, ev_is_error, et_bapiret.

    DATA(ls_sd) = zabaputil_cl_bus_mock=>sd_get( ).
    DATA(lv_sernr) = condense( iv_sernr ).
    IF lv_sernr IS INITIAL.
      zabaputil_cl_util_util_context=>bapi_msg_add_text( EXPORTING iv_text    = `No serial number given`
                                                         CHANGING  ct_bapiret = et_bapiret ).
    ENDIF.
    DATA(ls_product) = zabaputil_cl_bus_mock=>ewm_product_get( is_ewm   = zabaputil_cl_bus_mock=>ewm_get( )
                                                               iv_matnr = iv_matnr ).
    IF ls_product IS INITIAL.
      zabaputil_cl_util_util_context=>bapi_msg_add_text( EXPORTING iv_text    = |Material { iv_matnr } does not exist|
                                                         CHANGING  ct_bapiret = et_bapiret ).
    ENDIF.
    LOOP AT ls_sd-t_equi INTO DATA(ls_other) WHERE matnr = ls_product-matnr AND sernr = lv_sernr.
      zabaputil_cl_util_util_context=>bapi_msg_add_text( EXPORTING iv_text    = |Serial number { lv_sernr } of material { ls_product-matnr } already exists|
                                                         CHANGING  ct_bapiret = et_bapiret ).
      EXIT.
    ENDLOOP.

    IF zabaputil_cl_util_util_context=>bapi_check_is_error( et_bapiret ) = abap_false.
      ls_sd-last_equnr = ls_sd-last_equnr + 1.
      ls_equi-equnr = ls_sd-last_equnr.
      ls_equi-matnr = ls_product-matnr.
      ls_equi-sernr = lv_sernr.
      ls_equi-eqtyp = iv_eqtyp.
      ls_equi-werk  = '1000'.
      ls_equi-lager = '0001'.
      ls_equi-erdat = zabaputil_cl_util_util_context=>time_get_utc_now( )-date.
      IF iv_date IS SUPPLIED AND iv_date IS NOT INITIAL.
        ls_equi-erdat = iv_date.
      ENDIF.
      ls_equi-ernam = zabaputil_cl_util_util_context=>context_get_user_tech( ).
      INSERT ls_equi INTO TABLE ls_sd-t_equi.
      zabaputil_cl_bus_mock=>sd_set( is_sd     = ls_sd
                                     iv_commit = iv_commit ).
      ev_equnr = ls_equi-equnr.
    ENDIF.

    zabaputil_cl_util_util_context=>bapi_finish( CHANGING ct_bapiret  = et_bapiret
                                                          cv_is_error = ev_is_error ).

  ENDMETHOD.

ENDCLASS.
