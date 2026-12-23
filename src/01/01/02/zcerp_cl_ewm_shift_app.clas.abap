"! <p class="shorttext synchronized" lang="en">Shift plan of a warehouse - the app</p>
"!
"! Start with: <em>?app_start=zcerp_cl_ewm_shift_app</em>
"! (with <em>&source=demo</em> for the sample warehouse, without a system,
"! and <em>&warehouse=...</em> to plan a warehouse at once)
"!
"! Who works on which resource in which shift, a week at a time, in a
"! calendar (z2ui5_cl_cci_scheduler): a line per resource of the
"! warehouse, grouped by resource group, an entry per shift - early 06-14,
"! late 14-22, night 22-06. An entry is dragged to another day, shift or
"! resource; a range selected on a free line plans a shift there; a click
"! on an entry names the user or takes it out. Entries without a user and
"! users with less than eleven hours between two shifts are marked; below
"! the calendar the resources staffed per day and shift. The plan is kept
"! by saving. The screen is German, the code is English.
"!
"! The plan comes from a <em>zcerp_if_ewm_shift_source</em>:
"! zcerp_cl_ewm_shift_source_live - the resources and every user of the
"! system (to pick from, with the name) through business-api,
"! the plan in the table zcerp_ewm_shift. With <em>source=demo</em> the
"! resources of the sample warehouse W100 from the mock of business-api and
"! a plan made up around the current week, which the mock of the table
"! starts with (zcerp_cl_99_app_source, set in every roundtrip).
CLASS zcerp_cl_ewm_shift_app DEFINITION
  INHERITING FROM zcerp_cl_99_app
  PUBLIC
  FINAL
  CREATE PUBLIC.

  PUBLIC SECTION.

    "! Hours a user rests at least between two shifts
    CONSTANTS c_rest_hours TYPE i VALUE 11.

    TYPES:
      "! A row of the plan with the key of its entry in the calendar
      BEGIN OF ty_s_plan,
        key      TYPE string,
        day      TYPE d,
        shift    TYPE string,
        resource TYPE string,
        user     TYPE string,
      END OF ty_s_plan.
    TYPES ty_t_plan TYPE STANDARD TABLE OF ty_s_plan WITH EMPTY KEY.

    TYPES:
      "! An entry that breaks a rule, and why
      BEGIN OF ty_s_conflict,
        key  TYPE string,
        text TYPE string,
      END OF ty_s_conflict.
    TYPES ty_t_conflict TYPE STANDARD TABLE OF ty_s_conflict WITH EMPTY KEY.

    " ONLY bound data here - PUBLIC attributes are serialized every roundtrip
    TYPES:
      "! The resources staffed in a day, per shift
      BEGIN OF ty_s_cover,
        day   TYPE string,
        early TYPE i,
        late  TYPE i,
        night TYPE i,
        open  TYPE i,
      END OF ty_s_cover.
    TYPES ty_t_cover TYPE STANDARD TABLE OF ty_s_cover WITH EMPTY KEY.

    TYPES:
      BEGIN OF ty_s_option,
        key  TYPE string,
        text TYPE string,
      END OF ty_s_option.
    TYPES ty_t_option TYPE STANDARD TABLE OF ty_s_option WITH EMPTY KEY.

    DATA warehouse  TYPE string.
    DATA t_event    TYPE z2ui5_cl_cci_scheduler=>ty_t_event.
    DATA t_resource TYPE z2ui5_cl_cci_scheduler=>ty_t_resource.
    DATA date       TYPE string.
    DATA week_title TYPE string.
    DATA t_cover    TYPE ty_t_cover.
    " the conflicts listed: one row per pair of shifts
    DATA t_violation TYPE ty_t_conflict.
    DATA has_changes TYPE abap_bool.

    " the entry clicked
    DATA has_edit   TYPE abap_bool.
    DATA edit_title TYPE string.
    DATA edit_user  TYPE string.
    DATA edit_shift TYPE string.
    DATA t_user     TYPE ty_t_option.
    DATA t_shift    TYPE ty_t_option.

    "! The Monday of the week of a day
    CLASS-METHODS monday_of
      IMPORTING
        day           TYPE d
      RETURNING
        VALUE(result) TYPE d.

    "! The day and shift a moment falls into: before 02:00 the night of the
    "! day before, before 10:00 the early, before 18:00 the late shift, after
    "! that the night shift of the day
    CLASS-METHODS shift_of
      IMPORTING
        date  TYPE d
        time  TYPE t
      EXPORTING
        day   TYPE d
        shift TYPE string.

    "! Start and end of a shift, as the calendar reads them
    CLASS-METHODS times_of
      IMPORTING
        day   TYPE d
        shift TYPE string
      EXPORTING
        start TYPE string
        end   TYPE string.

    "! The entries of users with less than c_rest_hours between two shifts
    "! (or two shifts at once) - both entries are named
    CLASS-METHODS conflicts_of
      IMPORTING
        plan          TYPE ty_t_plan
      RETURNING
        VALUE(result) TYPE ty_t_conflict.

    "! The entries of the calendar: the user as title, the shift below; an
    "! entry without a user is a warning, a conflict an error
    CLASS-METHODS events_of
      IMPORTING
        plan          TYPE ty_t_plan
        conflicts     TYPE ty_t_conflict
      RETURNING
        VALUE(result) TYPE z2ui5_cl_cci_scheduler=>ty_t_event.

    "! The resources staffed per day of the week from monday on
    CLASS-METHODS cover_of
      IMPORTING
        plan          TYPE ty_t_plan
        monday        TYPE d
      RETURNING
        VALUE(result) TYPE ty_t_cover.

    "! A day as 07.12.2026
    CLASS-METHODS day_text
      IMPORTING
        day           TYPE d
      RETURNING
        VALUE(result) TYPE string.

    "! A shift in words
    CLASS-METHODS shift_text
      IMPORTING
        shift         TYPE string
      RETURNING
        VALUE(result) TYPE string.

  PROTECTED SECTION.
    METHODS app_main REDEFINITION.
    " the key of the entry clicked
    DATA edit_key TYPE string.
    DATA client      TYPE REF TO z2ui5_if_client.
    " the source, kept over the roundtrips
    DATA source      TYPE REF TO zcerp_if_ewm_shift_source.
    " the Monday of the week shown
    DATA mv_monday   TYPE d.
    " the plan of the week as it is now, and the number of the next entry
    DATA mt_plan     TYPE ty_t_plan.
    DATA mv_next     TYPE i.
    DATA mt_rsrc     TYPE zcerp_if_ewm_shift_source=>ty_t_resource.

    METHODS view_display.
    METHODS on_event.
    METHODS week_load.
    METHODS plan_show.
    METHODS entry_moved.
    METHODS entry_planned.
    METHODS edit_open
      IMPORTING
        key TYPE string.
    METHODS edit_take.
    METHODS entry_delete.
    METHODS plan_save.
    "! Another row than key on the same day, shift and resource
    METHODS is_taken
      IMPORTING
        key           TYPE string
        day           TYPE d
        shift         TYPE string
        resource      TYPE string
      RETURNING
        VALUE(result) TYPE abap_bool.
    METHODS source_get
      RETURNING
        VALUE(result) TYPE REF TO zcerp_if_ewm_shift_source.

  PRIVATE SECTION.
ENDCLASS.


CLASS zcerp_cl_ewm_shift_app IMPLEMENTATION.

  METHOD app_main.

    me->client = client.

    IF client->check_on_init( ).
      warehouse = to_upper( condense( client->get_start_param( `warehouse` ) ) ).
      IF warehouse IS INITIAL.
        warehouse = user_default( `/SCWM/LGN` ).
      ENDIF.
      t_shift = VALUE #( ( key = zcerp_if_ewm_shift_source=>cs_shift-early text = shift_text( zcerp_if_ewm_shift_source=>cs_shift-early ) )
                         ( key = zcerp_if_ewm_shift_source=>cs_shift-late  text = shift_text( zcerp_if_ewm_shift_source=>cs_shift-late ) )
                         ( key = zcerp_if_ewm_shift_source=>cs_shift-night text = shift_text( zcerp_if_ewm_shift_source=>cs_shift-night ) ) ).
      mv_monday = monday_of( zabaputil_cl_util_util_context=>time_get_date_by_stampl(
                                 zabaputil_cl_util_util_context=>time_get_timestampl( ) ) ).
      IF warehouse IS NOT INITIAL.
        week_load( ).
      ELSE.
        strip->set( `Please enter a warehouse number.` ).
      ENDIF.
      view_display( ).
    ELSEIF client->check_on_event( z2ui5_cl_utk_pop_confirm=>cs_event-confirmed ).
      " yes to the question of EDIT_DELETE
      entry_delete( ).
      view_display( ).
    ELSEIF client->check_on_navigated( ).
      view_display( ).
    ELSEIF client->check_on_event( ).
      on_event( ).
    ENDIF.

  ENDMETHOD.

  METHOD view_display.

    DATA(view) = z2ui5_cl_ui5_view_builder=>factory( ).

    DATA(root) = view->ele( n = `View` ns = `mvc`
        )->a( n = `xmlns`      v = `sap.m`
        )->a( n = `xmlns:mvc`  v = `sap.ui.core.mvc`
        )->a( n = `xmlns:core` v = `sap.ui.core` ).

    z2ui5_cl_cci=>xmlns( root ).

    DATA(page) = root->a( n = `displayBlock` v = `true`
        )->a( n = `height`       v = `100%`

        )->ele( `Page`
            )->a( n = `class` v = `erpPage erpWork` ).
    zcerp_cl_99_showcase=>toolbar( page = page title = `AI ERP Showcase` icon = `sap-icon://factory`
        back = COND #( WHEN client->check_app_prev_stack( ) = abap_true THEN client->_event_nav_app_leave( ) ) ).

    DATA(box) = zcerp_cl_99_showcase=>workspace( page = page app = `ZCERP_CL_EWM_SHIFT_APP`
        title = `Warehouse shift plan` ).

    box->ele( `HBox`
        )->a( n = `alignItems` v = `End`
        )->a( n = `wrap`       v = `Wrap`

        )->ele( `VBox`
            )->a( n = `class` v = `sapUiSmallMarginEnd`
            )->tag( `Label`
                )->a( n = `text`     v = `Warehouse number`
                )->a( n = `labelFor` v = `warehouse`
            )->tag( `Input`
                )->a( n = `id`     v = `warehouse`
                )->a( n = `value`  v = client->_bind( warehouse )
                )->a( n = `width`  v = `6rem`
                )->a( n = `submit` v = client->_event( `SEARCH` )
        )->end(

        )->tag( `Button`
            )->a( n = `text`  v = `Read`
            )->a( n = `icon`  v = `sap-icon://search`
            )->a( n = `press` v = client->_event( `SEARCH` )
            )->a( n = `class` v = `sapUiSmallMarginEnd`
        )->tag( `Button`
            )->a( n = `text`    v = `Save`
            )->a( n = `icon`    v = `sap-icon://save`
            )->a( n = `type`    v = `Emphasized`
            )->a( n = `enabled` v = client->_bind( has_changes )
            )->a( n = `press`   v = client->_event( `SAVE` )
            )->a( n = `class`   v = `sapUiSmallMarginEnd`
        )->tag( `Button`
            )->a( n = `text`    v = `Discard`
            )->a( n = `icon`    v = `sap-icon://undo`
            )->a( n = `enabled` v = client->_bind( has_changes )
            )->a( n = `press`   v = client->_event( `RESET` )
            )->a( n = `class`   v = `sapUiSmallMarginEnd`
        )->tag( `Title`
            )->a( n = `text`  v = client->_bind( week_title )
            )->a( n = `level` v = `H3` ).

    strip->set_output( client      = client
                       view        = box
                       style_class = `sapUiSmallMarginTop sapUiSmallMarginBottom` ).

    z2ui5_cl_cci_scheduler=>render(
        view         = box
        events       = client->_bind( t_event )
        resources    = client->_bind( t_resource )
        viewname     = z2ui5_cl_cci_scheduler=>cs_view-resource_timeline_week
        date         = client->_bind( date )
        slotduration = `06:00`
        slotwidth    = `36`
        nowindicator = `false`
        locale       = `en`
        height       = `520px`
        eventpress   = client->_event( val = `PRESS`
                                       arg = `${$parameters>/key}` )
        eventchange  = client->_event( val = `MOVED`
                                       arg = `${$parameters>/key}` )
        select       = client->_event( val   = `SELECTED`
                                       t_arg = VALUE #( ( `${$parameters>/start}` )
                                                        ( `${$parameters>/resource}` ) ) )
        dateschange  = client->_event( val = `DATES`
                                       arg = `${$parameters>/start}` ) ).

    " the entry clicked
    box->ele( `Panel`
        )->a( n = `headerText` v = client->_bind( edit_title )
        )->a( n = `visible`    v = client->_bind( has_edit )
        )->a( n = `class`      v = `sapUiSmallMarginTop`

        )->ele( `HBox`
            )->a( n = `alignItems` v = `End`
            )->a( n = `wrap`       v = `Wrap`

            )->ele( `VBox`
                )->a( n = `class` v = `sapUiSmallMarginEnd`
                )->tag( `Label`
                    )->a( n = `text`     v = `User`
                    )->a( n = `labelFor` v = `edit_user`
                )->ele( `ComboBox`
                    )->a( n = `id`    v = `edit_user`
                    )->a( n = `value` v = client->_bind( edit_user )
                    )->a( n = `items` v = client->_bind( t_user )
                    )->a( n = `width` v = `16rem`
                    )->a( n = `showSecondaryValues` v = `true`
                    )->tag( n = `ListItem` ns = `core`
                        )->a( n = `key`            v = `{KEY}`
                        )->a( n = `text`           v = `{KEY}`
                        )->a( n = `additionalText` v = `{TEXT}`
                )->end(
            )->end(

            )->ele( `VBox`
                )->a( n = `class` v = `sapUiSmallMarginEnd`
                )->tag( `Label`
                    )->a( n = `text`     v = `Shift`
                    )->a( n = `labelFor` v = `edit_shift`
                )->ele( `Select`
                    )->a( n = `id`          v = `edit_shift`
                    )->a( n = `selectedKey` v = client->_bind( edit_shift )
                    )->a( n = `items`       v = client->_bind( t_shift )
                    )->tag( n = `Item` ns = `core`
                        )->a( n = `key`  v = `{KEY}`
                        )->a( n = `text` v = `{TEXT}`
                )->end(
            )->end(

            )->tag( `Button`
                )->a( n = `text`  v = `Apply`
                )->a( n = `icon`  v = `sap-icon://accept`
                )->a( n = `type`  v = `Emphasized`
                )->a( n = `press` v = client->_event( `EDIT_TAKE` )
                )->a( n = `class` v = `sapUiSmallMarginEnd`
            )->tag( `Button`
                )->a( n = `text`  v = `Remove`
                )->a( n = `icon`  v = `sap-icon://delete`
                )->a( n = `press` v = client->_event( `EDIT_DELETE` )
                )->a( n = `class` v = `sapUiSmallMarginEnd`
            )->tag( `Button`
                )->a( n = `text`  v = `Close`
                )->a( n = `press` v = client->_event( `EDIT_CLOSE` ) ).

    DATA(lower) = box->ele( `HBox`
        )->a( n = `wrap`  v = `Wrap`
        )->a( n = `class` v = `sapUiSmallMarginTop` ).

    lower->ele( `Table`
        )->a( n = `items`      v = client->_bind( t_cover )
        )->a( n = `width`      v = `36rem`
        )->a( n = `class`      v = `sapUiSmallMarginEnd`
        )->a( n = `noDataText` v = `No plan`

        )->ele( `headerToolbar`
            )->ele( `Toolbar`
                )->tag( `Title`
                    )->a( n = `text` v = `Staffed resources per shift`
            )->end(
        )->end(

        )->ele( `columns`
            )->ele( `Column`
                )->tag( `Text`
                    )->a( n = `text` v = `Day`
            )->end(
            )->ele( `Column`
                )->a( n = `hAlign` v = `End`
                )->tag( `Text`
                    )->a( n = `text` v = `Early`
            )->end(
            )->ele( `Column`
                )->a( n = `hAlign` v = `End`
                )->tag( `Text`
                    )->a( n = `text` v = `Late`
            )->end(
            )->ele( `Column`
                )->a( n = `hAlign` v = `End`
                )->tag( `Text`
                    )->a( n = `text` v = `Night`
            )->end(
            )->ele( `Column`
                )->a( n = `hAlign` v = `End`
                )->tag( `Text`
                    )->a( n = `text` v = `Without user`
            )->end(
        )->end(

        )->ele( `items`
            )->ele( `ColumnListItem`
                )->ele( `cells`
                    )->tag( `Text`
                        )->a( n = `text` v = `{DAY}`
                    )->tag( `Text`
                        )->a( n = `text` v = `{EARLY}`
                    )->tag( `Text`
                        )->a( n = `text` v = `{LATE}`
                    )->tag( `Text`
                        )->a( n = `text` v = `{NIGHT}`
                    )->tag( `ObjectNumber`
                        )->a( n = `number` v = `{OPEN}`
                        )->a( n = `state`  v = `{= ${OPEN} > 0 ? 'Warning' : 'None' }` ).

    lower->ele( `List`
        )->a( n = `headerText` v = `Rest time under 11 hours`
        )->a( n = `items`      v = client->_bind( t_violation )
        )->a( n = `noDataText` v = `No violations`
        )->a( n = `width`      v = `36rem`

        )->tag( `StandardListItem`
            )->a( n = `title`     v = `{TEXT}`
            )->a( n = `wrapping`  v = `true`
            )->a( n = `icon`      v = `sap-icon://alert`
            )->a( n = `type`      v = `Active`
            )->a( n = `press`     v = client->_event( val = `PRESS`
                                                      arg = `${KEY}` ) ).

    client->view_display( view->stringify( ) ).

  ENDMETHOD.

  METHOD on_event.

    CASE client->get_event( ).
      WHEN `SEARCH`.
        warehouse = to_upper( condense( warehouse ) ).
        week_load( ).
      WHEN `DATES`.
        DATA(lv_monday) = monday_of( z2ui5_cl_cci_gantt=>to_date( client->get_event_arg( ) ) ).
        IF lv_monday IS NOT INITIAL AND lv_monday <> mv_monday.
          DATA(lv_dropped) = has_changes.
          mv_monday = lv_monday.
          week_load( ).
          IF lv_dropped = abap_true.
            strip->set( val  = `The unsaved changes of the previous week are discarded.`
                        type = `Warning` ).
          ENDIF.
        ENDIF.
      WHEN `MOVED`.
        entry_moved( ).
      WHEN `SELECTED`.
        entry_planned( ).
      WHEN `PRESS`.
        edit_open( client->get_event_arg( ) ).
      WHEN `EDIT_TAKE`.
        edit_take( ).
      WHEN `EDIT_DELETE`.
        client->nav_app_call( z2ui5_cl_utk_pop_confirm=>factory( i_question_text       = |Remove { edit_title } from the plan?|
                                                                 i_title               = `Remove`
                                                                 i_button_text_confirm = `Remove`
                                                                 i_button_text_cancel  = `Cancel` ) ).
      WHEN `EDIT_CLOSE`.
        has_edit = abap_false.
      WHEN `SAVE`.
        plan_save( ).
      WHEN `RESET`.
        week_load( ).
        strip->set( `Changes discarded.` ).
    ENDCASE.

  ENDMETHOD.

  METHOD source_get.

    " one source: what it reads - a system or the sample data - is said by
    " zcerp_cl_99_app_source at the start of the roundtrip
    IF source IS NOT BOUND.
      source = NEW zcerp_cl_ewm_shift_source_live( ).
    ENDIF.
    result = source.

  ENDMETHOD.

  METHOD week_load.

    DATA lt_message TYPE string_table.

    CLEAR: mt_plan, mt_rsrc, t_resource, t_user, edit_key.
    has_changes = abap_false.
    has_edit    = abap_false.
    strip->clear( ).
    date = z2ui5_cl_cci_gantt=>date( mv_monday ).

    IF warehouse IS INITIAL.
      strip->set( val  = `Please enter a warehouse number.`
                  type = `Warning` ).
      plan_show( ).
      RETURN.
    ENDIF.

    TRY.
        source_get( )->resources_read( EXPORTING warehouse = warehouse
                                       IMPORTING resources = mt_rsrc
                                                 messages  = lt_message ).
        IF lt_message IS INITIAL.
          " every user can be planned, not only those logged on now
          source_get( )->users_read( IMPORTING users    = DATA(lt_users)
                                               messages = lt_message ).
        ENDIF.
        IF lt_message IS INITIAL.
          source_get( )->shifts_read( EXPORTING warehouse = warehouse
                                                from      = mv_monday
                                                to        = CONV d( mv_monday + 6 )
                                      IMPORTING shifts    = DATA(lt_shift)
                                                messages  = lt_message ).
        ENDIF.
      CATCH cx_root INTO DATA(lx_error).
        lt_message = VALUE #( ( lx_error->get_text( ) ) ).
    ENDTRY.
    IF lt_message IS NOT INITIAL.
      strip->set_texts( val  = lt_message
                        type = `Error` ).
    ENDIF.

    LOOP AT lt_users INTO DATA(ls_users).
      INSERT VALUE #( key = ls_users-user text = ls_users-name ) INTO TABLE t_user.
    ENDLOOP.

    LOOP AT mt_rsrc INTO DATA(ls_rsrc).
      INSERT VALUE #( key   = ls_rsrc-resource
                      title = |{ ls_rsrc-resource } { SWITCH string( ls_rsrc-type WHEN `FORK` THEN `Forklift`
                                                                                  WHEN `HAND` THEN `Handheld`
                                                                                  ELSE ls_rsrc-type ) }|
                      group = |Group { ls_rsrc-group }| ) INTO TABLE t_resource.
      IF ls_rsrc-user IS NOT INITIAL AND NOT line_exists( t_user[ key = ls_rsrc-user ] ).
        INSERT VALUE #( key = ls_rsrc-user ) INTO TABLE t_user.
      ENDIF.
    ENDLOOP.

    mv_next = 0.
    LOOP AT lt_shift INTO DATA(ls_shift).
      mv_next = mv_next + 1.
      DATA(ls_plan) = CORRESPONDING ty_s_plan( ls_shift ).
      ls_plan-key = |E{ mv_next }|.
      INSERT ls_plan INTO TABLE mt_plan.
      IF ls_shift-user IS NOT INITIAL AND NOT line_exists( t_user[ key = ls_shift-user ] ).
        INSERT VALUE #( key = ls_shift-user ) INTO TABLE t_user.
      ENDIF.
    ENDLOOP.
    SORT t_user BY key.

    plan_show( ).

  ENDMETHOD.

  METHOD plan_show.

    DATA(lt_conflict) = conflicts_of( mt_plan ).
    t_event    = events_of( plan      = mt_plan
                            conflicts = lt_conflict ).
    CLEAR t_violation.
    LOOP AT lt_conflict INTO DATA(ls_conflict).
      IF NOT line_exists( t_violation[ text = ls_conflict-text ] ).
        INSERT ls_conflict INTO TABLE t_violation.
      ENDIF.
    ENDLOOP.
    t_cover    = cover_of( plan   = mt_plan
                           monday = mv_monday ).
    week_title = |Week from { day_text( mv_monday ) } to { day_text( CONV d( mv_monday + 6 ) ) } - | &&
                 |{ lines( mt_plan ) } shifts, { lines( t_violation ) } violations|.

  ENDMETHOD.

  METHOD entry_moved.

    DATA(lv_key) = client->get_event_arg( ).
    DATA(ls_event) = VALUE #( t_event[ key = lv_key ] OPTIONAL ).
    READ TABLE mt_plan ASSIGNING FIELD-SYMBOL(<ls_plan>) WITH KEY key = lv_key.
    IF sy-subrc <> 0 OR ls_event IS INITIAL.
      plan_show( ).
      RETURN.
    ENDIF.

    shift_of( EXPORTING date  = z2ui5_cl_cci_gantt=>to_date( ls_event-start )
                        time  = z2ui5_cl_cci_gantt=>to_time( ls_event-start )
              IMPORTING day   = DATA(lv_day)
                        shift = DATA(lv_shift) ).
    IF is_taken( key      = lv_key
                 day      = lv_day
                 shift    = lv_shift
                 resource = ls_event-resource ) = abap_true.
      strip->set( val  = |{ ls_event-resource } is already scheduled on { day_text( lv_day ) }, { shift_text( lv_shift ) }.|
                  type = `Warning` ).
    ELSEIF lv_day < mv_monday OR lv_day > CONV d( mv_monday + 6 ).
      strip->set( val  = `A shift is only moved within the week.`
                  type = `Warning` ).
    ELSE.
      <ls_plan>-day      = lv_day.
      <ls_plan>-shift    = lv_shift.
      <ls_plan>-resource = ls_event-resource.
      has_changes = abap_true.
      strip->set( |{ COND #( WHEN <ls_plan>-user IS NOT INITIAL THEN <ls_plan>-user ELSE `Open shift` ) }: | &&
                  |{ day_text( lv_day ) }, { shift_text( lv_shift ) } on { ls_event-resource }.| ).
    ENDIF.
    " the calendar shows the plan again, snapped to the shift
    plan_show( ).

  ENDMETHOD.

  METHOD entry_planned.

    DATA(lv_resource) = client->get_event_arg( 2 ).
    IF lv_resource IS INITIAL.
      strip->set( val  = `Please select the range on the row of a resource.`
                  type = `Warning` ).
      RETURN.
    ENDIF.

    DATA(lv_start) = client->get_event_arg( ).
    shift_of( EXPORTING date  = z2ui5_cl_cci_gantt=>to_date( lv_start )
                        time  = z2ui5_cl_cci_gantt=>to_time( lv_start )
              IMPORTING day   = DATA(lv_day)
                        shift = DATA(lv_shift) ).
    IF is_taken( key      = ``
                 day      = lv_day
                 shift    = lv_shift
                 resource = lv_resource ) = abap_true.
      strip->set( val  = |{ lv_resource } is already scheduled on { day_text( lv_day ) }, { shift_text( lv_shift ) }.|
                  type = `Warning` ).
      RETURN.
    ENDIF.

    " the user logged on to the resource, if not planned that day already
    DATA(lv_user) = VALUE #( mt_rsrc[ resource = lv_resource ]-user OPTIONAL ).
    IF line_exists( mt_plan[ day = lv_day user = lv_user ] ).
      CLEAR lv_user.
    ENDIF.

    mv_next = mv_next + 1.
    DATA(lv_key) = |E{ mv_next }|.
    INSERT VALUE #( key      = lv_key
                    day      = lv_day
                    shift    = lv_shift
                    resource = lv_resource
                    user     = lv_user ) INTO TABLE mt_plan.
    has_changes = abap_true.
    plan_show( ).
    edit_open( lv_key ).

  ENDMETHOD.

  METHOD edit_open.

    DATA(ls_plan) = VALUE #( mt_plan[ key = key ] OPTIONAL ).
    IF ls_plan IS INITIAL.
      has_edit = abap_false.
      RETURN.
    ENDIF.
    edit_key   = key.
    edit_user  = ls_plan-user.
    edit_shift = ls_plan-shift.
    edit_title = |{ ls_plan-resource }, { day_text( ls_plan-day ) }, { shift_text( ls_plan-shift ) }|.
    has_edit   = abap_true.

  ENDMETHOD.

  METHOD edit_take.

    READ TABLE mt_plan ASSIGNING FIELD-SYMBOL(<ls_plan>) WITH KEY key = edit_key.
    IF sy-subrc <> 0.
      has_edit = abap_false.
      RETURN.
    ENDIF.
    IF is_taken( key      = edit_key
                 day      = <ls_plan>-day
                 shift    = edit_shift
                 resource = <ls_plan>-resource ) = abap_true.
      strip->set( val  = |{ <ls_plan>-resource } is already scheduled in the { shift_text( edit_shift ) }.|
                  type = `Warning` ).
      RETURN.
    ENDIF.

    <ls_plan>-user  = to_upper( condense( edit_user ) ).
    <ls_plan>-shift = edit_shift.
    IF <ls_plan>-user IS NOT INITIAL AND NOT line_exists( t_user[ key = <ls_plan>-user ] ).
      INSERT VALUE #( key = <ls_plan>-user ) INTO TABLE t_user.
      SORT t_user BY key.
    ENDIF.
    has_changes = abap_true.
    has_edit    = abap_false.
    strip->set( `Entry applied - not saved yet.` ).
    plan_show( ).

  ENDMETHOD.

  METHOD entry_delete.

    DELETE mt_plan WHERE key = edit_key.
    has_changes = abap_true.
    has_edit    = abap_false.
    strip->set( `Entry removed - not saved yet.` ).
    plan_show( ).

  ENDMETHOD.

  METHOD plan_save.

    DATA lt_shift TYPE zcerp_if_ewm_shift_source=>ty_t_shift.

    LOOP AT mt_plan INTO DATA(ls_plan).
      INSERT CORRESPONDING #( ls_plan ) INTO TABLE lt_shift.
    ENDLOOP.

    TRY.
        source_get( )->shifts_save( EXPORTING warehouse = warehouse
                                              from      = mv_monday
                                              to        = CONV d( mv_monday + 6 )
                                              shifts    = lt_shift
                                    IMPORTING messages  = DATA(lt_message)
                                              is_error  = DATA(lv_error) ).
      CATCH cx_root INTO DATA(lx_error).
        lt_message = VALUE #( ( lx_error->get_text( ) ) ).
        lv_error = abap_true.
    ENDTRY.

    IF lv_error = abap_false.
      has_changes = abap_false.
    ENDIF.
    strip->set_texts( val  = lt_message
                      type = COND string( WHEN lv_error = abap_true THEN `Error` ELSE `Success` ) ).

  ENDMETHOD.

  METHOD is_taken.

    LOOP AT mt_plan TRANSPORTING NO FIELDS WHERE day = day AND shift = shift AND resource = resource AND key <> key.
      result = abap_true.
      RETURN.
    ENDLOOP.

  ENDMETHOD.

  METHOD monday_of.

    CONSTANTS lc_monday TYPE d VALUE '19000101'.

    IF day IS INITIAL.
      RETURN.
    ENDIF.
    result = day - ( ( day - lc_monday ) MOD 7 ).

  ENDMETHOD.

  METHOD shift_of.

    CLEAR: day, shift.
    IF date IS INITIAL.
      RETURN.
    ENDIF.

    day = date.
    IF time < '020000'.
      day   = date - 1.
      shift = zcerp_if_ewm_shift_source=>cs_shift-night.
    ELSEIF time < '100000'.
      shift = zcerp_if_ewm_shift_source=>cs_shift-early.
    ELSEIF time < '180000'.
      shift = zcerp_if_ewm_shift_source=>cs_shift-late.
    ELSE.
      shift = zcerp_if_ewm_shift_source=>cs_shift-night.
    ENDIF.

  ENDMETHOD.

  METHOD times_of.

    CLEAR: start, end.
    CASE shift.
      WHEN zcerp_if_ewm_shift_source=>cs_shift-early.
        start = z2ui5_cl_cci_gantt=>datetime( date = day time = '060000' ).
        end   = z2ui5_cl_cci_gantt=>datetime( date = day time = '140000' ).
      WHEN zcerp_if_ewm_shift_source=>cs_shift-late.
        start = z2ui5_cl_cci_gantt=>datetime( date = day time = '140000' ).
        end   = z2ui5_cl_cci_gantt=>datetime( date = day time = '220000' ).
      WHEN zcerp_if_ewm_shift_source=>cs_shift-night.
        start = z2ui5_cl_cci_gantt=>datetime( date = day time = '220000' ).
        end   = z2ui5_cl_cci_gantt=>datetime( date = CONV d( day + 1 ) time = '060000' ).
    ENDCASE.

  ENDMETHOD.

  METHOD conflicts_of.

    TYPES:
      BEGIN OF ty_s_work,
        user  TYPE string,
        " hours since the first day of the plan
        from  TYPE i,
        to    TYPE i,
        key   TYPE string,
        day   TYPE d,
        shift TYPE string,
      END OF ty_s_work.
    DATA lt_work TYPE STANDARD TABLE OF ty_s_work WITH EMPTY KEY.
    CONSTANTS lc_base TYPE d VALUE '19000101'.

    LOOP AT plan INTO DATA(ls_plan) WHERE user IS NOT INITIAL.
      DATA(lv_begin) = ( ls_plan-day - lc_base ) * 24 + SWITCH i( ls_plan-shift
                                                                   WHEN zcerp_if_ewm_shift_source=>cs_shift-early THEN 6
                                                                   WHEN zcerp_if_ewm_shift_source=>cs_shift-late  THEN 14
                                                                   ELSE 22 ).
      INSERT VALUE #( user  = ls_plan-user
                      from  = lv_begin
                      to    = lv_begin + 8
                      key   = ls_plan-key
                      day   = ls_plan-day
                      shift = ls_plan-shift ) INTO TABLE lt_work.
    ENDLOOP.
    SORT lt_work BY user from.

    DATA(ls_before) = VALUE ty_s_work( ).
    LOOP AT lt_work INTO DATA(ls_work).
      IF ls_before-user = ls_work-user AND ls_work-from - ls_before-to < c_rest_hours.
        DATA(lv_text) = |{ ls_work-user }: { shift_text( ls_before-shift ) } { day_text( ls_before-day ) }, | &&
                        |then { shift_text( ls_work-shift ) } { day_text( ls_work-day ) } - | &&
                        |{ nmax( val1 = 0
                                 val2 = ls_work-from - ls_before-to ) } hours break|.
        IF NOT line_exists( result[ key = ls_before-key ] ).
          INSERT VALUE #( key = ls_before-key text = lv_text ) INTO TABLE result.
        ENDIF.
        INSERT VALUE #( key = ls_work-key text = lv_text ) INTO TABLE result.
      ENDIF.
      ls_before = ls_work.
    ENDLOOP.

  ENDMETHOD.

  METHOD events_of.

    LOOP AT plan INTO DATA(ls_plan).
      times_of( EXPORTING day   = ls_plan-day
                          shift = ls_plan-shift
                IMPORTING start = DATA(lv_start)
                          end   = DATA(lv_end) ).
      INSERT VALUE #( key      = ls_plan-key
                      resource = ls_plan-resource
                      start    = lv_start
                      end      = lv_end
                      title    = COND #( WHEN ls_plan-user IS NOT INITIAL THEN ls_plan-user ELSE `open` )
                      text     = shift_text( ls_plan-shift )
                      state    = COND #( WHEN line_exists( conflicts[ key = ls_plan-key ] )
                                         THEN z2ui5_cl_cci_scheduler=>cs_state-error
                                         WHEN ls_plan-user IS INITIAL
                                         THEN z2ui5_cl_cci_scheduler=>cs_state-warning
                                         WHEN ls_plan-shift = zcerp_if_ewm_shift_source=>cs_shift-early
                                         THEN z2ui5_cl_cci_scheduler=>cs_state-information
                                         WHEN ls_plan-shift = zcerp_if_ewm_shift_source=>cs_shift-late
                                         THEN z2ui5_cl_cci_scheduler=>cs_state-success
                                         ELSE z2ui5_cl_cci_scheduler=>cs_state-neutral ) ) INTO TABLE result.
    ENDLOOP.

  ENDMETHOD.

  METHOD cover_of.

    DATA lt_name TYPE string_table.

    lt_name = VALUE #( ( `Mon` ) ( `Tue` ) ( `Wed` ) ( `Thu` ) ( `Fri` ) ( `Sat` ) ( `Sun` ) ).
    DO 7 TIMES.
      DATA(lv_day) = CONV d( monday + sy-index - 1 ).
      DATA(ls_cover) = VALUE ty_s_cover( day = |{ lt_name[ sy-index ] } { lv_day+6(2) }.{ lv_day+4(2) }.| ).
      LOOP AT plan INTO DATA(ls_plan) WHERE day = lv_day.
        CASE ls_plan-shift.
          WHEN zcerp_if_ewm_shift_source=>cs_shift-early.
            ls_cover-early = ls_cover-early + 1.
          WHEN zcerp_if_ewm_shift_source=>cs_shift-late.
            ls_cover-late = ls_cover-late + 1.
          WHEN OTHERS.
            ls_cover-night = ls_cover-night + 1.
        ENDCASE.
        IF ls_plan-user IS INITIAL.
          ls_cover-open = ls_cover-open + 1.
        ENDIF.
      ENDLOOP.
      INSERT ls_cover INTO TABLE result.
    ENDDO.

  ENDMETHOD.

  METHOD day_text.

    result = |{ day+6(2) }.{ day+4(2) }.{ day(4) }|.

  ENDMETHOD.

  METHOD shift_text.

    result = SWITCH #( shift
                       WHEN zcerp_if_ewm_shift_source=>cs_shift-early THEN `Early shift`
                       WHEN zcerp_if_ewm_shift_source=>cs_shift-late  THEN `Late shift`
                       WHEN zcerp_if_ewm_shift_source=>cs_shift-night THEN `Night shift`
                       ELSE shift ).

  ENDMETHOD.

ENDCLASS.
