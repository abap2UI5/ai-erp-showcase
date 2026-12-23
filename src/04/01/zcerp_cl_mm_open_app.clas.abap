"! <p class="shorttext synchronized" lang="en">Open purchase orders - the app</p>
"!
"! Start with: <em>?app_start=zcerp_cl_mm_open_app</em>
"! (with <em>&source=demo</em> for the purchasing data of the mock, without a
"! system)
"!
"! The report of the open items of the standard purchase orders: per item
"! ordered, received, open, the delivery date, the delay in days and a
"! block (order not released, item blocked). A grid
"! (z2ui5_cl_cci_data_grid) lists them grouped by vendor; a timeline
"! (z2ui5_cl_cci_scheduler) puts the dates on one line per vendor - late
"! red, blocked orange, confirmed green. Filter by vendor and by a least
"! delay. A click on a row or a date opens it; the vendor's confirmation
"! of a new date is typed or the date is dragged on the timeline, then
"! posted into the schedule line with the number of the acknowledgment.
"! The list goes to spreadsheet as it is filtered, through the export popup of
"! ui-toolkit (z2ui5_cl_utk_pop_export).
"! The screen and the code are English.
"!
"! The data come from a <em>zcerp_if_mm_open_source</em>:
"! zcerp_cl_mm_open_source_live, which reads and posts through business-api.
"! With <em>source=demo</em> business-api answers with its mock
"! (zcerp_cl_99_app, the common entry, in every roundtrip).
CLASS zcerp_cl_mm_open_app DEFINITION
  INHERITING FROM zcerp_cl_99_app
  PUBLIC
  FINAL
  CREATE PUBLIC.

  PUBLIC SECTION.

    " ONLY bound data here - PUBLIC attributes are serialized every roundtrip
    TYPES:
      BEGIN OF ty_s_row,
        " order/item - the key of the event on the timeline
        key          TYPE string,
        order        TYPE string,
        item         TYPE string,
        vendor       TYPE string,
        vendor_name  TYPE string,
        material     TYPE string,
        text         TYPE string,
        ordered      TYPE zcerp_if_mm_open_source=>ty_quantity,
        received     TYPE zcerp_if_mm_open_source=>ty_quantity,
        open         TYPE zcerp_if_mm_open_source=>ty_quantity,
        unit         TYPE string,
        value        TYPE zcerp_if_mm_open_source=>ty_amount,
        currency     TYPE string,
        delivery     TYPE d,
        " days past the delivery date - 0: not late
        delay        TYPE i,
        confirmation TYPE string,
        status       TYPE string,
        sched_line   TYPE string,
        blocked      TYPE abap_bool,
      END OF ty_s_row.
    TYPES ty_t_row TYPE STANDARD TABLE OF ty_s_row WITH EMPTY KEY.

    " the filter
    DATA selection TYPE REF TO z2ui5_cl_utk_var_filter.
    DATA min_delay TYPE i.

    " the grid
    DATA t_row    TYPE ty_t_row.
    DATA t_column TYPE z2ui5_cl_cci_data_grid=>ty_t_column.
    DATA total    TYPE string.

    " the timeline
    DATA t_event    TYPE z2ui5_cl_cci_scheduler=>ty_t_event.
    DATA t_resource TYPE z2ui5_cl_cci_scheduler=>ty_t_resource.
    DATA view_name  TYPE string VALUE `resourceTimelineMonth`.
    DATA date       TYPE string.

    " the item opened, for the confirmation
    DATA has_item     TYPE abap_bool.
    DATA item_title   TYPE string.
    DATA item_text    TYPE string.
    DATA new_date     TYPE string.
    DATA confirmation TYPE string.

    "! Days from a delivery date to today - 0 when it is not past
    CLASS-METHODS delay_of
      IMPORTING
        delivery      TYPE d
        today         TYPE d
      RETURNING
        VALUE(result) TYPE i.

    "! The rows of the grid from the open items: open quantity, value, delay
    "! and status; only those late by at least min_delay days (0: all)
    CLASS-METHODS rows_of
      IMPORTING
        lines         TYPE zcerp_if_mm_open_source=>ty_t_line
        today         TYPE d
        min_delay     TYPE i DEFAULT 0
      RETURNING
        VALUE(result) TYPE ty_t_row.

    "! The entries of the timeline: one per row on the delivery date, on the
    "! line of its vendor - late Error, blocked Warning, confirmed Success
    CLASS-METHODS events_of
      IMPORTING
        rows          TYPE ty_t_row
      RETURNING
        VALUE(result) TYPE z2ui5_cl_cci_scheduler=>ty_t_event.

    "! The lines of the timeline: the vendors of the rows, by name
    CLASS-METHODS resources_of
      IMPORTING
        rows          TYPE ty_t_row
      RETURNING
        VALUE(result) TYPE z2ui5_cl_cci_scheduler=>ty_t_resource.

    "! The columns of the grid
    CLASS-METHODS columns_of
      RETURNING
        VALUE(result) TYPE z2ui5_cl_cci_data_grid=>ty_t_column.

  PROTECTED SECTION.
    METHODS app_main REDEFINITION.
    DATA client      TYPE REF TO z2ui5_if_client.
    " the key of the item opened
    DATA item_key    TYPE string.
    " the source, kept over the roundtrips
    DATA source      TYPE REF TO zcerp_if_mm_open_source.
    " the open items read, before the filter on the delay
    DATA mt_line     TYPE zcerp_if_mm_open_source=>ty_t_line.
    DATA mv_today    TYPE d.

    METHODS view_display.
    METHODS on_event.
    METHODS lines_load.
    METHODS rows_set.
    METHODS item_open
      IMPORTING
        key  TYPE string
        date TYPE d OPTIONAL.
    METHODS confirm.
    METHODS export.
    METHODS source_get
      RETURNING
        VALUE(result) TYPE REF TO zcerp_if_mm_open_source.

  PRIVATE SECTION.
ENDCLASS.


CLASS zcerp_cl_mm_open_app IMPLEMENTATION.

  METHOD app_main.

    me->client = client.
    IF client->check_on_init( ).
      selection = z2ui5_cl_utk_var_filter=>factory_by_fields(
          fields = VALUE #( ( name = `VENDOR` label = `Supplier` ) )
          langu  = `E`
          app    = zabaputil_cl_util_util_context=>rtti_get_classname_by_ref( me ) ).
      mv_today = zabaputil_cl_util_util_context=>time_get_date_by_stampl(
                     zabaputil_cl_util_util_context=>time_get_timestampl( ) ).
      date     = z2ui5_cl_cci_gantt=>date( mv_today ).
      t_column = columns_of( ).
      lines_load( ).
      view_display( ).
    ELSEIF client->check_on_navigated( ).
      " back from the dialog of a select-option or a popup
      selection->main( client ).
      view_display( ).
    ELSEIF client->check_on_event( ).
      " the events of the select-options first
      IF selection->main( client ) = abap_false.
        on_event( ).
      ENDIF.
    ENDIF.

  ENDMETHOD.

  METHOD on_event.

    CASE client->get_event( ).
      WHEN `SEARCH`.
        lines_load( ).
      WHEN `ROW`.
        DATA(lv_row) = CONV i( client->get_event_arg( ) ).
        IF lv_row < 1 OR lv_row > lines( t_row ).
          RETURN.
        ENDIF.
        item_open( t_row[ lv_row ]-key ).
      WHEN `ENTRY`.
        item_open( client->get_event_arg( ) ).
      WHEN `MOVED`.
        " the table holds the new start already
        DATA(lv_key) = client->get_event_arg( ).
        DATA(ls_event) = VALUE #( t_event[ key = lv_key ] OPTIONAL ).
        item_open( key  = lv_key
                   date = z2ui5_cl_cci_gantt=>to_date( ls_event-start ) ).
      WHEN `CONFIRM`.
        confirm( ).
      WHEN `CANCEL`.
        CLEAR: has_item, item_key.
        t_event = events_of( t_row ).
      WHEN `EXPORT`.
        export( ).
        RETURN.
      WHEN OTHERS.
        RETURN.
    ENDCASE.
    view_display( ).

  ENDMETHOD.

  METHOD lines_load.

    CLEAR: mt_line, has_item, item_key.
    strip->clear( ).
    source_get( )->lines_read( EXPORTING vendor   = selection->range( name  = `VENDOR`
                                                                      upper = abap_true )
                               IMPORTING lines    = mt_line
                                         messages = DATA(lt_message) ).
    IF lt_message IS NOT INITIAL.
      strip->set_texts( val  = lt_message
                        type = `Error` ).
    ENDIF.
    rows_set( ).

  ENDMETHOD.

  METHOD rows_set.

    t_row      = rows_of( lines     = mt_line
                          today     = mv_today
                          min_delay = min_delay ).
    t_event    = events_of( t_row ).
    t_resource = resources_of( t_row ).

    DATA(lv_late) = 0.
    DATA(lv_blocked) = 0.
    LOOP AT t_row INTO DATA(ls_row).
      IF ls_row-delay > 0.
        lv_late = lv_late + 1.
      ENDIF.
      IF ls_row-blocked = abap_true.
        lv_blocked = lv_blocked + 1.
      ENDIF.
    ENDLOOP.
    total = |{ lines( t_row ) } open items, { lv_late } overdue, { lv_blocked } blocked|.
    IF t_row IS INITIAL AND strip->mv_visible = abap_false.
      strip->set( `No open purchase order items for this selection.` ).
    ENDIF.

  ENDMETHOD.

  METHOD item_open.

    DATA(ls_row) = VALUE #( t_row[ key = key ] OPTIONAL ).
    IF ls_row IS INITIAL.
      RETURN.
    ENDIF.
    has_item     = abap_true.
    item_key     = key.
    item_title   = |Purchase order { ls_row-order } / { ls_row-item } - { ls_row-vendor_name }|.
    item_text    = |{ ls_row-material } { ls_row-text }: open { zabaputil_cl_util_util_context=>conv_number_to_string_short(
                                                                     val         = ls_row-open
                                                                     sep_decimal = ',' ) } { ls_row-unit }, delivery date {
                   zabaputil_cl_util_util_context=>conv_date_to_string( val    = ls_row-delivery
                                                                        format = `DD.MM.YYYY` ) } - { ls_row-status }|.
    new_date     = COND #( WHEN date IS NOT INITIAL THEN date ELSE ls_row-delivery ).
    confirmation = ls_row-confirmation.
    strip->clear( ).
    IF ls_row-blocked = abap_true.
      strip->set( val  = |The item is blocked ({ ls_row-status }) - the date is posted anyway.|
                  type = `Warning` ).
    ENDIF.

  ENDMETHOD.

  METHOD confirm.

    DATA(ls_row) = VALUE #( t_row[ key = item_key ] OPTIONAL ).
    IF ls_row IS INITIAL.
      strip->set( val  = `Please select an item first.`
                  type = `Warning` ).
      RETURN.
    ENDIF.

    source_get( )->delivery_confirm( EXPORTING order        = ls_row-order
                                               item         = ls_row-item
                                               sched_line   = ls_row-sched_line
                                               delivery     = CONV d( new_date )
                                               confirmation = condense( confirmation )
                                     IMPORTING messages     = DATA(lt_message)
                                               is_error     = DATA(lv_error) ).
    IF lv_error = abap_true.
      DATA(lt_text) = VALUE string_table( ).
      LOOP AT lt_message INTO DATA(ls_message) WHERE type = `Error`.
        INSERT ls_message-text INTO TABLE lt_text.
      ENDLOOP.
      strip->set_texts( val  = lt_text
                        type = `Error` ).
      RETURN.
    ENDIF.

    lines_load( ).
    strip->set( val  = |Delivery date { zabaputil_cl_util_util_context=>conv_date_to_string( val    = CONV d( new_date )
                                                                                            format = `DD.MM.YYYY` ) } for {
                       ls_row-order } / { ls_row-item } confirmed.|
                type = `Success` ).

  ENDMETHOD.

  METHOD export.

    IF t_row IS INITIAL.
      strip->set( val  = `No items to export.`
                  type = `Warning` ).
      view_display( ).
      RETURN.
    ENDIF.

    " the columns as they always were - the export popup of ui-toolkit lets
    " the user leave some out and writes the file
    DATA(lt_field) = VALUE z2ui5_cl_utk_pop_export=>ty_t_field( ( name = `ORDER`        label = `Purchase order` )
                                                              ( name = `ITEM`         label = `Position` )
                                                              ( name = `VENDOR`       label = `Supplier` )
                                                              ( name = `VENDOR_NAME`  label = `Name` )
                                                              ( name = `MATERIAL`     label = `Material` )
                                                              ( name = `TEXT`         label = `Short text` )
                                                              ( name = `ORDERED`      label = `Ordered` )
                                                              ( name = `RECEIVED`     label = `Received` )
                                                              ( name = `OPEN`         label = `Open` )
                                                              ( name = `UNIT`         label = `Unit` )
                                                              ( name = `VALUE`        label = `Open value` )
                                                              ( name = `CURRENCY`     label = `Currency` )
                                                              ( name = `DELIVERY`     label = `Delivery date` )
                                                              ( name = `DELAY`        label = `Delay (days)` )
                                                              ( name = `CONFIRMATION` label = `Order confirmation` )
                                                              ( name = `STATUS`       label = `Status` ) ).

    TRY.
        DATA(lo_export) = z2ui5_cl_utk_pop_export=>factory( i_tab       = t_row
                                                            i_fields    = lt_field
                                                            i_file_name = |open-purchase-orders-{ mv_today }.xlsx| ).
      CATCH cx_root INTO DATA(lx_error).
        strip->set( val  = lx_error->get_text( )
                    type = `Error` ).
        view_display( ).
        RETURN.
    ENDTRY.

    client->nav_app_call( lo_export ).

  ENDMETHOD.

  METHOD delay_of.

    IF delivery IS INITIAL OR delivery >= today.
      RETURN.
    ENDIF.
    result = today - delivery.

  ENDMETHOD.

  METHOD rows_of.

    LOOP AT lines INTO DATA(ls_line).
      DATA(lv_delay) = delay_of( delivery = ls_line-delivery
                                 today    = today ).
      IF min_delay > 0 AND lv_delay < min_delay.
        CONTINUE.
      ENDIF.
      DATA(ls_row) = CORRESPONDING ty_s_row( ls_line ).
      ls_row-key   = |{ ls_line-order }/{ ls_line-item }|.
      ls_row-open  = ls_line-ordered - ls_line-received.
      ls_row-value = ls_row-open * ls_line-price.
      ls_row-delay = lv_delay.
      ls_row-status = COND #(
        WHEN ls_line-blocked = abap_true THEN ls_line-block_text
        WHEN lv_delay > 0 THEN |{ lv_delay } day(s) late|
        WHEN ls_line-confirmation IS NOT INITIAL THEN |Confirmed ({ ls_line-confirmation })|
        ELSE `Open` ).
      INSERT ls_row INTO TABLE result.
    ENDLOOP.

  ENDMETHOD.

  METHOD events_of.

    LOOP AT rows INTO DATA(ls_row) WHERE delivery IS NOT INITIAL.
      INSERT VALUE #( key      = ls_row-key
                      resource = ls_row-vendor
                      start    = z2ui5_cl_cci_gantt=>date( ls_row-delivery )
                      end      = z2ui5_cl_cci_gantt=>date( ls_row-delivery )
                      title    = |{ ls_row-order }/{ ls_row-item } { ls_row-material }|
                      text     = ls_row-status
                      state    = COND #( WHEN ls_row-blocked = abap_true THEN z2ui5_cl_cci_scheduler=>cs_state-warning
                                         WHEN ls_row-delay > 0 THEN z2ui5_cl_cci_scheduler=>cs_state-error
                                         WHEN ls_row-confirmation IS NOT INITIAL THEN z2ui5_cl_cci_scheduler=>cs_state-success
                                         ELSE z2ui5_cl_cci_scheduler=>cs_state-information )
                      all_day  = abap_true ) INTO TABLE result.
    ENDLOOP.

  ENDMETHOD.

  METHOD resources_of.

    LOOP AT rows INTO DATA(ls_row).
      IF line_exists( result[ key = ls_row-vendor ] ).
        CONTINUE.
      ENDIF.
      INSERT VALUE #( key   = ls_row-vendor
                      title = |{ ls_row-vendor_name } ({ ls_row-vendor })| ) INTO TABLE result.
    ENDLOOP.
    SORT result BY title.

  ENDMETHOD.

  METHOD columns_of.

    result = VALUE #(
      ( field = `ORDER`        title = `Purchase order`  width = `100` frozen = abap_true header_filter = abap_true )
      ( field = `ITEM`         title = `Item`        width = `55`  frozen = abap_true )
      ( field = `MATERIAL`     title = `Material`    width = `80`  header_filter = abap_true )
      ( field = `TEXT`         title = `Short text`    min_width = `170` )
      ( field = `ORDERED`      title = `Ordered`    width = `80`  type = z2ui5_cl_cci_data_grid=>cs_type-number decimals = 0 )
      ( field = `RECEIVED`     title = `Received`   width = `80`  type = z2ui5_cl_cci_data_grid=>cs_type-number decimals = 0 )
      ( field = `OPEN`         title = `Open`       width = `80`  type = z2ui5_cl_cci_data_grid=>cs_type-number decimals = 0
        calc = z2ui5_cl_cci_data_grid=>cs_calc-count )
      ( field = `UNIT`         title = `Unit`        width = `45` )
      ( field = `VALUE`        title = `Open value` width = `110` type = z2ui5_cl_cci_data_grid=>cs_type-number
        decimals = 2 calc = z2ui5_cl_cci_data_grid=>cs_calc-sum )
      ( field = `DELIVERY`     title = `Delivery date` width = `110` type = z2ui5_cl_cci_data_grid=>cs_type-date )
      ( field = `DELAY`        title = `Delay`      width = `70`  type = z2ui5_cl_cci_data_grid=>cs_type-integer
        calc = z2ui5_cl_cci_data_grid=>cs_calc-max )
      ( field = `CONFIRMATION` title = `Confirmation` width = `110` )
      ( field = `STATUS`       title = `Status`      min_width = `150` header_filter = abap_true ) ).

  ENDMETHOD.

  METHOD source_get.

    IF source IS NOT BOUND.
      source = NEW zcerp_cl_mm_open_source_live( ).
    ENDIF.
    result = source.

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

    DATA(box) = zcerp_cl_99_showcase=>workspace( page = page app = `ZCERP_CL_MM_OPEN_APP`
        title = `Open purchase orders` ).

    selection->set_output( client = client
                           view   = box ).

    box->ele( `HBox`
        )->a( n = `alignItems` v = `End`
        )->a( n = `wrap`       v = `Wrap`
        )->ele( `VBox`
            )->a( n = `class` v = `sapUiSmallMarginEnd`
            )->tag( `Label`
                )->a( n = `text`     v = `Delay from (days)`
                )->a( n = `labelFor` v = `min_delay`
            )->tag( `StepInput`
                )->a( n = `id`    v = `min_delay`
                )->a( n = `value` v = client->_bind( min_delay )
                )->a( n = `min`   v = `0`
                )->a( n = `max`   v = `365`
                )->a( n = `width` v = `8rem`
        )->end(
        )->tag( `Button`
            )->a( n = `text`  v = `Search`
            )->a( n = `icon`  v = `sap-icon://search`
            )->a( n = `type`  v = `Emphasized`
            )->a( n = `class` v = `sapUiSmallMarginEnd`
            )->a( n = `press` v = client->_event( `SEARCH` )
        )->tag( `Button`
            )->a( n = `text`  v = `spreadsheet`
            )->a( n = `icon`  v = `sap-icon://excel-attachment`
            )->a( n = `press` v = client->_event( `EXPORT` ) ).

    strip->set_output( client      = client
                       view        = box
                       style_class = `sapUiSmallMarginTop` ).

    box->ele( `Panel`
        )->a( n = `headerText` v = client->_bind( item_title )
        )->a( n = `visible`    v = client->_bind( has_item )
        )->a( n = `class`      v = `sapUiSmallMarginTop`
        )->tag( `Text`
            )->a( n = `text`  v = client->_bind( item_text )
            )->a( n = `class` v = `sapUiTinyMarginBottom`
        )->ele( `HBox`
            )->a( n = `alignItems` v = `End`
            )->a( n = `wrap`       v = `Wrap`
            )->ele( `VBox`
                )->a( n = `class` v = `sapUiSmallMarginEnd`
                )->tag( `Label`
                    )->a( n = `text`     v = `Confirmed delivery date`
                    )->a( n = `labelFor` v = `new_date`
                )->tag( `DatePicker`
                    )->a( n = `id`            v = `new_date`
                    )->a( n = `value`         v = client->_bind( new_date )
                    )->a( n = `valueFormat`   v = `yyyyMMdd`
                    )->a( n = `displayFormat` v = `dd.MM.yyyy`
                    )->a( n = `width`         v = `10rem`
            )->end(
            )->ele( `VBox`
                )->a( n = `class` v = `sapUiSmallMarginEnd`
                )->tag( `Label`
                    )->a( n = `text`     v = `Order confirmation`
                    )->a( n = `labelFor` v = `confirmation`
                )->tag( `Input`
                    )->a( n = `id`          v = `confirmation`
                    )->a( n = `value`       v = client->_bind( confirmation )
                    )->a( n = `placeholder` v = `Number of the supplier`
                    )->a( n = `width`       v = `12rem`
            )->end(
            )->tag( `Button`
                )->a( n = `text`  v = `Confirm date`
                )->a( n = `icon`  v = `sap-icon://accept`
                )->a( n = `type`  v = `Emphasized`
                )->a( n = `class` v = `sapUiSmallMarginEnd`
                )->a( n = `press` v = client->_event( `CONFIRM` )
            )->tag( `Button`
                )->a( n = `text`  v = `Close`
                )->a( n = `press` v = client->_event( `CANCEL` ) ).

    box->tag( `Title`
        )->a( n = `text`  v = client->_bind( total )
        )->a( n = `level` v = `H4`
        )->a( n = `class` v = `sapUiSmallMarginTop sapUiTinyMarginBottom` ).

    z2ui5_cl_cci_data_grid=>render( view     = box
                                    columns  = client->_bind( t_column )
                                    rows     = client->_bind( t_row )
                                    groupby  = `VENDOR_NAME`
                                    editable = `false`
                                    language = `en`
                                    height   = `450px`
                                    rowpress = client->_event( val = `ROW`
                                                               arg = `${$parameters>/row}` ) ).

    box->tag( `Title`
        )->a( n = `text`  v = `Delivery dates per supplier - drag a date to confirm it`
        )->a( n = `level` v = `H4`
        )->a( n = `class` v = `sapUiSmallMarginTop sapUiTinyMarginBottom` ).

    z2ui5_cl_cci_scheduler=>render( view        = box
                                    events      = client->_bind( t_event )
                                    resources   = client->_bind( t_resource )
                                    viewname    = client->_bind( view_name )
                                    date        = client->_bind( date )
                                    viewbuttons = |{ z2ui5_cl_cci_scheduler=>cs_view-resource_timeline_week },{
                                                    z2ui5_cl_cci_scheduler=>cs_view-resource_timeline_month }|
                                    firstday    = `1`
                                    locale      = `en`
                                    selectable  = `false`
                                    eventpress  = client->_event( val = `ENTRY`
                                                                  arg = `${$parameters>/key}` )
                                    eventchange = client->_event( val = `MOVED`
                                                                  arg = `${$parameters>/key}` ) ).

    client->view_display( view->stringify( ) ).

  ENDMETHOD.

ENDCLASS.
