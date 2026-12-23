"! <p class="shorttext synchronized" lang="en">Equipment - the app</p>
"!
"! Start with: <em>?app_start=zcerp_cl_pm_equi_app</em>
"! (with <em>&source=demo</em> for the sample plant 1000, without a system,
"! <em>&plant=...</em> for another plant and <em>&equipment=...</em> to open
"! an equipment)
"!
"! The technical objects of a plant as a hierarchy
"! (z2ui5_cl_cci_org_chart): the functional locations, the equipments
"! installed at them and the equipments below an equipment - an object with
"! open notifications in the colour of their highest priority. A click on
"! an equipment opens it below: its master data, its 3D model
"! (z2ui5_cl_cci_model_viewer) with the object parts of its notifications
"! in colour - a click on a part lists its notifications -, the readings of
"! a measuring point as a control chart (z2ui5_cl_cci_chartjs_cfg=>
"! control_chart( )) with the measurement range as the limits, and its
"! notifications of the last year. The screen and the code are English.
"!
"! The objects come from a <em>zcerp_if_pm_equi_source</em>:
"! zcerp_cl_pm_equi_source_live; the models from zcerp_cl_pm_equi_model.
"! With <em>source=demo</em> business-api answers with its mock
"! (zcerp_cl_99_app, the common entry, in every roundtrip).
CLASS zcerp_cl_pm_equi_app DEFINITION
  INHERITING FROM zcerp_cl_99_app
  PUBLIC
  FINAL
  CREATE PUBLIC.

  PUBLIC SECTION.

    TYPES:
      BEGIN OF ty_s_attr,
        label TYPE string,
        value TYPE string,
      END OF ty_s_attr.
    TYPES ty_t_attr TYPE STANDARD TABLE OF ty_s_attr WITH EMPTY KEY.

    TYPES:
      BEGIN OF ty_s_choice,
        key  TYPE string,
        text TYPE string,
      END OF ty_s_choice.
    TYPES ty_t_choice TYPE STANDARD TABLE OF ty_s_choice WITH EMPTY KEY.

    TYPES:
      BEGIN OF ty_s_row,
        notif  TYPE string,
        date   TYPE string,
        text   TYPE string,
        damage TYPE string,
        part   TYPE string,
        " completed or open, in words and its ValueState
        status TYPE z2ui5_cl_utk_layo_builder=>ty_s_cell_objstatus,
      END OF ty_s_row.
    TYPES ty_t_row TYPE STANDARD TABLE OF ty_s_row WITH EMPTY KEY.

    " ONLY bound data here - PUBLIC attributes are serialized every roundtrip
    DATA plant         TYPE string.
    DATA search        TYPE string.
    DATA t_node        TYPE z2ui5_cl_cci_org_chart=>ty_t_node.
    " the object selected in the hierarchy
    DATA selected      TYPE string.
    DATA has_equipment TYPE abap_bool.
    DATA head_title    TYPE string.
    DATA t_attr        TYPE ty_t_attr.
    DATA has_model     TYPE abap_bool.
    DATA model         TYPE string.
    DATA t_part        TYPE z2ui5_cl_cci_model_viewer=>ty_t_part.
    DATA t_part_name   TYPE z2ui5_cl_cci_model_viewer=>ty_t_part_name.
    DATA selected_part TYPE string.
    DATA reset         TYPE i.
    "! the note on the 3D model - a second strip, above the model
    DATA model_strip   TYPE REF TO z2ui5_cl_utk_msg_strip.
    DATA t_point_list  TYPE ty_t_choice.
    DATA point         TYPE string.
    DATA point_info    TYPE string.
    DATA s_chart       TYPE z2ui5_cl_cci_chartjs=>ty_chart.
    DATA list_title    TYPE string.
    DATA t_row         TYPE ty_t_row.
    " the layout of the notification list (ui-toolkit) - users arrange and save it
    DATA row_layout    TYPE REF TO z2ui5_cl_utk_layo_manager.

    "! The objects as the nodes of the hierarchy - an object whose parent is
    "! not among them is at the top
    CLASS-METHODS nodes_map
      IMPORTING
        objects       TYPE zcerp_if_pm_equi_source=>ty_t_object
      RETURNING
        VALUE(result) TYPE z2ui5_cl_cci_org_chart=>ty_t_node.

    "! The first object whose key or text contains the search, ignoring case
    CLASS-METHODS search_hit
      IMPORTING
        objects       TYPE zcerp_if_pm_equi_source=>ty_t_object
        search        TYPE string
      RETURNING
        VALUE(result) TYPE string.

    "! The parts of the model in the colour of the notifications on them:
    "! an open one red, else a completed one orange
    CLASS-METHODS parts_map
      IMPORTING
        !type         TYPE string
        notifs        TYPE zcerp_if_pm_equi_source=>ty_t_notif
      RETURNING
        VALUE(result) TYPE z2ui5_cl_cci_model_viewer=>ty_t_part.

    "! The limits of the control chart of a measuring point: its
    "! measurement range where it has one, else computed from the readings
    CLASS-METHODS limits_of
      IMPORTING
        !point        TYPE zcerp_if_pm_equi_source=>ty_s_point
        !values       TYPE z2ui5_cl_cci_chartjs_cfg=>ty_t_value
      RETURNING
        VALUE(result) TYPE z2ui5_cl_cci_chartjs_cfg=>ty_s_limits.

    METHODS constructor.

  PROTECTED SECTION.
    METHODS app_main REDEFINITION.
    DATA client      TYPE REF TO z2ui5_if_client.
    DATA source      TYPE REF TO zcerp_if_pm_equi_source.
    DATA t_object    TYPE zcerp_if_pm_equi_source=>ty_t_object.
    DATA s_header    TYPE zcerp_if_pm_equi_source=>ty_s_equipment.
    DATA t_point     TYPE zcerp_if_pm_equi_source=>ty_t_point.
    DATA t_notif     TYPE zcerp_if_pm_equi_source=>ty_t_notif.
    " the object part whose notifications are listed - empty: all
    DATA part_code   TYPE string.

    METHODS view_display.
    METHODS on_event.
    METHODS structure_load.
    METHODS object_select.
    METHODS equipment_load.
    METHODS chart_build.
    METHODS rows_build.
    "! The layout of the notification list - the columns and their texts
    METHODS layouts_init.
    METHODS source_get
      RETURNING
        VALUE(result) TYPE REF TO zcerp_if_pm_equi_source.

  PRIVATE SECTION.
ENDCLASS.


CLASS zcerp_cl_pm_equi_app IMPLEMENTATION.

  METHOD constructor.

    super->constructor( ).
    model_strip = z2ui5_cl_utk_msg_strip=>factory( ).

  ENDMETHOD.

  METHOD app_main.

    me->client = client.

    IF client->check_on_init( ).
      layouts_init( ).
      plant    = to_upper( client->get_start_param( `plant` ) ).
      selected = client->get_start_param( `equipment` ).
      IF plant IS INITIAL.
        plant = user_default( `IWK` ).
      ENDIF.
      IF selected IS INITIAL.
        selected = sample( `PM_EQUIPMENT` ).
      ENDIF.
      IF plant IS NOT INITIAL.
        structure_load( ).
        object_select( ).
      ELSE.
        strip->set( val  = `Please enter a plant.`
                    type = `Error` ).
      ENDIF.
      view_display( ).
    ELSEIF client->check_on_navigated( ).
      " back from the layout popup of the notification list
      z2ui5_cl_utk_layo_pop=>take_over( client = client layout = row_layout ).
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
        )->a( n = `xmlns:mvc`
              v = `sap.ui.core.mvc`
        )->a( n = `xmlns:core`
              v = `sap.ui.core` ).

    z2ui5_cl_cci=>xmlns( root ).

    DATA(page) = root->a( n = `displayBlock`
                          v = `true`
        )->a( n = `height`
              v = `100%`

        )->ele( `Page`
            )->a( n = `class` v = `erpPage erpWork` ).
    zcerp_cl_99_showcase=>toolbar( page = page title = `AI ERP Showcase` icon = `sap-icon://factory`
        back = COND #( WHEN client->check_app_prev_stack( ) = abap_true THEN client->_event_nav_app_leave( ) ) ).

    DATA(box) = zcerp_cl_99_showcase=>workspace( page = page app = `ZCERP_CL_PM_EQUI_APP`
        title = `Equipment` ).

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
                      v = `Plant`
                )->a( n = `labelFor`
                      v = `plant`
            )->tag( `Input`
                )->a( n = `id`
                      v = `plant`
                )->a( n = `value`
                      v = client->_bind( plant )
                )->a( n = `width`
                      v = `6rem`
        )->end(
        )->tag( `Button`
            )->a( n = `text`
                  v = `Read`
            )->a( n = `icon`
                  v = `sap-icon://refresh`
            )->a( n = `class`
                  v = `sapUiSmallMarginEnd`
            )->a( n = `press`
                  v = client->_event( `LOAD` )
        )->ele( `VBox`
            )->tag( `Label`
                )->a( n = `text`
                      v = `Search object`
                )->a( n = `labelFor`
                      v = `search`
            )->tag( `SearchField`
                )->a( n = `id`
                      v = `search`
                )->a( n = `value`
                      v = client->_bind( search )
                )->a( n = `placeholder`
                      v = `Number or description`
                )->a( n = `width`
                      v = `18rem`
                )->a( n = `search`
                      v = client->_event( `SEARCH` ) ).

    strip->set_output( client      = client
                       view        = box
                       style_class = `sapUiSmallMarginTop` ).

    DATA(chart_box) = box->ele( `VBox`
        )->a( n = `class`
              v = `sapUiSmallMarginTop` ).
    z2ui5_cl_cci_org_chart=>render(
        view        = chart_box
        nodes       = client->_bind( t_node )
        selectedkey = client->_bind( selected )
        height      = `340px`
        nodepress   = client->_event( val = `NODE`
                                      arg = `${$parameters>/key}` ) ).

    DATA(detail) = box->ele( `VBox`
        )->a( n = `visible`
              v = client->_bind( has_equipment )
        )->a( n = `class`
              v = `sapUiSmallMarginTop` ).

    detail->tag( `Title`
        )->a( n = `text`
              v = client->_bind( head_title )
        )->a( n = `level`
              v = `H2` ).

    DATA(upper) = detail->ele( `HBox`
        )->a( n = `wrap`
              v = `Wrap`
        )->a( n = `class`
              v = `sapUiSmallMarginTop` ).

    upper->ele( `VBox`
        )->a( n = `width`
              v = `36%`
        )->a( n = `class`
              v = `sapUiSmallMarginEnd`
        )->ele( `List`
            )->a( n = `items`
                  v = client->_bind( t_attr )
            )->tag( `DisplayListItem`
                )->a( n = `label`
                      v = `{LABEL}`
                )->a( n = `value`
                      v = `{VALUE}` ).

    DATA(model_box) = upper->ele( `VBox`
        )->a( n = `width`
              v = `60%` ).
    model_strip->set_output( client      = client
                             view        = model_box
                             style_class = `sapUiTinyMarginBottom` ).
    DATA(viewer_box) = model_box->ele( `VBox`
        )->a( n = `visible`
              v = client->_bind( has_model ) ).
    z2ui5_cl_cci_model_viewer=>render(
        view         = viewer_box
        value        = client->_bind( model )
        format       = z2ui5_cl_cci_model_viewer=>cs_format-gltf
        parts        = client->_bind( t_part )
        selectedpart = client->_bind( selected_part )
        partnames    = client->_bind( t_part_name )
        resettrigger = client->_bind( reset )
        height       = `340px`
        partpress    = client->_event( val = `PART`
                                       arg = `${$parameters>/name}` ) ).

    detail->ele( `HBox`
        )->a( n = `alignItems`
              v = `Center`
        )->a( n = `wrap`
              v = `Wrap`
        )->a( n = `class`
              v = `sapUiMediumMarginTop`
        )->tag( `Label`
            )->a( n = `text`
                  v = `Measuring point`
            )->a( n = `labelFor`
                  v = `point`
            )->a( n = `class`
                  v = `sapUiSmallMarginEnd`
        )->ele( `Select`
            )->a( n = `id`
                  v = `point`
            )->a( n = `items`
                  v = client->_bind( t_point_list )
            )->a( n = `selectedKey`
                  v = client->_bind( point )
            )->a( n = `change`
                  v = client->_event( `POINT` )
            )->a( n = `width`
                  v = `24rem`
            )->a( n = `class`
                  v = `sapUiSmallMarginEnd`
            )->tag( `core:Item`
                )->a( n = `key`
                      v = `{KEY}`
                )->a( n = `text`
                      v = `{TEXT}`
        )->end(
        )->tag( `Text`
            )->a( n = `text`
                  v = client->_bind( point_info ) ).

    z2ui5_cl_cci_chartjs=>render(
        view    = detail
        width   = `100%`
        height  = `300px`
        plugins = z2ui5_cl_cci_chartjs=>cs_plugin-annotation
        config  = client->_bind( val          = s_chart
                                 omit_initial = abap_true ) ).

    z2ui5_cl_utk_layo_builder=>xml_build_table(
        i_data             = REF #( t_row )
        i_no_data_text     = `No notifications in the last year.`
        i_xml              = detail->ele( `VBox`
                                 )->a( n = `class` v = `sapUiSmallMarginTop` )
        i_client           = client
        i_layout           = row_layout
        i_headertext       = client->_bind( list_title )
        i_col_sort         = abap_true
        i_t_toolbar_button = VALUE #( ( text  = `All notifications`
                                        press = client->_event( `ALL` ) ) ) ).

    client->view_display( view->stringify( ) ).

  ENDMETHOD.

  METHOD on_event.

    CASE client->get_event( ).
      WHEN `LOAD`.
        structure_load( ).
        object_select( ).
      WHEN `SEARCH`.
        DATA(lv_hit) = search_hit( objects = t_object
                                   search  = search ).
        IF lv_hit IS INITIAL.
          client->message_toast_display( |No object found for "{ search }".| ).
          RETURN.
        ENDIF.
        selected = lv_hit.
        object_select( ).
      WHEN `NODE`.
        selected = client->get_event_arg( ).
        object_select( ).
      WHEN `PART`.
        part_code = zcerp_cl_pm_equi_model=>part_code( type = s_header-type
                                                       node = client->get_event_arg( ) ).
        rows_build( ).
      WHEN `ALL`.
        CLEAR: part_code, selected_part.
        rows_build( ).
      WHEN `POINT`.
        chart_build( ).
      WHEN OTHERS.
        " the settings and the column sort of the notification list
        z2ui5_cl_utk_layo_pop=>on_event_layout( client = client
                                                layout = row_layout
                                                data   = REF #( t_row ) ).
    ENDCASE.

  ENDMETHOD.

  METHOD structure_load.

    CLEAR: t_object, t_node.
    strip->clear( ).
    TRY.
        source_get( )->structure_read( EXPORTING plant    = plant
                                       IMPORTING objects  = t_object
                                                 messages = DATA(lt_message) ).
        strip->set_texts( val  = lt_message
                          type = `Error` ).
      CATCH cx_root INTO DATA(lx_error).
        strip->set( val  = lx_error->get_text( )
                    type = `Error` ).
    ENDTRY.
    t_node = nodes_map( t_object ).
    IF strip->mv_text IS INITIAL AND t_object IS INITIAL.
      strip->set( val  = |Plant { plant } has no technical objects.|
                  type = `Error` ).
    ENDIF.

  ENDMETHOD.

  METHOD object_select.

    CLEAR: has_equipment, s_header, t_point, t_notif, part_code, selected_part.
    DATA(ls_object) = VALUE #( t_object[ key = selected ] OPTIONAL ).
    IF ls_object-kind <> zcerp_if_pm_equi_source=>c_kind-equipment.
      RETURN.
    ENDIF.
    equipment_load( ).

  ENDMETHOD.

  METHOD equipment_load.

    TRY.
        source_get( )->equipment_read( EXPORTING equipment = selected
                                       IMPORTING header    = s_header
                                                 points    = t_point
                                                 notifs    = t_notif
                                                 messages  = DATA(lt_message) ).
        strip->set_texts( val  = lt_message
                          type = `Error` ).
      CATCH cx_root INTO DATA(lx_error).
        strip->set( val  = lx_error->get_text( )
                    type = `Error` ).
    ENDTRY.
    IF s_header IS INITIAL.
      RETURN.
    ENDIF.
    has_equipment = abap_true.

    head_title = |Equipment { s_header-equipment } - { s_header-text }|.
    t_attr = VALUE #( ( label = `Equipment type`    value = s_header-type )
                      ( label = `Manufacturer`      value = s_header-manufacturer )
                      ( label = `Type / model`      value = s_header-model )
                      ( label = `Serial number`     value = s_header-serial )
                      ( label = `Year built`        value = s_header-built )
                      ( label = `Functional location` value = s_header-funct_loc )
                      ( label = `Superior`          value = s_header-superior )
                      ( label = `Maintenance plant` value = s_header-plant )
                      ( label = `ABC indicator`     value = s_header-abc )
                      ( label = `Acquisition`
                        value = COND #( WHEN s_header-acquired_on IS NOT INITIAL
                                        THEN |{ zabaputil_cl_util_util_context=>conv_date_to_string( val    = s_header-acquired_on
                                                                                                     format = `DD.MM.YYYY` ) }, | &&
                                             |{ zabaputil_cl_util_util_context=>conv_number_to_string( val           = s_header-value
                                                                                                       decimals      = 2
                                                                                                       sep_thousands = '.'
                                                                                                       sep_decimal   = ',' ) } { s_header-currency }| ) )
                      ( label = `Weight`
                        value = COND #( WHEN s_header-weight IS NOT INITIAL
                                        THEN |{ zabaputil_cl_util_util_context=>conv_number_to_string_short( s_header-weight ) } { s_header-weight_unit }| ) ) ).
    DELETE t_attr WHERE value IS INITIAL.

    model = zcerp_cl_pm_equi_model=>gltf( s_header-type ).
    has_model = xsdbool( model IS NOT INITIAL ).
    t_part = parts_map( type   = s_header-type
                        notifs = t_notif ).
    reset = reset + 1.
    model_strip->set( COND string( WHEN has_model = abap_false
                                   THEN |There is no 3D model yet for the equipment type { s_header-type }.|
                                   WHEN t_part IS INITIAL
                                   THEN `No damage to object parts in the last year.`
                                   ELSE `Red: object part with an open notification, orange: with a completed one. Clicking a part shows its notifications.` ) ).

    t_point_list = VALUE #( FOR ls_point IN t_point
                            ( key  = ls_point-point
                              text = |{ ls_point-text } ({ ls_point-unit })| ) ).
    point = VALUE #( t_point_list[ 1 ]-key OPTIONAL ).
    chart_build( ).
    rows_build( ).

  ENDMETHOD.

  METHOD chart_build.

    DATA lt_label TYPE string_table.
    DATA lt_value TYPE z2ui5_cl_cci_chartjs_cfg=>ty_t_value.

    CLEAR: s_chart, point_info.
    DATA(ls_point) = VALUE #( t_point[ point = point ] OPTIONAL ).
    IF ls_point IS INITIAL.
      point_info = `The equipment has no measuring points.`.
      RETURN.
    ENDIF.

    TRY.
        source_get( )->readings_read( EXPORTING point    = point
                                                from     = CONV d( zabaputil_cl_util_util_context=>time_get_user_now( )-date - 365 )
                                      IMPORTING readings = DATA(lt_reading)
                                                messages = DATA(lt_message) ).
        strip->set_texts( val  = lt_message
                          type = `Error` ).
      CATCH cx_root INTO DATA(lx_error).
        strip->set( val  = lx_error->get_text( )
                    type = `Error` ).
    ENDTRY.
    IF lt_reading IS INITIAL.
      point_info = `No measurements in the last year.`.
      RETURN.
    ENDIF.

    LOOP AT lt_reading INTO DATA(ls_reading).
      INSERT zabaputil_cl_util_util_context=>conv_date_to_string( val    = ls_reading-date
                                                                  format = `DD.MM.` ) INTO TABLE lt_label.
      INSERT ls_reading-value INTO TABLE lt_value.
    ENDLOOP.

    DATA(ls_limits) = limits_of( point  = ls_point
                                 values = lt_value ).
    DATA(lv_label) = COND string( WHEN ls_point-is_counter = abap_true
                                  THEN |Consumption per reading in { ls_point-unit }|
                                  ELSE |{ ls_point-text } in { ls_point-unit }| ).
    s_chart = z2ui5_cl_cci_chartjs_cfg=>control_chart( labels = lt_label
                                                       values = lt_value
                                                       limits = ls_limits
                                                       label  = lv_label ).

    DATA(lv_outside) = 0.
    LOOP AT lt_value INTO DATA(lv_value).
      IF lv_value > ls_limits-ucl OR lv_value < ls_limits-lcl.
        lv_outside = lv_outside + 1.
      ENDIF.
    ENDLOOP.
    point_info = |{ lines( lt_value ) } measurements, limits { zabaputil_cl_util_util_context=>conv_number_to_string_short( ls_limits-lcl ) } to | &&
                 |{ zabaputil_cl_util_util_context=>conv_number_to_string_short( ls_limits-ucl ) } { ls_point-unit }| &&
                 COND #( WHEN ls_point-has_min = abap_true OR ls_point-has_max = abap_true
                         THEN ` (measurement range)`
                         ELSE ` (calculated, 3 sigma)` ) &&
                 COND #( WHEN lv_outside > 0 THEN |, { lv_outside } outside| ) && `.`.

  ENDMETHOD.

  METHOD rows_build.

    CLEAR t_row.
    LOOP AT t_notif INTO DATA(ls_notif).
      IF part_code IS NOT INITIAL AND ls_notif-part_code <> part_code.
        CONTINUE.
      ENDIF.
      INSERT VALUE #( notif  = ls_notif-notif
                      date   = zabaputil_cl_util_util_context=>conv_date_to_string( val    = ls_notif-date
                                                                                    format = `DD.MM.YYYY` )
                      text   = ls_notif-text
                      damage = ls_notif-damage
                      part   = ls_notif-part
                      status = VALUE #( text  = COND #( WHEN ls_notif-completed = abap_true THEN `completed` ELSE `open` )
                                        state = COND #( WHEN ls_notif-completed = abap_true THEN `Success`
                                                        WHEN ls_notif-priority = `1` OR ls_notif-priority = `2` THEN `Error`
                                                        ELSE `Warning` ) ) ) INTO TABLE t_row.
    ENDLOOP.
    IF part_code IS INITIAL.
      list_title = |Notifications of the last year ({ lines( t_row ) })|.
    ELSE.
      DATA(lv_part) = VALUE #( t_notif[ part_code = part_code ]-part OPTIONAL ).
      list_title = |Notifications for object part { COND #( WHEN lv_part IS NOT INITIAL THEN lv_part ELSE part_code ) } ({ lines( t_row ) })|.
    ENDIF.

  ENDMETHOD.

  METHOD layouts_init.

    row_layout = z2ui5_cl_utk_layo_manager=>factory(
        data     = REF #( t_row )
        control  = z2ui5_cl_utk_layo_manager=>m_table
        handle01 = zabaputil_cl_util_util_context=>rtti_get_classname_by_ref( me )
        handle02 = `NOTIFICATIONS`
        t_column = VALUE #( ( fname = `NOTIF`  text = `Notification` width = `7rem` )
                            ( fname = `DATE`   text = `Reported` width = `7rem` )
                            ( fname = `TEXT`   text = `Short text` )
                            ( fname = `DAMAGE` text = `Damage code` )
                            ( fname = `PART`   text = `Object part` )
                            ( fname = `STATUS` text = `Status` width = `9rem` ) ) ).

  ENDMETHOD.

  METHOD source_get.

    IF source IS NOT BOUND.
      source = NEW zcerp_cl_pm_equi_source_live( ).
    ENDIF.
    result = source.

  ENDMETHOD.

  METHOD nodes_map.

    LOOP AT objects INTO DATA(ls_object).
      DATA(ls_node) = VALUE z2ui5_cl_cci_org_chart=>ty_s_node( key  = ls_object-key
                                                                name = ls_object-text ).
      IF line_exists( objects[ key = ls_object-parent ] ).
        ls_node-parent = ls_object-parent.
      ENDIF.
      IF ls_object-kind = zcerp_if_pm_equi_source=>c_kind-funct_loc.
        ls_node-title    = |Functional location { ls_object-key }|.
        ls_node-initials = `FL`.
        ls_node-color    = `#5b738b`.
      ELSE.
        ls_node-title    = |Equipment { ls_object-key }|.
        ls_node-initials = to_upper( substring( val = ls_object-type
                                                len = nmin( val1 = 2
                                                            val2 = strlen( ls_object-type ) ) ) ).
      ENDIF.
      IF ls_object-open_notifs > 0.
        ls_node-unit  = COND #( WHEN ls_object-open_notifs = 1 THEN `1 open notification`
                                ELSE |{ ls_object-open_notifs } open notifications| ).
        ls_node-state = COND #( WHEN ls_object-priority = `1` OR ls_object-priority = `2`
                                THEN z2ui5_cl_cci_org_chart=>cs_state-error
                                ELSE z2ui5_cl_cci_org_chart=>cs_state-warning ).
      ENDIF.
      INSERT ls_node INTO TABLE result.
    ENDLOOP.

  ENDMETHOD.

  METHOD search_hit.

    DATA(lv_search) = to_upper( condense( search ) ).
    IF lv_search IS INITIAL.
      RETURN.
    ENDIF.
    LOOP AT objects INTO DATA(ls_object).
      IF to_upper( ls_object-key ) CS lv_search OR to_upper( ls_object-text ) CS lv_search.
        result = ls_object-key.
        RETURN.
      ENDIF.
    ENDLOOP.

  ENDMETHOD.

  METHOD parts_map.

    LOOP AT notifs INTO DATA(ls_notif).
      IF ls_notif-part_code IS INITIAL.
        CONTINUE.
      ENDIF.
      LOOP AT zcerp_cl_pm_equi_model=>nodes( type      = type
                                             part_code = ls_notif-part_code ) INTO DATA(lv_node).
        READ TABLE result ASSIGNING FIELD-SYMBOL(<ls_part>) WITH KEY name = lv_node.
        IF sy-subrc <> 0.
          INSERT VALUE #( name  = lv_node
                          state = z2ui5_cl_cci_model_viewer=>cs_state-warning
                          label = ls_notif-part ) INTO TABLE result ASSIGNING <ls_part>.
        ENDIF.
        IF ls_notif-completed = abap_false.
          <ls_part>-state = z2ui5_cl_cci_model_viewer=>cs_state-error.
        ENDIF.
      ENDLOOP.
    ENDLOOP.

  ENDMETHOD.

  METHOD limits_of.

    result = z2ui5_cl_cci_chartjs_cfg=>control_limits( values ).
    IF point-has_max = abap_true.
      result-ucl = point-max.
    ENDIF.
    IF point-has_min = abap_true.
      result-lcl = point-min.
    ENDIF.
    IF point-has_min = abap_true AND point-has_max = abap_true.
      result-center = COND #( WHEN point-target IS NOT INITIAL
                              THEN point-target
                              ELSE ( point-min + point-max ) / 2 ).
    ENDIF.

  ENDMETHOD.

ENDCLASS.
