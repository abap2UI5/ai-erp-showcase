"! <p class="shorttext synchronized" lang="en">Capacity planning - the app</p>
"!
"! Start with: <em>?app_start=zcerp_cl_pp_cap_app</em>
"! (with <em>&source=demo</em> for the sample orders, without a system, and
"! <em>&plant=...&work_center=...</em> to search at once)
"!
"! The load of the work centers of a plant on a planning board
"! (<em>z2ui5_cl_cci_scheduler</em>): one line per work center, the
"! operations of the open production orders as bars from their scheduled
"! start to their scheduled finish, in the shift from 06:00 to 14:00. The
"! app adds up the hours per work center and day against the capacity of
"! one shift (c_hours_per_day) and colours every operation on an overloaded
"! day red; released orders are blue, created ones grey. The planner drags
"! an operation to another day or another work center, or stretches it -
"! the load is worked out again at once, and the changes are listed below
"! the board against the dates of the system. "Post" posts them - every
"! moved operation gets its new dates and work center in the system - and
"! reads the plan again; "Discard" brings the plan of the system back.
"! The screen and the code are English.
"!
"! Capacity comes from no system table either (KAKO is not read): one shift
"! a day, every day of the week.
"!
"! The operations come from a <em>zcerp_if_pp_cap_source</em>:
"! zcerp_cl_pp_cap_source_live, which reads through business-api. With
"! <em>source=demo</em> business-api answers with its mock - the sample
"! orders of plant 1000 (zcerp_cl_99_app, the common entry, in every roundtrip).
CLASS zcerp_cl_pp_cap_app DEFINITION
  INHERITING FROM zcerp_cl_99_app
  PUBLIC
  FINAL
  CREATE PUBLIC.

  PUBLIC SECTION.

    "! The capacity of a work center: one shift a day
    CONSTANTS c_hours_per_day TYPE i VALUE 8.
    "! The shift the operations run in
    CONSTANTS c_shift_start TYPE t VALUE '060000'.
    CONSTANTS c_shift_end TYPE t VALUE '140000'.

    TYPES ty_hours TYPE p LENGTH 8 DECIMALS 2.
    " the load of a work center on a day
    TYPES:
      BEGIN OF ty_s_load,
        work_center TYPE string,
        day         TYPE d,
        hours       TYPE ty_hours,
      END OF ty_s_load.
    TYPES ty_t_load TYPE STANDARD TABLE OF ty_s_load WITH EMPTY KEY.
    " an operation the planner moved: where it was, where it is now
    TYPES:
      BEGIN OF ty_s_change,
        title TYPE string,
        text  TYPE string,
      END OF ty_s_change.
    TYPES ty_t_change TYPE STANDARD TABLE OF ty_s_change WITH EMPTY KEY.

    " ONLY bound data here - PUBLIC attributes are serialized every roundtrip
    " the filter
    DATA selection TYPE REF TO z2ui5_cl_utk_var_filter.

    " the board
    DATA t_event     TYPE z2ui5_cl_cci_scheduler=>ty_t_event.
    DATA t_resource  TYPE z2ui5_cl_cci_scheduler=>ty_t_resource.
    DATA view_name   TYPE string VALUE `resourceTimelineWeek`.
    DATA date        TYPE string.
    DATA has_board   TYPE abap_bool.
    " the operations moved, not posted
    DATA t_change    TYPE ty_t_change.
    DATA has_change  TYPE abap_bool.
    DATA change_head TYPE string.

    "! the overloaded days - a second strip, an error, below the one of the app
    DATA overload_strip TYPE REF TO z2ui5_cl_utk_msg_strip.

    "! The bars of the board: one per operation, from its start to its end,
    "! without a colour yet (states_apply( ))
    CLASS-METHODS events_map
      IMPORTING
        operations    TYPE zcerp_if_pp_cap_source=>ty_t_operation
      RETURNING
        VALUE(result) TYPE z2ui5_cl_cci_scheduler=>ty_t_event.

    "! The hours per work center and day: what of each bar lies in the shift
    "! of each of its days - a bar without times takes the whole shift
    CLASS-METHODS load_compute
      IMPORTING
        events        TYPE z2ui5_cl_cci_scheduler=>ty_t_event
      RETURNING
        VALUE(result) TYPE ty_t_load.

    "! The colour of every bar: red when it lies on a day its work center is
    "! loaded above c_hours_per_day, else blue for a released order and grey
    "! for a created one
    CLASS-METHODS states_apply
      IMPORTING
        operations TYPE zcerp_if_pp_cap_source=>ty_t_operation
        load       TYPE ty_t_load
      CHANGING
        events     TYPE z2ui5_cl_cci_scheduler=>ty_t_event.

    "! What is to be posted: the operations whose bar is no longer where the
    "! system has it, with the work center, start and end of the bar
    CLASS-METHODS moves_map
      IMPORTING
        operations    TYPE zcerp_if_pp_cap_source=>ty_t_operation
        events        TYPE z2ui5_cl_cci_scheduler=>ty_t_event
      RETURNING
        VALUE(result) TYPE zcerp_if_pp_cap_source=>ty_t_move.

    "! The operations whose bar is no longer where the system has it
    CLASS-METHODS changes_map
      IMPORTING
        operations    TYPE zcerp_if_pp_cap_source=>ty_t_operation
        events        TYPE z2ui5_cl_cci_scheduler=>ty_t_event
      RETURNING
        VALUE(result) TYPE ty_t_change.

    METHODS constructor.

  PROTECTED SECTION.
    METHODS app_main REDEFINITION.
    DATA client      TYPE REF TO z2ui5_if_client.
    " the source, kept over the roundtrips
    DATA source      TYPE REF TO zcerp_if_pp_cap_source.
    " the operations as the system has them
    DATA operations  TYPE zcerp_if_pp_cap_source=>ty_t_operation.

    METHODS view_display.
    METHODS on_event.
    METHODS plan_load.
    "! posts the moved operations and reads the plan again
    METHODS plan_post.
    "! the load, the colours, the overloaded days and the changes anew
    METHODS plan_evaluate.
    METHODS source_get
      RETURNING
        VALUE(result) TYPE REF TO zcerp_if_pp_cap_source.

  PRIVATE SECTION.
    "! A date as the board writes it, as dd.MM. HH:mm
    CLASS-METHODS when
      IMPORTING
        val           TYPE string
      RETURNING
        VALUE(result) TYPE string.
ENDCLASS.


CLASS zcerp_cl_pp_cap_app IMPLEMENTATION.

  METHOD constructor.

    super->constructor( ).
    overload_strip = z2ui5_cl_utk_msg_strip=>factory( ).

  ENDMETHOD.

  METHOD app_main.

    me->client = client.

    IF client->check_on_init( ).
      selection = z2ui5_cl_utk_var_filter=>factory_by_fields(
          fields = VALUE #( ( name = `PLANT`       label = `Plant` )
                            ( name = `WORK_CENTER` label = `Work center` ) )
          langu  = `E`
          app    = zabaputil_cl_util_util_context=>rtti_get_classname_by_ref( me ) ).
      selection->set_value( name  = `PLANT`
                            val   = client->get_start_param( `plant` )
                            upper = abap_true ).
      selection->set_value( name  = `WORK_CENTER`
                            val   = client->get_start_param( `work_center` )
                            upper = abap_true ).
      IF selection->is_empty( ) = abap_true.
        selection->set_value( name  = `PLANT`
                              val   = user_default( `WRK` )
                              upper = abap_true ).
      ENDIF.
      IF selection->is_empty( ) = abap_false.
        plan_load( ).
      ELSE.
        strip->set( `Please enter a plant and search.` ).
      ENDIF.
      view_display( ).
    ELSEIF client->check_on_navigated( ).
      " back from the dialog of a select-option
      selection->main( client ).
      view_display( ).
    ELSEIF client->check_on_event( ).
      " the events of the select-options first
      IF selection->main( client ) = abap_false.
        on_event( ).
      ENDIF.
    ENDIF.

  ENDMETHOD.

  METHOD view_display.

    DATA(view) = z2ui5_cl_ui5_view_builder=>factory( ).

    DATA(root) = view->ele( n = `View` ns = `mvc`
        )->a( n = `xmlns`      v = `sap.m`
        )->a( n = `xmlns:core` v = `sap.ui.core`
        )->a( n = `xmlns:mvc`  v = `sap.ui.core.mvc` ).

    z2ui5_cl_cci=>xmlns( root ).

    DATA(page) = root->a( n = `displayBlock` v = `true`
        )->a( n = `height`       v = `100%`

        )->ele( `Page`
            )->a( n = `class` v = `erpPage erpWork` ).
    zcerp_cl_99_showcase=>toolbar( page = page title = `AI ERP Showcase` icon = `sap-icon://factory`
        back = COND #( WHEN client->check_app_prev_stack( ) = abap_true THEN client->_event_nav_app_leave( ) ) ).

    DATA(box) = zcerp_cl_99_showcase=>workspace( page = page app = `ZCERP_CL_PP_CAP_APP`
        title = `Capacity planning` ).

    selection->set_output( client = client
                           view   = box ).

    box->ele( `HBox`
        )->a( n = `alignItems` v = `Center`
        )->a( n = `wrap`       v = `Wrap`
        )->tag( `Button`
            )->a( n = `text`  v = `Search`
            )->a( n = `icon`  v = `sap-icon://search`
            )->a( n = `type`  v = `Emphasized`
            )->a( n = `press` v = client->_event( `SEARCH` )
            )->a( n = `class` v = `sapUiTinyMarginEnd`
        )->tag( `Button`
            )->a( n = `text`    v = `Post`
            )->a( n = `icon`    v = `sap-icon://save`
            )->a( n = `enabled` v = client->_bind( has_change )
            )->a( n = `press`   v = client->_event( `POST` )
            )->a( n = `class`   v = `sapUiTinyMarginEnd`
        )->tag( `Button`
            )->a( n = `text`    v = `Discard`
            )->a( n = `icon`    v = `sap-icon://undo`
            )->a( n = `enabled` v = client->_bind( has_change )
            )->a( n = `press`   v = client->_event( `RESET` )
            )->a( n = `class`   v = `sapUiTinyMarginEnd`
        )->ele( `SegmentedButton`
            )->a( n = `selectedKey` v = client->_bind( view_name )
            )->a( n = `width`       v = `16rem`
            )->a( n = `class`       v = `sapUiTinyMarginEnd`
            )->ele( `items`
                )->tag( `SegmentedButtonItem`
                    )->a( n = `key`  v = z2ui5_cl_cci_scheduler=>cs_view-resource_timeline_day
                    )->a( n = `text` v = `Day`
                )->tag( `SegmentedButtonItem`
                    )->a( n = `key`  v = z2ui5_cl_cci_scheduler=>cs_view-resource_timeline_week
                    )->a( n = `text` v = `Week`
                )->tag( `SegmentedButtonItem`
                    )->a( n = `key`  v = z2ui5_cl_cci_scheduler=>cs_view-list_week
                    )->a( n = `text` v = `List`
            )->end(
        )->end(
        )->tag( `Text`
            )->a( n = `text` v = |Released blue, created grey, red on an overloaded day - capacity { c_hours_per_day } h per work center and day.| ).

    strip->set_output( client      = client
                       view        = box
                       style_class = `sapUiSmallMarginTop` ).

    overload_strip->set_output( client      = client
                                view        = box
                                style_class = `sapUiSmallMarginTop` ).

    DATA(board) = box->ele( `VBox`
        )->a( n = `visible` v = client->_bind( has_board )
        )->a( n = `class`   v = `sapUiSmallMarginTop` ).

    z2ui5_cl_cci_scheduler=>render(
        view         = board
        events       = client->_bind( t_event )
        resources    = client->_bind( t_resource )
        viewname     = client->_bind( view_name )
        date         = client->_bind( date )
        slotduration = `02:00`
        slotwidth    = `42`
        mintime      = `06:00`
        maxtime      = `14:00`
        locale       = `en`
        selectable   = `false`
        eventpress   = client->_event( val = `OPERATION`
                                       arg = `${$parameters>/key}` )
        eventchange  = client->_event( val = `MOVED`
                                       arg = `${$parameters>/key}` ) ).

    board->ele( `List`
        )->a( n = `headerText` v = client->_bind( change_head )
        )->a( n = `visible`    v = client->_bind( has_change )
        )->a( n = `items`      v = client->_bind( t_change )
        )->a( n = `class`      v = `sapUiSmallMarginTop`
        )->tag( `StandardListItem`
            )->a( n = `title`       v = `{TITLE}`
            )->a( n = `description` v = `{TEXT}`
            )->a( n = `icon`        v = `sap-icon://history` ).

    client->view_display( view->stringify( ) ).

  ENDMETHOD.

  METHOD on_event.

    CASE client->get_event( ).
      WHEN `SEARCH` OR `RESET`.
        plan_load( ).
        IF client->get_event( ) = `RESET`.
          strip->set( val  = `The planning of the system is restored.`
                      type = `Success` ).
        ENDIF.
      WHEN `POST`.
        plan_post( ).
      WHEN `MOVED`.
        " the table holds the new start, end and work center already
        DATA(ls_event) = VALUE #( t_event[ key = client->get_event_arg( ) ] OPTIONAL ).
        plan_evaluate( ).
        strip->set( |{ ls_event-title } is now on { ls_event-resource }, { when( ls_event-start ) } to { when( ls_event-end ) } - not posted yet.| ).
      WHEN `OPERATION`.
        ls_event = VALUE #( t_event[ key = client->get_event_arg( ) ] OPTIONAL ).
        strip->set( |{ ls_event-title } ({ ls_event-text }): { ls_event-resource }, { when( ls_event-start ) } to { when( ls_event-end ) }.| ).
    ENDCASE.

  ENDMETHOD.

  METHOD source_get.

    " one source: what it reads - a system or the sample data - is said by
    " zcerp_cl_99_app_source at the start of the roundtrip
    IF source IS NOT BOUND.
      source = NEW zcerp_cl_pp_cap_source_live( ).
    ENDIF.
    result = source.

  ENDMETHOD.

  METHOD plan_load.

    CLEAR: operations, t_event, t_resource, t_change, has_board, has_change.
    strip->clear( ).

    TRY.
        source_get( )->plan_read( EXPORTING filter       = VALUE #( plant       = selection->range( name  = `PLANT`
                                                                                                    upper = abap_true )
                                                                    work_center = selection->range( name  = `WORK_CENTER`
                                                                                                    upper = abap_true ) )
                                  IMPORTING work_centers = DATA(lt_work_center)
                                            operations   = operations
                                            messages     = DATA(lt_message) ).
        IF lt_message IS NOT INITIAL.
          CLEAR operations.
          strip->set_texts( val  = lt_message
                            type = `Error` ).
          plan_evaluate( ).
          RETURN.
        ENDIF.
      CATCH cx_root INTO DATA(lx_error).
        CLEAR operations.
        strip->set( val  = lx_error->get_text( )
                    type = `Error` ).
        plan_evaluate( ).
        RETURN.
    ENDTRY.

    LOOP AT lt_work_center INTO DATA(ls_work_center).
      INSERT VALUE #( key   = ls_work_center-work_center
                      title = ls_work_center-work_center
                      group = |Plant { ls_work_center-plant }| ) INTO TABLE t_resource.
    ENDLOOP.
    t_event = events_map( operations ).
    has_board = xsdbool( t_resource IS NOT INITIAL ).
    IF operations IS INITIAL AND t_resource IS NOT INITIAL.
      strip->set( `No open operations at these work centers.` ).
    ENDIF.

    plan_evaluate( ).

    " the week to show: the first overloaded day, else the first operation
    DATA(lt_load) = load_compute( t_event ).
    SORT lt_load BY day.
    LOOP AT lt_load INTO DATA(ls_load) WHERE hours > c_hours_per_day.
      date = z2ui5_cl_cci_gantt=>date( ls_load-day ).
      RETURN.
    ENDLOOP.
    READ TABLE operations INTO DATA(ls_first) INDEX 1.
    date = z2ui5_cl_cci_gantt=>date( COND #( WHEN sy-subrc = 0 THEN ls_first-start_date ELSE zabaputil_cl_util_util_context=>time_get_utc_now( )-date ) ).

  ENDMETHOD.

  METHOD plan_evaluate.

    DATA lt_text TYPE string_table.

    DATA(lt_load) = load_compute( t_event ).
    states_apply( EXPORTING operations = operations
                            load       = lt_load
                  CHANGING  events     = t_event ).

    SORT lt_load BY day work_center.
    LOOP AT lt_load INTO DATA(ls_load) WHERE hours > c_hours_per_day.
      INSERT |{ ls_load-work_center } on { ls_load-day+6(2) }.{ ls_load-day+4(2) }.{ ls_load-day(4) } | &&
             |({ zabaputil_cl_util_util_context=>conv_number_to_string_short( ls_load-hours ) } of { c_hours_per_day } h)| INTO TABLE lt_text.
    ENDLOOP.
    overload_strip->set( val  = COND string( WHEN lt_text IS NOT INITIAL
                                             THEN |Overload: { concat_lines_of( table = lt_text sep = `, ` ) }| )
                         type = z2ui5_cl_utk_msg_strip=>cs_type-error ).

    t_change    = changes_map( operations = operations
                               events     = t_event ).
    has_change  = xsdbool( t_change IS NOT INITIAL ).
    change_head = |Rescheduling, not posted yet ({ lines( t_change ) } operations)|.

  ENDMETHOD.

  METHOD plan_post.

    DATA(lt_move) = moves_map( operations = operations
                               events     = t_event ).
    IF lt_move IS INITIAL.
      strip->set( `Nothing rescheduled.` ).
      RETURN.
    ENDIF.

    TRY.
        source_get( )->operations_move( EXPORTING moves    = lt_move
                                        IMPORTING messages = DATA(lt_message)
                                                  is_error = DATA(lv_error) ).
      CATCH cx_root INTO DATA(lx_error).
        strip->set( val  = lx_error->get_text( )
                    type = `Error` ).
        RETURN.
    ENDTRY.

    " what the system has now - an operation that failed jumps back
    plan_load( ).
    IF lv_error = abap_true.
      strip->set_texts( val  = lt_message
                        type = `Error` ).
    ELSE.
      strip->set( val  = |{ lines( lt_move ) } operations rescheduled and posted.|
                  type = `Success` ).
    ENDIF.

  ENDMETHOD.

  METHOD when.

    DATA(lv_date) = z2ui5_cl_cci_gantt=>to_date( val ).
    DATA(lv_time) = z2ui5_cl_cci_gantt=>to_time( val ).
    result = |{ lv_date+6(2) }.{ lv_date+4(2) }.|.
    IF lv_time IS NOT INITIAL.
      result = |{ result } { lv_time(2) }:{ lv_time+2(2) }|.
    ENDIF.

  ENDMETHOD.

  METHOD events_map.

    LOOP AT operations INTO DATA(ls_operation).
      INSERT VALUE #( key      = |{ ls_operation-order }/{ ls_operation-operation }|
                      resource = ls_operation-work_center
                      start    = z2ui5_cl_cci_gantt=>datetime( date = ls_operation-start_date
                                                               time = COND #( WHEN ls_operation-start_time IS INITIAL
                                                                              THEN c_shift_start
                                                                              ELSE ls_operation-start_time ) )
                      end      = z2ui5_cl_cci_gantt=>datetime( date = ls_operation-end_date
                                                               time = COND #( WHEN ls_operation-end_time IS INITIAL
                                                                              THEN c_shift_end
                                                                              ELSE ls_operation-end_time ) )
                      title    = |{ ls_operation-order } / { ls_operation-operation } { ls_operation-description }|
                      text     = |{ ls_operation-material }, { zabaputil_cl_util_util_context=>conv_number_to_string_short( ls_operation-quantity ) } { ls_operation-unit }| )
             INTO TABLE result.
    ENDLOOP.

  ENDMETHOD.

  METHOD load_compute.

    DATA lv_from  TYPE t.
    DATA lv_to    TYPE t.
    DATA lv_hours TYPE ty_hours.

    LOOP AT events INTO DATA(ls_event) WHERE resource IS NOT INITIAL.
      DATA(lv_first) = z2ui5_cl_cci_gantt=>to_date( ls_event-start ).
      DATA(lv_last)  = z2ui5_cl_cci_gantt=>to_date( ls_event-end ).
      DATA(lv_start) = z2ui5_cl_cci_gantt=>to_time( ls_event-start ).
      DATA(lv_end)   = z2ui5_cl_cci_gantt=>to_time( ls_event-end ).
      IF lv_first IS INITIAL.
        CONTINUE.
      ENDIF.
      IF lv_last IS INITIAL OR lv_last < lv_first.
        lv_last = lv_first.
      ENDIF.

      DATA(lv_day) = lv_first.
      WHILE lv_day <= lv_last.
        lv_from = COND #( WHEN lv_day = lv_first AND lv_start IS NOT INITIAL THEN lv_start ELSE c_shift_start ).
        lv_to   = COND #( WHEN lv_day = lv_last AND lv_end IS NOT INITIAL THEN lv_end ELSE c_shift_end ).
        " only what lies in the shift
        IF lv_from < c_shift_start.
          lv_from = c_shift_start.
        ENDIF.
        IF lv_to > c_shift_end.
          lv_to = c_shift_end.
        ENDIF.
        IF lv_to > lv_from.
          " seconds to hours, in packed arithmetic
          lv_hours = lv_to - lv_from.
          lv_hours = lv_hours / 3600.
          READ TABLE result ASSIGNING FIELD-SYMBOL(<ls_load>)
               WITH KEY work_center = ls_event-resource day = lv_day.
          IF sy-subrc = 0.
            <ls_load>-hours = <ls_load>-hours + lv_hours.
          ELSE.
            INSERT VALUE #( work_center = ls_event-resource
                            day         = lv_day
                            hours       = lv_hours ) INTO TABLE result.
          ENDIF.
        ENDIF.
        lv_day = lv_day + 1.
      ENDWHILE.
    ENDLOOP.

  ENDMETHOD.

  METHOD states_apply.

    LOOP AT events ASSIGNING FIELD-SYMBOL(<ls_event>).
      DATA(lv_first) = z2ui5_cl_cci_gantt=>to_date( <ls_event>-start ).
      DATA(lv_last)  = z2ui5_cl_cci_gantt=>to_date( <ls_event>-end ).
      DATA(lv_over)  = abap_false.
      LOOP AT load INTO DATA(ls_load) WHERE work_center = <ls_event>-resource AND hours > c_hours_per_day.
        IF ls_load-day >= lv_first AND ls_load-day <= lv_last.
          lv_over = abap_true.
          EXIT.
        ENDIF.
      ENDLOOP.

      IF lv_over = abap_true.
        <ls_event>-state = z2ui5_cl_cci_scheduler=>cs_state-error.
        CONTINUE.
      ENDIF.
      DATA(lv_released) = abap_false.
      LOOP AT operations INTO DATA(ls_operation).
        IF |{ ls_operation-order }/{ ls_operation-operation }| = <ls_event>-key.
          lv_released = ls_operation-released.
          EXIT.
        ENDIF.
      ENDLOOP.
      <ls_event>-state = COND #( WHEN lv_released = abap_true THEN z2ui5_cl_cci_scheduler=>cs_state-information
                                 ELSE z2ui5_cl_cci_scheduler=>cs_state-neutral ).
    ENDLOOP.

  ENDMETHOD.

  METHOD moves_map.

    DATA(lt_original) = events_map( operations ).
    LOOP AT events INTO DATA(ls_event).
      DATA(ls_original) = VALUE #( lt_original[ key = ls_event-key ] OPTIONAL ).
      IF ls_original IS INITIAL
          OR ( ls_original-resource = ls_event-resource
               AND ls_original-start = ls_event-start AND ls_original-end = ls_event-end ).
        CONTINUE.
      ENDIF.
      LOOP AT operations INTO DATA(ls_operation).
        IF |{ ls_operation-order }/{ ls_operation-operation }| = ls_event-key.
          INSERT VALUE #( order       = ls_operation-order
                          operation   = ls_operation-operation
                          work_center = ls_event-resource
                          start_date  = z2ui5_cl_cci_gantt=>to_date( ls_event-start )
                          start_time  = z2ui5_cl_cci_gantt=>to_time( ls_event-start )
                          end_date    = z2ui5_cl_cci_gantt=>to_date( ls_event-end )
                          end_time    = z2ui5_cl_cci_gantt=>to_time( ls_event-end ) ) INTO TABLE result.
          EXIT.
        ENDIF.
      ENDLOOP.
    ENDLOOP.

  ENDMETHOD.

  METHOD changes_map.

    DATA(lt_original) = events_map( operations ).
    LOOP AT events INTO DATA(ls_event).
      DATA(ls_original) = VALUE #( lt_original[ key = ls_event-key ] OPTIONAL ).
      IF ls_original IS INITIAL
          OR ( ls_original-resource = ls_event-resource
               AND ls_original-start = ls_event-start AND ls_original-end = ls_event-end ).
        CONTINUE.
      ENDIF.
      INSERT VALUE #( title = ls_event-title
                      text  = |from { ls_original-resource }, { when( ls_original-start ) } to { when( ls_original-end ) } | &&
                              |to { ls_event-resource }, { when( ls_event-start ) } to { when( ls_event-end ) }| ) INTO TABLE result.
    ENDLOOP.

  ENDMETHOD.

ENDCLASS.
