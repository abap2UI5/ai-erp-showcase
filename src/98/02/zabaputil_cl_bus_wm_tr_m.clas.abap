"! Mock of zabaputil_if_bus_wm_tr, on the LE-WM sample warehouse of zabaputil_cl_bus_mock
"! (wm_get). Without a storage type the movement type decides, as its customizing would: a
"! receipt (101, 501, 561) comes from the goods receipt area 902 and goes where the
"! putaway strategy puts it, anything else goes to the production supply 100 / SUPPLY-01.
CLASS zabaputil_cl_bus_wm_tr_m DEFINITION
  PUBLIC
  FINAL
  CREATE PUBLIC.

  PUBLIC SECTION.

    INTERFACES zabaputil_if_bus_wm_tr.

  PROTECTED SECTION.
  PRIVATE SECTION.

    "! the transfer requirement of the sample warehouse - initial: none
    CLASS-METHODS requirement_get
      IMPORTING
        is_wm         TYPE zabaputil_cl_bus_mock=>ty_s_wm
        iv_tbnum      TYPE clike
      RETURNING
        VALUE(result) TYPE zabaputil_if_bus_wm_tr=>ty_s_ltbk.

ENDCLASS.


CLASS zabaputil_cl_bus_wm_tr_m IMPLEMENTATION.

  METHOD zabaputil_if_bus_wm_tr~create.

    DATA ls_ltbk  TYPE zabaputil_if_bus_wm_tr=>ty_s_ltbk.
    DATA ls_ltbp  TYPE zabaputil_if_bus_wm_tr=>ty_s_ltbp.
    DATA ls_mara  TYPE zabaputil_if_bus_mm_mat=>ty_s_mara.
    DATA lv_menge TYPE zabaputil_if_bus_wm_tr=>ty_s_ltbp-menge.

    CLEAR: ev_tbnum, ev_is_error, et_bapiret.

    lv_menge = iv_menge.
    DATA(ls_wm) = zabaputil_cl_bus_mock=>wm_get( ).
    DATA(ls_mm) = zabaputil_cl_bus_mock=>mm_get( ).
    DATA(lv_matnr) = zabaputil_cl_bus_mock=>plain( iv_matnr ).
    LOOP AT ls_mm-t_mara INTO DATA(ls_found).
      IF zabaputil_cl_bus_mock=>plain( ls_found-matnr ) = lv_matnr.
        ls_mara = ls_found.
        EXIT.
      ENDIF.
    ENDLOOP.
    DATA(lv_bwlvs) = zabaputil_cl_bus_mock=>plain( iv_bwlvs ).

    IF zabaputil_cl_bus_mock=>plain( iv_lgnum ) <> zabaputil_cl_bus_mock=>plain( zabaputil_cl_bus_mock=>c_wm_lgnum ).
      zabaputil_cl_util_util_context=>bapi_msg_add_text( EXPORTING iv_text    = |Warehouse { to_upper( iv_lgnum ) } does not exist|
                                                         CHANGING  ct_bapiret = et_bapiret ).
    ELSEIF to_upper( iv_werks ) <> zabaputil_cl_bus_mock=>c_wm_werks
        OR ( iv_lgort IS NOT INITIAL AND to_upper( iv_lgort ) <> zabaputil_cl_bus_mock=>c_wm_lgort ).
      zabaputil_cl_util_util_context=>bapi_msg_add_text(
        EXPORTING iv_text    = |Plant { to_upper( iv_werks ) } { to_upper( iv_lgort ) } is not managed by warehouse { to_upper( iv_lgnum ) }|
        CHANGING  ct_bapiret = et_bapiret ).
    ELSEIF ls_mara IS INITIAL.
      zabaputil_cl_util_util_context=>bapi_msg_add_text( EXPORTING iv_text    = |Material { lv_matnr } does not exist|
                                                         CHANGING  ct_bapiret = et_bapiret ).
    ELSEIF to_upper( iv_meins ) <> ls_mara-meins.
      zabaputil_cl_util_util_context=>bapi_msg_add_text(
        EXPORTING iv_text    = |Unit { to_upper( iv_meins ) } is not the base unit { ls_mara-meins } of material { lv_matnr }|
        CHANGING  ct_bapiret = et_bapiret ).
    ELSEIF lv_menge <= 0.
      zabaputil_cl_util_util_context=>bapi_msg_add_text( EXPORTING iv_text    = `Enter a quantity greater than zero`
                                                         CHANGING  ct_bapiret = et_bapiret ).
    ELSEIF lv_bwlvs IS INITIAL.
      zabaputil_cl_util_util_context=>bapi_msg_add_text( EXPORTING iv_text    = `Enter a WM movement type`
                                                         CHANGING  ct_bapiret = et_bapiret ).
    ELSE.
      DATA(ls_now) = zabaputil_cl_util_util_context=>time_get_utc_now( ).
      ls_wm-last_tbnum = ls_wm-last_tbnum + 1.
      ls_ltbk-lgnum = zabaputil_cl_bus_mock=>c_wm_lgnum.
      ls_ltbk-tbnum = ls_wm-last_tbnum.
      ls_ltbk-bwlvs = lv_bwlvs.
      ls_ltbk-trart = 'X'.
      ls_ltbk-tbpri = '2'.
      ls_ltbk-bname = zabaputil_cl_util_util_context=>context_get_user_tech( ).
      ls_ltbk-bdatu = ls_now-date.
      ls_ltbk-bzeit = ls_now-time.
      ls_ltbk-betyp = to_upper( iv_betyp ).
      ls_ltbk-benum = to_upper( iv_benum ).
      ls_ltbk-vltyp = to_upper( iv_vltyp ).
      ls_ltbk-vlpla = to_upper( iv_vlpla ).
      ls_ltbk-nltyp = to_upper( iv_nltyp ).
      ls_ltbk-nlpla = to_upper( iv_nlpla ).
      IF ls_ltbk-vltyp IS INITIAL AND ls_ltbk-nltyp IS INITIAL.
        IF lv_bwlvs = `101` OR lv_bwlvs = `501` OR lv_bwlvs = `561`.
          ls_ltbk-vltyp = '902'.
        ELSE.
          ls_ltbk-nltyp = '100'.
          ls_ltbk-nlpla = 'SUPPLY-01'.
        ENDIF.
      ENDIF.
      ls_ltbk-anzps = 1.
      ls_ltbp-lgnum = ls_ltbk-lgnum.
      ls_ltbp-tbnum = ls_ltbk-tbnum.
      ls_ltbp-tbpos = '0001'.
      ls_ltbp-matnr = ls_mara-matnr.
      ls_ltbp-werks = zabaputil_cl_bus_mock=>c_wm_werks.
      ls_ltbp-lgort = zabaputil_cl_bus_mock=>c_wm_lgort.
      ls_ltbp-charg = to_upper( iv_charg ).
      ls_ltbp-menge = lv_menge.
      ls_ltbp-meins = ls_mara-meins.
      ls_ltbp-menga = lv_menge.
      ls_ltbp-altme = ls_mara-meins.
      ls_ltbp-umrez = 1.
      ls_ltbp-umren = 1.
      INSERT ls_ltbk INTO TABLE ls_wm-t_ltbk.
      INSERT ls_ltbp INTO TABLE ls_wm-t_ltbp.
      zabaputil_cl_bus_mock=>wm_set( is_wm     = ls_wm
                                     iv_commit = iv_commit ).
      ev_tbnum = zabaputil_cl_bus_mock=>plain( ls_ltbk-tbnum ).
      zabaputil_cl_util_util_context=>bapi_msg_add_text( EXPORTING iv_text    = |Transfer requirement { ev_tbnum } created|
                                                                   iv_type    = 'S'
                                                         CHANGING  ct_bapiret = et_bapiret ).
    ENDIF.

    zabaputil_cl_util_util_context=>bapi_finish( CHANGING ct_bapiret  = et_bapiret
                                                          cv_is_error = ev_is_error ).

  ENDMETHOD.

  METHOD zabaputil_if_bus_wm_tr~read.

    CLEAR: es_ltbk, et_ltbp, ev_is_error, et_bapiret.

    DATA(ls_wm) = zabaputil_cl_bus_mock=>wm_get( ).
    es_ltbk = requirement_get( is_wm    = ls_wm
                               iv_tbnum = iv_tbnum ).
    IF es_ltbk IS INITIAL OR zabaputil_cl_bus_mock=>plain( iv_lgnum ) <> zabaputil_cl_bus_mock=>plain( es_ltbk-lgnum ).
      CLEAR es_ltbk.
      zabaputil_cl_util_util_context=>bapi_msg_add_text(
        EXPORTING iv_text    = |Transfer requirement { zabaputil_cl_bus_mock=>plain( iv_tbnum ) } does not exist in warehouse { to_upper( iv_lgnum ) }|
        CHANGING  ct_bapiret = et_bapiret ).
    ELSE.
      LOOP AT ls_wm-t_ltbp INTO DATA(ls_ltbp) WHERE tbnum = es_ltbk-tbnum.
        INSERT ls_ltbp INTO TABLE et_ltbp.
      ENDLOOP.
      SORT et_ltbp BY tbpos.
    ENDIF.

    zabaputil_cl_util_util_context=>bapi_finish( CHANGING ct_bapiret  = et_bapiret
                                                          cv_is_error = ev_is_error ).

  ENDMETHOD.

  METHOD zabaputil_if_bus_wm_tr~cancel.

    CLEAR: ev_is_error, et_bapiret.

    DATA(ls_wm) = zabaputil_cl_bus_mock=>wm_get( ).
    DATA(ls_ltbk) = requirement_get( is_wm    = ls_wm
                                     iv_tbnum = iv_tbnum ).
    IF ls_ltbk IS INITIAL OR zabaputil_cl_bus_mock=>plain( iv_lgnum ) <> zabaputil_cl_bus_mock=>plain( ls_ltbk-lgnum ).
      zabaputil_cl_util_util_context=>bapi_msg_add_text(
        EXPORTING iv_text    = |Transfer requirement { zabaputil_cl_bus_mock=>plain( iv_tbnum ) } does not exist in warehouse { to_upper( iv_lgnum ) }|
        CHANGING  ct_bapiret = et_bapiret ).
    ELSEIF ls_ltbk-statu = 'E'.
      zabaputil_cl_util_util_context=>bapi_msg_add_text(
        EXPORTING iv_text    = |Transfer requirement { zabaputil_cl_bus_mock=>plain( ls_ltbk-tbnum ) } is processed completely|
        CHANGING  ct_bapiret = et_bapiret ).
    ELSE.
      LOOP AT ls_wm-t_ltbp ASSIGNING FIELD-SYMBOL(<ls_ltbp>) WHERE tbnum = ls_ltbk-tbnum.
        <ls_ltbp>-elikz = abap_true.
      ENDLOOP.
      LOOP AT ls_wm-t_ltbk ASSIGNING FIELD-SYMBOL(<ls_ltbk>) WHERE tbnum = ls_ltbk-tbnum.
        <ls_ltbk>-statu = 'E'.
      ENDLOOP.
      zabaputil_cl_bus_mock=>wm_set( is_wm     = ls_wm
                                     iv_commit = iv_commit ).
      zabaputil_cl_util_util_context=>bapi_msg_add_text(
        EXPORTING iv_text    = |Transfer requirement { zabaputil_cl_bus_mock=>plain( ls_ltbk-tbnum ) } cancelled|
                  iv_type    = 'S'
        CHANGING  ct_bapiret = et_bapiret ).
    ENDIF.

    zabaputil_cl_util_util_context=>bapi_finish( CHANGING ct_bapiret  = et_bapiret
                                                          cv_is_error = ev_is_error ).

  ENDMETHOD.

  METHOD requirement_get.

    DATA(lv_tbnum) = zabaputil_cl_bus_mock=>plain( iv_tbnum ).
    LOOP AT is_wm-t_ltbk INTO DATA(ls_ltbk).
      IF zabaputil_cl_bus_mock=>plain( ls_ltbk-tbnum ) = lv_tbnum.
        result = ls_ltbk.
        RETURN.
      ENDIF.
    ENDLOOP.

  ENDMETHOD.

ENDCLASS.
