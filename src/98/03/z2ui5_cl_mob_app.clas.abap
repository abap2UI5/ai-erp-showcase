"! <p class="shorttext synchronized" lang="en">Mobile SDK - the app for every process</p>
"!
"! The one abap2UI5 app of every mobile transaction: all processes look the
"! same, a process brings steps and no screen of its own. An application
"! starts it as it is - <em>?app_start=z2ui5_cl_mob_app</em>, which shows the
"! empty host - or, as a rule, through a subclass that names its host and
"! where its data come from (host_create, roundtrip_begin, is_sample,
"! storage_prefix). Start parameters: <em>lgnum</em> the warehouse,
"! <em>module</em> what host_create is asked for, <em>area</em> one business
"! area at once, <em>process</em> one process at once.
"!
"! Two screens:
"! <ul>
"! <li>the start: a tile per business area when the host names its areas
"! (z2ui5_if_mob_areas), then the menu of the processes of the area - a
"! process the user may not work with is shown inactive. Only an area
"! that needs a warehouse asks for its number and for the resource of the
"! worker; a host that names no area starts with the warehouse and the
"! menu of all its processes. The resource the user is logged
"! on to already is preselected; a resource another user is logged on to
"! is taken over only after the worker confirms it</li>
"! <li>the process screen, the same for every process: header line,
"! instruction, one feedback area (a refused scan, a question, what was
"! taken, the result of a posting - each once, with icon and colour), the
"! value the step expects, the scan field, a number pad for a step that
"! takes a quantity only, the result of the last posting or query, and the
"! steps of the work with their state. The footer holds one primary
"! action - Post, or Yes and No while a question is open - and More, with
"! "Cancel work" or, for a process with a resource, "Give back" (the
"! warehouse order goes back to its queue); both ask before they drop
"! what was scanned. Back is the arrow of the header</li>
"! </ul>
"! Function keys: F1 yes, F2 no, F3 back to the menu, F4 post.
"!
"! The device: the worker names it once on the start screen; the name is
"! kept in the storage of the browser and comes back by itself. With the
"! name comes the profile of the device (z2ui5_cl_mob_device): the
"! resource it proposes, and which of these it uses - all of them run in
"! the browser, the server only decides whether they are on:
"! <ul>
"! <li>wake lock - the screen stays on (z2ui5_cl_cci_wake_lock)</li>
"! <li>network status - online, offline and latency in the header; while
"! the device is offline the scans stay on the screen and Post waits for
"! the connection (z2ui5_cl_cci_net_status)</li>
"! <li>speech - the device says the next step and every error, and takes
"! a spoken quantity (z2ui5_cl_cci_speech); off unless the profile switches
"! it on</li>
"! <li>push - new work in the queue of the resource arrives without a
"! refresh (z2ui5_if_mob_inbox, looked for every few seconds), a message
"! of the control station through the push channel of the device
"! (z2ui5:Websocket)</li>
"! <li>scan through the native shell (z2ui5:NativeBridgeScan) where the app
"! runs in one, next to the scan field, and with the camera
"! (z2ui5_cl_cci_barcode_scan), opened by an icon in the scan field. While
"! the step whose turn it is takes a code that identical labels carry
"! (ty_s_step_info-count), the camera counts the labels: the code goes in,
"! and the number of its labels after it as a quantity
"! (z2ui5_cl_mob_feed)</li>
"! <li>text recognition - a button next to the scan field reads printed
"! text with the camera, a meter or a type plate (z2ui5_cl_cci_ocr); the
"! first line a step accepts is taken as if it had been scanned. Off
"! unless the profile switches it on</li>
"! </ul>
"! The name of the device is written into the context of the work, so the
"! log of a posting names it (z2ui5_cl_mob_post_log).
"!
"! Between roundtrips only the work context, warehouse, resource, the id of
"! the process, messages and display lines are kept. Process, flow and scan
"! engine are created anew on every roundtrip - they hold no state.
"!
"! Where the warehouse comes from is the business of the host
"! (z2ui5_if_mob_host): the processes, the resource, the lookup, what the
"! warehouse has set up (verification profile, scan rules), who may work
"! with which process and where the postings are logged - a host of a
"! warehouse without resources has none, and the logon is hidden. The
"! app keeps the one host host_create gave it for the session. Every
"! roundtrip begins with roundtrip_begin, before the host is asked - where
"! an application switches between a system and its sample data.
"!
"! Nothing of it has run on an ABAP system.
CLASS z2ui5_cl_mob_app DEFINITION
  PUBLIC
  CREATE PUBLIC.

  PUBLIC SECTION.
    INTERFACES z2ui5_if_app
      FINAL METHODS main.

    TYPES:
      BEGIN OF ty_s_menu,
        id          TYPE string,
        title       TYPE string,
        description TYPE string,
        " Active or Inactive - a process that needs a resource waits for one
        type        TYPE string,
      END OF ty_s_menu.
    TYPES ty_t_menu TYPE STANDARD TABLE OF ty_s_menu WITH EMPTY KEY.

    TYPES:
      BEGIN OF ty_s_message,
        text TYPE string,
        " None, Success, Warning, Error or Information
        type TYPE string,
      END OF ty_s_message.
    TYPES ty_t_message TYPE STANDARD TABLE OF ty_s_message WITH EMPTY KEY.

    TYPES:
      " a step of the process as the list of the steps shows it
      BEGIN OF ty_s_step_line,
        label     TYPE string,
        " the value taken - initial while the step is open
        value     TYPE string,
        " a check mark, an arrow or an empty circle - and in words
        icon      TYPE string,
        state     TYPE string,
        " Success when done, Information for the current step
        highlight TYPE string,
      END OF ty_s_step_line.
    TYPES ty_t_step_line TYPE STANDARD TABLE OF ty_s_step_line WITH EMPTY KEY.

    TYPES:
      " a finished item of the work
      BEGIN OF ty_s_item_line,
        title TYPE string,
        info  TYPE string,
      END OF ty_s_item_line.
    TYPES ty_t_item_line TYPE STANDARD TABLE OF ty_s_item_line WITH EMPTY KEY.

    TYPES:
      " a line of z2ui5_if_mob_types=>ty_s_display as the list shows it
      BEGIN OF ty_s_line,
        group      TYPE string,
        label      TYPE string,
        " value and unit
        info       TYPE string,
        link_kind  TYPE z2ui5_if_mob_types=>ty_kind,
        link_value TYPE string,
        " Active when the line can be tapped
        type       TYPE string,
      END OF ty_s_line.
    TYPES ty_t_line TYPE STANDARD TABLE OF ty_s_line WITH EMPTY KEY.
    TYPES:
      BEGIN OF ty_s_hint,
        text TYPE string,
      END OF ty_s_hint.
    TYPES ty_t_hint TYPE STANDARD TABLE OF ty_s_hint WITH EMPTY KEY.
    TYPES:
      " what the browser keeps of the device (z2ui5:Storage)
      BEGIN OF ty_s_storage,
        type   TYPE string,
        prefix TYPE string,
        key    TYPE string,
        value  TYPE string,
      END OF ty_s_storage.

    TYPES:
      " an area of the start screen as its tile shows it
      BEGIN OF ty_s_tile,
        id    TYPE string,
        title TYPE string,
        info  TYPE string,
        icon  TYPE string,
      END OF ty_s_tile.
    TYPES ty_t_tile TYPE STANDARD TABLE OF ty_s_tile WITH EMPTY KEY.

    "! @parameter iv_area      | the area to open at once, where the host
    "!                           names its areas (z2ui5_if_mob_areas) - not
    "!                           supplied: the start parameter area, then
    "!                           the tiles
    "! @parameter iv_warehouse | the warehouse number to start with - not
    "!                           supplied: the start parameter lgnum, then
    "!                           what the host proposes
    "! @parameter iv_module    | what host_create is asked for - not
    "!                           supplied: the start parameter module
    "! @parameter iv_process   | the id of the process to open at once, when the
    "!                           warehouse is known - not supplied: the start
    "!                           parameter process, then the menu
    METHODS constructor
      IMPORTING
        iv_warehouse TYPE clike OPTIONAL
        iv_module    TYPE clike OPTIONAL
        iv_process   TYPE clike OPTIONAL
        iv_area      TYPE clike OPTIONAL.

    " ONLY bound data here - every attribute is serialized every roundtrip
    DATA warehouse       TYPE string.
    " the tiles of the start screen - empty: the host names no areas
    DATA t_area          TYPE ty_t_tile.
    " the warehouse works with resources: a host without them hides the logon
    DATA has_resource    TYPE abap_bool.
    DATA resource_scan   TYPE string.
    DATA resource_state  TYPE string.
    DATA resource_status TYPE string.
    " the open question whether to take over a resource of another user
    DATA resource_question TYPE string.
    DATA logged_on       TYPE abap_bool.
    DATA t_menu          TYPE ty_t_menu.
    DATA menu_info       TYPE string.
    DATA title           TYPE string.
    DATA header          TYPE string.
    DATA instruction     TYPE string.
    DATA scan            TYPE string.
    DATA scan_state      TYPE string.
    DATA keyboard        TYPE abap_bool.
    DATA question_open   TYPE abap_bool.
    DATA can_post        TYPE abap_bool.
    " the process works on a resource: Give back instead of Cancel work
    DATA needs_resource  TYPE abap_bool.
    " the steps of the work: done, current, open
    DATA t_step_line     TYPE ty_t_step_line.
    " the value the current step expects, with what it is
    DATA proposal_label  TYPE string.
    DATA proposal_value  TYPE string.
    " the finished items of a work of several: a count and the last one,
    " the whole list on demand
    DATA items_info      TYPE string.
    DATA t_item_line     TYPE ty_t_item_line.
    " the current step takes a quantity only: the number pad is shown
    DATA quantity_pad    TYPE abap_bool.
    " what the empty scan field says: scan, or enter the quantity
    DATA scan_placeholder TYPE string.
    " the one feedback area of the process screen: the refusal, the
    " question, what was taken, the result of the posting
    DATA t_message       TYPE ty_t_message.
    " the lines of the last posting or query, and the first group large
    DATA t_line          TYPE ty_t_line.
    DATA result_title    TYPE string.
    " the lines are shown under their groups - not where the only group is
    " the title already: a list grouped by nothing has an empty header line
    DATA result_grouped  TYPE abap_bool.
    " what the host says about itself - both initial on a system
    DATA host_label      TYPE string.
    DATA t_hint          TYPE ty_t_hint.
    " the device: its name as the browser keeps it, what its profile says
    DATA device          TYPE string.
    DATA device_info     TYPE string.
    DATA s_storage       TYPE ty_s_storage.
    " what NetworkStatus measures in the browser
    DATA net_status      TYPE string.
    DATA net_latency     TYPE i.
    DATA net_quality     TYPE i.
    " what Speech says, hears and can
    DATA speak_text      TYPE string.
    DATA speak_trigger   TYPE i.
    DATA listen          TYPE abap_bool.
    DATA heard           TYPE string.
    DATA speech_status   TYPE string.
    DATA can_listen      TYPE abap_bool.
    " the scan of the native shell and the codes of the camera
    DATA native_code     TYPE string.
    DATA t_code          TYPE z2ui5_cl_cci_barcode_scan=>ty_t_code.
    " what the camera collects now: every code once, or the labels counted
    DATA camera_mode     TYPE string.
    " the text the text recognition read in a picture
    DATA ocr_text        TYPE string.
    " a message of the push channel, and how news reaches the device
    DATA push_message    TYPE string.
    DATA push_info       TYPE string.

  PROTECTED SECTION.
    "! The first thing of every roundtrip, before the host is asked - where an
    "! application tells its backend whether it reads a system or its sample
    "! data. By default nothing.
    "! @parameter client   | the client of the roundtrip
    "! @parameter iv_first | the app starts (check_on_init)
    METHODS roundtrip_begin
      IMPORTING
        client   TYPE REF TO z2ui5_if_client ##NEEDED
        iv_first TYPE abap_bool ##NEEDED
      RETURNING VALUE(handled) TYPE abap_bool.

    "! The app works on sample data: the header says so where the host does
    "! not, and the network status pings no system. By default no.
    METHODS is_sample
      RETURNING
        VALUE(result) TYPE abap_bool.

    "! The host of the session.
    "! @parameter iv_module | the module of the constructor, else the start
    "!                        parameter module - may be initial
    "! @parameter result    | always bound - by default the empty host
    METHODS host_create
      IMPORTING
        iv_module     TYPE clike ##NEEDED
      RETURNING
        VALUE(result) TYPE REF TO z2ui5_if_mob_host.

    "! The prefix the browser keeps the name of the device under
    METHODS storage_prefix
      RETURNING
        VALUE(result) TYPE string.

    CONSTANTS:
      BEGIN OF c_screen,
        " the tiles of the areas - only where the host names its areas
        areas   TYPE string VALUE `AREAS`,
        menu    TYPE string VALUE `MENU`,
        process TYPE string VALUE `PROCESS`,
      END OF c_screen.

    DATA client        TYPE REF TO z2ui5_if_client.
    DATA mv_screen     TYPE string.
    DATA mv_pad_default TYPE string.
    DATA mv_entry_screen TYPE string.
    DATA mv_resource   TYPE string.
    " the resource the open take-over question is about
    DATA mv_takeover   TYPE string.
    DATA mv_process_id TYPE string.
    DATA ms_context    TYPE z2ui5_if_mob_types=>ty_s_context.
    " as the constructor got them
    DATA mv_module     TYPE string.
    DATA mv_start_warehouse TYPE string.
    DATA mv_start_process   TYPE string.
    DATA mv_start_area      TYPE string.
    " the area whose menu is shown - initial: the host names no areas, or
    " none is chosen yet
    DATA mv_area            TYPE string.
    " where the warehouse comes from - kept for the session
    DATA mo_host       TYPE REF TO z2ui5_if_mob_host.

    " where the browser keeps the name of the device (with storage_prefix)
    CONSTANTS c_storage_key    TYPE string VALUE `device`.
    " the ICF service the network status pings on a system
    CONSTANTS c_ping_url       TYPE string VALUE `/sap/public/ping`.

    " an action that throws work away and waits for its yes: CANCEL or
    " GIVE_BACK - initial: none
    DATA mv_confirm      TYPE string.

    " the profile of the device
    DATA ms_device       TYPE z2ui5_if_mob_types=>ty_s_device.
    " the browser answered whether it knows the device - Storage is not
    " rendered again
    DATA mv_device_known TYPE abap_bool.
    " the notices shown already (ids)
    DATA mt_notice_seen  TYPE string_table.
    " the look for new work runs, with that interval in seconds
    DATA mv_push_armed   TYPE i.
    " the push channel failed - the device only looks for new work
    DATA mv_push_failed  TYPE abap_bool.
    " what the device said last
    DATA mv_spoken       TYPE string.
    " the device failed to speak once - it is not told again
    DATA mv_speech_failed TYPE abap_bool.
    " the menu was built in this roundtrip already - the view of the menu
    " does not build it twice
    DATA mv_menu_fresh   TYPE abap_bool.
    " where each area has a host of its own, the warehouse belongs to the
    " area: what was entered in an area the worker left
    TYPES:
      BEGIN OF ty_s_area_warehouse,
        area      TYPE string,
        warehouse TYPE string,
      END OF ty_s_area_warehouse.
    DATA mt_area_warehouse TYPE STANDARD TABLE OF ty_s_area_warehouse WITH EMPTY KEY.

    METHODS view_display.
    METHODS view_device_header IMPORTING page TYPE REF TO z2ui5_cl_ui5_view_builder.
    METHODS view_header
      IMPORTING page TYPE REF TO z2ui5_cl_ui5_view_builder caption TYPE string back TYPE string.
    METHODS view_body
      IMPORTING page TYPE REF TO z2ui5_cl_ui5_view_builder
      RETURNING VALUE(result) TYPE REF TO z2ui5_cl_ui5_view_builder.
    METHODS view_menu.
    METHODS view_process.
    METHODS keys_set
      IMPORTING
        iv_on TYPE abap_bool.
    METHODS on_event.
    METHODS model_init.

  PRIVATE SECTION.

    " the objects of one roundtrip - created anew every time, never kept
    TYPES:
      BEGIN OF ty_s_run,
        process TYPE REF TO z2ui5_if_mob_process,
        s_info  TYPE z2ui5_if_mob_types=>ty_s_process_info,
        flow    TYPE REF TO z2ui5_cl_mob_flow,
        exit    TYPE REF TO z2ui5_cl_mob_exit,
      END OF ty_s_run.

    METHODS run_get
      RETURNING
        VALUE(result) TYPE ty_s_run
      RAISING
        z2ui5_cx_mob_error.

    " the host of the session as host_create gave it - the system when
    " none was set yet
    METHODS host_root
      RETURNING
        VALUE(result) TYPE REF TO z2ui5_if_mob_host.

    " the host of the area whose menu is shown, where the host of the
    " session brings one per area (z2ui5_if_mob_area_host) - else the host
    " of the session
    METHODS host
      RETURNING
        VALUE(result) TYPE REF TO z2ui5_if_mob_host.

    " the registry of this roundtrip, with the processes the host names
    "! @parameter iv_root | the processes of the host of the session - every
    "!                      area - not those of the current area
    METHODS registry
      IMPORTING
        iv_root       TYPE abap_bool DEFAULT abap_false
      RETURNING
        VALUE(result) TYPE REF TO z2ui5_cl_mob_registry.

    " which of the processes of the menu the user may work with - one call
    " where the host answers for all of them (z2ui5_if_mob_allowed)
    METHODS allowed_get
      IMPORTING
        it_process    TYPE string_table
      RETURNING
        VALUE(result) TYPE string_table.

    METHODS menu_refresh.
    METHODS menu_show.

    " the areas the host names - empty: it names none
    METHODS host_areas
      RETURNING
        VALUE(result) TYPE z2ui5_if_mob_types=>ty_t_area.

    " the area whose menu is shown. A host without areas: one that needs a
    " warehouse, as every process did before there were areas
    METHODS area_current
      RETURNING
        VALUE(result) TYPE z2ui5_if_mob_types=>ty_s_area.

    " the warehouse the work is done in - initial in an area without one
    METHODS work_warehouse
      RETURNING
        VALUE(result) TYPE string.

    METHODS on_area
      IMPORTING
        iv_id TYPE string.
    METHODS on_warehouse.
    METHODS on_resource.
    METHODS on_takeover
      IMPORTING
        iv_yes TYPE abap_bool.
    METHODS on_logoff.
    METHODS on_process
      IMPORTING
        iv_id TYPE string.
    "! @parameter iv_raw  | the scan as it arrived
    "! @parameter iv_kind | the value is known to be of this kind (a tapped
    "!                      display line) - parse and lookup are skipped
    METHODS on_scan
      IMPORTING
        iv_raw  TYPE string
        iv_kind TYPE z2ui5_if_mob_types=>ty_kind OPTIONAL.
    METHODS on_link
      IMPORTING
        iv_kind  TYPE string
        iv_value TYPE string.
    METHODS on_answer
      IMPORTING
        iv_yes TYPE abap_bool.
    METHODS on_post.
    "! @parameter iv_confirmed | the worker said yes to dropping what was
    "!                          collected
    METHODS on_cancel
      IMPORTING
        iv_confirmed TYPE abap_bool OPTIONAL.
    METHODS on_give_back
      IMPORTING
        iv_confirmed TYPE abap_bool OPTIONAL.
    " a key of the number pad: a digit, the decimal point, DEL or OK
    METHODS on_pad
      IMPORTING
        iv_key TYPE string.
    " whether the work holds something the worker would lose - asks first
    " and returns abap_true while the answer is open
    METHODS confirm_drop
      IMPORTING
        iv_action     TYPE string
        iv_confirmed  TYPE abap_bool
      RETURNING
        VALUE(result) TYPE abap_bool.
    " the number pad under the scan field
    METHODS view_pad
      IMPORTING
        box TYPE REF TO z2ui5_cl_ui5_view_builder.

    " logs the user on to a resource; the result as a message
    METHODS resource_logon
      IMPORTING
        iv_resource TYPE string
        iv_force    TYPE abap_bool.

    " the resource the user is logged on to, as the host has it: resource,
    " status line and menu are set from it
    METHODS resource_refresh.

    " posts the finished work: customer exit, posting, next work
    METHODS post_run
      IMPORTING
        is_run TYPE ty_s_run
      RAISING
        z2ui5_cx_mob_error.

    " a new piece of work; no work: back to the menu with the reason
    METHODS work_start
      IMPORTING
        is_run        TYPE ty_s_run
      RETURNING
        VALUE(result) TYPE abap_bool.

    " header, instruction, values and actions from the context
    METHODS process_refresh
      IMPORTING
        is_run TYPE ty_s_run
      RAISING
        z2ui5_cx_mob_error.

    METHODS flow_result_show
      IMPORTING
        is_result TYPE z2ui5_if_mob_types=>ty_s_flow_result.

    " shows the result of a scan or an answer; a finished query is run
    METHODS flow_result_apply
      IMPORTING
        is_run    TYPE ty_s_run
        is_result TYPE z2ui5_if_mob_types=>ty_s_flow_result
      RAISING
        z2ui5_cx_mob_error.

    METHODS lines_set
      IMPORTING
        it_display TYPE z2ui5_if_mob_types=>ty_t_display.

    METHODS message_set
      IMPORTING
        iv_text TYPE clike
        iv_type TYPE string DEFAULT `Information`.

    METHODS message_add
      IMPORTING
        iv_text TYPE clike
        iv_type TYPE string DEFAULT `Information`.

    " the profile of the device, after its name or the warehouse changed
    METHODS device_apply.
    METHODS on_device_restored.
    METHODS on_device_save.

    METHODS view_device_controls
      IMPORTING
        box TYPE REF TO z2ui5_cl_ui5_view_builder.

    " new work and messages: what the inbox of the host has
    METHODS inbox_check.
    "! @parameter iv_index | the position in the messages - several notices
    "!                       keep their order; only the first is said aloud
    "!                       and shown as a toast
    METHODS notice_show
      IMPORTING
        is_notice TYPE z2ui5_if_mob_types=>ty_s_notice
        iv_index  TYPE i DEFAULT 1.
    " starts or stops the look for new work, as profile and logon say
    METHODS push_arm.

    " says a text aloud - only where the profile switched speech on
    METHODS speak
      IMPORTING
        iv_text TYPE clike.
    " says the error of this roundtrip, else the instruction once it changed
    METHODS speech_update.
    " a spoken quantity, taken like a scanned one
    METHODS on_heard.

    METHODS on_camera.
    " the text of a picture, taken like a scan
    METHODS on_ocr.
    "! Feeds entries into the scan field, one after the other.
    "! @parameter iv_first | stop at the first entry that is not refused
    METHODS feed
      IMPORTING
        it_entry TYPE z2ui5_cl_mob_feed=>ty_t_entry
        iv_first TYPE abap_bool DEFAULT abap_false
      RETURNING
        VALUE(result) TYPE abap_bool.

ENDCLASS.


CLASS z2ui5_cl_mob_app IMPLEMENTATION.

  METHOD z2ui5_if_app~main.

    IF roundtrip_begin( client = client iv_first = client->check_on_init( ) ) = abap_true.
      RETURN.
    ENDIF.
    CLEAR mv_menu_fresh.

    " the authorization is checked per process: the host says which of them
    " the user may work with (z2ui5_if_mob_host->is_allowed)
    me->client = client.
    IF client->check_on_init( ).
      " a scanner is held in the hand: the touch size of the controls (48 px),
      " not the compact desktop size the page starts with. The literal is
      " z2ui5_if_client=>cs_event-set_content_density of abap2UI5 after
      " v1.152.0 - an older frontend ignores the unknown action
      " abap2ui5lint-disable-next-line unknown-frontend-action -- in abap2UI5 after v1.152.0
      client->follow_up_action( val   = `SET_CONTENT_DENSITY`
                                t_arg = VALUE #( ( `cozy` ) ) ).
      model_init( ).
      mv_entry_screen = mv_screen.
      view_display( ).
    ELSEIF client->check_on_navigated( ).
      " a navigation ended the look for new work
      CLEAR mv_push_armed.
      view_display( ).
    ELSEIF client->check_on_event( ).
      DATA(event) = client->get_event( ).
      IF ( event = `AREAS` AND mv_screen = c_screen-menu AND mv_entry_screen <> c_screen-areas )
          OR ( event = `BACK` AND mv_screen = c_screen-process AND mv_entry_screen = c_screen-process )
          OR ( event = `LEAVE_SCANNER` AND mv_screen <> c_screen-process ).
        IF client->check_app_prev_stack( ).
          keys_set( abap_false ).
          client->nav_app_leave( ).
          RETURN.
        ENDIF.
      ENDIF.
      on_event( ).
    ENDIF.
    push_arm( ).

  ENDMETHOD.

  METHOD view_display.

    CASE mv_screen.
      WHEN c_screen-process.
        view_process( ).
      WHEN OTHERS.
        view_menu( ).
    ENDCASE.

  ENDMETHOD.

  METHOD view_header.
    page->a( n = `title` v = caption ).
    IF back IS NOT INITIAL.
      page->a( n = `showNavButton` v = `true` )->a( n = `navButtonPress` v = back ).
    ENDIF.
    view_device_header( page->ele( `headerContent` ) ).
  ENDMETHOD.

  METHOD view_body.
    result = page->ele( `VBox` )->a( n = `class` v = `sapUiSmallMargin` ).
  ENDMETHOD.

  METHOD view_menu.

    IF mv_menu_fresh = abap_false.
      menu_refresh( ).
    ENDIF.
    keys_set( abap_false ).

    DATA(view) = z2ui5_cl_ui5_view_builder=>factory(
        )->ele( n = `View` ns = `mvc`
            )->a( n = `xmlns`        v = `sap.m`
            )->a( n = `xmlns:core` v = `sap.ui.core`
            )->a( n = `xmlns:mvc`    v = `sap.ui.core.mvc`
            )->a( n = `xmlns:z2ui5`  v = `z2ui5.cc`
            )->a( n = `displayBlock` v = `true`
            )->a( n = `height`       v = `100%` ).
    z2ui5_cl_cci=>xmlns( view ).

    " three start screens in one: the tiles of the areas, the menu of one
    " area, and - for a host that names no areas - the one menu that asks
    " for the warehouse
    DATA(ls_area)      = area_current( ).
    DATA(lv_tiles)     = xsdbool( mv_screen = c_screen-areas ).
    DATA(lv_area_menu) = xsdbool( lv_tiles = abap_false AND mv_area IS NOT INITIAL ).
    DATA(lv_warehouse) = xsdbool( lv_tiles = abap_false AND ls_area-needs_warehouse = abap_true ).

    DATA(lv_title) = COND string( WHEN lv_tiles = abap_true     THEN `Start`
                                  WHEN lv_area_menu = abap_true THEN ls_area-title
                                  ELSE `Warehouse` ).
    IF ms_device-device IS NOT INITIAL.
      lv_title = |{ lv_title } - { ms_device-device }|.
    ENDIF.
    DATA(page) = view->ele( `Page` )->a( n = `class` v = `erpPage erpWork` ).
    view_header( page = page caption = lv_title
        back = COND #( WHEN lv_area_menu = abap_true THEN client->_event( `AREAS` )
                       WHEN client->check_app_prev_stack( ) = abap_true THEN client->_event( `LEAVE_SCANNER` ) ) ).

    DATA(box) = view_body( page ).

    " only a host on the sample data, or without a warehouse, says
    " something about itself
    box->tag( `MessageStrip`
        )->a( n = `text`     v = client->_bind( host_label )
        )->a( n = `showIcon` v = `true`
        )->a( n = `visible`  v = |\{= !!$\{{ client->_bind_path( host_label ) }\} \}|
        )->a( n = `class`    v = `sapUiTinyMarginBottom` ).

    " one tile per area - only an area that works in a warehouse asks
    " for its number, in its menu
    IF lv_tiles = abap_true.
      box->ele( `FlexBox`
          )->a( n = `wrap`  v = `Wrap`
          )->a( n = `items` v = client->_bind( t_area )
          )->ele( `items`
              )->ele( `GenericTile`
                  )->a( n = `header`    v = `{TITLE}`
                  )->a( n = `subheader` v = `{INFO}`
                  )->a( n = `class`     v = `sapUiTinyMarginEnd sapUiTinyMarginBottom`
                  )->a( n = `press`     v = client->_event( val = `AREA` arg = `${ID}` )
                  )->ele( `TileContent`
                      )->tag( `ImageContent`
                          )->a( n = `src` v = `{ICON}` ).
    ENDIF.

    IF lv_warehouse = abap_true.
      box->tag( `Label`
          )->a( n = `text` v = `Warehouse number`
          )->tag( `Input`
              )->a( n = `value`  v = client->_bind( warehouse )
              )->a( n = `submit` v = client->_event( `WAREHOUSE` ) ).
    ENDIF.

    " the name of the device - the browser keeps it, the profile follows
    " it. Asked on the first screen, not again in the menu of an area
    IF lv_area_menu = abap_false.
      box->tag( `Label`
          )->a( n = `text` v = `Device` ).
      box->ele( `HBox`
          )->a( n = `alignItems` v = `Center`
          )->tag( `Input`
              )->a( n = `value`       v = client->_bind( device )
              )->a( n = `placeholder` v = `Name of this device, e.g. SCANNER-01`
              )->a( n = `submit`      v = client->_event( `DEVICE_SAVE` )
          )->tag( `Button`
              )->a( n = `text`  v = `Save`
              )->a( n = `icon`  v = `sap-icon://save`
              )->a( n = `press` v = client->_event( `DEVICE_SAVE` )
              )->a( n = `class` v = `sapUiTinyMarginBegin` ).
      box->tag( `Text`
          )->a( n = `text`  v = client->_bind( device_info )
          )->a( n = `class` v = `sapUiTinyMarginBottom` ).
      IF mv_device_known = abap_false.
        " asks the browser once for the name it keeps
        box->tag( n = `Storage` ns = `z2ui5`
            )->a( n = `type`     v = `local`
            )->a( n = `prefix`   v = storage_prefix( )
            )->a( n = `key`      v = c_storage_key
            )->a( n = `value`    v = client->_bind( device )
            )->a( n = `finished` v = client->_event( `DEVICE_RESTORED` ) ).
      ENDIF.
    ENDIF.

    " the logon to a resource - only where the warehouse works with them
    DATA(resource_box) = box->ele( `VBox`
        )->a( n = `visible` v = COND #( WHEN lv_warehouse = abap_true
                                        THEN client->_bind( has_resource )
                                        ELSE `false` ) ).

    resource_box->tag( `Label`
        )->a( n = `text` v = `Resource` ).

    z2ui5_cl_cci_scan_input=>render(
        view               = resource_box
        id                 = `RESOURCE`
        value              = client->_bind( resource_scan )
        valuestate         = client->_bind( resource_state )
        placeholder        = `Scan the resource, then Enter`
        uppercase          = `true`
        keepfocus          = `true`
        selectonfocus      = `true`
        beeponerror        = `true`
        vibrateonerror     = `true`
        keyboard           = client->_bind( keyboard )
        showkeyboardtoggle = `true`
        submit             = client->_event( `RESOURCE` ) ).

    resource_box->tag( `Text`
        )->a( n = `text` v = client->_bind( resource_status ) ).
    resource_box->tag( `Text`
        )->a( n = `text`    v = client->_bind( push_info )
        )->a( n = `visible` v = |\{= !!$\{{ client->_bind_path( push_info ) }\} \}| ).

    resource_box->ele( `HBox`
        )->tag( `Button`
            )->a( n = `text`  v = `Log on`
            )->a( n = `icon`  v = `sap-icon://visits`
            )->a( n = `press` v = client->_event( `RESOURCE` )
        )->tag( `Button`
            )->a( n = `text`    v = `Log off`
            )->a( n = `icon`    v = `sap-icon://log`
            )->a( n = `enabled` v = client->_bind( logged_on )
            )->a( n = `class`   v = `sapUiTinyMarginBegin`
            )->a( n = `press`   v = client->_event( `LOGOFF` ) ).

    resource_box->ele( `VBox`
        )->a( n = `visible` v = |\{= !!$\{{ client->_bind_path( resource_question ) }\} \}|
        )->tag( `MessageStrip`
            )->a( n = `text` v = client->_bind( resource_question )
            )->a( n = `type` v = `Warning`
        )->ele( `HBox`
            )->tag( `Button`
                )->a( n = `text`  v = `Yes`
                )->a( n = `type`  v = `Accept`
                )->a( n = `press` v = client->_event( `TAKEOVER_YES` )
            )->tag( `Button`
                )->a( n = `text`  v = `No`
                )->a( n = `type`  v = `Reject`
                )->a( n = `class` v = `sapUiTinyMarginBegin`
                )->a( n = `press` v = client->_event( `TAKEOVER_NO` ) ).

    box->tag( `MessageStrip`
        )->a( n = `text`    v = client->_bind( menu_info )
        )->a( n = `type`    v = `Warning`
        )->a( n = `visible` v = |\{= !!$\{{ client->_bind_path( menu_info ) }\} \}| ).

    box->ele( `List`
        )->a( n = `items`      v = client->_bind( t_message )
        )->a( n = `showNoData` v = `false`
        )->ele( `items`
            )->tag( `StandardListItem`
                )->a( n = `title`     v = `{TEXT}`
                )->a( n = `highlight` v = `{TYPE}`
                )->a( n = `wrapping`  v = `true` ).

    IF lv_tiles = abap_false.
      box->ele( `List`
          )->a( n = `class` v = `erpMobileMenu`
          )->a( n = `headerText` v = `Processes`
          )->a( n = `noDataText` v = `No process available`
          )->a( n = `items`      v = client->_bind( t_menu )
          )->ele( `items`
              )->tag( `StandardListItem`
                  )->a( n = `title`       v = `{TITLE}`
                  )->a( n = `icon` v = `sap-icon://bar-code`
                  )->a( n = `wrapping` v = `true`
                  )->a( n = `description` v = `{DESCRIPTION}`
                  )->a( n = `type`        v = `{TYPE}`
                  )->a( n = `press`       v = client->_event( val = `PROCESS` arg = `${ID}` ) ).

      " a host whose warehouse has no labels to scan names what there is
      box->ele( `List`
          )->a( n = `headerText` v = `What there is to scan`
          )->a( n = `items`      v = client->_bind( t_hint )
          )->a( n = `showNoData` v = `false`
          )->a( n = `visible`    v = |\{= !!$\{{ client->_bind_path( host_label ) }\} && $\{{ client->_bind_path( t_hint ) }\}.length > 0 \}|
          )->a( n = `class`      v = `sapUiSmallMarginTop`
          )->ele( `items`
              )->tag( `StandardListItem`
                  )->a( n = `title`    v = `{TEXT}`
                  )->a( n = `wrapping` v = `true` ).
    ENDIF.

    view_device_controls( box ).

    client->view_display( view->stringify( ) ).

  ENDMETHOD.

  METHOD view_process.

    keys_set( abap_true ).

    DATA(view) = z2ui5_cl_ui5_view_builder=>factory(
        )->ele( n = `View` ns = `mvc`
            )->a( n = `xmlns`        v = `sap.m`
            )->a( n = `xmlns:core` v = `sap.ui.core`
            )->a( n = `xmlns:mvc`    v = `sap.ui.core.mvc`
            )->a( n = `xmlns:z2ui5`  v = `z2ui5.cc`
            )->a( n = `displayBlock` v = `true`
            )->a( n = `height`       v = `100%` ).
    z2ui5_cl_cci=>xmlns( view ).

    DATA(page) = view->ele( `Page` )->a( n = `class` v = `erpPage erpWork` ).
    view_header( page = page caption = client->_bind( title ) back = client->_event( `BACK` ) ).

    DATA(box) = view_body( page ).

    IF ms_device-network = abap_true.
      " decided in the browser, without a roundtrip: offline nothing could
      " reach the server - the scans stay where they are
      box->tag( `MessageStrip`
          )->a( n = `text`     v = `No connection to the server. What you scanned stays on the screen - post once the connection is back.`
          )->a( n = `type`     v = `Warning`
          )->a( n = `showIcon` v = `true`
          )->a( n = `class`    v = `sapUiSmallMarginBottom`
          )->a( n = `visible`  v = |\{= $\{{ client->_bind_path( net_status ) }\} === 'offline' \|\| $\{{ client->_bind_path( net_status ) }\} === 'unreachable' \}| ).
    ENDIF.

    box->tag( `Text`
        )->a( n = `text`    v = client->_bind( header )
        )->a( n = `visible` v = |\{= !!$\{{ client->_bind_path( header ) }\} \}|
        )->tag( `Title`
            )->a( n = `text`       v = client->_bind( instruction )
            )->a( n = `titleStyle` v = `H3`
            )->a( n = `wrapping`   v = `true`
            )->a( n = `class`      v = `sapUiSmallMarginTopBottom` ).

    " the one place the screen answers: a refusal, a question, what was
    " taken, the result of a posting - each once, with icon and colour,
    " directly under the instruction. The scan field keeps the focus: the
    " next good scan is the acknowledgement
    box->ele( `VBox`
        )->a( n = `items` v = client->_bind( t_message )
        )->ele( `items`
            )->tag( `MessageStrip`
                )->a( n = `text`     v = `{TEXT}`
                )->a( n = `type`     v = `{TYPE}`
                )->a( n = `showIcon` v = `true`
                )->a( n = `class`    v = `sapUiTinyMarginBottom` ).

    " the value the step expects, large, before it is scanned
    box->ele( `VBox`
        )->a( n = `visible` v = |\{= !!$\{{ client->_bind_path( proposal_value ) }\} \}|
        )->a( n = `class`   v = `sapUiTinyMarginBottom`
        )->tag( `Label`
            )->a( n = `text` v = client->_bind( proposal_label )
        )->tag( `Title`
            )->a( n = `text`       v = client->_bind( proposal_value )
            )->a( n = `titleStyle` v = `H1` ).

    z2ui5_cl_cci_scan_input=>render(
        view                  = box
        id                    = `SCAN`
        value                 = client->_bind( scan )
        valuestate            = client->_bind( scan_state )
        showvaluestatemessage = `false`
        placeholder           = client->_bind( scan_placeholder )
        keepfocus             = `true`
        selectonfocus         = `true`
        beeponerror           = `true`
        beeponsuccess         = `true`
        vibrateonerror        = `true`
        keyboard              = client->_bind( keyboard )
        showkeyboardtoggle    = `true`
        showcamerabutton      = COND #( WHEN ms_device-camera_scan = abap_true THEN `true` )
        camerafor             = `CAMERA`
        submit                = client->_event( `SCAN` ) ).

    " the camera: an icon in the scan field, next to the keyboard icon - the
    " scanner draws no button, the icon opens its dialog
    IF ms_device-camera_scan = abap_true.
      z2ui5_cl_cci_barcode_scan=>render(
          view    = box
          id      = `CAMERA`
          visible = `false`
          mode    = client->_bind( camera_mode )
          codes   = client->_bind( t_code )
          scanned = client->_event( `CAMERA` )
          error   = client->_event( val = `CAMERA_ERROR`
                                    arg = `${$parameters>/message}` ) ).
    ENDIF.

    " other ways to the same scan: the scanner of the native shell (shown
    " only inside the shell), a spoken quantity, a text read in a picture
    IF ms_device-native_scan = abap_true OR ms_device-speech_in = abap_true OR ms_device-ocr = abap_true.
      DATA(scan_bar) = box->ele( `HBox`
          )->a( n = `alignItems` v = `Center`
          )->a( n = `class`      v = `sapUiTinyMarginTop` ).
      IF ms_device-native_scan = abap_true.
        scan_bar->tag( n = `NativeBridgeScan` ns = `z2ui5`
            )->a( n = `value`   v = client->_bind( native_code )
            )->a( n = `text`    v = `Device scanner`
            )->a( n = `OnScan`  v = client->_event( `NATIVE` )
            )->a( n = `OnError` v = client->_event( val = `NATIVE_ERROR`
                                                    arg = `${$parameters>/message}` ) ).
      ENDIF.
      IF ms_device-speech_in = abap_true.
        scan_bar->tag( `Button`
            )->a( n = `text`    v = `Say a quantity`
            )->a( n = `icon`    v = `sap-icon://microphone`
            )->a( n = `visible` v = client->_bind( can_listen )
            )->a( n = `press`   v = client->_event( `LISTEN` )
            )->a( n = `class`   v = `sapUiTinyMarginBegin` ).
      ENDIF.
      IF ms_device-ocr = abap_true.
        z2ui5_cl_cci_ocr=>render( view       = scan_bar
                                  value      = client->_bind( ocr_text )
                                  capture    = z2ui5_cl_cci_ocr=>cs_capture-back_camera
                                  text       = `Read text`
                                  icon       = `sap-icon://document-text`
                                  recognized = client->_event( `OCR` )
                                  error      = client->_event( val = `OCR_ERROR`
                                                               arg = `${$parameters>/message}` ) ).
      ENDIF.
    ENDIF.

    view_pad( box ).

    " Show the separate result heading only for a list without group headers.
    box->tag( `Title`
        )->a( n = `text`       v = client->_bind( result_title )
        )->a( n = `titleStyle` v = `H4`
        )->a( n = `wrapping`   v = `true`
        )->a( n = `visible`    v = |\{= !!$\{{ client->_bind_path( result_title ) }\} && !$\{{ client->_bind_path( result_grouped ) }\} \}|
        )->a( n = `class`      v = `sapUiSmallMarginTop erpScanResult` ).
    " twice, and one of them shown: under their groups where there are
    " several, plain where the only group is the title above - a list that
    " is grouped by an empty name draws an empty header line
    box->ele( `List`
        )->a( n = `showNoData` v = `false`
        )->a( n = `visible`    v = |\{= $\{{ client->_bind_path( t_line ) }\}.length > 0 && !!$\{{ client->_bind_path( result_grouped ) }\} \}|
        )->a( n = `items`      v = |\{ path: '{ client->_bind_path( t_line ) }', sorter: \{ path: 'GROUP', group: true \} \}|
        )->ele( `items`
            )->tag( `StandardListItem`
                )->a( n = `wrapping` v = `true`
                )->a( n = `title` v = `{LABEL}`
                )->a( n = `info`  v = `{INFO}`
                )->a( n = `type`  v = `{= ${TYPE} || 'Inactive' }`
                )->a( n = `press` v = client->_event( val = `LINK` t_arg = VALUE #( ( `${LINK_KIND}` ) ( `${LINK_VALUE}` ) ) ) ).
    box->ele( `List`
        )->a( n = `showNoData` v = `false`
        )->a( n = `visible`    v = |\{= $\{{ client->_bind_path( t_line ) }\}.length > 0 && !$\{{ client->_bind_path( result_grouped ) }\} \}|
        )->a( n = `items`      v = client->_bind( t_line )
        )->ele( `items`
            )->tag( `StandardListItem`
                )->a( n = `wrapping` v = `true`
                )->a( n = `title` v = `{LABEL}`
                )->a( n = `info`  v = `{INFO}`
                )->a( n = `type`  v = `{= ${TYPE} || 'Inactive' }`
                )->a( n = `press` v = client->_event( val = `LINK` t_arg = VALUE #( ( `${LINK_KIND}` ) ( `${LINK_VALUE}` ) ) ) ).

    " the steps of the work with their state - a check mark and the value
    " for a done one - in place of a list of technical names
    box->ele( `List`
        )->a( n = `headerText` v = `Steps`
        )->a( n = `showNoData` v = `false`
        )->a( n = `visible`    v = |\{= $\{{ client->_bind_path( t_step_line ) }\}.length > 0 \}|
        )->a( n = `class`      v = `sapUiSmallMarginTop`
        )->a( n = `items`      v = client->_bind( t_step_line )
        )->ele( `items`
            )->tag( `StandardListItem`
                )->a( n = `title`         v = `{LABEL}`
                )->a( n = `description`   v = `{STATE}`
                )->a( n = `info`          v = `{VALUE}`
                )->a( n = `icon`          v = `{ICON}`
                )->a( n = `highlight`     v = `{HIGHLIGHT}`
                )->a( n = `infoState`     v = `Success` ).

    " the finished items: the count and the last one, the list on demand
    box->ele( `Panel`
        )->a( n = `headerText` v = client->_bind( items_info )
        )->a( n = `expandable` v = `true`
        )->a( n = `expanded`   v = `false`
        )->a( n = `visible`    v = |\{= $\{{ client->_bind_path( t_item_line ) }\}.length > 0 \}|
        )->a( n = `class`      v = `sapUiSmallMarginTop`
        )->ele( `List`
            )->a( n = `showNoData` v = `false`
            )->a( n = `items`      v = client->_bind( t_item_line )
            )->ele( `items`
                )->tag( `StandardListItem`
                    )->a( n = `title` v = `{TITLE}`
                    )->a( n = `info`  v = `{INFO}` ).

    " one primary action, as wide as the screen: Post, or Yes and No while
    " a question is open. Back is the arrow of the header (F3); what throws
    " work away is behind More, far from it, and asks first
    DATA(bar) = page->ele( `footer`
        )->ele( `Toolbar` ).
    bar->ele( `MenuButton`
        )->a( n = `text`    v = `More`
        )->a( n = `icon`    v = `sap-icon://overflow`
        )->a( n = `tooltip` v = `More actions`
        )->ele( `menu`
            )->ele( `Menu`
                )->ele( `items`
                    )->tag( `MenuItem`
                        )->a( n = `text`    v = `Cancel work`
                        )->a( n = `icon`    v = `sap-icon://delete`
                        )->a( n = `visible` v = |\{= !$\{{ client->_bind_path( needs_resource ) }\} \}|
                        )->a( n = `press`   v = client->_event( `CANCEL` )
                    )->tag( `MenuItem`
                        )->a( n = `text`    v = `Give back`
                        )->a( n = `icon`    v = `sap-icon://undo`
                        )->a( n = `visible` v = client->_bind( needs_resource )
                        )->a( n = `press`   v = client->_event( `GIVE_BACK` ) ).
    bar->ele( `Button`
        )->a( n = `text`    v = `Yes (F1)`
        )->a( n = `type`    v = `Accept`
        )->a( n = `width`   v = `100%`
        )->a( n = `visible` v = client->_bind( question_open )
        )->a( n = `press`   v = client->_event( `YES` )
        )->ele( `layoutData`
            )->tag( `ToolbarLayoutData`
                )->a( n = `shrinkable` v = `true` ).
    bar->ele( `Button`
        )->a( n = `text`    v = `No (F2)`
        )->a( n = `type`    v = `Reject`
        )->a( n = `width`   v = `100%`
        )->a( n = `visible` v = client->_bind( question_open )
        )->a( n = `press`   v = client->_event( `NO` )
        )->ele( `layoutData`
            )->tag( `ToolbarLayoutData`
                )->a( n = `shrinkable` v = `true` ).
    bar->ele( `Button`
        )->a( n = `text`    v = `Post (F4)`
        )->a( n = `type`    v = `Emphasized`
        )->a( n = `width`   v = `100%`
        )->a( n = `visible` v = |\{= $\{{ client->_bind_path( can_post ) }\} && !$\{{ client->_bind_path( question_open ) }\} \}|
        )->a( n = `enabled` v = COND #( WHEN ms_device-network = abap_true
                                        THEN |\{= $\{{ client->_bind_path( net_status ) }\} !== 'offline' && $\{{ client->_bind_path( net_status ) }\} !== 'unreachable' \}|
                                        ELSE `true` )
        )->a( n = `press`   v = client->_event( `POST` )
        )->ele( `layoutData`
            )->tag( `ToolbarLayoutData`
                )->a( n = `shrinkable` v = `true` ).

    view_device_controls( box ).

    client->view_display( view->stringify( ) ).

  ENDMETHOD.

  METHOD keys_set.

    " registered on the process screen, removed on the menu: an empty event
    " name removes a shortcut
    DATA(lt_key) = VALUE string_table( ( `F1` ) ( `F2` ) ( `F3` ) ( `F4` ) ).
    DATA(lt_event) = VALUE string_table( ( `YES` ) ( `NO` ) ( `BACK` ) ( `POST` ) ).

    LOOP AT lt_key INTO DATA(lv_key).
      DATA(lv_event) = COND string( WHEN iv_on = abap_true THEN lt_event[ sy-tabix ] ).
      client->follow_up_action( val   = z2ui5_if_client=>cs_event-keyboard_shortcut
                                t_arg = VALUE #( ( lv_key ) ( lv_event ) ) ).
    ENDLOOP.

  ENDMETHOD.

  METHOD on_event.

    DATA(lv_event) = client->get_event( ).

    " the process events only where the process screen is shown - a
    " shortcut that comes late must not act on the menu
    IF mv_screen <> c_screen-process
        AND ( lv_event = `SCAN` OR lv_event = `LINK` OR lv_event = `YES` OR lv_event = `NO`
           OR lv_event = `POST` OR lv_event = `CANCEL` OR lv_event = `GIVE_BACK` OR lv_event = `BACK`
           OR lv_event = `NATIVE` OR lv_event = `CAMERA` OR lv_event = `LISTEN` OR lv_event = `HEARD`
           OR lv_event = `PAD` OR lv_event = `OCR` ).
      RETURN.
    ENDIF.
    IF mv_screen <> c_screen-menu
        AND ( lv_event = `WAREHOUSE` OR lv_event = `TAKEOVER_YES` OR lv_event = `TAKEOVER_NO`
           OR lv_event = `PROCESS` OR lv_event = `AREAS` ).
      RETURN.
    ENDIF.
    IF mv_screen <> c_screen-areas AND lv_event = `AREA`.
      RETURN.
    ENDIF.

    CASE lv_event.
      WHEN `AREA`.
        on_area( client->get_event_arg( ) ).
      WHEN `AREAS`.
        " back to the tiles - open work stays, as it does behind the menu
        IF host_root( ) IS INSTANCE OF z2ui5_if_mob_area_host.
          " the warehouse stays with the area that has a host of its own
          DELETE mt_area_warehouse WHERE area = mv_area.
          INSERT VALUE #( area      = mv_area
                          warehouse = warehouse ) INTO TABLE mt_area_warehouse.
          CLEAR warehouse.
        ENDIF.
        CLEAR: mv_area, t_message.
        mv_screen = c_screen-areas.
        view_display( ).
      WHEN `WAREHOUSE`.
        on_warehouse( ).
      WHEN `RESOURCE`.
        on_resource( ).
      WHEN `TAKEOVER_YES`.
        on_takeover( abap_true ).
      WHEN `TAKEOVER_NO`.
        on_takeover( abap_false ).
      WHEN `LOGOFF`.
        on_logoff( ).
      WHEN `PROCESS`.
        on_process( client->get_event_arg( ) ).
      WHEN `SCAN`.
        DATA(lv_raw) = scan.
        CLEAR scan.
        on_scan( lv_raw ).
      WHEN `LINK`.
        on_link( iv_kind  = client->get_event_arg( )
                 iv_value = client->get_event_arg( 2 ) ).
      WHEN `YES`.
        on_answer( abap_true ).
      WHEN `NO`.
        on_answer( abap_false ).
      WHEN `POST`.
        on_post( ).
      WHEN `CANCEL`.
        on_cancel( ).
      WHEN `GIVE_BACK`.
        on_give_back( ).
      WHEN `PAD`.
        on_pad( client->get_event_arg( ) ).
      WHEN `BACK`.
        " the context stays: choosing the process again continues the work
        CLEAR mv_confirm.
        menu_show( ).
      WHEN `DEVICE_RESTORED`.
        on_device_restored( ).
      WHEN `DEVICE_SAVE`.
        on_device_save( ).
      WHEN `NATIVE`.
        DATA(lv_native) = native_code.
        CLEAR native_code.
        on_scan( lv_native ).
      WHEN `NATIVE_ERROR`.
        " a scan the worker cancelled is no error
        IF client->get_event_arg( ) <> `cancelled`.
          message_set( iv_text = |The scanner of the device did not scan: { client->get_event_arg( ) }|
                       iv_type = `Warning` ).
        ENDIF.
      WHEN `CAMERA`.
        on_camera( ).
      WHEN `CAMERA_ERROR`.
        message_set( iv_text = |The camera could not be used: { client->get_event_arg( ) }|
                     iv_type = `Warning` ).
      WHEN `OCR`.
        on_ocr( ).
      WHEN `OCR_ERROR`.
        message_set( iv_text = |The text could not be read: { client->get_event_arg( ) }|
                     iv_type = `Warning` ).
      WHEN `LISTEN`.
        listen = abap_true.
      WHEN `HEARD`.
        on_heard( ).
      WHEN `SPEECH_ERROR`.
        " said once - the screen shows every step all the same
        IF mv_speech_failed = abap_false.
          mv_speech_failed = abap_true.
          client->message_toast_display( |This device cannot speak ({ client->get_event_arg( ) }) - the screen shows every step| ).
        ENDIF.
      WHEN `PUSH_TICK`.
        inbox_check( ).
      WHEN `PUSH_RECEIVED`.
        DATA(lv_message) = push_message.
        CLEAR push_message.
        notice_show( VALUE #( text   = |Control station: { lv_message }|
                              urgent = abap_true ) ).
        " the message may be about new work
        inbox_check( ).
      WHEN `PUSH_ERROR`.
        mv_push_failed = abap_true.
        push_info = |The push channel cannot be reached ({ client->get_event_arg( ) }) - new work is looked for every { ms_device-push_interval } seconds|.
    ENDCASE.

    " a look for news and a measurement say nothing new about the work
    IF lv_event <> `PUSH_TICK` AND lv_event <> `PUSH_RECEIVED` AND lv_event <> `PUSH_ERROR`
        AND lv_event <> `SPEECH_ERROR` AND lv_event <> `DEVICE_RESTORED` AND lv_event <> `LISTEN`.
      speech_update( ).
    ENDIF.

  ENDMETHOD.

  METHOD constructor.

    mv_start_warehouse = iv_warehouse.
    mv_module          = iv_module.
    mv_start_process   = iv_process.
    mv_start_area      = iv_area.

  ENDMETHOD.

  METHOD host_root.

    IF mo_host IS NOT BOUND.
      mo_host = host_create( `` ).
    ENDIF.
    result = mo_host.

  ENDMETHOD.

  METHOD host.

    result = host_root( ).
    IF mv_area IS INITIAL OR result IS NOT INSTANCE OF z2ui5_if_mob_area_host.
      RETURN.
    ENDIF.
    " asked anew in every roundtrip, never kept - like the objects a host
    " hands out
    DATA(lo_area) = CAST z2ui5_if_mob_area_host( result )->get_area_host( mv_area ).
    IF lo_area IS BOUND.
      result = lo_area.
    ENDIF.

  ENDMETHOD.

  METHOD allowed_get.

    DATA(lo_host) = host( ).
    IF lo_host IS INSTANCE OF z2ui5_if_mob_allowed.
      result = CAST z2ui5_if_mob_allowed( lo_host )->get_allowed( it_process ).
      RETURN.
    ENDIF.
    LOOP AT it_process INTO DATA(lv_process).
      IF lo_host->is_allowed( lv_process ) = abap_true.
        INSERT lv_process INTO TABLE result.
      ENDIF.
    ENDLOOP.

  ENDMETHOD.

  METHOD registry.

    DATA lt_message TYPE string_table.

    " the host names its processes, the customer exit may add or remove some
    DATA(lt_process) = COND #( WHEN iv_root = abap_true
                               THEN host_root( )->get_processes( )
                               ELSE host( )->get_processes( ) ).
    TRY.
        z2ui5_cl_mob_exit=>get_instance( )->processes( EXPORTING iv_warehouse = warehouse
                                                          CHANGING  ct_process   = lt_process ).
      CATCH z2ui5_cx_mob_error INTO DATA(lx_exit).
        INSERT lx_exit->get_text( ) INTO TABLE lt_message.
    ENDTRY.
    result = NEW #( it_process = lt_process
                    it_message = lt_message ).

  ENDMETHOD.

  METHOD run_get.

    DATA(lo_registry) = registry( ).
    result-process = lo_registry->get_process( mv_process_id ).
    result-s_info  = lo_registry->get_info( mv_process_id ).
    IF host( )->is_allowed( result-s_info-id ) = abap_false.
      RAISE EXCEPTION TYPE z2ui5_cx_mob_error
        EXPORTING
          text = |You are not authorized to work with { result-s_info-title }|.
    ENDIF.
    result-exit    = z2ui5_cl_mob_exit=>get_instance( ).
    result-flow    = NEW #( io_process = result-process
                            is_profile = NEW z2ui5_cl_mob_profile( )->get( iv_warehouse    = work_warehouse( )
                                                                              is_process      = result-s_info
                                                                              io_settings     = host( )->get_settings( )
                                                                              iv_process_type = ms_context-process_type )
                            io_exit    = result-exit ).

  ENDMETHOD.

  METHOD menu_refresh.

    DATA(lo_registry) = registry( ).
    DATA(lt_area)     = host_areas( ).
    " the tiles are those of every area, also while one area is open
    DATA(lt_tile)     = COND #( WHEN mv_area IS NOT INITIAL AND host_root( ) IS INSTANCE OF z2ui5_if_mob_area_host
                                THEN registry( abap_true )->get_areas( lt_area )
                                ELSE lo_registry->get_areas( lt_area ) ).

    CLEAR t_area.
    LOOP AT lt_tile INTO DATA(ls_area).
      INSERT VALUE #( id    = ls_area-id
                      title = ls_area-title
                      info  = ls_area-info
                      icon  = ls_area-icon ) INTO TABLE t_area.
    ENDLOOP.

    " what there is to scan: an area the host names shows its own hints
    " and nothing of the others; the hints of the host name no area and
    " are shown where none is open - no tiles, or the tile of the rest
    DATA(lt_hint) = COND string_table( WHEN mv_area IS NOT INITIAL
                                        AND mv_area <> z2ui5_cl_mob_registry=>c_area_other
                                        AND line_exists( lt_tile[ id = mv_area ] )
                                        AND lt_tile[ id = mv_area ]-t_hint IS NOT INITIAL
                                       THEN lt_tile[ id = mv_area ]-t_hint
                                       ELSE host( )->get_hints( ) ).
    CLEAR t_hint.
    LOOP AT lt_hint INTO DATA(lv_hint).
      INSERT VALUE #( text = lv_hint ) INTO TABLE t_hint.
    ENDLOOP.

    CLEAR t_menu.
    DATA(lt_list) = lo_registry->get_list( iv_area = mv_area
                                           it_area = lt_area ).
    DATA(lt_allowed) = allowed_get( VALUE #( FOR ls_list IN lt_list ( ls_list-id ) ) ).
    LOOP AT lt_list INTO DATA(ls_info).
      DATA(lv_allowed) = xsdbool( line_exists( lt_allowed[ table_line = ls_info-id ] ) ).
      DATA(lv_enabled) = xsdbool( lv_allowed = abap_true AND ( ls_info-needs_resource = abap_false OR logged_on = abap_true ) ).
      INSERT VALUE #( id          = ls_info-id
                      title       = ls_info-title
                      description = COND #( WHEN lv_allowed = abap_false
                                            THEN `No authorization`
                                            WHEN lv_enabled = abap_false
                                            THEN `Log on to a resource first`
                                            WHEN ms_context-process = ls_info-id AND ms_context-attempt_id IS NOT INITIAL
                                            THEN `Open work - continue` )
                      type        = COND #( WHEN lv_enabled = abap_true THEN `Active` ELSE `Inactive` ) )
             INTO TABLE t_menu.
    ENDLOOP.

    menu_info = concat_lines_of( table = lo_registry->get_messages( )
                                 sep   = ` ` ).
    mv_menu_fresh = abap_true.

  ENDMETHOD.

  METHOD menu_show.

    mv_screen = c_screen-menu.
    view_display( ).

  ENDMETHOD.

  METHOD host_areas.

    " the areas are those of the host of the session, whichever is open
    IF host_root( ) IS INSTANCE OF z2ui5_if_mob_areas.
      result = CAST z2ui5_if_mob_areas( host_root( ) )->get_areas( ).
    ENDIF.

  ENDMETHOD.

  METHOD area_current.

    DATA(lt_area) = registry( )->get_areas( host_areas( ) ).
    result = VALUE #( lt_area[ id = mv_area ]
                      DEFAULT VALUE #( needs_warehouse = abap_true ) ).

  ENDMETHOD.

  METHOD work_warehouse.

    IF area_current( )-needs_warehouse = abap_true.
      result = warehouse.
    ENDIF.

  ENDMETHOD.

  METHOD on_area.

    IF NOT line_exists( t_area[ id = iv_id ] ).
      RETURN.
    ENDIF.
    mv_area   = iv_id.
    mv_screen = c_screen-menu.
    CLEAR: resource_question, mv_takeover, t_message.
    IF host_root( ) IS INSTANCE OF z2ui5_if_mob_area_host AND line_exists( mt_area_warehouse[ area = iv_id ] ).
      " back in an area that has a host of its own: its warehouse
      warehouse = mt_area_warehouse[ area = iv_id ]-warehouse.
    ENDIF.
    DATA(lv_needs_warehouse) = area_current( )-needs_warehouse.
    IF lv_needs_warehouse = abap_true AND warehouse IS INITIAL.
      " the host of the area proposes its own
      warehouse = to_upper( host( )->get_warehouse( ) ).
    ENDIF.
    IF lv_needs_warehouse = abap_true AND warehouse IS INITIAL.
      message_set( `Enter the warehouse number` ).
    ENDIF.
    resource_refresh( ).
    " the profile of the device is one of the area where it has a host of
    " its own
    device_apply( ).
    view_display( ).

  ENDMETHOD.

  METHOD on_warehouse.

    warehouse = to_upper( condense( warehouse ) ).
    CLEAR: resource_question, mv_takeover, t_message.
    IF warehouse IS INITIAL.
      message_set( `Enter the warehouse number` ).
    ENDIF.
    resource_refresh( ).
    " the profile of the device is one of the warehouse
    device_apply( ).
    view_display( ).

  ENDMETHOD.

  METHOD on_resource.

    DATA ls_resource TYPE z2ui5_if_mob_resource=>ty_s_resource.
    DATA lv_is_error TYPE abap_bool.
    DATA lt_message  TYPE string_table.

    IF has_resource = abap_false.
      RETURN.
    ENDIF.

    warehouse = to_upper( condense( warehouse ) ).
    DATA(lv_resource) = to_upper( condense( resource_scan ) ).
    CLEAR: resource_scan, resource_question, mv_takeover.
    IF warehouse IS INITIAL OR lv_resource IS INITIAL.
      message_set( iv_text = `Enter the warehouse number and scan the resource`
                   iv_type = `Error` ).
      resource_refresh( ).
      resource_state = `Error`.
      RETURN.
    ENDIF.

    host( )->get_resource( )->read( EXPORTING iv_warehouse = warehouse
                                              iv_resource  = lv_resource
                                    IMPORTING es_resource  = ls_resource
                                              ev_is_error  = lv_is_error
                                              et_message   = lt_message ).
    IF lv_is_error = abap_true.
      message_set( iv_text = concat_lines_of( table = lt_message
                                              sep   = ` ` )
                   iv_type = `Error` ).
      resource_refresh( ).
      resource_state = `Error`.
      RETURN.
    ENDIF.

    IF ls_resource-logged_on = abap_true AND ls_resource-is_mine = abap_false.
      " another user works on it: only on the worker's word
      mv_takeover       = lv_resource.
      resource_question = |Resource { lv_resource } is used by { ls_resource-user }. Take it over?|.
      message_set( iv_text = resource_question
                   iv_type = `Warning` ).
      resource_refresh( ).
      resource_state = `Warning`.
      RETURN.
    ENDIF.

    resource_logon( iv_resource = lv_resource
                    iv_force    = abap_false ).

  ENDMETHOD.

  METHOD on_takeover.

    DATA(lv_resource) = mv_takeover.
    CLEAR: mv_takeover, resource_question.
    IF lv_resource IS INITIAL.
      RETURN.
    ENDIF.

    IF iv_yes = abap_false.
      message_set( |Resource { lv_resource } was not taken over| ).
      resource_refresh( ).
      RETURN.
    ENDIF.

    resource_logon( iv_resource = lv_resource
                    iv_force    = abap_true ).

  ENDMETHOD.

  METHOD resource_logon.

    DATA lv_is_error TYPE abap_bool.
    DATA lt_message  TYPE string_table.

    IF has_resource = abap_false.
      RETURN.
    ENDIF.

    host( )->get_resource( )->logon( EXPORTING iv_warehouse = warehouse
                                               iv_resource  = iv_resource
                                               iv_force     = iv_force
                                     IMPORTING ev_is_error  = lv_is_error
                                               et_message   = lt_message ).
    IF lv_is_error = abap_true.
      message_set( iv_text = concat_lines_of( table = lt_message
                                              sep   = ` ` )
                   iv_type = `Error` ).
      resource_refresh( ).
      resource_state = `Error`.
      RETURN.
    ENDIF.

    message_set( iv_text = |Logged on to resource { iv_resource }|
                 iv_type = `Success` ).
    " the news of another resource is no news for this one
    CLEAR mt_notice_seen.
    resource_refresh( ).

  ENDMETHOD.

  METHOD resource_refresh.

    DATA ls_resource TYPE z2ui5_if_mob_resource=>ty_s_resource.
    DATA lv_is_error TYPE abap_bool.
    DATA lt_message  TYPE string_table.
    DATA lv_order    TYPE string.

    CLEAR: mv_resource, logged_on, resource_status.
    resource_state = `None`.

    " a warehouse without resources: nothing to log on to, and no process
    " of it may ask for one
    DATA(lo_resource) = host( )->get_resource( ).
    has_resource = xsdbool( lo_resource IS BOUND ).

    IF warehouse IS NOT INITIAL AND lo_resource IS BOUND.
      lo_resource->read_by_user( EXPORTING iv_warehouse = warehouse
                                 IMPORTING es_resource  = ls_resource
                                           ev_is_error  = lv_is_error
                                           et_message   = lt_message ).
      IF lv_is_error = abap_true OR ls_resource-resource IS INITIAL.
        " no resource is the usual case at the start - a status, not an error
        resource_status = COND #( WHEN lt_message IS INITIAL
                                  THEN |Logged on to no resource in warehouse { warehouse }|
                                  ELSE concat_lines_of( table = lt_message
                                                        sep   = ` ` ) ).
      ELSE.
        lo_resource->read_assigned_order( EXPORTING iv_warehouse       = warehouse
                                                    iv_resource        = ls_resource-resource
                                          IMPORTING ev_warehouse_order = lv_order ).
        mv_resource     = ls_resource-resource.
        logged_on       = abap_true.
        resource_scan   = ls_resource-resource.
        resource_state  = `Success`.
        resource_status = |Logged on to { ls_resource-resource }: type { ls_resource-type }, | &&
                          |group { ls_resource-group }, queue { ls_resource-queue }|.
        IF lv_order IS NOT INITIAL.
          resource_status = |{ resource_status }, warehouse order { lv_order }|.
        ENDIF.
      ENDIF.
    ENDIF.

    menu_refresh( ).

  ENDMETHOD.

  METHOD on_logoff.

    DATA lv_is_error TYPE abap_bool.
    DATA lt_message  TYPE string_table.

    IF logged_on = abap_false OR has_resource = abap_false.
      RETURN.
    ENDIF.

    host( )->get_resource( )->logoff( EXPORTING iv_warehouse = warehouse
                                                iv_resource  = mv_resource
                                      IMPORTING ev_is_error  = lv_is_error
                                                et_message   = lt_message ).
    IF lv_is_error = abap_true.
      message_set( iv_text = concat_lines_of( table = lt_message
                                              sep   = ` ` )
                   iv_type = `Error` ).
      resource_refresh( ).
      RETURN.
    ENDIF.

    message_set( iv_text = |Resource { mv_resource } is logged off|
                 iv_type = `Success` ).
    " the open work belonged to the resource
    IF ms_context-resource IS NOT INITIAL.
      CLEAR ms_context.
    ENDIF.
    CLEAR: resource_scan, mt_notice_seen.
    resource_refresh( ).

  ENDMETHOD.

  METHOD on_process.

    " only an area that works in a warehouse needs its number
    warehouse = to_upper( condense( warehouse ) ).
    DATA(lv_warehouse) = work_warehouse( ).
    IF warehouse IS INITIAL AND area_current( )-needs_warehouse = abap_true.
      message_set( iv_text = `Enter the warehouse number first`
                   iv_type = `Error` ).
      RETURN.
    ENDIF.

    TRY.
        mv_process_id = iv_id.
        DATA(ls_run) = run_get( ).
        IF ls_run-s_info-needs_resource = abap_true AND logged_on = abap_false.
          message_set( iv_text = |{ ls_run-s_info-title } needs a resource - log on first|
                       iv_type = `Error` ).
          RETURN.
        ENDIF.

        CLEAR t_line.
        " open work of this process is continued, anything else starts anew
        IF ms_context-process <> ls_run-s_info-id OR ms_context-attempt_id IS INITIAL
            OR ms_context-warehouse <> lv_warehouse OR ms_context-resource <> mv_resource.
          ms_context = VALUE #( warehouse = lv_warehouse
                                resource  = mv_resource
                                process   = ls_run-s_info-id
                                device    = ms_device-device ).
          CLEAR t_message.
          IF work_start( ls_run ) = abap_false.
            RETURN.
          ENDIF.
          " the work names its warehouse process type: its profile applies
          IF ms_context-process_type IS NOT INITIAL.
            ls_run = run_get( ).
          ENDIF.
        ENDIF.

        mv_screen  = c_screen-process.
        scan_state = `None`.
        CLEAR mv_confirm.
        process_refresh( ls_run ).
        view_display( ).

      CATCH z2ui5_cx_mob_error INTO DATA(lx_error).
        message_set( iv_text = lx_error->get_text( )
                     iv_type = `Error` ).
    ENDTRY.

  ENDMETHOD.

  METHOD on_scan.

    " a scan answers an open "drop the work?" with no
    CLEAR mv_confirm.

    TRY.
        DATA(ls_run) = run_get( ).

        " the result of the last posting belongs to the work before: it
        " goes with the first scan of the next one. A query keeps its
        " result until the next one replaces it
        IF ls_run-s_info-kind = z2ui5_if_mob_types=>c_process_kind-posting.
          CLEAR: t_line, result_title.
        ENDIF.

        " a query that was answered starts over with the next scan
        IF ls_run-s_info-kind = z2ui5_if_mob_types=>c_process_kind-info
            AND ls_run-flow->is_complete( ms_context ) = abap_true.
          IF work_start( ls_run ) = abap_false.
            RETURN.
          ENDIF.
          " the work names its warehouse process type: its profile applies
          IF ms_context-process_type IS NOT INITIAL.
            ls_run = run_get( ).
          ENDIF.
        ENDIF.

        DATA lt_token TYPE z2ui5_if_mob_types=>ty_t_token.
        IF iv_kind IS NOT INITIAL.
          " a tapped line names its kind: no parse, no lookup, no ambiguity
          lt_token = VALUE #( ( element = 1 kind = iv_kind value = iv_raw raw = iv_raw ) ).
        ELSE.
          " read as the warehouse set its scans up
          DATA(ls_scan) = NEW z2ui5_cl_mob_scan( host( )->get_settings( )->get_scan_config( ms_context-warehouse ) )->parse( iv_raw ).
          " a value of another kind is named, so the refusal says what it is
          lt_token = NEW z2ui5_cl_mob_scan_classify( host( )->get_lookup( ) )->classify(
                         iv_warehouse   = ms_context-warehouse
                         is_scan        = ls_scan
                         it_kind        = ls_run-flow->expected_kinds( ms_context )
                         iv_name_others = abap_true ).
        ENDIF.
        DATA(ls_result) = ls_run-flow->scan( EXPORTING it_token   = lt_token
                                             CHANGING  cs_context = ms_context ).
        flow_result_apply( is_run    = ls_run
                           is_result = ls_result ).

      CATCH z2ui5_cx_mob_error INTO DATA(lx_error).
        scan_state = `Error`.
        message_set( iv_text = lx_error->get_text( )
                     iv_type = `Error` ).
    ENDTRY.

  ENDMETHOD.

  METHOD on_link.

    " only a value the app itself offered as a link is scanned
    READ TABLE t_line TRANSPORTING NO FIELDS WITH KEY link_kind  = iv_kind
                                                      link_value = iv_value.
    IF sy-subrc <> 0 OR iv_value IS INITIAL OR iv_kind IS INITIAL.
      RETURN.
    ENDIF.
    on_scan( iv_raw  = iv_value
             iv_kind = iv_kind ).

  ENDMETHOD.

  METHOD on_answer.

    TRY.
        DATA(ls_run) = run_get( ).

        " the answer to "drop the work?"
        IF mv_confirm IS NOT INITIAL.
          DATA(lv_action) = mv_confirm.
          CLEAR mv_confirm.
          IF iv_yes = abap_false.
            message_set( iv_text = `Nothing was dropped - go on`
                         iv_type = `Information` ).
            process_refresh( ls_run ).
          ELSEIF lv_action = `GIVE_BACK`.
            on_give_back( abap_true ).
          ELSE.
            on_cancel( abap_true ).
          ENDIF.
          RETURN.
        ENDIF.

        DATA(ls_result) = ls_run-flow->answer( EXPORTING iv_confirmed = iv_yes
                                               CHANGING  cs_context   = ms_context ).
        flow_result_apply( is_run    = ls_run
                           is_result = ls_result ).

      CATCH z2ui5_cx_mob_error INTO DATA(lx_error).
        message_set( iv_text = lx_error->get_text( )
                     iv_type = `Error` ).
    ENDTRY.

  ENDMETHOD.

  METHOD on_post.

    TRY.
        DATA(ls_run) = run_get( ).
        IF ls_run-s_info-kind <> z2ui5_if_mob_types=>c_process_kind-posting
            OR ls_run-flow->is_complete( ms_context ) = abap_false.
          message_set( iv_text = `Not everything is scanned yet - nothing to post`
                       iv_type = `Error` ).
          RETURN.
        ENDIF.

        CLEAR mv_confirm.
        post_run( ls_run ).
        " what the scan field said belongs to the work that was posted
        scan_state = `None`.
        IF mv_screen = c_screen-process.
          process_refresh( ls_run ).
        ENDIF.

      CATCH z2ui5_cx_mob_error INTO DATA(lx_error).
        " the context stays as it was: posting again uses the same attempt
        " id, so the process does not post twice
        message_set( iv_text = lx_error->get_text( )
                     iv_type = `Error` ).
    ENDTRY.

  ENDMETHOD.

  METHOD on_cancel.

    TRY.
        DATA(ls_run) = run_get( ).
        IF confirm_drop( iv_action    = `CANCEL`
                         iv_confirmed = iv_confirmed ) = abap_true.
          process_refresh( ls_run ).
          RETURN.
        ENDIF.
        CLEAR: t_line, result_title, t_message.
        IF work_start( ls_run ) = abap_true.
          message_set( iv_text = `The work was dropped`
                       iv_type = `Information` ).
          scan_state = `None`.
          process_refresh( ls_run ).
        ENDIF.

      CATCH z2ui5_cx_mob_error INTO DATA(lx_error).
        message_set( iv_text = lx_error->get_text( )
                     iv_type = `Error` ).
    ENDTRY.

  ENDMETHOD.

  METHOD confirm_drop.

    " nothing collected: nothing to lose, nothing to ask
    DATA(lv_count) = lines( ms_context-t_value ) + lines( ms_context-t_item ).
    IF iv_confirmed = abap_true OR lv_count = 0.
      CLEAR mv_confirm.
      RETURN.
    ENDIF.

    mv_confirm = iv_action.
    scan_state = `Warning`.
    message_set( iv_text = COND #( WHEN iv_action = `GIVE_BACK`
                                   THEN |Give the work back? What you scanned ({ lv_count }) is lost.|
                                   ELSE |Drop the work? What you scanned ({ lv_count }) is lost.| )
                 iv_type = `Warning` ).
    result = abap_true.

  ENDMETHOD.

  METHOD on_give_back.

    DATA lv_is_error TYPE abap_bool.
    DATA lt_message  TYPE string_table.

    TRY.
        DATA(ls_run) = run_get( ).
        IF ls_run-s_info-needs_resource = abap_false OR ms_context-warehouse_order IS INITIAL
            OR has_resource = abap_false.
          message_set( iv_text = `No warehouse order to give back`
                       iv_type = `Error` ).
          RETURN.
        ENDIF.

        IF confirm_drop( iv_action    = `GIVE_BACK`
                         iv_confirmed = iv_confirmed ) = abap_true.
          process_refresh( ls_run ).
          RETURN.
        ENDIF.

        DATA(lv_order) = ms_context-warehouse_order.
        host( )->get_resource( )->give_back( EXPORTING iv_warehouse       = ms_context-warehouse
                                                       iv_warehouse_order = lv_order
                                             IMPORTING ev_is_error        = lv_is_error
                                                       et_message         = lt_message ).
        IF lv_is_error = abap_true.
          " the order stays with the resource, the context as it was
          message_set( iv_text = concat_lines_of( table = lt_message
                                                  sep   = ` ` )
                       iv_type = `Error` ).
          RETURN.
        ENDIF.

        " the next work may be the same order again, when the queue offers it
        CLEAR: t_line, result_title, t_message.
        message_set( iv_text = |Warehouse order { lv_order } is back in its queue|
                     iv_type = `Success` ).
        IF work_start( ls_run ) = abap_true.
          scan_state = `None`.
          process_refresh( ls_run ).
        ENDIF.
        resource_refresh( ).

      CATCH z2ui5_cx_mob_error INTO DATA(lx_error).
        message_set( iv_text = lx_error->get_text( )
                     iv_type = `Error` ).
    ENDTRY.

  ENDMETHOD.

  METHOD post_run.

    DATA ls_before TYPE z2ui5_if_mob_types=>ty_s_exit_before_post.
    DATA ls_after  TYPE z2ui5_if_mob_types=>ty_s_exit_after_post.

    is_run-exit->before_post( EXPORTING is_context = ms_context
                              CHANGING  cs_change  = ls_before ).
    IF ls_before-cancel = abap_true.
      message_set( iv_text = COND #( WHEN ls_before-message IS INITIAL
                                     THEN `The posting was stopped by the customer exit`
                                     ELSE ls_before-message )
                   iv_type = `Error` ).
      RETURN.
    ENDIF.

    DATA(ls_post) = is_run-process->post( ms_context ).

    " one log per posting; a log never interrupts the worker
    DATA(lv_log_object) = host( )->get_log_object( ).
    IF lv_log_object IS NOT INITIAL.
      NEW z2ui5_cl_mob_post_log( )->save( iv_object  = lv_log_object
                                             is_context = ms_context
                                             is_info    = is_run-s_info
                                             is_result  = ls_post ).
    ENDIF.

    is_run-exit->after_post( EXPORTING is_context = ms_context
                                       is_result  = ls_post
                             CHANGING  cs_change  = ls_after ).

    CLEAR t_message.
    DATA(lv_type) = COND string( WHEN ls_post-is_error = abap_true THEN `Error` ELSE `Success` ).
    LOOP AT ls_post-t_message INTO DATA(lv_text).
      message_add( iv_text = lv_text
                   iv_type = lv_type ).
    ENDLOOP.
    IF ls_after-message IS NOT INITIAL.
      message_add( iv_text = ls_after-message ).
    ENDIF.
    IF t_message IS INITIAL AND is_run-s_info-kind = z2ui5_if_mob_types=>c_process_kind-posting.
      message_add( iv_text = COND #( WHEN ls_post-is_error = abap_true THEN `The posting failed` ELSE `Posted` )
                   iv_type = lv_type ).
    ENDIF.
    lines_set( ls_post-t_display ).
    " the first group large: the document, the handling unit - and not
    " again over its lines when it is the only one
    result_title = VALUE #( t_line[ 1 ]-group OPTIONAL ).
    LOOP AT t_line TRANSPORTING NO FIELDS WHERE group <> result_title.
      EXIT.
    ENDLOOP.
    IF sy-subrc <> 0.
      MODIFY t_line FROM VALUE #( ) TRANSPORTING group WHERE group = result_title.
      result_grouped = abap_false.
    ENDIF.

    IF ls_post-is_error = abap_true.
      " the context stays: the worker corrects or posts again
      RETURN.
    ENDIF.
    work_start( is_run ).

  ENDMETHOD.

  METHOD work_start.

    TRY.
        is_run-flow->start( CHANGING cs_context = ms_context ).
        result = abap_true.
      CATCH z2ui5_cx_mob_error INTO DATA(lx_error).
        " no work (or the backend refused): the worker is back at the menu
        CLEAR ms_context.
        message_add( iv_text = lx_error->get_text( ) ).
        IF mv_screen = c_screen-process.
          menu_show( ).
        ENDIF.
    ENDTRY.

  ENDMETHOD.

  METHOD process_refresh.

    DATA lt_part TYPE string_table.

    title          = is_run-s_info-title.
    needs_resource = is_run-s_info-needs_resource.
    IF ms_context-warehouse IS NOT INITIAL.
      INSERT |Warehouse { ms_context-warehouse }| INTO TABLE lt_part.
    ENDIF.
    IF ms_context-resource IS NOT INITIAL.
      INSERT |Resource { ms_context-resource }| INTO TABLE lt_part.
    ENDIF.
    IF ms_context-device IS NOT INITIAL.
      INSERT |Device { ms_context-device }| INTO TABLE lt_part.
    ENDIF.
    IF ms_context-warehouse_order IS NOT INITIAL.
      INSERT |Order { ms_context-warehouse_order }| INTO TABLE lt_part.
    ENDIF.
    IF ms_context-warehouse_task IS NOT INITIAL.
      INSERT |Task { ms_context-warehouse_task }| INTO TABLE lt_part.
    ENDIF.
    header = concat_lines_of( table = lt_part
                              sep   = ` - ` ).

    " the steps with their state - a query has one step and its result
    CLEAR t_step_line.
    IF is_run-s_info-kind = z2ui5_if_mob_types=>c_process_kind-posting.
      LOOP AT is_run-flow->step_states( ms_context ) INTO DATA(ls_state).
        INSERT SWITCH #( ls_state-state
                         WHEN z2ui5_if_mob_types=>c_step_state-done
                         THEN VALUE ty_s_step_line( label = ls_state-label value = ls_state-value state = `Done`
                                                    icon = `sap-icon://accept` highlight = `Success` )
                         WHEN z2ui5_if_mob_types=>c_step_state-current
                         THEN VALUE #( label = ls_state-label state = `Now`
                                       icon = `sap-icon://navigation-right-arrow` highlight = `Information` )
                         ELSE VALUE #( label = ls_state-label state = `Open`
                                       icon = `sap-icon://circle-task` highlight = `None` ) ) INTO TABLE t_step_line.
      ENDLOOP.
    ENDIF.

    " the finished items of a work of several: the count and the last one
    CLEAR: t_item_line, items_info.
    LOOP AT ms_context-t_item INTO DATA(ls_item).
      CLEAR lt_part.
      LOOP AT ls_item-t_value INTO DATA(ls_value).
        INSERT condense( |{ ls_value-value } { ls_value-unit }| ) INTO TABLE lt_part.
      ENDLOOP.
      INSERT VALUE #( title = |Item { ls_item-item }|
                      info  = concat_lines_of( table = lt_part
                                               sep   = ` / ` ) ) INTO TABLE t_item_line.
    ENDLOOP.
    IF t_item_line IS NOT INITIAL.
      DATA(ls_last) = t_item_line[ lines( t_item_line ) ].
      items_info = COND #( WHEN lines( t_item_line ) = 1
                           THEN |1 item: { ls_last-info }|
                           ELSE |{ lines( t_item_line ) } items - last: { ls_last-info }| ).
    ENDIF.

    question_open = xsdbool( ms_context-s_pending-step IS NOT INITIAL OR mv_confirm IS NOT INITIAL ).
    DATA(lv_complete) = is_run-flow->is_complete( ms_context ).
    can_post = xsdbool( lv_complete = abap_true AND is_run-s_info-kind = z2ui5_if_mob_types=>c_process_kind-posting ).

    DATA(ls_step) = is_run-flow->current_step( ms_context ).
    IF can_post = abap_true.
      " a work of several items is complete between two of them
      instruction = COND #( WHEN ls_step-instruction IS INITIAL
                            THEN `All done - post with F4`
                            ELSE |{ ls_step-instruction } - or post with F4| ).
    ELSEIF lv_complete = abap_true OR ls_step IS INITIAL.
      instruction = `Scan the next object`.
    ELSE.
      instruction = ls_step-instruction.
    ENDIF.

    " the question stands in the feedback area, where the answer buttons
    " point - also after the worker left the screen and came back
    IF ms_context-s_pending-step IS NOT INITIAL
        AND NOT line_exists( t_message[ text = ms_context-s_pending-s_question-text ] ).
      message_set( iv_text = ms_context-s_pending-s_question-text
                   iv_type = `Warning` ).
    ENDIF.

    " the value the step expects, before it is scanned
    CLEAR: proposal_label, proposal_value.
    IF ls_step IS NOT INITIAL AND question_open = abap_false.
      DATA(ls_proposal) = is_run-flow->current_proposal( ms_context ).
      IF ls_proposal-value IS NOT INITIAL.
        proposal_label = z2ui5_cl_mob_flow=>label_of( ls_step ).
        proposal_value = condense( |{ ls_proposal-value } { ls_proposal-unit }| ).
      ENDIF.
    ENDIF.

    " a step that takes a quantity only gets the number pad, and the
    " proposed quantity preset: one press on OK confirms it
    DATA(lv_pad) = xsdbool( ls_step IS NOT INITIAL AND question_open = abap_false
                            AND ls_step-t_kind = VALUE z2ui5_if_mob_types=>ty_t_kind( ( z2ui5_if_mob_types=>c_kind-quantity ) ) ).
    IF lv_pad = abap_true AND quantity_pad = abap_false AND scan IS INITIAL AND ls_proposal-value IS NOT INITIAL.
      scan = ls_proposal-value.
      mv_pad_default = scan.
    ELSEIF lv_pad = abap_false.
      CLEAR mv_pad_default.
    ENDIF.
    quantity_pad     = lv_pad.
    scan_placeholder = COND #( WHEN lv_pad = abap_true
                               THEN `Quantity, then OK`
                               ELSE `Scan, then Enter` ).

    " a code that identical labels carry: the camera counts them
    camera_mode = COND #( WHEN z2ui5_cl_mob_feed=>counts( is_step     = ls_step
                                                          iv_question = question_open )
                          THEN z2ui5_cl_cci_barcode_scan=>cs_mode-count
                          ELSE z2ui5_cl_cci_barcode_scan=>cs_mode-distinct ).

  ENDMETHOD.

  METHOD on_pad.

    " The first digit replaces a proposal. OK accepts it and DEL edits it.
    IF mv_pad_default IS NOT INITIAL AND scan = mv_pad_default
        AND strlen( iv_key ) = 1 AND iv_key CO `0123456789.`.
      CLEAR scan.
    ENDIF.
    CLEAR mv_pad_default.

    " a key of the number pad: it writes into the scan field, OK scans it
    CASE iv_key.
      WHEN `OK`.
        DATA(lv_raw) = scan.
        CLEAR scan.
        on_scan( lv_raw ).
      WHEN `DEL`.
        IF scan IS NOT INITIAL.
          scan = substring( val = scan
                            len = strlen( scan ) - 1 ).
        ENDIF.
      WHEN `.`.
        IF scan NA `.`.
          scan = |{ scan }.|.
        ENDIF.
      WHEN OTHERS.
        IF strlen( iv_key ) = 1 AND iv_key CO `0123456789`.
          scan = |{ scan }{ iv_key }|.
        ENDIF.
    ENDCASE.

  ENDMETHOD.

  METHOD view_pad.

    " three keys a row, as wide as the screen: digits, the decimal point,
    " delete - with its name, the icon alone does not say it - and OK under
    " them. The soft keyboard stays off
    DATA(lt_row) = VALUE string_table( ( `7 8 9` ) ( `4 5 6` ) ( `1 2 3` ) ( `. 0 DEL` ) ).
    DATA(pad) = box->ele( `VBox`
        )->a( n = `visible` v = client->_bind( quantity_pad )
        )->a( n = `class`   v = `sapUiTinyMarginTop` ).
    LOOP AT lt_row INTO DATA(lv_row).
      DATA(row) = pad->ele( `HBox`
          )->a( n = `class` v = `sapUiTinyMarginBottom` ).
      SPLIT lv_row AT ` ` INTO TABLE DATA(lt_key).
      LOOP AT lt_key INTO DATA(lv_key).
        DATA(lv_last) = xsdbool( sy-tabix = lines( lt_key ) ).
        DATA(item) = row->ele( `Button`
            )->a( n = `text`    v = COND #( WHEN lv_key = `DEL` THEN `Delete` ELSE lv_key )
            )->a( n = `icon`    v = COND #( WHEN lv_key = `DEL` THEN `sap-icon://eraser` ELSE `` )
            )->a( n = `tooltip` v = COND #( WHEN lv_key = `DEL` THEN `Delete the last digit` ELSE lv_key )
            )->a( n = `width`   v = `100%`
            )->a( n = `press`   v = client->_event( val = `PAD`
                                                    arg = lv_key )
            )->ele( `layoutData`
                )->ele( `FlexItemData`
                    )->a( n = `growFactor` v = `1`
                    )->a( n = `baseSize`   v = `0` ).
        " a gap between the keys of a row, none after the last
        IF lv_last = abap_false.
          item->a( n = `styleClass` v = `sapUiTinyMarginEnd` ).
        ENDIF.
      ENDLOOP.
    ENDLOOP.
    pad->tag( `Button`
        )->a( n = `text`  v = `OK`
        )->a( n = `type`  v = `Emphasized`
        )->a( n = `width` v = `100%`
        )->a( n = `press` v = client->_event( val = `PAD`
                                              arg = `OK` ) ).

  ENDMETHOD.

  METHOD flow_result_apply.

    flow_result_show( is_result ).
    IF is_result-status = z2ui5_if_mob_types=>c_flow_status-accepted AND is_result-complete = abap_true
        AND is_run-s_info-kind = z2ui5_if_mob_types=>c_process_kind-info.
      post_run( is_run ).
    ENDIF.
    IF mv_screen = c_screen-process.
      process_refresh( is_run ).
    ENDIF.

  ENDMETHOD.

  METHOD flow_result_show.

    " shown once, in the feedback area - the scan field only turns red,
    " it repeats nothing
    CASE is_result-status.
      WHEN z2ui5_if_mob_types=>c_flow_status-rejected.
        scan_state = `Error`.
        message_set( iv_text = is_result-message
                     iv_type = `Error` ).
      WHEN z2ui5_if_mob_types=>c_flow_status-question.
        scan_state = `Warning`.
        message_set( iv_text = is_result-message
                     iv_type = `Warning` ).
      WHEN OTHERS.
        " what was taken, and what the steps said about it - the next
        " step is the instruction, it is not said twice
        scan_state = `Success`.
        DATA(lv_text) = COND string( WHEN is_result-taken IS INITIAL
                                     THEN is_result-message
                                     WHEN is_result-note IS INITIAL
                                     THEN |Taken: { is_result-taken }|
                                     ELSE |Taken: { is_result-taken } - { is_result-note }| ).
        message_set( iv_text = lv_text
                     iv_type = `Success` ).
    ENDCASE.

  ENDMETHOD.

  METHOD lines_set.

    CLEAR t_line.
    LOOP AT it_display INTO DATA(ls_display).
      DATA(ls_line) = VALUE ty_s_line( group      = ls_display-group
                                       label      = ls_display-label
                                       link_kind  = ls_display-link_kind
                                       link_value = ls_display-link_value ).
      ls_line-info = condense( |{ ls_display-value } { ls_display-unit }| ).
      ls_line-type = COND #( WHEN ls_display-link_kind IS NOT INITIAL THEN `Active` ELSE `Inactive` ).
      INSERT ls_line INTO TABLE t_line.
    ENDLOOP.

    result_grouped = abap_false.
    LOOP AT t_line TRANSPORTING NO FIELDS WHERE group IS NOT INITIAL.
      result_grouped = abap_true.
      EXIT.
    ENDLOOP.

  ENDMETHOD.

  METHOD message_set.

    CLEAR t_message.
    message_add( iv_text = iv_text
                 iv_type = iv_type ).

  ENDMETHOD.

  METHOD message_add.

    IF iv_text IS INITIAL.
      RETURN.
    ENDIF.
    INSERT VALUE #( text = iv_text
                    type = iv_type ) INTO TABLE t_message.

  ENDMETHOD.

  METHOD roundtrip_begin.
    " nothing to switch by default
  ENDMETHOD.

  METHOD is_sample.

    result = abap_false.

  ENDMETHOD.

  METHOD host_create.

    " no module is known here
    result = NEW z2ui5_cl_mob_host_none( ).

  ENDMETHOD.

  METHOD storage_prefix.

    result = `z2ui5_mob`.

  ENDMETHOD.

  METHOD model_init.

    " the sample data began anew (roundtrip_begin)
    DATA(lv_is_sample) = is_sample( ).

    DATA(lv_module) = COND string( WHEN mv_module IS NOT INITIAL
                                   THEN mv_module
                                   ELSE client->get_start_param( `module` ) ).
    mo_host    = host_create( lv_module ).
    host_label = mo_host->get_label( ).
    IF lv_is_sample = abap_true AND host_label IS INITIAL.
      " a host that says nothing about its sample data: the worker still
      " sees that this is no system
      host_label = `Sample data - nothing reaches a system.`.
    ENDIF.
    warehouse = to_upper( client->get_start_param( `lgnum` ) ).
    IF warehouse IS INITIAL.
      warehouse = to_upper( mv_start_warehouse ).
    ENDIF.
    IF warehouse IS INITIAL.
      warehouse = to_upper( mo_host->get_warehouse( ) ).
    ENDIF.

    DATA(lv_process) = to_upper( COND string( WHEN mv_start_process IS NOT INITIAL
                                              THEN mv_start_process
                                              ELSE client->get_start_param( `process` ) ) ).

    " a host that names its areas starts with their tiles - unless the
    " start names an area, or a process, whose area is opened then
    mv_screen = c_screen-menu.
    CLEAR mv_area.
    DATA(lo_registry) = registry( ).
    DATA(lt_area)     = lo_registry->get_areas( host_areas( ) ).
    IF lt_area IS NOT INITIAL.
      mv_screen = c_screen-areas.
      DATA(lv_area) = to_upper( COND string( WHEN mv_start_area IS NOT INITIAL
                                             THEN mv_start_area
                                             ELSE client->get_start_param( `area` ) ) ).
      IF lv_process IS NOT INITIAL.
        TRY.
            lv_area = lo_registry->get_info( lv_process )-area.
            IF NOT line_exists( lt_area[ id = lv_area ] ).
              lv_area = z2ui5_cl_mob_registry=>c_area_other.
            ENDIF.
          CATCH z2ui5_cx_mob_error.
            " no such process: the tiles
            CLEAR lv_process.
        ENDTRY.
      ENDIF.
      IF line_exists( lt_area[ id = lv_area ] ).
        mv_area   = lv_area.
        mv_screen = c_screen-menu.
      ENDIF.
    ENDIF.

    scan_state     = `None`.
    resource_state = `None`.
    DATA(lv_needs_warehouse) = area_current( )-needs_warehouse.
    IF warehouse IS INITIAL AND mv_area IS NOT INITIAL AND lv_needs_warehouse = abap_true.
      " the area opened at once: its host proposes the warehouse
      warehouse = to_upper( host( )->get_warehouse( ) ).
    ENDIF.
    IF warehouse IS INITIAL AND mv_screen = c_screen-menu AND lv_needs_warehouse = abap_true.
      message_set( `Enter the warehouse number` ).
    ENDIF.
    resource_refresh( ).
    " the browser names the device with its first answer (DEVICE_RESTORED)
    device_apply( ).

    " a launcher of one process opens it at once - back leads to the menu
    IF lv_process IS NOT INITIAL AND mv_screen = c_screen-menu
        AND ( warehouse IS NOT INITIAL OR lv_needs_warehouse = abap_false )
        AND line_exists( t_menu[ id = lv_process ] ).
      on_process( lv_process ).
    ENDIF.

  ENDMETHOD.

  METHOD device_apply.

    DATA lt_part TYPE string_table.

    ms_device = NEW z2ui5_cl_mob_device( )->get( io_settings  = host( )->get_settings( )
                                                    iv_warehouse = warehouse
                                                    iv_device    = device ).
    device = ms_device-device.

    " the resource of the device is proposed, never logged on to by itself
    IF ms_device-resource IS NOT INITIAL AND has_resource = abap_true AND logged_on = abap_false
        AND resource_question IS INITIAL.
      resource_scan = ms_device-resource.
      INSERT |proposes resource { ms_device-resource }| INTO TABLE lt_part.
    ENDIF.
    IF ms_device-wake_lock = abap_true.
      INSERT `keeps the screen on` INTO TABLE lt_part.
    ENDIF.
    IF ms_device-network = abap_true.
      INSERT `shows the network` INTO TABLE lt_part.
    ENDIF.
    IF ms_device-speech_out = abap_true.
      INSERT `says every step` INTO TABLE lt_part.
    ENDIF.
    IF ms_device-speech_in = abap_true.
      INSERT `takes a spoken quantity` INTO TABLE lt_part.
    ENDIF.
    IF ms_device-push = abap_true.
      INSERT |looks for new work every { ms_device-push_interval } s| INTO TABLE lt_part.
    ENDIF.
    IF ms_device-native_scan = abap_true.
      INSERT `scans with the device scanner in the native shell` INTO TABLE lt_part.
    ENDIF.
    IF ms_device-camera_scan = abap_true.
      INSERT `scans with the camera` INTO TABLE lt_part.
    ENDIF.
    IF ms_device-ocr = abap_true.
      INSERT `reads printed text with the camera` INTO TABLE lt_part.
    ENDIF.

    DATA(lv_features) = concat_lines_of( table = lt_part
                                         sep   = `, ` ).
    device_info = COND #(
        WHEN ms_device-device IS INITIAL
        THEN |This device has no name yet - name it, and the warehouse knows what it does. Until then it { lv_features }.|
        WHEN ms_device-set_up = abap_true
        THEN |{ ms_device-device } { lv_features }.|
        ELSE |Nothing is set up for { ms_device-device } - it { lv_features }.| ).

    " a new interval or a profile without push takes effect at once
    CLEAR mv_push_failed.
    IF ms_device-push = abap_false.
      CLEAR push_info.
    ENDIF.

  ENDMETHOD.

  METHOD on_device_restored.

    " the browser answered once - it is not asked again
    mv_device_known = abap_true.
    DATA(lv_before) = ms_device.
    device_apply( ).
    IF ms_device <> lv_before AND mv_screen = c_screen-menu.
      view_display( ).
    ENDIF.

  ENDMETHOD.

  METHOD on_device_save.

    device = z2ui5_cl_mob_device=>name( device ).
    mv_device_known = abap_true.
    " an empty name removes it from the browser
    s_storage = VALUE #( type   = `local`
                         prefix = storage_prefix( )
                         key    = c_storage_key
                         value  = device ).
    client->follow_up_action( val   = z2ui5_if_client=>cs_event-store_data
                              t_arg = VALUE #( ( |${ client->_bind( s_storage ) }| ) ) ).
    device_apply( ).
    message_set( iv_text = COND #( WHEN device IS INITIAL
                                   THEN `This device has no name any more`
                                   ELSE |This device is { device } - the browser keeps the name| )
                 iv_type = `Success` ).
    IF mv_screen = c_screen-menu.
      view_display( ).
    ENDIF.

  ENDMETHOD.

  METHOD view_device_header.

    IF ms_device-network = abap_false.
      RETURN.
    ENDIF.

    " measured in the browser; the sample data have no server to ping -
    " there only the online flag of the browser counts
    DATA(lv_is_sample) = is_sample( ).
    z2ui5_cl_cci_net_status=>render(
        view        = page
        status      = client->_bind( net_status )
        latency     = client->_bind( net_latency )
        quality     = client->_bind( net_quality )
        ping        = z2ui5_cl_cci=>bool( xsdbool( lv_is_sample = abap_false ) )
        pingurl     = COND #( WHEN lv_is_sample = abap_false THEN c_ping_url )
        showtext    = `true`
        showquality = `true`
        showdetails = z2ui5_cl_cci=>bool( xsdbool( lv_is_sample = abap_false ) ) ).

  ENDMETHOD.

  METHOD view_device_controls.

    " the screen of the device stays on while the scanner is shown -
    " nobody taps a scanner between two scans
    z2ui5_cl_cci_wake_lock=>render( view   = box
                                    active = z2ui5_cl_cci=>bool( ms_device-wake_lock ) ).

    IF ms_device-speech_out = abap_true OR ms_device-speech_in = abap_true.
      z2ui5_cl_cci_speech=>render( view      = box
                                   text      = client->_bind( speak_text )
                                   trigger   = client->_bind( speak_trigger )
                                   lang      = ms_device-speech_lang
                                   enabled   = z2ui5_cl_cci=>bool( ms_device-speech_out )
                                   listen    = client->_bind( listen )
                                   heard     = client->_bind( heard )
                                   status    = client->_bind( speech_status )
                                   canlisten = client->_bind( can_listen )
                                   onresult  = client->_event( `HEARD` )
                                   onerror   = client->_event( val = `SPEECH_ERROR`
                                                               arg = `${$parameters>/reason}` ) ).
    ENDIF.

    " the push channel of the device, where the system has one
    IF ms_device-push = abap_true AND ms_device-push_path IS NOT INITIAL AND mv_push_failed = abap_false.
      box->tag( n = `Websocket` ns = `z2ui5`
          )->a( n = `path`     v = ms_device-push_path
          )->a( n = `value`    v = client->_bind( push_message )
          )->a( n = `received` v = client->_event( `PUSH_RECEIVED` )
          )->a( n = `error`    v = client->_event( val = `PUSH_ERROR`
                                                   arg = `${$parameters>/message}` ) ).
    ENDIF.

  ENDMETHOD.

  METHOD push_arm.

    DATA(lv_interval) = 0.
    IF ms_device-push = abap_true AND logged_on = abap_true AND warehouse IS NOT INITIAL
        AND host( ) IS INSTANCE OF z2ui5_if_mob_inbox.
      lv_interval = ms_device-push_interval.
    ENDIF.

    IF lv_interval = mv_push_armed.
      RETURN.
    ENDIF.

    IF lv_interval = 0.
      client->follow_up_action( z2ui5_if_client=>cs_event-stop_timer ).
      CLEAR push_info.
    ELSE.
      " repeats by itself, without the busy indicator - the worker goes on
      " scanning while the device looks
      client->follow_up_action( val   = z2ui5_if_client=>cs_event-start_timer
                                t_arg = VALUE #( ( `PUSH_TICK` )
                                                 ( |{ lv_interval * 1000 }| )
                                                 ( `X` )
                                                 ( `X` ) ) ).
      IF mv_push_failed = abap_false.
        push_info = |New work for { mv_resource } arrives by itself - looked for every { lv_interval } seconds|.
      ENDIF.
    ENDIF.
    mv_push_armed = lv_interval.

  ENDMETHOD.

  METHOD inbox_check.

    IF logged_on = abap_false OR ms_device-push = abap_false
        OR host( ) IS NOT INSTANCE OF z2ui5_if_mob_inbox.
      RETURN.
    ENDIF.

    DATA(lt_notice) = CAST z2ui5_if_mob_inbox( host( ) )->read( iv_warehouse = warehouse
                                                                   iv_resource  = mv_resource
                                                                   iv_device    = ms_device-device ).
    DATA(lv_index) = 1.
    LOOP AT lt_notice INTO DATA(ls_notice).
      IF ls_notice-id IS NOT INITIAL AND line_exists( mt_notice_seen[ table_line = ls_notice-id ] ).
        CONTINUE.
      ENDIF.
      INSERT ls_notice-id INTO TABLE mt_notice_seen.
      notice_show( is_notice = ls_notice
                   iv_index  = lv_index ).
      lv_index = lv_index + 1.
    ENDLOOP.

  ENDMETHOD.

  METHOD notice_show.

    IF is_notice-text IS INITIAL.
      RETURN.
    ENDIF.
    " on top, so the worker sees it on either screen
    INSERT VALUE #( text = is_notice-text
                    type = COND #( WHEN is_notice-urgent = abap_true THEN `Warning` ELSE `Information` ) )
           INTO t_message INDEX iv_index.
    IF iv_index = 1.
      client->message_toast_display( is_notice-text ).
      speak( is_notice-text ).
    ENDIF.

  ENDMETHOD.

  METHOD speak.

    IF ms_device-speech_out = abap_false OR iv_text IS INITIAL.
      RETURN.
    ENDIF.
    speak_text    = iv_text.
    speak_trigger = speak_trigger + 1.
    mv_spoken     = iv_text.

  ENDMETHOD.

  METHOD speech_update.

    IF ms_device-speech_out = abap_false OR mv_screen <> c_screen-process.
      RETURN.
    ENDIF.

    " an error is said every time - the worker did not look
    LOOP AT t_message INTO DATA(ls_message) WHERE type = `Error`.
      speak( ls_message-text ).
      RETURN.
    ENDLOOP.

    IF instruction <> mv_spoken.
      speak( instruction ).
    ENDIF.

  ENDMETHOD.

  METHOD on_heard.

    DATA(lv_heard) = condense( heard ).
    CLEAR heard.
    IF lv_heard IS INITIAL OR ms_device-speech_in = abap_false.
      RETURN.
    ENDIF.

    IF zabaputil_cl_util_util_context=>check_is_number_text( lv_heard ) = abap_false.
      message_set( iv_text = |Say a quantity - understood: { lv_heard }|
                   iv_type = `Warning` ).
      RETURN.
    ENDIF.

    TRY.
        DATA(ls_run) = run_get( ).
        DATA(lt_kind) = ls_run-flow->expected_kinds( ms_context ).
        IF NOT line_exists( lt_kind[ table_line = z2ui5_if_mob_types=>c_kind-quantity ] ).
          message_set( iv_text = |No quantity is asked for now - understood: { lv_heard }|
                       iv_type = `Warning` ).
          RETURN.
        ENDIF.
      CATCH z2ui5_cx_mob_error INTO DATA(lx_error).
        message_set( iv_text = lx_error->get_text( )
                     iv_type = `Error` ).
        RETURN.
    ENDTRY.

    " as a quantity token: plain notation with a decimal point
    DATA(lv_quantity) = zabaputil_cl_util_util_context=>conv_string_to_number( lv_heard ).
    on_scan( iv_raw  = |{ lv_quantity }|
             iv_kind = z2ui5_if_mob_types=>c_kind-quantity ).

  ENDMETHOD.

  METHOD on_camera.

    " every code of the picture, in the order the camera read them - as if
    " each had been scanned; counted labels: each code with its number
    DATA(lt_code) = CORRESPONDING z2ui5_cl_mob_feed=>ty_t_code( t_code ).
    CLEAR t_code.
    feed( z2ui5_cl_mob_feed=>of_camera( it_code  = lt_code
                                        iv_count = xsdbool( camera_mode = z2ui5_cl_cci_barcode_scan=>cs_mode-count ) ) ).

  ENDMETHOD.

  METHOD on_ocr.

    DATA(lt_entry) = z2ui5_cl_mob_feed=>of_text( ocr_text ).
    CLEAR ocr_text.
    IF lt_entry IS INITIAL.
      message_set( iv_text = `No text was read in the picture - take it again, closer and straight on`
                   iv_type = `Warning` ).
      RETURN.
    ENDIF.

    " a type plate has more lines than the step wants: the first it takes
    IF feed( it_entry = lt_entry
             iv_first = abap_true ) = abap_false AND mv_screen = c_screen-process.
      DATA lt_line TYPE string_table.
      LOOP AT lt_entry INTO DATA(ls_entry).
        INSERT ls_entry-value INTO TABLE lt_line.
      ENDLOOP.
      message_add( iv_text = |Read in the picture: { concat_lines_of( table = lt_line
                                                                       sep   = ` / ` ) }|
                   iv_type = `Information` ).
    ENDIF.

  ENDMETHOD.

  METHOD feed.

    " result: at least one entry was not refused
    DATA lv_taken TYPE abap_bool.

    LOOP AT it_entry INTO DATA(ls_entry).
      " the count of a code that was not taken has nothing to count
      IF ls_entry-follows = abap_true AND lv_taken = abap_false.
        CONTINUE.
      ENDIF.
      CLEAR scan_state.
      on_scan( iv_raw  = ls_entry-value
               iv_kind = ls_entry-kind ).
      IF mv_screen <> c_screen-process.
        EXIT.
      ENDIF.
      lv_taken = xsdbool( scan_state = `Success` ).
      IF scan_state <> `Error` AND scan_state IS NOT INITIAL.
        result = abap_true.
        IF iv_first = abap_true.
          EXIT.
        ENDIF.
      ENDIF.
    ENDLOOP.

  ENDMETHOD.

ENDCLASS.
