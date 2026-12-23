"! <p class="shorttext synchronized" lang="en">Warehouse monitor - app</p>
"!
"! Start with: <em>?app_start=zcerp_cl_ewm_whm_app</em>
"!
"! A block storage on one screen: the key figures on top, the halls as a plan
"! that zooms, and below it the lanes, the handling units of the lane that was
"! clicked, the materials and the analyses.
"!
"! The plan is coloured by what the user asks: how full a lane is, how old its
"! stock is, the ABC class of its material, whether it could be emptied into
"! the other lanes of that material, or whether it was counted this year. A
"! search points the lanes of a material out and flies to them. A click on a
"! lane shows its facts and maintains its master data in a popup of
"! ui-toolkit (z2ui5_cl_utk_pop_values); the table of the lanes is a layout of
"! ui-toolkit - users arrange, sort and save its columns - and goes out as an
"! spreadsheet workbook (z2ui5_cl_utk_pop_export).
"!
"! Every figure is worked out in <em>zcerp_cl_ewm_whm_calc</em>; this class only puts
"! it on the screen. The data comes from <em>zcerp_cl_ewm_whm_sources</em>: the
"! system's - or, with <em>?source=demo</em>, the same source answered by the
"! mock of business-api, the block storage hall of its sample warehouse
"! W100 (zcerp_cl_99_app, the common entry, in every roundtrip).
"!
"! The texts of the screen are German; the code is not.
"!
"! Needs the control FloorPlan of abap2UI5-addons/custom-controls and the
"! layouts and popups of abap2UI5-addons/ui-toolkit.
CLASS zcerp_cl_ewm_whm_app DEFINITION
  INHERITING FROM zcerp_cl_99_app
  PUBLIC
  FINAL
  CREATE PUBLIC .

  PUBLIC SECTION.

    " ONLY bound data here - PUBLIC attributes are serialized every roundtrip
    TYPES:
      "! a label and what it says: a key figure, a fact about a lane
      BEGIN OF ty_s_kpi,
        label TYPE string,
        value TYPE string,
      END OF ty_s_kpi.
    TYPES ty_t_kpi TYPE STANDARD TABLE OF ty_s_kpi WITH EMPTY KEY.

    "! a figure of the lane table: m3 or percent, one decimal - a number, so
    "! that the layout sorts it as one
    TYPES ty_figure TYPE p LENGTH 10 DECIMALS 1.

    TYPES:
      "! a lane as the table shows it (a layout of ui-toolkit: every column a
      "! field, sorted by its value)
      BEGIN OF ty_s_row,
        lane       TYPE string,
        area       TYPE string,
        material   TYPE string,
        name       TYPE string,
        "! the fill as a bar, and as the number it sorts by
        fill_bar   TYPE z2ui5_cl_utk_layo_builder=>ty_s_cell_progressind,
        fill       TYPE ty_figure,
        hu         TYPE i,
        quantity   TYPE ty_figure,
        capacity   TYPE ty_figure,
        old        TYPE ty_figure,
        "! the goods receipt of the oldest pallet (yyyy-mm-dd) and the mean age
        oldest     TYPE string,
        avg_age    TYPE i,
        abc        TYPE string,
        last_count TYPE string,
        remark     TYPE string,
        note       TYPE string,
      END OF ty_s_row.

    TYPES:
      BEGIN OF ty_s_hu,
        hu      TYPE string,
        name    TYPE string,
        gr_date TYPE string,
        age     TYPE i,
        volume  TYPE string,
        value   TYPE string,
        note    TYPE string,
        state   TYPE string,
      END OF ty_s_hu.

    TYPES:
      BEGIN OF ty_s_mat,
        material  TYPE string,
        name      TYPE string,
        prodgroup TYPE string,
        abc       TYPE string,
        xyz       TYPE string,
        stack     TYPE string,
        lanes     TYPE i,
        quantity  TYPE string,
        value     TYPE string,
        capacity  TYPE string,
        free      TYPE string,
        old       TYPE string,
        "! the safety stock, and whether the stock lies below it
        safety    TYPE string,
        sf_state  TYPE string,
        "! the mean demand a month and the lead time
        demand    TYPE string,
      END OF ty_s_mat.

    TYPES:
      "! a line of an analysis: a share of the stock, with a bar
      BEGIN OF ty_s_stat,
        label    TYPE string,
        count    TYPE string,
        quantity TYPE string,
        percent  TYPE i,
        share    TYPE string,
      END OF ty_s_stat.
    TYPES ty_t_stat TYPE STANDARD TABLE OF ty_s_stat WITH EMPTY KEY.

    TYPES:
      BEGIN OF ty_s_plan,
        label        TYPE string,
        quantity_in  TYPE string,
        quantity_out TYPE string,
        net          TYPE string,
        state        TYPE string,
      END OF ty_s_plan.

    TYPES:
      "! a line of one of the lists: up to six texts, a status, a bar, and
      "! the key an event of the line carries
      BEGIN OF ty_s_line,
        key     TYPE string,
        c1      TYPE string,
        c2      TYPE string,
        c3      TYPE string,
        c4      TYPE string,
        c5      TYPE string,
        c6      TYPE string,
        s       TYPE string,
        state   TYPE string,
        percent TYPE i,
        bar     TYPE string,
      END OF ty_s_line.
    TYPES ty_t_line TYPE STANDARD TABLE OF ty_s_line WITH EMPTY KEY.

    TYPES:
      BEGIN OF ty_s_option,
        key  TYPE string,
        text TYPE string,
      END OF ty_s_option.

    DATA t_kpi      TYPE ty_t_kpi.
    DATA t_item     TYPE z2ui5_cl_cci_floor_plan=>ty_t_item.
    DATA t_area     TYPE z2ui5_cl_cci_floor_plan=>ty_t_area.
    "! the forklifts and the ways of the open tasks on the plan
    DATA t_marker   TYPE z2ui5_cl_cci_floor_plan=>ty_t_marker.
    DATA t_line     TYPE z2ui5_cl_cci_floor_plan=>ty_t_line.
    DATA traffic    TYPE abap_bool.
    "! every way on the plan - else only those of the forklift clicked
    DATA ways       TYPE abap_bool.
    "! 2D: the plan from above; 3D: the hall (z2ui5_cl_cci_hall_3d)
    DATA plan_view  TYPE string VALUE `2D`.
    DATA t_box      TYPE z2ui5_cl_cci_hall_3d=>ty_t_box.
    DATA t_door     TYPE z2ui5_cl_cci_hall_3d=>ty_t_door.
    DATA t_marker3d TYPE z2ui5_cl_cci_hall_3d=>ty_t_marker.
    DATA t_route3d  TYPE z2ui5_cl_cci_hall_3d=>ty_t_route.
    DATA t_row      TYPE STANDARD TABLE OF ty_s_row WITH EMPTY KEY.
    "! the layout of the lane table (ui-toolkit) - users arrange and save it
    DATA row_layout TYPE REF TO z2ui5_cl_utk_layo_manager.
    DATA t_hu       TYPE STANDARD TABLE OF ty_s_hu WITH EMPTY KEY.
    DATA t_mat      TYPE STANDARD TABLE OF ty_s_mat WITH EMPTY KEY.
    DATA t_group    TYPE ty_t_stat.
    DATA t_age      TYPE ty_t_stat.
    DATA t_abc      TYPE ty_t_stat.
    DATA t_xyz      TYPE ty_t_stat.
    DATA t_special  TYPE ty_t_stat.
    DATA t_plan     TYPE STANDARD TABLE OF ty_s_plan WITH EMPTY KEY.
    DATA t_lanes    TYPE ty_t_kpi.
    DATA mode       TYPE string.
    DATA days       TYPE string.
    DATA search     TYPE string.
    DATA row_filter TYPE string.
    DATA selected   TYPE string.
    DATA highlight  TYPE string.
    DATA fit        TYPE string.
    DATA legend     TYPE string.
    DATA hu_title   TYPE string.
    DATA row_title  TYPE string.
    DATA tab        TYPE string.
    DATA auto       TYPE abap_bool.
    DATA stamp      TYPE string.
    " the data could not be read: why, and the way to the sample
    DATA failed     TYPE abap_bool.

    " proposals, outlook, looking back
    DATA t_move       TYPE ty_t_line.
    DATA t_fifo       TYPE ty_t_line.
    DATA t_count      TYPE ty_t_line.
    DATA t_target     TYPE ty_t_line.
    DATA t_quality    TYPE ty_t_line.
    DATA t_task       TYPE ty_t_line.
    DATA t_range      TYPE ty_t_line.
    DATA t_day        TYPE ty_t_line.
    DATA t_space      TYPE ty_t_line.
    DATA t_trend      TYPE ty_t_line.
    DATA t_slow       TYPE ty_t_line.
    DATA t_capital    TYPE ty_t_line.
    DATA t_option     TYPE STANDARD TABLE OF ty_s_option WITH EMPTY KEY.
    DATA put_material TYPE string.
    DATA put_text     TYPE string.
    DATA move_text    TYPE string.
    DATA outlook_text TYPE string.
    DATA back         TYPE i.
    DATA back_text    TYPE string.


  PROTECTED SECTION.
    METHODS app_main REDEFINITION.
    DATA client TYPE REF TO z2ui5_if_client.
    " not bound, so not PUBLIC: the plan shows the quick wins only, and what
    " the popup of ui-toolkit is open for - a lane or a material
    DATA quick      TYPE abap_bool.
    DATA lane_key   TYPE string.
    DATA mat_key    TYPE string.
    DATA mt_lane    TYPE zcerp_cl_ewm_whm_calc=>ty_t_lane.
    DATA mt_mat     TYPE zcerp_cl_ewm_whm_calc=>ty_t_material.
    DATA currency   TYPE string.
    " the plan points one proposal out: a move, or places to put away
    DATA focus_move TYPE string.
    DATA put_active TYPE abap_bool.

    METHODS view_display.
    METHODS view_toolbar
      IMPORTING
        page TYPE REF TO z2ui5_cl_ui5_view_builder.
    METHODS view_lanes
      IMPORTING
        tabs TYPE REF TO z2ui5_cl_ui5_view_builder.
    METHODS view_hus
      IMPORTING
        tabs TYPE REF TO z2ui5_cl_ui5_view_builder.
    METHODS view_materials
      IMPORTING
        tabs TYPE REF TO z2ui5_cl_ui5_view_builder.
    METHODS view_analysis
      IMPORTING
        tabs TYPE REF TO z2ui5_cl_ui5_view_builder.
    METHODS view_stat
      IMPORTING
        grid  TYPE REF TO z2ui5_cl_ui5_view_builder
        title TYPE string
        first TYPE string
        count TYPE string
        items TYPE string.
    METHODS view_proposals
      IMPORTING
        tabs TYPE REF TO z2ui5_cl_ui5_view_builder.
    METHODS view_outlook
      IMPORTING
        tabs TYPE REF TO z2ui5_cl_ui5_view_builder.
    METHODS view_history
      IMPORTING
        tabs TYPE REF TO z2ui5_cl_ui5_view_builder.
    "! One list: a table of ty_s_line rows. The texts C1, C2 and so on come
    "! first, as many as <em>cells</em> says, then the bar, the status and
    "! the button, each if asked for - and <em>labels</em> names the columns
    "! in that order.
    METHODS view_list
      IMPORTING
        parent      TYPE REF TO z2ui5_cl_ui5_view_builder
        title       TYPE string
        labels      TYPE string_table
        items       TYPE string
        cells       TYPE i
        bar         TYPE abap_bool DEFAULT abap_false
        status      TYPE abap_bool DEFAULT abap_false
        press       TYPE string OPTIONAL
        action      TYPE string OPTIONAL
        action_icon TYPE string OPTIONAL
        action_tip  TYPE string OPTIONAL.
    "! the facts of the lane and its master data in a popup of ui-toolkit
    METHODS lane_dialog_open.
    "! the stack height and the lead time of the material in a popup of
    "! ui-toolkit
    METHODS material_dialog_open.
    "! back from a popup of ui-toolkit: the layout, the export, a lane or a
    "! material
    METHODS on_navigated.
    METHODS layout_init.


    METHODS on_event.
    METHODS on_lane_save
      IMPORTING
        popup TYPE REF TO z2ui5_cl_utk_pop_values.
    METHODS on_material_save
      IMPORTING
        popup TYPE REF TO z2ui5_cl_utk_pop_values.
    METHODS on_export.
    METHODS on_count_done.

    METHODS source
      RETURNING
        VALUE(result) TYPE REF TO zcerp_if_ewm_whm_source.
    METHODS model_load.
    METHODS model_fill
      IMPORTING
        model TYPE zcerp_cl_ewm_whm_sources=>ty_s_model.
    METHODS kpi_fill
      IMPORTING
        total TYPE zcerp_cl_ewm_whm_calc=>ty_s_total.
    METHODS lanes_fill
      IMPORTING
        lanes TYPE zcerp_cl_ewm_whm_calc=>ty_t_lane
        areas TYPE zcerp_if_ewm_whm_source=>ty_t_area.
    "! the forklifts and the open tasks of the warehouse on the plan
    METHODS traffic_fill.
    "! the plan as a hall in 3D, when it is shown so
    METHODS hall_fill.
    " the size of the floor in 3D - not bound, it goes into the view as it is
    DATA floor_width TYPE string.
    DATA floor_depth TYPE string.
    "! the forklift whose ways are on the plan - empty: none (unless all ways)
    DATA forklift    TYPE string.
    METHODS highlight_proposal
      IMPORTING
        advice TYPE REF TO zcerp_cl_ewm_whm_advice.
    METHODS materials_fill
      IMPORTING
        materials TYPE zcerp_cl_ewm_whm_calc=>ty_t_material.
    METHODS hus_fill
      IMPORTING
        calc TYPE REF TO zcerp_cl_ewm_whm_calc.
    METHODS analysis_fill
      IMPORTING
        calc TYPE REF TO zcerp_cl_ewm_whm_calc.
    METHODS stats_of
      IMPORTING
        stats         TYPE zcerp_cl_ewm_whm_calc=>ty_t_stat
      RETURNING
        VALUE(result) TYPE ty_t_stat.
    METHODS advice_fill
      IMPORTING
        advice TYPE REF TO zcerp_cl_ewm_whm_advice.
    METHODS tasks_fill
      IMPORTING
        tasks TYPE zcerp_cl_ewm_whm_tasks=>ty_t_task.

    METHODS hu_note_of
      IMPORTING
        hu            TYPE zcerp_cl_ewm_whm_calc=>ty_s_hu
      RETURNING
        VALUE(result) TYPE string.

  PRIVATE SECTION.
ENDCLASS.


CLASS zcerp_cl_ewm_whm_app IMPLEMENTATION.

  METHOD app_main.

    " The sample data guards nothing. An app that reads the stock of a real
    " warehouse - and this one writes master data - checks the user's
    " authorization here, before any dispatch.

    me->client = client.

    IF client->check_on_init( ).
      mode       = zcerp_cl_ewm_whm_plan=>cs_mode-fill.
      " Resource and route data are needed only when Forklift is selected.
      traffic    = abap_false.
      days       = `90`.
      tab        = `LANES`.
      layout_init( ).
      model_load( ).
      view_display( ).
    ELSEIF client->check_on_navigated( ).
      on_navigated( ).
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
        )->a( n = `xmlns:core` v = `sap.ui.core`
        )->a( n = `xmlns:l`    v = `sap.ui.layout` ).

    z2ui5_cl_cci=>xmlns( root ).

    DATA(page) = root->a( n = `displayBlock` v = `true`
        )->a( n = `height`       v = `100%`

        )->ele( `Page`
            )->a( n = `class` v = `erpWork erpMonitor`
            )->a( n = `title`          v = `Warehouse monitor`
            )->a( n = `showNavButton`  b = client->check_app_prev_stack( )
            )->a( n = `navButtonPress` v = client->_event_nav_app_leave( ) ).

    DATA(actions) = page->ele( `headerContent` ).
    actions->tag( `Button`
        )->a( n = `text`    v = `Hall monitor`
        )->a( n = `tooltip` v = `Full screen for the screen in the hall`
        )->a( n = `press`   v = client->_event( `WALL` )
        )->tag( `Button`
            )->a( n = `text`    v = `Forklift`
            )->a( n = `tooltip` v = `The view for the forklift terminal`
            )->a( n = `press`   v = client->_event( `MOBILE` )
        )->tag( `Text`
            )->a( n = `text`  v = client->_bind( stamp )
            )->a( n = `class` v = `sapUiSmallMarginBegin`
        )->tag( `Label`
            )->a( n = `text`  v = `Automatic`
            )->a( n = `class` v = `sapUiSmallMarginBegin`
        )->tag( `Switch`
            )->a( n = `state`  v = client->_bind( auto )
            )->a( n = `change` v = client->_event( `AUTO` )
        )->tag( `Button`
            )->a( n = `icon`    v = `sap-icon://refresh`
            )->a( n = `tooltip` v = `Read the stock again`
            )->a( n = `press`   v = client->_event( `REFRESH` ) ).

    zcerp_cl_99_showcase=>apply_theme( page ).
    zcerp_cl_99_showcase=>journey( parent = page area = `EWM` app = `ZCERP_CL_EWM_WHM_APP` ).
    zcerp_cl_99_showcase=>source_link( parent = actions app = `ZCERP_CL_EWM_WHM_APP` ).
    DATA(catalog) = zcerp_cl_99_app_catalog=>apps( ).
    zcerp_cl_99_showcase=>hint( parent = page text = catalog[ class = `ZCERP_CL_EWM_WHM_APP` ]-example ).
    page->tag( n = `HTML` ns = `core` )->a( n = `content` v =
        `<div class="whInline" data-area="EWM" data-app="ZCERP_CL_EWM_WHM_APP"></div>` ).
    DATA(failure) = page->ele( `HBox`
        )->a( n = `visible`    v = client->_bind( failed )
        )->a( n = `alignItems` v = `Center`
        )->a( n = `wrap`       v = `Wrap`
        )->a( n = `class`      v = `sapUiSmallMarginBeginEnd sapUiSmallMarginTop` ).

    strip->set_output( client      = client
                       view        = failure
                       style_class = `sapUiSmallMarginEnd` ).
    failure->tag( `Button`
        )->a( n = `text`  v = `Continue with sample data`
        )->a( n = `type`  v = `Emphasized`
        )->a( n = `press` v = client->_event( `DEMO` ) ).

    " the key figures: one label and one number each, as many as there are
    page->ele( `HBox`
        )->a( n = `items` v = client->_bind( t_kpi )
        )->a( n = `wrap`  v = `Wrap`
        )->a( n = `class` v = `sapUiSmallMarginBeginEnd sapUiSmallMarginTop erpKpis`

        )->ele( `VBox`
            )->a( n = `class` v = `sapUiMediumMarginEnd sapUiTinyMarginBottom`

            )->tag( `Label`
                )->a( n = `text` v = `{LABEL}`
            )->tag( `Title`
                )->a( n = `text` v = `{VALUE}` ).

    view_toolbar( page ).

    DATA(plan) = page->ele( `VBox`
        )->a( n = `class` v = `sapUiSmallMarginBeginEnd` ).

    " The plan takes what the screen has left above the tables. Both have a
    " height of their own, so the wheel zooms over the plan and scrolls over
    " a table - and the page itself has nothing to scroll.
    IF plan_view = `3D`.
      " the same lanes, gates and forklifts as a hall to turn around
      z2ui5_cl_cci_hall_3d=>render(
          view        = plan
          boxes       = client->_bind( t_box )
          doors       = client->_bind( t_door )
          markers     = client->_bind( t_marker3d )
          routes      = client->_bind( t_route3d )
          floorwidth  = floor_width
          floordepth  = floor_depth
          markersize  = `2`
          selectedkey = client->_bind( selected )
          height      = `max(18rem, calc(100vh - 35.5rem))`
          boxpress    = client->_event( val = `LANE`
                                        arg = `${$parameters>/key}` )
          markerpress = client->_event( val = `FORKLIFT`
                                        arg = `${$parameters>/key}` ) ).
    ELSE.
      z2ui5_cl_cci_floor_plan=>render(
          view          = plan
          items         = client->_bind( t_item )
          areas         = client->_bind( t_area )
          selectedkeys  = client->_bind( selected )
          highlightkeys = client->_bind( highlight )
          fitkeys       = client->_bind( fit )
          selectionmode = z2ui5_cl_cci_floor_plan=>cs_selection_mode-single
          height        = `max(18rem, calc(100vh - 35.5rem))`
          lines         = client->_bind( t_line )
          markers       = client->_bind( t_marker )
          itempress     = client->_event( val = `LANE`
                                          arg = `${$parameters>/key}` )
          markerpress   = client->_event( val = `FORKLIFT`
                                          arg = `${$parameters>/key}` ) ).
    ENDIF.

    DATA(tabs) = page->ele( `IconTabBar`
        )->a( n = `select`      v = client->_event( val = `TAB` arg = `${$parameters>/key}` )
        )->a( n = `selectedKey` v = client->_bind( tab )
        )->a( n = `expandable`  v = `false`
        )->a( n = `class`       v = `sapUiSmallMarginTop`

        )->ele( `items` ).

    view_lanes( tabs ).
    view_hus( tabs ).
    view_materials( tabs ).
    view_analysis( tabs ).
    view_proposals( tabs ).
    view_outlook( tabs ).
    view_history( tabs ).

    client->view_display( view->stringify( ) ).

  ENDMETHOD.

  METHOD view_toolbar.

    DATA(bar) = page->ele( `OverflowToolbar`
        )->a( n = `class` v = `sapUiSmallMarginTop` ).

    " first: the overflow takes the end of the bar
    bar->ele( `SegmentedButton`
        )->a( n = `selectedKey`     v = client->_bind( plan_view )
        )->a( n = `selectionChange` v = client->_event( `PLAN_VIEW` )

        )->ele( `items`
            )->tag( `SegmentedButtonItem`
                )->a( n = `key`     v = `2D`
                )->a( n = `text`    v = `2D`
                )->a( n = `tooltip` v = `The plan from above`
            )->tag( `SegmentedButtonItem`
                )->a( n = `key`     v = `3D`
                )->a( n = `text`    v = `3D`
                )->a( n = `tooltip` v = `The hall to rotate` ).
    bar->tag( `Label`
        )->a( n = `text` v = `Color by` ).
    bar->ele( `Select`
        )->a( n = `selectedKey` v = client->_bind( mode )
        )->a( n = `change`      v = client->_event( `MODE` )

        )->tag( n = `Item` ns = `core`
            )->a( n = `key`  v = zcerp_cl_ewm_whm_plan=>cs_mode-fill
            )->a( n = `text` v = `Fill level`
        )->tag( n = `Item` ns = `core`
            )->a( n = `key`  v = zcerp_cl_ewm_whm_plan=>cs_mode-old
            )->a( n = `text` v = `Old stock`
        )->tag( n = `Item` ns = `core`
            )->a( n = `key`  v = zcerp_cl_ewm_whm_plan=>cs_mode-abc
            )->a( n = `text` v = `ABC class`
        )->tag( n = `Item` ns = `core`
            )->a( n = `key`  v = zcerp_cl_ewm_whm_plan=>cs_mode-compress
            )->a( n = `text` v = `Consolidation`
        )->tag( n = `Item` ns = `core`
            )->a( n = `key`  v = zcerp_cl_ewm_whm_plan=>cs_mode-count
            )->a( n = `text` v = `Physical inventory`
        )->tag( n = `Item` ns = `core`
            )->a( n = `key`  v = zcerp_cl_ewm_whm_plan=>cs_mode-zone
            )->a( n = `text` v = `Position to the door`
        )->tag( n = `Item` ns = `core`
            )->a( n = `key`  v = zcerp_cl_ewm_whm_plan=>cs_mode-moves
            )->a( n = `text` v = `Movements`
        )->tag( n = `Item` ns = `core`
            )->a( n = `key`  v = zcerp_cl_ewm_whm_plan=>cs_mode-fifo
            )->a( n = `text` v = `Blocked-in old stock`
        )->tag( n = `Item` ns = `core`
            )->a( n = `key`  v = zcerp_cl_ewm_whm_plan=>cs_mode-tasks
            )->a( n = `text` v = `Warehouse tasks` ).

    bar->tag( `Label`
        )->a( n = `text` v = `Old stock from` ).
    bar->ele( `Select`
        )->a( n = `selectedKey` v = client->_bind( days )
        )->a( n = `change`      v = client->_event( `DAYS` )

        )->tag( n = `Item` ns = `core`
            )->a( n = `key`  v = `30`
            )->a( n = `text` v = `30 days`
        )->tag( n = `Item` ns = `core`
            )->a( n = `key`  v = `60`
            )->a( n = `text` v = `60 days`
        )->tag( n = `Item` ns = `core`
            )->a( n = `key`  v = `90`
            )->a( n = `text` v = `90 days`
        )->tag( n = `Item` ns = `core`
            )->a( n = `key`  v = `180`
            )->a( n = `text` v = `180 days` ).

    bar->tag( `SearchField`
        )->a( n = `value`       v = client->_bind( search )
        )->a( n = `placeholder` v = `Search material in the plan`
        )->a( n = `width`       v = `16rem`
        )->a( n = `search`      v = client->_event( `SEARCH` ) ).
    bar->tag( `Button`
        )->a( n = `text`  v = `Quick Wins`
        )->a( n = `press` v = client->_event( `QUICK` ) ).
    bar->tag( `Button`
        )->a( n = `text`  v = `Reset`
        )->a( n = `press` v = client->_event( `ALL` ) ).
    bar->tag( `CheckBox`
        )->a( n = `text`     v = `Forklift`
        )->a( n = `tooltip`  v = `A click on a forklift shows its trips`
        )->a( n = `selected` v = client->_bind( traffic )
        )->a( n = `select`   v = client->_event( `MODE` ) ).
    bar->tag( `CheckBox`
        )->a( n = `text`     v = `all trips`
        )->a( n = `selected` v = client->_bind( ways )
        )->a( n = `enabled`  v = client->_bind( traffic )
        )->a( n = `select`   v = client->_event( `MODE` ) ).
    bar->tag( `ToolbarSpacer` ).
    bar->tag( `Text`
        )->a( n = `text` v = client->_bind( legend ) ).

  ENDMETHOD.

  METHOD view_lanes.

    DATA(filter) = tabs->ele( `IconTabFilter`
        )->a( n = `key`  v = `LANES`
        )->a( n = `text` v = `Lanes` ).
    IF tab <> `LANES`.
      RETURN.
    ENDIF.

    DATA(box) = filter->ele( `ScrollContainer`
        )->a( n = `height`     v = `19rem`
        )->a( n = `vertical`   v = `true`
        )->a( n = `horizontal` v = `false` ).

    box->ele( `OverflowToolbar`

        )->tag( `Title`
            )->a( n = `text` v = client->_bind( row_title )
        )->tag( `ToolbarSpacer`
        )->tag( `SearchField`
            )->a( n = `value`       v = client->_bind( row_filter )
            )->a( n = `placeholder` v = `Filter lanes`
            )->a( n = `width`       v = `14rem`
            )->a( n = `search`      v = client->_event( `ROWFILTER` )
        )->tag( `Button`
            )->a( n = `icon`    v = `sap-icon://excel-attachment`
            )->a( n = `text`    v = `Export`
            )->a( n = `tooltip` v = `The table as a spreadsheet file`
            )->a( n = `press`   v = client->_event( `EXPORT` ) ).

    " the table is a layout of ui-toolkit: a click on a header sorts, the
    " settings hide, move and save the columns
    z2ui5_cl_utk_layo_builder=>xml_build_table(
        i_data         = REF #( t_row )
        i_xml          = box
        i_client       = client
        i_layout       = row_layout
        i_growingthreshold = `25`
        i_no_data_text = `No lane`
        i_col_sort     = abap_true
        i_col_type     = `Navigation`
        i_col_bind_to  = `LANE` ).

  ENDMETHOD.

  METHOD view_hus.

    DATA(filter) = tabs->ele( `IconTabFilter`
        )->a( n = `key`  v = `HU`
        )->a( n = `text` v = `Handling units` ).
    IF tab <> `HU`.
      RETURN.
    ENDIF.

    filter->ele( `ScrollContainer`
        )->a( n = `height`     v = `19rem`
        )->a( n = `vertical`   v = `true`
        )->a( n = `horizontal` v = `false`

        )->ele( `Table`
            )->a( n = `items`      v = |\{ path: '{ client->_bind_path( t_hu ) }', length: 5000 \}|
            )->a( n = `headerText` v = client->_bind( hu_title )
            )->a( n = `noDataText` v = `Click a lane in the plan`
            )->a( n = `sticky`     v = `ColumnHeaders`

            )->ele( `columns`
                )->ele( `Column`
                    )->tag( `Text`
                        )->a( n = `text` v = `Handling unit`
                )->end(
                )->ele( `Column`
                    )->tag( `Text`
                        )->a( n = `text` v = `Material`
                )->end(
                )->ele( `Column`
                    )->tag( `Text`
                        )->a( n = `text` v = `Goods receipt`
                )->end(
                )->ele( `Column`
                    )->a( n = `hAlign` v = `End`

                    )->tag( `Text`
                        )->a( n = `text` v = `Age in days`
                )->end(
                )->ele( `Column`
                    )->a( n = `hAlign` v = `End`

                    )->tag( `Text`
                        )->a( n = `text` v = `Volume`
                )->end(
                )->ele( `Column`
                    )->a( n = `hAlign` v = `End`

                    )->tag( `Text`
                        )->a( n = `text` v = `Value`
                )->end(
                )->ele( `Column`
                    )->tag( `Text`
                        )->a( n = `text` v = `Note`
                )->end(
            )->end(

            )->ele( `items`
                )->ele( `ColumnListItem`

                    )->tag( `Text`
                        )->a( n = `text` v = `{HU}`
                    )->tag( `Text`
                        )->a( n = `text` v = `{NAME}`
                    )->tag( `Text`
                        )->a( n = `text` v = `{GR_DATE}`
                    )->tag( `Text`
                        )->a( n = `text` v = `{AGE}`
                    )->tag( `Text`
                        )->a( n = `text` v = `{VOLUME}`
                    )->tag( `Text`
                        )->a( n = `text` v = `{VALUE}`
                    )->tag( `ObjectStatus`
                        )->a( n = `text`  v = `{NOTE}`
                        )->a( n = `state` v = `{STATE}` ).

  ENDMETHOD.

  METHOD view_materials.

    DATA(filter) = tabs->ele( `IconTabFilter`
        )->a( n = `key`  v = `MATERIALS`
        )->a( n = `text` v = `Materials` ).
    IF tab <> `MATERIALS`.
      RETURN.
    ENDIF.

    filter->ele( `ScrollContainer`
        )->a( n = `height`     v = `19rem`
        )->a( n = `vertical`   v = `true`
        )->a( n = `horizontal` v = `false`

        )->ele( `Table`
            )->a( n = `items`  v = client->_bind( t_mat )
            )->a( n = `sticky` v = `ColumnHeaders`

            )->ele( `columns`
                )->ele( `Column`
                    )->tag( `Text`
                        )->a( n = `text` v = `Material`
                )->end(
                )->ele( `Column`
                    )->tag( `Text`
                        )->a( n = `text` v = `Product group`
                )->end(
                )->ele( `Column`
                    )->tag( `Text`
                        )->a( n = `text` v = `ABC`
                )->end(
                )->ele( `Column`
                    )->tag( `Text`
                        )->a( n = `text` v = `XYZ`
                )->end(
                )->ele( `Column`
                    )->tag( `Text`
                        )->a( n = `text` v = `Stack height`
                )->end(
                )->ele( `Column`
                    )->a( n = `hAlign` v = `End`

                    )->tag( `Text`
                        )->a( n = `text` v = `Lanes`
                )->end(
                )->ele( `Column`
                    )->a( n = `hAlign` v = `End`

                    )->tag( `Text`
                        )->a( n = `text` v = `Volume`
                )->end(
                )->ele( `Column`
                    )->a( n = `hAlign` v = `End`

                    )->tag( `Text`
                        )->a( n = `text` v = `Value`
                )->end(
                )->ele( `Column`
                    )->a( n = `hAlign` v = `End`

                    )->tag( `Text`
                        )->a( n = `text` v = `Capacity of its lanes`
                )->end(
                )->ele( `Column`
                    )->a( n = `hAlign` v = `End`

                    )->tag( `Text`
                        )->a( n = `text` v = `Free`
                )->end(
                )->ele( `Column`
                    )->a( n = `hAlign` v = `End`

                    )->tag( `Text`
                        )->a( n = `text` v = `Old stock`
                )->end(
                )->ele( `Column`
                    )->a( n = `hAlign` v = `End`

                    )->tag( `Text`
                        )->a( n = `text` v = `Demand per month`
                )->end(
                )->ele( `Column`
                    )->a( n = `hAlign` v = `End`

                    )->tag( `Text`
                        )->a( n = `text` v = `Safety stock`
                )->end(
                )->ele( `Column`
                    )->a( n = `width` v = `3rem`
                )->end(
            )->end(

            )->ele( `items`
                )->ele( `ColumnListItem`
                    )->a( n = `type`  v = `Active`
                    )->a( n = `press` v = client->_event( val = `MATERIAL`
                                                          arg = `${MATERIAL}` )

                    )->tag( `ObjectIdentifier`
                        )->a( n = `title` v = `{NAME}`
                        )->a( n = `text`  v = `{MATERIAL}`
                    )->tag( `Text`
                        )->a( n = `text` v = `{PRODGROUP}`
                    )->tag( `Text`
                        )->a( n = `text` v = `{ABC}`
                    )->tag( `Text`
                        )->a( n = `text` v = `{XYZ}`
                    )->tag( `Text`
                        )->a( n = `text` v = `{STACK}`
                    )->tag( `Text`
                        )->a( n = `text` v = `{LANES}`
                    )->tag( `Text`
                        )->a( n = `text` v = `{QUANTITY}`
                    )->tag( `Text`
                        )->a( n = `text` v = `{VALUE}`
                    )->tag( `Text`
                        )->a( n = `text` v = `{CAPACITY}`
                    )->tag( `Text`
                        )->a( n = `text` v = `{FREE}`
                    )->tag( `Text`
                        )->a( n = `text` v = `{OLD}`
                    )->tag( `Text`
                        )->a( n = `text` v = `{DEMAND}`
                    )->tag( `ObjectStatus`
                        )->a( n = `text`  v = `{SAFETY}`
                        )->a( n = `state` v = `{SF_STATE}`
                    )->tag( `Button`
                        )->a( n = `icon`    v = `sap-icon://edit`
                        )->a( n = `type`    v = `Transparent`
                        )->a( n = `tooltip` v = `Maintain stack height and replenishment lead time`
                        )->a( n = `press`   v = client->_event( val = `MAT_EDIT`
                                                                arg = `${MATERIAL}` ) ).

  ENDMETHOD.

  METHOD view_analysis.

    DATA(filter) = tabs->ele( `IconTabFilter`
        )->a( n = `key`  v = `ANALYSIS`
        )->a( n = `text` v = `Analysis` ).
    IF tab <> `ANALYSIS`.
      RETURN.
    ENDIF.

    DATA(grid) = filter->ele( `ScrollContainer`
        )->a( n = `height`     v = `19rem`
        )->a( n = `vertical`   v = `true`
        )->a( n = `horizontal` v = `false`

        )->ele( n = `Grid` ns = `l`
            )->a( n = `defaultSpan` v = `XL4 L6 M12 S12`
            )->a( n = `class`       v = `sapUiSmallMarginTop` ).

    view_stat( grid  = grid
               title = `Stock by product group`
               first = `Product group`
               count = `Materials`
               items = client->_bind( t_group ) ).
    view_stat( grid  = grid
               title = `Stock by age`
               first = `Since goods receipt`
               count = `Handling units`
               items = client->_bind( t_age ) ).
    view_stat( grid  = grid
               title = `Stock by ABC class`
               first = `Class`
               count = `Materials`
               items = client->_bind( t_abc ) ).
    view_stat( grid  = grid
               title = `Stock by XYZ class`
               first = `Class`
               count = `Materials`
               items = client->_bind( t_xyz ) ).
    view_stat( grid  = grid
               title = `Special stock`
               first = `Kind`
               count = `Handling units`
               items = client->_bind( t_special ) ).

    grid->ele( `Table`
        )->a( n = `items`      v = client->_bind( t_plan )
        )->a( n = `headerText` v = `Planned movements`

        )->ele( `columns`
            )->ele( `Column`
                )->tag( `Text`
                    )->a( n = `text` v = `Period`
            )->end(
            )->ele( `Column`
                )->a( n = `hAlign` v = `End`

                )->tag( `Text`
                    )->a( n = `text` v = `Receipt`
            )->end(
            )->ele( `Column`
                )->a( n = `hAlign` v = `End`

                )->tag( `Text`
                    )->a( n = `text` v = `Issue`
            )->end(
            )->ele( `Column`
                )->a( n = `hAlign` v = `End`

                )->tag( `Text`
                    )->a( n = `text` v = `Balance`
            )->end(
        )->end(

        )->ele( `items`
            )->ele( `ColumnListItem`

                )->tag( `Text`
                    )->a( n = `text` v = `{LABEL}`
                )->tag( `Text`
                    )->a( n = `text` v = `{QUANTITY_IN}`
                )->tag( `Text`
                    )->a( n = `text` v = `{QUANTITY_OUT}`
                )->tag( `ObjectStatus`
                    )->a( n = `text`  v = `{NET}`
                    )->a( n = `state` v = `{STATE}` ).

    view_list( parent = grid
               title  = `Tied-up capital: the ten most expensive items over 180 days`
               labels = VALUE #( ( `Lane` ) ( `Material` ) ( `Oldest package` ) ( `Volume` ) ( `Value` ) )
               items  = client->_bind( t_capital )
               cells  = 5
               press  = `GOTO` ).

    grid->ele( `List`
        )->a( n = `items`      v = client->_bind( t_lanes )
        )->a( n = `headerText` v = `Lanes and costs`

        )->tag( `DisplayListItem`
            )->a( n = `label` v = `{LABEL}`
            )->a( n = `value` v = `{VALUE}` ).

  ENDMETHOD.

  METHOD view_stat.

    " one analysis: what, how many, how much, and its share as a bar
    grid->ele( `Table`
        )->a( n = `items`      v = items
        )->a( n = `headerText` v = title
        )->a( n = `noDataText` v = `Nothing there`

        )->ele( `columns`
            )->ele( `Column`
                )->tag( `Text`
                    )->a( n = `text` v = first
            )->end(
            )->ele( `Column`
                )->a( n = `hAlign` v = `End`

                )->tag( `Text`
                    )->a( n = `text` v = count
            )->end(
            )->ele( `Column`
                )->a( n = `hAlign` v = `End`

                )->tag( `Text`
                    )->a( n = `text` v = `Volume`
            )->end(
            )->ele( `Column`
                )->a( n = `width` v = `9rem`

                )->tag( `Text`
                    )->a( n = `text` v = `Share`
            )->end(
        )->end(

        )->ele( `items`
            )->ele( `ColumnListItem`

                )->tag( `Text`
                    )->a( n = `text` v = `{LABEL}`
                )->tag( `Text`
                    )->a( n = `text` v = `{COUNT}`
                )->tag( `Text`
                    )->a( n = `text` v = `{QUANTITY}`
                )->tag( `ProgressIndicator`
                    )->a( n = `percentValue` v = `{PERCENT}`
                    )->a( n = `displayValue` v = `{SHARE}`
                    )->a( n = `showValue`    v = `true` ).

  ENDMETHOD.

  METHOD view_proposals.

    DATA(filter) = tabs->ele( `IconTabFilter`
        )->a( n = `key`  v = `PROPOSALS`
        )->a( n = `text` v = `Proposals` ).
    IF tab <> `PROPOSALS`.
      RETURN.
    ENDIF.

    DATA(grid) = filter->ele( `ScrollContainer`
        )->a( n = `height`     v = `19rem`
        )->a( n = `vertical`   v = `true`
        )->a( n = `horizontal` v = `false`

        )->ele( n = `Grid` ns = `l`
            )->a( n = `defaultSpan` v = `XL6 L6 M12 S12`
            )->a( n = `class`       v = `sapUiSmallMarginTop` ).

    " where to put a material away
    DATA(put) = grid->ele( `VBox` ).

    put->tag( `Title`
        )->a( n = `text` v = `Put away: where does the material go?` ).

    DATA(line) = put->ele( `HBox`
        )->a( n = `alignItems` v = `Center`
        )->a( n = `wrap`       v = `Wrap`
        )->a( n = `class`      v = `sapUiTinyMarginTop` ).

    line->ele( `Select`
        )->a( n = `selectedKey` v = client->_bind( put_material )
        )->a( n = `items`       v = client->_bind( t_option )
        )->a( n = `width`       v = `18rem`

        )->tag( n = `Item` ns = `core`
            )->a( n = `key`  v = `{KEY}`
            )->a( n = `text` v = `{TEXT}` ).
    line->tag( `Button`
        )->a( n = `text`  v = `Propose a bin`
        )->a( n = `type`  v = `Emphasized`
        )->a( n = `class` v = `sapUiTinyMarginBegin`
        )->a( n = `press` v = client->_event( `PUTAWAY` ) ).

    put->tag( `Text`
        )->a( n = `text`  v = client->_bind( put_text )
        )->a( n = `class` v = `sapUiTinyMarginTop` ).
    put->tag( `Text`
        )->a( n = `text`  v = client->_bind( move_text )
        )->a( n = `class` v = `sapUiSmallMarginTop` ).

    view_list( parent = grid
               title  = `Relocate: these lanes can be emptied`
               labels = VALUE #( ( `From lane` ) ( `To lane` ) ( `Material` ) ( `Handling units` ) ( `Volume` ) ( `Free afterwards` ) )
               items  = client->_bind( t_move )
               cells  = 6
               press  = `MOVE` ).
    view_list( parent = grid
               title  = `Old stock behind young stock`
               labels = VALUE #( ( `Lane` ) ( `Material` ) ( `Oldest package` ) ( `In front` ) ( `Blocked in` ) )
               items  = client->_bind( t_fifo )
               cells  = 5
               press  = `GOTO` ).
    view_list( parent      = grid
               title       = `Physical inventory: count next`
               labels      = VALUE #( ( `Lane` ) ( `Handling units` ) ( `Last physical inventory` ) ( `` ) )
               items       = client->_bind( t_count )
               cells       = 3
               press       = `GOTO`
               action      = `COUNT_DONE`
               action_icon = `sap-icon://accept`
               action_tip  = `Counted today` ).
    view_list( parent = grid
               title  = `Other material than intended`
               labels = VALUE #( ( `Lane` ) ( `Intended` ) ( `Stored there` ) ( `Volume` ) )
               items  = client->_bind( t_target )
               cells  = 4
               press  = `GOTO` ).
    view_list( parent      = grid
               title       = `Tasks`
               labels      = VALUE #( ( `Lane` ) ( `Task` ) ( `Who` ) ( `Created` ) ( `State` ) ( `` ) )
               items       = client->_bind( t_task )
               cells       = 4
               status      = abap_true
               action      = `TASK_TOGGLE`
               action_icon = `sap-icon://complete`
               action_tip  = `Done or open again` ).
    view_list( parent = grid
               title  = `Gaps in the data`
               labels = VALUE #( ( `Gap` ) ( `Examples` ) ( `Count` ) )
               items  = client->_bind( t_quality )
               cells  = 2
               status = abap_true ).

  ENDMETHOD.

  METHOD view_outlook.

    DATA(filter) = tabs->ele( `IconTabFilter`
        )->a( n = `key`  v = `OUTLOOK`
        )->a( n = `text` v = `Preview` ).
    IF tab <> `OUTLOOK`.
      RETURN.
    ENDIF.

    DATA(grid) = filter->ele( `ScrollContainer`
        )->a( n = `height`     v = `19rem`
        )->a( n = `vertical`   v = `true`
        )->a( n = `horizontal` v = `false`

        )->ele( n = `Grid` ns = `l`
            )->a( n = `defaultSpan` v = `XL6 L6 M12 S12`
            )->a( n = `class`       v = `sapUiSmallMarginTop` ).

    grid->ele( `VBox`

        )->tag( `Title`
            )->a( n = `text` v = `When is the warehouse full?`
        )->tag( `Text`
            )->a( n = `text`  v = client->_bind( outlook_text )
            )->a( n = `class` v = `sapUiTinyMarginTop` ).

    view_list( parent = grid
               title  = `Stock of the next 14 days`
               labels = VALUE #( ( `Day` ) ( `Receipt` ) ( `Issue` ) ( `Stock` ) ( `Fill level` ) )
               items  = client->_bind( t_day )
               cells  = 4
               bar    = abap_true ).
    view_list( parent = grid
               title  = `Coverage: how long does the stock last?`
               labels = VALUE #( ( `Material` ) ( `Stock` ) ( `Issue in 7 days` ) ( `Coverage` ) )
               items  = client->_bind( t_range )
               cells  = 3
               status = abap_true
               press  = `MATERIAL` ).
    view_list( parent = grid
               title  = `Room for the production of today and tomorrow`
               labels = VALUE #( ( `Material` ) ( `Receipt` ) ( `Free in its lanes` ) ( `Matching empty lanes` ) ( `Result` ) )
               items  = client->_bind( t_space )
               cells  = 4
               status = abap_true
               press  = `MATERIAL` ).

  ENDMETHOD.

  METHOD view_history.

    DATA(filter) = tabs->ele( `IconTabFilter`
        )->a( n = `key`  v = `HISTORY`
        )->a( n = `text` v = `History` ).
    IF tab <> `HISTORY`.
      RETURN.
    ENDIF.

    DATA(grid) = filter->ele( `ScrollContainer`
        )->a( n = `height`     v = `19rem`
        )->a( n = `vertical`   v = `true`
        )->a( n = `horizontal` v = `false`

        )->ele( n = `Grid` ns = `l`
            )->a( n = `defaultSpan` v = `XL6 L6 M12 S12`
            )->a( n = `class`       v = `sapUiSmallMarginTop` ).

    " the plan as it was: the slider counts the days back
    grid->ele( `VBox`

        )->tag( `Title`
            )->a( n = `text` v = `Time travel: the plan on an earlier day`
        )->tag( `Slider`
            )->a( n = `value`  v = client->_bind( back )
            )->a( n = `min`    v = `0`
            )->a( n = `max`    v = `56`
            )->a( n = `step`   v = `1`
            )->a( n = `width`  v = `90%`
            )->a( n = `class`  v = `sapUiSmallMarginTop`
            )->a( n = `change` v = client->_event( `BACK` )
        )->tag( `Text`
            )->a( n = `text` v = client->_bind( back_text ) ).

    view_list( parent = grid
               title  = `Fill level of the last eight weeks`
               labels = VALUE #( ( `Day` ) ( `Stock` ) ( `Of which old stock` ) ( `Fill level` ) )
               items  = client->_bind( t_trend )
               cells  = 3
               bar    = abap_true ).
    view_list( parent = grid
               title  = `Lanes without movement for 30 days`
               labels = VALUE #( ( `Lane` ) ( `Material` ) ( `Last movement` ) ( `Days` ) ( `Volume` ) ( `Value` ) )
               items  = client->_bind( t_slow )
               cells  = 6
               press  = `GOTO` ).

  ENDMETHOD.

  METHOD view_list.

    DATA(table) = parent->ele( `Table`
        )->a( n = `items`      v = items
        )->a( n = `headerText` v = title
        )->a( n = `noDataText` v = `Nothing there` ).

    DATA(columns) = table->ele( `columns` ).

    LOOP AT labels INTO DATA(lv_label).
      columns->ele( `Column`
          )->tag( `Text`
              )->a( n = `text` t = lv_label ).
    ENDLOOP.

    DATA(row) = table->ele( `items`
        )->ele( `ColumnListItem` ).

    " attributes first: once the row has a cell they would land on the cell
    IF press IS NOT INITIAL.
      row->a( n = `type`  v = `Active`
          )->a( n = `press` v = client->_event( val = press
                                                arg = `${KEY}` ) ).
    ENDIF.

    DO cells TIMES.
      row->tag( `Text`
          )->a( n = `text` v = |\{C{ sy-index }\}| ).
    ENDDO.

    IF bar = abap_true.
      row->tag( `ProgressIndicator`
          )->a( n = `percentValue` v = `{PERCENT}`
          )->a( n = `displayValue` v = `{BAR}`
          )->a( n = `showValue`    v = `true`
          )->a( n = `state`        v = `{= ${STATE} || 'None' }` ).
    ENDIF.

    IF status = abap_true.
      row->tag( `ObjectStatus`
          )->a( n = `text`  v = `{S}`
          )->a( n = `state` v = `{STATE}` ).
    ENDIF.

    IF action IS NOT INITIAL.
      row->tag( `Button`
          )->a( n = `icon`    v = action_icon
          )->a( n = `type`    v = `Transparent`
          )->a( n = `tooltip` v = action_tip
          )->a( n = `press`   v = client->_event( val = action
                                                  arg = `${KEY}` ) ).
    ENDIF.

  ENDMETHOD.

  METHOD lane_dialog_open.

    DATA lt_fact TYPE string_table.

    DATA(ls_lane) = VALUE #( mt_lane[ lane = lane_key ] OPTIONAL ).
    DATA(lv_note) = zcerp_cl_ewm_whm_plan=>note_of( ls_lane ).

    " what the lane holds, and what is to be done there - above the fields
    lt_fact = VALUE #(
      ( |Material: { COND #( WHEN ls_lane-material IS INITIAL THEN `-` ELSE |{ ls_lane-material_name } ({ ls_lane-material })| ) }| )
      ( |Fill level: { zcerp_cl_ewm_whm_plan=>percent( ls_lane-fill ) } - { zcerp_cl_ewm_whm_plan=>volume( ls_lane-quantity ) } | &&
        |of { zcerp_cl_ewm_whm_plan=>volume( ls_lane-capacity ) } in { ls_lane-hu_count } handling units| )
      ( |Stock value: { zcerp_cl_ewm_whm_plan=>number( ls_lane-value ) } { currency }| )
      ( |Old stock: { zcerp_cl_ewm_whm_plan=>volume( ls_lane-old_quantity ) } ({ zcerp_cl_ewm_whm_plan=>percent( ls_lane-old_share ) })| )
      ( |Oldest package: { COND #( WHEN ls_lane-oldest IS INITIAL THEN `-`
                                   ELSE |{ zcerp_cl_ewm_whm_plan=>date( ls_lane-oldest ) }, Ø { ls_lane-avg_age } days| ) }| )
      ( |Open warehouse tasks: { ls_lane-open_tasks } - ABC class: { COND #( WHEN ls_lane-abc IS INITIAL THEN `-` ELSE ls_lane-abc ) }| )
      ( |Note: { COND #( WHEN lv_note IS INITIAL THEN `-` ELSE lv_note ) }| ) ).
    LOOP AT t_task INTO DATA(ls_task) WHERE c1 = lane_key.
      INSERT |Task ({ ls_task-s }): { ls_task-c2 }{ COND #( WHEN ls_task-c3 IS NOT INITIAL THEN | - { ls_task-c3 }| ) }| INTO TABLE lt_fact.
    ENDLOOP.

    DATA(lt_listbox) = VALUE z2ui5_cl_utk_pop_values=>ty_t_listbox(
                         FOR ls_option IN t_option ( name = `TARGET` key = ls_option-key text = ls_option-text ) ).

    client->nav_app_call( z2ui5_cl_utk_pop_values=>factory(
        i_title               = |Lane { lane_key }|
        i_text                = concat_lines_of( table = lt_fact
                                                 sep   = cl_abap_char_utilities=>newline )
        i_listbox             = lt_listbox
        i_button_text_confirm = `Save`
        i_button_text_cancel  = `Close`
        i_fields              = VALUE #(
          ( name = `REMARK`     text = `Remark`       value = ls_lane-remark )
          ( name = `LAST_COUNT` text = `Last physical inventory` value = COND #( WHEN ls_lane-last_count IS NOT INITIAL THEN ls_lane-last_count )
            kind = z2ui5_cl_utk_pop_values=>cs_kind-date )
          ( name = `TARGET`     text = `Intended for`  value = ls_lane-target
            kind = z2ui5_cl_utk_pop_values=>cs_kind-listbox )
          ( name = `INACTIVE`   text = `Inactive - the lane is not used` flag = ls_lane-inactive
            kind = z2ui5_cl_utk_pop_values=>cs_kind-checkbox )
          ( name = `LOCKED`     text = `Blocked - no putaway or removal`       flag = ls_lane-locked
            kind = z2ui5_cl_utk_pop_values=>cs_kind-checkbox )
          ( name = `TASK`       text = `New task` )
          ( name = `OWNER`      text = `Who` ) ) ) ).

  ENDMETHOD.

  METHOD material_dialog_open.

    DATA(ls_material) = VALUE #( mt_mat[ material = mat_key ] OPTIONAL ).

    client->nav_app_call( z2ui5_cl_utk_pop_values=>factory(
        i_title               = |{ ls_material-name } ({ mat_key })|
        i_text                = |0 or empty means: not maintained. The monitor then works out the stack height from the | &&
                                |pallet size, the safety stock takes { zcerp_cl_ewm_whm_calc=>cs_safety-default_lead_days } days.|
        i_button_text_confirm = `Save`
        i_button_text_cancel  = `Close`
        i_fields              = VALUE #(
          ( name  = `STACK`
            text  = `Stack height in pallets`
            value = COND #( WHEN ls_material-stack_given = abap_true THEN |{ ls_material-stack }| ) )
          ( name  = `LEAD`
            text  = `Replenishment lead time in days`
            value = COND #( WHEN ls_material-lead_default = abap_false THEN |{ ls_material-lead_days }| ) ) ) ) ).

  ENDMETHOD.

  METHOD layout_init.

    row_layout = z2ui5_cl_utk_layo_manager=>factory(
        data     = REF #( t_row )
        control  = z2ui5_cl_utk_layo_manager=>m_table
        handle01 = zabaputil_cl_util_util_context=>rtti_get_classname_by_ref( me )
        handle02 = `LANES`
        t_column = VALUE #( ( fname = `LANE`       text = `Lane`           width = `5rem` )
                            ( fname = `AREA`       text = `Hall` )
                            ( fname = `MATERIAL`   text = `Material number`  width = `7rem` )
                            ( fname = `NAME`       text = `Material` )
                            ( fname = `FILL_BAR`   text = `Fill level`       width = `9rem` )
                            ( fname = `FILL`       text = `Fill level %`     halign = `End` hidden = abap_true )
                            ( fname = `HU`         text = `HUs`             width = `4rem` halign = `End` )
                            ( fname = `QUANTITY`   text = `Volume m³`      halign = `End` )
                            ( fname = `CAPACITY`   text = `Capacity m³`    halign = `End` )
                            ( fname = `OLD`        text = `Old stock m³`   halign = `End` )
                            ( fname = `OLDEST`     text = `Oldest package` )
                            ( fname = `AVG_AGE`    text = `Ø age days`    halign = `End` hidden = abap_true )
                            ( fname = `ABC`        text = `ABC`             width = `3rem` )
                            ( fname = `LAST_COUNT` text = `Last physical inventory` )
                            ( fname = `REMARK`     text = `Remark`       hidden = abap_true )
                            ( fname = `NOTE`       text = `Note` ) ) ).

  ENDMETHOD.

  METHOD on_navigated.

    DATA(lo_prev) = client->get_app_prev( ).

    " the settings of the lane table
    z2ui5_cl_utk_layo_pop=>take_over( client = client
                                      layout = row_layout ).

    IF lo_prev IS INSTANCE OF z2ui5_cl_utk_pop_values.
      DATA(lo_values) = CAST z2ui5_cl_utk_pop_values( lo_prev ).
      IF lo_values->result( )-check_confirmed = abap_true AND lane_key IS NOT INITIAL.
        on_lane_save( lo_values ).
      ELSEIF lo_values->result( )-check_confirmed = abap_true AND mat_key IS NOT INITIAL.
        on_material_save( lo_values ).
      ENDIF.
    ENDIF.

    CLEAR: lane_key, mat_key.
    model_load( ).

  ENDMETHOD.

  METHOD on_event.

    CASE client->get_event( ).

      WHEN `LANE`.
        " selected already carries what the plan wrote into the model; a
        " second click on the lane takes the selection away again
        lane_key = selected.
        model_load( ).
        IF lane_key IS NOT INITIAL.
          lane_dialog_open( ).
        ENDIF.

      WHEN `ROW_SELECT` OR `ROW` OR `GOTO`.
        " a row of the lane table, a lane of a list
        selected = client->get_event_arg( ).
        model_load( ).
        fit = selected.

      WHEN `MOVE`.
        " the plan shows where from and where to
        focus_move = client->get_event_arg( ).
        put_active = abap_false.
        quick      = abap_false.
        CLEAR search.
        model_load( ).
        fit = highlight.

      WHEN `PUTAWAY`.
        put_active = abap_true.
        quick      = abap_false.
        CLEAR focus_move.
        CLEAR search.
        model_load( ).
        fit = highlight.

      WHEN `COUNT_DONE`.
        on_count_done( ).

      WHEN `TASK_TOGGLE`.
        zcerp_cl_ewm_whm_tasks=>toggle( client->get_event_arg( ) ).
        model_load( ).

      WHEN `BACK`.
        model_load( ).

      WHEN `WALL`.
        client->nav_app_call( NEW zcerp_cl_ewm_whm_app_wall( source_kind ) ).

      WHEN `MOBILE`.
        client->nav_app_call( NEW zcerp_cl_ewm_whm_app_mobile( source_kind ) ).

      WHEN `DEMO`.
        demo_begin( ).
        model_load( ).

      WHEN `ROWFILTER`.
        model_load( ).

      WHEN `EXPORT`.
        on_export( ).

      WHEN `MATERIAL`.
        search     = client->get_event_arg( ).
        quick      = abap_false.
        put_active = abap_false.
        CLEAR focus_move.
        model_load( ).
        fit = highlight.

      WHEN `MAT_EDIT`.
        mat_key = client->get_event_arg( ).
        model_load( ).
        material_dialog_open( ).

      WHEN `SEARCH`.
        quick      = abap_false.
        put_active = abap_false.
        CLEAR focus_move.
        model_load( ).
        fit = highlight.

      WHEN `QUICK`.
        CLEAR search.
        CLEAR focus_move.
        put_active = abap_false.
        quick      = abap_true.
        mode  = zcerp_cl_ewm_whm_plan=>cs_mode-compress.
        model_load( ).
        fit = highlight.

      WHEN `ALL`.
        CLEAR search.
        CLEAR fit.
        CLEAR focus_move.
        CLEAR put_text.
        quick      = abap_false.
        put_active = abap_false.
        back       = 0.
        model_load( ).

      WHEN `AUTO`.
        IF auto = abap_true.
          client->timer_set( event    = `TICK`
                             delay_ms = 60000
                             no_busy  = abap_true ).
        ELSE.
          client->timer_stop( ).
        ENDIF.

      WHEN `MODE` OR `DAYS` OR `REFRESH` OR `TICK`.
        model_load( ).

      WHEN `FORKLIFT`.
        " a forklift shows its ways; a second click hides them again
        forklift = COND #( WHEN forklift = client->get_event_arg( ) THEN `` ELSE client->get_event_arg( ) ).
        " the legend names the forklift, too
        model_load( ).

      WHEN `TAB`.
        tab = client->get_event_arg( ).
        view_display( ).

      WHEN `PLAN_VIEW`.
        hall_fill( ).
        view_display( ).

      WHEN OTHERS.
        " the settings and the column sort of the lane table
        z2ui5_cl_utk_layo_pop=>on_event_layout( client = client
                                                layout = row_layout
                                                data   = REF #( t_row ) ).

    ENDCASE.

  ENDMETHOD.

  METHOD on_lane_save.

    DATA(lv_count) = popup->result_value( `LAST_COUNT` ).
    zcerp_cl_ewm_whm_source_master=>lane_save( VALUE #( lane       = lane_key
                                                       inactive   = xsdbool( popup->result_value( `INACTIVE` ) IS NOT INITIAL )
                                                       locked     = xsdbool( popup->result_value( `LOCKED` ) IS NOT INITIAL )
                                                       last_count = COND #( WHEN strlen( lv_count ) = 8 AND lv_count CO `0123456789`
                                                                            THEN lv_count )
                                                       remark     = popup->result_value( `REMARK` )
                                                       target     = popup->result_value( `TARGET` ) ) ).

    " a new task of the lane, typed into the same popup
    DATA(lv_task) = condense( popup->result_value( `TASK` ) ).
    IF lv_task IS NOT INITIAL.
      zcerp_cl_ewm_whm_tasks=>add( lane  = lane_key
                                  text  = lv_task
                                  owner = condense( popup->result_value( `OWNER` ) ) ).
    ENDIF.

    client->message_toast_display( |Lane { lane_key } saved| ).

  ENDMETHOD.

  METHOD on_count_done.

    " counted today: the lane keeps everything else it has
    DATA(lv_lane) = client->get_event_arg( ).
    DATA(lt_lane) = source( )->read_lanes( ).
    DATA(ls_lane) = VALUE #( lt_lane[ lane = lv_lane ] OPTIONAL ).
    IF ls_lane IS INITIAL.
      RETURN.
    ENDIF.

    ls_lane-last_count = zabaputil_cl_util_util_context=>time_get_user_now( )-date.
    zcerp_cl_ewm_whm_source_master=>lane_save( ls_lane ).

    client->message_toast_display( |Lane { lv_lane } marked as counted| ).
    model_load( ).

  ENDMETHOD.

  METHOD on_material_save.

    DATA(lv_stack) = condense( popup->result_value( `STACK` ) ).
    DATA(lv_lead)  = condense( popup->result_value( `LEAD` ) ).
    IF lv_stack CN `0123456789` OR lv_lead CN `0123456789` OR strlen( lv_stack ) > 2 OR strlen( lv_lead ) > 3.
      client->message_box_display( text = `Stack height and replenishment lead time are whole numbers.`
                                   type = `error` ).
      RETURN.
    ENDIF.

    zcerp_cl_ewm_whm_source_master=>material_save( material  = mat_key
                                                  stack     = COND #( WHEN lv_stack IS NOT INITIAL THEN CONV i( lv_stack ) )
                                                  lead_days = COND #( WHEN lv_lead IS NOT INITIAL THEN CONV i( lv_lead ) ) ).

    client->message_toast_display( |Material { mat_key } saved| ).

  ENDMETHOD.

  METHOD on_export.

    " the table as the user sees it - filtered and sorted - as a spreadsheet
    " workbook; the popup of ui-toolkit lets the user pick the columns
    client->nav_app_call( z2ui5_cl_utk_pop_export=>factory(
        i_tab       = t_row
        i_file_name = `warehouse-monitor-lanes.xlsx`
        i_title     = `Export lanes`
        i_text      = `The columns of the file:`
        i_button_text_cancel = `Cancel`
        i_fields    = VALUE #( ( name = `LANE`       label = `Lane` )
                               ( name = `AREA`       label = `Hall` )
                               ( name = `MATERIAL`   label = `Material number` )
                               ( name = `NAME`       label = `Material` )
                               ( name = `FILL`       label = `Fill level %` )
                               ( name = `HU`         label = `Handling units` )
                               ( name = `QUANTITY`   label = `Volume m³` )
                               ( name = `CAPACITY`   label = `Capacity m³` )
                               ( name = `OLD`        label = `Old stock m³` )
                               ( name = `OLDEST`     label = `Oldest package` )
                               ( name = `AVG_AGE`    label = `Ø age days` )
                               ( name = `ABC`        label = `ABC` )
                               ( name = `LAST_COUNT` label = `Last physical inventory` )
                               ( name = `REMARK`     label = `Remark` )
                               ( name = `NOTE`       label = `Note` ) ) ) ).

  ENDMETHOD.

  METHOD source.

    " the system's data - with ?source=demo the mock of business-api answers,
    " as set at the start of the roundtrip
    result = zcerp_cl_ewm_whm_sources=>get( ).

  ENDMETHOD.

  METHOD model_load.

    DATA(ls_model) = zcerp_cl_ewm_whm_sources=>load( COND i( WHEN days CO `0123456789` AND days IS NOT INITIAL THEN days ELSE 90 ) ).
    strip->set( val  = ls_model-error
                type = z2ui5_cl_utk_msg_strip=>cs_type-error ).
    failed = strip->is_error( ).
    IF failed = abap_false.
      model_fill( ls_model ).
    ENDIF.

  ENDMETHOD.

  METHOD model_fill.

    DATA(lo_source) = model-source.
    DATA(lo_calc)   = model-calc.
    DATA(lo_advice) = model-advice.
    DATA(ls_now)    = zabaputil_cl_util_util_context=>time_get_user_now( ).

    DATA(lt_task) = zcerp_cl_ewm_whm_tasks=>read( ).

    currency = lo_calc->s_total-currency.

    kpi_fill( lo_calc->s_total ).
    lanes_fill( lanes = lo_calc->t_lane
                areas = lo_source->read_areas( ) ).
    " the order the user sorted the table in stays
    row_layout->sort( data = REF #( t_row ) ).
    materials_fill( lo_calc->t_material ).
    hus_fill( lo_calc ).
    analysis_fill( lo_calc ).
    advice_fill( lo_advice ).
    tasks_fill( lt_task ).
    mt_lane = lo_calc->t_lane.
    mt_mat  = lo_calc->t_material.
    highlight_proposal( lo_advice ).

    " the plan: today's lanes in the colours of the mode - or the stock of
    " the day the slider points at
    IF back < 0 OR back > 56.
      back = 0.
    ENDIF.

    t_item = zcerp_cl_ewm_whm_plan=>items(
                         lanes   = lo_calc->t_lane
                         mode    = mode
                         advice  = lo_advice
                         in_past = xsdbool( back > 0 )
                         past    = lo_advice->past( back )
                         flagged = VALUE #( FOR ls_task IN lt_task WHERE ( done = abap_false ) ( ls_task-lane ) ) ).
    t_area = zcerp_cl_ewm_whm_plan=>areas( areas = lo_source->read_areas( )
                                          gates = lo_source->read_gates( ) ).
    traffic_fill( ).
    hall_fill( ).

    IF back > 0.
      legend    = |The plan shows the stock of { zcerp_cl_ewm_whm_plan=>date( CONV d( ls_now-date - back ) ) }|.
      back_text = |{ zcerp_cl_ewm_whm_plan=>date( CONV d( ls_now-date - back ) ) } - { back } days ago. Far left is today.|.
    ELSE.
      legend    = zcerp_cl_ewm_whm_plan=>legend( mode   = mode
                                                advice = lo_advice ).
      IF traffic = abap_true AND ways = abap_false.
        legend = |{ legend } - trips: { COND #( WHEN forklift IS INITIAL THEN `click a forklift` ELSE forklift ) }|.
      ENDIF.
      back_text = `Today. Drag the slider to the right to go back up to eight weeks.`.
    ENDIF.

    t_option = VALUE #( ( key = `` text = `(no material)` ) ).
    LOOP AT lo_source->read_materials( ) INTO DATA(ls_option).
      INSERT VALUE #( key  = ls_option-material
                      text = |{ ls_option-name } ({ ls_option-material })| )
             INTO TABLE t_option.
    ENDLOOP.

    stamp = |As of { ls_now-time TIME = ISO }|.

  ENDMETHOD.

  METHOD traffic_fill.

    CLEAR: t_marker, t_line.
    " today only, and only when asked for
    IF traffic = abap_false OR back > 0.
      RETURN.
    ENDIF.

    DATA(lv_warehouse) = CONV string( zcerp_cl_ewm_whm_live_source=>cs_config-warehouse ).
    CAST zcerp_if_ewm_rsrc_source( NEW zcerp_cl_ewm_rsrc_source_live( ) )->resources_read(
        EXPORTING warehouse = lv_warehouse
        IMPORTING resources = DATA(lt_resource) ).
    CAST zcerp_if_ewm_queue_source( NEW zcerp_cl_ewm_queue_source_live( ) )->work_read(
        EXPORTING warehouse = lv_warehouse
        IMPORTING orders    = DATA(lt_order)
                  tasks     = DATA(lt_task) ).

    DATA(ls_traffic) = zcerp_cl_ewm_whm_plan=>traffic( items     = t_item
                                                      areas     = t_area
                                                      resources = lt_resource
                                                      tasks     = lt_task
                                                      orders    = lt_order
                                                      all_ways  = ways
                                                      resource  = forklift ).
    t_marker = ls_traffic-markers.
    t_line   = ls_traffic-lines.

  ENDMETHOD.

  METHOD hall_fill.

    CLEAR: t_box, t_door, t_marker3d, t_route3d.
    IF plan_view <> `3D`.
      RETURN.
    ENDIF.

    DATA(ls_hall) = zcerp_cl_ewm_whm_plan=>hall_3d( items   = t_item
                                                   areas   = t_area
                                                   traffic = VALUE #( markers = t_marker
                                                                      lines   = t_line ) ).
    t_box       = ls_hall-boxes.
    t_door      = ls_hall-doors.
    t_marker3d  = ls_hall-markers.
    t_route3d   = ls_hall-routes.
    floor_width = ls_hall-width.
    floor_depth = ls_hall-depth.

  ENDMETHOD.

  METHOD highlight_proposal.

    " one proposal at a time is pointed out in the plan; it takes the place
    " of what the search or the quick wins had highlighted
    IF focus_move IS NOT INITIAL.

      DATA(ls_move) = VALUE #( advice->t_move[ source = focus_move ] OPTIONAL ).
      IF ls_move IS INITIAL.
        CLEAR focus_move.
        RETURN.
      ENDIF.
      highlight = concat_lines_of( table = VALUE string_table( ( ls_move-source ) ( LINES OF ls_move-targets ) )
                                   sep   = `,` ).

    ELSEIF put_active = abap_true.

      DATA(lt_place) = advice->putaway( put_material ).
      IF lt_place IS INITIAL.
        put_text = `There is no suitable bin for this material.`.
        CLEAR highlight.
        RETURN.
      ENDIF.

      highlight = concat_lines_of( table = VALUE string_table( FOR ls_place IN lt_place ( ls_place-lane ) )
                                   sep   = `,` ).
      put_text  = concat_lines_of(
                      table = VALUE string_table(
                                  FOR ls_place IN lt_place INDEX INTO lv_index
                                  ( |{ lv_index }. Lane { ls_place-lane } - | &&
                                    COND string( WHEN ls_place-reason = zcerp_cl_ewm_whm_advice=>cs_putaway-same
                                                 THEN `the material is already stored there, `
                                                 ELSE `empty lane, ` ) &&
                                    |{ zcerp_cl_ewm_whm_plan=>volume( ls_place-free ) } free| ) )
                      sep   = `   ` ).

    ENDIF.

  ENDMETHOD.

  METHOD kpi_fill.

    t_kpi = VALUE #(
      ( label = `Stock`                     value = zcerp_cl_ewm_whm_plan=>volume( total-quantity ) )
      ( label = `Stock value`                 value = |{ zcerp_cl_ewm_whm_plan=>number( total-value ) } { total-currency }| )
      ( label = `Capacity`                   value = zcerp_cl_ewm_whm_plan=>volume( total-capacity ) )
      ( label = `Fill level`                    value = zcerp_cl_ewm_whm_plan=>percent( total-fill ) )
      ( label = `Occupied lanes`              value = |{ total-lanes_used } of { total-lanes - total-lanes_inactive }| )
      ( label = `Capacity of free lanes`      value = zcerp_cl_ewm_whm_plan=>volume( total-free_capacity ) )
      ( label = `Ø fill level of used lanes` value = zcerp_cl_ewm_whm_plan=>percent( total-fill_used ) )
      ( label = |Older than { days } days|     value = |{ zcerp_cl_ewm_whm_plan=>volume( total-old_quantity ) } ({ zcerp_cl_ewm_whm_plan=>percent( total-old_share ) })| )
      ( label = `Materials`                 value = |{ total-materials }| )
      ( label = `Quick Wins`                  value = |{ total-quick_wins }| )
      ( label = `Below safety stock`          value = |{ total-below_safety } materials| )
      ( label = `Occupied length`               value = |{ zcerp_cl_ewm_whm_plan=>number( total-length_used ) } of {
                                                                                                     zcerp_cl_ewm_whm_plan=>number( total-length_used + total-length_free ) } m| )
      ( label = `Open warehouse tasks`        value = |{ total-open_tasks } in { total-lanes_tasks } lanes| ) ).

    t_lanes = VALUE #(
      ( label = `Lanes in total`              value = |{ total-lanes }| )
      ( label = `Occupied`                     value = |{ total-lanes_used }| )
      ( label = `Free`                       value = |{ total-lanes_free }| )
      ( label = `Also occupied by overwidth` value = |{ total-lanes_taken }| )
      ( label = `Inactive`                    value = |{ total-lanes_inactive }| )
      ( label = `With several materials`     value = |{ total-lanes_mixed }| )
      ( label = `Counted this year`          value = |{ total-lanes_counted } of { total-lanes - total-lanes_inactive }| )
      ( label = `Occupied length`              value = |{ zcerp_cl_ewm_whm_plan=>number( total-length_used ) } m| )
      ( label = `Free length`                value = |{ zcerp_cl_ewm_whm_plan=>number( total-length_free ) } m| )
      ( label = `With open warehouse tasks`  value = |{ total-lanes_tasks }| ) ).

  ENDMETHOD.

  METHOD lanes_fill.

    DATA lt_highlight TYPE string_table.

    DATA(lv_search) = to_upper( condense( search ) ).
    DATA(lv_filter) = to_upper( condense( row_filter ) ).

    CLEAR t_row.
    LOOP AT lanes INTO DATA(ls_lane).

      DATA(lv_fill) = COND string( WHEN ls_lane-inactive = abap_true OR ls_lane-taken_by IS NOT INITIAL
                                   THEN ``
                                   ELSE zcerp_cl_ewm_whm_plan=>percent( ls_lane-fill ) ).
      DATA(lv_note) = zcerp_cl_ewm_whm_plan=>note_of( ls_lane ).
      DATA(lv_area) = VALUE #( areas[ area = ls_lane-area ]-title OPTIONAL ).

      " what the plan points out: the quick wins, or the lanes of the
      " material that was searched for
      IF quick = abap_true.
        IF ls_lane-quick_win = abap_true.
          INSERT ls_lane-lane INTO TABLE lt_highlight.
        ENDIF.
      ELSEIF lv_search IS NOT INITIAL AND ls_lane-material IS NOT INITIAL.
        IF to_upper( ls_lane-material ) CS lv_search OR to_upper( ls_lane-material_name ) CS lv_search.
          INSERT ls_lane-lane INTO TABLE lt_highlight.
        ENDIF.
      ENDIF.

      " the table shows the lanes the filter finds - in any of the texts
      IF lv_filter IS NOT INITIAL.
        DATA(lv_all) = to_upper( |{ ls_lane-lane } { lv_area } { ls_lane-material } { ls_lane-material_name } | &&
                                 |{ ls_lane-abc } { ls_lane-remark } { lv_note }| ).
        IF NOT lv_all CS lv_filter.
          CONTINUE.
        ENDIF.
      ENDIF.

      DATA(lv_state) = COND string( WHEN ls_lane-hu_count = 0 THEN `None`
                                    WHEN ls_lane-fill > 1     THEN `Error`
                                    WHEN ls_lane-fill <= zcerp_cl_ewm_whm_calc=>c_quick_win_fill THEN `Warning`
                                    ELSE `Success` ).
      INSERT VALUE #( lane       = ls_lane-lane
                      area       = lv_area
                      material   = ls_lane-material
                      name       = ls_lane-material_name
                      fill_bar   = VALUE #( displayvalue = lv_fill
                                            percentvalue = |{ nmin( val1 = 100
                                                                    val2 = nmax( val1 = 0
                                                                                 val2 = round( val = ls_lane-fill * 100
                                                                                               dec = 0 ) ) ) }|
                                            showvalue    = abap_true
                                            state        = lv_state
                                            visible      = xsdbool( lv_fill IS NOT INITIAL ) )
                      fill       = ls_lane-fill * 100
                      hu         = ls_lane-hu_count
                      quantity   = ls_lane-quantity
                      capacity   = ls_lane-capacity
                      old        = ls_lane-old_quantity
                      oldest     = COND #( WHEN ls_lane-oldest IS NOT INITIAL
                                           THEN |{ ls_lane-oldest DATE = ISO }| )
                      avg_age    = ls_lane-avg_age
                      abc        = ls_lane-abc
                      last_count = COND #( WHEN ls_lane-last_count IS NOT INITIAL
                                           THEN |{ ls_lane-last_count DATE = ISO }| )
                      remark     = ls_lane-remark
                      note       = lv_note )
             INTO TABLE t_row.

    ENDLOOP.

    highlight = concat_lines_of( table = lt_highlight
                                 sep   = `,` ).

    row_title = COND #( WHEN lines( t_row ) = lines( lanes )
                        THEN |{ lines( lanes ) } lanes|
                        ELSE |{ lines( t_row ) } of { lines( lanes ) } lanes| ).

  ENDMETHOD.

  METHOD materials_fill.

    t_mat = VALUE #( FOR ls_material IN materials
                     ( material  = ls_material-material
                       name      = ls_material-name
                       prodgroup = ls_material-prodgroup
                       abc       = ls_material-abc
                       xyz       = ls_material-xyz
                       demand    = |{ zcerp_cl_ewm_whm_plan=>volume( ls_material-demand_avg ) } / { ls_material-lead_days } d{
                                     COND #( WHEN ls_material-lead_default = abap_true THEN `*` ) }|
                       safety    = zcerp_cl_ewm_whm_plan=>volume( ls_material-safety )
                       sf_state  = COND #( WHEN ls_material-below_safety = abap_true THEN `Error` ELSE `None` )
                       stack     = COND #( WHEN ls_material-stack_given = abap_true
                                           THEN |{ ls_material-stack } (maintained)|
                                           ELSE |{ ls_material-stack }| )
                       lanes     = ls_material-lanes
                       quantity  = zcerp_cl_ewm_whm_plan=>volume( ls_material-quantity )
                       value     = |{ zcerp_cl_ewm_whm_plan=>number( ls_material-value ) } { currency }|
                       capacity  = zcerp_cl_ewm_whm_plan=>volume( ls_material-capacity )
                       free      = |{ zcerp_cl_ewm_whm_plan=>volume( ls_material-unused ) } ({ zcerp_cl_ewm_whm_plan=>percent( ls_material-free_share ) })|
                       old       = COND #( WHEN ls_material-old_quantity > 0
                                                                               THEN zcerp_cl_ewm_whm_plan=>volume( ls_material-old_quantity ) ) ) ).

  ENDMETHOD.

  METHOD hus_fill.

    CLEAR t_hu.
    IF selected IS INITIAL.
      hu_title = `No lane selected`.
      RETURN.
    ENDIF.

    t_hu = VALUE #( FOR ls_hu IN calc->hus( selected )
                    ( hu      = ls_hu-hu
                      name    = ls_hu-material_name
                      gr_date = zcerp_cl_ewm_whm_plan=>date( ls_hu-gr_date )
                      age     = ls_hu-age
                      volume  = zcerp_cl_ewm_whm_plan=>volume( val      = ls_hu-volume
                                                         decimals = 1 )
                      value   = |{ zcerp_cl_ewm_whm_plan=>number( ls_hu-value ) } { currency }|
                      note    = hu_note_of( ls_hu )
                      state   = COND #( WHEN ls_hu-category = zcerp_if_ewm_whm_source=>cs_category-blocked THEN `Error`
                                                                   WHEN ls_hu-old = abap_true OR ls_hu-category IS NOT INITIAL THEN `Warning`
                                                                   ELSE `None` ) ) ).

    hu_title = |Lane { selected } - { lines( t_hu ) } handling units, the oldest first|.

  ENDMETHOD.

  METHOD analysis_fill.

    t_group = stats_of( calc->t_group ).
    t_abc   = stats_of( calc->t_abc ).
    t_xyz   = stats_of( calc->t_xyz ).

    t_age = stats_of( calc->t_age ).
    LOOP AT t_age ASSIGNING FIELD-SYMBOL(<stat>).
      <stat>-label = SWITCH #( <stat>-label
                               WHEN zcerp_cl_ewm_whm_calc=>cs_age-key_0 THEN |under { zcerp_cl_ewm_whm_calc=>cs_age-days_1 } days|
                               WHEN zcerp_cl_ewm_whm_calc=>cs_age-key_1 THEN |from { zcerp_cl_ewm_whm_calc=>cs_age-days_1 } days|
                               WHEN zcerp_cl_ewm_whm_calc=>cs_age-key_2 THEN |from { zcerp_cl_ewm_whm_calc=>cs_age-days_2 } days|
                               ELSE |from { zcerp_cl_ewm_whm_calc=>cs_age-days_3 } days| ).
    ENDLOOP.

    t_special = stats_of( calc->t_special ).
    LOOP AT t_special ASSIGNING <stat>.
      <stat>-label = SWITCH #( <stat>-label
                               WHEN zcerp_if_ewm_whm_source=>cs_category-remnant THEN `Remnants`
                               WHEN zcerp_if_ewm_whm_source=>cs_category-second  THEN `B-stock`
                               WHEN zcerp_if_ewm_whm_source=>cs_category-blocked THEN `Blocked stock`
                               ELSE <stat>-label ).
    ENDLOOP.

    t_plan = VALUE #( FOR ls_plan IN calc->t_plan
                      ( label        = SWITCH #( ls_plan-days
                                                 WHEN 1 THEN `Today and tomorrow`
                                                 ELSE |The next { ls_plan-days } days| )
                        quantity_in  = zcerp_cl_ewm_whm_plan=>volume( ls_plan-quantity_in )
                        quantity_out = zcerp_cl_ewm_whm_plan=>volume( ls_plan-quantity_out )
                        net          = zcerp_cl_ewm_whm_plan=>volume( ls_plan-net )
                        " more coming than going fills the storage up
                        state        = COND #( WHEN ls_plan-net > 0 THEN `Warning` ELSE `Success` ) ) ).

  ENDMETHOD.

  METHOD stats_of.

    result = VALUE #( FOR ls_stat IN stats
                      ( label    = ls_stat-key
                        count    = |{ ls_stat-count }|
                        quantity = zcerp_cl_ewm_whm_plan=>volume( ls_stat-quantity )
                        percent  = ls_stat-share * 100
                        share    = zcerp_cl_ewm_whm_plan=>percent( ls_stat-share ) ) ).

  ENDMETHOD.

  METHOD advice_fill.

    t_move = VALUE #( FOR ls_move IN advice->t_move
                      ( key = ls_move-source
                        c1  = ls_move-source
                        c2  = concat_lines_of( table = ls_move-targets
                                               sep   = `, ` )
                        c3  = ls_move-material_name
                        c4  = |{ ls_move-hus }|
                        c5  = zcerp_cl_ewm_whm_plan=>volume( ls_move-quantity )
                        c6  = zcerp_cl_ewm_whm_plan=>volume( ls_move-gain ) ) ).

    move_text = COND #( WHEN advice->t_move IS INITIAL
                        THEN `At the moment no lane can be emptied into others.`
                        ELSE |{ lines( advice->t_move ) } relocations free { zcerp_cl_ewm_whm_plan=>volume( advice->move_gain ) } of capacity. | &&
                             `A click on a row shows source and target in the plan.` ).

    t_fifo = VALUE #( FOR ls_fifo IN advice->t_fifo
                      ( key = ls_fifo-lane
                        c1  = ls_fifo-lane
                        c2  = ls_fifo-material_name
                        c3  = |{ ls_fifo-oldest } days|
                        c4  = |{ ls_fifo-in_front } younger|
                        c5  = zcerp_cl_ewm_whm_plan=>volume( val      = ls_fifo-quantity
                                                            decimals = 1 ) ) ).

    t_count = VALUE #( FOR ls_count IN advice->t_count
                       ( key = ls_count-lane
                         c1  = ls_count-lane
                         c2  = COND #( WHEN ls_count-hus = 0 THEN `empty` ELSE |{ ls_count-hus }| )
                         c3  = COND #( WHEN ls_count-last_count IS INITIAL
                                       THEN `never`
                                       ELSE zcerp_cl_ewm_whm_plan=>date( ls_count-last_count ) ) ) ).

    t_target = VALUE #( FOR ls_target IN advice->t_target
                        ( key = ls_target-lane
                          c1  = ls_target-lane
                          c2  = ls_target-target_name
                          c3  = ls_target-material_name
                          c4  = zcerp_cl_ewm_whm_plan=>volume( ls_target-quantity ) ) ).

    t_quality = VALUE #( FOR ls_quality IN advice->t_quality
                         ( key   = ls_quality-key
                           c1    = SWITCH #( ls_quality-key
                                             WHEN zcerp_cl_ewm_whm_advice=>cs_quality-no_date     THEN `Handling unit without goods receipt date`
                                             WHEN zcerp_cl_ewm_whm_advice=>cs_quality-no_size     THEN `Stored material without dimensions`
                                             WHEN zcerp_cl_ewm_whm_advice=>cs_quality-no_lane     THEN `Stock on an unknown lane`
                                             WHEN zcerp_cl_ewm_whm_advice=>cs_quality-no_material THEN `Stock with unknown material`
                                             ELSE `Lane without dimensions` )
                           c2    = ls_quality-sample
                           s     = |{ ls_quality-count }|
                           state = COND #( WHEN ls_quality-count = 0 THEN `Success` ELSE `Warning` ) ) ).

    t_range = VALUE #( FOR ls_range IN advice->t_range
                       ( key   = ls_range-material
                         c1    = ls_range-material_name
                         c2    = zcerp_cl_ewm_whm_plan=>volume( ls_range-quantity )
                         c3    = zcerp_cl_ewm_whm_plan=>volume( ls_range-out_week )
                         s     = SWITCH #( ls_range-status
                                                             WHEN zcerp_cl_ewm_whm_advice=>cs_range-none  THEN `no issue planned`
                                                             WHEN zcerp_cl_ewm_whm_advice=>cs_range-short THEN |{ ls_range-days } days - runs empty|
                                                             WHEN zcerp_cl_ewm_whm_advice=>cs_range-long  THEN |{ ls_range-days } days - overstock|
                                                             ELSE |{ ls_range-days } days| )
                         state = SWITCH #( ls_range-status
                                                             WHEN zcerp_cl_ewm_whm_advice=>cs_range-short THEN `Error`
                                                             WHEN zcerp_cl_ewm_whm_advice=>cs_range-long  THEN `Warning`
                                                             WHEN zcerp_cl_ewm_whm_advice=>cs_range-ok    THEN `Success`
                                                             ELSE `None` ) ) ).

    t_day = VALUE #( FOR ls_day IN advice->t_day
                     ( key     = ls_day-day
                       c1      = zcerp_cl_ewm_whm_plan=>date( ls_day-day )
                       c2      = zcerp_cl_ewm_whm_plan=>volume( ls_day-quantity_in )
                       c3      = zcerp_cl_ewm_whm_plan=>volume( ls_day-quantity_out )
                       c4      = zcerp_cl_ewm_whm_plan=>volume( ls_day-quantity )
                       percent = nmin( val1 = ls_day-fill * 100
                                                                           val2 = 100 )
                       bar     = zcerp_cl_ewm_whm_plan=>percent( ls_day-fill )
                       state   = COND #( WHEN ls_day-fill > 1      THEN `Error`
                                                                                      WHEN ls_day-fill > '0.9'  THEN `Warning`
                                                                                      ELSE `Success` ) ) ).

    outlook_text = COND #( WHEN advice->full_day IS INITIAL
                           THEN |With what is planned, the stock stays below the capacity in the next { zcerp_cl_ewm_whm_advice=>cs_limit-curve_days } days.|
                           ELSE |With what is planned, the warehouse is full on { zcerp_cl_ewm_whm_plan=>date( advice->full_day ) }.| ).

    t_space = VALUE #( FOR ls_space IN advice->t_space
                       ( key   = ls_space-material
                         c1    = ls_space-material_name
                         c2    = zcerp_cl_ewm_whm_plan=>volume( ls_space-quantity_in )
                         c3    = zcerp_cl_ewm_whm_plan=>volume( ls_space-free_own )
                         c4    = |{ ls_space-free_lanes }|
                         s     = SWITCH #( ls_space-status
                                                             WHEN zcerp_cl_ewm_whm_advice=>cs_space-own  THEN `fits into its lanes`
                                                             WHEN zcerp_cl_ewm_whm_advice=>cs_space-free THEN `needs an empty lane`
                                                             ELSE `no room` )
                         state = SWITCH #( ls_space-status
                                                             WHEN zcerp_cl_ewm_whm_advice=>cs_space-own  THEN `Success`
                                                             WHEN zcerp_cl_ewm_whm_advice=>cs_space-free THEN `Warning`
                                                             ELSE `Error` ) ) ).

    t_trend = VALUE #( FOR ls_trend IN advice->t_trend
                       ( key     = ls_trend-day
                         c1      = zcerp_cl_ewm_whm_plan=>date( ls_trend-day )
                         c2      = zcerp_cl_ewm_whm_plan=>volume( ls_trend-quantity )
                         c3      = zcerp_cl_ewm_whm_plan=>percent( ls_trend-old_share )
                         percent = nmin( val1 = ls_trend-fill * 100
                                                                    val2 = 100 )
                         bar     = zcerp_cl_ewm_whm_plan=>percent( ls_trend-fill )
                         state   = `None` ) ).

    t_slow = VALUE #( FOR ls_slow IN advice->t_slow
                      ( key = ls_slow-lane
                        c1  = ls_slow-lane
                        c2  = ls_slow-material_name
                        c3  = zcerp_cl_ewm_whm_plan=>date( ls_slow-last_move )
                        c4  = |{ ls_slow-days }|
                        c5  = zcerp_cl_ewm_whm_plan=>volume( ls_slow-quantity )
                        c6  = |{ zcerp_cl_ewm_whm_plan=>number( ls_slow-value ) } { currency }| ) ).

    t_capital = VALUE #( FOR ls_capital IN advice->t_capital
                         ( key = ls_capital-lane
                           c1  = ls_capital-lane
                           c2  = ls_capital-material_name
                           c3  = |{ ls_capital-oldest } days|
                           c4  = zcerp_cl_ewm_whm_plan=>volume( ls_capital-quantity )
                           c5  = |{ zcerp_cl_ewm_whm_plan=>number( ls_capital-value ) } { currency }| ) ).

    " the money, below the lanes by status
    INSERT VALUE #( label = `Unused capacity`
                    value = zcerp_cl_ewm_whm_plan=>volume( advice->air_quantity ) )
           INTO TABLE t_lanes.
    INSERT VALUE #( label = `Cost of the unused capacity`
                    value = |{ zcerp_cl_ewm_whm_plan=>number( advice->air_cost ) } { currency } per month| )
           INTO TABLE t_lanes.
    INSERT VALUE #( label = |Stock value older than { zcerp_cl_ewm_whm_advice=>cs_limit-capital_days } days|
                    value = |{ zcerp_cl_ewm_whm_plan=>number( advice->capital_value ) } { currency }| )
           INTO TABLE t_lanes.

  ENDMETHOD.

  METHOD tasks_fill.

    t_task = VALUE #( FOR ls_task IN tasks
                      ( key   = ls_task-task_id
                        c1    = ls_task-lane
                        c2    = ls_task-text
                        c3    = ls_task-owner
                        c4    = zcerp_cl_ewm_whm_plan=>date( ls_task-created )
                        s     = COND #( WHEN ls_task-done = abap_true THEN `done` ELSE `open` )
                        state = COND #( WHEN ls_task-done = abap_true THEN `Success` ELSE `Warning` ) ) ).

  ENDMETHOD.

  METHOD hu_note_of.

    DATA lt_note TYPE string_table.

    CASE hu-category.
      WHEN zcerp_if_ewm_whm_source=>cs_category-remnant.
        INSERT `Remnant` INTO TABLE lt_note.
      WHEN zcerp_if_ewm_whm_source=>cs_category-second.
        INSERT `B-stock` INTO TABLE lt_note.
      WHEN zcerp_if_ewm_whm_source=>cs_category-blocked.
        INSERT `Blocked stock` INTO TABLE lt_note.
    ENDCASE.
    IF hu-old = abap_true.
      INSERT `Old stock` INTO TABLE lt_note.
    ENDIF.

    result = concat_lines_of( table = lt_note
                              sep   = `, ` ).

  ENDMETHOD.

ENDCLASS.
