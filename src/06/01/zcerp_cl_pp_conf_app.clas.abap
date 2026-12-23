"! <p class="shorttext synchronized" lang="en">Confirmation - the app</p>
"!
"! Start with: <em>?app_start=zcerp_cl_pp_conf_app</em>
"! (with <em>&source=demo</em> for the sample orders, without a system, and
"! <em>&order=...</em> to open an order at once) - or from the list of
"! production orders, zcerp_cl_pp_ord_app.
"!
"! The confirmation at the machine: scan the order, or order and operation
"! as 1000101/0020. The system proposes yield and times for the operation;
"! they can be changed, scrap is given with its reason, a partial or a
"! final confirmation is posted. Below, the operations with what was
"! confirmed so far, and the confirmations of the order - each one can be
"! cancelled. The screen and the code are English.
"!
"! Reads and posts through a <em>zcerp_if_pp_conf_source</em>:
"! zcerp_cl_pp_conf_source_live, through business-api. With
"! <em>source=demo</em> business-api answers with its mock - the sample
"! orders of plant 1000 (zcerp_cl_99_app, the common entry, in every roundtrip). A
"! confirmation changes them for the session; called from the list of
"! orders the app works on the same sample orders as the list.
CLASS zcerp_cl_pp_conf_app DEFINITION
  INHERITING FROM zcerp_cl_99_app
  PUBLIC
  FINAL
  CREATE PUBLIC.

  PUBLIC SECTION.

    " ONLY bound data here - PUBLIC attributes are serialized every roundtrip
    TYPES:
      " the button of a row - a button of ui-toolkit's layouts that can be
      " switched off (i_t_cell_control)
      BEGIN OF ty_s_row_button,
        text        TYPE string,
        icon        TYPE string,
        type        TYPE string,
        enabled     TYPE abap_bool,
        press       TYPE string,
        press_value TYPE string,
      END OF ty_s_row_button,
      BEGIN OF ty_s_operation,
        operation   TYPE string,
        description TYPE string,
        work_center TYPE string,
        " confirmed yield / planned
        quantity    TYPE string,
        scrap       TYPE string,
        unit        TYPE string,
        status      TYPE z2ui5_cl_utk_layo_builder=>ty_s_cell_objstatus,
      END OF ty_s_operation,
      BEGIN OF ty_s_confirmation,
        id           TYPE string,
        operation    TYPE string,
        yield        TYPE string,
        scrap        TYPE string,
        unit         TYPE string,
        posting_date TYPE string,
        created_by   TYPE string,
        " partial, final or cancelled
        kind         TYPE z2ui5_cl_utk_layo_builder=>ty_s_cell_objstatus,
        cancel       TYPE ty_s_row_button,
      END OF ty_s_confirmation,
      BEGIN OF ty_s_key,
        key  TYPE string,
        text TYPE string,
      END OF ty_s_key.
    TYPES ty_t_operation TYPE STANDARD TABLE OF ty_s_operation WITH EMPTY KEY.
    TYPES ty_t_confirmation TYPE STANDARD TABLE OF ty_s_confirmation WITH EMPTY KEY.
    TYPES ty_t_key TYPE STANDARD TABLE OF ty_s_key WITH EMPTY KEY.

    " what was scanned and the order it named
    DATA scan         TYPE string.
    DATA has_order    TYPE abap_bool.
    DATA order_title  TYPE string.
    DATA order_text   TYPE string.
    DATA order_status TYPE string.
    DATA can_post     TYPE abap_bool.

    " the confirmation being entered - numbers as typed
    DATA operation    TYPE string.
    DATA t_op_key     TYPE ty_t_key.
    DATA yield        TYPE string.
    DATA scrap        TYPE string.
    DATA scrap_reason TYPE string.
    DATA t_reason     TYPE zcerp_if_pp_conf_source=>ty_t_reason.
    DATA setup        TYPE string.
    DATA machine      TYPE string.
    DATA labor        TYPE string.
    DATA unit         TYPE string.
    DATA time_unit    TYPE string.
    DATA final        TYPE abap_bool.
    DATA text         TYPE string.

    DATA t_operation    TYPE ty_t_operation.
    DATA t_confirmation TYPE ty_t_confirmation.
    " the layouts of the lists (ui-toolkit) - users arrange and save them
    DATA operation_layout    TYPE REF TO z2ui5_cl_utk_layo_manager.
    DATA confirmation_layout TYPE REF TO z2ui5_cl_utk_layo_manager.

    "! The app for one order - what the list of orders calls
    "! @parameter source_kind | the start parameter source of the list - demo: the sample data
    CLASS-METHODS factory
      IMPORTING
        order         TYPE string
        source_kind   TYPE string
      RETURNING
        VALUE(result) TYPE REF TO zcerp_cl_pp_conf_app.

    "! What was scanned, as order and operation: 1000101/0020, 1000101 20
    "! or the order alone
    CLASS-METHODS scan_split
      IMPORTING
        val       TYPE string
      EXPORTING
        order     TYPE string
        operation TYPE string.

    "! A number as typed - 12,5 or 12.5 or 1.234,5; nothing is 0
    "! @parameter is_valid | abap_false: not a number, result is 0
    CLASS-METHODS number_in
      IMPORTING
        val      TYPE string
      EXPORTING
        result   TYPE zcerp_if_pp_conf_source=>ty_quantity
        is_valid TYPE abap_bool.

    "! What keeps a confirmation from being posted, as texts - empty: post it
    CLASS-METHODS entry_check
      IMPORTING
        entry         TYPE zcerp_if_pp_conf_source=>ty_s_entry
      RETURNING
        VALUE(result) TYPE string_table.

    "! The state of an operation in words: open, partially or finally confirmed
    CLASS-METHODS operation_status
      IMPORTING
        operation     TYPE zcerp_if_pp_conf_source=>ty_s_operation
      RETURNING
        VALUE(result) TYPE string.

  PROTECTED SECTION.
    METHODS app_main REDEFINITION.
    "! Started on its own every session begins with the same orders - called
    "! from the list of orders with an order, it goes on with that one's
    "! data, also on the system, where no source is handed over
    METHODS begins_anew REDEFINITION.
    " the confirmation whose cancellation waits for its yes
    DATA cancel_pending TYPE string.
    DATA client      TYPE REF TO z2ui5_if_client.
    " the source, kept over the roundtrips
    DATA source      TYPE REF TO zcerp_if_pp_conf_source.
    " the order loaded, without leading zeros
    DATA order       TYPE string.

    METHODS view_display.
    METHODS layouts_init.
    METHODS on_event.
    METHODS order_load
      IMPORTING
        VALUE(operation) TYPE string OPTIONAL.
    METHODS proposal_load
      IMPORTING
        VALUE(yield) TYPE zcerp_if_pp_conf_source=>ty_quantity DEFAULT 0.
    METHODS entry_post.
    METHODS confirmation_cancel
      IMPORTING
        id TYPE string.
    "! Asks before a confirmation is cancelled
    METHODS confirmation_cancel_ask
      IMPORTING
        id TYPE string.
    METHODS entry_clear.
    METHODS source_get
      RETURNING
        VALUE(result) TYPE REF TO zcerp_if_pp_conf_source.

  PRIVATE SECTION.
ENDCLASS.


CLASS zcerp_cl_pp_conf_app IMPLEMENTATION.

  METHOD factory.

    result = NEW #( ).
    result->order       = order.
    result->source_kind = source_kind.

  ENDMETHOD.

  METHOD begins_anew.

    result = xsdbool( on_its_own = abap_true AND order IS INITIAL ).

  ENDMETHOD.

  METHOD app_main.

    me->client = client.

    IF client->check_on_init( ).
      " called from the list of orders: order and source are set already,
      " and the sample data are those the list has changed
      IF order IS INITIAL.
        scan        = client->get_start_param( `order` ).
        IF scan IS INITIAL AND from_shift = abap_true AND zcerp_cl_99_lab=>plant-configured = abap_true.
          scan = zcerp_cl_99_lab=>plant-production.
        ENDIF.
        scan_split( EXPORTING val       = scan
                    IMPORTING order     = order
                              operation = operation ).
      ENDIF.
      IF order IS NOT INITIAL.
        scan = order.
        order_load( operation ).
      ELSE.
        strip->set( `Please scan or enter a production order.` ).
      ENDIF.
      layouts_init( ).
      view_display( ).
    ELSEIF client->check_on_event( z2ui5_cl_utk_pop_confirm=>cs_event-confirmed ).
      " yes to the question of confirmation_cancel_ask( )
      confirmation_cancel( cancel_pending ).
      CLEAR cancel_pending.
      view_display( ).
    ELSEIF client->check_on_navigated( ).
      CLEAR cancel_pending.
      " back from the layout popup of one of the lists
      z2ui5_cl_utk_layo_pop=>take_over( client = client layout = operation_layout ).
      z2ui5_cl_utk_layo_pop=>take_over( client = client layout = confirmation_layout ).
      view_display( ).
    ELSEIF client->check_on_event( ).
      on_event( ).
    ENDIF.

  ENDMETHOD.

  METHOD view_display.

    DATA(view) = z2ui5_cl_ui5_view_builder=>factory( ).

    DATA(page) = view->ele( n = `View` ns = `mvc`
        )->a( n = `xmlns`        v = `sap.m`
        )->a( n = `xmlns:mvc`    v = `sap.ui.core.mvc`
        )->a( n = `xmlns:core`   v = `sap.ui.core`
        )->a( n = `displayBlock` v = `true`
        )->a( n = `height`       v = `100%`

        )->ele( `Page`
            )->a( n = `class` v = `erpPage erpWork` ).
    zcerp_cl_99_showcase=>toolbar( page = page title = `AI ERP Showcase` icon = `sap-icon://factory`
        back = COND #( WHEN client->check_app_prev_stack( ) = abap_true THEN client->_event_nav_app_leave( ) ) ).

    DATA(box) = zcerp_cl_99_showcase=>workspace( page = page app = `ZCERP_CL_PP_CONF_APP`
        title = `Confirmation` ).

    box->ele( `HBox`
        )->a( n = `alignItems` v = `End`
        )->a( n = `wrap`       v = `Wrap`

        )->ele( `VBox`
            )->a( n = `class` v = `sapUiSmallMarginEnd`
            )->tag( `Label`
                )->a( n = `text`     v = `Production order`
                )->a( n = `labelFor` v = `scan`
            )->tag( `Input`
                )->a( n = `id`          v = `scan`
                )->a( n = `value`       v = client->_bind( scan )
                )->a( n = `placeholder` v = `Order or order/operation`
                )->a( n = `width`       v = `16rem`
                )->a( n = `submit`      v = client->_event( `ORDER` )
        )->end(

        )->tag( `Button`
            )->a( n = `text`  v = `Load`
            )->a( n = `icon`  v = `sap-icon://bar-code`
            )->a( n = `type`  v = `Emphasized`
            )->a( n = `press` v = client->_event( `ORDER` ) ).

    strip->set_output( client      = client
                       view        = box
                       style_class = `sapUiSmallMarginTop` ).

    DATA(detail) = box->ele( `VBox`
        )->a( n = `visible` v = client->_bind( has_order )
        )->a( n = `class`   v = `sapUiSmallMarginTop` ).

    detail->tag( `Title`
        )->a( n = `text`  v = client->_bind( order_title )
        )->a( n = `level` v = `H3` ).
    detail->tag( `Text`
        )->a( n = `text` v = client->_bind( order_text ) ).
    detail->tag( `Text`
        )->a( n = `text` v = client->_bind( order_status ) ).

    detail->ele( `HBox`
        )->a( n = `alignItems` v = `End`
        )->a( n = `wrap`       v = `Wrap`
        )->a( n = `class`      v = `sapUiSmallMarginTop`

        )->ele( `VBox`
            )->a( n = `class` v = `sapUiSmallMarginEnd`
            )->tag( `Label`
                )->a( n = `text`     v = `Operation`
                )->a( n = `labelFor` v = `operation`
            )->ele( `Select`
                )->a( n = `id`          v = `operation`
                )->a( n = `selectedKey` v = client->_bind( operation )
                )->a( n = `items`       v = client->_bind( t_op_key )
                )->a( n = `change`      v = client->_event( `OPERATION` )
                )->a( n = `width`       v = `16rem`
                )->tag( n = `Item` ns = `core`
                    )->a( n = `key`  v = `{KEY}`
                    )->a( n = `text` v = `{TEXT}`
            )->end(
        )->end(

        )->ele( `VBox`
            )->a( n = `class` v = `sapUiSmallMarginEnd`
            )->tag( `Label`
                )->a( n = `text`     v = `Yield`
                )->a( n = `labelFor` v = `yield`
            )->tag( `Input`
                )->a( n = `id`          v = `yield`
                )->a( n = `value`       v = client->_bind( yield )
                )->a( n = `description` v = client->_bind( unit )
                )->a( n = `width`       v = `8rem`
                )->a( n = `submit`      v = client->_event( `PROPOSAL` )
        )->end(

        )->ele( `VBox`
            )->a( n = `class` v = `sapUiSmallMarginEnd`
            )->tag( `Label`
                )->a( n = `text`     v = `Scrap`
                )->a( n = `labelFor` v = `scrap`
            )->tag( `Input`
                )->a( n = `id`          v = `scrap`
                )->a( n = `value`       v = client->_bind( scrap )
                )->a( n = `description` v = client->_bind( unit )
                )->a( n = `width`       v = `8rem`
        )->end(

        )->ele( `VBox`
            )->a( n = `class` v = `sapUiSmallMarginEnd`
            )->tag( `Label`
                )->a( n = `text`     v = `Scrap reason`
                )->a( n = `labelFor` v = `scrapReason`
            )->ele( `Input`
                )->a( n = `id`              v = `scrapReason`
                )->a( n = `value`           v = client->_bind( scrap_reason )
                )->a( n = `maxLength`       v = `4`
                )->a( n = `width`           v = `8rem`
                )->a( n = `showSuggestion`  v = `true`
                )->a( n = `suggestionItems` v = client->_bind( t_reason )
                )->tag( n = `ListItem` ns = `core`
                    )->a( n = `text`           v = `{REASON}`
                    )->a( n = `additionalText` v = `{TEXT}`
            )->end(
        )->end(

        )->ele( `VBox`
            )->a( n = `class` v = `sapUiSmallMarginEnd`
            )->tag( `Label`
                )->a( n = `text`     v = `Setup`
                )->a( n = `labelFor` v = `setup`
            )->tag( `Input`
                )->a( n = `id`          v = `setup`
                )->a( n = `value`       v = client->_bind( setup )
                )->a( n = `description` v = client->_bind( time_unit )
                )->a( n = `width`       v = `7rem`
        )->end(

        )->ele( `VBox`
            )->a( n = `class` v = `sapUiSmallMarginEnd`
            )->tag( `Label`
                )->a( n = `text`     v = `Machine`
                )->a( n = `labelFor` v = `machine`
            )->tag( `Input`
                )->a( n = `id`          v = `machine`
                )->a( n = `value`       v = client->_bind( machine )
                )->a( n = `description` v = client->_bind( time_unit )
                )->a( n = `width`       v = `7rem`
        )->end(

        )->ele( `VBox`
            )->a( n = `class` v = `sapUiSmallMarginEnd`
            )->tag( `Label`
                )->a( n = `text`     v = `Personal`
                )->a( n = `labelFor` v = `labor`
            )->tag( `Input`
                )->a( n = `id`          v = `labor`
                )->a( n = `value`       v = client->_bind( labor )
                )->a( n = `description` v = client->_bind( time_unit )
                )->a( n = `width`       v = `7rem`
        )->end(

        )->ele( `VBox`
            )->a( n = `class` v = `sapUiSmallMarginEnd`
            )->tag( `Label`
                )->a( n = `text`     v = `Text`
                )->a( n = `labelFor` v = `text`
            )->tag( `Input`
                )->a( n = `id`        v = `text`
                )->a( n = `value`     v = client->_bind( text )
                )->a( n = `maxLength` v = `40`
                )->a( n = `width`     v = `14rem`
        )->end(

        )->tag( `CheckBox`
            )->a( n = `text`     v = `Final confirmation`
            )->a( n = `selected` v = client->_bind( final )
            )->a( n = `class`    v = `sapUiSmallMarginEnd`
        )->tag( `Button`
            )->a( n = `text`    v = `Proposal`
            )->a( n = `icon`    v = `sap-icon://refresh`
            )->a( n = `press`   v = client->_event( `PROPOSAL` )
            )->a( n = `class`   v = `sapUiTinyMarginEnd`
        )->tag( `Button`
            )->a( n = `text`    v = `Confirm`
            )->a( n = `icon`    v = `sap-icon://accept`
            )->a( n = `type`    v = `Emphasized`
            )->a( n = `enabled` v = client->_bind( can_post )
            )->a( n = `press`   v = client->_event( `POST` ) ).

    z2ui5_cl_utk_layo_builder=>xml_build_table(
        i_data         = REF #( t_operation )
        i_no_data_text = `No operations`
        i_xml          = detail->ele( `VBox`
                             )->a( n = `class` v = `sapUiSmallMarginTop` )
        i_client       = client
        i_layout       = operation_layout
        i_headertext   = `Operations`
        i_col_sort     = abap_true
        i_col_type     = `Active`
        i_col_bind_to  = `OPERATION` ).

    z2ui5_cl_utk_layo_builder=>xml_build_table(
        i_data           = REF #( t_confirmation )
        i_no_data_text   = `No confirmation yet`
        i_xml            = detail->ele( `VBox`
                               )->a( n = `class` v = `sapUiSmallMarginTop` )
        i_client         = client
        i_layout         = confirmation_layout
        i_headertext     = `Confirmations`
        i_col_sort       = abap_true
        i_t_cell_control = VALUE #( ( rollname = `TY_S_ROW_BUTTON`
                                      control  = z2ui5_cl_utk_layo_builder=>cs_cell_control-button ) ) ).

    client->view_display( view->stringify( ) ).

  ENDMETHOD.

  METHOD layouts_init.

    DATA(lv_app) = zabaputil_cl_util_util_context=>rtti_get_classname_by_ref( me ).

    operation_layout = z2ui5_cl_utk_layo_manager=>factory(
        data     = REF #( t_operation )
        control  = z2ui5_cl_utk_layo_manager=>m_table
        handle01 = lv_app
        handle02 = `OPERATIONS`
        t_column = VALUE #( ( fname = `OPERATION`   text = `Operation` width = `6rem` )
                            ( fname = `DESCRIPTION` text = `Description` )
                            ( fname = `WORK_CENTER` text = `Work center` width = `8rem` )
                            ( fname = `QUANTITY`    text = `Yield / target` width = `9rem` halign = `End` )
                            ( fname = `SCRAP`       text = `Scrap` width = `6rem` halign = `End` )
                            ( fname = `UNIT`        text = `Unit` width = `5rem` )
                            ( fname = `STATUS`      text = `Status` width = `10rem` ) ) ).

    confirmation_layout = z2ui5_cl_utk_layo_manager=>factory(
        data     = REF #( t_confirmation )
        control  = z2ui5_cl_utk_layo_manager=>m_table
        handle01 = lv_app
        handle02 = `CONFIRMATIONS`
        t_column = VALUE #( ( fname = `ID`           text = `Confirmation` width = `9rem` )
                            ( fname = `OPERATION`    text = `Operation` width = `6rem` )
                            ( fname = `YIELD`        text = `Yield` width = `7rem` halign = `End` )
                            ( fname = `SCRAP`        text = `Scrap` width = `7rem` halign = `End` )
                            ( fname = `UNIT`         text = `Unit` width = `5rem` )
                            ( fname = `POSTING_DATE` text = `Date` width = `7rem` )
                            ( fname = `CREATED_BY`   text = `Entered by` width = `8rem` )
                            ( fname = `KIND`         text = `Type` )
                            ( fname = `CANCEL`       text = `Action` width = `8rem` ) ) ).

  ENDMETHOD.

  METHOD on_event.

    CASE client->get_event( ).
      WHEN `ORDER`.
        scan_split( EXPORTING val       = scan
                    IMPORTING order     = order
                              operation = operation ).
        strip->clear( ).
        order_load( operation ).
      WHEN `OPERATION`.
        strip->clear( ).
        proposal_load( ).
      WHEN `ROW_SELECT`.
        " the row of an operation - the event of ui-toolkit's list
        operation = client->get_event_arg( ).
        strip->clear( ).
        proposal_load( ).
      WHEN `PROPOSAL`.
        number_in( EXPORTING val      = yield
                   IMPORTING result   = DATA(lv_yield)
                             is_valid = DATA(lv_valid) ).
        IF lv_valid = abap_false.
          strip->set( val  = `The yield is not a number.`
                      type = `Error` ).
          RETURN.
        ENDIF.
        strip->clear( ).
        proposal_load( lv_yield ).
      WHEN `POST`.
        entry_post( ).
      WHEN `CANCEL`.
        confirmation_cancel_ask( client->get_event_arg( ) ).
      WHEN OTHERS.
        " the settings and the column sort of the lists
        z2ui5_cl_utk_layo_pop=>on_event_layout( client = client
                                                layout = operation_layout
                                                data   = REF #( t_operation ) ).
        z2ui5_cl_utk_layo_pop=>on_event_layout( client = client
                                                layout = confirmation_layout
                                                data   = REF #( t_confirmation ) ).
    ENDCASE.

  ENDMETHOD.

  METHOD source_get.

    " one source: what it reads - a system or the sample data - is said by
    " zcerp_cl_99_app_source at the start of the roundtrip
    IF source IS NOT BOUND.
      source = NEW zcerp_cl_pp_conf_source_live( ).
    ENDIF.
    result = source.

  ENDMETHOD.

  METHOD order_load.

    CLEAR: t_operation, t_confirmation, t_op_key, t_reason, order_title, order_text, order_status.
    has_order = abap_false.
    can_post  = abap_false.
    entry_clear( ).

    IF order IS INITIAL.
      strip->set( val  = `Please scan or enter a production order.`
                  type = `Warning` ).
      RETURN.
    ENDIF.

    TRY.
        source_get( )->order_read( EXPORTING order      = order
                                   IMPORTING header     = DATA(ls_order)
                                             operations = DATA(lt_operation)
                                             messages   = DATA(lt_message) ).
        IF lt_message IS NOT INITIAL.
          strip->set_texts( val  = lt_message
                            type = `Error` ).
          RETURN.
        ENDIF.

        source_get( )->confirmations_read( EXPORTING order         = order
                                           IMPORTING confirmations = DATA(lt_confirmation) ).

        " the reasons for scrap to choose from - without them the field stays free
        source_get( )->reasons_read( EXPORTING plant   = ls_order-plant
                                     IMPORTING reasons = t_reason ).

      CATCH cx_root INTO DATA(lx_error).
        strip->set( val  = lx_error->get_text( )
                    type = `Error` ).
        RETURN.
    ENDTRY.

    order       = ls_order-order.
    has_order   = abap_true.
    order_title = |Order { ls_order-order } - { ls_order-material } { ls_order-description }|.
    order_text  = |Plant { ls_order-plant }, { zabaputil_cl_util_util_context=>conv_number_to_string_short( ls_order-delivered ) } of | &&
                  |{ zabaputil_cl_util_util_context=>conv_number_to_string_short( ls_order-quantity ) } { ls_order-unit } delivered|.
    order_status = |Status { ls_order-status }|.
    can_post    = xsdbool( ls_order-released = abap_true AND ls_order-completed = abap_false ).
    IF ls_order-completed = abap_true.
      strip->set( val  = `The order is technically completed - no confirmation possible.`
                  type = `Warning` ).
    ELSEIF ls_order-released = abap_false.
      strip->set( val  = `The order is not released - no confirmation possible.`
                  type = `Warning` ).
    ENDIF.

    DATA(lv_first_open) = ``.
    LOOP AT lt_operation INTO DATA(ls_operation).
      DATA(lv_status) = operation_status( ls_operation ).
      INSERT VALUE #( operation    = ls_operation-operation
                      description  = ls_operation-description
                      work_center  = ls_operation-work_center
                      quantity     = |{ zabaputil_cl_util_util_context=>conv_number_to_string_short( ls_operation-yield ) } / { zabaputil_cl_util_util_context=>conv_number_to_string_short( ls_operation-quantity ) }|
                      scrap        = zabaputil_cl_util_util_context=>conv_number_to_string_short( ls_operation-scrap )
                      unit         = ls_operation-unit
                      status       = VALUE #( text  = lv_status
                                              state = COND #( WHEN ls_operation-final = abap_true THEN `Success`
                                                              WHEN ls_operation-yield + ls_operation-scrap > 0 THEN `Warning`
                                                              ELSE `None` ) ) ) INTO TABLE t_operation.
      INSERT VALUE #( key  = ls_operation-operation
                      text = |{ ls_operation-operation } { ls_operation-description } ({ ls_operation-work_center })| )
             INTO TABLE t_op_key.
      IF lv_first_open IS INITIAL AND ls_operation-final = abap_false.
        lv_first_open = ls_operation-operation.
      ENDIF.
    ENDLOOP.

    LOOP AT lt_confirmation INTO DATA(ls_confirmation).
      INSERT VALUE #( id           = |{ ls_confirmation-confirmation }/{ ls_confirmation-counter }|
                      operation    = ls_confirmation-operation
                      yield        = zabaputil_cl_util_util_context=>conv_number_to_string_short( ls_confirmation-yield )
                      scrap        = zabaputil_cl_util_util_context=>conv_number_to_string_short( ls_confirmation-scrap )
                      unit         = ls_confirmation-unit
                      posting_date = COND #( WHEN ls_confirmation-posting_date IS NOT INITIAL
                                             THEN |{ ls_confirmation-posting_date+6(2) }.| &&
                                                  |{ ls_confirmation-posting_date+4(2) }.| &&
                                                  |{ ls_confirmation-posting_date(4) }| )
                      created_by   = ls_confirmation-created_by
                      kind         = VALUE #( text  = COND #( WHEN ls_confirmation-cancelled = abap_true THEN `Reversed`
                                                              WHEN ls_confirmation-final = abap_true THEN `Final confirmation`
                                                              ELSE `Partial confirmation` )
                                              state = COND #( WHEN ls_confirmation-cancelled = abap_true THEN `Error`
                                                              WHEN ls_confirmation-final = abap_true THEN `Success`
                                                              ELSE `None` ) )
                      " a cancelled confirmation cannot be cancelled again
                      cancel       = VALUE #( text        = `Reverse`
                                              icon        = `sap-icon://undo`
                                              type        = `Reject`
                                              enabled     = xsdbool( ls_confirmation-cancelled = abap_false )
                                              press       = `CANCEL`
                                              press_value = |{ ls_confirmation-confirmation }/{ ls_confirmation-counter }| ) ) INTO TABLE t_confirmation.
    ENDLOOP.

    " the operation scanned, else the first one not finally confirmed
    me->operation = COND #( WHEN operation IS NOT INITIAL THEN operation ELSE lv_first_open ).
    IF me->operation IS INITIAL AND lt_operation IS NOT INITIAL.
      me->operation = lt_operation[ 1 ]-operation.
    ENDIF.
    IF can_post = abap_true AND me->operation IS NOT INITIAL.
      proposal_load( ).
    ENDIF.

  ENDMETHOD.

  METHOD proposal_load.

    DATA(lv_operation) = operation.
    entry_clear( ).
    operation = lv_operation.

    IF order IS INITIAL OR operation IS INITIAL.
      RETURN.
    ENDIF.

    TRY.
        source_get( )->proposal_read( EXPORTING order     = order
                                                operation = operation
                                                yield     = yield
                                      IMPORTING entry     = DATA(ls_entry)
                                                messages  = DATA(lt_message) ).
      CATCH cx_root INTO DATA(lx_error).
        strip->set( val  = lx_error->get_text( )
                    type = `Error` ).
        RETURN.
    ENDTRY.
    IF lt_message IS NOT INITIAL.
      strip->set_texts( val  = lt_message
                        type = `Error` ).
      RETURN.
    ENDIF.

    operation = ls_entry-operation.
    me->yield = zabaputil_cl_util_util_context=>conv_number_to_string_short( ls_entry-yield ).
    setup     = zabaputil_cl_util_util_context=>conv_number_to_string_short( ls_entry-setup ).
    machine   = zabaputil_cl_util_util_context=>conv_number_to_string_short( ls_entry-machine ).
    labor     = zabaputil_cl_util_util_context=>conv_number_to_string_short( ls_entry-labor ).
    unit      = ls_entry-unit.
    time_unit = ls_entry-time_unit.
    final     = ls_entry-final.

  ENDMETHOD.

  METHOD entry_post.

    DATA lt_message TYPE string_table.
    DATA lv_error   TYPE abap_bool.

    DATA(ls_entry) = VALUE zcerp_if_pp_conf_source=>ty_s_entry( order        = order
                                                                operation    = operation
                                                                scrap_reason = to_upper( condense( scrap_reason ) )
                                                                unit         = unit
                                                                time_unit    = time_unit
                                                                final        = final
                                                                text         = text ).

    " the numbers as typed - each one has to be a number
    number_in( EXPORTING val = yield   IMPORTING result = ls_entry-yield   is_valid = DATA(lv_ok1) ).
    number_in( EXPORTING val = scrap   IMPORTING result = ls_entry-scrap   is_valid = DATA(lv_ok2) ).
    number_in( EXPORTING val = setup   IMPORTING result = ls_entry-setup   is_valid = DATA(lv_ok3) ).
    number_in( EXPORTING val = machine IMPORTING result = ls_entry-machine is_valid = DATA(lv_ok4) ).
    number_in( EXPORTING val = labor   IMPORTING result = ls_entry-labor   is_valid = DATA(lv_ok5) ).
    IF lv_ok1 = abap_false OR lv_ok2 = abap_false OR lv_ok3 = abap_false
        OR lv_ok4 = abap_false OR lv_ok5 = abap_false.
      strip->set( val  = `Please enter quantities and times as numbers.`
                  type = `Error` ).
      RETURN.
    ENDIF.

    lt_message = entry_check( ls_entry ).
    IF lt_message IS NOT INITIAL.
      strip->set_texts( val  = lt_message
                        type = `Error` ).
      RETURN.
    ENDIF.

    TRY.
        source_get( )->confirm( EXPORTING entry    = ls_entry
                                IMPORTING messages = lt_message
                                          is_error = lv_error ).
      CATCH cx_root INTO DATA(lx_error).
        lv_error   = abap_true.
        lt_message = VALUE #( ( lx_error->get_text( ) ) ).
    ENDTRY.

    IF lv_error = abap_false.
      zcerp_cl_99_lab=>record( command = `PRODUCTION` amount = COND #( WHEN order_title CS `P-100` AND ( zcerp_cl_99_lab=>plant-configured = abap_false OR order = zcerp_cl_99_lab=>plant-production ) THEN CONV i( ls_entry-yield ) ELSE 0 )
                                document = |Confirmation { ls_entry-order } / { ls_entry-operation }| ).
      order_load( ).
    ENDIF.
    strip->set_texts( val  = lt_message
                      type = COND string( WHEN lv_error = abap_true THEN `Error` ELSE `Success` ) ).

  ENDMETHOD.

  METHOD confirmation_cancel_ask.

    cancel_pending = id.
    client->nav_app_call( z2ui5_cl_utk_pop_confirm=>factory( i_question_text       = |Reverse confirmation { id }?|
                                                             i_title               = `Reverse`
                                                             i_button_text_confirm = `Reverse`
                                                             i_button_text_cancel  = `Cancel` ) ).

  ENDMETHOD.

  METHOD confirmation_cancel.

    DATA lt_message TYPE string_table.
    DATA lv_error   TYPE abap_bool.

    SPLIT id AT `/` INTO DATA(lv_confirmation) DATA(lv_counter).
    IF lv_confirmation IS INITIAL OR lv_counter IS INITIAL.
      RETURN.
    ENDIF.

    TRY.
        source_get( )->cancel( EXPORTING confirmation = lv_confirmation
                                         counter      = lv_counter
                               IMPORTING messages     = lt_message
                                         is_error     = lv_error ).
      CATCH cx_root INTO DATA(lx_error).
        lv_error   = abap_true.
        lt_message = VALUE #( ( lx_error->get_text( ) ) ).
    ENDTRY.

    IF lv_error = abap_false.
      IF order_title CS `P-100` AND ( zcerp_cl_99_lab=>plant-configured = abap_false OR order = zcerp_cl_99_lab=>plant-production ).
        DATA(previous) = VALUE #( t_confirmation[ id = id ] OPTIONAL ).
        IF previous-yield IS NOT INITIAL.
          zcerp_cl_99_lab=>record( command = `REVERSE YIELD` amount = CONV i( zabaputil_cl_util_util_context=>conv_string_to_number( previous-yield ) )
                                    document = |Reversal { id }| ).
        ENDIF.
      ENDIF.
      DATA(lv_operation) = operation.
      order_load( lv_operation ).
    ENDIF.
    strip->set_texts( val  = lt_message
                      type = COND string( WHEN lv_error = abap_true THEN `Error` ELSE `Success` ) ).

  ENDMETHOD.

  METHOD entry_clear.

    CLEAR: operation, yield, scrap, scrap_reason, setup, machine, labor, unit, time_unit, final, text.

  ENDMETHOD.

  METHOD scan_split.

    CLEAR: order, operation.

    DATA(lv_scan) = to_upper( condense( val ) ).
    IF lv_scan IS INITIAL.
      RETURN.
    ENDIF.

    " order and operation, by slash or blank
    REPLACE ALL OCCURRENCES OF `/` IN lv_scan WITH ` `.
    SPLIT condense( lv_scan ) AT ` ` INTO order operation.

    IF order CO `0123456789`.
      order = shift_left( val = order
                          sub = `0` ).
    ENDIF.
    IF operation IS NOT INITIAL AND operation CO `0123456789` AND strlen( operation ) < 4.
      operation = repeat( val = `0`
                          occ = 4 - strlen( operation ) ) && operation.
    ENDIF.

  ENDMETHOD.

  METHOD number_in.

    " nothing entered is 0 - the rest as technical-api reads a number
    " typed by a user: 12,5 or 12.5 or 1.234,5
    result   = 0.
    is_valid = abap_true.
    IF condense( val ) = ``.
      RETURN.
    ENDIF.
    IF zabaputil_cl_util_util_context=>check_is_number_text( val ) = abap_false.
      is_valid = abap_false.
      RETURN.
    ENDIF.
    result = zabaputil_cl_util_util_context=>conv_string_to_number( val ).

  ENDMETHOD.

  METHOD entry_check.

    IF entry-operation IS INITIAL.
      INSERT `Please select an operation.` INTO TABLE result.
    ENDIF.
    IF entry-yield < 0 OR entry-scrap < 0 OR entry-setup < 0 OR entry-machine < 0 OR entry-labor < 0.
      INSERT `Quantities and times must not be negative.` INTO TABLE result.
    ELSEIF entry-yield = 0 AND entry-scrap = 0.
      INSERT `Please enter a yield or a scrap quantity.` INTO TABLE result.
    ENDIF.
    IF entry-scrap > 0 AND entry-scrap_reason IS INITIAL.
      INSERT `Please enter a reason for the scrap.` INTO TABLE result.
    ENDIF.

  ENDMETHOD.

  METHOD operation_status.

    IF operation-final = abap_true.
      result = `Finally confirmed`.
    ELSEIF operation-yield + operation-scrap > 0.
      result = `Partially confirmed`.
    ELSE.
      result = `Open`.
    ENDIF.

  ENDMETHOD.

ENDCLASS.
