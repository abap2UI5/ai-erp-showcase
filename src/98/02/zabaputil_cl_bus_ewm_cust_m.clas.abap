"! Mock of zabaputil_if_bus_ewm_cust
CLASS zabaputil_cl_bus_ewm_cust_m DEFINITION
  PUBLIC
  FINAL
  CREATE PUBLIC.

  PUBLIC SECTION.

    INTERFACES zabaputil_if_bus_ewm_cust.

  PROTECTED SECTION.
  PRIVATE SECTION.

ENDCLASS.


CLASS zabaputil_cl_bus_ewm_cust_m IMPLEMENTATION.

  METHOD zabaputil_if_bus_ewm_cust~read_warehouse.

    CLEAR: es_warehouse, ev_is_error, et_bapiret.

    zabaputil_cl_util_util_context=>bapi_msg_add_text( EXPORTING iv_text    = `read_warehouse( ) of ewm_cust is not mocked`
                                                       CHANGING  ct_bapiret = et_bapiret ).
    ev_is_error = abap_true.

  ENDMETHOD.

  METHOD zabaputil_if_bus_ewm_cust~read_warehouse_text.

    DATA lv_lgnum TYPE c LENGTH 4.

    CLEAR: es_text, ev_is_error, et_bapiret.

    lv_lgnum = to_upper( condense( iv_lgnum ) ).
    " the test data have one language
    LOOP AT zabaputil_cl_bus_mock=>ewm_get( )-t_wh_text INTO es_text WHERE lgnum = lv_lgnum.
      EXIT.
    ENDLOOP.
    IF es_text IS INITIAL.
      zabaputil_cl_util_util_context=>bapi_msg_add_text( EXPORTING iv_text    = |Warehouse number { lv_lgnum } has no description|
                                                         CHANGING  ct_bapiret = et_bapiret ).
    ENDIF.

    zabaputil_cl_util_util_context=>bapi_finish( CHANGING ct_bapiret  = et_bapiret
                                                          cv_is_error = ev_is_error ).

  ENDMETHOD.

  METHOD zabaputil_if_bus_ewm_cust~read_storage_type.

    CLEAR: es_storage_type, ev_is_error, et_bapiret.

    zabaputil_cl_util_util_context=>bapi_msg_add_text( EXPORTING iv_text    = `read_storage_type( ) of ewm_cust is not mocked`
                                                       CHANGING  ct_bapiret = et_bapiret ).
    ev_is_error = abap_true.

  ENDMETHOD.

  METHOD zabaputil_if_bus_ewm_cust~read_storage_type_text.

    DATA lv_lgnum TYPE c LENGTH 4.
    DATA lv_lgtyp TYPE c LENGTH 4.

    CLEAR: es_text, ev_is_error, et_bapiret.

    lv_lgnum = to_upper( condense( iv_lgnum ) ).
    lv_lgtyp = to_upper( condense( iv_lgtyp ) ).
    " the test data have one language
    LOOP AT zabaputil_cl_bus_mock=>ewm_get( )-t_stype_text INTO es_text WHERE lgnum = lv_lgnum AND lgtyp = lv_lgtyp.
      EXIT.
    ENDLOOP.
    IF es_text IS INITIAL.
      zabaputil_cl_util_util_context=>bapi_msg_add_text( EXPORTING iv_text    = |Storage type { lv_lgtyp } has no description in warehouse { lv_lgnum }|
                                                         CHANGING  ct_bapiret = et_bapiret ).
    ENDIF.

    zabaputil_cl_util_util_context=>bapi_finish( CHANGING ct_bapiret  = et_bapiret
                                                          cv_is_error = ev_is_error ).

  ENDMETHOD.

  METHOD zabaputil_if_bus_ewm_cust~read_process_type.

    CLEAR: es_process_type, ev_is_error, et_bapiret.

    zabaputil_cl_util_util_context=>bapi_msg_add_text( EXPORTING iv_text    = `read_process_type( ) of ewm_cust is not mocked`
                                                       CHANGING  ct_bapiret = et_bapiret ).
    ev_is_error = abap_true.

  ENDMETHOD.

  METHOD zabaputil_if_bus_ewm_cust~read_warehouse_control.

    CLEAR: es_control, ev_is_error, et_bapiret.

    zabaputil_cl_util_util_context=>bapi_msg_add_text( EXPORTING iv_text    = `read_warehouse_control( ) of ewm_cust is not mocked`
                                                       CHANGING  ct_bapiret = et_bapiret ).
    ev_is_error = abap_true.

  ENDMETHOD.

  METHOD zabaputil_if_bus_ewm_cust~read_queue.

    CLEAR: es_queue, ev_is_error, et_bapiret.

    zabaputil_cl_util_util_context=>bapi_msg_add_text( EXPORTING iv_text    = `read_queue( ) of ewm_cust is not mocked`
                                                       CHANGING  ct_bapiret = et_bapiret ).
    ev_is_error = abap_true.

  ENDMETHOD.

  METHOD zabaputil_if_bus_ewm_cust~read_hu_type.

    CLEAR: es_hu_type, ev_is_error, et_bapiret.

    zabaputil_cl_util_util_context=>bapi_msg_add_text( EXPORTING iv_text    = `read_hu_type( ) of ewm_cust is not mocked`
                                                       CHANGING  ct_bapiret = et_bapiret ).
    ev_is_error = abap_true.

  ENDMETHOD.

  METHOD zabaputil_if_bus_ewm_cust~read_stock_type.

    CLEAR: es_stock_type, ev_is_error, et_bapiret.

    zabaputil_cl_util_util_context=>bapi_msg_add_text( EXPORTING iv_text    = `read_stock_type( ) of ewm_cust is not mocked`
                                                       CHANGING  ct_bapiret = et_bapiret ).
    ev_is_error = abap_true.

  ENDMETHOD.

  METHOD zabaputil_if_bus_ewm_cust~read_exception_code.

    DATA lv_lgnum       TYPE c LENGTH 4.
    DATA lv_exccode_int TYPE zabaputil_if_bus_ewm_cust=>ty_s_texcoie-exccode_int.

    CLEAR: es_exception_code, ev_is_error, et_bapiret.

    lv_lgnum       = iv_lgnum.
    lv_exccode_int = to_upper( condense( iv_exccode_int ) ).
    LOOP AT zabaputil_cl_bus_mock=>ewm_get( )-t_exccode INTO DATA(ls_exccode)
         WHERE lgnum = lv_lgnum AND exccode_int = lv_exccode_int.
      es_exception_code = ls_exccode.
      EXIT.
    ENDLOOP.
    IF es_exception_code IS INITIAL.
      zabaputil_cl_util_util_context=>bapi_msg_add_text(
        EXPORTING iv_text    = |No exception code is assigned to the internal exception code { lv_exccode_int } in warehouse { lv_lgnum }|
        CHANGING  ct_bapiret = et_bapiret ).
    ENDIF.

    zabaputil_cl_util_util_context=>bapi_finish( CHANGING ct_bapiret  = et_bapiret
                                                          cv_is_error = ev_is_error ).

  ENDMETHOD.

  METHOD zabaputil_if_bus_ewm_cust~read_workstation.

    DATA lv_lgnum       TYPE c LENGTH 4.
    DATA lv_workstation TYPE zabaputil_if_bus_ewm_cust=>ty_s_tworkst-workstation.

    CLEAR: es_workstation, ev_is_error, et_bapiret.

    lv_lgnum       = iv_lgnum.
    lv_workstation = to_upper( condense( iv_workstation ) ).
    LOOP AT zabaputil_cl_bus_mock=>ewm_get( )-t_workst INTO DATA(ls_workst)
         WHERE lgnum = lv_lgnum AND workstation = lv_workstation.
      es_workstation = ls_workst.
    ENDLOOP.
    IF es_workstation IS INITIAL.
      zabaputil_cl_util_util_context=>bapi_msg_add_text( EXPORTING iv_text    = |Work center { lv_workstation } does not exist in warehouse { lv_lgnum }|
                                                         CHANGING  ct_bapiret = et_bapiret ).
    ENDIF.

    zabaputil_cl_util_util_context=>bapi_finish( CHANGING ct_bapiret  = et_bapiret
                                                          cv_is_error = ev_is_error ).

  ENDMETHOD.

  METHOD zabaputil_if_bus_ewm_cust~read_workstation_packaging.

    DATA lv_lgnum       TYPE c LENGTH 4.
    DATA lv_workstation TYPE zabaputil_if_bus_ewm_cust=>ty_s_tworkst-workstation.
    DATA lv_found       TYPE abap_bool.

    CLEAR: et_packaging, ev_is_error, et_bapiret.

    lv_lgnum       = iv_lgnum.
    lv_workstation = to_upper( condense( iv_workstation ) ).
    DATA(ls_ewm) = zabaputil_cl_bus_mock=>ewm_get( ).
    LOOP AT ls_ewm-t_workst INTO DATA(ls_workst)
         WHERE lgnum = lv_lgnum AND workstation = lv_workstation.
      lv_found = abap_true.
      " a packing work center offers the cartons and the bag of the test data
      IF ls_workst-worksttyp = 'PACK'.
        LOOP AT ls_ewm-t_product INTO DATA(ls_product)
             WHERE matnr = 'PK-BOX-S' OR matnr = 'PK-BOX-M' OR matnr = 'PK-BAG'.
          INSERT VALUE #( matnr = ls_product-matnr
                          maktx = ls_product-maktx ) INTO TABLE et_packaging.
        ENDLOOP.
      ENDIF.
    ENDLOOP.
    IF lv_found = abap_false.
      zabaputil_cl_util_util_context=>bapi_msg_add_text( EXPORTING iv_text    = |Work center { lv_workstation } does not exist in warehouse { lv_lgnum }|
                                                         CHANGING  ct_bapiret = et_bapiret ).
    ENDIF.

    zabaputil_cl_util_util_context=>bapi_finish( CHANGING ct_bapiret  = et_bapiret
                                                          cv_is_error = ev_is_error ).

  ENDMETHOD.

  METHOD zabaputil_if_bus_ewm_cust~read_workstation_by_bin.

    DATA lv_lgnum TYPE c LENGTH 4.
    DATA lv_bin   TYPE zabaputil_if_bus_ewm_cust=>ty_s_tworkst-lgpla.

    CLEAR: et_workstations, ev_is_error, et_bapiret.

    lv_lgnum = iv_lgnum.
    lv_bin   = to_upper( condense( iv_bin ) ).
    " a bin without a work center is no error: the list stays empty
    LOOP AT zabaputil_cl_bus_mock=>ewm_get( )-t_workst INTO DATA(ls_workst)
         WHERE lgnum = lv_lgnum AND lgpla = lv_bin.
      INSERT ls_workst INTO TABLE et_workstations.
    ENDLOOP.

  ENDMETHOD.

  METHOD zabaputil_if_bus_ewm_cust~read_process_step.

    CLEAR: es_process_step, ev_is_error, et_bapiret.

    zabaputil_cl_util_util_context=>bapi_msg_add_text( EXPORTING iv_text    = `read_process_step( ) of ewm_cust is not mocked`
                                                       CHANGING  ct_bapiret = et_bapiret ).
    ev_is_error = abap_true.

  ENDMETHOD.

  METHOD zabaputil_if_bus_ewm_cust~read_storage_location_map.

    CLEAR: et_mapping, ev_is_error, et_bapiret.

    LOOP AT zabaputil_cl_bus_mock=>ewm_get( )-t_stloc_map INTO DATA(ls_map).
      IF ( iv_lgnum IS NOT INITIAL AND ls_map-lgnum <> iv_lgnum )
          OR ( iv_plant IS NOT INITIAL AND ls_map-plant <> iv_plant )
          OR ( iv_stge_loc IS NOT INITIAL AND ls_map-stge_loc <> iv_stge_loc )
          OR ( iv_avlgrp IS NOT INITIAL AND ls_map-avlgrp <> iv_avlgrp ).
        CONTINUE.
      ENDIF.
      INSERT ls_map INTO TABLE et_mapping.
    ENDLOOP.

    zabaputil_cl_util_util_context=>bapi_finish( CHANGING ct_bapiret  = et_bapiret
                                                          cv_is_error = ev_is_error ).

  ENDMETHOD.

  METHOD zabaputil_if_bus_ewm_cust~convert_date_time.

    CLEAR: es_range, ev_is_error, et_bapiret.

    zabaputil_cl_util_util_context=>bapi_msg_add_text( EXPORTING iv_text    = `convert_date_time( ) of ewm_cust is not mocked`
                                                       CHANGING  ct_bapiret = et_bapiret ).
    ev_is_error = abap_true.

  ENDMETHOD.

  METHOD zabaputil_if_bus_ewm_cust~evaluate_measurement.

    CLEAR: ev_result, ev_is_error, et_bapiret.

    zabaputil_cl_util_util_context=>bapi_msg_add_text( EXPORTING iv_text    = `evaluate_measurement( ) of ewm_cust is not mocked`
                                                       CHANGING  ct_bapiret = et_bapiret ).
    ev_is_error = abap_true.

  ENDMETHOD.

ENDCLASS.
