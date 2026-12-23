"! Mock of zabaputil_if_bus_ewm_pi
CLASS zabaputil_cl_bus_ewm_pi_m DEFINITION
  PUBLIC
  FINAL
  CREATE PUBLIC.

  PUBLIC SECTION.

    INTERFACES zabaputil_if_bus_ewm_pi.

  PROTECTED SECTION.
  PRIVATE SECTION.

    "! A number as it is typed: no blanks around, no leading zeros
    METHODS plain
      IMPORTING
        iv_value      TYPE clike
      RETURNING
        VALUE(result) TYPE string.

ENDCLASS.


CLASS zabaputil_cl_bus_ewm_pi_m IMPLEMENTATION.

  METHOD plain.

    result = condense( |{ iv_value }| ).
    SHIFT result LEFT DELETING LEADING `0`.

  ENDMETHOD.

  METHOD zabaputil_if_bus_ewm_pi~count.

    CLEAR: ev_is_error, et_bapiret.

    zabaputil_cl_util_util_context=>bapi_msg_add_text( EXPORTING iv_text    = `count( ) of ewm_pi is not mocked`
                                                       CHANGING  ct_bapiret = et_bapiret ).
    ev_is_error = abap_true.

  ENDMETHOD.

  METHOD zabaputil_if_bus_ewm_pi~change_status.

    CLEAR: ev_is_error, et_bapiret.

    zabaputil_cl_util_util_context=>bapi_msg_add_text( EXPORTING iv_text    = `change_status( ) of ewm_pi is not mocked`
                                                       CHANGING  ct_bapiret = et_bapiret ).
    ev_is_error = abap_true.

  ENDMETHOD.

  METHOD zabaputil_if_bus_ewm_pi~read_documents.

    CLEAR: et_loghead, et_item, et_logitem, ev_is_error, et_bapiret.

    zabaputil_cl_util_util_context=>bapi_msg_add_text( EXPORTING iv_text    = `read_documents( ) of ewm_pi is not mocked`
                                                       CHANGING  ct_bapiret = et_bapiret ).
    ev_is_error = abap_true.

  ENDMETHOD.

  METHOD zabaputil_if_bus_ewm_pi~read_by_bin.

    DATA lv_lgnum TYPE c LENGTH 4.
    DATA lv_lgpla TYPE c LENGTH 18.

    CLEAR: et_item, ev_is_error, et_bapiret.

    lv_lgnum = iv_lgnum.
    lv_lgpla = iv_lgpla.
    LOOP AT zabaputil_cl_bus_mock=>ewm_get( )-t_pi_item INTO DATA(ls_item) WHERE data-lgnum = lv_lgnum.
      IF lv_lgpla IS INITIAL OR ls_item-data-loc_parent-lgpla = lv_lgpla.
        INSERT ls_item INTO TABLE et_item.
      ENDIF.
    ENDLOOP.

    zabaputil_cl_util_util_context=>bapi_finish( CHANGING ct_bapiret  = et_bapiret
                                                          cv_is_error = ev_is_error ).

  ENDMETHOD.

  METHOD zabaputil_if_bus_ewm_pi~read_history.

    CLEAR: et_data, ev_is_error, et_bapiret.

    zabaputil_cl_util_util_context=>bapi_msg_add_text( EXPORTING iv_text    = `read_history( ) of ewm_pi is not mocked`
                                                       CHANGING  ct_bapiret = et_bapiret ).
    ev_is_error = abap_true.

  ENDMETHOD.

  METHOD zabaputil_if_bus_ewm_pi~count_item.

    DATA ls_ewm     TYPE zabaputil_cl_bus_mock=>ty_s_ewm.
    DATA ls_count   TYPE zabaputil_cl_bus_mock=>ty_s_ewm_pi_count.
    DATA lv_matid   TYPE zabaputil_if_bus_ewm_stock=>ty_matid.
    DATA lv_matnr   TYPE c LENGTH 40.
    DATA lv_huident TYPE c LENGTH 20.
    DATA lv_found   TYPE abap_bool.
    FIELD-SYMBOLS <ls_item> TYPE zabaputil_if_bus_ewm_pi=>ty_s_pi_item_read.

    CLEAR: ev_is_error, et_bapiret.

    ls_ewm = zabaputil_cl_bus_mock=>ewm_get( ).
    ls_count-doc_number = plain( iv_doc_number ).
    ls_count-doc_year   = iv_doc_year.
    ls_count-item_no    = iv_item_no.

    LOOP AT ls_ewm-t_pi_item ASSIGNING <ls_item>.
      IF plain( <ls_item>-data-doc_number ) <> plain( iv_doc_number )
          OR plain( <ls_item>-data-doc_year ) <> plain( iv_doc_year )
          OR plain( <ls_item>-data-item_no ) <> plain( iv_item_no ).
        CONTINUE.
      ENDIF.
      lv_found = abap_true.
      EXIT.
    ENDLOOP.

    IF lv_found = abap_false.
      zabaputil_cl_util_util_context=>bapi_msg_add_text( EXPORTING iv_text    = |Item { iv_item_no } of physical inventory document { iv_doc_number } not found|
                                                         CHANGING  ct_bapiret = et_bapiret ).
    ELSEIF <ls_item>-data-doc_status <> 'ACTI'.
      zabaputil_cl_util_util_context=>bapi_msg_add_text( EXPORTING iv_text    = |Item { iv_item_no } is not active (status { <ls_item>-data-doc_status })|
                                                         CHANGING  ct_bapiret = et_bapiret ).
    ELSE.
      " a product other than the item's is an error
      lv_matid = iv_matid.
      IF lv_matid IS INITIAL AND iv_matnr IS NOT INITIAL.
        lv_matnr = to_upper( condense( iv_matnr ) ).
        LOOP AT ls_ewm-t_product INTO DATA(ls_product) WHERE matnr = lv_matnr.
          lv_matid = ls_product-matid.
        ENDLOOP.
        IF lv_matid IS INITIAL.
          zabaputil_cl_util_util_context=>bapi_msg_add_text( EXPORTING iv_text    = |Product { lv_matnr } does not exist|
                                                             CHANGING  ct_bapiret = et_bapiret ).
        ENDIF.
      ENDIF.
      IF lv_matid IS NOT INITIAL AND <ls_item>-data-stock_item-matid IS NOT INITIAL
          AND lv_matid <> <ls_item>-data-stock_item-matid.
        zabaputil_cl_util_util_context=>bapi_msg_add_text( EXPORTING iv_text    = |Item { iv_item_no } counts another product|
                                                           CHANGING  ct_bapiret = et_bapiret ).
      ENDIF.
      IF iv_hu_complete = abap_true.
        lv_huident = iv_huident.
        IF plain( lv_huident ) <> plain( <ls_item>-data-hu_item-huident ).
          zabaputil_cl_util_util_context=>bapi_msg_add_text( EXPORTING iv_text    = |Item { iv_item_no } counts another handling unit|
                                                             CHANGING  ct_bapiret = et_bapiret ).
        ENDIF.
        ls_count-huident = lv_huident.
      ELSEIF iv_zero_count = abap_false.
        ls_count-quantity = iv_quantity.
        ls_count-unit     = iv_unit.
      ENDIF.
    ENDIF.

    IF zabaputil_cl_util_util_context=>bapi_check_is_error( et_bapiret ) = abap_false.
      <ls_item>-data-doc_status = 'COUN'.
      <ls_item>-data-count_user = zabaputil_cl_util_util_context=>context_get_user_tech( ).
      INSERT ls_count INTO TABLE ls_ewm-t_pi_count.
      zabaputil_cl_bus_mock=>ewm_set( is_ewm    = ls_ewm
                                      iv_commit = iv_commit ).
      zabaputil_cl_util_util_context=>bapi_msg_add_text( EXPORTING iv_text    = |Item { iv_item_no } of physical inventory document { plain( iv_doc_number ) } counted|
                                                         iv_type    = 'S'
                                                         CHANGING  ct_bapiret = et_bapiret ).
    ENDIF.

    zabaputil_cl_util_util_context=>bapi_finish( CHANGING ct_bapiret  = et_bapiret
                                                          cv_is_error = ev_is_error ).

  ENDMETHOD.

  METHOD zabaputil_if_bus_ewm_pi~read_doc_type_texts_list.

    CLEAR: et_data, ev_is_error, et_bapiret.

    zabaputil_cl_util_util_context=>bapi_msg_add_text( EXPORTING iv_text    = `read_doc_type_texts_list( ) of ewm_pi is not mocked`
                                                       CHANGING  ct_bapiret = et_bapiret ).
    ev_is_error = abap_true.

  ENDMETHOD.

  METHOD zabaputil_if_bus_ewm_pi~read_by_item_guid.

    CLEAR: et_item_read, ev_is_error, et_bapiret.

    zabaputil_cl_util_util_context=>bapi_msg_add_text( EXPORTING iv_text    = `read_by_item_guid( ) of ewm_pi is not mocked`
                                                       CHANGING  ct_bapiret = et_bapiret ).
    ev_is_error = abap_true.

  ENDMETHOD.


  METHOD zabaputil_if_bus_ewm_pi~create_for_bin.

    DATA ls_item   TYPE zabaputil_if_bus_ewm_pi=>ty_s_pi_item_read.
    DATA lv_lgnum  TYPE c LENGTH 4.
    DATA lv_number TYPE n LENGTH 19.
    DATA lv_last   TYPE n LENGTH 19.
    DATA lv_matid  TYPE zabaputil_if_bus_ewm_stock=>ty_matid.
    DATA lv_date   TYPE d.

    CLEAR: ev_doc_number, ev_doc_year, ev_item_no, ev_is_error, et_bapiret.

    DATA(ls_ewm) = zabaputil_cl_bus_mock=>ewm_get( ).
    lv_lgnum = to_upper( condense( iv_lgnum ) ).
    DATA(ls_bin) = zabaputil_cl_bus_mock=>ewm_bin_get( is_ewm   = ls_ewm
                                                       iv_lgnum = lv_lgnum
                                                       iv_lgpla = iv_lgpla ).
    IF ls_bin IS INITIAL.
      zabaputil_cl_util_util_context=>bapi_msg_add_text( EXPORTING iv_text    = |Storage bin { iv_lgpla } does not exist in warehouse { lv_lgnum }|
                                                         CHANGING  ct_bapiret = et_bapiret ).
    ENDIF.
    IF iv_matnr IS NOT INITIAL.
      lv_matid = zabaputil_cl_bus_mock=>ewm_product_get( is_ewm   = ls_ewm
                                                         iv_matnr = iv_matnr )-matid.
      IF lv_matid IS INITIAL.
        zabaputil_cl_util_util_context=>bapi_msg_add_text( EXPORTING iv_text    = |Product { plain( iv_matnr ) } does not exist|
                                                           CHANGING  ct_bapiret = et_bapiret ).
      ENDIF.
    ENDIF.
    IF iv_process_type IS INITIAL.
      zabaputil_cl_util_util_context=>bapi_msg_add_text( EXPORTING iv_text    = `No physical inventory procedure given`
                                                         CHANGING  ct_bapiret = et_bapiret ).
    ENDIF.

    " one open count per bin and product - the bin is locked for a second document
    LOOP AT ls_ewm-t_pi_item INTO DATA(ls_open) WHERE data-lgnum = lv_lgnum.
      IF zabaputil_cl_util_util_context=>bapi_check_is_error( et_bapiret ) = abap_false
          AND ls_open-data-doc_status = 'ACTI' AND ls_open-data-loc_parent-lgpla = ls_bin-lgpla
          AND ls_open-data-stock_item-matid = lv_matid.
        zabaputil_cl_util_util_context=>bapi_msg_add_text(
          EXPORTING iv_text    = |Storage bin { ls_bin-lgpla } is counted by item { plain( ls_open-data-item_no ) } of | &&
                                 |physical inventory document { plain( ls_open-data-doc_number ) } already|
          CHANGING  ct_bapiret = et_bapiret ).
      ENDIF.
      IF ls_open-data-doc_number CO ` 0123456789`.
        lv_number = ls_open-data-doc_number.
        IF lv_number > lv_last.
          lv_last = lv_number.
        ENDIF.
      ENDIF.
    ENDLOOP.

    IF zabaputil_cl_util_util_context=>bapi_check_is_error( et_bapiret ) = abap_false.
      lv_last = lv_last + 1.
      ls_item-data-doc_number       = lv_last.
      lv_date = zabaputil_cl_util_util_context=>time_get_date_by_stampl( zabaputil_cl_util_util_context=>time_get_timestampl( ) ).
      ls_item-data-doc_year         = lv_date(4).
      ls_item-data-item_no          = '000001'.
      ls_item-data-process_type     = to_upper( condense( iv_process_type ) ).
      ls_item-data-lgnum            = lv_lgnum.
      ls_item-data-doc_status       = 'ACTI'.
      ls_item-data-reason           = to_upper( condense( iv_reason ) ).
      ls_item-data-loc_parent-lgnum = lv_lgnum.
      ls_item-data-loc_parent-lgtyp = ls_bin-lgtyp.
      ls_item-data-loc_parent-lgpla = ls_bin-lgpla.
      ls_item-data-stock_item-matid = lv_matid.
      INSERT ls_item INTO TABLE ls_ewm-t_pi_item.
      zabaputil_cl_bus_mock=>ewm_set( is_ewm    = ls_ewm
                                      iv_commit = iv_commit ).
      ev_doc_number = ls_item-data-doc_number.
      ev_doc_year   = ls_item-data-doc_year.
      ev_item_no    = ls_item-data-item_no.
      zabaputil_cl_util_util_context=>bapi_msg_add_text( EXPORTING iv_text    = |Physical inventory document { plain( ev_doc_number ) } created and active|
                                                         iv_type    = 'S'
                                                         CHANGING  ct_bapiret = et_bapiret ).
    ENDIF.

    zabaputil_cl_util_util_context=>bapi_finish( CHANGING ct_bapiret  = et_bapiret
                                                          cv_is_error = ev_is_error ).

  ENDMETHOD.

ENDCLASS.
