"! Mock of zabaputil_if_bus_ewm_bin
CLASS zabaputil_cl_bus_ewm_bin_m DEFINITION
  PUBLIC
  FINAL
  CREATE PUBLIC.

  PUBLIC SECTION.

    INTERFACES zabaputil_if_bus_ewm_bin.

    CONSTANTS:
      "! The actions maintain( ) takes in the mock - one letter, as the constants
      "! WMEGC_BIN_* are taken to be; to be confirmed on a system
      BEGIN OF cs_action,
        create TYPE c LENGTH 1 VALUE 'I',
        change TYPE c LENGTH 1 VALUE 'U',
        delete TYPE c LENGTH 1 VALUE 'D',
      END OF cs_action.

  PROTECTED SECTION.
  PRIVATE SECTION.

    "! Takes the fields a maintenance row has onto a bin - those of its key and its GUID stay
    CLASS-METHODS fields_take
      IMPORTING
        is_row TYPE any
      CHANGING
        cs_bin TYPE zabaputil_if_bus_ewm_bin=>ty_s_lagp.

ENDCLASS.


CLASS zabaputil_cl_bus_ewm_bin_m IMPLEMENTATION.

  METHOD zabaputil_if_bus_ewm_bin~maintain.

    DATA lv_lgnum TYPE c LENGTH 4.
    DATA ls_row   TYPE zabaputil_if_bus_ewm_bin=>ty_s_lagp.
    DATA lt_error TYPE zabaputil_cl_util_util_context=>ty_t_bapiret.
    DATA lv_done  TYPE i.
    FIELD-SYMBOLS <ls_bin> TYPE zabaputil_if_bus_ewm_bin=>ty_s_lagp.

    CLEAR: ev_is_error, et_bapiret.

    lv_lgnum = to_upper( condense( iv_lgnum ) ).
    DATA(lv_action) = to_upper( condense( iv_action ) ).
    DATA(ls_ewm) = zabaputil_cl_bus_mock=>ewm_get( ).
    DATA(ls_before) = ls_ewm.

    IF lv_action <> cs_action-create AND lv_action <> cs_action-change AND lv_action <> cs_action-delete.
      zabaputil_cl_util_util_context=>bapi_msg_add_text( EXPORTING iv_text    = |Action { iv_action } is not known|
                                                         CHANGING  ct_bapiret = et_bapiret ).
    ENDIF.
    IF it_bins IS INITIAL.
      zabaputil_cl_util_util_context=>bapi_msg_add_text( EXPORTING iv_text    = `No storage bins given`
                                                         CHANGING  ct_bapiret = et_bapiret ).
    ENDIF.
    IF et_bapiret IS NOT INITIAL.
      zabaputil_cl_util_util_context=>bapi_finish( CHANGING ct_bapiret  = et_bapiret
                                                            cv_is_error = ev_is_error ).
      RETURN.
    ENDIF.

    LOOP AT it_bins ASSIGNING FIELD-SYMBOL(<ls_in>).
      CLEAR: ls_row, lt_error.
      MOVE-CORRESPONDING <ls_in> TO ls_row.
      ls_row-lgnum = lv_lgnum.
      ls_row-lgpla = to_upper( condense( ls_row-lgpla ) ).
      DATA(ls_bin) = zabaputil_cl_bus_mock=>ewm_bin_get( is_ewm   = ls_ewm
                                                         iv_lgnum = lv_lgnum
                                                         iv_lgpla = ls_row-lgpla ).

      IF ls_row-lgpla IS INITIAL.
        zabaputil_cl_util_util_context=>bapi_msg_add_text( EXPORTING iv_text    = `A row has no storage bin`
                                                           CHANGING  ct_bapiret = lt_error ).
      ELSEIF lv_action = cs_action-create.
        IF ls_bin IS NOT INITIAL.
          zabaputil_cl_util_util_context=>bapi_msg_add_text( EXPORTING iv_text    = |Storage bin { ls_row-lgpla } exists already|
                                                             CHANGING  ct_bapiret = lt_error ).
        ELSEIF ls_row-lgtyp IS INITIAL.
          zabaputil_cl_util_util_context=>bapi_msg_add_text( EXPORTING iv_text    = |Storage bin { ls_row-lgpla } has no storage type|
                                                             CHANGING  ct_bapiret = lt_error ).
        ENDIF.
      ELSEIF ls_bin IS INITIAL.
        zabaputil_cl_util_util_context=>bapi_msg_add_text( EXPORTING iv_text    = |Storage bin { ls_row-lgpla } does not exist in warehouse { lv_lgnum }|
                                                           CHANGING  ct_bapiret = lt_error ).
      ELSEIF lv_action = cs_action-delete
          AND ( line_exists( ls_ewm-t_quant[ guid_parent = ls_bin-guid_loc ] )
                OR line_exists( ls_ewm-t_hu[ lgnum = lv_lgnum lgpla = ls_bin-lgpla ] ) ).
        zabaputil_cl_util_util_context=>bapi_msg_add_text( EXPORTING iv_text    = |Storage bin { ls_row-lgpla } is not empty|
                                                           CHANGING  ct_bapiret = lt_error ).
      ENDIF.

      IF lt_error IS NOT INITIAL.
        INSERT LINES OF lt_error INTO TABLE et_bapiret.
        CONTINUE.
      ENDIF.

      CASE lv_action.
        WHEN cs_action-create.
          ls_bin = VALUE #( lgnum    = lv_lgnum
                            lgpla    = ls_row-lgpla
                            lgber    = '0001'
                            kzler    = abap_true
                            guid_loc = zabaputil_cl_bus_mock=>ewm_guid_next( CHANGING cs_ewm = ls_ewm ) ).
          fields_take( EXPORTING is_row = <ls_in>
                       CHANGING  cs_bin = ls_bin ).
          INSERT ls_bin INTO TABLE ls_ewm-t_bin.
        WHEN cs_action-change.
          READ TABLE ls_ewm-t_bin ASSIGNING <ls_bin> WITH KEY lgnum = lv_lgnum lgpla = ls_row-lgpla.
          IF sy-subrc = 0.
            fields_take( EXPORTING is_row = <ls_in>
                         CHANGING  cs_bin = <ls_bin> ).
          ENDIF.
        WHEN cs_action-delete.
          DELETE ls_ewm-t_bin WHERE lgnum = lv_lgnum AND lgpla = ls_row-lgpla.
      ENDCASE.
      lv_done = lv_done + 1.
    ENDLOOP.

    " all or nothing: one row with an error, and no bin is changed
    IF iv_complete = abap_true AND zabaputil_cl_util_util_context=>bapi_check_is_error( et_bapiret ) = abap_true.
      ls_ewm = ls_before.
      lv_done = 0.
    ENDIF.
    IF lv_done > 0.
      zabaputil_cl_bus_mock=>ewm_set( is_ewm    = ls_ewm
                                      iv_commit = iv_commit ).
      zabaputil_cl_util_util_context=>bapi_msg_add_text( EXPORTING iv_text    = |{ lv_done } storage bins maintained|
                                                         iv_type    = 'S'
                                                         CHANGING  ct_bapiret = et_bapiret ).
    ENDIF.

    zabaputil_cl_util_util_context=>bapi_finish( CHANGING ct_bapiret  = et_bapiret
                                                          cv_is_error = ev_is_error ).

  ENDMETHOD.

  METHOD zabaputil_if_bus_ewm_bin~read_multi.

    CLEAR: et_bins, ev_is_error, et_bapiret.

    zabaputil_cl_bus_mock=>ensure_ewm( ).
    LOOP AT it_lgpla INTO DATA(lv_lgpla).
      DATA(ls_bin) = zabaputil_cl_bus_mock=>ewm_bin_get( is_ewm   = zabaputil_cl_bus_mock=>ms_ewm
                                                         iv_lgnum = iv_lgnum
                                                         iv_lgpla = lv_lgpla ).
      IF ls_bin IS NOT INITIAL.
        INSERT ls_bin INTO TABLE et_bins.
      ENDIF.
    ENDLOOP.
    " weight, volume and handling units on the bins, as EWM keeps them
    zabaputil_cl_bus_mock=>ewm_bins_measure( EXPORTING is_ewm  = zabaputil_cl_bus_mock=>ms_ewm
                                             CHANGING  ct_bins = et_bins ).

    zabaputil_cl_util_util_context=>bapi_finish( CHANGING ct_bapiret  = et_bapiret
                                                          cv_is_error = ev_is_error ).

  ENDMETHOD.

  METHOD zabaputil_if_bus_ewm_bin~split_position.

    CLEAR: ev_lgpla, ev_plpos, ev_is_error, et_bapiret.

    zabaputil_cl_util_util_context=>bapi_msg_add_text( EXPORTING iv_text    = `split_position( ) of ewm_bin is not mocked`
                                                       CHANGING  ct_bapiret = et_bapiret ).
    ev_is_error = abap_true.

  ENDMETHOD.

  METHOD zabaputil_if_bus_ewm_bin~read_activity_area.

    CLEAR: es_taarea_ta, ev_is_error, et_bapiret.

    zabaputil_cl_util_util_context=>bapi_msg_add_text( EXPORTING iv_text    = `read_activity_area( ) of ewm_bin is not mocked`
                                                       CHANGING  ct_bapiret = et_bapiret ).
    ev_is_error = abap_true.

  ENDMETHOD.

  METHOD zabaputil_if_bus_ewm_bin~read_lock_error.

    CLEAR: ev_lgpla, ev_is_error, et_bapiret.

    zabaputil_cl_util_util_context=>bapi_msg_add_text( EXPORTING iv_text    = `read_lock_error( ) of ewm_bin is not mocked`
                                                       CHANGING  ct_bapiret = et_bapiret ).
    ev_is_error = abap_true.

  ENDMETHOD.

  METHOD zabaputil_if_bus_ewm_bin~read_list.

    DATA lv_lgnum TYPE c LENGTH 4.

    CLEAR: et_data, ev_is_error, et_bapiret.

    lv_lgnum = iv_lgnum.
    zabaputil_cl_bus_mock=>ensure_ewm( ).
    LOOP AT zabaputil_cl_bus_mock=>ms_ewm-t_bin INTO DATA(ls_bin) WHERE lgnum = lv_lgnum.
      IF iv_max_rows > 0 AND lines( et_data ) >= iv_max_rows.
        EXIT.
      ENDIF.
      IF zabaputil_cl_bus_mock=>range_match( iv_value = ls_bin-lgpla
                                             it_range = it_lgpla ) = abap_false
          OR zabaputil_cl_bus_mock=>range_match( iv_value = ls_bin-lgtyp
                                                 it_range = it_lgtyp ) = abap_false
          OR zabaputil_cl_bus_mock=>range_match( iv_value = ls_bin-lgber
                                                 it_range = it_lgber ) = abap_false
          OR zabaputil_cl_bus_mock=>selopt_match( is_row    = ls_bin
                                                  it_selopt = it_selopt ) = abap_false.
        CONTINUE.
      ENDIF.
      INSERT ls_bin INTO TABLE et_data.
    ENDLOOP.
    " weight, volume and handling units on the bins, as EWM keeps them
    zabaputil_cl_bus_mock=>ewm_bins_measure( EXPORTING is_ewm  = zabaputil_cl_bus_mock=>ms_ewm
                                             CHANGING  ct_bins = et_data ).

    zabaputil_cl_util_util_context=>bapi_finish( CHANGING ct_bapiret  = et_bapiret
                                                          cv_is_error = ev_is_error ).

  ENDMETHOD.

  METHOD zabaputil_if_bus_ewm_bin~set_putaway_block.

    DATA lv_lgnum TYPE c LENGTH 4.
    DATA lv_lgpla TYPE c LENGTH 18.
    FIELD-SYMBOLS <ls_bin> TYPE zabaputil_if_bus_ewm_bin=>ty_s_lagp.

    CLEAR: ev_is_error, et_bapiret.

    lv_lgnum = to_upper( condense( iv_lgnum ) ).
    DATA(ls_ewm) = zabaputil_cl_bus_mock=>ewm_get( ).

    IF it_lgpla IS INITIAL.
      zabaputil_cl_util_util_context=>bapi_msg_add_text( EXPORTING iv_text    = `No storage bins given`
                                                         CHANGING  ct_bapiret = et_bapiret ).
    ENDIF.
    LOOP AT it_lgpla INTO DATA(lv_bin).
      IF zabaputil_cl_bus_mock=>ewm_bin_get( is_ewm   = ls_ewm
                                             iv_lgnum = lv_lgnum
                                             iv_lgpla = lv_bin ) IS INITIAL.
        zabaputil_cl_util_util_context=>bapi_msg_add_text( EXPORTING iv_text    = |Storage bin { lv_bin } does not exist in warehouse { lv_lgnum }|
                                                           CHANGING  ct_bapiret = et_bapiret ).
      ENDIF.
    ENDLOOP.

    IF zabaputil_cl_util_util_context=>bapi_check_is_error( et_bapiret ) = abap_false.
      LOOP AT it_lgpla INTO lv_bin.
        lv_lgpla = to_upper( condense( lv_bin ) ).
        LOOP AT ls_ewm-t_bin ASSIGNING <ls_bin> WHERE lgnum = lv_lgnum AND lgpla = lv_lgpla.
          <ls_bin>-skzue = iv_block.
        ENDLOOP.
      ENDLOOP.
      zabaputil_cl_bus_mock=>ewm_set( is_ewm    = ls_ewm
                                      iv_commit = iv_commit ).
    ENDIF.

    zabaputil_cl_util_util_context=>bapi_finish( CHANGING ct_bapiret  = et_bapiret
                                                          cv_is_error = ev_is_error ).

  ENDMETHOD.

  METHOD fields_take.

    DATA(lo_struct) = CAST cl_abap_structdescr( cl_abap_typedescr=>describe_by_data( is_row ) ).
    LOOP AT lo_struct->components INTO DATA(ls_comp).
      IF ls_comp-name = `LGNUM` OR ls_comp-name = `LGPLA` OR ls_comp-name = `GUID_LOC`.
        CONTINUE.
      ENDIF.
      ASSIGN COMPONENT ls_comp-name OF STRUCTURE cs_bin TO FIELD-SYMBOL(<lv_to>).
      IF sy-subrc <> 0.
        CONTINUE.
      ENDIF.
      ASSIGN COMPONENT ls_comp-name OF STRUCTURE is_row TO FIELD-SYMBOL(<lv_from>).
      IF sy-subrc = 0.
        <lv_to> = <lv_from>.
      ENDIF.
    ENDLOOP.

  ENDMETHOD.

ENDCLASS.
