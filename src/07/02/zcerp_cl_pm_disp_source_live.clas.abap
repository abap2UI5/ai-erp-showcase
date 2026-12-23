"! <p class="shorttext synchronized" lang="en">Maintenance scheduling - of the system</p>
"!
"! Reads and posts the operations of maintenance orders through business-api:
"! <ul>
"! <li>the open orders of the plants (zabaputil_if_bus_pm_order=>read_list,
"! AUFK, order category 30, not technically completed), then each order
"! with its operations (read)</li>
"! <li>posting: an operation planned anew - work center and the dates it
"! must start and finish (zabaputil_if_bus_pm_order=>maintain, OPERATION
"! CHANGE with CONSTRAINT_DATE_START and _FINISH, type 1 must start / must
"! finish on), one call with commit</li>
"! </ul>
"! Which scheduled dates the system takes from the constraints is to be
"! confirmed on a system. Without a system (source=demo, and the unit tests)
"! the same calls are answered by the mock of business-api: seven orders of
"! plant 1000 at the work centers MECH, ELEC and MSR.
CLASS zcerp_cl_pm_disp_source_live DEFINITION
  PUBLIC
  FINAL
  CREATE PUBLIC.

  PUBLIC SECTION.
    INTERFACES zcerp_if_pm_disp_source.

    "! The list reads at most that many orders - more: a shorter period
    CONSTANTS c_max_orders TYPE i VALUE 200.

  PROTECTED SECTION.

    " What BAPI_ALM_ORDER_MAINTAIN takes, named like the ERP fields
    TYPES:
      BEGIN OF ty_s_method,
        refnumber  TYPE n LENGTH 6,
        objecttype TYPE c LENGTH 15,
        method     TYPE c LENGTH 32,
        objectkey  TYPE c LENGTH 90,
      END OF ty_s_method,
      BEGIN OF ty_s_operation,
        activity               TYPE c LENGTH 4,
        work_cntr              TYPE c LENGTH 8,
        constraint_date_start  TYPE d,
        constraint_time_start  TYPE t,
        constraint_type_start  TYPE c LENGTH 1,
        constraint_date_finish TYPE d,
        constraint_time_finish TYPE t,
        constraint_type_finish TYPE c LENGTH 1,
      END OF ty_s_operation,
      BEGIN OF ty_s_operation_up,
        activity               TYPE c LENGTH 1,
        work_cntr              TYPE c LENGTH 1,
        constraint_date_start  TYPE c LENGTH 1,
        constraint_time_start  TYPE c LENGTH 1,
        constraint_type_start  TYPE c LENGTH 1,
        constraint_date_finish TYPE c LENGTH 1,
        constraint_time_finish TYPE c LENGTH 1,
        constraint_type_finish TYPE c LENGTH 1,
      END OF ty_s_operation_up.
    TYPES ty_t_method TYPE STANDARD TABLE OF ty_s_method WITH EMPTY KEY.
    TYPES ty_t_operation TYPE STANDARD TABLE OF ty_s_operation WITH EMPTY KEY.
    TYPES ty_t_operation_up TYPE STANDARD TABLE OF ty_s_operation_up WITH EMPTY KEY.

  PRIVATE SECTION.
ENDCLASS.


CLASS zcerp_cl_pm_disp_source_live IMPLEMENTATION.

  METHOD zcerp_if_pm_disp_source~operations_read.

    DATA lt_bapiret TYPE zabaputil_cl_util_util_context=>ty_t_bapiret.
    DATA lv_error   TYPE abap_bool.

    CLEAR: operations, messages.

    IF filter-plant IS INITIAL.
      INSERT `Please enter a plant.` INTO TABLE messages.
      RETURN.
    ENDIF.
    " the plants in upper case, as a user may type them
    DATA(lt_werks) = filter-plant.
    LOOP AT lt_werks ASSIGNING FIELD-SYMBOL(<ls_werks>).
      <ls_werks>-low  = to_upper( <ls_werks>-low ).
      <ls_werks>-high = to_upper( <ls_werks>-high ).
    ENDLOOP.

    DATA(lo_order) = zabaputil_cl_bus_factory=>pm_order( ).
    " maintenance and service orders that are not technically completed
    lo_order->read_list( EXPORTING it_autyp    = VALUE zabaputil_cl_util_util_context=>ty_t_range( ( sign = `I` option = `EQ` low = `30` ) )
                                   it_werks    = lt_werks
                                   it_selopt   = VALUE #( ( name    = `PHAS2`
                                                            t_range = VALUE #( ( sign = `I` option = `EQ` low = `` ) ) ) )
                                   iv_max_rows = c_max_orders
                         IMPORTING et_aufk     = DATA(lt_aufk)
                                   ev_is_error = lv_error
                                   et_bapiret  = lt_bapiret ).
    IF lv_error = abap_true.
      messages = zabaputil_cl_util_util_context=>msg_get_texts( lt_bapiret ).
      RETURN.
    ENDIF.

    LOOP AT lt_aufk INTO DATA(ls_aufk) WHERE phas2 IS INITIAL AND phas3 IS INITIAL.
      lo_order->read( EXPORTING iv_aufnr      = ls_aufk-aufnr
                      IMPORTING es_header     = DATA(ls_header)
                                et_operations = DATA(lt_operation)
                                ev_is_error   = lv_error ).
      IF lv_error = abap_true.
        CONTINUE.
      ENDIF.
      LOOP AT lt_operation INTO DATA(ls_operation) WHERE complete IS INITIAL.
        IF ( filter-from IS NOT INITIAL AND ls_operation-earl_sched_start_date < filter-from )
            OR ( filter-to IS NOT INITIAL AND ls_operation-earl_sched_start_date > filter-to ).
          CONTINUE.
        ENDIF.
        INSERT VALUE #( order       = zabaputil_cl_util_util_context=>conv_alpha_out( ls_header-orderid )
                        activity    = ls_operation-activity
                        order_type  = ls_header-order_type
                        order_text  = ls_header-short_text
                        text        = ls_operation-description
                        work_center = ls_operation-work_cntr
                        person      = COND #( WHEN ls_operation-pers_no IS NOT INITIAL
                                              THEN zabaputil_cl_util_util_context=>conv_alpha_out( ls_operation-pers_no ) )
                        equipment   = zabaputil_cl_util_util_context=>conv_alpha_out( ls_header-equipment )
                        funct_loc   = ls_header-funct_loc
                        priority    = ls_header-priority
                        released    = xsdbool( ls_aufk-phas1 = abap_true )
                        start_date  = ls_operation-earl_sched_start_date
                        start_time  = ls_operation-earl_sched_start_time
                        end_date    = ls_operation-earl_sched_fin_date
                        end_time    = ls_operation-earl_sched_fin_time ) INTO TABLE operations.
      ENDLOOP.
    ENDLOOP.

    SORT operations BY start_date start_time order activity.

  ENDMETHOD.

  METHOD zcerp_if_pm_disp_source~reschedule.

    DATA lt_bapiret TYPE zabaputil_cl_util_util_context=>ty_t_bapiret.

    CLEAR: messages, is_error.

    DATA(lv_aufnr) = zabaputil_cl_util_util_context=>conv_alpha_in( iv_value  = operation-order
                                                                    iv_length = 12 ).
    DATA(lv_activity) = |{ operation-activity WIDTH = 4 ALIGN = RIGHT PAD = '0' }|.

    " type 1: the operation must start and must finish on these dates
    zabaputil_cl_bus_factory=>pm_order( )->maintain(
      EXPORTING it_methods      = VALUE ty_t_method( ( refnumber  = 1
                                                       objecttype = `OPERATION`
                                                       method     = `CHANGE`
                                                       objectkey  = |{ lv_aufnr }{ lv_activity }| )
                                                     ( method = `SAVE` ) )
                it_operation    = VALUE ty_t_operation( ( activity               = lv_activity
                                                          work_cntr              = to_upper( operation-work_center )
                                                          constraint_date_start  = operation-start_date
                                                          constraint_time_start  = operation-start_time
                                                          constraint_type_start  = `1`
                                                          constraint_date_finish = operation-end_date
                                                          constraint_time_finish = operation-end_time
                                                          constraint_type_finish = `1` ) )
                it_operation_up = VALUE ty_t_operation_up( ( activity               = abap_true
                                                             work_cntr              = abap_true
                                                             constraint_date_start  = abap_true
                                                             constraint_time_start  = abap_true
                                                             constraint_type_start  = abap_true
                                                             constraint_date_finish = abap_true
                                                             constraint_time_finish = abap_true
                                                             constraint_type_finish = abap_true ) )
                iv_commit       = abap_true
      IMPORTING ev_is_error     = is_error
                et_bapiret      = lt_bapiret ).

    IF is_error = abap_true.
      messages = zabaputil_cl_util_util_context=>msg_get_texts( lt_bapiret ).
      IF messages IS INITIAL.
        INSERT `The rescheduling failed.` INTO TABLE messages.
      ENDIF.
    ELSE.
      INSERT |Operation { lv_activity } of order { operation-order } rescheduled: { operation-work_center }, | &&
             |{ zabaputil_cl_util_util_context=>conv_date_to_string( val    = operation-start_date
                                                                     format = `DD.MM.YYYY` ) } | &&
             |{ operation-start_time(2) }:{ operation-start_time+2(2) } to { operation-end_time(2) }:{ operation-end_time+2(2) }.| INTO TABLE messages.
    ENDIF.

  ENDMETHOD.

ENDCLASS.
