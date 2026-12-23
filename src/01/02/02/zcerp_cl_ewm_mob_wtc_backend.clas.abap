"! The warehouse for the process "Create warehouse task", reached through
"! business-api only: zabaputil_if_bus_ewm_stock=>read_physical_by_product
"! for the stock of a product on a bin, zabaputil_if_bus_ewm_hu=>read for
"! the bin of a handling unit, zabaputil_if_bus_ewm_wt=>read_by_source_hu
"! for its open tasks, zabaputil_if_bus_ewm_wt=>create_hu and
"! create_product for the move. A task is created and confirmed in ONE call
"! (SQUIT) with ONE commit: a separate confirm would be a second LUW, and a
"! failing confirm would leave an open task behind. Nothing of it has run
"! on an ERP system.
CLASS zcerp_cl_ewm_mob_wtc_backend DEFINITION
  PUBLIC
  FINAL
  CREATE PUBLIC.

  PUBLIC SECTION.

    INTERFACES zcerp_if_ewm_mob_wtc_backend.

  PROTECTED SECTION.
  PRIVATE SECTION.

    " the first error message of a business-api call, as an exception
    METHODS fail
      IMPORTING
        it_bapiret TYPE zabaputil_cl_util_util_context=>ty_t_bapiret OPTIONAL
        iv_what    TYPE string
      RAISING
        z2ui5_cx_mob_error.

ENDCLASS.


CLASS zcerp_cl_ewm_mob_wtc_backend IMPLEMENTATION.

  METHOD zcerp_if_ewm_mob_wtc_backend~read_items.

    DATA lt_stock   TYPE zabaputil_if_bus_ewm_stock=>ty_t_stock_mon.
    DATA lt_bapiret TYPE zabaputil_cl_util_util_context=>ty_t_bapiret.
    DATA lv_error   TYPE abap_bool.

    zabaputil_cl_bus_factory=>ewm_stock( )->read_physical_by_product( EXPORTING iv_lgnum    = iv_warehouse
                                                                                iv_matnr    = to_upper( condense( iv_product ) )
                                                                      IMPORTING et_stock    = lt_stock
                                                                                ev_is_error = lv_error
                                                                                et_bapiret  = lt_bapiret ).
    IF lv_error = abap_true.
      fail( it_bapiret = lt_bapiret
            iv_what    = |The stock of product { iv_product } could not be read| ).
    ENDIF.

    DATA(lv_bin) = to_upper( zabaputil_cl_util_util_context=>conv_alpha_out( iv_bin ) ).
    LOOP AT lt_stock INTO DATA(ls_stock).
      IF to_upper( zabaputil_cl_util_util_context=>conv_alpha_out( ls_stock-lgpla ) ) <> lv_bin.
        CONTINUE.
      ENDIF.
      INSERT VALUE #( product  = zabaputil_cl_util_util_context=>conv_alpha_out( ls_stock-matnr )
                      hu       = zabaputil_cl_util_util_context=>conv_alpha_out( ls_stock-huident )
                      batch    = condense( ls_stock-charg )
                      cat      = condense( ls_stock-cat )
                      quantity = ls_stock-quan
                      unit     = condense( ls_stock-meins ) ) INTO TABLE result.
    ENDLOOP.

  ENDMETHOD.

  METHOD zcerp_if_ewm_mob_wtc_backend~read_hu_bin.

    DATA ls_header  TYPE zabaputil_if_bus_ewm_hu=>ty_s_huhdr.
    DATA lt_bapiret TYPE zabaputil_cl_util_util_context=>ty_t_bapiret.
    DATA lv_error   TYPE abap_bool.

    zabaputil_cl_bus_factory=>ewm_hu( )->read( EXPORTING iv_lgnum    = iv_warehouse
                                                         iv_huident  = iv_hu
                                               IMPORTING es_header   = ls_header
                                                         ev_is_error = lv_error
                                                         et_bapiret  = lt_bapiret ).
    " "not found" comes as an initial header and a message without type E
    IF lv_error = abap_true OR ls_header IS INITIAL.
      fail( it_bapiret = lt_bapiret
            iv_what    = |Handling unit { iv_hu } not found in warehouse { iv_warehouse }| ).
    ENDIF.
    result = condense( ls_header-lgpla ).

  ENDMETHOD.

  METHOD zcerp_if_ewm_mob_wtc_backend~read_open_tasks.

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

  METHOD zcerp_if_ewm_mob_wtc_backend~move_hu.

    DATA lt_bapiret TYPE zabaputil_cl_util_util_context=>ty_t_bapiret.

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

  ENDMETHOD.

  METHOD zcerp_if_ewm_mob_wtc_backend~move_product.

    DATA lt_bapiret TYPE zabaputil_cl_util_util_context=>ty_t_bapiret.

    zabaputil_cl_bus_factory=>ewm_wt( )->create_product( EXPORTING iv_lgnum    = iv_warehouse
                                                                   iv_procty   = is_move-process_type
                                                                   iv_matnr    = to_upper( condense( is_move-product ) )
                                                                   iv_quantity = is_move-quantity
                                                                   iv_unit     = is_move-unit
                                                                   iv_vlpla    = is_move-source_bin
                                                                   iv_nlpla    = is_move-dest_bin
                                                                   iv_charg    = is_move-batch
                                                                   iv_squit    = abap_true
                                                                   iv_commit   = abap_true
                                                         IMPORTING ev_tanum    = result-task
                                                                   ev_is_error = result-is_error
                                                                   et_bapiret  = lt_bapiret ).
    result-t_message = zabaputil_cl_util_util_context=>msg_get_texts( lt_bapiret ).
    IF result-is_error = abap_true.
      CLEAR result-task.
    ENDIF.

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
