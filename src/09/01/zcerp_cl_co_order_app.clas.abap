"! <p class="shorttext synchronized" lang="en">Internal orders - the app</p>
"!
"! Start with: <em>?app_start=zcerp_cl_co_order_app</em>
"! (with <em>&source=demo</em> for the sample controlling area 1000, without
"! a system - it starts on the order 400102, the conversion of hall 2)
"!
"! The internal orders of a controlling area at one glance: budget, actual
"! and commitment of all of them on top, below their life as a project
"! plan (z2ui5_cl_cci_proj_gantt) - application, release, the work,
"! technical completion and close of every order, coloured by how much of
"! the budget is used. A click on an order - or its number entered - opens
"! it: its steps in the plan, how the budget burns down over the time of the
"! work (z2ui5_cl_cci_chartjs_cfg=>burn_down), budget, plan, committed and
"! actual as a funnel (=>funnel) and its postings. "New order" opens a
"! form on the page to create one as KO01 does: "Check" checks without
"! creating, "Create" creates. The screen and the code are English.
"!
"! The data come from a <em>zcerp_if_co_order_source</em>:
"! zcerp_cl_co_order_source_live, which reads and creates through
"! business-api. With <em>source=demo</em> business-api answers with its
"! mock - the sample controlling area 1000 (zcerp_cl_99_app, the common entry,
"!in every roundtrip).
CLASS zcerp_cl_co_order_app DEFINITION
  INHERITING FROM zcerp_cl_99_app
  PUBLIC
  FINAL
  CREATE PUBLIC.

  PUBLIC SECTION.

    "! Used from this share of the budget on, an order is shown as a warning
    CONSTANTS c_warning_percent TYPE i VALUE 90.

    TYPES ty_amount TYPE zcerp_if_co_order_source=>ty_amount.

    " ONLY bound data here - PUBLIC attributes are serialized every roundtrip
    TYPES:
      BEGIN OF ty_s_key_text,
        key  TYPE string,
        text TYPE string,
      END OF ty_s_key_text,
      BEGIN OF ty_s_cost_row,
        date    TYPE string,
        kind    TYPE string,
        element TYPE string,
        text    TYPE string,
        value   TYPE string,
      END OF ty_s_cost_row,
      BEGIN OF ty_s_figures,
        budget     TYPE ty_amount,
        actual     TYPE ty_amount,
        commitment TYPE ty_amount,
        available  TYPE ty_amount,
      END OF ty_s_figures.
    TYPES ty_t_key_text TYPE STANDARD TABLE OF ty_s_key_text WITH EMPTY KEY.
    TYPES ty_t_cost_row TYPE STANDARD TABLE OF ty_s_cost_row WITH EMPTY KEY.

    " the filter
    DATA area         TYPE string.
    DATA order_search TYPE string.

    " all orders: the figures and the plan
    DATA budget_text     TYPE string.
    DATA actual_text     TYPE string.
    DATA commitment_text TYPE string.
    DATA available_text  TYPE string.
    DATA available_state TYPE string.
    DATA t_task   TYPE z2ui5_cl_cci_proj_gantt=>ty_t_task.
    DATA t_link   TYPE z2ui5_cl_cci_proj_gantt=>ty_t_link.
    DATA t_column TYPE z2ui5_cl_cci_proj_gantt=>ty_t_column.
    DATA has_orders TYPE abap_bool.

    " the order opened
    DATA order_title  TYPE string.
    DATA order_number TYPE string.
    DATA order_status TYPE string.
    DATA order_state  TYPE string.
    DATA order_center TYPE string.
    DATA order_work   TYPE string.
    DATA order_used   TYPE string.
    DATA s_burn       TYPE z2ui5_cl_cci_chartjs=>ty_chart.
    DATA s_funnel     TYPE z2ui5_cl_cci_chartjs=>ty_chart.
    DATA t_cost       TYPE ty_t_cost_row.
    DATA cost_layout  TYPE REF TO z2ui5_cl_utk_layo_manager.
    DATA has_order    TYPE abap_bool.

    " a new order
    DATA has_create    TYPE abap_bool.
    DATA new_type      TYPE string.
    DATA new_text      TYPE string.
    DATA new_company   TYPE string.
    DATA new_center    TYPE string.
    DATA new_begin     TYPE string.
    DATA new_end       TYPE string.
    DATA new_estimated TYPE string.
    DATA t_order_type  TYPE ty_t_key_text.
    DATA t_cost_center TYPE ty_t_key_text.

    "! Budget, actual and commitment of all orders, and what is left of the
    "! budgets
    CLASS-METHODS figures_of
      IMPORTING
        orders        TYPE zcerp_if_co_order_source=>ty_t_order
      RETURNING
        VALUE(result) TYPE ty_s_figures.

    "! How an order stands: Error when actual and commitment are above the
    "! budget, Warning from c_warning_percent of it on, else Success
    CLASS-METHODS state_of
      IMPORTING
        order         TYPE zcerp_if_co_order_source=>ty_s_order
      RETURNING
        VALUE(result) TYPE string.

    "! The orders as a project plan: an order a summary with its steps -
    "! application, release, work, technical completion, close - each at the
    "! date reached, else at the date planned. Only the order opened is
    "! expanded.
    CLASS-METHODS tasks_of
      IMPORTING
        orders        TYPE zcerp_if_co_order_source=>ty_t_order
        opened        TYPE string OPTIONAL
      RETURNING
        VALUE(result) TYPE z2ui5_cl_cci_proj_gantt=>ty_t_task.

    "! The steps of every order, one after the other
    CLASS-METHODS links_of
      IMPORTING
        orders        TYPE zcerp_if_co_order_source=>ty_t_order
      RETURNING
        VALUE(result) TYPE z2ui5_cl_cci_proj_gantt=>ty_t_link.

    "! The order a task of the plan belongs to
    CLASS-METHODS order_of_task
      IMPORTING
        id            TYPE string
      RETURNING
        VALUE(result) TYPE string.

    "! How the budget of an order burns down over the time of the work: the
    "! budget less the actual costs, day by day
    CLASS-METHODS burn_chart
      IMPORTING
        order         TYPE zcerp_if_co_order_source=>ty_s_order
        costs         TYPE zcerp_if_co_order_source=>ty_t_cost
      RETURNING
        VALUE(result) TYPE z2ui5_cl_cci_chartjs=>ty_chart.

    "! Budget, plan, committed (actual and commitment) and actual of an order,
    "! in thousands
    CLASS-METHODS funnel_chart
      IMPORTING
        order         TYPE zcerp_if_co_order_source=>ty_s_order
      RETURNING
        VALUE(result) TYPE z2ui5_cl_cci_chartjs=>ty_chart.

    "! The postings as lines of the list, the newest first
    CLASS-METHODS cost_rows
      IMPORTING
        costs         TYPE zcerp_if_co_order_source=>ty_t_cost
      RETURNING
        VALUE(result) TYPE ty_t_cost_row.

  PROTECTED SECTION.
    METHODS app_main REDEFINITION.
    DATA client      TYPE REF TO z2ui5_if_client.
    " the source, kept over the roundtrips
    DATA source      TYPE REF TO zcerp_if_co_order_source.
    DATA mt_order    TYPE zcerp_if_co_order_source=>ty_t_order.
    " the order opened, without leading zeros
    DATA opened      TYPE string.

    METHODS view_display.
    METHODS on_event.
    METHODS layouts_init.
    METHODS orders_load.
    METHODS order_open
      IMPORTING
        order TYPE string.
    METHODS create_open.
    METHODS create_close.
    METHODS create
      IMPORTING
        testrun TYPE abap_bool.
    METHODS source_get
      RETURNING
        VALUE(result) TYPE REF TO zcerp_if_co_order_source.

  PRIVATE SECTION.
    CLASS-METHODS amount_text
      IMPORTING
        val           TYPE ty_amount
      RETURNING
        VALUE(result) TYPE string.
    CLASS-METHODS date_text
      IMPORTING
        val           TYPE d
      RETURNING
        VALUE(result) TYPE string.
ENDCLASS.


CLASS zcerp_cl_co_order_app IMPLEMENTATION.

  METHOD app_main.

    me->client = client.

    IF client->check_on_init( ).
      layouts_init( ).
      area = client->get_start_param( `area` ).
      order_search = client->get_start_param( `order` ).
      area = COND #( WHEN area IS INITIAL THEN user_default( `CAC` ) ELSE area ).
      order_search = COND #( WHEN order_search IS INITIAL THEN sample( `CO_ORDER` ) ELSE order_search ).
      t_order_type = VALUE #( ( key = `0100` text = `0100 Overhead order` )
                              ( key = `0600` text = `0600 Investment order` ) ).
      t_column = VALUE #( ( name = z2ui5_cl_cci_proj_gantt=>cs_column-text  title = `Order / step` width = 250 )
                          ( name = z2ui5_cl_cci_proj_gantt=>cs_column-start title = `Start` width = 90 )
                          ( name = z2ui5_cl_cci_proj_gantt=>cs_column-end   title = `End` width = 90 ) ).
      IF area IS INITIAL.
        strip->set( `Please enter a controlling area.` ).
      ELSE.
        orders_load( ).
        IF order_search IS NOT INITIAL.
          order_open( order_search ).
        ENDIF.
      ENDIF.
      view_display( ).
    ELSEIF client->check_on_event( z2ui5_cl_utk_pop_confirm=>cs_event-confirmed ).
      create_close( ).
      view_display( ).
    ELSEIF client->check_on_navigated( ).
      " back from a popup - the layout popup of the postings among them
      z2ui5_cl_utk_layo_pop=>take_over( client = client layout = cost_layout ).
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
            )->a( n = `class` v = `erpWork`
            )->a( n = `title`          v = `AI ERP Showcase`
            )->a( n = `showNavButton`  b = client->check_app_prev_stack( )
            )->a( n = `navButtonPress` v = client->_event_nav_app_leave( ) ).

    page->ele( `headerContent`
        )->tag( `Button`
            )->a( n = `text`  v = `New order`
            )->a( n = `icon`  v = `sap-icon://create`
            )->a( n = `press` v = client->_event( `CREATE_OPEN` ) ).

    DATA(box) = zcerp_cl_99_showcase=>workspace( page = page app = `ZCERP_CL_CO_ORDER_APP`
        title = `Internal orders` ).

    box->ele( `HBox`
        )->a( n = `alignItems` v = `End`
        )->a( n = `wrap`       v = `Wrap`

        )->ele( `VBox`
            )->a( n = `class` v = `sapUiSmallMarginEnd`
            )->tag( `Label`
                )->a( n = `text`     v = `Controlling area`
                )->a( n = `labelFor` v = `area`
            )->tag( `Input`
                )->a( n = `id`     v = `area`
                )->a( n = `value`  v = client->_bind( area )
                )->a( n = `width`  v = `7rem`
                )->a( n = `submit` v = client->_event( `AREA` )
        )->end(

        )->ele( `VBox`
            )->a( n = `class` v = `sapUiSmallMarginEnd`
            )->tag( `Label`
                )->a( n = `text`     v = `Order`
                )->a( n = `labelFor` v = `order_search`
            )->tag( `Input`
                )->a( n = `id`          v = `order_search`
                )->a( n = `value`       v = client->_bind( order_search )
                )->a( n = `placeholder` v = `Number`
                )->a( n = `width`       v = `9rem`
                )->a( n = `submit`      v = client->_event( `SEARCH` )
        )->end(

        )->tag( `Button`
            )->a( n = `text`  v = `Display`
            )->a( n = `icon`  v = `sap-icon://display`
            )->a( n = `type`  v = `Emphasized`
            )->a( n = `press` v = client->_event( `SEARCH` ) ).

    strip->set_output( client      = client
                       view        = box
                       style_class = `sapUiSmallMarginTop` ).

    box->ele( `Panel`
        )->a( n = `headerText` v = `New internal order`
        )->a( n = `visible`    v = client->_bind( has_create )
        )->a( n = `class`      v = `sapUiSmallMarginTop`
        )->ele( `HBox`
            )->a( n = `alignItems` v = `End`
            )->a( n = `wrap`       v = `Wrap`

            )->ele( `VBox`
                )->a( n = `class` v = `sapUiSmallMarginEnd`
                )->tag( `Label`
                    )->a( n = `text`     v = `Order type`
                    )->a( n = `labelFor` v = `new_type`
                    )->a( n = `required` v = `true`
                )->ele( `Select`
                    )->a( n = `id`          v = `new_type`
                    )->a( n = `selectedKey` v = client->_bind( new_type )
                    )->a( n = `items`       v = client->_bind( t_order_type )
                    )->a( n = `width`       v = `14rem`
                    )->tag( n = `Item` ns = `core`
                        )->a( n = `key`  v = `{KEY}`
                        )->a( n = `text` v = `{TEXT}`
                )->end(
            )->end(

            )->ele( `VBox`
                )->a( n = `class` v = `sapUiSmallMarginEnd`
                )->tag( `Label`
                    )->a( n = `text`     v = `Description`
                    )->a( n = `labelFor` v = `new_text`
                    )->a( n = `required` v = `true`
                )->tag( `Input`
                    )->a( n = `id`        v = `new_text`
                    )->a( n = `value`     v = client->_bind( new_text )
                    )->a( n = `maxLength` v = `40`
                    )->a( n = `width`     v = `20rem`
            )->end(

            )->ele( `VBox`
                )->a( n = `class` v = `sapUiSmallMarginEnd`
                )->tag( `Label`
                    )->a( n = `text`     v = `Company code`
                    )->a( n = `labelFor` v = `new_company`
                )->tag( `Input`
                    )->a( n = `id`    v = `new_company`
                    )->a( n = `value` v = client->_bind( new_company )
                    )->a( n = `width` v = `6rem`
            )->end(

            )->ele( `VBox`
                )->a( n = `class` v = `sapUiSmallMarginEnd`
                )->tag( `Label`
                    )->a( n = `text`     v = `Resp. cost center`
                    )->a( n = `labelFor` v = `new_center`
                )->ele( `Select`
                    )->a( n = `id`          v = `new_center`
                    )->a( n = `selectedKey` v = client->_bind( new_center )
                    )->a( n = `items`       v = client->_bind( t_cost_center )
                    )->a( n = `width`       v = `16rem`
                    )->tag( n = `Item` ns = `core`
                        )->a( n = `key`  v = `{KEY}`
                        )->a( n = `text` v = `{TEXT}`
                )->end(
            )->end(

            )->ele( `VBox`
                )->a( n = `class` v = `sapUiSmallMarginEnd`
                )->tag( `Label`
                    )->a( n = `text`     v = `Work start`
                    )->a( n = `labelFor` v = `new_begin`
                )->tag( `DatePicker`
                    )->a( n = `id`            v = `new_begin`
                    )->a( n = `value`         v = client->_bind( new_begin )
                    )->a( n = `valueFormat`   v = `yyyy-MM-dd`
                    )->a( n = `displayFormat` v = `dd.MM.yyyy`
                    )->a( n = `width`         v = `9rem`
            )->end(

            )->ele( `VBox`
                )->a( n = `class` v = `sapUiSmallMarginEnd`
                )->tag( `Label`
                    )->a( n = `text`     v = `Work end`
                    )->a( n = `labelFor` v = `new_end`
                )->tag( `DatePicker`
                    )->a( n = `id`            v = `new_end`
                    )->a( n = `value`         v = client->_bind( new_end )
                    )->a( n = `valueFormat`   v = `yyyy-MM-dd`
                    )->a( n = `displayFormat` v = `dd.MM.yyyy`
                    )->a( n = `width`         v = `9rem`
            )->end(

            )->ele( `VBox`
                )->a( n = `class` v = `sapUiSmallMarginEnd`
                )->tag( `Label`
                    )->a( n = `text`     v = `Estimated costs (EUR)`
                    )->a( n = `labelFor` v = `new_estimated`
                )->tag( `Input`
                    )->a( n = `id`    v = `new_estimated`
                    )->a( n = `value` v = client->_bind( new_estimated )
                    )->a( n = `type`  v = `Number`
                    )->a( n = `width` v = `9rem`
            )->end(

            )->tag( `Button`
                )->a( n = `text`  v = `Inspect`
                )->a( n = `icon`  v = `sap-icon://inspection`
                )->a( n = `press` v = client->_event( `CREATE_CHECK` )
                )->a( n = `class` v = `sapUiSmallMarginEnd`
            )->tag( `Button`
                )->a( n = `text`  v = `Create`
                )->a( n = `icon`  v = `sap-icon://accept`
                )->a( n = `type`  v = `Emphasized`
                )->a( n = `press` v = client->_event( `CREATE` )
                )->a( n = `class` v = `sapUiSmallMarginEnd`
            )->tag( `Button`
                )->a( n = `text`  v = `Cancel`
                )->a( n = `press` v = client->_event( `CREATE_CANCEL` ) ).

    DATA(tiles) = box->ele( `HBox`
        )->a( n = `wrap`    v = `Wrap`
        )->a( n = `visible` v = client->_bind( has_orders )
        )->a( n = `class`   v = `sapUiSmallMarginTop` ).

    tiles->ele( `VBox`
        )->a( n = `width` v = `14rem`
        )->a( n = `class` v = `sapUiSmallMarginEnd sapUiSmallMarginBottom`
        )->tag( `Label`
            )->a( n = `text` v = `Budget of all orders`
        )->tag( `ObjectNumber`
            )->a( n = `number` v = client->_bind( budget_text )
            )->a( n = `unit`   v = `EUR`
            )->a( n = `class`  v = `sapMObjectNumberLarge` ).

    tiles->ele( `VBox`
        )->a( n = `width` v = `14rem`
        )->a( n = `class` v = `sapUiSmallMarginEnd sapUiSmallMarginBottom`
        )->tag( `Label`
            )->a( n = `text` v = `Actual`
        )->tag( `ObjectNumber`
            )->a( n = `number` v = client->_bind( actual_text )
            )->a( n = `unit`   v = `EUR`
            )->a( n = `class`  v = `sapMObjectNumberLarge` ).

    tiles->ele( `VBox`
        )->a( n = `width` v = `14rem`
        )->a( n = `class` v = `sapUiSmallMarginEnd sapUiSmallMarginBottom`
        )->tag( `Label`
            )->a( n = `text` v = `Commitment (open purchase orders)`
        )->tag( `ObjectNumber`
            )->a( n = `number` v = client->_bind( commitment_text )
            )->a( n = `unit`   v = `EUR`
            )->a( n = `class`  v = `sapMObjectNumberLarge` ).

    tiles->ele( `VBox`
        )->a( n = `width` v = `14rem`
        )->a( n = `class` v = `sapUiSmallMarginEnd sapUiSmallMarginBottom`
        )->tag( `Label`
            )->a( n = `text` v = `Available`
        )->tag( `ObjectNumber`
            )->a( n = `number` v = client->_bind( available_text )
            )->a( n = `unit`   v = `EUR`
            )->a( n = `state`  v = client->_bind( available_state )
            )->a( n = `class`  v = `sapMObjectNumberLarge` ).

    DATA(plan) = box->ele( `Panel`
        )->a( n = `headerText` v = `Life cycle of the orders - colour by budget used, a click opens the order`
        )->a( n = `visible`    v = client->_bind( has_orders ) ).
    z2ui5_cl_cci_proj_gantt=>render(
        view        = plan
        tasks       = client->_bind( t_task )
        links       = client->_bind( t_link )
        columns     = client->_bind( t_column )
        scale       = z2ui5_cl_cci_proj_gantt=>cs_scale-quarter
        editable    = `false`
        todaymarker = `true`
        locale      = `en`
        height      = `470px`
        taskpress   = client->_event( val = `TASK`
                                      arg = `${$parameters>/id}` ) ).

    DATA(detail) = box->ele( `VBox`
        )->a( n = `visible` v = client->_bind( has_order )
        )->a( n = `class`   v = `sapUiSmallMarginTop` ).

    detail->ele( `ObjectHeader`
        )->a( n = `title`          v = client->_bind( order_title )
        )->a( n = `number`         v = client->_bind( order_number )
        )->a( n = `numberUnit`     v = `EUR Budget`
        )->a( n = `backgroundDesign` v = `Solid`
        )->ele( `statuses`
            )->tag( `ObjectStatus`
                )->a( n = `text`  v = client->_bind( order_status )
                )->a( n = `state` v = client->_bind( order_state )
            )->tag( `ObjectStatus`
                )->a( n = `title` v = `Used`
                )->a( n = `text`  v = client->_bind( order_used )
                )->a( n = `state` v = client->_bind( order_state )
        )->end(
        )->ele( `attributes`
            )->tag( `ObjectAttribute`
                )->a( n = `title` v = `Responsible`
                )->a( n = `text`  v = client->_bind( order_center )
            )->tag( `ObjectAttribute`
                )->a( n = `title` v = `Work`
                )->a( n = `text`  v = client->_bind( order_work ) ).

    DATA(charts) = detail->ele( `HBox`
        )->a( n = `wrap` v = `Wrap`
        )->a( n = `class` v = `erpCharts` ).

    DATA(panel) = charts->ele( `Panel`
        )->a( n = `headerText` v = `Budget burn-down: remaining budget after actual costs (EUR)`
        )->a( n = `width`      v = `44rem`
        )->a( n = `class`      v = `sapUiSmallMarginEnd` ).
    z2ui5_cl_cci_chartjs=>render(
        view   = panel
        config = client->_bind( val          = s_burn
                                omit_initial = abap_true )
        height = `280px` ).

    panel = charts->ele( `Panel`
        )->a( n = `headerText` v = `Budget, plan, committed (actual + commitment), actual (thousand EUR)`
        )->a( n = `width`      v = `30rem` ).
    z2ui5_cl_cci_chartjs=>render(
        view    = panel
        config  = client->_bind( val          = s_funnel
                                 omit_initial = abap_true )
        height  = `280px`
        plugins = |{ z2ui5_cl_cci_chartjs=>cs_plugin-funnel },{ z2ui5_cl_cci_chartjs=>cs_plugin-datalabels }| ).

    z2ui5_cl_utk_layo_builder=>xml_build_table(
        i_data             = REF #( t_cost )
        i_xml              = detail->ele( `VBox`
                                 )->a( n = `class` v = `sapUiSmallMarginTop` )
        i_client           = client
        i_layout           = cost_layout
        i_headertext       = `Postings on the order`
        i_growingthreshold = `20`
        i_col_sort         = abap_true ).

    client->view_display( view->stringify( ) ).

  ENDMETHOD.

  METHOD on_event.

    CASE client->get_event( ).
      WHEN `AREA`.
        CLEAR: opened, has_order.
        orders_load( ).
      WHEN `SEARCH`.
        order_open( order_search ).
      WHEN `TASK`.
        order_open( order_of_task( client->get_event_arg( ) ) ).
      WHEN `CREATE_OPEN`.
        create_open( ).
      WHEN `CREATE_CHECK`.
        create( abap_true ).
      WHEN `CREATE`.
        create( abap_false ).
      WHEN `CREATE_CANCEL`.
        IF new_text IS INITIAL AND new_estimated IS INITIAL.
          create_close( ).
        ELSE.
          client->nav_app_call( z2ui5_cl_utk_pop_confirm=>factory( i_question_text       = `Discard the entries for the new order?`
                                                                   i_title               = `Confirmation`
                                                                   i_button_text_confirm = `Discard`
                                                                   i_button_text_cancel  = `Continue entering` ) ).
        ENDIF.
      WHEN OTHERS.
        " the settings and the column sort of the postings
        z2ui5_cl_utk_layo_pop=>on_event_layout( client = client
                                                layout = cost_layout
                                                data   = REF #( t_cost ) ).
    ENDCASE.

  ENDMETHOD.

  METHOD source_get.

    " one source: what it reads - a system or the sample data - is said by
    " zcerp_cl_99_app at the start of the roundtrip
    IF source IS NOT BOUND.
      source = NEW zcerp_cl_co_order_source_live( ).
    ENDIF.
    result = source.

  ENDMETHOD.

  METHOD layouts_init.

    cost_layout = z2ui5_cl_utk_layo_manager=>factory(
        data     = REF #( t_cost )
        control  = z2ui5_cl_utk_layo_manager=>m_table
        handle01 = zabaputil_cl_util_util_context=>rtti_get_classname_by_ref( me )
        handle02 = `POSTINGS`
        t_column = VALUE #( ( fname = `DATE`    text = `Date` )
                            ( fname = `KIND`    text = `Kind` )
                            ( fname = `ELEMENT` text = `Cost element` )
                            ( fname = `TEXT`    text = `Text` )
                            ( fname = `VALUE`   text = `Amount EUR` halign = `End` ) ) ).

  ENDMETHOD.

  METHOD orders_load.

    CLEAR: mt_order, t_task, t_link.
    area = to_upper( condense( area ) ).
    strip->clear( ).
    TRY.
        source_get( )->orders_read( EXPORTING area     = area
                                    IMPORTING orders   = mt_order
                                              messages = DATA(lt_message) ).
      CATCH cx_root INTO DATA(lx_error).
        lt_message = VALUE #( ( lx_error->get_text( ) ) ).
    ENDTRY.
    IF lt_message IS NOT INITIAL.
      strip->set_texts( val  = lt_message
                        type = `Error` ).
    ELSEIF mt_order IS INITIAL.
      strip->set( |Controlling area { area } has no internal orders.| ).
    ENDIF.
    has_orders = xsdbool( mt_order IS NOT INITIAL ).

    DATA(ls_figures) = figures_of( mt_order ).
    budget_text     = amount_text( ls_figures-budget ).
    actual_text     = amount_text( ls_figures-actual ).
    commitment_text = amount_text( ls_figures-commitment ).
    available_text  = amount_text( ls_figures-available ).
    available_state = COND #( WHEN ls_figures-available < 0 THEN `Error` ELSE `Success` ).
    t_task = tasks_of( orders = mt_order
                       opened = opened ).
    t_link = links_of( mt_order ).

  ENDMETHOD.

  METHOD order_open.

    DATA(lv_order) = zabaputil_cl_util_util_context=>conv_alpha_out( to_upper( condense( order ) ) ).
    IF lv_order IS INITIAL.
      RETURN.
    ENDIF.
    DATA(ls_order) = VALUE #( mt_order[ order = lv_order ] OPTIONAL ).
    IF ls_order IS INITIAL.
      strip->set( val  = |Order { lv_order } does not exist in controlling area { area }.|
                  type = `Warning` ).
      RETURN.
    ENDIF.
    strip->clear( ).
    opened = lv_order.
    order_search = lv_order.

    TRY.
        source_get( )->costs_read( EXPORTING area     = area
                                             order    = lv_order
                                   IMPORTING costs    = DATA(lt_cost)
                                             messages = DATA(lt_message) ).
      CATCH cx_root INTO DATA(lx_error).
        lt_message = VALUE #( ( lx_error->get_text( ) ) ).
    ENDTRY.
    IF lt_message IS NOT INITIAL.
      strip->set_texts( val  = lt_message
                        type = `Error` ).
    ENDIF.

    order_title  = |{ ls_order-order } { ls_order-text }|.
    order_number = amount_text( ls_order-budget ).
    order_status = |{ ls_order-status_text } ({ ls_order-status }) - order type { ls_order-order_type }|.
    " the plan knows no state as well, a value state of UI5 says None
    order_state  = state_of( ls_order ).
    order_state  = COND #( WHEN order_state IS INITIAL THEN `None` ELSE order_state ).
    order_center = ls_order-cost_center.
    order_work   = |{ date_text( ls_order-work_begin ) } to { date_text( ls_order-work_end ) }|.
    order_used   = COND #( WHEN ls_order-budget > 0
                           THEN |{ round( val = ( ls_order-actual + ls_order-commitment ) * 100 / ls_order-budget
                                          dec = 0 ) DECIMALS = 0 } % of the budget (actual and commitment)|
                           ELSE `no budget` ).
    s_burn   = burn_chart( order = ls_order
                           costs = lt_cost ).
    s_funnel = funnel_chart( ls_order ).
    t_cost   = cost_rows( lt_cost ).
    has_order = abap_true.
    t_task = tasks_of( orders = mt_order
                       opened = lv_order ).

  ENDMETHOD.

  METHOD create_open.

    DATA lt_message TYPE string_table.

    IF t_cost_center IS INITIAL AND area IS NOT INITIAL.
      TRY.
          source_get( )->cost_centers_read( EXPORTING area         = area
                                            IMPORTING cost_centers = DATA(lt_center)
                                                      messages     = lt_message ).
        CATCH cx_root INTO DATA(lx_error).
          lt_message = VALUE #( ( lx_error->get_text( ) ) ).
      ENDTRY.
      " the first line empty: no responsible cost center
      t_cost_center = VALUE #( ( key = `` text = `` ) ).
      LOOP AT lt_center INTO DATA(ls_center).
        INSERT VALUE #( key  = ls_center-cost_center
                        text = |{ ls_center-cost_center } { ls_center-text }| ) INTO TABLE t_cost_center.
      ENDLOOP.
    ENDIF.
    IF lt_message IS NOT INITIAL.
      strip->set_texts( val  = lt_message
                        type = `Error` ).
    ELSE.
      strip->clear( ).
    ENDIF.
    new_type = COND #( WHEN new_type IS INITIAL THEN `0100` ELSE new_type ).
    new_company = COND #( WHEN new_company IS INITIAL THEN user_default( `BUK` ) ELSE new_company ).
    has_create = abap_true.

  ENDMETHOD.

  METHOD create_close.

    CLEAR: new_text, new_center, new_begin, new_end, new_estimated, has_create.

  ENDMETHOD.

  METHOD create.

    DATA ls_new     TYPE zcerp_if_co_order_source=>ty_s_new.
    DATA lt_message TYPE zabaputil_cl_util_util_context=>ty_t_msg.
    DATA lv_error   TYPE abap_bool.
    DATA lv_order   TYPE string.

    TRY.
        ls_new = VALUE #( order_type   = new_type
                          text         = new_text
                          company_code = new_company
                          cost_center  = new_center
                          work_begin   = COND #( WHEN new_begin IS NOT INITIAL
                                                 THEN zabaputil_cl_util_util_context=>conv_string_to_date( new_begin ) )
                          work_end     = COND #( WHEN new_end IS NOT INITIAL
                                                 THEN zabaputil_cl_util_util_context=>conv_string_to_date( new_end ) )
                          estimated    = COND #( WHEN new_estimated IS NOT INITIAL
                                                 THEN CONV ty_amount( replace( val  = condense( new_estimated )
                                                                               sub  = `,`
                                                                               with = `.` ) ) ) ).
        source_get( )->create( EXPORTING area     = area
                                         new      = ls_new
                                         testrun  = testrun
                               IMPORTING order    = lv_order
                                         messages = lt_message
                                         is_error = lv_error ).
      CATCH cx_root INTO DATA(lx_error).
        lt_message = VALUE #( ( text = lx_error->get_text( ) type = `E` ) ).
        lv_error = abap_true.
    ENDTRY.

    DATA(lv_text) = concat_lines_of( table = VALUE string_table( FOR ls_message IN lt_message ( ls_message-text ) )
                                     sep   = ` ` ).
    IF lv_error = abap_true.
      strip->set( val  = lv_text
                  type = `Error` ).
      RETURN.
    ENDIF.
    IF testrun = abap_true.
      strip->set( val  = |Check without errors: { lv_text }|
                  type = `Success` ).
      RETURN.
    ENDIF.

    create_close( ).
    orders_load( ).
    order_open( lv_order ).
    strip->set( val  = |Order { lv_order } created.|
                type = `Success` ).
    client->message_toast_display( |Order { lv_order } created| ).

  ENDMETHOD.

  METHOD figures_of.

    LOOP AT orders INTO DATA(ls_order).
      result-budget     = result-budget + ls_order-budget.
      result-actual     = result-actual + ls_order-actual.
      result-commitment = result-commitment + ls_order-commitment.
    ENDLOOP.
    result-available = result-budget - result-actual - result-commitment.

  ENDMETHOD.

  METHOD state_of.

    DATA(lv_used) = order-actual + order-commitment.
    IF order-budget <= 0.
      result = COND #( WHEN lv_used > 0 THEN z2ui5_cl_cci_proj_gantt=>cs_state-error
                       ELSE z2ui5_cl_cci_proj_gantt=>cs_state-none ).
    ELSEIF lv_used > order-budget.
      result = z2ui5_cl_cci_proj_gantt=>cs_state-error.
    ELSEIF lv_used * 100 >= order-budget * c_warning_percent.
      result = z2ui5_cl_cci_proj_gantt=>cs_state-warning.
    ELSE.
      result = z2ui5_cl_cci_proj_gantt=>cs_state-success.
    ENDIF.

  ENDMETHOD.

  METHOD tasks_of.

    LOOP AT orders INTO DATA(ls_order).
      DATA(lv_state) = state_of( ls_order ).
      DATA(lv_release) = COND d( WHEN ls_order-release IS NOT INITIAL THEN ls_order-release ELSE ls_order-release_plan ).
      DATA(lv_completion) = COND d( WHEN ls_order-completion IS NOT INITIAL THEN ls_order-completion
                                    ELSE ls_order-completion_plan ).
      DATA(lv_close) = COND d( WHEN ls_order-close IS NOT INITIAL THEN ls_order-close ELSE ls_order-close_plan ).
      DATA(lv_begin) = COND d( WHEN ls_order-work_begin IS NOT INITIAL THEN ls_order-work_begin ELSE lv_release ).
      DATA(lv_end) = COND d( WHEN ls_order-work_end IS NOT INITIAL THEN ls_order-work_end ELSE lv_completion ).
      DATA(lv_entered) = COND d( WHEN ls_order-entered IS NOT INITIAL THEN ls_order-entered ELSE lv_begin ).
      IF lv_entered IS INITIAL.
        " nothing to place the order at
        CONTINUE.
      ENDIF.
      lv_release = COND #( WHEN lv_release IS INITIAL THEN lv_entered ELSE lv_release ).
      lv_begin = COND #( WHEN lv_begin IS INITIAL THEN lv_release ELSE lv_begin ).
      lv_end = COND #( WHEN lv_end < lv_begin THEN lv_begin ELSE lv_end ).
      lv_completion = COND #( WHEN lv_completion IS INITIAL THEN lv_end ELSE lv_completion ).
      lv_close = COND #( WHEN lv_close < lv_completion THEN lv_completion ELSE lv_close ).

      DATA(lv_percent) = COND i( WHEN ls_order-budget > 0
                                 THEN nmin( val1 = 100
                                            val2 = round( val = ls_order-actual * 100 / ls_order-budget
                                                          dec = 0 ) ) ).
      DATA(lv_id) = ls_order-order.
      INSERT VALUE #( id       = lv_id
                      text     = |{ ls_order-order } { ls_order-text }|
                      type     = z2ui5_cl_cci_proj_gantt=>cs_type-project
                      progress = lv_percent
                      state    = lv_state
                      closed   = xsdbool( lv_id <> opened )
                      readonly = abap_true ) INTO TABLE result.
      INSERT VALUE #( id       = |{ lv_id }-1|
                      parent   = lv_id
                      text     = `Application`
                      start    = z2ui5_cl_cci_gantt=>date( lv_entered )
                      end      = z2ui5_cl_cci_gantt=>date( COND d( WHEN lv_release > lv_entered THEN lv_release
                                                                   ELSE lv_entered + 1 ) )
                      progress = COND #( WHEN ls_order-release IS NOT INITIAL THEN 100 )
                      readonly = abap_true ) INTO TABLE result.
      INSERT VALUE #( id       = |{ lv_id }-2|
                      parent   = lv_id
                      text     = COND #( WHEN ls_order-release IS NOT INITIAL THEN `Release` ELSE `Release (planned)` )
                      type     = z2ui5_cl_cci_proj_gantt=>cs_type-milestone
                      start    = z2ui5_cl_cci_gantt=>date( lv_release )
                      readonly = abap_true ) INTO TABLE result.
      INSERT VALUE #( id       = |{ lv_id }-3|
                      parent   = lv_id
                      text     = |Execution - { lv_percent } % of the budget actual|
                      start    = z2ui5_cl_cci_gantt=>date( lv_begin )
                      end      = z2ui5_cl_cci_gantt=>date( COND d( WHEN lv_end > lv_begin THEN lv_end ELSE lv_begin + 1 ) )
                      progress = lv_percent
                      state    = lv_state
                      readonly = abap_true ) INTO TABLE result.
      INSERT VALUE #( id       = |{ lv_id }-4|
                      parent   = lv_id
                      text     = COND #( WHEN ls_order-completion IS NOT INITIAL THEN `Technical completion`
                                         ELSE `Technical completion (planned)` )
                      type     = z2ui5_cl_cci_proj_gantt=>cs_type-milestone
                      start    = z2ui5_cl_cci_gantt=>date( lv_completion )
                      readonly = abap_true ) INTO TABLE result.
      INSERT VALUE #( id       = |{ lv_id }-5|
                      parent   = lv_id
                      text     = `Settlement and close`
                      start    = z2ui5_cl_cci_gantt=>date( lv_completion )
                      end      = z2ui5_cl_cci_gantt=>date( COND d( WHEN lv_close > lv_completion THEN lv_close
                                                                   ELSE lv_completion + 1 ) )
                      progress = COND #( WHEN ls_order-close IS NOT INITIAL THEN 100 )
                      readonly = abap_true ) INTO TABLE result.
    ENDLOOP.

  ENDMETHOD.

  METHOD links_of.

    LOOP AT orders INTO DATA(ls_order).
      DO 4 TIMES.
        DATA(lv_step) = sy-index.
        INSERT VALUE #( id     = |{ ls_order-order }-L{ lv_step }|
                        source = |{ ls_order-order }-{ lv_step }|
                        target = |{ ls_order-order }-{ lv_step + 1 }|
                        type   = z2ui5_cl_cci_proj_gantt=>cs_link-finish_to_start ) INTO TABLE result.
      ENDDO.
    ENDLOOP.

  ENDMETHOD.

  METHOD order_of_task.

    SPLIT id AT `-` INTO result DATA(lv_rest) ##NEEDED.

  ENDMETHOD.

  METHOD burn_chart.

    DATA lt_day TYPE z2ui5_cl_cci_chartjs_cfg=>ty_t_day.

    DATA(lv_total) = COND ty_amount( WHEN order-budget > 0 THEN order-budget ELSE order-plan ).
    DATA(lv_start) = COND d( WHEN order-work_begin IS NOT INITIAL THEN order-work_begin
                             WHEN order-release IS NOT INITIAL THEN order-release
                             ELSE order-entered ).
    DATA(lv_finish) = COND d( WHEN order-work_end IS NOT INITIAL THEN order-work_end
                              ELSE order-completion_plan ).
    IF lv_start IS INITIAL.
      RETURN.
    ENDIF.

    " what remains after each day with actual costs - a cost before the work
    " began moves the start
    DATA(lv_rest) = lv_total.
    LOOP AT costs INTO DATA(ls_cost) WHERE commitment = abap_false.
      lv_rest = lv_rest - ls_cost-value.
      IF ls_cost-date < lv_start.
        lv_start = ls_cost-date.
      ENDIF.
      READ TABLE lt_day ASSIGNING FIELD-SYMBOL(<ls_day>) WITH KEY date = ls_cost-date.
      IF sy-subrc = 0.
        <ls_day>-value = lv_rest.
      ELSE.
        INSERT VALUE #( date  = ls_cost-date
                        value = lv_rest ) INTO TABLE lt_day.
      ENDIF.
    ENDLOOP.
    SORT lt_day BY date.
    IF lv_finish < lv_start.
      lv_finish = lv_start.
    ENDIF.

    result = z2ui5_cl_cci_chartjs_cfg=>burn_down( start  = lv_start
                                                  finish = lv_finish
                                                  total  = CONV #( lv_total )
                                                  actual = lt_day ).
    LOOP AT result-data-datasets ASSIGNING FIELD-SYMBOL(<ls_dataset>).
      <ls_dataset>-label = SWITCH #( sy-tabix WHEN 1 THEN `Even consumption` ELSE `Remaining budget` ).
    ENDLOOP.

  ENDMETHOD.

  METHOD funnel_chart.

    result = z2ui5_cl_cci_chartjs_cfg=>funnel( VALUE #(
        ( label = `Budget`             value = round( val = order-budget / 1000 dec = 1 )     color = `#5899da` )
        ( label = `Plan`               value = round( val = order-plan / 1000 dec = 1 )       color = `#6c8893` )
        ( label = `Committed`
          value = round( val = ( order-actual + order-commitment ) / 1000 dec = 1 )           color = `#e8743b` )
        ( label = `Actual`             value = round( val = order-actual / 1000 dec = 1 )     color = `#19a979` ) ) ).

  ENDMETHOD.

  METHOD cost_rows.

    LOOP AT costs INTO DATA(ls_cost).
      INSERT VALUE #( date    = date_text( ls_cost-date )
                      kind    = COND #( WHEN ls_cost-commitment = abap_true THEN `Commitment` ELSE `Actual` )
                      element = condense( |{ ls_cost-cost_element } { ls_cost-element_text }| )
                      text    = ls_cost-text
                      value   = amount_text( ls_cost-value ) ) INTO result INDEX 1.
    ENDLOOP.

  ENDMETHOD.

  METHOD amount_text.

    result = zabaputil_cl_util_util_context=>conv_number_to_string( val           = val
                                                                    decimals      = 2
                                                                    sep_thousands = '.'
                                                                    sep_decimal   = ',' ).

  ENDMETHOD.

  METHOD date_text.

    IF val IS INITIAL.
      result = `-`.
    ELSE.
      result = |{ val+6(2) }.{ val+4(2) }.{ val(4) }|.
    ENDIF.

  ENDMETHOD.

ENDCLASS.
