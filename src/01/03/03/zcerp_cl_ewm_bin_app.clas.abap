"! <p class="shorttext synchronized" lang="en">Storage bins - the app</p>
"!
"! Start with: <em>?app_start=zcerp_cl_ewm_bin_app</em>
"! (with <em>&source=demo</em> for the sample warehouse, without a system,
"! and <em>&warehouse=...</em> to list its bins at once)
"!
"! The storage bins of a warehouse by storage type, aisle and bin (as
"! select-options): a list to set and remove the putaway block of the bins
"! ticked, and the mass
"! maintenance through spreadsheet - the list goes out as a workbook (the export
"! popup of ui-toolkit, z2ui5_cl_utk_pop_export), aisle and coordinates are
"! filled in there, and the workbook comes back (its import popup,
"! z2ui5_cl_utk_pop_import, which maps the columns by their headers). Before
"! anything is posted the app shows per row what will happen: a new bin, a
"! change, nothing, or why the row cannot be taken. The same mass
"! maintenance works without spreadsheet in a grid on the screen
"! (z2ui5_cl_cci_data_grid): the bins listed are edited there, a block
"! copied from a workbook is pasted, rows pasted below the last one are new
"! bins - and the grid is checked into the same preview. The screen and
"! the code are English.
"!
"! The bins come from a <em>zcerp_if_ewm_bin_source</em>:
"! zcerp_cl_ewm_bin_source_live, which reads and posts through business-api.
"! With <em>source=demo</em> business-api answers with its mock - the bins
"! of the sample warehouse W100 (zcerp_cl_99_app_source, set in every
"! roundtrip), created, changed and blocked there as well.
CLASS zcerp_cl_ewm_bin_app DEFINITION
  INHERITING FROM zcerp_cl_99_app
  PUBLIC
  FINAL
  CREATE PUBLIC.

  PUBLIC SECTION.

    CONSTANTS:
      "! What a row of the workbook becomes
      BEGIN OF c_action,
        create    TYPE string VALUE `NEW`,
        change    TYPE string VALUE `CHANGE`,
        unchanged TYPE string VALUE `SAME`,
        error     TYPE string VALUE `ERROR`,
      END OF c_action.

    " a row of the workbook: the columns as typed, checked by preview_of( )
    TYPES:
      BEGIN OF ty_s_upload,
        bin          TYPE string,
        storage_type TYPE string,
        aisle        TYPE string,
        x            TYPE string,
        y            TYPE string,
      END OF ty_s_upload.
    TYPES ty_t_upload TYPE STANDARD TABLE OF ty_s_upload WITH EMPTY KEY.

    " ONLY bound data here - PUBLIC attributes are serialized every roundtrip
    TYPES:
      BEGIN OF ty_s_row,
        selected      TYPE abap_bool,
        bin           TYPE string,
        storage_type  TYPE string,
        section       TYPE string,
        aisle         TYPE string,
        x             TYPE string,
        y             TYPE string,
        putaway_block TYPE abap_bool,
        block_text    TYPE string,
        block_state   TYPE string,
        occupied      TYPE string,
      END OF ty_s_row.
    TYPES ty_t_row TYPE STANDARD TABLE OF ty_s_row WITH EMPTY KEY.

    TYPES:
      BEGIN OF ty_s_preview,
        bin          TYPE string,
        storage_type TYPE string,
        aisle        TYPE string,
        x            TYPE string,
        y            TYPE string,
        "! a value of c_action
        action       TYPE string,
        action_text  TYPE string,
        state        TYPE string,
        message      TYPE string,
      END OF ty_s_preview.
    TYPES ty_t_preview TYPE STANDARD TABLE OF ty_s_preview WITH EMPTY KEY.

    DATA warehouse     TYPE string.
    " storage type, aisle and bin as select-options
    DATA selection     TYPE REF TO z2ui5_cl_utk_var_filter.
    DATA t_row         TYPE ty_t_row.
    DATA list_title    TYPE string.
    DATA t_preview     TYPE ty_t_preview.
    " the mass maintenance in the grid, while it is open
    DATA t_grid        TYPE ty_t_upload.
    DATA t_grid_column TYPE z2ui5_cl_cci_data_grid=>ty_t_column.
    DATA t_grid_change TYPE z2ui5_cl_cci_data_grid=>ty_t_change.
    DATA has_grid      TYPE abap_bool.
    DATA grid_info     TYPE string.
    DATA preview_title TYPE string.
    DATA has_preview   TYPE abap_bool.

    "! What every row of a workbook would do: a new bin, a change of aisle
    "! or coordinates, nothing - or why it cannot be taken (no bin, an
    "! unknown storage type, a coordinate that is no number, a bin twice).
    "! A bin that exists keeps its storage type; another one in the
    "! workbook is an error.
    CLASS-METHODS preview_of
      IMPORTING
        rows          TYPE ty_t_upload
        bins          TYPE zcerp_if_ewm_bin_source=>ty_t_bin
        types         TYPE zcerp_if_ewm_bin_source=>ty_t_type
      RETURNING
        VALUE(result) TYPE ty_t_preview.

    "! A coordinate as typed - a comma or a point, blanks around - and
    "! whether it is one; empty is 0
    CLASS-METHODS coordinate_of
      IMPORTING
        val      TYPE string
      EXPORTING
        result   TYPE zcerp_if_ewm_bin_source=>ty_coordinate
        is_valid TYPE abap_bool.

    "! The columns of the grid: bin, storage type (the types of the
    "! warehouse to choose), aisle, X and Y - all of them editable
    CLASS-METHODS grid_columns_of
      IMPORTING
        types         TYPE zcerp_if_ewm_bin_source=>ty_t_type
      RETURNING
        VALUE(result) TYPE z2ui5_cl_cci_data_grid=>ty_t_column.

    "! The bins of a preview that an action posts, as the source takes them
    CLASS-METHODS bins_of_preview
      IMPORTING
        preview       TYPE ty_t_preview
        action        TYPE string
        bins          TYPE zcerp_if_ewm_bin_source=>ty_t_bin
      RETURNING
        VALUE(result) TYPE zcerp_if_ewm_bin_source=>ty_t_bin.

  PROTECTED SECTION.
    METHODS app_main REDEFINITION.
    DATA client      TYPE REF TO z2ui5_if_client.
    " demo: business-api answers with its mock - anything else: the system
    " the bins as read last, for the preview
    DATA mt_bin      TYPE zcerp_if_ewm_bin_source=>ty_t_bin.
    DATA mt_type     TYPE zcerp_if_ewm_bin_source=>ty_t_type.
    " the upload popup is open
    DATA mv_upload   TYPE abap_bool.

    METHODS view_display.
    METHODS on_event.
    METHODS bins_load.
    METHODS types_load.
    METHODS block
      IMPORTING
        val TYPE abap_bool.
    METHODS workbook_download.
    METHODS upload_take.
    "! The columns of the workbook - the fields of ty_s_upload and their
    "! headers, by which the import maps a column
    CLASS-METHODS workbook_fields
      RETURNING
        VALUE(result) TYPE z2ui5_cl_utk_pop_import=>ty_t_field.
    METHODS grid_open.
    METHODS grid_check.
    "! The preview of rows of a workbook or of the grid, named by where
    "! they come from
    METHODS preview_set
      IMPORTING
        rows TYPE ty_t_upload
        name TYPE string.
    METHODS preview_post.
    METHODS messages_show
      IMPORTING
        messages TYPE string_table
        is_error TYPE abap_bool.

  PRIVATE SECTION.

    " the source - what it reads, a system or the sample data, is said by
    " zcerp_cl_99_app_source at the start of the roundtrip
    METHODS source
      RETURNING
        VALUE(result) TYPE REF TO zcerp_if_ewm_bin_source.
ENDCLASS.


CLASS zcerp_cl_ewm_bin_app IMPLEMENTATION.

  METHOD app_main.

    me->client = client.

    IF client->check_on_init( ).
      warehouse = to_upper( condense( client->get_start_param( `warehouse` ) ) ).
      IF warehouse IS INITIAL.
        warehouse = user_default( `/SCWM/LGN` ).
      ENDIF.
      selection = z2ui5_cl_utk_var_filter=>factory_by_fields(
          fields = VALUE #( ( name = `STORAGE_TYPE` label = `Storage type` )
                            ( name = `AISLE`        label = `Aisle` )
                            ( name = `BIN`          label = `Storage bin` ) )
          langu  = `E`
          app    = zabaputil_cl_util_util_context=>rtti_get_classname_by_ref( me ) ).
      IF warehouse IS NOT INITIAL.
        types_load( ).
        bins_load( ).
      ELSE.
        strip->set( `Please enter a warehouse number and search.` ).
      ENDIF.
      view_display( ).
    ELSEIF client->check_on_navigated( ).
      " back from the dialog of a select-option or the upload popup
      IF selection->main( client ) = abap_false AND mv_upload = abap_true.
        mv_upload = abap_false.
        upload_take( ).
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

    DATA(box) = zcerp_cl_99_showcase=>workspace( page = page app = `ZCERP_CL_EWM_BIN_APP`
        title = `Maintain storage bins` ).

    selection->set_output( client = client
                           view   = box ).

    box->ele( `HBox`
        )->a( n = `alignItems` v = `End`
        )->a( n = `wrap`       v = `Wrap`
        )->a( n = `class`      v = `sapUiSmallMarginTop`

        )->ele( `VBox`
            )->a( n = `class` v = `sapUiSmallMarginEnd`
            )->tag( `Label`
                )->a( n = `text`     v = `Warehouse number`
                )->a( n = `labelFor` v = `warehouse`
            )->tag( `Input`
                )->a( n = `id`     v = `warehouse`
                )->a( n = `value`  v = client->_bind( warehouse )
                )->a( n = `width`  v = `6rem`
                )->a( n = `submit` v = client->_event( `SEARCH` )
        )->end(

        )->tag( `Button`
            )->a( n = `text`  v = `Search`
            )->a( n = `icon`  v = `sap-icon://search`
            )->a( n = `type`  v = `Emphasized`
            )->a( n = `press` v = client->_event( `SEARCH` ) ).

    strip->set_output( client      = client
                       view        = box
                       style_class = `sapUiSmallMarginTop` ).

    " the mass maintenance in the grid, while it is open
    DATA(grid) = box->ele( `VBox`
        )->a( n = `visible` v = client->_bind( has_grid )
        )->a( n = `class`   v = `sapUiSmallMarginTop` ).

    grid->ele( `OverflowToolbar`
        )->tag( `Title`
            )->a( n = `text` v = `Maintain storage bins in bulk`
        )->tag( `Text`
            )->a( n = `text` v = client->_bind( grid_info )
        )->tag( `ToolbarSpacer`
        )->tag( `Button`
            )->a( n = `text`  v = `Inspect`
            )->a( n = `icon`  v = `sap-icon://inspection`
            )->a( n = `type`  v = `Emphasized`
            )->a( n = `press` v = client->_event( `GRID_CHECK` )
        )->tag( `Button`
            )->a( n = `text`  v = `Close`
            )->a( n = `icon`  v = `sap-icon://decline`
            )->a( n = `press` v = client->_event( `GRID_CLOSE` ) ).

    z2ui5_cl_cci_data_grid=>render(
        view     = grid
        columns  = client->_bind( t_grid_column )
        rows     = client->_bind( t_grid )
        changes  = client->_bind( t_grid_change )
        groupby  = `STORAGE_TYPE`
        addrows  = `true`
        language = `en`
        height   = `360px`
        change   = client->_event( val   = `GRID_CHANGE`
                                   t_arg = VALUE #( ( `${$parameters>/count}` )
                                                    ( `${$parameters>/added}` )
                                                    ( `${$parameters>/action}` ) ) ) ).

    " the preview of a workbook, while there is one
    box->ele( `Table`
        )->a( n = `visible` v = client->_bind( has_preview )
        )->a( n = `items`   v = client->_bind( t_preview )
        )->a( n = `class`   v = `sapUiSmallMarginTop`

        )->ele( `headerToolbar`
            )->ele( `OverflowToolbar`
                )->tag( `Title`
                    )->a( n = `text` v = client->_bind( preview_title )
                )->tag( `ToolbarSpacer`
                )->tag( `Button`
                    )->a( n = `text`  v = `Post`
                    )->a( n = `icon`  v = `sap-icon://accept`
                    )->a( n = `type`  v = `Emphasized`
                    )->a( n = `press` v = client->_event( `PREVIEW_POST` )
                )->tag( `Button`
                    )->a( n = `text`  v = `Discard`
                    )->a( n = `icon`  v = `sap-icon://decline`
                    )->a( n = `press` v = client->_event( `PREVIEW_DROP` )
            )->end(
        )->end(

        )->ele( `columns`
            )->ele( `Column`
                )->tag( `Text`
                    )->a( n = `text` v = `Storage bin`
            )->end(
            )->ele( `Column`
                )->tag( `Text`
                    )->a( n = `text` v = `Storage type`
            )->end(
            )->ele( `Column`
                )->tag( `Text`
                    )->a( n = `text` v = `Aisle`
            )->end(
            )->ele( `Column`
                )->a( n = `hAlign` v = `End`

                )->tag( `Text`
                    )->a( n = `text` v = `X`
            )->end(
            )->ele( `Column`
                )->a( n = `hAlign` v = `End`

                )->tag( `Text`
                    )->a( n = `text` v = `Y`
            )->end(
            )->ele( `Column`
                )->tag( `Text`
                    )->a( n = `text` v = `Will be`
            )->end(
            )->ele( `Column`
                )->tag( `Text`
                    )->a( n = `text` v = `Note`
            )->end(
        )->end(

        )->ele( `items`
            )->ele( `ColumnListItem`
                )->tag( `Text`
                    )->a( n = `text` v = `{BIN}`
                )->tag( `Text`
                    )->a( n = `text` v = `{STORAGE_TYPE}`
                )->tag( `Text`
                    )->a( n = `text` v = `{AISLE}`
                )->tag( `Text`
                    )->a( n = `text` v = `{X}`
                )->tag( `Text`
                    )->a( n = `text` v = `{Y}`
                )->tag( `ObjectStatus`
                    )->a( n = `text`  v = `{ACTION_TEXT}`
                    )->a( n = `state` v = `{STATE}`
                )->tag( `Text`
                    )->a( n = `text` v = `{MESSAGE}` ).

    " the bins
    box->ele( `Table`
        )->a( n = `items` v = client->_bind( t_row )
        )->a( n = `mode`  v = `MultiSelect`
        )->a( n = `class` v = `sapUiSmallMarginTop`

        )->ele( `headerToolbar`
            )->ele( `OverflowToolbar`
                )->tag( `Title`
                    )->a( n = `text` v = client->_bind( list_title )
                )->tag( `ToolbarSpacer`
                )->tag( `Button`
                    )->a( n = `text`  v = `Set putaway block`
                    )->a( n = `icon`  v = `sap-icon://locked`
                    )->a( n = `press` v = client->_event( `BLOCK` )
                )->tag( `Button`
                    )->a( n = `text`  v = `Remove block`
                    )->a( n = `icon`  v = `sap-icon://unlocked`
                    )->a( n = `press` v = client->_event( `UNBLOCK` )
                )->tag( `Button`
                    )->a( n = `text`  v = `Maintain in bulk`
                    )->a( n = `icon`  v = `sap-icon://table-view`
                    )->a( n = `press` v = client->_event( `GRID_OPEN` )
                )->tag( `Button`
                    )->a( n = `text`  v = `As spreadsheet`
                    )->a( n = `icon`  v = `sap-icon://excel-attachment`
                    )->a( n = `press` v = client->_event( `DOWNLOAD` )
                )->tag( `Button`
                    )->a( n = `text`  v = `Upload spreadsheet`
                    )->a( n = `icon`  v = `sap-icon://upload`
                    )->a( n = `press` v = client->_event( `UPLOAD` )
            )->end(
        )->end(

        )->ele( `columns`
            )->ele( `Column`
                )->tag( `Text`
                    )->a( n = `text` v = `Storage bin`
            )->end(
            )->ele( `Column`
                )->tag( `Text`
                    )->a( n = `text` v = `Storage type`
            )->end(
            )->ele( `Column`
                )->tag( `Text`
                    )->a( n = `text` v = `Area`
            )->end(
            )->ele( `Column`
                )->tag( `Text`
                    )->a( n = `text` v = `Aisle`
            )->end(
            )->ele( `Column`
                )->a( n = `hAlign` v = `End`

                )->tag( `Text`
                    )->a( n = `text` v = `X`
            )->end(
            )->ele( `Column`
                )->a( n = `hAlign` v = `End`

                )->tag( `Text`
                    )->a( n = `text` v = `Y`
            )->end(
            )->ele( `Column`
                )->tag( `Text`
                    )->a( n = `text` v = `Putaway`
            )->end(
            )->ele( `Column`
                )->tag( `Text`
                    )->a( n = `text` v = `Occupied`
            )->end(
        )->end(

        )->ele( `items`
            )->ele( `ColumnListItem`
                )->a( n = `selected` v = `{SELECTED}`

                )->tag( `Text`
                    )->a( n = `text` v = `{BIN}`
                )->tag( `Text`
                    )->a( n = `text` v = `{STORAGE_TYPE}`
                )->tag( `Text`
                    )->a( n = `text` v = `{SECTION}`
                )->tag( `Text`
                    )->a( n = `text` v = `{AISLE}`
                )->tag( `Text`
                    )->a( n = `text` v = `{X}`
                )->tag( `Text`
                    )->a( n = `text` v = `{Y}`
                )->tag( `ObjectStatus`
                    )->a( n = `text`  v = `{BLOCK_TEXT}`
                    )->a( n = `state` v = `{BLOCK_STATE}`
                )->tag( `Text`
                    )->a( n = `text` v = `{OCCUPIED}` ).

    client->view_display( view->stringify( ) ).

  ENDMETHOD.

  METHOD on_event.

    " the line type the import popup reads the workbook into
    DATA lt_upload TYPE ty_t_upload.

    CASE client->get_event( ).
      WHEN `SEARCH`.
        warehouse = to_upper( condense( warehouse ) ).
        IF mt_type IS INITIAL.
          types_load( ).
        ENDIF.
        bins_load( ).
      WHEN `BLOCK`.
        block( abap_true ).
      WHEN `UNBLOCK`.
        block( abap_false ).
      WHEN `DOWNLOAD`.
        workbook_download( ).
      WHEN `UPLOAD`.
        IF warehouse IS INITIAL OR mt_bin IS INITIAL AND mt_type IS INITIAL.
          strip->set( val  = `Please enter a warehouse number and search first.`
                      type = `Warning` ).
          RETURN.
        ENDIF.
        " the import popup of ui-toolkit reads the file, maps its columns by
        " the header row and shows the rows before they are taken
        mv_upload = abap_true.
        client->nav_app_call( z2ui5_cl_utk_pop_import=>factory( i_tab                 = lt_upload
                                                                i_fields              = workbook_fields( )
                                                                i_title               = `Upload spreadsheet`
                                                                i_text                = `Workbook (.xlsx or .csv) with the columns storage bin, storage type, aisle, X and Y:`
                                                                i_button_text_confirm = `Inspect`
                                                                i_button_text_cancel  = `Cancel` ) ).
      WHEN `GRID_OPEN`.
        grid_open( ).
      WHEN `GRID_CHANGE`.
        DATA(lv_added) = CONV i( client->get_event_arg( 2 ) ).
        grid_info = |{ lines( t_grid ) } rows - last { client->get_event_arg( ) } cells changed|.
        IF lv_added > 0.
          grid_info = |{ grid_info }, { lv_added } new rows|.
        ENDIF.
        grid_info = |{ grid_info }.|.
      WHEN `GRID_CHECK`.
        grid_check( ).
      WHEN `GRID_CLOSE`.
        CLEAR: t_grid, t_grid_change, grid_info.
        has_grid = abap_false.
      WHEN `PREVIEW_POST`.
        preview_post( ).
      WHEN `PREVIEW_DROP`.
        CLEAR: t_preview, preview_title.
        has_preview = abap_false.
        strip->clear( ).
    ENDCASE.

  ENDMETHOD.

  METHOD types_load.

    CLEAR mt_type.
    IF warehouse IS INITIAL.
      RETURN.
    ENDIF.

    source( )->types_read( EXPORTING warehouse = warehouse
                           IMPORTING types     = mt_type
                                     messages  = DATA(lt_message) ).
    IF lt_message IS NOT INITIAL.
      strip->set_texts( val  = lt_message
                        type = `Error` ).
    ENDIF.

  ENDMETHOD.

  METHOD bins_load.

    CLEAR: t_row, mt_bin, list_title.
    strip->clear( ).

    IF warehouse IS INITIAL.
      strip->set( val  = `Please enter a warehouse number.`
                  type = `Warning` ).
      RETURN.
    ENDIF.

    TRY.
        source( )->bins_read( EXPORTING warehouse = warehouse
                                        filter    = VALUE #( storage_type = selection->range( name  = `STORAGE_TYPE`
                                                                                                  upper = abap_true )
                                                             aisle        = selection->range( name  = `AISLE`
                                                                                                  upper = abap_true )
                                                             bin          = selection->range( name  = `BIN`
                                                                                                  upper = abap_true ) )
                              IMPORTING bins      = mt_bin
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

    SORT mt_bin BY storage_type bin.
    LOOP AT mt_bin INTO DATA(ls_bin).
      INSERT VALUE #( bin           = ls_bin-bin
                      storage_type  = ls_bin-storage_type
                      section       = ls_bin-section
                      aisle         = ls_bin-aisle
                      x             = zabaputil_cl_util_util_context=>conv_number_to_string_short( val = ls_bin-x zero_as_blank = abap_true )
                      y             = zabaputil_cl_util_util_context=>conv_number_to_string_short( val = ls_bin-y zero_as_blank = abap_true )
                      putaway_block = ls_bin-putaway_block
                      block_text    = COND #( WHEN ls_bin-putaway_block = abap_true THEN `blocked` ELSE `free` )
                      block_state   = COND #( WHEN ls_bin-putaway_block = abap_true THEN `Error` ELSE `Success` )
                      occupied      = COND #( WHEN ls_bin-occupied = abap_true THEN `yes` ) ) INTO TABLE t_row.
    ENDLOOP.
    list_title = |Storage bins in warehouse { warehouse } ({ lines( t_row ) })|.

  ENDMETHOD.

  METHOD block.

    DATA lt_bin TYPE string_table.

    LOOP AT t_row INTO DATA(ls_row) WHERE selected = abap_true.
      INSERT ls_row-bin INTO TABLE lt_bin.
    ENDLOOP.
    IF lt_bin IS INITIAL.
      strip->set( val  = `Please tick storage bins.`
                  type = `Warning` ).
      RETURN.
    ENDIF.

    source( )->block_set( EXPORTING warehouse = warehouse
                                    bins      = lt_bin
                                    block     = val
                          IMPORTING messages  = DATA(lt_message)
                                    is_error  = DATA(lv_error) ).
    IF lv_error = abap_false.
      bins_load( ).
    ENDIF.
    messages_show( messages = lt_message
                   is_error = lv_error ).

  ENDMETHOD.

  METHOD workbook_download.

    DATA lt_upload TYPE ty_t_upload.

    LOOP AT mt_bin INTO DATA(ls_bin).
      INSERT VALUE #( bin          = ls_bin-bin
                      storage_type = ls_bin-storage_type
                      aisle        = ls_bin-aisle
                      x            = zabaputil_cl_util_util_context=>conv_number_to_string_short( val = ls_bin-x zero_as_blank = abap_true )
                      y            = zabaputil_cl_util_util_context=>conv_number_to_string_short( val = ls_bin-y zero_as_blank = abap_true ) )
             INTO TABLE lt_upload.
    ENDLOOP.

    " the export popup of ui-toolkit writes the workbook and downloads it
    TRY.
        DATA(lo_export) = z2ui5_cl_utk_pop_export=>factory( i_tab       = lt_upload
                                                            i_fields    = CORRESPONDING #( workbook_fields( ) )
                                                            i_file_name = |storage-bins-{ warehouse }.xlsx| ).
      CATCH cx_root INTO DATA(lx_error).
        strip->set( val  = lx_error->get_text( )
                    type = `Error` ).
        RETURN.
    ENDTRY.

    client->nav_app_call( lo_export ).

  ENDMETHOD.

  METHOD upload_take.

    FIELD-SYMBOLS <lt_upload> TYPE ty_t_upload.

    DATA(lo_import) = CAST z2ui5_cl_utk_pop_import( client->get_app_prev( ) ).
    IF lo_import->check_confirmed( ) = abap_false.
      RETURN.
    ENDIF.
    DATA(lr_upload) = lo_import->value( ).
    ASSIGN lr_upload->* TO <lt_upload>.

    preview_set( rows = <lt_upload>
                 name = lo_import->result( )-file_name ).

  ENDMETHOD.

  METHOD workbook_fields.

    result = VALUE #( ( name = `BIN`          label = `Storage bin` )
                      ( name = `STORAGE_TYPE` label = `Storage type` )
                      ( name = `AISLE`        label = `Aisle` )
                      ( name = `X`            label = `X` )
                      ( name = `Y`            label = `Y` ) ).

  ENDMETHOD.

  METHOD grid_open.

    IF warehouse IS INITIAL OR mt_bin IS INITIAL AND mt_type IS INITIAL.
      strip->set( val  = `Please enter a warehouse number and search first.`
                  type = `Warning` ).
      RETURN.
    ENDIF.

    CLEAR: t_grid, t_grid_change.
    LOOP AT mt_bin INTO DATA(ls_bin).
      INSERT VALUE #( bin          = ls_bin-bin
                      storage_type = ls_bin-storage_type
                      aisle        = ls_bin-aisle
                      x            = zabaputil_cl_util_util_context=>conv_number_to_string_short( val = ls_bin-x zero_as_blank = abap_true )
                      y            = zabaputil_cl_util_util_context=>conv_number_to_string_short( val = ls_bin-y zero_as_blank = abap_true ) )
             INTO TABLE t_grid.
    ENDLOOP.
    t_grid_column = grid_columns_of( mt_type ).
    grid_info = |{ lines( t_grid ) } rows. Overwrite cells, paste from spreadsheet (Ctrl+V) - rows below the last one become new storage bins.|.
    has_grid  = abap_true.

  ENDMETHOD.

  METHOD grid_check.

    preview_set( rows = t_grid
                 name = `Grid` ).

  ENDMETHOD.

  METHOD grid_columns_of.

    DATA lt_type TYPE string_table.

    LOOP AT types INTO DATA(ls_type).
      INSERT ls_type-storage_type INTO TABLE lt_type.
    ENDLOOP.

    result = VALUE #( editable = abap_true
                      ( field = `BIN`          title = `Storage bin` frozen = abap_true min_width = `10rem` header_filter = abap_true )
                      ( field = `STORAGE_TYPE` title = `Storage type`   type = z2ui5_cl_cci_data_grid=>cs_type-select
                        options = concat_lines_of( table = lt_type
                                                   sep   = `,` ) calc = z2ui5_cl_cci_data_grid=>cs_calc-count )
                      ( field = `AISLE`        title = `Aisle`       header_filter = abap_true )
                      ( field = `X`            title = `X`          align = `right` )
                      ( field = `Y`            title = `Y`          align = `right` ) ).

  ENDMETHOD.

  METHOD preview_set.

    t_preview = preview_of( rows  = rows
                            bins  = mt_bin
                            types = mt_type ).
    has_preview = xsdbool( t_preview IS NOT INITIAL ).

    DATA(lv_new)    = REDUCE i( INIT n = 0 FOR p IN t_preview WHERE ( action = c_action-create ) NEXT n = n + 1 ).
    DATA(lv_change) = REDUCE i( INIT n = 0 FOR p IN t_preview WHERE ( action = c_action-change ) NEXT n = n + 1 ).
    DATA(lv_error)  = REDUCE i( INIT n = 0 FOR p IN t_preview WHERE ( action = c_action-error ) NEXT n = n + 1 ).
    preview_title = |{ name }: { lv_new } new, { lv_change } changed, { lv_error } with errors|.
    strip->set( val  = COND string( WHEN lv_error > 0
                                    THEN `Rows with errors are skipped when posting.`
                                    ELSE `Please check and post.` )
                type = COND string( WHEN lv_error > 0 THEN `Warning` ELSE `Information` ) ).

  ENDMETHOD.

  METHOD preview_post.

    DATA lt_message TYPE string_table.
    DATA lv_failed  TYPE abap_bool.

    " the bins as the list has them now: the preview was checked against it
    DATA(lt_create) = bins_of_preview( preview = t_preview
                                       action  = c_action-create
                                       bins    = mt_bin ).
    DATA(lt_change) = bins_of_preview( preview = t_preview
                                       action  = c_action-change
                                       bins    = mt_bin ).
    IF lt_create IS INITIAL AND lt_change IS INITIAL.
      strip->set( val  = `Nothing to post.`
                  type = `Warning` ).
      RETURN.
    ENDIF.

    IF lt_create IS NOT INITIAL.
      source( )->bins_create( EXPORTING warehouse = warehouse
                                        bins      = lt_create
                              IMPORTING messages  = DATA(lt_create_message)
                                        is_error  = DATA(lv_create_error) ).
      INSERT LINES OF lt_create_message INTO TABLE lt_message.
      lv_failed = xsdbool( lv_failed = abap_true OR lv_create_error = abap_true ).
    ENDIF.
    IF lt_change IS NOT INITIAL.
      source( )->bins_change( EXPORTING warehouse = warehouse
                                        bins      = lt_change
                              IMPORTING messages  = DATA(lt_change_message)
                                        is_error  = DATA(lv_change_error) ).
      INSERT LINES OF lt_change_message INTO TABLE lt_message.
      lv_failed = xsdbool( lv_failed = abap_true OR lv_change_error = abap_true ).
    ENDIF.

    IF lv_failed = abap_false.
      CLEAR: t_preview, preview_title.
      has_preview = abap_false.
    ENDIF.
    bins_load( ).
    " the grid shows the bins as they are now
    IF has_grid = abap_true AND lv_failed = abap_false.
      grid_open( ).
    ENDIF.
    messages_show( messages = lt_message
                   is_error = lv_failed ).

  ENDMETHOD.

  METHOD messages_show.

    strip->set_texts( val  = messages
                      type = COND string( WHEN is_error = abap_true THEN `Error` ELSE `Success` ) ).

  ENDMETHOD.

  METHOD coordinate_of.

    CLEAR: result, is_valid.

    DATA(lv_text) = condense( val ).
    IF lv_text IS INITIAL.
      is_valid = abap_true.
      RETURN.
    ENDIF.

    REPLACE ALL OCCURRENCES OF `,` IN lv_text WITH `.`.
    IF NOT matches( val = lv_text regex = `-?\d+(\.\d+)?` ).
      RETURN.
    ENDIF.

    result   = CONV decfloat34( lv_text ).
    is_valid = abap_true.

  ENDMETHOD.

  METHOD preview_of.

    DATA lt_seen TYPE string_table.

    LOOP AT rows INTO DATA(ls_row).

      DATA(ls_preview) = VALUE ty_s_preview( bin          = to_upper( condense( ls_row-bin ) )
                                             storage_type = to_upper( condense( ls_row-storage_type ) )
                                             aisle        = to_upper( condense( ls_row-aisle ) )
                                             x            = condense( ls_row-x )
                                             y            = condense( ls_row-y ) ).

      " an empty row of the workbook is no row
      IF ls_preview-bin IS INITIAL AND ls_preview-storage_type IS INITIAL AND ls_preview-aisle IS INITIAL
         AND ls_preview-x IS INITIAL AND ls_preview-y IS INITIAL.
        CONTINUE.
      ENDIF.

      coordinate_of( EXPORTING val      = ls_row-x
                     IMPORTING result   = DATA(lv_x)
                               is_valid = DATA(lv_x_valid) ).
      coordinate_of( EXPORTING val      = ls_row-y
                     IMPORTING result   = DATA(lv_y)
                               is_valid = DATA(lv_y_valid) ).
      DATA(ls_bin) = VALUE #( bins[ bin = ls_preview-bin ] OPTIONAL ).

      IF ls_preview-bin IS INITIAL.
        ls_preview-message = `No storage bin.`.
      ELSEIF line_exists( lt_seen[ table_line = ls_preview-bin ] ).
        ls_preview-message = `Storage bin appears more than once in the file.`.
      ELSEIF lv_x_valid = abap_false OR lv_y_valid = abap_false.
        ls_preview-message = `X and Y must be numbers.`.
      ELSEIF ls_bin IS INITIAL AND ls_preview-storage_type IS INITIAL.
        ls_preview-message = `New storage bin without a storage type.`.
      ELSEIF ls_bin IS INITIAL AND NOT line_exists( types[ storage_type = ls_preview-storage_type ] ).
        ls_preview-message = |Storage type { ls_preview-storage_type } does not exist in the warehouse.|.
      ELSEIF ls_bin IS NOT INITIAL AND ls_preview-storage_type IS NOT INITIAL AND ls_preview-storage_type <> ls_bin-storage_type.
        ls_preview-message = |The storage bin is in storage type { ls_bin-storage_type } - the storage type is not changed here.|.
      ENDIF.

      IF ls_preview-bin IS NOT INITIAL.
        INSERT ls_preview-bin INTO TABLE lt_seen.
      ENDIF.

      IF ls_preview-message IS NOT INITIAL.
        ls_preview-action = c_action-error.
      ELSEIF ls_bin IS INITIAL.
        ls_preview-action = c_action-create.
      ELSEIF ls_bin-aisle <> ls_preview-aisle OR ls_bin-x <> lv_x OR ls_bin-y <> lv_y.
        ls_preview-action = c_action-change.
        IF ls_bin-occupied = abap_true.
          ls_preview-message = `Occupied - only the aisle and the coordinates change.`.
        ENDIF.
      ELSE.
        ls_preview-action = c_action-unchanged.
      ENDIF.

      ls_preview-action_text = SWITCH #( ls_preview-action
                                         WHEN c_action-create    THEN `new`
                                         WHEN c_action-change    THEN `changed`
                                         WHEN c_action-unchanged THEN `unchanged`
                                         ELSE `Error` ).
      ls_preview-state = SWITCH #( ls_preview-action
                                   WHEN c_action-create    THEN `Success`
                                   WHEN c_action-change    THEN `Warning`
                                   WHEN c_action-unchanged THEN `None`
                                   ELSE `Error` ).
      INSERT ls_preview INTO TABLE result.

    ENDLOOP.

  ENDMETHOD.

  METHOD bins_of_preview.

    LOOP AT preview INTO DATA(ls_preview) WHERE action = action.

      coordinate_of( EXPORTING val    = ls_preview-x
                     IMPORTING result = DATA(lv_x) ).
      coordinate_of( EXPORTING val    = ls_preview-y
                     IMPORTING result = DATA(lv_y) ).

      " a change keeps everything the workbook does not name
      DATA(ls_bin) = VALUE #( bins[ bin = ls_preview-bin ] OPTIONAL ).
      ls_bin-bin   = ls_preview-bin.
      ls_bin-aisle = ls_preview-aisle.
      ls_bin-x     = lv_x.
      ls_bin-y     = lv_y.
      IF ls_bin-storage_type IS INITIAL.
        ls_bin-storage_type = ls_preview-storage_type.
      ENDIF.
      INSERT ls_bin INTO TABLE result.

    ENDLOOP.

  ENDMETHOD.

  METHOD source.

    result = NEW zcerp_cl_ewm_bin_source_live( ).

  ENDMETHOD.

ENDCLASS.
