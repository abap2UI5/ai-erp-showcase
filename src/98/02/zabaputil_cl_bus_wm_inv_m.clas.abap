"! Mock of zabaputil_if_bus_wm_inv - the inventory documents of the LE-WM sample
"! warehouse 100 in zabaputil_cl_bus_mock=>wm_get( ) (LINK, LINV): reading, and the
"! count entered as L_INV_COUNT_EXT would - an item takes the counted quantity and
"! the status counted (Z), a document whose items are all counted is counted too.
"! The stock of the quants does not change: the difference is posted later, as on a
"! system.
CLASS zabaputil_cl_bus_wm_inv_m DEFINITION
  PUBLIC
  FINAL
  CREATE PUBLIC.

  PUBLIC SECTION.

    INTERFACES zabaputil_if_bus_wm_inv.

    CONSTANTS:
      "! the status of a document and of an item (ISTAT)
      BEGIN OF cs_status,
        not_counted TYPE c LENGTH 1 VALUE 'N',
        counted     TYPE c LENGTH 1 VALUE 'Z',
      END OF cs_status.

  PROTECTED SECTION.
  PRIVATE SECTION.

    "! A field of a row of the count by its name, as text - initial when the row has none
    CLASS-METHODS field_get
      IMPORTING
        is_row        TYPE any
        iv_name       TYPE clike
      RETURNING
        VALUE(result) TYPE string.

ENDCLASS.


CLASS zabaputil_cl_bus_wm_inv_m IMPLEMENTATION.

  METHOD zabaputil_if_bus_wm_inv~read_list.

    CLEAR: et_link, ev_is_error, et_bapiret.

    DATA(lt_link) = zabaputil_cl_bus_mock=>wm_get( )-t_link.
    LOOP AT lt_link INTO DATA(ls_link).
      IF zabaputil_cl_bus_mock=>range_match( iv_value = ls_link-lgnum it_range = it_lgnum ) = abap_false
          OR zabaputil_cl_bus_mock=>range_match( iv_value = ls_link-ivnum it_range = it_ivnum ) = abap_false
          OR zabaputil_cl_bus_mock=>range_match( iv_value = ls_link-lgtyp it_range = it_lgtyp ) = abap_false
          OR zabaputil_cl_bus_mock=>selopt_match( is_row = ls_link it_selopt = it_selopt ) = abap_false.
        CONTINUE.
      ENDIF.
      INSERT ls_link INTO TABLE et_link.
      IF iv_max_rows > 0 AND lines( et_link ) >= iv_max_rows.
        EXIT.
      ENDIF.
    ENDLOOP.

    zabaputil_cl_util_util_context=>bapi_finish( CHANGING ct_bapiret  = et_bapiret
                                                          cv_is_error = ev_is_error ).

  ENDMETHOD.

  METHOD zabaputil_if_bus_wm_inv~read_items_list.

    CLEAR: et_linv, ev_is_error, et_bapiret.

    DATA(lt_linv) = zabaputil_cl_bus_mock=>wm_get( )-t_linv.
    LOOP AT lt_linv INTO DATA(ls_linv).
      IF zabaputil_cl_bus_mock=>range_match( iv_value = ls_linv-lgnum it_range = it_lgnum ) = abap_false
          OR zabaputil_cl_bus_mock=>range_match( iv_value = ls_linv-ivnum it_range = it_ivnum ) = abap_false
          OR zabaputil_cl_bus_mock=>range_match( iv_value = ls_linv-lgtyp it_range = it_lgtyp ) = abap_false
          OR zabaputil_cl_bus_mock=>range_match( iv_value = ls_linv-lgpla it_range = it_lgpla ) = abap_false
          OR zabaputil_cl_bus_mock=>range_match( iv_value = ls_linv-matnr it_range = it_matnr ) = abap_false
          OR zabaputil_cl_bus_mock=>range_match( iv_value = ls_linv-istat it_range = it_istat ) = abap_false
          OR zabaputil_cl_bus_mock=>selopt_match( is_row = ls_linv it_selopt = it_selopt ) = abap_false.
        CONTINUE.
      ENDIF.
      INSERT ls_linv INTO TABLE et_linv.
      IF iv_max_rows > 0 AND lines( et_linv ) >= iv_max_rows.
        EXIT.
      ENDIF.
    ENDLOOP.

    zabaputil_cl_util_util_context=>bapi_finish( CHANGING ct_bapiret  = et_bapiret
                                                          cv_is_error = ev_is_error ).

  ENDMETHOD.

  METHOD zabaputil_if_bus_wm_inv~count.

    DATA lt_index TYPE STANDARD TABLE OF i WITH EMPTY KEY.
    DATA lv_menga TYPE zabaputil_if_bus_wm_inv=>ty_s_linv-menga.
    DATA lv_index TYPE i.
    FIELD-SYMBOLS <ls_row> TYPE any.

    CLEAR: ev_is_error, et_bapiret.

    DATA(ls_wm) = zabaputil_cl_bus_mock=>wm_get( ).
    DATA(ls_now) = zabaputil_cl_util_util_context=>time_get_utc_now( ).

    IF it_count IS INITIAL.
      zabaputil_cl_util_util_context=>bapi_msg_add_text( EXPORTING iv_text    = `Nothing to count`
                                                         CHANGING  ct_bapiret = et_bapiret ).
    ENDIF.

    " every row is checked before anything changes: all or nothing
    LOOP AT it_count ASSIGNING <ls_row>.
      DATA(lv_ivnum) = zabaputil_cl_bus_mock=>plain( field_get( is_row = <ls_row> iv_name = 'IVNUM' ) ).
      DATA(lv_ivpos) = zabaputil_cl_bus_mock=>plain( field_get( is_row = <ls_row> iv_name = 'IVPOS' ) ).
      DATA(lv_lgnum) = field_get( is_row = <ls_row> iv_name = 'LGNUM' ).
      CLEAR lv_index.
      LOOP AT ls_wm-t_linv INTO DATA(ls_linv).
        IF zabaputil_cl_bus_mock=>plain( ls_linv-ivnum ) = lv_ivnum AND zabaputil_cl_bus_mock=>plain( ls_linv-ivpos ) = lv_ivpos
            AND ( lv_lgnum IS INITIAL OR to_upper( lv_lgnum ) = ls_linv-lgnum ).
          lv_index = sy-tabix.
          EXIT.
        ENDIF.
      ENDLOOP.
      IF lv_index = 0.
        zabaputil_cl_util_util_context=>bapi_msg_add_text( EXPORTING iv_text    = |Inventory item { lv_ivnum } / { lv_ivpos } does not exist|
                                                           CHANGING  ct_bapiret = et_bapiret ).
        CONTINUE.
      ENDIF.
      IF ls_linv-istat <> cs_status-not_counted.
        zabaputil_cl_util_util_context=>bapi_msg_add_text( EXPORTING iv_text    = |Inventory item { lv_ivnum } / { lv_ivpos } is counted already|
                                                           CHANGING  ct_bapiret = et_bapiret ).
        CONTINUE.
      ENDIF.
      DATA(lv_altme) = to_upper( field_get( is_row = <ls_row> iv_name = 'ALTME' ) ).
      IF lv_altme IS NOT INITIAL AND ls_linv-meins IS NOT INITIAL AND lv_altme <> ls_linv-meins.
        zabaputil_cl_util_util_context=>bapi_msg_add_text(
          EXPORTING iv_text    = |Unit { lv_altme } is not the unit { ls_linv-meins } of inventory item { lv_ivnum } / { lv_ivpos }|
          CHANGING  ct_bapiret = et_bapiret ).
        CONTINUE.
      ENDIF.
      TRY.
          lv_menga = field_get( is_row = <ls_row> iv_name = 'MENGA' ).
        CATCH cx_sy_conversion_error.
          CLEAR lv_menga.
      ENDTRY.
      IF lv_menga < 0.
        zabaputil_cl_util_util_context=>bapi_msg_add_text( EXPORTING iv_text    = |A count cannot be negative|
                                                           CHANGING  ct_bapiret = et_bapiret ).
        CONTINUE.
      ENDIF.
      IF lv_menga = 0 AND field_get( is_row = <ls_row> iv_name = 'KZNUL' ) IS INITIAL AND ls_linv-matnr IS NOT INITIAL.
        zabaputil_cl_util_util_context=>bapi_msg_add_text(
          EXPORTING iv_text    = |Inventory item { lv_ivnum } / { lv_ivpos }: a quantity, or the zero count flag|
          CHANGING  ct_bapiret = et_bapiret ).
        CONTINUE.
      ENDIF.
      INSERT lv_index INTO TABLE lt_index.
    ENDLOOP.

    IF lines( lt_index ) <> lines( it_count ).
      zabaputil_cl_util_util_context=>bapi_finish( CHANGING ct_bapiret  = et_bapiret
                                                            cv_is_error = ev_is_error ).
      RETURN.
    ENDIF.

    LOOP AT it_count ASSIGNING <ls_row>.
      READ TABLE lt_index INTO lv_index INDEX sy-tabix.
      ASSIGN ls_wm-t_linv[ lv_index ] TO FIELD-SYMBOL(<ls_linv>).
      TRY.
          lv_menga = field_get( is_row = <ls_row> iv_name = 'MENGA' ).
        CATCH cx_sy_conversion_error.
          CLEAR lv_menga.
      ENDTRY.
      <ls_linv>-istat     = cs_status-counted.
      <ls_linv>-menge     = lv_menga.
      <ls_linv>-menga     = lv_menga.
      <ls_linv>-altme     = <ls_linv>-meins.
      <ls_linv>-idatu     = ls_now-date.
      <ls_linv>-user_name = zabaputil_cl_util_util_context=>context_get_user_tech( ).
      zabaputil_cl_util_util_context=>bapi_msg_add_text(
        EXPORTING iv_text    = |Inventory item { zabaputil_cl_bus_mock=>plain( <ls_linv>-ivnum ) } / | &&
                               |{ zabaputil_cl_bus_mock=>plain( <ls_linv>-ivpos ) } counted|
                  iv_type    = 'S'
        CHANGING  ct_bapiret = et_bapiret ).
    ENDLOOP.

    " a document whose items are all counted is counted
    LOOP AT ls_wm-t_link ASSIGNING FIELD-SYMBOL(<ls_link>) WHERE istat = cs_status-not_counted.
      DATA(lv_open) = abap_false.
      LOOP AT ls_wm-t_linv TRANSPORTING NO FIELDS
           WHERE lgnum = <ls_link>-lgnum AND ivnum = <ls_link>-ivnum AND istat = cs_status-not_counted.
        lv_open = abap_true.
        EXIT.
      ENDLOOP.
      IF lv_open = abap_false.
        <ls_link>-istat = cs_status-counted.
      ENDIF.
    ENDLOOP.

    zabaputil_cl_bus_mock=>wm_set( is_wm     = ls_wm
                                   iv_commit = iv_commit ).

    zabaputil_cl_util_util_context=>bapi_finish( CHANGING ct_bapiret  = et_bapiret
                                                          cv_is_error = ev_is_error ).

  ENDMETHOD.

  METHOD field_get.

    ASSIGN COMPONENT iv_name OF STRUCTURE is_row TO FIELD-SYMBOL(<lv_value>).
    IF sy-subrc = 0.
      result = condense( |{ <lv_value> }| ).
    ENDIF.

  ENDMETHOD.

ENDCLASS.
