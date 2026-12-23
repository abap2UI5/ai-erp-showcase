"! Mock of zabaputil_if_bus_ewm_mfg
CLASS zabaputil_cl_bus_ewm_mfg_m DEFINITION
  PUBLIC
  FINAL
  CREATE PUBLIC.

  PUBLIC SECTION.

    INTERFACES zabaputil_if_bus_ewm_mfg.

  PROTECTED SECTION.
  PRIVATE SECTION.

    "! A component of a structure given by name - initial when it has none
    CLASS-METHODS component_get
      IMPORTING
        is_row        TYPE any
        iv_name       TYPE clike
      RETURNING
        VALUE(result) TYPE string.

ENDCLASS.


CLASS zabaputil_cl_bus_ewm_mfg_m IMPLEMENTATION.

  METHOD zabaputil_if_bus_ewm_mfg~post_consumption.

    DATA lv_lgnum TYPE c LENGTH 4.
    DATA lv_quan  TYPE zabaputil_cl_bus_mock=>ty_ewm_quan.
    DATA lv_left  TYPE zabaputil_cl_bus_mock=>ty_ewm_quan.
    DATA lv_take  TYPE zabaputil_cl_bus_mock=>ty_ewm_quan.
    DATA lv_index TYPE i.
    FIELD-SYMBOLS <ls_pmr>   TYPE zabaputil_if_bus_ewm_mfg=>ty_s_cons_overview.
    FIELD-SYMBOLS <ls_quant> TYPE zabaputil_if_bus_ewm_stock=>ty_s_stock_mon.

    CLEAR: es_change, ev_is_error, et_bapiret.

    DATA(ls_ewm) = zabaputil_cl_bus_mock=>ewm_get( ).
    lv_lgnum = to_upper( component_get( is_row  = is_static
                                        iv_name = `LGNUM` ) ).
    DATA(lv_docno)  = zabaputil_cl_bus_mock=>plain( component_get( is_row  = is_static
                                                                   iv_name = `DOCNO` ) ).
    DATA(lv_itemno) = zabaputil_cl_bus_mock=>plain( component_get( is_row  = is_static
                                                                   iv_name = `ITEMNO` ) ).
    DATA(lv_unit)   = to_upper( component_get( is_row  = is_change
                                               iv_name = `UNIT` ) ).
    TRY.
        lv_quan = component_get( is_row  = is_change
                                 iv_name = `QUAN` ).
      CATCH cx_sy_conversion_error.
        CLEAR lv_quan.
    ENDTRY.

    LOOP AT ls_ewm-t_pmr ASSIGNING <ls_pmr> WHERE lgnum = lv_lgnum.
      IF zabaputil_cl_bus_mock=>plain( <ls_pmr>-docno ) = lv_docno AND zabaputil_cl_bus_mock=>plain( <ls_pmr>-itemno ) = lv_itemno.
        lv_index = sy-tabix.
      ENDIF.
    ENDLOOP.

    IF lv_index = 0.
      zabaputil_cl_util_util_context=>bapi_msg_add_text(
        EXPORTING iv_text    = |Item { lv_itemno } of production material request { lv_docno } does not exist in warehouse { lv_lgnum }|
        CHANGING  ct_bapiret = et_bapiret ).
    ELSE.
      READ TABLE ls_ewm-t_pmr ASSIGNING <ls_pmr> INDEX lv_index.
      IF lv_unit IS INITIAL.
        lv_unit = <ls_pmr>-unit.
      ENDIF.
      IF lv_quan <= 0.
        zabaputil_cl_util_util_context=>bapi_msg_add_text( EXPORTING iv_text    = `The quantity to consume must be greater than zero`
                                                           CHANGING  ct_bapiret = et_bapiret ).
      ELSEIF lv_unit <> <ls_pmr>-unit.
        zabaputil_cl_util_util_context=>bapi_msg_add_text(
          EXPORTING iv_text    = |Unit { lv_unit } is not the unit { <ls_pmr>-unit } of the request|
          CHANGING  ct_bapiret = et_bapiret ).
      ELSEIF lv_quan > <ls_pmr>-quan.
        zabaputil_cl_util_util_context=>bapi_msg_add_text(
          EXPORTING iv_text    = |Only { zabaputil_cl_util_util_context=>conv_number_to_string_short( val         = <ls_pmr>-quan
                                                                                                       sep_decimal = '.' ) } | &&
                                 |{ <ls_pmr>-unit } of { <ls_pmr>-matnr } are staged on { <ls_pmr>-lgpla }|
          CHANGING  ct_bapiret = et_bapiret ).
      ELSEIF <ls_pmr>-quan_cons + lv_quan > <ls_pmr>-quan_plan.
        lv_left = <ls_pmr>-quan_plan - <ls_pmr>-quan_cons.
        zabaputil_cl_util_util_context=>bapi_msg_add_text(
          EXPORTING iv_text    = |Only { zabaputil_cl_util_util_context=>conv_number_to_string_short( val         = lv_left
                                                                                                       sep_decimal = '.' ) } | &&
                                 |{ <ls_pmr>-unit } of { <ls_pmr>-matnr } are still to be consumed for the order|
          CHANGING  ct_bapiret = et_bapiret ).
      ENDIF.
    ENDIF.

    IF zabaputil_cl_util_util_context=>bapi_check_is_error( et_bapiret ) = abap_false.
      " the stock leaves the production supply area
      lv_left = lv_quan.
      LOOP AT ls_ewm-t_quant ASSIGNING <ls_quant>
           WHERE lgnum = lv_lgnum AND lgpla = <ls_pmr>-lgpla AND matid = <ls_pmr>-matid AND charg = <ls_pmr>-charg.
        IF <ls_pmr>-huident IS NOT INITIAL
            AND zabaputil_cl_bus_mock=>plain( <ls_quant>-huident ) <> zabaputil_cl_bus_mock=>plain( <ls_pmr>-huident ).
          CONTINUE.
        ENDIF.
        lv_take = nmin( val1 = lv_left
                              val2 = <ls_quant>-quan ).
        <ls_quant>-quan  = <ls_quant>-quan - lv_take.
        <ls_quant>-quana = <ls_quant>-quan.
        lv_left = lv_left - lv_take.
        IF lv_left <= 0.
          EXIT.
        ENDIF.
      ENDLOOP.
      DELETE ls_ewm-t_quant WHERE quan <= 0.

      <ls_pmr>-quan      = <ls_pmr>-quan - lv_quan.
      <ls_pmr>-quan_cons = <ls_pmr>-quan_cons + lv_quan.
      es_change = CORRESPONDING #( <ls_pmr> ).
      es_change-quan = lv_quan.
      zabaputil_cl_bus_mock=>ewm_set( is_ewm    = ls_ewm
                                      iv_commit = iv_commit ).
      zabaputil_cl_util_util_context=>bapi_msg_add_text(
        EXPORTING iv_text    = |Consumption of { zabaputil_cl_util_util_context=>conv_number_to_string_short( val         = lv_quan
                                                                                                             sep_decimal = '.' ) } | &&
                               |{ <ls_pmr>-unit } { <ls_pmr>-matnr } posted for order { zabaputil_cl_bus_mock=>plain( <ls_pmr>-aufnr ) }|
                  iv_type    = 'S'
        CHANGING  ct_bapiret = et_bapiret ).
    ENDIF.

    zabaputil_cl_util_util_context=>bapi_finish( CHANGING ct_bapiret  = et_bapiret
                                                          cv_is_error = ev_is_error ).

  ENDMETHOD.

  METHOD zabaputil_if_bus_ewm_mfg~reverse_consumption.

    CLEAR: es_change, ev_is_completed, ev_is_error, et_bapiret.

    zabaputil_cl_util_util_context=>bapi_msg_add_text( EXPORTING iv_text    = `reverse_consumption( ) of ewm_mfg is not mocked`
                                                       CHANGING  ct_bapiret = et_bapiret ).
    ev_is_error = abap_true.

  ENDMETHOD.

  METHOD zabaputil_if_bus_ewm_mfg~read_pmr_overview.

    DATA lt_docno TYPE string_table.
    DATA lt_aufnr TYPE string_table.
    DATA lv_lgnum TYPE c LENGTH 4.
    FIELD-SYMBOLS <ls_parent> TYPE any.

    CLEAR: et_data, ev_is_error, et_bapiret.

    lv_lgnum = to_upper( condense( iv_lgnum ) ).
    LOOP AT it_data_parent ASSIGNING <ls_parent>.
      DATA(lv_value) = zabaputil_cl_bus_mock=>plain( component_get( is_row  = <ls_parent>
                                                                    iv_name = `DOCNO` ) ).
      IF lv_value IS NOT INITIAL.
        INSERT lv_value INTO TABLE lt_docno.
      ENDIF.
      lv_value = zabaputil_cl_bus_mock=>plain( component_get( is_row  = <ls_parent>
                                                              iv_name = `AUFNR` ) ).
      IF lv_value IS NOT INITIAL.
        INSERT lv_value INTO TABLE lt_aufnr.
      ENDIF.
    ENDLOOP.

    LOOP AT zabaputil_cl_bus_mock=>ewm_get( )-t_pmr INTO DATA(ls_pmr) WHERE lgnum = lv_lgnum.
      DATA(lv_docno) = zabaputil_cl_bus_mock=>plain( ls_pmr-docno ).
      DATA(lv_aufnr) = zabaputil_cl_bus_mock=>plain( ls_pmr-aufnr ).
      IF it_data_parent IS NOT INITIAL
          AND NOT line_exists( lt_docno[ table_line = lv_docno ] )
          AND NOT line_exists( lt_aufnr[ table_line = lv_aufnr ] ).
        CONTINUE.
      ENDIF.
      INSERT ls_pmr INTO TABLE et_data.
    ENDLOOP.

    zabaputil_cl_util_util_context=>bapi_finish( CHANGING ct_bapiret  = et_bapiret
                                                          cv_is_error = ev_is_error ).

  ENDMETHOD.

  METHOD component_get.

    ASSIGN COMPONENT iv_name OF STRUCTURE is_row TO FIELD-SYMBOL(<lv_value>).
    IF sy-subrc = 0.
      result = condense( CONV string( <lv_value> ) ).
    ENDIF.

  ENDMETHOD.

ENDCLASS.
