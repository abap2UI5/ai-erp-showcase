"! <p class="shorttext synchronized" lang="en">Exceptions - the app</p>
"!
"! Start with: <em>?app_start=zcerp_cl_ewm_exc_app</em>
"! (with <em>&source=demo</em> for the sample warehouse, without a system,
"! and <em>&warehouse=...</em> to read a warehouse at once)
"!
"! What went wrong in an EWM warehouse, on one screen: the warehouse tasks
"! confirmed with a difference in the last hours, the queues whose oldest
"! open task waits too long, and the postings of the scanner app that failed
"! today. Three tiles count them, a list below each tile shows them. Below
"! them the photo of a damage: taken or picked, cut, turned and made small
"! (z2ui5_cl_cci_image_crop: JPEG, at most c_photo_pixels pixels and
"! c_photo_bytes bytes), then marked (z2ui5_cl_cci_image_markup). The
"! screen is German, the code is English.
"!
"! The data come from a <em>zcerp_if_ewm_exc_source</em>:
"! zcerp_cl_ewm_exc_source_live, which reads through business-api and the
"! application log. With <em>source=demo</em> business-api answers with its
"! mock - the sample warehouse W100 - and no log is read
"! (zcerp_cl_99_app, the common entry, in every roundtrip).
CLASS zcerp_cl_ewm_exc_app DEFINITION
  INHERITING FROM zcerp_cl_99_app
  PUBLIC
  FINAL
  CREATE PUBLIC.

  PUBLIC SECTION.

    "! The differences of that many hours are read
    CONSTANTS c_hours TYPE i VALUE 24.
    "! A queue whose oldest open task waits longer hangs
    CONSTANTS c_minutes_stuck TYPE i VALUE 120.
    "! The photo is made at most that many pixels wide and high
    CONSTANTS c_photo_pixels TYPE i VALUE 1280.
    "! ... and at most that many bytes large
    CONSTANTS c_photo_bytes TYPE i VALUE 262144.

    " One queue, as the monitor judges it
    TYPES:
      BEGIN OF ty_s_queue_state,
        queue  TYPE string,
        tasks  TYPE i,
        " minutes of the oldest open task
        oldest TYPE i,
        stuck  TYPE abap_bool,
      END OF ty_s_queue_state.
    TYPES ty_t_queue_state TYPE STANDARD TABLE OF ty_s_queue_state WITH EMPTY KEY.

    " ONLY bound data here - PUBLIC attributes are serialized every roundtrip
    TYPES:
      BEGIN OF ty_s_tile,
        key    TYPE string,
        title  TYPE string,
        value  TYPE string,
        footer TYPE string,
        " Good when there is nothing, Error otherwise
        color  TYPE string,
      END OF ty_s_tile,
      BEGIN OF ty_s_difference,
        task       TYPE string,
        queue      TYPE string,
        product    TYPE z2ui5_cl_utk_layo_builder=>ty_s_cell_objident,
        source_bin TYPE string,
        planned    TYPE string,
        confirmed  TYPE string,
        difference TYPE z2ui5_cl_utk_layo_builder=>ty_s_cell_objnumber,
        resource   TYPE string,
        user       TYPE string,
        age        TYPE string,
      END OF ty_s_difference,
      BEGIN OF ty_s_queue,
        queue  TYPE string,
        tasks  TYPE string,
        oldest TYPE string,
        state  TYPE string,
      END OF ty_s_queue,
      BEGIN OF ty_s_error,
        time      TYPE string,
        process   TYPE string,
        reference TYPE string,
        user      TYPE string,
        text      TYPE string,
      END OF ty_s_error.
    TYPES ty_t_tile TYPE STANDARD TABLE OF ty_s_tile WITH EMPTY KEY.
    TYPES ty_t_difference TYPE STANDARD TABLE OF ty_s_difference WITH EMPTY KEY.
    TYPES ty_t_queue TYPE STANDARD TABLE OF ty_s_queue WITH EMPTY KEY.
    TYPES ty_t_error TYPE STANDARD TABLE OF ty_s_error WITH EMPTY KEY.

    DATA warehouse    TYPE string.
    DATA t_tile       TYPE ty_t_tile.
    DATA t_difference TYPE ty_t_difference.
    DATA t_queue      TYPE ty_t_queue.
    DATA t_error      TYPE ty_t_error.
    " the layouts of the three lists (ui-toolkit) - users arrange and save them
    DATA difference_layout TYPE REF TO z2ui5_cl_utk_layo_manager.
    DATA queue_layout      TYPE REF TO z2ui5_cl_utk_layo_manager.
    DATA error_layout      TYPE REF TO z2ui5_cl_utk_layo_manager.
    DATA difference_title  TYPE string.
    DATA queue_title       TYPE string.
    DATA error_title       TYPE string.
    " what the last reading has to say, shown as a strip above the tiles
    " a photo of the damage and the marks drawn on it (z2ui5_cl_cci_image_markup):
    " the photo cut and made small (z2ui5_cl_cci_image_crop), the photo being
    " marked - the last one applied in the crop -, the PNG with the marks, the
    " one taken over
    DATA cropped     TYPE string.
    DATA photo       TYPE string.
    DATA markup      TYPE string.
    DATA marked      TYPE string.
    DATA photo_info  TYPE string.

    "! What the line under the photo says about a photo cut and made small
    "! @parameter cropped | the photo as a data URL; empty: removed
    CLASS-METHODS photo_text
      IMPORTING
        cropped       TYPE string
      RETURNING
        VALUE(result) TYPE string.

    "! What the line under the photo says about the marks
    "! @parameter markup | the PNG with the marks as a data URL
    CLASS-METHODS markup_text
      IMPORTING
        markup        TYPE string
      RETURNING
        VALUE(result) TYPE string.

    "! The queues of the open tasks: how many, how old the oldest, whether
    "! it waits longer than the limit. The queues that hang first, then by
    "! the age of their oldest task.
    CLASS-METHODS queues_judge
      IMPORTING
        tasks         TYPE zcerp_if_ewm_exc_source=>ty_t_open
        minutes       TYPE i DEFAULT c_minutes_stuck
      RETURNING
        VALUE(result) TYPE ty_t_queue_state.

    "! The tile of one of the three lists
    CLASS-METHODS tile_of
      IMPORTING
        key           TYPE string
        title         TYPE string
        count         TYPE i
        footer        TYPE string
      RETURNING
        VALUE(result) TYPE ty_s_tile.

  PROTECTED SECTION.
    METHODS app_main REDEFINITION.
    DATA client      TYPE REF TO z2ui5_if_client.
    DATA source      TYPE REF TO zcerp_if_ewm_exc_source.

    METHODS view_display.
    METHODS layouts_init.
    METHODS on_event.
    METHODS data_load.
    METHODS info_add
      IMPORTING
        messages TYPE string_table
        type     TYPE string DEFAULT `Warning`.

  PRIVATE SECTION.
ENDCLASS.


CLASS zcerp_cl_ewm_exc_app IMPLEMENTATION.

  METHOD app_main.

    me->client = client.

    IF client->check_on_init( ).
      warehouse = to_upper( condense( client->get_start_param( `warehouse` ) ) ).
      source = NEW zcerp_cl_ewm_exc_source_live( ).
      IF warehouse IS INITIAL.
        warehouse = user_default( `/SCWM/LGN` ).
      ENDIF.
      " on the sample data a photo of the sample warehouse - in the crop like
      " one taken, and to mark
      cropped = sample( `EWM_EXCEPTION_PHOTO` ).
      photo = cropped.
      photo_info = COND #( WHEN photo IS INITIAL
                           THEN `Take or choose a photo, cut it and mark what is damaged.`
                           ELSE `Sample photo - mark what is damaged.` ).
      layouts_init( ).
      IF warehouse IS NOT INITIAL.
        data_load( ).
      ELSE.
        info_add( messages = VALUE #( ( `Please enter a warehouse number and read.` ) )
                  type     = `Information` ).
      ENDIF.
      view_display( ).
    ELSEIF client->check_on_navigated( ).
      " back from the layout popup of one of the lists
      z2ui5_cl_utk_layo_pop=>take_over( client = client layout = difference_layout ).
      z2ui5_cl_utk_layo_pop=>take_over( client = client layout = queue_layout ).
      z2ui5_cl_utk_layo_pop=>take_over( client = client layout = error_layout ).
      view_display( ).
    ELSEIF client->check_on_event( ).
      on_event( ).
    ENDIF.

  ENDMETHOD.

  METHOD view_display.

    DATA(view) = z2ui5_cl_ui5_view_builder=>factory( ).

    DATA(root) = view->ele( n = `View` ns = `mvc`
        )->a( n = `xmlns`       v = `sap.m`
        )->a( n = `xmlns:core` v = `sap.ui.core`
        )->a( n = `xmlns:mvc`   v = `sap.ui.core.mvc` ).

    z2ui5_cl_cci=>xmlns( root ).

    DATA(page) = root->a( n = `displayBlock` v = `true`
        )->a( n = `height`       v = `100%`

        )->ele( `Page`
            )->a( n = `class` v = `erpPage erpWork` ).
    zcerp_cl_99_showcase=>toolbar( page = page title = `AI ERP Showcase` icon = `sap-icon://factory`
        back = COND #( WHEN client->check_app_prev_stack( ) = abap_true THEN client->_event_nav_app_leave( ) ) ).

    DATA(box) = zcerp_cl_99_showcase=>workspace( page = page app = `ZCERP_CL_EWM_EXC_APP`
        title = `Exceptions` ).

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
                )->a( n = `width`  v = `8rem`
                )->a( n = `submit` v = client->_event( `READ` )
        )->end(

        )->tag( `Button`
            )->a( n = `text`  v = `Read`
            )->a( n = `icon`  v = `sap-icon://refresh`
            )->a( n = `type`  v = `Emphasized`
            )->a( n = `press` v = client->_event( `READ` ) ).

    strip->set_output( client      = client
                       view        = box
                       style_class = `sapUiSmallMarginTop` ).

    box->ele( `FlexBox`
        )->a( n = `wrap`  v = `Wrap`
        )->a( n = `class` v = `sapUiSmallMarginTop`
        )->a( n = `items` v = client->_bind( t_tile )

        )->ele( `GenericTile`
            )->a( n = `header`    v = `{TITLE}`
            )->a( n = `frameType` v = `OneByOne`
            )->a( n = `class`     v = `sapUiTinyMarginEnd sapUiTinyMarginTop`

            )->ele( `TileContent`
                )->a( n = `footer` v = `{FOOTER}`

                )->tag( `NumericContent`
                    )->a( n = `value`      v = `{VALUE}`
                    )->a( n = `valueColor` v = `{COLOR}`
                    )->a( n = `withMargin` v = `false` ).

    z2ui5_cl_utk_layo_builder=>xml_build_table(
        i_data         = REF #( t_difference )
        i_no_data_text = |No differences in the last { c_hours } hours|
        i_xml          = box->ele( `VBox` )->a( n = `class` v = `sapUiMediumMarginTop` )
        i_client       = client
        i_layout       = difference_layout
        i_headertext   = client->_bind( difference_title )
        i_col_sort     = abap_true ).

    z2ui5_cl_utk_layo_builder=>xml_build_table(
        i_data         = REF #( t_queue )
        i_no_data_text = `No open warehouse tasks`
        i_xml          = box->ele( `VBox` )->a( n = `class` v = `sapUiMediumMarginTop` )
        i_client       = client
        i_layout       = queue_layout
        i_headertext   = client->_bind( queue_title )
        i_col_sort     = abap_true ).

    z2ui5_cl_utk_layo_builder=>xml_build_table(
        i_data         = REF #( t_error )
        i_no_data_text = `No posting errors today`
        i_xml          = box->ele( `VBox` )->a( n = `class` v = `sapUiMediumMarginTop` )
        i_client       = client
        i_layout       = error_layout
        i_headertext   = client->_bind( error_title )
        i_col_sort     = abap_true ).

    " the photo of a damage: taken or picked on the device, cut, turned and
    " made small, marked with arrows, circles and words, taken over as a PNG
    DATA(photo_panel) = box->ele( `Panel`
        )->a( n = `headerText` v = `Mark the photo of the exception`
        )->a( n = `expandable` v = `true`
        )->a( n = `expanded`   v = `true`
        )->a( n = `class`      v = `sapUiMediumMarginTop` ).

    z2ui5_cl_cci_image_crop=>render(
        view      = photo_panel
        value     = client->_bind( cropped )
        maxwidth  = |{ c_photo_pixels }|
        maxheight = |{ c_photo_pixels }|
        maxbytes  = |{ c_photo_bytes }|
        mimetype  = z2ui5_cl_cci_image_crop=>cs_type-jpeg
        capture   = z2ui5_cl_cci_image_crop=>cs_capture-environment
        height    = `16rem`
        change    = client->_event( `PHOTO` ) ).

    photo_panel->ele( `HBox`
        )->a( n = `alignItems` v = `Center`
        )->a( n = `wrap`       v = `Wrap`
        )->a( n = `class`      v = `sapUiSmallMarginTopBottom`

        )->tag( `Button`
            )->a( n = `text`  v = `Apply markings`
            )->a( n = `icon`  v = `sap-icon://accept`
            )->a( n = `type`  v = `Emphasized`
            )->a( n = `press` v = client->_event( `PHOTO_TAKE` )
        )->tag( `Button`
            )->a( n = `text`  v = `Discard markings`
            )->a( n = `icon`  v = `sap-icon://eraser`
            )->a( n = `press` v = client->_event( `PHOTO_DISCARD` )
            )->a( n = `class` v = `sapUiTinyMarginBegin`
        )->tag( `Text`
            )->a( n = `text`  v = client->_bind( photo_info )
            )->a( n = `class` v = `sapUiSmallMarginBegin` ).

    z2ui5_cl_cci_image_markup=>render(
        view   = photo_panel
        src    = client->_bind( photo )
        value  = client->_bind( markup )
        tool   = z2ui5_cl_cci_image_markup=>cs_tool-arrow
        colors = `#bb0000,#e9730c,#0a6ed1,#ffffff`
        color  = `#bb0000`
        height = `420px`
        change = client->_event( `MARKED` ) ).

    photo_panel->tag( `Image`
        )->a( n = `src`     v = client->_bind( marked )
        )->a( n = `width`   v = `320px`
        )->a( n = `visible` v = `{= !!${` && client->_bind_path( marked ) && `} }`
        )->a( n = `class`   v = `sapUiSmallMarginTop` ).

    client->view_display( view->stringify( ) ).

  ENDMETHOD.

  METHOD layouts_init.

    DATA(lv_app) = zabaputil_cl_util_util_context=>rtti_get_classname_by_ref( me ).

    difference_layout = z2ui5_cl_utk_layo_manager=>factory(
        data     = REF #( t_difference )
        control  = z2ui5_cl_utk_layo_manager=>m_table
        handle01 = lv_app
        handle02 = `DIFFERENCES`
        t_column = VALUE #( ( fname = `TASK`       text = `Warehouse task` width = `9rem` )
                            ( fname = `QUEUE`      text = `Queue` width = `7rem` )
                            ( fname = `PRODUCT`    text = `Product` )
                            ( fname = `SOURCE_BIN` text = `Source bin` width = `7rem` )
                            ( fname = `PLANNED`    text = `Target` width = `5rem` halign = `End` )
                            ( fname = `CONFIRMED`  text = `Actual` width = `5rem` halign = `End` )
                            ( fname = `DIFFERENCE` text = `Difference` width = `7rem` halign = `End` )
                            ( fname = `RESOURCE`   text = `Resource` width = `6rem` )
                            ( fname = `USER`       text = `User` width = `7rem` )
                            ( fname = `AGE`        text = `Age` width = `7rem` halign = `End` ) ) ).

    queue_layout = z2ui5_cl_utk_layo_manager=>factory(
        data     = REF #( t_queue )
        control  = z2ui5_cl_utk_layo_manager=>m_table
        handle01 = lv_app
        handle02 = `QUEUES`
        t_column = VALUE #( ( fname = `QUEUE`  text = `Queue` )
                            ( fname = `TASKS`  text = `Open tasks` width = `8rem` halign = `End` )
                            ( fname = `OLDEST` text = `Oldest` width = `8rem` halign = `End` )
                            ( fname = `STATE`  text = `State` width = `8rem` ) ) ).

    error_layout = z2ui5_cl_utk_layo_manager=>factory(
        data     = REF #( t_error )
        control  = z2ui5_cl_utk_layo_manager=>m_table
        handle01 = lv_app
        handle02 = `ERRORS`
        t_column = VALUE #( ( fname = `TIME`      text = `Time` width = `5rem` )
                            ( fname = `PROCESS`   text = `Process` width = `9rem` )
                            ( fname = `REFERENCE` text = `Document` width = `9rem` )
                            ( fname = `USER`      text = `User` width = `7rem` )
                            ( fname = `TEXT`      text = `Message` ) ) ).

  ENDMETHOD.

  METHOD on_event.

    CASE client->get_event( ).
      WHEN `READ`.
        data_load( ).
      WHEN `PHOTO`.
        " a new photo, cut and made small - or removed; the marks of the last
        " one are gone
        photo = cropped.
        CLEAR: markup, marked.
        photo_info = photo_text( cropped ).
      WHEN `MARKED`.
        photo_info = markup_text( markup ).
      WHEN `PHOTO_TAKE`.
        IF markup IS INITIAL.
          client->message_toast_display( `Please mark something on the photo first.` ).
          RETURN.
        ENDIF.
        marked = markup.
        photo_info = |Photo with markings applied: { markup_text( markup ) }|.
      WHEN `PHOTO_DISCARD`.
        " an empty value takes the marks off the picture
        CLEAR: markup, marked.
        photo_info = `Markings discarded.`.
      WHEN OTHERS.
        " the settings and the column sort of the lists
        z2ui5_cl_utk_layo_pop=>on_event_layout( client = client
                                                layout = difference_layout
                                                data   = REF #( t_difference ) ).
        z2ui5_cl_utk_layo_pop=>on_event_layout( client = client
                                                layout = queue_layout
                                                data   = REF #( t_queue ) ).
        z2ui5_cl_utk_layo_pop=>on_event_layout( client = client
                                                layout = error_layout
                                                data   = REF #( t_error ) ).
    ENDCASE.

  ENDMETHOD.

  METHOD data_load.

    CLEAR: t_tile, t_difference, t_queue, t_error, difference_title, queue_title, error_title.
    strip->clear( ).

    warehouse = to_upper( condense( warehouse ) ).
    IF warehouse IS INITIAL.
      info_add( VALUE #( ( `Please enter a warehouse number.` ) ) ).
      RETURN.
    ENDIF.

    TRY.
        source->differences_read( EXPORTING warehouse   = warehouse
                                            hours       = c_hours
                                  IMPORTING differences = DATA(lt_difference)
                                            messages    = DATA(lt_message) ).
        info_add( lt_message ).
        source->open_read( EXPORTING warehouse = warehouse
                           IMPORTING tasks     = DATA(lt_open)
                                     messages  = lt_message ).
        info_add( lt_message ).
        source->errors_read( EXPORTING day      = zabaputil_cl_util_util_context=>time_get_utc_now( )-date
                             IMPORTING errors   = DATA(lt_error)
                                       messages = lt_message ).
        info_add( messages = lt_message
                  type     = `Information` ).
      CATCH cx_root INTO DATA(lx_error).
        info_add( messages = VALUE #( ( lx_error->get_text( ) ) )
                  type     = `Error` ).
        RETURN.
    ENDTRY.

    LOOP AT lt_difference INTO DATA(ls_difference).
      INSERT VALUE #(
          task       = ls_difference-task
          queue      = ls_difference-queue
          product    = VALUE #( title = ls_difference-product
                                text  = ls_difference-description )
          source_bin = ls_difference-source_bin
          planned    = zabaputil_cl_util_util_context=>conv_number_to_string_short( ls_difference-planned )
          confirmed  = zabaputil_cl_util_util_context=>conv_number_to_string_short( ls_difference-confirmed )
          difference = VALUE #( number = zabaputil_cl_util_util_context=>conv_number_to_string_short( ls_difference-difference )
                                unit   = ls_difference-unit
                                state  = `Error` )
          resource   = ls_difference-resource
          user       = ls_difference-user
          age        = zcerp_cl_ewm_queue_app=>age_text( ls_difference-age ) ) INTO TABLE t_difference.
    ENDLOOP.

    DATA(lt_state) = queues_judge( lt_open ).
    LOOP AT lt_state INTO DATA(ls_state).
      INSERT VALUE #( queue  = COND #( WHEN ls_state-queue IS INITIAL THEN `without queue` ELSE ls_state-queue )
                      tasks  = |{ ls_state-tasks }|
                      oldest = zcerp_cl_ewm_queue_app=>age_text( ls_state-oldest )
                      state  = COND #( WHEN ls_state-stuck = abap_true THEN `stuck` ELSE `running` ) ) INTO TABLE t_queue.
    ENDLOOP.
    DATA(lv_stuck) = REDUCE i( INIT n = 0 FOR s IN lt_state WHERE ( stuck = abap_true ) NEXT n = n + 1 ).

    LOOP AT lt_error INTO DATA(ls_error).
      INSERT VALUE #( time      = |{ ls_error-log_time TIME = ISO }|
                      process   = ls_error-process
                      reference = ls_error-reference
                      user      = ls_error-user
                      text      = ls_error-text ) INTO TABLE t_error.
    ENDLOOP.

    difference_title = |Confirmed with difference, last { c_hours } hours ({ lines( t_difference ) })|.
    queue_title      = |Queues - stuck: oldest open task over { zcerp_cl_ewm_queue_app=>age_text( c_minutes_stuck ) } ({ lv_stuck } of { lines( t_queue ) })|.
    error_title      = |Posting errors of the scanner app today ({ lines( t_error ) })|.

    t_tile = VALUE #( ( tile_of( key    = `DIFFERENCES`
                                 title  = `Differences`
                                 count  = lines( t_difference )
                                 footer = |last { c_hours } hours| ) )
                      ( tile_of( key    = `QUEUES`
                                 title  = `Stuck queues`
                                 count  = lv_stuck
                                 footer = |of { lines( t_queue ) } queues| ) )
                      ( tile_of( key    = `ERRORS`
                                 title  = `Posting errors`
                                 count  = lines( t_error )
                                 footer = `today` ) ) ).

  ENDMETHOD.

  METHOD info_add.

    IF messages IS INITIAL.
      RETURN.
    ENDIF.
    " the worst type wins
    DATA(lv_type) = strip->mv_type.
    IF type = `Error` OR ( type = `Warning` AND lv_type <> `Error` ) OR strip->mv_visible = abap_false.
      lv_type = type.
    ENDIF.
    strip->set( val  = condense( |{ strip->mv_text } { concat_lines_of( table = messages sep = ` ` ) }| )
                type = lv_type ).

  ENDMETHOD.

  METHOD queues_judge.

    DATA lt_state TYPE SORTED TABLE OF ty_s_queue_state WITH UNIQUE KEY queue.

    LOOP AT tasks INTO DATA(ls_task).
      ASSIGN lt_state[ queue = ls_task-queue ] TO FIELD-SYMBOL(<ls_state>).
      IF sy-subrc <> 0.
        INSERT VALUE #( queue = ls_task-queue ) INTO TABLE lt_state ASSIGNING <ls_state>.
      ENDIF.
      <ls_state>-tasks = <ls_state>-tasks + 1.
      IF ls_task-age > <ls_state>-oldest.
        <ls_state>-oldest = ls_task-age.
      ENDIF.
    ENDLOOP.

    LOOP AT lt_state INTO DATA(ls_state).
      ls_state-stuck = xsdbool( ls_state-oldest > minutes ).
      INSERT ls_state INTO TABLE result.
    ENDLOOP.
    SORT result BY stuck DESCENDING oldest DESCENDING queue ASCENDING.

  ENDMETHOD.

  METHOD photo_text.

    IF cropped IS INITIAL.
      result = `Photo removed.`.
      RETURN.
    ENDIF.
    " a data URL in base64: four characters carry three bytes
    result = |Photo of { strlen( cropped ) * 3 / 4 / 1024 DECIMALS = 0 } kB taken - now mark what is damaged.|.

  ENDMETHOD.

  METHOD markup_text.

    IF markup IS INITIAL.
      result = `No marking.`.
      RETURN.
    ENDIF.
    " a data URL in base64: four characters carry three bytes
    result = |{ strlen( markup ) * 3 / 4 / 1024 DECIMALS = 0 } kB PNG with markings|.

  ENDMETHOD.

  METHOD tile_of.

    result = VALUE #( key    = key
                      title  = title
                      value  = |{ count }|
                      footer = footer
                      color  = COND #( WHEN count = 0 THEN `Good` ELSE `Error` ) ).

  ENDMETHOD.

ENDCLASS.
