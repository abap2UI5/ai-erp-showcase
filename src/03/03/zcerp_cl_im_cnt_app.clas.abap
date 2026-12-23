"! <p class="shorttext synchronized" lang="en">Physical inventory count - the app</p>
"!
"! Start with: <em>?app_start=zcerp_cl_im_cnt_app</em>
"! (with <em>&source=demo</em> for the sample data, without a system, and
"! <em>&document=...&year=...</em> to open a document at once)
"!
"! The count without paper, for a tablet in the store: choose or scan a
"! physical inventory document, then item by item scan the material, type
"! or add up the quantity, scan the serial numbers where the material needs
"! them, mark what is not there as a zero count. A scanned material that is
"! not in the document can be added. The progress shows counted and open,
"! saving enters the count. Material and batch are scanned into the scan
"! field of the custom controls (z2ui5_cl_cci_scan_input), which selects its
"! content on focus so the next scan replaces it. The screen and the code
"! are English.
"!
"! Documents and count come from a <em>zcerp_if_im_cnt_source</em>:
"! zcerp_cl_im_cnt_source_live, which reads and counts through business-api.
"! With <em>source=demo</em> business-api answers with its mock
"! (zcerp_cl_99_app, the common entry, in every roundtrip): the open documents of
"! plant 1000 of the sample data, listed at the start; a count is kept for
"! the user until the app is started anew.
CLASS zcerp_cl_im_cnt_app DEFINITION
  INHERITING FROM zcerp_cl_99_app
  PUBLIC
  FINAL
  CREATE PUBLIC.

  PUBLIC SECTION.

    " ONLY bound data here - PUBLIC attributes are serialized every roundtrip
    TYPES:
      " the progress of a row - drawn as the progress indicator of
      " ui-toolkit's layouts (i_t_cell_control)
      BEGIN OF ty_s_row_progress,
        percentvalue TYPE string,
        displayvalue TYPE string,
        showvalue    TYPE abap_bool,
        state        TYPE string,
      END OF ty_s_row_progress,
      BEGIN OF ty_s_document_row,
        " the index of the row, the document and its year - hidden, OBJECT
        " shows them
        id       TYPE string,
        document TYPE string,
        year     TYPE string,
        object   TYPE z2ui5_cl_utk_layo_builder=>ty_s_cell_objident,
        plant    TYPE string,
        location TYPE string,
        " counted items of all: 3 of 5
        counted  TYPE ty_s_row_progress,
      END OF ty_s_document_row,
      BEGIN OF ty_s_item_row,
        id          TYPE string,
        item        TYPE string,
        material    TYPE string,
        description TYPE string,
        batch       TYPE string,
        " the counted quantity as the user types it - empty: not counted
        quantity    TYPE string,
        unit        TYPE string,
        zero        TYPE abap_bool,
        " serial numbers: the button shows how many of how many
        has_serial  TYPE abap_bool,
        serial_text TYPE string,
        " Success: counted, Information: entered now, None: open
        highlight   TYPE string,
      END OF ty_s_item_row.
    TYPES ty_t_document_row TYPE STANDARD TABLE OF ty_s_document_row WITH EMPTY KEY.
    TYPES ty_t_item_row TYPE STANDARD TABLE OF ty_s_item_row WITH EMPTY KEY.

    " an item as the app works with it: the item and whether it was
    " counted here, since the document was opened
    TYPES BEGIN OF ty_s_work.
    INCLUDE TYPE zcerp_if_im_cnt_source=>ty_s_item.
    TYPES changed TYPE abap_bool.
    TYPES END OF ty_s_work.
    TYPES ty_t_work TYPE STANDARD TABLE OF ty_s_work WITH EMPTY KEY.

    " the list of documents
    DATA is_list         TYPE abap_bool VALUE abap_true.
    " the select-options of plant, storage location and document
    " (ui-toolkit), with the selection variants of the app
    DATA selection       TYPE REF TO z2ui5_cl_utk_var_filter.
    " a document scanned - number or number/year - searched at once
    DATA document_filter TYPE string.
    DATA t_document      TYPE ty_t_document_row.
    " the layout of the document list (ui-toolkit) - users arrange and save it
    DATA document_layout TYPE REF TO z2ui5_cl_utk_layo_manager.
    DATA list_title      TYPE string.

    " the document being counted
    DATA is_count        TYPE abap_bool.
    DATA head_title      TYPE string.
    DATA progress        TYPE i.
    DATA progress_text   TYPE string.
    DATA scan_material   TYPE string.
    DATA scan_batch      TYPE string.
    DATA scan_quantity   TYPE string.
    DATA t_item          TYPE ty_t_item_row.
    " a scanned material that is not in the document
    DATA has_add         TYPE abap_bool.
    DATA add_text        TYPE string.

    "! A document as scanned or typed: number/year or number alone
    CLASS-METHODS document_parse
      IMPORTING
        val      TYPE clike
      EXPORTING
        document TYPE string
        year     TYPE string.

    "! The item a scan means: the material, and the batch where one is
    "! given - 0: not in the document, -1: the material has several
    "! batches in it and none was given
    CLASS-METHODS item_find
      IMPORTING
        items         TYPE ty_t_work
        material      TYPE clike
        batch         TYPE clike OPTIONAL
      RETURNING
        VALUE(result) TYPE i.

    "! How many items have a count - from the system or entered here
    CLASS-METHODS progress_of
      IMPORTING
        items   TYPE ty_t_work
      EXPORTING
        counted TYPE i
        total   TYPE i.

    "! What is wrong with the items to be saved: a zero count with a
    "! quantity, serial numbers that do not match the quantity
    "! @parameter result | the messages - empty: the count can be saved
    CLASS-METHODS count_check
      IMPORTING
        items         TYPE ty_t_work
      RETURNING
        VALUE(result) TYPE string_table.

  PROTECTED SECTION.
    METHODS app_main REDEFINITION.
    DATA client      TYPE REF TO z2ui5_if_client.
    " demo: the sample data of business-api - anything else: the system
    " the source lives as long as the app
    DATA mo_source   TYPE REF TO zcerp_if_im_cnt_source.
    DATA ms_head     TYPE zcerp_if_im_cnt_source=>ty_s_document.
    DATA mt_work     TYPE ty_t_work.
    " the item whose serial numbers are in the popup (zcerp_cl_99_serial_popup)
    DATA mv_serial   TYPE i.

    METHODS view_display.
    METHODS layouts_init.
    METHODS on_event.
    METHODS documents_load.
    METHODS document_open
      IMPORTING
        document TYPE string
        year     TYPE string.
    METHODS items_take
      RETURNING
        VALUE(result) TYPE abap_bool.
    METHODS items_show.
    METHODS scan.
    METHODS item_add.
    METHODS serials_open
      IMPORTING
        id TYPE string.
    METHODS serials_take.
    METHODS save.

  PRIVATE SECTION.
ENDCLASS.


CLASS zcerp_cl_im_cnt_app IMPLEMENTATION.

  METHOD app_main.

    me->client = client.

    IF client->check_on_init( ).
      IF mo_source IS NOT BOUND.
        mo_source = NEW zcerp_cl_im_cnt_source_live( ).
      ENDIF.

      selection = z2ui5_cl_utk_var_filter=>factory_by_fields(
          fields = VALUE #( ( name = `PLANT`    label = `Plant` )
                            ( name = `LOCATION` label = `Storage location` )
                            ( name = `DOCUMENT` label = `Inventory document` ) )
          langu  = `E`
          app    = zabaputil_cl_util_util_context=>rtti_get_classname_by_ref( me ) ).
      selection->set_value( name  = `PLANT`
                            val   = client->get_start_param( `plant` )
                            upper = abap_true ).
      IF selection->is_empty( ) = abap_true.
        selection->set_value( name  = `PLANT`
                              val   = user_default( `WRK` )
                              upper = abap_true ).
      ENDIF.

      DATA(lv_document) = client->get_start_param( `document` ).
      DATA(lv_year)     = client->get_start_param( `year` ).
      IF lv_document IS NOT INITIAL.
        IF lv_year IS INITIAL.
          document_parse( EXPORTING val      = lv_document
                          IMPORTING document = lv_document
                                    year     = lv_year ).
        ENDIF.
        document_open( document = lv_document
                       year     = lv_year ).
      ELSEIF selection->is_empty( ) = abap_false.
        documents_load( ).
      ELSE.
        strip->set( `Enter a plant or scan an inventory document.` ).
      ENDIF.
      layouts_init( ).
      view_display( ).
    ELSEIF client->check_on_navigated( ).
      " back from the serial numbers of an item, the dialog of a
      " select-option or the layout popup of the document list
      IF mv_serial <> 0.
        serials_take( ).
      ELSEIF selection->main( client ) = abap_false.
        z2ui5_cl_utk_layo_pop=>take_over( client = client layout = document_layout ).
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

    DATA(box) = zcerp_cl_99_showcase=>workspace( page = page app = `ZCERP_CL_IM_CNT_APP`
        title = `Count physical inventory` ).

    strip->set_output( client = client
                       view   = box ).

    " the list of documents
    DATA(list) = box->ele( `VBox`
        )->a( n = `visible` v = client->_bind( is_list ) ).

    selection->set_output( client = client
                           view   = list ).

    list->ele( `HBox`
        )->a( n = `alignItems` v = `End`
        )->a( n = `wrap`       v = `Wrap`

        )->ele( `VBox`
            )->a( n = `class` v = `sapUiSmallMarginEnd`
            )->tag( `Label`
                )->a( n = `text`     v = `Scan inventory document`
                )->a( n = `labelFor` v = `document`
            )->tag( `Input`
                )->a( n = `id`          v = `document`
                )->a( n = `value`       v = client->_bind( document_filter )
                )->a( n = `placeholder` v = `scan or enter`
                )->a( n = `width`       v = `12rem`
                )->a( n = `submit`      v = client->_event( `SEARCH` )
        )->end(

        )->tag( `Button`
            )->a( n = `text`  v = `Search`
            )->a( n = `icon`  v = `sap-icon://search`
            )->a( n = `type`  v = `Emphasized`
            )->a( n = `press` v = client->_event( `SEARCH` ) ).

    z2ui5_cl_utk_layo_builder=>xml_build_table(
        i_data           = REF #( t_document )
        i_no_data_text   = `No open inventory document`
        i_xml            = list->ele( `VBox`
                               )->a( n = `class` v = `sapUiSmallMarginTop` )
        i_client         = client
        i_layout         = document_layout
        i_headertext     = client->_bind( list_title )
        i_col_sort       = abap_true
        i_col_type       = `Navigation`
        i_col_bind_to    = `ID`
        i_t_cell_control = VALUE #( ( rollname = `TY_S_ROW_PROGRESS`
                                      control  = z2ui5_cl_utk_layo_builder=>cs_cell_control-progress_ind ) ) ).

    " the document being counted
    DATA(count) = box->ele( `VBox`
        )->a( n = `visible` v = client->_bind( is_count ) ).

    count->ele( `HBox`
        )->a( n = `alignItems`     v = `Center`
        )->a( n = `justifyContent` v = `SpaceBetween`
        )->a( n = `wrap`           v = `Wrap`
        )->tag( `Title`
            )->a( n = `text`  v = client->_bind( head_title )
            )->a( n = `level` v = `H2`
        )->tag( `ProgressIndicator`
            )->a( n = `percentValue` v = client->_bind( progress )
            )->a( n = `displayValue` v = client->_bind( progress_text )
            )->a( n = `state`        v = `Success`
            )->a( n = `width`        v = `16rem` ).

    " material and batch come from the scanner: z2ui5_cl_cci_scan_input
    " selects its content on focus, so the next scan replaces it
    DATA(scan) = count->ele( `HBox`
        )->a( n = `alignItems` v = `End`
        )->a( n = `wrap`       v = `Wrap`
        )->a( n = `class`      v = `sapUiSmallMarginTop` ).

    DATA(scan_material_box) = scan->ele( `VBox`
        )->a( n = `class` v = `sapUiSmallMarginEnd`
        )->tag( `Label`
            )->a( n = `text`     v = `Material` ).
    z2ui5_cl_cci_scan_input=>render(
        view          = scan_material_box
        id            = `scan_material`
        value         = client->_bind( scan_material )
        placeholder   = `scan`
        width         = `12rem`
        uppercase     = `true`
        selectonfocus = `true`
        submit        = client->_event( `SCAN` ) ).

    DATA(scan_batch_box) = scan->ele( `VBox`
        )->a( n = `class` v = `sapUiSmallMarginEnd`
        )->tag( `Label`
            )->a( n = `text`     v = `Batch` ).
    z2ui5_cl_cci_scan_input=>render(
        view          = scan_batch_box
        id            = `scan_batch`
        value         = client->_bind( scan_batch )
        width         = `9rem`
        uppercase     = `true`
        selectonfocus = `true`
        submit        = client->_event( `SCAN` ) ).

    scan->ele( `VBox`
        )->a( n = `class` v = `sapUiSmallMarginEnd`
        )->tag( `Label`
            )->a( n = `text`     v = `Add quantity`
            )->a( n = `labelFor` v = `scan_quantity`
        )->tag( `Input`
            )->a( n = `id`     v = `scan_quantity`
            )->a( n = `value`  v = client->_bind( scan_quantity )
            )->a( n = `width`  v = `7rem`
            )->a( n = `submit` v = client->_event( `SCAN` ) ).

    scan->tag( `Button`
        )->a( n = `text`  v = `Count`
        )->a( n = `icon`  v = `sap-icon://add`
        )->a( n = `press` v = client->_event( `SCAN` )
        )->a( n = `class` v = `sapUiSmallMarginEnd`
        )->tag( `Button`
            )->a( n = `text`    v = client->_bind( add_text )
            )->a( n = `icon`    v = `sap-icon://add-product`
            )->a( n = `visible` v = client->_bind( has_add )
            )->a( n = `press`   v = client->_event( `ADD` ) ).

    count->ele( `Table`
        )->a( n = `items`      v = client->_bind( t_item )
        )->a( n = `noDataText` v = `No items`
        )->a( n = `class`      v = `sapUiSmallMarginTop`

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
                )->a( n = `width` v = `8rem`

                )->tag( `Text`
                    )->a( n = `text` v = `Batch`
            )->end(
            )->ele( `Column`
                )->a( n = `width`  v = `9rem`
                )->a( n = `hAlign` v = `End`

                )->tag( `Text`
                    )->a( n = `text` v = `Counted`
            )->end(
            )->ele( `Column`
                )->a( n = `width` v = `4rem`

                )->tag( `Text`
                    )->a( n = `text` v = `Unit`
            )->end(
            )->ele( `Column`
                )->a( n = `width`  v = `5rem`
                )->a( n = `hAlign` v = `Center`

                )->tag( `Text`
                    )->a( n = `text` v = `Zero`
            )->end(
            )->ele( `Column`
                )->a( n = `width` v = `10rem`

                )->tag( `Text`
                    )->a( n = `text` v = `Serial numbers`
            )->end(
        )->end(

        )->ele( `items`
            )->ele( `ColumnListItem`
                )->a( n = `highlight` v = `{HIGHLIGHT}`

                )->ele( `cells`
                    )->tag( `Text`
                        )->a( n = `text` v = `{ITEM}`
                    )->tag( `ObjectIdentifier`
                        )->a( n = `title` v = `{MATERIAL}`
                        )->a( n = `text`  v = `{DESCRIPTION}`
                    )->tag( `Text`
                        )->a( n = `text` v = `{BATCH}`
                    )->tag( `Input`
                        )->a( n = `value`     v = `{QUANTITY}`
                        )->a( n = `textAlign` v = `End`
                        )->a( n = `editable`  v = `{= !${HAS_SERIAL} }`
                    )->tag( `Text`
                        )->a( n = `text` v = `{UNIT}`
                    )->tag( `CheckBox`
                        )->a( n = `selected` v = `{ZERO}`
                    )->tag( `Button`
                        )->a( n = `text`    v = `{SERIAL_TEXT}`
                        )->a( n = `icon`    v = `sap-icon://bar-code`
                        )->a( n = `visible` v = `{HAS_SERIAL}`
                        )->a( n = `press`   v = client->_event( val = `SERIALS` arg = `${ID}` ) ).

    page->ele( `footer`
        )->ele( `OverflowToolbar`
            )->tag( `Button`
                )->a( n = `text`    v = `Other documents`
                )->a( n = `icon`    v = `sap-icon://list`
                )->a( n = `visible` v = client->_bind( is_count )
                )->a( n = `press`   v = client->_event( `BACK` )
            )->tag( `ToolbarSpacer`
            )->tag( `Button`
                )->a( n = `text`    v = `Save count`
                )->a( n = `icon`    v = `sap-icon://save`
                )->a( n = `type`    v = `Emphasized`
                )->a( n = `visible` v = client->_bind( is_count )
                )->a( n = `press`   v = client->_event( `SAVE` ) ).

    client->view_display( view->stringify( ) ).

  ENDMETHOD.

  METHOD on_event.

    CASE client->get_event( ).
      WHEN `SEARCH`.
        documents_load( ).
      WHEN `ROW_SELECT`.
        " the row of a document - the event of ui-toolkit's list; by its id,
        " the list may be sorted
        READ TABLE t_document INTO DATA(ls_document) WITH KEY id = client->get_event_arg( ).
        IF sy-subrc = 0.
          document_open( document = ls_document-document
                         year     = ls_document-year ).
        ENDIF.
      WHEN `BACK`.
        is_list  = abap_true.
        is_count = abap_false.
        documents_load( ).
      WHEN `SCAN`.
        IF items_take( ) = abap_true.
          scan( ).
        ENDIF.
      WHEN `ADD`.
        IF items_take( ) = abap_true.
          item_add( ).
        ENDIF.
      WHEN `SERIALS`.
        IF items_take( ) = abap_true.
          serials_open( client->get_event_arg( ) ).
        ENDIF.
      WHEN `SAVE`.
        IF items_take( ) = abap_true.
          save( ).
        ENDIF.
      WHEN OTHERS.
        " the settings and the column sort of the document list
        z2ui5_cl_utk_layo_pop=>on_event_layout( client = client
                                                layout = document_layout
                                                data   = REF #( t_document ) ).
    ENDCASE.

  ENDMETHOD.

  METHOD layouts_init.

    document_layout = z2ui5_cl_utk_layo_manager=>factory(
        data     = REF #( t_document )
        control  = z2ui5_cl_utk_layo_manager=>m_table
        handle01 = zabaputil_cl_util_util_context=>rtti_get_classname_by_ref( me )
        handle02 = `DOCUMENTS`
        t_column = VALUE #( ( fname = `ID`       hidden = abap_true )
                            ( fname = `DOCUMENT` hidden = abap_true )
                            ( fname = `YEAR`     hidden = abap_true )
                            ( fname = `OBJECT`   text = `Inventory document` )
                            ( fname = `PLANT`    text = `Plant` width = `5rem` )
                            ( fname = `LOCATION` text = `Storage location` width = `6rem` )
                            ( fname = `COUNTED`  text = `Counted` width = `14rem` ) ) ).

  ENDMETHOD.

  METHOD documents_load.

    CLEAR: t_document, list_title.
    strip->clear( ).

    document_parse( EXPORTING val      = document_filter
                    IMPORTING document = DATA(lv_document)
                              year     = DATA(lv_year) ).
    " a document scanned narrows the documents of the select-options
    DATA(lt_document_range) = selection->range( name  = `DOCUMENT`
                                                upper = abap_true ).
    IF lv_document IS NOT INITIAL.
      INSERT VALUE #( sign   = `I`
                      option = COND #( WHEN lv_document CA `*` THEN `CP` ELSE `EQ` )
                      low    = lv_document ) INTO TABLE lt_document_range.
    ENDIF.

    TRY.
        mo_source->documents_read( EXPORTING filter    = VALUE #( plant    = selection->range( name  = `PLANT`
                                                                                               upper = abap_true )
                                                                  location = selection->range( name  = `LOCATION`
                                                                                               upper = abap_true )
                                                                  document = lt_document_range )
                                   IMPORTING documents = DATA(lt_document)
                                             messages  = DATA(lt_message) ).
      CATCH cx_root INTO DATA(lx_error).
        strip->set( val  = lx_error->get_text( )
                    type = `Error` ).
        RETURN.
    ENDTRY.
    IF lt_message IS NOT INITIAL.
      strip->set_texts( val  = lt_message
                        type = `Error` ).
      RETURN.
    ENDIF.

    LOOP AT lt_document INTO DATA(ls_document).
      IF lv_year IS NOT INITIAL AND ls_document-year <> lv_year.
        CONTINUE.
      ENDIF.
      INSERT VALUE #( document = ls_document-document
                      year     = ls_document-year
                      object   = VALUE #( title = ls_document-document
                                          text  = ls_document-year )
                      plant    = ls_document-plant
                      location = ls_document-location
                      counted  = VALUE #( percentvalue = COND i( WHEN ls_document-items > 0
                                                                 THEN ls_document-counted * 100 / ls_document-items )
                                          displayvalue = |{ ls_document-counted } of { ls_document-items }|
                                          showvalue    = abap_true
                                          state        = `Information` ) )
             INTO TABLE t_document.
    ENDLOOP.
    LOOP AT t_document ASSIGNING FIELD-SYMBOL(<ls_row>).
      <ls_row>-id = |{ sy-tabix }|.
    ENDLOOP.
    list_title = |Open inventory documents ({ lines( t_document ) })|.

    " a scanned document opens at once
    IF lv_document IS NOT INITIAL AND lv_document NA `*` AND lines( t_document ) = 1.
      document_open( document = t_document[ 1 ]-document
                     year     = t_document[ 1 ]-year ).
    ENDIF.

  ENDMETHOD.

  METHOD document_open.

    DATA lv_year TYPE string.

    lv_year = year.
    " a document without its year: the one of the list
    IF lv_year IS INITIAL.
      LOOP AT t_document INTO DATA(ls_document) WHERE document = document.
        lv_year = ls_document-year.
        EXIT.
      ENDLOOP.
    ENDIF.
    IF lv_year IS INITIAL.
      DATA(ls_now) = zabaputil_cl_util_util_context=>time_get_user_now( ).
      lv_year = ls_now-date(4).
    ENDIF.

    TRY.
        mo_source->document_read( EXPORTING document = document
                                            year     = lv_year
                                  IMPORTING header   = DATA(ls_head)
                                            items    = DATA(lt_item)
                                            messages = DATA(lt_message) ).
      CATCH cx_root INTO DATA(lx_error).
        strip->set( val  = lx_error->get_text( )
                    type = `Error` ).
        RETURN.
    ENDTRY.
    IF lt_message IS NOT INITIAL.
      strip->set_texts( val  = lt_message
                        type = `Error` ).
      RETURN.
    ENDIF.

    ms_head = ls_head.
    CLEAR mt_work.
    LOOP AT lt_item INTO DATA(ls_item).
      INSERT CORRESPONDING #( ls_item ) INTO TABLE mt_work.
    ENDLOOP.

    is_list    = abap_false.
    is_count   = abap_true.
    has_add    = abap_false.
    CLEAR: scan_material, scan_batch, scan_quantity, mv_serial.
    head_title = |Inventory document { ms_head-document }/{ ms_head-year } - plant { ms_head-plant }, | &&
                 |storage location { ms_head-location }|.
    strip->set( `Scan a material, enter the quantity, report it with "Save count".` ).
    items_show( ).

  ENDMETHOD.

  METHOD items_take.

    " what the user typed into the table: quantity and zero count per row
    LOOP AT t_item INTO DATA(ls_row).
      ASSIGN mt_work[ ls_row-id ] TO FIELD-SYMBOL(<ls_work>).
      IF sy-subrc <> 0.
        CONTINUE.
      ENDIF.

      DATA(lv_text) = condense( ls_row-quantity ).
      DATA(lv_shown) = COND string( WHEN <ls_work>-counted = abap_true
                                    THEN zabaputil_cl_util_util_context=>conv_number_to_string_short( val = <ls_work>-quantity zero_as_blank = abap_false ) ).
      IF lv_text <> lv_shown.
        IF lv_text IS INITIAL.
          <ls_work>-counted  = abap_false.
          <ls_work>-quantity = 0.
        ELSE.
          DATA(lv_quantity) = zcerp_cl_im_move_app=>quantity_of( lv_text ).
          IF lv_quantity < 0.
            strip->set( val  = |Item { <ls_work>-item }: "{ lv_text }" is not a quantity.|
                        type = `Error` ).
            RETURN.
          ENDIF.
          <ls_work>-quantity = lv_quantity.
          <ls_work>-counted  = abap_true.
        ENDIF.
        <ls_work>-changed = abap_true.
      ENDIF.

      IF ls_row-zero <> <ls_work>-zero.
        <ls_work>-zero    = ls_row-zero.
        <ls_work>-changed = abap_true.
        IF <ls_work>-zero = abap_true.
          <ls_work>-counted  = abap_true.
          <ls_work>-quantity = 0.
          CLEAR <ls_work>-serials.
        ENDIF.
      ENDIF.
    ENDLOOP.

    result = abap_true.

  ENDMETHOD.

  METHOD items_show.

    CLEAR t_item.
    LOOP AT mt_work INTO DATA(ls_work).
      INSERT VALUE #( id          = |{ sy-tabix }|
                      item        = ls_work-item
                      material    = ls_work-material
                      description = ls_work-description
                      batch       = ls_work-batch
                      quantity    = COND #( WHEN ls_work-counted = abap_true
                                            THEN zabaputil_cl_util_util_context=>conv_number_to_string_short( val = ls_work-quantity zero_as_blank = abap_false ) )
                      unit        = ls_work-unit
                      zero        = ls_work-zero
                      has_serial  = ls_work-serial_required
                      serial_text = |{ lines( ls_work-serials ) } entered|
                      highlight   = COND #( WHEN ls_work-changed = abap_true THEN `Information`
                                            WHEN ls_work-counted = abap_true THEN `Success`
                                            ELSE `None` ) ) INTO TABLE t_item.
    ENDLOOP.

    progress_of( EXPORTING items   = mt_work
                 IMPORTING counted = DATA(lv_counted)
                           total   = DATA(lv_total) ).
    progress      = COND #( WHEN lv_total > 0 THEN lv_counted * 100 / lv_total ).
    progress_text = |{ lv_counted } counted, { lv_total - lv_counted } open|.

  ENDMETHOD.

  METHOD scan.

    has_add = abap_false.
    scan_material = to_upper( condense( scan_material ) ).
    scan_batch    = to_upper( condense( scan_batch ) ).
    IF scan_material IS INITIAL.
      strip->set( val  = `Scan a material.`
                  type = `Warning` ).
      items_show( ).
      RETURN.
    ENDIF.

    DATA(lv_index) = item_find( items    = mt_work
                                material = scan_material
                                batch    = scan_batch ).
    IF lv_index = -1.
      strip->set( val  = |{ scan_material } is in the document with several batches - scan the batch.|
                  type = `Warning` ).
      items_show( ).
      RETURN.
    ELSEIF lv_index = 0.
      has_add  = abap_true.
      add_text = |Add { scan_material }|.
      strip->set( val  = |{ scan_material }{ COND string( WHEN scan_batch IS NOT INITIAL THEN | batch { scan_batch }| ) } | &&
                         |is not in the inventory document. Add it?|
                  type = `Warning` ).
      items_show( ).
      RETURN.
    ENDIF.

    ASSIGN mt_work[ lv_index ] TO FIELD-SYMBOL(<ls_work>).

    " serial numbers count themselves: the scan opens them
    IF <ls_work>-serial_required = abap_true.
      serials_open( |{ lv_index }| ).
      RETURN.
    ENDIF.

    IF condense( scan_quantity ) = ``.
      strip->set( |Item { <ls_work>-item } { <ls_work>-material }: enter the quantity.| ).
      items_show( ).
      RETURN.
    ENDIF.
    DATA(lv_quantity) = zcerp_cl_im_move_app=>quantity_of( scan_quantity ).
    IF lv_quantity < 0.
      strip->set( val  = |"{ scan_quantity }" is not a quantity.|
                  type = `Error` ).
      items_show( ).
      RETURN.
    ENDIF.

    " counting adds up: the same material found at a second place
    IF <ls_work>-counted = abap_false OR <ls_work>-zero = abap_true.
      <ls_work>-quantity = 0.
    ENDIF.
    <ls_work>-quantity = <ls_work>-quantity + lv_quantity.
    <ls_work>-counted  = abap_true.
    <ls_work>-zero     = abap_false.
    <ls_work>-changed  = abap_true.

    strip->set( val  = |Item { <ls_work>-item } { <ls_work>-material }: | &&
                       |{ zabaputil_cl_util_util_context=>conv_number_to_string_short( val = <ls_work>-quantity zero_as_blank = abap_false ) } { <ls_work>-unit } counted.|
                type = `Success` ).
    CLEAR: scan_material, scan_batch, scan_quantity.
    items_show( ).

  ENDMETHOD.

  METHOD item_add.

    has_add = abap_false.

    TRY.
        mo_source->item_add( EXPORTING document = ms_head-document
                                       year     = ms_head-year
                                       material = scan_material
                                       batch    = scan_batch
                             IMPORTING item     = DATA(ls_item)
                                       is_error = DATA(lv_error)
                                       messages = DATA(lt_message) ).
      CATCH cx_root INTO DATA(lx_error).
        strip->set( val  = lx_error->get_text( )
                    type = `Error` ).
        items_show( ).
        RETURN.
    ENDTRY.
    IF lv_error = abap_true.
      strip->set_texts( val  = lt_message
                        type = `Error` ).
      items_show( ).
      RETURN.
    ENDIF.

    INSERT CORRESPONDING #( ls_item ) INTO TABLE mt_work.
    strip->set( val  = |{ ls_item-material } added as item { ls_item-item } - count it now.|
                type = `Success` ).
    items_show( ).

  ENDMETHOD.

  METHOD serials_open.

    DATA lv_index TYPE i.

    lv_index = id.
    IF lv_index < 1 OR lv_index > lines( mt_work ).
      RETURN.
    ENDIF.

    " the serial numbers count themselves: no quantity is asked for
    mv_serial = lv_index.
    client->nav_app_call( zcerp_cl_99_serial_popup=>enter( serials = mt_work[ lv_index ]-serials ) ).

  ENDMETHOD.

  METHOD serials_take.

    DATA lt_unknown TYPE string_table.

    ASSIGN mt_work[ mv_serial ] TO FIELD-SYMBOL(<ls_work>).
    CLEAR mv_serial.
    zcerp_cl_99_serial_popup=>result( EXPORTING app       = client->get_app_prev( )
                                      IMPORTING serials   = DATA(lt_serial)
                                                confirmed = DATA(lv_confirmed) ).
    IF lv_confirmed = abap_false OR <ls_work> IS NOT ASSIGNED.
      items_show( ).
      view_display( ).
      RETURN.
    ENDIF.

    " each once - a serial number scanned twice is one piece
    DATA(lt_new) = VALUE string_table( ).
    LOOP AT lt_serial INTO DATA(lv_serial).
      IF line_exists( lt_new[ table_line = lv_serial ] ).
        CONTINUE.
      ENDIF.
      INSERT lv_serial INTO TABLE lt_new.
      IF line_exists( <ls_work>-serials[ table_line = lv_serial ] ).
        CONTINUE.
      ENDIF.
      TRY.
          mo_source->serial_check( EXPORTING material = <ls_work>-material
                                             serial   = lv_serial
                                   IMPORTING known    = DATA(lv_known) ).
        CATCH cx_root.
          lv_known = abap_false.
      ENDTRY.
      IF lv_known = abap_false.
        INSERT lv_serial INTO TABLE lt_unknown.
      ENDIF.
    ENDLOOP.

    " an unknown serial number is a finding of the count too: taken, and said
    <ls_work>-serials  = lt_new.
    <ls_work>-quantity = lines( lt_new ).
    <ls_work>-counted  = abap_true.
    <ls_work>-zero     = abap_false.
    <ls_work>-changed  = abap_true.
    IF lt_unknown IS INITIAL.
      strip->set( val  = |Item { <ls_work>-item } { <ls_work>-material }: { lines( lt_new ) } serial numbers entered.|
                  type = `Success` ).
    ELSE.
      strip->set( val  = |Item { <ls_work>-item }: { concat_lines_of( table = lt_unknown
                                                                         sep   = `, ` ) } | &&
                         |not known in the system for { <ls_work>-material } - entered anyway.|
                  type = `Warning` ).
    ENDIF.
    items_show( ).
    view_display( ).

  ENDMETHOD.

  METHOD save.

    DATA lt_post TYPE zcerp_if_im_cnt_source=>ty_t_item.
    DATA lt_check TYPE ty_t_work.

    LOOP AT mt_work INTO DATA(ls_work) WHERE changed = abap_true AND counted = abap_true.
      INSERT ls_work INTO TABLE lt_check.
      INSERT CORRESPONDING #( ls_work ) INTO TABLE lt_post.
    ENDLOOP.
    IF lt_post IS INITIAL.
      strip->set( val  = `Nothing new counted - nothing to save.`
                  type = `Warning` ).
      items_show( ).
      RETURN.
    ENDIF.

    DATA(lt_message) = count_check( lt_check ).
    IF lt_message IS NOT INITIAL.
      strip->set_texts( val  = lt_message
                        type = `Error` ).
      items_show( ).
      RETURN.
    ENDIF.

    TRY.
        mo_source->count_post( EXPORTING document = ms_head-document
                                         year     = ms_head-year
                                         items    = lt_post
                               IMPORTING is_error = DATA(lv_error)
                                         messages = lt_message ).
      CATCH cx_root INTO DATA(lx_error).
        strip->set( val  = lx_error->get_text( )
                    type = `Error` ).
        items_show( ).
        RETURN.
    ENDTRY.
    IF lv_error = abap_true.
      strip->set( val  = |Not saved: { concat_lines_of( table = lt_message
                                                                sep   = ` ` ) }|
                  type = `Error` ).
      items_show( ).
      RETURN.
    ENDIF.

    LOOP AT mt_work ASSIGNING FIELD-SYMBOL(<ls_work>) WHERE changed = abap_true AND counted = abap_true.
      <ls_work>-changed = abap_false.
    ENDLOOP.
    strip->set( val  = |Count reported for { lines( lt_post ) } items. | &&
                       concat_lines_of( table = lt_message
                                        sep   = ` ` )
                type = COND string( WHEN lt_message IS INITIAL THEN `Success` ELSE `Warning` ) ).
    items_show( ).

  ENDMETHOD.

  METHOD document_parse.

    CLEAR: document, year.

    DATA(lv_text) = condense( val = to_upper( CONV string( val ) )
                              del = ` ` ).
    SPLIT lv_text AT `/` INTO document year.
    IF strlen( year ) <> 4 OR year CN `0123456789`.
      CLEAR year.
    ENDIF.
    " a number as the user reads it: no leading zeros
    document = zabaputil_cl_util_util_context=>conv_alpha_out( document ).

  ENDMETHOD.

  METHOD item_find.

    DATA lv_found TYPE i.

    DATA(lv_material) = to_upper( condense( CONV string( material ) ) ).
    DATA(lv_batch)    = to_upper( condense( CONV string( batch ) ) ).

    LOOP AT items INTO DATA(ls_item) WHERE material = lv_material.
      IF lv_batch IS NOT INITIAL.
        IF ls_item-batch = lv_batch.
          result = sy-tabix.
          RETURN.
        ENDIF.
        CONTINUE.
      ENDIF.
      IF lv_found = 0.
        result   = sy-tabix.
        lv_found = 1.
      ELSE.
        result = -1.
        RETURN.
      ENDIF.
    ENDLOOP.

  ENDMETHOD.

  METHOD progress_of.

    CLEAR: counted, total.
    total = lines( items ).
    LOOP AT items TRANSPORTING NO FIELDS WHERE counted = abap_true OR zero = abap_true.
      counted = counted + 1.
    ENDLOOP.

  ENDMETHOD.

  METHOD count_check.

    LOOP AT items INTO DATA(ls_item).
      IF ls_item-zero = abap_true AND ls_item-quantity <> 0.
        INSERT |Item { ls_item-item }: zero count with a quantity - one or the other.| INTO TABLE result.
      ENDIF.
      IF ls_item-quantity < 0.
        INSERT |Item { ls_item-item }: the quantity is negative.| INTO TABLE result.
      ENDIF.
      IF ls_item-serial_required = abap_true AND ls_item-zero = abap_false
          AND lines( ls_item-serials ) <> ls_item-quantity.
        INSERT |Item { ls_item-item } { ls_item-material }: { lines( ls_item-serials ) } serial numbers | &&
               |for the quantity { zabaputil_cl_util_util_context=>conv_number_to_string_short( val = ls_item-quantity zero_as_blank = abap_false ) }.|
               INTO TABLE result.
      ENDIF.
    ENDLOOP.

  ENDMETHOD.

ENDCLASS.
