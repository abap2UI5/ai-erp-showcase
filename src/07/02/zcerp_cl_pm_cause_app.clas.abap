"! <p class="shorttext synchronized" lang="en">Damage analysis - the app</p>
"!
"! Start with: <em>?app_start=zcerp_cl_pm_cause_app</em>
"! (with <em>&source=demo</em> for the sample plant 1000, without a system,
"! and <em>&plant=...</em> for another plant)
"!
"! The plant is a select-option (ui-toolkit, z2ui5_cl_utk_var_filter):
"! several plants, ranges and exclusions; the start parameter and the user
"! parameter IWK fill it. Empty: the notifications of every plant.
"!
"! Which damages cost the most: the maintenance notifications of a plant
"! and a period as a Pareto chart (z2ui5_cl_cci_chartjs_cfg=>pareto( )) -
"! by damage, by object part or by equipment, counted or weighed by the
"! hours the object stood still - the bars from the largest down, the
"! cumulative share as a line with the 80 % mark. A click on a bar lists its
"! notifications below. Below the chart, the same notifications as a mind
"! map (z2ui5_cl_cci_mind_map, read-only): the object parts, under each its
"! damages, with their count and hours of downtime. The screen and the code
"! are English.
"!
"! The notifications come from a <em>zcerp_if_pm_ntf_source</em>, the same
"! as the notification board's: zcerp_cl_pm_ntf_source_live. With
"! <em>source=demo</em> business-api answers with its mock
"! (zcerp_cl_99_app, the common entry, in every roundtrip).
CLASS zcerp_cl_pm_cause_app DEFINITION
  INHERITING FROM zcerp_cl_99_app
  PUBLIC
  FINAL
  CREATE PUBLIC.

  PUBLIC SECTION.

    " What the bars stand for
    CONSTANTS:
      BEGIN OF c_by,
        damage    TYPE string VALUE `DAMAGE`,
        part      TYPE string VALUE `PART`,
        equipment TYPE string VALUE `EQUIPMENT`,
      END OF c_by.

    " What the bars measure
    CONSTANTS:
      BEGIN OF c_measure,
        count    TYPE string VALUE `COUNT`,
        downtime TYPE string VALUE `DOWNTIME`,
      END OF c_measure.

    TYPES:
      BEGIN OF ty_s_row,
        notif     TYPE string,
        date      TYPE string,
        text      TYPE string,
        equipment TYPE string,
        " damage code / object part
        cause     TYPE string,
        downtime  TYPE string,
        status    TYPE string,
      END OF ty_s_row.
    TYPES ty_t_row TYPE STANDARD TABLE OF ty_s_row WITH EMPTY KEY.

    " ONLY bound data here - PUBLIC attributes are serialized every roundtrip
    " the filter: the plant
    DATA selection  TYPE REF TO z2ui5_cl_utk_var_filter.
    " yyyyMMdd, as the DatePicker hands it over
    DATA from       TYPE string.
    DATA to         TYPE string.
    DATA by         TYPE string VALUE `DAMAGE`.
    DATA measure    TYPE string VALUE `COUNT`.
    DATA s_chart    TYPE z2ui5_cl_cci_chartjs=>ty_chart.
    DATA summary    TYPE string.
    DATA list_title TYPE string.
    DATA t_row      TYPE ty_t_row.
    " the mind map: object part - damage
    DATA t_cause    TYPE z2ui5_cl_cci_mind_map=>ty_t_row.
    " the layout of the notification list (ui-toolkit) - users arrange and save it
    DATA row_layout TYPE REF TO z2ui5_cl_utk_layo_manager.

    "! The category of a notification - its damage, object part or equipment
    CLASS-METHODS category_of
      IMPORTING
        notif         TYPE zcerp_if_pm_ntf_source=>ty_s_notif
        by            TYPE string
      RETURNING
        VALUE(result) TYPE string.

    "! The categories of the notifications with their count or their hours
    "! of downtime - those without a value are left out
    CLASS-METHODS categories
      IMPORTING
        notifs        TYPE zcerp_if_pm_ntf_source=>ty_t_notif
        by            TYPE string
        measure       TYPE string
      RETURNING
        VALUE(result) TYPE z2ui5_cl_cci_chartjs_cfg=>ty_t_category.

    "! The notifications as the flat table of the mind map: a root with
    "! their number, under it the object parts, under each part its
    "! damages - each with its count and hours of downtime as tags, the
    "! most frequent first, a tie by its text. No notification: no row.
    CLASS-METHODS cause_tree
      IMPORTING
        notifs        TYPE zcerp_if_pm_ntf_source=>ty_t_notif
      RETURNING
        VALUE(result) TYPE z2ui5_cl_cci_mind_map=>ty_t_row.

  PROTECTED SECTION.
    METHODS app_main REDEFINITION.
    DATA client      TYPE REF TO z2ui5_if_client.
    DATA source      TYPE REF TO zcerp_if_pm_ntf_source.
    DATA t_notif     TYPE zcerp_if_pm_ntf_source=>ty_t_notif.
    " the bar clicked - its notifications are listed
    DATA category    TYPE string.

    METHODS view_display.
    METHODS on_event.
    METHODS notifs_load.
    METHODS chart_build.
    METHODS rows_build.
    "! The layout of the notification list - the columns and their texts
    METHODS layouts_init.
    METHODS source_get
      RETURNING
        VALUE(result) TYPE REF TO zcerp_if_pm_ntf_source.
    "! The tags of a topic of the mind map: the notifications and their
    "! hours of downtime
    CLASS-METHODS cause_tags
      IMPORTING
        count         TYPE i
        hours         TYPE zcerp_if_pm_ntf_source=>ty_hours
      RETURNING
        VALUE(result) TYPE string.

  PRIVATE SECTION.
ENDCLASS.


CLASS zcerp_cl_pm_cause_app IMPLEMENTATION.

  METHOD app_main.

    me->client = client.

    IF client->check_on_init( ).
      layouts_init( ).
      DATA(lv_plant) = to_upper( client->get_start_param( `plant` ) ).
      DATA(lv_today) = zabaputil_cl_util_util_context=>time_get_user_now( )-date.
      from  = CONV d( lv_today - 365 ).
      to    = lv_today.
      IF lv_plant IS INITIAL.
        lv_plant = user_default( `IWK` ).
      ENDIF.
      selection = z2ui5_cl_utk_var_filter=>factory_by_fields(
          fields = VALUE #( ( name = `PLANT` label = `Plant` ) )
          langu  = `E`
          app    = zabaputil_cl_util_util_context=>rtti_get_classname_by_ref( me ) ).
      selection->set_value( name  = `PLANT`
                            val   = lv_plant
                            upper = abap_true ).
      " on the sample data: from the first day of the sample notifications
      DATA(lv_from) = sample( `PM_FROM` ).
      IF lv_from IS NOT INITIAL.
        from = lv_from.
      ENDIF.
      IF lv_plant IS NOT INITIAL.
        notifs_load( ).
      ELSE.
        strip->set( val  = `Please enter a plant and a period.`
                    type = `Error` ).
      ENDIF.
      view_display( ).
    ELSEIF client->check_on_navigated( ).
      " back from the dialog of a select-option or from the layout popup of
      " the notification list
      IF selection->main( client ) = abap_false.
        z2ui5_cl_utk_layo_pop=>take_over( client = client layout = row_layout ).
      ENDIF.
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

    DATA(box) = zcerp_cl_99_showcase=>workspace( page = page app = `ZCERP_CL_PM_CAUSE_APP`
        title = `Damage analysis` ).

    selection->set_output( client = client
                           view   = box ).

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
                      v = `Reported from`
                )->a( n = `labelFor`
                      v = `from`
            )->tag( `DatePicker`
                )->a( n = `id`
                      v = `from`
                )->a( n = `value`
                      v = client->_bind( from )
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
                      v = `to`
                )->a( n = `labelFor`
                      v = `to`
            )->tag( `DatePicker`
                )->a( n = `id`
                      v = `to`
                )->a( n = `value`
                      v = client->_bind( to )
                )->a( n = `valueFormat`
                      v = `yyyyMMdd`
                )->a( n = `displayFormat`
                      v = `dd.MM.yyyy`
                )->a( n = `width`
                      v = `9rem`
        )->end(
        )->tag( `Button`
            )->a( n = `text`
                  v = `Evaluate`
            )->a( n = `icon`
                  v = `sap-icon://bar-chart`
            )->a( n = `type`
                  v = `Emphasized`
            )->a( n = `press`
                  v = client->_event( `LOAD` ) ).

    box->ele( `HBox`
        )->a( n = `wrap`
              v = `Wrap`
        )->a( n = `class`
              v = `sapUiSmallMarginTop`
        )->ele( `SegmentedButton`
            )->a( n = `selectedKey`
                  v = client->_bind( by )
            )->a( n = `selectionChange`
                  v = client->_event( `CHART` )
            )->a( n = `width`
                  v = `24rem`
            )->a( n = `class`
                  v = `sapUiSmallMarginEnd`
            )->ele( `items`
                )->tag( `SegmentedButtonItem`
                    )->a( n = `key`
                          v = c_by-damage
                    )->a( n = `text`
                          v = `Damage code`
                )->tag( `SegmentedButtonItem`
                    )->a( n = `key`
                          v = c_by-part
                    )->a( n = `text`
                          v = `Object part`
                )->tag( `SegmentedButtonItem`
                    )->a( n = `key`
                          v = c_by-equipment
                    )->a( n = `text`
                          v = `Equipment`
            )->end(
        )->end(
        )->ele( `SegmentedButton`
            )->a( n = `selectedKey`
                  v = client->_bind( measure )
            )->a( n = `selectionChange`
                  v = client->_event( `CHART` )
            )->a( n = `width`
                  v = `18rem`
            )->ele( `items`
                )->tag( `SegmentedButtonItem`
                    )->a( n = `key`
                          v = c_measure-count
                    )->a( n = `text`
                          v = `Count`
                )->tag( `SegmentedButtonItem`
                    )->a( n = `key`
                          v = c_measure-downtime
                    )->a( n = `text`
                          v = `Downtime in h` ).

    strip->set_output( client      = client
                       view        = box
                       style_class = `sapUiSmallMarginTop` ).

    box->tag( `Text`
        )->a( n = `text`
              v = client->_bind( summary )
        )->a( n = `class`
              v = `sapUiSmallMarginTop` ).

    z2ui5_cl_cci_chartjs=>render(
        view         = box
        width        = `100%`
        height       = `380px`
        plugins      = z2ui5_cl_cci_chartjs=>cs_plugin-annotation
        config       = client->_bind( val          = s_chart
                                      omit_initial = abap_true )
        elementpress = client->_event( val = `BAR`
                                       arg = `${$parameters>/label}` ) ).

    box->tag( `Title`
        )->a( n = `text`
              v = `Object part and damage`
        )->a( n = `level`
              v = `H3`
        )->a( n = `class`
              v = `sapUiSmallMarginTop` ).
    z2ui5_cl_cci_mind_map=>render( view      = box
                                   rows      = client->_bind( t_cause )
                                   editable  = `false`
                                   direction = z2ui5_cl_cci_mind_map=>cs_direction-right
                                   height    = `40rem` ).

    z2ui5_cl_utk_layo_builder=>xml_build_table(
        i_data         = REF #( t_row )
        i_no_data_text = `Click a bar: its notifications are listed here.`
        i_xml          = box->ele( `VBox`
                             )->a( n = `class` v = `sapUiSmallMarginTop` )
        i_client       = client
        i_layout       = row_layout
        i_headertext   = client->_bind( list_title )
        i_col_sort     = abap_true ).

    client->view_display( view->stringify( ) ).

  ENDMETHOD.

  METHOD on_event.

    CASE client->get_event( ).
      WHEN `LOAD`.
        notifs_load( ).
      WHEN `CHART`.
        CLEAR category.
        chart_build( ).
        rows_build( ).
      WHEN `BAR`.
        category = client->get_event_arg( ).
        rows_build( ).
      WHEN OTHERS.
        " the settings and the column sort of the notification list
        z2ui5_cl_utk_layo_pop=>on_event_layout( client = client
                                                layout = row_layout
                                                data   = REF #( t_row ) ).
    ENDCASE.

  ENDMETHOD.

  METHOD notifs_load.

    CLEAR: t_notif, category.
    strip->clear( ).
    TRY.
        source_get( )->notifs_read( EXPORTING filter   = VALUE #( plant = selection->range( name  = `PLANT`
                                                                                                   upper = abap_true )
                                                                  from  = CONV d( from )
                                                                  to    = CONV d( to ) )
                                    IMPORTING notifs   = t_notif
                                              messages = DATA(lt_message) ).
        strip->set_texts( val  = lt_message
                          type = `Error` ).
      CATCH cx_root INTO DATA(lx_error).
        strip->set( val  = lx_error->get_text( )
                    type = `Error` ).
    ENDTRY.
    chart_build( ).
    rows_build( ).
    t_cause = cause_tree( t_notif ).

  ENDMETHOD.

  METHOD chart_build.

    DATA lv_hours  TYPE zcerp_if_pm_ntf_source=>ty_hours.
    DATA lv_closed TYPE i.

    DATA(lv_label) = COND string( WHEN measure = c_measure-downtime THEN `Downtime in hours` ELSE `Notifications` ).
    s_chart = z2ui5_cl_cci_chartjs_cfg=>pareto(
                  items  = categories( notifs  = t_notif
                                       by      = by
                                       measure = measure )
                  label  = lv_label
                  cutoff = 80
                  title  = |{ lv_label } by { SWITCH string( by
                                                               WHEN c_by-part      THEN `Object part`
                                                               WHEN c_by-equipment THEN `Equipment`
                                                               ELSE `Damage code` ) }| ).
    " the line in English
    LOOP AT s_chart-data-datasets ASSIGNING FIELD-SYMBOL(<ls_dataset>) WHERE type = `line`.
      <ls_dataset>-label = `Cumulative share in %`.
    ENDLOOP.

    LOOP AT t_notif INTO DATA(ls_notif).
      lv_hours = lv_hours + ls_notif-downtime.
      IF ls_notif-completed = abap_true.
        lv_closed = lv_closed + 1.
      ENDIF.
    ENDLOOP.
    summary = |{ lines( t_notif ) } notifications, { lv_closed } of them completed, | &&
              |{ zabaputil_cl_util_util_context=>conv_number_to_string( val         = lv_hours
                                                                        sep_decimal = ',' ) } hours of downtime. | &&
              |A bar shows its notifications.|.

  ENDMETHOD.

  METHOD rows_build.

    CLEAR t_row.
    IF category IS INITIAL.
      list_title = `Notifications`.
      RETURN.
    ENDIF.
    LOOP AT t_notif INTO DATA(ls_notif).
      IF category_of( notif = ls_notif
                      by    = by ) <> category.
        CONTINUE.
      ENDIF.
      INSERT VALUE #( notif     = ls_notif-notif
                      date      = zabaputil_cl_util_util_context=>conv_date_to_string( val    = ls_notif-date
                                                                                       format = `DD.MM.YYYY` )
                      text      = ls_notif-text
                      equipment = ls_notif-equipment_text
                      cause     = |{ ls_notif-damage } / { ls_notif-part }|
                      downtime  = COND #( WHEN ls_notif-downtime IS NOT INITIAL
                                          THEN zabaputil_cl_util_util_context=>conv_number_to_string( val         = ls_notif-downtime
                                                                                                     sep_decimal = ',' ) )
                      status    = COND #( WHEN ls_notif-completed = abap_true THEN `completed`
                                          WHEN ls_notif-order IS NOT INITIAL THEN |Order { ls_notif-order }|
                                          ELSE `open` ) ) INTO TABLE t_row.
    ENDLOOP.
    list_title = |{ category }: { lines( t_row ) } notifications|.

  ENDMETHOD.

  METHOD layouts_init.

    row_layout = z2ui5_cl_utk_layo_manager=>factory(
        data     = REF #( t_row )
        control  = z2ui5_cl_utk_layo_manager=>m_table
        handle01 = zabaputil_cl_util_util_context=>rtti_get_classname_by_ref( me )
        handle02 = `NOTIFICATIONS`
        t_column = VALUE #( ( fname = `NOTIF`     text = `Notification` width = `7rem` )
                            ( fname = `DATE`      text = `Reported` width = `7rem` )
                            ( fname = `TEXT`      text = `Short text` )
                            ( fname = `EQUIPMENT` text = `Equipment` )
                            ( fname = `CAUSE`     text = `Damage code / object part` )
                            ( fname = `DOWNTIME`  text = `Downtime h` width = `6rem` halign = `End` )
                            ( fname = `STATUS`    text = `Status` width = `8rem` ) ) ).

  ENDMETHOD.

  METHOD source_get.

    IF source IS NOT BOUND.
      source = NEW zcerp_cl_pm_ntf_source_live( ).
    ENDIF.
    result = source.

  ENDMETHOD.

  METHOD category_of.

    result = SWITCH #( by
                       WHEN c_by-part      THEN notif-part
                       WHEN c_by-equipment THEN notif-equipment_text
                       ELSE notif-damage ).
    IF result IS INITIAL.
      result = `not specified`.
    ENDIF.

  ENDMETHOD.

  METHOD categories.

    LOOP AT notifs INTO DATA(ls_notif).
      DATA(lv_label) = category_of( notif = ls_notif
                                    by    = by ).
      DATA(lv_value) = COND z2ui5_cl_cci_chartjs_cfg=>ty_value( WHEN measure = c_measure-downtime
                                                                 THEN ls_notif-downtime
                                                                 ELSE 1 ).
      READ TABLE result ASSIGNING FIELD-SYMBOL(<ls_category>) WITH KEY label = lv_label.
      IF sy-subrc <> 0.
        INSERT VALUE #( label = lv_label ) INTO TABLE result ASSIGNING <ls_category>.
      ENDIF.
      <ls_category>-value = <ls_category>-value + lv_value.
    ENDLOOP.
    DELETE result WHERE value <= 0.
    SORT result BY value DESCENDING label.

  ENDMETHOD.

  METHOD cause_tree.

    TYPES:
      BEGIN OF ty_s_sum,
        part   TYPE string,
        damage TYPE string,
        count  TYPE i,
        hours  TYPE zcerp_if_pm_ntf_source=>ty_hours,
      END OF ty_s_sum.
    DATA lt_part   TYPE STANDARD TABLE OF ty_s_sum WITH EMPTY KEY.
    DATA lt_damage TYPE STANDARD TABLE OF ty_s_sum WITH EMPTY KEY.
    DATA ls_all    TYPE ty_s_sum.

    IF notifs IS INITIAL.
      RETURN.
    ENDIF.

    LOOP AT notifs INTO DATA(ls_notif).
      DATA(lv_part) = category_of( notif = ls_notif
                                   by    = c_by-part ).
      DATA(lv_damage) = category_of( notif = ls_notif
                                     by    = c_by-damage ).
      READ TABLE lt_part ASSIGNING FIELD-SYMBOL(<ls_part>) WITH KEY part = lv_part.
      IF sy-subrc <> 0.
        INSERT VALUE #( part = lv_part ) INTO TABLE lt_part ASSIGNING <ls_part>.
      ENDIF.
      READ TABLE lt_damage ASSIGNING FIELD-SYMBOL(<ls_damage>) WITH KEY part = lv_part damage = lv_damage.
      IF sy-subrc <> 0.
        INSERT VALUE #( part = lv_part damage = lv_damage ) INTO TABLE lt_damage ASSIGNING <ls_damage>.
      ENDIF.
      <ls_part>-count   = <ls_part>-count + 1.
      <ls_part>-hours   = <ls_part>-hours + ls_notif-downtime.
      <ls_damage>-count = <ls_damage>-count + 1.
      <ls_damage>-hours = <ls_damage>-hours + ls_notif-downtime.
      ls_all-count = ls_all-count + 1.
      ls_all-hours = ls_all-hours + ls_notif-downtime.
    ENDLOOP.
    SORT lt_part BY count DESCENDING part.
    SORT lt_damage BY part count DESCENDING damage.

    INSERT VALUE #( key   = `ROOT`
                    topic = `Notifications`
                    tags  = cause_tags( count = ls_all-count
                                        hours = ls_all-hours ) ) INTO TABLE result.
    LOOP AT lt_part INTO DATA(ls_part).
      DATA(lv_part_key) = |P{ sy-tabix }|.
      INSERT VALUE #( key    = lv_part_key
                      parent = `ROOT`
                      topic  = ls_part-part
                      tags   = cause_tags( count = ls_part-count
                                           hours = ls_part-hours ) ) INTO TABLE result.
      LOOP AT lt_damage INTO DATA(ls_damage) WHERE part = ls_part-part.
        INSERT VALUE #( key    = |{ lv_part_key }D{ sy-tabix }|
                        parent = lv_part_key
                        topic  = ls_damage-damage
                        tags   = cause_tags( count = ls_damage-count
                                             hours = ls_damage-hours ) ) INTO TABLE result.
      ENDLOOP.
    ENDLOOP.

  ENDMETHOD.

  METHOD cause_tags.

    " the tags of a topic are separated by commas: the hours with a point
    result = COND #( WHEN count = 1 THEN `1 notification`
                     ELSE |{ count } notifications| ).
    IF hours > 0.
      DATA(lv_hours) = zabaputil_cl_util_util_context=>conv_number_to_string_short( val         = hours
                                                                                   sep_decimal = '.' ).
      result = |{ result }, { lv_hours } h downtime|.
    ENDIF.

  ENDMETHOD.

ENDCLASS.
