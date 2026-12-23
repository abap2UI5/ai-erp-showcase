"! The warehouse for the process "Create pick handling unit", reached
"! through business-api only: zabaputil_if_bus_ewm_who=>read and
"! zabaputil_if_bus_ewm_wt=>read_by_who for the order and its open tasks,
"! zabaputil_if_bus_ewm_rsrc=>read_assigned_who for the orders of a
"! resource, zabaputil_if_bus_ewm_hu=>create for the handling unit and
"! zabaputil_if_bus_ewm_who=>maintain_hus to make it the pick handling unit
"! of the order - created without a commit, assigned with ONE commit, and
"! rolled back as a whole on an error. Nothing of it has run on an ERP
"! system.
CLASS zcerp_cl_ewm_mob_phu_backend DEFINITION
  PUBLIC
  FINAL
  CREATE PUBLIC.

  PUBLIC SECTION.

    INTERFACES zcerp_if_ewm_mob_phu_backend.

  PROTECTED SECTION.
  PRIVATE SECTION.

    TYPES:
      " a row of /SCWM/TT_WHOHU_MAINT as far as it is filled here
      BEGIN OF ty_s_whohu_maint,
        huident TYPE c LENGTH 20,
        pmat    TYPE x LENGTH 16,
        updkz   TYPE c LENGTH 1,
      END OF ty_s_whohu_maint.
    TYPES ty_t_whohu_maint TYPE STANDARD TABLE OF ty_s_whohu_maint WITH EMPTY KEY.

    METHODS fail
      IMPORTING
        it_bapiret TYPE zabaputil_cl_util_util_context=>ty_t_bapiret OPTIONAL
        iv_what    TYPE string
      RAISING
        z2ui5_cx_mob_error.

ENDCLASS.


CLASS zcerp_cl_ewm_mob_phu_backend IMPLEMENTATION.

  METHOD zcerp_if_ewm_mob_phu_backend~read_order.

    DATA ls_who     TYPE zabaputil_if_bus_ewm_who=>ty_s_who.
    DATA lt_hu      TYPE zabaputil_if_bus_ewm_who=>ty_t_whohu.
    DATA lt_task    TYPE zabaputil_if_bus_ewm_wt=>ty_t_ordim_o.
    DATA lt_bapiret TYPE zabaputil_cl_util_util_context=>ty_t_bapiret.
    DATA lv_error   TYPE abap_bool.

    zabaputil_cl_bus_factory=>ewm_who( )->read( EXPORTING iv_lgnum    = iv_warehouse
                                                          iv_who      = iv_order
                                                IMPORTING es_who      = ls_who
                                                          et_hus      = lt_hu
                                                          ev_is_error = lv_error
                                                          et_bapiret  = lt_bapiret ).
    IF lv_error = abap_true OR ls_who IS INITIAL.
      fail( it_bapiret = lt_bapiret
            iv_what    = |Warehouse order { iv_order } not found in warehouse { iv_warehouse }| ).
    ENDIF.

    zabaputil_cl_bus_factory=>ewm_wt( )->read_by_who( EXPORTING iv_lgnum    = iv_warehouse
                                                                iv_who      = ls_who-who
                                                      IMPORTING et_tasks    = lt_task
                                                                ev_is_error = lv_error
                                                                et_bapiret  = lt_bapiret ).
    IF lv_error = abap_true.
      fail( it_bapiret = lt_bapiret
            iv_what    = |The tasks of warehouse order { iv_order } could not be read| ).
    ENDIF.

    result = VALUE #( order  = zabaputil_cl_util_util_context=>conv_alpha_out( ls_who-who )
                      status = condense( ls_who-status ) ).
    LOOP AT lt_task INTO DATA(ls_task) WHERE flghuto = abap_false AND tostat <> 'C'.
      INSERT VALUE #( task       = zabaputil_cl_util_util_context=>conv_alpha_out( ls_task-tanum )
                      source_bin = condense( ls_task-vlpla )
                      dest_hu    = zabaputil_cl_util_util_context=>conv_alpha_out( ls_task-nlenr ) ) INTO TABLE result-t_task.
    ENDLOOP.
    LOOP AT lt_hu INTO DATA(ls_hu).
      INSERT CONV string( zabaputil_cl_util_util_context=>conv_alpha_out( ls_hu-huident ) ) INTO TABLE result-t_hu.
    ENDLOOP.

  ENDMETHOD.

  METHOD zcerp_if_ewm_mob_phu_backend~read_assigned_orders.

    DATA lt_who     TYPE zabaputil_if_bus_ewm_rsrc=>ty_t_rsrc_who.
    DATA lt_bapiret TYPE zabaputil_cl_util_util_context=>ty_t_bapiret.
    DATA lv_error   TYPE abap_bool.

    zabaputil_cl_bus_factory=>ewm_rsrc( )->read_assigned_who( EXPORTING iv_lgnum    = iv_warehouse
                                                                        iv_rsrc     = iv_resource
                                                              IMPORTING et_rsrc_who = lt_who
                                                                        ev_is_error = lv_error
                                                                        et_bapiret  = lt_bapiret ).
    IF lv_error = abap_true.
      fail( it_bapiret = lt_bapiret
            iv_what    = |The warehouse orders of resource { iv_resource } could not be read| ).
    ENDIF.
    LOOP AT lt_who INTO DATA(ls_who).
      INSERT CONV string( zabaputil_cl_util_util_context=>conv_alpha_out( ls_who-who ) ) INTO TABLE result.
    ENDLOOP.

  ENDMETHOD.

  METHOD zcerp_if_ewm_mob_phu_backend~create_pick_hu.

    DATA lt_bapiret TYPE zabaputil_cl_util_util_context=>ty_t_bapiret.
    DATA lv_matid   TYPE zabaputil_if_bus_ewm_stock=>ty_matid.

    zabaputil_cl_bus_factory=>ewm_stock( )->read_product_id( EXPORTING iv_matnr    = to_upper( condense( iv_packaging ) )
                                                             IMPORTING ev_matid    = lv_matid
                                                                       ev_is_error = result-is_error
                                                                       et_bapiret  = lt_bapiret ).
    IF result-is_error = abap_true OR lv_matid IS INITIAL.
      result-is_error = abap_true.
      INSERT |Packaging material { iv_packaging } is not known| INTO TABLE result-t_message.
      RETURN.
    ENDIF.

    zabaputil_cl_bus_factory=>ewm_hu( )->create( EXPORTING iv_lgnum    = iv_warehouse
                                                           iv_pmat     = to_upper( condense( iv_packaging ) )
                                                           iv_huident  = iv_hu
                                                           iv_lgpla    = iv_bin
                                                           iv_commit   = abap_false
                                                 IMPORTING ev_huident  = result-hu
                                                           ev_is_error = result-is_error
                                                           et_bapiret  = lt_bapiret ).
    result-t_message = zabaputil_cl_util_util_context=>msg_get_texts( lt_bapiret ).
    IF result-is_error = abap_true.
      zabaputil_cl_util_util_context=>db_rollback( ).
      CLEAR result-hu.
      RETURN.
    ENDIF.

    DATA(lt_whohu) = VALUE ty_t_whohu_maint( ( huident = result-hu
                                               pmat    = lv_matid
                                               updkz   = 'I' ) ).
    zabaputil_cl_bus_factory=>ewm_who( )->maintain_hus( EXPORTING iv_lgnum    = iv_warehouse
                                                                  iv_who      = iv_order
                                                                  it_whohu    = lt_whohu
                                                                  iv_commit   = abap_true
                                                        IMPORTING ev_is_error = result-is_error
                                                                  et_bapiret  = lt_bapiret ).
    INSERT LINES OF zabaputil_cl_util_util_context=>msg_get_texts( lt_bapiret ) INTO TABLE result-t_message.
    IF result-is_error = abap_true.
      zabaputil_cl_util_util_context=>db_rollback( ).
      CLEAR result-hu.
    ENDIF.
    result-hu = zabaputil_cl_util_util_context=>conv_alpha_out( result-hu ).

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
