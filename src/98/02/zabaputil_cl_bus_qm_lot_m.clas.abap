"! Mock of zabaputil_if_bus_qm_lot
CLASS zabaputil_cl_bus_qm_lot_m DEFINITION
  PUBLIC
  FINAL
  CREATE PUBLIC.

  PUBLIC SECTION.

    INTERFACES zabaputil_if_bus_qm_lot.

  PROTECTED SECTION.
  PRIVATE SECTION.

    "! The value of a component of a structure as text - empty when it has none
    CLASS-METHODS field_get
      IMPORTING
        is_row        TYPE any
        iv_name       TYPE clike
      RETURNING
        VALUE(result) TYPE string.

    "! The code of the selected set a single result names (CODE_GRP1, CODE1) for a coded
    "! characteristic - initial when the set has no such code
    CLASS-METHODS code_find
      IMPORTING
        is_qm         TYPE zabaputil_cl_bus_mock=>ty_s_qm
        is_qamv       TYPE zabaputil_if_bus_qm_lot=>ty_s_qamv
        iv_werks      TYPE clike
        is_single     TYPE any
      RETURNING
        VALUE(result) TYPE zabaputil_if_bus_qm_lot=>ty_s_qpac.

    "! A number as the user or a BAPI writes it (decimal comma or point) - abap_false
    "! in ev_ok when it is none
    CLASS-METHODS number_get
      IMPORTING
        iv_text  TYPE clike
      EXPORTING
        ev_value TYPE decfloat34
        ev_ok    TYPE abap_bool.

ENDCLASS.


CLASS zabaputil_cl_bus_qm_lot_m IMPLEMENTATION.

  METHOD zabaputil_if_bus_qm_lot~read.

    CLEAR: es_qals, ev_is_error, et_bapiret.

    DATA(lv_lot) = CONV zabaputil_if_bus_qm_lot=>ty_s_qals-prueflos( zabaputil_cl_bus_mock=>plain( iv_prueflos ) ).
    DATA(lt_qals) = zabaputil_cl_bus_mock=>qm_get( )-t_qals.
    READ TABLE lt_qals INTO es_qals WITH KEY prueflos = lv_lot.
    IF sy-subrc <> 0.
      zabaputil_cl_util_util_context=>bapi_msg_add_text( EXPORTING iv_text    = |Inspection lot { zabaputil_cl_bus_mock=>plain( iv_prueflos ) } does not exist|
                                                         CHANGING  ct_bapiret = et_bapiret ).
    ENDIF.

    zabaputil_cl_util_util_context=>bapi_finish( CHANGING ct_bapiret  = et_bapiret
                                                          cv_is_error = ev_is_error ).

  ENDMETHOD.

  METHOD zabaputil_if_bus_qm_lot~set_usage_decision.

    DATA lv_free    TYPE decfloat34.
    DATA lv_scrap   TYPE decfloat34.
    DATA lv_blocked TYPE decfloat34.
    DATA lv_ok      TYPE abap_bool.

    CLEAR: ev_is_error, et_bapiret.

    DATA(ls_qm) = zabaputil_cl_bus_mock=>qm_get( ).
    DATA(lv_lot) = CONV zabaputil_if_bus_qm_lot=>ty_s_qals-prueflos( zabaputil_cl_bus_mock=>plain( iv_prueflos ) ).
    READ TABLE ls_qm-t_qals INTO DATA(ls_qals) WITH KEY prueflos = lv_lot.
    DATA(lv_code)  = to_upper( condense( field_get( is_row  = is_ud
                                                    iv_name = `UD_CODE` ) ) ).
    DATA(lv_group) = to_upper( condense( field_get( is_row  = is_ud
                                                    iv_name = `UD_CODE_GROUP` ) ) ).
    DATA(ls_code) = VALUE zabaputil_if_bus_qm_notif=>ty_s_qaica( ).
    LOOP AT ls_qm-t_qaica INTO DATA(ls_qaica) WHERE katalogart = '3' AND code = lv_code.
      IF lv_group IS INITIAL OR ls_qaica-codegruppe = lv_group.
        ls_code = ls_qaica.
        EXIT.
      ENDIF.
    ENDLOOP.

    IF is_stock IS SUPPLIED.
      number_get( EXPORTING iv_text  = field_get( is_row  = is_stock
                                                  iv_name = `UNRESTRICTED_USE` )
                  IMPORTING ev_value = lv_free ).
      number_get( EXPORTING iv_text  = field_get( is_row  = is_stock
                                                  iv_name = `SCRAP` )
                  IMPORTING ev_value = lv_scrap ).
      number_get( EXPORTING iv_text  = field_get( is_row  = is_stock
                                                  iv_name = `BLOCKED` )
                  IMPORTING ev_value = lv_blocked ).
    ENDIF.
    lv_ok = xsdbool( lv_free >= 0 AND lv_scrap >= 0 AND lv_blocked >= 0 ).

    IF ls_qals IS INITIAL.
      zabaputil_cl_util_util_context=>bapi_msg_add_text( EXPORTING iv_text    = |Inspection lot { zabaputil_cl_bus_mock=>plain( iv_prueflos ) } does not exist|
                                                         CHANGING  ct_bapiret = et_bapiret ).
    ELSEIF ls_qals-stat35 IS NOT INITIAL.
      zabaputil_cl_util_util_context=>bapi_msg_add_text( EXPORTING iv_text    = |The usage decision of lot { zabaputil_cl_bus_mock=>plain( lv_lot ) } has been made already|
                                                         CHANGING  ct_bapiret = et_bapiret ).
    ELSEIF ls_code IS INITIAL.
      zabaputil_cl_util_util_context=>bapi_msg_add_text( EXPORTING iv_text    = |Usage decision code { lv_code } does not exist|
                                                         CHANGING  ct_bapiret = et_bapiret ).
    ELSEIF lv_ok = abap_false OR lv_free + lv_scrap + lv_blocked > ls_qals-losmenge - ls_qals-gesstichpr.
      zabaputil_cl_util_util_context=>bapi_msg_add_text( EXPORTING iv_text    = |The quantities exceed the inspection stock of lot { zabaputil_cl_bus_mock=>plain( lv_lot ) }|
                                                         CHANGING  ct_bapiret = et_bapiret ).
    ELSE.
      DATA(ls_now) = zabaputil_cl_util_util_context=>time_get_utc_now( ).
      LOOP AT ls_qm-t_qals ASSIGNING FIELD-SYMBOL(<ls_qals>) WHERE prueflos = lv_lot.
        <ls_qals>-stat35   = 'X'.
        <ls_qals>-insmk    = ''.
        <ls_qals>-lmenge01 = lv_free.
        <ls_qals>-lmenge02 = lv_scrap.
        <ls_qals>-lmenge03 = <ls_qals>-gesstichpr.
        <ls_qals>-lmenge04 = lv_blocked.
        <ls_qals>-aenderer = zabaputil_cl_util_util_context=>context_get_user_tech( ).
        <ls_qals>-aenderdat = ls_now-date.
      ENDLOOP.
      INSERT VALUE #( prueflos   = lv_lot
                      kzart      = 'L'
                      zaehler    = '000001'
                      vkatart    = '3'
                      vwerks     = ls_qals-werk
                      vauswahlmg = ls_code-codegruppe
                      vcodegrp   = ls_code-codegruppe
                      vcode      = ls_code-code
                      vbewertung = ls_code-bewertung
                      vname      = zabaputil_cl_util_util_context=>context_get_user_tech( )
                      vdatum     = ls_now-date
                      vezeiterf  = ls_now-time ) INTO TABLE ls_qm-t_qave.
      zabaputil_cl_bus_mock=>qm_set( is_qm     = ls_qm
                                     iv_commit = iv_commit ).
      zabaputil_cl_util_util_context=>bapi_msg_add_text( EXPORTING iv_text    = |Usage decision { ls_code-code } recorded for lot { zabaputil_cl_bus_mock=>plain( lv_lot ) }|
                                                                   iv_type    = 'S'
                                                         CHANGING  ct_bapiret = et_bapiret ).
    ENDIF.

    zabaputil_cl_util_util_context=>bapi_finish( CHANGING ct_bapiret  = et_bapiret
                                                          cv_is_error = ev_is_error ).

  ENDMETHOD.

  METHOD zabaputil_if_bus_qm_lot~read_list.

    CLEAR: et_qals, ev_is_error, et_bapiret.

    LOOP AT zabaputil_cl_bus_mock=>qm_get( )-t_qals INTO DATA(ls_qals).
      IF zabaputil_cl_bus_mock=>range_match( iv_value = ls_qals-prueflos it_range = it_prueflos ) = abap_false
          OR zabaputil_cl_bus_mock=>range_match( iv_value = ls_qals-werk it_range = it_werk ) = abap_false
          OR zabaputil_cl_bus_mock=>range_match( iv_value = ls_qals-art it_range = it_art ) = abap_false
          OR zabaputil_cl_bus_mock=>range_match( iv_value = ls_qals-matnr it_range = it_matnr ) = abap_false
          OR zabaputil_cl_bus_mock=>range_match( iv_value = ls_qals-charg it_range = it_charg ) = abap_false
          OR zabaputil_cl_bus_mock=>range_match( iv_value = ls_qals-herkunft it_range = it_herkunft ) = abap_false
          OR zabaputil_cl_bus_mock=>selopt_match( is_row = ls_qals it_selopt = it_selopt ) = abap_false.
        CONTINUE.
      ENDIF.
      INSERT ls_qals INTO TABLE et_qals.
      IF iv_max_rows > 0 AND lines( et_qals ) >= iv_max_rows.
        EXIT.
      ENDIF.
    ENDLOOP.

    zabaputil_cl_util_util_context=>bapi_finish( CHANGING ct_bapiret  = et_bapiret
                                                          cv_is_error = ev_is_error ).

  ENDMETHOD.

  METHOD zabaputil_if_bus_qm_lot~read_results.

    CLEAR: et_qamv, et_qase, ev_is_error, et_bapiret.

    IF it_prueflos IS INITIAL.
      zabaputil_cl_util_util_context=>bapi_msg_add_text( EXPORTING iv_text    = `Give the inspection lots`
                                                         CHANGING  ct_bapiret = et_bapiret ).
    ELSE.
      DATA(ls_qm) = zabaputil_cl_bus_mock=>qm_get( ).
      LOOP AT ls_qm-t_qamv INTO DATA(ls_qamv).
        IF zabaputil_cl_bus_mock=>range_match( iv_value = ls_qamv-prueflos it_range = it_prueflos ) = abap_true
            AND zabaputil_cl_bus_mock=>range_match( iv_value = ls_qamv-merknr it_range = it_merknr ) = abap_true.
          INSERT ls_qamv INTO TABLE et_qamv.
        ENDIF.
      ENDLOOP.
      LOOP AT ls_qm-t_qase INTO DATA(ls_qase).
        IF zabaputil_cl_bus_mock=>range_match( iv_value = ls_qase-prueflos it_range = it_prueflos ) = abap_true
            AND zabaputil_cl_bus_mock=>range_match( iv_value = ls_qase-merknr it_range = it_merknr ) = abap_true.
          INSERT ls_qase INTO TABLE et_qase.
        ENDIF.
      ENDLOOP.
      SORT et_qamv BY prueflos vorglfnr merknr.
      SORT et_qase BY prueflos vorglfnr merknr detailerg.
    ENDIF.

    zabaputil_cl_util_util_context=>bapi_finish( CHANGING ct_bapiret  = et_bapiret
                                                          cv_is_error = ev_is_error ).

  ENDMETHOD.

  METHOD zabaputil_if_bus_qm_lot~record_results.

    DATA lv_value TYPE decfloat34.
    DATA lv_ok    TYPE abap_bool.
    DATA lv_count TYPE i.
    DATA ls_qase  TYPE zabaputil_if_bus_qm_lot=>ty_s_qase.
    DATA ls_qamv  TYPE zabaputil_if_bus_qm_lot=>ty_s_qamv.
    FIELD-SYMBOLS <ls_single> TYPE any.

    CLEAR: ev_is_error, et_bapiret.

    DATA(ls_qm) = zabaputil_cl_bus_mock=>qm_get( ).
    DATA(lv_lot) = CONV zabaputil_if_bus_qm_lot=>ty_s_qals-prueflos( zabaputil_cl_bus_mock=>plain( iv_prueflos ) ).
    DATA(lv_oper) = CONV zabaputil_if_bus_qm_lot=>ty_s_qamv-vorglfnr( zabaputil_cl_bus_mock=>plain( iv_vorglfnr ) ).
    READ TABLE ls_qm-t_qals INTO DATA(ls_qals) WITH KEY prueflos = lv_lot.

    IF ls_qals IS INITIAL.
      zabaputil_cl_util_util_context=>bapi_msg_add_text( EXPORTING iv_text    = |Inspection lot { zabaputil_cl_bus_mock=>plain( iv_prueflos ) } does not exist|
                                                         CHANGING  ct_bapiret = et_bapiret ).
    ELSEIF ls_qals-stat35 IS NOT INITIAL.
      zabaputil_cl_util_util_context=>bapi_msg_add_text( EXPORTING iv_text    = |Lot { zabaputil_cl_bus_mock=>plain( lv_lot ) } has a usage decision: no more results|
                                                         CHANGING  ct_bapiret = et_bapiret ).
    ELSE.
      " every row is checked before one is taken
      LOOP AT it_single ASSIGNING <ls_single>.
        DATA(lv_char) = CONV zabaputil_if_bus_qm_lot=>ty_s_qamv-merknr( zabaputil_cl_bus_mock=>plain( field_get( is_row  = <ls_single>
                                                                                                                 iv_name = `INSPCHAR` ) ) ).
        number_get( EXPORTING iv_text  = field_get( is_row  = <ls_single>
                                                    iv_name = `RES_VALUE` )
                    IMPORTING ev_ok    = lv_ok ).
        CLEAR ls_qamv.
        READ TABLE ls_qm-t_qamv INTO ls_qamv WITH KEY prueflos = lv_lot vorglfnr = lv_oper merknr = lv_char.
        IF sy-subrc <> 0.
          zabaputil_cl_util_util_context=>bapi_msg_add_text( EXPORTING iv_text    = |Characteristic { zabaputil_cl_bus_mock=>plain( lv_char ) } is not in operation { lv_oper } of lot { zabaputil_cl_bus_mock=>plain( lv_lot ) }|
                                                             CHANGING  ct_bapiret = et_bapiret ).
        ELSEIF ls_qamv-katab1 IS NOT INITIAL.
          " a coded characteristic: a code of its selected set
          IF code_find( is_qm     = ls_qm
                        is_qamv   = ls_qamv
                        iv_werks  = ls_qals-werk
                        is_single = <ls_single> ) IS INITIAL.
            zabaputil_cl_util_util_context=>bapi_msg_add_text( EXPORTING iv_text    = |Code { field_get( is_row  = <ls_single>
                                                                                                         iv_name = `CODE1` ) } is not in the selected set { ls_qamv-auswmenge1 } of characteristic { zabaputil_cl_bus_mock=>plain( lv_char ) }|
                                                               CHANGING  ct_bapiret = et_bapiret ).
          ENDIF.
        ELSEIF lv_ok = abap_false.
          zabaputil_cl_util_util_context=>bapi_msg_add_text( EXPORTING iv_text    = |{ field_get( is_row  = <ls_single>
                                                                                                      iv_name = `RES_VALUE` ) } is not a number|
                                                             CHANGING  ct_bapiret = et_bapiret ).
        ENDIF.
      ENDLOOP.

      IF et_bapiret IS INITIAL.
        DATA(ls_now) = zabaputil_cl_util_util_context=>time_get_utc_now( ).
        LOOP AT it_single ASSIGNING <ls_single>.
          lv_char = zabaputil_cl_bus_mock=>plain( field_get( is_row  = <ls_single>
                                                             iv_name = `INSPCHAR` ) ).
          number_get( EXPORTING iv_text  = field_get( is_row  = <ls_single>
                                                      iv_name = `RES_VALUE` )
                      IMPORTING ev_value = lv_value ).
          READ TABLE ls_qm-t_qamv INTO ls_qamv WITH KEY prueflos = lv_lot vorglfnr = lv_oper merknr = lv_char.
          CLEAR ls_qase.
          ls_qase-prueflos   = lv_lot.
          ls_qase-vorglfnr   = lv_oper.
          ls_qase-merknr     = lv_char.
          ls_qase-detailerg  = zabaputil_cl_bus_mock=>plain( field_get( is_row  = <ls_single>
                                                                        iv_name = `RES_NO` ) ).
          ls_qase-messwert   = round( val = lv_value
                                      dec = ls_qamv-stellen ).
          ls_qase-mbewertg   = COND #( WHEN ls_qase-messwert > ls_qamv-toleranzob OR ls_qase-messwert < ls_qamv-toleranzun
                                       THEN 'R' ELSE 'A' ).
          IF ls_qamv-katab1 IS NOT INITIAL.
            " the code is the result, its valuation that of the selected set
            DATA(ls_code) = code_find( is_qm     = ls_qm
                                       is_qamv   = ls_qamv
                                       iv_werks  = ls_qals-werk
                                       is_single = <ls_single> ).
            ls_qase-messwert   = 0.
            ls_qase-katalgart1 = ls_code-katalogart.
            ls_qase-gruppe1    = ls_code-codegruppe.
            ls_qase-code1      = ls_code-code.
            ls_qase-mbewertg   = ls_code-bewertung.
          ENDIF.
          ls_qase-pruefer    = zabaputil_cl_util_util_context=>context_get_user_tech( ).
          ls_qase-pruefdatuv = ls_now-date.
          ls_qase-pruefzeitv = ls_now-time.
          DELETE ls_qm-t_qase WHERE prueflos = lv_lot AND vorglfnr = lv_oper AND merknr = lv_char
                                AND detailerg = ls_qase-detailerg.
          INSERT ls_qase INTO TABLE ls_qm-t_qase.
          lv_count = lv_count + 1.
        ENDLOOP.
        SORT ls_qm-t_qase BY prueflos vorglfnr merknr detailerg.
        zabaputil_cl_bus_mock=>qm_set( is_qm     = ls_qm
                                       iv_commit = iv_commit ).
        zabaputil_cl_util_util_context=>bapi_msg_add_text( EXPORTING iv_text    = |{ lv_count } results recorded for lot { zabaputil_cl_bus_mock=>plain( lv_lot ) }|
                                                                     iv_type    = 'S'
                                                           CHANGING  ct_bapiret = et_bapiret ).
      ENDIF.
    ENDIF.

    zabaputil_cl_util_util_context=>bapi_finish( CHANGING ct_bapiret  = et_bapiret
                                                          cv_is_error = ev_is_error ).

  ENDMETHOD.

  METHOD zabaputil_if_bus_qm_lot~read_usage_decision.

    CLEAR: es_qave, ev_is_error, et_bapiret.

    DATA(ls_qm) = zabaputil_cl_bus_mock=>qm_get( ).
    DATA(lv_lot) = CONV zabaputil_if_bus_qm_lot=>ty_s_qals-prueflos( zabaputil_cl_bus_mock=>plain( iv_prueflos ) ).
    IF NOT line_exists( ls_qm-t_qals[ prueflos = lv_lot ] ).
      zabaputil_cl_util_util_context=>bapi_msg_add_text( EXPORTING iv_text    = |Inspection lot { zabaputil_cl_bus_mock=>plain( iv_prueflos ) } does not exist|
                                                         CHANGING  ct_bapiret = et_bapiret ).
    ELSE.
      READ TABLE ls_qm-t_qave INTO es_qave WITH KEY prueflos = lv_lot.
    ENDIF.

    zabaputil_cl_util_util_context=>bapi_finish( CHANGING ct_bapiret  = et_bapiret
                                                          cv_is_error = ev_is_error ).

  ENDMETHOD.

  METHOD zabaputil_if_bus_qm_lot~read_selected_set.

    CLEAR: et_qpac, ev_is_error, et_bapiret.

    DATA(lv_werks) = to_upper( condense( |{ iv_werks }| ) ).
    DATA(lv_set)   = to_upper( condense( |{ iv_auswahlmge }| ) ).
    DATA(lv_type)  = to_upper( condense( |{ iv_katalogart }| ) ).
    DATA(lt_qpac)  = zabaputil_cl_bus_mock=>qm_get( )-t_qpac.
    LOOP AT lt_qpac INTO DATA(ls_qpac) WHERE auswahlmge = lv_set AND katalogart = lv_type.
      IF lv_werks IS INITIAL OR ls_qpac-werks = lv_werks.
        INSERT ls_qpac INTO TABLE et_qpac.
      ENDIF.
    ENDLOOP.
    IF et_qpac IS INITIAL.
      zabaputil_cl_util_util_context=>bapi_msg_add_text( EXPORTING iv_text    = |Selected set { lv_set } does not exist in plant { lv_werks }|
                                                         CHANGING  ct_bapiret = et_bapiret ).
    ENDIF.
    SORT et_qpac BY codegruppe code.

    zabaputil_cl_util_util_context=>bapi_finish( CHANGING ct_bapiret  = et_bapiret
                                                          cv_is_error = ev_is_error ).

  ENDMETHOD.

  METHOD code_find.

    DATA(lv_group) = to_upper( field_get( is_row  = is_single
                                          iv_name = `CODE_GRP1` ) ).
    DATA(lv_code)  = to_upper( field_get( is_row  = is_single
                                          iv_name = `CODE1` ) ).
    DATA(lv_werks) = COND string( WHEN is_qamv-auswmgwrk1 IS NOT INITIAL THEN is_qamv-auswmgwrk1 ELSE iv_werks ).
    IF lv_code IS INITIAL.
      RETURN.
    ENDIF.
    LOOP AT is_qm-t_qpac INTO DATA(ls_qpac)
        WHERE werks = lv_werks AND katalogart = is_qamv-katalgart1 AND auswahlmge = is_qamv-auswmenge1
          AND code = lv_code.
      IF lv_group IS INITIAL OR ls_qpac-codegruppe = lv_group.
        result = ls_qpac.
        RETURN.
      ENDIF.
    ENDLOOP.

  ENDMETHOD.

  METHOD field_get.

    FIELD-SYMBOLS <lv_value> TYPE any.

    ASSIGN COMPONENT iv_name OF STRUCTURE is_row TO <lv_value>.
    IF sy-subrc = 0.
      result = condense( |{ <lv_value> }| ).
    ENDIF.

  ENDMETHOD.

  METHOD number_get.

    CLEAR: ev_value, ev_ok.
    DATA(lv_text) = condense( translate( val  = |{ iv_text }|
                                         from = `,`
                                         to   = `.` ) ).
    IF lv_text IS INITIAL.
      ev_ok = abap_true.
      RETURN.
    ENDIF.
    TRY.
        ev_value = lv_text.
        ev_ok = abap_true.
      CATCH cx_root.
        ev_ok = abap_false.
    ENDTRY.

  ENDMETHOD.

ENDCLASS.
