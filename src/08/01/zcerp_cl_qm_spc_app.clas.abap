"! <p class="shorttext synchronized" lang="en">Inspection lots - the control chart</p>
"!
"! Start with: <em>?app_start=zcerp_cl_qm_spc_app</em>
"! (with <em>&source=demo</em> for the sample lots, without a system, and
"! <em>&plant=...&material=...</em> to show a material at once)
"!
"! Statistical process control of a material: the inspection lots of a
"! plant and material, one characteristic at a time. The mean of the samples
"! of each lot on a control chart (z2ui5_cl_cci_chartjs_cfg=>control_chart)
"! with the centre line and the control limits of the lots that have a usage
"! decision - a lot outside them is a red point, a lot that breaks a run
"! rule of Western Electric an orange one -, the standard deviation of each
"! lot on an s chart, the spread of the single values per lot as box plots
"! (box_plot), and the capability of the process (Cp, Cpk) against the
"! tolerance of the characteristic. "Freeze limits" keeps the limits as
"! they are (own table zcerp_qm_spc_lim through the source): new lots are
"! judged against them until "Release limits", after a question. The
"! calculation is zcerp_cl_qm_spc. Called from the inspection lots
"! (zcerp_cl_qm_lot_app) for the material of a lot. The screen and the
"! code are English.
"!
"! The lots come from <em>zcerp_if_qm_lot_source</em>
"! (zcerp_cl_qm_lot_source_live, business-api); with <em>source=demo</em> the
"! twelve sample lots of a shaft, of which the tenth drifts.
CLASS zcerp_cl_qm_spc_app DEFINITION
  INHERITING FROM zcerp_cl_99_app
  PUBLIC
  FINAL
  CREATE PUBLIC.

  PUBLIC SECTION.

    " ONLY bound data here - PUBLIC attributes are serialized every roundtrip
    TYPES:
      BEGIN OF ty_s_key,
        key  TYPE string,
        text TYPE string,
      END OF ty_s_key,
      BEGIN OF ty_s_point_row,
        lot     TYPE string,
        batch   TYPE string,
        created TYPE string,
        count   TYPE string,
        mean    TYPE string,
        range   TYPE string,
        stdev   TYPE string,
        rules   TYPE string,
        " its state is Success, Warning or Error
        status  TYPE z2ui5_cl_utk_layo_builder=>ty_s_cell_objstatus,
      END OF ty_s_point_row.
    TYPES ty_t_key TYPE STANDARD TABLE OF ty_s_key WITH EMPTY KEY.
    TYPES ty_t_point_row TYPE STANDARD TABLE OF ty_s_point_row WITH EMPTY KEY.

    DATA plant       TYPE string.
    DATA material    TYPE string.
    " the master characteristic shown
    DATA master      TYPE string.
    DATA t_master    TYPE ty_t_key.

    DATA has_chart   TYPE abap_bool.
    DATA chart_title TYPE string.
    DATA s_control   TYPE z2ui5_cl_cci_chartjs=>ty_chart.
    DATA s_spread    TYPE z2ui5_cl_cci_chartjs=>ty_chart.
    DATA s_schart    TYPE z2ui5_cl_cci_chartjs=>ty_chart.
    DATA t_point_row TYPE ty_t_point_row.
    DATA lot_layout  TYPE REF TO z2ui5_cl_utk_layo_manager.

    " the figures of the process
    DATA kpi_cp      TYPE string.
    DATA kpi_cpk     TYPE string.
    DATA kpi_cpk_state TYPE string VALUE `None`.
    DATA kpi_mean    TYPE string.
    DATA kpi_sigma   TYPE string.
    DATA kpi_limits  TYPE string.
    DATA kpi_out     TYPE string.
    DATA kpi_out_state TYPE string VALUE `None`.
    DATA kpi_s_limits  TYPE string.
    DATA kpi_rules     TYPE string.
    DATA kpi_rules_state TYPE string VALUE `None`.
    " where the limits come from, and whether they are frozen
    DATA limits_text   TYPE string.
    DATA is_frozen     TYPE abap_bool.

    "! The app for a material, called from the inspection lots
    CLASS-METHODS factory
      IMPORTING
        plant         TYPE string
        material      TYPE string
        master        TYPE string OPTIONAL
        source_kind   TYPE string
      RETURNING
        VALUE(result) TYPE REF TO zcerp_cl_qm_spc_app.

    "! The rows of the table under the charts
    CLASS-METHODS point_rows
      IMPORTING
        points        TYPE zcerp_cl_qm_spc=>ty_t_point
        decimals      TYPE i
      RETURNING
        VALUE(result) TYPE ty_t_point_row.

    "! The colour of a point that breaks a run rule
    CONSTANTS c_rule_color TYPE string VALUE `#e9730c`.

    "! The labels of the centre line and the limits and the range of the
    "! axis with as many decimals as the values need - the chart builder
    "! rounds them to two, too few for a spread of thousandths
    CLASS-METHODS limits_show
      IMPORTING
        center   TYPE zcerp_if_qm_lot_source=>ty_value
        ucl      TYPE zcerp_if_qm_lot_source=>ty_value
        lcl      TYPE zcerp_if_qm_lot_source=>ty_value
        decimals TYPE i
      CHANGING
        chart    TYPE z2ui5_cl_cci_chartjs=>ty_chart.

    "! The control chart, the box plots and the s chart of the points
    CLASS-METHODS charts_build
      IMPORTING
        points  TYPE zcerp_cl_qm_spc=>ty_t_point
        stats   TYPE zcerp_cl_qm_spc=>ty_s_stats
        char    TYPE zcerp_if_qm_lot_source=>ty_s_char
        chars   TYPE zcerp_if_qm_lot_source=>ty_t_char
        results TYPE zcerp_if_qm_lot_source=>ty_t_result
      EXPORTING
        control TYPE z2ui5_cl_cci_chartjs=>ty_chart
        spread  TYPE z2ui5_cl_cci_chartjs=>ty_chart
        schart  TYPE z2ui5_cl_cci_chartjs=>ty_chart.

  PROTECTED SECTION.
    METHODS app_main REDEFINITION.
    DATA client      TYPE REF TO z2ui5_if_client.
    DATA source      TYPE REF TO zcerp_if_qm_lot_source.
    " what was read for the material
    DATA mt_lot      TYPE zcerp_if_qm_lot_source=>ty_t_lot.
    DATA mt_char     TYPE zcerp_if_qm_lot_source=>ty_t_char.
    DATA mt_result   TYPE zcerp_if_qm_lot_source=>ty_t_result.
    " the limits shown - what "Freeze limits" keeps
    DATA ms_stats    TYPE zcerp_cl_qm_spc=>ty_s_stats.

    METHODS view_display.
    METHODS layouts_init.
    METHODS kpi
      IMPORTING
        view  TYPE REF TO z2ui5_cl_ui5_view_builder
        label TYPE string
        value TYPE string
        state TYPE string OPTIONAL.
    METHODS lots_load.
    METHODS chart_show.
    METHODS limits_freeze.
    METHODS limits_release.
    METHODS source_get
      RETURNING
        VALUE(result) TYPE REF TO zcerp_if_qm_lot_source.

  PRIVATE SECTION.
ENDCLASS.


CLASS zcerp_cl_qm_spc_app IMPLEMENTATION.

  METHOD factory.

    result = NEW #( ).
    result->plant       = plant.
    result->material    = material.
    result->master      = master.
    result->source_kind = source_kind.

  ENDMETHOD.

  METHOD app_main.

    me->client = client.

    IF client->check_on_init( ).
      layouts_init( ).
      " called from the inspection lots: plant, material and source are set
      IF material IS INITIAL.
        plant    = to_upper( client->get_start_param( `plant` ) ).
        material = to_upper( client->get_start_param( `material` ) ).
        IF material IS INITIAL.
          material = sample( `QM_SPC_MATERIAL` ).
        ENDIF.
        IF plant IS INITIAL.
          plant = user_default( `WRK` ).
        ENDIF.
      ENDIF.
      IF material IS NOT INITIAL.
        lots_load( ).
      ELSE.
        strip->set( `Please enter a plant and a material.` ).
      ENDIF.
      view_display( ).
    ELSEIF client->check_on_event( z2ui5_cl_utk_pop_confirm=>cs_event-confirmed ).
      " yes to releasing the frozen limits
      limits_release( ).
      view_display( ).
    ELSEIF client->check_on_navigated( ).
      " back from a popup - the layout popup of the lots among them
      z2ui5_cl_utk_layo_pop=>take_over( client = client layout = lot_layout ).
      view_display( ).
    ELSEIF client->check_on_event( ).
      CASE client->get_event( ).
        WHEN `SEARCH`.
          plant    = to_upper( condense( plant ) ).
          material = to_upper( condense( material ) ).
          CLEAR master.
          lots_load( ).
        WHEN `MASTER`.
          chart_show( ).
        WHEN `FREEZE`.
          limits_freeze( ).
        WHEN `RELEASE`.
          client->nav_app_call( z2ui5_cl_utk_pop_confirm=>factory( i_question_text       = `Release the frozen control limits? They are then calculated from the decided lots again.`
                                                                   i_title               = `Confirmation`
                                                                   i_button_text_confirm = `Release`
                                                                   i_button_text_cancel  = `Cancel` ) ).
        WHEN OTHERS.
          " the settings and the column sort of the lots
          z2ui5_cl_utk_layo_pop=>on_event_layout( client = client
                                                  layout = lot_layout
                                                  data   = REF #( t_point_row ) ).
      ENDCASE.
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

    DATA(box) = zcerp_cl_99_showcase=>workspace( page = page app = `ZCERP_CL_QM_SPC_APP`
        title = `Control chart` ).

    box->ele( `HBox`
        )->a( n = `alignItems` v = `End`
        )->a( n = `wrap`       v = `Wrap`
        )->ele( `VBox`
            )->a( n = `class` v = `sapUiSmallMarginEnd`
            )->tag( `Label`
                )->a( n = `text`     v = `Plant`
                )->a( n = `labelFor` v = `plant`
            )->tag( `Input`
                )->a( n = `id`     v = `plant`
                )->a( n = `value`  v = client->_bind( plant )
                )->a( n = `width`  v = `6rem`
        )->end(
        )->ele( `VBox`
            )->a( n = `class` v = `sapUiSmallMarginEnd`
            )->tag( `Label`
                )->a( n = `text`     v = `Material`
                )->a( n = `labelFor` v = `material`
            )->tag( `Input`
                )->a( n = `id`     v = `material`
                )->a( n = `value`  v = client->_bind( material )
                )->a( n = `width`  v = `12rem`
                )->a( n = `submit` v = client->_event( `SEARCH` )
        )->end(
        )->tag( `Button`
            )->a( n = `text`  v = `Read lots`
            )->a( n = `icon`  v = `sap-icon://search`
            )->a( n = `type`  v = `Emphasized`
            )->a( n = `press` v = client->_event( `SEARCH` )
            )->a( n = `class` v = `sapUiSmallMarginEnd`
        )->ele( `VBox`
            )->tag( `Label`
                )->a( n = `text`     v = `Characteristic`
                )->a( n = `labelFor` v = `master`
            )->ele( `Select`
                )->a( n = `id`          v = `master`
                )->a( n = `selectedKey` v = client->_bind( master )
                )->a( n = `items`       v = client->_bind( t_master )
                )->a( n = `change`      v = client->_event( `MASTER` )
                )->a( n = `width`       v = `18rem`
                )->tag( n = `Item` ns = `core`
                    )->a( n = `key`  v = `{KEY}`
                    )->a( n = `text` v = `{TEXT}` ).

    strip->set_output( client      = client
                       view        = box
                       style_class = `sapUiSmallMarginTop` ).

    DATA(chart) = box->ele( `VBox`
        )->a( n = `visible` v = client->_bind( has_chart )
        )->a( n = `class`   v = `sapUiSmallMarginTop` ).

    chart->tag( `Title`
        )->a( n = `text`  v = client->_bind( chart_title )
        )->a( n = `level` v = `H3` ).

    chart->ele( `HBox`
        )->a( n = `alignItems` v = `Center`
        )->a( n = `class`      v = `sapUiTinyMarginTop`
        )->tag( `ObjectStatus`
            )->a( n = `text`  v = client->_bind( limits_text )
            )->a( n = `icon`  v = `sap-icon://locked`
            )->a( n = `state` v = `Information`
            )->a( n = `visible` v = client->_bind( is_frozen )
            )->a( n = `class` v = `sapUiSmallMarginEnd`
        )->tag( `Text`
            )->a( n = `text`    v = client->_bind( limits_text )
            )->a( n = `visible` v = |\{= !$\{{ client->_bind_path( is_frozen ) }\} \}|
            )->a( n = `class`   v = `sapUiSmallMarginEnd`
        )->tag( `Button`
            )->a( n = `text`    v = `Freeze limits`
            )->a( n = `icon`    v = `sap-icon://locked`
            )->a( n = `press`   v = client->_event( `FREEZE` )
            )->a( n = `visible` v = |\{= !$\{{ client->_bind_path( is_frozen ) }\} \}|
        )->tag( `Button`
            )->a( n = `text`    v = `Release limits`
            )->a( n = `icon`    v = `sap-icon://unlocked`
            )->a( n = `press`   v = client->_event( `RELEASE` )
            )->a( n = `visible` v = client->_bind( is_frozen ) ).

    DATA(kpis) = chart->ele( `HBox`
        )->a( n = `wrap`  v = `Wrap`
        )->a( n = `class` v = `sapUiSmallMarginTopBottom erpMeasures` ).
    kpi( view  = kpis
         label = `Cp`
         value = client->_bind( kpi_cp ) ).
    kpi( view  = kpis
         label = `Cpk`
         value = client->_bind( kpi_cpk )
         state = client->_bind( kpi_cpk_state ) ).
    kpi( view  = kpis
         label = `Mean`
         value = client->_bind( kpi_mean ) ).
    kpi( view  = kpis
         label = `Standard deviation`
         value = client->_bind( kpi_sigma ) ).
    kpi( view  = kpis
         label = `Control limits (LCL - UCL)`
         value = client->_bind( kpi_limits ) ).
    kpi( view  = kpis
         label = `Lots outside`
         value = client->_bind( kpi_out )
         state = client->_bind( kpi_out_state ) ).
    kpi( view  = kpis
         label = `Run rules violated`
         value = client->_bind( kpi_rules )
         state = client->_bind( kpi_rules_state ) ).
    kpi( view  = kpis
         label = `s chart (LCL - UCL)`
         value = client->_bind( kpi_s_limits ) ).

    DATA(charts) = chart->ele( `HBox`
        )->a( n = `wrap` v = `Wrap`
        )->a( n = `class` v = `erpCharts erpThree` ).

    z2ui5_cl_cci_chartjs=>render(
        view    = charts->ele( `VBox`
                      )->a( n = `class` v = `sapUiSmallMarginEnd`
                      )->tag( `Title`
                          )->a( n = `text`  v = `Means per lot - control chart`
                          )->a( n = `level` v = `H4` )
        config  = client->_bind( val          = s_control
                                 omit_initial = abap_true )
        plugins = z2ui5_cl_cci_chartjs=>cs_plugin-annotation
        width   = `640px`
        height  = `340px` ).

    z2ui5_cl_cci_chartjs=>render(
        view    = charts->ele( `VBox`
                      )->tag( `Title`
                          )->a( n = `text`  v = `Spread of the single values per lot`
                          )->a( n = `level` v = `H4` )
        config  = client->_bind( val          = s_spread
                                 omit_initial = abap_true )
        plugins = z2ui5_cl_cci_chartjs=>cs_plugin-boxplot
        width   = `560px`
        height  = `340px` ).

    z2ui5_cl_cci_chartjs=>render(
        view    = charts->ele( `VBox`
                      )->a( n = `class` v = `sapUiSmallMarginTop`
                      )->tag( `Title`
                          )->a( n = `text`  v = `Standard deviation per lot - s chart`
                          )->a( n = `level` v = `H4` )
        config  = client->_bind( val          = s_schart
                                 omit_initial = abap_true )
        plugins = z2ui5_cl_cci_chartjs=>cs_plugin-annotation
        width   = `640px`
        height  = `260px` ).

    z2ui5_cl_utk_layo_builder=>xml_build_table(
        i_data     = REF #( t_point_row )
        i_xml      = chart->ele( `VBox`
                         )->a( n = `class` v = `sapUiSmallMarginTop` )
        i_client   = client
        i_layout   = lot_layout
        i_col_sort = abap_true ).

    client->view_display( view->stringify( ) ).

  ENDMETHOD.

  METHOD kpi.

    DATA(tile) = view->ele( `VBox`
        )->a( n = `class` v = `sapUiMediumMarginEnd sapUiSmallMarginBottom`
        )->tag( `Label`
            )->a( n = `text` v = label ).

    IF state IS INITIAL.
      tile->tag( `ObjectNumber`
          )->a( n = `number` v = value ).
    ELSE.
      tile->tag( `ObjectNumber`
          )->a( n = `number` v = value
          )->a( n = `state`  v = state ).
    ENDIF.

  ENDMETHOD.

  METHOD layouts_init.

    lot_layout = z2ui5_cl_utk_layo_manager=>factory(
        data     = REF #( t_point_row )
        control  = z2ui5_cl_utk_layo_manager=>m_table
        handle01 = zabaputil_cl_util_util_context=>rtti_get_classname_by_ref( me )
        handle02 = `LOTS`
        t_column = VALUE #( ( fname = `LOT`     text = `Inspection lot` )
                            ( fname = `BATCH`   text = `Batch` )
                            ( fname = `CREATED` text = `Created` )
                            ( fname = `COUNT`   text = `n` halign = `End` )
                            ( fname = `MEAN`    text = `Mean` halign = `End` )
                            ( fname = `RANGE`   text = `Min - Max` halign = `End` )
                            ( fname = `STDEV`   text = `s` halign = `End` )
                            ( fname = `RULES`   text = `Run rule` )
                            ( fname = `STATUS`  text = `Valuation` ) ) ).

  ENDMETHOD.

  METHOD source_get.

    IF source IS NOT BOUND.
      source = NEW zcerp_cl_qm_lot_source_live( ).
    ENDIF.
    result = source.

  ENDMETHOD.

  METHOD lots_load.

    DATA lt_lot_no TYPE string_table.

    CLEAR: mt_lot, mt_char, mt_result, t_master, has_chart.
    strip->clear( ).

    TRY.
        source_get( )->lots_read( EXPORTING filter   = VALUE #( plant    = COND #( WHEN plant IS NOT INITIAL
                                                                                   THEN VALUE #( ( sign = `I` option = `EQ` low = plant ) ) )
                                                                material = VALUE #( ( sign = `I` option = `EQ` low = material ) ) )
                                  IMPORTING lots     = mt_lot
                                            messages = DATA(lt_message) ).
        IF lt_message IS INITIAL AND mt_lot IS INITIAL.
          INSERT |No inspection lots for material { material }.| INTO TABLE lt_message.
        ENDIF.
        IF lt_message IS INITIAL.
          lt_lot_no = VALUE #( FOR ls_lot IN mt_lot ( ls_lot-lot ) ).
          source_get( )->results_read( EXPORTING lots     = lt_lot_no
                                       IMPORTING chars    = mt_char
                                                 results  = mt_result
                                                 messages = lt_message ).
        ENDIF.
        IF lt_message IS NOT INITIAL.
          strip->set_texts( val  = lt_message
                            type = `Error` ).
          RETURN.
        ENDIF.

        " a coded characteristic has no values to chart
        DELETE mt_char WHERE coded = abap_true.

        " the characteristics of the material, by their master
        LOOP AT mt_char INTO DATA(ls_char).
          IF NOT line_exists( t_master[ key = ls_char-master ] ).
            INSERT VALUE #( key  = ls_char-master
                            text = |{ ls_char-text } ({ ls_char-unit })| ) INTO TABLE t_master.
          ENDIF.
        ENDLOOP.
        IF NOT line_exists( t_master[ key = master ] ).
          master = VALUE #( t_master[ 1 ]-key OPTIONAL ).
        ENDIF.
        chart_show( ).

      CATCH cx_root INTO DATA(lx_error).
        strip->set( val  = lx_error->get_text( )
                    type = `Error` ).
    ENDTRY.

  ENDMETHOD.

  METHOD chart_show.

    has_chart = abap_false.
    READ TABLE mt_char INTO DATA(ls_char) WITH KEY master = master.
    IF sy-subrc <> 0.
      RETURN.
    ENDIF.

    DATA(lt_point) = zcerp_cl_qm_spc=>points( lots    = mt_lot
                                              chars   = mt_char
                                              results = mt_result
                                              master  = master ).
    IF lt_point IS INITIAL.
      strip->set( `Nothing has been measured for this characteristic yet.` ).
      RETURN.
    ENDIF.
    source_get( )->limits_read( EXPORTING plant    = plant
                                          material = material
                                          master   = master
                                IMPORTING limits   = DATA(ls_frozen)
                                          messages = DATA(lt_message) ).
    IF lt_message IS NOT INITIAL.
      strip->set_texts( val  = lt_message
                        type = `Error` ).
      RETURN.
    ENDIF.
    DATA(ls_stats) = zcerp_cl_qm_spc=>evaluate( EXPORTING char    = ls_char
                                                          chars   = mt_char
                                                          results = mt_result
                                                          frozen  = ls_frozen
                                                CHANGING  points  = lt_point ).
    ms_stats = ls_stats.
    charts_build( EXPORTING points  = lt_point
                            stats   = ls_stats
                            char    = ls_char
                            chars   = mt_char
                            results = mt_result
                  IMPORTING control = s_control
                            spread  = s_spread
                            schart  = s_schart ).
    is_frozen = ls_stats-frozen.
    limits_text = COND #( WHEN ls_stats-frozen = abap_true
                          THEN |Limits frozen on { zabaputil_cl_util_util_context=>conv_date_to_string( val    = ls_frozen-frozen_on
                                                                                                        format = `DD.MM.YYYY` ) } by { ls_frozen-frozen_by }|
                          ELSE |Limits calculated from { ls_stats-history } decided lots| ).
    t_point_row = point_rows( points   = lt_point
                              decimals = ls_char-decimals ).

    DATA(lv_dec) = ls_char-decimals + 1.
    chart_title = |{ material } - { ls_char-text }: target { zcerp_cl_qm_lot_app=>value_text( val      = ls_char-target
                                                                                              decimals = ls_char-decimals ) } { ls_char-unit }, | &&
                  |tolerance { zcerp_cl_qm_lot_app=>value_text( val      = ls_char-lower
                                                                decimals = ls_char-decimals ) } to { zcerp_cl_qm_lot_app=>value_text( val      = ls_char-upper
                                                                                                                                      decimals = ls_char-decimals ) }|.
    kpi_cp    = zcerp_cl_qm_lot_app=>value_text( val      = ls_stats-cp
                                                 decimals = 2 ).
    kpi_cpk   = zcerp_cl_qm_lot_app=>value_text( val      = ls_stats-cpk
                                                 decimals = 2 ).
    kpi_cpk_state = COND #( WHEN ls_stats-cpk >= '1.33' THEN `Success`
                            WHEN ls_stats-cpk >= 1 THEN `Warning`
                            ELSE `Error` ).
    kpi_mean  = zcerp_cl_qm_lot_app=>value_text( val      = ls_stats-mean
                                                 decimals = lv_dec ).
    kpi_sigma = zcerp_cl_qm_lot_app=>value_text( val      = ls_stats-sigma
                                                 decimals = lv_dec + 1 ).
    kpi_limits = |{ zcerp_cl_qm_lot_app=>value_text( val      = ls_stats-lcl
                                                     decimals = lv_dec ) } - { zcerp_cl_qm_lot_app=>value_text( val      = ls_stats-ucl
                                                                                                                decimals = lv_dec ) }|.
    kpi_out   = |{ ls_stats-out_count } of { lines( lt_point ) }|.
    kpi_out_state = COND #( WHEN ls_stats-out_count > 0 THEN `Error` ELSE `Success` ).
    kpi_rules = |{ ls_stats-rule_count } of { lines( lt_point ) }|.
    kpi_rules_state = COND #( WHEN ls_stats-rule_count > 0 THEN `Warning` ELSE `Success` ).
    kpi_s_limits = |{ zcerp_cl_qm_lot_app=>value_text( val      = ls_stats-s_lcl
                                                       decimals = lv_dec + 1 ) } - { zcerp_cl_qm_lot_app=>value_text( val      = ls_stats-s_ucl
                                                                                                                      decimals = lv_dec + 1 ) }|.
    has_chart = abap_true.
    IF ls_stats-out_count > 0 OR ls_stats-s_out_count > 0 OR ls_stats-rule_count > 0.
      strip->set( val  = |{ ls_stats-out_count } lot(s) outside the control limits, { ls_stats-s_out_count } with too much spread (s chart), | &&
                         |{ ls_stats-rule_count } with a run after Western Electric - check the process.|
                  type = `Warning` ).
    ENDIF.

  ENDMETHOD.

  METHOD limits_freeze.

    DATA(ls_limits) = VALUE zcerp_if_qm_lot_source=>ty_s_limits( plant    = plant
                                                                 material = material
                                                                 master   = master
                                                                 center   = ms_stats-center
                                                                 ucl      = ms_stats-ucl
                                                                 lcl      = ms_stats-lcl
                                                                 s_center = ms_stats-s_center
                                                                 s_ucl    = ms_stats-s_ucl
                                                                 s_lcl    = ms_stats-s_lcl ).
    source_get( )->limits_save( EXPORTING limits   = ls_limits
                                IMPORTING messages = DATA(lt_message)
                                          is_error = DATA(lv_error) ).
    chart_show( ).
    strip->set_texts( val  = lt_message
                      type = COND string( WHEN lv_error = abap_true THEN `Error` ELSE `Success` ) ).

  ENDMETHOD.

  METHOD limits_release.

    source_get( )->limits_delete( EXPORTING plant    = plant
                                            material = material
                                            master   = master
                                  IMPORTING messages = DATA(lt_message)
                                            is_error = DATA(lv_error) ).
    chart_show( ).
    strip->set_texts( val  = lt_message
                      type = COND string( WHEN lv_error = abap_true THEN `Error` ELSE `Success` ) ).

  ENDMETHOD.

  METHOD point_rows.

    LOOP AT points INTO DATA(ls_point).
      INSERT VALUE #( lot     = ls_point-lot
                      batch   = ls_point-batch
                      created = zabaputil_cl_util_util_context=>conv_date_to_string( val    = ls_point-created_on
                                                                                     format = `DD.MM.YYYY` )
                      count   = |{ ls_point-count }|
                      mean    = zcerp_cl_qm_lot_app=>value_text( val      = ls_point-mean
                                                                 decimals = decimals + 1 )
                      range   = |{ zcerp_cl_qm_lot_app=>value_text( val      = ls_point-minimum
                                                                    decimals = decimals ) } - { zcerp_cl_qm_lot_app=>value_text( val      = ls_point-maximum
                                                                                                                                 decimals = decimals ) }|
                      stdev   = COND #( WHEN ls_point-count > 1
                                        THEN zcerp_cl_qm_lot_app=>value_text( val      = ls_point-stdev
                                                                              decimals = decimals + 1 ) )
                      rules   = ls_point-rules
                      status  = VALUE #( text  = COND #( WHEN ls_point-out_of_ctl = abap_true THEN `outside the control limits`
                                                         WHEN ls_point-out_of_tol = abap_true THEN `single value outside the tolerance`
                                                         WHEN ls_point-out_of_s = abap_true THEN `spread outside the s chart`
                                                         WHEN ls_point-rules IS NOT INITIAL THEN |run after rule { ls_point-rules }|
                                                         WHEN ls_point-decided = abap_false THEN `in control, open`
                                                         ELSE `in control` )
                                         state = COND #( WHEN ls_point-out_of_ctl = abap_true OR ls_point-out_of_tol = abap_true THEN `Error`
                                                         WHEN ls_point-out_of_s = abap_true OR ls_point-rules IS NOT INITIAL
                                                           OR ls_point-decided = abap_false THEN `Warning`
                                                         ELSE `Success` ) ) ) INTO TABLE result.
    ENDLOOP.

  ENDMETHOD.

  METHOD charts_build.

    DATA lt_label TYPE string_table.
    DATA lt_mean  TYPE z2ui5_cl_cci_chartjs_cfg=>ty_t_value.
    DATA lt_lists TYPE z2ui5_cl_cci_chartjs_cfg=>ty_t_value_list.
    DATA lt_value TYPE z2ui5_cl_cci_chartjs_cfg=>ty_t_value.
    DATA lt_stdev TYPE z2ui5_cl_cci_chartjs_cfg=>ty_t_value.

    CLEAR: control, spread, schart.

    LOOP AT points INTO DATA(ls_point).
      INSERT ls_point-batch INTO TABLE lt_label.
      INSERT ls_point-mean INTO TABLE lt_mean.
      INSERT ls_point-stdev INTO TABLE lt_stdev.
      CLEAR lt_value.
      READ TABLE chars INTO DATA(ls_char) WITH KEY lot = ls_point-lot master = char-master.
      IF sy-subrc = 0.
        LOOP AT results INTO DATA(ls_result) WHERE lot = ls_point-lot AND char = ls_char-char.
          INSERT ls_result-value INTO TABLE lt_value.
        ENDLOOP.
      ENDIF.
      INSERT lt_value INTO TABLE lt_lists.
    ENDLOOP.

    control = z2ui5_cl_cci_chartjs_cfg=>control_chart( labels = lt_label
                                                        values = lt_mean
                                                        limits = VALUE #( center = stats-center
                                                                          ucl    = stats-ucl
                                                                          lcl    = stats-lcl )
                                                        label  = |Mean { char-text } ({ char-unit })| ).
    " a mean inside the limits that breaks a run rule: orange
    READ TABLE control-data-datasets ASSIGNING FIELD-SYMBOL(<ls_dataset>) INDEX 1.
    IF sy-subrc = 0.
      LOOP AT points INTO ls_point WHERE rules IS NOT INITIAL AND out_of_ctl = abap_false.
        DATA(lv_index) = sy-tabix.
        IF lv_index <= lines( <ls_dataset>-point_background_color_t ).
          <ls_dataset>-point_background_color_t[ lv_index ] = c_rule_color.
          <ls_dataset>-point_border_color_t[ lv_index ]     = c_rule_color.
        ENDIF.
      ENDLOOP.
    ENDIF.
    schart = z2ui5_cl_cci_chartjs_cfg=>control_chart( labels = lt_label
                                                       values = lt_stdev
                                                       limits = VALUE #( center = stats-s_center
                                                                         ucl    = stats-s_ucl
                                                                         lcl    = stats-s_lcl )
                                                       label  = |Standard deviation { char-text } ({ char-unit })|
                                                       color  = `#6c32a9` ).
    limits_show( EXPORTING center   = stats-center
                           ucl      = stats-ucl
                           lcl      = stats-lcl
                           decimals = char-decimals + 1
                 CHANGING  chart    = control ).
    limits_show( EXPORTING center   = stats-s_center
                           ucl      = stats-s_ucl
                           lcl      = stats-s_lcl
                           decimals = char-decimals + 2
                 CHANGING  chart    = schart ).
    spread = z2ui5_cl_cci_chartjs_cfg=>box_plot( labels = lt_label
                                                 series = VALUE #( ( label = |{ char-text } ({ char-unit })|
                                                                     color = `#0a6ed1`
                                                                     lists = lt_lists ) ) ).

  ENDMETHOD.

  METHOD limits_show.

    IF ucl <= lcl.
      RETURN.
    ENDIF.
    chart-options-plugins-annotation-annotations-shape1-label-content =
      |CL { zcerp_cl_qm_lot_app=>value_text( val = center decimals = decimals ) }|.
    chart-options-plugins-annotation-annotations-shape2-label-content =
      |UCL { zcerp_cl_qm_lot_app=>value_text( val = ucl decimals = decimals ) }|.
    chart-options-plugins-annotation-annotations-shape3-label-content =
      |LCL { zcerp_cl_qm_lot_app=>value_text( val = lcl decimals = decimals ) }|.
    DATA(lv_margin) = CONV zcerp_if_qm_lot_source=>ty_value( ( ucl - lcl ) / 6 ).
    " a standard deviation is never below zero
    chart-options-scales-y-suggested_min = z2ui5_cl_cci_chartjs_cfg=>number( COND #( WHEN lcl >= 0 AND lcl - lv_margin < 0
                                                                                     THEN 0
                                                                                     ELSE lcl - lv_margin ) ).
    chart-options-scales-y-suggested_max = z2ui5_cl_cci_chartjs_cfg=>number( ucl + lv_margin ).

  ENDMETHOD.

ENDCLASS.
