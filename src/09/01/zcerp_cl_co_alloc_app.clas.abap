"! <p class="shorttext synchronized" lang="en">Activity allocation - the app</p>
"!
"! Start with: <em>?app_start=zcerp_cl_co_alloc_app</em>
"! (with <em>&source=demo</em> for the sample controlling area 1000, without
"! a system - it starts with five lines to check and post)
"!
"! A direct activity allocation as KB21N enters it: posting date and text
"! on top, the lines in a grid (z2ui5_cl_cci_data_grid) - sending cost
"! center, activity type, quantity, receiving cost center or order, text -
"! typed, chosen from a list or pasted from spreadsheet, new lines appended by the
"! paste. Every edit values the lines at the planned price of the activity
"! type and draws where the costs flow, sender to receiver, as a sankey
"! (z2ui5_cl_cci_chartjs_cfg=>sankey). "Check" shows what the system says
"! without posting, "Post" posts - after a question when the check only
"! warns. Deleting lines and starting anew ask first. The screen and the
"! code are English.
"!
"! The data come from a <em>zcerp_if_co_alloc_source</em>:
"! zcerp_cl_co_alloc_source_live, which reads and posts through
"! business-api. With <em>source=demo</em> business-api answers with its
"! mock - the sample controlling area 1000 (zcerp_cl_99_app, the common entry,
"!in every roundtrip).
CLASS zcerp_cl_co_alloc_app DEFINITION
  INHERITING FROM zcerp_cl_99_app
  PUBLIC
  FINAL
  CREATE PUBLIC.

  PUBLIC SECTION.

    "! Empty lines of a new allocation
    CONSTANTS c_empty_rows TYPE i VALUE 6.

    TYPES ty_amount TYPE zcerp_if_co_alloc_source=>ty_amount.

    " ONLY bound data here - PUBLIC attributes are serialized every roundtrip
    TYPES:
      BEGIN OF ty_s_row,
        sender          TYPE string,
        activity_type   TYPE string,
        quantity        TYPE zcerp_if_co_alloc_source=>ty_quantity,
        unit            TYPE string,
        rec_cost_center TYPE string,
        rec_order       TYPE string,
        text            TYPE string,
        value           TYPE ty_amount,
        selected        TYPE abap_bool,
      END OF ty_s_row,
      BEGIN OF ty_s_message,
        text  TYPE string,
        type  TYPE string,
        icon  TYPE string,
        state TYPE string,
      END OF ty_s_message.
    TYPES ty_t_row TYPE STANDARD TABLE OF ty_s_row WITH EMPTY KEY.
    TYPES ty_t_message TYPE STANDARD TABLE OF ty_s_message WITH EMPTY KEY.

    " the header
    DATA area         TYPE string.
    DATA posting_date TYPE string.
    DATA doc_text     TYPE string.

    " the lines
    DATA t_column TYPE z2ui5_cl_cci_data_grid=>ty_t_column.
    DATA t_row    TYPE ty_t_row.
    DATA t_change TYPE z2ui5_cl_cci_data_grid=>ty_t_change.

    " what the lines add up to, and where the costs flow
    DATA total_text TYPE string.
    DATA lines_text TYPE string.
    DATA s_flow     TYPE z2ui5_cl_cci_chartjs=>ty_chart.
    DATA has_flow   TYPE abap_bool.

    " what the system said
    DATA t_message    TYPE ty_t_message.
    DATA has_messages TYPE abap_bool.

    "! The lines that hold something - an empty line of the grid is no line
    CLASS-METHODS items_of
      IMPORTING
        rows          TYPE ty_t_row
      RETURNING
        VALUE(result) TYPE zcerp_if_co_alloc_source=>ty_t_item.

    "! The lines with the unit and the value of their activity type: the
    "! quantity at the planned price
    CLASS-METHODS rows_valued
      IMPORTING
        rows          TYPE ty_t_row
        activities    TYPE zcerp_if_co_alloc_source=>ty_t_activity
      RETURNING
        VALUE(result) TYPE ty_t_row.

    "! Where the costs flow: sender to receiver by value, the receivers
    "! named by their text
    CLASS-METHODS flow_chart
      IMPORTING
        rows          TYPE ty_t_row
        cost_centers  TYPE zcerp_if_co_alloc_source=>ty_t_cost_center
        orders        TYPE zcerp_if_co_alloc_source=>ty_t_order
      RETURNING
        VALUE(result) TYPE z2ui5_cl_cci_chartjs=>ty_chart.

    "! The messages of the system as lines of the list, the worst first
    CLASS-METHODS messages_of
      IMPORTING
        messages      TYPE zabaputil_cl_util_util_context=>ty_t_msg
      RETURNING
        VALUE(result) TYPE ty_t_message.

    "! The columns of the grid, the lists to choose from filled
    CLASS-METHODS columns
      IMPORTING
        cost_centers  TYPE zcerp_if_co_alloc_source=>ty_t_cost_center
        activities    TYPE zcerp_if_co_alloc_source=>ty_t_activity
        orders        TYPE zcerp_if_co_alloc_source=>ty_t_order
      RETURNING
        VALUE(result) TYPE z2ui5_cl_cci_data_grid=>ty_t_column.

  PROTECTED SECTION.
    METHODS app_main REDEFINITION.
    DATA client       TYPE REF TO z2ui5_if_client.
    " the source, kept over the roundtrips
    DATA source       TYPE REF TO zcerp_if_co_alloc_source.
    " what can be allocated
    DATA mt_cost_center TYPE zcerp_if_co_alloc_source=>ty_t_cost_center.
    DATA mt_activity    TYPE zcerp_if_co_alloc_source=>ty_t_activity.
    DATA mt_order       TYPE zcerp_if_co_alloc_source=>ty_t_order.
    " the question asked: POST, CLEAR or DELETE
    DATA pending      TYPE string.
    " the document posted last
    DATA document     TYPE string.

    METHODS view_display.
    METHODS on_event.
    METHODS master_load.
    METHODS rows_refresh.
    METHODS rows_new.
    METHODS check.
    METHODS post
      IMPORTING
        ignore_warnings TYPE abap_bool DEFAULT abap_false.
    METHODS confirmed.
    METHODS ask
      IMPORTING
        action TYPE string
        text   TYPE string
        button TYPE string.
    METHODS header_of
      RETURNING
        VALUE(result) TYPE zcerp_if_co_alloc_source=>ty_s_header.
    METHODS source_get
      RETURNING
        VALUE(result) TYPE REF TO zcerp_if_co_alloc_source.

  PRIVATE SECTION.
ENDCLASS.


CLASS zcerp_cl_co_alloc_app IMPLEMENTATION.

  METHOD app_main.

    me->client = client.

    IF client->check_on_init( ).
      area = client->get_start_param( `area` ).
      DATA(lv_date) = zabaputil_cl_util_util_context=>time_get_utc_now( )-date.
      area = COND #( WHEN area IS INITIAL THEN user_default( `CAC` ) ELSE area ).
      " on the sample data: the posting date of the mock
      DATA(lv_sample_date) = sample( `CO_ALLOC_DATE` ).
      IF lv_sample_date IS NOT INITIAL.
        lv_date = lv_sample_date.
      ENDIF.
      posting_date = zabaputil_cl_util_util_context=>conv_date_to_string( lv_date ).
      rows_new( ).
      IF area IS NOT INITIAL.
        master_load( ).
      ELSE.
        strip->set( `Please enter a controlling area.` ).
      ENDIF.
      " on the sample data a month of IT hours, electricity and repairs to try with
      DATA(lt_sample) = VALUE ty_t_row( ).
      sample_rows( EXPORTING key  = `CO_ALLOC_ROWS`
                   CHANGING  rows = lt_sample ).
      IF lt_sample IS NOT INITIAL.
        doc_text = sample( `CO_ALLOC_TEXT` ).
        t_row = lt_sample.
        INSERT VALUE #( ) INTO TABLE t_row.
        rows_refresh( ).
      ENDIF.
      view_display( ).
    ELSEIF client->check_on_event( z2ui5_cl_utk_pop_confirm=>cs_event-confirmed ).
      confirmed( ).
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
            )->a( n = `class` v = `erpWork`
            )->a( n = `title`          v = `AI ERP Showcase`
            )->a( n = `showNavButton`  b = client->check_app_prev_stack( )
            )->a( n = `navButtonPress` v = client->_event_nav_app_leave( ) ).

    page->ele( `headerContent`
        )->tag( `Button`
            )->a( n = `text`  v = `New`
            )->a( n = `icon`  v = `sap-icon://create`
            )->a( n = `press` v = client->_event( `NEW` ) ).

    DATA(box) = zcerp_cl_99_showcase=>workspace( page = page app = `ZCERP_CL_CO_ALLOC_APP`
        title = `Activity allocation` ).

    box->ele( `HBox`
        )->a( n = `alignItems` v = `End`
        )->a( n = `wrap`       v = `Wrap`

        )->ele( `VBox`
            )->a( n = `class` v = `sapUiSmallMarginEnd`
            )->tag( `Label`
                )->a( n = `text`     v = `Controlling area`
                )->a( n = `labelFor` v = `area`
            )->tag( `Input`
                )->a( n = `id`     v = `area`
                )->a( n = `value`  v = client->_bind( area )
                )->a( n = `width`  v = `7rem`
                )->a( n = `submit` v = client->_event( `AREA` )
        )->end(

        )->ele( `VBox`
            )->a( n = `class` v = `sapUiSmallMarginEnd`
            )->tag( `Label`
                )->a( n = `text`     v = `Posting date`
                )->a( n = `labelFor` v = `posting_date`
                )->a( n = `required` v = `true`
            )->tag( `DatePicker`
                )->a( n = `id`            v = `posting_date`
                )->a( n = `value`         v = client->_bind( posting_date )
                )->a( n = `valueFormat`   v = `yyyy-MM-dd`
                )->a( n = `displayFormat` v = `dd.MM.yyyy`
                )->a( n = `width`         v = `10rem`
        )->end(

        )->ele( `VBox`
            )->a( n = `class` v = `sapUiSmallMarginEnd`
            )->tag( `Label`
                )->a( n = `text`     v = `Text`
                )->a( n = `labelFor` v = `doc_text`
            )->tag( `Input`
                )->a( n = `id`        v = `doc_text`
                )->a( n = `value`     v = client->_bind( doc_text )
                )->a( n = `maxLength` v = `50`
                )->a( n = `width`     v = `24rem`
        )->end( ).

    strip->set_output( client      = client
                       view        = box
                       style_class = `sapUiSmallMarginTop` ).

    DATA(lines) = box->ele( `Panel`
        )->a( n = `class` v = `sapUiSmallMarginTop`

        )->ele( `headerToolbar`
            )->ele( `Toolbar`
                )->tag( `Title`
                    )->a( n = `text` v = client->_bind( lines_text )
                )->tag( `ToolbarSpacer`
                )->tag( `ObjectNumber`
                    )->a( n = `number` v = client->_bind( total_text )
                    )->a( n = `unit`   v = `EUR`
                )->tag( `ToolbarSeparator`
                )->tag( `Button`
                    )->a( n = `text`  v = `Line`
                    )->a( n = `icon`  v = `sap-icon://add`
                    )->a( n = `press` v = client->_event( `ADD` )
                )->tag( `Button`
                    )->a( n = `text`  v = `Delete selected`
                    )->a( n = `icon`  v = `sap-icon://delete`
                    )->a( n = `press` v = client->_event( `DELETE` )
                )->tag( `Button`
                    )->a( n = `text`  v = `Inspect`
                    )->a( n = `icon`  v = `sap-icon://inspection`
                    )->a( n = `press` v = client->_event( `CHECK` )
                )->tag( `Button`
                    )->a( n = `text`  v = `Post`
                    )->a( n = `icon`  v = `sap-icon://accept`
                    )->a( n = `type`  v = `Emphasized`
                    )->a( n = `press` v = client->_event( `POST` )
            )->end(
        )->end( ).

    z2ui5_cl_cci_data_grid=>render(
        view          = lines
        columns       = client->_bind( t_column )
        rows          = client->_bind( t_row )
        changes       = client->_bind( t_change )
        selectionmode = z2ui5_cl_cci_data_grid=>cs_selection_mode-multi
        addrows       = `true`
        language      = `en`
        height        = `auto`
        change        = client->_event( `CHANGE` ) ).

    DATA(bottom) = box->ele( `HBox`
        )->a( n = `wrap` v = `Wrap` ).

    DATA(panel) = bottom->ele( `Panel`
        )->a( n = `headerText` v = `Where the costs flow - sender to receiver (EUR)`
        )->a( n = `width`      v = `46rem`
        )->a( n = `visible`    v = client->_bind( has_flow )
        )->a( n = `class`      v = `sapUiSmallMarginEnd sapUiSmallMarginTop` ).
    z2ui5_cl_cci_chartjs=>render(
        view    = panel
        config  = client->_bind( val          = s_flow
                                 omit_initial = abap_true )
        height  = `260px`
        plugins = z2ui5_cl_cci_chartjs=>cs_plugin-sankey ).

    bottom->ele( `List`
        )->a( n = `headerText` v = `Messages`
        )->a( n = `items`      v = client->_bind( t_message )
        )->a( n = `visible`    v = client->_bind( has_messages )
        )->a( n = `width`      v = `30rem`
        )->a( n = `class`      v = `sapUiSmallMarginTop`
        )->tag( `StandardListItem`
            )->a( n = `title`     v = `{TEXT}`
            )->a( n = `icon`      v = `{ICON}`
            )->a( n = `info`      v = `{TYPE}`
            )->a( n = `infoState` v = `{STATE}`
            )->a( n = `wrapping`  v = `true` ).

    client->view_display( view->stringify( ) ).

  ENDMETHOD.

  METHOD on_event.

    CASE client->get_event( ).
      WHEN `AREA`.
        master_load( ).
        rows_refresh( ).
      WHEN `CHANGE`.
        " the grid holds the new values already - unit, value and flow follow
        CLEAR: t_message, has_messages.
        rows_refresh( ).
      WHEN `ADD`.
        INSERT VALUE #( ) INTO TABLE t_row.
        rows_refresh( ).
      WHEN `DELETE`.
        IF NOT line_exists( t_row[ selected = abap_true ] ).
          strip->set( val  = `Please select lines with the checkboxes on the left first.`
                      type = `Warning` ).
        ELSE.
          ask( action = `DELETE`
               text   = `Delete the selected lines?`
               button = `Delete` ).
        ENDIF.
      WHEN `NEW`.
        IF items_of( t_row ) IS INITIAL.
          rows_new( ).
          view_display( ).
        ELSE.
          ask( action = `CLEAR`
               text   = `Discard the entered lines and start anew?`
               button = `Discard` ).
        ENDIF.
      WHEN `CHECK`.
        check( ).
      WHEN `POST`.
        post( ).
    ENDCASE.

  ENDMETHOD.

  METHOD ask.

    pending = action.
    client->nav_app_call( z2ui5_cl_utk_pop_confirm=>factory( i_question_text       = text
                                                             i_title               = `Confirmation`
                                                             i_button_text_confirm = button
                                                             i_button_text_cancel  = `Cancel` ) ).

  ENDMETHOD.

  METHOD confirmed.

    CASE pending.
      WHEN `POST`.
        post( ignore_warnings = abap_true ).
      WHEN `CLEAR`.
        rows_new( ).
      WHEN `DELETE`.
        DELETE t_row WHERE selected = abap_true.
        IF t_row IS INITIAL.
          INSERT VALUE #( ) INTO TABLE t_row.
        ENDIF.
        rows_refresh( ).
    ENDCASE.
    CLEAR pending.

  ENDMETHOD.

  METHOD source_get.

    " one source: what it reads - a system or the sample data - is said by
    " zcerp_cl_99_app at the start of the roundtrip
    IF source IS NOT BOUND.
      source = NEW zcerp_cl_co_alloc_source_live( ).
    ENDIF.
    result = source.

  ENDMETHOD.

  METHOD master_load.

    CLEAR: mt_cost_center, mt_activity, mt_order.
    area = condense( area ).
    strip->clear( ).
    DATA(lv_year) = substring( val = posting_date
                               len = nmin( val1 = 4
                                           val2 = strlen( posting_date ) ) ).
    TRY.
        source_get( )->master_read( EXPORTING area         = area
                                              year         = lv_year
                                    IMPORTING cost_centers = mt_cost_center
                                              activities   = mt_activity
                                              orders       = mt_order
                                              messages     = DATA(lt_message) ).
      CATCH cx_root INTO DATA(lx_error).
        lt_message = VALUE #( ( lx_error->get_text( ) ) ).
    ENDTRY.
    IF lt_message IS NOT INITIAL.
      strip->set_texts( val  = lt_message
                        type = `Error` ).
    ENDIF.
    t_column = columns( cost_centers = mt_cost_center
                        activities   = mt_activity
                        orders       = mt_order ).

  ENDMETHOD.

  METHOD rows_new.

    CLEAR: t_row, t_change, t_message, has_messages, document, doc_text.
    DO c_empty_rows TIMES.
      INSERT VALUE #( ) INTO TABLE t_row.
    ENDDO.
    rows_refresh( ).

  ENDMETHOD.

  METHOD rows_refresh.

    t_row = rows_valued( rows       = t_row
                         activities = mt_activity ).
    DATA(lt_item) = items_of( t_row ).
    DATA(lv_total) = REDUCE ty_amount( INIT sum = CONV ty_amount( 0 )
                                       FOR ls_row IN t_row
                                       NEXT sum = sum + ls_row-value ).
    total_text = zabaputil_cl_util_util_context=>conv_number_to_string( val           = lv_total
                                                                        decimals      = 2
                                                                        sep_thousands = '.'
                                                                        sep_decimal   = ',' ).
    lines_text = |Lines ({ lines( lt_item ) }) - type, choose or paste from spreadsheet|.
    s_flow = flow_chart( rows         = t_row
                         cost_centers = mt_cost_center
                         orders       = mt_order ).
    has_flow = xsdbool( s_flow-data-datasets IS NOT INITIAL ).

  ENDMETHOD.

  METHOD header_of.

    result = VALUE #( posting_date = zabaputil_cl_util_util_context=>conv_string_to_date( posting_date )
                      text         = doc_text ).

  ENDMETHOD.

  METHOD check.

    DATA lt_message TYPE zabaputil_cl_util_util_context=>ty_t_msg.
    DATA lv_error   TYPE abap_bool.

    strip->clear( ).
    DATA(lt_item) = items_of( t_row ).
    IF lt_item IS INITIAL.
      strip->set( val  = `Please enter lines first.`
                  type = `Warning` ).
      RETURN.
    ENDIF.
    TRY.
        source_get( )->check( EXPORTING area     = area
                                        header   = header_of( )
                                        items    = lt_item
                              IMPORTING messages = lt_message
                                        is_error = lv_error ).
      CATCH cx_root INTO DATA(lx_error).
        lt_message = VALUE #( ( text = lx_error->get_text( ) type = `E` ) ).
    ENDTRY.
    t_message = messages_of( lt_message ).
    has_messages = xsdbool( t_message IS NOT INITIAL ).

  ENDMETHOD.

  METHOD post.

    DATA lt_message TYPE zabaputil_cl_util_util_context=>ty_t_msg.
    DATA lv_error   TYPE abap_bool.

    strip->clear( ).
    DATA(lt_item) = items_of( t_row ).
    IF lt_item IS INITIAL.
      strip->set( val  = `Please enter lines first.`
                  type = `Warning` ).
      RETURN.
    ENDIF.

    IF ignore_warnings = abap_false.
      " a check first: errors are shown, warnings asked about
      TRY.
          source_get( )->check( EXPORTING area     = area
                                          header   = header_of( )
                                          items    = lt_item
                                IMPORTING messages = lt_message
                                          is_error = lv_error ).
        CATCH cx_root INTO DATA(lx_check).
          lt_message = VALUE #( ( text = lx_check->get_text( ) type = `E` ) ).
          lv_error = abap_true.
      ENDTRY.
      t_message = messages_of( lt_message ).
      has_messages = xsdbool( t_message IS NOT INITIAL ).
      IF lv_error = abap_true.
        strip->set( val  = `Not posted - see the messages.`
                    type = `Error` ).
        RETURN.
      ENDIF.
      IF line_exists( lt_message[ type = `W` ] ).
        ask( action = `POST`
             text   = `The check reports warnings. Post anyway?`
             button = `Post` ).
        RETURN.
      ENDIF.
    ENDIF.

    TRY.
        source_get( )->post( EXPORTING area            = area
                                       header          = header_of( )
                                       items           = lt_item
                                       ignore_warnings = ignore_warnings
                             IMPORTING document        = document
                                       messages        = lt_message
                                       is_error        = lv_error ).
      CATCH cx_root INTO DATA(lx_error).
        lt_message = VALUE #( ( text = lx_error->get_text( ) type = `E` ) ).
        lv_error = abap_true.
    ENDTRY.
    t_message = messages_of( lt_message ).
    has_messages = xsdbool( t_message IS NOT INITIAL ).

    IF lv_error = abap_true.
      strip->set( val  = `Not posted - see the messages.`
                  type = `Error` ).
      RETURN.
    ENDIF.

    DATA(lv_document) = zabaputil_cl_util_util_context=>conv_alpha_out( document ).
    DATA(lv_lines) = lines( lt_item ).
    CLEAR: t_row, t_change.
    DO c_empty_rows TIMES.
      INSERT VALUE #( ) INTO TABLE t_row.
    ENDDO.
    rows_refresh( ).
    strip->set( val  = |Document { lv_document } with { lv_lines } lines posted.|
                type = `Success` ).
    client->message_toast_display( |Document { lv_document } posted| ).

  ENDMETHOD.

  METHOD items_of.

    LOOP AT rows INTO DATA(ls_row).
      IF ls_row-sender IS INITIAL AND ls_row-activity_type IS INITIAL AND ls_row-quantity = 0
          AND ls_row-rec_cost_center IS INITIAL AND ls_row-rec_order IS INITIAL.
        CONTINUE.
      ENDIF.
      INSERT VALUE #( sender          = to_upper( condense( ls_row-sender ) )
                      activity_type   = to_upper( condense( ls_row-activity_type ) )
                      quantity        = ls_row-quantity
                      unit            = ls_row-unit
                      rec_cost_center = to_upper( condense( ls_row-rec_cost_center ) )
                      rec_order       = to_upper( condense( ls_row-rec_order ) )
                      text            = ls_row-text ) INTO TABLE result.
    ENDLOOP.

  ENDMETHOD.

  METHOD rows_valued.

    result = rows.
    LOOP AT result ASSIGNING FIELD-SYMBOL(<ls_row>).
      CLEAR: <ls_row>-unit, <ls_row>-value.
      DATA(lv_sender) = zabaputil_cl_util_util_context=>conv_alpha_out( to_upper( condense( <ls_row>-sender ) ) ).
      DATA(lv_type) = to_upper( condense( <ls_row>-activity_type ) ).
      LOOP AT activities INTO DATA(ls_activity) WHERE activity_type = lv_type.
        IF zabaputil_cl_util_util_context=>conv_alpha_out( ls_activity-cost_center ) = lv_sender.
          <ls_row>-unit  = ls_activity-unit.
          <ls_row>-value = round( val = <ls_row>-quantity * ls_activity-price / nmax( val1 = 1
                                                                                      val2 = ls_activity-price_unit )
                                  dec = 2 ).
        ENDIF.
      ENDLOOP.
    ENDLOOP.

  ENDMETHOD.

  METHOD flow_chart.

    DATA lt_flow TYPE z2ui5_cl_cci_chartjs_cfg=>ty_t_flow.

    LOOP AT rows INTO DATA(ls_row) WHERE value > 0.
      DATA(lv_sender) = to_upper( condense( ls_row-sender ) ).
      DATA(lv_from) = |{ lv_sender } { VALUE #( cost_centers[ cost_center = lv_sender ]-text OPTIONAL ) }|.
      DATA(lv_to) = COND string(
          WHEN ls_row-rec_order IS NOT INITIAL
          THEN |Order { ls_row-rec_order } { VALUE #( orders[ order = to_upper( condense( ls_row-rec_order ) ) ]-text OPTIONAL ) }|
          WHEN ls_row-rec_cost_center IS NOT INITIAL
          THEN |{ to_upper( condense( ls_row-rec_cost_center ) ) } {
                  VALUE #( cost_centers[ cost_center = to_upper( condense( ls_row-rec_cost_center ) ) ]-text OPTIONAL ) }| ).
      IF lv_to IS INITIAL.
        CONTINUE.
      ENDIF.
      lv_from = condense( lv_from ).
      lv_to   = |→ { condense( lv_to ) }|.
      READ TABLE lt_flow ASSIGNING FIELD-SYMBOL(<ls_flow>) WITH KEY from = lv_from to = lv_to.
      IF sy-subrc <> 0.
        INSERT VALUE #( from = lv_from
                        to   = lv_to ) INTO TABLE lt_flow ASSIGNING <ls_flow>.
      ENDIF.
      <ls_flow>-value = <ls_flow>-value + ls_row-value.
    ENDLOOP.
    IF lt_flow IS INITIAL.
      RETURN.
    ENDIF.
    SORT lt_flow BY value DESCENDING from to.

    result = z2ui5_cl_cci_chartjs_cfg=>sankey( lt_flow ).

  ENDMETHOD.

  METHOD messages_of.

    " the errors first, then the warnings, then the rest
    DO 3 TIMES.
      DATA(lv_pass) = sy-index.
      LOOP AT messages INTO DATA(ls_message).
        DATA(lv_type) = to_upper( ls_message-type ).
        DATA(lv_rank) = SWITCH i( lv_type WHEN `E` OR `A` OR `X` THEN 1 WHEN `W` THEN 2 ELSE 3 ).
        IF lv_rank <> lv_pass.
          CONTINUE.
        ENDIF.
        INSERT VALUE #( text  = ls_message-text
                        type  = SWITCH #( lv_type WHEN `E` OR `A` OR `X` THEN `Error`
                                                  WHEN `W` THEN `Warning`
                                                  WHEN `S` THEN `Success`
                                                  ELSE `Info` )
                        icon  = SWITCH #( lv_type WHEN `E` OR `A` OR `X` THEN `sap-icon://message-error`
                                                  WHEN `W` THEN `sap-icon://message-warning`
                                                  WHEN `S` THEN `sap-icon://message-success`
                                                  ELSE `sap-icon://message-information` )
                        state = zabaputil_cl_util_util_context=>ui5_get_msg_type( lv_type ) ) INTO TABLE result.
      ENDLOOP.
    ENDDO.

  ENDMETHOD.

  METHOD columns.

    DATA lt_sender TYPE string_table.
    DATA lt_type   TYPE string_table.

    LOOP AT activities INTO DATA(ls_activity).
      IF NOT line_exists( lt_sender[ table_line = ls_activity-cost_center ] ).
        INSERT ls_activity-cost_center INTO TABLE lt_sender.
      ENDIF.
      IF NOT line_exists( lt_type[ table_line = ls_activity-activity_type ] ).
        INSERT ls_activity-activity_type INTO TABLE lt_type.
      ENDIF.
    ENDLOOP.
    DATA(lv_centers) = concat_lines_of( table = VALUE string_table( FOR ls_center IN cost_centers ( ls_center-cost_center ) )
                                        sep   = `,` ).
    DATA(lv_orders) = concat_lines_of( table = VALUE string_table( FOR ls_order IN orders ( ls_order-order ) )
                                       sep   = `,` ).

    result = VALUE #( ( field = `SENDER`          title = `Sender`             editable = abap_true width = `100`
                        type = z2ui5_cl_cci_data_grid=>cs_type-select
                        options = concat_lines_of( table = lt_sender sep = `,` ) )
                      ( field = `ACTIVITY_TYPE`   title = `Activity type`      editable = abap_true width = `110`
                        type = z2ui5_cl_cci_data_grid=>cs_type-select
                        options = concat_lines_of( table = lt_type sep = `,` ) )
                      ( field = `QUANTITY`        title = `Quantity`           editable = abap_true width = `100`
                        type = z2ui5_cl_cci_data_grid=>cs_type-number decimals = 2 )
                      ( field = `UNIT`            title = `Unit`               width = `70` )
                      ( field = `REC_COST_CENTER` title = `Rec. cost center`   editable = abap_true width = `140`
                        type = z2ui5_cl_cci_data_grid=>cs_type-select options = lv_centers )
                      ( field = `REC_ORDER`       title = `Rec. order`         editable = abap_true width = `130`
                        type = z2ui5_cl_cci_data_grid=>cs_type-select options = lv_orders )
                      ( field = `TEXT`            title = `Text`               editable = abap_true width = `240` )
                      ( field = `VALUE`           title = `Value EUR`          width = `120`
                        type = z2ui5_cl_cci_data_grid=>cs_type-number decimals = 2
                        calc = z2ui5_cl_cci_data_grid=>cs_calc-sum ) ).

  ENDMETHOD.

ENDCLASS.
