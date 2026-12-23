"! <p class="shorttext synchronized" lang="en">Physical inventory documents - the app</p>
"!
"! Start with: <em>?app_start=zcerp_cl_im_pid_app</em>
"! (with <em>&source=demo</em> for the sample documents, without a system,
"! and <em>&plant=...&location=...</em> to start with them)
"!
"! Create physical inventory documents and post their differences, like
"! MI01 and MI07: the documents of a plant and storage location by status
"! (open, in counting, counted, posted). A tap shows the items of a
"! document with book quantity, count, difference and its value in a grid
"! (z2ui5_cl_cci_data_grid) and the way from the book value to the counted
"! value as a waterfall (z2ui5_cl_cci_chartjs); "Post differences" posts
"! the counted items after a confirmation. The tab "Create" lists the
"! stock of a storage location in a grid with check boxes - the rows ticked
"! become the items of a new document. The count itself is the app
"! "Count physical inventory" (zcerp_cl_im_cnt_app). The screen and the code are English.
"!
"! The data come from a <em>zcerp_if_im_pid_source</em>:
"! zcerp_cl_im_pid_source_live, which reads and posts through business-api.
"! With <em>source=demo</em> business-api answers with its mock - the
"! documents of plant 1000, the counted one of storage location 0002
"! opened.
CLASS zcerp_cl_im_pid_app DEFINITION
  INHERITING FROM zcerp_cl_99_app
  PUBLIC
  FINAL
  CREATE PUBLIC.

  PUBLIC SECTION.

    " ONLY bound data here - PUBLIC attributes are serialized every roundtrip
    TYPES ty_quantity TYPE zcerp_if_im_pid_source=>ty_quantity.
    TYPES ty_amount TYPE p LENGTH 15 DECIMALS 2.
    TYPES:
      "! A row of the list of documents
      BEGIN OF ty_s_doc_row,
        document  TYPE string,
        year      TYPE string,
        place     TYPE string,
        planned   TYPE string,
        reference TYPE string,
        progress  TYPE string,
        " its state is None, Information, Warning or Success
        status    TYPE z2ui5_cl_utk_layo_builder=>ty_s_cell_objstatus,
      END OF ty_s_doc_row,
      "! A row of the items of a document
      BEGIN OF ty_s_item_row,
        item        TYPE string,
        material    TYPE string,
        description TYPE string,
        batch       TYPE string,
        book        TYPE ty_quantity,
        counted_qty TYPE ty_quantity,
        difference  TYPE ty_quantity,
        unit        TYPE string,
        price       TYPE ty_amount,
        value       TYPE ty_amount,
        status      TYPE string,
      END OF ty_s_item_row,
      "! A row of the stock a document is created for
      BEGIN OF ty_s_stock_row,
        selected     TYPE abap_bool,
        material     TYPE string,
        description  TYPE string,
        batch        TYPE string,
        unrestricted TYPE ty_quantity,
        inspection   TYPE ty_quantity,
        blocked      TYPE ty_quantity,
        unit         TYPE string,
      END OF ty_s_stock_row,
      "! The values of a document
      BEGIN OF ty_s_total,
        book       TYPE ty_amount,
        counted    TYPE ty_amount,
        difference TYPE ty_amount,
        currency   TYPE string,
        " counted items whose difference is not posted
        to_post    TYPE i,
      END OF ty_s_total,
      BEGIN OF ty_s_key,
        key  TYPE string,
        text TYPE string,
      END OF ty_s_key.
    TYPES ty_t_doc_row TYPE STANDARD TABLE OF ty_s_doc_row WITH EMPTY KEY.
    TYPES ty_t_item_row TYPE STANDARD TABLE OF ty_s_item_row WITH EMPTY KEY.
    TYPES ty_t_stock_row TYPE STANDARD TABLE OF ty_s_stock_row WITH EMPTY KEY.
    TYPES ty_t_key TYPE STANDARD TABLE OF ty_s_key WITH EMPTY KEY.

    " DOCS or NEW
    DATA tab TYPE string VALUE `DOCS`.

    " the filter: plant and storage location as select-options, the status
    DATA selection TYPE REF TO z2ui5_cl_utk_var_filter.
    DATA status    TYPE string.
    DATA t_status TYPE ty_t_key.

    " the list
    DATA t_doc_row   TYPE ty_t_doc_row.
    DATA doc_layout  TYPE REF TO z2ui5_cl_utk_layo_manager.
    DATA list_title  TYPE string.

    " the document tapped
    DATA has_detail    TYPE abap_bool.
    DATA detail_title  TYPE string.
    DATA detail_text   TYPE string.
    DATA detail_status TYPE string.
    DATA detail_state  TYPE string VALUE `None`.
    DATA kpi_book      TYPE string.
    DATA kpi_counted   TYPE string.
    DATA kpi_diff      TYPE string.
    DATA kpi_diff_state TYPE string VALUE `None`.
    DATA t_item_column TYPE z2ui5_cl_cci_data_grid=>ty_t_column.
    DATA t_item_row    TYPE ty_t_item_row.
    DATA s_waterfall   TYPE z2ui5_cl_cci_chartjs=>ty_chart.
    DATA can_post      TYPE abap_bool.

    " a new document
    DATA new_plant     TYPE string.
    DATA new_location  TYPE string.
    " yyyyMMdd - the format of the DatePicker
    DATA new_planned   TYPE string.
    DATA new_reference TYPE string.
    DATA new_block     TYPE abap_bool.
    DATA t_stock_column TYPE z2ui5_cl_cci_data_grid=>ty_t_column.
    DATA t_stock_row   TYPE ty_t_stock_row.
    DATA t_stock_change TYPE z2ui5_cl_cci_data_grid=>ty_t_change.
    DATA stock_info    TYPE string.

    "! The rows of the list
    CLASS-METHODS doc_rows
      IMPORTING
        documents     TYPE zcerp_if_im_pid_source=>ty_t_document
      RETURNING
        VALUE(result) TYPE ty_t_doc_row.

    "! The rows of the items: difference and its value where counted
    CLASS-METHODS item_rows
      IMPORTING
        items         TYPE zcerp_if_im_pid_source=>ty_t_item
      RETURNING
        VALUE(result) TYPE ty_t_item_row.

    "! The values of a document - of the counted items
    CLASS-METHODS totals
      IMPORTING
        items         TYPE zcerp_if_im_pid_source=>ty_t_item
      RETURNING
        VALUE(result) TYPE ty_s_total.

    "! From the book value to the counted value, one step per item that
    "! differs
    CLASS-METHODS chart_waterfall
      IMPORTING
        items         TYPE zcerp_if_im_pid_source=>ty_t_item
      RETURNING
        VALUE(result) TYPE z2ui5_cl_cci_chartjs=>ty_chart.

    "! The items of a new document: every material and batch ticked, once
    CLASS-METHODS new_items
      IMPORTING
        rows          TYPE ty_t_stock_row
      RETURNING
        VALUE(result) TYPE zcerp_if_im_pid_source=>ty_t_new_item.

  PROTECTED SECTION.
    METHODS app_main REDEFINITION.
    DATA client      TYPE REF TO z2ui5_if_client.
    DATA source      TYPE REF TO zcerp_if_im_pid_source.
    DATA mt_document TYPE zcerp_if_im_pid_source=>ty_t_document.
    DATA ms_document TYPE zcerp_if_im_pid_source=>ty_s_document.

    METHODS view_display.
    METHODS view_docs
      IMPORTING
        tabs TYPE REF TO z2ui5_cl_ui5_view_builder.
    METHODS view_new
      IMPORTING
        tabs TYPE REF TO z2ui5_cl_ui5_view_builder.
    METHODS on_event.
    METHODS layouts_init.
    METHODS documents_load.
    METHODS detail_load
      IMPORTING
        document TYPE string
        year     TYPE string.
    METHODS stock_load.
    METHODS create.
    METHODS post.
    METHODS source_get
      RETURNING
        VALUE(result) TYPE REF TO zcerp_if_im_pid_source.

  PRIVATE SECTION.
ENDCLASS.


CLASS zcerp_cl_im_pid_app IMPLEMENTATION.

  METHOD app_main.

    me->client = client.

    IF client->check_on_init( ).
      layouts_init( ).
      DATA(lv_plant)    = to_upper( client->get_start_param( `plant` ) ).
      DATA(lv_location) = to_upper( client->get_start_param( `location` ) ).
      IF lv_plant IS INITIAL.
        lv_plant = user_default( `WRK` ).
      ENDIF.
      selection = z2ui5_cl_utk_var_filter=>factory_by_fields(
          fields = VALUE #( ( name = `PLANT`    label = `Plant` )
                            ( name = `LOCATION` label = `Storage location` ) )
          langu  = `E`
          app    = zabaputil_cl_util_util_context=>rtti_get_classname_by_ref( me ) ).
      selection->set_value( name  = `PLANT`
                            val   = lv_plant
                            upper = abap_true ).
      selection->set_value( name  = `LOCATION`
                            val   = lv_location
                            upper = abap_true ).
      new_plant    = lv_plant.
      new_location = COND #( WHEN lv_location IS NOT INITIAL THEN lv_location ELSE user_default( `LAG` ) ).
      new_planned  = zabaputil_cl_util_util_context=>time_get_utc_now( )-date.
      t_status = VALUE #( ( key = ``                                         text = `All` )
                          ( key = zcerp_if_im_pid_source=>cs_status-open     text = `Open` )
                          ( key = zcerp_if_im_pid_source=>cs_status-counting text = `In counting` )
                          ( key = zcerp_if_im_pid_source=>cs_status-counted  text = `Counted` )
                          ( key = zcerp_if_im_pid_source=>cs_status-posted   text = `Posted` ) ).
      DATA(lv_number) = z2ui5_cl_cci_data_grid=>cs_type-number.
      DATA(lv_sum)    = z2ui5_cl_cci_data_grid=>cs_calc-sum.
      t_item_column = VALUE #(
        ( field = `ITEM`        title = `Item`        width = `60` align = `right` )
        ( field = `MATERIAL`    title = `Material`    width = `100` frozen = abap_true )
        ( field = `DESCRIPTION` title = `Short text`  min_width = `160` )
        ( field = `BATCH`       title = `Batch`       width = `100` )
        ( field = `BOOK`        title = `Book qty`    type = lv_number width = `110` decimals = 3 )
        ( field = `COUNTED_QTY` title = `Count qty`   type = lv_number width = `110` decimals = 3 )
        ( field = `DIFFERENCE`  title = `Difference`  type = lv_number width = `100` decimals = 3 )
        ( field = `UNIT`        title = `Unit`        width = `70` )
        ( field = `PRICE`       title = `Price`       type = lv_number width = `90` decimals = 2 )
        ( field = `VALUE`       title = `Diff. value` type = lv_number width = `120` decimals = 2 calc = lv_sum )
        ( field = `STATUS`      title = `Status`      min_width = `150` ) ).
      t_stock_column = VALUE #(
        ( field = `MATERIAL`     title = `Material` width = `100` frozen = abap_true )
        ( field = `DESCRIPTION`  title = `Short text` min_width = `180` )
        ( field = `BATCH`        title = `Batch`    width = `100` )
        ( field = `UNRESTRICTED` title = `Unrestricted` type = lv_number width = `100` decimals = 3 )
        ( field = `INSPECTION`   title = `Quality`  type = lv_number width = `100` decimals = 3 )
        ( field = `BLOCKED`      title = `Blocked`  type = lv_number width = `100` decimals = 3 )
        ( field = `UNIT`         title = `Unit`     width = `70` ) ).
      IF lv_plant IS NOT INITIAL.
        documents_load( ).
        " the document that is ready for its differences first
        DATA(ls_open) = VALUE #( mt_document[ status = zcerp_if_im_pid_source=>cs_status-counted ]
                                 DEFAULT VALUE #( mt_document[ 1 ] OPTIONAL ) ).
        IF ls_open IS NOT INITIAL.
          detail_load( document = ls_open-document
                       year     = ls_open-year ).
        ENDIF.
      ELSE.
        strip->set( `Enter a plant and search.` ).
      ENDIF.
      view_display( ).
    ELSEIF client->check_on_event( z2ui5_cl_utk_pop_confirm=>cs_event-confirmed ).
      post( ).
      view_display( ).
    ELSEIF client->check_on_navigated( ).
      " back from the dialog of a select-option or a popup - the layout
      " popup of the documents among them
      IF selection->main( client ) = abap_false.
        z2ui5_cl_utk_layo_pop=>take_over( client = client layout = doc_layout ).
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

    DATA(box) = zcerp_cl_99_showcase=>workspace( page = page app = `ZCERP_CL_IM_PID_APP`
        title = `Create and post inventory document` ).

    strip->set_output( client = client
                       view   = box ).

    DATA(tabs) = box->ele( `IconTabBar`
        )->a( n = `selectedKey`         v = client->_bind( tab )
        )->a( n = `select`              v = client->_event( `TAB` )
        )->a( n = `expandable`          v = `false`
        )->a( n = `applyContentPadding` v = `false`
        )->ele( `items` ).

    view_docs( tabs ).
    view_new( tabs ).

    client->view_display( view->stringify( ) ).

  ENDMETHOD.

  METHOD view_docs.

    DATA(docs) = tabs->ele( `IconTabFilter`
        )->a( n = `key`  v = `DOCS`
        )->a( n = `text` v = `Inventory documents`
        )->a( n = `icon` v = `sap-icon://list` ).

    selection->set_output( client = client
                           view   = docs ).

    docs->ele( `HBox`
        )->a( n = `alignItems` v = `End`
        )->a( n = `wrap`       v = `Wrap`
        )->a( n = `class`      v = `sapUiSmallMarginTop`
        )->ele( `VBox`
            )->a( n = `class` v = `sapUiSmallMarginEnd`
            )->tag( `Label`
                )->a( n = `text`     v = `Status`
                )->a( n = `labelFor` v = `status`
            )->ele( `Select`
                )->a( n = `id`          v = `status`
                )->a( n = `selectedKey` v = client->_bind( status )
                )->a( n = `items`       v = client->_bind( t_status )
                )->a( n = `change`      v = client->_event( `SEARCH` )
                )->a( n = `width`       v = `10rem`
                )->tag( n = `Item` ns = `core`
                    )->a( n = `key`  v = `{KEY}`
                    )->a( n = `text` v = `{TEXT}`
            )->end(
        )->end(
        )->tag( `Button`
            )->a( n = `text`  v = `Search`
            )->a( n = `icon`  v = `sap-icon://search`
            )->a( n = `type`  v = `Emphasized`
            )->a( n = `press` v = client->_event( `SEARCH` ) ).

    " a press on a row opens the document - its number and year
    z2ui5_cl_utk_layo_builder=>xml_build_table(
        i_data          = REF #( t_doc_row )
        i_no_data_text  = `No inventory documents`
        i_xml           = docs->ele( `VBox`
                              )->a( n = `class` v = `sapUiSmallMarginTop` )
        i_client        = client
        i_layout        = doc_layout
        i_headertext    = client->_bind( list_title )
        i_col_sort      = abap_true
        i_col_type      = `Navigation`
        i_col_bind_to   = `DOCUMENT`
        i_t_col_bind_to = VALUE #( ( `YEAR` ) ) ).

    DATA(detail) = docs->ele( `VBox`
        )->a( n = `visible` v = client->_bind( has_detail )
        )->a( n = `class`   v = `sapUiMediumMarginTop` ).

    detail->ele( `HBox`
        )->a( n = `alignItems`     v = `Center`
        )->a( n = `justifyContent` v = `SpaceBetween`
        )->a( n = `wrap`           v = `Wrap`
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
            )->a( n = `text`    v = `Post differences`
            )->a( n = `icon`    v = `sap-icon://accounting-document-verification`
            )->a( n = `type`    v = `Emphasized`
            )->a( n = `enabled` v = client->_bind( can_post )
            )->a( n = `press`   v = client->_event( `POST` ) ).

    detail->ele( `HBox`
        )->a( n = `wrap`  v = `Wrap`
        )->a( n = `class` v = `sapUiSmallMarginTopBottom`
        )->ele( `VBox`
            )->a( n = `class` v = `sapUiMediumMarginEnd`
            )->tag( `Label`
                )->a( n = `text` v = `Book value of the counted items`
            )->tag( `ObjectNumber`
                )->a( n = `number` v = client->_bind( kpi_book )
        )->end(
        )->ele( `VBox`
            )->a( n = `class` v = `sapUiMediumMarginEnd`
            )->tag( `Label`
                )->a( n = `text` v = `Count value`
            )->tag( `ObjectNumber`
                )->a( n = `number` v = client->_bind( kpi_counted )
        )->end(
        )->ele( `VBox`
            )->tag( `Label`
                )->a( n = `text` v = `Difference value`
            )->tag( `ObjectNumber`
                )->a( n = `number` v = client->_bind( kpi_diff )
                )->a( n = `state`  v = client->_bind( kpi_diff_state ) ).

    z2ui5_cl_cci_data_grid=>render(
        view     = detail
        columns  = client->_bind( t_item_column )
        rows     = client->_bind( t_item_row )
        editable = `false`
        language = `en`
        height   = `auto` ).

    z2ui5_cl_cci_chartjs=>render(
        view   = detail->ele( `VBox`
                     )->a( n = `class` v = `sapUiSmallMarginTop`
                     )->tag( `Title`
                         )->a( n = `text`  v = `From book value to count value`
                         )->a( n = `level` v = `H4` )
        config = client->_bind( val          = s_waterfall
                                omit_initial = abap_true )
        width  = `720px`
        height = `300px` ).

  ENDMETHOD.

  METHOD view_new.

    DATA(new) = tabs->ele( `IconTabFilter`
        )->a( n = `key`  v = `NEW`
        )->a( n = `text` v = `Create`
        )->a( n = `icon` v = `sap-icon://add-document` ).

    new->ele( `HBox`
        )->a( n = `alignItems` v = `End`
        )->a( n = `wrap`       v = `Wrap`
        )->a( n = `class`      v = `sapUiSmallMarginTop`
        )->ele( `VBox`
            )->a( n = `class` v = `sapUiSmallMarginEnd`
            )->tag( `Label`
                )->a( n = `text`     v = `Plant`
                )->a( n = `labelFor` v = `newPlant`
            )->tag( `Input`
                )->a( n = `id`    v = `newPlant`
                )->a( n = `value` v = client->_bind( new_plant )
                )->a( n = `width` v = `6rem`
        )->end(
        )->ele( `VBox`
            )->a( n = `class` v = `sapUiSmallMarginEnd`
            )->tag( `Label`
                )->a( n = `text`     v = `Storage location`
                )->a( n = `labelFor` v = `newLocation`
            )->tag( `Input`
                )->a( n = `id`    v = `newLocation`
                )->a( n = `value` v = client->_bind( new_location )
                )->a( n = `width` v = `6rem`
        )->end(
        )->tag( `Button`
            )->a( n = `text`  v = `Load stock`
            )->a( n = `icon`  v = `sap-icon://download`
            )->a( n = `press` v = client->_event( `STOCK` )
            )->a( n = `class` v = `sapUiSmallMarginEnd`
        )->ele( `VBox`
            )->a( n = `class` v = `sapUiSmallMarginEnd`
            )->tag( `Label`
                )->a( n = `text`     v = `Planned count date`
                )->a( n = `labelFor` v = `newPlanned`
            )->tag( `DatePicker`
                )->a( n = `id`            v = `newPlanned`
                )->a( n = `value`         v = client->_bind( new_planned )
                )->a( n = `valueFormat`   v = `yyyyMMdd`
                )->a( n = `displayFormat` v = `dd.MM.yyyy`
                )->a( n = `width`         v = `9rem`
        )->end(
        )->ele( `VBox`
            )->a( n = `class` v = `sapUiSmallMarginEnd`
            )->tag( `Label`
                )->a( n = `text`     v = `Reference`
                )->a( n = `labelFor` v = `newReference`
            )->tag( `Input`
                )->a( n = `id`        v = `newReference`
                )->a( n = `value`     v = client->_bind( new_reference )
                )->a( n = `maxLength` v = `16`
                )->a( n = `width`     v = `10rem`
        )->end(
        )->tag( `CheckBox`
            )->a( n = `text`     v = `Posting block`
            )->a( n = `selected` v = client->_bind( new_block )
            )->a( n = `class`    v = `sapUiSmallMarginEnd`
        )->tag( `Button`
            )->a( n = `text`  v = `Create inventory document`
            )->a( n = `icon`  v = `sap-icon://save`
            )->a( n = `type`  v = `Emphasized`
            )->a( n = `press` v = client->_event( `CREATE` ) ).

    new->tag( `Text`
        )->a( n = `text`  v = client->_bind( stock_info )
        )->a( n = `class` v = `sapUiSmallMarginTopBottom` ).

    z2ui5_cl_cci_data_grid=>render(
        view          = new
        columns       = client->_bind( t_stock_column )
        rows          = client->_bind( t_stock_row )
        changes       = client->_bind( t_stock_change )
        selectionmode = z2ui5_cl_cci_data_grid=>cs_selection_mode-multi
        selectedfield = `SELECTED`
        editable      = `false`
        language      = `en`
        height        = `420px` ).

  ENDMETHOD.

  METHOD layouts_init.

    doc_layout = z2ui5_cl_utk_layo_manager=>factory(
        data     = REF #( t_doc_row )
        control  = z2ui5_cl_utk_layo_manager=>m_table
        handle01 = zabaputil_cl_util_util_context=>rtti_get_classname_by_ref( me )
        handle02 = `DOCUMENTS`
        t_column = VALUE #( ( fname = `DOCUMENT`  text = `Inventory document` )
                            ( fname = `YEAR`      text = `Year` )
                            ( fname = `PLACE`     text = `Plant / storage location` )
                            ( fname = `PLANNED`   text = `Planned` )
                            ( fname = `REFERENCE` text = `Reference` )
                            ( fname = `PROGRESS`  text = `Counted` )
                            ( fname = `STATUS`    text = `Status` ) ) ).

  ENDMETHOD.

  METHOD on_event.

    CASE client->get_event( ).
      WHEN `SEARCH`.
        CLEAR has_detail.
        documents_load( ).
        view_display( ).
      WHEN `ROW_SELECT`.
        strip->clear( ).
        detail_load( document = client->get_event_arg( )
                     year     = client->get_event_arg( 2 ) ).
      WHEN `TAB`.
        IF tab = `NEW` AND t_stock_row IS INITIAL.
          stock_load( ).
        ENDIF.
      WHEN `STOCK`.
        stock_load( ).
      WHEN `CREATE`.
        create( ).
        view_display( ).
      WHEN `POST`.
        IF can_post = abap_true.
          client->nav_app_call( z2ui5_cl_utk_pop_confirm=>factory(
              i_question_text       = |Post the differences of inventory document { ms_document-document }? The stock is set to the count quantity.|
              i_title               = `Confirm`
              i_button_text_confirm = `Post`
              i_button_text_cancel  = `Cancel` ) ).
        ENDIF.
      WHEN OTHERS.
        " the settings and the column sort of the documents
        z2ui5_cl_utk_layo_pop=>on_event_layout( client = client
                                                layout = doc_layout
                                                data   = REF #( t_doc_row ) ).
    ENDCASE.

  ENDMETHOD.

  METHOD documents_load.

    CLEAR: t_doc_row, list_title, mt_document.
    strip->clear( ).
    DATA(lt_plant) = selection->range( name  = `PLANT`
                                       upper = abap_true ).
    IF lt_plant IS INITIAL.
      strip->set( val  = `Enter a plant.`
                  type = `Error` ).
      RETURN.
    ENDIF.

    TRY.
        source_get( )->documents_read(
          EXPORTING filter    = VALUE #( plant    = lt_plant
                                         location = selection->range( name  = `LOCATION`
                                                                      upper = abap_true )
                                         status   = status )
          IMPORTING documents = mt_document
                    messages  = DATA(lt_message) ).
      CATCH cx_root INTO DATA(lx_error).
        lt_message = VALUE #( ( lx_error->get_text( ) ) ).
    ENDTRY.
    IF lt_message IS NOT INITIAL.
      strip->set_texts( val  = lt_message
                        type = `Error` ).
      RETURN.
    ENDIF.
    t_doc_row  = doc_rows( mt_document ).
    list_title = |Inventory documents ({ lines( t_doc_row ) })|.

  ENDMETHOD.

  METHOD detail_load.

    CLEAR: ms_document, has_detail, detail_title, detail_text, detail_status, t_item_row, s_waterfall,
           kpi_book, kpi_counted, kpi_diff, can_post.
    detail_state   = `None`.
    kpi_diff_state = `None`.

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
    t_item_row   = item_rows( lt_item ).
    s_waterfall  = chart_waterfall( lt_item ).
    DATA(ls_total) = totals( lt_item ).
    kpi_book    = |{ zabaputil_cl_util_util_context=>conv_number_to_string( val           = ls_total-book
                                                                           decimals      = 2
                                                                           sep_thousands = '.'
                                                                           sep_decimal   = ',' ) } { ls_total-currency }|.
    kpi_counted = |{ zabaputil_cl_util_util_context=>conv_number_to_string( val           = ls_total-counted
                                                                           decimals      = 2
                                                                           sep_thousands = '.'
                                                                           sep_decimal   = ',' ) } { ls_total-currency }|.
    kpi_diff    = |{ zabaputil_cl_util_util_context=>conv_number_to_string( val           = ls_total-difference
                                                                           decimals      = 2
                                                                           sep_thousands = '.'
                                                                           sep_decimal   = ',' ) } { ls_total-currency }|.
    kpi_diff_state = COND #( WHEN ls_total-difference < 0 THEN `Error`
                             WHEN ls_total-difference > 0 THEN `Success`
                             ELSE `None` ).

    DATA(lt_row) = doc_rows( VALUE #( ( ms_document ) ) ).
    DATA(ls_row) = lt_row[ 1 ].
    detail_title  = |Inventory document { ms_document-document } / { ms_document-year }|.
    detail_text   = |Plant { ms_document-plant }, storage location { ms_document-location }|
                 && COND #( WHEN ms_document-reference IS NOT INITIAL THEN |, reference { ms_document-reference }| )
                 && |, { ms_document-counted } of { ms_document-items } items counted|
                 && COND #( WHEN ms_document-blocked = abap_true THEN `, posting block` ).
    detail_status = ls_row-status-text.
    detail_state  = ls_row-status-state.
    can_post      = xsdbool( ls_total-to_post > 0 AND ms_document-status <> zcerp_if_im_pid_source=>cs_status-posted ).

  ENDMETHOD.

  METHOD stock_load.

    CLEAR: t_stock_row, t_stock_change, stock_info.
    TRY.
        source_get( )->stock_read( EXPORTING plant    = new_plant
                                             location = new_location
                                   IMPORTING stock    = DATA(lt_stock)
                                             messages = DATA(lt_message) ).
      CATCH cx_root INTO DATA(lx_error).
        lt_message = VALUE #( ( lx_error->get_text( ) ) ).
    ENDTRY.
    IF lt_message IS NOT INITIAL.
      stock_info = concat_lines_of( table = lt_message
                                    sep   = ` ` ).
      RETURN.
    ENDIF.
    LOOP AT lt_stock INTO DATA(ls_stock).
      INSERT VALUE #( selected     = abap_true
                      material     = ls_stock-material
                      description  = ls_stock-description
                      batch        = ls_stock-batch
                      unrestricted = ls_stock-unrestricted
                      inspection   = ls_stock-inspection
                      blocked      = ls_stock-blocked
                      unit         = ls_stock-unit ) INTO TABLE t_stock_row.
    ENDLOOP.
    stock_info = |{ lines( t_stock_row ) } stock rows in { to_upper( new_plant ) }/{ to_upper( new_location ) } - |
              && `the ticked ones become items of the new inventory document.`.

  ENDMETHOD.

  METHOD create.

    DATA lv_error TYPE abap_bool.

    DATA(lt_item) = new_items( t_stock_row ).
    IF lt_item IS INITIAL.
      strip->set( val  = `Tick at least one stock row.`
                  type = `Error` ).
      RETURN.
    ENDIF.

    TRY.
        source_get( )->create( EXPORTING header   = VALUE #( plant     = new_plant
                                                             location  = new_location
                                                             planned   = new_planned
                                                             reference = new_reference
                                                             block     = new_block )
                                         items    = lt_item
                               IMPORTING document = DATA(lv_document)
                                         year     = DATA(lv_year)
                                         is_error = lv_error
                                         messages = DATA(lt_message) ).
      CATCH cx_root INTO DATA(lx_error).
        lv_error = abap_true.
        lt_message = VALUE #( ( lx_error->get_text( ) ) ).
    ENDTRY.
    IF lv_error = abap_true.
      strip->set_texts( val  = lt_message
                        type = `Error` ).
      RETURN.
    ENDIF.

    tab      = `DOCS`.
    selection->set_value( name  = `PLANT`
                          val   = new_plant
                          upper = abap_true ).
    selection->set_value( name  = `LOCATION`
                          val   = new_location
                          upper = abap_true ).
    CLEAR status.
    documents_load( ).
    detail_load( document = lv_document
                 year     = lv_year ).
    strip->set( val  = |Inventory document { lv_document } / { lv_year } with { lines( lt_item ) } items created - count it now.|
                type = `Success` ).

  ENDMETHOD.

  METHOD post.

    DATA lv_error TYPE abap_bool.

    IF can_post = abap_false.
      RETURN.
    ENDIF.

    TRY.
        source_get( )->post( EXPORTING document = ms_document-document
                                       year     = ms_document-year
                                       date     = zabaputil_cl_util_util_context=>time_get_utc_now( )-date
                             IMPORTING mat_doc  = DATA(lv_mat_doc)
                                       is_error = lv_error
                                       messages = DATA(lt_message) ).
      CATCH cx_root INTO DATA(lx_error).
        lv_error = abap_true.
        lt_message = VALUE #( ( lx_error->get_text( ) ) ).
    ENDTRY.
    IF lv_error = abap_true.
      strip->set_texts( val  = lt_message
                        type = `Error` ).
      RETURN.
    ENDIF.

    DATA(lv_document) = ms_document-document.
    DATA(lv_year)     = ms_document-year.
    documents_load( ).
    detail_load( document = lv_document
                 year     = lv_year ).
    strip->set( val  = |Differences of inventory document { lv_document } posted|
                    && COND #( WHEN lv_mat_doc IS NOT INITIAL THEN | - material document { lv_mat_doc }.| ELSE `.` )
                type = `Success` ).

  ENDMETHOD.

  METHOD source_get.

    " one source: what it reads - a system or the sample data - is said by
    " zcerp_cl_99_app_source at the start of the roundtrip
    IF source IS NOT BOUND.
      source = NEW zcerp_cl_im_pid_source_live( ).
    ENDIF.
    result = source.

  ENDMETHOD.

  METHOD doc_rows.

    LOOP AT documents INTO DATA(ls_doc).
      INSERT VALUE #( document  = ls_doc-document
                      year      = ls_doc-year
                      place     = |{ ls_doc-plant } / { ls_doc-location }|
                      planned   = COND #( WHEN ls_doc-planned IS NOT INITIAL
                                          THEN zabaputil_cl_util_util_context=>conv_date_to_string( val    = ls_doc-planned
                                                                                                    format = `DD.MM.YYYY` ) )
                      reference = ls_doc-reference
                      progress  = |{ ls_doc-counted } / { ls_doc-items }|
                      status    = VALUE #( text  = SWITCH #( ls_doc-status
                                                                 WHEN zcerp_if_im_pid_source=>cs_status-open     THEN `open`
                                                                 WHEN zcerp_if_im_pid_source=>cs_status-counting THEN `in counting`
                                                                 WHEN zcerp_if_im_pid_source=>cs_status-counted  THEN `counted - differences open`
                                                                 WHEN zcerp_if_im_pid_source=>cs_status-posted   THEN `posted` )
                                           state = SWITCH #( ls_doc-status
                                                             WHEN zcerp_if_im_pid_source=>cs_status-open     THEN `None`
                                                             WHEN zcerp_if_im_pid_source=>cs_status-counting THEN `Information`
                                                             WHEN zcerp_if_im_pid_source=>cs_status-counted  THEN `Warning`
                                                             ELSE `Success` ) ) ) INTO TABLE result.
    ENDLOOP.

  ENDMETHOD.

  METHOD item_rows.

    LOOP AT items INTO DATA(ls_item).
      DATA(lv_diff) = COND ty_quantity( WHEN ls_item-counted = abap_true THEN ls_item-counted_qty - ls_item-book ).
      INSERT VALUE #( item        = ls_item-item
                      material    = ls_item-material
                      description = ls_item-description
                      batch       = ls_item-batch
                      book        = ls_item-book
                      counted_qty = ls_item-counted_qty
                      difference  = lv_diff
                      unit        = ls_item-unit
                      price       = ls_item-price
                      value       = lv_diff * ls_item-price
                      status      = COND #( WHEN ls_item-posted = abap_true
                                            THEN COND #( WHEN ls_item-mat_doc IS NOT INITIAL
                                                         THEN |posted ({ ls_item-mat_doc })|
                                                         ELSE `without difference` )
                                            WHEN ls_item-counted = abap_true
                                            THEN COND #( WHEN lv_diff = 0 THEN `counted, no difference`
                                                         ELSE `counted, difference open` )
                                            ELSE `not counted` ) ) INTO TABLE result.
    ENDLOOP.

  ENDMETHOD.

  METHOD totals.

    LOOP AT items INTO DATA(ls_item) WHERE counted = abap_true.
      result-book       = result-book + ls_item-book * ls_item-price.
      result-counted    = result-counted + ls_item-counted_qty * ls_item-price.
      result-difference = result-difference + ( ls_item-counted_qty - ls_item-book ) * ls_item-price.
      IF ls_item-posted = abap_false.
        result-to_post = result-to_post + 1.
      ENDIF.
      IF result-currency IS INITIAL.
        result-currency = ls_item-currency.
      ENDIF.
    ENDLOOP.

  ENDMETHOD.

  METHOD chart_waterfall.

    DATA lt_step TYPE z2ui5_cl_cci_chartjs_cfg=>ty_t_step.

    DATA(ls_total) = totals( items ).
    IF ls_total-book = 0 AND ls_total-counted = 0.
      RETURN.
    ENDIF.
    LOOP AT items INTO DATA(ls_item) WHERE counted = abap_true.
      DATA(lv_value) = CONV z2ui5_cl_cci_chartjs_cfg=>ty_value( ( ls_item-counted_qty - ls_item-book ) * ls_item-price ).
      IF lv_value <> 0.
        INSERT VALUE #( label = ls_item-material
                        value = lv_value ) INTO TABLE lt_step.
      ENDIF.
    ENDLOOP.

    result = z2ui5_cl_cci_chartjs_cfg=>waterfall( start_label = `Book value`
                                                  start       = CONV #( ls_total-book )
                                                  steps       = lt_step
                                                  end_label   = `Count value`
                                                  color_up    = `#2b7d2b`
                                                  color_down  = `#bb0000` ).

  ENDMETHOD.

  METHOD new_items.

    LOOP AT rows INTO DATA(ls_row) WHERE selected = abap_true.
      IF NOT line_exists( result[ material = ls_row-material batch = ls_row-batch ] ).
        INSERT VALUE #( material = ls_row-material
                        batch    = ls_row-batch ) INTO TABLE result.
      ENDIF.
    ENDLOOP.

  ENDMETHOD.

ENDCLASS.
