"! <p class="shorttext synchronized" lang="en">Production orders - the app</p>
"!
"! Start with: <em>?app_start=zcerp_cl_pp_ord_app</em>
"! (with <em>&source=demo</em> for the sample orders, without a system, and
"! <em>&plant=...&work_center=...</em> to search at once)
"!
"! What lies at my work center: the production orders of a plant, filtered
"! by work center, production scheduler, status and finish date. A tap on
"! an order shows its operations and components; from there the order is
"! released, its availability checked, it is completed technically - or
"! the confirmation app is called for it. The screen and the code are
"! English.
"!
"! The orders come from a <em>zcerp_if_pp_ord_source</em>:
"! zcerp_cl_pp_ord_source_live, which reads and posts through business-api.
"! With <em>source=demo</em> business-api answers with its mock - the six
"! sample orders of plant 1000 (zcerp_cl_99_app_source, set in every
"! roundtrip); the list starts with that plant. A posting changes the sample
"! orders for the session, and the confirmation called from here sees them.
CLASS zcerp_cl_pp_ord_app DEFINITION
  INHERITING FROM zcerp_cl_99_app
  PUBLIC
  FINAL
  CREATE PUBLIC.

  PUBLIC SECTION.

    " ONLY bound data here - PUBLIC attributes are serialized every roundtrip
    TYPES:
      BEGIN OF ty_s_row,
        order       TYPE string,
        " the material and its description
        material    TYPE z2ui5_cl_utk_layo_builder=>ty_s_cell_objident,
        work_center TYPE string,
        " delivered / ordered
        quantity    TYPE string,
        unit        TYPE string,
        start_date  TYPE string,
        finish_date TYPE string,
        " the status in words and its ValueState
        status      TYPE z2ui5_cl_utk_layo_builder=>ty_s_cell_objstatus,
      END OF ty_s_row,
      BEGIN OF ty_s_operation,
        operation   TYPE string,
        description TYPE string,
        work_center TYPE string,
        " confirmed yield / planned
        quantity    TYPE string,
        unit        TYPE string,
      END OF ty_s_operation,
      BEGIN OF ty_s_component,
        item        TYPE string,
        " the material and its description
        material    TYPE z2ui5_cl_utk_layo_builder=>ty_s_cell_objident,
        operation   TYPE string,
        quantity    TYPE string,
        withdrawn   TYPE string,
        unit        TYPE string,
        location    TYPE string,
        batch       TYPE string,
      END OF ty_s_component,
      BEGIN OF ty_s_key,
        key  TYPE string,
        text TYPE string,
      END OF ty_s_key.
    TYPES ty_t_row TYPE STANDARD TABLE OF ty_s_row WITH EMPTY KEY.
    TYPES ty_t_operation TYPE STANDARD TABLE OF ty_s_operation WITH EMPTY KEY.
    TYPES ty_t_component TYPE STANDARD TABLE OF ty_s_component WITH EMPTY KEY.
    TYPES ty_t_key TYPE STANDARD TABLE OF ty_s_key WITH EMPTY KEY.

    " the filter
    DATA selection TYPE REF TO z2ui5_cl_utk_var_filter.
    DATA status      TYPE string VALUE `OPEN`.
    " yyyyMMdd, as the DatePicker hands it over
    DATA finish_to   TYPE string.
    DATA t_status    TYPE ty_t_key.

    " the list
    DATA t_row        TYPE ty_t_row.
    DATA list_title   TYPE string.
    " the same orders as bars on a plan board, one row per work center
    " (z2ui5_cl_cci_gantt) - a tap on a bar opens the order like the list
    DATA t_task       TYPE z2ui5_cl_cci_gantt=>ty_t_task.
    DATA t_lane       TYPE z2ui5_cl_cci_gantt=>ty_t_row.
    " Day or Week - the SegmentedButton and the board share the binding
    DATA plan_mode    TYPE string VALUE `Day`.

    " the order tapped
    DATA has_detail    TYPE abap_bool.
    DATA detail_title  TYPE string.
    DATA detail_text   TYPE string.
    DATA detail_status TYPE string.
    " ObjectStatus takes no empty state
    DATA detail_state  TYPE string VALUE `None`.
    DATA can_release   TYPE abap_bool.
    DATA can_check     TYPE abap_bool.
    DATA can_complete  TYPE abap_bool.
    DATA t_operation   TYPE ty_t_operation.
    DATA t_component   TYPE ty_t_component.
    " the layouts of the lists (ui-toolkit) - users arrange and save them
    DATA row_layout       TYPE REF TO z2ui5_cl_utk_layo_manager.
    DATA operation_layout TYPE REF TO z2ui5_cl_utk_layo_manager.
    DATA component_layout TYPE REF TO z2ui5_cl_utk_layo_manager.

    "! The rows of the list: quantities, dates and the status in words
    CLASS-METHODS rows_map
      IMPORTING
        orders        TYPE zcerp_if_pp_ord_source=>ty_t_order
      RETURNING
        VALUE(result) TYPE ty_t_row.

    "! The plan board: a bar per order with a start and a finish date, from
    "! start to finish, its progress what was delivered; a row per work center
    CLASS-METHODS plan_map
      IMPORTING
        orders TYPE zcerp_if_pp_ord_source=>ty_t_order
      EXPORTING
        tasks  TYPE z2ui5_cl_cci_gantt=>ty_t_task
        rows   TYPE z2ui5_cl_cci_gantt=>ty_t_row.

    "! The status of an order in words
    CLASS-METHODS status_word
      IMPORTING
        order         TYPE zcerp_if_pp_ord_source=>ty_s_order
      RETURNING
        VALUE(result) TYPE string.

    "! The ValueState the status of an order is shown in: missing parts
    "! Error, released Success, anything else None
    CLASS-METHODS status_state
      IMPORTING
        order         TYPE zcerp_if_pp_ord_source=>ty_s_order
      RETURNING
        VALUE(result) TYPE string.

  PROTECTED SECTION.
    METHODS app_main REDEFINITION.
    DATA client      TYPE REF TO z2ui5_if_client.
    " the source, kept over the roundtrips
    DATA source      TYPE REF TO zcerp_if_pp_ord_source.
    " the order tapped
    DATA order       TYPE string.

    METHODS view_display.
    METHODS layouts_init.
    METHODS on_event.
    METHODS orders_load.
    METHODS detail_load.
    METHODS action_run
      IMPORTING
        action TYPE string.
    METHODS confirm_call.
    METHODS source_get
      RETURNING
        VALUE(result) TYPE REF TO zcerp_if_pp_ord_source.

  PRIVATE SECTION.
ENDCLASS.


CLASS zcerp_cl_pp_ord_app IMPLEMENTATION.

  METHOD app_main.

    me->client = client.

    IF client->check_on_init( ).
      selection = z2ui5_cl_utk_var_filter=>factory_by_fields(
          fields = VALUE #( ( name = `PLANT`       label = `Plant` )
                            ( name = `WORK_CENTER` label = `Work center` )
                            ( name = `SCHEDULER`   label = `Production scheduler` ) )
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
      t_status = VALUE #( ( key = zcerp_if_pp_ord_source=>c_status-open     text = `Open` )
                          ( key = zcerp_if_pp_ord_source=>c_status-created  text = `Created` )
                          ( key = zcerp_if_pp_ord_source=>c_status-released text = `Released` )
                          ( key = `ALL`                                     text = `All` ) ).
      IF selection->is_empty( ) = abap_false.
        orders_load( ).
      ELSE.
        strip->set( `Please enter a plant, a work center or a production scheduler and search.` ).
      ENDIF.
      layouts_init( ).
      view_display( ).
    ELSEIF client->check_on_navigated( ).
      " back from the dialog of a select-option, or from a popup of the app
      IF selection->main( client ) = abap_false.
        z2ui5_cl_utk_layo_pop=>take_over( client = client layout = row_layout ).
        z2ui5_cl_utk_layo_pop=>take_over( client = client layout = operation_layout ).
        z2ui5_cl_utk_layo_pop=>take_over( client = client layout = component_layout ).
        " back from the confirmation: what was confirmed shows in the order
        IF has_detail = abap_true.
          detail_load( ).
        ENDIF.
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

    DATA(box) = zcerp_cl_99_showcase=>workspace( page = page app = `ZCERP_CL_PP_ORD_APP`
        title = `Production orders` ).

    selection->set_output( client = client
                           view   = box ).

    box->ele( `HBox`
        )->a( n = `alignItems` v = `End`
        )->a( n = `wrap`       v = `Wrap`



        )->ele( `VBox`
            )->a( n = `class` v = `sapUiSmallMarginEnd`
            )->tag( `Label`
                )->a( n = `text`     v = `Status`
                )->a( n = `labelFor` v = `status`
            )->ele( `Select`
                )->a( n = `id`          v = `status`
                )->a( n = `selectedKey` v = client->_bind( status )
                )->a( n = `items`       v = client->_bind( t_status )
                )->a( n = `width`       v = `9rem`
                )->tag( n = `Item` ns = `core`
                    )->a( n = `key`  v = `{KEY}`
                    )->a( n = `text` v = `{TEXT}`
            )->end(
        )->end(

        )->ele( `VBox`
            )->a( n = `class` v = `sapUiSmallMarginEnd`
            )->tag( `Label`
                )->a( n = `text`     v = `Finish to`
                )->a( n = `labelFor` v = `finishTo`
            )->tag( `DatePicker`
                )->a( n = `id`            v = `finishTo`
                )->a( n = `value`         v = client->_bind( finish_to )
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

    z2ui5_cl_utk_layo_builder=>xml_build_table(
        i_data         = REF #( t_row )
        i_no_data_text = `No orders`
        i_xml          = box->ele( `VBox`
                             )->a( n = `class` v = `sapUiSmallMarginTop` )
        i_client       = client
        i_layout       = row_layout
        i_headertext   = client->_bind( list_title )
        i_col_sort     = abap_true
        i_col_type     = `Navigation`
        i_col_bind_to  = `ORDER` ).

    DATA(plan) = box->ele( `Panel`
        )->a( n = `headerText` v = `Planning board by work center`
        )->a( n = `expandable` v = `true`
        )->a( n = `expanded`   v = `true`
        )->a( n = `visible`    v = `{= ${` && client->_bind_path( t_task ) && `}.length > 0 }`
        )->a( n = `class`      v = `sapUiSmallMarginTop` ).

    plan->ele( `HBox`
        )->a( n = `justifyContent` v = `End`
        )->ele( `SegmentedButton`
            )->a( n = `selectedKey` v = client->_bind( plan_mode )
            )->ele( `items`
                )->tag( `SegmentedButtonItem`
                    )->a( n = `key`  v = z2ui5_cl_cci_gantt=>cs_view_mode-day
                    )->a( n = `text` v = `Days`
                )->tag( `SegmentedButtonItem`
                    )->a( n = `key`  v = z2ui5_cl_cci_gantt=>cs_view_mode-week
                    )->a( n = `text` v = `Weeks` ).

    z2ui5_cl_cci_gantt=>render(
        view      = plan
        tasks     = client->_bind( t_task )
        rows      = client->_bind( t_lane )
        viewmode  = client->_bind( plan_mode )
        language  = `en`
        taskpress = client->_event( val = `PLAN_TASK`
                                    arg = `${$parameters>/key}` ) ).

    DATA(detail) = box->ele( `VBox`
        )->a( n = `visible` v = client->_bind( has_detail )
        )->a( n = `class`   v = `sapUiMediumMarginTop` ).

    detail->tag( `Title`
        )->a( n = `text`  v = client->_bind( detail_title )
        )->a( n = `level` v = `H3` ).
    detail->tag( `Text`
        )->a( n = `text` v = client->_bind( detail_text ) ).
    detail->tag( `ObjectStatus`
        )->a( n = `text`  v = client->_bind( detail_status )
        )->a( n = `state` v = client->_bind( detail_state ) ).

    detail->ele( `HBox`
        )->a( n = `wrap`  v = `Wrap`
        )->a( n = `class` v = `sapUiSmallMarginTop`
        )->tag( `Button`
            )->a( n = `text`    v = `Release`
            )->a( n = `icon`    v = `sap-icon://begin`
            )->a( n = `enabled` v = client->_bind( can_release )
            )->a( n = `press`   v = client->_event( `RELEASE` )
            )->a( n = `class`   v = `sapUiTinyMarginEnd`
        )->tag( `Button`
            )->a( n = `text`    v = `Check availability`
            )->a( n = `icon`    v = `sap-icon://inspection`
            )->a( n = `enabled` v = client->_bind( can_check )
            )->a( n = `press`   v = client->_event( `CHECK` )
            )->a( n = `class`   v = `sapUiTinyMarginEnd`
        )->tag( `Button`
            )->a( n = `text`    v = `Complete technically`
            )->a( n = `icon`    v = `sap-icon://locked`
            )->a( n = `enabled` v = client->_bind( can_complete )
            )->a( n = `press`   v = client->_event( `COMPLETE` )
            )->a( n = `class`   v = `sapUiTinyMarginEnd`
        )->tag( `Button`
            )->a( n = `text`    v = `Confirm`
            )->a( n = `icon`    v = `sap-icon://complete`
            )->a( n = `type`    v = `Emphasized`
            )->a( n = `enabled` v = client->_bind( can_complete )
            )->a( n = `press`   v = client->_event( `CONFIRM` ) ).

    z2ui5_cl_utk_layo_builder=>xml_build_table(
        i_data         = REF #( t_operation )
        i_no_data_text = `No operations`
        i_xml          = detail->ele( `VBox`
                             )->a( n = `class` v = `sapUiSmallMarginTop` )
        i_client       = client
        i_layout       = operation_layout
        i_headertext   = `Operations`
        i_col_sort     = abap_true ).

    z2ui5_cl_utk_layo_builder=>xml_build_table(
        i_data         = REF #( t_component )
        i_no_data_text = `No components`
        i_xml          = detail->ele( `VBox`
                             )->a( n = `class` v = `sapUiSmallMarginTop` )
        i_client       = client
        i_layout       = component_layout
        i_headertext   = `Components`
        i_col_sort     = abap_true ).

    client->view_display( view->stringify( ) ).

  ENDMETHOD.

  METHOD layouts_init.

    DATA(lv_app) = zabaputil_cl_util_util_context=>rtti_get_classname_by_ref( me ).

    row_layout = z2ui5_cl_utk_layo_manager=>factory(
        data     = REF #( t_row )
        control  = z2ui5_cl_utk_layo_manager=>m_table
        handle01 = lv_app
        handle02 = `ORDERS`
        t_column = VALUE #( ( fname = `ORDER`       text = `Order` width = `7rem` )
                            ( fname = `MATERIAL`    text = `Material` )
                            ( fname = `WORK_CENTER` text = `Work center` width = `8rem` )
                            ( fname = `QUANTITY`    text = `Delivered / target` width = `9rem` halign = `End` )
                            ( fname = `UNIT`        text = `Unit` width = `5rem` )
                            ( fname = `START_DATE`  text = `Start` width = `7rem` )
                            ( fname = `FINISH_DATE` text = `Finish` width = `7rem` )
                            ( fname = `STATUS`      text = `Status` width = `12rem` ) ) ).

    operation_layout = z2ui5_cl_utk_layo_manager=>factory(
        data     = REF #( t_operation )
        control  = z2ui5_cl_utk_layo_manager=>m_table
        handle01 = lv_app
        handle02 = `OPERATIONS`
        t_column = VALUE #( ( fname = `OPERATION`   text = `Operation` width = `6rem` )
                            ( fname = `DESCRIPTION` text = `Description` )
                            ( fname = `WORK_CENTER` text = `Work center` width = `8rem` )
                            ( fname = `QUANTITY`    text = `Yield / target` width = `10rem` halign = `End` )
                            ( fname = `UNIT`        text = `Unit` width = `5rem` ) ) ).

    component_layout = z2ui5_cl_utk_layo_manager=>factory(
        data     = REF #( t_component )
        control  = z2ui5_cl_utk_layo_manager=>m_table
        handle01 = lv_app
        handle02 = `COMPONENTS`
        t_column = VALUE #( ( fname = `ITEM`      text = `Position` width = `5rem` )
                            ( fname = `MATERIAL`  text = `Material` )
                            ( fname = `OPERATION` text = `Operation` width = `6rem` )
                            ( fname = `QUANTITY`  text = `Requirement` width = `7rem` halign = `End` )
                            ( fname = `WITHDRAWN` text = `Withdrawn` width = `7rem` halign = `End` )
                            ( fname = `UNIT`      text = `Unit` width = `5rem` )
                            ( fname = `LOCATION`  text = `Stor. loc.` width = `6rem` )
                            ( fname = `BATCH`     text = `Batch` width = `8rem` ) ) ).

  ENDMETHOD.

  METHOD on_event.

    CASE client->get_event( ).
      WHEN `SEARCH`.
        orders_load( ).
      WHEN `ROW_SELECT` OR `PLAN_TASK`.
        " the row of an order - the event of ui-toolkit's list - or its bar
        order = client->get_event_arg( ).
        strip->clear( ).
        detail_load( ).
      WHEN `RELEASE` OR `CHECK` OR `COMPLETE`.
        action_run( client->get_event( ) ).
      WHEN `CONFIRM`.
        confirm_call( ).
      WHEN OTHERS.
        " the settings and the column sort of the lists
        z2ui5_cl_utk_layo_pop=>on_event_layout( client = client
                                                layout = row_layout
                                                data   = REF #( t_row ) ).
        z2ui5_cl_utk_layo_pop=>on_event_layout( client = client
                                                layout = operation_layout
                                                data   = REF #( t_operation ) ).
        z2ui5_cl_utk_layo_pop=>on_event_layout( client = client
                                                layout = component_layout
                                                data   = REF #( t_component ) ).
    ENDCASE.

  ENDMETHOD.

  METHOD source_get.

    " one source: what it reads - a system or the sample data - is said by
    " zcerp_cl_99_app_source at the start of the roundtrip
    IF source IS NOT BOUND.
      source = NEW zcerp_cl_pp_ord_source_live( ).
    ENDIF.
    result = source.

  ENDMETHOD.

  METHOD orders_load.

    CLEAR: t_row, list_title, t_task, t_lane.
    has_detail = abap_false.
    strip->clear( ).


    TRY.
        source_get( )->orders_read( EXPORTING filter   = VALUE #( plant       = selection->range( name  = `PLANT`
                                                                                                  upper = abap_true )
                                                                  work_center = selection->range( name  = `WORK_CENTER`
                                                                                                  upper = abap_true )
                                                                  scheduler   = selection->range( name  = `SCHEDULER`
                                                                                                  upper = abap_true )
                                                                  status      = COND #( WHEN status <> `ALL` THEN status )
                                                                  finish_to   = CONV d( finish_to ) )
                                    IMPORTING orders   = DATA(lt_order)
                                              messages = DATA(lt_message) ).
        IF lt_message IS NOT INITIAL.
          strip->set_texts( val  = lt_message
                            type = `Error` ).
          RETURN.
        ENDIF.

        t_row = rows_map( lt_order ).
        plan_map( EXPORTING orders = lt_order
                  IMPORTING tasks  = t_task
                            rows   = t_lane ).
        list_title = |Production orders ({ lines( t_row ) })|.

      CATCH cx_root INTO DATA(lx_error).
        strip->set( val  = lx_error->get_text( )
                    type = `Error` ).
    ENDTRY.

  ENDMETHOD.

  METHOD detail_load.

    CLEAR: t_operation, t_component, detail_title, detail_text, detail_status,
           can_release, can_check, can_complete.
    detail_state = `None`.
    has_detail = abap_false.

    IF order IS INITIAL.
      RETURN.
    ENDIF.

    TRY.
        source_get( )->order_read( EXPORTING order      = order
                                   IMPORTING header     = DATA(ls_order)
                                             operations = DATA(lt_operation)
                                             components = DATA(lt_component)
                                             messages   = DATA(lt_message) ).
        IF lt_message IS NOT INITIAL.
          strip->set_texts( val  = lt_message
                            type = `Error` ).
          RETURN.
        ENDIF.

        DATA(lv_delivered) = zabaputil_cl_util_util_context=>conv_number_to_string_short( ls_order-delivered ).
        DATA(lv_quantity)  = zabaputil_cl_util_util_context=>conv_number_to_string_short( ls_order-quantity ).
        DATA(lv_start)     = COND string( WHEN ls_order-start_date IS NOT INITIAL
                                          THEN zabaputil_cl_util_util_context=>conv_date_to_string( val    = ls_order-start_date
                                                                                                    format = `DD.MM.YYYY` ) ).
        DATA(lv_finish)    = COND string( WHEN ls_order-finish_date IS NOT INITIAL
                                          THEN zabaputil_cl_util_util_context=>conv_date_to_string( val    = ls_order-finish_date
                                                                                                    format = `DD.MM.YYYY` ) ).
        detail_title  = |Order { ls_order-order } - { ls_order-material } { ls_order-description }|.
        detail_text   = |Plant { ls_order-plant }, production scheduler { ls_order-scheduler }, | &&
                        |{ lv_delivered } of { lv_quantity } { ls_order-unit } delivered, { lv_start } to { lv_finish }|.
        detail_status = status_word( ls_order ).
        detail_state  = status_state( ls_order ).
        can_release   = xsdbool( ls_order-released = abap_false AND ls_order-completed = abap_false ).
        can_check     = xsdbool( ls_order-completed = abap_false ).
        can_complete  = xsdbool( ls_order-released = abap_true AND ls_order-completed = abap_false ).

        LOOP AT lt_operation INTO DATA(ls_operation).
          INSERT VALUE #( operation   = ls_operation-operation
                          description = ls_operation-description
                          work_center = ls_operation-work_center
                          quantity    = |{ zabaputil_cl_util_util_context=>conv_number_to_string_short( ls_operation-yield ) } / { zabaputil_cl_util_util_context=>conv_number_to_string_short( ls_operation-quantity ) }|
                          unit        = ls_operation-unit ) INTO TABLE t_operation.
        ENDLOOP.
        LOOP AT lt_component INTO DATA(ls_component).
          INSERT VALUE #( item        = ls_component-item
                          material    = VALUE #( title = ls_component-material
                                                 text  = ls_component-description )
                          operation   = ls_component-operation
                          quantity    = zabaputil_cl_util_util_context=>conv_number_to_string_short( ls_component-quantity )
                          withdrawn   = zabaputil_cl_util_util_context=>conv_number_to_string_short( ls_component-withdrawn )
                          unit        = ls_component-unit
                          location    = ls_component-location
                          batch       = ls_component-batch ) INTO TABLE t_component.
        ENDLOOP.
        has_detail = abap_true.

      CATCH cx_root INTO DATA(lx_error).
        strip->set( val  = lx_error->get_text( )
                    type = `Error` ).
    ENDTRY.

  ENDMETHOD.

  METHOD action_run.

    DATA lt_message TYPE string_table.
    DATA lv_error   TYPE abap_bool.

    IF order IS INITIAL.
      RETURN.
    ENDIF.

    TRY.
        CASE action.
          WHEN `RELEASE`.
            source_get( )->release( EXPORTING order    = order
                                    IMPORTING messages = lt_message
                                              is_error = lv_error ).
          WHEN `CHECK`.
            source_get( )->availability_check( EXPORTING order    = order
                                               IMPORTING messages = lt_message
                                                         is_error = lv_error ).
          WHEN `COMPLETE`.
            source_get( )->complete( EXPORTING order    = order
                                     IMPORTING messages = lt_message
                                               is_error = lv_error ).
        ENDCASE.
      CATCH cx_root INTO DATA(lx_error).
        lv_error   = abap_true.
        lt_message = VALUE #( ( lx_error->get_text( ) ) ).
    ENDTRY.

    DATA(lv_order) = order.
    IF lv_error = abap_false AND t_row IS NOT INITIAL.
      orders_load( ).
    ENDIF.
    order = lv_order.
    detail_load( ).

    DATA(lv_type) = COND string( WHEN lv_error = abap_true THEN `Error` ELSE `Success` ).
    IF lv_error = abap_false AND action = `CHECK` AND detail_state = `Error`.
      lv_type = `Warning`.
    ENDIF.
    strip->set_texts( val  = lt_message
                      type = lv_type ).

  ENDMETHOD.

  METHOD confirm_call.

    IF order IS INITIAL.
      RETURN.
    ENDIF.

    client->nav_app_call( zcerp_cl_pp_conf_app=>factory( order       = order
                                                         source_kind = source_kind ) ).

  ENDMETHOD.

  METHOD rows_map.

    LOOP AT orders INTO DATA(ls_order).
      INSERT VALUE #( order       = ls_order-order
                      material    = VALUE #( title = ls_order-material
                                             text  = ls_order-description )
                      work_center = ls_order-work_center
                      quantity    = |{ zabaputil_cl_util_util_context=>conv_number_to_string_short( ls_order-delivered ) } / { zabaputil_cl_util_util_context=>conv_number_to_string_short( ls_order-quantity ) }|
                      unit        = ls_order-unit
                      start_date  = COND string( WHEN ls_order-start_date IS NOT INITIAL THEN zabaputil_cl_util_util_context=>conv_date_to_string( val = ls_order-start_date format = `DD.MM.YYYY` ) )
                      finish_date = COND string( WHEN ls_order-finish_date IS NOT INITIAL THEN zabaputil_cl_util_util_context=>conv_date_to_string( val = ls_order-finish_date format = `DD.MM.YYYY` ) )
                      status      = VALUE #( text  = status_word( ls_order )
                                             state = status_state( ls_order ) ) ) INTO TABLE result.
    ENDLOOP.

  ENDMETHOD.

  METHOD plan_map.

    CLEAR: tasks, rows.
    LOOP AT orders INTO DATA(ls_order) WHERE start_date IS NOT INITIAL AND finish_date IS NOT INITIAL.
      DATA(lv_row) = COND string( WHEN ls_order-work_center IS NOT INITIAL THEN ls_order-work_center ELSE `-` ).
      IF NOT line_exists( rows[ key = lv_row ] ).
        INSERT VALUE #( key  = lv_row
                        text = COND #( WHEN ls_order-work_center IS NOT INITIAL
                                       THEN |Work center { ls_order-work_center }|
                                       ELSE `without work center` )
                        info = |Plant { ls_order-plant }| ) INTO TABLE rows.
      ENDIF.
      DATA(lv_progress) = COND i( WHEN ls_order-quantity > 0
                                  THEN nmin( val1 = 100
                                             val2 = round( val = ls_order-delivered * 100 / ls_order-quantity
                                                           dec = 0 ) ) ).
      DATA(lv_state) = status_state( ls_order ).
      INSERT VALUE #( key      = ls_order-order
                      row      = lv_row
                      name     = |{ ls_order-order } { ls_order-material } - { status_word( ls_order ) }|
                      start    = z2ui5_cl_cci_gantt=>date( ls_order-start_date )
                      end      = z2ui5_cl_cci_gantt=>date( COND #( WHEN ls_order-finish_date < ls_order-start_date
                                                                     THEN ls_order-start_date
                                                                     ELSE ls_order-finish_date ) )
                      progress = lv_progress
                      state    = COND #( WHEN lv_state <> `None` THEN lv_state ) ) INTO TABLE tasks.
    ENDLOOP.
    SORT rows BY key.

  ENDMETHOD.

  METHOD status_word.

    IF order-completed = abap_true.
      result = `Technically completed`.
    ELSEIF order-released = abap_true.
      result = `Released`.
    ELSE.
      result = `Created`.
    ENDIF.

    CASE order-availability.
      WHEN zcerp_if_pp_ord_source=>c_avail-missing.
        result = |{ result }, missing parts|.
      WHEN zcerp_if_pp_ord_source=>c_avail-ok.
        IF order-completed = abap_false.
          result = |{ result }, material available|.
        ENDIF.
    ENDCASE.

  ENDMETHOD.

  METHOD status_state.

    IF order-completed = abap_true.
      result = `None`.
    ELSEIF order-availability = zcerp_if_pp_ord_source=>c_avail-missing.
      result = `Error`.
    ELSEIF order-released = abap_true.
      result = `Success`.
    ELSE.
      result = `None`.
    ENDIF.

  ENDMETHOD.

ENDCLASS.
