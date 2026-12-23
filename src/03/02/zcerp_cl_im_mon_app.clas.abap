"! <p class="shorttext synchronized" lang="en">Stock monitor - the app</p>
"!
"! Start with: <em>?app_start=zcerp_cl_im_mon_app</em>
"! (with <em>&source=demo</em> for the sample stock, without a system, and
"! <em>&plant=...&location=...</em> to start with them)
"!
"! One storage location at a glance, like the IM monitor: the key figures
"! (materials with stock, the value of the stock, of the quality
"! inspection stock and of the blocked stock, the receipts and issues of
"! the days chosen), the stock per material and batch in a grid with its
"! value and the sum (z2ui5_cl_cci_data_grid), the value per stock type
"! of the largest materials as stacked bars, the share of every material
"! in the value as a Pareto chart (ABC), the receipts and issues per day
"! as bars (z2ui5_cl_cci_chartjs) and the movements themselves, the
"! newest first. The app refreshes itself every minute while
"! "Refresh automatically" is on. The screen and the code are English.
"!
"! The data come from a <em>zcerp_if_im_mon_source</em>:
"! zcerp_cl_im_mon_source_live, which reads through business-api. With
"! <em>source=demo</em> business-api answers with its mock - storage
"! location 0001 of plant 1000.
CLASS zcerp_cl_im_mon_app DEFINITION
  INHERITING FROM zcerp_cl_99_app
  PUBLIC
  FINAL
  CREATE PUBLIC.

  PUBLIC SECTION.

    "! The refresh, in milliseconds
    CONSTANTS c_refresh_ms TYPE i VALUE 60000.
    "! The materials of the stacked bars
    CONSTANTS c_top TYPE i VALUE 8.

    " ONLY bound data here - PUBLIC attributes are serialized every roundtrip
    TYPES ty_quantity TYPE zcerp_if_im_mon_source=>ty_quantity.
    TYPES ty_amount TYPE p LENGTH 15 DECIMALS 2.
    TYPES:
      "! A row of the stock grid
      BEGIN OF ty_s_stock_row,
        material     TYPE string,
        description  TYPE string,
        batch        TYPE string,
        unrestricted TYPE ty_quantity,
        inspection   TYPE ty_quantity,
        blocked      TYPE ty_quantity,
        unit         TYPE string,
        price        TYPE ty_amount,
        value        TYPE ty_amount,
        currency     TYPE string,
      END OF ty_s_stock_row,
      "! A row of the movements
      BEGIN OF ty_s_move_row,
        posted   TYPE string,
        document TYPE string,
        movement TYPE string,
        " the material and its short text
        material TYPE z2ui5_cl_utk_layo_builder=>ty_s_cell_objident,
        batch    TYPE string,
        " its state - Success: in, Error: out, None: a change of the stock type
        quantity TYPE z2ui5_cl_utk_layo_builder=>ty_s_cell_objnumber,
        user     TYPE string,
      END OF ty_s_move_row,
      "! The key figures
      BEGIN OF ty_s_kpi,
        materials   TYPE i,
        value       TYPE ty_amount,
        inspection  TYPE ty_amount,
        blocked     TYPE ty_amount,
        currency    TYPE string,
        receipts    TYPE i,
        issues      TYPE i,
        stock_types TYPE i,
      END OF ty_s_kpi,
      BEGIN OF ty_s_key,
        key  TYPE string,
        text TYPE string,
      END OF ty_s_key.
    TYPES ty_t_stock_row TYPE STANDARD TABLE OF ty_s_stock_row WITH EMPTY KEY.
    TYPES ty_t_move_row TYPE STANDARD TABLE OF ty_s_move_row WITH EMPTY KEY.
    TYPES ty_t_key TYPE STANDARD TABLE OF ty_s_key WITH EMPTY KEY.

    " what is watched
    DATA plant        TYPE string.
    DATA location     TYPE string.
    DATA t_location   TYPE ty_t_key.
    DATA days         TYPE string VALUE `14`.
    DATA t_days       TYPE ty_t_key.
    DATA auto_refresh TYPE abap_bool VALUE abap_true.
    DATA refreshed    TYPE string.

    " the key figures, as shown
    DATA kpi_materials TYPE string.
    DATA kpi_value     TYPE string.
    DATA kpi_q         TYPE string.
    DATA kpi_q_state   TYPE string VALUE `None`.
    DATA kpi_blocked   TYPE string.
    DATA kpi_blocked_state TYPE string VALUE `None`.
    DATA kpi_in        TYPE string.
    DATA kpi_out       TYPE string.

    " the stock
    DATA t_column    TYPE z2ui5_cl_cci_data_grid=>ty_t_column.
    DATA t_stock_row TYPE ty_t_stock_row.

    " the charts
    DATA s_value  TYPE z2ui5_cl_cci_chartjs=>ty_chart.
    DATA s_abc    TYPE z2ui5_cl_cci_chartjs=>ty_chart.
    DATA s_flow   TYPE z2ui5_cl_cci_chartjs=>ty_chart.

    " the movements
    DATA t_move_row  TYPE ty_t_move_row.
    DATA move_layout TYPE REF TO z2ui5_cl_utk_layo_manager.
    DATA moves_title TYPE string.

    "! The key figures of the stock and the movements
    CLASS-METHODS kpis_compute
      IMPORTING
        stock         TYPE zcerp_if_im_mon_source=>ty_t_stock
        movements     TYPE zcerp_if_im_mon_source=>ty_t_movement
      RETURNING
        VALUE(result) TYPE ty_s_kpi.

    "! The rows of the stock grid, the largest value first
    CLASS-METHODS stock_rows
      IMPORTING
        stock         TYPE zcerp_if_im_mon_source=>ty_t_stock
      RETURNING
        VALUE(result) TYPE ty_t_stock_row.

    "! The rows of the movements
    CLASS-METHODS move_rows
      IMPORTING
        movements     TYPE zcerp_if_im_mon_source=>ty_t_movement
      RETURNING
        VALUE(result) TYPE ty_t_move_row.

    "! The value per stock type of the largest materials, as stacked bars
    CLASS-METHODS chart_value
      IMPORTING
        rows          TYPE ty_t_stock_row
      RETURNING
        VALUE(result) TYPE z2ui5_cl_cci_chartjs=>ty_chart.

    "! The share of every material in the value, as a Pareto chart
    CLASS-METHODS chart_abc
      IMPORTING
        rows          TYPE ty_t_stock_row
      RETURNING
        VALUE(result) TYPE z2ui5_cl_cci_chartjs=>ty_chart.

    "! The receipts and issues per day from a day to a day, as bars
    CLASS-METHODS chart_flow
      IMPORTING
        movements     TYPE zcerp_if_im_mon_source=>ty_t_movement
        date_from     TYPE d
        date_to       TYPE d
      RETURNING
        VALUE(result) TYPE z2ui5_cl_cci_chartjs=>ty_chart.

  PROTECTED SECTION.
    METHODS app_main REDEFINITION.
    DATA client      TYPE REF TO z2ui5_if_client.
    DATA source      TYPE REF TO zcerp_if_im_mon_source.

    METHODS view_display.
    METHODS kpi
      IMPORTING
        view  TYPE REF TO z2ui5_cl_ui5_view_builder
        label TYPE string
        value TYPE string
        state TYPE string OPTIONAL.
    METHODS on_event.
    METHODS layouts_init.
    METHODS locations_load.
    METHODS data_load.
    METHODS source_get
      RETURNING
        VALUE(result) TYPE REF TO zcerp_if_im_mon_source.

  PRIVATE SECTION.
ENDCLASS.


CLASS zcerp_cl_im_mon_app IMPLEMENTATION.

  METHOD app_main.

    me->client = client.

    IF client->check_on_init( ).
      layouts_init( ).
      plant    = to_upper( client->get_start_param( `plant` ) ).
      location = to_upper( client->get_start_param( `location` ) ).
      IF plant IS INITIAL.
        plant    = user_default( `WRK` ).
        location = user_default( `LAG` ).
      ENDIF.
      t_days = VALUE #( ( key = `7`  text = `7 Days` )
                        ( key = `14` text = `14 Days` )
                        ( key = `30` text = `30 Days` ) ).
      t_column = VALUE #(
        ( field = `MATERIAL`     title = `Material`     width = `110` frozen = abap_true )
        ( field = `DESCRIPTION`  title = `Short text`   min_width = `180` )
        ( field = `BATCH`        title = `Batch`        width = `100` )
        ( field = `UNRESTRICTED` title = `Unrestricted` type = z2ui5_cl_cci_data_grid=>cs_type-number width = `100` decimals = 3 )
        ( field = `INSPECTION`   title = `Quality`      type = z2ui5_cl_cci_data_grid=>cs_type-number width = `100` decimals = 3 )
        ( field = `BLOCKED`      title = `Blocked`      type = z2ui5_cl_cci_data_grid=>cs_type-number width = `100` decimals = 3 )
        ( field = `UNIT`         title = `Unit`         width = `70` )
        ( field = `PRICE`        title = `Price`        type = z2ui5_cl_cci_data_grid=>cs_type-number width = `100` decimals = 2 )
        ( field = `VALUE`        title = `Value`        type = z2ui5_cl_cci_data_grid=>cs_type-number width = `120` decimals = 2
          calc = z2ui5_cl_cci_data_grid=>cs_calc-sum )
        ( field = `CURRENCY`     title = `Currency`     width = `70` ) ).
      locations_load( ).
      IF plant IS NOT INITIAL AND location IS NOT INITIAL.
        data_load( ).
      ELSE.
        strip->set( `Enter a plant and a storage location.` ).
      ENDIF.
      view_display( ).
      " the framework arms the timer whenever this app has the screen
      client->timer_set( event    = `TICK`
                         delay_ms = c_refresh_ms
                         no_busy  = abap_true ).
    ELSEIF client->check_on_navigated( ).
      " back from the layout popup of the movements
      z2ui5_cl_utk_layo_pop=>take_over( client = client layout = move_layout ).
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

    DATA(box) = zcerp_cl_99_showcase=>workspace( page = page app = `ZCERP_CL_IM_MON_APP`
        title = `Stock monitor` ).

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
                )->a( n = `submit` v = client->_event( `PLANT` )
                )->a( n = `width`  v = `6rem`
        )->end(
        )->ele( `VBox`
            )->a( n = `class` v = `sapUiSmallMarginEnd`
            )->tag( `Label`
                )->a( n = `text`     v = `Storage location`
                )->a( n = `labelFor` v = `location`
            )->ele( `Select`
                )->a( n = `id`          v = `location`
                )->a( n = `selectedKey` v = client->_bind( location )
                )->a( n = `items`       v = client->_bind( t_location )
                )->a( n = `change`      v = client->_event( `REFRESH` )
                )->a( n = `width`       v = `16rem`
                )->tag( n = `Item` ns = `core`
                    )->a( n = `key`  v = `{KEY}`
                    )->a( n = `text` v = `{TEXT}`
            )->end(
        )->end(
        )->ele( `VBox`
            )->a( n = `class` v = `sapUiSmallMarginEnd`
            )->tag( `Label`
                )->a( n = `text`     v = `Movements of the last`
                )->a( n = `labelFor` v = `days`
            )->ele( `Select`
                )->a( n = `id`          v = `days`
                )->a( n = `selectedKey` v = client->_bind( days )
                )->a( n = `items`       v = client->_bind( t_days )
                )->a( n = `change`      v = client->_event( `REFRESH` )
                )->a( n = `width`       v = `8rem`
                )->tag( n = `Item` ns = `core`
                    )->a( n = `key`  v = `{KEY}`
                    )->a( n = `text` v = `{TEXT}`
            )->end(
        )->end(
        )->tag( `Button`
            )->a( n = `text`  v = `Refresh`
            )->a( n = `icon`  v = `sap-icon://refresh`
            )->a( n = `type`  v = `Emphasized`
            )->a( n = `press` v = client->_event( `REFRESH` )
            )->a( n = `class` v = `sapUiSmallMarginEnd`
        )->tag( `CheckBox`
            )->a( n = `text`     v = `Refresh automatically (every minute)`
            )->a( n = `selected` v = client->_bind( auto_refresh )
            )->a( n = `class`    v = `sapUiSmallMarginEnd`
        )->tag( `Text`
            )->a( n = `text`  v = client->_bind( refreshed )
            )->a( n = `class` v = `sapUiTinyMarginBottom` ).

    strip->set_output( client      = client
                       view        = box
                       style_class = `sapUiSmallMarginTop` ).

    DATA(kpis) = box->ele( `HBox`
        )->a( n = `wrap`  v = `Wrap`
        )->a( n = `class` v = `sapUiSmallMarginTopBottom erpMeasures` ).
    kpi( view  = kpis
         label = `Materials with stock`
         value = client->_bind( kpi_materials ) ).
    kpi( view  = kpis
         label = `Stock value`
         value = client->_bind( kpi_value ) ).
    kpi( view  = kpis
         label = `Quality inspection stock`
         value = client->_bind( kpi_q )
         state = client->_bind( kpi_q_state ) ).
    kpi( view  = kpis
         label = `Blocked stock`
         value = client->_bind( kpi_blocked )
         state = client->_bind( kpi_blocked_state ) ).
    kpi( view  = kpis
         label = `Receipts`
         value = client->_bind( kpi_in ) ).
    kpi( view  = kpis
         label = `Issues`
         value = client->_bind( kpi_out ) ).

    DATA(charts) = box->ele( `HBox`
        )->a( n = `wrap` v = `Wrap`
        )->a( n = `class` v = `erpCharts erpThree` ).

    z2ui5_cl_cci_chartjs=>render(
        view   = charts->ele( `VBox`
                     )->a( n = `class` v = `sapUiSmallMarginEnd sapUiSmallMarginBottom`
                     )->tag( `Title`
                         )->a( n = `text`  v = `Value per stock type`
                         )->a( n = `level` v = `H4` )
        config = client->_bind( val          = s_value
                                omit_initial = abap_true )
        width  = `440px`
        height = `280px` ).

    z2ui5_cl_cci_chartjs=>render(
        view    = charts->ele( `VBox`
                      )->a( n = `class` v = `sapUiSmallMarginEnd sapUiSmallMarginBottom`
                      )->tag( `Title`
                          )->a( n = `text`  v = `ABC - share of the stock value`
                          )->a( n = `level` v = `H4` )
        config  = client->_bind( val          = s_abc
                                 omit_initial = abap_true )
        plugins = z2ui5_cl_cci_chartjs=>cs_plugin-annotation
        width   = `440px`
        height  = `280px` ).

    z2ui5_cl_cci_chartjs=>render(
        view    = charts->ele( `VBox`
                      )->a( n = `class` v = `sapUiSmallMarginBottom`
                      )->tag( `Title`
                          )->a( n = `text`  v = `Movements per day`
                          )->a( n = `level` v = `H4` )
        config  = client->_bind( val          = s_flow
                                 omit_initial = abap_true )
        plugins = z2ui5_cl_cci_chartjs=>cs_plugin-annotation
        width   = `440px`
        height  = `280px` ).

    box->tag( `Title`
        )->a( n = `text`  v = `Stock`
        )->a( n = `level` v = `H3`
        )->a( n = `class` v = `sapUiSmallMarginTopBottom` ).

    z2ui5_cl_cci_data_grid=>render(
        view     = box
        columns  = client->_bind( t_column )
        rows     = client->_bind( t_stock_row )
        editable = `false`
        language = `en`
        height   = `auto` ).

    z2ui5_cl_utk_layo_builder=>xml_build_table(
        i_data             = REF #( t_move_row )
        i_no_data_text     = `No movements`
        i_growingthreshold = `15`
        i_xml              = box->ele( `VBox`
                                 )->a( n = `class` v = `sapUiMediumMarginTop` )
        i_client           = client
        i_layout           = move_layout
        i_headertext       = client->_bind( moves_title )
        i_col_sort         = abap_true ).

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

  METHOD on_event.

    CASE client->get_event( ).
      WHEN `PLANT`.
        plant = to_upper( condense( plant ) ).
        CLEAR location.
        locations_load( ).
        view_display( ).
      WHEN `REFRESH`.
        data_load( ).
      WHEN `TICK`.
        " the timer fires while the app has the screen - the model only
        IF auto_refresh = abap_true AND plant IS NOT INITIAL AND location IS NOT INITIAL.
          data_load( ).
        ENDIF.
      WHEN OTHERS.
        " the settings and the column sort of the movements
        z2ui5_cl_utk_layo_pop=>on_event_layout( client = client
                                                layout = move_layout
                                                data   = REF #( t_move_row ) ).
    ENDCASE.

  ENDMETHOD.

  METHOD locations_load.

    CLEAR t_location.
    TRY.
        source_get( )->locations_read( EXPORTING plant     = plant
                                       IMPORTING locations = DATA(lt_location) ).
      CATCH cx_root.
        CLEAR lt_location.
    ENDTRY.
    LOOP AT lt_location INTO DATA(ls_location).
      INSERT VALUE #( key  = ls_location-location
                      text = |{ ls_location-location } { ls_location-name }| ) INTO TABLE t_location.
    ENDLOOP.
    IF location IS INITIAL AND t_location IS NOT INITIAL.
      location = t_location[ 1 ]-key.
    ENDIF.

  ENDMETHOD.

  METHOD data_load.

    DATA lv_days TYPE i.

    strip->clear( ).
    DATA(ls_now) = zabaputil_cl_util_util_context=>time_get_utc_now( ).
    lv_days = COND #( WHEN zabaputil_cl_util_util_context=>check_is_number_text( days ) = abap_true THEN days ELSE 14 ).
    DATA(lv_from) = CONV d( ls_now-date - lv_days + 1 ).

    TRY.
        source_get( )->stock_read( EXPORTING plant    = plant
                                             location = location
                                   IMPORTING stock    = DATA(lt_stock)
                                             messages = DATA(lt_message) ).
        IF lt_message IS INITIAL.
          source_get( )->movements_read( EXPORTING plant     = plant
                                                   location  = location
                                                   date_from = lv_from
                                         IMPORTING movements = DATA(lt_movement)
                                                   messages  = lt_message ).
        ENDIF.
      CATCH cx_root INTO DATA(lx_error).
        lt_message = VALUE #( ( lx_error->get_text( ) ) ).
    ENDTRY.
    IF lt_message IS NOT INITIAL.
      strip->set_texts( val  = lt_message
                        type = `Error` ).
      RETURN.
    ENDIF.

    DATA(ls_kpi) = kpis_compute( stock     = lt_stock
                                 movements = lt_movement ).
    kpi_materials     = |{ ls_kpi-materials }|.
    kpi_value         = |{ zabaputil_cl_util_util_context=>conv_number_to_string( val           = ls_kpi-value
                                                                                 decimals      = 2
                                                                                 sep_thousands = '.'
                                                                                 sep_decimal   = ',' ) } { ls_kpi-currency }|.
    kpi_q             = |{ zabaputil_cl_util_util_context=>conv_number_to_string( val           = ls_kpi-inspection
                                                                                 decimals      = 2
                                                                                 sep_thousands = '.'
                                                                                 sep_decimal   = ',' ) } { ls_kpi-currency }|.
    kpi_q_state       = COND #( WHEN ls_kpi-inspection > 0 THEN `Warning` ELSE `None` ).
    kpi_blocked       = |{ zabaputil_cl_util_util_context=>conv_number_to_string( val           = ls_kpi-blocked
                                                                                 decimals      = 2
                                                                                 sep_thousands = '.'
                                                                                 sep_decimal   = ',' ) } { ls_kpi-currency }|.
    kpi_blocked_state = COND #( WHEN ls_kpi-blocked > 0 THEN `Error` ELSE `None` ).
    kpi_in            = |{ ls_kpi-receipts }|.
    kpi_out           = |{ ls_kpi-issues }|.

    t_stock_row = stock_rows( lt_stock ).
    t_move_row  = move_rows( lt_movement ).
    moves_title = |Movements since { zabaputil_cl_util_util_context=>conv_date_to_string( val    = lv_from
                                                                                        format = `DD.MM.YYYY` ) } ({ lines( t_move_row ) })|.
    s_value = chart_value( t_stock_row ).
    s_abc   = chart_abc( t_stock_row ).
    s_flow  = chart_flow( movements = lt_movement
                          date_from = lv_from
                          date_to   = ls_now-date ).
    refreshed = |As of { ls_now-time(2) }:{ ls_now-time+2(2) }:{ ls_now-time+4(2) } UTC|.

  ENDMETHOD.

  METHOD source_get.

    " one source: what it reads - a system or the sample data - is said by
    " zcerp_cl_99_app_source at the start of the roundtrip
    IF source IS NOT BOUND.
      source = NEW zcerp_cl_im_mon_source_live( ).
    ENDIF.
    result = source.

  ENDMETHOD.

  METHOD kpis_compute.

    DATA lt_material TYPE string_table.

    LOOP AT stock INTO DATA(ls_stock).
      IF ls_stock-unrestricted + ls_stock-inspection + ls_stock-blocked > 0.
        INSERT ls_stock-material INTO TABLE lt_material.
      ENDIF.
      result-value      = result-value + ( ls_stock-unrestricted + ls_stock-inspection + ls_stock-blocked ) * ls_stock-price.
      result-inspection = result-inspection + ls_stock-inspection * ls_stock-price.
      result-blocked    = result-blocked + ls_stock-blocked * ls_stock-price.
      IF result-currency IS INITIAL.
        result-currency = ls_stock-currency.
      ENDIF.
    ENDLOOP.
    SORT lt_material.
    DELETE ADJACENT DUPLICATES FROM lt_material.
    result-materials = lines( lt_material ).

    LOOP AT movements INTO DATA(ls_movement).
      CASE ls_movement-direction.
        WHEN zcerp_if_im_mon_source=>cs_direction-in.
          result-receipts = result-receipts + 1.
        WHEN zcerp_if_im_mon_source=>cs_direction-out.
          result-issues = result-issues + 1.
        WHEN OTHERS.
          result-stock_types = result-stock_types + 1.
      ENDCASE.
    ENDLOOP.

  ENDMETHOD.

  METHOD stock_rows.

    LOOP AT stock INTO DATA(ls_stock).
      INSERT VALUE #( material     = ls_stock-material
                      description  = ls_stock-description
                      batch        = ls_stock-batch
                      unrestricted = ls_stock-unrestricted
                      inspection   = ls_stock-inspection
                      blocked      = ls_stock-blocked
                      unit         = ls_stock-unit
                      price        = ls_stock-price
                      value        = ( ls_stock-unrestricted + ls_stock-inspection + ls_stock-blocked ) * ls_stock-price
                      currency     = ls_stock-currency ) INTO TABLE result.
    ENDLOOP.
    SORT result BY value DESCENDING material batch.

  ENDMETHOD.

  METHOD move_rows.

    LOOP AT movements INTO DATA(ls_movement).
      INSERT VALUE #( posted   = |{ zabaputil_cl_util_util_context=>conv_date_to_string( val    = ls_movement-posting_date
                                                                                         format = `DD.MM.YYYY` ) }|
                              && COND #( WHEN ls_movement-entry_time IS NOT INITIAL
                                         THEN | { ls_movement-entry_time(2) }:{ ls_movement-entry_time+2(2) }| )
                      document = ls_movement-document
                      movement = condense( |{ ls_movement-movement_type } { ls_movement-movement_text }| )
                      material = VALUE #( title = ls_movement-material
                                          text  = ls_movement-description )
                      batch    = ls_movement-batch
                      quantity = VALUE #( number = COND #( WHEN ls_movement-direction = zcerp_if_im_mon_source=>cs_direction-in THEN `+`
                                                           WHEN ls_movement-direction = zcerp_if_im_mon_source=>cs_direction-out THEN `-` )
                                                && zabaputil_cl_util_util_context=>conv_number_to_string_short( ls_movement-quantity )
                                          unit   = ls_movement-unit
                                          state  = SWITCH #( ls_movement-direction
                                                             WHEN zcerp_if_im_mon_source=>cs_direction-in THEN `Success`
                                                             WHEN zcerp_if_im_mon_source=>cs_direction-out THEN `Error`
                                                             ELSE `None` ) )
                      user     = ls_movement-user ) INTO TABLE result.
    ENDLOOP.

  ENDMETHOD.

  METHOD layouts_init.

    move_layout = z2ui5_cl_utk_layo_manager=>factory(
        data     = REF #( t_move_row )
        control  = z2ui5_cl_utk_layo_manager=>m_table
        handle01 = zabaputil_cl_util_util_context=>rtti_get_classname_by_ref( me )
        handle02 = `MOVEMENTS`
        t_column = VALUE #( ( fname = `POSTED`   text = `Posted` width = `10rem` )
                            ( fname = `DOCUMENT` text = `Material document` width = `9rem` )
                            ( fname = `MOVEMENT` text = `Movement type` width = `14rem` )
                            ( fname = `MATERIAL` text = `Material` )
                            ( fname = `BATCH`    text = `Batch` width = `8rem` )
                            ( fname = `QUANTITY` text = `Quantity` width = `9rem` halign = `End` )
                            ( fname = `USER`     text = `User` width = `8rem` ) ) ).

  ENDMETHOD.

  METHOD chart_value.

    DATA lt_label TYPE string_table.
    DATA lt_free  TYPE z2ui5_cl_cci_chartjs_cfg=>ty_t_value.
    DATA lt_q     TYPE z2ui5_cl_cci_chartjs_cfg=>ty_t_value.
    DATA lt_block TYPE z2ui5_cl_cci_chartjs_cfg=>ty_t_value.
    DATA lt_row   TYPE ty_t_stock_row.
    DATA ls_sum   TYPE ty_s_stock_row.

    " per material - the batches added up
    LOOP AT rows INTO DATA(ls_row).
      READ TABLE lt_row ASSIGNING FIELD-SYMBOL(<ls_sum>) WITH KEY material = ls_row-material.
      IF sy-subrc <> 0.
        CLEAR ls_sum.
        ls_sum-material = ls_row-material.
        INSERT ls_sum INTO TABLE lt_row ASSIGNING <ls_sum>.
      ENDIF.
      <ls_sum>-unrestricted = <ls_sum>-unrestricted + ls_row-unrestricted * ls_row-price.
      <ls_sum>-inspection   = <ls_sum>-inspection + ls_row-inspection * ls_row-price.
      <ls_sum>-blocked      = <ls_sum>-blocked + ls_row-blocked * ls_row-price.
      <ls_sum>-value        = <ls_sum>-value + ls_row-value.
    ENDLOOP.
    SORT lt_row BY value DESCENDING material.

    LOOP AT lt_row INTO ls_row FROM 1 TO c_top.
      INSERT ls_row-material INTO TABLE lt_label.
      INSERT CONV #( ls_row-unrestricted ) INTO TABLE lt_free.
      INSERT CONV #( ls_row-inspection ) INTO TABLE lt_q.
      INSERT CONV #( ls_row-blocked ) INTO TABLE lt_block.
    ENDLOOP.
    IF lt_label IS INITIAL.
      RETURN.
    ENDIF.

    result = z2ui5_cl_cci_chartjs_cfg=>stacked_bar(
                 labels     = lt_label
                 horizontal = abap_true
                 series     = VALUE #( ( label = `Unrestricted` color = `#2b7d2b` values = lt_free )
                                       ( label = `Quality`   color = `#e9730c` values = lt_q )
                                       ( label = `Blocked`   color = `#bb0000` values = lt_block ) ) ).

  ENDMETHOD.

  METHOD chart_abc.

    DATA lt_item TYPE z2ui5_cl_cci_chartjs_cfg=>ty_t_category.

    LOOP AT rows INTO DATA(ls_row) WHERE value > 0.
      READ TABLE lt_item ASSIGNING FIELD-SYMBOL(<ls_item>) WITH KEY label = ls_row-material.
      IF sy-subrc = 0.
        <ls_item>-value = <ls_item>-value + ls_row-value.
      ELSE.
        INSERT VALUE #( label = ls_row-material value = ls_row-value ) INTO TABLE lt_item.
      ENDIF.
    ENDLOOP.
    IF lt_item IS INITIAL.
      RETURN.
    ENDIF.

    result = z2ui5_cl_cci_chartjs_cfg=>pareto( items  = lt_item
                                               label  = `Stock value`
                                               cutoff = 80 ).
    " the line of the shares gets a label of its own
    LOOP AT result-data-datasets ASSIGNING FIELD-SYMBOL(<ls_dataset>) WHERE label <> `Stock value`.
      <ls_dataset>-label = `Cumulative %`.
    ENDLOOP.

  ENDMETHOD.

  METHOD chart_flow.

    DATA lt_label TYPE string_table.
    DATA lt_in    TYPE z2ui5_cl_cci_chartjs_cfg=>ty_t_value.
    DATA lt_out   TYPE z2ui5_cl_cci_chartjs_cfg=>ty_t_value.
    DATA lv_in    TYPE i.
    DATA lv_out   TYPE i.

    DATA(lv_day) = date_from.
    WHILE lv_day <= date_to.
      CLEAR: lv_in, lv_out.
      LOOP AT movements INTO DATA(ls_movement) WHERE posting_date = lv_day.
        CASE ls_movement-direction.
          WHEN zcerp_if_im_mon_source=>cs_direction-in.
            lv_in = lv_in + 1.
          WHEN zcerp_if_im_mon_source=>cs_direction-out.
            lv_out = lv_out + 1.
        ENDCASE.
      ENDLOOP.
      INSERT |{ lv_day+6(2) }.{ lv_day+4(2) }.| INTO TABLE lt_label.
      INSERT CONV #( lv_in ) INTO TABLE lt_in.
      INSERT CONV #( lv_out ) INTO TABLE lt_out.
      lv_day = lv_day + 1.
    ENDWHILE.

    result = z2ui5_cl_cci_chartjs_cfg=>bar_line(
                 labels = lt_label
                 bars   = VALUE #( ( label = `Receipts` color = `#2b7d2b` values = lt_in )
                                   ( label = `Issues` color = `#bb0000` values = lt_out ) ) ).

  ENDMETHOD.

ENDCLASS.
