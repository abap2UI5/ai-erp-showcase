"! <p class="shorttext synchronized" lang="en">Performance and key figures - the app</p>
"!
"! Start with: <em>?app_start=zcerp_cl_ewm_kpi_app</em>
"! (with <em>&source=demo</em> for the sample warehouse, without a system,
"! and <em>&warehouse=...</em> to read a warehouse at once)
"!
"! How a warehouse performed in a period, from its confirmed warehouse
"! tasks: four tiles on top - tasks confirmed with their course over the
"! hours (z2ui5_cl_cci_micro_chart), tasks per resource and hour against the
"! target (bullet), the share confirmed with a difference
"! (z2ui5_cl_cci_fill_level) and how long a task waited - each coloured by
"! its bands (z2ui5_cl_cci_band) - and the performance against the target
"! on a gauge with red, orange and green zones (z2ui5_cl_cci_gauge). Below
"! them the tasks per storage type and hour of the day (z2ui5_cl_cci_heatmap),
"! the tasks per resource and process type, the flow of goods between the
"! storage types (sankey) and the tasks per day (calendar heatmap) and the
"! bins the differences arose at as a pareto chart -
"! z2ui5_cl_cci_chartjs_cfg. A click on a cell of the heatmap or on the bar
"! of a resource filters the list of tasks at the end. The screen is
"! German, the code is English.
"!
"! The tasks come from a <em>zcerp_if_ewm_kpi_source</em>:
"! zcerp_cl_ewm_kpi_source_live, which reads through business-api. With
"! <em>source=demo</em> business-api answers with its mock - the shift of
"! the sample warehouse W100 (zcerp_cl_99_app_source, set in every
"! roundtrip).
CLASS zcerp_cl_ewm_kpi_app DEFINITION
  INHERITING FROM zcerp_cl_99_app
  PUBLIC
  FINAL
  CREATE PUBLIC.

  PUBLIC SECTION.

    "! Tasks a resource should confirm in an hour
    CONSTANTS c_target_rate TYPE i VALUE 12.
    "! Percent of the tasks with a difference from which it is a warning,
    "! an error
    CONSTANTS c_diff_warning TYPE i VALUE 2.
    CONSTANTS c_diff_error TYPE i VALUE 5.
    "! Minutes a task waits on average from which it is a warning, an error
    CONSTANTS c_wait_warning TYPE i VALUE 30.
    CONSTANTS c_wait_error TYPE i VALUE 60.
    "! Bars of the pareto chart at most
    CONSTANTS c_pareto_bars TYPE i VALUE 10.
    "! The end of the scale of the gauge, in percent of the target
    CONSTANTS c_perf_max TYPE i VALUE 200.

    " ONLY bound data here - PUBLIC attributes are serialized every roundtrip
    TYPES:
      BEGIN OF ty_s_figures,
        tasks       TYPE i,
        " the hours some resource confirmed a task in, resource by resource
        rsrc_hours  TYPE i,
        rate        TYPE z2ui5_cl_cci_band=>ty_number,
        diff_tasks  TYPE i,
        diff_share  TYPE z2ui5_cl_cci_band=>ty_number,
        wait_avg    TYPE i,
      END OF ty_s_figures,
      BEGIN OF ty_s_row,
        task         TYPE string,
        confirmed    TYPE string,
        resource     TYPE z2ui5_cl_utk_layo_builder=>ty_s_cell_objident,
        process_type TYPE string,
        " from bin - to bin
        from_to      TYPE string,
        " in minutes, with the unit
        wait         TYPE string,
        difference   TYPE z2ui5_cl_utk_layo_builder=>ty_s_cell_objstatus,
      END OF ty_s_row,
      BEGIN OF ty_s_key,
        key  TYPE string,
        text TYPE string,
      END OF ty_s_key,
      " the tasks per storage type and hour of the day, for the heatmap
      BEGIN OF ty_s_load,
        rows    TYPE z2ui5_cl_cci_heatmap=>ty_t_axis,
        columns TYPE z2ui5_cl_cci_heatmap=>ty_t_axis,
        cells   TYPE z2ui5_cl_cci_heatmap=>ty_t_cell,
      END OF ty_s_load.
    TYPES ty_t_row TYPE STANDARD TABLE OF ty_s_row WITH EMPTY KEY.
    TYPES ty_t_key TYPE STANDARD TABLE OF ty_s_key WITH EMPTY KEY.

    " the filter
    DATA warehouse TYPE string.
    DATA hours     TYPE string VALUE `24`.
    DATA t_hours   TYPE ty_t_key.

    " the tiles
    DATA tasks_text  TYPE string.
    DATA t_hourly    TYPE z2ui5_cl_cci_micro_chart=>ty_t_value.
    DATA rate_text   TYPE string.
    DATA rate_state  TYPE string VALUE `None`.
    DATA rate_actual TYPE string.
    DATA t_rate_band TYPE z2ui5_cl_cci_band=>ty_t_band.
    DATA diff_text   TYPE string.
    DATA diff_state  TYPE string VALUE `None`.
    DATA diff_value  TYPE z2ui5_cl_cci_band=>ty_number.
    DATA t_diff_band TYPE z2ui5_cl_cci_band=>ty_t_band.
    DATA wait_text   TYPE string.
    DATA wait_state  TYPE string VALUE `None`.
    " the performance against the target, in percent, and the zones of the gauge
    DATA perf_value  TYPE z2ui5_cl_cci_gauge=>ty_number.
    DATA t_perf_zone TYPE z2ui5_cl_cci_gauge=>ty_t_highlight.

    " the heatmap: storage types x hours of the day
    DATA t_load_row  TYPE z2ui5_cl_cci_heatmap=>ty_t_axis.
    DATA t_load_col  TYPE z2ui5_cl_cci_heatmap=>ty_t_axis.
    DATA t_load_cell TYPE z2ui5_cl_cci_heatmap=>ty_t_cell.

    " the charts
    DATA s_resource TYPE z2ui5_cl_cci_chartjs=>ty_chart.
    DATA s_flow     TYPE z2ui5_cl_cci_chartjs=>ty_chart.
    DATA s_days     TYPE z2ui5_cl_cci_chartjs=>ty_chart.
    DATA s_pareto   TYPE z2ui5_cl_cci_chartjs=>ty_chart.

    " the tasks, all or those of the resource clicked
    DATA t_row       TYPE ty_t_row.
    DATA list_title  TYPE string.
    DATA has_filter  TYPE abap_bool.
    DATA task_layout TYPE REF TO z2ui5_cl_utk_layo_manager.

    "! The key figures of the tasks
    CLASS-METHODS figures_of
      IMPORTING
        tasks         TYPE zcerp_if_ewm_kpi_source=>ty_t_task
      RETURNING
        VALUE(result) TYPE ty_s_figures.

    "! The tasks per hour, in the order of the hours
    CLASS-METHODS hourly_of
      IMPORTING
        tasks         TYPE zcerp_if_ewm_kpi_source=>ty_t_task
      RETURNING
        VALUE(result) TYPE z2ui5_cl_cci_micro_chart=>ty_t_value.

    "! The performance of the resources against the target: the tasks per
    "! resource and hour in percent of c_target_rate, one decimal
    CLASS-METHODS performance_of
      IMPORTING
        rate          TYPE z2ui5_cl_cci_band=>ty_number
      RETURNING
        VALUE(result) TYPE z2ui5_cl_cci_gauge=>ty_number.

    "! The zones of the gauge, in percent of the target - the same bounds
    "! as the bands of the rate: red below two thirds, orange below the
    "! target, green from the target on
    CLASS-METHODS performance_zones
      RETURNING
        VALUE(result) TYPE z2ui5_cl_cci_gauge=>ty_t_highlight.

    "! The storage type a task counts for in the heatmap: the one it came
    "! from, else the one it went to
    CLASS-METHODS load_type_of
      IMPORTING
        task          TYPE zcerp_if_ewm_kpi_source=>ty_s_task
      RETURNING
        VALUE(result) TYPE string.

    "! The tasks per storage type and hour of the day, over all days of the
    "! period: a row per storage type, a column per hour from the first to
    "! the last with a task, a cell per crossing with tasks
    CLASS-METHODS load_of
      IMPORTING
        tasks         TYPE zcerp_if_ewm_kpi_source=>ty_t_task
      RETURNING
        VALUE(result) TYPE ty_s_load.

    "! The tasks per resource, stacked by process type
    CLASS-METHODS resource_chart
      IMPORTING
        tasks         TYPE zcerp_if_ewm_kpi_source=>ty_t_task
      RETURNING
        VALUE(result) TYPE z2ui5_cl_cci_chartjs=>ty_chart.

    "! The goods from storage type to storage type, by tasks
    CLASS-METHODS flow_chart
      IMPORTING
        tasks         TYPE zcerp_if_ewm_kpi_source=>ty_t_task
      RETURNING
        VALUE(result) TYPE z2ui5_cl_cci_chartjs=>ty_chart.

    "! The tasks per day of confirmation
    CLASS-METHODS day_chart
      IMPORTING
        tasks         TYPE zcerp_if_ewm_kpi_source=>ty_t_task
      RETURNING
        VALUE(result) TYPE z2ui5_cl_cci_chartjs=>ty_chart.

    "! The bins with differences, the most first, as a pareto chart: the
    "! bin a task came from, else the one it went to; past the first
    "! c_pareto_bars the rest is one bar
    CLASS-METHODS pareto_chart
      IMPORTING
        tasks         TYPE zcerp_if_ewm_kpi_source=>ty_t_task
      RETURNING
        VALUE(result) TYPE z2ui5_cl_cci_chartjs=>ty_chart.

    "! The rows of the list, newest first
    "! @parameter resource     | only the tasks of this resource (`-`: of none)
    "! @parameter storage_type | only the tasks of this storage type (load_type_of)
    "! @parameter hour         | ... confirmed in this hour of the day
    CLASS-METHODS rows_map
      IMPORTING
        tasks         TYPE zcerp_if_ewm_kpi_source=>ty_t_task
        resource      TYPE string OPTIONAL
        storage_type  TYPE string OPTIONAL
        hour          TYPE string OPTIONAL
      RETURNING
        VALUE(result) TYPE ty_t_row.

  PROTECTED SECTION.
    METHODS app_main REDEFINITION.
    DATA client      TYPE REF TO z2ui5_if_client.
    " the source, kept over the roundtrips
    DATA source      TYPE REF TO zcerp_if_ewm_kpi_source.
    " the tasks read, and the resource or the cell of the heatmap clicked
    DATA mt_task     TYPE zcerp_if_ewm_kpi_source=>ty_t_task.
    DATA resource    TYPE string.
    DATA load_type   TYPE string.
    DATA load_hour   TYPE string.

    METHODS view_display.
    METHODS layouts_init.
    METHODS on_event.
    METHODS tasks_load.
    METHODS list_fill.
    METHODS source_get
      RETURNING
        VALUE(result) TYPE REF TO zcerp_if_ewm_kpi_source.

  PRIVATE SECTION.
ENDCLASS.


CLASS zcerp_cl_ewm_kpi_app IMPLEMENTATION.

  METHOD app_main.

    me->client = client.

    IF client->check_on_init( ).
      layouts_init( ).
      warehouse = to_upper( client->get_start_param( `warehouse` ) ).
      IF warehouse IS INITIAL.
        warehouse = user_default( `/SCWM/LGN` ).
      ENDIF.
      t_hours = VALUE #( ( key = `8`   text = `Last 8 hours` )
                         ( key = `24`  text = `Last 24 hours` )
                         ( key = `168` text = `Last 7 days` )
                         ( key = `672` text = `Last 4 weeks` ) ).
      t_rate_band = VALUE #( ( upto = c_target_rate * 2 / 3 state = `Error` )
                             ( upto = c_target_rate         state = `Warning` )
                             ( upto = c_target_rate * 2     state = `Success` ) ).
      t_diff_band = VALUE #( ( upto = c_diff_warning state = `Success` )
                             ( upto = c_diff_error   state = `Warning` )
                             ( upto = 100            state = `Error` ) ).
      t_perf_zone = performance_zones( ).
      IF warehouse IS NOT INITIAL.
        tasks_load( ).
      ELSE.
        strip->set( `Please enter a warehouse number.` ).
      ENDIF.
      view_display( ).
    ELSEIF client->check_on_navigated( ).
      " back from a popup - the layout popup of the task list among them
      z2ui5_cl_utk_layo_pop=>take_over( client = client layout = task_layout ).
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

    DATA(box) = zcerp_cl_99_showcase=>workspace( page = page app = `ZCERP_CL_EWM_KPI_APP`
        title = `Performance and key figures` ).

    box->ele( `HBox`
        )->a( n = `alignItems` v = `End`
        )->a( n = `wrap`       v = `Wrap`

        )->ele( `VBox`
            )->a( n = `class` v = `sapUiSmallMarginEnd`
            )->tag( `Label`
                )->a( n = `text`     v = `Warehouse number`
                )->a( n = `labelFor` v = `warehouse`
            )->tag( `Input`
                )->a( n = `id`    v = `warehouse`
                )->a( n = `value` v = client->_bind( warehouse )
                )->a( n = `width` v = `7rem`
        )->end(

        )->ele( `VBox`
            )->a( n = `class` v = `sapUiSmallMarginEnd`
            )->tag( `Label`
                )->a( n = `text`     v = `Period`
                )->a( n = `labelFor` v = `hours`
            )->ele( `Select`
                )->a( n = `id`          v = `hours`
                )->a( n = `selectedKey` v = client->_bind( hours )
                )->a( n = `items`       v = client->_bind( t_hours )
                )->a( n = `width`       v = `12rem`
                )->tag( n = `Item` ns = `core`
                    )->a( n = `key`  v = `{KEY}`
                    )->a( n = `text` v = `{TEXT}`
            )->end(
        )->end(

        )->tag( `Button`
            )->a( n = `text`  v = `Read`
            )->a( n = `icon`  v = `sap-icon://refresh`
            )->a( n = `type`  v = `Emphasized`
            )->a( n = `press` v = client->_event( `SEARCH` ) ).

    strip->set_output( client      = client
                       view        = box
                       style_class = `sapUiSmallMarginTop` ).

    DATA(tiles) = box->ele( `HBox`
        )->a( n = `wrap`  v = `Wrap`
        )->a( n = `class` v = `sapUiSmallMarginTop` ).

    DATA(tile) = tiles->ele( `VBox`
        )->a( n = `width` v = `16rem`
        )->a( n = `class` v = `sapUiSmallMarginEnd sapUiSmallMarginBottom` ).
    tile->tag( `Label`
        )->a( n = `text` v = `Confirmed tasks per hour` ).
    tile->tag( `ObjectNumber`
        )->a( n = `number` v = client->_bind( tasks_text )
        )->a( n = `unit`   v = `Tasks` ).
    z2ui5_cl_cci_micro_chart=>render(
        view      = tile
        type      = z2ui5_cl_cci_micro_chart=>cs_type-bar
        values    = client->_bind( t_hourly )
        min       = `0`
        state     = `Information`
        showvalue = `false`
        width     = `15rem`
        height    = `3rem` ).

    tile = tiles->ele( `VBox`
        )->a( n = `width` v = `16rem`
        )->a( n = `class` v = `sapUiSmallMarginEnd sapUiSmallMarginBottom` ).
    tile->tag( `Label`
        )->a( n = `text` v = |Per resource and hour (target { c_target_rate })| ).
    tile->tag( `ObjectNumber`
        )->a( n = `number` v = client->_bind( rate_text )
        )->a( n = `unit`   v = `Tasks`
        )->a( n = `state`  v = client->_bind( rate_state ) ).
    z2ui5_cl_cci_micro_chart=>render(
        view      = tile
        type      = z2ui5_cl_cci_micro_chart=>cs_type-bullet
        actual    = client->_bind( rate_actual )
        target    = |{ c_target_rate }|
        bands     = client->_bind( t_rate_band )
        max       = |{ c_target_rate * 2 }|
        showvalue = `true`
        width     = `15rem`
        height    = `3rem` ).

    tile = tiles->ele( `VBox`
        )->a( n = `width` v = `16rem`
        )->a( n = `class` v = `sapUiSmallMarginEnd sapUiSmallMarginBottom` ).
    tile->tag( `Label`
        )->a( n = `text` v = `Share with difference` ).
    DATA(diff) = tile->ele( `HBox`
        )->a( n = `alignItems` v = `Center` ).
    z2ui5_cl_cci_fill_level=>render(
        view      = diff
        value     = client->_bind( diff_value )
        max       = |{ c_diff_error * 2 }|
        shape     = z2ui5_cl_cci_fill_level=>cs_shape-tank
        bands     = client->_bind( t_diff_band )
        showvalue = `false`
        width     = `4rem`
        height    = `5rem` ).
    diff->tag( `ObjectNumber`
        )->a( n = `number` v = client->_bind( diff_text )
        )->a( n = `unit`   v = `%`
        )->a( n = `state`  v = client->_bind( diff_state )
        )->a( n = `class`  v = `sapUiSmallMarginBegin` ).

    tile = tiles->ele( `VBox`
        )->a( n = `width` v = `16rem`
        )->a( n = `class` v = `sapUiSmallMarginEnd sapUiSmallMarginBottom` ).
    tile->tag( `Label`
        )->a( n = `text` v = `Waiting time until confirmation` ).
    tile->tag( `ObjectNumber`
        )->a( n = `number` v = client->_bind( wait_text )
        )->a( n = `unit`   v = `minutes on average`
        )->a( n = `state`  v = client->_bind( wait_state ) ).

    " narrower than the others, so that the five tiles stay in one row
    tile = tiles->ele( `VBox`
        )->a( n = `width` v = `9rem`
        )->a( n = `class` v = `sapUiSmallMarginBottom` ).
    tile->tag( `Label`
        )->a( n = `text` v = `Against the target` ).
    z2ui5_cl_cci_gauge=>render(
        view         = tile
        value        = client->_bind( perf_value )
        maxvalue     = |{ c_perf_max }|
        units        = `%`
        tickinterval = `50`
        highlights   = client->_bind( t_perf_zone )
        width        = `130`
        height       = `130` ).

    DATA(panel) = box->ele( `Panel`
        )->a( n = `headerText` v = `Tasks per storage type and hour of the day - a click filters the list`
        )->a( n = `class`      v = `sapUiSmallMarginBottom` ).
    z2ui5_cl_cci_heatmap=>render(
        view       = panel
        rows       = client->_bind( t_load_row )
        columns    = client->_bind( t_load_col )
        cells      = client->_bind( t_load_cell )
        min        = `0`
        color      = `#5899DA`
        cellheight = `1.75rem`
        cellpress  = client->_event( val   = `LOAD`
                                     t_arg = VALUE #( ( `${$parameters>/row}` )
                                                      ( `${$parameters>/column}` ) ) ) ).

    DATA(charts) = box->ele( `HBox`
        )->a( n = `wrap` v = `Wrap`
        )->a( n = `class` v = `erpCharts` ).

    panel = charts->ele( `Panel`
        )->a( n = `headerText` v = `Tasks per resource - a click filters the list`
        )->a( n = `width`      v = `36rem`
        )->a( n = `class`      v = `sapUiSmallMarginEnd` ).
    z2ui5_cl_cci_chartjs=>render(
        view         = panel
        config       = client->_bind( val          = s_resource
                                      omit_initial = abap_true )
        height       = `280px`
        elementpress = client->_event( val = `RESOURCE`
                                       arg = `${$parameters>/label}` ) ).

    panel = charts->ele( `Panel`
        )->a( n = `headerText` v = `Flow of goods between the storage types`
        )->a( n = `width`      v = `36rem`
        )->a( n = `class`      v = `sapUiSmallMarginEnd` ).
    z2ui5_cl_cci_chartjs=>render(
        view    = panel
        config  = client->_bind( val          = s_flow
                                 omit_initial = abap_true )
        height  = `280px`
        plugins = z2ui5_cl_cci_chartjs=>cs_plugin-sankey ).

    panel = charts->ele( `Panel`
        )->a( n = `headerText` v = `Confirmed tasks per day`
        )->a( n = `width`      v = `36rem` ).
    z2ui5_cl_cci_chartjs=>render(
        view    = panel
        config  = client->_bind( val          = s_days
                                 omit_initial = abap_true )
        height  = `220px`
        plugins = z2ui5_cl_cci_chartjs=>cs_plugin-matrix ).

    panel = charts->ele( `Panel`
        )->a( n = `headerText` v = `Differences by storage bin (Pareto)`
        )->a( n = `width`      v = `36rem`
        )->a( n = `class`      v = `sapUiSmallMarginBegin` ).
    z2ui5_cl_cci_chartjs=>render(
        view    = panel
        config  = client->_bind( val          = s_pareto
                                 omit_initial = abap_true )
        height  = `220px`
        plugins = z2ui5_cl_cci_chartjs=>cs_plugin-annotation ).

    z2ui5_cl_utk_layo_builder=>xml_build_table(
        i_data             = REF #( t_row )
        i_no_data_text     = `No confirmed tasks`
        i_growingthreshold = `20`
        i_xml              = box->ele( `VBox`
                                 )->a( n = `class` v = `sapUiSmallMarginTop` )
        i_client           = client
        i_layout           = task_layout
        i_headertext       = client->_bind( list_title )
        i_col_sort         = abap_true
        i_t_toolbar_button = VALUE #( ( text    = `All tasks`
                                        icon    = `sap-icon://clear-filter`
                                        visible = client->_bind( has_filter )
                                        press   = client->_event( `RESOURCE_ALL` ) ) ) ).

    client->view_display( view->stringify( ) ).

  ENDMETHOD.

  METHOD layouts_init.

    task_layout = z2ui5_cl_utk_layo_manager=>factory(
        data     = REF #( t_row )
        control  = z2ui5_cl_utk_layo_manager=>m_table
        handle01 = zabaputil_cl_util_util_context=>rtti_get_classname_by_ref( me )
        handle02 = `TASKS`
        t_column = VALUE #( ( fname = `TASK`         text = `Task` width = `7rem` )
                            ( fname = `CONFIRMED`    text = `Confirmed` width = `9rem` )
                            ( fname = `RESOURCE`     text = `Resource` )
                            ( fname = `PROCESS_TYPE` text = `Process type` )
                            ( fname = `FROM_TO`      text = `From - To` )
                            ( fname = `WAIT`         text = `Waiting time` width = `6rem` halign = `End` )
                            ( fname = `DIFFERENCE`   text = `Difference` width = `7rem` ) ) ).

  ENDMETHOD.

  METHOD on_event.

    CASE client->get_event( ).
      WHEN `SEARCH`.
        tasks_load( ).
      WHEN `RESOURCE`.
        " the bar of a resource: its tasks - again: all tasks
        resource = COND #( WHEN resource = client->get_event_arg( ) THEN `` ELSE client->get_event_arg( ) ).
        CLEAR: load_type, load_hour.
        list_fill( ).
      WHEN `LOAD`.
        " a cell of the heatmap: the tasks of its storage type and hour - again: all tasks
        IF load_type = client->get_event_arg( ) AND load_hour = client->get_event_arg( 2 ).
          CLEAR: load_type, load_hour.
        ELSE.
          load_type = client->get_event_arg( ).
          load_hour = client->get_event_arg( 2 ).
        ENDIF.
        CLEAR resource.
        list_fill( ).
      WHEN `RESOURCE_ALL`.
        CLEAR: resource, load_type, load_hour.
        list_fill( ).
      WHEN OTHERS.
        " the settings and the column sort of the task list
        z2ui5_cl_utk_layo_pop=>on_event_layout( client = client
                                                layout = task_layout
                                                data   = REF #( t_row ) ).
    ENDCASE.

  ENDMETHOD.

  METHOD source_get.

    " one source: what it reads - a system or the sample data - is said by
    " zcerp_cl_99_app_source at the start of the roundtrip
    IF source IS NOT BOUND.
      source = NEW zcerp_cl_ewm_kpi_source_live( ).
    ENDIF.
    result = source.

  ENDMETHOD.

  METHOD tasks_load.

    CLEAR: mt_task, resource, load_type, load_hour, t_hourly, s_resource, s_flow, s_days, s_pareto,
           t_load_row, t_load_col, t_load_cell.
    strip->clear( ).
    warehouse = to_upper( condense( warehouse ) ).

    TRY.
        source_get( )->tasks_read( EXPORTING warehouse = warehouse
                                             hours     = CONV i( hours )
                                   IMPORTING tasks     = mt_task
                                             messages  = DATA(lt_message) ).
      CATCH cx_root INTO DATA(lx_error).
        lt_message = VALUE #( ( lx_error->get_text( ) ) ).
    ENDTRY.
    IF lt_message IS NOT INITIAL.
      strip->set_texts( val  = lt_message
                        type = `Error` ).
    ELSEIF mt_task IS INITIAL.
      strip->set( `No warehouse task was confirmed in this period.` ).
    ENDIF.

    DATA(ls_figures) = figures_of( mt_task ).
    tasks_text  = |{ ls_figures-tasks }|.
    t_hourly    = hourly_of( mt_task ).
    rate_actual = |{ ls_figures-rate }|.
    rate_text   = zabaputil_cl_util_util_context=>conv_number_to_string_short( ls_figures-rate ).
    rate_state  = COND #( WHEN ls_figures-tasks = 0 THEN `None`
                          ELSE z2ui5_cl_cci_band=>state( val        = ls_figures-rate
                                                         warning    = CONV #( c_target_rate )
                                                         error      = CONV #( c_target_rate * 2 / 3 )
                                                         low_is_bad = abap_true ) ).
    diff_value  = ls_figures-diff_share.
    diff_text   = zabaputil_cl_util_util_context=>conv_number_to_string_short( ls_figures-diff_share ).
    diff_state  = COND #( WHEN ls_figures-tasks = 0 THEN `None`
                          ELSE z2ui5_cl_cci_band=>state_by_bands( val   = ls_figures-diff_share
                                                                  bands = t_diff_band ) ).
    perf_value  = performance_of( ls_figures-rate ).
    wait_text   = |{ ls_figures-wait_avg }|.
    wait_state  = COND #( WHEN ls_figures-tasks = 0 THEN `None`
                          ELSE z2ui5_cl_cci_band=>state( val     = CONV #( ls_figures-wait_avg )
                                                         warning = CONV #( c_wait_warning )
                                                         error   = CONV #( c_wait_error ) ) ).
    IF mt_task IS NOT INITIAL.
      DATA(ls_load) = load_of( mt_task ).
      t_load_row  = ls_load-rows.
      t_load_col  = ls_load-columns.
      t_load_cell = ls_load-cells.
      s_resource = resource_chart( mt_task ).
      s_flow     = flow_chart( mt_task ).
      s_days     = day_chart( mt_task ).
      s_pareto   = pareto_chart( mt_task ).
    ENDIF.

    list_fill( ).

  ENDMETHOD.

  METHOD list_fill.

    t_row      = rows_map( tasks        = mt_task
                           resource     = resource
                           storage_type = load_type
                           hour         = load_hour ).
    has_filter = xsdbool( resource IS NOT INITIAL OR load_type IS NOT INITIAL ).
    list_title = COND #( WHEN resource IS NOT INITIAL
                         THEN |Confirmed tasks of { resource } ({ lines( t_row ) })|
                         WHEN load_type IS NOT INITIAL
                         THEN |Confirmed tasks of storage type { load_type } at { load_hour WIDTH = 2 ALIGN = RIGHT PAD = `0` }:00 ({ lines( t_row ) })|
                         ELSE |Confirmed tasks ({ lines( t_row ) })| ).

  ENDMETHOD.

  METHOD figures_of.

    TYPES:
      BEGIN OF ty_s_slot,
        resource TYPE string,
        day      TYPE d,
        hour     TYPE i,
      END OF ty_s_slot.
    DATA lt_slot TYPE SORTED TABLE OF ty_s_slot WITH UNIQUE KEY resource day hour.
    DATA lv_wait TYPE i.

    result-tasks = lines( tasks ).
    IF result-tasks = 0.
      RETURN.
    ENDIF.

    LOOP AT tasks INTO DATA(ls_task).
      INSERT VALUE #( resource = ls_task-resource
                      day      = ls_task-confirmed_on
                      hour     = ls_task-confirmed_hour ) INTO TABLE lt_slot.
      lv_wait = lv_wait + ls_task-wait_minutes.
      IF ls_task-difference = abap_true.
        result-diff_tasks = result-diff_tasks + 1.
      ENDIF.
    ENDLOOP.

    result-rsrc_hours = lines( lt_slot ).
    result-rate       = round( val = result-tasks / result-rsrc_hours
                               dec = 1 ).
    result-diff_share = round( val = result-diff_tasks * 100 / result-tasks
                               dec = 1 ).
    result-wait_avg   = lv_wait / result-tasks.

  ENDMETHOD.

  METHOD performance_of.

    result = round( val = rate * 100 / c_target_rate
                    dec = 1 ).

  ENDMETHOD.

  METHOD performance_zones.

    " the bounds of the bands of the rate, the colours of Error, Warning, Success
    DATA(lv_low) = performance_of( CONV #( c_target_rate * 2 / 3 ) ).
    result = VALUE #( ( low = 0      high = lv_low     color = `#BB0000` )
                      ( low = lv_low high = 100        color = `#E9730C` )
                      ( low = 100    high = c_perf_max color = `#107E3E` ) ).

  ENDMETHOD.

  METHOD load_type_of.

    result = COND #( WHEN task-from_type IS NOT INITIAL THEN task-from_type ELSE task-to_type ).
    IF result IS INITIAL.
      result = `-`.
    ENDIF.

  ENDMETHOD.

  METHOD load_of.

    DATA lv_first TYPE i VALUE 23.
    DATA lv_last  TYPE i.

    IF tasks IS INITIAL.
      RETURN.
    ENDIF.

    LOOP AT tasks INTO DATA(ls_task).
      DATA(lv_type) = load_type_of( ls_task ).
      DATA(lv_hour) = condense( CONV string( ls_task-confirmed_hour ) ).
      IF NOT line_exists( result-rows[ key = lv_type ] ).
        INSERT VALUE #( key = lv_type ) INTO TABLE result-rows.
      ENDIF.
      READ TABLE result-cells ASSIGNING FIELD-SYMBOL(<ls_cell>) WITH KEY row = lv_type column = lv_hour.
      IF sy-subrc <> 0.
        INSERT VALUE #( row    = lv_type
                        column = lv_hour ) INTO TABLE result-cells ASSIGNING <ls_cell>.
      ENDIF.
      <ls_cell>-value = <ls_cell>-value + 1.
      lv_first = nmin( val1 = lv_first
                       val2 = ls_task-confirmed_hour ).
      lv_last  = nmax( val1 = lv_last
                       val2 = ls_task-confirmed_hour ).
    ENDLOOP.
    SORT result-rows BY key.

    DATA(lv_col) = lv_first.
    WHILE lv_col <= lv_last.
      INSERT VALUE #( key  = condense( CONV string( lv_col ) )
                      text = |{ lv_col WIDTH = 2 ALIGN = RIGHT PAD = `0` }| ) INTO TABLE result-columns.
      lv_col = lv_col + 1.
    ENDWHILE.

  ENDMETHOD.

  METHOD hourly_of.

    TYPES:
      BEGIN OF ty_s_hour,
        day   TYPE d,
        hour  TYPE i,
        tasks TYPE i,
      END OF ty_s_hour.
    DATA lt_hour TYPE SORTED TABLE OF ty_s_hour WITH UNIQUE KEY day hour.

    LOOP AT tasks INTO DATA(ls_task).
      READ TABLE lt_hour ASSIGNING FIELD-SYMBOL(<ls_hour>)
           WITH TABLE KEY day = ls_task-confirmed_on hour = ls_task-confirmed_hour.
      IF sy-subrc <> 0.
        INSERT VALUE #( day  = ls_task-confirmed_on
                        hour = ls_task-confirmed_hour ) INTO TABLE lt_hour ASSIGNING <ls_hour>.
      ENDIF.
      <ls_hour>-tasks = <ls_hour>-tasks + 1.
    ENDLOOP.

    LOOP AT lt_hour INTO DATA(ls_hour).
      INSERT VALUE #( value = ls_hour-tasks
                      label = |{ ls_hour-day+6(2) }.{ ls_hour-day+4(2) }. { ls_hour-hour WIDTH = 2 ALIGN = RIGHT PAD = `0` }:00| )
             INTO TABLE result.
    ENDLOOP.

  ENDMETHOD.

  METHOD resource_chart.

    DATA lt_resource TYPE string_table.
    DATA lt_type     TYPE string_table.
    DATA lt_series   TYPE z2ui5_cl_cci_chartjs_cfg=>ty_t_series.
    DATA(lt_color) = VALUE string_table( ( `#5899DA` ) ( `#E8743B` ) ( `#19A979` ) ( `#ED4A7B` )
                                         ( `#945ECF` ) ( `#13A4B4` ) ( `#525DF4` ) ( `#BF399E` ) ).

    LOOP AT tasks INTO DATA(ls_task).
      DATA(lv_resource) = COND string( WHEN ls_task-resource IS NOT INITIAL THEN ls_task-resource ELSE `-` ).
      IF NOT line_exists( lt_resource[ table_line = lv_resource ] ).
        INSERT lv_resource INTO TABLE lt_resource.
      ENDIF.
      IF NOT line_exists( lt_type[ table_line = ls_task-process_type ] ).
        INSERT ls_task-process_type INTO TABLE lt_type.
      ENDIF.
    ENDLOOP.
    SORT lt_resource.
    SORT lt_type.

    LOOP AT lt_type INTO DATA(lv_type).
      DATA(ls_series) = VALUE z2ui5_cl_cci_chartjs_cfg=>ty_s_series(
          label = COND #( WHEN lv_type IS NOT INITIAL THEN |Process type { lv_type }| ELSE `without process type` )
          color = lt_color[ ( sy-tabix - 1 ) MOD lines( lt_color ) + 1 ] ).
      LOOP AT lt_resource INTO lv_resource.
        DATA(lv_count) = 0.
        LOOP AT tasks INTO ls_task WHERE process_type = lv_type.
          IF ls_task-resource = lv_resource OR ( ls_task-resource IS INITIAL AND lv_resource = `-` ).
            lv_count = lv_count + 1.
          ENDIF.
        ENDLOOP.
        INSERT CONV #( lv_count ) INTO TABLE ls_series-values.
      ENDLOOP.
      INSERT ls_series INTO TABLE lt_series.
    ENDLOOP.

    result = z2ui5_cl_cci_chartjs_cfg=>stacked_bar( labels = lt_resource
                                                    series = lt_series ).

  ENDMETHOD.

  METHOD flow_chart.

    DATA lt_flow TYPE z2ui5_cl_cci_chartjs_cfg=>ty_t_flow.

    LOOP AT tasks INTO DATA(ls_task) WHERE from_type IS NOT INITIAL AND to_type IS NOT INITIAL.
      " a flow back to the same type is no flow between types
      IF ls_task-from_type = ls_task-to_type.
        CONTINUE.
      ENDIF.
      DATA(lv_from) = |from { ls_task-from_type }|.
      DATA(lv_to)   = |to { ls_task-to_type }|.
      READ TABLE lt_flow ASSIGNING FIELD-SYMBOL(<ls_flow>) WITH KEY from = lv_from to = lv_to.
      IF sy-subrc <> 0.
        INSERT VALUE #( from = lv_from
                        to   = lv_to ) INTO TABLE lt_flow ASSIGNING <ls_flow>.
      ENDIF.
      <ls_flow>-value = <ls_flow>-value + 1.
    ENDLOOP.
    SORT lt_flow BY value DESCENDING from to.

    result = z2ui5_cl_cci_chartjs_cfg=>sankey( lt_flow ).

  ENDMETHOD.

  METHOD day_chart.

    DATA lt_day TYPE z2ui5_cl_cci_chartjs_cfg=>ty_t_day.

    LOOP AT tasks INTO DATA(ls_task) WHERE confirmed_on IS NOT INITIAL.
      READ TABLE lt_day ASSIGNING FIELD-SYMBOL(<ls_day>) WITH KEY date = ls_task-confirmed_on.
      IF sy-subrc <> 0.
        INSERT VALUE #( date = ls_task-confirmed_on ) INTO TABLE lt_day ASSIGNING <ls_day>.
      ENDIF.
      <ls_day>-value = <ls_day>-value + 1.
    ENDLOOP.
    SORT lt_day BY date.

    result = z2ui5_cl_cci_chartjs_cfg=>calendar_heatmap( days  = lt_day
                                                         color = `#19A979` ).

  ENDMETHOD.

  METHOD rows_map.

    LOOP AT tasks INTO DATA(ls_task).
      IF resource IS NOT INITIAL AND ls_task-resource <> resource
          AND NOT ( resource = `-` AND ls_task-resource IS INITIAL ).
        CONTINUE.
      ENDIF.
      IF storage_type IS NOT INITIAL AND load_type_of( ls_task ) <> storage_type.
        CONTINUE.
      ENDIF.
      IF hour IS NOT INITIAL AND ls_task-confirmed_hour <> CONV i( hour ).
        CONTINUE.
      ENDIF.
      INSERT VALUE #( task         = ls_task-task
                      confirmed    = |{ zabaputil_cl_util_util_context=>conv_date_to_string( val    = ls_task-confirmed_on
                                                                                             format = `DD.MM.YYYY` ) } | &&
                                     |{ ls_task-confirmed_hour WIDTH = 2 ALIGN = RIGHT PAD = `0` }:00|
                      resource     = VALUE #( title = ls_task-resource
                                              text  = ls_task-user )
                      process_type = ls_task-process_type
                      from_to      = |{ ls_task-from_bin } - { ls_task-to_bin }|
                      wait         = |{ ls_task-wait_minutes } min|
                      difference   = VALUE #( text  = COND #( WHEN ls_task-difference = abap_true THEN `with difference` ELSE `without` )
                                              state = COND #( WHEN ls_task-difference = abap_true THEN `Warning` ELSE `None` ) ) )
             INTO TABLE result.
    ENDLOOP.
    SORT result BY confirmed DESCENDING task DESCENDING.

  ENDMETHOD.

  METHOD pareto_chart.

    DATA lt_item TYPE z2ui5_cl_cci_chartjs_cfg=>ty_t_category.

    LOOP AT tasks INTO DATA(ls_task) WHERE difference = abap_true.
      DATA(lv_bin) = COND string( WHEN ls_task-from_bin IS NOT INITIAL THEN ls_task-from_bin ELSE ls_task-to_bin ).
      READ TABLE lt_item ASSIGNING FIELD-SYMBOL(<ls_item>) WITH KEY label = lv_bin.
      IF sy-subrc <> 0.
        INSERT VALUE #( label = lv_bin ) INTO TABLE lt_item ASSIGNING <ls_item>.
      ENDIF.
      <ls_item>-value = <ls_item>-value + 1.
    ENDLOOP.
    IF lt_item IS INITIAL.
      RETURN.
    ENDIF.

    SORT lt_item BY value DESCENDING label ASCENDING.
    IF lines( lt_item ) > c_pareto_bars.
      DATA(ls_rest) = VALUE z2ui5_cl_cci_chartjs_cfg=>ty_s_category( label = `other` ).
      LOOP AT lt_item INTO DATA(ls_item) FROM c_pareto_bars.
        ls_rest-value = ls_rest-value + ls_item-value.
      ENDLOOP.
      WHILE lines( lt_item ) >= c_pareto_bars.
        DELETE lt_item INDEX lines( lt_item ).
      ENDWHILE.
      INSERT ls_rest INTO TABLE lt_item.
    ENDIF.

    result = z2ui5_cl_cci_chartjs_cfg=>pareto( items = lt_item
                                               label = `Tasks with difference` ).
    " the line of the cumulated share, in German
    LOOP AT result-data-datasets ASSIGNING FIELD-SYMBOL(<ls_dataset>) WHERE type = `line`.
      <ls_dataset>-label = `cumulated in %`.
    ENDLOOP.

  ENDMETHOD.

ENDCLASS.
