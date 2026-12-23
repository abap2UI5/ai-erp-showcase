"! <p class="shorttext synchronized" lang="en">Purchase requisitions - the app</p>
"!
"! Start with: <em>?app_start=zcerp_cl_mm_preq_app</em>
"! (with <em>&source=demo</em> for the purchasing data of the mock, without a
"! system, and <em>&plant=...</em> to read a plant at once)
"!
"! The requisition items of a plant in a grid like a spreadsheet
"! (z2ui5_cl_cci_data_grid): quantity, price, delivery date and vendor are
"! typed or pasted from spreadsheet for many items at once, the value is worked
"! out anew after every edit. The check boxes select items to
"! <ul>
"! <li>release them, or take the release back (after a confirmation)</li>
"! <li>order them: the released items become one purchase order per vendor,
"! with the quantities, prices, dates and vendors of the grid</li>
"! </ul>
"! What is typed into the grid is saved in the requisition item at once
"! (zcerp_if_mm_preq_source=>requisition_change); an item the system does
"! not take keeps its values from before, with the message.
"! The screen and the code are English.
"!
"! The data come from a <em>zcerp_if_mm_preq_source</em>:
"! zcerp_cl_mm_preq_source_live, which reads and posts through business-api.
"! With <em>source=demo</em> business-api answers with its mock
"! (zcerp_cl_99_app, the common entry, in every roundtrip).
CLASS zcerp_cl_mm_preq_app DEFINITION
  INHERITING FROM zcerp_cl_99_app
  PUBLIC
  FINAL
  CREATE PUBLIC.

  PUBLIC SECTION.

    CONSTANTS:
      BEGIN OF cs_view,
        open    TYPE string VALUE `OPEN`,
        release TYPE string VALUE `RELEASE`,
        all     TYPE string VALUE `ALL`,
      END OF cs_view.

    " ONLY bound data here - PUBLIC attributes are serialized every roundtrip
    TYPES:
      BEGIN OF ty_s_row,
        requisition TYPE string,
        item        TYPE string,
        material    TYPE string,
        text        TYPE string,
        quantity    TYPE zcerp_if_mm_preq_source=>ty_quantity,
        unit        TYPE string,
        price       TYPE zcerp_if_mm_preq_source=>ty_amount,
        value       TYPE zcerp_if_mm_preq_source=>ty_amount,
        currency    TYPE string,
        delivery    TYPE d,
        vendor      TYPE string,
        vendor_name TYPE string,
        requester   TYPE string,
        status      TYPE string,
        selected    TYPE abap_bool,
        plant       TYPE string,
        stge_loc    TYPE string,
        purch_org   TYPE string,
        purch_group TYPE string,
        released    TYPE abap_bool,
        to_release  TYPE abap_bool,
        order       TYPE string,
      END OF ty_s_row,
      BEGIN OF ty_s_key,
        key  TYPE string,
        text TYPE string,
      END OF ty_s_key,
      BEGIN OF ty_s_order,
        vendor TYPE string,
        items  TYPE zcerp_if_mm_preq_source=>ty_t_order_item,
      END OF ty_s_order.
    TYPES ty_t_row TYPE STANDARD TABLE OF ty_s_row WITH EMPTY KEY.
    TYPES ty_t_key TYPE STANDARD TABLE OF ty_s_key WITH EMPTY KEY.
    TYPES ty_t_order TYPE STANDARD TABLE OF ty_s_order WITH EMPTY KEY.

    " the filter
    DATA selection TYPE REF TO z2ui5_cl_utk_var_filter.
    DATA show   TYPE string VALUE `OPEN`.
    DATA t_view TYPE ty_t_key.
    " the release code the items are released with
    DATA code   TYPE string VALUE `01`.

    " the grid
    DATA t_row    TYPE ty_t_row.
    DATA t_column TYPE z2ui5_cl_cci_data_grid=>ty_t_column.
    DATA t_change TYPE z2ui5_cl_cci_data_grid=>ty_t_change.
    DATA total    TYPE string.

    "! The text of the status of an item - also what the grid groups by
    CLASS-METHODS status_of
      IMPORTING
        row           TYPE ty_s_row
      RETURNING
        VALUE(result) TYPE string.

    "! The rows of the grid from the requisition items, filtered by the view
    CLASS-METHODS rows_of
      IMPORTING
        requisitions  TYPE zcerp_if_mm_preq_source=>ty_t_requisition
        vendors       TYPE zcerp_if_mm_preq_source=>ty_t_vendor
        view          TYPE string
      RETURNING
        VALUE(result) TYPE ty_t_row.

    "! Value, vendor name and status of the rows anew - after an edit
    CLASS-METHODS rows_refresh
      IMPORTING
        vendors TYPE zcerp_if_mm_preq_source=>ty_t_vendor
      CHANGING
        rows    TYPE ty_t_row.

    "! The purchase orders of the selected rows: one per vendor. A row that
    "! cannot be ordered - not released, ordered already, without vendor or
    "! quantity - is left out with a message.
    CLASS-METHODS orders_of
      IMPORTING
        rows     TYPE ty_t_row
      EXPORTING
        orders   TYPE ty_t_order
        messages TYPE string_table.

    "! The rows whose quantity, price, delivery date or vendor the last edit
    "! of the grid changed - once each; rows pasted without a requisition
    "! are left out
    CLASS-METHODS changed_of
      IMPORTING
        changes       TYPE z2ui5_cl_cci_data_grid=>ty_t_change
        rows          TYPE ty_t_row
      RETURNING
        VALUE(result) TYPE ty_t_row.

    "! The columns of the grid; the vendors are the values of the vendor column
    CLASS-METHODS columns_of
      IMPORTING
        vendors       TYPE zcerp_if_mm_preq_source=>ty_t_vendor
      RETURNING
        VALUE(result) TYPE z2ui5_cl_cci_data_grid=>ty_t_column.

  PROTECTED SECTION.
    METHODS app_main REDEFINITION.
    DATA client      TYPE REF TO z2ui5_if_client.
    " the source, kept over the roundtrips
    DATA source      TYPE REF TO zcerp_if_mm_preq_source.
    DATA mt_vendor   TYPE zcerp_if_mm_preq_source=>ty_t_vendor.
    " the rows as saved - what an item the system does not take goes back to
    DATA mt_saved    TYPE ty_t_row.

    METHODS view_display.
    METHODS on_event.
    METHODS requisitions_load.
    METHODS release
      IMPORTING
        reset TYPE abap_bool DEFAULT abap_false.
    METHODS orders_create.
    METHODS changes_save.
    METHODS total_set.
    METHODS source_get
      RETURNING
        VALUE(result) TYPE REF TO zcerp_if_mm_preq_source.

  PRIVATE SECTION.
ENDCLASS.


CLASS zcerp_cl_mm_preq_app IMPLEMENTATION.

  METHOD app_main.

    me->client = client.

    IF client->check_on_init( ).
      selection = z2ui5_cl_utk_var_filter=>factory_by_fields(
          fields = VALUE #( ( name = `PLANT` label = `Plant` ) )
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
      t_view = VALUE #( ( key = cs_view-open    text = `Not ordered` )
                        ( key = cs_view-release text = `For release` )
                        ( key = cs_view-all     text = `All` ) ).
      IF selection->is_empty( ) = abap_false.
        requisitions_load( ).
      ELSE.
        t_column = columns_of( mt_vendor ).
        strip->set( `Please enter a plant.` ).
      ENDIF.
      view_display( ).
    ELSEIF client->check_on_event( z2ui5_cl_utk_pop_confirm=>cs_event-confirmed ).
      " yes to the question before the release is taken back
      release( reset = abap_true ).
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

    DATA(box) = zcerp_cl_99_showcase=>workspace( page = page app = `ZCERP_CL_MM_PREQ_APP`
        title = `Purchase requisitions` ).

    selection->set_output( client = client
                           view   = box ).

    box->ele( `HBox`
        )->a( n = `alignItems` v = `End`
        )->a( n = `wrap`       v = `Wrap`

        )->ele( `VBox`
            )->a( n = `class` v = `sapUiSmallMarginEnd`
            )->tag( `Label`
                )->a( n = `text`     v = `Display`
                )->a( n = `labelFor` v = `view`
            )->ele( `Select`
                )->a( n = `id`          v = `view`
                )->a( n = `selectedKey` v = client->_bind( show )
                )->a( n = `items`       v = client->_bind( t_view )
                )->a( n = `width`       v = `11rem`
                )->tag( n = `Item` ns = `core`
                    )->a( n = `key`  v = `{KEY}`
                    )->a( n = `text` v = `{TEXT}`
            )->end(
        )->end(

        )->ele( `VBox`
            )->a( n = `class` v = `sapUiSmallMarginEnd`
            )->tag( `Label`
                )->a( n = `text`     v = `Release code`
                )->a( n = `labelFor` v = `code`
            )->tag( `Input`
                )->a( n = `id`    v = `code`
                )->a( n = `value` v = client->_bind( code )
                )->a( n = `width` v = `5rem`
        )->end(

        )->tag( `Button`
            )->a( n = `text`  v = `Read`
            )->a( n = `icon`  v = `sap-icon://refresh`
            )->a( n = `type`  v = `Emphasized`
            )->a( n = `press` v = client->_event( `SEARCH` ) ).

    strip->set_output( client      = client
                       view        = box
                       style_class = `sapUiSmallMarginTop` ).

    box->ele( `OverflowToolbar`
        )->a( n = `class` v = `sapUiSmallMarginTop`
        )->tag( `Title`
            )->a( n = `text`  v = client->_bind( total )
            )->a( n = `level` v = `H4`
        )->tag( `ToolbarSpacer`
        )->tag( `Button`
            )->a( n = `text`  v = `Release`
            )->a( n = `icon`  v = `sap-icon://accept`
            )->a( n = `press` v = client->_event( `RELEASE` )
        )->tag( `Button`
            )->a( n = `text`  v = `Take back release`
            )->a( n = `icon`  v = `sap-icon://undo`
            )->a( n = `press` v = client->_event( `RESET` )
        )->tag( `Button`
            )->a( n = `text`  v = `Create purchase orders`
            )->a( n = `icon`  v = `sap-icon://cart-approval`
            )->a( n = `type`  v = `Emphasized`
            )->a( n = `press` v = client->_event( `ORDER` ) ).

    z2ui5_cl_cci_data_grid=>render(
        view          = box
        columns       = client->_bind( t_column )
        rows          = client->_bind( t_row )
        changes       = client->_bind( t_change )
        groupby       = `STATUS`
        selectionmode = z2ui5_cl_cci_data_grid=>cs_selection_mode-multi
        language      = `en`
        height        = `560px`
        change        = client->_event( `CHANGE` ) ).

    client->view_display( view->stringify( ) ).

  ENDMETHOD.

  METHOD on_event.

    CASE client->get_event( ).
      WHEN `SEARCH`.
        requisitions_load( ).
      WHEN `CHANGE`.
        " t_row holds the new values: value, vendor name and status anew
        rows_refresh( EXPORTING vendors = mt_vendor
                      CHANGING  rows    = t_row ).
        changes_save( ).
        total_set( ).
      WHEN `RELEASE`.
        release( ).
        view_display( ).
      WHEN `RESET`.
        IF NOT line_exists( t_row[ selected = abap_true ] ).
          strip->set( val  = `Please select items with the checkboxes.`
                      type = `Warning` ).
          RETURN.
        ENDIF.
        client->nav_app_call( z2ui5_cl_utk_pop_confirm=>factory(
                                  i_question_text       = `Take back the release of the selected items?`
                                  i_title               = `Confirmation`
                                  i_button_text_confirm = `Yes`
                                  i_button_text_cancel  = `Cancel` ) ).
      WHEN `ORDER`.
        orders_create( ).
        view_display( ).
    ENDCASE.

  ENDMETHOD.

  METHOD source_get.

    " one source: what it reads - a system or the sample data - is said by
    " zcerp_cl_99_app_source at the start of the roundtrip
    IF source IS NOT BOUND.
      source = NEW zcerp_cl_mm_preq_source_live( ).
    ENDIF.
    result = source.

  ENDMETHOD.

  METHOD requisitions_load.

    CLEAR: t_row, t_change.
    strip->clear( ).
    TRY.
        source_get( )->requisitions_read( EXPORTING plant        = selection->range( name  = `PLANT`
                                                                                     upper = abap_true )
                                          IMPORTING requisitions = DATA(lt_requisition)
                                                    messages     = DATA(lt_message) ).
        IF lt_message IS INITIAL.
          source_get( )->vendors_read( EXPORTING requisitions = lt_requisition
                                       IMPORTING vendors      = mt_vendor
                                                 messages     = lt_message ).
        ENDIF.
      CATCH cx_root INTO DATA(lx_error).
        lt_message = VALUE #( ( lx_error->get_text( ) ) ).
    ENDTRY.
    t_column = columns_of( mt_vendor ).
    IF lt_message IS NOT INITIAL.
      strip->set_texts( val  = lt_message
                        type = `Error` ).
      total_set( ).
      RETURN.
    ENDIF.

    t_row = rows_of( requisitions = lt_requisition
                     vendors      = mt_vendor
                     view         = show ).
    mt_saved = t_row.
    total_set( ).
    IF t_row IS INITIAL.
      strip->set( `No purchase requisitions for this selection.` ).
    ELSE.
      strip->set( `Change the quantity, price, delivery date and supplier directly in the table or paste them from spreadsheet; ` &&
                  `select items with the checkboxes.` ).
    ENDIF.

  ENDMETHOD.

  METHOD release.

    DATA lt_text TYPE string_table.
    DATA lv_done TYPE i.

    DATA(lv_type) = `Success`.
    LOOP AT t_row INTO DATA(ls_row) WHERE selected = abap_true.
      IF ls_row-order IS NOT INITIAL.
        INSERT |{ ls_row-requisition }/{ ls_row-item }: already ordered| INTO TABLE lt_text.
        lv_type = `Warning`.
        CONTINUE.
      ENDIF.
      IF reset = abap_false.
        IF ls_row-to_release = abap_false.
          INSERT |{ ls_row-requisition }/{ ls_row-item }: already released| INTO TABLE lt_text.
          lv_type = `Warning`.
          CONTINUE.
        ENDIF.
        source_get( )->release( EXPORTING requisition = ls_row-requisition
                                          item        = ls_row-item
                                          code        = code
                                IMPORTING messages    = DATA(lt_message)
                                          is_error    = DATA(lv_error) ).
      ELSE.
        source_get( )->release_reset( EXPORTING requisition = ls_row-requisition
                                                item        = ls_row-item
                                                code        = code
                                      IMPORTING messages    = lt_message
                                                is_error    = lv_error ).
      ENDIF.
      IF lv_error = abap_true.
        lv_type = `Error`.
        LOOP AT lt_message INTO DATA(ls_message).
          INSERT |{ ls_row-requisition }/{ ls_row-item }: { ls_message-text }| INTO TABLE lt_text.
        ENDLOOP.
      ELSE.
        lv_done = lv_done + 1.
      ENDIF.
    ENDLOOP.

    IF lv_done = 0 AND lt_text IS INITIAL.
      strip->set( val  = `Please select items with the checkboxes.`
                  type = `Warning` ).
      RETURN.
    ENDIF.

    " read anew, the edits of the grid are kept for the rows that are still there
    DATA(lt_before) = t_row.
    requisitions_load( ).
    LOOP AT t_row ASSIGNING FIELD-SYMBOL(<ls_row>).
      DATA(ls_before) = VALUE #( lt_before[ requisition = <ls_row>-requisition item = <ls_row>-item ] OPTIONAL ).
      IF ls_before IS NOT INITIAL.
        <ls_row>-quantity = ls_before-quantity.
        <ls_row>-price    = ls_before-price.
        <ls_row>-delivery = ls_before-delivery.
        <ls_row>-vendor   = ls_before-vendor.
      ENDIF.
    ENDLOOP.
    rows_refresh( EXPORTING vendors = mt_vendor
                  CHANGING  rows    = t_row ).
    total_set( ).

    INSERT COND #( WHEN reset = abap_true THEN |Release of { lv_done } item(s) taken back.|
                   ELSE |{ lv_done } item(s) released.| ) INTO lt_text INDEX 1.
    strip->set_texts( val  = lt_text
                      type = lv_type ).

  ENDMETHOD.

  METHOD orders_create.

    DATA lt_done TYPE string_table.

    orders_of( EXPORTING rows     = t_row
               IMPORTING orders   = DATA(lt_order)
                         messages = DATA(lt_text) ).
    IF lt_order IS INITIAL.
      INSERT `No orderable item selected - only released items with a supplier.` INTO lt_text INDEX 1.
      strip->set_texts( val  = lt_text
                        type = `Warning` ).
      RETURN.
    ENDIF.

    DATA(lv_type) = COND string( WHEN lt_text IS INITIAL THEN `Success` ELSE `Warning` ).
    LOOP AT lt_order INTO DATA(ls_order).
      source_get( )->order_create( EXPORTING vendor   = ls_order-vendor
                                             items    = ls_order-items
                                   IMPORTING order    = DATA(lv_order)
                                             messages = DATA(lt_message)
                                             is_error = DATA(lv_error) ).
      IF lv_error = abap_true.
        lv_type = `Error`.
        LOOP AT lt_message INTO DATA(ls_message) WHERE type = `Error`.
          INSERT |Supplier { ls_order-vendor }: { ls_message-text }| INTO TABLE lt_text.
        ENDLOOP.
      ELSE.
        INSERT |{ lv_order } ({ lines( ls_order-items ) } items, supplier { ls_order-vendor })| INTO TABLE lt_done.
      ENDIF.
    ENDLOOP.

    requisitions_load( ).
    IF lt_done IS NOT INITIAL.
      INSERT |Purchase order(s) created: { concat_lines_of( table = lt_done
                                                          sep   = `, ` ) }.| INTO lt_text INDEX 1.
    ENDIF.
    strip->set_texts( val  = lt_text
                      type = lv_type ).

  ENDMETHOD.

  METHOD changes_save.

    DATA lt_text  TYPE string_table.
    DATA lv_saved TYPE i.
    FIELD-SYMBOLS <ls_row>   TYPE ty_s_row.
    FIELD-SYMBOLS <ls_saved> TYPE ty_s_row.

    DATA(lv_type) = `Success`.
    DATA(lt_changed) = changed_of( changes = t_change
                                   rows    = t_row ).
    IF lt_changed IS INITIAL.
      RETURN.
    ENDIF.

    LOOP AT lt_changed INTO DATA(ls_changed).
      source_get( )->requisition_change( EXPORTING requisition = CORRESPONDING #( ls_changed )
                                         IMPORTING messages    = DATA(lt_message)
                                                   is_error    = DATA(lv_error) ).
      READ TABLE t_row ASSIGNING <ls_row>
           WITH KEY requisition = ls_changed-requisition item = ls_changed-item.
      IF sy-subrc <> 0.
        CONTINUE.
      ENDIF.
      READ TABLE mt_saved ASSIGNING <ls_saved>
           WITH KEY requisition = ls_changed-requisition item = ls_changed-item.
      IF sy-subrc <> 0.
        CONTINUE.
      ENDIF.
      IF lv_error = abap_true.
        lv_type = `Error`.
        LOOP AT lt_message INTO DATA(ls_message) WHERE type = `Error`.
          INSERT |{ ls_changed-requisition }/{ ls_changed-item }: { ls_message-text }| INTO TABLE lt_text.
        ENDLOOP.
        " back to what is saved, the selection stays
        DATA(lv_selected) = <ls_row>-selected.
        <ls_row> = <ls_saved>.
        <ls_row>-selected = lv_selected.
      ELSE.
        lv_saved = lv_saved + 1.
        <ls_saved> = <ls_row>.
      ENDIF.
    ENDLOOP.

    rows_refresh( EXPORTING vendors = mt_vendor
                  CHANGING  rows    = t_row ).
    IF lv_saved > 0.
      INSERT |{ lv_saved } item(s) saved.| INTO lt_text INDEX 1.
    ENDIF.
    strip->set_texts( val  = lt_text
                      type = lv_type ).

  ENDMETHOD.

  METHOD changed_of.

    LOOP AT changes INTO DATA(ls_change).
      IF ls_change-row < 1 OR ls_change-row > lines( rows ).
        CONTINUE.
      ENDIF.
      CASE to_upper( ls_change-field ).
        WHEN `QUANTITY` OR `PRICE` OR `DELIVERY` OR `VENDOR`.
          DATA(ls_row) = rows[ ls_change-row ].
          IF ls_row-requisition IS INITIAL
             OR line_exists( result[ requisition = ls_row-requisition item = ls_row-item ] ).
            CONTINUE.
          ENDIF.
          INSERT ls_row INTO TABLE result.
      ENDCASE.
    ENDLOOP.

  ENDMETHOD.

  METHOD total_set.

    DATA lv_value TYPE zcerp_if_mm_preq_source=>ty_amount.

    LOOP AT t_row INTO DATA(ls_row).
      lv_value = lv_value + ls_row-value.
    ENDLOOP.
    total = |{ lines( t_row ) } items, value { zabaputil_cl_util_util_context=>conv_number_to_string(
                                                      val           = lv_value
                                                      decimals      = 2
                                                      sep_thousands = '.'
                                                      sep_decimal   = ',' ) } EUR|.

  ENDMETHOD.

  METHOD status_of.

    IF row-order IS NOT INITIAL.
      result = |Ordered with { row-order }|.
    ELSEIF row-to_release = abap_true.
      result = `For release`.
    ELSEIF row-vendor IS INITIAL.
      result = `Released, without supplier`.
    ELSE.
      result = `Released, orderable`.
    ENDIF.

  ENDMETHOD.

  METHOD rows_of.

    LOOP AT requisitions INTO DATA(ls_requisition) WHERE deleted = abap_false.
      CASE view.
        WHEN cs_view-open.
          IF ls_requisition-order IS NOT INITIAL.
            CONTINUE.
          ENDIF.
        WHEN cs_view-release.
          IF ls_requisition-to_release = abap_false OR ls_requisition-order IS NOT INITIAL.
            CONTINUE.
          ENDIF.
      ENDCASE.
      INSERT CORRESPONDING #( ls_requisition ) INTO TABLE result.
    ENDLOOP.
    rows_refresh( EXPORTING vendors = vendors
                  CHANGING  rows    = result ).

  ENDMETHOD.

  METHOD rows_refresh.

    LOOP AT rows ASSIGNING FIELD-SYMBOL(<ls_row>).
      <ls_row>-vendor      = condense( <ls_row>-vendor ).
      <ls_row>-value       = <ls_row>-quantity * <ls_row>-price.
      <ls_row>-vendor_name = VALUE #( vendors[ vendor = <ls_row>-vendor ]-name OPTIONAL ).
      IF <ls_row>-vendor_name IS INITIAL AND <ls_row>-vendor IS NOT INITIAL.
        <ls_row>-vendor_name = `unknown`.
      ENDIF.
      <ls_row>-status = status_of( <ls_row> ).
    ENDLOOP.

  ENDMETHOD.

  METHOD orders_of.

    CLEAR: orders, messages.

    LOOP AT rows INTO DATA(ls_row) WHERE selected = abap_true.
      DATA(lv_name) = |{ ls_row-requisition }/{ ls_row-item }|.
      IF ls_row-order IS NOT INITIAL.
        INSERT |{ lv_name }: already ordered.| INTO TABLE messages.
        CONTINUE.
      ELSEIF ls_row-to_release = abap_true.
        INSERT |{ lv_name }: not released.| INTO TABLE messages.
        CONTINUE.
      ELSEIF ls_row-vendor IS INITIAL.
        INSERT |{ lv_name }: no supplier.| INTO TABLE messages.
        CONTINUE.
      ELSEIF ls_row-quantity <= 0.
        INSERT |{ lv_name }: no quantity.| INTO TABLE messages.
        CONTINUE.
      ENDIF.
      READ TABLE orders ASSIGNING FIELD-SYMBOL(<ls_order>) WITH KEY vendor = ls_row-vendor.
      IF sy-subrc <> 0.
        INSERT VALUE #( vendor = ls_row-vendor ) INTO TABLE orders ASSIGNING <ls_order>.
      ENDIF.
      INSERT CORRESPONDING #( ls_row ) INTO TABLE <ls_order>-items.
    ENDLOOP.

  ENDMETHOD.

  METHOD columns_of.

    DATA lt_vendor TYPE string_table.

    LOOP AT vendors INTO DATA(ls_vendor).
      INSERT ls_vendor-vendor INTO TABLE lt_vendor.
    ENDLOOP.
    SORT lt_vendor.

    result = VALUE #(
      ( field = `REQUISITION` title = `Requisition` width = `100` frozen = abap_true header_filter = abap_true )
      ( field = `ITEM`        title = `Item`        width = `60`  frozen = abap_true )
      ( field = `MATERIAL`    title = `Material`    width = `90`  header_filter = abap_true )
      ( field = `TEXT`        title = `Short text`    min_width = `180` )
      ( field = `QUANTITY`    title = `Quantity`       width = `90`  type = z2ui5_cl_cci_data_grid=>cs_type-number
        decimals = 0 editable = abap_true )
      ( field = `UNIT`        title = `Unit`        width = `50` )
      ( field = `PRICE`       title = `Price`       width = `90`  type = z2ui5_cl_cci_data_grid=>cs_type-number
        decimals = 2 editable = abap_true )
      ( field = `VALUE`       title = `Value`        width = `110` type = z2ui5_cl_cci_data_grid=>cs_type-number
        decimals = 2 calc = z2ui5_cl_cci_data_grid=>cs_calc-sum )
      ( field = `DELIVERY`    title = `Delivery date` width = `120` type = z2ui5_cl_cci_data_grid=>cs_type-date
        editable = abap_true )
      ( field = `VENDOR`      title = `Supplier`   width = `100` type = z2ui5_cl_cci_data_grid=>cs_type-select
        options = concat_lines_of( table = lt_vendor
                                   sep   = `,` ) editable = abap_true )
      ( field = `VENDOR_NAME` title = `Name`        min_width = `180` header_filter = abap_true )
      ( field = `REQUESTER`   title = `Requester`  width = `110` ) ).

  ENDMETHOD.

ENDCLASS.
