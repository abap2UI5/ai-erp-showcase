"! <p class="shorttext synchronized" lang="en">Component check - the app</p>
"!
"! Start with: <em>?app_start=zcerp_cl_pp_comp_app</em>
"! (with <em>&source=demo</em> for the sample orders, without a system, and
"! <em>&order=...</em> to open an order at once)
"!
"! The check of what is built in against the production order, at the
"! work center: scan the order - its components are listed with what is
"! required. Then scan every component built in, with its quantity: a
"! component of the order counts up and turns green when its requirement is
"! reached, a material that is no component of the order is listed red.
"! "Save" keeps the check (own table and application log) - nothing is
"! posted in the system. Order and component are scanned into the scan
"! field of the custom controls (z2ui5_cl_cci_scan_input). The screen and
"! the code are English.
"!
"! Reads and keeps through a <em>zcerp_if_pp_comp_source</em>:
"! zcerp_cl_pp_comp_source_live, through business-api. With
"! <em>source=demo</em> business-api answers with its mock - the sample
"! orders of plant 1000 (zcerp_cl_99_app, the common entry, in every roundtrip).
CLASS zcerp_cl_pp_comp_app DEFINITION
  INHERITING FROM zcerp_cl_99_app
  PUBLIC
  FINAL
  CREATE PUBLIC.

  PUBLIC SECTION.

    TYPES:
      " a line of the check as the table shows it
      BEGIN OF ty_s_row,
        " the material and its description
        component   TYPE z2ui5_cl_utk_layo_builder=>ty_s_cell_objident,
        quantity    TYPE string,
        " its state is Success, Warning, Error or None - never empty
        status      TYPE z2ui5_cl_utk_layo_builder=>ty_s_cell_objstatus,
      END OF ty_s_row.
    TYPES ty_t_row TYPE STANDARD TABLE OF ty_s_row WITH EMPTY KEY.
    TYPES:
      BEGIN OF ty_s_saved,
        title TYPE string,
        text  TYPE string,
      END OF ty_s_saved.
    TYPES ty_t_saved TYPE STANDARD TABLE OF ty_s_saved WITH EMPTY KEY.

    " ONLY bound data here - PUBLIC attributes are serialized every roundtrip
    DATA scan        TYPE string.
    DATA has_order   TYPE abap_bool.
    DATA order_title TYPE string.
    DATA order_text  TYPE string.
    " the component scanned and its quantity, as typed
    DATA material    TYPE string.
    DATA quantity    TYPE string VALUE `1`.
    DATA t_row       TYPE ty_t_row.
    DATA summary     TYPE string.
    DATA can_save    TYPE abap_bool.
    DATA t_saved     TYPE ty_t_saved.
    DATA has_saved   TYPE abap_bool.
    DATA row_layout  TYPE REF TO z2ui5_cl_utk_layo_manager.

    "! The lines of a new check: one per material of the components, the
    "! requirements of a material added up
    CLASS-METHODS results_init
      IMPORTING
        components    TYPE zcerp_if_pp_comp_source=>ty_t_component
      RETURNING
        VALUE(result) TYPE zcerp_if_pp_comp_source=>ty_t_result.

    "! Counts a scanned material: on its line, or on a line of its own as a
    "! foreign material
    "! @parameter is_component | abap_true: a component of the order
    CLASS-METHODS scan_apply
      IMPORTING
        material     TYPE string
        quantity     TYPE zcerp_if_pp_comp_source=>ty_quantity
      EXPORTING
        is_component TYPE abap_bool
      CHANGING
        results      TYPE zcerp_if_pp_comp_source=>ty_t_result.

    "! The outcome of every line - complete, partial, open or foreign
    CLASS-METHODS results_evaluate
      CHANGING
        results TYPE zcerp_if_pp_comp_source=>ty_t_result.

  PROTECTED SECTION.
    METHODS app_main REDEFINITION.
    DATA client      TYPE REF TO z2ui5_if_client.
    " the source, kept over the roundtrips
    DATA source      TYPE REF TO zcerp_if_pp_comp_source.
    " the order loaded, its components and the check so far
    DATA order       TYPE string.
    DATA components  TYPE zcerp_if_pp_comp_source=>ty_t_component.
    DATA results     TYPE zcerp_if_pp_comp_source=>ty_t_result.

    METHODS view_display.
    METHODS on_event.
    METHODS order_load.
    METHODS material_scan.
    METHODS check_save.
    "! the table, the summary and the saved checks anew
    METHODS rows_build.
    METHODS layouts_init.
    METHODS source_get
      RETURNING
        VALUE(result) TYPE REF TO zcerp_if_pp_comp_source.

  PRIVATE SECTION.
ENDCLASS.


CLASS zcerp_cl_pp_comp_app IMPLEMENTATION.

  METHOD app_main.

    me->client = client.

    IF client->check_on_init( ).
      layouts_init( ).
      scan = client->get_start_param( `order` ).
      IF scan IS INITIAL.
        scan = sample( `PP_ORDER_COMPONENTS` ).
      ENDIF.
      IF scan IS NOT INITIAL.
        order_load( ).
      ELSE.
        strip->set( `Please scan or enter a production order.` ).
      ENDIF.
      view_display( ).
    ELSEIF client->check_on_navigated( ).
      " back from a popup (the layout popup of the table) or a restored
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
        )->a( n = `xmlns`     v = `sap.m`
        )->a( n = `xmlns:core` v = `sap.ui.core`
        )->a( n = `xmlns:mvc` v = `sap.ui.core.mvc` ).

    " the namespace of the custom controls - the scan fields
    z2ui5_cl_cci=>xmlns( root ).

    DATA(page) = root->a( n = `displayBlock` v = `true`
        )->a( n = `height`       v = `100%`

        )->ele( `Page`
            )->a( n = `class` v = `erpPage erpWork` ).
    zcerp_cl_99_showcase=>toolbar( page = page title = `AI ERP Showcase` icon = `sap-icon://factory`
        back = COND #( WHEN client->check_app_prev_stack( ) = abap_true THEN client->_event_nav_app_leave( ) ) ).

    DATA(box) = zcerp_cl_99_showcase=>workspace( page = page app = `ZCERP_CL_PP_COMP_APP`
        title = `Component check` ).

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

    DATA(scan_row) = detail->ele( `HBox`
        )->a( n = `alignItems` v = `End`
        )->a( n = `wrap`       v = `Wrap`
        )->a( n = `class`      v = `sapUiSmallMarginTop` ).

    DATA(material_box) = scan_row->ele( `VBox`
        )->a( n = `class` v = `sapUiSmallMarginEnd`
        )->tag( `Label`
            )->a( n = `text` v = `Installed component` ).
    z2ui5_cl_cci_scan_input=>render(
        view          = material_box
        id            = `material`
        value         = client->_bind( material )
        placeholder   = `Scan material`
        width         = `14rem`
        uppercase     = `true`
        selectonfocus = `true`
        submit        = client->_event( `SCAN` ) ).

    scan_row->ele( `VBox`
        )->a( n = `class` v = `sapUiSmallMarginEnd`
        )->tag( `Label`
            )->a( n = `text`     v = `Quantity`
            )->a( n = `labelFor` v = `quantity`
        )->tag( `Input`
            )->a( n = `id`     v = `quantity`
            )->a( n = `value`  v = client->_bind( quantity )
            )->a( n = `width`  v = `6rem`
            )->a( n = `submit` v = client->_event( `SCAN` ) ).

    scan_row->tag( `Button`
        )->a( n = `text`  v = `Record`
        )->a( n = `icon`  v = `sap-icon://add`
        )->a( n = `press` v = client->_event( `SCAN` )
        )->a( n = `class` v = `sapUiSmallMarginEnd`
        )->tag( `Button`
            )->a( n = `text`    v = `Save`
            )->a( n = `icon`    v = `sap-icon://save`
            )->a( n = `type`    v = `Emphasized`
            )->a( n = `enabled` v = client->_bind( can_save )
            )->a( n = `press`   v = client->_event( `SAVE` )
            )->a( n = `class`   v = `sapUiSmallMarginEnd`
        )->tag( `Button`
            )->a( n = `text`  v = `Count again`
            )->a( n = `icon`  v = `sap-icon://refresh`
            )->a( n = `press` v = client->_event( `RESTART` ) ).

    z2ui5_cl_utk_layo_builder=>xml_build_table(
        i_data       = REF #( t_row )
        i_xml        = detail->ele( `VBox`
                           )->a( n = `class` v = `sapUiSmallMarginTop` )
        i_client     = client
        i_layout     = row_layout
        i_headertext = client->_bind( summary )
        i_col_sort   = abap_true ).

    detail->ele( `List`
        )->a( n = `headerText` v = `Saved checks`
        )->a( n = `items`      v = client->_bind( t_saved )
        )->a( n = `visible`    v = client->_bind( has_saved )
        )->a( n = `class`      v = `sapUiSmallMarginTop`
        )->tag( `StandardListItem`
            )->a( n = `title`       v = `{TITLE}`
            )->a( n = `description` v = `{TEXT}`
            )->a( n = `icon`        v = `sap-icon://checklist` ).

    client->view_display( view->stringify( ) ).

  ENDMETHOD.

  METHOD on_event.

    CASE client->get_event( ).
      WHEN `ORDER`.
        order_load( ).
      WHEN `SCAN`.
        material_scan( ).
      WHEN `RESTART`.
        results = results_init( components ).
        rows_build( ).
        strip->set( `The count starts again.` ).
      WHEN `SAVE`.
        check_save( ).
      WHEN OTHERS.
        " the settings and the column sort of the table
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
        handle02 = `CHECK`
        t_column = VALUE #( ( fname = `COMPONENT` text = `Component` )
                            ( fname = `QUANTITY`  text = `Counted / target` )
                            ( fname = `STATUS`    text = `Result` ) ) ).

  ENDMETHOD.

  METHOD source_get.

    " one source: what it reads - a system or the sample data - is said by
    " zcerp_cl_99_app_source at the start of the roundtrip
    IF source IS NOT BOUND.
      source = NEW zcerp_cl_pp_comp_source_live( ).
    ENDIF.
    result = source.

  ENDMETHOD.

  METHOD order_load.

    CLEAR: order, components, results, has_order, order_title, order_text, material.
    strip->clear( ).

    TRY.
        source_get( )->order_read( EXPORTING order      = condense( scan )
                                   IMPORTING header     = DATA(ls_header)
                                             components = components
                                             messages   = DATA(lt_message) ).
      CATCH cx_root INTO DATA(lx_error).
        INSERT lx_error->get_text( ) INTO TABLE lt_message.
    ENDTRY.
    IF lt_message IS NOT INITIAL.
      CLEAR components.
      strip->set_texts( val  = lt_message
                        type = `Error` ).
      rows_build( ).
      RETURN.
    ENDIF.

    order       = ls_header-order.
    scan        = order.
    has_order   = abap_true.
    order_title = |Order { ls_header-order }: { ls_header-material } { ls_header-description }|.
    order_text  = |Plant { ls_header-plant }, { zabaputil_cl_util_util_context=>conv_number_to_string_short( ls_header-quantity ) } { ls_header-unit }, | &&
                  |{ lines( components ) } components|.
    results = results_init( components ).
    rows_build( ).
    IF components IS INITIAL.
      strip->set( val  = `The order has no components.`
                  type = `Warning` ).
    ELSEIF ls_header-completed = abap_true.
      strip->set( val  = `The order is technically completed - the check is only a record now.`
                  type = `Warning` ).
    ELSE.
      strip->set( `Now scan every installed component.` ).
    ENDIF.

  ENDMETHOD.

  METHOD material_scan.

    DATA lv_quantity TYPE zcerp_if_pp_comp_source=>ty_quantity.

    DATA(lv_material) = to_upper( condense( material ) ).
    IF has_order = abap_false.
      strip->set( val  = `Please load an order first.`
                  type = `Error` ).
      RETURN.
    ENDIF.
    IF lv_material IS INITIAL.
      strip->set( val  = `Please scan a material.`
                  type = `Error` ).
      RETURN.
    ENDIF.
    IF condense( quantity ) = ``.
      lv_quantity = 1.
    ELSEIF zabaputil_cl_util_util_context=>check_is_number_text( quantity ) = abap_false.
      strip->set( val  = |"{ quantity }" is not a quantity.|
                  type = `Error` ).
      RETURN.
    ELSE.
      lv_quantity = zabaputil_cl_util_util_context=>conv_string_to_number( quantity ).
    ENDIF.
    IF lv_quantity <= 0.
      strip->set( val  = `The quantity must be greater than 0.`
                  type = `Error` ).
      RETURN.
    ENDIF.

    scan_apply( EXPORTING material     = lv_material
                          quantity     = lv_quantity
                IMPORTING is_component = DATA(lv_hit)
                CHANGING  results      = results ).
    rows_build( ).
    IF lv_hit = abap_true.
      strip->set( val  = |{ lv_material }: { zabaputil_cl_util_util_context=>conv_number_to_string_short( lv_quantity ) } counted.|
                  type = `Success` ).
    ELSE.
      strip->set( val  = |{ lv_material } is not a component of order { order } - wrong material installed?|
                  type = `Error` ).
    ENDIF.
    CLEAR material.
    quantity = `1`.

  ENDMETHOD.

  METHOD check_save.

    TRY.
        source_get( )->check_save( EXPORTING order    = order
                                             results  = results
                                   IMPORTING messages = DATA(lt_message)
                                             is_error = DATA(lv_error) ).
      CATCH cx_root INTO DATA(lx_error).
        lv_error = abap_true.
        INSERT lx_error->get_text( ) INTO TABLE lt_message.
    ENDTRY.
    strip->set_texts( val  = lt_message
                      type = COND string( WHEN lv_error = abap_true THEN `Error` ELSE `Success` ) ).
    rows_build( ).

  ENDMETHOD.

  METHOD rows_build.

    DATA lv_open    TYPE i.
    DATA lv_foreign TYPE i.
    DATA lv_done    TYPE i.

    results_evaluate( CHANGING results = results ).
    CLEAR: t_row, t_saved.
    LOOP AT results INTO DATA(ls_result).
      DATA(ls_row) = VALUE ty_s_row(
          component   = VALUE #( title = ls_result-material
                                 text  = VALUE #( components[ material = ls_result-material ]-description OPTIONAL ) )
          quantity    = |{ zabaputil_cl_util_util_context=>conv_number_to_string_short( ls_result-scanned ) } / | &&
                        |{ zabaputil_cl_util_util_context=>conv_number_to_string_short( ls_result-required ) } { ls_result-unit }| ).
      CASE ls_result-result.
        WHEN zcerp_if_pp_comp_source=>c_result-complete.
          ls_row-status = VALUE #( text  = `complete`
                                   state = `Success`
                                   icon  = `sap-icon://accept` ).
          lv_done = lv_done + 1.
        WHEN zcerp_if_pp_comp_source=>c_result-partial.
          ls_row-status = VALUE #( text  = `partial`
                                   state = `Warning`
                                   icon  = `sap-icon://warning` ).
          lv_open = lv_open + 1.
        WHEN zcerp_if_pp_comp_source=>c_result-foreign.
          ls_row-status = VALUE #( text  = `foreign material`
                                   state = `Error`
                                   icon  = `sap-icon://error` ).
          ls_row-component-text = `no component of the order`.
          ls_row-quantity       = |{ zabaputil_cl_util_util_context=>conv_number_to_string_short( ls_result-scanned ) } counted|.
          lv_foreign = lv_foreign + 1.
        WHEN OTHERS.
          ls_row-status = VALUE #( text  = `open`
                                   state = `None`
                                   icon  = `sap-icon://pending` ).
          lv_open = lv_open + 1.
      ENDCASE.
      INSERT ls_row INTO TABLE t_row.
    ENDLOOP.
    summary  = |{ lv_done } complete, { lv_open } open, { lv_foreign } foreign|.
    can_save = xsdbool( has_order = abap_true AND results IS NOT INITIAL ).

    IF has_order = abap_true.
      TRY.
          LOOP AT source_get( )->checks_read( order ) INTO DATA(ls_check).
            DATA(lv_ok) = 0.
            DATA(lv_bad) = 0.
            LOOP AT ls_check-results INTO ls_result.
              IF ls_result-result = zcerp_if_pp_comp_source=>c_result-complete.
                lv_ok = lv_ok + 1.
              ELSE.
                lv_bad = lv_bad + 1.
              ENDIF.
            ENDLOOP.
            INSERT VALUE #( title = |{ ls_check-checked_at+6(2) }.{ ls_check-checked_at+4(2) }.{ ls_check-checked_at(4) } | &&
                                    |{ ls_check-checked_at+8(2) }:{ ls_check-checked_at+10(2) } - { ls_check-user_name }|
                            text  = |{ lv_ok } complete, { lv_bad } open or foreign| ) INTO TABLE t_saved.
          ENDLOOP.
        CATCH cx_root.
          " the history is a help, no condition
          CLEAR t_saved.
      ENDTRY.
    ENDIF.
    has_saved = xsdbool( t_saved IS NOT INITIAL ).

  ENDMETHOD.

  METHOD results_init.

    LOOP AT components INTO DATA(ls_component).
      READ TABLE result ASSIGNING FIELD-SYMBOL(<ls_result>) WITH KEY material = to_upper( ls_component-material ).
      IF sy-subrc = 0.
        <ls_result>-required = <ls_result>-required + ls_component-quantity.
      ELSE.
        INSERT VALUE #( material = to_upper( ls_component-material )
                        required = ls_component-quantity
                        unit     = ls_component-unit
                        result   = zcerp_if_pp_comp_source=>c_result-open ) INTO TABLE result.
      ENDIF.
    ENDLOOP.

  ENDMETHOD.

  METHOD scan_apply.

    DATA(lv_material) = to_upper( condense( material ) ).
    READ TABLE results ASSIGNING FIELD-SYMBOL(<ls_result>) WITH KEY material = lv_material.
    IF sy-subrc = 0.
      <ls_result>-scanned = <ls_result>-scanned + quantity.
      is_component = xsdbool( <ls_result>-result <> zcerp_if_pp_comp_source=>c_result-foreign ).
    ELSE.
      INSERT VALUE #( material = lv_material
                      scanned  = quantity
                      result   = zcerp_if_pp_comp_source=>c_result-foreign ) INTO TABLE results.
      is_component = abap_false.
    ENDIF.
    results_evaluate( CHANGING results = results ).

  ENDMETHOD.

  METHOD results_evaluate.

    LOOP AT results ASSIGNING FIELD-SYMBOL(<ls_result>).
      IF <ls_result>-result = zcerp_if_pp_comp_source=>c_result-foreign.
        CONTINUE.
      ENDIF.
      <ls_result>-result = COND #( WHEN <ls_result>-scanned <= 0 THEN zcerp_if_pp_comp_source=>c_result-open
                                   WHEN <ls_result>-scanned < <ls_result>-required THEN zcerp_if_pp_comp_source=>c_result-partial
                                   ELSE zcerp_if_pp_comp_source=>c_result-complete ).
    ENDLOOP.

  ENDMETHOD.

ENDCLASS.
