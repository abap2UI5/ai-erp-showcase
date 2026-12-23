"! <p class="shorttext synchronized" lang="en">Sales analysis - the app</p>
"!
"! Start with: <em>?app_start=zcerp_cl_sd_ana_app</em>
"! (with <em>&source=demo</em> for the sample quotations and orders of
"! business-api, without a system)
"!
"! Where the sales of a period stand, on one page:
"! <ul>
"! <li>figures: quotation value, order intake, invoiced, the share of the
"! quotations that became an order</li>
"! <li>the funnel from the quotations to the orders, the delivered and the
"! invoiced value (z2ui5_cl_cci_chartjs_cfg=>funnel)</li>
"! <li>the bridge from the order intake down to the invoiced revenue: what
"! is not delivered, in picking, delivered but not invoiced
"! (waterfall)</li>
"! <li>the order intake by customer or by material as a Pareto chart - the
"! few that make 80 percent (pareto)</li>
"! <li>the orders with their stage and value</li>
"! </ul>
"! The figures are made by zcerp_cl_sd_pipe from what a
"! <em>zcerp_if_sd_pipe_source</em> reads (zcerp_cl_sd_pipe_source_live,
"! through business-api). With <em>source=demo</em> business-api answers
"! with its mock (zcerp_cl_99_app, the common entry, in every roundtrip). The app
"! only reads. The screen and the code are English.
CLASS zcerp_cl_sd_ana_app DEFINITION
  INHERITING FROM zcerp_cl_99_app
  PUBLIC
  FINAL
  CREATE PUBLIC.

  PUBLIC SECTION.

    CONSTANTS:
      BEGIN OF cs_by,
        customer TYPE string VALUE `CUSTOMER`,
        material TYPE string VALUE `MATERIAL`,
      END OF cs_by.

    " ONLY bound data here - PUBLIC attributes are serialized every roundtrip
    TYPES:
      BEGIN OF ty_s_order_row,
        document   TYPE string,
        doc_type   TYPE string,
        customer   TYPE string,
        created_on TYPE string,
        reference  TYPE string,
        value      TYPE z2ui5_cl_utk_layo_builder=>ty_s_cell_objnumber,
        stage      TYPE z2ui5_cl_utk_layo_builder=>ty_s_cell_objstatus,
      END OF ty_s_order_row,
      BEGIN OF ty_s_key,
        key  TYPE string,
        text TYPE string,
      END OF ty_s_key.
    TYPES ty_t_order_row TYPE STANDARD TABLE OF ty_s_order_row WITH EMPTY KEY.
    TYPES ty_t_key TYPE STANDARD TABLE OF ty_s_key WITH EMPTY KEY.

    DATA days       TYPE string VALUE `30`.
    DATA t_days     TYPE ty_t_key.
    DATA pareto_by  TYPE string VALUE `CUSTOMER`.

    " the figures
    DATA quoted     TYPE string.
    DATA ordered    TYPE string.
    DATA invoiced   TYPE string.
    DATA quote_rate TYPE string.

    DATA s_funnel   TYPE z2ui5_cl_cci_chartjs=>ty_chart.
    DATA s_bridge   TYPE z2ui5_cl_cci_chartjs=>ty_chart.
    DATA s_pareto   TYPE z2ui5_cl_cci_chartjs=>ty_chart.
    DATA t_order    TYPE ty_t_order_row.
    DATA order_layout TYPE REF TO z2ui5_cl_utk_layo_manager.

    "! The rows of the order list, the oldest stage first
    CLASS-METHODS order_rows
      IMPORTING
        documents     TYPE zcerp_if_sd_pipe_source=>ty_t_document
        items         TYPE zcerp_if_sd_pipe_source=>ty_t_item
      RETURNING
        VALUE(result) TYPE ty_t_order_row.

  PROTECTED SECTION.
    METHODS app_main REDEFINITION.
    DATA client      TYPE REF TO z2ui5_if_client.
    DATA source      TYPE REF TO zcerp_if_sd_pipe_source.
    " what was read last
    DATA mt_document TYPE zcerp_if_sd_pipe_source=>ty_t_document.
    DATA mt_item     TYPE zcerp_if_sd_pipe_source=>ty_t_item.

    METHODS view_display.
    METHODS layouts_init.
    METHODS on_event.
    METHODS analysis_load.
    METHODS pareto_build.
    METHODS source_get
      RETURNING
        VALUE(result) TYPE REF TO zcerp_if_sd_pipe_source.
    "! A panel with a figure
    METHODS figure
      IMPORTING
        view  TYPE REF TO z2ui5_cl_ui5_view_builder
        title TYPE string
        value TYPE string
        unit  TYPE string.

  PRIVATE SECTION.
ENDCLASS.


CLASS zcerp_cl_sd_ana_app IMPLEMENTATION.

  METHOD app_main.

    me->client = client.

    IF client->check_on_init( ).
      t_days = VALUE #( ( key = `30`  text = `Last 30 days` )
                        ( key = `90`  text = `Last 90 days` )
                        ( key = `365` text = `Last 12 months` ) ).
      layouts_init( ).
      analysis_load( ).
      view_display( ).
    ELSEIF client->check_on_navigated( ).
      " back from a popup - the layout popup of the order list among them
      z2ui5_cl_utk_layo_pop=>take_over( client = client layout = order_layout ).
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

    DATA(box) = zcerp_cl_99_showcase=>workspace( page = page app = `ZCERP_CL_SD_ANA_APP`
        title = `Sales analysis` ).

    box->ele( `HBox`
        )->a( n = `alignItems` v = `Center`

        )->ele( `Select`
            )->a( n = `selectedKey` v = client->_bind( days )
            )->a( n = `items`       v = client->_bind( t_days )
            )->a( n = `width`       v = `12rem`
            )->a( n = `change`      v = client->_event( `REFRESH` )
            )->tag( n = `Item` ns = `core`
                )->a( n = `key`  v = `{KEY}`
                )->a( n = `text` v = `{TEXT}`
        )->end(
        )->tag( `Button`
            )->a( n = `text`  v = `Refresh`
            )->a( n = `icon`  v = `sap-icon://refresh`
            )->a( n = `press` v = client->_event( `REFRESH` )
            )->a( n = `class` v = `sapUiTinyMarginBegin` ).

    strip->set_output( client      = client
                       view        = box
                       style_class = `sapUiSmallMarginTop` ).

    DATA(figures) = box->ele( `HBox`
        )->a( n = `wrap`  v = `Wrap`
        )->a( n = `class` v = `sapUiSmallMarginTop erpMeasures` ).
    figure( view  = figures
            title = `Quotations`
            value = client->_bind( quoted )
            unit  = `EUR` ).
    figure( view  = figures
            title = `Incoming orders`
            value = client->_bind( ordered )
            unit  = `EUR` ).
    figure( view  = figures
            title = `Billed`
            value = client->_bind( invoiced )
            unit  = `EUR` ).
    figure( view  = figures
            title = `Quotation rate`
            value = client->_bind( quote_rate )
            unit  = `%` ).

    DATA(charts) = box->ele( `HBox`
        )->a( n = `wrap` v = `Wrap`
        )->a( n = `class` v = `erpCharts erpThree` ).

    DATA(panel) = charts->ele( `Panel`
        )->a( n = `headerText` v = `From quotation to billing`
        )->a( n = `width`      v = `26rem`
        )->a( n = `class`      v = `sapUiSmallMarginEnd sapUiSmallMarginTop` ).
    z2ui5_cl_cci_chartjs=>render(
        view    = panel
        config  = client->_bind( val          = s_funnel
                                 omit_initial = abap_true )
        height  = `300px`
        plugins = |{ z2ui5_cl_cci_chartjs=>cs_plugin-funnel },{ z2ui5_cl_cci_chartjs=>cs_plugin-datalabels }| ).

    panel = charts->ele( `Panel`
        )->a( n = `headerText` v = `Revenue bridge: from incoming orders to revenue (EUR)`
        )->a( n = `width`      v = `30rem`
        )->a( n = `class`      v = `sapUiSmallMarginEnd sapUiSmallMarginTop` ).
    z2ui5_cl_cci_chartjs=>render(
        view    = panel
        config  = client->_bind( val          = s_bridge
                                 omit_initial = abap_true )
        height  = `300px`
        plugins = z2ui5_cl_cci_chartjs=>cs_plugin-datalabels ).

    panel = charts->ele( `Panel`
        )->a( n = `width` v = `30rem`
        )->a( n = `class` v = `sapUiSmallMarginTop` ).
    panel->ele( `headerToolbar`
        )->ele( `Toolbar`
            )->tag( `Title`
                )->a( n = `text` v = `Incoming orders - Pareto`
            )->tag( `ToolbarSpacer`
            )->ele( `SegmentedButton`
                )->a( n = `selectedKey`     v = client->_bind( pareto_by )
                )->a( n = `selectionChange` v = client->_event( `PARETO` )
                )->ele( `items`
                    )->tag( `SegmentedButtonItem`
                        )->a( n = `key`  v = cs_by-customer
                        )->a( n = `text` v = `Customer`
                    )->tag( `SegmentedButtonItem`
                        )->a( n = `key`  v = cs_by-material
                        )->a( n = `text` v = `Material` ).
    z2ui5_cl_cci_chartjs=>render(
        view    = panel
        config  = client->_bind( val          = s_pareto
                                 omit_initial = abap_true )
        height  = `300px`
        plugins = z2ui5_cl_cci_chartjs=>cs_plugin-annotation ).

    z2ui5_cl_utk_layo_builder=>xml_build_table( i_data             = REF #( t_order )
                                                i_no_data_text     = `No order in the period`
                                                i_growingthreshold = `20`
                                                i_xml              = box->ele( `VBox`
                                                    )->a( n = `class` v = `sapUiSmallMarginTop` )
                                                i_client           = client
                                                i_layout           = order_layout
                                                i_headertext       = `Orders of the period`
                                                i_col_sort         = abap_true ).

    client->view_display( view->stringify( ) ).

  ENDMETHOD.

  METHOD layouts_init.

    order_layout = z2ui5_cl_utk_layo_manager=>factory(
        data     = REF #( t_order )
        control  = z2ui5_cl_utk_layo_manager=>m_table
        handle01 = zabaputil_cl_util_util_context=>rtti_get_classname_by_ref( me )
        handle02 = `ORDERS`
        t_column = VALUE #( ( fname = `DOCUMENT`   text = `Sales order` )
                            ( fname = `DOC_TYPE`   text = `Type` )
                            ( fname = `CUSTOMER`   text = `Customer` )
                            ( fname = `CREATED_ON` text = `Date` )
                            ( fname = `REFERENCE`  text = `From quotation` )
                            ( fname = `VALUE`      text = `Value` halign = `End` )
                            ( fname = `STAGE`      text = `Stage` ) ) ).

  ENDMETHOD.

  METHOD figure.

    view->ele( `Panel`
        )->a( n = `width` v = `13rem`
        )->a( n = `class` v = `sapUiSmallMarginEnd`
        )->ele( `VBox`
            )->tag( `Label`
                )->a( n = `text` v = title
            )->tag( `ObjectNumber`
                )->a( n = `number`     v = value
                )->a( n = `unit`       v = unit
                )->a( n = `emphasized` v = `true`
                )->a( n = `class`      v = `sapMObjectNumberLarge` ).

  ENDMETHOD.

  METHOD on_event.

    CASE client->get_event( ).
      WHEN `REFRESH`.
        analysis_load( ).
      WHEN `PARETO`.
        pareto_build( ).
      WHEN OTHERS.
        " the settings and the column sort of the order list
        z2ui5_cl_utk_layo_pop=>on_event_layout( client = client
                                                layout = order_layout
                                                data   = REF #( t_order ) ).
    ENDCASE.

  ENDMETHOD.

  METHOD source_get.

    IF source IS NOT BOUND.
      source = NEW zcerp_cl_sd_pipe_source_live( ).
    ENDIF.
    result = source.

  ENDMETHOD.

  METHOD analysis_load.

    DATA lv_quoted TYPE zcerp_cl_sd_pipe=>ty_amount.

    CLEAR: s_funnel, s_bridge, s_pareto, t_order, mt_document, mt_item.
    strip->clear( ).
    DATA(lv_today) = zabaputil_cl_util_util_context=>time_get_utc_now( )-date.

    TRY.
        source_get( )->documents_read( EXPORTING date_from  = CONV d( lv_today - CONV i( days ) )
                                                 date_to    = lv_today
                                       IMPORTING documents  = mt_document
                                                 items      = mt_item
                                                 messages   = DATA(lt_message) ).
      CATCH cx_root INTO DATA(lx_error).
        lt_message = VALUE #( ( lx_error->get_text( ) ) ).
    ENDTRY.
    IF lt_message IS NOT INITIAL.
      strip->set_texts( val  = lt_message
                        type = `Error` ).
      RETURN.
    ENDIF.
    IF mt_document IS INITIAL.
      strip->set( `No quotation and no order in the period.` ).
      RETURN.
    ENDIF.

    DATA(ls_values) = zcerp_cl_sd_pipe=>values_of( mt_item ).
    LOOP AT mt_document INTO DATA(ls_document) WHERE kind = zcerp_if_sd_pipe_source=>cs_kind-quotation.
      lv_quoted = lv_quoted + ls_document-net_value.
    ENDLOOP.
    quoted     = zcerp_cl_sd_pipe=>amount_text( lv_quoted ).
    ordered    = zcerp_cl_sd_pipe=>amount_text( ls_values-ordered ).
    invoiced   = zcerp_cl_sd_pipe=>amount_text( ls_values-invoiced ).
    quote_rate = |{ zcerp_cl_sd_pipe=>quote_rate( mt_document ) }|.

    DATA(lt_step) = zcerp_cl_sd_pipe=>funnel_steps( documents = mt_document
                                                    values    = ls_values ).
    s_funnel = z2ui5_cl_cci_chartjs_cfg=>funnel( lt_step ).
    " a step is too narrow for its value: the label keeps the name and the
    " share, the values stand in the figures above
    s_funnel-data-labels = VALUE #( FOR ls_step IN lt_step ( ls_step-label ) ).
    s_bridge = z2ui5_cl_cci_chartjs_cfg=>waterfall( start_label = `Incoming orders`
                                                    start       = CONV #( ls_values-ordered )
                                                    steps       = zcerp_cl_sd_pipe=>bridge_steps( ls_values )
                                                    end_label   = `Billed`
                                                    color_total = `#5899DA`
                                                    color_down  = `#E8743B` ).
    pareto_build( ).
    t_order = order_rows( documents = mt_document
                          items     = mt_item ).

  ENDMETHOD.

  METHOD pareto_build.

    IF mt_document IS INITIAL.
      RETURN.
    ENDIF.
    s_pareto = z2ui5_cl_cci_chartjs_cfg=>pareto(
                   items      = COND #( WHEN pareto_by = cs_by-material
                                        THEN zcerp_cl_sd_pipe=>by_material( mt_item )
                                        ELSE zcerp_cl_sd_pipe=>by_customer( mt_document ) )
                   label      = `Incoming orders EUR`
                   color      = `#5899DA`
                   line_color = `#E8743B` ).

  ENDMETHOD.

  METHOD order_rows.

    LOOP AT documents INTO DATA(ls_document) WHERE kind = zcerp_if_sd_pipe_source=>cs_kind-order.
      DATA(lv_stage) = zcerp_cl_sd_pipe=>stage_of( document = ls_document-document
                                                   items    = items ).
      INSERT VALUE #( document   = ls_document-document
                      doc_type   = ls_document-doc_type
                      customer   = ls_document-customer_name
                      created_on = zabaputil_cl_util_util_context=>conv_date_to_string( val    = ls_document-created_on
                                                                                        format = `DD.MM.YYYY` )
                      value      = VALUE #( number = zcerp_cl_sd_pipe=>amount_text( ls_document-net_value )
                                            unit   = ls_document-currency )
                      stage      = VALUE #( text  = zcerp_cl_sd_pipe=>stage_text( lv_stage )
                                            state = SWITCH #( lv_stage
                                                              WHEN zcerp_cl_sd_pipe=>cs_stage-billed  THEN `Success`
                                                              WHEN zcerp_cl_sd_pipe=>cs_stage-shipped THEN `Information`
                                                              WHEN zcerp_cl_sd_pipe=>cs_stage-picking THEN `Warning`
                                                              ELSE `None` ) )
                      reference  = ls_document-reference ) INTO TABLE result.
    ENDLOOP.

  ENDMETHOD.

ENDCLASS.
