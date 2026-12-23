"! <p class="shorttext synchronized" lang="en">Estimate counter readings - the app</p>
"!
"! Start with: <em>?app_start=zcerp_cl_pm_est_app</em>
"! (with <em>&source=demo</em> for the sample plant 1000, without a system)
"!
"! The counters (operating hours, kilometres) that were not read in the
"! days before a key date, each with the estimate of its reading on the key
"! date (zcerp_cl_pm_est_calc): the use per day of its history - the
"! readings of the days chosen before its last reading - times the days
"! since the last reading. A click on a counter shows its history and the
"! estimate as a chart (z2ui5_cl_cci_chartjs_cfg=>bar_line( ) as a line
"! chart). The estimate can be overwritten; "Apply selection" posts the
"! estimates of the selected counters on the key date, marked as estimated.
"!
"! The data come from a <em>zcerp_if_pm_est_source</em>:
"! zcerp_cl_pm_est_source_live. With <em>source=demo</em> business-api
"! answers with its mock (zcerp_cl_99_app, the common entry, in every roundtrip).
CLASS zcerp_cl_pm_est_app DEFINITION
  INHERITING FROM zcerp_cl_99_app
  PUBLIC
  FINAL
  CREATE PUBLIC.

  PUBLIC SECTION.

    TYPES:
      BEGIN OF ty_s_row,
        selected  TYPE abap_bool,
        point     TYPE string,
        title     TYPE string,
        equipment TYPE string,
        last      TYPE string,
        per_day   TYPE string,
        days      TYPE string,
        " the estimate as the planner may overwrite it
        estimate  TYPE string,
        unit      TYPE string,
        base      TYPE string,
        status    TYPE string,
        state     TYPE string,
        " an estimate could be made: the row can be posted
        possible  TYPE abap_bool,
      END OF ty_s_row.
    TYPES ty_t_row TYPE STANDARD TABLE OF ty_s_row WITH EMPTY KEY.

    " What the app knows about a counter between the roundtrips
    TYPES:
      BEGIN OF ty_s_item,
        s_counter  TYPE zcerp_if_pm_est_source=>ty_s_counter,
        s_estimate TYPE zcerp_cl_pm_est_calc=>ty_s_estimate,
        t_reading  TYPE zcerp_cl_pm_est_calc=>ty_t_reading,
      END OF ty_s_item.
    TYPES ty_t_item TYPE STANDARD TABLE OF ty_s_item WITH EMPTY KEY.

    " ONLY bound data here - PUBLIC attributes are serialized every roundtrip
    " yyyyMMdd, as the DatePicker hands it over
    DATA key_date    TYPE string.
    " no reading in that many days before the key date: missing
    DATA missing     TYPE i VALUE 14.
    " the history: that many days before the last reading
    DATA history     TYPE i VALUE 90.
    DATA t_row       TYPE ty_t_row.
    DATA list_title  TYPE string.
    DATA s_chart     TYPE z2ui5_cl_cci_chartjs=>ty_chart.
    DATA chart_title TYPE string.
    DATA has_chart   TYPE abap_bool.

    "! The rows of the table: the counters with their estimate
    CLASS-METHODS rows_map
      IMPORTING
        items         TYPE ty_t_item
      RETURNING
        VALUE(result) TYPE ty_t_row.

    "! The history and the estimate of a counter as a line chart: the
    "! readings, and dashed from the last one to the estimate
    CLASS-METHODS chart_of
      IMPORTING
        item          TYPE ty_s_item
        !date         TYPE d
      RETURNING
        VALUE(result) TYPE z2ui5_cl_cci_chartjs=>ty_chart.

    "! A value as the planner reads it: 32.758 or 20,5
    CLASS-METHODS number_text
      IMPORTING
        !value        TYPE zcerp_cl_pm_est_calc=>ty_value
      RETURNING
        VALUE(result) TYPE string.

  PROTECTED SECTION.
    METHODS app_main REDEFINITION.
    DATA client      TYPE REF TO z2ui5_if_client.
    DATA source      TYPE REF TO zcerp_if_pm_est_source.
    DATA mt_item     TYPE ty_t_item.

    METHODS view_display.
    METHODS on_event.
    METHODS counters_load.
    METHODS chart_show
      IMPORTING
        point TYPE string.
    METHODS estimates_post.
    METHODS key_date_get
      RETURNING
        VALUE(result) TYPE d.
    METHODS source_get
      RETURNING
        VALUE(result) TYPE REF TO zcerp_if_pm_est_source.

  PRIVATE SECTION.
ENDCLASS.


CLASS zcerp_cl_pm_est_app IMPLEMENTATION.

  METHOD app_main.

    me->client = client.

    IF client->check_on_init( ).
      key_date = zabaputil_cl_util_util_context=>time_get_user_now( )-date.
      counters_load( ).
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

    DATA(box) = zcerp_cl_99_showcase=>workspace( page = page app = `ZCERP_CL_PM_EST_APP`
        title = `Estimate counter readings` ).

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
                      v = `Key date`
                )->a( n = `labelFor`
                      v = `keydate`
            )->tag( `DatePicker`
                )->a( n = `id`
                      v = `keydate`
                )->a( n = `value`
                      v = client->_bind( key_date )
                )->a( n = `valueFormat`
                      v = `yyyyMMdd`
                )->a( n = `displayFormat`
                      v = `dd.MM.yyyy`
                )->a( n = `width`
                      v = `9rem`
        )->end(
        )->ele( `VBox`
            )->a( n = `class`
                  v = `sapUiSmallMarginEnd`
            )->tag( `Label`
                )->a( n = `text`
                      v = `No reading for days`
                )->a( n = `labelFor`
                      v = `missing`
            )->tag( `StepInput`
                )->a( n = `id`
                      v = `missing`
                )->a( n = `value`
                      v = client->_bind( missing )
                )->a( n = `min`
                      v = `1`
                )->a( n = `max`
                      v = `365`
                )->a( n = `width`
                      v = `9rem`
        )->end(
        )->ele( `VBox`
            )->a( n = `class`
                  v = `sapUiSmallMarginEnd`
            )->tag( `Label`
                )->a( n = `text`
                      v = `History of days`
                )->a( n = `labelFor`
                      v = `history`
            )->tag( `StepInput`
                )->a( n = `id`
                      v = `history`
                )->a( n = `value`
                      v = client->_bind( history )
                )->a( n = `min`
                      v = `7`
                )->a( n = `max`
                      v = `730`
                )->a( n = `step`
                      v = `7`
                )->a( n = `width`
                      v = `9rem`
        )->end(
        )->tag( `Button`
            )->a( n = `text`
                  v = `Search`
            )->a( n = `icon`
                  v = `sap-icon://search`
            )->a( n = `class`
                  v = `sapUiSmallMarginEnd`
            )->a( n = `press`
                  v = client->_event( `LOAD` )
        )->tag( `Button`
            )->a( n = `text`
                  v = `Apply selection`
            )->a( n = `icon`
                  v = `sap-icon://accept`
            )->a( n = `type`
                  v = `Emphasized`
            )->a( n = `press`
                  v = client->_event( `POST` ) ).

    strip->set_output( client      = client
                       view        = box
                       style_class = `sapUiSmallMarginTop` ).

    DATA(table) = box->ele( `Table`
        )->a( n = `headerText`
              v = client->_bind( list_title )
        )->a( n = `mode`
              v = `MultiSelect`
        )->a( n = `items`
              v = client->_bind( t_row )
        )->a( n = `noDataText`
              v = `All counters are read.`
        )->a( n = `class`
              v = `sapUiSmallMarginTop` ).

    table->ele( `columns`
        )->ele( `Column`
            )->tag( `Text`
                )->a( n = `text`
                      v = `Measuring point`
        )->end(
        )->ele( `Column`
            )->tag( `Text`
                )->a( n = `text`
                      v = `Equipment`
        )->end(
        )->ele( `Column`
            )->tag( `Text`
                )->a( n = `text`
                      v = `Last reading`
        )->end(
        )->ele( `Column`
            )->a( n = `hAlign`
                  v = `End`
            )->tag( `Text`
                )->a( n = `text`
                      v = `Ø per day`
        )->end(
        )->ele( `Column`
            )->a( n = `hAlign`
                  v = `End`
            )->tag( `Text`
                )->a( n = `text`
                      v = `Days`
        )->end(
        )->ele( `Column`
            )->a( n = `width`
                  v = `11rem`
            )->tag( `Text`
                )->a( n = `text`
                      v = `Estimate`
        )->end(
        )->ele( `Column`
            )->tag( `Text`
                )->a( n = `text`
                      v = `From the history` ).

    table->ele( `items`
        )->ele( `ColumnListItem`
            )->a( n = `selected`
                  v = `{SELECTED}`
            )->a( n = `type`
                  v = `Active`
            )->a( n = `press`
                  v = client->_event( val = `CHART`
                                      arg = `${POINT}` )
            )->ele( `cells`
                )->tag( `ObjectIdentifier`
                    )->a( n = `title`
                          v = `{TITLE}`
                    )->a( n = `text`
                          v = `{POINT}`
                )->tag( `Text`
                    )->a( n = `text`
                          v = `{EQUIPMENT}`
                )->tag( `Text`
                    )->a( n = `text`
                          v = `{LAST}`
                )->tag( `Text`
                    )->a( n = `text`
                          v = `{PER_DAY}`
                )->tag( `Text`
                    )->a( n = `text`
                          v = `{DAYS}`
                )->ele( `HBox`
                    )->a( n = `alignItems`
                          v = `Center`
                    )->tag( `Input`
                        )->a( n = `value`
                              v = `{ESTIMATE}`
                        )->a( n = `enabled`
                              v = `{POSSIBLE}`
                        )->a( n = `width`
                              v = `7rem`
                    )->tag( `Text`
                        )->a( n = `text`
                              v = `{UNIT}`
                        )->a( n = `class`
                              v = `sapUiTinyMarginBegin`
                )->end(
                )->ele( `VBox`
                    )->tag( `Text`
                        )->a( n = `text`
                              v = `{BASE}`
                    )->tag( `ObjectStatus`
                        )->a( n = `text`
                              v = `{STATUS}`
                        )->a( n = `state`
                              v = `{STATE}` ).

    DATA(detail) = box->ele( `VBox`
        )->a( n = `visible`
              v = client->_bind( has_chart )
        )->a( n = `class`
              v = `sapUiSmallMarginTop` ).
    detail->tag( `Title`
        )->a( n = `text`
              v = client->_bind( chart_title )
        )->a( n = `level`
              v = `H3` ).
    z2ui5_cl_cci_chartjs=>render(
        view    = detail
        width   = `100%`
        height  = `280px`
        plugins = z2ui5_cl_cci_chartjs=>cs_plugin-annotation
        config  = client->_bind( val          = s_chart
                                 omit_initial = abap_true ) ).

    client->view_display( view->stringify( ) ).

  ENDMETHOD.

  METHOD on_event.

    CASE client->get_event( ).
      WHEN `LOAD`.
        counters_load( ).
      WHEN `CHART`.
        chart_show( client->get_event_arg( ) ).
      WHEN `POST`.
        estimates_post( ).
    ENDCASE.
    view_display( ).

  ENDMETHOD.

  METHOD key_date_get.

    IF strlen( key_date ) = 8 AND key_date CO `0123456789`.
      result = key_date.
    ENDIF.
    IF result IS INITIAL.
      result = zabaputil_cl_util_util_context=>time_get_user_now( )-date.
      key_date = result.
    ENDIF.

  ENDMETHOD.

  METHOD counters_load.

    CLEAR: mt_item, t_row, has_chart, s_chart.
    strip->clear( ).
    DATA(lv_date) = key_date_get( ).
    IF lv_date > zabaputil_cl_util_util_context=>time_get_user_now( )-date.
      strip->set( val  = `The key date is in the future - estimates go up to today only.`
                  type = `Error` ).
      list_title = `Counters without a reading`.
      RETURN.
    ENDIF.
    IF missing < 1.
      missing = 14.
    ENDIF.
    IF history < 7.
      history = 90.
    ENDIF.

    DATA(lo_source) = source_get( ).
    lo_source->counters_read( IMPORTING counters = DATA(lt_counter)
                                        messages = DATA(lt_message) ).
    IF lt_message IS NOT INITIAL.
      strip->set_texts( val  = lt_message
                        type = `Error` ).
    ENDIF.

    LOOP AT lt_counter INTO DATA(ls_counter).
      IF zcerp_cl_pm_est_calc=>is_missing( last_date = ls_counter-last_date
                                           date      = lv_date
                                           days      = missing ) = abap_false.
        CONTINUE.
      ENDIF.
      DATA(ls_item) = VALUE ty_s_item( s_counter = ls_counter ).
      IF ls_counter-last_date IS NOT INITIAL.
        lo_source->readings_read( EXPORTING point    = ls_counter-point
                                            from     = CONV d( ls_counter-last_date - history )
                                  IMPORTING readings = ls_item-t_reading ).
      ENDIF.
      ls_item-s_estimate = zcerp_cl_pm_est_calc=>estimate( readings = ls_item-t_reading
                                                           date     = lv_date
                                                           decimals = ls_counter-decimals ).
      INSERT ls_item INTO TABLE mt_item.
    ENDLOOP.

    t_row = rows_map( mt_item ).
    list_title = |Counters without a reading for { missing } days up to { zabaputil_cl_util_util_context=>conv_date_to_string( val    = lv_date
                                                                                                                               format = `DD.MM.YYYY` ) } ({ lines( t_row ) })|.
    IF strip->mv_text IS INITIAL AND t_row IS NOT INITIAL.
      strip->set( `Check the estimates, overwrite them if needed, select the counters and apply them. A click on a counter shows its history.` ).
      chart_show( mt_item[ 1 ]-s_counter-point ).
    ENDIF.

  ENDMETHOD.

  METHOD chart_show.

    CLEAR: has_chart, s_chart.
    READ TABLE mt_item INTO DATA(ls_item) WITH KEY s_counter-point = point.
    IF sy-subrc <> 0 OR ls_item-t_reading IS INITIAL.
      RETURN.
    ENDIF.
    has_chart   = abap_true.
    chart_title = |{ ls_item-s_counter-text } - { ls_item-s_counter-equipment_text } ({ ls_item-s_counter-point })|.
    s_chart     = chart_of( item = ls_item
                            date = key_date_get( ) ).

  ENDMETHOD.

  METHOD estimates_post.

    DATA lt_posted TYPE string_table.
    DATA lt_failed TYPE string_table.

    DATA(lv_date) = key_date_get( ).
    LOOP AT t_row INTO DATA(ls_row) WHERE selected = abap_true.
      IF ls_row-possible = abap_false.
        INSERT |{ ls_row-point }: { ls_row-status }| INTO TABLE lt_failed.
        CONTINUE.
      ENDIF.
      READ TABLE mt_item INTO DATA(ls_item) WITH KEY s_counter-point = ls_row-point.
      IF sy-subrc <> 0.
        CONTINUE.
      ENDIF.
      DATA(lv_text) = condense( ls_row-estimate ).
      IF zabaputil_cl_util_util_context=>check_is_number_text( lv_text ) = abap_false.
        INSERT |{ ls_row-point }: { lv_text } is not a number| INTO TABLE lt_failed.
        CONTINUE.
      ENDIF.
      DATA(lv_value) = CONV zcerp_cl_pm_est_calc=>ty_value( zabaputil_cl_util_util_context=>conv_string_to_number( lv_text ) ).
      IF lv_value < ls_item-s_counter-last_value.
        INSERT |{ ls_row-point }: { number_text( lv_value ) } is below the last reading { number_text( ls_item-s_counter-last_value ) }| INTO TABLE lt_failed.
        CONTINUE.
      ENDIF.
      source_get( )->estimate_post( EXPORTING point    = ls_row-point
                                              value    = lv_value
                                              unit     = ls_item-s_counter-unit
                                              date     = lv_date
                                    IMPORTING document = DATA(lv_document)
                                              is_error = DATA(lv_error)
                                              messages = DATA(lt_message) ).
      IF lv_error = abap_true.
        INSERT |{ ls_row-point }: { concat_lines_of( table = lt_message
                                                      sep   = ` ` ) }| INTO TABLE lt_failed.
      ELSE.
        INSERT |{ ls_row-point } ({ lv_document })| INTO TABLE lt_posted.
      ENDIF.
    ENDLOOP.

    IF lt_posted IS INITIAL AND lt_failed IS INITIAL.
      strip->set( val  = `Please select counters first.`
                  type = `Warning` ).
      RETURN.
    ENDIF.

    counters_load( ).
    strip->set( val  = condense( COND string( WHEN lt_posted IS NOT INITIAL
                                              THEN |Estimates applied: { concat_lines_of( table = lt_posted
                                                                                          sep   = `, ` ) }.| ) &&
                                 COND string( WHEN lt_failed IS NOT INITIAL
                                              THEN | Not applied: { concat_lines_of( table = lt_failed
                                                                                     sep   = `; ` ) }.| ) )
                type = COND string( WHEN lt_failed IS INITIAL THEN `Success` ELSE `Warning` ) ).

  ENDMETHOD.

  METHOD source_get.

    IF source IS NOT BOUND.
      source = NEW zcerp_cl_pm_est_source_live( ).
    ENDIF.
    result = source.

  ENDMETHOD.

  METHOD rows_map.

    LOOP AT items INTO DATA(ls_item).
      DATA(ls_counter)  = ls_item-s_counter.
      DATA(ls_estimate) = ls_item-s_estimate.
      DATA(ls_row) = VALUE ty_s_row(
          point     = ls_counter-point
          title     = ls_counter-text
          equipment = condense( |{ ls_counter-equipment_text } { ls_counter-equipment }| )
          unit      = ls_counter-unit_text
          possible  = ls_estimate-is_possible
          selected  = ls_estimate-is_possible
          last      = COND #( WHEN ls_counter-last_date IS INITIAL THEN `never read`
                              ELSE |{ number_text( ls_counter-last_value ) } { ls_counter-unit_text } on | &&
                                   zabaputil_cl_util_util_context=>conv_date_to_string( val    = ls_counter-last_date
                                                                                        format = `DD.MM.YYYY` ) ) ).
      IF ls_estimate-is_possible = abap_true.
        ls_row-per_day  = |{ number_text( ls_estimate-per_day ) } { ls_counter-unit_text }|.
        ls_row-days     = |{ ls_estimate-days }|.
        ls_row-estimate = zabaputil_cl_util_util_context=>conv_number_to_string_short( ls_estimate-value ).
        ls_row-base     = |{ ls_estimate-base_count } readings | &&
                          |{ zabaputil_cl_util_util_context=>conv_date_to_string( val    = ls_estimate-base_from
                                                                                  format = `DD.MM.YYYY` ) } to | &&
                          zabaputil_cl_util_util_context=>conv_date_to_string( val    = ls_estimate-base_to
                                                                               format = `DD.MM.YYYY` ).
        ls_row-status   = |+ { number_text( ls_estimate-value - ls_estimate-last_value ) } { ls_counter-unit_text }|.
        ls_row-state    = `Information`.
      ELSE.
        ls_row-status = ls_estimate-reason.
        ls_row-state  = `Warning`.
      ENDIF.
      INSERT ls_row INTO TABLE result.
    ENDLOOP.

  ENDMETHOD.

  METHOD chart_of.

    DATA lt_label    TYPE string_table.
    DATA lt_read     TYPE z2ui5_cl_cci_chartjs_cfg=>ty_t_value.
    DATA lt_estimate TYPE z2ui5_cl_cci_chartjs_cfg=>ty_t_value.

    DATA(lt_reading) = item-t_reading.
    SORT lt_reading BY date.
    LOOP AT lt_reading INTO DATA(ls_reading).
      INSERT zabaputil_cl_util_util_context=>conv_date_to_string( val    = ls_reading-date
                                                                  format = `DD.MM.` ) INTO TABLE lt_label.
      INSERT ls_reading-value INTO TABLE lt_read.
      INSERT ls_reading-value INTO TABLE lt_estimate.
    ENDLOOP.
    IF item-s_estimate-is_possible = abap_true.
      INSERT |{ zabaputil_cl_util_util_context=>conv_date_to_string( val    = date
                                                                     format = `DD.MM.` ) } estimated| INTO TABLE lt_label.
      INSERT item-s_estimate-value INTO TABLE lt_estimate.
    ENDIF.

    DATA(lv_unit) = item-s_counter-unit_text.
    result = z2ui5_cl_cci_chartjs_cfg=>bar_line( labels = lt_label
                                                 lines  = VALUE #( ( label  = |Read in { lv_unit }|
                                                                     color  = `#0a6ed1`
                                                                     values = lt_read ) ) ).
    " a line chart: the axis starts near the readings, not at zero
    result-type = `line`.
    IF item-s_estimate-is_possible = abap_false.
      RETURN.
    ENDIF.

    " the estimate: dashed, only from the last reading on - the points
    " before it are NaN, Chart.js leaves a gap there (an empty value would
    " be drawn as 0)
    DATA(lt_data) = VALUE string_table( ).
    DATA(lv_count) = lines( lt_estimate ).
    LOOP AT lt_estimate INTO DATA(lv_value).
      INSERT COND #( WHEN sy-tabix >= lv_count - 1
                     THEN zabaputil_cl_util_util_context=>conv_number_to_string_short( val         = lv_value
                                                                                       sep_decimal = '.' )
                     ELSE `NaN` ) INTO TABLE lt_data.
    ENDLOOP.
    INSERT VALUE #( type             = `line`
                    label            = |Estimated in { lv_unit }|
                    border_color     = `#e9730c`
                    background_color = `#e9730c`
                    border_dash      = VALUE #( ( 6 ) ( 4 ) )
                    order            = 0
                    data             = lt_data ) INTO TABLE result-data-datasets.

  ENDMETHOD.

  METHOD number_text.

    result = zabaputil_cl_util_util_context=>conv_number_to_string_short( value ).

  ENDMETHOD.

ENDCLASS.
