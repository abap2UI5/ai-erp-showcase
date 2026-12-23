"! <p class="shorttext synchronized" lang="en">Physical inventory - the app</p>
"!
"! Start with: <em>?app_start=zcerp_cl_ewm_pi_app</em>
"! (with <em>&source=demo</em> for the sample warehouse, without a system,
"! and <em>&warehouse=...</em> to read a warehouse at once)
"!
"! The physical inventory of an EWM warehouse on one desk page: three tiles
"! - items counted of planned, documents still open, bins not counted in
"! the fiscal year -, two charts by storage type (z2ui5_cl_cci_chartjs_cfg
"! stacked bars: items counted and open, bins counted and not), the
"! documents with their progress, and a click on a document shows its
"! items with the book quantity. The screen is German, the code is English.
"!
"! The data come from a <em>zcerp_if_ewm_pi_source</em>:
"! zcerp_cl_ewm_pi_source_live, which reads through business-api. With
"! <em>source=demo</em> business-api answers with its mock - the sample
"! warehouse W100 (zcerp_cl_99_app, the common entry, in every roundtrip). The
"! fiscal year is the calendar year.
CLASS zcerp_cl_ewm_pi_app DEFINITION
  INHERITING FROM zcerp_cl_99_app
  PUBLIC
  FINAL
  CREATE PUBLIC.

  PUBLIC SECTION.

    TYPES:
      "! What the page counts
      BEGIN OF ty_s_stats,
        items         TYPE i,
        counted       TYPE i,
        documents     TYPE i,
        open_docs     TYPE i,
        bins          TYPE i,
        bins_without  TYPE i,
      END OF ty_s_stats.

    TYPES:
      "! One storage type in the charts
      BEGIN OF ty_s_type_count,
        storage_type TYPE string,
        counted      TYPE i,
        open         TYPE i,
        bins_counted TYPE i,
        bins_without TYPE i,
      END OF ty_s_type_count.
    TYPES ty_t_type_count TYPE STANDARD TABLE OF ty_s_type_count WITH EMPTY KEY.

    " ONLY bound data here - PUBLIC attributes are serialized every roundtrip
    TYPES:
      BEGIN OF ty_s_tile,
        title  TYPE string,
        value  TYPE string,
        footer TYPE string,
        color  TYPE string,
      END OF ty_s_tile,
      BEGIN OF ty_s_document,
        key      TYPE string,
        " the document as key, and its type and items
        document TYPE z2ui5_cl_utk_layo_builder=>ty_s_cell_objident,
        year     TYPE string,
        bins     TYPE string,
        items    TYPE string,
        progress TYPE z2ui5_cl_utk_layo_builder=>ty_s_cell_progressind,
        status   TYPE z2ui5_cl_utk_layo_builder=>ty_s_cell_objstatus,
      END OF ty_s_document,
      BEGIN OF ty_s_item_row,
        item        TYPE string,
        bin         TYPE string,
        object      TYPE string,
        object_text TYPE string,
        book        TYPE string,
        count_user  TYPE string,
        state       TYPE string,
        state_text  TYPE string,
      END OF ty_s_item_row,
      BEGIN OF ty_s_bin_row,
        storage_type TYPE string,
        bins         TYPE string,
        without      TYPE z2ui5_cl_utk_layo_builder=>ty_s_cell_objnumber,
        examples     TYPE string,
      END OF ty_s_bin_row.
    TYPES ty_t_tile TYPE STANDARD TABLE OF ty_s_tile WITH EMPTY KEY.
    TYPES ty_t_document TYPE STANDARD TABLE OF ty_s_document WITH EMPTY KEY.
    TYPES ty_t_item_row TYPE STANDARD TABLE OF ty_s_item_row WITH EMPTY KEY.
    TYPES ty_t_bin_row TYPE STANDARD TABLE OF ty_s_bin_row WITH EMPTY KEY.

    DATA warehouse    TYPE string.
    DATA t_tile       TYPE ty_t_tile.
    DATA t_document   TYPE ty_t_document.
    DATA t_item       TYPE ty_t_item_row.
    DATA t_bin        TYPE ty_t_bin_row.
    DATA document_layout TYPE REF TO z2ui5_cl_utk_layo_manager.
    DATA bin_layout TYPE REF TO z2ui5_cl_utk_layo_manager.
    DATA s_items      TYPE z2ui5_cl_cci_chartjs=>ty_chart.
    DATA s_bins       TYPE z2ui5_cl_cci_chartjs=>ty_chart.
    DATA detail_title TYPE string.
    DATA has_detail   TYPE abap_bool.
    DATA bins_title   TYPE string.

    "! Whether an item is counted: counted, recounted or posted
    CLASS-METHODS is_counted
      IMPORTING
        status        TYPE string
      RETURNING
        VALUE(result) TYPE abap_bool.

    "! The status of an item in words
    CLASS-METHODS status_text
      IMPORTING
        status        TYPE string
      RETURNING
        VALUE(result) TYPE string.

    "! The bins not counted in the year: no count in the year on the bin
    "! (last_count) and no counted item on it
    CLASS-METHODS bins_without
      IMPORTING
        items         TYPE zcerp_if_ewm_pi_source=>ty_t_item
        bins          TYPE zcerp_if_ewm_pi_source=>ty_t_bin
        year          TYPE string
      RETURNING
        VALUE(result) TYPE zcerp_if_ewm_pi_source=>ty_t_bin.

    "! The numbers of the tiles
    CLASS-METHODS stats_of
      IMPORTING
        items         TYPE zcerp_if_ewm_pi_source=>ty_t_item
        bins          TYPE zcerp_if_ewm_pi_source=>ty_t_bin
        year          TYPE string
      RETURNING
        VALUE(result) TYPE ty_s_stats.

    "! Items and bins counted and not, by storage type
    CLASS-METHODS types_of
      IMPORTING
        items         TYPE zcerp_if_ewm_pi_source=>ty_t_item
        bins          TYPE zcerp_if_ewm_pi_source=>ty_t_bin
        year          TYPE string
      RETURNING
        VALUE(result) TYPE ty_t_type_count.

    "! One row per document: its items, how many are counted, its state.
    "! The open documents first.
    CLASS-METHODS documents_of
      IMPORTING
        items         TYPE zcerp_if_ewm_pi_source=>ty_t_item
      RETURNING
        VALUE(result) TYPE ty_t_document.

  PROTECTED SECTION.
    METHODS app_main REDEFINITION.
    DATA client      TYPE REF TO z2ui5_if_client.
    DATA source      TYPE REF TO zcerp_if_ewm_pi_source.
    DATA mt_item     TYPE zcerp_if_ewm_pi_source=>ty_t_item.

    METHODS view_display.
    METHODS layouts_init.
    METHODS on_event.
    METHODS data_load.
    METHODS detail_show
      IMPORTING
        key TYPE string.

  PRIVATE SECTION.
ENDCLASS.


CLASS zcerp_cl_ewm_pi_app IMPLEMENTATION.

  METHOD app_main.

    me->client = client.

    IF client->check_on_init( ).
      layouts_init( ).
      warehouse = to_upper( condense( client->get_start_param( `warehouse` ) ) ).
      source = NEW zcerp_cl_ewm_pi_source_live( ).
      IF warehouse IS INITIAL.
        warehouse = user_default( `/SCWM/LGN` ).
      ENDIF.
      IF warehouse IS NOT INITIAL.
        data_load( ).
      ELSE.
        strip->set( `Please enter a warehouse number and read.` ).
      ENDIF.
      view_display( ).
    ELSEIF client->check_on_navigated( ).
      " back from a popup - the layout popups of the two lists among them
      z2ui5_cl_utk_layo_pop=>take_over( client = client layout = document_layout ).
      z2ui5_cl_utk_layo_pop=>take_over( client = client layout = bin_layout ).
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

    z2ui5_cl_cci=>xmlns( root ).

    DATA(page) = root->a( n = `displayBlock` v = `true`
        )->a( n = `height`       v = `100%`

        )->ele( `Page`
            )->a( n = `class` v = `erpPage erpWork` ).
    zcerp_cl_99_showcase=>toolbar( page = page title = `AI ERP Showcase` icon = `sap-icon://factory`
        back = COND #( WHEN client->check_app_prev_stack( ) = abap_true THEN client->_event_nav_app_leave( ) ) ).

    DATA(box) = zcerp_cl_99_showcase=>workspace( page = page app = `ZCERP_CL_EWM_PI_APP`
        title = `Physical inventory` ).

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

    box->ele( `FlexBox`
        )->a( n = `wrap`  v = `Wrap`
        )->a( n = `class` v = `sapUiSmallMarginTop`
        )->a( n = `items` v = client->_bind( t_tile )

        )->ele( `GenericTile`
            )->a( n = `header`    v = `{TITLE}`
            )->a( n = `frameType` v = `OneByOne`
            )->a( n = `class`     v = `sapUiTinyMarginEnd sapUiTinyMarginTop`

            )->ele( `TileContent`
                )->a( n = `footer` v = `{FOOTER}`

                )->tag( `NumericContent`
                    )->a( n = `value`      v = `{VALUE}`
                    )->a( n = `valueColor` v = `{COLOR}`
                    )->a( n = `withMargin` v = `false` ).

    DATA(charts) = box->ele( `HBox`
        )->a( n = `wrap`  v = `Wrap`
        )->a( n = `class` v = `sapUiSmallMarginTop erpCharts` ).

    z2ui5_cl_cci_chartjs=>render(
        view   = charts->ele( `VBox`
                     )->a( n = `class` v = `sapUiMediumMarginEnd`
                     )->tag( `Title`
                         )->a( n = `text`  v = `Items per storage type`
                         )->a( n = `level` v = `H4` )
        config = client->_bind( val          = s_items
                                omit_initial = abap_true )
        width  = `520px`
        height = `260px` ).

    z2ui5_cl_cci_chartjs=>render(
        view   = charts->ele( `VBox`
                     )->tag( `Title`
                         )->a( n = `text`  v = `Bins per storage type - counted in the fiscal year`
                         )->a( n = `level` v = `H4` )
        config = client->_bind( val          = s_bins
                                omit_initial = abap_true )
        width  = `520px`
        height = `260px` ).

    " a press on a row shows the items of the document
    z2ui5_cl_utk_layo_builder=>xml_build_table(
        i_data         = REF #( t_document )
        i_no_data_text = `No inventory documents in the warehouse`
        i_xml          = box->ele( `VBox`
                             )->a( n = `class` v = `sapUiMediumMarginTop` )
        i_client       = client
        i_layout       = document_layout
        i_headertext   = `Inventory documents - a click shows the items`
        i_col_sort     = abap_true
        i_col_type     = `Navigation`
        i_col_bind_to  = `KEY` ).

    box->ele( `Table`
        )->a( n = `items`      v = client->_bind( t_item )
        )->a( n = `headerText` v = client->_bind( detail_title )
        )->a( n = `visible`    v = client->_bind( has_detail )
        )->a( n = `class`      v = `sapUiSmallMarginTop`

        )->ele( `columns`
            )->ele( `Column`
                )->a( n = `width` v = `5rem`

                )->tag( `Text`
                    )->a( n = `text` v = `Item`
            )->end(
            )->ele( `Column`
                )->a( n = `width` v = `8rem`

                )->tag( `Text`
                    )->a( n = `text` v = `Bin`
            )->end(
            )->ele( `Column`
                )->tag( `Text`
                    )->a( n = `text` v = `Product or HU`
            )->end(
            )->ele( `Column`
                )->a( n = `width`  v = `9rem`
                )->a( n = `hAlign` v = `End`

                )->tag( `Text`
                    )->a( n = `text` v = `Book quantity`
            )->end(
            )->ele( `Column`
                )->a( n = `width` v = `8rem`

                )->tag( `Text`
                    )->a( n = `text` v = `Counted by`
            )->end(
            )->ele( `Column`
                )->a( n = `width` v = `8rem`

                )->tag( `Text`
                    )->a( n = `text` v = `Status`
            )->end(
        )->end(

        )->ele( `items`
            )->ele( `ColumnListItem`
                )->ele( `cells`
                    )->tag( `Text`
                        )->a( n = `text` v = `{ITEM}`
                    )->tag( `Text`
                        )->a( n = `text` v = `{BIN}`
                    )->tag( `ObjectIdentifier`
                        )->a( n = `title` v = `{OBJECT}`
                        )->a( n = `text`  v = `{OBJECT_TEXT}`
                    )->tag( `Text`
                        )->a( n = `text` v = `{BOOK}`
                    )->tag( `Text`
                        )->a( n = `text` v = `{COUNT_USER}`
                    )->tag( `ObjectStatus`
                        )->a( n = `text`  v = `{STATE_TEXT}`
                        )->a( n = `state` v = `{STATE}` ).

    z2ui5_cl_utk_layo_builder=>xml_build_table(
        i_data         = REF #( t_bin )
        i_no_data_text = `Every bin is counted`
        i_xml          = box->ele( `VBox`
                             )->a( n = `class` v = `sapUiMediumMarginTop` )
        i_client       = client
        i_layout       = bin_layout
        i_headertext   = client->_bind( bins_title )
        i_col_sort     = abap_true ).

    client->view_display( view->stringify( ) ).

  ENDMETHOD.

  METHOD layouts_init.

    document_layout = z2ui5_cl_utk_layo_manager=>factory(
        data     = REF #( t_document )
        control  = z2ui5_cl_utk_layo_manager=>m_table
        handle01 = zabaputil_cl_util_util_context=>rtti_get_classname_by_ref( me )
        handle02 = `DOCUMENTS`
        t_column = VALUE #( ( fname = `KEY`      hidden = abap_true )
                            ( fname = `DOCUMENT` text = `Document` width = `12rem` )
                            ( fname = `YEAR`     hidden = abap_true )
                            ( fname = `BINS`     text = `Bins` )
                            ( fname = `ITEMS`    hidden = abap_true )
                            ( fname = `PROGRESS` text = `Progress` width = `14rem` )
                            ( fname = `STATUS`   text = `State` width = `9rem` ) ) ).

    bin_layout = z2ui5_cl_utk_layo_manager=>factory(
        data     = REF #( t_bin )
        control  = z2ui5_cl_utk_layo_manager=>m_table
        handle01 = zabaputil_cl_util_util_context=>rtti_get_classname_by_ref( me )
        handle02 = `BINS`
        t_column = VALUE #( ( fname = `STORAGE_TYPE` text = `Storage type` width = `8rem` )
                            ( fname = `BINS`         text = `Bins` width = `7rem` halign = `End` )
                            ( fname = `WITHOUT`      text = `not counted` width = `9rem` halign = `End` )
                            ( fname = `EXAMPLES`     text = `for example` ) ) ).

  ENDMETHOD.

  METHOD on_event.

    CASE client->get_event( ).
      WHEN `READ`.
        data_load( ).
        view_display( ).
      WHEN `ROW_SELECT`.
        " a document of the list
        detail_show( client->get_event_arg( ) ).
        view_display( ).
      WHEN OTHERS.
        " the settings and the column sort of the two lists
        z2ui5_cl_utk_layo_pop=>on_event_layout( client = client
                                                layout = document_layout
                                                data   = REF #( t_document ) ).
        z2ui5_cl_utk_layo_pop=>on_event_layout( client = client
                                                layout = bin_layout
                                                data   = REF #( t_bin ) ).
    ENDCASE.

  ENDMETHOD.

  METHOD data_load.

    CLEAR: t_tile, t_document, t_item, t_bin, s_items, s_bins, mt_item, detail_title, bins_title.
    has_detail = abap_false.
    strip->clear( ).

    warehouse = to_upper( condense( warehouse ) ).
    IF warehouse IS INITIAL.
      strip->set( val  = `Please enter a warehouse number.`
                  type = `Warning` ).
      RETURN.
    ENDIF.

    TRY.
        source->items_read( EXPORTING warehouse = warehouse
                            IMPORTING items     = mt_item
                                      messages  = DATA(lt_message) ).
        source->bins_read( EXPORTING warehouse = warehouse
                           IMPORTING bins      = DATA(lt_bin)
                                     messages  = DATA(lt_bin_message) ).
        INSERT LINES OF lt_bin_message INTO TABLE lt_message.
      CATCH cx_root INTO DATA(lx_error).
        strip->set( val  = lx_error->get_text( )
                    type = `Error` ).
        RETURN.
    ENDTRY.
    IF lt_message IS NOT INITIAL.
      strip->set_texts( val  = lt_message
                        type = `Warning` ).
    ENDIF.

    DATA(lv_today) = zabaputil_cl_util_util_context=>time_get_user_now( )-date.
    DATA(lv_year) = CONV string( lv_today(4) ).
    DATA(ls_stats) = stats_of( items = mt_item
                               bins  = lt_bin
                               year  = lv_year ).
    t_tile = VALUE #( ( title  = `Counted`
                        value  = |{ ls_stats-counted }|
                        footer = |of { ls_stats-items } items|
                        color  = COND #( WHEN ls_stats-counted = ls_stats-items THEN `Good` ELSE `Critical` ) )
                      ( title  = `Open documents`
                        value  = |{ ls_stats-open_docs }|
                        footer = |of { ls_stats-documents } documents|
                        color  = COND #( WHEN ls_stats-open_docs = 0 THEN `Good` ELSE `Neutral` ) )
                      ( title  = |Bins without a count { lv_year }|
                        value  = |{ ls_stats-bins_without }|
                        footer = |of { ls_stats-bins } bins|
                        color  = COND #( WHEN ls_stats-bins_without = 0 THEN `Good` ELSE `Error` ) ) ).

    t_document = documents_of( mt_item ).

    DATA(lt_type) = types_of( items = mt_item
                              bins  = lt_bin
                              year  = lv_year ).
    DATA(lt_label) = VALUE string_table( FOR t IN lt_type ( t-storage_type ) ).
    DATA(lt_with_items) = VALUE string_table( FOR t IN lt_type WHERE ( counted > 0 OR open > 0 ) ( t-storage_type ) ).
    s_items = z2ui5_cl_cci_chartjs_cfg=>stacked_bar(
        labels = lt_with_items
        series = VALUE #( ( label  = `counted`
                            color  = `#2b7d2b`
                            values = VALUE #( FOR t IN lt_type WHERE ( counted > 0 OR open > 0 ) ( t-counted ) ) )
                          ( label  = `open`
                            color  = `#e9730c`
                            values = VALUE #( FOR t IN lt_type WHERE ( counted > 0 OR open > 0 ) ( t-open ) ) ) ) ).
    s_bins = z2ui5_cl_cci_chartjs_cfg=>stacked_bar(
        labels = lt_label
        series = VALUE #( ( label  = `counted`
                            color  = `#2b7d2b`
                            values = VALUE #( FOR t IN lt_type ( t-bins_counted ) ) )
                          ( label  = `not counted`
                            color  = `#bb0000`
                            values = VALUE #( FOR t IN lt_type ( t-bins_without ) ) ) ) ).

    DATA(lt_without) = bins_without( items = mt_item
                                     bins  = lt_bin
                                     year  = lv_year ).
    LOOP AT lt_type INTO DATA(ls_type) WHERE bins_without > 0.
      DATA(lt_example) = VALUE string_table( ).
      LOOP AT lt_without INTO DATA(ls_without) WHERE storage_type = ls_type-storage_type.
        INSERT ls_without-bin INTO TABLE lt_example.
        IF lines( lt_example ) >= 5.
          EXIT.
        ENDIF.
      ENDLOOP.
      INSERT VALUE #( storage_type = ls_type-storage_type
                      bins         = |{ ls_type-bins_counted + ls_type-bins_without }|
                      without      = VALUE #( number = |{ ls_type-bins_without }|
                                              state  = `Warning` )
                      examples     = concat_lines_of( table = lt_example
                                                      sep   = `, ` ) &&
                                     COND #( WHEN ls_type-bins_without > lines( lt_example ) THEN ` ...` ) ) INTO TABLE t_bin.
    ENDLOOP.
    bins_title = |Bins without a count in fiscal year { lv_year } per storage type ({ ls_stats-bins_without })|.

  ENDMETHOD.

  METHOD detail_show.

    CLEAR t_item.
    SPLIT key AT `/` INTO DATA(lv_document) DATA(lv_year).
    LOOP AT mt_item INTO DATA(ls_item) WHERE document = lv_document AND year = lv_year.
      DATA(lv_counted) = is_counted( ls_item-status ).
      INSERT VALUE #( item        = ls_item-item
                      bin         = ls_item-bin
                      object      = COND #( WHEN ls_item-product IS NOT INITIAL THEN ls_item-product
                                            ELSE |HU { ls_item-hu }| )
                      object_text = COND #( WHEN ls_item-product IS NOT INITIAL THEN ls_item-description
                                            ELSE `Handling unit as a whole` )
                      book        = COND #( WHEN ls_item-product IS NOT INITIAL
                                            THEN |{ zabaputil_cl_util_util_context=>conv_number_to_string_short( ls_item-book_quantity ) } { ls_item-unit }|
                                            ELSE `-` )
                      count_user  = COND #( WHEN ls_item-count_user IS NOT INITIAL THEN ls_item-count_user ELSE `-` )
                      state       = COND #( WHEN lv_counted = abap_true THEN `Success` ELSE `Warning` )
                      state_text  = status_text( ls_item-status ) ) INTO TABLE t_item.
    ENDLOOP.
    has_detail   = xsdbool( t_item IS NOT INITIAL ).
    detail_title = |Document { lv_document }/{ lv_year } - items with book quantity (business-api does not read the counted quantity yet)|.

  ENDMETHOD.

  METHOD is_counted.

    result = xsdbool( status = zcerp_if_ewm_pi_source=>cs_status-counted
                      OR status = zcerp_if_ewm_pi_source=>cs_status-recounted
                      OR status = zcerp_if_ewm_pi_source=>cs_status-posted ).

  ENDMETHOD.

  METHOD status_text.

    result = SWITCH #( status
                       WHEN zcerp_if_ewm_pi_source=>cs_status-active    THEN `to be counted`
                       WHEN zcerp_if_ewm_pi_source=>cs_status-counted   THEN `counted`
                       WHEN zcerp_if_ewm_pi_source=>cs_status-recounted THEN `recounted`
                       WHEN zcerp_if_ewm_pi_source=>cs_status-posted    THEN `posted`
                       WHEN zcerp_if_ewm_pi_source=>cs_status-inactive  THEN `inactive`
                       ELSE status ).

  ENDMETHOD.

  METHOD bins_without.

    LOOP AT bins INTO DATA(ls_bin).
      IF ls_bin-last_count IS NOT INITIAL AND ls_bin-last_count(4) >= year.
        CONTINUE.
      ENDIF.
      DATA(lv_counted) = abap_false.
      LOOP AT items INTO DATA(ls_item) WHERE bin = ls_bin-bin.
        IF is_counted( ls_item-status ) = abap_true.
          lv_counted = abap_true.
          EXIT.
        ENDIF.
      ENDLOOP.
      IF lv_counted = abap_false.
        INSERT ls_bin INTO TABLE result.
      ENDIF.
    ENDLOOP.

  ENDMETHOD.

  METHOD stats_of.

    DATA lt_doc  TYPE SORTED TABLE OF string WITH UNIQUE KEY table_line.
    DATA lt_open TYPE SORTED TABLE OF string WITH UNIQUE KEY table_line.

    LOOP AT items INTO DATA(ls_item) WHERE status <> zcerp_if_ewm_pi_source=>cs_status-inactive.
      result-items = result-items + 1.
      DATA(lv_key) = |{ ls_item-document }/{ ls_item-year }|.
      INSERT lv_key INTO TABLE lt_doc.
      IF is_counted( ls_item-status ) = abap_true.
        result-counted = result-counted + 1.
      ELSE.
        INSERT lv_key INTO TABLE lt_open.
      ENDIF.
    ENDLOOP.
    result-documents    = lines( lt_doc ).
    result-open_docs    = lines( lt_open ).
    result-bins         = lines( bins ).
    result-bins_without = lines( bins_without( items = items
                                               bins  = bins
                                               year  = year ) ).

  ENDMETHOD.

  METHOD types_of.

    DATA lt_type TYPE SORTED TABLE OF ty_s_type_count WITH UNIQUE KEY storage_type.

    DATA(lt_without) = bins_without( items = items
                                     bins  = bins
                                     year  = year ).

    LOOP AT bins INTO DATA(ls_bin).
      ASSIGN lt_type[ storage_type = ls_bin-storage_type ] TO FIELD-SYMBOL(<ls_type>).
      IF sy-subrc <> 0.
        INSERT VALUE #( storage_type = ls_bin-storage_type ) INTO TABLE lt_type ASSIGNING <ls_type>.
      ENDIF.
      IF line_exists( lt_without[ bin = ls_bin-bin ] ).
        <ls_type>-bins_without = <ls_type>-bins_without + 1.
      ELSE.
        <ls_type>-bins_counted = <ls_type>-bins_counted + 1.
      ENDIF.
    ENDLOOP.

    LOOP AT items INTO DATA(ls_item) WHERE status <> zcerp_if_ewm_pi_source=>cs_status-inactive.
      ASSIGN lt_type[ storage_type = ls_item-storage_type ] TO <ls_type>.
      IF sy-subrc <> 0.
        INSERT VALUE #( storage_type = ls_item-storage_type ) INTO TABLE lt_type ASSIGNING <ls_type>.
      ENDIF.
      IF is_counted( ls_item-status ) = abap_true.
        <ls_type>-counted = <ls_type>-counted + 1.
      ELSE.
        <ls_type>-open = <ls_type>-open + 1.
      ENDIF.
    ENDLOOP.

    result = lt_type.

  ENDMETHOD.

  METHOD documents_of.

    DATA lt_doc TYPE SORTED TABLE OF ty_s_document WITH UNIQUE KEY key.
    DATA lt_bins TYPE SORTED TABLE OF string WITH UNIQUE KEY table_line.

    LOOP AT items INTO DATA(ls_item).
      DATA(lv_key) = |{ ls_item-document }/{ ls_item-year }|.
      IF line_exists( lt_doc[ key = lv_key ] ).
        CONTINUE.
      ENDIF.
      DATA(lv_all) = 0.
      DATA(lv_counted) = 0.
      CLEAR lt_bins.
      LOOP AT items INTO DATA(ls_of_doc) WHERE document = ls_item-document AND year = ls_item-year
                                         AND status <> zcerp_if_ewm_pi_source=>cs_status-inactive.
        lv_all = lv_all + 1.
        IF is_counted( ls_of_doc-status ) = abap_true.
          lv_counted = lv_counted + 1.
        ENDIF.
        INSERT ls_of_doc-bin INTO TABLE lt_bins.
      ENDLOOP.
      DATA(lv_percent) = COND i( WHEN lv_all > 0 THEN lv_counted * 100 / lv_all ).
      DATA(lv_done) = xsdbool( lv_all > 0 AND lv_counted = lv_all ).
      DATA(lv_state) = COND string( WHEN lv_done = abap_true THEN `Success` ELSE `Warning` ).
      INSERT VALUE #( key      = lv_key
                      document = VALUE #( title = lv_key
                                          text  = COND #( WHEN ls_item-doc_type IS NOT INITIAL
                                                          THEN |Document type { ls_item-doc_type }, { lv_all } items|
                                                          ELSE |{ lv_all } items| ) )
                      year     = ls_item-year
                      bins     = concat_lines_of( table = lt_bins
                                                  sep   = `, ` )
                      items    = |{ lv_all }|
                      progress = VALUE #( displayvalue = |{ lv_counted } of { lv_all } counted|
                                          percentvalue = |{ lv_percent }|
                                          showvalue    = abap_true
                                          state        = lv_state
                                          visible      = abap_true )
                      status   = VALUE #( text  = COND #( WHEN lv_done = abap_true THEN `fully counted`
                                                          WHEN lv_counted = 0 THEN `not started`
                                                          ELSE `in counting` )
                                          state = lv_state ) ) INTO TABLE lt_doc.
    ENDLOOP.

    result = lt_doc.
    " the open documents first
    SORT result BY status-state DESCENDING key ASCENDING.

  ENDMETHOD.

ENDCLASS.
