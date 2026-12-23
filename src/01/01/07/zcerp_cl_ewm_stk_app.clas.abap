"! <p class="shorttext synchronized" lang="en">Stock in the warehouse - the app</p>
"!
"! Start with: <em>?app_start=zcerp_cl_ewm_stk_app</em>
"! (with <em>&source=demo</em> for the sample warehouse, without a system,
"! <em>&warehouse=...</em> and <em>&search=...</em> to search at once)
"!
"! The most frequent question in a warehouse: what lies where. One search
"! field takes a product, a batch, a handling unit or a bin - typed or
"! scanned, a GS1 label included. The scan engine of the mobile framework
"! (z2ui5_cl_mob_scan, z2ui5_cl_mob_scan_classify) finds out what the
"! value is. The result is the stock by bin and handling unit with its
"! stock type, owner, batch and best-before date; a tap on a handling unit
"! shows what it holds, a tap on a bin everything that lies there, a tap
"! on a product all of its stock. The search field is the scan field of the
"! custom controls (z2ui5_cl_cci_scan_input): a scan replaces what it holds.
"! The screen and the code are English.
"!
"! Every row lists the serial numbers of its stock and takes stock out of
"! the warehouse - post out: an unplanned goods issue to consumption, to a
"! storage location outside the warehouse or to a cost centre. Target,
"! quantity and text are asked in z2ui5_cl_utk_pop_values; a product with
"! serial numbers then asks which of them go out
"! (zcerp_cl_99_serial_popup=>pick( )).
"!
"! The stock comes from a <em>zcerp_if_ewm_stk_source</em>:
"! zcerp_cl_ewm_stk_source_live, which reads through business-api. With
"! <em>source=demo</em> business-api answers with its mock - the stock of
"! the sample warehouse W100 (zcerp_cl_99_app_source, set in every
"! roundtrip).
CLASS zcerp_cl_ewm_stk_app DEFINITION
  INHERITING FROM zcerp_cl_99_app
  PUBLIC
  FINAL
  CREATE PUBLIC.

  PUBLIC SECTION.

    " what the search is for, as the scan engine understood it
    TYPES:
      BEGIN OF ty_s_search,
        " a value of z2ui5_if_mob_types=>c_kind: BIN, HU, PRODUCT or
        " BATCH - initial: nothing to search for
        kind  TYPE string,
        value TYPE string,
        " the batch that comes with a product, from the same label
        batch TYPE string,
        " what the value could be as well, in words
        also  TYPE string,
      END OF ty_s_search.

    " ONLY bound data here - PUBLIC attributes are serialized every roundtrip
    TYPES:
      " bin, handling unit and product are links: a tap searches for them
      BEGIN OF ty_s_row,
        storage_type  TYPE string,
        bin           TYPE z2ui5_cl_utk_layo_builder=>ty_s_cell_link,
        handling_unit TYPE z2ui5_cl_utk_layo_builder=>ty_s_cell_link,
        product       TYPE z2ui5_cl_utk_layo_builder=>ty_s_cell_objident,
        batch         TYPE string,
        stock_type    TYPE string,
        owner         TYPE string,
        best_before   TYPE string,
        quantity      TYPE z2ui5_cl_utk_layo_builder=>ty_s_cell_objnumber,
        " the serial numbers of the row and its goods issue - by row number
        serials       TYPE z2ui5_cl_utk_layo_builder=>ty_s_cell_link,
        issue         TYPE z2ui5_cl_utk_layo_builder=>ty_s_cell_link,
      END OF ty_s_row.
    TYPES ty_t_row TYPE STANDARD TABLE OF ty_s_row WITH EMPTY KEY.

    DATA warehouse  TYPE string.
    DATA search     TYPE string.
    DATA t_row      TYPE ty_t_row.
    DATA list_title TYPE string.
    DATA has_list   TYPE abap_bool.
    " the layout of the list (ui-toolkit) - users arrange and save it
    DATA row_layout TYPE REF TO z2ui5_cl_utk_layo_manager.

    "! What to search for, from the token candidates of a scan. A handling
    "! unit wins over a bin, a bin over a product, a product over a batch;
    "! the first element that names one of them is taken. A batch on the
    "! same label as a product narrows the product.
    CLASS-METHODS search_of
      IMPORTING
        tokens        TYPE z2ui5_if_mob_types=>ty_t_token
      RETURNING
        VALUE(result) TYPE ty_s_search.

    "! A kind of the scan engine in words
    CLASS-METHODS kind_text
      IMPORTING
        kind          TYPE clike
      RETURNING
        VALUE(result) TYPE string.

    "! The rows of the list: quantities and dates as the user reads them,
    "! the stock type in words
    CLASS-METHODS rows_map
      IMPORTING
        quants        TYPE zcerp_if_ewm_stk_source=>ty_t_quant
      RETURNING
        VALUE(result) TYPE ty_t_row.

    "! The sum of the quantities, per unit: 45 ST, 80,25 KG
    CLASS-METHODS totals_text
      IMPORTING
        quants        TYPE zcerp_if_ewm_stk_source=>ty_t_quant
      RETURNING
        VALUE(result) TYPE string.

    "! The stock type with a word: F2 unrestricted, Q4 quality inspection, B6 blocked
    CLASS-METHODS stock_type_text
      IMPORTING
        stock_type    TYPE clike
      RETURNING
        VALUE(result) TYPE string.

    "! The goods issue the user asked for in the popup of post out - what
    "! is wrong with it in messages
    "! @parameter fields   | the fields of the popup: TARGET, QUANTITY, OBJECT, TEXT
    "! @parameter quant    | the quant the goods issue is taken from
    CLASS-METHODS issue_of_fields
      IMPORTING
        fields   TYPE z2ui5_cl_utk_pop_values=>ty_t_field
        quant    TYPE zcerp_if_ewm_stk_source=>ty_s_quant
      EXPORTING
        issue    TYPE zcerp_if_ewm_stk_source=>ty_s_issue
        messages TYPE string_table.

    "! A quantity as the user types it - 12,5 or 12.5 - initial when it is
    "! no number
    CLASS-METHODS quantity_of
      IMPORTING
        text          TYPE string
      RETURNING
        VALUE(result) TYPE zcerp_if_ewm_stk_source=>ty_quantity.

  PROTECTED SECTION.
    METHODS app_main REDEFINITION.
    DATA client      TYPE REF TO z2ui5_if_client.
    " the source, kept: a posting of the made-up stock stays for the session
    DATA mo_source   TYPE REF TO zcerp_if_ewm_stk_source.
    " the quants of the list, row by row
    DATA mt_quant    TYPE zcerp_if_ewm_stk_source=>ty_t_quant.
    " the last search - shown again after a posting
    DATA ms_search   TYPE ty_s_search.
    " the goods issue on its way: the quant, what goes out, the serial
    " numbers of its stock
    DATA ms_quant    TYPE zcerp_if_ewm_stk_source=>ty_s_quant.
    DATA ms_issue    TYPE zcerp_if_ewm_stk_source=>ty_s_issue.
    DATA mt_known    TYPE string_table.

    METHODS view_display.
    METHODS layouts_init.
    METHODS on_event.
    METHODS scan_search.
    METHODS stock_load
      IMPORTING
        search TYPE ty_s_search.
    METHODS source_get
      RETURNING
        VALUE(result) TYPE REF TO zcerp_if_ewm_stk_source.
    METHODS serials_show
      IMPORTING
        index TYPE string.
    METHODS issue_ask
      IMPORTING
        index TYPE string.
    "! Back from the popup of post out - abap_false: it was another popup
    METHODS issue_values_taken
      RETURNING
        VALUE(result) TYPE abap_bool.
    "! Back from the popup of the serial numbers - abap_false: another popup
    METHODS issue_serials_taken
      RETURNING
        VALUE(result) TYPE abap_bool.
    METHODS issue_post.

  PRIVATE SECTION.
ENDCLASS.


CLASS zcerp_cl_ewm_stk_app IMPLEMENTATION.

  METHOD app_main.

    me->client = client.

    IF client->check_on_init( ).
      warehouse   = to_upper( condense( client->get_start_param( `warehouse` ) ) ).
      search      = client->get_start_param( `search` ).
      IF warehouse IS INITIAL.
        warehouse = user_default( `/SCWM/LGN` ).
      ENDIF.
      IF warehouse IS NOT INITIAL AND search IS NOT INITIAL.
        scan_search( ).
      ELSE.
        strip->set( `Enter or scan a product, batch, handling unit or storage bin.` ).
      ENDIF.
      layouts_init( ).
      view_display( ).
    ELSEIF client->check_on_navigated( ).
      " back from the popups of post out, or from the layout popup of the list
      IF issue_values_taken( ) = abap_false AND issue_serials_taken( ) = abap_false.
        z2ui5_cl_utk_layo_pop=>take_over( client = client layout = row_layout ).
      ENDIF.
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

    " the namespace of the custom controls - the scan fields
    z2ui5_cl_cci=>xmlns( root ).

    DATA(page) = root->a( n = `displayBlock` v = `true`
        )->a( n = `height`       v = `100%`

        )->ele( `Page`
            )->a( n = `class` v = `erpPage erpWork` ).
    zcerp_cl_99_showcase=>toolbar( page = page title = `AI ERP Showcase` icon = `sap-icon://factory`
        back = COND #( WHEN client->check_app_prev_stack( ) = abap_true THEN client->_event_nav_app_leave( ) ) ).

    DATA(box) = zcerp_cl_99_showcase=>workspace( page = page app = `ZCERP_CL_EWM_STK_APP`
        title = `Warehouse stock` ).

    DATA(search_row) = box->ele( `HBox`
        )->a( n = `alignItems` v = `End`
        )->a( n = `wrap`       v = `Wrap` ).

    search_row->ele( `VBox`
        )->a( n = `class` v = `sapUiSmallMarginEnd`
        )->tag( `Label`
            )->a( n = `text`     v = `Warehouse number`
            )->a( n = `labelFor` v = `warehouse`
        )->tag( `Input`
            )->a( n = `id`     v = `warehouse`
            )->a( n = `value`  v = client->_bind( warehouse )
            )->a( n = `width`  v = `6rem`
            )->a( n = `submit` v = client->_event( `SEARCH` ) ).

    " the search term comes from the scanner as often as from the keyboard
    DATA(search_box) = search_row->ele( `VBox`
        )->a( n = `class` v = `sapUiSmallMarginEnd`
        )->tag( `Label`
            )->a( n = `text` v = `Product, batch, HU or bin` ).
    z2ui5_cl_cci_scan_input=>render(
        view          = search_box
        id            = `search`
        value         = client->_bind( search )
        placeholder   = `enter or scan`
        width         = `22rem`
        selectonfocus = `true`
        submit        = client->_event( `SEARCH` ) ).

    search_row->tag( `Button`
        )->a( n = `text`  v = `Search`
        )->a( n = `icon`  v = `sap-icon://search`
        )->a( n = `type`  v = `Emphasized`
        )->a( n = `press` v = client->_event( `SEARCH` ) ).

    strip->set_output( client      = client
                       view        = box
                       style_class = `sapUiSmallMarginTop` ).

    z2ui5_cl_utk_layo_builder=>xml_build_table(
        i_data         = REF #( t_row )
        i_no_data_text = `No stock`
        i_xml          = box->ele( `VBox`
                             )->a( n = `visible` v = client->_bind( has_list )
                             )->a( n = `class`   v = `sapUiSmallMarginTop` )
        i_client       = client
        i_layout       = row_layout
        i_headertext   = client->_bind( list_title )
        i_col_sort     = abap_true ).

    client->view_display( view->stringify( ) ).

  ENDMETHOD.

  METHOD layouts_init.

    row_layout = z2ui5_cl_utk_layo_manager=>factory(
        data     = REF #( t_row )
        control  = z2ui5_cl_utk_layo_manager=>m_table
        handle01 = zabaputil_cl_util_util_context=>rtti_get_classname_by_ref( me )
        handle02 = `STOCK`
        t_column = VALUE #( ( fname = `STORAGE_TYPE`  text = `Storage type` width = `5rem` )
                            ( fname = `BIN`           text = `Storage bin` width = `8rem` )
                            ( fname = `HANDLING_UNIT` text = `Handling unit` width = `12rem` )
                            ( fname = `PRODUCT`       text = `Product` )
                            ( fname = `BATCH`         text = `Batch` width = `8rem` )
                            ( fname = `STOCK_TYPE`    text = `Stock type` width = `11rem` )
                            ( fname = `OWNER`         text = `Owner` width = `6rem` )
                            ( fname = `BEST_BEFORE`   text = `Best before` width = `6rem` )
                            ( fname = `QUANTITY`      text = `Quantity` width = `8rem` halign = `End` )
                            ( fname = `SERIALS`       text = `Serial numbers` width = `8rem` )
                            ( fname = `ISSUE`         text = `Post out` width = `7rem` ) ) ).

  ENDMETHOD.

  METHOD on_event.

    DATA(lv_arg) = client->get_event_arg( ).

    CASE client->get_event( ).
      WHEN `SEARCH`.
        scan_search( ).
      WHEN `BIN`.
        search = lv_arg.
        stock_load( VALUE #( kind  = z2ui5_if_mob_types=>c_kind-bin
                             value = lv_arg ) ).
      WHEN `HU`.
        search = lv_arg.
        stock_load( VALUE #( kind  = z2ui5_if_mob_types=>c_kind-hu
                             value = lv_arg ) ).
      WHEN `PRODUCT`.
        search = lv_arg.
        stock_load( VALUE #( kind  = z2ui5_if_mob_types=>c_kind-product
                             value = lv_arg ) ).
      WHEN `SERIALS`.
        serials_show( lv_arg ).
      WHEN `ISSUE`.
        issue_ask( lv_arg ).
      WHEN OTHERS.
        " the settings and the column sort of the list
        z2ui5_cl_utk_layo_pop=>on_event_layout( client = client
                                                layout = row_layout
                                                data   = REF #( t_row ) ).
    ENDCASE.

  ENDMETHOD.

  METHOD source_get.

    " one source: what it reads - a system or the sample data - is said by
    " zcerp_cl_99_app_source at the start of the roundtrip
    IF mo_source IS NOT BOUND.
      mo_source = NEW zcerp_cl_ewm_stk_source_live( ).
    ENDIF.
    result = mo_source.

  ENDMETHOD.

  METHOD scan_search.

    CLEAR: t_row, list_title.
    has_list = abap_false.
    strip->clear( ).

    warehouse = to_upper( condense( warehouse ) ).
    search    = condense( search ).
    IF warehouse IS INITIAL OR search IS INITIAL.
      strip->set( val  = `Please enter a warehouse number and a search term.`
                  type = `Warning` ).
      RETURN.
    ENDIF.

    TRY.
        DATA(ls_scan) = NEW z2ui5_cl_mob_scan( )->parse( search ).
        DATA(lt_token) = NEW z2ui5_cl_mob_scan_classify( source_get( )->lookup( ) )->classify(
            iv_warehouse = warehouse
            is_scan      = ls_scan
            it_kind      = VALUE #( ( z2ui5_if_mob_types=>c_kind-hu )
                                    ( z2ui5_if_mob_types=>c_kind-bin )
                                    ( z2ui5_if_mob_types=>c_kind-product )
                                    ( z2ui5_if_mob_types=>c_kind-batch ) ) ).
      CATCH cx_root INTO DATA(lx_error).
        strip->set( val  = lx_error->get_text( )
                    type = `Error` ).
        RETURN.
    ENDTRY.

    DATA(ls_search) = search_of( lt_token ).
    IF ls_search-kind IS INITIAL.
      strip->set( val  = |"{ search }" is neither a product, batch, handling unit nor storage bin in warehouse { warehouse }.|
                  type = `Warning` ).
      RETURN.
    ENDIF.

    stock_load( ls_search ).

  ENDMETHOD.

  METHOD stock_load.

    DATA lt_quant   TYPE zcerp_if_ewm_stk_source=>ty_t_quant.
    DATA lt_message TYPE string_table.

    CLEAR: t_row, mt_quant, list_title.
    has_list = abap_false.
    strip->clear( ).
    ms_search = search.

    DATA(lv_value) = condense( search-value ).
    IF search-kind <> z2ui5_if_mob_types=>c_kind-hu.
      lv_value = to_upper( lv_value ).
    ENDIF.
    IF lv_value IS INITIAL.
      RETURN.
    ENDIF.

    TRY.
        DATA(lo_source) = source_get( ).
        CASE search-kind.
          WHEN z2ui5_if_mob_types=>c_kind-hu.
            lo_source->hu_read( EXPORTING warehouse     = warehouse
                                          handling_unit = lv_value
                                IMPORTING quants        = lt_quant
                                          messages      = lt_message ).
          WHEN z2ui5_if_mob_types=>c_kind-bin.
            lo_source->bin_read( EXPORTING warehouse = warehouse
                                           bin       = lv_value
                                 IMPORTING quants    = lt_quant
                                           messages  = lt_message ).
          WHEN z2ui5_if_mob_types=>c_kind-product.
            lo_source->product_read( EXPORTING warehouse = warehouse
                                               product   = lv_value
                                               batch     = to_upper( search-batch )
                                     IMPORTING quants    = lt_quant
                                               messages  = lt_message ).
          WHEN z2ui5_if_mob_types=>c_kind-batch.
            lo_source->batch_read( EXPORTING warehouse = warehouse
                                             batch     = lv_value
                                   IMPORTING quants    = lt_quant
                                             messages  = lt_message ).
          WHEN OTHERS.
            RETURN.
        ENDCASE.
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

    mt_quant = lt_quant.
    t_row = rows_map( lt_quant ).
    has_list = abap_true.
    list_title = |{ kind_text( search-kind ) } { lv_value }|.
    IF search-batch IS NOT INITIAL.
      list_title = |{ list_title }, batch { search-batch }|.
    ENDIF.
    list_title = |{ list_title } in warehouse { warehouse } ({ lines( t_row ) })|.
    IF lt_quant IS NOT INITIAL.
      list_title = |{ list_title } - { totals_text( lt_quant ) }|.
    ENDIF.

    IF search-also IS NOT INITIAL.
      strip->set( |"{ lv_value }" is also { search-also } - searched as { kind_text( search-kind ) }.| ).
    ENDIF.

  ENDMETHOD.

  METHOD serials_show.

    DATA lt_message TYPE string_table.
    DATA lt_serial  TYPE string_table.

    ASSIGN mt_quant[ CONV i( index ) ] TO FIELD-SYMBOL(<ls_quant>).
    IF sy-subrc <> 0.
      RETURN.
    ENDIF.

    TRY.
        source_get( )->serials_read( EXPORTING warehouse = warehouse
                                               quant     = <ls_quant>
                                     IMPORTING serials   = lt_serial
                                               messages  = lt_message ).
      CATCH cx_root INTO DATA(lx_error).
        strip->set( val  = lx_error->get_text( )
                    type = `Error` ).
        RETURN.
    ENDTRY.

    IF lt_message IS NOT INITIAL.
      strip->set_texts( val  = lt_message
                        type = `Error` ).
    ELSEIF lt_serial IS INITIAL.
      strip->set( |{ <ls_quant>-product } on { <ls_quant>-bin } has no serial numbers.| ).
    ELSE.
      strip->set( |Serial numbers { <ls_quant>-product } on { <ls_quant>-bin } ({ lines( lt_serial ) }): {
                    concat_lines_of( table = lt_serial
                                     sep   = `, ` ) }| ).
    ENDIF.

  ENDMETHOD.

  METHOD issue_ask.

    DATA lt_message TYPE string_table.

    CLEAR: ms_quant, ms_issue, mt_known.
    ASSIGN mt_quant[ CONV i( index ) ] TO FIELD-SYMBOL(<ls_quant>).
    IF sy-subrc <> 0.
      RETURN.
    ENDIF.
    ms_quant = <ls_quant>.

    TRY.
        source_get( )->serials_read( EXPORTING warehouse = warehouse
                                               quant     = ms_quant
                                     IMPORTING serials   = mt_known
                                               messages  = lt_message ).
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

    DATA(lv_quantity) = zabaputil_cl_util_util_context=>conv_number_to_string_short( ms_quant-quantity ).
    client->nav_app_call( z2ui5_cl_utk_pop_values=>factory(
        i_title               = |Post out { ms_quant-product } from { ms_quant-bin }|
        i_text                = |In stock: { lv_quantity } { ms_quant-unit }{
                                  COND #( WHEN mt_known IS NOT INITIAL THEN `, with serial numbers` ) }|
        i_fields              = VALUE #( ( name     = `TARGET`
                                           text     = `Target`
                                           kind     = z2ui5_cl_utk_pop_values=>cs_kind-listbox
                                           value    = zcerp_if_ewm_stk_source=>c_target-consumption
                                           required = abap_true )
                                         ( name     = `QUANTITY`
                                           text     = |Quantity in { ms_quant-unit }|
                                           value    = lv_quantity
                                           required = abap_true )
                                         ( name     = `OBJECT`
                                           text     = `Storage location or cost center` )
                                         ( name     = `TEXT`
                                           text     = `Text` ) )
        i_listbox             = VALUE #( ( name = `TARGET`
                                           key  = zcerp_if_ewm_stk_source=>c_target-consumption
                                           text = `Consumption` )
                                         ( name = `TARGET`
                                           key  = zcerp_if_ewm_stk_source=>c_target-location
                                           text = `Storage location` )
                                         ( name = `TARGET`
                                           key  = zcerp_if_ewm_stk_source=>c_target-cost_center
                                           text = `Cost center` ) )
        i_button_text_confirm = `Continue`
        i_button_text_cancel  = `Cancel`
        i_text_required       = `Please enter &1` ) ).

  ENDMETHOD.

  METHOD issue_values_taken.

    DATA lt_message TYPE string_table.

    IF ms_quant IS INITIAL OR NOT client->get_app_prev( ) IS INSTANCE OF z2ui5_cl_utk_pop_values.
      RETURN.
    ENDIF.
    result = abap_true.

    DATA(ls_result) = CAST z2ui5_cl_utk_pop_values( client->get_app_prev( ) )->result( ).
    IF ls_result-check_confirmed = abap_false.
      CLEAR ms_quant.
      RETURN.
    ENDIF.

    issue_of_fields( EXPORTING fields   = ls_result-fields
                               quant    = ms_quant
                     IMPORTING issue    = ms_issue
                               messages = lt_message ).
    IF mt_known IS NOT INITIAL AND frac( ms_issue-quantity ) <> 0.
      INSERT `With serial numbers only a whole number of pieces works.` INTO TABLE lt_message.
    ENDIF.
    IF lt_message IS NOT INITIAL.
      strip->set_texts( val  = lt_message
                        type = `Error` ).
      CLEAR ms_quant.
      RETURN.
    ENDIF.

    IF mt_known IS NOT INITIAL.
      client->nav_app_call( zcerp_cl_99_serial_popup=>pick( serials  = mt_known
                                                            quantity = CONV i( ms_issue-quantity ) ) ).
      RETURN.
    ENDIF.

    issue_post( ).

  ENDMETHOD.

  METHOD issue_serials_taken.

    DATA lt_serial    TYPE string_table.
    DATA lv_confirmed TYPE abap_bool.

    IF ms_quant IS INITIAL OR NOT client->get_app_prev( ) IS INSTANCE OF z2ui5_cl_utk_pop_select.
      RETURN.
    ENDIF.
    result = abap_true.

    zcerp_cl_99_serial_popup=>result( EXPORTING app       = client->get_app_prev( )
                                      IMPORTING serials   = lt_serial
                                                confirmed = lv_confirmed ).
    IF lv_confirmed = abap_false.
      CLEAR ms_quant.
      RETURN.
    ENDIF.

    DATA(lt_message) = zcerp_cl_99_serial_popup=>check( serials  = lt_serial
                                                        quantity = CONV i( ms_issue-quantity )
                                                        known    = mt_known ).
    IF lt_message IS NOT INITIAL.
      strip->set_texts( val  = lt_message
                        type = `Error` ).
      CLEAR ms_quant.
      RETURN.
    ENDIF.

    ms_issue-serials = lt_serial.
    issue_post( ).

  ENDMETHOD.

  METHOD issue_post.

    DATA lt_message TYPE string_table.
    DATA lv_error   TYPE abap_bool.

    TRY.
        source_get( )->issue_post( EXPORTING warehouse = warehouse
                                             quant     = ms_quant
                                             issue     = ms_issue
                                   IMPORTING messages  = lt_message
                                             is_error  = lv_error ).
      CATCH cx_root INTO DATA(lx_error).
        lv_error = abap_true.
        lt_message = VALUE #( ( lx_error->get_text( ) ) ).
    ENDTRY.
    CLEAR ms_quant.

    " the list again, with what is left
    IF lv_error = abap_false.
      stock_load( ms_search ).
    ENDIF.
    strip->set_texts( val  = lt_message
                      type = COND string( WHEN lv_error = abap_true THEN `Error` ELSE `Success` ) ).

  ENDMETHOD.

  METHOD issue_of_fields.

    CLEAR: issue, messages.

    LOOP AT fields INTO DATA(ls_field).
      CASE ls_field-name.
        WHEN `TARGET`.
          issue-target = ls_field-value.
        WHEN `QUANTITY`.
          issue-quantity = quantity_of( ls_field-value ).
          IF issue-quantity <= 0 OR issue-quantity > quant-quantity.
            INSERT |The quantity must be between 0 and {
                     zabaputil_cl_util_util_context=>conv_number_to_string_short( quant-quantity ) } { quant-unit }.|
                   INTO TABLE messages.
          ENDIF.
        WHEN `OBJECT`.
          issue-object = to_upper( condense( ls_field-value ) ).
        WHEN `TEXT`.
          issue-text = condense( ls_field-value ).
      ENDCASE.
    ENDLOOP.

    CASE issue-target.
      WHEN zcerp_if_ewm_stk_source=>c_target-consumption.
        CLEAR issue-object.
      WHEN zcerp_if_ewm_stk_source=>c_target-location.
        IF issue-object IS INITIAL.
          INSERT `Please enter a storage location.` INTO TABLE messages.
        ENDIF.
      WHEN zcerp_if_ewm_stk_source=>c_target-cost_center.
        IF issue-object IS INITIAL.
          INSERT `Please enter a cost center.` INTO TABLE messages.
        ENDIF.
      WHEN OTHERS.
        INSERT `Please choose a target.` INTO TABLE messages.
    ENDCASE.

  ENDMETHOD.

  METHOD quantity_of.

    " 1.250,5 as well as 1250.5 - as technical-api reads a number typed by a user
    IF zabaputil_cl_util_util_context=>check_is_number_text( text ) = abap_false.
      RETURN.
    ENDIF.
    TRY.
        result = zabaputil_cl_util_util_context=>conv_string_to_number( text ).
      CATCH cx_sy_conversion_error cx_sy_arithmetic_error.
        CLEAR result.
    ENDTRY.
    IF result < 0.
      CLEAR result.
    ENDIF.

  ENDMETHOD.

  METHOD search_of.

    " the kinds in the order they win
    DATA(lt_rank) = VALUE string_table( ( z2ui5_if_mob_types=>c_kind-hu )
                                        ( z2ui5_if_mob_types=>c_kind-bin )
                                        ( z2ui5_if_mob_types=>c_kind-product )
                                        ( z2ui5_if_mob_types=>c_kind-batch ) ).
    DATA lv_element TYPE i.

    " the first element that is one of the kinds, objects before batches
    LOOP AT lt_rank INTO DATA(lv_kind) TO 3.
      LOOP AT tokens INTO DATA(ls_token) WHERE kind = lv_kind.
        IF lv_element = 0 OR ls_token-element < lv_element.
          lv_element = ls_token-element.
        ENDIF.
      ENDLOOP.
    ENDLOOP.
    IF lv_element = 0.
      LOOP AT tokens INTO ls_token WHERE kind = z2ui5_if_mob_types=>c_kind-batch.
        lv_element = ls_token-element.
        EXIT.
      ENDLOOP.
    ENDIF.
    IF lv_element = 0.
      RETURN.
    ENDIF.

    " within that element the kind that ranks first, the others said
    LOOP AT lt_rank INTO lv_kind.
      LOOP AT tokens INTO ls_token WHERE element = lv_element AND kind = lv_kind.
        IF result-kind IS INITIAL.
          result-kind  = ls_token-kind.
          result-value = ls_token-value.
        ELSE.
          result-also = COND #( WHEN result-also IS INITIAL THEN kind_text( ls_token-kind )
                                ELSE |{ result-also }, { kind_text( ls_token-kind ) }| ).
        ENDIF.
        EXIT.
      ENDLOOP.
    ENDLOOP.

    " a batch from another element of the same label narrows a product
    IF result-kind = z2ui5_if_mob_types=>c_kind-product.
      LOOP AT tokens INTO ls_token WHERE element <> lv_element AND kind = z2ui5_if_mob_types=>c_kind-batch.
        result-batch = ls_token-value.
        EXIT.
      ENDLOOP.
    ENDIF.

  ENDMETHOD.

  METHOD kind_text.

    CASE kind.
      WHEN z2ui5_if_mob_types=>c_kind-hu.
        result = `Handling unit`.
      WHEN z2ui5_if_mob_types=>c_kind-bin.
        result = `Storage bin`.
      WHEN z2ui5_if_mob_types=>c_kind-product.
        result = `Product`.
      WHEN z2ui5_if_mob_types=>c_kind-batch.
        result = `Batch`.
      WHEN OTHERS.
        result = kind.
    ENDCASE.

  ENDMETHOD.

  METHOD rows_map.

    LOOP AT quants INTO DATA(ls_quant).
      DATA(lv_index) = |{ sy-tabix }|.
      INSERT VALUE #( storage_type  = ls_quant-storage_type
                      bin           = VALUE #( text        = ls_quant-bin
                                               press       = COND #( WHEN ls_quant-bin IS NOT INITIAL THEN `BIN` )
                                               press_value = ls_quant-bin )
                      handling_unit = VALUE #( text        = ls_quant-handling_unit
                                               press       = COND #( WHEN ls_quant-handling_unit IS NOT INITIAL THEN `HU` )
                                               press_value = ls_quant-handling_unit )
                      product       = VALUE #( title       = ls_quant-product
                                               text        = ls_quant-description
                                               press       = COND #( WHEN ls_quant-product IS NOT INITIAL THEN `PRODUCT` )
                                               press_value = ls_quant-product )
                      batch         = ls_quant-batch
                      stock_type    = stock_type_text( ls_quant-stock_type )
                      owner         = ls_quant-owner
                      best_before   = COND #( WHEN ls_quant-best_before IS NOT INITIAL
                                              THEN |{ ls_quant-best_before+6(2) }.{ ls_quant-best_before+4(2) }.{ ls_quant-best_before(4) }| )
                      quantity      = VALUE #( number = zabaputil_cl_util_util_context=>conv_number_to_string_short( ls_quant-quantity )
                                               unit   = ls_quant-unit )
                      serials       = VALUE #( text        = `Show`
                                               press       = `SERIALS`
                                               press_value = lv_index )
                      issue         = VALUE #( text        = `Post out`
                                               press       = `ISSUE`
                                               press_value = lv_index ) ) INTO TABLE result.
    ENDLOOP.

  ENDMETHOD.

  METHOD totals_text.

    TYPES:
      BEGIN OF ty_s_total,
        unit     TYPE string,
        quantity TYPE zcerp_if_ewm_stk_source=>ty_quantity,
      END OF ty_s_total.
    DATA lt_total TYPE STANDARD TABLE OF ty_s_total WITH EMPTY KEY.

    LOOP AT quants INTO DATA(ls_quant).
      ASSIGN lt_total[ unit = ls_quant-unit ] TO FIELD-SYMBOL(<ls_total>).
      IF sy-subrc <> 0.
        INSERT VALUE #( unit = ls_quant-unit ) INTO TABLE lt_total ASSIGNING <ls_total>.
      ENDIF.
      <ls_total>-quantity = <ls_total>-quantity + ls_quant-quantity.
    ENDLOOP.

    LOOP AT lt_total INTO DATA(ls_total).
      DATA(lv_text) = condense( |{ zabaputil_cl_util_util_context=>conv_number_to_string_short( ls_total-quantity ) } { ls_total-unit }| ).
      result = COND #( WHEN result IS INITIAL THEN lv_text ELSE |{ result }, { lv_text }| ).
    ENDLOOP.

  ENDMETHOD.

  METHOD stock_type_text.

    DATA(lv_type) = to_upper( condense( CONV string( stock_type ) ) ).
    IF lv_type IS INITIAL.
      RETURN.
    ENDIF.

    CASE lv_type(1).
      WHEN `F`.
        result = |{ lv_type } unrestricted|.
      WHEN `Q`.
        result = |{ lv_type } quality inspection|.
      WHEN `B`.
        result = |{ lv_type } blocked|.
      WHEN OTHERS.
        result = lv_type.
    ENDCASE.

  ENDMETHOD.

ENDCLASS.
