"! Mock of zabaputil_if_bus_wm_su, on the LE-WM sample warehouse of zabaputil_cl_bus_mock
"! (wm_get). move( ) creates a transfer order with one item per quant of the storage unit
"! (zabaputil_cl_bus_wm_to_m) - to a bin of the high rack the storage unit stays one, to
"! any other bin its quants lose it.
CLASS zabaputil_cl_bus_wm_su_m DEFINITION
  PUBLIC
  FINAL
  CREATE PUBLIC.

  PUBLIC SECTION.

    INTERFACES zabaputil_if_bus_wm_su.

  PROTECTED SECTION.
  PRIVATE SECTION.

    "! the storage unit of the sample warehouse - initial: none
    CLASS-METHODS su_get
      IMPORTING
        is_wm         TYPE zabaputil_cl_bus_mock=>ty_s_wm
        iv_lenum      TYPE clike
      RETURNING
        VALUE(result) TYPE zabaputil_if_bus_wm_su=>ty_s_lein.

ENDCLASS.


CLASS zabaputil_cl_bus_wm_su_m IMPLEMENTATION.

  METHOD zabaputil_if_bus_wm_su~read.

    DATA ls_lqua TYPE zabaputil_if_bus_wm_su=>ty_s_lqua.

    CLEAR: es_lein, et_lqua, ev_is_error, et_bapiret.

    DATA(ls_wm) = zabaputil_cl_bus_mock=>wm_get( ).
    es_lein = su_get( is_wm    = ls_wm
                      iv_lenum = iv_lenum ).
    IF es_lein IS INITIAL.
      zabaputil_cl_util_util_context=>bapi_msg_add_text(
        EXPORTING iv_text    = |Storage unit { zabaputil_cl_bus_mock=>plain( iv_lenum ) } does not exist|
        CHANGING  ct_bapiret = et_bapiret ).
    ELSE.
      LOOP AT ls_wm-t_lqua INTO DATA(ls_quant) WHERE lenum = es_lein-lenum.
        ls_lqua = CORRESPONDING #( ls_quant ).
        INSERT ls_lqua INTO TABLE et_lqua.
      ENDLOOP.
    ENDIF.

    zabaputil_cl_util_util_context=>bapi_finish( CHANGING ct_bapiret  = et_bapiret
                                                          cv_is_error = ev_is_error ).

  ENDMETHOD.

  METHOD zabaputil_if_bus_wm_su~move.

    DATA ls_ltap TYPE zabaputil_if_bus_wm_to=>ty_s_ltap.

    CLEAR: ev_tanum, ev_is_error, et_bapiret.

    DATA(ls_wm) = zabaputil_cl_bus_mock=>wm_get( ).
    DATA(ls_lein) = su_get( is_wm    = ls_wm
                            iv_lenum = iv_lenum ).
    DATA(lv_nltyp) = to_upper( condense( CONV string( iv_nltyp ) ) ).
    DATA(lv_nlpla) = to_upper( condense( CONV string( iv_nlpla ) ) ).
    READ TABLE ls_wm-t_lagp INTO DATA(ls_lagp) WITH KEY lgtyp = lv_nltyp lgpla = lv_nlpla.

    IF ls_lein IS INITIAL.
      zabaputil_cl_util_util_context=>bapi_msg_add_text(
        EXPORTING iv_text    = |Storage unit { zabaputil_cl_bus_mock=>plain( iv_lenum ) } does not exist|
        CHANGING  ct_bapiret = et_bapiret ).
    ELSEIF ls_lagp IS INITIAL.
      zabaputil_cl_util_util_context=>bapi_msg_add_text( EXPORTING iv_text    = |Bin { lv_nltyp } { lv_nlpla } does not exist|
                                                         CHANGING  ct_bapiret = et_bapiret ).
    ELSEIF ls_lein-lgtyp = lv_nltyp AND ls_lein-lgpla = lv_nlpla.
      zabaputil_cl_util_util_context=>bapi_msg_add_text(
        EXPORTING iv_text    = |Storage unit { zabaputil_cl_bus_mock=>plain( ls_lein-lenum ) } is on bin { lv_nltyp } { lv_nlpla } already|
        CHANGING  ct_bapiret = et_bapiret ).
    ELSEIF ls_lagp-maxle > 0 AND ls_lagp-anzle >= ls_lagp-maxle.
      zabaputil_cl_util_util_context=>bapi_msg_add_text(
        EXPORTING iv_text    = |Bin { lv_nltyp } { lv_nlpla } has no room for another storage unit|
        CHANGING  ct_bapiret = et_bapiret ).
    ELSE.
      " an open transfer order for the storage unit or its quants blocks it
      LOOP AT ls_wm-t_ltap INTO DATA(ls_open) WHERE pquit IS INITIAL AND ( vlenr = ls_lein-lenum OR nlenr = ls_lein-lenum ).
        zabaputil_cl_util_util_context=>bapi_msg_add_text(
          EXPORTING iv_text    = |Storage unit { zabaputil_cl_bus_mock=>plain( ls_lein-lenum ) } has the open transfer order | &&
                                 |{ zabaputil_cl_bus_mock=>plain( ls_open-tanum ) }|
          CHANGING  ct_bapiret = et_bapiret ).
        EXIT.
      ENDLOOP.
      IF ls_lagp-maxle > 0.
        LOOP AT ls_wm-t_ltap INTO ls_open WHERE pquit IS INITIAL AND nltyp = lv_nltyp AND nlpla = lv_nlpla.
          zabaputil_cl_util_util_context=>bapi_msg_add_text(
            EXPORTING iv_text    = |Bin { lv_nltyp } { lv_nlpla } is the destination of the open transfer order | &&
                                   |{ zabaputil_cl_bus_mock=>plain( ls_open-tanum ) }|
            CHANGING  ct_bapiret = et_bapiret ).
          EXIT.
        ENDLOOP.
      ENDIF.
    ENDIF.

    IF zabaputil_cl_util_util_context=>bapi_check_is_error( et_bapiret ) = abap_false.
      DATA(ls_ltak) = zabaputil_cl_bus_wm_to_m=>header_new( EXPORTING iv_bwlvs = iv_bwlvs
                                                            CHANGING  cs_wm    = ls_wm ).
      ls_ltak-hucon = abap_true.
      LOOP AT ls_wm-t_lqua INTO DATA(ls_lqua) WHERE lenum = ls_lein-lenum.
        CLEAR ls_ltap.
        ls_ltap-matnr = ls_lqua-matnr.
        ls_ltap-charg = ls_lqua-charg.
        ls_ltap-bestq = ls_lqua-bestq.
        ls_ltap-meins = ls_lqua-meins.
        ls_ltap-vltyp = ls_lqua-lgtyp.
        ls_ltap-vlpla = ls_lqua-lgpla.
        ls_ltap-vlqnr = ls_lqua-lqnum.
        ls_ltap-vlenr = ls_lein-lenum.
        ls_ltap-vsolm = ls_lqua-verme.
        ls_ltap-nltyp = lv_nltyp.
        ls_ltap-nlpla = lv_nlpla.
        ls_ltap-nlenr = COND #( WHEN lv_nltyp = '001' THEN ls_lein-lenum ).
        zabaputil_cl_bus_wm_to_m=>item_add( CHANGING cs_wm      = ls_wm
                                                      cs_ltak    = ls_ltak
                                                      cs_ltap    = ls_ltap
                                                      ct_bapiret = et_bapiret ).
      ENDLOOP.
      IF ls_ltak-noitm = 0.
        zabaputil_cl_util_util_context=>bapi_msg_add_text(
          EXPORTING iv_text    = |Storage unit { zabaputil_cl_bus_mock=>plain( ls_lein-lenum ) } holds no stock to move|
          CHANGING  ct_bapiret = et_bapiret ).
      ENDIF.
      IF zabaputil_cl_util_util_context=>bapi_check_is_error( et_bapiret ) = abap_false.
        zabaputil_cl_bus_wm_to_m=>order_save( EXPORTING is_ltak    = ls_ltak
                                                        iv_squit   = iv_squit
                                              CHANGING  cs_wm      = ls_wm
                                                        ct_bapiret = et_bapiret ).
      ENDIF.
      IF zabaputil_cl_util_util_context=>bapi_check_is_error( et_bapiret ) = abap_false.
        zabaputil_cl_bus_mock=>wm_set( is_wm     = ls_wm
                                       iv_commit = iv_commit ).
        ev_tanum = zabaputil_cl_bus_mock=>plain( ls_ltak-tanum ).
      ENDIF.
    ENDIF.

    zabaputil_cl_util_util_context=>bapi_finish( CHANGING ct_bapiret  = et_bapiret
                                                          cv_is_error = ev_is_error ).

  ENDMETHOD.

  METHOD su_get.

    DATA(lv_lenum) = zabaputil_cl_bus_mock=>plain( iv_lenum ).
    IF lv_lenum IS INITIAL.
      RETURN.
    ENDIF.
    LOOP AT is_wm-t_lein INTO DATA(ls_lein).
      IF zabaputil_cl_bus_mock=>plain( ls_lein-lenum ) = lv_lenum.
        result = ls_lein.
        RETURN.
      ENDIF.
    ENDLOOP.

  ENDMETHOD.

ENDCLASS.
