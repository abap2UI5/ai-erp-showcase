"! <p class="shorttext synchronized" lang="en">Cost center plan and actual - the app</p>
"!
"! Start with: <em>?app_start=zcerp_cl_co_cc_app</em>
"! (with <em>&source=demo</em> for the sample controlling area 1000, without
"! a system, and <em>&cost_center=...</em> to read a cost center at once)
"!
"! The plan and actual of a cost center in a fiscal year: three figures on
"! top (plan and actual up to the last period with actual, the variance),
"! the bridge from the plan to the actual by cost element as a waterfall
"! (z2ui5_cl_cci_chartjs_cfg=>waterfall) and plan against actual per month
"! (bar_line). Below them the plan of the primary cost elements as a grid
"! (z2ui5_cl_cci_data_grid): a value per month to type or to paste from
"! spreadsheet, the total per row and per month added up while typing; "Save
"! plan" posts it, "Discard" reads it again after a question. The screen
"! and the code are English.
"!
"! The data come from a <em>zcerp_if_co_cc_source</em>:
"! zcerp_cl_co_cc_source_live, which reads and posts through business-api.
"! With <em>source=demo</em> business-api answers with its mock - the
"! sample controlling area 1000 (zcerp_cl_99_app, the common entry, in
"! every roundtrip).
CLASS zcerp_cl_co_cc_app DEFINITION
  INHERITING FROM zcerp_cl_99_app
  PUBLIC
  FINAL
  CREATE PUBLIC.

  PUBLIC SECTION.

    "! Variance in percent of the plan from which it is a warning, an error
    CONSTANTS c_dev_warning TYPE i VALUE 2.
    CONSTANTS c_dev_error TYPE i VALUE 5.
    "! Cost elements the bridge shows on their own - the others together
    CONSTANTS c_bridge_steps TYPE i VALUE 6.

    TYPES ty_amount TYPE zcerp_if_co_cc_source=>ty_amount.

    " ONLY bound data here - PUBLIC attributes are serialized every roundtrip
    TYPES:
      BEGIN OF ty_s_row,
        cost_element TYPE string,
        text         TYPE string,
        m01          TYPE ty_amount,
        m02          TYPE ty_amount,
        m03          TYPE ty_amount,
        m04          TYPE ty_amount,
        m05          TYPE ty_amount,
        m06          TYPE ty_amount,
        m07          TYPE ty_amount,
        m08          TYPE ty_amount,
        m09          TYPE ty_amount,
        m10          TYPE ty_amount,
        m11          TYPE ty_amount,
        m12          TYPE ty_amount,
        total        TYPE ty_amount,
      END OF ty_s_row,
      BEGIN OF ty_s_key,
        key  TYPE string,
        text TYPE string,
      END OF ty_s_key,
      BEGIN OF ty_s_figures,
        " the last period with actual - 0: none yet
        upto   TYPE i,
        plan   TYPE ty_amount,
        actual TYPE ty_amount,
        " actual minus plan, and in percent of the plan
        dev    TYPE ty_amount,
        dev_pc TYPE p LENGTH 7 DECIMALS 1,
        " the plan of the whole year
        year   TYPE ty_amount,
      END OF ty_s_figures.
    TYPES ty_t_row TYPE STANDARD TABLE OF ty_s_row WITH EMPTY KEY.
    TYPES ty_t_key TYPE STANDARD TABLE OF ty_s_key WITH EMPTY KEY.

    " the filter
    DATA area          TYPE string.
    DATA year          TYPE string.
    DATA cost_center   TYPE string.
    DATA t_cost_center TYPE ty_t_key.

    " the figures
    DATA period_text TYPE string.
    DATA plan_text   TYPE string.
    DATA actual_text TYPE string.
    DATA dev_text    TYPE string.
    DATA dev_state   TYPE string VALUE `None`.
    DATA year_text   TYPE string.

    " the charts
    DATA s_bridge TYPE z2ui5_cl_cci_chartjs=>ty_chart.
    DATA s_months TYPE z2ui5_cl_cci_chartjs=>ty_chart.

    " the plan grid
    DATA t_column    TYPE z2ui5_cl_cci_data_grid=>ty_t_column.
    DATA t_row       TYPE ty_t_row.
    DATA t_change    TYPE z2ui5_cl_cci_data_grid=>ty_t_change.
    DATA has_changes TYPE abap_bool.
    DATA has_lines   TYPE abap_bool.

    "! The last period with an actual value - 0: none
    CLASS-METHODS last_period
      IMPORTING
        lines         TYPE zcerp_if_co_cc_source=>ty_t_line
      RETURNING
        VALUE(result) TYPE i.

    "! Plan and actual up to the last period with actual, the variance and
    "! the plan of the year
    CLASS-METHODS figures_of
      IMPORTING
        lines         TYPE zcerp_if_co_cc_source=>ty_t_line
      RETURNING
        VALUE(result) TYPE ty_s_figures.

    "! The bridge from the plan to the actual up to a period: the variance of
    "! every cost element, the largest first, the smallest together - in
    "! thousand euros
    CLASS-METHODS bridge_chart
      IMPORTING
        lines         TYPE zcerp_if_co_cc_source=>ty_t_line
        upto          TYPE i
      RETURNING
        VALUE(result) TYPE z2ui5_cl_cci_chartjs=>ty_chart.

    "! Plan and actual per month, in thousand euros
    CLASS-METHODS months_chart
      IMPORTING
        lines         TYPE zcerp_if_co_cc_source=>ty_t_line
      RETURNING
        VALUE(result) TYPE z2ui5_cl_cci_chartjs=>ty_chart.

    "! The rows of the plan grid: the primary cost elements with their plan
    CLASS-METHODS rows_of
      IMPORTING
        lines         TYPE zcerp_if_co_cc_source=>ty_t_line
      RETURNING
        VALUE(result) TYPE ty_t_row.

    "! The lines with the plan of the grid in their primary cost elements
    CLASS-METHODS lines_with_rows
      IMPORTING
        lines         TYPE zcerp_if_co_cc_source=>ty_t_line
        rows          TYPE ty_t_row
      RETURNING
        VALUE(result) TYPE zcerp_if_co_cc_source=>ty_t_line.

    "! The columns of the plan grid: cost element, text, the twelve months
    "! and the year
    CLASS-METHODS columns
      RETURNING
        VALUE(result) TYPE z2ui5_cl_cci_data_grid=>ty_t_column.

    "! The short name of a month, January is 1
    CLASS-METHODS month_name
      IMPORTING
        month         TYPE i
      RETURNING
        VALUE(result) TYPE string.

  PROTECTED SECTION.
    METHODS app_main REDEFINITION.
    DATA client      TYPE REF TO z2ui5_if_client.
    " the source, kept over the roundtrips
    DATA source      TYPE REF TO zcerp_if_co_cc_source.
    " the lines read
    DATA mt_line     TYPE zcerp_if_co_cc_source=>ty_t_line.

    METHODS view_display.
    METHODS on_event.
    METHODS cost_centers_load.
    METHODS lines_load.
    METHODS figures_show.
    METHODS plan_save.
    METHODS source_get
      RETURNING
        VALUE(result) TYPE REF TO zcerp_if_co_cc_source.
    "! An amount as German text, without decimals
    METHODS amount_text
      IMPORTING
        val           TYPE ty_amount
      RETURNING
        VALUE(result) TYPE string.

  PRIVATE SECTION.
    "! The sum of the first periods of twelve amounts
    CLASS-METHODS sum_upto
      IMPORTING
        amounts       TYPE zcerp_if_co_cc_source=>ty_t_amount
        upto          TYPE i
      RETURNING
        VALUE(result) TYPE ty_amount.
    "! An amount in thousand euros, one decimal
    CLASS-METHODS thousands
      IMPORTING
        val           TYPE ty_amount
      RETURNING
        VALUE(result) TYPE z2ui5_cl_cci_chartjs_cfg=>ty_value.
ENDCLASS.


CLASS zcerp_cl_co_cc_app IMPLEMENTATION.

  METHOD app_main.

    me->client = client.

    IF client->check_on_init( ).
      area        = client->get_start_param( `area` ).
      year        = client->get_start_param( `year` ).
      cost_center = to_upper( client->get_start_param( `cost_center` ) ).
      area = COND #( WHEN area IS INITIAL THEN user_default( `CAC` ) ELSE area ).
      year = COND #( WHEN year IS INITIAL THEN sample( `CO_YEAR` ) ELSE year ).
      IF year IS INITIAL.
        DATA(lv_today) = zabaputil_cl_util_util_context=>time_get_utc_now( )-date.
        year = lv_today(4).
      ENDIF.
      t_column = columns( ).
      IF area IS NOT INITIAL.
        cost_centers_load( ).
      ENDIF.
      IF cost_center IS NOT INITIAL.
        lines_load( ).
      ELSE.
        strip->set( `Please select a controlling area, a fiscal year and a cost center.` ).
      ENDIF.
      view_display( ).
    ELSEIF client->check_on_event( z2ui5_cl_utk_pop_confirm=>cs_event-confirmed ).
      " yes to discarding the changes of the plan
      lines_load( ).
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

    DATA(box) = zcerp_cl_99_showcase=>workspace( page = page app = `ZCERP_CL_CO_CC_APP`
        title = `Cost center plan/actual` ).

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
                )->a( n = `text`     v = `Fiscal year`
                )->a( n = `labelFor` v = `year`
            )->tag( `Input`
                )->a( n = `id`    v = `year`
                )->a( n = `value` v = client->_bind( year )
                )->a( n = `width` v = `6rem`
        )->end(

        )->ele( `VBox`
            )->a( n = `class` v = `sapUiSmallMarginEnd`
            )->tag( `Label`
                )->a( n = `text`     v = `Cost center`
                )->a( n = `labelFor` v = `cost_center`
            )->ele( `Select`
                )->a( n = `id`          v = `cost_center`
                )->a( n = `selectedKey` v = client->_bind( cost_center )
                )->a( n = `items`       v = client->_bind( t_cost_center )
                )->a( n = `width`       v = `20rem`
                )->a( n = `change`      v = client->_event( `SEARCH` )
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
        )->a( n = `wrap`    v = `Wrap`
        )->a( n = `visible` v = client->_bind( has_lines )
        )->a( n = `class`   v = `sapUiSmallMarginTop` ).

    tiles->ele( `VBox`
        )->a( n = `width` v = `14rem`
        )->a( n = `class` v = `sapUiSmallMarginEnd sapUiSmallMarginBottom`
        )->tag( `Label`
            )->a( n = `text` v = client->_bind( period_text )
        )->tag( `ObjectNumber`
            )->a( n = `number` v = client->_bind( plan_text )
            )->a( n = `unit`   v = `EUR Plan`
            )->a( n = `class`  v = `sapMObjectNumberLarge` ).

    tiles->ele( `VBox`
        )->a( n = `width` v = `14rem`
        )->a( n = `class` v = `sapUiSmallMarginEnd sapUiSmallMarginBottom`
        )->tag( `Label`
            )->a( n = `text` v = client->_bind( period_text )
        )->tag( `ObjectNumber`
            )->a( n = `number` v = client->_bind( actual_text )
            )->a( n = `unit`   v = `EUR actual`
            )->a( n = `class`  v = `sapMObjectNumberLarge` ).

    tiles->ele( `VBox`
        )->a( n = `width` v = `14rem`
        )->a( n = `class` v = `sapUiSmallMarginEnd sapUiSmallMarginBottom`
        )->tag( `Label`
            )->a( n = `text` v = `Variance actual to plan`
        )->tag( `ObjectNumber`
            )->a( n = `number` v = client->_bind( dev_text )
            )->a( n = `unit`   v = `EUR`
            )->a( n = `state`  v = client->_bind( dev_state )
            )->a( n = `class`  v = `sapMObjectNumberLarge` ).

    tiles->ele( `VBox`
        )->a( n = `width` v = `14rem`
        )->a( n = `class` v = `sapUiSmallMarginEnd sapUiSmallMarginBottom`
        )->tag( `Label`
            )->a( n = `text` v = `Plan of the whole year`
        )->tag( `ObjectNumber`
            )->a( n = `number` v = client->_bind( year_text )
            )->a( n = `unit`   v = `EUR`
            )->a( n = `class`  v = `sapMObjectNumberLarge` ).

    DATA(charts) = box->ele( `HBox`
        )->a( n = `wrap`    v = `Wrap`
        )->a( n = `visible` v = client->_bind( has_lines )
        )->a( n = `class` v = `erpCharts` ).

    DATA(panel) = charts->ele( `Panel`
        )->a( n = `headerText` v = `Variance bridge plan - actual per cost element (thousand EUR)`
        )->a( n = `width`      v = `40rem`
        )->a( n = `class`      v = `sapUiSmallMarginEnd` ).
    z2ui5_cl_cci_chartjs=>render(
        view    = panel
        config  = client->_bind( val          = s_bridge
                                 omit_initial = abap_true )
        height  = `300px`
        plugins = z2ui5_cl_cci_chartjs=>cs_plugin-datalabels ).

    panel = charts->ele( `Panel`
        )->a( n = `headerText` v = `Plan and actual per month (thousand EUR)`
        )->a( n = `width`      v = `34rem` ).
    z2ui5_cl_cci_chartjs=>render(
        view   = panel
        config = client->_bind( val          = s_months
                                omit_initial = abap_true )
        height = `300px` ).

    DATA(grid) = box->ele( `Panel`
        )->a( n = `headerText` v = `Planning of the primary costs - type values or paste them from spreadsheet`
        )->a( n = `visible`    v = client->_bind( has_lines )
        )->a( n = `class`      v = `sapUiSmallMarginTop`

        )->ele( `headerToolbar`
            )->ele( `Toolbar`
                )->tag( `Title`
                    )->a( n = `text` v = `Planning of the primary costs - type values or paste them from spreadsheet`
                )->tag( `ToolbarSpacer`
                )->tag( `Button`
                    )->a( n = `text`    v = `Discard`
                    )->a( n = `icon`    v = `sap-icon://undo`
                    )->a( n = `enabled` v = client->_bind( has_changes )
                    )->a( n = `press`   v = client->_event( `RESET` )
                )->tag( `Button`
                    )->a( n = `text`    v = `Save plan`
                    )->a( n = `icon`    v = `sap-icon://save`
                    )->a( n = `type`    v = `Emphasized`
                    )->a( n = `enabled` v = client->_bind( has_changes )
                    )->a( n = `press`   v = client->_event( `SAVE` )
            )->end(
        )->end( ).

    z2ui5_cl_cci_data_grid=>render(
        view     = grid
        columns  = client->_bind( t_column )
        rows     = client->_bind( t_row )
        changes  = client->_bind( t_change )
        language = `en`
        height   = `auto`
        change   = client->_event( `CHANGE` ) ).

    client->view_display( view->stringify( ) ).

  ENDMETHOD.

  METHOD on_event.

    CASE client->get_event( ).
      WHEN `AREA`.
        cost_centers_load( ).
      WHEN `SEARCH`.
        IF has_changes = abap_true.
          strip->set( val  = `The plan is changed and not saved - save or discard it first.`
                      type = `Warning` ).
        ELSE.
          lines_load( ).
        ENDIF.
      WHEN `CHANGE`.
        " the grid holds the new values and the totals of its rows already
        has_changes = abap_true.
        DATA(lt_line) = lines_with_rows( lines = mt_line
                                         rows  = t_row ).
        s_months = months_chart( lt_line ).
        year_text = amount_text( figures_of( lt_line )-year ).
        strip->set( val  = |Plan changed ({ lines( t_change ) } cells) - not saved yet.|
                    type = `Warning` ).
      WHEN `SAVE`.
        plan_save( ).
      WHEN `RESET`.
        client->nav_app_call( z2ui5_cl_utk_pop_confirm=>factory( i_question_text       = `Discard the changes to the plan?`
                                                                 i_title               = `Confirmation`
                                                                 i_button_text_confirm = `Discard`
                                                                 i_button_text_cancel  = `Cancel` ) ).
    ENDCASE.

  ENDMETHOD.

  METHOD source_get.

    " one source: what it reads - a system or the sample data - is said by
    " zcerp_cl_99_app at the start of the roundtrip
    IF source IS NOT BOUND.
      source = NEW zcerp_cl_co_cc_source_live( ).
    ENDIF.
    result = source.

  ENDMETHOD.

  METHOD cost_centers_load.

    CLEAR t_cost_center.
    area = condense( area ).
    TRY.
        source_get( )->cost_centers_read( EXPORTING area         = area
                                          IMPORTING cost_centers = DATA(lt_cost_center)
                                                    messages     = DATA(lt_message) ).
      CATCH cx_root INTO DATA(lx_error).
        lt_message = VALUE #( ( lx_error->get_text( ) ) ).
    ENDTRY.
    IF lt_message IS NOT INITIAL.
      strip->set_texts( val  = lt_message
                        type = `Error` ).
      RETURN.
    ENDIF.

    LOOP AT lt_cost_center INTO DATA(ls_cost_center).
      INSERT VALUE #( key  = ls_cost_center-cost_center
                      text = |{ ls_cost_center-cost_center } { ls_cost_center-text }| ) INTO TABLE t_cost_center.
    ENDLOOP.
    IF cost_center IS INITIAL AND t_cost_center IS NOT INITIAL.
      cost_center = t_cost_center[ 1 ]-key.
    ENDIF.

  ENDMETHOD.

  METHOD lines_load.

    CLEAR: mt_line, t_row, t_change, s_bridge, s_months, has_changes, has_lines.
    strip->clear( ).
    year = condense( year ).

    TRY.
        source_get( )->lines_read( EXPORTING area        = area
                                             year        = year
                                             cost_center = cost_center
                                   IMPORTING lines       = mt_line
                                             messages    = DATA(lt_message) ).
      CATCH cx_root INTO DATA(lx_error).
        lt_message = VALUE #( ( lx_error->get_text( ) ) ).
    ENDTRY.
    IF lt_message IS NOT INITIAL.
      strip->set_texts( val  = lt_message
                        type = `Error` ).
      RETURN.
    ENDIF.

    has_lines = abap_true.
    t_row = rows_of( mt_line ).
    figures_show( ).

  ENDMETHOD.

  METHOD figures_show.

    DATA(ls_figures) = figures_of( mt_line ).

    period_text = COND #( WHEN ls_figures-upto = 0 THEN `No actual yet`
                          WHEN ls_figures-upto = 1 THEN |January { year }|
                          ELSE |January to { month_name( ls_figures-upto ) } { year }| ).
    plan_text   = amount_text( ls_figures-plan ).
    actual_text = amount_text( ls_figures-actual ).
    dev_text    = |{ amount_text( ls_figures-dev ) } ({ zabaputil_cl_util_util_context=>conv_number_to_string_short( ls_figures-dev_pc ) } %)|.
    " for costs, more than planned is bad
    dev_state   = COND #( WHEN ls_figures-upto = 0 THEN `None`
                          ELSE z2ui5_cl_cci_band=>state( val     = CONV #( ls_figures-dev_pc )
                                                         warning = CONV #( c_dev_warning )
                                                         error   = CONV #( c_dev_error ) ) ).
    year_text   = amount_text( ls_figures-year ).

    IF ls_figures-upto > 0.
      s_bridge = bridge_chart( lines = mt_line
                               upto  = ls_figures-upto ).
    ENDIF.
    s_months = months_chart( mt_line ).

    IF ls_figures-upto = 0.
      strip->set( |{ year } has no actual yet - the bridge follows with the first posting.| ).
    ENDIF.

  ENDMETHOD.

  METHOD plan_save.

    DATA lt_message TYPE string_table.
    DATA lv_error   TYPE abap_bool.

    TRY.
        source_get( )->plan_save( EXPORTING area        = area
                                            year        = year
                                            cost_center = cost_center
                                            lines       = lines_with_rows( lines = mt_line
                                                                           rows  = t_row )
                                  IMPORTING messages    = lt_message
                                            is_error    = lv_error ).
      CATCH cx_root INTO DATA(lx_error).
        lt_message = VALUE #( ( lx_error->get_text( ) ) ).
        lv_error = abap_true.
    ENDTRY.

    IF lv_error = abap_true.
      strip->set_texts( val  = lt_message
                        type = `Error` ).
      RETURN.
    ENDIF.

    lines_load( ).
    strip->set( val  = |Plan of cost center { cost_center } for { year } saved.|
                type = `Success` ).
    client->message_toast_display( `Plan saved` ).

  ENDMETHOD.

  METHOD amount_text.

    result = zabaputil_cl_util_util_context=>conv_number_to_string( val           = round( val = val
                                                                                            dec = 0 )
                                                                    decimals      = 0
                                                                    sep_thousands = '.'
                                                                    sep_decimal   = ',' ).

  ENDMETHOD.

  METHOD last_period.

    LOOP AT lines INTO DATA(ls_line).
      LOOP AT ls_line-actual INTO DATA(lv_actual).
        IF lv_actual <> 0 AND sy-tabix > result.
          result = sy-tabix.
        ENDIF.
      ENDLOOP.
    ENDLOOP.

  ENDMETHOD.

  METHOD figures_of.

    result-upto = last_period( lines ).
    LOOP AT lines INTO DATA(ls_line).
      result-plan   = result-plan + sum_upto( amounts = ls_line-plan
                                              upto    = result-upto ).
      result-actual = result-actual + sum_upto( amounts = ls_line-actual
                                                upto    = result-upto ).
      result-year   = result-year + sum_upto( amounts = ls_line-plan
                                              upto    = 12 ).
    ENDLOOP.
    result-dev = result-actual - result-plan.
    IF result-plan <> 0.
      result-dev_pc = round( val = result-dev * 100 / abs( result-plan )
                             dec = 1 ).
    ENDIF.

  ENDMETHOD.

  METHOD sum_upto.

    LOOP AT amounts INTO DATA(lv_amount).
      IF sy-tabix > upto.
        EXIT.
      ENDIF.
      result = result + lv_amount.
    ENDLOOP.

  ENDMETHOD.

  METHOD thousands.

    result = round( val = val / 1000
                    dec = 1 ).

  ENDMETHOD.

  METHOD bridge_chart.

    TYPES:
      BEGIN OF ty_s_dev,
        label TYPE string,
        dev   TYPE ty_amount,
        abs   TYPE ty_amount,
      END OF ty_s_dev.
    DATA lt_dev   TYPE STANDARD TABLE OF ty_s_dev WITH EMPTY KEY.
    DATA lv_plan  TYPE ty_amount.
    DATA lv_rest  TYPE ty_amount.
    DATA lt_step  TYPE z2ui5_cl_cci_chartjs_cfg=>ty_t_step.

    LOOP AT lines INTO DATA(ls_line).
      DATA(lv_line_plan) = sum_upto( amounts = ls_line-plan
                                     upto    = upto ).
      lv_plan = lv_plan + lv_line_plan.
      DATA(lv_dev) = sum_upto( amounts = ls_line-actual
                               upto    = upto ) - lv_line_plan.
      IF lv_dev <> 0.
        INSERT VALUE #( label = ls_line-text
                        dev   = lv_dev
                        abs   = abs( lv_dev ) ) INTO TABLE lt_dev.
      ENDIF.
    ENDLOOP.
    SORT lt_dev BY abs DESCENDING label.

    LOOP AT lt_dev INTO DATA(ls_dev).
      IF sy-tabix <= c_bridge_steps.
        INSERT VALUE #( label = ls_dev-label
                        value = thousands( ls_dev-dev ) ) INTO TABLE lt_step.
      ELSE.
        lv_rest = lv_rest + ls_dev-dev.
      ENDIF.
    ENDLOOP.
    IF lines( lt_dev ) > c_bridge_steps.
      INSERT VALUE #( label = `Others`
                      value = thousands( lv_rest ) ) INTO TABLE lt_step.
    ENDIF.

    " for costs, up is bad: red up, green down
    result = z2ui5_cl_cci_chartjs_cfg=>waterfall( start_label = |Plan { month_name( 1 ) }-{ month_name( upto ) }|
                                                  start       = thousands( lv_plan )
                                                  steps       = lt_step
                                                  end_label   = |Actual { month_name( 1 ) }-{ month_name( upto ) }|
                                                  color_up    = `#BB0000`
                                                  color_down  = `#2B7C2B`
                                                  color_total = `#5899DA` ).

    " the variances are small against the costs: the axis starts a little
    " below the lowest running total, else the bars between are not seen
    DATA(lv_low) = thousands( lv_plan ).
    DATA(lv_running) = lv_low.
    LOOP AT lt_step INTO DATA(ls_step).
      lv_running = lv_running + ls_step-value.
      lv_low = nmin( val1 = lv_low
                     val2 = lv_running ).
    ENDLOOP.
    IF lv_low > 0.
      result-options-scales-y-min = |{ CONV i( floor( lv_low * 9 / 100 ) * 10 ) }|.
    ENDIF.

  ENDMETHOD.

  METHOD months_chart.

    DATA lt_label  TYPE string_table.
    DATA ls_plan   TYPE z2ui5_cl_cci_chartjs_cfg=>ty_s_series.
    DATA ls_actual TYPE z2ui5_cl_cci_chartjs_cfg=>ty_s_series.
    DATA lv_plan   TYPE ty_amount.
    DATA lv_actual TYPE ty_amount.

    DATA(lv_upto) = last_period( lines ).
    ls_plan   = VALUE #( label = `Plan` color = `#9FC3E9` ).
    ls_actual = VALUE #( label = `Actual` color = `#2B5F9E` ).
    DO 12 TIMES.
      DATA(lv_month) = sy-index.
      INSERT month_name( lv_month ) INTO TABLE lt_label.
      CLEAR: lv_plan, lv_actual.
      LOOP AT lines INTO DATA(ls_line).
        lv_plan   = lv_plan + VALUE #( ls_line-plan[ lv_month ] OPTIONAL ).
        lv_actual = lv_actual + VALUE #( ls_line-actual[ lv_month ] OPTIONAL ).
      ENDLOOP.
      INSERT thousands( lv_plan ) INTO TABLE ls_plan-values.
      " a month without actual yet stays empty, not 0
      IF lv_month <= lv_upto.
        INSERT thousands( lv_actual ) INTO TABLE ls_actual-values.
      ENDIF.
    ENDDO.

    result = z2ui5_cl_cci_chartjs_cfg=>bar_line( labels = lt_label
                                                 bars   = VALUE #( ( ls_plan ) ( ls_actual ) ) ).

  ENDMETHOD.

  METHOD rows_of.

    FIELD-SYMBOLS <lv_month> TYPE any.

    LOOP AT lines INTO DATA(ls_line) WHERE primary = abap_true.
      DATA(ls_row) = VALUE ty_s_row( cost_element = ls_line-cost_element
                                     text         = ls_line-text ).
      LOOP AT ls_line-plan INTO DATA(lv_amount).
        IF sy-tabix > 12.
          EXIT.
        ENDIF.
        ASSIGN COMPONENT |M{ sy-tabix WIDTH = 2 ALIGN = RIGHT PAD = `0` }| OF STRUCTURE ls_row TO <lv_month>.
        IF sy-subrc = 0.
          <lv_month> = lv_amount.
          ls_row-total = ls_row-total + lv_amount.
        ENDIF.
      ENDLOOP.
      INSERT ls_row INTO TABLE result.
    ENDLOOP.

  ENDMETHOD.

  METHOD lines_with_rows.

    FIELD-SYMBOLS <lv_month> TYPE any.

    result = lines.
    LOOP AT result ASSIGNING FIELD-SYMBOL(<ls_line>) WHERE primary = abap_true.
      READ TABLE rows INTO DATA(ls_row) WITH KEY cost_element = <ls_line>-cost_element.
      IF sy-subrc <> 0.
        CONTINUE.
      ENDIF.
      CLEAR <ls_line>-plan.
      DO 12 TIMES.
        ASSIGN COMPONENT |M{ sy-index WIDTH = 2 ALIGN = RIGHT PAD = `0` }| OF STRUCTURE ls_row TO <lv_month>.
        IF sy-subrc = 0.
          INSERT CONV ty_amount( <lv_month> ) INTO TABLE <ls_line>-plan.
        ENDIF.
      ENDDO.
    ENDLOOP.

  ENDMETHOD.

  METHOD columns.

    DATA lv_months TYPE string.

    result = VALUE #( ( field  = `COST_ELEMENT`
                        title  = `Cost element`
                        width  = `90`
                        frozen = abap_true )
                      ( field  = `TEXT`
                        title  = `Description`
                        width  = `160`
                        frozen = abap_true ) ).
    DO 12 TIMES.
      DATA(lv_field) = |M{ sy-index WIDTH = 2 ALIGN = RIGHT PAD = `0` }|.
      INSERT VALUE #( field    = lv_field
                      title    = month_name( sy-index )
                      type     = z2ui5_cl_cci_data_grid=>cs_type-number
                      editable = abap_true
                      decimals = 0
                      width    = `86`
                      calc     = z2ui5_cl_cci_data_grid=>cs_calc-sum ) INTO TABLE result.
      lv_months = COND #( WHEN lv_months IS INITIAL THEN lv_field ELSE |{ lv_months },{ lv_field }| ).
    ENDDO.
    INSERT VALUE #( field    = `TOTAL`
                    title    = `Year`
                    type     = z2ui5_cl_cci_data_grid=>cs_type-number
                    decimals = 0
                    width    = `110`
                    calc     = z2ui5_cl_cci_data_grid=>cs_calc-sum
                    sum_of   = lv_months ) INTO TABLE result.

  ENDMETHOD.

  METHOD month_name.

    result = SWITCH #( month WHEN 1 THEN `Jan` WHEN 2 THEN `Feb` WHEN 3 THEN `Mar` WHEN 4 THEN `Apr`
                             WHEN 5 THEN `May` WHEN 6 THEN `Jun` WHEN 7 THEN `Jul` WHEN 8 THEN `Aug`
                             WHEN 9 THEN `Sep` WHEN 10 THEN `Oct` WHEN 11 THEN `Nov` WHEN 12 THEN `Dec` ).

  ENDMETHOD.

ENDCLASS.
