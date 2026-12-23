"! <p class="shorttext synchronized" lang="en">Capacity planning - the operations of the system</p>
"!
"! Reads the planning board through business-api:
"! <ul>
"! <li>the work centers of the plant (zabaputil_if_bus_pp_order=>
"! read_work_centers_list, CRHD)</li>
"! <li>the open production orders of the plant (read_list, AUFK, order
"! category 10, neither technically completed nor closed) and of each its
"! operations with the earliest scheduled dates of the execution
"! (read( ), BAPI_PRODORD_GET_DETAIL) - one call per order, hence at most
"! c_max_orders orders</li>
"! </ul>
"! A moved operation is posted with zabaputil_if_bus_pp_order=>
"! change_operation (new dates and work center, one call with commit per
"! operation). Without a system (source=demo, and the unit tests) the same
"! calls are answered by the mock of business-api: the sample orders of
"! plant 1000, their operations scheduled one after the other between the
"! basic dates - a moved operation keeps the dates it was moved to.
CLASS zcerp_cl_pp_cap_source_live DEFINITION
  PUBLIC
  FINAL
  CREATE PUBLIC.

  PUBLIC SECTION.
    INTERFACES zcerp_if_pp_cap_source.

    "! The board reads at most that many orders, each with a call of its own
    CONSTANTS c_max_orders TYPE i VALUE 50.

  PROTECTED SECTION.
  PRIVATE SECTION.
ENDCLASS.


CLASS zcerp_cl_pp_cap_source_live IMPLEMENTATION.

  METHOD zcerp_if_pp_cap_source~plan_read.

    DATA lt_werks   TYPE zabaputil_cl_util_util_context=>ty_t_range.
    DATA lt_arbpl   TYPE zabaputil_cl_util_util_context=>ty_t_range.
    DATA lt_autyp   TYPE zabaputil_cl_util_util_context=>ty_t_range.
    DATA lt_selopt  TYPE zabaputil_cl_util_util_context=>ty_t_filter_multi.
    DATA lt_bapiret TYPE zabaputil_cl_util_util_context=>ty_t_bapiret.
    DATA lv_error   TYPE abap_bool.

    CLEAR: work_centers, operations, messages.

    IF filter-plant IS INITIAL.
      INSERT `Please enter a plant.` INTO TABLE messages.
      RETURN.
    ENDIF.
    lt_werks = CORRESPONDING #( filter-plant ).
    lt_arbpl = CORRESPONDING #( filter-work_center ).

    zabaputil_cl_bus_factory=>pp_order( )->read_work_centers_list( EXPORTING it_werks    = lt_werks
                                                                             it_arbpl    = lt_arbpl
                                                                   IMPORTING et_crhd     = DATA(lt_crhd)
                                                                             ev_is_error = lv_error
                                                                             et_bapiret  = lt_bapiret ).
    IF lv_error = abap_true.
      messages = zabaputil_cl_util_util_context=>msg_get_texts( lt_bapiret ).
      RETURN.
    ENDIF.
    SORT lt_crhd BY arbpl.
    LOOP AT lt_crhd INTO DATA(ls_crhd).
      INSERT VALUE #( work_center = condense( ls_crhd-arbpl )
                      plant       = ls_crhd-werks
                      supply_area = condense( ls_crhd-prvbe ) ) INTO TABLE work_centers.
    ENDLOOP.
    IF work_centers IS INITIAL.
      RETURN.
    ENDIF.

    " the open production orders of the plant
    INSERT VALUE #( sign = `I` option = `EQ` low = `10` ) INTO TABLE lt_autyp.
    INSERT VALUE #( name = `PHAS2` t_range = VALUE #( ( sign = `I` option = `EQ` low = `` ) ) ) INTO TABLE lt_selopt.
    INSERT VALUE #( name = `PHAS3` t_range = VALUE #( ( sign = `I` option = `EQ` low = `` ) ) ) INTO TABLE lt_selopt.
    zabaputil_cl_bus_factory=>pp_order( )->read_list( EXPORTING it_werks    = lt_werks
                                                                it_autyp    = lt_autyp
                                                                it_selopt   = lt_selopt
                                                                iv_max_rows = c_max_orders + 1
                                                      IMPORTING et_aufk     = DATA(lt_aufk)
                                                                ev_is_error = lv_error
                                                                et_bapiret  = lt_bapiret ).
    IF lv_error = abap_true.
      CLEAR work_centers.
      messages = zabaputil_cl_util_util_context=>msg_get_texts( lt_bapiret ).
      RETURN.
    ENDIF.
    IF lines( lt_aufk ) > c_max_orders.
      CLEAR work_centers.
      INSERT |More than { c_max_orders } open orders - please narrow the work centers.| INTO TABLE messages.
      RETURN.
    ENDIF.
    SORT lt_aufk BY aufnr.

    LOOP AT lt_aufk INTO DATA(ls_aufk).
      zabaputil_cl_bus_factory=>pp_order( )->read( EXPORTING iv_aufnr     = ls_aufk-aufnr
                                                   IMPORTING es_header    = DATA(ls_header)
                                                             et_operation = DATA(lt_operation)
                                                             ev_is_error  = lv_error
                                                             et_bapiret   = lt_bapiret ).
      IF lv_error = abap_true.
        CLEAR: work_centers, operations.
        messages = zabaputil_cl_util_util_context=>msg_get_texts( lt_bapiret ).
        RETURN.
      ENDIF.
      LOOP AT lt_operation INTO DATA(ls_operation).
        DATA(lv_work_center) = condense( CONV string( ls_operation-work_center ) ).
        " only the work centers of the filter, and only what is scheduled
        IF NOT line_exists( work_centers[ work_center = lv_work_center ] )
            OR ls_operation-earl_sched_start_date_exec IS INITIAL.
          CONTINUE.
        ENDIF.
        INSERT VALUE #( order       = zabaputil_cl_util_util_context=>conv_alpha_out( ls_aufk-aufnr )
                        operation   = ls_operation-operation_number
                        description = ls_operation-description
                        material    = zabaputil_cl_util_util_context=>conv_alpha_out( ls_header-material )
                        work_center = lv_work_center
                        quantity    = ls_operation-quantity
                        unit        = ls_operation-operation_measure_unit
                        start_date  = ls_operation-earl_sched_start_date_exec
                        start_time  = ls_operation-earl_sched_start_time_exec
                        end_date    = COND #( WHEN ls_operation-earl_sched_fin_date_exec IS INITIAL
                                              THEN ls_operation-earl_sched_start_date_exec
                                              ELSE ls_operation-earl_sched_fin_date_exec )
                        end_time    = ls_operation-earl_sched_fin_time_exec
                        released    = xsdbool( ls_aufk-phas1 = abap_true ) ) INTO TABLE operations.
      ENDLOOP.
    ENDLOOP.
    SORT operations BY start_date start_time order operation.

  ENDMETHOD.

  METHOD zcerp_if_pp_cap_source~operations_move.

    DATA lt_bapiret TYPE zabaputil_cl_util_util_context=>ty_t_bapiret.
    DATA lv_error   TYPE abap_bool.

    CLEAR: messages, is_error.

    LOOP AT moves INTO DATA(ls_move).
      zabaputil_cl_bus_factory=>pp_order( )->change_operation(
        EXPORTING iv_aufnr       = zabaputil_cl_util_util_context=>conv_alpha_in( iv_value  = ls_move-order
                                                                                  iv_length = 12 )
                  iv_vornr       = ls_move-operation
                  iv_arbpl       = ls_move-work_center
                  iv_start_date  = ls_move-start_date
                  iv_start_time  = ls_move-start_time
                  iv_finish_date = ls_move-end_date
                  iv_finish_time = ls_move-end_time
                  iv_commit      = abap_true
        IMPORTING ev_is_error    = lv_error
                  et_bapiret     = lt_bapiret ).
      IF lv_error = abap_true.
        is_error = abap_true.
        LOOP AT zabaputil_cl_util_util_context=>msg_get_texts( lt_bapiret ) INTO DATA(lv_text).
          INSERT |{ ls_move-order }/{ ls_move-operation }: { lv_text }| INTO TABLE messages.
        ENDLOOP.
      ELSE.
        INSERT |{ ls_move-order }/{ ls_move-operation }: rescheduled to { ls_move-work_center }| INTO TABLE messages.
      ENDIF.
    ENDLOOP.

  ENDMETHOD.

ENDCLASS.
