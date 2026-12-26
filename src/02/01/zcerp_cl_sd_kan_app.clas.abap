"! <p class="shorttext synchronized" lang="en">Order board - the app</p>
"!
"! Start with: <em>?app_start=zcerp_cl_sd_kan_app</em>
"! (with <em>&source=demo</em> for the sample orders of business-api,
"! without a system)
"!
"! The orders of a period as a Kanban board (z2ui5_cl_cci_kanban), one
"! column per stage: open, in picking, delivered, invoiced. A card is an
"! order with its customer, its items, its deliveries and its value; one
"! open or in picking for more than a few days is orange. Moving a card
"! posts what the stage needs:
"! <ul>
"! <li>open to in picking: a delivery for the open items of the order</li>
"! <li>in picking to delivered: the goods issue of its deliveries - refused
"! with the reason while an item is not picked in full</li>
"! <li>delivered to invoiced: the invoice of every delivery with its goods
"! issue (zabaputil_if_bus_sd_bill=>create_from_delivery)</li>
"! </ul>
"! Every other move is refused with the reason (a goods issue is reversed
"! in the delivery rework, an invoice cancelled in the printing), and the
"! board is read anew after every move. A click on a card shows the order's
"! items with how much is delivered, issued and invoiced, and opens the
"! printing of its delivery note and invoice. The screen and the code are English.
"!
"! The orders come from a <em>zcerp_if_sd_pipe_source</em>
"! (zcerp_cl_sd_pipe_source_live, through business-api), the board is made
"! by zcerp_cl_sd_pipe. With <em>source=demo</em> business-api answers with
"! its mock (zcerp_cl_99_app, the common entry, in every roundtrip).
CLASS zcerp_cl_sd_kan_app DEFINITION
  INHERITING FROM zcerp_cl_99_app
  PUBLIC
  FINAL
  CREATE PUBLIC.

  PUBLIC SECTION.

    " ONLY bound data here - PUBLIC attributes are serialized every roundtrip
    TYPES:
      BEGIN OF ty_s_item_row,
        item        TYPE string,
        material    TYPE string,
        description TYPE string,
        quantity    TYPE string,
        delivered   TYPE string,
        issued      TYPE string,
        invoiced    TYPE string,
        value       TYPE string,
        state       TYPE string,
      END OF ty_s_item_row,
      BEGIN OF ty_s_key,
        key  TYPE string,
        text TYPE string,
      END OF ty_s_key.
    TYPES ty_t_item_row TYPE STANDARD TABLE OF ty_s_item_row WITH EMPTY KEY.
    TYPES ty_t_key TYPE STANDARD TABLE OF ty_s_key WITH EMPTY KEY.

    " the period: orders of that many days
    DATA days         TYPE string VALUE `30`.
    DATA t_days       TYPE ty_t_key.

    DATA t_column     TYPE z2ui5_cl_cci_kanban=>ty_t_column.
    DATA t_card       TYPE z2ui5_cl_cci_kanban=>ty_t_card.

    " the order clicked
    DATA detail_title TYPE string.
    DATA has_detail   TYPE abap_bool.
    DATA has_print    TYPE abap_bool.
    DATA t_item       TYPE ty_t_item_row.

    "! The rows of the items of an order: quantities as texts, the state by
    "! how far the item is
    CLASS-METHODS item_rows
      IMPORTING
        items         TYPE zcerp_if_sd_pipe_source=>ty_t_item
        document      TYPE string
      RETURNING
        VALUE(result) TYPE ty_t_item_row.

  PROTECTED SECTION.
    METHODS app_main REDEFINITION.
    DATA client       TYPE REF TO z2ui5_if_client.
    " the source, kept over the roundtrips
    DATA source       TYPE REF TO zcerp_if_sd_pipe_source.
    " the order clicked
    DATA order        TYPE string.
    " what was read last
    DATA mt_document  TYPE zcerp_if_sd_pipe_source=>ty_t_document.
    DATA mt_item      TYPE zcerp_if_sd_pipe_source=>ty_t_item.
    DATA mt_delivery  TYPE zcerp_if_sd_pipe_source=>ty_t_delivery.

    METHODS view_display.
    METHODS on_event.
    METHODS board_load.
    METHODS card_move.
    METHODS detail_show.
    METHODS source_get
      RETURNING
        VALUE(result) TYPE REF TO zcerp_if_sd_pipe_source.

  PRIVATE SECTION.
ENDCLASS.


CLASS zcerp_cl_sd_kan_app IMPLEMENTATION.

  METHOD app_main.

    me->client = client.

    IF client->check_on_init( ).
      t_days = VALUE #( ( key = `7`   text = `Last 7 days` )
                        ( key = `30`  text = `Last 30 days` )
                        ( key = `90`  text = `Last 90 days` ) ).
      board_load( ).
      view_display( ).
    ELSEIF client->check_on_navigated( ).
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

    DATA(box) = zcerp_cl_99_showcase=>workspace( page = page app = `ZCERP_CL_SD_KAN_APP`
        title = `Sales order board` ).

    box->ele( `HBox`
        )->a( n = `alignItems` v = `End`
        )->a( n = `wrap`       v = `Wrap`

        )->ele( `VBox`
            )->a( n = `class` v = `sapUiSmallMarginEnd`
            )->tag( `Label`
                )->a( n = `text`     v = `Period`
                )->a( n = `labelFor` v = `days`
            )->ele( `Select`
                )->a( n = `id`          v = `days`
                )->a( n = `selectedKey` v = client->_bind( days )
                )->a( n = `items`       v = client->_bind( t_days )
                )->a( n = `width`       v = `12rem`
                )->a( n = `change`      v = client->_event( `REFRESH` )
                )->tag( n = `Item` ns = `core`
                    )->a( n = `key`  v = `{KEY}`
                    )->a( n = `text` v = `{TEXT}`
            )->end(
        )->end(

        )->tag( `Button`
            )->a( n = `text`  v = `Refresh`
            )->a( n = `icon`  v = `sap-icon://refresh`
            )->a( n = `press` v = client->_event( `REFRESH` ) ).

    strip->set_output( client      = client
                       view        = box
                       style_class = `sapUiSmallMarginTopBottom` ).

    z2ui5_cl_cci_kanban=>render(
        view        = box
        columns     = client->_bind( t_column )
        cards       = client->_bind( t_card )
        columnwidth = `17.75rem`
        height      = `480px`
        cardmove    = client->_event( val   = `MOVE`
                                      t_arg = VALUE #( ( `${$parameters>/key}` )
                                                       ( `${$parameters>/from}` )
                                                       ( `${$parameters>/to}` ) ) )
        cardpress   = client->_event( val = `CARD`
                                      arg = `${$parameters>/key}` ) ).

    DATA(detail) = box->ele( `Panel`
        )->a( n = `headerText` v = client->_bind( detail_title )
        )->a( n = `visible`    v = client->_bind( has_detail )
        )->a( n = `class`      v = `sapUiSmallMarginTop` ).

    detail->ele( `headerToolbar`
        )->ele( `Toolbar`
            )->tag( `Title`
                )->a( n = `text` v = client->_bind( detail_title )
            )->tag( `ToolbarSpacer`
            )->tag( `Button`
                )->a( n = `text`    v = `Delivery note and invoice`
                )->a( n = `icon`    v = `sap-icon://pdf-attachment`
                )->a( n = `enabled` v = client->_bind( has_print )
                )->a( n = `press`   v = client->_event( `PRINT` ) ).

    detail->ele( `Table`
        )->a( n = `items` v = client->_bind( t_item )

        )->ele( `columns`
            )->ele( `Column`
                )->a( n = `width` v = `4rem`

                )->tag( `Text`
                    )->a( n = `text` v = `Item`
            )->end(
            )->ele( `Column`
                )->tag( `Text`
                    )->a( n = `text` v = `Material`
            )->end(
            )->ele( `Column`
                )->a( n = `hAlign` v = `End`

                )->tag( `Text`
                    )->a( n = `text` v = `Quantity`
            )->end(
            )->ele( `Column`
                )->a( n = `hAlign` v = `End`

                )->tag( `Text`
                    )->a( n = `text` v = `Delivered`
            )->end(
            )->ele( `Column`
                )->a( n = `hAlign` v = `End`

                )->tag( `Text`
                    )->a( n = `text` v = `Goods issue`
            )->end(
            )->ele( `Column`
                )->a( n = `hAlign` v = `End`

                )->tag( `Text`
                    )->a( n = `text` v = `Billed`
            )->end(
            )->ele( `Column`
                )->a( n = `hAlign` v = `End`

                )->tag( `Text`
                    )->a( n = `text` v = `Value`
            )->end(
        )->end(

        )->ele( `items`
            )->ele( `ColumnListItem`
                )->ele( `cells`
                    )->tag( `Text`
                        )->a( n = `text` v = `{ITEM}`
                    )->tag( `ObjectIdentifier`
                        )->a( n = `title` v = `{MATERIAL}`
                        )->a( n = `text`  v = `{DESCRIPTION}`
                    )->tag( `Text`
                        )->a( n = `text` v = `{QUANTITY}`
                    )->tag( `Text`
                        )->a( n = `text` v = `{DELIVERED}`
                    )->tag( `Text`
                        )->a( n = `text` v = `{ISSUED}`
                    )->tag( `ObjectStatus`
                        )->a( n = `text`  v = `{INVOICED}`
                        )->a( n = `state` v = `{STATE}`
                    )->tag( `Text`
                        )->a( n = `text` v = `{VALUE}` ).

    client->view_display( view->stringify( ) ).

  ENDMETHOD.

  METHOD on_event.

    CASE client->get_event( ).
      WHEN `REFRESH`.
        board_load( ).
      WHEN `MOVE`.
        card_move( ).
      WHEN `CARD`.
        order = client->get_event_arg( ).
        detail_show( ).
      WHEN `PRINT`.
        DATA(ls_delivery) = VALUE #( mt_delivery[ document = order ] OPTIONAL ).
        IF ls_delivery IS NOT INITIAL.
          client->nav_app_call( zcerp_cl_sd_prt_app=>factory( delivery    = ls_delivery-delivery
                                                              source_kind = source_kind ) ).
        ENDIF.
    ENDCASE.

  ENDMETHOD.

  METHOD source_get.

    " one source: what it reads - a system or the sample data - is said by
    " zcerp_cl_99_app_source at the start of the roundtrip
    IF source IS NOT BOUND.
      source = NEW zcerp_cl_sd_pipe_source_live( ).
    ENDIF.
    result = source.

  ENDMETHOD.

  METHOD board_load.

    DATA(lv_today) = zabaputil_cl_util_util_context=>time_get_utc_now( )-date.

    CLEAR: t_card, mt_document, mt_item, mt_delivery.
    TRY.
        source_get( )->documents_read( EXPORTING date_from  = CONV d( lv_today - CONV i( days ) )
                                                 date_to    = lv_today
                                       IMPORTING documents  = mt_document
                                                 items      = mt_item
                                                 deliveries = mt_delivery
                                                 messages   = DATA(lt_message) ).
      CATCH cx_root INTO DATA(lx_error).
        lt_message = VALUE #( ( lx_error->get_text( ) ) ).
    ENDTRY.
    IF lt_message IS NOT INITIAL.
      strip->set_texts( val  = lt_message
                        type = `Error` ).
    ENDIF.

    t_card   = zcerp_cl_sd_pipe=>cards( documents  = mt_document
                                        items      = mt_item
                                        deliveries = mt_delivery
                                        today      = lv_today ).
    t_column = zcerp_cl_sd_pipe=>columns( cards     = t_card
                                          documents = mt_document ).
    IF order IS NOT INITIAL.
      detail_show( ).
    ENDIF.

  ENDMETHOD.

  METHOD card_move.

    DATA lt_message TYPE string_table.
    DATA lv_error   TYPE abap_bool.
    DATA lv_refused TYPE string.

    DATA(lv_order) = client->get_event_arg( ).
    DATA(lv_from)  = client->get_event_arg( 2 ).
    DATA(lv_to)    = client->get_event_arg( 3 ).
    order = lv_order.

    DATA(lv_action) = zcerp_cl_sd_pipe=>move_action( EXPORTING from    = lv_from
                                                               to      = lv_to
                                                     IMPORTING message = lv_refused ).
    TRY.
        CASE lv_action.
          WHEN `DELIVERY`.
            source_get( )->delivery_create( EXPORTING sales_order = lv_order
                                            IMPORTING delivery    = DATA(lv_delivery)
                                                      messages    = lt_message
                                                      error       = lv_error ).
            IF lv_error = abap_false.
              strip->set( val  = |Sales order { lv_order }: delivery { lv_delivery } created.|
                          type = `Success` ).
            ENDIF.
          WHEN `GOODS_ISSUE`.
            source_get( )->goods_issue_post( EXPORTING sales_order = lv_order
                                             IMPORTING posted      = DATA(lt_posted)
                                                       messages    = lt_message
                                                       error       = lv_error ).
            IF lv_error = abap_false AND lt_posted IS NOT INITIAL.
              strip->set( val  = |Sales order { lv_order }: goods issue posted for delivery | &&
                                 |{ concat_lines_of( table = lt_posted
                                                     sep   = `, ` ) }.|
                          type = `Success` ).
            ELSEIF lv_error = abap_false.
              strip->set_texts( lt_message ).
            ENDIF.
          WHEN `INVOICE`.
            source_get( )->invoice_create( EXPORTING sales_order = lv_order
                                           IMPORTING invoices    = DATA(lt_invoice)
                                                     messages    = lt_message
                                                     error       = lv_error ).
            IF lv_error = abap_false AND lt_invoice IS NOT INITIAL.
              strip->set( val  = |Sales order { lv_order }: invoice { concat_lines_of( table = lt_invoice
                                                                                    sep   = `, ` ) } created.|
                          type = `Success` ).
            ELSEIF lv_error = abap_false.
              strip->set_texts( lt_message ).
            ENDIF.
          WHEN OTHERS.
            IF lv_refused IS NOT INITIAL.
              strip->set( val  = lv_refused
                          type = `Warning` ).
            ENDIF.
        ENDCASE.
      CATCH cx_root INTO DATA(lx_error).
        lv_error   = abap_true.
        lt_message = VALUE #( ( lx_error->get_text( ) ) ).
    ENDTRY.
    IF lv_error = abap_true.
      strip->set( val  = |Sales order { lv_order }: { concat_lines_of( table = lt_message
                                                                   sep   = ` ` ) }|
                  type = `Error` ).
    ENDIF.

    " the board as the system has it now - a refused move goes back
    board_load( ).

  ENDMETHOD.

  METHOD detail_show.

    DATA(ls_document) = VALUE #( mt_document[ document = order ] OPTIONAL ).
    has_detail = xsdbool( ls_document IS NOT INITIAL ).
    IF has_detail = abap_false.
      CLEAR: t_item, detail_title, has_print.
      RETURN.
    ENDIF.
    detail_title = |Sales order { order } - { ls_document-customer_name } - | &&
                   zcerp_cl_sd_pipe=>stage_text( zcerp_cl_sd_pipe=>stage_of( document = order
                                                                            items    = mt_item ) ).
    t_item    = item_rows( items    = mt_item
                           document = order ).
    has_print = xsdbool( line_exists( mt_delivery[ document = order ] ) ).

  ENDMETHOD.

  METHOD item_rows.

    LOOP AT items INTO DATA(ls_item) WHERE document = document.
      INSERT VALUE #( item        = ls_item-item
                      material    = ls_item-material
                      description = ls_item-description
                      quantity    = |{ zabaputil_cl_util_util_context=>conv_number_to_string_short( ls_item-quantity ) } { ls_item-unit }|
                      delivered   = zabaputil_cl_util_util_context=>conv_number_to_string_short( ls_item-delivered )
                      issued      = zabaputil_cl_util_util_context=>conv_number_to_string_short( ls_item-issued )
                      invoiced    = zabaputil_cl_util_util_context=>conv_number_to_string_short( ls_item-invoiced )
                      value       = zcerp_cl_sd_pipe=>amount_text( ls_item-net_value )
                      state       = COND #( WHEN ls_item-invoiced >= ls_item-quantity THEN `Success`
                                            WHEN ls_item-delivered > 0 THEN `Warning`
                                            ELSE `None` ) ) INTO TABLE result.
    ENDLOOP.

  ENDMETHOD.

ENDCLASS.
