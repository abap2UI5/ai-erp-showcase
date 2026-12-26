"! <p class="shorttext synchronized" lang="en">Goods movement - the app</p>
"!
"! Start with: <em>?app_start=zcerp_cl_im_gm_app</em>
"! (with <em>&source=demo</em> for the sample stock, without a system, and
"! <em>&movement=...&plant=...&location=...</em> to start with them)
"!
"! A free goods movement like MIGO: a movement type from a fixed list of the
"! usual ones (cs_movement - which fields a movement type needs is read
"! nowhere, the list says it), the header (posting date, document date,
"! text, reference) and the items in a grid like a spreadsheet
"! (z2ui5_cl_cci_data_grid) - typed or pasted from spreadsheet, a paste longer
"! than the grid adds rows. The grid has the columns the movement type
"! asks for: a cost center for 201 and 551, an order for 261, the
"! receiving storage location for 311, plant and storage location for 301.
"! Check fills the short text and the unit of every material and says per
"! row what is missing; Post checks again and posts all rows as one
"! material document, which the material documents
"! (zcerp_cl_im_doc_app) then show. The screen and the code are English.
"!
"! The data come from a <em>zcerp_if_im_gm_source</em>:
"! zcerp_cl_im_gm_source_live, which reads and posts through business-api.
"! With <em>source=demo</em> business-api answers with its mock - plant 1000
"! with its storage locations 0001 and 0002; the grid starts with two rows
"! of a goods issue to a cost center.
CLASS zcerp_cl_im_gm_app DEFINITION
  INHERITING FROM zcerp_cl_99_app
  PUBLIC
  FINAL
  CREATE PUBLIC.

  PUBLIC SECTION.

    "! The rows of an empty grid
    CONSTANTS c_rows TYPE i VALUE 5.

    CONSTANTS:
      "! What an item needs besides material, quantity and place
      BEGIN OF cs_need,
        none        TYPE string VALUE ``,
        cost_center TYPE string VALUE `COST_CENTER`,
        order       TYPE string VALUE `ORDER`,
        location    TYPE string VALUE `TO_LOCATION`,
        plant       TYPE string VALUE `TO_PLANT`,
      END OF cs_need.

    " ONLY bound data here - PUBLIC attributes are serialized every roundtrip
    TYPES:
      "! A movement type of the fixed list: what it does and what it needs
      BEGIN OF ty_s_movement_def,
        movement_type TYPE string,
        " a value of zcerp_if_im_gm_source=>cs_kind
        kind          TYPE string,
        " a value of cs_need
        need          TYPE string,
        " the text when the system has none
        text          TYPE string,
      END OF ty_s_movement_def,
      "! A row of the grid - every cell as typed; QUANTITY is a number the
      "! grid writes as one
      BEGIN OF ty_s_line,
        material    TYPE string,
        description TYPE string,
        quantity    TYPE string,
        unit        TYPE string,
        plant       TYPE string,
        location    TYPE string,
        batch       TYPE string,
        cost_center TYPE string,
        order_id    TYPE string,
        to_plant    TYPE string,
        to_location TYPE string,
        text        TYPE string,
        status      TYPE string,
      END OF ty_s_line,
      BEGIN OF ty_s_key,
        key  TYPE string,
        text TYPE string,
      END OF ty_s_key.
    TYPES ty_t_movement_def TYPE STANDARD TABLE OF ty_s_movement_def WITH EMPTY KEY.
    TYPES ty_t_line TYPE STANDARD TABLE OF ty_s_line WITH EMPTY KEY.
    TYPES ty_t_key TYPE STANDARD TABLE OF ty_s_key WITH EMPTY KEY.

    " the header
    DATA movement_type    TYPE string VALUE `201`.
    DATA t_movement       TYPE ty_t_key.
    DATA movement_info    TYPE string.
    " dates as yyyyMMdd - the format of the DatePicker
    DATA posting_date     TYPE string.
    DATA document_date    TYPE string.
    DATA header_text      TYPE string.
    DATA reference        TYPE string.
    " what an empty plant or storage location of a row is
    DATA default_plant    TYPE string.
    DATA default_location TYPE string.

    " the items
    DATA t_column TYPE z2ui5_cl_cci_data_grid=>ty_t_column.
    DATA t_line   TYPE ty_t_line.
    DATA t_change TYPE z2ui5_cl_cci_data_grid=>ty_t_change.

    " the document posted last
    DATA has_document TYPE abap_bool.

    "! The movement types the app posts, in the order of the list
    CLASS-METHODS movement_defs
      RETURNING
        VALUE(result) TYPE ty_t_movement_def.

    "! The columns of the grid for a movement type: material, quantity and
    "! place, the field the movement type needs, the text and the result of
    "! the check
    CLASS-METHODS grid_columns
      IMPORTING
        movement      TYPE ty_s_movement_def
      RETURNING
        VALUE(result) TYPE z2ui5_cl_cci_data_grid=>ty_t_column.

    "! Checks the rows that are filled: fills short text and unit from the
    "! material, an empty plant and storage location from the defaults, and
    "! the status of every row; the items to post where nothing is wrong
    "! @parameter materials | the materials of the rows, as read
    "! @parameter locations | the storage locations of the plants of the rows
    "! @parameter items     | what to post - empty when a row is wrong
    "! @parameter messages  | what is wrong, row by row
    CLASS-METHODS lines_check
      IMPORTING
        movement         TYPE ty_s_movement_def
        materials        TYPE zcerp_if_im_gm_source=>ty_t_material
        locations        TYPE zcerp_if_im_gm_source=>ty_t_location
        default_plant    TYPE string OPTIONAL
        default_location TYPE string OPTIONAL
      EXPORTING
        items            TYPE zcerp_if_im_gm_source=>ty_t_item
        messages         TYPE string_table
      CHANGING
        lines            TYPE ty_t_line.

    "! The rows that hold a material or a quantity
    CLASS-METHODS lines_filled
      IMPORTING
        lines         TYPE ty_t_line
      RETURNING
        VALUE(result) TYPE i.

  PROTECTED SECTION.
    METHODS app_main REDEFINITION.
    DATA client      TYPE REF TO z2ui5_if_client.
    " the document posted last
    DATA document    TYPE string.
    DATA year        TYPE string.
    DATA source      TYPE REF TO zcerp_if_im_gm_source.

    METHODS view_display.
    METHODS on_event.
    METHODS movement_set.
    METHODS movements_load.
    "! Reads what the check needs and checks the rows
    "! @parameter result | abap_true: every row is right, items holds them
    METHODS check
      EXPORTING
        items         TYPE zcerp_if_im_gm_source=>ty_t_item
      RETURNING
        VALUE(result) TYPE abap_bool.
    METHODS post.
    METHODS lines_reset.
    METHODS source_get
      RETURNING
        VALUE(result) TYPE REF TO zcerp_if_im_gm_source.

  PRIVATE SECTION.
ENDCLASS.


CLASS zcerp_cl_im_gm_app IMPLEMENTATION.

  METHOD app_main.

    me->client = client.

    IF client->check_on_init( ).
      DATA(lv_today) = zabaputil_cl_util_util_context=>time_get_utc_now( )-date.
      posting_date  = lv_today.
      document_date = lv_today.
      DATA(lv_movement) = client->get_start_param( `movement` ).
      DATA(lt_def) = movement_defs( ).
      IF line_exists( lt_def[ movement_type = lv_movement ] ).
        movement_type = lv_movement.
      ENDIF.
      default_plant    = to_upper( client->get_start_param( `plant` ) ).
      default_location = to_upper( client->get_start_param( `location` ) ).
      lines_reset( ).
      IF default_plant IS INITIAL.
        default_plant    = user_default( `WRK` ).
        default_location = user_default( `LAG` ).
        " on the sample data supplies of the workshop that can be posted at once
        header_text = sample( `IM_GM_TEXT` ).
        sample_rows( EXPORTING key  = `IM_GM_LINES`
                     CHANGING  rows = t_line ).
      ENDIF.
      movements_load( ).
      movement_set( ).
      strip->set( `Type items or paste them from spreadsheet (Ctrl+V), check, post.` ).
      view_display( ).
    ELSEIF client->check_on_event( z2ui5_cl_utk_pop_confirm=>cs_event-confirmed ).
      lines_reset( ).
      strip->clear( ).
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
        )->a( n = `xmlns:mvc`  v = `sap.ui.core.mvc`
        )->a( n = `xmlns:core` v = `sap.ui.core` ).

    z2ui5_cl_cci=>xmlns( root ).

    DATA(page) = root->a( n = `displayBlock` v = `true`
        )->a( n = `height`       v = `100%`

        )->ele( `Page`
            )->a( n = `class` v = `erpPage erpWork` ).
    zcerp_cl_99_showcase=>toolbar( page = page title = `AI ERP Showcase` icon = `sap-icon://factory`
        back = COND #( WHEN client->check_app_prev_stack( ) = abap_true THEN client->_event_nav_app_leave( ) ) ).

    DATA(box) = zcerp_cl_99_showcase=>workspace( page = page app = `ZCERP_CL_IM_GM_APP`
        title = `Post goods movement` ).

    box->ele( `HBox`
        )->a( n = `alignItems` v = `End`
        )->a( n = `wrap`       v = `Wrap`
        )->ele( `VBox`
            )->a( n = `class` v = `sapUiSmallMarginEnd`
            )->tag( `Label`
                )->a( n = `text`     v = `Movement type`
                )->a( n = `labelFor` v = `movement`
            )->ele( `Select`
                )->a( n = `id`          v = `movement`
                )->a( n = `selectedKey` v = client->_bind( movement_type )
                )->a( n = `items`       v = client->_bind( t_movement )
                )->a( n = `change`      v = client->_event( `MOVEMENT` )
                )->a( n = `width`       v = `20rem`
                )->tag( n = `Item` ns = `core`
                    )->a( n = `key`  v = `{KEY}`
                    )->a( n = `text` v = `{TEXT}`
            )->end(
        )->end(
        )->ele( `VBox`
            )->a( n = `class` v = `sapUiSmallMarginEnd`
            )->tag( `Label`
                )->a( n = `text`     v = `Posting date`
                )->a( n = `labelFor` v = `postingDate`
            )->tag( `DatePicker`
                )->a( n = `id`            v = `postingDate`
                )->a( n = `value`         v = client->_bind( posting_date )
                )->a( n = `valueFormat`   v = `yyyyMMdd`
                )->a( n = `displayFormat` v = `dd.MM.yyyy`
                )->a( n = `width`         v = `9rem`
        )->end(
        )->ele( `VBox`
            )->a( n = `class` v = `sapUiSmallMarginEnd`
            )->tag( `Label`
                )->a( n = `text`     v = `Document date`
                )->a( n = `labelFor` v = `documentDate`
            )->tag( `DatePicker`
                )->a( n = `id`            v = `documentDate`
                )->a( n = `value`         v = client->_bind( document_date )
                )->a( n = `valueFormat`   v = `yyyyMMdd`
                )->a( n = `displayFormat` v = `dd.MM.yyyy`
                )->a( n = `width`         v = `9rem`
        )->end(
        )->ele( `VBox`
            )->a( n = `class` v = `sapUiSmallMarginEnd`
            )->tag( `Label`
                )->a( n = `text`     v = `Header text`
                )->a( n = `labelFor` v = `headerText`
            )->tag( `Input`
                )->a( n = `id`        v = `headerText`
                )->a( n = `value`     v = client->_bind( header_text )
                )->a( n = `maxLength` v = `25`
                )->a( n = `width`     v = `14rem`
        )->end(
        )->ele( `VBox`
            )->a( n = `class` v = `sapUiSmallMarginEnd`
            )->tag( `Label`
                )->a( n = `text`     v = `Reference`
                )->a( n = `labelFor` v = `reference`
            )->tag( `Input`
                )->a( n = `id`        v = `reference`
                )->a( n = `value`     v = client->_bind( reference )
                )->a( n = `maxLength` v = `16`
                )->a( n = `width`     v = `10rem`
        )->end(
        )->ele( `VBox`
            )->a( n = `class` v = `sapUiSmallMarginEnd`
            )->tag( `Label`
                )->a( n = `text`     v = `Plant`
                )->a( n = `labelFor` v = `plant`
            )->tag( `Input`
                )->a( n = `id`    v = `plant`
                )->a( n = `value` v = client->_bind( default_plant )
                )->a( n = `width` v = `6rem`
        )->end(
        )->ele( `VBox`
            )->tag( `Label`
                )->a( n = `text`     v = `Storage location`
                )->a( n = `labelFor` v = `location`
            )->tag( `Input`
                )->a( n = `id`    v = `location`
                )->a( n = `value` v = client->_bind( default_location )
                )->a( n = `width` v = `6rem` ).

    box->tag( `Text`
        )->a( n = `text`  v = client->_bind( movement_info )
        )->a( n = `class` v = `sapUiSmallMarginTop` ).

    box->ele( `HBox`
        )->a( n = `alignItems` v = `Center`
        )->a( n = `wrap`       v = `Wrap`
        )->a( n = `class`      v = `sapUiSmallMarginTopBottom`
        )->tag( `Button`
            )->a( n = `text`  v = `Inspect`
            )->a( n = `icon`  v = `sap-icon://validate`
            )->a( n = `press` v = client->_event( `CHECK` )
            )->a( n = `class` v = `sapUiTinyMarginEnd`
        )->tag( `Button`
            )->a( n = `text`  v = `Post`
            )->a( n = `icon`  v = `sap-icon://save`
            )->a( n = `type`  v = `Emphasized`
            )->a( n = `press` v = client->_event( `POST` )
            )->a( n = `class` v = `sapUiTinyMarginEnd`
        )->tag( `Button`
            )->a( n = `text`  v = `Add rows`
            )->a( n = `icon`  v = `sap-icon://add`
            )->a( n = `press` v = client->_event( `ADD_ROWS` )
            )->a( n = `class` v = `sapUiTinyMarginEnd`
        )->tag( `Button`
            )->a( n = `text`  v = `Clear`
            )->a( n = `icon`  v = `sap-icon://delete`
            )->a( n = `press` v = client->_event( `CLEAR` )
            )->a( n = `class` v = `sapUiTinyMarginEnd`
        )->tag( `Button`
            )->a( n = `text`    v = `Display document`
            )->a( n = `icon`    v = `sap-icon://documents`
            )->a( n = `visible` v = client->_bind( has_document )
            )->a( n = `press`   v = client->_event( `SHOW_DOCUMENT` ) ).

    strip->set_output( client = client
                       view   = box ).

    z2ui5_cl_cci_data_grid=>render(
        view     = box
        columns  = client->_bind( t_column )
        rows     = client->_bind( t_line )
        changes  = client->_bind( t_change )
        addrows  = `true`
        language = `en`
        height   = `420px`
        change   = client->_event( `GRID_CHANGE` ) ).

    client->view_display( view->stringify( ) ).

  ENDMETHOD.

  METHOD on_event.

    CASE client->get_event( ).
      WHEN `MOVEMENT`.
        movement_set( ).
      WHEN `GRID_CHANGE`.
        " the values are in t_line already; what was checked is no longer
        LOOP AT t_change INTO DATA(ls_change) WHERE field <> `STATUS`.
          ASSIGN t_line[ ls_change-row ] TO FIELD-SYMBOL(<ls_line>).
          IF sy-subrc = 0.
            CLEAR <ls_line>-status.
          ENDIF.
        ENDLOOP.
      WHEN `ADD_ROWS`.
        DO c_rows TIMES.
          INSERT VALUE #( ) INTO TABLE t_line.
        ENDDO.
      WHEN `CHECK`.
        IF check( ) = abap_true.
          strip->set( val  = `All items are fine - ready to post.`
                      type = `Success` ).
        ENDIF.
      WHEN `POST`.
        post( ).
      WHEN `CLEAR`.
        IF lines_filled( t_line ) = 0.
          lines_reset( ).
        ELSE.
          client->nav_app_call( z2ui5_cl_utk_pop_confirm=>factory( i_question_text       = `Discard the entered items?`
                                                                   i_title               = `Confirm`
                                                                   i_button_text_confirm = `Discard`
                                                                   i_button_text_cancel  = `Continue entering` ) ).
        ENDIF.
      WHEN `SHOW_DOCUMENT`.
        client->nav_app_call( zcerp_cl_im_doc_app=>factory( document    = document
                                                            year        = year
                                                            source_kind = source_kind ) ).
    ENDCASE.

  ENDMETHOD.

  METHOD movement_set.

    DATA(lt_def) = movement_defs( ).
    READ TABLE lt_def INTO DATA(ls_def) WITH KEY movement_type = movement_type.
    IF sy-subrc <> 0.
      ls_def = lt_def[ 1 ].
      movement_type = ls_def-movement_type.
    ENDIF.
    t_column = grid_columns( ls_def ).
    movement_info = SWITCH #( ls_def-need
                              WHEN cs_need-cost_center THEN `Enter a cost center per item.`
                              WHEN cs_need-order       THEN `Enter an order per item.`
                              WHEN cs_need-location    THEN `Enter the receiving storage location per item.`
                              WHEN cs_need-plant       THEN `Enter the receiving plant and its storage location per item.`
                              ELSE SWITCH #( ls_def-kind
                                             WHEN zcerp_if_im_gm_source=>cs_kind-receipt THEN `The stock is received as unrestricted-use.`
                                             ELSE `The stock type changes in the same storage location.` ) ).
    LOOP AT t_line ASSIGNING FIELD-SYMBOL(<ls_line>).
      CLEAR <ls_line>-status.
    ENDLOOP.

  ENDMETHOD.

  METHOD movements_load.

    DATA(lt_def) = movement_defs( ).
    TRY.
        source_get( )->movements_read( EXPORTING movement_types = VALUE #( FOR d IN lt_def ( d-movement_type ) )
                                       IMPORTING movements      = DATA(lt_movement) ).
      CATCH cx_root.
        CLEAR lt_movement.
    ENDTRY.
    CLEAR t_movement.
    LOOP AT lt_def INTO DATA(ls_def).
      DATA(lv_text) = VALUE #( lt_movement[ movement_type = ls_def-movement_type ]-text DEFAULT ls_def-text ).
      INSERT VALUE #( key  = ls_def-movement_type
                      text = |{ ls_def-movement_type } { lv_text }| ) INTO TABLE t_movement.
    ENDLOOP.

  ENDMETHOD.

  METHOD lines_reset.

    CLEAR: t_line, t_change.
    DO c_rows TIMES.
      INSERT VALUE #( ) INTO TABLE t_line.
    ENDDO.

  ENDMETHOD.

  METHOD check.

    DATA lt_material TYPE string_table.
    DATA lt_plant    TYPE string_table.

    CLEAR items.
    result = abap_false.

    DATA(lt_def) = movement_defs( ).
    DATA(ls_def) = VALUE #( lt_def[ movement_type = movement_type ] OPTIONAL ).
    LOOP AT t_line INTO DATA(ls_line).
      INSERT ls_line-material INTO TABLE lt_material.
      INSERT COND #( WHEN ls_line-plant IS INITIAL THEN default_plant ELSE ls_line-plant ) INTO TABLE lt_plant.
      INSERT ls_line-to_plant INTO TABLE lt_plant.
    ENDLOOP.

    TRY.
        source_get( )->materials_read( EXPORTING materials = lt_material
                                       IMPORTING result    = DATA(lt_found)
                                                 messages  = DATA(lt_message) ).
        IF lt_message IS INITIAL.
          source_get( )->locations_read( EXPORTING plants    = lt_plant
                                         IMPORTING locations = DATA(lt_location)
                                                   messages  = lt_message ).
        ENDIF.
        IF lt_message IS INITIAL.
          lines_check( EXPORTING movement         = ls_def
                                 materials        = lt_found
                                 locations        = lt_location
                                 default_plant    = default_plant
                                 default_location = default_location
                       IMPORTING items            = items
                                 messages         = lt_message
                       CHANGING  lines            = t_line ).
        ENDIF.
      CATCH cx_root INTO DATA(lx_error).
        lt_message = VALUE #( ( lx_error->get_text( ) ) ).
    ENDTRY.

    IF lt_message IS NOT INITIAL.
      strip->set_texts( val  = lt_message
                        type = `Error` ).
      RETURN.
    ENDIF.
    result = abap_true.

  ENDMETHOD.

  METHOD post.

    DATA lv_error TYPE abap_bool.
    DATA lt_item  TYPE zcerp_if_im_gm_source=>ty_t_item.

    IF check( IMPORTING items = lt_item ) = abap_false.
      RETURN.
    ENDIF.

    DATA(lt_def) = movement_defs( ).
    DATA(ls_def) = VALUE #( lt_def[ movement_type = movement_type ] OPTIONAL ).
    TRY.
        source_get( )->post( EXPORTING header   = VALUE #( movement_type = movement_type
                                                           kind          = ls_def-kind
                                                           posting_date  = posting_date
                                                           document_date = document_date
                                                           text          = header_text
                                                           reference     = reference )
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

    document     = zabaputil_cl_util_util_context=>conv_alpha_out( lv_document ).
    year         = lv_year.
    has_document = abap_true.
    lines_reset( ).
    strip->set( val  = |Material document { document } / { year } posted ({ lines( lt_item ) } items, movement type { movement_type }).|
                type = `Success` ).

  ENDMETHOD.

  METHOD source_get.

    " one source: what it reads - a system or the sample data - is said by
    " zcerp_cl_99_app_source at the start of the roundtrip
    IF source IS NOT BOUND.
      source = NEW zcerp_cl_im_gm_source_live( ).
    ENDIF.
    result = source.

  ENDMETHOD.

  METHOD movement_defs.

    DATA(ls_kind) = zcerp_if_im_gm_source=>cs_kind.
    result = VALUE #(
      ( movement_type = `201` kind = ls_kind-issue      need = cs_need-cost_center text = `GI for cost center` )
      ( movement_type = `261` kind = ls_kind-issue      need = cs_need-order       text = `GI for order` )
      ( movement_type = `551` kind = ls_kind-issue      need = cs_need-cost_center text = `GI scrapping` )
      ( movement_type = `501` kind = ls_kind-receipt    need = cs_need-none        text = `GR without PO` )
      ( movement_type = `561` kind = ls_kind-receipt    need = cs_need-none        text = `Initial stock entry` )
      ( movement_type = `311` kind = ls_kind-transfer   need = cs_need-location    text = `TF tfr within plant` )
      ( movement_type = `301` kind = ls_kind-transfer   need = cs_need-plant       text = `TF tfr plnt to plnt` )
      ( movement_type = `321` kind = ls_kind-stock_type need = cs_need-none        text = `TF quality to unr.` )
      ( movement_type = `322` kind = ls_kind-stock_type need = cs_need-none        text = `TF unr. to quality` )
      ( movement_type = `343` kind = ls_kind-stock_type need = cs_need-none        text = `TF blocked to unr.` )
      ( movement_type = `344` kind = ls_kind-stock_type need = cs_need-none        text = `TF unr. to blocked` ) ).

  ENDMETHOD.

  METHOD grid_columns.

    DATA(lv_text) = z2ui5_cl_cci_data_grid=>cs_type-text.

    result = VALUE #(
      ( field = `MATERIAL`    title = `Material`     type = lv_text editable = abap_true width = `120` frozen = abap_true )
      ( field = `DESCRIPTION` title = `Short text`   type = lv_text min_width = `180` )
      ( field = `QUANTITY`    title = `Quantity`     type = z2ui5_cl_cci_data_grid=>cs_type-number editable = abap_true
        width = `100` decimals = 3 )
      ( field = `UNIT`        title = `Unit`         type = lv_text editable = abap_true width = `80` )
      ( field = `PLANT`       title = `Plant`        type = lv_text editable = abap_true width = `75` )
      ( field = `LOCATION`    title = `Stor. loc.`   type = lv_text editable = abap_true width = `90` )
      ( field = `BATCH`       title = `Batch`        type = lv_text editable = abap_true width = `110` ) ).

    CASE movement-need.
      WHEN cs_need-cost_center.
        INSERT VALUE #( field = `COST_CENTER` title = `Cost center` type = lv_text editable = abap_true width = `110` ) INTO TABLE result.
      WHEN cs_need-order.
        INSERT VALUE #( field = `ORDER_ID` title = `Order` type = lv_text editable = abap_true width = `120` ) INTO TABLE result.
      WHEN cs_need-plant.
        INSERT VALUE #( field = `TO_PLANT` title = `Rec. plant` type = lv_text editable = abap_true width = `95` ) INTO TABLE result.
        INSERT VALUE #( field = `TO_LOCATION` title = `Rec. stor. loc.` type = lv_text editable = abap_true width = `115` ) INTO TABLE result.
      WHEN cs_need-location.
        INSERT VALUE #( field = `TO_LOCATION` title = `Rec. stor. loc.` type = lv_text editable = abap_true width = `115` ) INTO TABLE result.
    ENDCASE.

    INSERT VALUE #( field = `TEXT`   title = `Item text` type = lv_text editable = abap_true min_width = `160` ) INTO TABLE result.
    INSERT VALUE #( field = `STATUS` title = `Check`     type = lv_text min_width = `220` ) INTO TABLE result.

  ENDMETHOD.

  METHOD lines_filled.

    LOOP AT lines INTO DATA(ls_line).
      IF condense( ls_line-material ) <> `` OR condense( ls_line-quantity ) <> ``.
        result = result + 1.
      ENDIF.
    ENDLOOP.

  ENDMETHOD.

  METHOD lines_check.

    DATA lt_problem TYPE string_table.
    DATA lv_row     TYPE i.

    CLEAR: items, messages.

    LOOP AT lines ASSIGNING FIELD-SYMBOL(<ls_line>).
      lv_row = sy-tabix.
      CLEAR: lt_problem, <ls_line>-status.
      <ls_line>-material = to_upper( condense( <ls_line>-material ) ).
      DATA(lv_quantity) = condense( <ls_line>-quantity ).
      IF <ls_line>-material IS INITIAL AND lv_quantity IS INITIAL.
        " an empty row
        CLEAR <ls_line>-description.
        CONTINUE.
      ENDIF.

      <ls_line>-plant       = to_upper( condense( COND #( WHEN <ls_line>-plant IS INITIAL THEN default_plant ELSE <ls_line>-plant ) ) ).
      <ls_line>-location    = to_upper( condense( COND #( WHEN <ls_line>-location IS INITIAL THEN default_location ELSE <ls_line>-location ) ) ).
      <ls_line>-batch       = to_upper( condense( <ls_line>-batch ) ).
      <ls_line>-to_plant    = to_upper( condense( <ls_line>-to_plant ) ).
      <ls_line>-to_location = to_upper( condense( <ls_line>-to_location ) ).

      " the material
      READ TABLE materials INTO DATA(ls_material) WITH KEY material = <ls_line>-material.
      DATA(lv_found) = xsdbool( sy-subrc = 0 ).
      IF <ls_line>-material IS INITIAL.
        INSERT `material missing` INTO TABLE lt_problem.
      ELSEIF lv_found = abap_false.
        CLEAR <ls_line>-description.
        INSERT |material { <ls_line>-material } does not exist| INTO TABLE lt_problem.
      ELSE.
        <ls_line>-description = ls_material-description.
        IF <ls_line>-unit IS INITIAL.
          <ls_line>-unit = ls_material-unit.
        ENDIF.
        <ls_line>-unit = to_upper( condense( <ls_line>-unit ) ).
        IF ls_material-batches = abap_true AND <ls_line>-batch IS INITIAL.
          INSERT `batch missing` INTO TABLE lt_problem.
        ELSEIF ls_material-batches = abap_false AND <ls_line>-batch IS NOT INITIAL.
          INSERT `material without batches` INTO TABLE lt_problem.
        ENDIF.
      ENDIF.

      " the quantity
      IF lv_quantity IS INITIAL OR zabaputil_cl_util_util_context=>check_is_number_text( lv_quantity ) = abap_false.
        INSERT `quantity missing` INTO TABLE lt_problem.
      ELSEIF zabaputil_cl_util_util_context=>conv_string_to_number( lv_quantity ) <= 0.
        INSERT `quantity must be greater than 0` INTO TABLE lt_problem.
      ENDIF.

      " the place
      IF <ls_line>-plant IS INITIAL OR <ls_line>-location IS INITIAL.
        INSERT `plant and storage location missing` INTO TABLE lt_problem.
      ELSEIF NOT line_exists( locations[ plant = <ls_line>-plant location = <ls_line>-location ] ).
        INSERT |storage location { <ls_line>-plant }/{ <ls_line>-location } does not exist| INTO TABLE lt_problem.
      ENDIF.

      " what the movement type needs
      CASE movement-need.
        WHEN cs_need-cost_center.
          IF condense( <ls_line>-cost_center ) = ``.
            INSERT `cost center missing` INTO TABLE lt_problem.
          ENDIF.
        WHEN cs_need-order.
          IF condense( <ls_line>-order_id ) = ``.
            INSERT `order missing` INTO TABLE lt_problem.
          ENDIF.
        WHEN cs_need-location OR cs_need-plant.
          DATA(lv_to_plant) = COND string( WHEN movement-need = cs_need-location OR <ls_line>-to_plant IS INITIAL
                                           THEN <ls_line>-plant ELSE <ls_line>-to_plant ).
          IF movement-need = cs_need-plant AND <ls_line>-to_plant IS INITIAL.
            INSERT `receiving plant missing` INTO TABLE lt_problem.
          ELSEIF <ls_line>-to_location IS INITIAL.
            INSERT `receiving storage location missing` INTO TABLE lt_problem.
          ELSEIF NOT line_exists( locations[ plant = lv_to_plant location = <ls_line>-to_location ] ).
            INSERT |storage location { lv_to_plant }/{ <ls_line>-to_location } does not exist| INTO TABLE lt_problem.
          ELSEIF lv_to_plant = <ls_line>-plant AND <ls_line>-to_location = <ls_line>-location.
            INSERT `issuing and receiving storage location are the same` INTO TABLE lt_problem.
          ENDIF.
      ENDCASE.

      IF lt_problem IS INITIAL.
        <ls_line>-status = `OK`.
        INSERT VALUE #( material    = <ls_line>-material
                        quantity    = zabaputil_cl_util_util_context=>conv_string_to_number( lv_quantity )
                        unit        = <ls_line>-unit
                        plant       = <ls_line>-plant
                        location    = <ls_line>-location
                        batch       = <ls_line>-batch
                        cost_center = COND #( WHEN movement-need = cs_need-cost_center THEN condense( <ls_line>-cost_center ) )
                        order_id    = COND #( WHEN movement-need = cs_need-order THEN condense( <ls_line>-order_id ) )
                        to_plant    = COND #( WHEN movement-need = cs_need-plant THEN <ls_line>-to_plant )
                        to_location = COND #( WHEN movement-need = cs_need-plant OR movement-need = cs_need-location
                                              THEN <ls_line>-to_location )
                        text        = <ls_line>-text ) INTO TABLE items.
      ELSE.
        <ls_line>-status = concat_lines_of( table = lt_problem
                                            sep   = `, ` ).
        INSERT |Row { lv_row }: { <ls_line>-status }.| INTO TABLE messages.
      ENDIF.
    ENDLOOP.

    IF items IS INITIAL AND messages IS INITIAL.
      INSERT `Enter at least one item.` INTO TABLE messages.
    ENDIF.
    IF messages IS NOT INITIAL.
      CLEAR items.
    ENDIF.

  ENDMETHOD.

ENDCLASS.
