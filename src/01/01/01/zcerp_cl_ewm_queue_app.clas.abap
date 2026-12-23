"! <p class="shorttext synchronized" lang="en">Work queue - the app</p>
"!
"! Start with: <em>?app_start=zcerp_cl_ewm_queue_app</em>
"! (with <em>&source=demo</em> for the sample warehouse, without a system,
"! and <em>&warehouse=...</em> to read a warehouse at once)
"!
"! The open work of an EWM warehouse, without the classic GUI monitor: one tile
"! per queue with its open warehouse orders, its open warehouse tasks and
"! the age of its oldest piece of work. A tap on a queue lists its orders,
"! a tap on an order its tasks. An order that hangs on a resource can be
"! taken from it, so that it goes back to its queue. The screen is German,
"! the code is English.
"!
"! The work comes from a <em>zcerp_if_ewm_queue_source</em>:
"! zcerp_cl_ewm_queue_source_live, which reads through business-api. With
"! <em>source=demo</em> business-api answers with its mock - the sample
"! warehouse W100 - and an order taken from its resource stays taken for the
"! session (zcerp_cl_99_app, the common entry, in every roundtrip).
CLASS zcerp_cl_ewm_queue_app DEFINITION
  INHERITING FROM zcerp_cl_99_app
  PUBLIC
  FINAL
  CREATE PUBLIC.

  PUBLIC SECTION.

    "! Work older than that many minutes is shown as critical
    CONSTANTS c_minutes_critical TYPE i VALUE 60.
    "! Work older than that many minutes is shown as an error
    CONSTANTS c_minutes_error TYPE i VALUE 240.

    " what one queue holds - counted, before it becomes a tile
    TYPES:
      BEGIN OF ty_s_queue_count,
        queue    TYPE string,
        orders   TYPE i,
        " orders a resource works on
        assigned TYPE i,
        tasks    TYPE i,
        " minutes of the oldest open order or task
        oldest   TYPE i,
      END OF ty_s_queue_count.
    TYPES ty_t_queue_count TYPE STANDARD TABLE OF ty_s_queue_count WITH EMPTY KEY.

    " ONLY bound data here - PUBLIC attributes are serialized every roundtrip
    TYPES:
      BEGIN OF ty_s_tile,
        queue     TYPE string,
        title     TYPE string,
        subheader TYPE string,
        tasks     TYPE string,
        footer    TYPE string,
        " Neutral, Critical or Error by the age of the oldest work
        color     TYPE string,
      END OF ty_s_tile,
      " the button of a row - a button of ui-toolkit's layouts that can be
      " switched off (i_t_cell_control)
      BEGIN OF ty_s_row_button,
        text        TYPE string,
        icon        TYPE string,
        enabled     TYPE abap_bool,
        press       TYPE string,
        press_value TYPE string,
      END OF ty_s_row_button,
      BEGIN OF ty_s_order,
        warehouse_order TYPE string,
        status          TYPE string,
        resource        TYPE string,
        wave            TYPE string,
        tasks           TYPE string,
        age             TYPE string,
        unassign        TYPE ty_s_row_button,
      END OF ty_s_order,
      BEGIN OF ty_s_task,
        task         TYPE string,
        process_type TYPE string,
        product      TYPE z2ui5_cl_utk_layo_builder=>ty_s_cell_objident,
        batch        TYPE string,
        quantity     TYPE z2ui5_cl_utk_layo_builder=>ty_s_cell_objnumber,
        source       TYPE string,
        destination  TYPE string,
        age          TYPE string,
      END OF ty_s_task.
    TYPES ty_t_tile TYPE STANDARD TABLE OF ty_s_tile WITH EMPTY KEY.
    TYPES ty_t_order TYPE STANDARD TABLE OF ty_s_order WITH EMPTY KEY.
    TYPES ty_t_task TYPE STANDARD TABLE OF ty_s_task WITH EMPTY KEY.

    DATA warehouse   TYPE string.
    DATA t_tile      TYPE ty_t_tile.
    DATA t_order     TYPE ty_t_order.
    DATA t_task      TYPE ty_t_task.
    " the layouts of the two lists (ui-toolkit) - users arrange and save them
    DATA order_layout TYPE REF TO z2ui5_cl_utk_layo_manager.
    DATA task_layout  TYPE REF TO z2ui5_cl_utk_layo_manager.
    DATA order_title TYPE string.
    DATA task_title  TYPE string.
    DATA has_orders  TYPE abap_bool.
    DATA has_tasks   TYPE abap_bool.

    "! The queues of a warehouse, counted from its open orders and tasks. A
    "! task without a queue of its own counts for the queue of its order;
    "! a queue is listed once, in alphabetical order.
    CLASS-METHODS queues_count
      IMPORTING
        orders        TYPE zcerp_if_ewm_queue_source=>ty_t_order
        tasks         TYPE zcerp_if_ewm_queue_source=>ty_t_task
      RETURNING
        VALUE(result) TYPE ty_t_queue_count.

    "! The tiles of the queues
    CLASS-METHODS tiles_map
      IMPORTING
        queues        TYPE ty_t_queue_count
      RETURNING
        VALUE(result) TYPE ty_t_tile.

    "! An age in minutes as the user reads it: 45 min, 2 h 05 min, 3 d 4 h
    CLASS-METHODS age_text
      IMPORTING
        minutes       TYPE i
      RETURNING
        VALUE(result) TYPE string.

    "! The status of a warehouse order in words
    CLASS-METHODS status_text
      IMPORTING
        status        TYPE clike
      RETURNING
        VALUE(result) TYPE string.

    "! Neutral, Critical or Error by the age of the oldest work
    CLASS-METHODS color_of
      IMPORTING
        minutes       TYPE i
      RETURNING
        VALUE(result) TYPE string.

  PROTECTED SECTION.
    METHODS app_main REDEFINITION.
    DATA client       TYPE REF TO z2ui5_if_client.
    DATA source       TYPE REF TO zcerp_if_ewm_queue_source.
    " the open work as read, and what the user tapped
    DATA mt_order     TYPE zcerp_if_ewm_queue_source=>ty_t_order.
    DATA mt_task      TYPE zcerp_if_ewm_queue_source=>ty_t_task.
    DATA mv_queue     TYPE string.
    DATA mv_has_queue TYPE abap_bool.
    DATA mv_order     TYPE string.

    METHODS view_display.
    METHODS layouts_init.
    METHODS on_event.
    METHODS work_load.
    METHODS orders_show
      IMPORTING
        queue TYPE string.
    METHODS tasks_show
      IMPORTING
        warehouse_order TYPE string.
    METHODS unassign
      IMPORTING
        warehouse_order TYPE string.

  PRIVATE SECTION.
ENDCLASS.


CLASS zcerp_cl_ewm_queue_app IMPLEMENTATION.

  METHOD app_main.

    me->client = client.

    IF client->check_on_init( ).
      warehouse = to_upper( condense( client->get_start_param( `warehouse` ) ) ).
      source = NEW zcerp_cl_ewm_queue_source_live( ).
      IF warehouse IS INITIAL.
        warehouse = user_default( `/SCWM/LGN` ).
      ENDIF.
      IF warehouse IS NOT INITIAL.
        work_load( ).
      ELSE.
        strip->set( `Please enter a warehouse number and read.` ).
      ENDIF.
      layouts_init( ).
      view_display( ).
    ELSEIF client->check_on_navigated( ).
      " back from the layout popup of one of the lists
      z2ui5_cl_utk_layo_pop=>take_over( client = client layout = order_layout ).
      z2ui5_cl_utk_layo_pop=>take_over( client = client layout = task_layout ).
      view_display( ).
    ELSEIF client->check_on_event( ).
      on_event( ).
    ENDIF.

  ENDMETHOD.

  METHOD view_display.

    DATA(view) = z2ui5_cl_ui5_view_builder=>factory( ).

    DATA(page) = view->ele( n = `View` ns = `mvc`
        )->a( n = `xmlns`        v = `sap.m`
        )->a( n = `xmlns:core` v = `sap.ui.core`
        )->a( n = `xmlns:mvc`    v = `sap.ui.core.mvc`
        )->a( n = `displayBlock` v = `true`
        )->a( n = `height`       v = `100%`

        )->ele( `Page`
            )->a( n = `class` v = `erpPage erpWork` ).
    zcerp_cl_99_showcase=>toolbar( page = page title = `AI ERP Showcase` icon = `sap-icon://factory`
        back = COND #( WHEN client->check_app_prev_stack( ) = abap_true THEN client->_event_nav_app_leave( ) ) ).

    DATA(box) = zcerp_cl_99_showcase=>workspace( page = page app = `ZCERP_CL_EWM_QUEUE_APP`
        title = `Workload` ).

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
            )->a( n = `subheader` v = `{SUBHEADER}`
            )->a( n = `frameType` v = `TwoByOne`
            )->a( n = `class`     v = `sapUiTinyMarginEnd sapUiTinyMarginTop`
            )->a( n = `press`     v = client->_event( val = `QUEUE` arg = `${QUEUE}` )

            )->ele( `TileContent`
                )->a( n = `footer` v = `{FOOTER}`
                )->a( n = `unit`   v = `Tasks`

                )->tag( `NumericContent`
                    )->a( n = `value`      v = `{TASKS}`
                    )->a( n = `valueColor` v = `{COLOR}`
                    )->a( n = `withMargin` v = `false` ).

    z2ui5_cl_utk_layo_builder=>xml_build_table(
        i_data           = REF #( t_order )
        i_no_data_text   = `No open warehouse orders`
        i_xml            = box->ele( `VBox`
                               )->a( n = `visible` v = client->_bind( has_orders )
                               )->a( n = `class`   v = `sapUiMediumMarginTop` )
        i_client         = client
        i_layout         = order_layout
        i_headertext     = client->_bind( order_title )
        i_col_sort       = abap_true
        i_col_type       = `Navigation`
        i_col_bind_to    = `WAREHOUSE_ORDER`
        i_t_cell_control = VALUE #( ( rollname = `TY_S_ROW_BUTTON`
                                      control  = z2ui5_cl_utk_layo_builder=>cs_cell_control-button ) ) ).

    z2ui5_cl_utk_layo_builder=>xml_build_table(
        i_data         = REF #( t_task )
        i_no_data_text = `No open warehouse tasks`
        i_xml          = box->ele( `VBox`
                             )->a( n = `visible` v = client->_bind( has_tasks )
                             )->a( n = `class`   v = `sapUiMediumMarginTop` )
        i_client       = client
        i_layout       = task_layout
        i_headertext   = client->_bind( task_title )
        i_col_sort     = abap_true ).

    client->view_display( view->stringify( ) ).

  ENDMETHOD.

  METHOD layouts_init.

    DATA(lv_app) = zabaputil_cl_util_util_context=>rtti_get_classname_by_ref( me ).

    order_layout = z2ui5_cl_utk_layo_manager=>factory(
        data     = REF #( t_order )
        control  = z2ui5_cl_utk_layo_manager=>m_table
        handle01 = lv_app
        handle02 = `ORDERS`
        t_column = VALUE #( ( fname = `WAREHOUSE_ORDER` text = `Warehouse order` width = `9rem` )
                            ( fname = `STATUS`          text = `Status` )
                            ( fname = `RESOURCE`        text = `Resource` )
                            ( fname = `WAVE`            text = `Wave` width = `6rem` )
                            ( fname = `TASKS`           text = `Tasks` width = `6rem` halign = `End` )
                            ( fname = `AGE`             text = `Age` width = `8rem` halign = `End` )
                            ( fname = `UNASSIGN`        text = `Action` width = `8rem` halign = `End` ) ) ).

    task_layout = z2ui5_cl_utk_layo_manager=>factory(
        data     = REF #( t_task )
        control  = z2ui5_cl_utk_layo_manager=>m_table
        handle01 = lv_app
        handle02 = `TASKS`
        t_column = VALUE #( ( fname = `TASK`         text = `Warehouse task` width = `9rem` )
                            ( fname = `PROCESS_TYPE` text = `Process type` width = `6rem` )
                            ( fname = `PRODUCT`      text = `Product` )
                            ( fname = `BATCH`        text = `Batch` width = `8rem` )
                            ( fname = `QUANTITY`     text = `Quantity` width = `7rem` halign = `End` )
                            ( fname = `SOURCE`       text = `From` )
                            ( fname = `DESTINATION`  text = `To` )
                            ( fname = `AGE`          text = `Age` width = `8rem` halign = `End` ) ) ).

  ENDMETHOD.

  METHOD on_event.

    CASE client->get_event( ).
      WHEN `READ`.
        CLEAR: mv_queue, mv_has_queue, mv_order.
        work_load( ).
      WHEN `QUEUE`.
        orders_show( client->get_event_arg( ) ).
      WHEN `ROW_SELECT`.
        " the row of an order - the event of ui-toolkit's list
        tasks_show( client->get_event_arg( ) ).
      WHEN `UNASSIGN`.
        unassign( client->get_event_arg( ) ).
      WHEN OTHERS.
        " the settings and the column sort of the lists
        z2ui5_cl_utk_layo_pop=>on_event_layout( client = client
                                                layout = order_layout
                                                data   = REF #( t_order ) ).
        z2ui5_cl_utk_layo_pop=>on_event_layout( client = client
                                                layout = task_layout
                                                data   = REF #( t_task ) ).
    ENDCASE.

  ENDMETHOD.

  METHOD work_load.

    CLEAR: t_tile, t_order, t_task, mt_order, mt_task, order_title, task_title.
    has_orders = abap_false.
    has_tasks  = abap_false.
    strip->clear( ).

    warehouse = to_upper( condense( warehouse ) ).
    IF warehouse IS INITIAL.
      strip->set( val  = `Please enter a warehouse number.`
                  type = `Warning` ).
      RETURN.
    ENDIF.

    TRY.
        source->work_read( EXPORTING warehouse = warehouse
                           IMPORTING orders    = mt_order
                                     tasks     = mt_task
                                     messages  = DATA(lt_message) ).
        IF lt_message IS NOT INITIAL.
          strip->set_texts( val  = lt_message
                            type = COND string( WHEN mt_order IS INITIAL AND mt_task IS INITIAL THEN `Error` ELSE `Warning` ) ).
        ENDIF.

        t_tile = tiles_map( queues_count( orders = mt_order
                                          tasks  = mt_task ) ).
        IF t_tile IS INITIAL AND lt_message IS INITIAL.
          strip->set( |No open work in warehouse { warehouse }.| ).
        ENDIF.

      CATCH cx_root INTO DATA(lx_error).
        strip->set( val  = lx_error->get_text( )
                    type = `Error` ).
        RETURN.
    ENDTRY.

    " what was open before stays open, as far as it is still there
    IF mv_has_queue = abap_true AND line_exists( t_tile[ queue = mv_queue ] ).
      DATA(lv_order) = mv_order.
      orders_show( mv_queue ).
      IF lv_order IS NOT INITIAL AND line_exists( mt_order[ warehouse_order = lv_order ] ).
        tasks_show( lv_order ).
      ENDIF.
    ENDIF.

  ENDMETHOD.

  METHOD orders_show.

    CLEAR: t_order, t_task, task_title, mv_order.
    has_tasks    = abap_false.
    mv_queue     = queue.
    mv_has_queue = abap_true.

    LOOP AT mt_order INTO DATA(ls_order) WHERE queue = queue.
      DATA(lv_tasks) = REDUCE i( INIT n = 0
                                 FOR t IN mt_task WHERE ( warehouse_order = ls_order-warehouse_order )
                                 NEXT n = n + 1 ).
      INSERT VALUE #( warehouse_order = ls_order-warehouse_order
                      status          = status_text( ls_order-status )
                      resource        = ls_order-resource
                      wave            = ls_order-wave
                      tasks           = |{ lv_tasks }|
                      age             = age_text( ls_order-age )
                      unassign        = VALUE #( text        = `Unassign`
                                                 icon        = `sap-icon://undo`
                                                 enabled     = xsdbool( ls_order-resource IS NOT INITIAL )
                                                 press       = `UNASSIGN`
                                                 press_value = ls_order-warehouse_order ) ) INTO TABLE t_order.
    ENDLOOP.
    SORT t_order BY warehouse_order.

    " tasks of the queue that wait for an order of their own
    DATA(lv_loose) = REDUCE i( INIT n = 0
                               FOR t IN mt_task WHERE ( queue = queue AND warehouse_order IS INITIAL )
                               NEXT n = n + 1 ).

    order_title = |Warehouse orders of queue { COND #( WHEN queue IS INITIAL THEN `without name` ELSE queue ) } ({ lines( t_order ) })|.
    IF lv_loose > 0.
      order_title = |{ order_title } - plus { lv_loose } tasks without a warehouse order|.
    ENDIF.
    has_orders = abap_true.

  ENDMETHOD.

  METHOD tasks_show.

    CLEAR: t_task, task_title.
    has_tasks = abap_false.
    mv_order  = warehouse_order.

    TRY.
        source->tasks_read( EXPORTING warehouse       = warehouse
                                      warehouse_order = warehouse_order
                            IMPORTING tasks           = DATA(lt_task)
                                      messages        = DATA(lt_message) ).
        IF lt_message IS NOT INITIAL.
          strip->set_texts( val  = lt_message
                            type = `Error` ).
          RETURN.
        ENDIF.

        LOOP AT lt_task INTO DATA(ls_task).
          INSERT VALUE #(
              task         = ls_task-task
              process_type = ls_task-process_type
              product      = VALUE #( title = ls_task-product
                                      text  = ls_task-description )
              batch        = ls_task-batch
              quantity     = VALUE #( number = zabaputil_cl_util_util_context=>conv_number_to_string_short( ls_task-quantity )
                                      unit   = ls_task-unit )
              source       = condense( |{ ls_task-source_bin } { ls_task-source_hu }| )
              destination  = condense( |{ ls_task-dest_bin } { ls_task-dest_hu }| )
              age          = age_text( ls_task-age ) ) INTO TABLE t_task.
        ENDLOOP.
        task_title = |Warehouse tasks of warehouse order { warehouse_order } ({ lines( t_task ) })|.
        has_tasks = abap_true.

      CATCH cx_root INTO DATA(lx_error).
        strip->set( val  = lx_error->get_text( )
                    type = `Error` ).
    ENDTRY.

  ENDMETHOD.

  METHOD unassign.

    IF warehouse_order IS INITIAL.
      RETURN.
    ENDIF.

    TRY.
        source->unassign( EXPORTING warehouse       = warehouse
                                    warehouse_order = warehouse_order
                          IMPORTING is_error        = DATA(lv_error)
                                    messages        = DATA(lt_message) ).
      CATCH cx_root INTO DATA(lx_error).
        strip->set( val  = lx_error->get_text( )
                    type = `Error` ).
        RETURN.
    ENDTRY.

    work_load( ).
    strip->set_texts( val  = lt_message
                      type = COND string( WHEN lv_error = abap_true THEN `Error` ELSE `Success` ) ).

  ENDMETHOD.

  METHOD queues_count.

    DATA lt_count TYPE SORTED TABLE OF ty_s_queue_count WITH UNIQUE KEY queue.

    LOOP AT orders INTO DATA(ls_order).
      ASSIGN lt_count[ queue = ls_order-queue ] TO FIELD-SYMBOL(<ls_count>).
      IF sy-subrc <> 0.
        INSERT VALUE #( queue = ls_order-queue ) INTO TABLE lt_count ASSIGNING <ls_count>.
      ENDIF.
      <ls_count>-orders = <ls_count>-orders + 1.
      IF ls_order-resource IS NOT INITIAL.
        <ls_count>-assigned = <ls_count>-assigned + 1.
      ENDIF.
      IF ls_order-age > <ls_count>-oldest.
        <ls_count>-oldest = ls_order-age.
      ENDIF.
    ENDLOOP.

    LOOP AT tasks INTO DATA(ls_task).
      DATA(lv_queue) = ls_task-queue.
      IF lv_queue IS INITIAL AND ls_task-warehouse_order IS NOT INITIAL.
        ASSIGN orders[ warehouse_order = ls_task-warehouse_order ] TO FIELD-SYMBOL(<ls_order>).
        IF sy-subrc = 0.
          lv_queue = <ls_order>-queue.
        ENDIF.
      ENDIF.
      ASSIGN lt_count[ queue = lv_queue ] TO <ls_count>.
      IF sy-subrc <> 0.
        INSERT VALUE #( queue = lv_queue ) INTO TABLE lt_count ASSIGNING <ls_count>.
      ENDIF.
      <ls_count>-tasks = <ls_count>-tasks + 1.
      IF ls_task-age > <ls_count>-oldest.
        <ls_count>-oldest = ls_task-age.
      ENDIF.
    ENDLOOP.

    result = lt_count.

  ENDMETHOD.

  METHOD tiles_map.

    LOOP AT queues INTO DATA(ls_queue).
      INSERT VALUE #( queue     = ls_queue-queue
                      title     = COND #( WHEN ls_queue-queue IS INITIAL THEN `without queue` ELSE ls_queue-queue )
                      subheader = |{ ls_queue-orders } orders, { ls_queue-assigned } in process|
                      tasks     = |{ ls_queue-tasks }|
                      footer    = |oldest { age_text( ls_queue-oldest ) }|
                      color     = color_of( ls_queue-oldest ) ) INTO TABLE result.
    ENDLOOP.

  ENDMETHOD.

  METHOD age_text.

    IF minutes <= 0.
      result = `0 min`.
    ELSEIF minutes < 60.
      result = |{ minutes } min|.
    ELSEIF minutes < 1440.
      result = |{ minutes DIV 60 } h { minutes MOD 60 WIDTH = 2 ALIGN = RIGHT PAD = '0' } min|.
    ELSE.
      result = |{ minutes DIV 1440 } d { ( minutes MOD 1440 ) DIV 60 } h|.
    ENDIF.

  ENDMETHOD.

  METHOD status_text.

    CASE to_upper( condense( CONV string( status ) ) ).
      WHEN ``.
        result = `open`.
      WHEN `D`.
        result = `in process`.
      WHEN OTHERS.
        result = |Status { status }|.
    ENDCASE.

  ENDMETHOD.

  METHOD color_of.

    IF minutes > c_minutes_error.
      result = `Error`.
    ELSEIF minutes > c_minutes_critical.
      result = `Critical`.
    ELSE.
      result = `Neutral`.
    ENDIF.

  ENDMETHOD.

ENDCLASS.
