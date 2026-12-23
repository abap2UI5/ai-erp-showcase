"! <p class="shorttext synchronized" lang="en">Reprint labels - the app</p>
"!
"! Start with: <em>?app_start=zcerp_cl_ewm_lbl_app</em>
"! (with <em>&source=demo</em> for the sample warehouse, without a system,
"! and <em>&warehouse=...</em> to start in a warehouse)
"!
"! Labels again, for handling units and for bins. Handling units: the ones
"! on a bin or typed or scanned by their number, with what they hold;
"! bins: storage types and bins as select-options. The labels of the rows
"! ticked are drawn as one PDF (zcerp_cl_ewm_lbl_form, abap-pdf) and shown
"! beside the list (z2ui5_cl_cci_doc_preview) - from there it is printed
"! or downloaded in the browser. The label of a handling unit is printed
"! by EWM on the printer of a work center as well. The screen is German,
"! the code is English.
"!
"! The handling units and bins come from a <em>zcerp_if_ewm_lbl_source</em>:
"! zcerp_cl_ewm_lbl_source_live, which reads and prints through
"! business-api. With <em>source=demo</em> business-api answers with its
"! mock - the sample warehouse W100 (zcerp_cl_99_app_source, set in every
"! roundtrip).
CLASS zcerp_cl_ewm_lbl_app DEFINITION
  INHERITING FROM zcerp_cl_99_app
  PUBLIC
  FINAL
  CREATE PUBLIC.

  PUBLIC SECTION.

    CONSTANTS:
      "! What the labels are of
      BEGIN OF cs_kind,
        hu  TYPE string VALUE `HU`,
        bin TYPE string VALUE `BIN`,
      END OF cs_kind.

    " ONLY bound data here - PUBLIC attributes are serialized every roundtrip
    TYPES:
      BEGIN OF ty_s_hu_row,
        selected     TYPE abap_bool,
        hu           TYPE string,
        bin          TYPE string,
        storage_type TYPE string,
        packaging    TYPE string,
        weight       TYPE string,
        content      TYPE string,
      END OF ty_s_hu_row.
    TYPES ty_t_hu_row TYPE STANDARD TABLE OF ty_s_hu_row WITH EMPTY KEY.

    TYPES:
      BEGIN OF ty_s_bin_row,
        selected     TYPE abap_bool,
        bin          TYPE string,
        storage_type TYPE string,
        section      TYPE string,
        aisle        TYPE string,
      END OF ty_s_bin_row.
    TYPES ty_t_bin_row TYPE STANDARD TABLE OF ty_s_bin_row WITH EMPTY KEY.

    DATA warehouse    TYPE string.
    DATA kind         TYPE string VALUE `HU`.
    " handling units: a bin, or numbers typed or scanned
    DATA hu_bin       TYPE string.
    DATA hu_numbers   TYPE string.
    DATA workstation  TYPE string.
    DATA t_hu         TYPE ty_t_hu_row.
    " bins: storage type and bin as select-options
    DATA selection    TYPE REF TO z2ui5_cl_utk_var_filter.
    DATA t_bin        TYPE ty_t_bin_row.
    DATA list_title   TYPE string.

    " the PDF shown
    DATA pdf          TYPE string.
    DATA pdf_name     TYPE string.

    "! What a handling unit holds, in one line: product and quantity of
    "! each item
    CLASS-METHODS content_of
      IMPORTING
        hu            TYPE string
        items         TYPE zcerp_if_ewm_lbl_source=>ty_t_item
      RETURNING
        VALUE(result) TYPE string.

  PROTECTED SECTION.
    METHODS app_main REDEFINITION.
    DATA client      TYPE REF TO z2ui5_if_client.
    " the source, kept over the roundtrips
    DATA source      TYPE REF TO zcerp_if_ewm_lbl_source.
    " the items of the handling units listed
    DATA mt_item     TYPE zcerp_if_ewm_lbl_source=>ty_t_item.

    METHODS view_display.
    METHODS on_event.
    METHODS hus_load.
    METHODS bins_load.
    METHODS preview.
    METHODS hus_print.
    METHODS source_get
      RETURNING
        VALUE(result) TYPE REF TO zcerp_if_ewm_lbl_source.

  PRIVATE SECTION.
ENDCLASS.


CLASS zcerp_cl_ewm_lbl_app IMPLEMENTATION.

  METHOD app_main.

    me->client = client.

    IF client->check_on_init( ).
      warehouse = to_upper( condense( client->get_start_param( `warehouse` ) ) ).
      IF warehouse IS INITIAL.
        warehouse = user_default( `/SCWM/LGN` ).
      ENDIF.
      hu_bin       = sample( `EWM_PACK_BIN` ).
      workstation  = sample( `EWM_PACK_WORKSTATION` ).
      selection = z2ui5_cl_utk_var_filter=>factory_by_fields(
          fields = VALUE #( ( name = `STORAGE_TYPE` label = `Storage type` )
                            ( name = `BIN`          label = `Storage bin` ) )
          langu  = `E`
          app    = zabaputil_cl_util_util_context=>rtti_get_classname_by_ref( me ) ).
      selection->set_value( name  = `STORAGE_TYPE`
                            val   = sample( `EWM_RACK_STORAGE_TYPE` )
                            upper = abap_true ).
      selection->set_value( name  = `BIN`
                            val   = sample( `EWM_LABEL_BIN_PATTERN` )
                            upper = abap_true ).
      IF warehouse IS NOT INITIAL AND hu_bin IS NOT INITIAL.
        hus_load( ).
        preview( ).
      ELSE.
        strip->set( `Please enter a warehouse number and a storage bin or handling units.` ).
      ENDIF.
      view_display( ).
    ELSEIF client->check_on_navigated( ).
      " back from the dialog of a select-option
      selection->main( client ).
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

    DATA(box) = zcerp_cl_99_showcase=>workspace( page = page app = `ZCERP_CL_EWM_LBL_APP`
        title = `Reprint labels` ).

    box->ele( `HBox`
        )->a( n = `alignItems` v = `End`
        )->a( n = `wrap`       v = `Wrap`

        )->ele( `VBox`
            )->a( n = `class` v = `sapUiSmallMarginEnd`
            )->tag( `Label`
                )->a( n = `text`     v = `Warehouse number`
                )->a( n = `labelFor` v = `warehouse`
            )->tag( `Input`
                )->a( n = `id`    v = `warehouse`
                )->a( n = `value` v = client->_bind( warehouse )
                )->a( n = `width` v = `6rem`
        )->end(

        )->ele( `SegmentedButton`
            )->a( n = `selectedKey`     v = client->_bind( kind )
            )->a( n = `selectionChange` v = client->_event( `KIND` )
            )->a( n = `width`           v = `22rem`
            )->a( n = `class`           v = `sapUiSmallMarginEnd`
            )->ele( `items`
                )->tag( `SegmentedButtonItem`
                    )->a( n = `key`  v = cs_kind-hu
                    )->a( n = `text` v = `Handling units`
                    )->a( n = `icon` v = `sap-icon://product`
                )->tag( `SegmentedButtonItem`
                    )->a( n = `key`  v = cs_kind-bin
                    )->a( n = `text` v = `Storage bins`
                    )->a( n = `icon` v = `sap-icon://map` ).

    " handling units
    box->ele( `HBox`
        )->a( n = `alignItems` v = `End`
        )->a( n = `wrap`       v = `Wrap`
        )->a( n = `visible`    v = `{= ${` && client->_bind_path( kind ) && `} === 'HU' }`
        )->a( n = `class`      v = `sapUiSmallMarginTop`

        )->ele( `VBox`
            )->a( n = `class` v = `sapUiSmallMarginEnd`
            )->tag( `Label`
                )->a( n = `text`     v = `Storage bin`
                )->a( n = `labelFor` v = `hu_bin`
            )->tag( `Input`
                )->a( n = `id`     v = `hu_bin`
                )->a( n = `value`  v = client->_bind( hu_bin )
                )->a( n = `width`  v = `10rem`
                )->a( n = `submit` v = client->_event( `SEARCH` )
        )->end(

        )->ele( `VBox`
            )->a( n = `class` v = `sapUiSmallMarginEnd`
            )->tag( `Label`
                )->a( n = `text`     v = `or handling units (scanned, comma-separated)`
                )->a( n = `labelFor` v = `hu_numbers`
            )->tag( `Input`
                )->a( n = `id`     v = `hu_numbers`
                )->a( n = `value`  v = client->_bind( hu_numbers )
                )->a( n = `width`  v = `22rem`
                )->a( n = `submit` v = client->_event( `SEARCH` )
        )->end(

        )->ele( `VBox`
            )->a( n = `class` v = `sapUiSmallMarginEnd`
            )->tag( `Label`
                )->a( n = `text`     v = `Work center (printer)`
                )->a( n = `labelFor` v = `workstation`
            )->tag( `Input`
                )->a( n = `id`    v = `workstation`
                )->a( n = `value` v = client->_bind( workstation )
                )->a( n = `width` v = `8rem`
        )->end(

        )->tag( `Button`
            )->a( n = `text`  v = `Search`
            )->a( n = `icon`  v = `sap-icon://search`
            )->a( n = `type`  v = `Emphasized`
            )->a( n = `press` v = client->_event( `SEARCH` ) ).

    " bins
    DATA(bins) = box->ele( `VBox`
        )->a( n = `visible` v = `{= ${` && client->_bind_path( kind ) && `} === 'BIN' }`
        )->a( n = `class`   v = `sapUiSmallMarginTop` ).

    selection->set_output( client = client
                           view   = bins ).

    bins->ele( `HBox`
        )->a( n = `alignItems` v = `End`
        )->a( n = `wrap`       v = `Wrap`
        )->a( n = `class`      v = `sapUiSmallMarginTop`
        )->tag( `Button`
            )->a( n = `text`  v = `Search`
            )->a( n = `icon`  v = `sap-icon://search`
            )->a( n = `type`  v = `Emphasized`
            )->a( n = `press` v = client->_event( `SEARCH` ) ).

    strip->set_output( client      = client
                       view        = box
                       style_class = `sapUiSmallMarginTop` ).

    DATA(split) = box->ele( `HBox`
        )->a( n = `class` v = `sapUiSmallMarginTop` ).

    DATA(left) = split->ele( `VBox`
        )->a( n = `width` v = `46%`
        )->a( n = `class` v = `sapUiSmallMarginEnd` ).

    left->ele( `Table`
        )->a( n = `items`      v = client->_bind( t_hu )
        )->a( n = `mode`       v = `MultiSelect`
        )->a( n = `noDataText` v = `No handling units`
        )->a( n = `visible`    v = `{= ${` && client->_bind_path( kind ) && `} === 'HU' }`

        )->ele( `headerToolbar`
            )->ele( `OverflowToolbar`
                )->tag( `Title`
                    )->a( n = `text` v = client->_bind( list_title )
                )->tag( `ToolbarSpacer`
                )->tag( `Button`
                    )->a( n = `text`  v = `Preview`
                    )->a( n = `icon`  v = `sap-icon://pdf-attachment`
                    )->a( n = `press` v = client->_event( `PREVIEW` )
                )->tag( `Button`
                    )->a( n = `text`  v = `Print at the work center`
                    )->a( n = `icon`  v = `sap-icon://print`
                    )->a( n = `type`  v = `Emphasized`
                    )->a( n = `press` v = client->_event( `PRINT` )
            )->end(
        )->end(

        )->ele( `columns`
            )->ele( `Column`
                )->tag( `Text`
                    )->a( n = `text` v = `Handling unit`
            )->end(
            )->ele( `Column`
                )->tag( `Text`
                    )->a( n = `text` v = `Storage bin`
            )->end(
            )->ele( `Column`
                )->tag( `Text`
                    )->a( n = `text` v = `Content`
            )->end(
        )->end(

        )->ele( `items`
            )->ele( `ColumnListItem`
                )->a( n = `selected` v = `{SELECTED}`

                )->tag( `ObjectIdentifier`
                    )->a( n = `title` v = `{HU}`
                    )->a( n = `text`  v = `{PACKAGING}`
                )->tag( `Text`
                    )->a( n = `text` v = `{BIN}`
                )->tag( `Text`
                    )->a( n = `text` v = `{CONTENT}` ).

    left->ele( `Table`
        )->a( n = `items`      v = client->_bind( t_bin )
        )->a( n = `mode`       v = `MultiSelect`
        )->a( n = `noDataText` v = `No storage bins`
        )->a( n = `visible`    v = `{= ${` && client->_bind_path( kind ) && `} === 'BIN' }`

        )->ele( `headerToolbar`
            )->ele( `OverflowToolbar`
                )->tag( `Title`
                    )->a( n = `text` v = client->_bind( list_title )
                )->tag( `ToolbarSpacer`
                )->tag( `Button`
                    )->a( n = `text`  v = `Preview`
                    )->a( n = `icon`  v = `sap-icon://pdf-attachment`
                    )->a( n = `type`  v = `Emphasized`
                    )->a( n = `press` v = client->_event( `PREVIEW` )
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
        )->end(

        )->ele( `items`
            )->ele( `ColumnListItem`
                )->a( n = `selected` v = `{SELECTED}`

                )->tag( `Text`
                    )->a( n = `text` v = `{BIN}`
                )->tag( `Text`
                    )->a( n = `text` v = `{STORAGE_TYPE}`
                )->tag( `Text`
                    )->a( n = `text` v = `{AISLE}` ).

    DATA(right) = split->ele( `VBox`
        )->a( n = `width` v = `54%` ).

    z2ui5_cl_cci_doc_preview=>render(
        view       = right
        value      = client->_bind( pdf )
        mimetype   = z2ui5_cl_cci_doc_preview=>cs_mime-pdf
        filename   = client->_bind( pdf_name )
        nodatatext = `Tick labels and choose Preview`
        height     = `640px` ).

    client->view_display( view->stringify( ) ).

  ENDMETHOD.

  METHOD on_event.

    CASE client->get_event( ).
      WHEN `KIND`.
        CLEAR: pdf, pdf_name, list_title.
        strip->clear( ).
        IF kind = cs_kind-bin AND t_bin IS INITIAL AND warehouse IS NOT INITIAL.
          bins_load( ).
        ELSEIF kind = cs_kind-hu AND t_hu IS NOT INITIAL.
          list_title = |Handling units ({ lines( t_hu ) })|.
        ELSEIF kind = cs_kind-bin.
          list_title = |Storage bins ({ lines( t_bin ) })|.
        ENDIF.
      WHEN `SEARCH`.
        warehouse = to_upper( condense( warehouse ) ).
        IF kind = cs_kind-bin.
          bins_load( ).
        ELSE.
          hus_load( ).
        ENDIF.
      WHEN `PREVIEW`.
        preview( ).
      WHEN `PRINT`.
        hus_print( ).
    ENDCASE.

  ENDMETHOD.

  METHOD source_get.

    " one source: what it reads - a system or the sample data - is said by
    " zcerp_cl_99_app_source at the start of the roundtrip
    IF source IS NOT BOUND.
      source = NEW zcerp_cl_ewm_lbl_source_live( ).
    ENDIF.
    result = source.

  ENDMETHOD.

  METHOD hus_load.

    DATA lt_number TYPE string_table.

    CLEAR: t_hu, mt_item, pdf, pdf_name.
    strip->clear( ).

    LOOP AT zabaputil_cl_util_util_context=>c_split_any( hu_numbers ) INTO DATA(lv_number).
      lv_number = condense( lv_number ).
      IF lv_number IS NOT INITIAL.
        INSERT lv_number INTO TABLE lt_number.
      ENDIF.
    ENDLOOP.
    IF lt_number IS INITIAL AND hu_bin IS INITIAL.
      strip->set( val  = `Please enter a storage bin or handling units.`
                  type = `Warning` ).
      RETURN.
    ENDIF.

    TRY.
        source_get( )->hus_read( EXPORTING warehouse = warehouse
                                           bin       = condense( hu_bin )
                                           hus       = lt_number
                                 IMPORTING result    = DATA(lt_hu)
                                           items     = mt_item
                                           messages  = DATA(lt_message) ).
      CATCH cx_root INTO DATA(lx_error).
        lt_message = VALUE #( ( lx_error->get_text( ) ) ).
    ENDTRY.
    IF lt_message IS NOT INITIAL.
      strip->set_texts( val  = lt_message
                        type = COND string( WHEN lt_hu IS INITIAL THEN `Error` ELSE `Warning` ) ).
    ENDIF.

    LOOP AT lt_hu INTO DATA(ls_hu).
      DATA(ls_row) = CORRESPONDING ty_s_hu_row( ls_hu ).
      ls_row-selected = abap_true.
      ls_row-content  = content_of( hu    = ls_hu-hu
                                    items = mt_item ).
      INSERT ls_row INTO TABLE t_hu.
    ENDLOOP.
    list_title = |Handling units ({ lines( t_hu ) })|.

  ENDMETHOD.

  METHOD bins_load.

    CLEAR: t_bin, pdf, pdf_name.
    strip->clear( ).

    TRY.
        source_get( )->bins_read( EXPORTING warehouse    = warehouse
                                            storage_type = selection->range( name  = `STORAGE_TYPE`
                                                                             upper = abap_true )
                                            pattern      = selection->range( name  = `BIN`
                                                                             upper = abap_true )
                                  IMPORTING result       = DATA(lt_bin)
                                            messages     = DATA(lt_message) ).
      CATCH cx_root INTO DATA(lx_error).
        lt_message = VALUE #( ( lx_error->get_text( ) ) ).
    ENDTRY.
    IF lt_message IS NOT INITIAL.
      strip->set_texts( val  = lt_message
                        type = `Error` ).
    ENDIF.

    LOOP AT lt_bin INTO DATA(ls_bin).
      DATA(ls_row) = CORRESPONDING ty_s_bin_row( ls_bin ).
      ls_row-selected = abap_true.
      INSERT ls_row INTO TABLE t_bin.
    ENDLOOP.
    list_title = |Storage bins ({ lines( t_bin ) })|.

  ENDMETHOD.

  METHOD preview.

    DATA lv_pdf TYPE xstring.

    CLEAR: pdf, pdf_name.
    TRY.
        IF kind = cs_kind-bin.
          DATA(lt_bin) = VALUE zcerp_if_ewm_lbl_source=>ty_t_bin( FOR b IN t_bin WHERE ( selected = abap_true )
                                                                  ( CORRESPONDING #( b ) ) ).
          IF lt_bin IS INITIAL.
            strip->set( val  = `Please tick storage bins.`
                        type = `Warning` ).
            RETURN.
          ENDIF.
          lv_pdf = zcerp_cl_ewm_lbl_form=>bin_labels( warehouse = warehouse
                                                      bins      = lt_bin ).
          pdf_name = |storage-bins-{ warehouse }.pdf|.
          strip->set( |{ lines( lt_bin ) } bin labels - print or download via the bar of the preview.| ).
        ELSE.
          DATA(lt_hu) = VALUE zcerp_if_ewm_lbl_source=>ty_t_hu( FOR h IN t_hu WHERE ( selected = abap_true )
                                                                ( CORRESPONDING #( h ) ) ).
          IF lt_hu IS INITIAL.
            strip->set( val  = `Please tick handling units.`
                        type = `Warning` ).
            RETURN.
          ENDIF.
          lv_pdf = zcerp_cl_ewm_lbl_form=>hu_labels( warehouse = warehouse
                                                     hus       = lt_hu
                                                     items     = mt_item ).
          pdf_name = COND #( WHEN lines( lt_hu ) = 1
                             THEN |hu-{ lt_hu[ 1 ]-hu }.pdf|
                             ELSE |hu-labels-{ warehouse }.pdf| ).
          strip->set( |{ lines( lt_hu ) } HU labels in the preview.| ).
        ENDIF.
      CATCH cx_root INTO DATA(lx_error).
        strip->set( val  = lx_error->get_text( )
                    type = `Error` ).
        RETURN.
    ENDTRY.

    pdf = |data:application/pdf;base64,{ zabaputil_cl_util_util_context=>conv_encode_x_base64( lv_pdf ) }|.

  ENDMETHOD.

  METHOD hus_print.

    DATA lt_message TYPE string_table.
    DATA lv_failed  TYPE abap_bool.

    IF workstation IS INITIAL.
      strip->set( val  = `Please enter the work center whose printer prints.`
                  type = `Warning` ).
      RETURN.
    ENDIF.
    IF NOT line_exists( t_hu[ selected = abap_true ] ).
      strip->set( val  = `Please tick handling units.`
                  type = `Warning` ).
      RETURN.
    ENDIF.

    LOOP AT t_hu INTO DATA(ls_hu) WHERE selected = abap_true.
      TRY.
          source_get( )->hu_print( EXPORTING warehouse   = warehouse
                                             hu          = ls_hu-hu
                                             workstation = to_upper( condense( workstation ) )
                                   IMPORTING messages    = DATA(lt_one)
                                             is_error    = DATA(lv_error) ).
        CATCH cx_root INTO DATA(lx_error).
          lt_one = VALUE #( ( lx_error->get_text( ) ) ).
          lv_error = abap_true.
      ENDTRY.
      INSERT LINES OF lt_one INTO TABLE lt_message.
      IF lv_error = abap_true.
        lv_failed = abap_true.
      ENDIF.
    ENDLOOP.

    strip->set_texts( val  = lt_message
                      type = COND string( WHEN lv_failed = abap_true THEN `Error` ELSE `Success` ) ).

  ENDMETHOD.

  METHOD content_of.

    DATA lt_text TYPE string_table.

    LOOP AT items INTO DATA(ls_item) WHERE hu = hu.
      INSERT |{ ls_item-quantity } { ls_item-unit } { ls_item-product }| &&
             COND #( WHEN ls_item-batch IS NOT INITIAL THEN | ({ ls_item-batch })| ) INTO TABLE lt_text.
    ENDLOOP.
    result = COND #( WHEN lt_text IS INITIAL THEN `empty`
                     ELSE concat_lines_of( table = lt_text
                                           sep   = `, ` ) ).

  ENDMETHOD.

ENDCLASS.
