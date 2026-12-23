"! <p class="shorttext synchronized" lang="en">Report a malfunction - the app</p>
"!
"! Start with: <em>?app_start=zcerp_cl_pm_notif_app</em>
"! (with <em>&source=demo</em> for the sample plant 1000, without a system,
"! <em>&equipment=...</em> to start with an equipment)
"!
"! Made for the phone, two views:
"! <ul>
"! <li>Report: scan the equipment (z2ui5_cl_cci_scan_input), a short text,
"! the damage and the object part from their catalogs, the priority and
"! whether the equipment stands still; a photo from the camera or the
"! gallery of the device, cut to the damage, turned if needed and made at
"! most 1600 x 1200 pixels and 200 KB (z2ui5_cl_cci_image_crop), on which
"! the damage is marked (z2ui5_cl_cci_image_markup). Report creates the
"! maintenance notification.</li>
"! <li>Notifications: the open notifications - all, or those the user reported;
"! a tap opens one with its tasks: a task is set completed, then
"! successful, and the notification is completed after a confirmation
"! (z2ui5_cl_utk_pop_confirm).</li>
"! </ul>
"! The photo with its marks stays on the screen: filing it as an
"! attachment of the notification is open. With
"! <em>source=demo</em> a drawn sample photo of the mock of business-api
"! stands in for the camera - it is cut and marked like a photo taken.
"!
"! The data come from a <em>zcerp_if_pm_notif_source</em>:
"! zcerp_cl_pm_notif_source_live. With <em>source=demo</em> business-api
"! answers with its mock (zcerp_cl_99_app, the common entry, in every roundtrip).
CLASS zcerp_cl_pm_notif_app DEFINITION
  INHERITING FROM zcerp_cl_99_app
  PUBLIC
  FINAL
  CREATE PUBLIC.

  PUBLIC SECTION.

    CONSTANTS:
      BEGIN OF c_view,
        report TYPE string VALUE `REPORT`,
        list   TYPE string VALUE `LIST`,
      END OF c_view.

    TYPES:
      BEGIN OF ty_s_choice,
        key  TYPE string,
        text TYPE string,
      END OF ty_s_choice.
    TYPES ty_t_choice TYPE STANDARD TABLE OF ty_s_choice WITH EMPTY KEY.

    TYPES:
      BEGIN OF ty_s_row,
        notif    TYPE string,
        title    TYPE string,
        info     TYPE string,
        state    TYPE string,
        intro    TYPE string,
        tasks    TYPE string,
      END OF ty_s_row.
    TYPES ty_t_row TYPE STANDARD TABLE OF ty_s_row WITH EMPTY KEY.

    TYPES:
      BEGIN OF ty_s_task_row,
        key          TYPE string,
        title        TYPE string,
        info         TYPE string,
        status       TYPE string,
        state        TYPE string,
        can_complete TYPE abap_bool,
        can_succeed  TYPE abap_bool,
      END OF ty_s_task_row.
    TYPES ty_t_task_row TYPE STANDARD TABLE OF ty_s_task_row WITH EMPTY KEY.

    " ONLY bound data here - PUBLIC attributes are serialized every roundtrip
    DATA view           TYPE string.
    DATA scan           TYPE string.
    DATA scan_state     TYPE string.
    DATA equipment_info TYPE string.
    DATA short_text     TYPE string.
    DATA damage         TYPE string.
    DATA part           TYPE string.
    DATA priority       TYPE string.
    DATA breakdown      TYPE abap_bool.
    DATA t_damage       TYPE ty_t_choice.
    DATA t_part         TYPE ty_t_choice.
    " the photo as a data URL: cut with z2ui5_cl_cci_image_crop, marked on
    DATA photo          TYPE string.
    DATA marked         TYPE string.
    DATA has_photo      TYPE abap_bool.
    " the mock of business-api has a photo to try the marks with
    DATA has_sample     TYPE abap_bool.
    DATA only_mine      TYPE abap_bool.
    DATA t_row          TYPE ty_t_row.
    DATA list_title     TYPE string.
    DATA has_notif      TYPE abap_bool.
    DATA notif_title    TYPE string.
    DATA notif_text     TYPE string.
    DATA t_task         TYPE ty_t_task_row.

    "! The open notifications as the rows of the list
    CLASS-METHODS rows_map
      IMPORTING
        notifs        TYPE zcerp_if_pm_notif_source=>ty_t_notif
      RETURNING
        VALUE(result) TYPE ty_t_row.

    "! The tasks as the rows of their list, with what can be done next
    CLASS-METHODS task_rows_map
      IMPORTING
        tasks         TYPE zcerp_if_pm_notif_source=>ty_t_task
      RETURNING
        VALUE(result) TYPE ty_t_task_row.

    "! The codes of a catalog as a choice, the first one: none
    CLASS-METHODS choices_map
      IMPORTING
        codes         TYPE zcerp_if_pm_notif_source=>ty_t_code
        !none         TYPE string
      RETURNING
        VALUE(result) TYPE ty_t_choice.

    "! The priority as a word
    CLASS-METHODS priority_text
      IMPORTING
        !priority     TYPE string
      RETURNING
        VALUE(result) TYPE string.

  PROTECTED SECTION.
    METHODS app_main REDEFINITION.
    DATA client      TYPE REF TO z2ui5_if_client.
    DATA source      TYPE REF TO zcerp_if_pm_notif_source.
    DATA s_equipment TYPE zcerp_if_pm_notif_source=>ty_s_equipment.
    " the notification opened in the list
    DATA notif       TYPE string.

    METHODS view_display.
    METHODS view_report
      IMPORTING
        page TYPE REF TO z2ui5_cl_ui5_view_builder.
    METHODS view_list
      IMPORTING
        page TYPE REF TO z2ui5_cl_ui5_view_builder.
    METHODS on_event.
    METHODS equipment_scan.
    METHODS notif_create.
    METHODS list_load.
    METHODS notif_open.
    METHODS task_set
      IMPORTING
        !status TYPE string.
    METHODS notif_close.
    METHODS report_reset.
    METHODS source_get
      RETURNING
        VALUE(result) TYPE REF TO zcerp_if_pm_notif_source.

  PRIVATE SECTION.
ENDCLASS.


CLASS zcerp_cl_pm_notif_app IMPLEMENTATION.

  METHOD app_main.

    me->client = client.

    IF client->check_on_init( ).
      has_sample = xsdbool( sample( `PM_PHOTO` ) IS NOT INITIAL ).
      view = c_view-report.
      scan = client->get_start_param( `equipment` ).
      IF scan IS INITIAL.
        scan = sample( `PM_EQUIPMENT` ).
      ENDIF.
      report_reset( ).
      source_get( )->codes_read( IMPORTING damages  = DATA(lt_damage)
                                           parts    = DATA(lt_part)
                                           messages = DATA(lt_message) ).
      t_damage = choices_map( codes = lt_damage
                              none  = `(no damage code)` ).
      t_part   = choices_map( codes = lt_part
                              none  = `(no object part)` ).
      IF scan IS NOT INITIAL.
        equipment_scan( ).
      ELSE.
        strip->set( `Scan the equipment, then describe the damage.` ).
      ENDIF.
      IF lt_message IS NOT INITIAL.
        strip->set_texts( val  = lt_message
                          type = `Warning` ).
      ENDIF.
      view_display( ).
    ELSEIF client->check_on_event( z2ui5_cl_utk_pop_confirm=>cs_event-confirmed ).
      " yes to completing the notification
      notif_close( ).
      view_display( ).
    ELSEIF client->check_on_navigated( ).
      view_display( ).
    ELSEIF client->check_on_event( ).
      on_event( ).
    ENDIF.

  ENDMETHOD.

  METHOD view_display.

    DATA(builder) = z2ui5_cl_ui5_view_builder=>factory( ).

    DATA(root) = builder->ele( n  = `View`
                               ns = `mvc`
        )->a( n = `xmlns`
              v = `sap.m`
        )->a( n = `xmlns:mvc`
              v = `sap.ui.core.mvc`
        )->a( n = `xmlns:core`
              v = `sap.ui.core`
        )->a( n = `xmlns:z2ui5`
              v = `z2ui5.cc` ).

    z2ui5_cl_cci=>xmlns( root ).

    DATA(page) = root->a( n = `displayBlock`
                          v = `true`
        )->a( n = `height`
              v = `100%`

        )->ele( `Page`
            )->a( n = `class` v = `erpWork`
            )->a( n = `title`
                  v = `AI ERP Showcase`
            )->a( n = `showNavButton`
                  b = client->check_app_prev_stack( )
            )->a( n = `navButtonPress`
                  v = client->_event_nav_app_leave( ) ).

    page->ele( `subHeader`
        )->ele( `Toolbar`
            )->ele( `SegmentedButton`
                )->a( n = `selectedKey`
                      v = client->_bind( view )
                )->a( n = `selectionChange`
                      v = client->_event( `VIEW` )
                )->a( n = `width`
                      v = `100%`
                )->ele( `items`
                    )->tag( `SegmentedButtonItem`
                        )->a( n = `key`
                              v = c_view-report
                        )->a( n = `text`
                              v = `Report`
                        )->a( n = `icon`
                              v = `sap-icon://alert`
                    )->tag( `SegmentedButtonItem`
                        )->a( n = `key`
                              v = c_view-list
                        )->a( n = `text`
                              v = `Notifications`
                        )->a( n = `icon`
                              v = `sap-icon://list` ).

    strip->set_output( client      = client
                       view        = page
                       style_class = `sapUiSmallMargin` ).

    IF view = c_view-list.
      view_list( page ).
    ELSE.
      view_report( page ).
    ENDIF.

    client->view_display( builder->stringify( ) ).

  ENDMETHOD.

  METHOD view_report.

    DATA(box) = zcerp_cl_99_showcase=>workspace( page = page app = `ZCERP_CL_PM_NOTIF_APP` title = `Report a malfunction` ).

    box->tag( `Label`
        )->a( n = `text`
              v = `Equipment`
        )->a( n = `required`
              v = `true` ).
    z2ui5_cl_cci_scan_input=>render(
        view               = box
        id                 = `EQUIPMENT`
        value              = client->_bind( scan )
        valuestate         = client->_bind( scan_state )
        placeholder        = `Scan the equipment, then Enter`
        uppercase          = `true`
        selectonfocus      = `true`
        beeponerror        = `true`
        vibrateonerror     = `true`
        showkeyboardtoggle = `true`
        submit             = client->_event( `SCAN` ) ).
    box->tag( `Text`
        )->a( n = `text`
              v = client->_bind( equipment_info )
        )->a( n = `class`
              v = `sapUiTinyMarginBottom` ).

    box->tag( `Label`
        )->a( n = `text`
              v = `What happened?`
        )->a( n = `required`
              v = `true`
        )->a( n = `labelFor`
              v = `shorttext`
        )->tag( `Input`
            )->a( n = `id`
                  v = `shorttext`
            )->a( n = `value`
                  v = client->_bind( short_text )
            )->a( n = `maxLength`
                  v = `40`
            )->a( n = `placeholder`
                  v = `Short text, e.g. pump drips at the suction nozzle` ).

    box->tag( `Label`
        )->a( n = `text`
              v = `Damage code`
        )->a( n = `labelFor`
              v = `damage`
        )->ele( `Select`
            )->a( n = `id`
                  v = `damage`
            )->a( n = `width`
                  v = `100%`
            )->a( n = `items`
                  v = client->_bind( t_damage )
            )->a( n = `selectedKey`
                  v = client->_bind( damage )
            )->tag( `core:Item`
                )->a( n = `key`
                      v = `{KEY}`
                )->a( n = `text`
                      v = `{TEXT}` ).

    box->tag( `Label`
        )->a( n = `text`
              v = `Object part`
        )->a( n = `labelFor`
              v = `part`
        )->ele( `Select`
            )->a( n = `id`
                  v = `part`
            )->a( n = `width`
                  v = `100%`
            )->a( n = `items`
                  v = client->_bind( t_part )
            )->a( n = `selectedKey`
                  v = client->_bind( part )
            )->tag( `core:Item`
                )->a( n = `key`
                      v = `{KEY}`
                )->a( n = `text`
                      v = `{TEXT}` ).

    box->tag( `Label`
        )->a( n = `text`
              v = `Priority`
        )->ele( `SegmentedButton`
            )->a( n = `selectedKey`
                  v = client->_bind( priority )
            )->a( n = `width`
                  v = `100%`
            )->ele( `items`
                )->tag( `SegmentedButtonItem`
                    )->a( n = `key`
                          v = `1`
                    )->a( n = `text`
                          v = `Very high`
                )->tag( `SegmentedButtonItem`
                    )->a( n = `key`
                          v = `2`
                    )->a( n = `text`
                          v = `High`
                )->tag( `SegmentedButtonItem`
                    )->a( n = `key`
                          v = `3`
                    )->a( n = `text`
                          v = `Medium`
                )->tag( `SegmentedButtonItem`
                    )->a( n = `key`
                          v = `4`
                    )->a( n = `text`
                          v = `Low` ).

    box->ele( `HBox`
        )->a( n = `alignItems`
              v = `Center`
        )->a( n = `class`
              v = `sapUiSmallMarginTop`
        )->tag( `Switch`
            )->a( n = `state`
                  v = client->_bind( breakdown )
            )->a( n = `customTextOn`
                  v = `Yes`
            )->a( n = `customTextOff`
                  v = `No`
        )->tag( `Text`
            )->a( n = `text`
                  v = `Plant is down`
            )->a( n = `class`
                  v = `sapUiSmallMarginBegin` ).

    box->tag( `Title`
        )->a( n = `text`
              v = `Photo`
        )->a( n = `level`
              v = `H3`
        )->a( n = `class`
              v = `sapUiSmallMarginTop` ).
    z2ui5_cl_cci_image_crop=>render( view      = box
                                     value     = client->_bind( photo )
                                     maxwidth  = `1600`
                                     maxheight = `1200`
                                     maxbytes  = `204800`
                                     mimetype  = z2ui5_cl_cci_image_crop=>cs_type-jpeg
                                     capture   = z2ui5_cl_cci_image_crop=>cs_capture-environment
                                     change    = client->_event( `PHOTO` )
                                     height    = `18rem` ).
    box->ele( `HBox`
        )->a( n = `alignItems`
              v = `Center`
        )->a( n = `wrap`
              v = `Wrap`
        )->a( n = `class`
              v = `sapUiTinyMarginTop`
        )->tag( `Button`
            )->a( n = `text`
                  v = `Sample photo`
            )->a( n = `icon`
                  v = `sap-icon://picture`
            )->a( n = `visible`
                  v = client->_bind( has_sample )
            )->a( n = `press`
                  v = client->_event( `SAMPLE_PHOTO` )
        )->tag( `Button`
            )->a( n = `text`
                  v = `Discard photo`
            )->a( n = `icon`
                  v = `sap-icon://delete`
            )->a( n = `visible`
                  v = client->_bind( has_photo )
            )->a( n = `class`
                  v = `sapUiSmallMarginBegin`
            )->a( n = `press`
                  v = client->_event( `PHOTO_DROP` ) ).

    DATA(markup) = box->ele( `VBox`
        )->a( n = `visible`
              v = client->_bind( has_photo )
        )->a( n = `class`
              v = `sapUiTinyMarginTop` ).
    markup->tag( `Text`
        )->a( n = `text`
              v = `Mark the damage on the photo: arrow, circle or text.` ).
    z2ui5_cl_cci_image_markup=>render(
        view   = markup
        src    = client->_bind( photo )
        value  = client->_bind( marked )
        tool   = z2ui5_cl_cci_image_markup=>cs_tool-ellipse
        color  = `#e00000`
        height = `320px` ).

    box->tag( `Button`
        )->a( n = `text`
              v = `Create notification`
        )->a( n = `type`
              v = `Emphasized`
        )->a( n = `icon`
              v = `sap-icon://save`
        )->a( n = `width`
              v = `100%`
        )->a( n = `class`
              v = `sapUiMediumMarginTop`
        )->a( n = `press`
              v = client->_event( `CREATE` ) ).

  ENDMETHOD.

  METHOD view_list.

    DATA(box) = zcerp_cl_99_showcase=>workspace( page = page app = `ZCERP_CL_PM_NOTIF_APP` title = `Report a malfunction` ).

    box->ele( `HBox`
        )->a( n = `alignItems`
              v = `Center`
        )->a( n = `justifyContent`
              v = `SpaceBetween`
        )->tag( `CheckBox`
            )->a( n = `text`
                  v = `Only my notifications`
            )->a( n = `selected`
                  v = client->_bind( only_mine )
            )->a( n = `select`
                  v = client->_event( `LIST` )
        )->tag( `Button`
            )->a( n = `icon`
                  v = `sap-icon://refresh`
            )->a( n = `tooltip`
                  v = `Read again`
            )->a( n = `press`
                  v = client->_event( `LIST` ) ).

    box->ele( `List`
        )->a( n = `headerText`
              v = client->_bind( list_title )
        )->a( n = `noDataText`
              v = `No open notifications.`
        )->a( n = `items`
              v = client->_bind( t_row )
        )->ele( `items`
            )->ele( `ObjectListItem`
                )->a( n = `title`
                      v = `{TITLE}`
                )->a( n = `number`
                      v = `{NOTIF}`
                )->a( n = `intro`
                      v = `{INTRO}`
                )->a( n = `type`
                      v = `Active`
                )->a( n = `press`
                      v = client->_event( val = `OPEN`
                                          arg = `${NOTIF}` )
                )->ele( `firstStatus`
                    )->tag( `ObjectStatus`
                        )->a( n = `text`
                              v = `{INFO}`
                        )->a( n = `state`
                              v = `{STATE}`
                )->end(
                )->ele( `attributes`
                    )->tag( `ObjectAttribute`
                        )->a( n = `text`
                              v = `{TASKS}` ).

    DATA(detail) = box->ele( `VBox`
        )->a( n = `visible`
              v = client->_bind( has_notif )
        )->a( n = `class`
              v = `sapUiSmallMarginTop` ).
    detail->tag( `Title`
        )->a( n = `text`
              v = client->_bind( notif_title )
        )->a( n = `level`
              v = `H3`
        )->a( n = `wrapping`
              v = `true` ).
    detail->tag( `Text`
        )->a( n = `text`
              v = client->_bind( notif_text )
        )->a( n = `class`
              v = `sapUiTinyMarginBottom` ).

    detail->ele( `List`
        )->a( n = `headerText`
              v = `Tasks`
        )->a( n = `noDataText`
              v = `No tasks planned.`
        )->a( n = `items`
              v = client->_bind( t_task )
        )->ele( `items`
            )->ele( `CustomListItem`
                )->ele( `HBox`
                    )->a( n = `alignItems`
                          v = `Center`
                    )->a( n = `justifyContent`
                          v = `SpaceBetween`
                    )->a( n = `class`
                          v = `sapUiSmallMarginBeginEnd sapUiTinyMarginTopBottom`
                    )->ele( `VBox`
                        )->tag( `Text`
                            )->a( n = `text`
                                  v = `{TITLE}`
                        )->tag( `Text`
                            )->a( n = `text`
                                  v = `{INFO}`
                        )->tag( `ObjectStatus`
                            )->a( n = `text`
                                  v = `{STATUS}`
                            )->a( n = `state`
                                  v = `{STATE}`
                    )->end(
                    )->ele( `HBox`
                        )->tag( `Button`
                            )->a( n = `text`
                                  v = `Completed`
                            )->a( n = `type`
                                  v = `Accept`
                            )->a( n = `visible`
                                  v = `{CAN_COMPLETE}`
                            )->a( n = `press`
                                  v = client->_event( val = `TASK_DONE`
                                                      arg = `${KEY}` )
                        )->tag( `Button`
                            )->a( n = `text`
                                  v = `Successful`
                            )->a( n = `visible`
                                  v = `{CAN_SUCCEED}`
                            )->a( n = `press`
                                  v = client->_event( val = `TASK_SUCCESS`
                                                      arg = `${KEY}` ) ).

    detail->tag( `Button`
        )->a( n = `text`
              v = `Complete notification`
        )->a( n = `icon`
              v = `sap-icon://complete`
        )->a( n = `type`
              v = `Emphasized`
        )->a( n = `width`
              v = `100%`
        )->a( n = `class`
              v = `sapUiSmallMarginTop`
        )->a( n = `press`
              v = client->_event( `CLOSE` ) ).

  ENDMETHOD.

  METHOD on_event.

    CASE client->get_event( ).
      WHEN `VIEW`.
        strip->clear( ).
        IF view = c_view-list.
          list_load( ).
        ENDIF.
      WHEN `SCAN`.
        equipment_scan( ).
      WHEN `SAMPLE_PHOTO`.
        photo = sample( `PM_PHOTO` ).
        CLEAR marked.
        has_photo = abap_true.
      WHEN `PHOTO`.
        " a picture cut and applied - or removed
        CLEAR marked.
        has_photo = xsdbool( photo IS NOT INITIAL ).
      WHEN `PHOTO_DROP`.
        CLEAR: photo, marked, has_photo.
      WHEN `CREATE`.
        notif_create( ).
      WHEN `LIST`.
        list_load( ).
      WHEN `OPEN`.
        notif = client->get_event_arg( ).
        notif_open( ).
      WHEN `TASK_DONE`.
        task_set( zcerp_if_pm_notif_source=>c_task_status-completed ).
      WHEN `TASK_SUCCESS`.
        task_set( zcerp_if_pm_notif_source=>c_task_status-successful ).
      WHEN `CLOSE`.
        IF notif IS INITIAL.
          RETURN.
        ENDIF.
        client->nav_app_call( z2ui5_cl_utk_pop_confirm=>factory( i_question_text       = |Complete notification { notif }?|
                                                                 i_title               = `Confirmation`
                                                                 i_button_text_confirm = `Complete`
                                                                 i_button_text_cancel  = `Cancel` ) ).
        RETURN.
    ENDCASE.
    view_display( ).

  ENDMETHOD.

  METHOD equipment_scan.

    CLEAR: s_equipment, equipment_info.
    source_get( )->equipment_read( EXPORTING number    = scan
                                   IMPORTING equipment = s_equipment
                                             messages  = DATA(lt_message) ).
    IF s_equipment IS INITIAL.
      scan_state = `Error`.
      strip->set_texts( val  = lt_message
                        type = `Error` ).
      RETURN.
    ENDIF.
    scan = s_equipment-equipment.
    scan_state = `Success`.
    equipment_info = |{ s_equipment-text }| &&
                     COND #( WHEN s_equipment-funct_loc IS NOT INITIAL THEN |, location { s_equipment-funct_loc }| ).
    strip->set( `Describe the damage, take a photo, then create the notification.` ).

  ENDMETHOD.

  METHOD notif_create.

    IF s_equipment IS INITIAL OR s_equipment-equipment <> to_upper( condense( scan ) ).
      equipment_scan( ).
      IF s_equipment IS INITIAL.
        RETURN.
      ENDIF.
    ENDIF.

    source_get( )->notif_create( EXPORTING new      = VALUE #( equipment = s_equipment-equipment
                                                               text      = short_text
                                                               damage    = damage
                                                               part      = part
                                                               priority  = priority
                                                               breakdown = breakdown )
                                 IMPORTING notif    = DATA(lv_notif)
                                           is_error = DATA(lv_error)
                                           messages = DATA(lt_message) ).
    IF lv_error = abap_true.
      strip->set_texts( val  = lt_message
                        type = `Error` ).
      RETURN.
    ENDIF.

    strip->set( val  = |Notification { lv_notif } for { s_equipment-text } created.| &&
                       COND #( WHEN marked IS NOT INITIAL OR photo IS NOT INITIAL
                               THEN ` The photo is not yet filed as an attachment.` )
                type = `Success` ).
    report_reset( ).
    client->message_toast_display( |Notification { lv_notif } created| ).

  ENDMETHOD.

  METHOD report_reset.

    CLEAR: short_text, damage, part, breakdown, photo, marked, has_photo.
    priority = `3`.

  ENDMETHOD.

  METHOD list_load.

    CLEAR: t_row, has_notif, t_task.
    source_get( )->notifs_read( EXPORTING reporter = COND #( WHEN only_mine = abap_true THEN source_get( )->user( ) )
                                IMPORTING notifs   = DATA(lt_notif)
                                          messages = DATA(lt_message) ).
    IF lt_message IS NOT INITIAL.
      strip->set_texts( val  = lt_message
                        type = `Error` ).
    ENDIF.
    t_row = rows_map( lt_notif ).
    list_title = |Open notifications ({ lines( t_row ) })|.
    IF notif IS NOT INITIAL AND line_exists( t_row[ notif = notif ] ).
      notif_open( ).
    ENDIF.

  ENDMETHOD.

  METHOD notif_open.

    CLEAR: has_notif, t_task.
    source_get( )->notif_read( EXPORTING notif    = notif
                               IMPORTING header   = DATA(ls_header)
                                         tasks    = DATA(lt_task)
                                         messages = DATA(lt_message) ).
    IF ls_header IS INITIAL.
      strip->set_texts( val  = lt_message
                        type = `Error` ).
      RETURN.
    ENDIF.
    has_notif   = abap_true.
    notif_title = |Notification { ls_header-notif }: { ls_header-text }|.
    notif_text  = |{ ls_header-equipment_text } ({ ls_header-equipment }), reported on | &&
                  |{ zabaputil_cl_util_util_context=>conv_date_to_string( val    = ls_header-date
                                                                          format = `DD.MM.YYYY` ) } by { ls_header-reporter }| &&
                  COND #( WHEN ls_header-order IS NOT INITIAL THEN |, order { ls_header-order }| ) && `.`.
    t_task = task_rows_map( lt_task ).

  ENDMETHOD.

  METHOD task_set.

    source_get( )->task_set( EXPORTING notif    = notif
                                       task     = client->get_event_arg( )
                                       status   = status
                             IMPORTING is_error = DATA(lv_error)
                                       messages = DATA(lt_message) ).
    IF lv_error = abap_true.
      strip->set_texts( val  = lt_message
                        type = `Error` ).
    ELSE.
      strip->set( val  = COND string( WHEN status = zcerp_if_pm_notif_source=>c_task_status-completed
                                      THEN `Task completed.`
                                      ELSE `Task reported as successful.` )
                  type = `Success` ).
    ENDIF.
    list_load( ).

  ENDMETHOD.

  METHOD notif_close.

    source_get( )->notif_close( EXPORTING notif    = notif
                                IMPORTING is_error = DATA(lv_error)
                                          messages = DATA(lt_message) ).
    IF lv_error = abap_true.
      strip->set_texts( val  = lt_message
                        type = `Error` ).
      RETURN.
    ENDIF.
    strip->set( val  = |Notification { notif } completed.|
                type = `Success` ).
    CLEAR notif.
    list_load( ).

  ENDMETHOD.

  METHOD source_get.

    IF source IS NOT BOUND.
      source = NEW zcerp_cl_pm_notif_source_live( ).
    ENDIF.
    result = source.

  ENDMETHOD.

  METHOD rows_map.

    LOOP AT notifs INTO DATA(ls_notif).
      INSERT VALUE #( notif = ls_notif-notif
                      title = ls_notif-text
                      intro = |{ ls_notif-equipment_text }, { zabaputil_cl_util_util_context=>conv_date_to_string( val    = ls_notif-date
                                                                                                                  format = `DD.MM.YYYY` ) }|
                      info  = priority_text( ls_notif-priority ) &&
                              COND #( WHEN ls_notif-breakdown = abap_true THEN `, breakdown` )
                      state = COND #( WHEN ls_notif-priority = `1` OR ls_notif-priority = `2` THEN `Error`
                                      WHEN ls_notif-priority = `3` THEN `Warning`
                                      ELSE `None` )
                      tasks = COND #( WHEN ls_notif-tasks = 0
                                      THEN COND #( WHEN ls_notif-order IS NOT INITIAL
                                                   THEN |Order { ls_notif-order }|
                                                   ELSE `No tasks` )
                                      ELSE |Tasks: { ls_notif-tasks - ls_notif-tasks_open } of { ls_notif-tasks } completed| ) )
             INTO TABLE result.
    ENDLOOP.

  ENDMETHOD.

  METHOD task_rows_map.

    LOOP AT tasks INTO DATA(ls_task).
      DATA(ls_row) = VALUE ty_s_task_row( key   = ls_task-key
                                          title = ls_task-text
                                          info  = |{ ls_task-kind }, planned { zabaputil_cl_util_util_context=>conv_date_to_string( val    = ls_task-planned
                                                                                                                                    format = `DD.MM.YYYY` ) }| ).
      CASE ls_task-status.
        WHEN zcerp_if_pm_notif_source=>c_task_status-successful.
          ls_row-status = `successful`.
          ls_row-state  = `Success`.
        WHEN zcerp_if_pm_notif_source=>c_task_status-completed.
          ls_row-status      = |completed { zabaputil_cl_util_util_context=>conv_date_to_string( val    = ls_task-done_on
                                                                                                 format = `DD.MM.YYYY` ) } by { ls_task-done_by }|.
          ls_row-state       = `Success`.
          ls_row-can_succeed = abap_true.
        WHEN OTHERS.
          ls_row-status       = `open`.
          ls_row-state        = `Warning`.
          ls_row-can_complete = abap_true.
      ENDCASE.
      INSERT ls_row INTO TABLE result.
    ENDLOOP.

  ENDMETHOD.

  METHOD choices_map.

    INSERT VALUE #( key  = ``
                    text = none ) INTO TABLE result.
    LOOP AT codes INTO DATA(ls_code).
      INSERT VALUE #( key  = ls_code-code
                      text = ls_code-text ) INTO TABLE result.
    ENDLOOP.

  ENDMETHOD.

  METHOD priority_text.

    result = SWITCH #( priority
                       WHEN `1` THEN `Very high`
                       WHEN `2` THEN `High`
                       WHEN `3` THEN `Medium`
                       WHEN `4` THEN `Low`
                       ELSE `no priority` ).

  ENDMETHOD.

ENDCLASS.
