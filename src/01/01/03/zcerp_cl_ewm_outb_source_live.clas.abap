"! <p class="shorttext synchronized" lang="en">Outbound monitor - the system</p>
"!
"! Reads the outbound delivery orders of an EWM warehouse through
"! business-api: the headers (zabaputil_if_bus_ewm_dlv=>read_out_headers_list,
"! /SCDL/DB_PROCH_O, at most c_max_rows), their status
"! (read_out_status_list - picking, loading, goods issue), their items
"! (read_out_items_list) and their warehouse tasks
"! (zabaputil_if_bus_ewm_wt=>read_by_delivery, /SCWM/WIP_GETWT4DLV) - all
"! in one call each for every delivery of the list. The wave of a delivery
"! is the highest wave of its tasks.
"!
"! With the start parameter source=demo of the app the factory of
"! business-api returns its mocks (zcerp_cl_99_app_source): this class then
"! reads the deliveries of the sample warehouse W100.
"!
"! Not confirmed on a system: the field names of the delivery tables, and
"! that the status types of the query (DPI, DLO, DGI) are filled for every
"! delivery.
CLASS zcerp_cl_ewm_outb_source_live DEFINITION
  PUBLIC
  FINAL
  CREATE PUBLIC.

  PUBLIC SECTION.
    INTERFACES zcerp_if_ewm_outb_source.

    "! The list reads that many deliveries at most
    CONSTANTS c_max_rows TYPE i VALUE 500.
    "! The document category of an outbound delivery order
    CONSTANTS c_doccat TYPE string VALUE `PDO`.

  PROTECTED SECTION.
  PRIVATE SECTION.

    METHODS messages_of
      IMPORTING
        bapiret       TYPE zabaputil_cl_util_util_context=>ty_t_bapiret
      RETURNING
        VALUE(result) TYPE string_table.

ENDCLASS.


CLASS zcerp_cl_ewm_outb_source_live IMPLEMENTATION.

  METHOD zcerp_if_ewm_outb_source~deliveries_read.

    DATA lt_selopt  TYPE zabaputil_cl_util_util_context=>ty_t_filter_multi.
    DATA lt_bapiret TYPE zabaputil_cl_util_util_context=>ty_t_bapiret.
    DATA lt_docid   TYPE zabaputil_cl_util_util_context=>ty_t_range.
    DATA lt_docno   TYPE string_table.
    DATA lt_status  TYPE zabaputil_if_bus_ewm_dlv=>ty_t_dlv_status.
    DATA lt_item    TYPE zabaputil_if_bus_ewm_dlv=>ty_t_proci_o.
    DATA lt_task    TYPE zabaputil_if_bus_ewm_wt=>ty_t_wt4dlv.
    DATA lv_error   TYPE abap_bool.

    CLEAR: deliveries, messages.

    DATA(lv_warehouse) = to_upper( condense( warehouse ) ).
    IF lv_warehouse IS INITIAL.
      INSERT `Please enter a warehouse number.` INTO TABLE messages.
      RETURN.
    ENDIF.

    INSERT VALUE #( name    = `WHNO`
                    t_range = VALUE #( ( sign = `I` option = `EQ` low = lv_warehouse ) ) ) INTO TABLE lt_selopt.
    zabaputil_cl_bus_factory=>ewm_dlv( )->read_out_headers_list( EXPORTING it_selopt   = lt_selopt
                                                                           iv_max_rows = c_max_rows
                                                                 IMPORTING et_data     = DATA(lt_header)
                                                                           ev_is_error = lv_error
                                                                           et_bapiret  = lt_bapiret ).
    IF lv_error = abap_true.
      messages = messages_of( lt_bapiret ).
      RETURN.
    ENDIF.
    IF lt_header IS INITIAL.
      INSERT |No outbound deliveries in warehouse { lv_warehouse }.| INTO TABLE messages.
      RETURN.
    ENDIF.
    IF lines( lt_header ) >= c_max_rows.
      INSERT |Only the first { c_max_rows } outbound deliveries are shown.| INTO TABLE messages.
    ENDIF.

    LOOP AT lt_header INTO DATA(ls_header).
      INSERT VALUE #( sign = `I` option = `EQ` low = |{ ls_header-docid }| ) INTO TABLE lt_docid.
      INSERT CONV string( ls_header-docno ) INTO TABLE lt_docno.
    ENDLOOP.

    " each read for every delivery at once; one that fails only costs its column
    zabaputil_cl_bus_factory=>ewm_dlv( )->read_out_status_list( EXPORTING it_docno    = lt_docno
                                                                IMPORTING et_data     = lt_status
                                                                          ev_is_error = lv_error
                                                                          et_bapiret  = lt_bapiret ).
    IF lv_error = abap_true.
      INSERT LINES OF messages_of( lt_bapiret ) INTO TABLE messages.
    ENDIF.
    zabaputil_cl_bus_factory=>ewm_dlv( )->read_out_items_list( EXPORTING it_docid    = lt_docid
                                                               IMPORTING et_data     = lt_item
                                                                         ev_is_error = lv_error
                                                                         et_bapiret  = lt_bapiret ).
    IF lv_error = abap_true.
      INSERT LINES OF messages_of( lt_bapiret ) INTO TABLE messages.
    ENDIF.
    zabaputil_cl_bus_factory=>ewm_wt( )->read_by_delivery( EXPORTING iv_lgnum    = lv_warehouse
                                                                     iv_doccat   = c_doccat
                                                                     it_docno    = lt_docno
                                                           IMPORTING et_tasks    = lt_task
                                                                     ev_is_error = lv_error
                                                                     et_bapiret  = lt_bapiret ).
    IF lv_error = abap_true.
      INSERT LINES OF messages_of( lt_bapiret ) INTO TABLE messages.
    ENDIF.

    LOOP AT lt_header INTO ls_header.
      DATA(ls_delivery) = VALUE zcerp_if_ewm_outb_source=>ty_s_delivery(
          delivery = zabaputil_cl_util_util_context=>conv_alpha_out( ls_header-docno )
          doc_id   = |{ ls_header-docid }| ).
      LOOP AT lt_status INTO DATA(ls_status) WHERE docid = ls_header-docid.
        CASE ls_status-status_type.
          WHEN zabaputil_if_bus_ewm_dlv=>cs_status_type-picking.
            ls_delivery-picking = ls_status-status_value.
          WHEN zabaputil_if_bus_ewm_dlv=>cs_status_type-loading.
            ls_delivery-loading = ls_status-status_value.
          WHEN zabaputil_if_bus_ewm_dlv=>cs_status_type-goods_issue.
            ls_delivery-goods_issue = ls_status-status_value.
        ENDCASE.
      ENDLOOP.
      LOOP AT lt_item TRANSPORTING NO FIELDS WHERE docid = ls_header-docid.
        ls_delivery-items = ls_delivery-items + 1.
      ENDLOOP.
      LOOP AT lt_task INTO DATA(ls_task) WHERE rdocid = ls_header-docid.
        ls_delivery-tasks = ls_delivery-tasks + 1.
        IF ls_task-tostat <> `C`.
          ls_delivery-open_tasks = ls_delivery-open_tasks + 1.
        ENDIF.
        DATA(lv_wave) = zabaputil_cl_util_util_context=>conv_alpha_out( ls_task-wave ).
        IF lv_wave CO `0 ` .
          CLEAR lv_wave.
        ENDIF.
        IF lv_wave IS NOT INITIAL AND ( ls_delivery-wave IS INITIAL OR CONV i( lv_wave ) > CONV i( ls_delivery-wave ) ).
          ls_delivery-wave = lv_wave.
        ENDIF.
      ENDLOOP.
      INSERT ls_delivery INTO TABLE deliveries.
    ENDLOOP.

    SORT deliveries BY delivery.

  ENDMETHOD.

  METHOD zcerp_if_ewm_outb_source~details_read.

    DATA lt_docno   TYPE zabaputil_cl_util_util_context=>ty_t_range.
    DATA lt_bapiret TYPE zabaputil_cl_util_util_context=>ty_t_bapiret.
    DATA lt_item    TYPE zabaputil_if_bus_ewm_dlv=>ty_t_proci_o.
    DATA lt_task    TYPE zabaputil_if_bus_ewm_wt=>ty_t_wt4dlv.
    DATA lv_error   TYPE abap_bool.

    CLEAR: items, tasks, messages.

    DATA(lv_warehouse) = to_upper( condense( warehouse ) ).
    DATA(lv_delivery)  = zabaputil_cl_util_util_context=>conv_alpha_out( condense( delivery ) ).
    IF lv_delivery IS INITIAL.
      RETURN.
    ENDIF.

    INSERT VALUE #( sign   = `I`
                    option = `EQ`
                    low    = zabaputil_cl_util_util_context=>conv_alpha_in( iv_value  = lv_delivery
                                                                            iv_length = 35 ) ) INTO TABLE lt_docno.
    zabaputil_cl_bus_factory=>ewm_dlv( )->read_out_items_list( EXPORTING it_docno    = lt_docno
                                                               IMPORTING et_data     = lt_item
                                                                         ev_is_error = lv_error
                                                                         et_bapiret  = lt_bapiret ).
    IF lv_error = abap_true.
      INSERT LINES OF messages_of( lt_bapiret ) INTO TABLE messages.
    ENDIF.
    LOOP AT lt_item INTO DATA(ls_item).
      INSERT VALUE #( item     = zabaputil_cl_util_util_context=>conv_alpha_out( ls_item-itemno )
                      product  = zabaputil_cl_util_util_context=>conv_alpha_out( ls_item-productno )
                      batch    = condense( ls_item-batchno )
                      quantity = ls_item-qty
                      unit     = condense( ls_item-uom ) ) INTO TABLE items.
    ENDLOOP.

    zabaputil_cl_bus_factory=>ewm_wt( )->read_by_delivery( EXPORTING iv_lgnum    = lv_warehouse
                                                                     iv_doccat   = c_doccat
                                                                     it_docno    = VALUE string_table( ( lv_delivery ) )
                                                           IMPORTING et_tasks    = lt_task
                                                                     ev_is_error = lv_error
                                                                     et_bapiret  = lt_bapiret ).
    IF lv_error = abap_true.
      INSERT LINES OF messages_of( lt_bapiret ) INTO TABLE messages.
    ENDIF.
    LOOP AT lt_task INTO DATA(ls_task).
      DATA(lv_wave) = zabaputil_cl_util_util_context=>conv_alpha_out( ls_task-wave ).
      IF lv_wave CO `0 `.
        CLEAR lv_wave.
      ENDIF.
      INSERT VALUE #( task         = zabaputil_cl_util_util_context=>conv_alpha_out( ls_task-tanum )
                      is_open      = xsdbool( ls_task-tostat <> `C` )
                      source_bin   = condense( ls_task-vlpla )
                      dest_bin     = condense( ls_task-nlpla )
                      dest_hu      = zabaputil_cl_util_util_context=>conv_alpha_out( ls_task-nlenr )
                      quantity     = ls_task-vsola
                      unit         = condense( ls_task-altme )
                      wave         = lv_wave
                      confirmed_by = condense( ls_task-confirmed_by ) ) INTO TABLE tasks.
    ENDLOOP.
    " the open ones first
    SORT tasks BY is_open DESCENDING task.

  ENDMETHOD.

  METHOD messages_of.

    result = zabaputil_cl_util_util_context=>msg_get_texts( bapiret ).
    IF result IS INITIAL.
      INSERT `The outbound deliveries could not be read.` INTO TABLE result.
    ENDIF.

  ENDMETHOD.

ENDCLASS.
