"! <p class="shorttext synchronized" lang="en">Material documents - the app</p>
"!
"! Start with: <em>?app_start=zcerp_cl_im_doc_app</em>
"! (with <em>&source=demo</em> for the sample documents, without a system,
"! and <em>&material=...&plant=...&document=...&year=...</em> to start with
"! them)
"!
"! The material documents like MB51 and MIGO display: the documents whose
"! items match material, plant, movement type and user (select-options of
"! the ui-toolkit) in a span of posting dates, the newest first. Every row
"! says whether the document is posted, cancelled - and by which document
"! - or a reversal itself. A tap shows the header and the items of the
"! document; Reverse cancels it after a confirmation, with today as the
"! posting date, and the list shows the reversal at once. The free goods
"! movement (zcerp_cl_im_gm_app) opens the app with the document just
"! posted (factory( )). The screen and the code are English.
"!
"! The data come from a <em>zcerp_if_im_doc_source</em>:
"! zcerp_cl_im_doc_source_live, which reads and cancels through
"! business-api. With <em>source=demo</em> business-api answers with its
"! mock - the documents of plant 1000 of the last days, the newest one
"! opened.
CLASS zcerp_cl_im_doc_app DEFINITION
  INHERITING FROM zcerp_cl_99_app
  PUBLIC
  FINAL
  CREATE PUBLIC.

  PUBLIC SECTION.

    "! The days back the search starts with
    CONSTANTS c_days TYPE i VALUE 30.

    " ONLY bound data here - PUBLIC attributes are serialized every roundtrip
    TYPES:
      BEGIN OF ty_s_row,
        " document and year - what a tap on the row says
        key       TYPE string,
        document  TYPE string,
        year      TYPE string,
        posted    TYPE string,
        user      TYPE string,
        movements TYPE string,
        items     TYPE string,
        text      TYPE string,
        " posted, cancelled or a reversal, in words and its ValueState
        status    TYPE z2ui5_cl_utk_layo_builder=>ty_s_cell_objstatus,
      END OF ty_s_row,
      BEGIN OF ty_s_item_row,
        item        TYPE string,
        movement    TYPE string,
        material    TYPE string,
        description TYPE string,
        place       TYPE string,
        batch       TYPE string,
        quantity    TYPE string,
        unit        TYPE string,
        " Success: the stock comes in, Error: it goes out
        state       TYPE string,
        account     TYPE string,
        text        TYPE string,
      END OF ty_s_item_row.
    TYPES ty_t_row TYPE STANDARD TABLE OF ty_s_row WITH EMPTY KEY.
    TYPES ty_t_item_row TYPE STANDARD TABLE OF ty_s_item_row WITH EMPTY KEY.

    " the filter
    DATA selection TYPE REF TO z2ui5_cl_utk_var_filter.
    " the posting dates as yyyyMMdd - the format of the DatePicker
    DATA date_from TYPE string.
    DATA date_to   TYPE string.

    " the list
    DATA t_row      TYPE ty_t_row.
    DATA list_title TYPE string.

    " the document tapped
    DATA has_detail    TYPE abap_bool.
    DATA detail_title  TYPE string.
    DATA detail_text   TYPE string.
    DATA detail_status TYPE string.
    " ObjectStatus takes no empty state
    DATA detail_state  TYPE string VALUE `None`.
    DATA t_item_row    TYPE ty_t_item_row.
    DATA can_cancel    TYPE abap_bool.

    " the layout of the list (ui-toolkit) - users arrange and save it
    DATA row_layout TYPE REF TO z2ui5_cl_utk_layo_manager.

    "! The app opened on one document - from the free goods movement
    CLASS-METHODS factory
      IMPORTING
        document      TYPE string
        year          TYPE string
        source_kind   TYPE string
      RETURNING
        VALUE(result) TYPE REF TO zcerp_cl_im_doc_app.

    "! The rows of the list
    CLASS-METHODS rows_map
      IMPORTING
        documents     TYPE zcerp_if_im_doc_source=>ty_t_document
      RETURNING
        VALUE(result) TYPE ty_t_row.

    "! The rows of the items of a document
    CLASS-METHODS item_rows_map
      IMPORTING
        items         TYPE zcerp_if_im_doc_source=>ty_t_item
      RETURNING
        VALUE(result) TYPE ty_t_item_row.

    "! Whether a document can be cancelled - and if not, why
    "! @parameter reason | why not - initial when it can
    CLASS-METHODS cancel_check
      IMPORTING
        document      TYPE zcerp_if_im_doc_source=>ty_s_document
        items         TYPE zcerp_if_im_doc_source=>ty_t_item
      EXPORTING
        reason        TYPE string
      RETURNING
        VALUE(result) TYPE abap_bool.

  PROTECTED SECTION.
    METHODS app_main REDEFINITION.
    "! Opened by the free goods movement with a document, it goes on with
    "! that one's data - also on the system, where no source is handed over
    METHODS begins_anew REDEFINITION.
    DATA client      TYPE REF TO z2ui5_if_client.
    DATA source      TYPE REF TO zcerp_if_im_doc_source.
    " the documents of the list, as read
    DATA mt_document TYPE zcerp_if_im_doc_source=>ty_t_document.
    " the document tapped, as read
    DATA ms_document TYPE zcerp_if_im_doc_source=>ty_s_document.
    " the document factory( ) opens
    DATA mv_start_document TYPE string.
    DATA mv_start_year     TYPE string.

    METHODS view_display.
    METHODS view_detail
      IMPORTING
        box TYPE REF TO z2ui5_cl_ui5_view_builder.
    METHODS on_event.
    METHODS layouts_init.
    METHODS documents_load.
    METHODS detail_load
      IMPORTING
        document TYPE string
        year     TYPE string.
    METHODS cancel.
    METHODS source_get
      RETURNING
        VALUE(result) TYPE REF TO zcerp_if_im_doc_source.

  PRIVATE SECTION.
ENDCLASS.


CLASS zcerp_cl_im_doc_app IMPLEMENTATION.

  METHOD factory.

    result = NEW #( ).
    result->mv_start_document = document.
    result->mv_start_year     = year.
    result->source_kind       = source_kind.

  ENDMETHOD.

  METHOD begins_anew.

    result = xsdbool( on_its_own = abap_true AND mv_start_document IS INITIAL ).

  ENDMETHOD.

  METHOD app_main.

    me->client = client.

    IF client->check_on_init( ).
      selection = z2ui5_cl_utk_var_filter=>factory_by_fields(
          fields = VALUE #( ( name = `MATERIAL` label = `Material` )
                            ( name = `PLANT`    label = `Plant` )
                            ( name = `MOVEMENT` label = `Movement type` )
                            ( name = `USER`     label = `User` ) )
          langu  = `E`
          app    = zabaputil_cl_util_util_context=>rtti_get_classname_by_ref( me ) ).
      DATA(lv_today) = zabaputil_cl_util_util_context=>time_get_utc_now( )-date.
      date_from = CONV d( lv_today - c_days ).
      date_to   = lv_today.
      layouts_init( ).
      IF mv_start_document IS INITIAL.
        " started by itself, not by the free goods movement
        selection->set_value( name  = `MATERIAL`
                              val   = client->get_start_param( `material` )
                              upper = abap_true ).
        selection->set_value( name  = `PLANT`
                              val   = client->get_start_param( `plant` )
                              upper = abap_true ).
        mv_start_document = client->get_start_param( `document` ).
        mv_start_year     = client->get_start_param( `year` ).
        IF selection->is_empty( ) = abap_true.
          selection->set_value( name  = `PLANT`
                                val   = user_default( `WRK` )
                                upper = abap_true ).
        ENDIF.
      ENDIF.
      IF mv_start_document IS NOT INITIAL AND mv_start_year IS INITIAL.
        mv_start_year = lv_today(4).
      ENDIF.
      IF selection->is_empty( ) = abap_false OR mv_start_document IS NOT INITIAL.
        documents_load( ).
      ELSE.
        strip->set( `Enter a material, a plant or a period and search.` ).
      ENDIF.
      IF mv_start_document IS NOT INITIAL.
        detail_load( document = mv_start_document
                     year     = mv_start_year ).
      ELSEIF mt_document IS NOT INITIAL.
        detail_load( document = mt_document[ 1 ]-document
                     year     = mt_document[ 1 ]-year ).
      ENDIF.
      view_display( ).
    ELSEIF client->check_on_event( z2ui5_cl_utk_pop_confirm=>cs_event-confirmed ).
      cancel( ).
    ELSEIF client->check_on_navigated( ).
      " back from the dialog of a select-option or a popup
      IF selection->main( client ) = abap_false.
        z2ui5_cl_utk_layo_pop=>take_over( client = client layout = row_layout ).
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
        )->a( n = `xmlns:core` v = `sap.ui.core`
        )->a( n = `xmlns:mvc`  v = `sap.ui.core.mvc` ).

    z2ui5_cl_cci=>xmlns( root ).

    DATA(page) = root->a( n = `displayBlock` v = `true`
        )->a( n = `height`       v = `100%`

        )->ele( `Page`
            )->a( n = `class` v = `erpPage erpWork` ).
    zcerp_cl_99_showcase=>toolbar( page = page title = `AI ERP Showcase` icon = `sap-icon://factory`
        back = COND #( WHEN client->check_app_prev_stack( ) = abap_true THEN client->_event_nav_app_leave( ) ) ).

    DATA(box) = zcerp_cl_99_showcase=>workspace( page = page app = `ZCERP_CL_IM_DOC_APP`
        title = `Material documents` ).

    selection->set_output( client = client
                           view   = box ).

    box->ele( `HBox`
        )->a( n = `alignItems` v = `End`
        )->a( n = `wrap`       v = `Wrap`
        )->ele( `VBox`
            )->a( n = `class` v = `sapUiSmallMarginEnd`
            )->tag( `Label`
                )->a( n = `text`     v = `Posted from`
                )->a( n = `labelFor` v = `dateFrom`
            )->tag( `DatePicker`
                )->a( n = `id`            v = `dateFrom`
                )->a( n = `value`         v = client->_bind( date_from )
                )->a( n = `valueFormat`   v = `yyyyMMdd`
                )->a( n = `displayFormat` v = `dd.MM.yyyy`
                )->a( n = `width`         v = `9rem`
        )->end(
        )->ele( `VBox`
            )->a( n = `class` v = `sapUiSmallMarginEnd`
            )->tag( `Label`
                )->a( n = `text`     v = `To`
                )->a( n = `labelFor` v = `dateTo`
            )->tag( `DatePicker`
                )->a( n = `id`            v = `dateTo`
                )->a( n = `value`         v = client->_bind( date_to )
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

    " the chosen document above the list, which can be long
    view_detail( box ).

    z2ui5_cl_utk_layo_builder=>xml_build_table(
        i_data         = REF #( t_row )
        i_no_data_text = `No material documents`
        i_xml          = box->ele( `VBox`
                             )->a( n = `class` v = `sapUiSmallMarginTop` )
        i_client       = client
        i_layout       = row_layout
        i_headertext   = client->_bind( list_title )
        i_col_sort     = abap_true
        i_col_type     = `Navigation`
        i_col_bind_to  = `KEY` ).

    client->view_display( view->stringify( ) ).

  ENDMETHOD.

  METHOD view_detail.

    DATA(detail) = box->ele( `VBox`
        )->a( n = `visible` v = client->_bind( has_detail )
        )->a( n = `class`   v = `sapUiMediumMarginTop` ).

    detail->ele( `HBox`
        )->a( n = `alignItems`     v = `Center`
        )->a( n = `justifyContent` v = `SpaceBetween`
        )->ele( `VBox`
            )->tag( `Title`
                )->a( n = `text`  v = client->_bind( detail_title )
                )->a( n = `level` v = `H3`
            )->tag( `Text`
                )->a( n = `text` v = client->_bind( detail_text )
            )->tag( `ObjectStatus`
                )->a( n = `text`  v = client->_bind( detail_status )
                )->a( n = `state` v = client->_bind( detail_state )
        )->end(
        )->tag( `Button`
            )->a( n = `text`    v = `Reverse`
            )->a( n = `icon`    v = `sap-icon://undo`
            )->a( n = `type`    v = `Reject`
            )->a( n = `enabled` v = client->_bind( can_cancel )
            )->a( n = `press`   v = client->_event( `CANCEL` ) ).

    detail->ele( `Table`
        )->a( n = `items` v = client->_bind( t_item_row )
        )->a( n = `class` v = `sapUiSmallMarginTop`
        )->ele( `columns`
            )->ele( `Column`
                )->a( n = `width` v = `4rem`
                )->tag( `Text`
                    )->a( n = `text` v = `Item`
            )->end(
            )->ele( `Column`
                )->a( n = `width` v = `12rem`
                )->tag( `Text`
                    )->a( n = `text` v = `Movement type`
            )->end(
            )->ele( `Column`
                )->tag( `Text`
                    )->a( n = `text` v = `Material`
            )->end(
            )->ele( `Column`
                )->a( n = `width` v = `10rem`
                )->tag( `Text`
                    )->a( n = `text` v = `Plant / storage location`
            )->end(
            )->ele( `Column`
                )->a( n = `width` v = `8rem`
                )->tag( `Text`
                    )->a( n = `text` v = `Batch`
            )->end(
            )->ele( `Column`
                )->a( n = `width`  v = `9rem`
                )->a( n = `hAlign` v = `End`
                )->tag( `Text`
                    )->a( n = `text` v = `Quantity`
            )->end(
            )->ele( `Column`
                )->a( n = `width` v = `10rem`
                )->tag( `Text`
                    )->a( n = `text` v = `Account assignment`
            )->end(
            )->ele( `Column`
                )->tag( `Text`
                    )->a( n = `text` v = `Item text`
            )->end(
        )->end(
        )->ele( `items`
            )->ele( `ColumnListItem`
                )->ele( `cells`
                    )->tag( `Text`
                        )->a( n = `text` v = `{ITEM}`
                    )->tag( `Text`
                        )->a( n = `text` v = `{MOVEMENT}`
                    )->tag( `ObjectIdentifier`
                        )->a( n = `title` v = `{MATERIAL}`
                        )->a( n = `text`  v = `{DESCRIPTION}`
                    )->tag( `Text`
                        )->a( n = `text` v = `{PLACE}`
                    )->tag( `Text`
                        )->a( n = `text` v = `{BATCH}`
                    )->tag( `ObjectNumber`
                        )->a( n = `number` v = `{QUANTITY}`
                        )->a( n = `unit`   v = `{UNIT}`
                        )->a( n = `state`  v = `{STATE}`
                    )->tag( `Text`
                        )->a( n = `text` v = `{ACCOUNT}`
                    )->tag( `Text`
                        )->a( n = `text` v = `{TEXT}` ).

  ENDMETHOD.

  METHOD layouts_init.

    row_layout = z2ui5_cl_utk_layo_manager=>factory(
        data     = REF #( t_row )
        control  = z2ui5_cl_utk_layo_manager=>m_table
        handle01 = zabaputil_cl_util_util_context=>rtti_get_classname_by_ref( me )
        handle02 = `DOCUMENTS`
        t_column = VALUE #( ( fname = `KEY`       text = `Key` hidden = abap_true )
                            ( fname = `DOCUMENT`  text = `Material document` width = `9rem` )
                            ( fname = `YEAR`      text = `Year` width = `5rem` )
                            ( fname = `POSTED`    text = `Posting date` width = `8rem` )
                            ( fname = `USER`      text = `User` width = `8rem` )
                            ( fname = `MOVEMENTS` text = `Movement types` width = `9rem` )
                            ( fname = `ITEMS`     text = `Items` width = `6rem` halign = `End` )
                            ( fname = `TEXT`      text = `Header text` )
                            ( fname = `STATUS`    text = `Status` width = `14rem` ) ) ).

  ENDMETHOD.

  METHOD on_event.

    CASE client->get_event( ).
      WHEN `SEARCH`.
        CLEAR: mv_start_document, mv_start_year.
        documents_load( ).
      WHEN `ROW_SELECT`.
        strip->clear( ).
        SPLIT client->get_event_arg( ) AT `/` INTO DATA(lv_document) DATA(lv_year).
        detail_load( document = lv_document
                     year     = lv_year ).
      WHEN `CANCEL`.
        IF can_cancel = abap_true.
          client->nav_app_call( z2ui5_cl_utk_pop_confirm=>factory(
              i_question_text       = |Reverse material document { ms_document-document } / { ms_document-year }? The stock is posted back.|
              i_title               = `Confirm`
              i_button_text_confirm = `Reverse`
              i_button_text_cancel  = `Cancel` ) ).
        ENDIF.
      WHEN OTHERS.
        " the settings and the column sort of the list
        z2ui5_cl_utk_layo_pop=>on_event_layout( client = client
                                                layout = row_layout
                                                data   = REF #( t_row ) ).
    ENDCASE.

  ENDMETHOD.

  METHOD documents_load.

    CLEAR: t_row, list_title, mt_document.
    strip->clear( ).

    TRY.
        source_get( )->documents_read( EXPORTING filter    = VALUE #( material      = selection->range( name  = `MATERIAL`
                                                                                                        upper = abap_true )
                                                                      plant         = selection->range( name  = `PLANT`
                                                                                                        upper = abap_true )
                                                                      movement_type = selection->range( name  = `MOVEMENT`
                                                                                                        upper = abap_true )
                                                                      user          = selection->range( name  = `USER`
                                                                                                        upper = abap_true )
                                                                      date_from     = date_from
                                                                      date_to       = date_to
                                                                      document      = mv_start_document
                                                                      year          = mv_start_year )
                                       IMPORTING documents = mt_document
                                                 messages  = DATA(lt_message) ).
        IF lt_message IS NOT INITIAL.
          strip->set_texts( val  = lt_message
                            type = `Error` ).
          RETURN.
        ENDIF.
        t_row = rows_map( mt_document ).
        list_title = |Material documents ({ lines( t_row ) })|.
      CATCH cx_root INTO DATA(lx_error).
        strip->set( val  = lx_error->get_text( )
                    type = `Error` ).
    ENDTRY.

  ENDMETHOD.

  METHOD detail_load.

    DATA lv_reason TYPE string.

    CLEAR: ms_document, t_item_row, has_detail, detail_title, detail_text, detail_status, can_cancel.
    detail_state = `None`.

    READ TABLE mt_document INTO ms_document WITH KEY document = document year = year.
    IF sy-subrc <> 0.
      RETURN.
    ENDIF.

    TRY.
        source_get( )->items_read( EXPORTING document = ms_document-document
                                             year     = ms_document-year
                                   IMPORTING items    = DATA(lt_item)
                                             messages = DATA(lt_message) ).
      CATCH cx_root INTO DATA(lx_error).
        lt_message = VALUE #( ( lx_error->get_text( ) ) ).
    ENDTRY.
    IF lt_message IS NOT INITIAL.
      strip->set_texts( val  = lt_message
                        type = `Error` ).
      RETURN.
    ENDIF.

    has_detail   = abap_true.
    t_item_row   = item_rows_map( lt_item ).
    detail_title = |Material document { ms_document-document } / { ms_document-year }|.
    detail_text  = |Posted on { zabaputil_cl_util_util_context=>conv_date_to_string( val    = ms_document-posting_date
                                                                                    format = `DD.MM.YYYY` ) } |
                && |by { ms_document-user }|
                && COND #( WHEN ms_document-text IS NOT INITIAL THEN | - { ms_document-text }| )
                && COND #( WHEN ms_document-reference IS NOT INITIAL THEN | (reference { ms_document-reference })| ).
    DATA(lt_row) = rows_map( VALUE #( ( ms_document ) ) ).
    DATA(ls_status) = lt_row[ 1 ]-status.
    can_cancel = cancel_check( EXPORTING document = ms_document
                                         items    = lt_item
                               IMPORTING reason   = lv_reason ).
    detail_status = COND #( WHEN lv_reason IS INITIAL THEN ls_status-text ELSE |{ ls_status-text } - { lv_reason }| ).
    detail_state  = ls_status-state.

  ENDMETHOD.

  METHOD cancel.

    DATA lv_error TYPE abap_bool.

    IF ms_document IS INITIAL OR can_cancel = abap_false.
      view_display( ).
      RETURN.
    ENDIF.

    TRY.
        source_get( )->cancel( EXPORTING document = ms_document-document
                                         year     = ms_document-year
                                         date     = zabaputil_cl_util_util_context=>time_get_utc_now( )-date
                               IMPORTING reversal = DATA(lv_reversal)
                                         is_error = lv_error
                                         messages = DATA(lt_message) ).
      CATCH cx_root INTO DATA(lx_error).
        lv_error = abap_true.
        lt_message = VALUE #( ( lx_error->get_text( ) ) ).
    ENDTRY.

    IF lv_error = abap_true.
      strip->set_texts( val  = lt_message
                        type = `Error` ).
      view_display( ).
      RETURN.
    ENDIF.

    DATA(lv_document) = ms_document-document.
    DATA(lv_year)     = ms_document-year.
    " a list of one document shows the reversal too
    CLEAR: mv_start_document, mv_start_year.
    documents_load( ).
    detail_load( document = lv_document
                 year     = lv_year ).
    strip->set( val  = |Material document { lv_document } / { lv_year } reversed with material document { lv_reversal }.|
                type = `Success` ).
    view_display( ).

  ENDMETHOD.

  METHOD source_get.

    " one source: what it reads - a system or the sample data - is said by
    " zcerp_cl_99_app_source at the start of the roundtrip
    IF source IS NOT BOUND.
      source = NEW zcerp_cl_im_doc_source_live( ).
    ENDIF.
    result = source.

  ENDMETHOD.

  METHOD rows_map.

    LOOP AT documents INTO DATA(ls_doc).
      INSERT VALUE #( key       = |{ ls_doc-document }/{ ls_doc-year }|
                      document  = ls_doc-document
                      year      = ls_doc-year
                      posted    = COND #( WHEN ls_doc-posting_date IS NOT INITIAL
                                          THEN zabaputil_cl_util_util_context=>conv_date_to_string( val    = ls_doc-posting_date
                                                                                                    format = `DD.MM.YYYY` ) )
                      user      = ls_doc-user
                      movements = ls_doc-movement_types
                      items     = |{ ls_doc-items }|
                      text      = ls_doc-text
                      status    = COND #( WHEN ls_doc-cancelled_by IS NOT INITIAL
                                          THEN VALUE #( text  = |reversed by { ls_doc-cancelled_by }|
                                                        state = `Error`
                                                        icon  = `sap-icon://undo` )
                                          WHEN ls_doc-cancels IS NOT INITIAL
                                          THEN VALUE #( text  = |reversal of { ls_doc-cancels }|
                                                        state = `Warning`
                                                        icon  = `sap-icon://redo` )
                                          ELSE VALUE #( text  = `posted`
                                                        state = `Success`
                                                        icon  = `sap-icon://accept` ) ) ) INTO TABLE result.
    ENDLOOP.

  ENDMETHOD.

  METHOD item_rows_map.

    LOOP AT items INTO DATA(ls_item).
      INSERT VALUE #( item        = ls_item-item
                      movement    = condense( |{ ls_item-movement_type } { ls_item-movement_text }| )
                      material    = ls_item-material
                      description = ls_item-description
                      place       = condense( |{ ls_item-plant } / { ls_item-location }|
                                    && COND #( WHEN ls_item-to_plant IS NOT INITIAL OR ls_item-to_location IS NOT INITIAL
                                               THEN | to { COND #( WHEN ls_item-to_plant IS INITIAL THEN ls_item-plant ELSE ls_item-to_plant ) } / { ls_item-to_location }| ) )
                      batch       = ls_item-batch
                      quantity    = |{ COND #( WHEN ls_item-sign = `H` THEN `-` ) }|
                                 && zabaputil_cl_util_util_context=>conv_number_to_string_short( ls_item-quantity )
                      unit        = ls_item-unit
                      state       = COND #( WHEN ls_item-sign = `H` THEN `Error` ELSE `Success` )
                      account     = COND #( WHEN ls_item-cost_center IS NOT INITIAL THEN |Cost center { ls_item-cost_center }|
                                            WHEN ls_item-order_id IS NOT INITIAL THEN |Order { ls_item-order_id }| )
                      text        = ls_item-text ) INTO TABLE result.
    ENDLOOP.

  ENDMETHOD.

  METHOD cancel_check.

    CLEAR reason.
    IF document-cancelled_by IS NOT INITIAL.
      reason = |already reversed|.
    ELSEIF document-cancels IS NOT INITIAL.
      reason = `a reversal is not reversed`.
    ELSEIF line_exists( items[ movement_type = `601` ] ).
      reason = `goods issue for a delivery - reverse it in shipping`.
    ELSEIF items IS INITIAL.
      reason = `no items`.
    ENDIF.
    result = xsdbool( reason IS INITIAL ).

  ENDMETHOD.

ENDCLASS.
