"! <p class="shorttext synchronized" lang="en">HU confirmation - the app</p>
"!
"! Start with: <em>?app_start=zcerp_cl_pp_hu_app</em>
"! (with <em>&source=demo</em> for the sample orders and the sample
"! warehouse, without a system, <em>&order=...</em> to open an order at once,
"! and <em>&warehouse=</em>, <em>&packaging=</em>, <em>&bin=</em> for where a
"! new handling unit is built - the defaults are those of the sample
"! warehouse: W100, PK-PALLET, GR-01)
"!
"! Finished handling units reported to the production order at the end of
"! the line: scan the order, scan the handling unit the goods are packed in
"! or build a new one ("Build HU"), give the quantity. "Confirm"
"! confirms the yield on the last operation of the order and posts the
"! goods receipt of the handling unit; the list below shows the handling
"! units received for the order. Order and handling unit are scanned into
"! the scan field of the custom controls (z2ui5_cl_cci_scan_input). The
"! screen and the code are English.
"!
"! Reads and posts through a <em>zcerp_if_pp_hu_source</em>:
"! zcerp_cl_pp_hu_source_live, through business-api. With
"! <em>source=demo</em> business-api answers with its mock - the sample
"! orders of plant 1000 and the sample warehouse W100
"! (zcerp_cl_99_app, the common entry, in every roundtrip).
CLASS zcerp_cl_pp_hu_app DEFINITION
  INHERITING FROM zcerp_cl_99_app
  PUBLIC
  FINAL
  CREATE PUBLIC.

  PUBLIC SECTION.

    TYPES:
      " a line of the list of handling units received
      BEGIN OF ty_s_row,
        hu               TYPE string,
        quantity         TYPE string,
        storage_location TYPE string,
        posted           TYPE string,
      END OF ty_s_row.
    TYPES ty_t_row TYPE STANDARD TABLE OF ty_s_row WITH EMPTY KEY.

    " ONLY bound data here - PUBLIC attributes are serialized every roundtrip
    DATA scan        TYPE string.
    DATA has_order   TYPE abap_bool.
    DATA order_title TYPE string.
    DATA order_text  TYPE string.
    DATA progress    TYPE i.
    DATA progress_text TYPE string.
    DATA can_post    TYPE abap_bool.
    " what is reported - the quantity as typed
    DATA hu          TYPE string.
    DATA quantity    TYPE string.
    DATA unit        TYPE string.
    DATA final       TYPE abap_bool.
    DATA t_row       TYPE ty_t_row.
    DATA list_title  TYPE string.
    DATA row_layout  TYPE REF TO z2ui5_cl_utk_layo_manager.

    "! What keeps the handling unit from being reported, as texts - empty:
    "! report it
    "! @parameter open | what is still open of the order
    CLASS-METHODS entry_check
      IMPORTING
        entry         TYPE zcerp_if_pp_hu_source=>ty_s_entry
        open          TYPE zcerp_if_pp_hu_source=>ty_quantity
      RETURNING
        VALUE(result) TYPE string_table.

    "! What is still open of the order - never below 0
    CLASS-METHODS open_get
      IMPORTING
        header        TYPE zcerp_if_pp_hu_source=>ty_s_order
      RETURNING
        VALUE(result) TYPE zcerp_if_pp_hu_source=>ty_quantity.

    "! The handling units received as the table shows them
    CLASS-METHODS rows_map
      IMPORTING
        receipts      TYPE zcerp_if_pp_hu_source=>ty_t_receipt
      RETURNING
        VALUE(result) TYPE ty_t_row.

  PROTECTED SECTION.
    METHODS app_main REDEFINITION.
    DATA client      TYPE REF TO z2ui5_if_client.
    " the source, kept over the roundtrips
    DATA source      TYPE REF TO zcerp_if_pp_hu_source.
    " the order loaded
    DATA header      TYPE zcerp_if_pp_hu_source=>ty_s_order.
    " where a new handling unit is built
    DATA warehouse   TYPE string.
    DATA packaging   TYPE string.
    DATA bin         TYPE string.

    METHODS view_display.
    METHODS on_event.
    METHODS order_load.
    METHODS hu_create.
    METHODS hu_post.
    METHODS layouts_init.
    METHODS source_get
      RETURNING
        VALUE(result) TYPE REF TO zcerp_if_pp_hu_source.

  PRIVATE SECTION.
ENDCLASS.


CLASS zcerp_cl_pp_hu_app IMPLEMENTATION.

  METHOD app_main.

    me->client = client.

    IF client->check_on_init( ).
      layouts_init( ).
      scan      = client->get_start_param( `order` ).
      warehouse = to_upper( client->get_start_param( `warehouse` ) ).
      packaging = to_upper( client->get_start_param( `packaging` ) ).
      bin       = to_upper( client->get_start_param( `bin` ) ).
      IF warehouse IS INITIAL.
        warehouse = user_default( `/SCWM/LGN` ).
      ENDIF.
      IF packaging IS INITIAL.
        packaging = sample( `PP_PACKAGING` ).
      ENDIF.
      IF bin IS INITIAL.
        bin = sample( `PP_BIN` ).
      ENDIF.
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

    DATA(box) = zcerp_cl_99_showcase=>workspace( page = page app = `ZCERP_CL_PP_HU_APP`
        title = `Confirm HU for the order` ).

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
    detail->tag( `ProgressIndicator`
        )->a( n = `percentValue` v = client->_bind( progress )
        )->a( n = `displayValue` v = client->_bind( progress_text )
        )->a( n = `showValue`    v = `true`
        )->a( n = `state`        v = `Success`
        )->a( n = `width`        v = `30rem`
        )->a( n = `class`        v = `sapUiTinyMarginTop` ).

    DATA(hu_row) = detail->ele( `HBox`
        )->a( n = `alignItems` v = `End`
        )->a( n = `wrap`       v = `Wrap`
        )->a( n = `class`      v = `sapUiSmallMarginTop` ).

    DATA(hu_box) = hu_row->ele( `VBox`
        )->a( n = `class` v = `sapUiSmallMarginEnd`
        )->tag( `Label`
            )->a( n = `text` v = `Handling Unit` ).
    z2ui5_cl_cci_scan_input=>render(
        view          = hu_box
        id            = `hu`
        value         = client->_bind( hu )
        placeholder   = `Scan HU`
        width         = `14rem`
        selectonfocus = `true`
        submit        = client->_event( `HU` ) ).

    hu_row->tag( `Button`
        )->a( n = `text`    v = `Build HU`
        )->a( n = `icon`    v = `sap-icon://product`
        )->a( n = `enabled` v = client->_bind( can_post )
        )->a( n = `press`   v = client->_event( `HU_CREATE` )
        )->a( n = `class`   v = `sapUiSmallMarginEnd`

        )->ele( `VBox`
            )->a( n = `class` v = `sapUiSmallMarginEnd`
            )->tag( `Label`
                )->a( n = `text`     v = `Yield`
                )->a( n = `labelFor` v = `quantity`
            )->tag( `Input`
                )->a( n = `id`          v = `quantity`
                )->a( n = `value`       v = client->_bind( quantity )
                )->a( n = `description` v = client->_bind( unit )
                )->a( n = `width`       v = `8rem`
        )->end(

        )->tag( `CheckBox`
            )->a( n = `text`     v = `Final confirmation`
            )->a( n = `selected` v = client->_bind( final )
            )->a( n = `class`    v = `sapUiSmallMarginEnd`

        )->tag( `Button`
            )->a( n = `text`    v = `Confirm`
            )->a( n = `icon`    v = `sap-icon://accept`
            )->a( n = `type`    v = `Emphasized`
            )->a( n = `enabled` v = client->_bind( can_post )
            )->a( n = `press`   v = client->_event( `POST` ) ).

    z2ui5_cl_utk_layo_builder=>xml_build_table(
        i_data         = REF #( t_row )
        i_no_data_text = `No handling unit reported for the order yet.`
        i_xml          = detail->ele( `VBox`
                             )->a( n = `class` v = `sapUiMediumMarginTop` )
        i_client       = client
        i_layout       = row_layout
        i_headertext   = client->_bind( list_title )
        i_col_sort     = abap_true ).

    client->view_display( view->stringify( ) ).

  ENDMETHOD.

  METHOD on_event.

    CASE client->get_event( ).
      WHEN `ORDER`.
        order_load( ).
      WHEN `HU`.
        TRY.
            source_get( )->hu_check( EXPORTING warehouse = warehouse
                                               hu        = hu
                                     IMPORTING messages  = DATA(lt_message) ).
          CATCH cx_root INTO DATA(lx_error).
            INSERT lx_error->get_text( ) INTO TABLE lt_message.
        ENDTRY.
        IF lt_message IS INITIAL.
          strip->set( |Handling unit { condense( hu ) } found - enter the yield, then confirm.| ).
        ELSE.
          strip->set_texts( val  = lt_message
                            type = `Error` ).
        ENDIF.
      WHEN `HU_CREATE`.
        hu_create( ).
      WHEN `POST`.
        hu_post( ).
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
        handle02 = `HANDLING_UNITS`
        t_column = VALUE #( ( fname = `HU`               text = `Handling Unit` )
                            ( fname = `QUANTITY`         text = `Quantity` halign = `End` )
                            ( fname = `STORAGE_LOCATION` text = `Stor. loc.` )
                            ( fname = `POSTED`           text = `Posted` ) ) ).

  ENDMETHOD.

  METHOD source_get.

    " one source: what it reads - a system or the sample data - is said by
    " zcerp_cl_99_app_source at the start of the roundtrip
    IF source IS NOT BOUND.
      source = NEW zcerp_cl_pp_hu_source_live( ).
    ENDIF.
    result = source.

  ENDMETHOD.

  METHOD order_load.

    CLEAR: header, has_order, can_post, order_title, order_text, progress, progress_text, hu, quantity, unit, final,
           t_row, list_title.
    strip->clear( ).

    TRY.
        source_get( )->order_read( EXPORTING order    = condense( scan )
                                   IMPORTING header   = header
                                             receipts = DATA(lt_receipt)
                                             messages = DATA(lt_message) ).
      CATCH cx_root INTO DATA(lx_error).
        INSERT lx_error->get_text( ) INTO TABLE lt_message.
    ENDTRY.
    IF lt_message IS NOT INITIAL.
      CLEAR header.
      strip->set_texts( val  = lt_message
                        type = `Error` ).
      RETURN.
    ENDIF.

    DATA(lv_open) = open_get( header ).
    scan        = header-order.
    unit        = header-unit.
    has_order   = abap_true.
    can_post    = xsdbool( header-released = abap_true AND header-completed = abap_false AND lv_open > 0 ).
    order_title = |Order { header-order }: { header-material }|.
    order_text  = |Plant { header-plant }, storage location { header-storage_location }, status { header-status } - | &&
                  |confirmed is operation { header-operation } { header-operation_text }|.
    IF header-quantity > 0.
      progress = nmin( val1 = 100
                       val2 = header-delivered * 100 / header-quantity ).
    ENDIF.
    progress_text = |{ zabaputil_cl_util_util_context=>conv_number_to_string_short( header-delivered ) } of | &&
                    |{ zabaputil_cl_util_util_context=>conv_number_to_string_short( header-quantity ) } { header-unit } delivered, | &&
                    |open { zabaputil_cl_util_util_context=>conv_number_to_string_short( lv_open ) } { header-unit }|.
    t_row      = rows_map( lt_receipt ).
    list_title = |Reported handling units ({ lines( t_row ) })|.

    IF header-completed = abap_true.
      strip->set( val  = `The order is technically completed - nothing more is reported.`
                  type = `Warning` ).
    ELSEIF header-released = abap_false.
      strip->set( val  = `The order is not released - report handling units only after the release.`
                  type = `Warning` ).
    ELSEIF lv_open <= 0.
      strip->set( val  = `The order quantity is fully delivered.`
                  type = `Success` ).
    ELSE.
      strip->set( `Scan or build a finished handling unit, enter the yield, then confirm.` ).
    ENDIF.

  ENDMETHOD.

  METHOD hu_create.

    TRY.
        source_get( )->hu_create( EXPORTING warehouse = warehouse
                                            packaging = packaging
                                            bin       = bin
                                  IMPORTING hu        = DATA(lv_hu)
                                            messages  = DATA(lt_message) ).
      CATCH cx_root INTO DATA(lx_error).
        INSERT lx_error->get_text( ) INTO TABLE lt_message.
    ENDTRY.
    IF lv_hu IS INITIAL.
      strip->set_texts( val  = lt_message
                        type = `Error` ).
      RETURN.
    ENDIF.
    hu = lv_hu.
    strip->set( val  = |Handling unit { lv_hu } built ({ packaging } on { bin }, warehouse { warehouse }) - enter the yield, then confirm.|
                type = `Success` ).

  ENDMETHOD.

  METHOD hu_post.

    DATA(ls_entry) = VALUE zcerp_if_pp_hu_source=>ty_s_entry( order     = header-order
                                                              operation = header-operation
                                                              hu        = condense( hu )
                                                              unit      = header-unit
                                                              final     = final ).
    IF condense( quantity ) <> `` AND zabaputil_cl_util_util_context=>check_is_number_text( quantity ) = abap_false.
      strip->set( val  = |"{ quantity }" is not a quantity.|
                  type = `Error` ).
      RETURN.
    ELSEIF condense( quantity ) <> ``.
      ls_entry-quantity = zabaputil_cl_util_util_context=>conv_string_to_number( quantity ).
    ENDIF.
    DATA(lt_problem) = entry_check( entry = ls_entry
                                    open  = open_get( header ) ).
    IF lt_problem IS INITIAL.
      TRY.
          source_get( )->hu_check( EXPORTING warehouse = warehouse
                                             hu        = ls_entry-hu
                                   IMPORTING messages  = lt_problem ).
        CATCH cx_root INTO DATA(lx_check).
          INSERT lx_check->get_text( ) INTO TABLE lt_problem.
      ENDTRY.
    ENDIF.
    IF lt_problem IS NOT INITIAL.
      strip->set_texts( val  = lt_problem
                        type = `Error` ).
      RETURN.
    ENDIF.

    TRY.
        source_get( )->post( EXPORTING entry    = ls_entry
                             IMPORTING messages = DATA(lt_message)
                                       is_error = DATA(lv_error) ).
      CATCH cx_root INTO DATA(lx_error).
        lv_error = abap_true.
        INSERT lx_error->get_text( ) INTO TABLE lt_message.
    ENDTRY.

    " the confirmation may stand even if the receipt failed - read anew
    scan = header-order.
    order_load( ).
    IF lv_error = abap_true.
      strip->set_texts( val  = lt_message
                        type = `Error` ).
      RETURN.
    ENDIF.
    strip->set( val  = |Handling unit { ls_entry-hu } with { zabaputil_cl_util_util_context=>conv_number_to_string_short( ls_entry-quantity ) } { ls_entry-unit } | &&
                       |confirmed for order { ls_entry-order } and put away.|
                type = `Success` ).

  ENDMETHOD.

  METHOD entry_check.

    IF entry-order IS INITIAL.
      INSERT `Please load an order first.` INTO TABLE result.
      RETURN.
    ENDIF.
    IF entry-operation IS INITIAL.
      INSERT `The order has no operation to confirm.` INTO TABLE result.
    ENDIF.
    IF entry-hu IS INITIAL.
      INSERT `Please scan or build a handling unit.` INTO TABLE result.
    ENDIF.
    IF entry-quantity <= 0.
      INSERT `Please enter a yield greater than 0.` INTO TABLE result.
    ELSEIF entry-quantity > open.
      INSERT |Only { zabaputil_cl_util_util_context=>conv_number_to_string_short( open ) } { entry-unit } are still open.| INTO TABLE result.
    ENDIF.

  ENDMETHOD.

  METHOD open_get.

    result = header-quantity - header-delivered.
    IF result < 0.
      result = 0.
    ENDIF.

  ENDMETHOD.

  METHOD rows_map.

    LOOP AT receipts INTO DATA(ls_receipt).
      INSERT VALUE #( hu               = ls_receipt-hu
                      quantity         = |{ zabaputil_cl_util_util_context=>conv_number_to_string_short( ls_receipt-quantity ) } { ls_receipt-unit }|
                      storage_location = ls_receipt-storage_location
                      posted           = |{ ls_receipt-posting_date+6(2) }.{ ls_receipt-posting_date+4(2) }.{ ls_receipt-posting_date(4) }, { ls_receipt-user_name }| )
             INTO TABLE result.
    ENDLOOP.

  ENDMETHOD.

ENDCLASS.
