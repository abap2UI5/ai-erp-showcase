"! Mock of zabaputil_if_bus_pm_measure - the measuring points of the equipments
"! of plant 1000 and their weekly readings in zabaputil_cl_bus_mock=>pm_get( )
CLASS zabaputil_cl_bus_pm_measure_m DEFINITION
  PUBLIC
  FINAL
  CREATE PUBLIC.

  PUBLIC SECTION.

    INTERFACES zabaputil_if_bus_pm_measure.

  PROTECTED SECTION.
  PRIVATE SECTION.

    "! A measuring point of the sample - initial when there is none
    CLASS-METHODS point_get
      IMPORTING
        is_pm         TYPE zabaputil_cl_bus_mock=>ty_s_pm
        iv_point      TYPE clike
      RETURNING
        VALUE(result) TYPE zabaputil_if_bus_pm_measure=>ty_s_imptt.

    "! The last valid measurement document of a point - initial when there is none
    CLASS-METHODS last_get
      IMPORTING
        is_pm         TYPE zabaputil_cl_bus_mock=>ty_s_pm
        iv_point      TYPE clike
      RETURNING
        VALUE(result) TYPE zabaputil_if_bus_pm_measure=>ty_s_imrg.

ENDCLASS.


CLASS zabaputil_cl_bus_pm_measure_m IMPLEMENTATION.

  METHOD zabaputil_if_bus_pm_measure~create.

    DATA lv_value TYPE p LENGTH 16 DECIMALS 4.

    CLEAR: ev_mdocm, ev_is_error, et_bapiret.

    DATA(ls_pm) = zabaputil_cl_bus_mock=>pm_get( ).
    DATA(ls_point) = point_get( is_pm    = ls_pm
                                iv_point = iv_point ).
    " the decimal character of the user: a comma or a point
    DATA(lv_text) = condense( translate( val  = |{ iv_value }|
                                         from = `,`
                                         to   = `.` ) ).

    IF ls_point IS INITIAL.
      zabaputil_cl_util_util_context=>bapi_msg_add_text( EXPORTING iv_text    = |Measuring point { zabaputil_cl_bus_mock=>plain( iv_point ) } does not exist|
                                                         CHANGING  ct_bapiret = et_bapiret ).
    ELSEIF lv_text IS INITIAL OR lv_text CN `0123456789.-`.
      zabaputil_cl_util_util_context=>bapi_msg_add_text( EXPORTING iv_text    = |{ iv_value } is not a number|
                                                         CHANGING  ct_bapiret = et_bapiret ).
    ELSE.
      lv_value = lv_text.
      DATA(ls_last) = last_get( is_pm    = ls_pm
                                iv_point = ls_point-point ).
      IF ls_point-indct = abap_true AND ls_last IS NOT INITIAL AND lv_value < ls_last-cntrr.
        zabaputil_cl_util_util_context=>bapi_msg_add_text( EXPORTING iv_text    = |The counter reading { lv_text } is below the last one|
                                                           CHANGING  ct_bapiret = et_bapiret ).
      ELSE.
        ls_pm-last_mdocm = ls_pm-last_mdocm + 1.
        DATA(ls_imrg) = VALUE zabaputil_if_bus_pm_measure=>ty_s_imrg(
                                  mdocm = |{ ls_pm-last_mdocm WIDTH = 20 ALIGN = RIGHT PAD = '0' }|
                                  point = ls_point-point
                                  idate = iv_date
                                  itime = iv_time
                                  erdat = iv_date
                                  eruhr = iv_time
                                  ernam = iv_reader
                                  readr = iv_reader
                                  mdtxt = iv_text
                                  recdu = COND #( WHEN iv_unit IS NOT INITIAL THEN iv_unit ELSE ls_point-mrngu ) ).
        IF ls_point-indct = abap_true.
          ls_imrg-cntrr  = lv_value.
          ls_imrg-cntrri = 'X'.
          IF ls_last IS NOT INITIAL.
            ls_imrg-cdiff  = lv_value - ls_last-cntrr.
            ls_imrg-cdiffi = 'X'.
          ENDIF.
        ELSE.
          ls_imrg-recdv  = lv_value.
          ls_imrg-recdvi = 'X'.
        ENDIF.
        INSERT ls_imrg INTO TABLE ls_pm-t_imrg.
        zabaputil_cl_bus_mock=>pm_set( is_pm     = ls_pm
                                       iv_commit = iv_commit ).
        ev_mdocm = ls_imrg-mdocm.
      ENDIF.
    ENDIF.

    zabaputil_cl_util_util_context=>bapi_finish( CHANGING ct_bapiret  = et_bapiret
                                                          cv_is_error = ev_is_error ).

  ENDMETHOD.

  METHOD zabaputil_if_bus_pm_measure~read_last.

    CLEAR: es_imrg, ev_is_error, et_bapiret.

    DATA(ls_pm) = zabaputil_cl_bus_mock=>pm_get( ).
    DATA(ls_point) = point_get( is_pm    = ls_pm
                                iv_point = iv_point ).
    IF ls_point IS INITIAL.
      zabaputil_cl_util_util_context=>bapi_msg_add_text( EXPORTING iv_text    = |Measuring point { zabaputil_cl_bus_mock=>plain( iv_point ) } does not exist|
                                                         CHANGING  ct_bapiret = et_bapiret ).
    ELSE.
      es_imrg = last_get( is_pm    = ls_pm
                          iv_point = ls_point-point ).
      IF es_imrg IS INITIAL.
        zabaputil_cl_util_util_context=>bapi_msg_add_text( EXPORTING iv_text    = |Measuring point { zabaputil_cl_bus_mock=>plain( iv_point ) } has no measurement document|
                                                           CHANGING  ct_bapiret = et_bapiret ).
      ENDIF.
    ENDIF.

    zabaputil_cl_util_util_context=>bapi_finish( CHANGING ct_bapiret  = et_bapiret
                                                          cv_is_error = ev_is_error ).

  ENDMETHOD.

  METHOD zabaputil_if_bus_pm_measure~read_point.

    CLEAR: es_impt, ev_is_error, et_bapiret.

    DATA(ls_point) = point_get( is_pm    = zabaputil_cl_bus_mock=>pm_get( )
                                iv_point = iv_point ).
    IF ls_point IS INITIAL.
      zabaputil_cl_util_util_context=>bapi_msg_add_text( EXPORTING iv_text    = |Measuring point { zabaputil_cl_bus_mock=>plain( iv_point ) } does not exist|
                                                         CHANGING  ct_bapiret = et_bapiret ).
    ELSE.
      es_impt = CORRESPONDING #( ls_point ).
    ENDIF.

    zabaputil_cl_util_util_context=>bapi_finish( CHANGING ct_bapiret  = et_bapiret
                                                          cv_is_error = ev_is_error ).

  ENDMETHOD.

  METHOD zabaputil_if_bus_pm_measure~read_last_document.

    CLEAR: es_imrg, es_impt, ev_is_error, et_bapiret.

    zabaputil_if_bus_pm_measure~read_point( EXPORTING iv_point    = iv_point
                                            IMPORTING es_impt     = es_impt
                                                      ev_is_error = ev_is_error
                                                      et_bapiret  = et_bapiret ).
    IF ev_is_error = abap_false.
      zabaputil_if_bus_pm_measure~read_last( EXPORTING iv_point    = iv_point
                                             IMPORTING es_imrg     = es_imrg
                                                       ev_is_error = ev_is_error
                                                       et_bapiret  = et_bapiret ).
    ENDIF.

  ENDMETHOD.

  METHOD zabaputil_if_bus_pm_measure~read_points_list.

    CLEAR: et_imptt, ev_is_error, et_bapiret.

    LOOP AT zabaputil_cl_bus_mock=>pm_get( )-t_impt INTO DATA(ls_impt).
      IF zabaputil_cl_bus_mock=>range_match( iv_value = ls_impt-point it_range = it_point ) = abap_false
          OR zabaputil_cl_bus_mock=>range_match( iv_value = ls_impt-mpobj it_range = it_mpobj ) = abap_false
          OR zabaputil_cl_bus_mock=>selopt_match( is_row = ls_impt it_selopt = it_selopt ) = abap_false.
        CONTINUE.
      ENDIF.
      INSERT ls_impt INTO TABLE et_imptt.
      IF iv_max_rows > 0 AND lines( et_imptt ) >= iv_max_rows.
        EXIT.
      ENDIF.
    ENDLOOP.

    zabaputil_cl_util_util_context=>bapi_finish( CHANGING ct_bapiret  = et_bapiret
                                                          cv_is_error = ev_is_error ).

  ENDMETHOD.

  METHOD zabaputil_if_bus_pm_measure~read_documents_list.

    CLEAR: et_imrg, ev_is_error, et_bapiret.

    LOOP AT zabaputil_cl_bus_mock=>pm_get( )-t_imrg INTO DATA(ls_imrg).
      IF zabaputil_cl_bus_mock=>range_match( iv_value = ls_imrg-point it_range = it_point ) = abap_false
          OR zabaputil_cl_bus_mock=>range_match( iv_value = ls_imrg-mdocm it_range = it_mdocm ) = abap_false
          OR zabaputil_cl_bus_mock=>range_match( iv_value = ls_imrg-idate it_range = it_idate ) = abap_false
          OR zabaputil_cl_bus_mock=>range_match( iv_value = ls_imrg-cancl it_range = it_cancl ) = abap_false
          OR zabaputil_cl_bus_mock=>selopt_match( is_row = ls_imrg it_selopt = it_selopt ) = abap_false.
        CONTINUE.
      ENDIF.
      INSERT ls_imrg INTO TABLE et_imrg.
      IF iv_max_rows > 0 AND lines( et_imrg ) >= iv_max_rows.
        EXIT.
      ENDIF.
    ENDLOOP.
    SORT et_imrg BY point idate itime mdocm.

    zabaputil_cl_util_util_context=>bapi_finish( CHANGING ct_bapiret  = et_bapiret
                                                          cv_is_error = ev_is_error ).

  ENDMETHOD.

  METHOD point_get.

    DATA(lv_point) = zabaputil_cl_bus_mock=>plain( iv_point ).
    LOOP AT is_pm-t_impt INTO DATA(ls_impt).
      IF zabaputil_cl_bus_mock=>plain( ls_impt-point ) = lv_point.
        result = ls_impt.
        RETURN.
      ENDIF.
    ENDLOOP.

  ENDMETHOD.

  METHOD last_get.

    LOOP AT is_pm-t_imrg INTO DATA(ls_imrg) WHERE point = iv_point AND cancl = abap_false.
      IF result IS INITIAL OR ls_imrg-idate > result-idate
          OR ( ls_imrg-idate = result-idate AND ls_imrg-itime >= result-itime ).
        result = ls_imrg.
      ENDIF.
    ENDLOOP.

  ENDMETHOD.

ENDCLASS.
