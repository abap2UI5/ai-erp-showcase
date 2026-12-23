"! <p class="shorttext synchronized" lang="en">Purchasing analysis - the app</p>
"!
"! Start with: <em>?app_start=zcerp_cl_mm_ana_app</em>
"! (with <em>&source=demo</em> for the purchasing data of the mock, without a
"! system)
"!
"! Where the money of purchasing goes, for a period:
"! <ul>
"! <li>the spend per vendor as a Pareto chart - the vendors from the
"! largest down and their cumulative share, the line at 80 %: the A vendors
"! left of it carry most of the volume</li>
"! <li>the way from the requisition to the invoice as a funnel - requisition
"! items, order items, received, invoiced</li>
"! <li>the vendors with value, share, cumulative share and ABC class</li>
"! </ul>
"! The charts are z2ui5_cl_cci_chartjs_cfg (pareto, funnel). The screen and
"! the code are English.
"!
"! The data come from a <em>zcerp_if_mm_ana_source</em>:
"! zcerp_cl_mm_ana_source_live, which reads through business-api. With
"! <em>source=demo</em> business-api answers with its mock
"! (zcerp_cl_99_app, the common entry, in every roundtrip).
CLASS zcerp_cl_mm_ana_app DEFINITION
  INHERITING FROM zcerp_cl_99_app
  PUBLIC
  FINAL
  CREATE PUBLIC.

  PUBLIC SECTION.

    "! The period of that many days is shown at the start
    CONSTANTS c_days TYPE i VALUE 90.

    TYPES ty_percent TYPE p LENGTH 8 DECIMALS 1.

    " ONLY bound data here - PUBLIC attributes are serialized every roundtrip
    TYPES:
      BEGIN OF ty_s_vendor,
        vendor     TYPE string,
        name       TYPE string,
        city       TYPE string,
        orders     TYPE i,
        value      TYPE string,
        currency   TYPE string,
        share      TYPE string,
        cumulative TYPE string,
        " A, B or C, its state Success, Warning or None
        class      TYPE z2ui5_cl_utk_layo_builder=>ty_s_cell_objstatus,
      END OF ty_s_vendor.
    TYPES ty_t_vendor TYPE STANDARD TABLE OF ty_s_vendor WITH EMPTY KEY.

    " the filter
    DATA date_from TYPE string.

    " the key figures
    DATA total_value   TYPE string.
    DATA currency      TYPE string.
    DATA vendor_count  TYPE string.
    DATA a_count       TYPE string.
    DATA invoiced_rate TYPE string.

    DATA s_pareto  TYPE z2ui5_cl_cci_chartjs=>ty_chart.
    DATA s_funnel  TYPE z2ui5_cl_cci_chartjs=>ty_chart.
    DATA t_vendor  TYPE ty_t_vendor.
    DATA vendor_layout TYPE REF TO z2ui5_cl_utk_layo_manager.

    "! The vendors from the largest spend down, with share, cumulative
    "! share and class: A up to 80 %, B up to 95 %, C the rest
    CLASS-METHODS vendor_rows
      IMPORTING
        spend         TYPE zcerp_if_mm_ana_source=>ty_t_spend
      RETURNING
        VALUE(result) TYPE ty_t_vendor.

    "! The Pareto chart of the spend per vendor
    CLASS-METHODS pareto_chart
      IMPORTING
        spend         TYPE zcerp_if_mm_ana_source=>ty_t_spend
      RETURNING
        VALUE(result) TYPE z2ui5_cl_cci_chartjs=>ty_chart.

    "! The funnel from the requisition to the invoice
    CLASS-METHODS funnel_chart
      IMPORTING
        flow          TYPE zcerp_if_mm_ana_source=>ty_s_flow
      RETURNING
        VALUE(result) TYPE z2ui5_cl_cci_chartjs=>ty_chart.

  PROTECTED SECTION.
    METHODS app_main REDEFINITION.
    DATA client      TYPE REF TO z2ui5_if_client.
    " the source, kept over the roundtrips
    DATA source      TYPE REF TO zcerp_if_mm_ana_source.

    METHODS view_display.
    METHODS layouts_init.
    METHODS figures_load.
    METHODS source_get
      RETURNING
        VALUE(result) TYPE REF TO zcerp_if_mm_ana_source.

  PRIVATE SECTION.
ENDCLASS.


CLASS zcerp_cl_mm_ana_app IMPLEMENTATION.

  METHOD app_main.

    me->client = client.
    IF client->check_on_init( ).
      layouts_init( ).
      DATA(lv_today) = zabaputil_cl_util_util_context=>time_get_date_by_stampl(
                           zabaputil_cl_util_util_context=>time_get_timestampl( ) ).
      date_from = CONV d( lv_today - c_days ).
      figures_load( ).
      view_display( ).
    ELSEIF client->check_on_navigated( ).
      " back from a popup - the layout popup of the suppliers among them
      z2ui5_cl_utk_layo_pop=>take_over( client = client layout = vendor_layout ).
      view_display( ).
    ELSEIF client->check_on_event( `SEARCH` ).
      figures_load( ).
      view_display( ).
    ELSEIF client->check_on_event( ).
      " the settings and the column sort of the suppliers
      z2ui5_cl_utk_layo_pop=>on_event_layout( client = client
                                              layout = vendor_layout
                                              data   = REF #( t_vendor ) ).
    ENDIF.

  ENDMETHOD.

  METHOD layouts_init.

    vendor_layout = z2ui5_cl_utk_layo_manager=>factory(
        data     = REF #( t_vendor )
        control  = z2ui5_cl_utk_layo_manager=>m_table
        handle01 = zabaputil_cl_util_util_context=>rtti_get_classname_by_ref( me )
        handle02 = `SUPPLIERS`
        t_column = VALUE #( ( fname = `NAME`       text = `Supplier` )
                            ( fname = `VENDOR`     text = `Supplier number` )
                            ( fname = `CITY`       text = `City` )
                            ( fname = `ORDERS`     text = `Purchase orders` halign = `End` )
                            ( fname = `VALUE`      text = `Order value` halign = `End` )
                            ( fname = `CURRENCY`   text = `Currency` )
                            ( fname = `SHARE`      text = `Share` halign = `End` )
                            ( fname = `CUMULATIVE` text = `Cumulative` halign = `End` )
                            ( fname = `CLASS`      text = `Class` halign = `Center` ) ) ).

  ENDMETHOD.

  METHOD figures_load.

    DATA lv_total TYPE zcerp_if_mm_ana_source=>ty_amount.

    CLEAR: s_pareto, s_funnel, t_vendor, total_value, currency, vendor_count, a_count, invoiced_rate.
    strip->clear( ).
    source_get( )->figures_read( EXPORTING date_from = CONV d( date_from )
                                 IMPORTING spend     = DATA(lt_spend)
                                           flow      = DATA(ls_flow)
                                           messages  = DATA(lt_message) ).
    IF lt_message IS NOT INITIAL.
      strip->set_texts( val  = lt_message
                        type = `Error` ).
      RETURN.
    ENDIF.
    IF lt_spend IS INITIAL.
      strip->set( `No purchase orders in this period` ).
    ENDIF.

    LOOP AT lt_spend INTO DATA(ls_spend).
      lv_total = lv_total + ls_spend-value.
    ENDLOOP.
    t_vendor      = vendor_rows( lt_spend ).
    s_pareto      = pareto_chart( lt_spend ).
    s_funnel      = funnel_chart( ls_flow ).
    total_value   = zabaputil_cl_util_util_context=>conv_number_to_string( val           = lv_total
                                                                           decimals      = 0
                                                                           sep_thousands = '.'
                                                                           sep_decimal   = ',' ).
    currency      = VALUE #( lt_spend[ 1 ]-currency OPTIONAL ).
    vendor_count  = |{ lines( t_vendor ) }|.
    DATA(lv_a) = 0.
    LOOP AT t_vendor TRANSPORTING NO FIELDS WHERE class-text = `A`.
      lv_a = lv_a + 1.
    ENDLOOP.
    a_count       = |{ lv_a }|.
    invoiced_rate = COND #( WHEN ls_flow-ordered > 0
                            THEN |{ CONV ty_percent( ls_flow-invoiced * 100 / ls_flow-ordered ) DECIMALS = 0 } %|
                            ELSE `-` ).

  ENDMETHOD.

  METHOD vendor_rows.

    DATA lv_total      TYPE zcerp_if_mm_ana_source=>ty_amount.
    DATA lv_cumulative TYPE zcerp_if_mm_ana_source=>ty_amount.
    DATA lv_share      TYPE ty_percent.
    DATA lv_cum_share  TYPE ty_percent.

    DATA(lt_spend) = spend.
    SORT lt_spend BY value DESCENDING vendor.
    LOOP AT lt_spend INTO DATA(ls_spend).
      lv_total = lv_total + ls_spend-value.
    ENDLOOP.
    IF lv_total <= 0.
      RETURN.
    ENDIF.

    LOOP AT lt_spend INTO ls_spend.
      " the class by the share before this vendor: the vendor that crosses
      " 80 % is still an A vendor
      DATA(lv_before) = CONV ty_percent( lv_cumulative * 100 / lv_total ).
      lv_cumulative = lv_cumulative + ls_spend-value.
      lv_share      = ls_spend-value * 100 / lv_total.
      lv_cum_share  = lv_cumulative * 100 / lv_total.
      DATA(lv_class) = COND string( WHEN lv_before < 80 THEN `A`
                                    WHEN lv_before < 95 THEN `B`
                                    ELSE `C` ).
      INSERT VALUE #( vendor     = ls_spend-vendor
                      name       = ls_spend-name
                      city       = ls_spend-city
                      orders     = ls_spend-orders
                      value      = zabaputil_cl_util_util_context=>conv_number_to_string(
                                       val           = ls_spend-value
                                       decimals      = 2
                                       sep_thousands = '.'
                                       sep_decimal   = ',' )
                      currency   = ls_spend-currency
                      share      = |{ zabaputil_cl_util_util_context=>conv_number_to_string( val           = lv_share
                                                                                    decimals      = 1
                                                                                    sep_thousands = '.'
                                                                                    sep_decimal   = ',' ) } %|
                      cumulative = |{ zabaputil_cl_util_util_context=>conv_number_to_string( val           = lv_cum_share
                                                                                    decimals      = 1
                                                                                    sep_thousands = '.'
                                                                                    sep_decimal   = ',' ) } %|
                      class      = VALUE #( text  = lv_class
                                            state = SWITCH #( lv_class WHEN `A` THEN `Success`
                                                                       WHEN `B` THEN `Warning`
                                                                       ELSE `None` ) ) ) INTO TABLE result.
    ENDLOOP.

  ENDMETHOD.

  METHOD pareto_chart.

    DATA lt_item TYPE z2ui5_cl_cci_chartjs_cfg=>ty_t_category.

    LOOP AT spend INTO DATA(ls_spend).
      INSERT VALUE #( label = ls_spend-name
                      value = ls_spend-value ) INTO TABLE lt_item.
    ENDLOOP.
    result = z2ui5_cl_cci_chartjs_cfg=>pareto( items  = lt_item
                                               label  = `Order value (EUR)`
                                               cutoff = 80 ).
    " the line of the cumulative share, with its own label
    LOOP AT result-data-datasets ASSIGNING FIELD-SYMBOL(<ls_dataset>) WHERE label <> `Order value (EUR)`.
      <ls_dataset>-label = `Cumulative %`.
    ENDLOOP.

  ENDMETHOD.

  METHOD funnel_chart.

    result = z2ui5_cl_cci_chartjs_cfg=>funnel( VALUE #(
                 ( label = `Requisition`  value = flow-requisitions color = `#89b5e6` )
                 ( label = `Purchase order`   value = flow-ordered      color = `#5899da` )
                 ( label = `Goods receipt` value = flow-received     color = `#2f6db5` )
                 ( label = `Invoice`     value = flow-invoiced     color = `#1a4480` ) ) ).
    " the steps from top to bottom
    result-options-index_axis = `y`.

  ENDMETHOD.

  METHOD source_get.

    IF source IS NOT BOUND.
      source = NEW zcerp_cl_mm_ana_source_live( ).
    ENDIF.
    result = source.

  ENDMETHOD.

  METHOD view_display.

    DATA(view) = z2ui5_cl_ui5_view_builder=>factory( ).
    DATA(root) = view->ele( n = `View` ns = `mvc`
        )->a( n = `xmlns`      v = `sap.m`
        )->a( n = `xmlns:core` v = `sap.ui.core`
        )->a( n = `xmlns:mvc`  v = `sap.ui.core.mvc` ).
    z2ui5_cl_cci=>xmlns( root ).

    DATA(page) = root->a( n = `displayBlock` v = `true`
        )->a( n = `height`       v = `100%`
        )->ele( `Page`
            )->a( n = `class` v = `erpPage erpWork` ).
    zcerp_cl_99_showcase=>toolbar( page = page title = `AI ERP Showcase` icon = `sap-icon://factory`
        back = COND #( WHEN client->check_app_prev_stack( ) = abap_true THEN client->_event_nav_app_leave( ) ) ).

    DATA(box) = zcerp_cl_99_showcase=>workspace( page = page app = `ZCERP_CL_MM_ANA_APP`
        title = `Purchasing analysis` ).

    box->ele( `HBox`
        )->a( n = `alignItems` v = `End`
        )->a( n = `wrap`       v = `Wrap`
        )->ele( `VBox`
            )->a( n = `class` v = `sapUiSmallMarginEnd`
            )->tag( `Label`
                )->a( n = `text`     v = `Ordered from`
                )->a( n = `labelFor` v = `date_from`
            )->tag( `DatePicker`
                )->a( n = `id`            v = `date_from`
                )->a( n = `value`         v = client->_bind( date_from )
                )->a( n = `valueFormat`   v = `yyyyMMdd`
                )->a( n = `displayFormat` v = `dd.MM.yyyy`
                )->a( n = `width`         v = `10rem`
        )->end(
        )->tag( `Button`
            )->a( n = `text`  v = `Evaluate`
            )->a( n = `icon`  v = `sap-icon://bar-chart`
            )->a( n = `type`  v = `Emphasized`
            )->a( n = `press` v = client->_event( `SEARCH` ) ).

    strip->set_output( client      = client
                       view        = box
                       style_class = `sapUiSmallMarginTop` ).

    box->ele( `HBox`
        )->a( n = `wrap`  v = `Wrap`
        )->a( n = `class` v = `sapUiSmallMarginTop erpMeasures`
        )->ele( `VBox`
            )->a( n = `class` v = `sapUiMediumMarginEnd`
            )->tag( `Label`
                )->a( n = `text` v = `Order volume`
            )->tag( `ObjectNumber`
                )->a( n = `number` v = client->_bind( total_value )
                )->a( n = `unit`   v = client->_bind( currency )
        )->end(
        )->ele( `VBox`
            )->a( n = `class` v = `sapUiMediumMarginEnd`
            )->tag( `Label`
                )->a( n = `text` v = `Suppliers`
            )->tag( `ObjectNumber`
                )->a( n = `number` v = client->_bind( vendor_count )
        )->end(
        )->ele( `VBox`
            )->a( n = `class` v = `sapUiMediumMarginEnd`
            )->tag( `Label`
                )->a( n = `text` v = `A suppliers (80 %)`
            )->tag( `ObjectNumber`
                )->a( n = `number` v = client->_bind( a_count )
        )->end(
        )->ele( `VBox`
            )->tag( `Label`
                )->a( n = `text` v = `Order items invoiced`
            )->tag( `ObjectNumber`
                )->a( n = `number` v = client->_bind( invoiced_rate ) ).

    DATA(charts) = box->ele( `HBox`
        )->a( n = `wrap`  v = `Wrap`
        )->a( n = `class` v = `sapUiSmallMarginTop erpCharts` ).

    DATA(panel) = charts->ele( `Panel`
        )->a( n = `headerText` v = `Order value by supplier (Pareto)`
        )->a( n = `width`      v = `45rem`
        )->a( n = `class`      v = `sapUiSmallMarginEnd` ).
    z2ui5_cl_cci_chartjs=>render(
        view    = panel
        config  = client->_bind( val          = s_pareto
                                 omit_initial = abap_true )
        height  = `340px`
        plugins = z2ui5_cl_cci_chartjs=>cs_plugin-annotation ).

    panel = charts->ele( `Panel`
        )->a( n = `headerText` v = `From purchase requisition to invoice (items)`
        )->a( n = `width`      v = `31rem` ).
    z2ui5_cl_cci_chartjs=>render(
        view    = panel
        config  = client->_bind( val          = s_funnel
                                 omit_initial = abap_true )
        height  = `340px`
        plugins = |{ z2ui5_cl_cci_chartjs=>cs_plugin-funnel },{ z2ui5_cl_cci_chartjs=>cs_plugin-datalabels }| ).

    z2ui5_cl_utk_layo_builder=>xml_build_table(
        i_data         = REF #( t_vendor )
        i_no_data_text = `No purchase orders in this period`
        i_xml          = box->ele( `VBox`
                             )->a( n = `class` v = `sapUiSmallMarginTop` )
        i_client       = client
        i_layout       = vendor_layout
        i_headertext   = `Suppliers by order value`
        i_col_sort     = abap_true ).

    client->view_display( view->stringify( ) ).

  ENDMETHOD.

ENDCLASS.
