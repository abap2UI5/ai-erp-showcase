"! <p class="shorttext synchronized" lang="en">Inbound - the app</p>
"!
"! Start with: <em>?app_start=zcerp_cl_ewm_inb_app</em>
"! (with <em>&source=demo</em> for the sample warehouse, without a system,
"! and <em>&warehouse=...</em> to read a warehouse at once)
"!
"! The inbound deliveries of an EWM warehouse as a board
"! (z2ui5_cl_cci_kanban), a column per stage: expected, arrived, in putaway,
"! put away. An expected delivery whose planned time has passed is
"! overdue and shown in the colour of an error. The board only shows - the
"! stages follow the postings of the warehouse, a card is not dragged.
"! Beside it the items of all deliveries as a funnel
"! (z2ui5_cl_cci_chartjs_cfg=>funnel): notified, arrived, received, put
"! away. A tap on a card shows the items of the delivery with the
"! quantities received and put away and the open putaway tasks of its
"! handling units. The screen is German, the code is English.
"!
"! The deliveries come from a <em>zcerp_if_ewm_inb_source</em>:
"! zcerp_cl_ewm_inb_source_live, which reads through business-api. With
"! <em>source=demo</em> business-api answers with its mock - the sample
"! warehouse W100 with seven inbound deliveries in every stage; a goods
"! receipt posted in the scanner app (process "Goods receipt") moves the
"! card on the next read.
CLASS zcerp_cl_ewm_inb_app DEFINITION
  INHERITING FROM zcerp_cl_99_app
  PUBLIC
  FINAL
  CREATE PUBLIC.

  PUBLIC SECTION.

    CONSTANTS:
      "! the columns of the board
      BEGIN OF c_stage,
        expected TYPE string VALUE `EXPECTED`,
        arrived  TYPE string VALUE `ARRIVED`,
        putaway  TYPE string VALUE `PUTAWAY`,
        done     TYPE string VALUE `DONE`,
      END OF c_stage.

    " ONLY bound data here - PUBLIC attributes are serialized every roundtrip
    TYPES:
      BEGIN OF ty_s_item_row,
        item     TYPE string,
        product  TYPE string,
        batch    TYPE string,
        quantity TYPE string,
        received TYPE string,
        put_away TYPE string,
        unit     TYPE string,
        " Success, Warning or None - the state of the putaway
        state    TYPE string,
      END OF ty_s_item_row,
      BEGIN OF ty_s_task_row,
        task       TYPE string,
        hu         TYPE string,
        product    TYPE string,
        quantity   TYPE string,
        source_bin TYPE string,
        dest_bin   TYPE string,
        age        TYPE string,
      END OF ty_s_task_row.
    TYPES ty_t_item_row TYPE STANDARD TABLE OF ty_s_item_row WITH EMPTY KEY.
    TYPES ty_t_task_row TYPE STANDARD TABLE OF ty_s_task_row WITH EMPTY KEY.

    DATA warehouse    TYPE string.

    " the board and the chart
    DATA t_column     TYPE z2ui5_cl_cci_kanban=>ty_t_column.
    DATA t_card       TYPE z2ui5_cl_cci_kanban=>ty_t_card.
    DATA s_funnel     TYPE z2ui5_cl_cci_chartjs=>ty_chart.

    " the delivery tapped
    DATA has_detail   TYPE abap_bool.
    DATA detail_title TYPE string.
    DATA detail_text  TYPE string.
    DATA t_item_row   TYPE ty_t_item_row.
    DATA t_task_row   TYPE ty_t_task_row.
    DATA task_title   TYPE string.

    "! The column a delivery is in: put away when the putaway is complete,
    "! in putaway once something is received, arrived when the truck is
    "! there, else expected
    CLASS-METHODS stage_of
      IMPORTING
        delivery      TYPE zcerp_if_ewm_inb_source=>ty_s_delivery
      RETURNING
        VALUE(result) TYPE string.

    "! The board: the four columns with their count, a card per delivery -
    "! an overdue one in the colour of an error, one due within the hour of
    "! a warning, the put away ones fixed
    CLASS-METHODS board_build
      IMPORTING
        deliveries TYPE zcerp_if_ewm_inb_source=>ty_t_delivery
        items      TYPE zcerp_if_ewm_inb_source=>ty_t_item
      EXPORTING
        columns    TYPE z2ui5_cl_cci_kanban=>ty_t_column
        cards      TYPE z2ui5_cl_cci_kanban=>ty_t_card.

    "! The items counted for the funnel: notified, of a delivery that has
    "! arrived, received completely, put away completely
    CLASS-METHODS funnel_steps
      IMPORTING
        deliveries    TYPE zcerp_if_ewm_inb_source=>ty_t_delivery
        items         TYPE zcerp_if_ewm_inb_source=>ty_t_item
      RETURNING
        VALUE(result) TYPE z2ui5_cl_cci_chartjs_cfg=>ty_t_category.

  PROTECTED SECTION.
    METHODS app_main REDEFINITION.
    DATA client       TYPE REF TO z2ui5_if_client.
    DATA source       TYPE REF TO zcerp_if_ewm_inb_source.
    DATA delivery     TYPE string.
    DATA mt_delivery  TYPE zcerp_if_ewm_inb_source=>ty_t_delivery.
    DATA mt_item      TYPE zcerp_if_ewm_inb_source=>ty_t_item.

    METHODS view_display.
    METHODS on_event.
    METHODS deliveries_load.
    METHODS detail_show.

  PRIVATE SECTION.

    CLASS-METHODS quantity_text
      IMPORTING
        quantity      TYPE zcerp_if_ewm_inb_source=>ty_quantity
      RETURNING
        VALUE(result) TYPE string.

ENDCLASS.


CLASS zcerp_cl_ewm_inb_app IMPLEMENTATION.

  METHOD app_main.

    me->client = client.

    IF client->check_on_init( ).
      warehouse = to_upper( condense( client->get_start_param( `warehouse` ) ) ).
      source = NEW zcerp_cl_ewm_inb_source_live( ).
      IF warehouse IS INITIAL.
        warehouse = user_default( `/SCWM/LGN` ).
      ENDIF.
      IF warehouse IS NOT INITIAL.
        deliveries_load( ).
      ELSE.
        strip->set( `Please enter a warehouse number and read.` ).
      ENDIF.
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
        )->a( n = `xmlns:core` v = `sap.ui.core`
        )->a( n = `xmlns:mvc`  v = `sap.ui.core.mvc` ).

    z2ui5_cl_cci=>xmlns( root ).

    DATA(page) = root->a( n = `displayBlock` v = `true`
        )->a( n = `height`       v = `100%`

        )->ele( `Page`
            )->a( n = `class` v = `erpPage erpWork` ).
    zcerp_cl_99_showcase=>toolbar( page = page title = `AI ERP Showcase` icon = `sap-icon://factory`
        back = COND #( WHEN client->check_app_prev_stack( ) = abap_true THEN client->_event_nav_app_leave( ) ) ).

    DATA(box) = zcerp_cl_99_showcase=>workspace( page = page app = `ZCERP_CL_EWM_INB_APP`
        title = `Goods receipt` ).

    box->ele( `HBox`
        )->a( n = `alignItems` v = `End`
        )->a( n = `wrap`       v = `Wrap`

        )->ele( `VBox`
            )->a( n = `class` v = `sapUiSmallMarginEnd`
            )->tag( `Label`
                )->a( n = `text`     v = `Warehouse number`
                )->a( n = `labelFor` v = `warehouse`
            )->tag( `Input`
                )->a( n = `id`     v = `warehouse`
                )->a( n = `value`  v = client->_bind( warehouse )
                )->a( n = `width`  v = `8rem`
                )->a( n = `submit` v = client->_event( `READ` )
        )->end(

        )->tag( `Button`
            )->a( n = `text`  v = `Read`
            )->a( n = `icon`  v = `sap-icon://refresh`
            )->a( n = `type`  v = `Emphasized`
            )->a( n = `press` v = client->_event( `READ` ) ).

    strip->set_output( client      = client
                       view        = box
                       style_class = `sapUiSmallMarginTop` ).

    z2ui5_cl_cci_kanban=>render(
        view        = box->ele( `VBox`
                          )->a( n = `class` v = `sapUiSmallMarginTop` )
        columns     = client->_bind( t_column )
        cards       = client->_bind( t_card )
        editable    = `false`
        columnwidth = `19rem`
        cardpress   = client->_event( val = `CARD`
                                      arg = `${$parameters>/key}` ) ).

    DATA(lower) = box->ele( `HBox`
        )->a( n = `wrap`  v = `Wrap`
        )->a( n = `class` v = `sapUiSmallMarginTop` ).

    z2ui5_cl_cci_chartjs=>render(
        view    = lower->ele( `VBox`
                      )->a( n = `class` v = `sapUiMediumMarginEnd`
                      )->tag( `Title`
                          )->a( n = `text`  v = `Items in goods receipt`
                          )->a( n = `level` v = `H4` )
        config  = client->_bind( val          = s_funnel
                                 omit_initial = abap_true )
        plugins = |{ z2ui5_cl_cci_chartjs=>cs_plugin-funnel },{ z2ui5_cl_cci_chartjs=>cs_plugin-datalabels }|
        width   = `420px`
        height  = `300px` ).

    DATA(detail) = lower->ele( `VBox`
        )->a( n = `visible` v = client->_bind( has_detail )
        )->a( n = `width`   v = `52rem` ).

    detail->tag( `Title`
        )->a( n = `text`  v = client->_bind( detail_title )
        )->a( n = `level` v = `H4` ).
    detail->tag( `Text`
        )->a( n = `text` v = client->_bind( detail_text ) ).

    detail->ele( `Table`
        )->a( n = `items` v = client->_bind( t_item_row )
        )->a( n = `class` v = `sapUiTinyMarginTop`
        )->ele( `columns`
            )->ele( `Column`
                )->a( n = `width` v = `3rem`
                )->tag( `Text`
                    )->a( n = `text` v = `Item`
            )->end(
            )->ele( `Column`
                )->tag( `Text`
                    )->a( n = `text` v = `Product`
            )->end(
            )->ele( `Column`
                )->tag( `Text`
                    )->a( n = `text` v = `Batch`
            )->end(
            )->ele( `Column`
                )->a( n = `hAlign` v = `End`
                )->tag( `Text`
                    )->a( n = `text` v = `Notified`
            )->end(
            )->ele( `Column`
                )->a( n = `hAlign` v = `End`
                )->tag( `Text`
                    )->a( n = `text` v = `Received`
            )->end(
            )->ele( `Column`
                )->a( n = `hAlign` v = `End`
                )->tag( `Text`
                    )->a( n = `text` v = `Put away`
            )->end(
            )->ele( `Column`
                )->a( n = `width` v = `4rem`
                )->tag( `Text`
                    )->a( n = `text` v = `Unit`
            )->end(
        )->end(
        )->ele( `items`
            )->ele( `ColumnListItem`
                )->ele( `cells`
                    )->tag( `Text`
                        )->a( n = `text` v = `{ITEM}`
                    )->tag( `Text`
                        )->a( n = `text` v = `{PRODUCT}`
                    )->tag( `Text`
                        )->a( n = `text` v = `{BATCH}`
                    )->tag( `Text`
                        )->a( n = `text` v = `{QUANTITY}`
                    )->tag( `Text`
                        )->a( n = `text` v = `{RECEIVED}`
                    )->tag( `ObjectStatus`
                        )->a( n = `text`  v = `{PUT_AWAY}`
                        )->a( n = `state` v = `{STATE}`
                    )->tag( `Text`
                        )->a( n = `text` v = `{UNIT}` ).

    detail->tag( `Title`
        )->a( n = `text`  v = client->_bind( task_title )
        )->a( n = `level` v = `H5`
        )->a( n = `class` v = `sapUiSmallMarginTop` ).

    detail->ele( `Table`
        )->a( n = `items`      v = client->_bind( t_task_row )
        )->a( n = `noDataText` v = `No open putaway tasks`
        )->ele( `columns`
            )->ele( `Column`
                )->tag( `Text`
                    )->a( n = `text` v = `Task`
            )->end(
            )->ele( `Column`
                )->tag( `Text`
                    )->a( n = `text` v = `HU`
            )->end(
            )->ele( `Column`
                )->tag( `Text`
                    )->a( n = `text` v = `Product`
            )->end(
            )->ele( `Column`
                )->a( n = `hAlign` v = `End`
                )->tag( `Text`
                    )->a( n = `text` v = `Quantity`
            )->end(
            )->ele( `Column`
                )->tag( `Text`
                    )->a( n = `text` v = `From`
            )->end(
            )->ele( `Column`
                )->tag( `Text`
                    )->a( n = `text` v = `To`
            )->end(
            )->ele( `Column`
                )->a( n = `hAlign` v = `End`
                )->tag( `Text`
                    )->a( n = `text` v = `Age`
            )->end(
        )->end(
        )->ele( `items`
            )->ele( `ColumnListItem`
                )->ele( `cells`
                    )->tag( `Text`
                        )->a( n = `text` v = `{TASK}`
                    )->tag( `Text`
                        )->a( n = `text` v = `{HU}`
                    )->tag( `Text`
                        )->a( n = `text` v = `{PRODUCT}`
                    )->tag( `Text`
                        )->a( n = `text` v = `{QUANTITY}`
                    )->tag( `Text`
                        )->a( n = `text` v = `{SOURCE_BIN}`
                    )->tag( `Text`
                        )->a( n = `text` v = `{DEST_BIN}`
                    )->tag( `Text`
                        )->a( n = `text` v = `{AGE}` ).

    client->view_display( view->stringify( ) ).

  ENDMETHOD.

  METHOD on_event.

    CASE client->get_event( ).
      WHEN `READ`.
        warehouse = to_upper( condense( warehouse ) ).
        deliveries_load( ).
      WHEN `CARD`.
        delivery = client->get_event_arg( ).
        detail_show( ).
    ENDCASE.

  ENDMETHOD.

  METHOD deliveries_load.

    CLEAR: mt_delivery, mt_item, t_card, t_column, s_funnel.
    has_detail = abap_false.

    IF warehouse IS INITIAL.
      strip->set( val  = `Please enter a warehouse number.`
                  type = `Error` ).
      RETURN.
    ENDIF.

    TRY.
        source->deliveries_read( EXPORTING warehouse  = warehouse
                                 IMPORTING deliveries = mt_delivery
                                           items      = mt_item
                                           messages   = DATA(lt_message) ).
        IF lt_message IS NOT INITIAL.
          strip->set_texts( val  = lt_message
                            type = `Error` ).
          RETURN.
        ENDIF.
        board_build( EXPORTING deliveries = mt_delivery
                               items      = mt_item
                     IMPORTING columns    = t_column
                               cards      = t_card ).
        s_funnel = z2ui5_cl_cci_chartjs_cfg=>funnel( funnel_steps( deliveries = mt_delivery
                                                                   items      = mt_item ) ).
        DATA(lv_overdue) = REDUCE i( INIT n = 0
                                     FOR ls_card IN t_card
                                     WHERE ( state = z2ui5_cl_cci_kanban=>cs_state-error )
                                     NEXT n = n + 1 ).
        strip->set( val  = |{ lines( mt_delivery ) } inbound deliveries in warehouse { warehouse }| &&
                           COND #( WHEN lv_overdue > 0 THEN |, { lv_overdue } of them overdue| ) &&
                           |. Tapping a card shows the items and open putaway tasks.|
                    type = COND string( WHEN lv_overdue > 0 THEN `Warning` ELSE `Information` ) ).
        IF delivery IS NOT INITIAL AND line_exists( mt_delivery[ delivery = delivery ] ).
          detail_show( ).
        ENDIF.
      CATCH cx_root INTO DATA(lx_error).
        strip->set( val  = lx_error->get_text( )
                    type = `Error` ).
    ENDTRY.

  ENDMETHOD.

  METHOD detail_show.

    DATA lt_task TYPE zcerp_if_ewm_inb_source=>ty_t_task.

    CLEAR: t_item_row, t_task_row, detail_title, detail_text, task_title.
    has_detail = abap_false.

    READ TABLE mt_delivery INTO DATA(ls_delivery) WITH KEY delivery = delivery.
    IF sy-subrc <> 0.
      RETURN.
    ENDIF.

    detail_title = |Inbound delivery { ls_delivery-delivery } - { ls_delivery-supplier }|.
    detail_text  = |Door { ls_delivery-door }, staging { ls_delivery-stage_bin }, planned { ls_delivery-planned_text }| &&
                   COND #( WHEN ls_delivery-arrived = abap_true
                           THEN |, arrived { ls_delivery-arrived_text }|
                           ELSE `, not arrived yet` ).

    LOOP AT mt_item INTO DATA(ls_item) WHERE delivery = ls_delivery-delivery.
      INSERT VALUE #( item     = ls_item-item
                      product  = ls_item-product
                      batch    = ls_item-batch
                      quantity = quantity_text( ls_item-quantity )
                      received = quantity_text( ls_item-received )
                      put_away = quantity_text( ls_item-put_away )
                      unit     = ls_item-unit
                      state    = SWITCH #( ls_item-status_putaway
                                           WHEN zcerp_if_ewm_inb_source=>c_status-done   THEN `Success`
                                           WHEN zcerp_if_ewm_inb_source=>c_status-partly THEN `Warning`
                                           ELSE `None` ) ) INTO TABLE t_item_row.
    ENDLOOP.

    TRY.
        source->tasks_read( EXPORTING warehouse = warehouse
                                      delivery  = ls_delivery-delivery
                            IMPORTING tasks     = lt_task
                                      messages  = DATA(lt_message) ).
        IF lt_message IS NOT INITIAL.
          strip->set_texts( val  = lt_message
                            type = `Error` ).
        ENDIF.
      CATCH cx_root INTO DATA(lx_error).
        strip->set( val  = lx_error->get_text( )
                    type = `Error` ).
    ENDTRY.

    LOOP AT lt_task INTO DATA(ls_task).
      INSERT VALUE #( task       = ls_task-task
                      hu         = ls_task-hu
                      product    = ls_task-product
                      quantity   = |{ quantity_text( ls_task-quantity ) } { ls_task-unit }|
                      source_bin = ls_task-source_bin
                      dest_bin   = ls_task-dest_bin
                      age        = |{ ls_task-age } min| ) INTO TABLE t_task_row.
    ENDLOOP.
    task_title = |Open putaway tasks ({ lines( t_task_row ) })|.
    has_detail = abap_true.

  ENDMETHOD.

  METHOD stage_of.

    IF delivery-status_putaway = zcerp_if_ewm_inb_source=>c_status-done.
      result = c_stage-done.
    ELSEIF delivery-status_gr = zcerp_if_ewm_inb_source=>c_status-partly
        OR delivery-status_gr = zcerp_if_ewm_inb_source=>c_status-done.
      result = c_stage-putaway.
    ELSEIF delivery-arrived = abap_true.
      result = c_stage-arrived.
    ELSE.
      result = c_stage-expected.
    ENDIF.

  ENDMETHOD.

  METHOD board_build.

    CLEAR: columns, cards.

    columns = VALUE #(
      ( key = c_stage-expected title = `Expected`
        state = z2ui5_cl_cci_kanban=>cs_state-information )
      ( key = c_stage-arrived  title = `Arrived`
        state = z2ui5_cl_cci_kanban=>cs_state-warning )
      ( key = c_stage-putaway  title = `In putaway`
        state = z2ui5_cl_cci_kanban=>cs_state-warning )
      ( key = c_stage-done     title = `Put away`
        state = z2ui5_cl_cci_kanban=>cs_state-success ) ).

    LOOP AT deliveries INTO DATA(ls_delivery).
      DATA(lv_stage) = stage_of( ls_delivery ).
      DATA(lv_items) = 0.
      DATA(lv_received) = 0.
      DATA(lv_put_away) = 0.
      DATA(lv_tags) = ``.
      LOOP AT items INTO DATA(ls_item) WHERE delivery = ls_delivery-delivery.
        lv_items = lv_items + 1.
        IF ls_item-status_gr = zcerp_if_ewm_inb_source=>c_status-done.
          lv_received = lv_received + 1.
        ENDIF.
        IF ls_item-status_putaway = zcerp_if_ewm_inb_source=>c_status-done.
          lv_put_away = lv_put_away + 1.
        ENDIF.
        IF lv_tags NS ls_item-product.
          lv_tags = COND #( WHEN lv_tags IS INITIAL THEN ls_item-product ELSE |{ lv_tags }, { ls_item-product }| ).
        ENDIF.
      ENDLOOP.

      DATA(lv_positions) = COND string( WHEN lv_items = 1 THEN `1 item` ELSE |{ lv_items } items| ).
      DATA(lv_overdue) = xsdbool( lv_stage = c_stage-expected AND ls_delivery-planned_minutes < 0 ).
      DATA(lv_soon) = xsdbool( lv_stage = c_stage-expected AND ls_delivery-planned_minutes BETWEEN 0 AND 60 ).
      INSERT VALUE #( key      = ls_delivery-delivery
                      column   = lv_stage
                      title    = |{ ls_delivery-delivery } { ls_delivery-supplier }|
                      subtitle = |Door { ls_delivery-door } - { ls_delivery-stage_bin }|
                      text     = SWITCH #( lv_stage
                                           WHEN c_stage-expected OR c_stage-arrived
                                           THEN lv_positions
                                           ELSE |{ lv_positions }, { lv_received } received, { lv_put_away } put away| )
                      info     = COND #( WHEN lv_overdue = abap_true
                                         THEN |overdue since { ls_delivery-planned_text }|
                                         WHEN lv_stage = c_stage-expected
                                         THEN |planned { ls_delivery-planned_text }|
                                         ELSE |arrived { ls_delivery-arrived_text }| )
                      state    = COND #( WHEN lv_stage = c_stage-done THEN z2ui5_cl_cci_kanban=>cs_state-success
                                         WHEN lv_overdue = abap_true THEN z2ui5_cl_cci_kanban=>cs_state-error
                                         WHEN lv_soon = abap_true OR lv_stage = c_stage-arrived
                                         THEN z2ui5_cl_cci_kanban=>cs_state-warning
                                         ELSE z2ui5_cl_cci_kanban=>cs_state-none )
                      tags     = lv_tags
                      disabled = abap_true ) INTO TABLE cards.
    ENDLOOP.

    LOOP AT columns REFERENCE INTO DATA(lr_column).
      DATA(lv_cards) = REDUCE i( INIT n = 0 FOR ls_card IN cards WHERE ( column = lr_column->key ) NEXT n = n + 1 ).
      lr_column->info = COND #( WHEN lv_cards = 1 THEN `1 inbound delivery` ELSE |{ lv_cards } inbound deliveries| ).
    ENDLOOP.

  ENDMETHOD.

  METHOD funnel_steps.

    DATA lv_arrived  TYPE i.
    DATA lv_received TYPE i.
    DATA lv_put_away TYPE i.

    LOOP AT items INTO DATA(ls_item).
      READ TABLE deliveries INTO DATA(ls_delivery) WITH KEY delivery = ls_item-delivery.
      IF sy-subrc = 0 AND ls_delivery-arrived = abap_true.
        lv_arrived = lv_arrived + 1.
      ENDIF.
      IF ls_item-status_gr = zcerp_if_ewm_inb_source=>c_status-done.
        lv_received = lv_received + 1.
      ENDIF.
      IF ls_item-status_putaway = zcerp_if_ewm_inb_source=>c_status-done.
        lv_put_away = lv_put_away + 1.
      ENDIF.
    ENDLOOP.

    result = VALUE #( ( label = `Notified`     value = lines( items ) )
                      ( label = `Arrived`   value = lv_arrived )
                      ( label = `Received`  value = lv_received )
                      ( label = `Put away`  value = lv_put_away ) ).

  ENDMETHOD.

  METHOD quantity_text.

    result = zabaputil_cl_util_util_context=>conv_number_to_string_short( quantity ).

  ENDMETHOD.

ENDCLASS.
