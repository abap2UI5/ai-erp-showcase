"! Mock of zabaputil_if_bus_ewm_tu
CLASS zabaputil_cl_bus_ewm_tu_m DEFINITION
  PUBLIC
  FINAL
  CREATE PUBLIC.

  PUBLIC SECTION.

    INTERFACES zabaputil_if_bus_ewm_tu.

  PROTECTED SECTION.
  PRIVATE SECTION.

    "! A transportation unit, by its activity and - when given - its number. None: a
    "! message, and the result is initial.
    METHODS tu_find
      IMPORTING
        is_ewm           TYPE zabaputil_cl_bus_mock=>ty_s_ewm
        iv_tu_num        TYPE clike
        iv_tu_sr_act_num TYPE clike
      CHANGING
        ct_bapiret       TYPE bapirettab
      RETURNING
        VALUE(result)    TYPE zabaputil_if_bus_ewm_tu=>ty_s_tu.

    "! The position of a status in the order it is reached - 0: no status
    METHODS status_rank
      IMPORTING
        iv_status     TYPE clike
      RETURNING
        VALUE(result) TYPE i.

    "! The deliveries of a transportation unit whose handling units are not all loaded,
    "! as a message each
    METHODS loading_check
      IMPORTING
        is_ewm     TYPE zabaputil_cl_bus_mock=>ty_s_ewm
        is_tu      TYPE zabaputil_if_bus_ewm_tu=>ty_s_tu
      CHANGING
        ct_bapiret TYPE bapirettab.

ENDCLASS.


CLASS zabaputil_cl_bus_ewm_tu_m IMPLEMENTATION.

  METHOD tu_find.

    DATA(lv_act) = zabaputil_cl_bus_mock=>plain( iv_tu_sr_act_num ).
    DATA(lv_num) = zabaputil_cl_bus_mock=>plain( iv_tu_num ).
    LOOP AT is_ewm-t_tu INTO result.
      IF zabaputil_cl_bus_mock=>plain( result-tu_sr_act_num ) = lv_act
          AND ( lv_num IS INITIAL OR zabaputil_cl_bus_mock=>plain( result-tu_num ) = lv_num ).
        RETURN.
      ENDIF.
    ENDLOOP.
    CLEAR result.
    zabaputil_cl_util_util_context=>bapi_msg_add_text( EXPORTING iv_text    = |Transportation unit { lv_num } with activity { lv_act } does not exist|
                                                       CHANGING  ct_bapiret = ct_bapiret ).

  ENDMETHOD.

  METHOD status_rank.

    DATA(lv_status) = to_upper( condense( |{ iv_status }| ) ).
    result = SWITCH #( lv_status
                       WHEN zabaputil_if_bus_ewm_tu=>cs_status-planned  THEN 1
                       WHEN zabaputil_if_bus_ewm_tu=>cs_status-arrived  THEN 2
                       WHEN zabaputil_if_bus_ewm_tu=>cs_status-docked   THEN 3
                       WHEN zabaputil_if_bus_ewm_tu=>cs_status-loading  THEN 4
                       WHEN zabaputil_if_bus_ewm_tu=>cs_status-loaded   THEN 5
                       WHEN zabaputil_if_bus_ewm_tu=>cs_status-departed THEN 6
                       ELSE 0 ).

  ENDMETHOD.

  METHOD loading_check.

    LOOP AT is_ewm-t_tu_dlv INTO DATA(ls_dlv) WHERE tu_sr_act_num = is_tu-tu_sr_act_num AND huident IS INITIAL.
      DATA(lv_hus)    = 0.
      DATA(lv_loaded) = 0.
      LOOP AT is_ewm-t_hu_ref INTO DATA(ls_ref) WHERE docid = ls_dlv-docid.
        lv_hus = lv_hus + 1.
        LOOP AT is_ewm-t_hu INTO DATA(ls_hu) WHERE guid_hu = ls_ref-guid_hu.
          IF line_exists( is_ewm-t_tu_dlv[ tu_sr_act_num = is_tu-tu_sr_act_num
                                           huident       = ls_hu-huident ] ).
            lv_loaded = lv_loaded + 1.
          ENDIF.
        ENDLOOP.
      ENDLOOP.
      IF lv_hus = 0 OR lv_loaded < lv_hus.
        zabaputil_cl_util_util_context=>bapi_msg_add_text(
          EXPORTING iv_text    = |Delivery { zabaputil_cl_bus_mock=>plain( ls_dlv-docno ) } is not loaded: { lv_loaded } of { lv_hus } handling units|
          CHANGING  ct_bapiret = ct_bapiret ).
      ENDIF.
    ENDLOOP.

  ENDMETHOD.

  METHOD zabaputil_if_bus_ewm_tu~read.

    CLEAR: es_tu, es_activity, ev_direction, ev_mtr, ev_is_error, et_bapiret.

    DATA(ls_tu) = tu_find( EXPORTING is_ewm           = zabaputil_cl_bus_mock=>ewm_get( )
                                     iv_tu_num        = iv_tu_num
                                     iv_tu_sr_act_num = iv_tu_sr_act_num
                           CHANGING  ct_bapiret       = et_bapiret ).
    IF ls_tu IS NOT INITIAL.
      MOVE-CORRESPONDING ls_tu TO es_tu.
      es_activity-tu_sr_act_num = ls_tu-tu_sr_act_num.
      es_activity-act_dir       = ls_tu-act_dir.
      es_activity-yard          = ls_tu-lgnum.
      es_activity-start_plan    = ls_tu-start_plan.
      ev_direction              = ls_tu-act_dir.
      ev_mtr                    = ls_tu-mtr.
    ENDIF.

    zabaputil_cl_util_util_context=>bapi_finish( CHANGING ct_bapiret  = et_bapiret
                                                          cv_is_error = ev_is_error ).

  ENDMETHOD.

  METHOD zabaputil_if_bus_ewm_tu~read_doors.

    CLEAR: et_doors, ev_is_error, et_bapiret.

    DATA(ls_tu) = tu_find( EXPORTING is_ewm           = zabaputil_cl_bus_mock=>ewm_get( )
                                     iv_tu_num        = iv_tu_num
                                     iv_tu_sr_act_num = iv_tu_sr_act_num
                           CHANGING  ct_bapiret       = et_bapiret ).
    IF ls_tu-door IS NOT INITIAL.
      INSERT VALUE #( tu_num        = ls_tu-tu_num
                      tu_sr_act_num = ls_tu-tu_sr_act_num
                      lgnum         = ls_tu-lgnum
                      door          = ls_tu-door
                      start_plan    = ls_tu-start_plan ) INTO TABLE et_doors.
    ENDIF.

    zabaputil_cl_util_util_context=>bapi_finish( CHANGING ct_bapiret  = et_bapiret
                                                          cv_is_error = ev_is_error ).

  ENDMETHOD.

  METHOD zabaputil_if_bus_ewm_tu~read_deliveries.

    CLEAR: et_deliveries, ev_is_error, et_bapiret.

    DATA(ls_ewm) = zabaputil_cl_bus_mock=>ewm_get( ).
    DATA(ls_tu) = tu_find( EXPORTING is_ewm           = ls_ewm
                                     iv_tu_num        = iv_tu_num
                                     iv_tu_sr_act_num = iv_tu_sr_act_num
                           CHANGING  ct_bapiret       = et_bapiret ).
    IF ls_tu IS NOT INITIAL.
      LOOP AT ls_ewm-t_tu_dlv INTO DATA(ls_dlv) WHERE tu_sr_act_num = ls_tu-tu_sr_act_num.
        INSERT ls_dlv INTO TABLE et_deliveries.
      ENDLOOP.
    ENDIF.

    zabaputil_cl_util_util_context=>bapi_finish( CHANGING ct_bapiret  = et_bapiret
                                                          cv_is_error = ev_is_error ).

  ENDMETHOD.

  METHOD zabaputil_if_bus_ewm_tu~change.

    DATA ls_data TYPE zabaputil_if_bus_ewm_tu=>ty_s_bo_tu_data.

    CLEAR: ev_is_error, et_bapiret.

    DATA(ls_ewm) = zabaputil_cl_bus_mock=>ewm_get( ).
    DATA(ls_tu) = tu_find( EXPORTING is_ewm           = ls_ewm
                                     iv_tu_num        = iv_tu_num
                                     iv_tu_sr_act_num = iv_tu_sr_act_num
                           CHANGING  ct_bapiret       = et_bapiret ).

    IF zabaputil_cl_util_util_context=>bapi_check_is_error( et_bapiret ) = abap_false.
      " the data is read first, the given fields overwrite it
      MOVE-CORRESPONDING ls_tu TO ls_data.
      MOVE-CORRESPONDING is_tu_data TO ls_data.
      LOOP AT ls_ewm-t_tu ASSIGNING FIELD-SYMBOL(<ls_tu>) WHERE tu_sr_act_num = ls_tu-tu_sr_act_num.
        <ls_tu>-tu_num_ext        = ls_data-tu_num_ext.
        <ls_tu>-tsp               = ls_data-tsp.
        <ls_tu>-mtr               = ls_data-mtr.
        <ls_tu>-lic_plate         = ls_data-lic_plate.
        <ls_tu>-driver            = ls_data-driver.
      ENDLOOP.
      zabaputil_cl_bus_mock=>ewm_set( is_ewm    = ls_ewm
                                      iv_commit = iv_commit ).
    ENDIF.

    zabaputil_cl_util_util_context=>bapi_finish( CHANGING ct_bapiret  = et_bapiret
                                                          cv_is_error = ev_is_error ).

  ENDMETHOD.

  METHOD zabaputil_if_bus_ewm_tu~activate.

    CLEAR: ev_is_error, et_bapiret.

    zabaputil_cl_util_util_context=>bapi_msg_add_text( EXPORTING iv_text    = `activate( ) of ewm_tu is not mocked`
                                                       CHANGING  ct_bapiret = et_bapiret ).
    ev_is_error = abap_true.

  ENDMETHOD.

  METHOD zabaputil_if_bus_ewm_tu~create_with_reference.

    CLEAR: ev_tu_num, ev_tu_sr_act_num, ev_is_error, et_bapiret.

    zabaputil_cl_util_util_context=>bapi_msg_add_text( EXPORTING iv_text    = `create_with_reference( ) of ewm_tu is not mocked`
                                                       CHANGING  ct_bapiret = et_bapiret ).
    ev_is_error = abap_true.

  ENDMETHOD.

  METHOD zabaputil_if_bus_ewm_tu~read_list.

    DATA lv_lgnum TYPE c LENGTH 4.

    CLEAR: et_data, ev_is_error, et_bapiret.

    lv_lgnum = to_upper( condense( iv_lgnum ) ).
    LOOP AT zabaputil_cl_bus_mock=>ewm_get( )-t_tu INTO DATA(ls_tu) WHERE lgnum = lv_lgnum.
      IF iv_max_rows > 0 AND lines( et_data ) >= iv_max_rows.
        EXIT.
      ENDIF.
      IF zabaputil_cl_bus_mock=>selopt_match( is_row    = ls_tu
                                              it_selopt = it_selopt ) = abap_false.
        CONTINUE.
      ENDIF.
      INSERT ls_tu INTO TABLE et_data.
    ENDLOOP.
    SORT et_data BY start_plan tu_num.

    zabaputil_cl_util_util_context=>bapi_finish( CHANGING ct_bapiret  = et_bapiret
                                                          cv_is_error = ev_is_error ).

  ENDMETHOD.

  METHOD zabaputil_if_bus_ewm_tu~set_status.

    CLEAR: ev_is_error, et_bapiret.

    DATA(ls_ewm) = zabaputil_cl_bus_mock=>ewm_get( ).
    DATA(ls_tu) = tu_find( EXPORTING is_ewm           = ls_ewm
                                     iv_tu_num        = iv_tu_num
                                     iv_tu_sr_act_num = iv_tu_sr_act_num
                           CHANGING  ct_bapiret       = et_bapiret ).
    DATA(lv_status) = to_upper( condense( |{ iv_status }| ) ).
    DATA(lv_tu)     = zabaputil_cl_bus_mock=>plain( ls_tu-tu_num ).

    IF ls_tu IS NOT INITIAL.
      IF status_rank( lv_status ) = 0.
        zabaputil_cl_util_util_context=>bapi_msg_add_text( EXPORTING iv_text    = |Status { lv_status } does not exist|
                                                           CHANGING  ct_bapiret = et_bapiret ).
      ELSEIF status_rank( lv_status ) <= status_rank( ls_tu-status ).
        zabaputil_cl_util_util_context=>bapi_msg_add_text(
          EXPORTING iv_text    = |Transportation unit { lv_tu } has status { ls_tu-status } already - { lv_status } cannot be set|
          CHANGING  ct_bapiret = et_bapiret ).
      ELSEIF status_rank( lv_status ) >= status_rank( zabaputil_if_bus_ewm_tu=>cs_status-docked )
          AND status_rank( lv_status ) <= status_rank( zabaputil_if_bus_ewm_tu=>cs_status-loaded )
          AND ls_tu-door IS INITIAL.
        zabaputil_cl_util_util_context=>bapi_msg_add_text( EXPORTING iv_text    = |Transportation unit { lv_tu } has no door|
                                                           CHANGING  ct_bapiret = et_bapiret ).
      ELSEIF lv_status = zabaputil_if_bus_ewm_tu=>cs_status-loaded.
        loading_check( EXPORTING is_ewm     = ls_ewm
                                 is_tu      = ls_tu
                       CHANGING  ct_bapiret = et_bapiret ).
      ENDIF.
    ENDIF.

    IF zabaputil_cl_util_util_context=>bapi_check_is_error( et_bapiret ) = abap_false.
      LOOP AT ls_ewm-t_tu ASSIGNING FIELD-SYMBOL(<ls_tu>) WHERE tu_sr_act_num = ls_tu-tu_sr_act_num.
        <ls_tu>-status = lv_status.
      ENDLOOP.
      zabaputil_cl_bus_mock=>ewm_set( is_ewm    = ls_ewm
                                      iv_commit = iv_commit ).
    ENDIF.

    zabaputil_cl_util_util_context=>bapi_finish( CHANGING ct_bapiret  = et_bapiret
                                                          cv_is_error = ev_is_error ).

  ENDMETHOD.

  METHOD zabaputil_if_bus_ewm_tu~assign_door.

    DATA lv_door TYPE c LENGTH 4.

    CLEAR: ev_is_error, et_bapiret.

    DATA(ls_ewm) = zabaputil_cl_bus_mock=>ewm_get( ).
    DATA(ls_tu) = tu_find( EXPORTING is_ewm           = ls_ewm
                                     iv_tu_num        = iv_tu_num
                                     iv_tu_sr_act_num = iv_tu_sr_act_num
                           CHANGING  ct_bapiret       = et_bapiret ).
    lv_door = to_upper( condense( iv_door ) ).

    IF lv_door IS INITIAL.
      zabaputil_cl_util_util_context=>bapi_msg_add_text( EXPORTING iv_text    = `No door given`
                                                         CHANGING  ct_bapiret = et_bapiret ).
    ELSEIF ls_tu IS NOT INITIAL.
      IF status_rank( ls_tu-status ) >= status_rank( zabaputil_if_bus_ewm_tu=>cs_status-departed ).
        zabaputil_cl_util_util_context=>bapi_msg_add_text(
          EXPORTING iv_text    = |Transportation unit { zabaputil_cl_bus_mock=>plain( ls_tu-tu_num ) } has departed|
          CHANGING  ct_bapiret = et_bapiret ).
      ENDIF.
      LOOP AT ls_ewm-t_tu INTO DATA(ls_other) WHERE door = lv_door AND tu_sr_act_num <> ls_tu-tu_sr_act_num
                                                 AND status <> zabaputil_if_bus_ewm_tu=>cs_status-departed.
        zabaputil_cl_util_util_context=>bapi_msg_add_text(
          EXPORTING iv_text    = |Door { lv_door } is taken by transportation unit { zabaputil_cl_bus_mock=>plain( ls_other-tu_num ) }|
          CHANGING  ct_bapiret = et_bapiret ).
      ENDLOOP.
    ENDIF.

    IF zabaputil_cl_util_util_context=>bapi_check_is_error( et_bapiret ) = abap_false.
      LOOP AT ls_ewm-t_tu ASSIGNING FIELD-SYMBOL(<ls_tu>) WHERE tu_sr_act_num = ls_tu-tu_sr_act_num.
        <ls_tu>-door = lv_door.
      ENDLOOP.
      zabaputil_cl_bus_mock=>ewm_set( is_ewm    = ls_ewm
                                      iv_commit = iv_commit ).
    ENDIF.

    zabaputil_cl_util_util_context=>bapi_finish( CHANGING ct_bapiret  = et_bapiret
                                                          cv_is_error = ev_is_error ).

  ENDMETHOD.

ENDCLASS.
