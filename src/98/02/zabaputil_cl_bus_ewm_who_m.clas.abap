"! Mock of zabaputil_if_bus_ewm_who
CLASS zabaputil_cl_bus_ewm_who_m DEFINITION
  PUBLIC
  FINAL
  CREATE PUBLIC.

  PUBLIC SECTION.

    INTERFACES zabaputil_if_bus_ewm_who.

  PROTECTED SECTION.
  PRIVATE SECTION.

    "! abap_true when a warehouse order has an open warehouse task
    METHODS has_open_task
      IMPORTING
        is_ewm        TYPE zabaputil_cl_bus_mock=>ty_s_ewm
        is_who        TYPE zabaputil_if_bus_ewm_who=>ty_s_who
      RETURNING
        VALUE(result) TYPE abap_bool.

ENDCLASS.


CLASS zabaputil_cl_bus_ewm_who_m IMPLEMENTATION.

  METHOD has_open_task.

    LOOP AT is_ewm-t_task TRANSPORTING NO FIELDS WHERE lgnum = is_who-lgnum AND who = is_who-who AND tostat <> 'C'.
      result = abap_true.
      RETURN.
    ENDLOOP.

  ENDMETHOD.

  METHOD zabaputil_if_bus_ewm_who~maintain_hus.

    " a pick handling unit is the destination handling unit of the open product tasks
    " of the order: UPDKZ I assigns it to those that have none, D takes it off them
    DATA lv_lgnum   TYPE c LENGTH 4.
    DATA lv_updkz   TYPE c LENGTH 1.
    DATA lv_count   TYPE i.
    FIELD-SYMBOLS <lv_huident> TYPE any.
    FIELD-SYMBOLS <lv_updkz>   TYPE any.
    FIELD-SYMBOLS <ls_task>    TYPE zabaputil_if_bus_ewm_wt=>ty_s_ordim_c.

    CLEAR: ev_is_error, et_bapiret.

    DATA(ls_ewm) = zabaputil_cl_bus_mock=>ewm_get( ).
    lv_lgnum = to_upper( condense( iv_lgnum ) ).
    DATA(lv_who) = zabaputil_cl_bus_mock=>plain( iv_who ).
    DATA(ls_who) = VALUE zabaputil_if_bus_ewm_who=>ty_s_who( ).
    LOOP AT ls_ewm-t_who INTO DATA(ls_row) WHERE lgnum = lv_lgnum.
      IF zabaputil_cl_bus_mock=>plain( ls_row-who ) = lv_who.
        ls_who = ls_row.
        EXIT.
      ENDIF.
    ENDLOOP.
    IF ls_who IS INITIAL.
      zabaputil_cl_util_util_context=>bapi_msg_add_text( EXPORTING iv_text    = |Warehouse order { lv_who } does not exist in warehouse { lv_lgnum }|
                                                         CHANGING  ct_bapiret = et_bapiret ).
    ELSEIF ls_who-status = 'C'.
      zabaputil_cl_util_util_context=>bapi_msg_add_text( EXPORTING iv_text    = |Warehouse order { lv_who } is completed|
                                                         CHANGING  ct_bapiret = et_bapiret ).
    ENDIF.
    IF it_whohu IS INITIAL.
      zabaputil_cl_util_util_context=>bapi_msg_add_text( EXPORTING iv_text    = `No handling unit given`
                                                         CHANGING  ct_bapiret = et_bapiret ).
    ENDIF.

    LOOP AT it_whohu ASSIGNING FIELD-SYMBOL(<ls_whohu>).
      IF zabaputil_cl_util_util_context=>bapi_check_is_error( et_bapiret ) = abap_true.
        EXIT.
      ENDIF.
      ASSIGN COMPONENT 'HUIDENT' OF STRUCTURE <ls_whohu> TO <lv_huident>.
      IF sy-subrc <> 0.
        zabaputil_cl_util_util_context=>bapi_msg_add_text( EXPORTING iv_text    = `A row without the field HUIDENT`
                                                           CHANGING  ct_bapiret = et_bapiret ).
        EXIT.
      ENDIF.
      lv_updkz = 'I'.
      ASSIGN COMPONENT 'UPDKZ' OF STRUCTURE <ls_whohu> TO <lv_updkz>.
      IF sy-subrc = 0 AND <lv_updkz> IS NOT INITIAL.
        lv_updkz = to_upper( <lv_updkz> ).
      ENDIF.
      DATA(ls_hu) = zabaputil_cl_bus_mock=>ewm_hu_get( is_ewm     = ls_ewm
                                                       iv_lgnum   = lv_lgnum
                                                       iv_huident = <lv_huident> ).
      IF ls_hu IS INITIAL.
        zabaputil_cl_util_util_context=>bapi_msg_add_text(
          EXPORTING iv_text    = |Handling unit { zabaputil_cl_bus_mock=>plain( <lv_huident> ) } does not exist in warehouse { lv_lgnum }|
          CHANGING  ct_bapiret = et_bapiret ).
        EXIT.
      ENDIF.

      CLEAR lv_count.
      LOOP AT ls_ewm-t_task ASSIGNING <ls_task>
           WHERE lgnum = lv_lgnum AND who = ls_who-who AND tostat <> 'C' AND flghuto = abap_false.
        IF lv_updkz = 'D' AND <ls_task>-dguid_hu = ls_hu-guid_hu.
          CLEAR: <ls_task>-nlenr, <ls_task>-dguid_hu.
          lv_count = lv_count + 1.
        ELSEIF lv_updkz <> 'D' AND <ls_task>-nlenr IS INITIAL.
          <ls_task>-nlenr    = ls_hu-huident.
          <ls_task>-dguid_hu = ls_hu-guid_hu.
          lv_count = lv_count + 1.
        ENDIF.
      ENDLOOP.
      IF lv_count = 0.
        zabaputil_cl_util_util_context=>bapi_msg_add_text(
          EXPORTING iv_text    = COND #( WHEN lv_updkz = 'D'
                                         THEN |Handling unit { zabaputil_cl_bus_mock=>plain( ls_hu-huident ) } is not assigned to warehouse order { lv_who }|
                                         ELSE |Warehouse order { lv_who } has no open task without a pick handling unit| )
          CHANGING  ct_bapiret = et_bapiret ).
      ENDIF.
    ENDLOOP.

    IF zabaputil_cl_util_util_context=>bapi_check_is_error( et_bapiret ) = abap_false.
      zabaputil_cl_bus_mock=>ewm_set( is_ewm    = ls_ewm
                                      iv_commit = iv_commit ).
      zabaputil_cl_util_util_context=>bapi_msg_add_text( EXPORTING iv_text    = |Handling units of warehouse order { lv_who } saved|
                                                         iv_type    = 'S'
                                                         CHANGING  ct_bapiret = et_bapiret ).
    ENDIF.

    zabaputil_cl_util_util_context=>bapi_finish( CHANGING ct_bapiret  = et_bapiret
                                                          cv_is_error = ev_is_error ).

  ENDMETHOD.

  METHOD zabaputil_if_bus_ewm_who~read.

    " the handling units of an order are the destination handling units of its tasks
    DATA lv_lgnum TYPE c LENGTH 4.
    DATA ls_hu    TYPE zabaputil_if_bus_ewm_who=>ty_s_whohu.

    CLEAR: es_who, et_hus, ev_is_error, et_bapiret.

    DATA(ls_ewm) = zabaputil_cl_bus_mock=>ewm_get( ).
    lv_lgnum = to_upper( condense( iv_lgnum ) ).
    DATA(lv_who) = zabaputil_cl_bus_mock=>plain( iv_who ).
    LOOP AT ls_ewm-t_who INTO DATA(ls_row) WHERE lgnum = lv_lgnum.
      IF zabaputil_cl_bus_mock=>plain( ls_row-who ) = lv_who.
        es_who = ls_row.
        EXIT.
      ENDIF.
    ENDLOOP.

    IF es_who IS INITIAL.
      zabaputil_cl_util_util_context=>bapi_msg_add_text( EXPORTING iv_text    = |Warehouse order { lv_who } does not exist in warehouse { lv_lgnum }|
                                                         CHANGING  ct_bapiret = et_bapiret ).
    ELSE.
      LOOP AT ls_ewm-t_task INTO DATA(ls_task)
           WHERE lgnum = lv_lgnum AND who = es_who-who AND nlenr IS NOT INITIAL AND flghuto = abap_false.
        IF line_exists( et_hus[ huident = ls_task-nlenr ] ).
          CONTINUE.
        ENDIF.
        DATA(ls_header) = zabaputil_cl_bus_mock=>ewm_hu_get( is_ewm     = ls_ewm
                                                             iv_lgnum   = lv_lgnum
                                                             iv_huident = ls_task-nlenr ).
        CLEAR ls_hu.
        ls_hu-lgnum   = lv_lgnum.
        ls_hu-who     = es_who-who.
        ls_hu-hukng   = lines( et_hus ) + 1.
        ls_hu-pmat    = ls_header-pmat_guid.
        ls_hu-huident = ls_task-nlenr.
        ls_hu-hutyp   = ls_header-hutyp.
        INSERT ls_hu INTO TABLE et_hus.
      ENDLOOP.
    ENDIF.

    zabaputil_cl_util_util_context=>bapi_finish( CHANGING ct_bapiret  = et_bapiret
                                                          cv_is_error = ev_is_error ).

  ENDMETHOD.

  METHOD zabaputil_if_bus_ewm_who~select_for_resource.

    DATA ls_rsrc   TYPE zabaputil_if_bus_ewm_rsrc=>ty_s_rsrc.
    DATA ls_ty     TYPE zabaputil_if_bus_ewm_who=>ty_s_wo_rsrc_ty.
    DATA ls_next   TYPE zabaputil_if_bus_ewm_who=>ty_s_who.
    DATA lv_lgnum  TYPE c LENGTH 4.
    DATA lv_rsrc   TYPE c LENGTH 18.
    DATA lv_queue  TYPE c LENGTH 10.
    FIELD-SYMBOLS <lv_field> TYPE any.
    FIELD-SYMBOLS <ls_who>   TYPE zabaputil_if_bus_ewm_who=>ty_s_who.

    CLEAR: es_rsrc, et_wo_rsrc_ty, ev_is_error, et_bapiret.

    DATA(ls_ewm) = zabaputil_cl_bus_mock=>ewm_get( ).
    ASSIGN COMPONENT 'LGNUM' OF STRUCTURE is_rsrc TO <lv_field>.
    IF sy-subrc = 0.
      lv_lgnum = <lv_field>.
    ENDIF.
    ASSIGN COMPONENT 'RSRC' OF STRUCTURE is_rsrc TO <lv_field>.
    IF sy-subrc = 0.
      lv_rsrc = <lv_field>.
    ENDIF.
    ASSIGN COMPONENT 'QUEUE' OF STRUCTURE is_rsrc TO <lv_field>.
    IF sy-subrc = 0.
      lv_queue = <lv_field>.
    ENDIF.
    LOOP AT ls_ewm-t_rsrc INTO ls_rsrc WHERE lgnum = lv_lgnum AND rsrc = lv_rsrc.
      EXIT.
    ENDLOOP.
    IF sy-subrc <> 0.
      CLEAR ls_rsrc.
      zabaputil_cl_util_util_context=>bapi_msg_add_text( EXPORTING iv_text    = |Resource { lv_rsrc } does not exist in warehouse { lv_lgnum }|
                                                         CHANGING  ct_bapiret = et_bapiret ).
    ENDIF.

    IF zabaputil_cl_util_util_context=>bapi_check_is_error( et_bapiret ) = abap_false.
      IF lv_queue IS INITIAL.
        lv_queue = ls_rsrc-queue.
      ENDIF.
      " the order the resource works on already comes first, then the oldest of its queue
      LOOP AT ls_ewm-t_who INTO DATA(ls_who)
           WHERE lgnum = lv_lgnum AND rsrc = lv_rsrc AND status <> 'C' AND status <> 'A'.
        IF has_open_task( is_ewm = ls_ewm
                          is_who = ls_who ) = abap_true
            AND ( ls_next IS INITIAL OR ls_who-who < ls_next-who ).
          ls_next = ls_who.
        ENDIF.
      ENDLOOP.
      IF ls_next IS INITIAL.
        LOOP AT ls_ewm-t_who INTO ls_who
             WHERE lgnum = lv_lgnum AND queue = lv_queue AND rsrc IS INITIAL AND status <> 'C' AND status <> 'A'.
          IF has_open_task( is_ewm = ls_ewm
                            is_who = ls_who ) = abap_true
              AND ( ls_next IS INITIAL OR ls_who-who < ls_next-who ).
            ls_next = ls_who.
          ENDIF.
        ENDLOOP.
      ENDIF.

      MOVE-CORRESPONDING ls_rsrc TO es_rsrc.
      es_rsrc-queue = lv_queue.
      " no order in the queue is no error: the resource comes back without one
      IF ls_next IS NOT INITIAL.
        IF iv_norsrc_upd = abap_false.
          LOOP AT ls_ewm-t_who ASSIGNING <ls_who> WHERE lgnum = ls_next-lgnum AND who = ls_next-who.
            <ls_who>-rsrc      = ls_rsrc-rsrc.
            <ls_who>-processor = ls_rsrc-user_name.
            <ls_who>-status    = 'D'.
            IF <ls_who>-started_at IS INITIAL.
              <ls_who>-started_at = zabaputil_cl_bus_mock=>ewm_time( ).
            ENDIF.
          ENDLOOP.
          zabaputil_cl_bus_mock=>ewm_set( is_ewm    = ls_ewm
                                          iv_commit = iv_commit ).
        ENDIF.
        es_rsrc-who     = ls_next-who.
        ls_ty-lgnum     = ls_next-lgnum.
        ls_ty-who       = ls_next-who.
        ls_ty-rsrc_type = ls_rsrc-rsrc_type.
        ls_ty-queue     = ls_next-queue.
        ls_ty-lsd       = ls_next-lsd.
        INSERT ls_ty INTO TABLE et_wo_rsrc_ty.
      ENDIF.
    ENDIF.

    zabaputil_cl_util_util_context=>bapi_finish( CHANGING ct_bapiret  = et_bapiret
                                                          cv_is_error = ev_is_error ).

  ENDMETHOD.

  METHOD zabaputil_if_bus_ewm_who~get.

    CLEAR: es_who, et_hus, et_ordim_o, et_ordim_c, ev_is_error, et_bapiret.

    zabaputil_cl_util_util_context=>bapi_msg_add_text( EXPORTING iv_text    = `get( ) of ewm_who is not mocked`
                                                       CHANGING  ct_bapiret = et_bapiret ).
    ev_is_error = abap_true.

  ENDMETHOD.

  METHOD zabaputil_if_bus_ewm_who~update.

    CLEAR: ev_is_error, et_bapiret.

    zabaputil_cl_util_util_context=>bapi_msg_add_text( EXPORTING iv_text    = `update( ) of ewm_who is not mocked`
                                                       CHANGING  ct_bapiret = et_bapiret ).
    ev_is_error = abap_true.

  ENDMETHOD.

  METHOD zabaputil_if_bus_ewm_who~lock.

    CLEAR: ev_is_error, et_bapiret.

    zabaputil_cl_util_util_context=>bapi_msg_add_text( EXPORTING iv_text    = `lock( ) of ewm_who is not mocked`
                                                       CHANGING  ct_bapiret = et_bapiret ).
    ev_is_error = abap_true.

  ENDMETHOD.

  METHOD zabaputil_if_bus_ewm_who~unlock.

    CLEAR: ev_is_error, et_bapiret.

    zabaputil_cl_util_util_context=>bapi_msg_add_text( EXPORTING iv_text    = `unlock( ) of ewm_who is not mocked`
                                                       CHANGING  ct_bapiret = et_bapiret ).
    ev_is_error = abap_true.

  ENDMETHOD.

  METHOD zabaputil_if_bus_ewm_who~select_waves.

    CLEAR: et_waveitm, et_wavehdr, ev_is_error, et_bapiret.

    zabaputil_cl_util_util_context=>bapi_msg_add_text( EXPORTING iv_text    = `select_waves( ) of ewm_who is not mocked`
                                                       CHANGING  ct_bapiret = et_bapiret ).
    ev_is_error = abap_true.

  ENDMETHOD.

  METHOD zabaputil_if_bus_ewm_who~release_waves.

    CLEAR: et_ordim_o, ev_is_error, et_bapiret.

    zabaputil_cl_util_util_context=>bapi_msg_add_text( EXPORTING iv_text    = `release_waves( ) of ewm_who is not mocked`
                                                       CHANGING  ct_bapiret = et_bapiret ).
    ev_is_error = abap_true.

  ENDMETHOD.

  METHOD zabaputil_if_bus_ewm_who~hold_waves.

    CLEAR: ev_is_error, et_bapiret.

    zabaputil_cl_util_util_context=>bapi_msg_add_text( EXPORTING iv_text    = `hold_waves( ) of ewm_who is not mocked`
                                                       CHANGING  ct_bapiret = et_bapiret ).
    ev_is_error = abap_true.

  ENDMETHOD.

  METHOD zabaputil_if_bus_ewm_who~unhold_waves.

    CLEAR: ev_is_error, et_bapiret.

    zabaputil_cl_util_util_context=>bapi_msg_add_text( EXPORTING iv_text    = `unhold_waves( ) of ewm_who is not mocked`
                                                       CHANGING  ct_bapiret = et_bapiret ).
    ev_is_error = abap_true.

  ENDMETHOD.

  METHOD zabaputil_if_bus_ewm_who~read_wave.

    CLEAR: et_wavehdr, et_waveitm, ev_severity, ev_is_error, et_bapiret.

    zabaputil_cl_util_util_context=>bapi_msg_add_text( EXPORTING iv_text    = `read_wave( ) of ewm_who is not mocked`
                                                       CHANGING  ct_bapiret = et_bapiret ).
    ev_is_error = abap_true.

  ENDMETHOD.

  METHOD zabaputil_if_bus_ewm_who~unassign.

    DATA lv_lgnum TYPE c LENGTH 4.
    DATA lv_found TYPE abap_bool.
    FIELD-SYMBOLS <ls_who> TYPE zabaputil_if_bus_ewm_who=>ty_s_who.

    CLEAR: ev_is_error, et_bapiret.

    DATA(ls_ewm) = zabaputil_cl_bus_mock=>ewm_get( ).
    lv_lgnum = iv_lgnum.
    DATA(lv_who) = zabaputil_cl_bus_mock=>plain( iv_who ).
    LOOP AT ls_ewm-t_who ASSIGNING <ls_who> WHERE lgnum = lv_lgnum.
      IF zabaputil_cl_bus_mock=>plain( <ls_who>-who ) <> lv_who OR lv_who IS INITIAL.
        CONTINUE.
      ENDIF.
      lv_found = abap_true.
      IF <ls_who>-rsrc IS INITIAL.
        zabaputil_cl_util_util_context=>bapi_msg_add_text( EXPORTING iv_text    = |Warehouse order { lv_who } is not assigned to a resource|
                                                           CHANGING  ct_bapiret = et_bapiret ).
      ELSE.
        " back to its queue
        CLEAR: <ls_who>-rsrc, <ls_who>-processor, <ls_who>-status, <ls_who>-started_at.
      ENDIF.
    ENDLOOP.
    IF lv_found = abap_false.
      zabaputil_cl_util_util_context=>bapi_msg_add_text( EXPORTING iv_text    = |Warehouse order { lv_who } does not exist in warehouse { lv_lgnum }|
                                                         CHANGING  ct_bapiret = et_bapiret ).
    ENDIF.

    IF zabaputil_cl_util_util_context=>bapi_check_is_error( et_bapiret ) = abap_false.
      zabaputil_cl_bus_mock=>ewm_set( is_ewm    = ls_ewm
                                      iv_commit = iv_commit ).
    ENDIF.

    zabaputil_cl_util_util_context=>bapi_finish( CHANGING ct_bapiret  = et_bapiret
                                                          cv_is_error = ev_is_error ).

  ENDMETHOD.

  METHOD zabaputil_if_bus_ewm_who~read_list.

    CLEAR: et_data, ev_is_error, et_bapiret.

    LOOP AT zabaputil_cl_bus_mock=>ewm_get( )-t_who INTO DATA(ls_who).
      IF iv_max_rows > 0 AND lines( et_data ) >= iv_max_rows.
        EXIT.
      ENDIF.
      IF zabaputil_cl_bus_mock=>range_match( iv_value = ls_who-lgnum
                                             it_range = it_lgnum ) = abap_false
          OR zabaputil_cl_bus_mock=>range_match( iv_value = ls_who-who
                                                 it_range = it_who ) = abap_false
          OR zabaputil_cl_bus_mock=>range_match( iv_value = ls_who-status
                                                 it_range = it_status ) = abap_false
          OR zabaputil_cl_bus_mock=>range_match( iv_value = ls_who-queue
                                                 it_range = it_queue ) = abap_false
          OR zabaputil_cl_bus_mock=>selopt_match( is_row    = ls_who
                                                  it_selopt = it_selopt ) = abap_false.
        CONTINUE.
      ENDIF.
      INSERT ls_who INTO TABLE et_data.
    ENDLOOP.

    zabaputil_cl_util_util_context=>bapi_finish( CHANGING ct_bapiret  = et_bapiret
                                                          cv_is_error = ev_is_error ).

  ENDMETHOD.

  METHOD zabaputil_if_bus_ewm_who~read_monitor_waves.

    CLEAR: et_data, ev_is_error, et_bapiret.

    zabaputil_cl_util_util_context=>bapi_msg_add_text( EXPORTING iv_text    = `read_monitor_waves( ) of ewm_who is not mocked`
                                                       CHANGING  ct_bapiret = et_bapiret ).
    ev_is_error = abap_true.

  ENDMETHOD.

ENDCLASS.
