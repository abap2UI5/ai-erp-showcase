"! <p class="shorttext synchronized" lang="en">Work queue - the warehouse of the system</p>
"!
"! Reads the open work of an EWM warehouse through business-api:
"! <ul>
"! <li>the warehouse orders that are neither confirmed nor cancelled
"! (zabaputil_if_bus_ewm_who=>read_list on /SCWM/WHO)</li>
"! <li>every open warehouse task of the warehouse
"! (zabaputil_if_bus_ewm_wt=>read_open_list on /SCWM/ORDIM_O)</li>
"! <li>the open tasks of one order (zabaputil_if_bus_ewm_wt=>read_by_who)
"! and the number and text of their products
"! (zabaputil_if_bus_ewm_stock=>read_products)</li>
"! </ul>
"! An order is taken from its resource with zabaputil_if_bus_ewm_who=>unassign,
"! posted at once. The rows come in the public types of business-api
"! (ty_t_who, ty_t_ordim_o). Not confirmed on a system.
CLASS zcerp_cl_ewm_queue_source_live DEFINITION
  PUBLIC
  FINAL
  CREATE PUBLIC.

  PUBLIC SECTION.
    INTERFACES zcerp_if_ewm_queue_source.

    "! At most that many orders and tasks are read for the overview
    CONSTANTS c_max_rows TYPE i VALUE 5000.

    "! Every open warehouse task of a warehouse with its age, without its
    "! product - read by the work queue and by the exceptions
    "! (zcerp_cl_ewm_exc_source_live)
    "! @parameter is_error | the tasks could not be read - messages say why
    METHODS open_tasks_read
      IMPORTING
        warehouse TYPE clike
      EXPORTING
        tasks     TYPE zcerp_if_ewm_queue_source=>ty_t_task
        is_error  TYPE abap_bool
        messages  TYPE string_table.

    "! Minutes from a time stamp - CREATED_AT or CONFIRMED_AT of an order or
    "! a task - to now; 0 for none and for one in the future
    CLASS-METHODS age_of
      IMPORTING
        stamp         TYPE numeric
        now           TYPE timestampl
      RETURNING
        VALUE(result) TYPE i.

  PROTECTED SECTION.

    "! A task as the monitor reads it - without its product
    METHODS task_of
      IMPORTING
        row           TYPE zabaputil_if_bus_ewm_wt=>ty_s_ordim_o
      RETURNING
        VALUE(result) TYPE zcerp_if_ewm_queue_source=>ty_s_task.

  PRIVATE SECTION.
    DATA mv_now TYPE timestampl.

ENDCLASS.


CLASS zcerp_cl_ewm_queue_source_live IMPLEMENTATION.

  METHOD zcerp_if_ewm_queue_source~work_read.

    DATA lt_lgnum   TYPE zabaputil_cl_util_util_context=>ty_t_range.
    DATA lt_status  TYPE zabaputil_cl_util_util_context=>ty_t_range.
    DATA lt_bapiret TYPE zabaputil_cl_util_util_context=>ty_t_bapiret.
    DATA lv_error   TYPE abap_bool.

    CLEAR: orders, tasks, messages.

    IF warehouse IS INITIAL.
      INSERT `Please enter a warehouse number.` INTO TABLE messages.
      RETURN.
    ENDIF.
    mv_now = zabaputil_cl_util_util_context=>time_get_timestampl( ).

    " open: neither confirmed (C) nor cancelled (A)
    lt_lgnum  = VALUE #( ( sign = `I` option = `EQ` low = warehouse ) ).
    lt_status = VALUE #( ( sign = `E` option = `EQ` low = `C` )
                         ( sign = `E` option = `EQ` low = `A` ) ).

    zabaputil_cl_bus_factory=>ewm_who( )->read_list( EXPORTING it_lgnum    = lt_lgnum
                                                               it_status   = lt_status
                                                               iv_max_rows = c_max_rows
                                                     IMPORTING et_data     = DATA(lt_who)
                                                               ev_is_error = lv_error
                                                               et_bapiret  = lt_bapiret ).
    IF lv_error = abap_true.
      messages = zabaputil_cl_util_util_context=>msg_get_texts( lt_bapiret ).
      RETURN.
    ENDIF.

    LOOP AT lt_who INTO DATA(ls_who).
      INSERT VALUE #( warehouse_order = zabaputil_cl_util_util_context=>conv_alpha_out( ls_who-who )
                      queue           = condense( ls_who-queue )
                      status          = condense( ls_who-status )
                      resource        = condense( ls_who-rsrc )
                      wave            = zabaputil_cl_util_util_context=>conv_alpha_out( ls_who-wave )
                      age             = age_of( stamp = ls_who-created_at
                                                now   = mv_now ) ) INTO TABLE orders.
    ENDLOOP.

    open_tasks_read( EXPORTING warehouse = warehouse
                     IMPORTING tasks     = tasks
                               is_error  = lv_error
                               messages  = messages ).
    IF lv_error = abap_true.
      CLEAR orders.
      RETURN.
    ENDIF.

    IF lines( orders ) >= c_max_rows OR lines( tasks ) >= c_max_rows.
      INSERT |More than { c_max_rows } orders or tasks are open - the figures are incomplete.|
             INTO TABLE messages.
    ENDIF.

  ENDMETHOD.

  METHOD open_tasks_read.

    DATA lt_bapiret TYPE zabaputil_cl_util_util_context=>ty_t_bapiret.

    CLEAR: tasks, is_error, messages.

    mv_now = zabaputil_cl_util_util_context=>time_get_timestampl( ).
    zabaputil_cl_bus_factory=>ewm_wt( )->read_open_list( EXPORTING iv_lgnum    = warehouse
                                                                   iv_max_rows = c_max_rows
                                                         IMPORTING et_data     = DATA(lt_wt)
                                                                   ev_is_error = is_error
                                                                   et_bapiret  = lt_bapiret ).
    IF is_error = abap_true.
      messages = zabaputil_cl_util_util_context=>msg_get_texts( lt_bapiret ).
      RETURN.
    ENDIF.

    LOOP AT lt_wt INTO DATA(ls_wt).
      INSERT task_of( ls_wt ) INTO TABLE tasks.
    ENDLOOP.

  ENDMETHOD.

  METHOD zcerp_if_ewm_queue_source~tasks_read.

    DATA lt_product TYPE HASHED TABLE OF zabaputil_if_bus_ewm_stock=>ty_s_product WITH UNIQUE KEY matid.
    DATA lt_bapiret TYPE zabaputil_cl_util_util_context=>ty_t_bapiret.
    DATA lv_error   TYPE abap_bool.

    CLEAR: tasks, messages.

    IF warehouse IS INITIAL OR warehouse_order IS INITIAL.
      RETURN.
    ENDIF.
    mv_now = zabaputil_cl_util_util_context=>time_get_timestampl( ).

    zabaputil_cl_bus_factory=>ewm_wt( )->read_by_who( EXPORTING iv_lgnum    = warehouse
                                                                iv_who      = warehouse_order
                                                      IMPORTING et_tasks    = DATA(lt_wt)
                                                                ev_is_error = lv_error
                                                                et_bapiret  = lt_bapiret ).
    IF lv_error = abap_true.
      messages = zabaputil_cl_util_util_context=>msg_get_texts( lt_bapiret ).
      RETURN.
    ENDIF.

    " number and text of the products, in one call - a product not found
    " stays without them
    DATA(lt_matid) = lt_wt.
    DELETE lt_matid WHERE matid IS INITIAL.
    IF lt_matid IS NOT INITIAL.
      zabaputil_cl_bus_factory=>ewm_stock( )->read_products( EXPORTING it_matid   = lt_matid
                                                             IMPORTING et_product = DATA(lt_found) ).
      LOOP AT lt_found INTO DATA(ls_found).
        INSERT ls_found INTO TABLE lt_product.
      ENDLOOP.
    ENDIF.

    LOOP AT lt_wt INTO DATA(ls_wt).
      DATA(ls_task) = task_of( ls_wt ).
      READ TABLE lt_product INTO DATA(ls_product) WITH TABLE KEY matid = ls_wt-matid.
      IF sy-subrc = 0.
        ls_task-product     = ls_product-matnr.
        ls_task-description = ls_product-maktx.
      ENDIF.
      INSERT ls_task INTO TABLE tasks.
    ENDLOOP.

    SORT tasks BY task.

  ENDMETHOD.

  METHOD zcerp_if_ewm_queue_source~unassign.

    DATA lt_bapiret TYPE zabaputil_cl_util_util_context=>ty_t_bapiret.

    CLEAR: is_error, messages.

    zabaputil_cl_bus_factory=>ewm_who( )->unassign( EXPORTING iv_lgnum    = warehouse
                                                              iv_who      = warehouse_order
                                                              iv_commit   = abap_true
                                                    IMPORTING ev_is_error = is_error
                                                              et_bapiret  = lt_bapiret ).
    messages = zabaputil_cl_util_util_context=>msg_get_texts( lt_bapiret ).
    IF is_error = abap_false AND messages IS INITIAL.
      INSERT |Warehouse order { warehouse_order } unassigned from its resource.| INTO TABLE messages.
    ENDIF.

  ENDMETHOD.

  METHOD task_of.

    result = VALUE #(
        task            = zabaputil_cl_util_util_context=>conv_alpha_out( row-tanum )
        warehouse_order = zabaputil_cl_util_util_context=>conv_alpha_out( row-who )
        queue           = condense( row-queue )
        process_type    = condense( row-procty )
        batch           = condense( row-charg )
        quantity        = row-vsola
        unit            = condense( row-altme )
        source_bin      = condense( row-vlpla )
        source_hu       = zabaputil_cl_util_util_context=>conv_alpha_out( row-vlenr )
        dest_bin        = condense( row-nlpla )
        dest_hu         = zabaputil_cl_util_util_context=>conv_alpha_out( row-nlenr )
        age             = age_of( stamp = row-created_at
                                  now   = mv_now ) ).

  ENDMETHOD.

  METHOD age_of.

    DATA lv_stamp TYPE timestampl.

    IF stamp IS INITIAL.
      RETURN.
    ENDIF.
    lv_stamp = stamp.

    result = zabaputil_cl_util_util_context=>time_diff_seconds( time_from = lv_stamp
                                                                time_to   = now ) DIV 60.
    IF result < 0.
      result = 0.
    ENDIF.

  ENDMETHOD.

ENDCLASS.
