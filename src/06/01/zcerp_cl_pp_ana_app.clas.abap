"! <p class="shorttext synchronized" lang="en">Confirmation analysis - the app</p>
"!
"! Start with: <em>?app_start=zcerp_cl_pp_ana_app</em>
"! (with <em>&source=demo</em> for the sample confirmations, without a
"! system, and <em>&plant=...&work_center=...</em> to search at once)
"!
"! What the confirmations of a plant say, in a period: the counts of
"! confirmations, yield and scrap and the scrap rate, and three charts of
"! <em>z2ui5_cl_cci_chartjs_cfg</em>:
"! <ul>
"! <li>the scrap by its reason as a Pareto chart (pareto( )) - the reasons
"! that make up 80 % of the scrap</li>
"! <li>the machine time per piece of every confirmation of a work center as
"! a control chart (control_chart( )), the limits at three sigma - a
"! confirmation outside them is red</li>
"! <li>the quantity of an order that is still to make as a burn-down chart
"! (burn_down( )): from the order quantity on its start date down to zero on
"! its finish date, against what the last operation confirmed day by
"! day</li>
"! </ul>
"! Work center and order are chosen above their chart. The screen and
"! the code are English.
"!
"! The confirmations come from a <em>zcerp_if_pp_ana_source</em>:
"! zcerp_cl_pp_ana_source_live, which reads through business-api. With
"! <em>source=demo</em> business-api answers with its mock - the
"! confirmations of the sample orders of plant 1000
"! (zcerp_cl_99_app, the common entry, in every roundtrip).
CLASS zcerp_cl_pp_ana_app DEFINITION
  INHERITING FROM zcerp_cl_99_app
  PUBLIC
  FINAL
  CREATE PUBLIC.

  PUBLIC SECTION.

    TYPES:
      BEGIN OF ty_s_key,
        key  TYPE string,
        text TYPE string,
      END OF ty_s_key.
    TYPES ty_t_key TYPE STANDARD TABLE OF ty_s_key WITH EMPTY KEY.
    TYPES:
      BEGIN OF ty_s_kpi,
        count TYPE string,
        yield TYPE string,
        scrap TYPE string,
        " scrap / (yield + scrap) in %
        rate  TYPE string,
      END OF ty_s_kpi.

    " ONLY bound data here - PUBLIC attributes are serialized every roundtrip
    " the filter
    DATA selection TYPE REF TO z2ui5_cl_utk_var_filter.
    " yyyyMMdd, as the DatePicker hands it over
    DATA date_from TYPE string.
    DATA date_to   TYPE string.

    " the result
    DATA has_result   TYPE abap_bool.
    DATA s_kpi        TYPE ty_s_kpi.
    DATA s_pareto     TYPE z2ui5_cl_cci_chartjs=>ty_chart.
    DATA s_control    TYPE z2ui5_cl_cci_chartjs=>ty_chart.
    DATA s_burndown   TYPE z2ui5_cl_cci_chartjs=>ty_chart.
    " the work center of the control chart, the order of the burn-down
    DATA work_center  TYPE string.
    DATA t_wc         TYPE ty_t_key.
    DATA order        TYPE string.
    DATA t_order      TYPE ty_t_key.

    "! The scrap per reason; scrap without a reason under "no reason"
    CLASS-METHODS pareto_items
      IMPORTING
        confirmations TYPE zcerp_if_pp_ana_source=>ty_t_confirmation
      RETURNING
        VALUE(result) TYPE z2ui5_cl_cci_chartjs_cfg=>ty_t_category.

    "! The machine time per piece (minutes over yield and scrap) of every
    "! confirmation of a work center, in the order of the dates
    CLASS-METHODS cycle_times
      IMPORTING
        confirmations TYPE zcerp_if_pp_ana_source=>ty_t_confirmation
        work_center   TYPE string
      EXPORTING
        labels        TYPE string_table
        values        TYPE z2ui5_cl_cci_chartjs_cfg=>ty_t_value.

    "! What remains to make of an order at the end of each day with a
    "! confirmation of its last operation: the order quantity less the
    "! yield confirmed up to that day
    CLASS-METHODS remaining
      IMPORTING
        order         TYPE zcerp_if_pp_ana_source=>ty_s_order
        confirmations TYPE zcerp_if_pp_ana_source=>ty_t_confirmation
      RETURNING
        VALUE(result) TYPE z2ui5_cl_cci_chartjs_cfg=>ty_t_day.

    "! The counts: confirmations, yield, scrap and the scrap rate
    CLASS-METHODS kpi_compute
      IMPORTING
        confirmations TYPE zcerp_if_pp_ana_source=>ty_t_confirmation
      RETURNING
        VALUE(result) TYPE ty_s_kpi.

  PROTECTED SECTION.
    METHODS app_main REDEFINITION.
    DATA client        TYPE REF TO z2ui5_if_client.
    " the source, kept over the roundtrips
    DATA source        TYPE REF TO zcerp_if_pp_ana_source.
    DATA confirmations TYPE zcerp_if_pp_ana_source=>ty_t_confirmation.
    DATA orders        TYPE zcerp_if_pp_ana_source=>ty_t_order.

    METHODS view_display.
    METHODS on_event.
    METHODS analysis_load.
    METHODS control_build.
    METHODS burndown_build.
    "! one chart under its title, with what chooses it
    METHODS chart
      IMPORTING
        view          TYPE REF TO z2ui5_cl_ui5_view_builder
        title         TYPE string
        config        TYPE string
        plugins       TYPE string OPTIONAL
      RETURNING
        VALUE(result) TYPE REF TO z2ui5_cl_ui5_view_builder.
    METHODS source_get
      RETURNING
        VALUE(result) TYPE REF TO zcerp_if_pp_ana_source.

  PRIVATE SECTION.
ENDCLASS.


CLASS zcerp_cl_pp_ana_app IMPLEMENTATION.

  METHOD app_main.

    me->client = client.

    IF client->check_on_init( ).
      selection = z2ui5_cl_utk_var_filter=>factory_by_fields(
          fields = VALUE #( ( name = `PLANT`       label = `Plant` )
                            ( name = `WORK_CENTER` label = `Work center` ) )
          langu  = `E`
          app    = zabaputil_cl_util_util_context=>rtti_get_classname_by_ref( me ) ).
      selection->set_value( name  = `PLANT`
                            val   = client->get_start_param( `plant` )
                            upper = abap_true ).
      selection->set_value( name  = `WORK_CENTER`
                            val   = client->get_start_param( `work_center` )
                            upper = abap_true ).
      IF selection->is_empty( ) = abap_true.
        selection->set_value( name  = `PLANT`
                              val   = user_default( `WRK` )
                              upper = abap_true ).
      ENDIF.
      IF selection->is_empty( ) = abap_false.
        analysis_load( ).
      ELSE.
        strip->set( `Please enter a plant and search.` ).
      ENDIF.
      view_display( ).
    ELSEIF client->check_on_navigated( ).
      " back from the dialog of a select-option
      selection->main( client ).
      view_display( ).
    ELSEIF client->check_on_event( ).
      " the events of the select-options first
      IF selection->main( client ) = abap_false.
        on_event( ).
      ENDIF.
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

    DATA(box) = zcerp_cl_99_showcase=>workspace( page = page app = `ZCERP_CL_PP_ANA_APP`
        title = `Confirmation analysis` ).

    selection->set_output( client = client
                           view   = box ).

    box->ele( `HBox`
        )->a( n = `alignItems` v = `End`
        )->a( n = `wrap`       v = `Wrap`
        )->ele( `VBox`
            )->a( n = `class` v = `sapUiSmallMarginEnd`
            )->tag( `Label`
                )->a( n = `text`     v = `Posting from`
                )->a( n = `labelFor` v = `dateFrom`
            )->tag( `DatePicker`
                )->a( n = `id`            v = `dateFrom`
                )->a( n = `value`         v = client->_bind( date_from )
                )->a( n = `valueFormat`   v = `yyyyMMdd`
                )->a( n = `displayFormat` v = `dd.MM.yyyy`
                )->a( n = `width`         v = `9rem`
        )->end(
        )->ele( `VBox`
            )->a( n = `class` v = `sapUiSmallMarginEnd`
            )->tag( `Label`
                )->a( n = `text`     v = `to`
                )->a( n = `labelFor` v = `dateTo`
            )->tag( `DatePicker`
                )->a( n = `id`            v = `dateTo`
                )->a( n = `value`         v = client->_bind( date_to )
                )->a( n = `valueFormat`   v = `yyyyMMdd`
                )->a( n = `displayFormat` v = `dd.MM.yyyy`
                )->a( n = `width`         v = `9rem`
        )->end(
        )->tag( `Button`
            )->a( n = `text`  v = `Search`
            )->a( n = `icon`  v = `sap-icon://search`
            )->a( n = `type`  v = `Emphasized`
            )->a( n = `press` v = client->_event( `SEARCH` ) ).

    strip->set_output( client      = client
                       view        = box
                       style_class = `sapUiSmallMarginTop` ).

    DATA(body) = box->ele( `VBox`
        )->a( n = `visible` v = client->_bind( has_result )
        )->a( n = `class`   v = `sapUiSmallMarginTop` ).

    body->ele( `HBox`
        )->a( n = `wrap`  v = `Wrap`
        )->a( n = `class` v = `sapUiSmallMarginBottom`
        )->tag( `ObjectStatus`
            )->a( n = `title` v = `Confirmations`
            )->a( n = `text`  v = client->_bind( s_kpi-count )
            )->a( n = `class` v = `sapUiMediumMarginEnd`
        )->tag( `ObjectStatus`
            )->a( n = `title` v = `Yield`
            )->a( n = `text`  v = client->_bind( s_kpi-yield )
            )->a( n = `state` v = `Success`
            )->a( n = `class` v = `sapUiMediumMarginEnd`
        )->tag( `ObjectStatus`
            )->a( n = `title` v = `Scrap`
            )->a( n = `text`  v = client->_bind( s_kpi-scrap )
            )->a( n = `state` v = `Error`
            )->a( n = `class` v = `sapUiMediumMarginEnd`
        )->tag( `ObjectStatus`
            )->a( n = `title` v = `Scrap rate`
            )->a( n = `text`  v = client->_bind( s_kpi-rate )
            )->a( n = `state` v = `Warning` ).

    DATA(flex) = body->ele( `FlexBox`
        )->a( n = `wrap` v = `Wrap` ).

    chart( view    = flex
           title   = `Scrap by reason (Pareto)`
           config  = client->_bind( val          = s_pareto
                                    omit_initial = abap_true )
           plugins = z2ui5_cl_cci_chartjs=>cs_plugin-annotation ).

    chart( view    = flex
           title   = `Machine time per piece (control chart)`
           config  = client->_bind( val          = s_control
                                    omit_initial = abap_true )
           plugins = z2ui5_cl_cci_chartjs=>cs_plugin-annotation
        )->ele( `Select`
            )->a( n = `selectedKey` v = client->_bind( work_center )
            )->a( n = `items`       v = client->_bind( t_wc )
            )->a( n = `change`      v = client->_event( `WORK_CENTER` )
            )->a( n = `width`       v = `14rem`
            )->tag( n = `Item` ns = `core`
                )->a( n = `key`  v = `{KEY}`
                )->a( n = `text` v = `{TEXT}` ).

    chart( view   = flex
           title  = `Remaining quantity of the order (burn-down)`
           config = client->_bind( val          = s_burndown
                                   omit_initial = abap_true )
        )->ele( `Select`
            )->a( n = `selectedKey` v = client->_bind( order )
            )->a( n = `items`       v = client->_bind( t_order )
            )->a( n = `change`      v = client->_event( `ORDER` )
            )->a( n = `width`       v = `14rem`
            )->tag( n = `Item` ns = `core`
                )->a( n = `key`  v = `{KEY}`
                )->a( n = `text` v = `{TEXT}` ).

    client->view_display( view->stringify( ) ).

  ENDMETHOD.

  METHOD chart.

    " the box of the chart: the title, a line for what chooses it, the chart
    DATA(box) = view->ele( `VBox`
        )->a( n = `class` v = `sapUiSmallMarginEnd sapUiSmallMarginBottom`
        )->a( n = `width` v = `390px` ).

    box->tag( `Title`
        )->a( n = `text`  v = title
        )->a( n = `level` v = `H4` ).

    result = box->ele( `HBox`
        )->a( n = `height` v = `2.75rem`
        )->a( n = `alignItems` v = `Center` ).

    z2ui5_cl_cci_chartjs=>render( view    = box
                                  config  = config
                                  plugins = plugins
                                  width   = `380px`
                                  height  = `300px` ).

  ENDMETHOD.

  METHOD on_event.

    CASE client->get_event( ).
      WHEN `SEARCH`.
        analysis_load( ).
      WHEN `WORK_CENTER`.
        control_build( ).
      WHEN `ORDER`.
        burndown_build( ).
    ENDCASE.

  ENDMETHOD.

  METHOD source_get.

    " one source: what it reads - a system or the sample data - is said by
    " zcerp_cl_99_app_source at the start of the roundtrip
    IF source IS NOT BOUND.
      source = NEW zcerp_cl_pp_ana_source_live( ).
    ENDIF.
    result = source.

  ENDMETHOD.

  METHOD analysis_load.

    DATA lv_best TYPE i.

    CLEAR: confirmations, orders, s_kpi, s_pareto, s_control, s_burndown,
           t_wc, t_order, work_center, order, has_result.
    strip->clear( ).

    TRY.
        source_get( )->confirmations_read( EXPORTING filter        = VALUE #( plant       = selection->range( name  = `PLANT`
                                                                                                             upper = abap_true )
                                                                             work_center = selection->range( name  = `WORK_CENTER`
                                                                                                             upper = abap_true )
                                                                             date_from   = CONV d( date_from )
                                                                             date_to     = CONV d( date_to ) )
                                           IMPORTING confirmations = confirmations
                                                     orders        = orders
                                                     messages      = DATA(lt_message) ).
      CATCH cx_root INTO DATA(lx_error).
        lt_message = VALUE #( ( lx_error->get_text( ) ) ).
    ENDTRY.
    IF lt_message IS NOT INITIAL.
      CLEAR: confirmations, orders.
      strip->set_texts( val  = lt_message
                        type = `Error` ).
      RETURN.
    ENDIF.
    IF confirmations IS INITIAL.
      strip->set( `No confirmations for the selection.` ).
      RETURN.
    ENDIF.
    has_result = abap_true.
    s_kpi = kpi_compute( confirmations ).

    DATA(lt_item) = pareto_items( confirmations ).
    IF lt_item IS NOT INITIAL.
      s_pareto = z2ui5_cl_cci_chartjs_cfg=>pareto( items = lt_item
                                                   label = `Scrap`
                                                   color = `#bb0000` ).
    ENDIF.

    " the work centers - the one with the most confirmations first chosen
    LOOP AT confirmations INTO DATA(ls_confirmation).
      IF NOT line_exists( t_wc[ key = ls_confirmation-work_center ] ).
        DATA(lv_count) = 0.
        LOOP AT confirmations TRANSPORTING NO FIELDS WHERE work_center = ls_confirmation-work_center.
          lv_count = lv_count + 1.
        ENDLOOP.
        INSERT VALUE #( key  = ls_confirmation-work_center
                        text = |{ ls_confirmation-work_center } ({ lv_count })| ) INTO TABLE t_wc.
        IF lv_count > lv_best.
          lv_best = lv_count.
          work_center = ls_confirmation-work_center.
        ENDIF.
      ENDIF.
    ENDLOOP.
    SORT t_wc BY key.

    " the orders - the one with the most confirmations of its last operation
    lv_best = -1.
    LOOP AT orders INTO DATA(ls_order).
      DATA(lv_days) = lines( remaining( order         = ls_order
                                        confirmations = confirmations ) ).
      INSERT VALUE #( key  = ls_order-order
                      text = |{ ls_order-order } { ls_order-material }| ) INTO TABLE t_order.
      IF lv_days > lv_best.
        lv_best = lv_days.
        order = ls_order-order.
      ENDIF.
    ENDLOOP.

    control_build( ).
    burndown_build( ).

  ENDMETHOD.

  METHOD control_build.

    CLEAR s_control.
    cycle_times( EXPORTING confirmations = confirmations
                           work_center   = work_center
                 IMPORTING labels        = DATA(lt_label)
                           values        = DATA(lt_value) ).
    IF lt_value IS INITIAL.
      RETURN.
    ENDIF.
    s_control = z2ui5_cl_cci_chartjs_cfg=>control_chart( labels = lt_label
                                                         values = lt_value
                                                         label  = |Minutes per piece, { work_center }| ).

  ENDMETHOD.

  METHOD burndown_build.

    CLEAR s_burndown.
    DATA(ls_order) = VALUE #( orders[ order = order ] OPTIONAL ).
    IF ls_order IS INITIAL OR ls_order-start_date IS INITIAL.
      RETURN.
    ENDIF.
    DATA(lt_actual) = remaining( order         = ls_order
                                 confirmations = confirmations ).
    " a late order runs on to its last confirmation
    DATA(lv_finish) = COND d( WHEN ls_order-finish_date > ls_order-start_date
                              THEN ls_order-finish_date
                              ELSE ls_order-start_date ).
    LOOP AT lt_actual INTO DATA(ls_day) WHERE date > lv_finish.
      lv_finish = ls_day-date.
    ENDLOOP.
    s_burndown = z2ui5_cl_cci_chartjs_cfg=>burn_down( start  = ls_order-start_date
                                                      finish = lv_finish
                                                      total  = CONV z2ui5_cl_cci_chartjs_cfg=>ty_value( ls_order-quantity )
                                                      actual = lt_actual ).

  ENDMETHOD.

  METHOD pareto_items.

    LOOP AT confirmations INTO DATA(ls_confirmation) WHERE scrap > 0.
      DATA(lv_label) = COND string( WHEN ls_confirmation-reason_text IS NOT INITIAL THEN ls_confirmation-reason_text
                                    WHEN ls_confirmation-reason IS NOT INITIAL      THEN ls_confirmation-reason
                                    ELSE `no reason` ).
      READ TABLE result ASSIGNING FIELD-SYMBOL(<ls_item>) WITH KEY label = lv_label.
      IF sy-subrc = 0.
        <ls_item>-value = <ls_item>-value + ls_confirmation-scrap.
      ELSE.
        INSERT VALUE #( label = lv_label
                        value = ls_confirmation-scrap ) INTO TABLE result.
      ENDIF.
    ENDLOOP.

  ENDMETHOD.

  METHOD cycle_times.

    DATA lt_sorted TYPE zcerp_if_pp_ana_source=>ty_t_confirmation.

    CLEAR: labels, values.
    lt_sorted = confirmations.
    SORT lt_sorted BY date order operation.
    LOOP AT lt_sorted INTO DATA(ls_confirmation)
         WHERE work_center = work_center AND machine_time > 0.
      DATA(lv_pieces) = ls_confirmation-yield + ls_confirmation-scrap.
      IF lv_pieces <= 0.
        CONTINUE.
      ENDIF.
      INSERT |{ ls_confirmation-date+6(2) }.{ ls_confirmation-date+4(2) }. { ls_confirmation-order }/{ ls_confirmation-operation }| INTO TABLE labels.
      INSERT CONV z2ui5_cl_cci_chartjs_cfg=>ty_value( round( val = ls_confirmation-machine_time / lv_pieces
                                                             dec = 2 ) ) INTO TABLE values.
    ENDLOOP.

  ENDMETHOD.

  METHOD remaining.

    DATA lv_yield TYPE zcerp_if_pp_ana_source=>ty_quantity.
    DATA lt_sorted TYPE zcerp_if_pp_ana_source=>ty_t_confirmation.

    IF order-last_operation IS INITIAL.
      RETURN.
    ENDIF.
    lt_sorted = confirmations.
    SORT lt_sorted BY date.
    LOOP AT lt_sorted INTO DATA(ls_confirmation)
         WHERE order = order-order AND operation = order-last_operation.
      lv_yield = lv_yield + ls_confirmation-yield.
      " one row per day: the last confirmation of the day wins
      READ TABLE result ASSIGNING FIELD-SYMBOL(<ls_day>) WITH KEY date = ls_confirmation-date.
      IF sy-subrc <> 0.
        INSERT VALUE #( date = ls_confirmation-date ) INTO TABLE result ASSIGNING <ls_day>.
      ENDIF.
      <ls_day>-value = nmax( val1 = 0
                             val2 = order-quantity - lv_yield ).
    ENDLOOP.

  ENDMETHOD.

  METHOD kpi_compute.

    DATA lv_yield TYPE zcerp_if_pp_ana_source=>ty_quantity.
    DATA lv_scrap TYPE zcerp_if_pp_ana_source=>ty_quantity.
    DATA lv_rate  TYPE p LENGTH 8 DECIMALS 1.

    LOOP AT confirmations INTO DATA(ls_confirmation).
      lv_yield = lv_yield + ls_confirmation-yield.
      lv_scrap = lv_scrap + ls_confirmation-scrap.
    ENDLOOP.
    IF lv_yield + lv_scrap > 0.
      lv_rate = lv_scrap * 100 / ( lv_yield + lv_scrap ).
    ENDIF.
    result = VALUE #( count = |{ lines( confirmations ) }|
                      yield = zabaputil_cl_util_util_context=>conv_number_to_string_short( lv_yield )
                      scrap = zabaputil_cl_util_util_context=>conv_number_to_string_short( lv_scrap )
                      rate  = |{ zabaputil_cl_util_util_context=>conv_number_to_string( val         = lv_rate
                                                                                       decimals    = 1
                                                                                       sep_decimal = ',' ) } %| ).

  ENDMETHOD.

ENDCLASS.
