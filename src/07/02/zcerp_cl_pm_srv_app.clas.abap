"! <p class="shorttext synchronized" lang="en">Create service orders - the app</p>
"!
"! Start with: <em>?app_start=zcerp_cl_pm_srv_app</em>
"! (with <em>&source=demo</em> for the sample plant 1000, without a system,
"! <em>&order=...</em> for the sales order)
"!
"! Service orders for a sales order (the solution order): the sales order
"! is chosen from those of the last c_days days, the table lists its items.
"! An item without a service order gets one with "Create" - order type
"! SM01, with short text, equipment and dates as typed in the row, the
"! sales order and item as account assignment. An item with a service
"! order shows it, with its status; short text, equipment and dates can be
"! changed there and are saved with "Update".
"!
"! Which items are services the item category would say; the sample data
"! has none, so every item is offered.
"!
"! The data come from a <em>zcerp_if_pm_srv_source</em>:
"! zcerp_cl_pm_srv_source_live. With <em>source=demo</em> business-api
"! answers with its mock (zcerp_cl_99_app, the common entry, in every roundtrip).
CLASS zcerp_cl_pm_srv_app DEFINITION
  INHERITING FROM zcerp_cl_99_app
  PUBLIC
  FINAL
  CREATE PUBLIC.

  PUBLIC SECTION.

    "! The sales orders of that many days are offered
    CONSTANTS c_days TYPE i VALUE 90.

    TYPES:
      BEGIN OF ty_s_row,
        " the item, or the item and its service order: ITEM or ITEM/SERVICE
        key            TYPE string,
        item           TYPE string,
        material       TYPE string,
        item_text      TYPE string,
        quantity       TYPE string,
        plant          TYPE string,
        " the service order - initial: none yet
        service        TYPE string,
        status         TYPE string,
        state          TYPE string,
        " what the service order gets or has - may be changed
        text           TYPE string,
        equipment      TYPE string,
        equipment_text TYPE string,
        " yyyyMMdd, as the DatePicker hands it over
        start          TYPE string,
        finish         TYPE string,
        " the text of the button: Create or Update
        action         TYPE string,
      END OF ty_s_row.
    TYPES ty_t_row TYPE STANDARD TABLE OF ty_s_row WITH EMPTY KEY.

    TYPES:
      BEGIN OF ty_s_choice,
        key  TYPE string,
        text TYPE string,
      END OF ty_s_choice.
    TYPES ty_t_choice TYPE STANDARD TABLE OF ty_s_choice WITH EMPTY KEY.

    " ONLY bound data here - PUBLIC attributes are serialized every roundtrip
    DATA order       TYPE string.
    DATA t_order     TYPE ty_t_choice.
    DATA order_info  TYPE string.
    DATA t_row       TYPE ty_t_row.

    "! The rows of the table: an item with its service orders, one row each,
    "! or one row to create one - short text from the item, the dates today
    "! @parameter date | the start and finish date a new service order is proposed with
    CLASS-METHODS rows_map
      IMPORTING
        !items        TYPE zcerp_if_pm_srv_source=>ty_t_item
        services      TYPE zcerp_if_pm_srv_source=>ty_t_service
        !date         TYPE d
      RETURNING
        VALUE(result) TYPE ty_t_row.

    "! What is wrong with a row before it is saved - initial: nothing
    CLASS-METHODS row_check
      IMPORTING
        !row          TYPE ty_s_row
      RETURNING
        VALUE(result) TYPE string.

    "! The system status as the planner reads it: Created, Released ...
    CLASS-METHODS status_text
      IMPORTING
        !status       TYPE string
      RETURNING
        VALUE(result) TYPE string.

  PROTECTED SECTION.
    METHODS app_main REDEFINITION.
    DATA client      TYPE REF TO z2ui5_if_client.
    DATA source      TYPE REF TO zcerp_if_pm_srv_source.

    METHODS view_display.
    METHODS on_event.
    METHODS orders_load.
    METHODS order_load.
    METHODS row_save
      IMPORTING
        !key TYPE string.
    METHODS today
      RETURNING
        VALUE(result) TYPE d.
    METHODS source_get
      RETURNING
        VALUE(result) TYPE REF TO zcerp_if_pm_srv_source.

  PRIVATE SECTION.
ENDCLASS.


CLASS zcerp_cl_pm_srv_app IMPLEMENTATION.

  METHOD app_main.

    me->client = client.

    IF client->check_on_init( ).
      order = client->get_start_param( `order` ).
      IF order IS INITIAL.
        order = sample( `PM_SERVICE_ORDER` ).
      ENDIF.
      orders_load( ).
      IF order IS INITIAL AND t_order IS NOT INITIAL.
        order = t_order[ 1 ]-key.
      ENDIF.
      IF order IS NOT INITIAL.
        order_load( ).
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

    DATA(box) = zcerp_cl_99_showcase=>workspace( page = page app = `ZCERP_CL_PM_SRV_APP`
        title = `Create service order` ).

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
                      v = `Sales order`
                )->a( n = `labelFor`
                      v = `order`
            )->ele( `Select`
                )->a( n = `id`
                      v = `order`
                )->a( n = `items`
                      v = client->_bind( t_order )
                )->a( n = `selectedKey`
                      v = client->_bind( order )
                )->a( n = `change`
                      v = client->_event( `ORDER` )
                )->a( n = `width`
                      v = `30rem`
                )->tag( `core:Item`
                    )->a( n = `key`
                          v = `{KEY}`
                    )->a( n = `text`
                          v = `{TEXT}`
            )->end(
        )->end(
        )->tag( `Button`
            )->a( n = `text`
                  v = `Update`
            )->a( n = `icon`
                  v = `sap-icon://refresh`
            )->a( n = `press`
                  v = client->_event( `ORDER` ) ).

    box->tag( `Text`
        )->a( n = `text`
              v = client->_bind( order_info )
        )->a( n = `class`
              v = `sapUiTinyMarginTop` ).

    strip->set_output( client      = client
                       view        = box
                       style_class = `sapUiSmallMarginTop` ).

    DATA(table) = box->ele( `Table`
        )->a( n = `headerText`
              v = `Items and service orders`
        )->a( n = `items`
              v = client->_bind( t_row )
        )->a( n = `noDataText`
              v = `No sales order selected.`
        )->a( n = `class`
              v = `sapUiSmallMarginTop` ).

    table->ele( `columns`
        )->ele( `Column`
            )->a( n = `width`
                  v = `14rem`
            )->tag( `Text`
                )->a( n = `text`
                      v = `Item`
        )->end(
        )->ele( `Column`
            )->a( n = `width`
                  v = `11rem`
            )->tag( `Text`
                )->a( n = `text`
                      v = `Service order`
        )->end(
        )->ele( `Column`
            )->tag( `Text`
                )->a( n = `text`
                      v = `Short text`
        )->end(
        )->ele( `Column`
            )->a( n = `width`
                  v = `12rem`
            )->tag( `Text`
                )->a( n = `text`
                      v = `Equipment`
        )->end(
        )->ele( `Column`
            )->a( n = `width`
                  v = `9rem`
            )->tag( `Text`
                )->a( n = `text`
                      v = `Start`
        )->end(
        )->ele( `Column`
            )->a( n = `width`
                  v = `9rem`
            )->tag( `Text`
                )->a( n = `text`
                      v = `End`
        )->end(
        )->ele( `Column`
            )->a( n = `width`
                  v = `9rem`
            )->tag( `Text`
                )->a( n = `text`
                      v = `Action` ).

    table->ele( `items`
        )->ele( `ColumnListItem`
            )->ele( `cells`
                )->tag( `ObjectIdentifier`
                    )->a( n = `title`
                          v = `{ITEM} {ITEM_TEXT}`
                    )->a( n = `text`
                          v = `{MATERIAL}, {QUANTITY}`
                )->tag( `ObjectStatus`
                    )->a( n = `title`
                          v = `{SERVICE}`
                    )->a( n = `text`
                          v = `{STATUS}`
                    )->a( n = `state`
                          v = `{STATE}`
                )->tag( `Input`
                    )->a( n = `value`
                          v = `{TEXT}`
                    )->a( n = `maxLength`
                          v = `40`
                )->ele( `VBox`
                    )->tag( `Input`
                        )->a( n = `value`
                              v = `{EQUIPMENT}`
                        )->a( n = `placeholder`
                              v = `Number`
                    )->tag( `Text`
                        )->a( n = `text`
                              v = `{EQUIPMENT_TEXT}`
                )->end(
                )->tag( `DatePicker`
                    )->a( n = `value`
                          v = `{START}`
                    )->a( n = `valueFormat`
                          v = `yyyyMMdd`
                    )->a( n = `displayFormat`
                          v = `dd.MM.yyyy`
                )->tag( `DatePicker`
                    )->a( n = `value`
                          v = `{FINISH}`
                    )->a( n = `valueFormat`
                          v = `yyyyMMdd`
                    )->a( n = `displayFormat`
                          v = `dd.MM.yyyy`
                )->tag( `Button`
                    )->a( n = `text`
                          v = `{ACTION}`
                    )->a( n = `type`
                          v = `{= ${SERVICE} ? 'Default' : 'Emphasized' }`
                    )->a( n = `press`
                          v = client->_event( val = `SAVE`
                                              arg = `${KEY}` ) ).

    client->view_display( view->stringify( ) ).

  ENDMETHOD.

  METHOD on_event.

    CASE client->get_event( ).
      WHEN `ORDER`.
        strip->clear( ).
        order_load( ).
      WHEN `SAVE`.
        row_save( client->get_event_arg( ) ).
    ENDCASE.
    view_display( ).

  ENDMETHOD.

  METHOD orders_load.

    CLEAR t_order.
    source_get( )->orders_read( EXPORTING from     = CONV d( today( ) - c_days )
                                IMPORTING orders   = DATA(lt_order)
                                          messages = DATA(lt_message) ).
    IF lt_message IS NOT INITIAL.
      strip->set_texts( val  = lt_message
                        type = `Error` ).
      RETURN.
    ENDIF.
    LOOP AT lt_order INTO DATA(ls_order).
      INSERT VALUE #( key  = ls_order-order
                      text = |{ ls_order-order } { ls_order-customer_name } | &&
                             |({ zabaputil_cl_util_util_context=>conv_date_to_string( val    = ls_order-date
                                                                                      format = `DD.MM.YYYY` ) })| )
             INTO TABLE t_order.
    ENDLOOP.
    IF t_order IS INITIAL.
      strip->set( val  = |No sales orders in the last { c_days } days.|
                  type = `Warning` ).
    ENDIF.

  ENDMETHOD.

  METHOD order_load.

    DATA lt_equipment TYPE STANDARD TABLE OF zcerp_if_pm_srv_source=>ty_s_equipment WITH EMPTY KEY.

    CLEAR: t_row, order_info.
    source_get( )->order_read( EXPORTING order    = order
                               IMPORTING header   = DATA(ls_header)
                                         items    = DATA(lt_item)
                                         messages = DATA(lt_message) ).
    IF ls_header IS INITIAL.
      strip->set_texts( val  = lt_message
                        type = `Error` ).
      RETURN.
    ENDIF.
    " a sales order of a start parameter that is not in the list
    IF NOT line_exists( t_order[ key = ls_header-order ] ).
      INSERT VALUE #( key  = ls_header-order
                      text = |{ ls_header-order } { ls_header-customer_name }| ) INTO t_order INDEX 1.
    ENDIF.
    order      = ls_header-order.
    order_info = |Customer { ls_header-customer } { ls_header-customer_name }, order type { ls_header-order_type }, | &&
                 |dated { zabaputil_cl_util_util_context=>conv_date_to_string( val    = ls_header-date
                                                                               format = `DD.MM.YYYY` ) }, | &&
                 |net value { zabaputil_cl_util_util_context=>conv_number_to_string_short( ls_header-net_value ) } { ls_header-currency }| &&
                 COND #( WHEN ls_header-reference IS NOT INITIAL THEN |, purchase order { ls_header-reference }| ).

    source_get( )->services_read( EXPORTING order    = order
                                  IMPORTING services = DATA(lt_service)
                                            messages = lt_message ).
    IF lt_message IS NOT INITIAL.
      strip->set_texts( val  = lt_message
                        type = `Error` ).
    ENDIF.

    t_row = rows_map( items    = lt_item
                      services = lt_service
                      date     = today( ) ).

    " the description of the equipments, each read once
    LOOP AT t_row ASSIGNING FIELD-SYMBOL(<ls_row>) WHERE equipment IS NOT INITIAL.
      READ TABLE lt_equipment INTO DATA(ls_equipment) WITH KEY equipment = <ls_row>-equipment.
      IF sy-subrc <> 0.
        source_get( )->equipment_read( EXPORTING number    = <ls_row>-equipment
                                       IMPORTING equipment = ls_equipment ).
        ls_equipment-equipment = <ls_row>-equipment.
        INSERT ls_equipment INTO TABLE lt_equipment.
      ENDIF.
      <ls_row>-equipment_text = ls_equipment-text.
    ENDLOOP.

    IF strip->mv_text IS INITIAL.
      DATA(lv_open) = 0.
      LOOP AT t_row TRANSPORTING NO FIELDS WHERE service IS INITIAL.
        lv_open = lv_open + 1.
      ENDLOOP.
      strip->set( val  = COND string( WHEN t_row IS INITIAL THEN `The sales order has no items.`
                                      WHEN lv_open = 0 THEN `All items have a service order.`
                                      ELSE |{ lv_open } items without a service order: check short text, equipment and dates, then create.| )
                  type = `Information` ).
    ENDIF.

  ENDMETHOD.

  METHOD row_save.

    READ TABLE t_row ASSIGNING FIELD-SYMBOL(<ls_row>) WITH KEY key = key.
    IF sy-subrc <> 0.
      RETURN.
    ENDIF.
    <ls_row>-text      = condense( <ls_row>-text ).
    <ls_row>-equipment = to_upper( condense( <ls_row>-equipment ) ).
    DATA(lv_problem) = row_check( <ls_row> ).
    IF lv_problem IS NOT INITIAL.
      strip->set( val  = |Position { <ls_row>-item }: { lv_problem }|
                  type = `Error` ).
      RETURN.
    ENDIF.

    DATA(ls_service) = VALUE zcerp_if_pm_srv_source=>ty_s_service( service   = <ls_row>-service
                                                                   item      = <ls_row>-item
                                                                   plant     = <ls_row>-plant
                                                                   text      = <ls_row>-text
                                                                   equipment = <ls_row>-equipment
                                                                   start     = <ls_row>-start
                                                                   finish    = <ls_row>-finish ).
    IF <ls_row>-service IS INITIAL.
      source_get( )->service_create( EXPORTING order    = order
                                               new      = ls_service
                                     IMPORTING service  = DATA(lv_service)
                                               is_error = DATA(lv_error)
                                               messages = DATA(lt_message) ).
      DATA(lv_done) = |Service order { lv_service } for item { <ls_row>-item } created.|.
    ELSE.
      source_get( )->service_change( EXPORTING changed  = ls_service
                                     IMPORTING is_error = lv_error
                                               messages = lt_message ).
      lv_done = |Service order { <ls_row>-service } updated.|.
    ENDIF.
    IF lv_error = abap_true.
      strip->set( val  = |Position { <ls_row>-item }: | && concat_lines_of( table = lt_message
                                                                            sep   = ` ` )
                  type = `Error` ).
      RETURN.
    ENDIF.

    order_load( ).
    strip->set( val  = lv_done
                type = `Success` ).

  ENDMETHOD.

  METHOD today.

    result = zabaputil_cl_util_util_context=>time_get_user_now( )-date.

  ENDMETHOD.

  METHOD source_get.

    IF source IS NOT BOUND.
      source = NEW zcerp_cl_pm_srv_source_live( ).
    ENDIF.
    result = source.

  ENDMETHOD.

  METHOD rows_map.

    LOOP AT items INTO DATA(ls_item).
      DATA(ls_row) = VALUE ty_s_row( item      = ls_item-item
                                     material  = ls_item-material
                                     item_text = ls_item-text
                                     quantity  = |{ zabaputil_cl_util_util_context=>conv_number_to_string_short( ls_item-quantity ) } { ls_item-unit }|
                                     plant     = ls_item-plant ).
      DATA(lv_found) = abap_false.
      LOOP AT services INTO DATA(ls_service) WHERE item = ls_item-item.
        lv_found = abap_true.
        ls_row-key       = |{ ls_item-item }/{ ls_service-service }|.
        ls_row-service   = ls_service-service.
        ls_row-status    = status_text( ls_service-status ).
        ls_row-state     = COND #( WHEN ls_service-status CS `TECO` THEN `None` ELSE `Success` ).
        ls_row-text      = ls_service-text.
        ls_row-equipment = ls_service-equipment.
        ls_row-start     = COND #( WHEN ls_service-start IS NOT INITIAL THEN ls_service-start ).
        ls_row-finish    = COND #( WHEN ls_service-finish IS NOT INITIAL THEN ls_service-finish ).
        ls_row-action    = `Update`.
        INSERT ls_row INTO TABLE result.
      ENDLOOP.
      IF lv_found = abap_true.
        CONTINUE.
      ENDIF.
      DATA(lv_text) = |Service { ls_item-text }|.
      IF strlen( lv_text ) > 40.
        lv_text = lv_text(40).
      ENDIF.
      ls_row-key     = ls_item-item.
      ls_row-status  = `no service order`.
      ls_row-state   = `Warning`.
      ls_row-text    = lv_text.
      ls_row-start   = date.
      ls_row-finish  = date.
      ls_row-action  = `Create`.
      INSERT ls_row INTO TABLE result.
    ENDLOOP.

  ENDMETHOD.

  METHOD row_check.

    IF condense( row-text ) = ``.
      result = `Please enter a short text.`.
    ELSEIF row-start IS INITIAL.
      result = `Please enter a start.`.
    ELSEIF row-finish IS NOT INITIAL AND row-finish < row-start.
      result = `The end is before the start.`.
    ENDIF.

  ENDMETHOD.

  METHOD status_text.

    IF status CS `TECO`.
      result = `Technically completed`.
    ELSEIF status CS `REL`.
      result = `Released`.
    ELSEIF status CS `CRTD`.
      result = `Created`.
    ELSE.
      result = status.
    ENDIF.

  ENDMETHOD.

ENDCLASS.
