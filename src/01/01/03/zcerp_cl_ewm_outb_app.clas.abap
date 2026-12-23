"! <p class="shorttext synchronized" lang="en">Outbound monitor - the app</p>
"!
"! Start with: <em>?app_start=zcerp_cl_ewm_outb_app</em>
"! (with <em>&source=demo</em> for the sample warehouse W100, without a
"! system, and <em>&lgnum=...</em> for another warehouse)
"!
"! The outbound deliveries of a warehouse by their progress, for the shift
"! supervisor at the desk: a board (z2ui5_cl_cci_kanban, read only) with
"! one column per stage - open, in picking, picked, loaded, goods issue
"! posted - and a card per delivery. Above it a funnel
"! (z2ui5_cl_cci_chartjs_cfg=>funnel) of how many deliveries reached at
"! least a stage, and a bar per wave (stacked_bar) split by stage. A tap
"! on a card shows the items and the warehouse tasks of the delivery, the
"! open ones first. The app only reads. The screen is German, the code
"! English.
"!
"! The deliveries come from a <em>zcerp_if_ewm_outb_source</em>:
"! zcerp_cl_ewm_outb_source_live, which reads through business-api. With
"! <em>source=demo</em> business-api answers with its mock
"! (zcerp_cl_99_app, the common entry, in every roundtrip).
CLASS zcerp_cl_ewm_outb_app DEFINITION
  INHERITING FROM zcerp_cl_99_app
  PUBLIC
  FINAL
  CREATE PUBLIC.

  PUBLIC SECTION.

    " The stages of a delivery, in the order they are reached
    CONSTANTS:
      BEGIN OF c_stage,
        open    TYPE string VALUE `OPEN`,
        picking TYPE string VALUE `PICKING`,
        picked  TYPE string VALUE `PICKED`,
        loaded  TYPE string VALUE `LOADED`,
        posted  TYPE string VALUE `POSTED`,
      END OF c_stage.

    " ONLY bound data here - PUBLIC attributes are serialized every roundtrip
    DATA warehouse    TYPE string.
    DATA t_column     TYPE z2ui5_cl_cci_kanban=>ty_t_column.
    DATA t_card       TYPE z2ui5_cl_cci_kanban=>ty_t_card.
    DATA s_funnel     TYPE z2ui5_cl_cci_chartjs=>ty_chart.
    DATA s_waves      TYPE z2ui5_cl_cci_chartjs=>ty_chart.
    " the delivery tapped
    DATA has_detail   TYPE abap_bool.
    DATA detail_title TYPE string.
    DATA detail_text  TYPE string.
    DATA t_item       TYPE zcerp_if_ewm_outb_source=>ty_t_item.
    DATA t_task       TYPE zcerp_if_ewm_outb_source=>ty_t_task.

    "! The stages in the order they are reached
    CLASS-METHODS stages
      RETURNING
        VALUE(result) TYPE string_table.

    "! The German title of a stage
    CLASS-METHODS stage_title
      IMPORTING
        stage         TYPE string
      RETURNING
        VALUE(result) TYPE string.

    "! The stage of a delivery: posted when the goods issue is, loaded when
    "! the loading is started, picked when the picking is completed, in
    "! picking when it is started or there are warehouse tasks, else open
    CLASS-METHODS stage_of
      IMPORTING
        delivery      TYPE zcerp_if_ewm_outb_source=>ty_s_delivery
      RETURNING
        VALUE(result) TYPE string.

    "! The steps of the funnel: how many deliveries reached at least a stage
    CLASS-METHODS funnel_steps
      IMPORTING
        deliveries    TYPE zcerp_if_ewm_outb_source=>ty_t_delivery
      RETURNING
        VALUE(result) TYPE z2ui5_cl_cci_chartjs_cfg=>ty_t_category.

    "! One bar per wave - the deliveries without a wave last - and one part
    "! per stage: how many deliveries of the wave are in it
    CLASS-METHODS wave_chart
      IMPORTING
        deliveries    TYPE zcerp_if_ewm_outb_source=>ty_t_delivery
      RETURNING
        VALUE(result) TYPE z2ui5_cl_cci_chartjs=>ty_chart.

    "! One card per delivery, in the column of its stage
    CLASS-METHODS cards_map
      IMPORTING
        deliveries    TYPE zcerp_if_ewm_outb_source=>ty_t_delivery
      RETURNING
        VALUE(result) TYPE z2ui5_cl_cci_kanban=>ty_t_card.

    "! The columns with the number of open warehouse tasks below the title
    CLASS-METHODS columns_build
      IMPORTING
        deliveries    TYPE zcerp_if_ewm_outb_source=>ty_t_delivery
      RETURNING
        VALUE(result) TYPE z2ui5_cl_cci_kanban=>ty_t_column.

  PROTECTED SECTION.
    METHODS app_main REDEFINITION.
    DATA client       TYPE REF TO z2ui5_if_client.
    DATA source       TYPE REF TO zcerp_if_ewm_outb_source.
    " the deliveries as read
    DATA t_delivery   TYPE zcerp_if_ewm_outb_source=>ty_t_delivery.

    METHODS view_display.
    METHODS on_event.
    METHODS board_load.
    METHODS detail_show
      IMPORTING
        delivery TYPE string.
    METHODS source_get
      RETURNING
        VALUE(result) TYPE REF TO zcerp_if_ewm_outb_source.

  PRIVATE SECTION.

    " `task` or `tasks`
    CLASS-METHODS tasks_word
      IMPORTING
        count         TYPE i
      RETURNING
        VALUE(result) TYPE string.

    CLASS-METHODS stage_color
      IMPORTING
        stage         TYPE string
      RETURNING
        VALUE(result) TYPE string.

ENDCLASS.


CLASS zcerp_cl_ewm_outb_app IMPLEMENTATION.

  METHOD app_main.

    me->client = client.

    IF client->check_on_init( ).
      warehouse = to_upper( client->get_start_param( `lgnum` ) ).
      IF warehouse IS INITIAL.
        warehouse = user_default( `/SCWM/LGN` ).
      ENDIF.
      IF warehouse IS NOT INITIAL.
        board_load( ).
      ELSE.
        strip->set( `Please enter a warehouse number and read the outbound deliveries.` ).
      ENDIF.
      view_display( ).
    ELSEIF client->check_on_navigated( ).
      view_display( ).
    ELSEIF client->check_on_event( ).
      on_event( ).
    ENDIF.

  ENDMETHOD.

  METHOD view_display.

    DATA(view) = z2ui5_cl_ui5_view_builder=>factory( ).

    DATA(root) = view->ele( n  = `View`
                            ns = `mvc`
        )->a( n = `xmlns`
              v = `sap.m`
        )->a( n = `xmlns:core` v = `sap.ui.core`
        )->a( n = `xmlns:mvc`
          v = `sap.ui.core.mvc` ).

    z2ui5_cl_cci=>xmlns( root ).

    DATA(page) = root->a( n = `displayBlock`
                          v = `true`
        )->a( n = `height`
              v = `100%`

        )->ele( `Page`
            )->a( n = `class` v = `erpPage erpWork` ).
    zcerp_cl_99_showcase=>toolbar( page = page title = `AI ERP Showcase` icon = `sap-icon://factory`
        back = COND #( WHEN client->check_app_prev_stack( ) = abap_true THEN client->_event_nav_app_leave( ) ) ).

    DATA(box) = zcerp_cl_99_showcase=>workspace( page = page app = `ZCERP_CL_EWM_OUTB_APP`
        title = `Goods issue` ).

    box->ele( `HBox`
        )->a( n = `alignItems`
              v = `End`
        )->a( n = `wrap`
              v = `Wrap`
        )->ele( `VBox`
            )->a( n = `class`
                  v = `sapUiSmallMarginEnd`
            )->tag( `Label`
                )->a( n = `text`
                      v = `Warehouse number`
                )->a( n = `labelFor`
                      v = `warehouse`
            )->tag( `Input`
                )->a( n = `id`
                      v = `warehouse`
                )->a( n = `value`
                      v = client->_bind( warehouse )
                )->a( n = `width`
                      v = `6rem`
        )->end(
        )->tag( `Button`
            )->a( n = `text`
                  v = `Read`
            )->a( n = `icon`
                  v = `sap-icon://refresh`
            )->a( n = `type`
                  v = `Emphasized`
            )->a( n = `press`
                  v = client->_event( `LOAD` ) ).

    strip->set_output( client      = client
                       view        = box
                       style_class = `sapUiSmallMarginTop` ).

    DATA(charts) = box->ele( `HBox`
        )->a( n = `wrap`
              v = `Wrap`
        )->a( n = `class`
              v = `sapUiSmallMarginTop erpCharts` ).

    z2ui5_cl_cci_chartjs=>render(
        view    = charts->ele( `VBox`
                      )->a( n = `class`
                            v = `sapUiMediumMarginEnd`
                      )->tag( `Title`
                          )->a( n = `text`
                                v = `Deliveries by stage`
                          )->a( n = `level`
                                v = `H4` )
        config  = client->_bind( val          = s_funnel
                                 omit_initial = abap_true )
        plugins = |{ z2ui5_cl_cci_chartjs=>cs_plugin-funnel },{ z2ui5_cl_cci_chartjs=>cs_plugin-datalabels }|
        width   = `560px`
        height  = `260px` ).

    z2ui5_cl_cci_chartjs=>render(
        view   = charts->ele( `VBox`
                     )->tag( `Title`
                         )->a( n = `text`
                               v = `Waves by progress`
                         )->a( n = `level`
                               v = `H4` )
        config = client->_bind( val          = s_waves
                                omit_initial = abap_true )
        width  = `560px`
        height = `260px` ).

    box->tag( `Text`
        )->a( n = `text`
              v = `Tap a card: items and warehouse tasks of the delivery. The board only shows - posting is done on the handheld.`
        )->a( n = `class`
              v = `sapUiSmallMarginTop sapUiTinyMarginBottom` ).

    z2ui5_cl_cci_kanban=>render(
        view        = box
        columns     = client->_bind( t_column )
        cards       = client->_bind( t_card )
        editable    = `false`
        columnwidth = `14rem`
        height      = `380px`
        cardpress   = client->_event( val = `CARD`
                                      arg = `${$parameters>/key}` ) ).

    DATA(detail) = box->ele( `VBox`
        )->a( n = `visible`
              v = client->_bind( has_detail )
        )->a( n = `class`
              v = `sapUiSmallMarginTop` ).

    detail->tag( `Title`
        )->a( n = `text`
              v = client->_bind( detail_title )
        )->a( n = `level`
              v = `H4` ).
    detail->tag( `Text`
        )->a( n = `text`
              v = client->_bind( detail_text ) ).

    DATA(tables) = detail->ele( `HBox`
        )->a( n = `wrap`
              v = `Wrap` ).

    tables->ele( `Table`
        )->a( n = `items`
              v = client->_bind( t_item )
        )->a( n = `width`
              v = `30rem`
        )->a( n = `headerText`
              v = `Items`
        )->a( n = `class`
              v = `sapUiTinyMarginTop sapUiMediumMarginEnd`
        )->ele( `columns`
            )->ele( `Column`
                )->a( n = `width`
                      v = `4rem`
                )->tag( `Text`
                    )->a( n = `text`
                          v = `Item`
            )->end(
            )->ele( `Column`
                )->tag( `Text`
                    )->a( n = `text`
                          v = `Product`
            )->end(
            )->ele( `Column`
                )->tag( `Text`
                    )->a( n = `text`
                          v = `Batch`
            )->end(
            )->ele( `Column`
                )->a( n = `hAlign`
                      v = `End`
                )->tag( `Text`
                    )->a( n = `text`
                          v = `Quantity`
            )->end(
        )->end(
        )->ele( `items`
            )->ele( `ColumnListItem`
                )->ele( `cells`
                    )->tag( `Text`
                        )->a( n = `text`
                              v = `{ITEM}`
                    )->tag( `Text`
                        )->a( n = `text`
                              v = `{PRODUCT}`
                    )->tag( `Text`
                        )->a( n = `text`
                              v = `{BATCH}`
                    )->tag( `Text`
                        )->a( n = `text`
                              v = `{QUANTITY} {UNIT}` ).

    tables->ele( `Table`
        )->a( n = `items`
              v = client->_bind( t_task )
        )->a( n = `width`
              v = `44rem`
        )->a( n = `headerText`
              v = `Warehouse tasks`
        )->a( n = `noDataText`
              v = `No warehouse tasks`
        )->a( n = `class`
              v = `sapUiTinyMarginTop`
        )->ele( `columns`
            )->ele( `Column`
                )->tag( `Text`
                    )->a( n = `text`
                          v = `Task`
            )->end(
            )->ele( `Column`
                )->a( n = `width`
                      v = `6rem`
                )->tag( `Text`
                    )->a( n = `text`
                          v = `Status`
            )->end(
            )->ele( `Column`
                )->tag( `Text`
                    )->a( n = `text`
                          v = `From`
            )->end(
            )->ele( `Column`
                )->tag( `Text`
                    )->a( n = `text`
                          v = `To`
            )->end(
            )->ele( `Column`
                )->a( n = `hAlign`
                      v = `End`
                )->tag( `Text`
                    )->a( n = `text`
                          v = `Quantity`
            )->end(
            )->ele( `Column`
                )->tag( `Text`
                    )->a( n = `text`
                          v = `Wave`
            )->end(
        )->end(
        )->ele( `items`
            )->ele( `ColumnListItem`
                )->ele( `cells`
                    )->tag( `Text`
                        )->a( n = `text`
                              v = `{TASK}`
                    )->tag( `ObjectStatus`
                        )->a( n = `text`
                              v = `{= ${IS_OPEN} ? 'open' : 'confirmed' }`
                        )->a( n = `state`
                              v = `{= ${IS_OPEN} ? 'Warning' : 'Success' }`
                    )->tag( `Text`
                        )->a( n = `text`
                              v = `{SOURCE_BIN}`
                    )->tag( `Text`
                        )->a( n = `text`
                              v = `{DEST_BIN} {DEST_HU}`
                    )->tag( `Text`
                        )->a( n = `text`
                              v = `{QUANTITY} {UNIT}`
                    )->tag( `Text`
                        )->a( n = `text`
                              v = `{WAVE}` ).

    client->view_display( view->stringify( ) ).

  ENDMETHOD.

  METHOD on_event.

    CASE client->get_event( ).
      WHEN `LOAD`.
        strip->clear( ).
        has_detail = abap_false.
        board_load( ).
      WHEN `CARD`.
        detail_show( client->get_event_arg( ) ).
    ENDCASE.

  ENDMETHOD.

  METHOD board_load.

    DATA lt_message TYPE string_table.

    CLEAR: t_delivery, t_card.
    warehouse = to_upper( condense( warehouse ) ).
    TRY.
        source_get( )->deliveries_read( EXPORTING warehouse  = warehouse
                                        IMPORTING deliveries = t_delivery
                                                  messages   = lt_message ).
        IF lt_message IS NOT INITIAL.
          strip->set_texts( val  = lt_message
                            type = COND string( WHEN t_delivery IS INITIAL THEN `Error` ELSE `Warning` ) ).
        ENDIF.
      CATCH cx_root INTO DATA(lx_error).
        strip->set( val  = lx_error->get_text( )
                    type = `Error` ).
    ENDTRY.

    " the folding of the columns stays as the user left it
    DATA(lt_column) = columns_build( t_delivery ).
    LOOP AT lt_column ASSIGNING FIELD-SYMBOL(<ls_column>).
      READ TABLE t_column INTO DATA(ls_before) WITH KEY key = <ls_column>-key.
      IF sy-subrc = 0.
        <ls_column>-collapsed = ls_before-collapsed.
      ENDIF.
    ENDLOOP.
    t_column = lt_column.
    t_card   = cards_map( t_delivery ).
    s_funnel = z2ui5_cl_cci_chartjs_cfg=>funnel( funnel_steps( t_delivery ) ).
    s_waves  = wave_chart( t_delivery ).

  ENDMETHOD.

  METHOD detail_show.

    DATA lt_message TYPE string_table.

    DATA(ls_delivery) = VALUE #( t_delivery[ delivery = delivery ] OPTIONAL ).
    IF ls_delivery IS INITIAL.
      RETURN.
    ENDIF.

    CLEAR: t_item, t_task.
    TRY.
        source_get( )->details_read( EXPORTING warehouse = warehouse
                                               delivery  = delivery
                                     IMPORTING items     = t_item
                                               tasks     = t_task
                                               messages  = lt_message ).
        IF lt_message IS NOT INITIAL.
          strip->set_texts( val  = lt_message
                            type = `Error` ).
        ENDIF.
      CATCH cx_root INTO DATA(lx_error).
        strip->set( val  = lx_error->get_text( )
                    type = `Error` ).
    ENDTRY.

    has_detail   = abap_true.
    detail_title = |Delivery { ls_delivery-delivery } - { stage_title( stage_of( ls_delivery ) ) }|.
    detail_text  = |{ lines( t_item ) } { COND #( WHEN lines( t_item ) = 1 THEN `Item` ELSE `Items` ) }, | &&
                   |{ ls_delivery-tasks } warehouse tasks, { ls_delivery-open_tasks } of them open|.
    IF ls_delivery-wave IS NOT INITIAL.
      detail_text = |{ detail_text }, wave { ls_delivery-wave }|.
    ENDIF.
    detail_text = |{ detail_text }.|.

  ENDMETHOD.

  METHOD source_get.

    IF source IS NOT BOUND.
      source = NEW zcerp_cl_ewm_outb_source_live( ).
    ENDIF.
    result = source.

  ENDMETHOD.

  METHOD stages.

    result = VALUE #( ( c_stage-open ) ( c_stage-picking ) ( c_stage-picked ) ( c_stage-loaded ) ( c_stage-posted ) ).

  ENDMETHOD.

  METHOD stage_title.

    result = SWITCH #( stage
                       WHEN c_stage-open    THEN `Open`
                       WHEN c_stage-picking THEN `In picking`
                       WHEN c_stage-picked  THEN `Picked`
                       WHEN c_stage-loaded  THEN `Loaded`
                       WHEN c_stage-posted  THEN `Goods issue posted` ).

  ENDMETHOD.

  METHOD tasks_word.

    result = COND #( WHEN count = 1 THEN `task` ELSE `tasks` ).

  ENDMETHOD.

  METHOD stage_color.

    result = SWITCH #( stage
                       WHEN c_stage-open    THEN `#8396a8`
                       WHEN c_stage-picking THEN `#e9730c`
                       WHEN c_stage-picked  THEN `#0a6ed1`
                       WHEN c_stage-loaded  THEN `#5899da`
                       WHEN c_stage-posted  THEN `#107e3e` ).

  ENDMETHOD.

  METHOD stage_of.

    IF delivery-goods_issue = zcerp_if_ewm_outb_source=>c_status-completed.
      result = c_stage-posted.
    ELSEIF delivery-loading = zcerp_if_ewm_outb_source=>c_status-partly
        OR delivery-loading = zcerp_if_ewm_outb_source=>c_status-completed.
      result = c_stage-loaded.
    ELSEIF delivery-picking = zcerp_if_ewm_outb_source=>c_status-completed.
      result = c_stage-picked.
    ELSEIF delivery-picking = zcerp_if_ewm_outb_source=>c_status-partly OR delivery-tasks > 0.
      result = c_stage-picking.
    ELSE.
      result = c_stage-open.
    ENDIF.

  ENDMETHOD.

  METHOD funnel_steps.

    DATA(lt_stage) = stages( ).
    LOOP AT lt_stage INTO DATA(lv_stage).
      DATA(lv_index) = sy-tabix.
      DATA(lv_count) = 0.
      LOOP AT deliveries INTO DATA(ls_delivery).
        DATA(lv_reached) = line_index( lt_stage[ table_line = stage_of( ls_delivery ) ] ).
        IF lv_reached >= lv_index.
          lv_count = lv_count + 1.
        ENDIF.
      ENDLOOP.
      " short: the funnel writes count and share into a narrow step
      INSERT VALUE #( label = SWITCH #( lv_index
                                        WHEN 1 THEN `All`
                                        WHEN 2 THEN `In process`
                                        WHEN 3 THEN `Picked`
                                        WHEN 4 THEN `Loaded`
                                        ELSE        `Posted` )
                      value = lv_count
                      color = stage_color( lv_stage ) ) INTO TABLE result.
    ENDLOOP.

  ENDMETHOD.

  METHOD wave_chart.

    DATA lt_wave   TYPE string_table.
    DATA lt_label  TYPE string_table.
    DATA lt_series TYPE z2ui5_cl_cci_chartjs_cfg=>ty_t_series.

    LOOP AT deliveries INTO DATA(ls_delivery) WHERE wave IS NOT INITIAL.
      IF NOT line_exists( lt_wave[ table_line = ls_delivery-wave ] ).
        INSERT ls_delivery-wave INTO TABLE lt_wave.
      ENDIF.
    ENDLOOP.
    SORT lt_wave.
    IF line_exists( deliveries[ wave = `` ] ).
      INSERT `` INTO TABLE lt_wave.
    ENDIF.
    LOOP AT lt_wave INTO DATA(lv_wave).
      INSERT COND #( WHEN lv_wave IS INITIAL THEN `without wave` ELSE |Wave { lv_wave }| ) INTO TABLE lt_label.
    ENDLOOP.

    LOOP AT stages( ) INTO DATA(lv_stage).
      DATA(ls_series) = VALUE z2ui5_cl_cci_chartjs_cfg=>ty_s_series( label = stage_title( lv_stage )
                                                                    color = stage_color( lv_stage ) ).
      LOOP AT lt_wave INTO lv_wave.
        DATA(lv_count) = 0.
        LOOP AT deliveries INTO ls_delivery WHERE wave = lv_wave.
          IF stage_of( ls_delivery ) = lv_stage.
            lv_count = lv_count + 1.
          ENDIF.
        ENDLOOP.
        INSERT CONV z2ui5_cl_cci_chartjs_cfg=>ty_value( lv_count ) INTO TABLE ls_series-values.
      ENDLOOP.
      INSERT ls_series INTO TABLE lt_series.
    ENDLOOP.

    result = z2ui5_cl_cci_chartjs_cfg=>stacked_bar( labels     = lt_label
                                                   series     = lt_series
                                                   horizontal = abap_true ).

  ENDMETHOD.

  METHOD cards_map.

    LOOP AT deliveries INTO DATA(ls_delivery).
      DATA(lv_stage) = stage_of( ls_delivery ).
      DATA(lt_tag) = VALUE string_table( ).
      IF ls_delivery-wave IS NOT INITIAL.
        INSERT |Wave { ls_delivery-wave }| INTO TABLE lt_tag.
      ENDIF.
      IF ls_delivery-loading = zcerp_if_ewm_outb_source=>c_status-partly.
        INSERT `partially loaded` INTO TABLE lt_tag.
      ENDIF.
      INSERT VALUE #( key      = ls_delivery-delivery
                      column   = lv_stage
                      title    = |Delivery { ls_delivery-delivery }|
                      subtitle = COND #( WHEN ls_delivery-items = 1 THEN `1 item` ELSE |{ ls_delivery-items } items| )
                      info     = COND #( WHEN ls_delivery-open_tasks > 0
                                         THEN |{ ls_delivery-open_tasks } of { ls_delivery-tasks } { tasks_word( ls_delivery-tasks ) } open|
                                         WHEN ls_delivery-tasks > 0
                                         THEN |{ ls_delivery-tasks } { tasks_word( ls_delivery-tasks ) } confirmed|
                                         ELSE `no warehouse tasks` )
                      state    = SWITCH #( lv_stage
                                           WHEN c_stage-posted  THEN z2ui5_cl_cci_kanban=>cs_state-success
                                           WHEN c_stage-picking THEN z2ui5_cl_cci_kanban=>cs_state-warning
                                           WHEN c_stage-open    THEN z2ui5_cl_cci_kanban=>cs_state-none
                                           ELSE z2ui5_cl_cci_kanban=>cs_state-information )
                      tags     = concat_lines_of( table = lt_tag
                                                  sep   = `,` )
                      disabled = abap_true ) INTO TABLE result.
    ENDLOOP.

  ENDMETHOD.

  METHOD columns_build.

    LOOP AT stages( ) INTO DATA(lv_stage).
      DATA(lv_count) = 0.
      DATA(lv_open)  = 0.
      LOOP AT deliveries INTO DATA(ls_delivery).
        IF stage_of( ls_delivery ) = lv_stage.
          lv_count = lv_count + 1.
          lv_open  = lv_open + ls_delivery-open_tasks.
        ENDIF.
      ENDLOOP.
      INSERT VALUE #( key       = lv_stage
                      title     = stage_title( lv_stage )
                      info      = COND #( WHEN lv_open > 0 THEN |{ lv_count } { COND #( WHEN lv_count = 1 THEN `delivery` ELSE `deliveries` ) }, | &&
                                                               |{ lv_open } { tasks_word( lv_open ) } open|
                                          WHEN lv_count = 1 THEN `1 delivery`
                                          ELSE |{ lv_count } deliveries| )
                      state     = SWITCH #( lv_stage
                                            WHEN c_stage-posted  THEN z2ui5_cl_cci_kanban=>cs_state-success
                                            WHEN c_stage-picking THEN z2ui5_cl_cci_kanban=>cs_state-warning
                                            ELSE z2ui5_cl_cci_kanban=>cs_state-information )
                      color     = stage_color( lv_stage ) ) INTO TABLE result.
    ENDLOOP.

  ENDMETHOD.

ENDCLASS.
