"! <p class="shorttext synchronized" lang="en">Maintenance scheduling - the app</p>
"!
"! Start with: <em>?app_start=zcerp_cl_pm_disp_app</em>
"! (with <em>&source=demo</em> for the sample plant 1000, without a system,
"! and <em>&plant=...</em> for another plant)
"!
"! The plant is a select-option (ui-toolkit, z2ui5_cl_utk_var_filter):
"! several plants, ranges and exclusions; the start parameter and the user
"! parameter IWK fill it. It is required.
"!
"! Who does which maintenance work when: the operations of the open
"! maintenance orders of a plant on a scheduler (z2ui5_cl_cci_scheduler),
"! one line per work center, a week of days and hours. An operation dragged
"! to another time or another work center, or stretched, is planned anew in
"! the order; what the system refuses springs back. Released orders are
"! blue, orders not yet released grey, those of priority 1 red. A click on
"! an operation tells its order, object and technician. The screen and the
"! code are English.
"!
"! The operations come from a <em>zcerp_if_pm_disp_source</em>:
"! zcerp_cl_pm_disp_source_live, which reads and posts through
"! business-api. With <em>source=demo</em> business-api answers with its
"! mock (zcerp_cl_99_app, the common entry, in every roundtrip).
CLASS zcerp_cl_pm_disp_app DEFINITION
  INHERITING FROM zcerp_cl_99_app
  PUBLIC
  FINAL
  CREATE PUBLIC.

  PUBLIC SECTION.

    " ONLY bound data here - PUBLIC attributes are serialized every roundtrip
    " the filter: the plant
    DATA selection  TYPE REF TO z2ui5_cl_utk_var_filter.
    DATA t_event    TYPE z2ui5_cl_cci_scheduler=>ty_t_event.
    DATA t_resource TYPE z2ui5_cl_cci_scheduler=>ty_t_resource.
    DATA view_name  TYPE string.
    " the day the board shows, z2ui5_cl_cci_gantt=>date( )
    DATA date       TYPE string.

    "! The key of an operation on the board: order and activity
    CLASS-METHODS key_of
      IMPORTING
        operation     TYPE zcerp_if_pm_disp_source=>ty_s_operation
      RETURNING
        VALUE(result) TYPE string.

    "! One entry per operation, in the colour of its order
    CLASS-METHODS events_map
      IMPORTING
        operations    TYPE zcerp_if_pm_disp_source=>ty_t_operation
      RETURNING
        VALUE(result) TYPE z2ui5_cl_cci_scheduler=>ty_t_event.

    "! One line per work center of the operations, by name
    "! @parameter plant | the plant when exactly one is selected - its name
    "! groups the lines; empty: a neutral group
    CLASS-METHODS resources_map
      IMPORTING
        operations    TYPE zcerp_if_pm_disp_source=>ty_t_operation
        plant         TYPE string
      RETURNING
        VALUE(result) TYPE z2ui5_cl_cci_scheduler=>ty_t_resource.

    "! Prefer upcoming operations, then the busiest historical week.
    "! An empty schedule starts today.
    CLASS-METHODS busy_week
      IMPORTING
        operations    TYPE zcerp_if_pm_disp_source=>ty_t_operation
        today         TYPE d
      RETURNING
        VALUE(result) TYPE d.

    "! An operation with the work center, start and end of its entry
    CLASS-METHODS moved
      IMPORTING
        operation     TYPE zcerp_if_pm_disp_source=>ty_s_operation
        event         TYPE z2ui5_cl_cci_scheduler=>ty_s_event
      RETURNING
        VALUE(result) TYPE zcerp_if_pm_disp_source=>ty_s_operation.

  PROTECTED SECTION.
    METHODS app_main REDEFINITION.
    DATA client      TYPE REF TO z2ui5_if_client.
    DATA source      TYPE REF TO zcerp_if_pm_disp_source.
    DATA t_operation TYPE zcerp_if_pm_disp_source=>ty_t_operation.

    METHODS view_display.
    METHODS on_event.
    METHODS board_load.
    METHODS source_get
      RETURNING
        VALUE(result) TYPE REF TO zcerp_if_pm_disp_source.

  PRIVATE SECTION.
ENDCLASS.


CLASS zcerp_cl_pm_disp_app IMPLEMENTATION.

  METHOD app_main.

    me->client = client.

    IF client->check_on_init( ).
      DATA(lv_plant) = to_upper( client->get_start_param( `plant` ) ).
      IF lv_plant IS INITIAL.
        lv_plant = user_default( `IWK` ).
      ENDIF.
      selection = z2ui5_cl_utk_var_filter=>factory_by_fields(
          fields = VALUE #( ( name = `PLANT` label = `Plant` ) )
          langu  = `E`
          app    = zabaputil_cl_util_util_context=>rtti_get_classname_by_ref( me ) ).
      selection->set_value( name  = `PLANT`
                            val   = lv_plant
                            upper = abap_true ).
      view_name = z2ui5_cl_cci_scheduler=>cs_view-resource_timeline_week.
      DATA(lv_today) = zabaputil_cl_util_util_context=>time_get_user_now( )-date.
      date = z2ui5_cl_cci_gantt=>date( lv_today ).
      IF lv_plant IS NOT INITIAL.
        board_load( ).
        date = z2ui5_cl_cci_gantt=>date( busy_week( operations = t_operation
                                                    today      = lv_today ) ).
      ELSE.
        strip->set( `Please enter a plant and read the orders.` ).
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

    DATA(root) = view->ele( n  = `View`
                            ns = `mvc`
        )->a( n = `xmlns`
              v = `sap.m`
        )->a( n = `xmlns:core` v = `sap.ui.core`
        )->a( n = `xmlns:mvc`
          v = `sap.ui.core.mvc` ).

    z2ui5_cl_cci=>xmlns( root ).

    DATA(page) = root->a( n = `displayBlock`
                          v = `true`
        )->a( n = `height`
              v = `100%`

        )->ele( `Page`
            )->a( n = `class` v = `erpPage erpWork` ).
    zcerp_cl_99_showcase=>toolbar( page = page title = `AI ERP Showcase` icon = `sap-icon://factory`
        back = COND #( WHEN client->check_app_prev_stack( ) = abap_true THEN client->_event_nav_app_leave( ) ) ).

    DATA(box) = zcerp_cl_99_showcase=>workspace( page = page app = `ZCERP_CL_PM_DISP_APP`
        title = `Maintenance dispatching` ).

    selection->set_output( client = client
                           view   = box ).

    box->ele( `HBox`
        )->a( n = `alignItems`
              v = `End`
        )->a( n = `wrap`
              v = `Wrap`
        )->tag( `Button`
            )->a( n = `text`
                  v = `Read`
            )->a( n = `icon`
                  v = `sap-icon://refresh`
            )->a( n = `type`
                  v = `Emphasized`
            )->a( n = `press`
                  v = client->_event( `LOAD` )
            )->a( n = `class`
                  v = `sapUiSmallMarginEnd`
        )->ele( `SegmentedButton`
            )->a( n = `selectedKey`
                  v = client->_bind( view_name )
            )->a( n = `width`
                  v = `18rem`
            )->ele( `items`
                )->tag( `SegmentedButtonItem`
                    )->a( n = `key`
                          v = z2ui5_cl_cci_scheduler=>cs_view-resource_timeline_day
                    )->a( n = `text`
                          v = `Day`
                )->tag( `SegmentedButtonItem`
                    )->a( n = `key`
                          v = z2ui5_cl_cci_scheduler=>cs_view-resource_timeline_week
                    )->a( n = `text`
                          v = `Week`
                )->tag( `SegmentedButtonItem`
                    )->a( n = `key`
                          v = z2ui5_cl_cci_scheduler=>cs_view-list_week
                    )->a( n = `text`
                          v = `List` ).

    box->tag( `Text`
        )->a( n = `text`
              v = `Dragging or stretching an operation reschedules it in the order. Blue = released, grey = not yet released, red = priority 1.`
        )->a( n = `class`
              v = `sapUiSmallMarginTop` ).

    strip->set_output( client      = client
                       view        = box
                       style_class = `sapUiSmallMarginTop sapUiSmallMarginBottom` ).

    z2ui5_cl_cci_scheduler=>render(
        view         = box
        events       = client->_bind( t_event )
        resources    = client->_bind( t_resource )
        viewname     = client->_bind( view_name )
        date         = client->_bind( date )
        slotduration = `02:00`
        slotwidth    = `28`
        mintime      = `07:00`
        maxtime      = `17:00`
        firstday     = `1`
        locale       = `en`
        selectable   = `false`
        eventpress   = client->_event( val = `OPERATION`
                                       arg = `${$parameters>/key}` )
        eventchange  = client->_event( val = `MOVED`
                                       arg = `${$parameters>/key}` ) ).

    client->view_display( view->stringify( ) ).

  ENDMETHOD.

  METHOD on_event.

    CASE client->get_event( ).

      WHEN `LOAD`.
        strip->clear( ).
        board_load( ).

      WHEN `OPERATION`.
        DATA(lv_key) = client->get_event_arg( ).
        LOOP AT t_operation INTO DATA(ls_operation).
          IF key_of( ls_operation ) = lv_key.
            strip->set( val  = |Order { ls_operation-order } { ls_operation-order_text }, operation { ls_operation-activity } { ls_operation-text }: | &&
                               |{ COND #( WHEN ls_operation-equipment IS NOT INITIAL THEN |Equipment { ls_operation-equipment }| ELSE ls_operation-funct_loc ) }, | &&
                               |work center { ls_operation-work_center }| &&
                               |{ COND #( WHEN ls_operation-person IS NOT INITIAL THEN |, technician { ls_operation-person }| ) }| &&
                               |{ COND #( WHEN ls_operation-released = abap_false THEN `, not yet released` ) }.|
                        type = `Information` ).
          ENDIF.
        ENDLOOP.

      WHEN `MOVED`.
        " the table holds the new start, end and work center already
        lv_key = client->get_event_arg( ).
        DATA(ls_event) = VALUE #( t_event[ key = lv_key ] OPTIONAL ).
        LOOP AT t_operation INTO ls_operation.
          IF key_of( ls_operation ) = lv_key.
            DATA(ls_new) = moved( operation = ls_operation
                                  event     = ls_event ).
          ENDIF.
        ENDLOOP.
        IF ls_new IS INITIAL.
          RETURN.
        ENDIF.
        TRY.
            source_get( )->reschedule( EXPORTING operation = ls_new
                                       IMPORTING messages  = DATA(lt_message)
                                                 is_error  = DATA(lv_error) ).
          CATCH cx_root INTO DATA(lx_error).
            lv_error = abap_true.
            lt_message = VALUE #( ( lx_error->get_text( ) ) ).
        ENDTRY.
        " what was refused springs back
        board_load( ).
        strip->set_texts( val  = lt_message
                          type = COND string( WHEN lv_error = abap_true THEN `Error` ELSE `Success` ) ).

    ENDCASE.

  ENDMETHOD.

  METHOD board_load.

    CLEAR: t_operation, t_event, t_resource.
    DATA(lt_plant) = selection->range( name  = `PLANT`
                                       upper = abap_true ).
    TRY.
        source_get( )->operations_read( EXPORTING filter     = VALUE #( plant = lt_plant )
                                        IMPORTING operations = t_operation
                                                  messages   = DATA(lt_message) ).
        IF lt_message IS NOT INITIAL.
          strip->set_texts( val  = lt_message
                            type = `Error` ).
        ENDIF.
      CATCH cx_root INTO DATA(lx_error).
        strip->set( val  = lx_error->get_text( )
                    type = `Error` ).
    ENDTRY.
    t_event    = events_map( t_operation ).
    " the plant names the group only when exactly one is selected
    DATA(lv_plant) = COND string( WHEN lines( lt_plant ) = 1
                                       AND lt_plant[ 1 ]-sign = `I`
                                       AND lt_plant[ 1 ]-option = `EQ`
                                  THEN lt_plant[ 1 ]-low ).
    t_resource = resources_map( operations = t_operation
                                plant      = lv_plant ).

  ENDMETHOD.

  METHOD source_get.

    IF source IS NOT BOUND.
      source = NEW zcerp_cl_pm_disp_source_live( ).
    ENDIF.
    result = source.

  ENDMETHOD.

  METHOD key_of.

    result = |{ operation-order }/{ operation-activity }|.

  ENDMETHOD.

  METHOD events_map.

    LOOP AT operations INTO DATA(ls_operation).
      INSERT VALUE #( key      = key_of( ls_operation )
                      resource = ls_operation-work_center
                      start    = z2ui5_cl_cci_gantt=>datetime( date = ls_operation-start_date
                                                               time = ls_operation-start_time )
                      end      = z2ui5_cl_cci_gantt=>datetime( date = ls_operation-end_date
                                                               time = ls_operation-end_time )
                      title    = |{ ls_operation-order } { ls_operation-order_text }|
                      text     = |{ ls_operation-activity } { ls_operation-text }| &&
                                 |{ COND #( WHEN ls_operation-person IS NOT INITIAL THEN | - { ls_operation-person }| ) }|
                      state    = COND #( WHEN ls_operation-priority = `1` THEN z2ui5_cl_cci_scheduler=>cs_state-error
                                         WHEN ls_operation-released = abap_true THEN z2ui5_cl_cci_scheduler=>cs_state-information
                                         ELSE z2ui5_cl_cci_scheduler=>cs_state-neutral ) ) INTO TABLE result.
    ENDLOOP.

  ENDMETHOD.

  METHOD resources_map.

    LOOP AT operations INTO DATA(ls_operation).
      IF NOT line_exists( result[ key = ls_operation-work_center ] ).
        INSERT VALUE #( key   = ls_operation-work_center
                        title = |Work center { ls_operation-work_center }|
                        group = COND #( WHEN plant IS NOT INITIAL
                                        THEN |Plant { plant }|
                                        ELSE `Work centers` ) ) INTO TABLE result.
      ENDIF.
    ENDLOOP.
    SORT result BY key.

  ENDMETHOD.

  METHOD busy_week.

    TYPES:
      BEGIN OF ty_s_week,
        monday TYPE d,
        count  TYPE i,
      END OF ty_s_week.
    DATA lt_week TYPE STANDARD TABLE OF ty_s_week WITH EMPTY KEY.
    " 01.01.1900 was a Monday
    CONSTANTS lc_monday TYPE d VALUE '19000101'.

    result = today.
    " A fixed demo schedule can be entirely in the past.
    DATA(has_future) = abap_false.
    LOOP AT operations INTO DATA(ls_operation) WHERE start_date >= today.
      has_future = abap_true.
      EXIT.
    ENDLOOP.
    LOOP AT operations INTO ls_operation WHERE start_date IS NOT INITIAL.
      IF has_future = abap_true AND ls_operation-start_date < today.
        CONTINUE.
      ENDIF.
      DATA(lv_monday) = CONV d( ls_operation-start_date - ( ( ls_operation-start_date - lc_monday ) MOD 7 ) ).
      READ TABLE lt_week ASSIGNING FIELD-SYMBOL(<ls_week>) WITH KEY monday = lv_monday.
      IF sy-subrc <> 0.
        INSERT VALUE #( monday = lv_monday ) INTO TABLE lt_week ASSIGNING <ls_week>.
      ENDIF.
      <ls_week>-count = <ls_week>-count + 1.
    ENDLOOP.
    SORT lt_week BY count DESCENDING monday.
    IF lt_week IS NOT INITIAL.
      result = lt_week[ 1 ]-monday.
    ENDIF.

  ENDMETHOD.

  METHOD moved.

    result = operation.
    IF event-resource IS NOT INITIAL.
      result-work_center = event-resource.
    ENDIF.
    DATA(lv_start) = z2ui5_cl_cci_gantt=>to_date( event-start ).
    DATA(lv_end) = z2ui5_cl_cci_gantt=>to_date( event-end ).
    IF lv_start IS NOT INITIAL.
      result-start_date = lv_start.
      result-start_time = z2ui5_cl_cci_gantt=>to_time( event-start ).
    ENDIF.
    IF lv_end IS NOT INITIAL.
      result-end_date = lv_end.
      result-end_time = z2ui5_cl_cci_gantt=>to_time( event-end ).
    ENDIF.

  ENDMETHOD.

ENDCLASS.
