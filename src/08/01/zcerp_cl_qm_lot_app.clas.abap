"! <p class="shorttext synchronized" lang="en">Inspection lots - the app</p>
"!
"! Start with: <em>?app_start=zcerp_cl_qm_lot_app</em>
"! (with <em>&source=demo</em> for the sample lots, without a system, and
"! <em>&plant=...&material=...&lot=...</em> to search and open at once)
"!
"! The inspection lots of a plant, the open ones first. A tap on a lot opens
"! it in four tabs:
"! <ul>
"! <li>Results: the measured values of every sample in a grid like a
"! spreadsheet (z2ui5_cl_cci_data_grid) - typed or pasted from spreadsheet, one
"! column per characteristic, the mean under it -, saved in one call; beside
"! it per characteristic mean, minimum, maximum and the values outside the
"! tolerance (zcerp_cl_qm_spc), and the way to the control chart
"! (zcerp_cl_qm_spc_app)</li>
"! <li>Checklist: the coded characteristics of the lot - a visual check,
"! the packaging - as a checklist (z2ui5_cl_cci_survey): one question per
"! characteristic, its answers the codes of its selected set; completed, the
"! answers are recorded as the results of the characteristics. Shown only
"! for a lot that has coded characteristics</li>
"! <li>Usage decision: a code of the catalog and the quantity of the
"! lot split into unrestricted, blocked and scrap - posted in one call</li>
"! <li>Certificate: the certificate of the lot as a PDF (abap-pdf,
"! zcerp_cl_qm_cert_form), shown on the page (z2ui5_cl_cci_doc_preview) and
"! downloaded from there</li>
"! </ul>
"! The screen and the code are English.
"!
"! The lots come from a <em>zcerp_if_qm_lot_source</em>:
"! zcerp_cl_qm_lot_source_live, which reads and posts through business-api.
"! With <em>source=demo</em> business-api answers with its mock - twelve lots
"! of a shaft and two goods receipt lots of plant 1000; the list starts with
"! that plant and opens the lot whose diameter drifts.
CLASS zcerp_cl_qm_lot_app DEFINITION
  INHERITING FROM zcerp_cl_99_app
  PUBLIC
  FINAL
  CREATE PUBLIC.

  PUBLIC SECTION.

    "! The grid has a column for at most that many characteristics
    CONSTANTS c_max_chars TYPE i VALUE 6.

    " ONLY bound data here - PUBLIC attributes are serialized every roundtrip
    TYPES:
      BEGIN OF ty_s_row,
        lot      TYPE string,
        " the material and its description
        material TYPE z2ui5_cl_utk_layo_builder=>ty_s_cell_objident,
        batch    TYPE string,
        origin   TYPE string,
        quantity TYPE string,
        unit     TYPE string,
        created  TYPE string,
        " the usage decision in words and its ValueState
        status   TYPE z2ui5_cl_utk_layo_builder=>ty_s_cell_objstatus,
      END OF ty_s_row,
      " a sample: one value per characteristic - V1 the first one; empty:
      " not measured
      BEGIN OF ty_s_sample,
        sample TYPE i,
        v1     TYPE string,
        v2     TYPE string,
        v3     TYPE string,
        v4     TYPE string,
        v5     TYPE string,
        v6     TYPE string,
      END OF ty_s_sample,
      " the characteristic behind a column of the grid
      BEGIN OF ty_s_field,
        field     TYPE string,
        char      TYPE string,
        operation TYPE string,
      END OF ty_s_field,
      " a characteristic of the lot, added up
      BEGIN OF ty_s_char_row,
        text      TYPE string,
        target    TYPE string,
        tolerance TYPE string,
        count     TYPE string,
        mean      TYPE string,
        range     TYPE string,
        status    TYPE string,
        state     TYPE string,
      END OF ty_s_char_row,
      BEGIN OF ty_s_key,
        key  TYPE string,
        text TYPE string,
      END OF ty_s_key.
    TYPES ty_t_row TYPE STANDARD TABLE OF ty_s_row WITH EMPTY KEY.
    TYPES ty_t_sample TYPE STANDARD TABLE OF ty_s_sample WITH EMPTY KEY.
    TYPES ty_t_field TYPE STANDARD TABLE OF ty_s_field WITH EMPTY KEY.
    TYPES ty_t_char_row TYPE STANDARD TABLE OF ty_s_char_row WITH EMPTY KEY.
    TYPES ty_t_key TYPE STANDARD TABLE OF ty_s_key WITH EMPTY KEY.

    " the checklist as SurveyJS reads it - the names camel case in the JSON
    TYPES:
      BEGIN OF ty_s_choice,
        value TYPE string,
        text  TYPE string,
      END OF ty_s_choice,
      ty_t_choice TYPE STANDARD TABLE OF ty_s_choice WITH EMPTY KEY,
      BEGIN OF ty_s_question,
        type        TYPE string,
        name        TYPE string,
        title       TYPE string,
        is_required TYPE abap_bool,
        choices     TYPE ty_t_choice,
      END OF ty_s_question,
      ty_t_question TYPE STANDARD TABLE OF ty_s_question WITH EMPTY KEY,
      BEGIN OF ty_s_survey,
        show_question_numbers TYPE string,
        complete_text         TYPE string,
        show_completed_page   TYPE abap_bool,
        elements              TYPE ty_t_question,
      END OF ty_s_survey.

    " the filter
    DATA selection TYPE REF TO z2ui5_cl_utk_var_filter.
    DATA open_only TYPE abap_bool VALUE abap_true.

    " the list
    DATA t_row      TYPE ty_t_row.
    DATA list_title TYPE string.

    " the lot tapped
    DATA has_detail    TYPE abap_bool.
    DATA detail_title  TYPE string.
    DATA detail_text   TYPE string.
    DATA detail_status TYPE string.
    " ObjectStatus takes no empty state
    DATA detail_state  TYPE string VALUE `None`.
    " RESULTS, DECISION or CERT
    DATA tab           TYPE string VALUE `RESULTS`.

    " the result entry
    DATA t_column      TYPE z2ui5_cl_cci_data_grid=>ty_t_column.
    DATA t_sample      TYPE ty_t_sample.
    DATA t_change      TYPE z2ui5_cl_cci_data_grid=>ty_t_change.
    DATA t_char_row    TYPE ty_t_char_row.
    DATA can_record    TYPE abap_bool.
    DATA grid_info     TYPE string.

    " the usage decision
    DATA t_code        TYPE ty_t_key.
    DATA ud_code       TYPE string.
    DATA ud_free       TYPE string.
    DATA ud_blocked    TYPE string.
    DATA ud_scrap      TYPE string.
    DATA ud_stock      TYPE string.
    DATA can_decide    TYPE abap_bool.

    " the checklist of the coded characteristics
    DATA has_checklist TYPE abap_bool.
    DATA survey_json   TYPE string.
    DATA survey_data   TYPE string.
    DATA survey_mode   TYPE string VALUE `Edit`.
    DATA survey_done   TYPE abap_bool.
    DATA t_answer      TYPE z2ui5_cl_cci_survey=>ty_t_answer.

    " the certificate - base64 of the PDF
    DATA cert_value    TYPE string.
    DATA cert_name     TYPE string.

    " the layout of the list (ui-toolkit) - users arrange and save it
    DATA row_layout TYPE REF TO z2ui5_cl_utk_layo_manager.

    "! The rows of the list: quantities, dates and the decision in words
    CLASS-METHODS rows_map
      IMPORTING
        lots          TYPE zcerp_if_qm_lot_source=>ty_t_lot
      RETURNING
        VALUE(result) TYPE ty_t_row.

    "! The grid of one lot: a column per characteristic (at most
    "! c_max_chars), a row per sample - as many as the largest sample of a
    "! characteristic or the highest sample measured
    CLASS-METHODS grid_build
      IMPORTING
        lot      TYPE string
        chars    TYPE zcerp_if_qm_lot_source=>ty_t_char
        results  TYPE zcerp_if_qm_lot_source=>ty_t_result
        editable TYPE abap_bool
      EXPORTING
        columns  TYPE z2ui5_cl_cci_data_grid=>ty_t_column
        samples  TYPE ty_t_sample
        fields   TYPE ty_t_field.

    "! The values of the cells the user changed, as results to record
    "! @parameter cells    | the changed cells - ROW and FIELD
    "! @parameter messages | a value that is no number - then nothing is taken
    CLASS-METHODS grid_results
      IMPORTING
        lot      TYPE string
        samples  TYPE ty_t_sample
        cells    TYPE z2ui5_cl_cci_data_grid=>ty_t_change
        fields   TYPE ty_t_field
      EXPORTING
        results  TYPE zcerp_if_qm_lot_source=>ty_t_result
        messages TYPE string_table.

    "! The checklist of the coded characteristics of a lot as SurveyJS JSON:
    "! one required question per characteristic, named C and its number,
    "! its choices the codes of its selected set (group/code) - initial when
    "! the lot has no coded characteristic
    CLASS-METHODS checklist_json
      IMPORTING
        lot           TYPE string
        chars         TYPE zcerp_if_qm_lot_source=>ty_t_char
        codes         TYPE zcerp_if_qm_lot_source=>ty_t_set_code
      RETURNING
        VALUE(result) TYPE string.

    "! The answers recorded so far, as the JSON object of the checklist
    CLASS-METHODS checklist_data
      IMPORTING
        lot           TYPE string
        chars         TYPE zcerp_if_qm_lot_source=>ty_t_char
        results       TYPE zcerp_if_qm_lot_source=>ty_t_result
      RETURNING
        VALUE(result) TYPE string.

    "! The answers of the checklist as results to record: one per answered
    "! coded characteristic, sample 1, its code group and code
    "! @parameter messages | an answer that is no code of the set - then nothing is taken
    CLASS-METHODS checklist_results
      IMPORTING
        lot      TYPE string
        chars    TYPE zcerp_if_qm_lot_source=>ty_t_char
        codes    TYPE zcerp_if_qm_lot_source=>ty_t_set_code
        answers  TYPE z2ui5_cl_cci_survey=>ty_t_answer
      EXPORTING
        results  TYPE zcerp_if_qm_lot_source=>ty_t_result
        messages TYPE string_table.

    "! The coded characteristics of the lot in words: the code recorded and
    "! its valuation
    CLASS-METHODS coded_rows
      IMPORTING
        lot           TYPE string
        chars         TYPE zcerp_if_qm_lot_source=>ty_t_char
        codes         TYPE zcerp_if_qm_lot_source=>ty_t_set_code
        results       TYPE zcerp_if_qm_lot_source=>ty_t_result
      RETURNING
        VALUE(result) TYPE ty_t_char_row.

    "! The characteristics of the lot, added up, in words
    CLASS-METHODS char_rows
      IMPORTING
        summary       TYPE zcerp_cl_qm_spc=>ty_t_summary
      RETURNING
        VALUE(result) TYPE ty_t_char_row.

    "! The certificate of a lot, filled
    CLASS-METHODS cert_fill
      IMPORTING
        lot           TYPE zcerp_if_qm_lot_source=>ty_s_lot
        summary       TYPE zcerp_cl_qm_spc=>ty_t_summary
        today         TYPE d
      RETURNING
        VALUE(result) TYPE REF TO zcerp_cl_qm_cert_form.

    "! A value of a characteristic as the user reads it: 19,994
    CLASS-METHODS value_text
      IMPORTING
        val           TYPE zcerp_if_qm_lot_source=>ty_value
        decimals      TYPE i
      RETURNING
        VALUE(result) TYPE string.

  PROTECTED SECTION.
    METHODS app_main REDEFINITION.
    DATA client      TYPE REF TO z2ui5_if_client.
    " the source, kept over the roundtrips
    DATA source      TYPE REF TO zcerp_if_qm_lot_source.
    " the lot tapped, as read
    DATA ms_lot      TYPE zcerp_if_qm_lot_source=>ty_s_lot.
    DATA mt_field    TYPE ty_t_field.
    DATA mt_char     TYPE zcerp_if_qm_lot_source=>ty_t_char.
    " the cells changed since the last save
    DATA mt_dirty    TYPE z2ui5_cl_cci_data_grid=>ty_t_change.
    " the codes the coded characteristics allow
    DATA mt_set_code TYPE zcerp_if_qm_lot_source=>ty_t_set_code.

    METHODS view_display.
    METHODS view_detail
      IMPORTING
        box TYPE REF TO z2ui5_cl_ui5_view_builder.
    METHODS layouts_init.
    METHODS on_event.
    METHODS lots_load.
    METHODS detail_load
      IMPORTING
        lot TYPE string.
    METHODS results_save.
    METHODS checklist_save.
    METHODS decide.
    METHODS cert_show.
    METHODS source_get
      RETURNING
        VALUE(result) TYPE REF TO zcerp_if_qm_lot_source.

  PRIVATE SECTION.
ENDCLASS.


CLASS zcerp_cl_qm_lot_app IMPLEMENTATION.

  METHOD app_main.

    me->client = client.

    IF client->check_on_init( ).
      selection = z2ui5_cl_utk_var_filter=>factory_by_fields(
          fields = VALUE #( ( name = `PLANT`    label = `Plant` )
                            ( name = `MATERIAL` label = `Material` )
                            ( name = `BATCH`    label = `Batch` ) )
          langu  = `E`
          app    = zabaputil_cl_util_util_context=>rtti_get_classname_by_ref( me ) ).
      selection->set_value( name  = `PLANT`
                            val   = client->get_start_param( `plant` )
                            upper = abap_true ).
      selection->set_value( name  = `MATERIAL`
                            val   = client->get_start_param( `material` )
                            upper = abap_true ).
      DATA(lv_lot) = client->get_start_param( `lot` ).
      IF selection->is_empty( ) = abap_true.
        selection->set_value( name  = `PLANT`
                              val   = user_default( `WRK` )
                              upper = abap_true ).
        IF lv_lot IS INITIAL.
          lv_lot = sample( `QM_LOT` ).
        ENDIF.
      ENDIF.
      layouts_init( ).
      IF selection->is_empty( ) = abap_false.
        lots_load( ).
      ELSE.
        strip->set( `Please enter a plant, a material or a batch and search.` ).
      ENDIF.
      IF lv_lot IS NOT INITIAL.
        detail_load( lv_lot ).
      ENDIF.
      view_display( ).
    ELSEIF client->check_on_navigated( ).
      " back from the dialog of a select-option, the control chart or a popup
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
        )->a( n = `xmlns:mvc`  v = `sap.ui.core.mvc`
        )->a( n = `xmlns:core` v = `sap.ui.core` ).

    z2ui5_cl_cci=>xmlns( root ).

    DATA(page) = root->a( n = `displayBlock` v = `true`
        )->a( n = `height`       v = `100%`

        )->ele( `Page`
            )->a( n = `class` v = `erpPage erpWork` ).
    zcerp_cl_99_showcase=>toolbar( page = page title = `AI ERP Showcase` icon = `sap-icon://factory`
        back = COND #( WHEN client->check_app_prev_stack( ) = abap_true THEN client->_event_nav_app_leave( ) ) ).

    DATA(box) = zcerp_cl_99_showcase=>workspace( page = page app = `ZCERP_CL_QM_LOT_APP`
        title = `Inspection lots` ).

    selection->set_output( client = client
                           view   = box ).

    box->ele( `HBox`
        )->a( n = `alignItems` v = `Center`
        )->a( n = `wrap`       v = `Wrap`
        )->tag( `CheckBox`
            )->a( n = `text`     v = `Only lots without a usage decision`
            )->a( n = `selected` v = client->_bind( open_only )
            )->a( n = `class`    v = `sapUiSmallMarginEnd`
        )->tag( `Button`
            )->a( n = `text`  v = `Search`
            )->a( n = `icon`  v = `sap-icon://search`
            )->a( n = `type`  v = `Emphasized`
            )->a( n = `press` v = client->_event( `SEARCH` ) ).

    strip->set_output( client      = client
                       view        = box
                       style_class = `sapUiSmallMarginTop` ).

    z2ui5_cl_utk_layo_builder=>xml_build_table(
        i_data         = REF #( t_row )
        i_no_data_text = `No inspection lots`
        i_xml          = box->ele( `VBox`
                             )->a( n = `class` v = `sapUiSmallMarginTop` )
        i_client       = client
        i_layout       = row_layout
        i_headertext   = client->_bind( list_title )
        i_col_sort     = abap_true
        i_col_type     = `Navigation`
        i_col_bind_to  = `LOT` ).

    view_detail( box ).

    client->view_display( view->stringify( ) ).

  ENDMETHOD.

  METHOD view_detail.

    DATA(detail) = box->ele( `VBox`
        )->a( n = `visible` v = client->_bind( has_detail )
        )->a( n = `class`   v = `sapUiMediumMarginTop` ).

    detail->tag( `Title`
        )->a( n = `text`  v = client->_bind( detail_title )
        )->a( n = `level` v = `H3` ).
    detail->tag( `Text`
        )->a( n = `text` v = client->_bind( detail_text ) ).
    detail->tag( `ObjectStatus`
        )->a( n = `text`  v = client->_bind( detail_status )
        )->a( n = `state` v = client->_bind( detail_state ) ).

    DATA(tabs) = detail->ele( `IconTabBar`
        )->a( n = `selectedKey`        v = client->_bind( tab )
        )->a( n = `select`             v = client->_event( `TAB` )
        )->a( n = `expandable`         v = `false`
        )->a( n = `applyContentPadding` v = `false`
        )->a( n = `class`              v = `sapUiSmallMarginTop`
        )->ele( `items` ).

    DATA(results) = tabs->ele( `IconTabFilter`
        )->a( n = `key`  v = `RESULTS`
        )->a( n = `text` v = `Results`
        )->a( n = `icon` v = `sap-icon://table-view` ).

    results->ele( `HBox`
        )->a( n = `alignItems` v = `Center`
        )->a( n = `wrap`       v = `Wrap`
        )->a( n = `class`      v = `sapUiSmallMarginBottom`
        )->tag( `Button`
            )->a( n = `text`    v = `Save results`
            )->a( n = `icon`    v = `sap-icon://save`
            )->a( n = `type`    v = `Emphasized`
            )->a( n = `enabled` v = client->_bind( can_record )
            )->a( n = `press`   v = client->_event( `SAVE` )
            )->a( n = `class`   v = `sapUiTinyMarginEnd`
        )->tag( `Button`
            )->a( n = `text`  v = `Control chart`
            )->a( n = `icon`  v = `sap-icon://line-chart`
            )->a( n = `press` v = client->_event( `SPC` )
            )->a( n = `class` v = `sapUiTinyMarginEnd`
        )->tag( `Text`
            )->a( n = `text` v = client->_bind( grid_info ) ).

    z2ui5_cl_cci_data_grid=>render(
        view     = results
        columns  = client->_bind( t_column )
        rows     = client->_bind( t_sample )
        changes  = client->_bind( t_change )
        editable = z2ui5_cl_cci=>bool( can_record )
        language = `en`
        height   = `auto`
        change   = client->_event( val   = `GRID_CHANGE`
                                   t_arg = VALUE #( ( `${$parameters>/count}` )
                                                    ( `${$parameters>/action}` ) ) ) ).

    results->ele( `Table`
        )->a( n = `items` v = client->_bind( t_char_row )
        )->a( n = `class` v = `sapUiSmallMarginTop`
        )->ele( `headerToolbar`
            )->ele( `Toolbar`
                )->tag( `Title`
                    )->a( n = `text`  v = `Characteristics`
                    )->a( n = `level` v = `H4`
            )->end(
        )->end(
        )->ele( `columns`
            )->ele( `Column`
                )->tag( `Text`
                    )->a( n = `text` v = `Characteristic`
            )->end(
            )->ele( `Column`
                )->a( n = `hAlign` v = `End`
                )->tag( `Text`
                    )->a( n = `text` v = `Target`
            )->end(
            )->ele( `Column`
                )->a( n = `hAlign` v = `End`
                )->tag( `Text`
                    )->a( n = `text` v = `Tolerance`
            )->end(
            )->ele( `Column`
                )->a( n = `hAlign` v = `End`
                )->tag( `Text`
                    )->a( n = `text` v = `Measured`
            )->end(
            )->ele( `Column`
                )->a( n = `hAlign` v = `End`
                )->tag( `Text`
                    )->a( n = `text` v = `Mean`
            )->end(
            )->ele( `Column`
                )->a( n = `hAlign` v = `End`
                )->tag( `Text`
                    )->a( n = `text` v = `Min - Max`
            )->end(
            )->ele( `Column`
                )->tag( `Text`
                    )->a( n = `text` v = `Valuation`
            )->end(
        )->end(
        )->ele( `items`
            )->ele( `ColumnListItem`
                )->ele( `cells`
                    )->tag( `Text`
                        )->a( n = `text` v = `{TEXT}`
                    )->tag( `Text`
                        )->a( n = `text` v = `{TARGET}`
                    )->tag( `Text`
                        )->a( n = `text` v = `{TOLERANCE}`
                    )->tag( `Text`
                        )->a( n = `text` v = `{COUNT}`
                    )->tag( `Text`
                        )->a( n = `text` v = `{MEAN}`
                    )->tag( `Text`
                        )->a( n = `text` v = `{RANGE}`
                    )->tag( `ObjectStatus`
                        )->a( n = `text`  v = `{STATUS}`
                        )->a( n = `state` v = `{STATE}` ).

    DATA(checklist) = tabs->ele( `IconTabFilter`
        )->a( n = `key`     v = `CHECK`
        )->a( n = `text`    v = `Checklist`
        )->a( n = `icon`    v = `sap-icon://checklist`
        )->a( n = `visible` v = client->_bind( has_checklist ) ).

    z2ui5_cl_cci_survey=>render( view       = checklist
                                 definition = client->_bind( survey_json )
                                 data       = client->_bind( survey_data )
                                 answers    = client->_bind( t_answer )
                                 mode       = client->_bind( survey_mode )
                                 completed  = client->_bind( survey_done )
                                 complete   = client->_event( `CHECKLIST` ) ).

    DATA(decision) = tabs->ele( `IconTabFilter`
        )->a( n = `key`  v = `DECISION`
        )->a( n = `text` v = `Usage decision`
        )->a( n = `icon` v = `sap-icon://accept` ).

    decision->ele( `VBox`
        )->a( n = `width` v = `24rem`
        )->tag( `Label`
            )->a( n = `text`     v = `Code`
            )->a( n = `labelFor` v = `udCode`
        )->ele( `Select`
            )->a( n = `id`          v = `udCode`
            )->a( n = `selectedKey` v = client->_bind( ud_code )
            )->a( n = `items`       v = client->_bind( t_code )
            )->a( n = `enabled`     v = client->_bind( can_decide )
            )->a( n = `width`       v = `100%`
            )->tag( n = `Item` ns = `core`
                )->a( n = `key`  v = `{KEY}`
                )->a( n = `text` v = `{TEXT}`
        )->end(
        )->tag( `Text`
            )->a( n = `text`  v = client->_bind( ud_stock )
            )->a( n = `class` v = `sapUiSmallMarginTop`
        )->tag( `Label`
            )->a( n = `text`     v = `Unrestricted`
            )->a( n = `labelFor` v = `udFree`
        )->tag( `Input`
            )->a( n = `id`      v = `udFree`
            )->a( n = `value`   v = client->_bind( ud_free )
            )->a( n = `enabled` v = client->_bind( can_decide )
        )->tag( `Label`
            )->a( n = `text`     v = `Blocked`
            )->a( n = `labelFor` v = `udBlocked`
        )->tag( `Input`
            )->a( n = `id`      v = `udBlocked`
            )->a( n = `value`   v = client->_bind( ud_blocked )
            )->a( n = `enabled` v = client->_bind( can_decide )
        )->tag( `Label`
            )->a( n = `text`     v = `Scrapped`
            )->a( n = `labelFor` v = `udScrap`
        )->tag( `Input`
            )->a( n = `id`      v = `udScrap`
            )->a( n = `value`   v = client->_bind( ud_scrap )
            )->a( n = `enabled` v = client->_bind( can_decide )
        )->tag( `Button`
            )->a( n = `text`    v = `Post usage decision`
            )->a( n = `icon`    v = `sap-icon://accept`
            )->a( n = `type`    v = `Emphasized`
            )->a( n = `enabled` v = client->_bind( can_decide )
            )->a( n = `press`   v = client->_event( `DECIDE` )
            )->a( n = `class`   v = `sapUiSmallMarginTop` ).

    DATA(cert) = tabs->ele( `IconTabFilter`
        )->a( n = `key`  v = `CERT`
        )->a( n = `text` v = `Certificate`
        )->a( n = `icon` v = `sap-icon://pdf-attachment` ).

    z2ui5_cl_cci_doc_preview=>render(
        view       = cert
        value      = client->_bind( cert_value )
        mimetype   = z2ui5_cl_cci_doc_preview=>cs_mime-pdf
        filename   = client->_bind( cert_name )
        nodatatext = `The certificate is created when the tab is opened.`
        height     = `640px` ).

  ENDMETHOD.

  METHOD layouts_init.

    row_layout = z2ui5_cl_utk_layo_manager=>factory(
        data     = REF #( t_row )
        control  = z2ui5_cl_utk_layo_manager=>m_table
        handle01 = zabaputil_cl_util_util_context=>rtti_get_classname_by_ref( me )
        handle02 = `LOTS`
        t_column = VALUE #( ( fname = `LOT`      text = `Inspection lot` width = `8rem` )
                            ( fname = `MATERIAL` text = `Material` )
                            ( fname = `BATCH`    text = `Batch`  width = `8rem` )
                            ( fname = `ORIGIN`   text = `Origin` width = `9rem` )
                            ( fname = `QUANTITY` text = `Lot quantity` width = `7rem` halign = `End` )
                            ( fname = `UNIT`     text = `Unit` width = `5rem` )
                            ( fname = `CREATED`  text = `Created` width = `7rem` )
                            ( fname = `STATUS`   text = `Usage decision` width = `14rem` ) ) ).

  ENDMETHOD.

  METHOD on_event.

    CASE client->get_event( ).
      WHEN `SEARCH`.
        lots_load( ).
      WHEN `ROW_SELECT`.
        strip->clear( ).
        detail_load( client->get_event_arg( ) ).
      WHEN `GRID_CHANGE`.
        " t_sample holds the new values already - t_change says which cells
        LOOP AT t_change INTO DATA(ls_change).
          IF NOT line_exists( mt_dirty[ row = ls_change-row field = ls_change-field ] ).
            INSERT ls_change INTO TABLE mt_dirty.
          ENDIF.
        ENDLOOP.
        grid_info = |{ lines( mt_dirty ) } values changed, not saved yet.|.
      WHEN `SAVE`.
        results_save( ).
      WHEN `CHECKLIST`.
        checklist_save( ).
      WHEN `DECIDE`.
        decide( ).
      WHEN `TAB`.
        IF tab = `CERT`.
          cert_show( ).
        ENDIF.
      WHEN `SPC`.
        IF ms_lot IS NOT INITIAL.
          client->nav_app_call( zcerp_cl_qm_spc_app=>factory( plant       = ms_lot-plant
                                                              material    = ms_lot-material
                                                              master      = VALUE #( mt_char[ 1 ]-master OPTIONAL )
                                                              source_kind = source_kind ) ).
        ENDIF.
      WHEN OTHERS.
        " the settings and the column sort of the list
        z2ui5_cl_utk_layo_pop=>on_event_layout( client = client
                                                layout = row_layout
                                                data   = REF #( t_row ) ).
    ENDCASE.

  ENDMETHOD.

  METHOD source_get.

    " one source: what it reads - a system or the sample data - is said by
    " zcerp_cl_99_app at the start of the roundtrip
    IF source IS NOT BOUND.
      source = NEW zcerp_cl_qm_lot_source_live( ).
    ENDIF.
    result = source.

  ENDMETHOD.

  METHOD lots_load.

    CLEAR: t_row, list_title.
    strip->clear( ).

    TRY.
        source_get( )->lots_read( EXPORTING filter   = VALUE #( plant     = selection->range( name  = `PLANT`
                                                                                              upper = abap_true )
                                                                material  = selection->range( name  = `MATERIAL`
                                                                                              upper = abap_true )
                                                                batch     = selection->range( name  = `BATCH`
                                                                                              upper = abap_true )
                                                                open_only = open_only )
                                  IMPORTING lots     = DATA(lt_lot)
                                            messages = DATA(lt_message) ).
        IF lt_message IS NOT INITIAL.
          strip->set_texts( val  = lt_message
                            type = `Error` ).
          RETURN.
        ENDIF.
        t_row = rows_map( lt_lot ).
        list_title = |Inspection lots ({ lines( t_row ) })|.
      CATCH cx_root INTO DATA(lx_error).
        strip->set( val  = lx_error->get_text( )
                    type = `Error` ).
    ENDTRY.

  ENDMETHOD.

  METHOD detail_load.

    CLEAR: ms_lot, mt_field, mt_char, mt_dirty, t_column, t_sample, t_change, t_char_row, grid_info,
           detail_title, detail_text, detail_status, can_record, can_decide, t_code, ud_code,
           ud_free, ud_blocked, ud_scrap, ud_stock, cert_value, cert_name,
           mt_set_code, has_checklist, survey_json, survey_data, survey_done, t_answer.
    detail_state = `None`.
    has_detail = abap_false.

    IF lot IS INITIAL.
      RETURN.
    ENDIF.

    TRY.
        source_get( )->lot_read( EXPORTING lot      = lot
                                 IMPORTING header   = ms_lot
                                           messages = DATA(lt_message) ).
        IF lt_message IS INITIAL.
          source_get( )->results_read( EXPORTING lots     = VALUE #( ( ms_lot-lot ) )
                                       IMPORTING chars    = mt_char
                                                 results  = DATA(lt_result)
                                                 messages = lt_message ).
        ENDIF.
        IF lt_message IS INITIAL AND line_exists( mt_char[ coded = abap_true ] ).
          source_get( )->set_codes_read( EXPORTING chars    = mt_char
                                         IMPORTING codes    = mt_set_code
                                                   messages = lt_message ).
        ENDIF.
        IF lt_message IS INITIAL AND ms_lot-decided = abap_false.
          source_get( )->codes_read( IMPORTING codes    = DATA(lt_code)
                                               messages = lt_message ).
        ENDIF.
        IF lt_message IS NOT INITIAL.
          CLEAR ms_lot.
          strip->set_texts( val  = lt_message
                            type = `Error` ).
          RETURN.
        ENDIF.

        DATA(lv_quantity) = zabaputil_cl_util_util_context=>conv_number_to_string_short( ms_lot-quantity ).
        detail_title = |Inspection lot { ms_lot-lot } - { ms_lot-material } { ms_lot-description }|.
        detail_text  = |Plant { ms_lot-plant }, batch { ms_lot-batch }, { lv_quantity } { ms_lot-unit }, | &&
                       |sample size { zabaputil_cl_util_util_context=>conv_number_to_string_short( ms_lot-sample_size ) }, | &&
                       |reference { ms_lot-reference }|.
        IF ms_lot-decided = abap_true.
          detail_status = |Usage decision { ms_lot-ud_code } { ms_lot-ud_text }|.
          detail_state  = COND #( WHEN ms_lot-ud_valuation = zcerp_if_qm_lot_source=>c_valuation-rejected
                                  THEN `Error` ELSE `Success` ).
        ELSE.
          detail_status = `No usage decision`.
          detail_state  = `Warning`.
        ENDIF.

        can_record = xsdbool( ms_lot-decided = abap_false ).
        can_decide = can_record.
        grid_build( EXPORTING lot      = ms_lot-lot
                              chars    = mt_char
                              results  = lt_result
                              editable = can_record
                    IMPORTING columns  = t_column
                              samples  = t_sample
                              fields   = mt_field ).
        " the measured characteristics are added up, the coded ones answered
        DATA(lt_measured) = mt_char.
        DELETE lt_measured WHERE coded = abap_true.
        DATA(lt_summary) = zcerp_cl_qm_spc=>summary( lot     = ms_lot-lot
                                                     chars   = lt_measured
                                                     results = lt_result ).
        t_char_row = char_rows( lt_summary ).
        INSERT LINES OF coded_rows( lot     = ms_lot-lot
                                    chars   = mt_char
                                    codes   = mt_set_code
                                    results = lt_result ) INTO TABLE t_char_row.
        survey_json   = checklist_json( lot   = ms_lot-lot
                                        chars = mt_char
                                        codes = mt_set_code ).
        survey_data   = checklist_data( lot     = ms_lot-lot
                                        chars   = mt_char
                                        results = lt_result ).
        survey_mode   = COND #( WHEN can_record = abap_true
                                THEN z2ui5_cl_cci_survey=>cs_mode-edit
                                ELSE z2ui5_cl_cci_survey=>cs_mode-display ).
        has_checklist = xsdbool( survey_json IS NOT INITIAL ).
        grid_info = COND #( WHEN can_record = abap_true
                            THEN `Type the values or paste them from spreadsheet (Ctrl+V), then save.`
                            ELSE `The usage decision is made - the results are locked.` ).

        LOOP AT lt_code INTO DATA(ls_code).
          INSERT VALUE #( key  = |{ ls_code-group }/{ ls_code-code }|
                          text = |{ ls_code-code } - { ls_code-text }| ) INTO TABLE t_code.
        ENDLOOP.
        " the rejected ones are offered when a value is out
        DATA(lv_rejected) = REDUCE i( INIT n = 0 FOR ls_sum IN lt_summary NEXT n = n + ls_sum-rejected ).
        LOOP AT t_char_row TRANSPORTING NO FIELDS WHERE state = `Error`.
          lv_rejected = lv_rejected + 1.
        ENDLOOP.
        ud_code = COND #( WHEN lv_rejected > 0
                          THEN VALUE #( t_code[ 3 ]-key OPTIONAL )
                          ELSE VALUE #( t_code[ 1 ]-key OPTIONAL ) ).
        DATA(lv_stock) = ms_lot-quantity - ms_lot-sample_size.
        ud_free  = zabaputil_cl_util_util_context=>conv_number_to_string_short( lv_stock ).
        ud_stock = |In quality inspection stock: { zabaputil_cl_util_util_context=>conv_number_to_string_short( lv_stock ) } { ms_lot-unit } | &&
                   |(lot quantity without the sample)|.
        IF ms_lot-decided = abap_true.
          ud_code    = ms_lot-ud_code.
          INSERT VALUE #( key  = ms_lot-ud_code
                          text = |{ ms_lot-ud_code } - { ms_lot-ud_text }| ) INTO TABLE t_code.
          ud_free    = zabaputil_cl_util_util_context=>conv_number_to_string_short( ms_lot-free ).
          ud_blocked = zabaputil_cl_util_util_context=>conv_number_to_string_short( ms_lot-blocked ).
          ud_scrap   = zabaputil_cl_util_util_context=>conv_number_to_string_short( ms_lot-scrap ).
          ud_stock   = |Decided by { ms_lot-ud_by } on { zabaputil_cl_util_util_context=>conv_date_to_string( val    = ms_lot-ud_on
                                                                                                              format = `DD.MM.YYYY` ) }|.
        ENDIF.
        IF tab = `CERT`.
          cert_show( ).
        ENDIF.
        has_detail = abap_true.

      CATCH cx_root INTO DATA(lx_error).
        strip->set( val  = lx_error->get_text( )
                    type = `Error` ).
    ENDTRY.

  ENDMETHOD.

  METHOD results_save.

    DATA lv_error TYPE abap_bool.

    IF mt_dirty IS INITIAL.
      strip->set( `No changed values.` ).
      RETURN.
    ENDIF.

    grid_results( EXPORTING lot      = ms_lot-lot
                            samples  = t_sample
                            cells    = mt_dirty
                            fields   = mt_field
                  IMPORTING results  = DATA(lt_result)
                            messages = DATA(lt_message) ).
    IF lt_message IS INITIAL.
      TRY.
          source_get( )->results_record( EXPORTING lot       = ms_lot-lot
                                                   operation = VALUE #( mt_field[ 1 ]-operation OPTIONAL )
                                                   results   = lt_result
                                         IMPORTING messages  = lt_message
                                                   is_error  = lv_error ).
        CATCH cx_root INTO DATA(lx_error).
          lv_error = abap_true.
          lt_message = VALUE #( ( lx_error->get_text( ) ) ).
      ENDTRY.
    ELSE.
      lv_error = abap_true.
    ENDIF.

    IF lv_error = abap_false.
      detail_load( ms_lot-lot ).
    ENDIF.
    strip->set_texts( val  = lt_message
                      type = COND string( WHEN lv_error = abap_true THEN `Error` ELSE `Success` ) ).

  ENDMETHOD.

  METHOD checklist_save.

    DATA lv_error TYPE abap_bool.
    DATA lt_operation TYPE string_table.

    checklist_results( EXPORTING lot      = ms_lot-lot
                                 chars    = mt_char
                                 codes    = mt_set_code
                                 answers  = t_answer
                       IMPORTING results  = DATA(lt_result)
                                 messages = DATA(lt_message) ).
    IF lt_message IS INITIAL AND lt_result IS INITIAL.
      lt_message = VALUE #( ( `No answers to record.` ) ).
    ENDIF.
    IF lt_message IS NOT INITIAL.
      lv_error = abap_true.
    ENDIF.

    " one call per operation
    LOOP AT lt_result INTO DATA(ls_result).
      IF NOT line_exists( lt_operation[ table_line = ls_result-operation ] ).
        INSERT ls_result-operation INTO TABLE lt_operation.
      ENDIF.
    ENDLOOP.
    LOOP AT lt_operation INTO DATA(lv_operation).
      IF lv_error = abap_true.
        EXIT.
      ENDIF.
      TRY.
          source_get( )->results_record( EXPORTING lot       = ms_lot-lot
                                                   operation = lv_operation
                                                   results   = VALUE #( FOR ls_res IN lt_result WHERE ( operation = lv_operation ) ( ls_res ) )
                                         IMPORTING messages  = lt_message
                                                   is_error  = lv_error ).
        CATCH cx_root INTO DATA(lx_error).
          lv_error = abap_true.
          lt_message = VALUE #( ( lx_error->get_text( ) ) ).
      ENDTRY.
    ENDLOOP.

    IF lv_error = abap_false.
      detail_load( ms_lot-lot ).
      tab = `CHECK`.
    ELSE.
      " the checklist again, with its answers
      survey_done = abap_false.
    ENDIF.
    strip->set_texts( val  = lt_message
                      type = COND string( WHEN lv_error = abap_true THEN `Error` ELSE `Success` ) ).

  ENDMETHOD.

  METHOD decide.

    DATA lv_error TYPE abap_bool.
    DATA lt_message TYPE string_table.
    DATA ls_decision TYPE zcerp_if_qm_lot_source=>ty_s_decision.

    SPLIT ud_code AT `/` INTO ls_decision-group ls_decision-code.
    LOOP AT VALUE string_table( ( ud_free ) ( ud_blocked ) ( ud_scrap ) ) INTO DATA(lv_text).
      IF lv_text IS NOT INITIAL AND zabaputil_cl_util_util_context=>check_is_number_text( lv_text ) = abap_false.
        INSERT |{ lv_text } is not a quantity.| INTO TABLE lt_message.
      ENDIF.
    ENDLOOP.
    IF lt_message IS INITIAL.
      ls_decision-free    = zabaputil_cl_util_util_context=>conv_string_to_number( ud_free ).
      ls_decision-blocked = zabaputil_cl_util_util_context=>conv_string_to_number( ud_blocked ).
      ls_decision-scrap   = zabaputil_cl_util_util_context=>conv_string_to_number( ud_scrap ).
      TRY.
          source_get( )->decide( EXPORTING lot      = ms_lot-lot
                                           decision = ls_decision
                                 IMPORTING messages = lt_message
                                           is_error = lv_error ).
        CATCH cx_root INTO DATA(lx_error).
          lv_error = abap_true.
          lt_message = VALUE #( ( lx_error->get_text( ) ) ).
      ENDTRY.
    ELSE.
      lv_error = abap_true.
    ENDIF.

    IF lv_error = abap_false.
      DATA(lv_lot) = ms_lot-lot.
      IF t_row IS NOT INITIAL.
        lots_load( ).
      ENDIF.
      detail_load( lv_lot ).
    ENDIF.
    strip->set_texts( val  = lt_message
                      type = COND string( WHEN lv_error = abap_true THEN `Error` ELSE `Success` ) ).

  ENDMETHOD.

  METHOD cert_show.

    IF ms_lot IS INITIAL OR cert_value IS NOT INITIAL.
      RETURN.
    ENDIF.

    TRY.
        source_get( )->results_read( EXPORTING lots     = VALUE #( ( ms_lot-lot ) )
                                     IMPORTING chars    = DATA(lt_char)
                                               results  = DATA(lt_result) ).
        " the certificate lists the measured characteristics
        DELETE lt_char WHERE coded = abap_true.
        DATA(lo_cert) = cert_fill( lot     = ms_lot
                                   summary = zcerp_cl_qm_spc=>summary( lot     = ms_lot-lot
                                                                       chars   = lt_char
                                                                       results = lt_result )
                                   today   = zabaputil_cl_util_util_context=>time_get_utc_now( )-date ).
        cert_value = zabaputil_cl_util_util_context=>conv_encode_x_base64( zabapdoc_cl_adoc_pdf_form=>print( lo_cert ) ).
        cert_name  = |certificate-{ ms_lot-lot }.pdf|.
      CATCH cx_root INTO DATA(lx_error).
        strip->set( val  = lx_error->get_text( )
                    type = `Error` ).
    ENDTRY.

  ENDMETHOD.

  METHOD rows_map.

    LOOP AT lots INTO DATA(ls_lot).
      INSERT VALUE #( lot      = ls_lot-lot
                      material = VALUE #( title = ls_lot-material
                                          text  = ls_lot-description )
                      batch    = ls_lot-batch
                      origin   = SWITCH #( ls_lot-origin
                                           WHEN `01` THEN `Goods receipt`
                                           WHEN `04` THEN `Production`
                                           WHEN `05` THEN `Other`
                                           ELSE ls_lot-origin )
                      quantity = zabaputil_cl_util_util_context=>conv_number_to_string_short( ls_lot-quantity )
                      unit     = ls_lot-unit
                      created  = COND #( WHEN ls_lot-created_on IS NOT INITIAL
                                         THEN zabaputil_cl_util_util_context=>conv_date_to_string( val    = ls_lot-created_on
                                                                                                   format = `DD.MM.YYYY` ) )
                      status   = COND #( WHEN ls_lot-decided = abap_false
                                         THEN VALUE #( text = `open` state = `Warning` )
                                         WHEN ls_lot-ud_valuation = zcerp_if_qm_lot_source=>c_valuation-rejected
                                         THEN VALUE #( text = `rejected` state = `Error` )
                                         ELSE VALUE #( text = `decided` state = `Success` ) ) ) INTO TABLE result.
    ENDLOOP.

  ENDMETHOD.

  METHOD grid_build.

    DATA lv_rows  TYPE i.
    DATA ls_row   TYPE ty_s_sample.
    FIELD-SYMBOLS <lv_value> TYPE any.

    CLEAR: columns, samples, fields.

    INSERT VALUE #( field    = `SAMPLE`
                    title    = `Sample`
                    type     = z2ui5_cl_cci_data_grid=>cs_type-integer
                    width    = `80`
                    frozen   = abap_true
                    align    = `center` ) INTO TABLE columns.

    LOOP AT chars INTO DATA(ls_char) WHERE lot = lot AND coded = abap_false.
      IF lines( fields ) >= c_max_chars.
        EXIT.
      ENDIF.
      DATA(lv_field) = |V{ lines( fields ) + 1 }|.
      INSERT VALUE #( field     = lv_field
                      char      = ls_char-char
                      operation = ls_char-operation ) INTO TABLE fields.
      INSERT VALUE #( field    = lv_field
                      title    = |{ ls_char-text } ({ ls_char-unit })|
                      type     = z2ui5_cl_cci_data_grid=>cs_type-number
                      editable = editable
                      decimals = ls_char-decimals
                      min_width = `150`
                      calc     = z2ui5_cl_cci_data_grid=>cs_calc-avg ) INTO TABLE columns.
      lv_rows = nmax( val1 = lv_rows
                      val2 = ls_char-sample_size ).
    ENDLOOP.
    LOOP AT results INTO DATA(ls_result) WHERE lot = lot.
      lv_rows = nmax( val1 = lv_rows
                      val2 = ls_result-sample ).
    ENDLOOP.

    DO lv_rows TIMES.
      CLEAR ls_row.
      ls_row-sample = sy-index.
      LOOP AT fields INTO DATA(ls_field).
        READ TABLE results INTO ls_result WITH KEY lot = lot char = ls_field-char sample = ls_row-sample.
        IF sy-subrc = 0.
          ASSIGN COMPONENT ls_field-field OF STRUCTURE ls_row TO <lv_value>.
          IF sy-subrc = 0.
            <lv_value> = zabaputil_cl_util_util_context=>conv_number_to_string( ls_result-value ).
          ENDIF.
        ENDIF.
      ENDLOOP.
      INSERT ls_row INTO TABLE samples.
    ENDDO.

  ENDMETHOD.

  METHOD grid_results.

    FIELD-SYMBOLS <lv_value> TYPE any.

    CLEAR: results, messages.

    LOOP AT cells INTO DATA(ls_cell).
      READ TABLE samples INTO DATA(ls_sample) INDEX ls_cell-row.
      IF sy-subrc <> 0.
        CONTINUE.
      ENDIF.
      READ TABLE fields INTO DATA(ls_field) WITH KEY field = to_upper( ls_cell-field ).
      IF sy-subrc <> 0.
        CONTINUE.
      ENDIF.
      ASSIGN COMPONENT ls_field-field OF STRUCTURE ls_sample TO <lv_value>.
      IF sy-subrc <> 0.
        CONTINUE.
      ENDIF.
      DATA(lv_text) = condense( CONV string( <lv_value> ) ).
      IF lv_text IS INITIAL.
        " emptied: nothing to record
        CONTINUE.
      ENDIF.
      IF zabaputil_cl_util_util_context=>check_is_number_text( lv_text ) = abap_false.
        INSERT |Sample { ls_sample-sample }: { lv_text } is not a number.| INTO TABLE messages.
        CONTINUE.
      ENDIF.
      INSERT VALUE #( lot       = lot
                      operation = ls_field-operation
                      char      = ls_field-char
                      sample    = ls_sample-sample
                      value     = zabaputil_cl_util_util_context=>conv_string_to_number( lv_text ) ) INTO TABLE results.
    ENDLOOP.

    IF messages IS NOT INITIAL.
      CLEAR results.
    ENDIF.

  ENDMETHOD.

  METHOD checklist_json.

    DATA ls_survey TYPE ty_s_survey.

    LOOP AT chars INTO DATA(ls_char) WHERE lot = lot AND coded = abap_true.
      INSERT VALUE #( type        = `radiogroup`
                      name        = |C{ ls_char-char }|
                      title       = ls_char-text
                      is_required = abap_true
                      choices     = VALUE #( FOR ls_code IN codes
                                             WHERE ( selected_set = ls_char-selected_set AND set_plant = ls_char-set_plant )
                                             ( value = |{ ls_code-group }/{ ls_code-code }|
                                               text  = ls_code-text ) ) ) INTO TABLE ls_survey-elements.
    ENDLOOP.
    IF ls_survey-elements IS INITIAL.
      RETURN.
    ENDIF.
    ls_survey-show_question_numbers = `off`.
    ls_survey-complete_text         = `Save checklist`.
    ls_survey-show_completed_page   = abap_false.

    TRY.
        DATA(li_json) = zabaputil_cl_util_ajs=>new( iv_keep_item_order = abap_true ).
        li_json->set( iv_path = `/`
                      iv_val  = ls_survey ).
        DATA(li_camel) = zabaputil_cl_util_ajs=>create_from( ii_source_json = li_json
                                                             ii_mapper      = zabaputil_cl_util_ajs_map=>create_to_camel_case( ) ).
        result = li_camel->stringify( ).
      CATCH cx_root.
        CLEAR result.
    ENDTRY.

  ENDMETHOD.

  METHOD checklist_data.

    TRY.
        DATA(li_json) = zabaputil_cl_util_ajs=>new( iv_keep_item_order = abap_true ).
        LOOP AT chars INTO DATA(ls_char) WHERE lot = lot AND coded = abap_true.
          READ TABLE results INTO DATA(ls_result) WITH KEY lot = lot char = ls_char-char.
          IF sy-subrc = 0 AND ls_result-code IS NOT INITIAL.
            li_json->set( iv_path = |/C{ ls_char-char }|
                          iv_val  = |{ ls_result-code_group }/{ ls_result-code }| ).
          ENDIF.
        ENDLOOP.
        result = li_json->stringify( ).
      CATCH cx_root.
        CLEAR result.
    ENDTRY.

  ENDMETHOD.

  METHOD checklist_results.

    DATA lv_group TYPE string.
    DATA lv_code  TYPE string.

    CLEAR: results, messages.

    LOOP AT chars INTO DATA(ls_char) WHERE lot = lot AND coded = abap_true.
      READ TABLE answers INTO DATA(ls_answer) WITH KEY name = |C{ ls_char-char }|.
      IF sy-subrc <> 0.
        CONTINUE.
      ENDIF.
      DATA(lv_value) = condense( replace( val  = ls_answer-value
                                          sub  = `"`
                                          with = ``
                                          occ  = 0 ) ).
      IF lv_value IS INITIAL.
        CONTINUE.
      ENDIF.
      SPLIT lv_value AT `/` INTO lv_group lv_code.
      IF NOT line_exists( codes[ selected_set = ls_char-selected_set set_plant = ls_char-set_plant
                                 group = lv_group code = lv_code ] ).
        INSERT |{ ls_char-text }: { lv_value } is no code of the selected set { ls_char-selected_set }.| INTO TABLE messages.
        CONTINUE.
      ENDIF.
      INSERT VALUE #( lot        = lot
                      operation  = ls_char-operation
                      char       = ls_char-char
                      sample     = 1
                      code_group = lv_group
                      code       = lv_code ) INTO TABLE results.
    ENDLOOP.

    IF messages IS NOT INITIAL.
      CLEAR results.
    ENDIF.

  ENDMETHOD.

  METHOD coded_rows.

    LOOP AT chars INTO DATA(ls_char) WHERE lot = lot AND coded = abap_true.
      READ TABLE results INTO DATA(ls_result) WITH KEY lot = lot char = ls_char-char.
      IF sy-subrc <> 0 OR ls_result-code IS INITIAL.
        INSERT VALUE #( text   = ls_char-text
                        count  = |0 / 1|
                        status = `not inspected`
                        state  = `Warning` ) INTO TABLE result.
        CONTINUE.
      ENDIF.
      DATA(ls_code) = VALUE #( codes[ selected_set = ls_char-selected_set set_plant = ls_char-set_plant
                                      group = ls_result-code_group code = ls_result-code ] OPTIONAL ).
      INSERT VALUE #( text   = ls_char-text
                      count  = |1 / 1|
                      status = COND #( WHEN ls_code-text IS NOT INITIAL THEN ls_code-text ELSE ls_result-code )
                      state  = COND #( WHEN ls_result-valuation = zcerp_if_qm_lot_source=>c_valuation-rejected
                                       THEN `Error` ELSE `Success` ) ) INTO TABLE result.
    ENDLOOP.

  ENDMETHOD.

  METHOD char_rows.

    LOOP AT summary INTO DATA(ls_sum).
      INSERT VALUE #( text      = |{ ls_sum-text } ({ ls_sum-unit })|
                      target    = value_text( val      = ls_sum-target
                                              decimals = ls_sum-decimals )
                      tolerance = |{ value_text( val      = ls_sum-lower
                                                 decimals = ls_sum-decimals ) } - { value_text( val      = ls_sum-upper
                                                                                                decimals = ls_sum-decimals ) }|
                      count     = |{ ls_sum-count } / { ls_sum-planned }|
                      mean      = COND #( WHEN ls_sum-count > 0
                                          THEN value_text( val      = ls_sum-mean
                                                           decimals = ls_sum-decimals + 1 ) )
                      range     = COND #( WHEN ls_sum-count > 0
                                          THEN |{ value_text( val      = ls_sum-minimum
                                                              decimals = ls_sum-decimals ) } - { value_text( val      = ls_sum-maximum
                                                                                                             decimals = ls_sum-decimals ) }| )
                      status    = COND #( WHEN ls_sum-rejected > 0 THEN |{ ls_sum-rejected } outside the tolerance|
                                          WHEN ls_sum-count = 0 THEN `not measured`
                                          WHEN ls_sum-count < ls_sum-planned THEN `incomplete`
                                          ELSE `OK` )
                      state     = COND #( WHEN ls_sum-rejected > 0 THEN `Error`
                                          WHEN ls_sum-count < ls_sum-planned THEN `Warning`
                                          ELSE `Success` ) ) INTO TABLE result.
    ENDLOOP.

  ENDMETHOD.

  METHOD cert_fill.

    result = NEW #( ).
    result->lot         = lot-lot.
    result->plant       = lot-plant.
    result->material    = lot-material.
    result->description = lot-description.
    result->batch       = lot-batch.
    result->quantity    = |{ zabaputil_cl_util_util_context=>conv_number_to_string_short( lot-quantity ) } { lot-unit }|.
    result->reference   = lot-reference.
    result->created_on  = COND #( WHEN lot-created_on IS NOT INITIAL
                                  THEN zabaputil_cl_util_util_context=>conv_date_to_string( val    = lot-created_on
                                                                                            format = `DD.MM.YYYY` ) ).
    result->printed_on  = zabaputil_cl_util_util_context=>conv_date_to_string( val    = today
                                                                               format = `DD.MM.YYYY` ).
    IF lot-decided = abap_true.
      result->decision   = |{ lot-ud_code } - { lot-ud_text }|.
      result->decided_by = |{ lot-ud_by }, { zabaputil_cl_util_util_context=>conv_date_to_string( val    = lot-ud_on
                                                                                                  format = `DD.MM.YYYY` ) }|.
    ELSE.
      result->decision    = `not made yet`.
      result->provisional = `Provisional - the usage decision is still pending.`.
    ENDIF.

    LOOP AT summary INTO DATA(ls_sum).
      INSERT VALUE #( char      = ls_sum-char
                      text      = ls_sum-text
                      target    = value_text( val      = ls_sum-target
                                              decimals = ls_sum-decimals )
                      tolerance = |{ value_text( val      = ls_sum-lower
                                                 decimals = ls_sum-decimals ) } - { value_text( val      = ls_sum-upper
                                                                                                decimals = ls_sum-decimals ) }|
                      count     = |{ ls_sum-count }|
                      mean      = COND #( WHEN ls_sum-count > 0
                                          THEN value_text( val      = ls_sum-mean
                                                           decimals = ls_sum-decimals + 1 ) )
                      range     = COND #( WHEN ls_sum-count > 0
                                          THEN |{ value_text( val      = ls_sum-minimum
                                                              decimals = ls_sum-decimals ) } - { value_text( val      = ls_sum-maximum
                                                                                                             decimals = ls_sum-decimals ) }| )
                      unit      = ls_sum-unit
                      valuation = COND #( WHEN ls_sum-count = 0 THEN `not inspected`
                                          WHEN ls_sum-rejected > 0 THEN `not OK`
                                          ELSE `OK` ) ) INTO TABLE result->t_chars.
    ENDLOOP.

  ENDMETHOD.

  METHOD value_text.

    result = zabaputil_cl_util_util_context=>conv_number_to_string( val         = val
                                                                    decimals    = decimals
                                                                    sep_decimal = ',' ).

  ENDMETHOD.

ENDCLASS.
