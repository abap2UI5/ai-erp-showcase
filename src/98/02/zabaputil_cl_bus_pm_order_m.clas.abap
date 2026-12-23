"! Mock of zabaputil_if_bus_pm_order - the maintenance orders of plant 1000 and
"! their operations in zabaputil_cl_bus_mock=>pm_get( ). maintain( ) knows a new
"! order with its operations (HEADER and OPERATION CREATE, the notification in
"! NOTIF_NO), the release (RELEASE), the technical completion
"! (TECHNICALCOMPLETE) and the change of an operation: its work center
"! (WORK_CNTR), its text (DESCRIPTION) and the dates it is to start and finish
"! (CONSTRAINT_DATE_START, _TIME_START, _DATE_FINISH, _TIME_FINISH), which
"! become its scheduled dates, and the change of a header (HEADER CHANGE): its
"! short text, equipment, priority, main work center and basic dates as its
"! row of it_header_up flags them. A new order keeps the sales order item it
"! is created for (SALES_ORD, S_ORD_ITEM), read_list( ) returns it in KDAUF and
"! KDPOS. Nothing is saved without the method SAVE or after an error.
"! Components are not mocked.
CLASS zabaputil_cl_bus_pm_order_m DEFINITION
  PUBLIC
  FINAL
  CREATE PUBLIC.

  PUBLIC SECTION.

    INTERFACES zabaputil_if_bus_pm_order.

  PROTECTED SECTION.
  PRIVATE SECTION.

    "! A field of a row of the caller, by name - empty when the row has none
    CLASS-METHODS value
      IMPORTING
        is_row        TYPE any
        iv_name       TYPE clike
      RETURNING
        VALUE(result) TYPE string.

    "! Row iv_index of a table of the caller - initial when there is none
    CLASS-METHODS row_get
      IMPORTING
        it_table TYPE STANDARD TABLE
        iv_index TYPE clike
      EXPORTING
        er_row   TYPE REF TO data.

    "! The number of an order of the sample as stored - initial when there is none
    CLASS-METHODS order_find
      IMPORTING
        is_pm         TYPE zabaputil_cl_bus_mock=>ty_s_pm
        iv_aufnr      TYPE clike
      RETURNING
        VALUE(result) TYPE zabaputil_if_bus_pm_order=>ty_s_order_header-orderid.

    "! A new order from a row of it_header
    CLASS-METHODS order_create
      IMPORTING
        is_header   TYPE any
      CHANGING
        cs_pm       TYPE zabaputil_cl_bus_mock=>ty_s_pm
        ct_numbers  TYPE zabaputil_if_bus_pm_order=>ty_t_order_number
        ct_bapiret  TYPE bapirettab.

    "! An operation from a row of it_operation, or a change of one by its row of it_operation_up
    CLASS-METHODS operation_maintain
      IMPORTING
        iv_aufnr     TYPE clike
        iv_activity  TYPE clike
        iv_create    TYPE abap_bool
        is_operation TYPE any
        is_update    TYPE any OPTIONAL
      CHANGING
        cs_pm        TYPE zabaputil_cl_bus_mock=>ty_s_pm
        ct_bapiret   TYPE bapirettab.

    "! A change of the header of an order by its row of it_header_up
    CLASS-METHODS header_change
      IMPORTING
        iv_aufnr   TYPE clike
        is_header  TYPE any
        is_update  TYPE any
      CHANGING
        cs_pm      TYPE zabaputil_cl_bus_mock=>ty_s_pm
        ct_bapiret TYPE bapirettab.

    "! Sets the system status of an order and its operations: REL or TECO
    CLASS-METHODS status_set
      IMPORTING
        iv_aufnr   TYPE clike
        iv_status  TYPE clike
      CHANGING
        cs_pm      TYPE zabaputil_cl_bus_mock=>ty_s_pm
        ct_bapiret TYPE bapirettab.

ENDCLASS.


CLASS zabaputil_cl_bus_pm_order_m IMPLEMENTATION.

  METHOD zabaputil_if_bus_pm_order~read.

    CLEAR: es_header, et_operations, et_components, ev_is_error, et_bapiret.

    DATA(ls_pm) = zabaputil_cl_bus_mock=>pm_get( ).
    DATA(lv_aufnr) = order_find( is_pm    = ls_pm
                                 iv_aufnr = iv_aufnr ).

    IF lv_aufnr IS INITIAL.
      zabaputil_cl_util_util_context=>bapi_msg_add_text( EXPORTING iv_text    = |Order { zabaputil_cl_bus_mock=>plain( iv_aufnr ) } does not exist|
                                                         CHANGING  ct_bapiret = et_bapiret ).
    ELSE.
      es_header = ls_pm-t_order[ orderid = lv_aufnr ].
      LOOP AT ls_pm-t_operation INTO DATA(ls_operation) WHERE aufnr = lv_aufnr.
        INSERT ls_operation-operation INTO TABLE et_operations.
      ENDLOOP.
      SORT et_operations BY activity.
    ENDIF.

    zabaputil_cl_util_util_context=>bapi_finish( CHANGING ct_bapiret  = et_bapiret
                                                          cv_is_error = ev_is_error ).

  ENDMETHOD.

  METHOD zabaputil_if_bus_pm_order~maintain.

    FIELD-SYMBOLS <ls_method> TYPE any.
    FIELD-SYMBOLS <ls_row>    TYPE any.
    FIELD-SYMBOLS <ls_update> TYPE any.
    DATA lr_row    TYPE REF TO data.
    DATA lr_update TYPE REF TO data.
    DATA lv_save   TYPE abap_bool.

    CLEAR: et_numbers, ev_is_error, et_bapiret.

    DATA(ls_pm) = zabaputil_cl_bus_mock=>pm_get( ).

    LOOP AT it_methods ASSIGNING <ls_method>.
      DATA(lv_object) = to_upper( value( is_row  = <ls_method>
                                         iv_name = `OBJECTTYPE` ) ).
      DATA(lv_method) = to_upper( value( is_row  = <ls_method>
                                         iv_name = `METHOD` ) ).
      DATA(lv_ref)    = value( is_row  = <ls_method>
                               iv_name = `REFNUMBER` ).
      DATA(lv_key)    = value( is_row  = <ls_method>
                               iv_name = `OBJECTKEY` ).
      " a new order is named by its temporary number until it is saved
      DATA(lv_aufnr) = COND string( WHEN strlen( lv_key ) >= 12 THEN lv_key(12) ELSE lv_key ).
      READ TABLE et_numbers INTO DATA(ls_number) WITH KEY aufnr_in = lv_aufnr.
      IF sy-subrc = 0.
        lv_aufnr = ls_number-aufnr_new.
      ENDIF.

      CASE |{ lv_object } { lv_method }|.
        WHEN ` SAVE` OR `SAVE` OR `HEADER SAVE`.
          lv_save = abap_true.
        WHEN `HEADER CREATE`.
          row_get( EXPORTING it_table = it_header
                             iv_index = lv_ref
                   IMPORTING er_row   = lr_row ).
          IF lr_row IS NOT BOUND.
            zabaputil_cl_util_util_context=>bapi_msg_add_text( EXPORTING iv_text    = |No header in row { lv_ref }|
                                                               CHANGING  ct_bapiret = et_bapiret ).
            CONTINUE.
          ENDIF.
          ASSIGN lr_row->* TO <ls_row>.
          order_create( EXPORTING is_header  = <ls_row>
                        CHANGING  cs_pm      = ls_pm
                                  ct_numbers = et_numbers
                                  ct_bapiret = et_bapiret ).
        WHEN `HEADER CHANGE`.
          row_get( EXPORTING it_table = it_header
                             iv_index = lv_ref
                   IMPORTING er_row   = lr_row ).
          row_get( EXPORTING it_table = it_header_up
                             iv_index = lv_ref
                   IMPORTING er_row   = lr_update ).
          IF lr_row IS NOT BOUND OR lr_update IS NOT BOUND.
            zabaputil_cl_util_util_context=>bapi_msg_add_text( EXPORTING iv_text    = |No header with update flags in row { lv_ref }|
                                                               CHANGING  ct_bapiret = et_bapiret ).
            CONTINUE.
          ENDIF.
          ASSIGN lr_row->* TO <ls_row>.
          ASSIGN lr_update->* TO <ls_update>.
          header_change( EXPORTING iv_aufnr   = lv_aufnr
                                   is_header  = <ls_row>
                                   is_update  = <ls_update>
                         CHANGING  cs_pm      = ls_pm
                                   ct_bapiret = et_bapiret ).
        WHEN `HEADER RELEASE`.
          status_set( EXPORTING iv_aufnr   = lv_aufnr
                                iv_status  = 'REL'
                      CHANGING  cs_pm      = ls_pm
                                ct_bapiret = et_bapiret ).
        WHEN `HEADER TECHNICALCOMPLETE`.
          status_set( EXPORTING iv_aufnr   = lv_aufnr
                                iv_status  = 'TECO'
                      CHANGING  cs_pm      = ls_pm
                                ct_bapiret = et_bapiret ).
        WHEN `OPERATION CREATE` OR `OPERATION CHANGE`.
          row_get( EXPORTING it_table = it_operation
                             iv_index = lv_ref
                   IMPORTING er_row   = lr_row ).
          IF lr_row IS NOT BOUND.
            zabaputil_cl_util_util_context=>bapi_msg_add_text( EXPORTING iv_text    = |No operation in row { lv_ref }|
                                                               CHANGING  ct_bapiret = et_bapiret ).
            CONTINUE.
          ENDIF.
          ASSIGN lr_row->* TO <ls_row>.
          IF lv_method = `CHANGE`.
            row_get( EXPORTING it_table = it_operation_up
                               iv_index = lv_ref
                     IMPORTING er_row   = lr_update ).
            IF lr_update IS NOT BOUND.
              zabaputil_cl_util_util_context=>bapi_msg_add_text( EXPORTING iv_text    = |No update flags for the operation in row { lv_ref }|
                                                                 CHANGING  ct_bapiret = et_bapiret ).
              CONTINUE.
            ENDIF.
            ASSIGN lr_update->* TO <ls_update>.
            operation_maintain( EXPORTING iv_aufnr     = lv_aufnr
                                          iv_activity  = COND string( WHEN strlen( lv_key ) >= 16 THEN lv_key+12(4) )
                                          iv_create    = abap_false
                                          is_operation = <ls_row>
                                          is_update    = <ls_update>
                                CHANGING  cs_pm        = ls_pm
                                          ct_bapiret   = et_bapiret ).
          ELSE.
            operation_maintain( EXPORTING iv_aufnr     = lv_aufnr
                                          iv_activity  = value( is_row  = <ls_row>
                                                                iv_name = `ACTIVITY` )
                                          iv_create    = abap_true
                                          is_operation = <ls_row>
                                CHANGING  cs_pm        = ls_pm
                                          ct_bapiret   = et_bapiret ).
          ENDIF.
        WHEN OTHERS.
          zabaputil_cl_util_util_context=>bapi_msg_add_text( EXPORTING iv_text    = |{ lv_object } { lv_method } is not mocked|
                                                             CHANGING  ct_bapiret = et_bapiret ).
      ENDCASE.
    ENDLOOP.

    IF lv_save = abap_false.
      zabaputil_cl_util_util_context=>bapi_msg_add_text( EXPORTING iv_text    = `Nothing was saved - the method SAVE is missing`
                                                         CHANGING  ct_bapiret = et_bapiret ).
    ENDIF.

    IF zabaputil_cl_util_util_context=>bapi_check_is_error( et_bapiret ) = abap_true.
      " the BAPI saves all or nothing
      CLEAR et_numbers.
    ELSE.
      zabaputil_cl_bus_mock=>pm_set( is_pm     = ls_pm
                                     iv_commit = iv_commit ).
    ENDIF.

    zabaputil_cl_util_util_context=>bapi_finish( CHANGING ct_bapiret  = et_bapiret
                                                          cv_is_error = ev_is_error ).

  ENDMETHOD.

  METHOD zabaputil_if_bus_pm_order~read_list.

    DATA ls_aufk TYPE zabaputil_if_bus_pm_order=>ty_s_aufk.

    CLEAR: et_aufk, ev_is_error, et_bapiret.

    LOOP AT zabaputil_cl_bus_mock=>pm_get( )-t_order INTO DATA(ls_order).
      " AUFK as the header says it: order category 30, the phases from the status
      ls_aufk = VALUE #( aufnr = ls_order-orderid
                         auart = ls_order-order_type
                         autyp = '30'
                         ernam = ls_order-entered_by
                         erdat = ls_order-enter_date
                         aenam = ls_order-changed_by
                         aedat = ls_order-change_date
                         ktext = ls_order-short_text
                         bukrs = ls_order-comp_code
                         werks = ls_order-plant
                         gsber = ls_order-bus_area
                         kokrs = ls_order-co_area
                         waers = ls_order-currency
                         phas0 = xsdbool( ls_order-sys_status CS 'CRTD' )
                         phas1 = xsdbool( ls_order-sys_status CS 'REL' )
                         phas2 = xsdbool( ls_order-sys_status CS 'TECO' )
                         objnr = ls_order-object_no
                         vaplz = ls_order-mn_wk_ctr
                         wawrk = ls_order-plant
                         kdauf = ls_order-sales_ord
                         kdpos = ls_order-s_ord_item ).
      IF zabaputil_cl_bus_mock=>range_match( iv_value = ls_aufk-aufnr it_range = it_aufnr ) = abap_false
          OR zabaputil_cl_bus_mock=>range_match( iv_value = ls_aufk-auart it_range = it_auart ) = abap_false
          OR zabaputil_cl_bus_mock=>range_match( iv_value = ls_aufk-autyp it_range = it_autyp ) = abap_false
          OR zabaputil_cl_bus_mock=>range_match( iv_value = ls_aufk-werks it_range = it_werks ) = abap_false
          OR zabaputil_cl_bus_mock=>range_match( iv_value = ls_aufk-erdat it_range = it_erdat ) = abap_false
          OR zabaputil_cl_bus_mock=>selopt_match( is_row = ls_aufk it_selopt = it_selopt ) = abap_false.
        CONTINUE.
      ENDIF.
      INSERT ls_aufk INTO TABLE et_aufk.
      IF iv_max_rows > 0 AND lines( et_aufk ) >= iv_max_rows.
        EXIT.
      ENDIF.
    ENDLOOP.

    zabaputil_cl_util_util_context=>bapi_finish( CHANGING ct_bapiret  = et_bapiret
                                                          cv_is_error = ev_is_error ).

  ENDMETHOD.

  METHOD value.

    result = zabaputil_cl_util_util_context=>rtti_get_comp_as_string( val  = is_row
                                                                      comp = to_upper( iv_name ) ).

  ENDMETHOD.

  METHOD row_get.

    DATA lv_index TYPE i.

    CLEAR er_row.
    DATA(lv_text) = condense( |{ iv_index }| ).
    IF lv_text IS INITIAL OR lv_text CN `0123456789`.
      RETURN.
    ENDIF.
    lv_index = lv_text.
    IF lv_index < 1 OR lv_index > lines( it_table ).
      RETURN.
    ENDIF.
    READ TABLE it_table INDEX lv_index REFERENCE INTO er_row.

  ENDMETHOD.

  METHOD order_find.

    DATA(lv_aufnr) = zabaputil_cl_bus_mock=>plain( iv_aufnr ).
    IF lv_aufnr IS INITIAL.
      RETURN.
    ENDIF.
    LOOP AT is_pm-t_order INTO DATA(ls_order).
      IF zabaputil_cl_bus_mock=>plain( ls_order-orderid ) = lv_aufnr.
        result = ls_order-orderid.
        RETURN.
      ENDIF.
    ENDLOOP.

  ENDMETHOD.

  METHOD order_create.

    DATA ls_order TYPE zabaputil_if_bus_pm_order=>ty_s_order_header.

    DATA(lv_temp) = value( is_row  = is_header
                           iv_name = `ORDERID` ).
    DATA(lv_notif) = value( is_row  = is_header
                            iv_name = `NOTIF_NO` ).

    cs_pm-last_aufnr = cs_pm-last_aufnr + 1.
    ls_order = CORRESPONDING #( is_header ).
    ls_order-orderid     = |{ cs_pm-last_aufnr WIDTH = 12 ALIGN = RIGHT PAD = '0' }|.
    ls_order-object_no   = |OR{ ls_order-orderid }|.
    ls_order-sys_status  = 'CRTD'.
    ls_order-enter_date  = zabaputil_cl_util_util_context=>time_get_utc_now( )-date.
    ls_order-entered_by  = sy-uname.
    ls_order-routing_no  = ls_order-orderid+2(10).
    ls_order-currency    = 'EUR'.
    IF ls_order-order_type IS INITIAL.
      ls_order-order_type = 'PM01'.
    ENDIF.
    IF ls_order-start_date IS INITIAL.
      ls_order-start_date = ls_order-enter_date.
    ENDIF.
    IF ls_order-finish_date IS INITIAL.
      ls_order-finish_date = ls_order-start_date.
    ENDIF.

    IF lv_notif IS NOT INITIAL.
      " the order takes object and texts of its notification, which is then in process
      DATA(lv_qmnum) = zabaputil_cl_bus_mock=>plain( lv_notif ).
      LOOP AT cs_pm-t_qmel ASSIGNING FIELD-SYMBOL(<ls_qmel>).
        IF zabaputil_cl_bus_mock=>plain( <ls_qmel>-qmnum ) <> lv_qmnum.
          CONTINUE.
        ENDIF.
        IF <ls_qmel>-aufnr IS NOT INITIAL.
          zabaputil_cl_util_util_context=>bapi_msg_add_text( EXPORTING iv_text    = |Notification { lv_qmnum } already has order { zabaputil_cl_bus_mock=>plain( <ls_qmel>-aufnr ) }|
                                                             CHANGING  ct_bapiret = ct_bapiret ).
          RETURN.
        ENDIF.
        IF <ls_qmel>-qmdab IS NOT INITIAL.
          zabaputil_cl_util_util_context=>bapi_msg_add_text( EXPORTING iv_text    = |Notification { lv_qmnum } is completed|
                                                             CHANGING  ct_bapiret = ct_bapiret ).
          RETURN.
        ENDIF.
        <ls_qmel>-aufnr = ls_order-orderid.
        ls_order-notif_no = <ls_qmel>-qmnum.
        IF ls_order-short_text IS INITIAL.
          ls_order-short_text = <ls_qmel>-qmtxt.
        ENDIF.
        IF ls_order-priority IS INITIAL.
          ls_order-priority = <ls_qmel>-priok.
          ls_order-priotype = <ls_qmel>-artpr.
        ENDIF.
        DATA(ls_qmih) = VALUE #( cs_pm-t_qmih[ qmnum = <ls_qmel>-qmnum ] OPTIONAL ).
        IF ls_order-equipment IS INITIAL.
          ls_order-equipment = ls_qmih-equnr.
        ENDIF.
        IF ls_order-funct_loc IS INITIAL.
          ls_order-funct_loc = ls_qmih-tplnr.
        ENDIF.
      ENDLOOP.
      IF ls_order-notif_no IS INITIAL.
        zabaputil_cl_util_util_context=>bapi_msg_add_text( EXPORTING iv_text    = |Notification { lv_qmnum } does not exist|
                                                           CHANGING  ct_bapiret = ct_bapiret ).
        RETURN.
      ENDIF.
    ENDIF.

    INSERT ls_order INTO TABLE cs_pm-t_order.
    INSERT VALUE #( aufnr_in  = lv_temp
                    aufnr_new = ls_order-orderid ) INTO TABLE ct_numbers.
    zabaputil_cl_util_util_context=>bapi_msg_add_text( EXPORTING iv_text    = |Order { cs_pm-last_aufnr } saved|
                                                                 iv_type    = 'S'
                                                       CHANGING  ct_bapiret = ct_bapiret ).

  ENDMETHOD.

  METHOD operation_maintain.

    DATA ls_operation TYPE zabaputil_cl_bus_mock=>ty_s_pm_operation.

    DATA(lv_aufnr) = order_find( is_pm    = cs_pm
                                 iv_aufnr = iv_aufnr ).
    DATA(lv_activity) = |{ condense( |{ iv_activity }| ) WIDTH = 4 ALIGN = RIGHT PAD = '0' }|.
    IF lv_aufnr IS INITIAL.
      zabaputil_cl_util_util_context=>bapi_msg_add_text( EXPORTING iv_text    = |Order { zabaputil_cl_bus_mock=>plain( iv_aufnr ) } does not exist|
                                                         CHANGING  ct_bapiret = ct_bapiret ).
      RETURN.
    ENDIF.
    DATA(ls_order) = cs_pm-t_order[ orderid = lv_aufnr ].
    IF ls_order-sys_status CS 'TECO'.
      zabaputil_cl_util_util_context=>bapi_msg_add_text( EXPORTING iv_text    = |Order { zabaputil_cl_bus_mock=>plain( lv_aufnr ) } is completed technically|
                                                         CHANGING  ct_bapiret = ct_bapiret ).
      RETURN.
    ENDIF.

    IF iv_create = abap_true.
      IF line_exists( cs_pm-t_operation[ aufnr = lv_aufnr operation-activity = lv_activity ] ).
        zabaputil_cl_util_util_context=>bapi_msg_add_text( EXPORTING iv_text    = |Operation { lv_activity } exists already|
                                                           CHANGING  ct_bapiret = ct_bapiret ).
        RETURN.
      ENDIF.
      ls_operation-aufnr = lv_aufnr.
      ls_operation-operation = CORRESPONDING #( is_operation ).
      ls_operation-operation-activity           = lv_activity.
      ls_operation-operation-routing_no         = ls_order-routing_no.
      ls_operation-operation-equipment          = ls_order-equipment.
      ls_operation-operation-funct_loc          = ls_order-funct_loc.
      ls_operation-operation-system_status_text = ls_order-sys_status.
      IF ls_operation-operation-plant IS INITIAL.
        ls_operation-operation-plant = ls_order-plant.
      ENDIF.
      IF ls_operation-operation-earl_sched_start_date IS INITIAL.
        ls_operation-operation-earl_sched_start_date = ls_order-start_date.
        ls_operation-operation-earl_sched_start_time = '070000'.
        ls_operation-operation-earl_sched_fin_date   = ls_order-start_date.
        ls_operation-operation-earl_sched_fin_time   = ls_operation-operation-earl_sched_start_time.
        ls_operation-operation-earl_sched_fin_time   = ls_operation-operation-earl_sched_fin_time
                                                       + nmax( val1 = 1
                                                               val2 = ls_operation-operation-duration_normal ) * 3600.
      ENDIF.
      INSERT ls_operation INTO TABLE cs_pm-t_operation.
      RETURN.
    ENDIF.

    READ TABLE cs_pm-t_operation ASSIGNING FIELD-SYMBOL(<ls_operation>)
         WITH KEY aufnr = lv_aufnr operation-activity = lv_activity.
    IF sy-subrc <> 0.
      zabaputil_cl_util_util_context=>bapi_msg_add_text( EXPORTING iv_text    = |Operation { lv_activity } of order { zabaputil_cl_bus_mock=>plain( lv_aufnr ) } does not exist|
                                                         CHANGING  ct_bapiret = ct_bapiret ).
      RETURN.
    ENDIF.
    IF value( is_row = is_update iv_name = `WORK_CNTR` ) IS NOT INITIAL.
      <ls_operation>-operation-work_cntr = to_upper( value( is_row  = is_operation
                                                            iv_name = `WORK_CNTR` ) ).
    ENDIF.
    IF value( is_row = is_update iv_name = `DESCRIPTION` ) IS NOT INITIAL.
      <ls_operation>-operation-description = value( is_row  = is_operation
                                                    iv_name = `DESCRIPTION` ).
    ENDIF.
    IF value( is_row = is_update iv_name = `CONSTRAINT_DATE_START` ) IS NOT INITIAL.
      <ls_operation>-operation-earl_sched_start_date = value( is_row  = is_operation
                                                              iv_name = `CONSTRAINT_DATE_START` ).
      <ls_operation>-operation-late_sched_start_date = <ls_operation>-operation-earl_sched_start_date.
    ENDIF.
    IF value( is_row = is_update iv_name = `CONSTRAINT_TIME_START` ) IS NOT INITIAL.
      <ls_operation>-operation-earl_sched_start_time = value( is_row  = is_operation
                                                              iv_name = `CONSTRAINT_TIME_START` ).
      <ls_operation>-operation-late_sched_start_time = <ls_operation>-operation-earl_sched_start_time.
    ENDIF.
    IF value( is_row = is_update iv_name = `CONSTRAINT_DATE_FINISH` ) IS NOT INITIAL.
      <ls_operation>-operation-earl_sched_fin_date = value( is_row  = is_operation
                                                            iv_name = `CONSTRAINT_DATE_FINISH` ).
      <ls_operation>-operation-late_sched_fin_date = <ls_operation>-operation-earl_sched_fin_date.
    ENDIF.
    IF value( is_row = is_update iv_name = `CONSTRAINT_TIME_FINISH` ) IS NOT INITIAL.
      <ls_operation>-operation-earl_sched_fin_time = value( is_row  = is_operation
                                                            iv_name = `CONSTRAINT_TIME_FINISH` ).
      <ls_operation>-operation-late_sched_fin_time = <ls_operation>-operation-earl_sched_fin_time.
    ENDIF.
    IF <ls_operation>-operation-earl_sched_fin_date < <ls_operation>-operation-earl_sched_start_date
        OR ( <ls_operation>-operation-earl_sched_fin_date = <ls_operation>-operation-earl_sched_start_date
             AND <ls_operation>-operation-earl_sched_fin_time < <ls_operation>-operation-earl_sched_start_time ).
      zabaputil_cl_util_util_context=>bapi_msg_add_text( EXPORTING iv_text    = |Operation { lv_activity } would finish before it starts|
                                                         CHANGING  ct_bapiret = ct_bapiret ).
    ENDIF.

  ENDMETHOD.

  METHOD header_change.

    DATA(lv_aufnr) = order_find( is_pm    = cs_pm
                                 iv_aufnr = iv_aufnr ).
    DATA(lv_order) = zabaputil_cl_bus_mock=>plain( iv_aufnr ).
    IF lv_aufnr IS INITIAL.
      zabaputil_cl_util_util_context=>bapi_msg_add_text( EXPORTING iv_text    = |Order { lv_order } does not exist|
                                                         CHANGING  ct_bapiret = ct_bapiret ).
      RETURN.
    ENDIF.

    READ TABLE cs_pm-t_order ASSIGNING FIELD-SYMBOL(<ls_order>) WITH KEY orderid = lv_aufnr.
    IF <ls_order>-sys_status CS 'TECO'.
      zabaputil_cl_util_util_context=>bapi_msg_add_text( EXPORTING iv_text    = |Order { lv_order } is completed technically|
                                                         CHANGING  ct_bapiret = ct_bapiret ).
      RETURN.
    ENDIF.

    IF value( is_row = is_update iv_name = `SHORT_TEXT` ) IS NOT INITIAL.
      <ls_order>-short_text = value( is_row  = is_header
                                     iv_name = `SHORT_TEXT` ).
    ENDIF.
    IF value( is_row = is_update iv_name = `EQUIPMENT` ) IS NOT INITIAL.
      DATA(lv_equnr) = zabaputil_cl_bus_mock=>plain( value( is_row  = is_header
                                                            iv_name = `EQUIPMENT` ) ).
      CLEAR <ls_order>-equipment.
      LOOP AT cs_pm-t_object INTO DATA(ls_object) WHERE kind = 'E'.
        IF zabaputil_cl_bus_mock=>plain( ls_object-key ) = lv_equnr.
          <ls_order>-equipment = ls_object-key.
          <ls_order>-funct_loc = ls_object-tplnr.
        ENDIF.
      ENDLOOP.
      IF lv_equnr IS NOT INITIAL AND <ls_order>-equipment IS INITIAL.
        zabaputil_cl_util_util_context=>bapi_msg_add_text( EXPORTING iv_text    = |Equipment { lv_equnr } does not exist|
                                                           CHANGING  ct_bapiret = ct_bapiret ).
        RETURN.
      ENDIF.
      LOOP AT cs_pm-t_operation ASSIGNING FIELD-SYMBOL(<ls_operation>) WHERE aufnr = lv_aufnr.
        <ls_operation>-operation-equipment = <ls_order>-equipment.
        <ls_operation>-operation-funct_loc = <ls_order>-funct_loc.
      ENDLOOP.
    ENDIF.
    IF value( is_row = is_update iv_name = `PRIORITY` ) IS NOT INITIAL.
      <ls_order>-priority = value( is_row  = is_header
                                   iv_name = `PRIORITY` ).
    ENDIF.
    IF value( is_row = is_update iv_name = `MN_WK_CTR` ) IS NOT INITIAL.
      <ls_order>-mn_wk_ctr = to_upper( value( is_row  = is_header
                                              iv_name = `MN_WK_CTR` ) ).
    ENDIF.
    IF value( is_row = is_update iv_name = `START_DATE` ) IS NOT INITIAL.
      <ls_order>-start_date = value( is_row  = is_header
                                     iv_name = `START_DATE` ).
    ENDIF.
    IF value( is_row = is_update iv_name = `FINISH_DATE` ) IS NOT INITIAL.
      <ls_order>-finish_date = value( is_row  = is_header
                                      iv_name = `FINISH_DATE` ).
    ENDIF.
    IF <ls_order>-finish_date < <ls_order>-start_date.
      zabaputil_cl_util_util_context=>bapi_msg_add_text( EXPORTING iv_text    = |Order { lv_order } would finish before it starts|
                                                         CHANGING  ct_bapiret = ct_bapiret ).
      RETURN.
    ENDIF.
    <ls_order>-change_date = zabaputil_cl_util_util_context=>time_get_utc_now( )-date.
    <ls_order>-changed_by  = sy-uname.

  ENDMETHOD.

  METHOD status_set.

    DATA(lv_aufnr) = order_find( is_pm    = cs_pm
                                 iv_aufnr = iv_aufnr ).
    DATA(lv_order) = zabaputil_cl_bus_mock=>plain( iv_aufnr ).
    IF lv_aufnr IS INITIAL.
      zabaputil_cl_util_util_context=>bapi_msg_add_text( EXPORTING iv_text    = |Order { lv_order } does not exist|
                                                         CHANGING  ct_bapiret = ct_bapiret ).
      RETURN.
    ENDIF.

    READ TABLE cs_pm-t_order ASSIGNING FIELD-SYMBOL(<ls_order>) WITH KEY orderid = lv_aufnr.
    IF <ls_order>-sys_status CS 'TECO'.
      zabaputil_cl_util_util_context=>bapi_msg_add_text( EXPORTING iv_text    = |Order { lv_order } is completed technically|
                                                         CHANGING  ct_bapiret = ct_bapiret ).
      RETURN.
    ENDIF.
    IF iv_status = 'REL' AND <ls_order>-sys_status CS 'REL'.
      zabaputil_cl_util_util_context=>bapi_msg_add_text( EXPORTING iv_text    = |Order { lv_order } is already released|
                                                         CHANGING  ct_bapiret = ct_bapiret ).
      RETURN.
    ENDIF.

    <ls_order>-sys_status  = iv_status.
    <ls_order>-change_date = zabaputil_cl_util_util_context=>time_get_utc_now( )-date.
    <ls_order>-changed_by  = sy-uname.
    LOOP AT cs_pm-t_operation ASSIGNING FIELD-SYMBOL(<ls_operation>) WHERE aufnr = lv_aufnr.
      <ls_operation>-operation-system_status_text = iv_status.
      <ls_operation>-operation-complete           = xsdbool( iv_status = 'TECO' ).
    ENDLOOP.

  ENDMETHOD.

ENDCLASS.
