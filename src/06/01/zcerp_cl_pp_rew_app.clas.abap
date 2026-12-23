"! <p class="shorttext synchronized" lang="en">Rework - the app</p>
"!
"! Start with: <em>?app_start=zcerp_cl_pp_rew_app</em>
"! (with <em>&source=demo</em> for the sample orders, without a system, and
"! <em>&order=...</em> to open an order at once)
"!
"! Rework at the work center instead of on paper: scan the order (into the
"! scan field of the custom controls, z2ui5_cl_cci_scan_input), choose
"! the operation where the fault was found, give the quantity, the reason,
"! a text and the work center that does the rework. "Record" posts a
"! confirmation of the operation with the rework quantity and puts the
"! rework on the list of open rework of the plant below; "Done" takes it
"! off. The screen and the code are English.
"!
"! Reads, posts and keeps through a <em>zcerp_if_pp_rew_source</em>:
"! zcerp_cl_pp_rew_source_live, through business-api and the own table
"! zcerp_pp_rework. With <em>source=demo</em> business-api answers with its
"! mock - the sample orders of plant 1000 (zcerp_cl_99_app_source, set in
"! every roundtrip).
CLASS zcerp_cl_pp_rew_app DEFINITION
  INHERITING FROM zcerp_cl_99_app
  PUBLIC
  FINAL
  CREATE PUBLIC.

  PUBLIC SECTION.

    TYPES:
      " a line of the list of rework
      " the button of a line that closes the rework - a type of the app named
      " *_CELL_BUTTON: the layout table draws it as a button, shown only on
      " the lines that can be closed (VISIBLE)
      BEGIN OF ty_s_close_cell_button,
        text        TYPE string,
        icon        TYPE string,
        visible     TYPE abap_bool,
        press       TYPE string,
        press_value TYPE string,
      END OF ty_s_close_cell_button.
    TYPES:
      BEGIN OF ty_s_row,
        id          TYPE string,
        order       TYPE string,
        material    TYPE string,
        quantity    TYPE string,
        reason      TYPE string,
        text        TYPE string,
        work_center TYPE string,
        created     TYPE string,
        " its state is Success or Warning - never empty
        status      TYPE z2ui5_cl_utk_layo_builder=>ty_s_cell_objstatus,
        can_close   TYPE abap_bool,
        close       TYPE ty_s_close_cell_button,
      END OF ty_s_row.
    TYPES ty_t_row TYPE STANDARD TABLE OF ty_s_row WITH EMPTY KEY.

    " ONLY bound data here - PUBLIC attributes are serialized every roundtrip
    DATA scan          TYPE string.
    DATA has_order     TYPE abap_bool.
    DATA order_title   TYPE string.
    DATA order_text    TYPE string.
    DATA can_post      TYPE abap_bool.
    " the rework being entered - the quantity as typed
    DATA operation     TYPE string.
    DATA t_operation   TYPE zcerp_if_pp_rew_source=>ty_t_key.
    DATA quantity      TYPE string.
    DATA unit          TYPE string.
    DATA reason        TYPE string.
    DATA t_reason      TYPE zcerp_if_pp_rew_source=>ty_t_key.
    DATA text          TYPE string.
    DATA work_center   TYPE string.
    DATA t_work_center TYPE zcerp_if_pp_rew_source=>ty_t_key.
    " the list of the plant
    DATA t_row         TYPE ty_t_row.
    DATA list_title    TYPE string.
    DATA show_done     TYPE abap_bool.
    DATA row_layout    TYPE REF TO z2ui5_cl_utk_layo_manager.

    "! What keeps rework from being recorded, as texts - empty: record it
    CLASS-METHODS entry_check
      IMPORTING
        entry         TYPE zcerp_if_pp_rew_source=>ty_s_entry
      RETURNING
        VALUE(result) TYPE string_table.

    "! The list as the table shows it, reasons with their texts
    CLASS-METHODS rows_map
      IMPORTING
        rework        TYPE zcerp_if_pp_rew_source=>ty_t_rework
        reasons       TYPE zcerp_if_pp_rew_source=>ty_t_key
      RETURNING
        VALUE(result) TYPE ty_t_row.

  PROTECTED SECTION.
    METHODS app_main REDEFINITION.
    DATA client      TYPE REF TO z2ui5_if_client.
    " the source, kept over the roundtrips
    DATA source      TYPE REF TO zcerp_if_pp_rew_source.
    " the order loaded and its plant
    DATA order       TYPE string.
    DATA plant       TYPE string.
    DATA operations  TYPE zcerp_if_pp_rew_source=>ty_t_operation.

    METHODS view_display.
    METHODS on_event.
    METHODS order_load.
    METHODS rework_record.
    METHODS rework_done
      IMPORTING
        id TYPE string.
    METHODS list_load.
    METHODS layouts_init.
    METHODS source_get
      RETURNING
        VALUE(result) TYPE REF TO zcerp_if_pp_rew_source.

  PRIVATE SECTION.
ENDCLASS.


CLASS zcerp_cl_pp_rew_app IMPLEMENTATION.

  METHOD app_main.

    me->client = client.

    IF client->check_on_init( ).
      layouts_init( ).
      scan = client->get_start_param( `order` ).
      IF scan IS INITIAL.
        scan = sample( `PP_ORDER` ).
      ENDIF.
      IF scan IS NOT INITIAL.
        order_load( ).
      ELSE.
        strip->set( `Please scan or enter a production order.` ).
      ENDIF.
      view_display( ).
    ELSEIF client->check_on_navigated( ).
      " back from a popup (the layout popup of the list) or a restored
      " state: the same screen again
      z2ui5_cl_utk_layo_pop=>take_over( client = client layout = row_layout ).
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

    " the namespace of the custom controls - the scan field
    z2ui5_cl_cci=>xmlns( root ).

    DATA(page) = root->a( n = `displayBlock` v = `true`
        )->a( n = `height`       v = `100%`

        )->ele( `Page`
            )->a( n = `class` v = `erpPage erpWork` ).
    zcerp_cl_99_showcase=>toolbar( page = page title = `AI ERP Showcase` icon = `sap-icon://factory`
        back = COND #( WHEN client->check_app_prev_stack( ) = abap_true THEN client->_event_nav_app_leave( ) ) ).

    DATA(box) = zcerp_cl_99_showcase=>workspace( page = page app = `ZCERP_CL_PP_REW_APP`
        title = `Rework` ).

    DATA(order_row) = box->ele( `HBox`
        )->a( n = `alignItems` v = `End`
        )->a( n = `wrap`       v = `Wrap` ).

    DATA(order_box) = order_row->ele( `VBox`
        )->a( n = `class` v = `sapUiSmallMarginEnd`
        )->tag( `Label`
            )->a( n = `text` v = `Production order` ).
    z2ui5_cl_cci_scan_input=>render(
        view          = order_box
        id            = `scan`
        value         = client->_bind( scan )
        placeholder   = `Scan order`
        width         = `14rem`
        selectonfocus = `true`
        submit        = client->_event( `ORDER` ) ).

    order_row->tag( `Button`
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
                )->a( n = `items`       v = client->_bind( t_operation )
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
                )->a( n = `text`     v = `Quantity`
                )->a( n = `labelFor` v = `quantity`
            )->tag( `Input`
                )->a( n = `id`          v = `quantity`
                )->a( n = `value`       v = client->_bind( quantity )
                )->a( n = `description` v = client->_bind( unit )
                )->a( n = `width`       v = `8rem`
        )->end(

        )->ele( `VBox`
            )->a( n = `class` v = `sapUiSmallMarginEnd`
            )->tag( `Label`
                )->a( n = `text`     v = `Reason`
                )->a( n = `labelFor` v = `reason`
            )->ele( `Select`
                )->a( n = `id`          v = `reason`
                )->a( n = `selectedKey` v = client->_bind( reason )
                )->a( n = `items`       v = client->_bind( t_reason )
                )->a( n = `width`       v = `14rem`
                )->tag( n = `Item` ns = `core`
                    )->a( n = `key`  v = `{KEY}`
                    )->a( n = `text` v = `{TEXT}`
            )->end(
        )->end(

        )->ele( `VBox`
            )->a( n = `class` v = `sapUiSmallMarginEnd`
            )->tag( `Label`
                )->a( n = `text`     v = `Work center of the rework`
                )->a( n = `labelFor` v = `work_center`
            )->ele( `Select`
                )->a( n = `id`          v = `work_center`
                )->a( n = `selectedKey` v = client->_bind( work_center )
                )->a( n = `items`       v = client->_bind( t_work_center )
                )->a( n = `width`       v = `12rem`
                )->tag( n = `Item` ns = `core`
                    )->a( n = `key`  v = `{KEY}`
                    )->a( n = `text` v = `{TEXT}`
            )->end(
        )->end(
    )->end( ).

    detail->ele( `HBox`
        )->a( n = `alignItems` v = `End`
        )->a( n = `wrap`       v = `Wrap`

        )->ele( `VBox`
            )->a( n = `class` v = `sapUiSmallMarginEnd`
            )->tag( `Label`
                )->a( n = `text`     v = `Text`
                )->a( n = `labelFor` v = `text`
            )->tag( `Input`
                )->a( n = `id`          v = `text`
                )->a( n = `value`       v = client->_bind( text )
                )->a( n = `placeholder` v = `What is to be reworked?`
                )->a( n = `maxLength`   v = `40`
                )->a( n = `width`       v = `30rem`
        )->end(

        )->tag( `Button`
            )->a( n = `text`    v = `Record`
            )->a( n = `icon`    v = `sap-icon://repost`
            )->a( n = `type`    v = `Emphasized`
            )->a( n = `enabled` v = client->_bind( can_post )
            )->a( n = `press`   v = client->_event( `POST` ) ).

    box->tag( `CheckBox`
        )->a( n = `text`     v = `also done ones`
        )->a( n = `selected` v = client->_bind( show_done )
        )->a( n = `select`   v = client->_event( `LIST` )
        )->a( n = `class`    v = `sapUiMediumMarginTop` ).

    z2ui5_cl_utk_layo_builder=>xml_build_table(
        i_data       = REF #( t_row )
        i_xml        = box->ele( `VBox` )
        i_client     = client
        i_layout     = row_layout
        i_headertext = client->_bind( list_title )
        i_col_sort   = abap_true ).

    client->view_display( view->stringify( ) ).

  ENDMETHOD.

  METHOD on_event.

    CASE client->get_event( ).
      WHEN `ORDER`.
        order_load( ).
      WHEN `OPERATION`.
        " the rework is done where the operation is, unless said otherwise
        work_center = VALUE #( operations[ operation = operation ]-work_center OPTIONAL ).
      WHEN `POST`.
        rework_record( ).
      WHEN `DONE`.
        rework_done( client->get_event_arg( ) ).
      WHEN `LIST`.
        list_load( ).
      WHEN OTHERS.
        " the settings and the column sort of the list
        z2ui5_cl_utk_layo_pop=>on_event_layout( client = client
                                                layout = row_layout
                                                data   = REF #( t_row ) ).
    ENDCASE.

  ENDMETHOD.

  METHOD layouts_init.

    row_layout = z2ui5_cl_utk_layo_manager=>factory(
        data     = REF #( t_row )
        control  = z2ui5_cl_utk_layo_manager=>m_table
        handle01 = zabaputil_cl_util_util_context=>rtti_get_classname_by_ref( me )
        handle02 = `REWORK`
        t_column = VALUE #( ( fname = `ID`          hidden = abap_true )
                            ( fname = `ORDER`       text = `Order / operation` )
                            ( fname = `MATERIAL`    text = `Material` )
                            ( fname = `QUANTITY`    text = `Quantity` halign = `End` )
                            ( fname = `REASON`      text = `Reason` )
                            ( fname = `TEXT`        text = `Text` )
                            ( fname = `WORK_CENTER` text = `Work center` )
                            ( fname = `CREATED`     text = `Recorded` )
                            ( fname = `STATUS`      text = `Status` )
                            ( fname = `CAN_CLOSE`   hidden = abap_true )
                            ( fname = `CLOSE`       text = `Close` ) ) ).

  ENDMETHOD.

  METHOD source_get.

    " one source: what it reads - a system or the sample data - is said by
    " zcerp_cl_99_app_source at the start of the roundtrip
    IF source IS NOT BOUND.
      source = NEW zcerp_cl_pp_rew_source_live( ).
    ENDIF.
    result = source.

  ENDMETHOD.

  METHOD order_load.

    CLEAR: order, operations, has_order, can_post, order_title, order_text, operation, t_operation, t_reason,
           t_work_center, quantity, reason, text, work_center, unit.
    strip->clear( ).

    TRY.
        source_get( )->order_read( EXPORTING order        = condense( scan )
                                   IMPORTING header       = DATA(ls_header)
                                             operations   = operations
                                             reasons      = t_reason
                                             work_centers = t_work_center
                                             messages     = DATA(lt_message) ).
      CATCH cx_root INTO DATA(lx_error).
        INSERT lx_error->get_text( ) INTO TABLE lt_message.
    ENDTRY.
    IF lt_message IS NOT INITIAL.
      CLEAR: operations, t_reason, t_work_center.
      strip->set_texts( val  = lt_message
                        type = `Error` ).
      list_load( ).
      RETURN.
    ENDIF.

    order       = ls_header-order.
    plant       = ls_header-plant.
    unit        = ls_header-unit.
    scan        = order.
    has_order   = abap_true.
    can_post    = xsdbool( ls_header-released = abap_true AND ls_header-completed = abap_false ).
    order_title = |Order { ls_header-order }: { ls_header-material }|.
    order_text  = |Plant { ls_header-plant }, { zabaputil_cl_util_util_context=>conv_number_to_string_short( ls_header-quantity ) } { ls_header-unit }, | &&
                  |Status { ls_header-status } - rework so far { zabaputil_cl_util_util_context=>conv_number_to_string_short( ls_header-rework ) } { ls_header-unit }|.
    LOOP AT operations INTO DATA(ls_operation).
      INSERT VALUE #( key  = ls_operation-operation
                      text = |{ ls_operation-operation } { ls_operation-description } ({ ls_operation-work_center })| ) INTO TABLE t_operation.
    ENDLOOP.
    " the last operation: where a fault shows up at the latest
    DATA(ls_last) = VALUE #( operations[ lines( operations ) ] OPTIONAL ).
    operation   = ls_last-operation.
    work_center = ls_last-work_center.
    reason      = VALUE #( t_reason[ 1 ]-key OPTIONAL ).

    IF ls_header-completed = abap_true.
      strip->set( val  = `The order is technically completed - no more rework.`
                  type = `Warning` ).
    ELSEIF ls_header-released = abap_false.
      strip->set( val  = `The order is not released - rework only after the release.`
                  type = `Warning` ).
    ELSE.
      strip->set( `Enter operation, quantity, reason, text and work center, then record.` ).
    ENDIF.
    list_load( ).

  ENDMETHOD.

  METHOD rework_record.

    DATA(ls_entry) = VALUE zcerp_if_pp_rew_source=>ty_s_entry( order       = order
                                                               operation   = operation
                                                               unit        = unit
                                                               reason      = reason
                                                               text        = condense( text )
                                                               work_center = work_center ).
    IF condense( quantity ) <> `` AND zabaputil_cl_util_util_context=>check_is_number_text( quantity ) = abap_false.
      strip->set( val  = |"{ quantity }" is not a quantity.|
                  type = `Error` ).
      RETURN.
    ELSEIF condense( quantity ) <> ``.
      ls_entry-quantity = zabaputil_cl_util_util_context=>conv_string_to_number( quantity ).
    ENDIF.
    DATA(lt_problem) = entry_check( ls_entry ).
    IF lt_problem IS NOT INITIAL.
      strip->set_texts( val  = lt_problem
                        type = `Error` ).
      RETURN.
    ENDIF.

    TRY.
        source_get( )->rework_record( EXPORTING entry    = ls_entry
                                      IMPORTING id       = DATA(lv_id)
                                                messages = DATA(lt_message)
                                                is_error = DATA(lv_error) ).
      CATCH cx_root INTO DATA(lx_error).
        lv_error = abap_true.
        INSERT lx_error->get_text( ) INTO TABLE lt_message.
    ENDTRY.
    IF lv_error = abap_true.
      strip->set_texts( val  = lt_message
                        type = `Error` ).
      RETURN.
    ENDIF.

    CLEAR: quantity, text.
    scan = order.
    order_load( ).
    strip->set( val  = |Rework { lv_id } recorded: { zabaputil_cl_util_util_context=>conv_number_to_string_short( ls_entry-quantity ) } { ls_entry-unit } | &&
                       |of operation { ls_entry-operation } at { ls_entry-work_center }.|
                type = `Success` ).

  ENDMETHOD.

  METHOD rework_done.

    TRY.
        source_get( )->rework_done( EXPORTING id       = id
                                    IMPORTING messages = DATA(lt_message)
                                              is_error = DATA(lv_error) ).
      CATCH cx_root INTO DATA(lx_error).
        lv_error = abap_true.
        INSERT lx_error->get_text( ) INTO TABLE lt_message.
    ENDTRY.
    strip->set_texts( val  = lt_message
                      type = COND string( WHEN lv_error = abap_true THEN `Error` ELSE `Success` ) ).
    list_load( ).

  ENDMETHOD.

  METHOD list_load.

    CLEAR t_row.
    IF plant IS INITIAL.
      list_title = `Rework`.
      RETURN.
    ENDIF.
    TRY.
        t_row = rows_map( rework  = source_get( )->rework_list( plant     = plant
                                                                open_only = xsdbool( show_done = abap_false ) )
                          reasons = t_reason ).
      CATCH cx_root INTO DATA(lx_error).
        strip->set( val  = lx_error->get_text( )
                    type = `Error` ).
    ENDTRY.
    list_title = COND #( WHEN show_done = abap_true
                         THEN |Rework in plant { plant } ({ lines( t_row ) })|
                         ELSE |Open rework in plant { plant } ({ lines( t_row ) })| ).

  ENDMETHOD.

  METHOD entry_check.

    IF entry-order IS INITIAL.
      INSERT `Please load an order first.` INTO TABLE result.
      RETURN.
    ENDIF.
    IF entry-operation IS INITIAL.
      INSERT `Please select an operation.` INTO TABLE result.
    ENDIF.
    IF entry-quantity <= 0.
      INSERT `Please enter a quantity greater than 0.` INTO TABLE result.
    ENDIF.
    IF entry-reason IS INITIAL.
      INSERT `Please select a reason.` INTO TABLE result.
    ENDIF.
    IF entry-text IS INITIAL.
      INSERT `Please describe what is to be reworked.` INTO TABLE result.
    ENDIF.
    IF entry-work_center IS INITIAL.
      INSERT `Please select the work center of the rework.` INTO TABLE result.
    ENDIF.

  ENDMETHOD.

  METHOD rows_map.

    LOOP AT rework INTO DATA(ls_rework).
      DATA(lv_reason) = VALUE #( reasons[ key = ls_rework-entry-reason ]-text OPTIONAL ).
      INSERT VALUE #( id          = ls_rework-id
                      order       = |{ ls_rework-entry-order } / { ls_rework-entry-operation }|
                      material    = ls_rework-material
                      quantity    = |{ zabaputil_cl_util_util_context=>conv_number_to_string_short( ls_rework-entry-quantity ) } { ls_rework-entry-unit }|
                      reason      = COND #( WHEN lv_reason IS NOT INITIAL THEN lv_reason ELSE ls_rework-entry-reason )
                      text        = ls_rework-entry-text
                      work_center = ls_rework-entry-work_center
                      created     = |{ ls_rework-created_at+6(2) }.{ ls_rework-created_at+4(2) }. { ls_rework-created_at+8(2) }:{ ls_rework-created_at+10(2) }, { ls_rework-created_by }|
                      status      = VALUE #( text  = COND #( WHEN ls_rework-done = abap_true THEN `done` ELSE `open` )
                                             state = COND #( WHEN ls_rework-done = abap_true THEN `Success` ELSE `Warning` ) )
                      can_close   = xsdbool( ls_rework-done = abap_false )
                      close       = VALUE #( text        = `Done`
                                             icon        = `sap-icon://accept`
                                             visible     = xsdbool( ls_rework-done = abap_false )
                                             press       = `DONE`
                                             press_value = ls_rework-id ) ) INTO TABLE result.
    ENDLOOP.

  ENDMETHOD.

ENDCLASS.
