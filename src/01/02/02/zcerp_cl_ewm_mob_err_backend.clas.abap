"! The warehouse for the process "Faulty handling unit", reached through
"! business-api only: zabaputil_if_bus_ewm_hu=>read for the bin of a
"! handling unit, zabaputil_if_bus_ewm_wt=>read_by_source_hu for its open
"! tasks, and for the move zabaputil_if_bus_ewm_hu=>lock, ewm_wt=>create_hu
"! (created and confirmed in one call, one commit) and ewm_hu=>unlock.
"! Nothing of it has run on an ERP system.
CLASS zcerp_cl_ewm_mob_err_backend DEFINITION
  PUBLIC
  FINAL
  CREATE PUBLIC.

  PUBLIC SECTION.

    INTERFACES zcerp_if_ewm_mob_err_backend.

  PROTECTED SECTION.
  PRIVATE SECTION.

    METHODS fail
      IMPORTING
        it_bapiret TYPE zabaputil_cl_util_util_context=>ty_t_bapiret OPTIONAL
        iv_what    TYPE string
      RAISING
        z2ui5_cx_mob_error.

ENDCLASS.


CLASS zcerp_cl_ewm_mob_err_backend IMPLEMENTATION.

  METHOD zcerp_if_ewm_mob_err_backend~read_hu_bin.

    DATA ls_header  TYPE zabaputil_if_bus_ewm_hu=>ty_s_huhdr.
    DATA lt_bapiret TYPE zabaputil_cl_util_util_context=>ty_t_bapiret.
    DATA lv_error   TYPE abap_bool.

    zabaputil_cl_bus_factory=>ewm_hu( )->read( EXPORTING iv_lgnum    = iv_warehouse
                                                         iv_huident  = iv_hu
                                               IMPORTING es_header   = ls_header
                                                         ev_is_error = lv_error
                                                         et_bapiret  = lt_bapiret ).
    IF lv_error = abap_true OR ls_header IS INITIAL.
      fail( it_bapiret = lt_bapiret
            iv_what    = |Handling unit { iv_hu } not found in warehouse { iv_warehouse }| ).
    ENDIF.
    result = condense( ls_header-lgpla ).

  ENDMETHOD.

  METHOD zcerp_if_ewm_mob_err_backend~read_open_tasks.

    DATA lt_task    TYPE zabaputil_if_bus_ewm_wt=>ty_t_ordim_o.
    DATA lt_bapiret TYPE zabaputil_cl_util_util_context=>ty_t_bapiret.
    DATA lv_error   TYPE abap_bool.

    zabaputil_cl_bus_factory=>ewm_wt( )->read_by_source_hu( EXPORTING iv_lgnum    = iv_warehouse
                                                                      iv_huident  = iv_hu
                                                            IMPORTING et_tasks    = lt_task
                                                                      ev_is_error = lv_error
                                                                      et_bapiret  = lt_bapiret ).
    IF lv_error = abap_true.
      fail( it_bapiret = lt_bapiret
            iv_what    = |The open tasks of handling unit { iv_hu } could not be read| ).
    ENDIF.
    LOOP AT lt_task INTO DATA(ls_task) WHERE tostat <> 'C'.
      INSERT CONV string( zabaputil_cl_util_util_context=>conv_alpha_out( ls_task-tanum ) ) INTO TABLE result.
    ENDLOOP.

  ENDMETHOD.

  METHOD zcerp_if_ewm_mob_err_backend~move.

    DATA lt_bapiret TYPE zabaputil_cl_util_util_context=>ty_t_bapiret.
    DATA lt_unlock  TYPE zabaputil_cl_util_util_context=>ty_t_bapiret.

    DATA(lo_hu) = zabaputil_cl_bus_factory=>ewm_hu( ).
    lo_hu->lock( EXPORTING iv_lgnum    = iv_warehouse
                           iv_huident  = iv_hu
                 IMPORTING ev_is_error = result-is_error
                           et_bapiret  = lt_bapiret ).
    IF result-is_error = abap_true.
      result-t_message = zabaputil_cl_util_util_context=>msg_get_texts( lt_bapiret ).
      RETURN.
    ENDIF.

    zabaputil_cl_bus_factory=>ewm_wt( )->create_hu( EXPORTING iv_lgnum    = iv_warehouse
                                                              iv_huident  = iv_hu
                                                              iv_procty   = iv_process_type
                                                              iv_nlpla    = iv_dest_bin
                                                              iv_squit    = abap_true
                                                              iv_commit   = abap_true
                                                    IMPORTING ev_tanum    = result-task
                                                              ev_is_error = result-is_error
                                                              et_bapiret  = lt_bapiret ).
    result-t_message = zabaputil_cl_util_util_context=>msg_get_texts( lt_bapiret ).
    IF result-is_error = abap_true.
      CLEAR result-task.
    ENDIF.

    lo_hu->unlock( EXPORTING iv_lgnum   = iv_warehouse
                             iv_huident = iv_hu
                   IMPORTING et_bapiret = lt_unlock ).

  ENDMETHOD.

  METHOD fail.

    DATA lv_text TYPE string.

    LOOP AT it_bapiret INTO DATA(ls_bapiret) WHERE type CA 'EAX'.
      lv_text = ls_bapiret-message.
      EXIT.
    ENDLOOP.
    RAISE EXCEPTION TYPE z2ui5_cx_mob_error
      EXPORTING
        text = COND string( WHEN lv_text IS INITIAL THEN iv_what ELSE |{ iv_what }: { lv_text }| ).

  ENDMETHOD.

ENDCLASS.
