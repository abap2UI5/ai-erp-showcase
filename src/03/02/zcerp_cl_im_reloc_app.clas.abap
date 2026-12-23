"! <p class="shorttext synchronized" lang="en">Relocation with requisition - the app</p>
"!
"! Start with: <em>?app_start=zcerp_cl_im_reloc_app</em>
"! (with <em>&source=demo</em> for the sample stock, without a system, and
"! <em>&material=...&plant=...</em> to start with them)
"!
"! Relocate a material and ask for its replenishment in one step: material
"! and quantity, the giving and the receiving plant and storage location,
"! the cost center and the employee who asks for it. The unrestricted stock
"! of the material in the giving plant is listed - a tap takes over the
"! storage location and the batch. Post posts the relocation (301
"! between plants, 311 within one) and, with "Request replenishment", an
"! internal purchase requisition that replenishes the giving storage
"! location: the employee as the requisitioner, the cost center as the
"! requirement tracking number. When the requisition fails, the relocation
"! stays posted and the app says so. The screen and the code are English.
"!
"! The data come from a <em>zcerp_if_im_reloc_source</em>:
"! zcerp_cl_im_reloc_source_live, which reads and posts through
"! business-api. With <em>source=demo</em> business-api answers with its
"! mock - material P-100 from plant 1000 to plant 2000.
CLASS zcerp_cl_im_reloc_app DEFINITION
  INHERITING FROM zcerp_cl_99_app
  PUBLIC
  FINAL
  CREATE PUBLIC.

  PUBLIC SECTION.

    "! The days from today the replenishment is asked for by default
    CONSTANTS c_lead_days TYPE i VALUE 14.

    " ONLY bound data here - PUBLIC attributes are serialized every roundtrip
    TYPES:
      BEGIN OF ty_s_stock_row,
        location     TYPE string,
        name         TYPE string,
        batch        TYPE string,
        " the quantity and its unit
        unrestricted TYPE z2ui5_cl_utk_layo_builder=>ty_s_cell_objnumber,
      END OF ty_s_stock_row,
      BEGIN OF ty_s_key,
        key  TYPE string,
        text TYPE string,
      END OF ty_s_key.
    TYPES ty_t_stock_row TYPE STANDARD TABLE OF ty_s_stock_row WITH EMPTY KEY.
    TYPES ty_t_key TYPE STANDARD TABLE OF ty_s_key WITH EMPTY KEY.

    " the material
    DATA material    TYPE string.
    DATA description TYPE string.
    DATA unit        TYPE string.
    DATA batch       TYPE string.
    DATA has_batches TYPE abap_bool.
    DATA quantity    TYPE string.

    " from where to where
    DATA from_plant      TYPE string.
    DATA from_location   TYPE string.
    DATA t_from_location TYPE ty_t_key.
    DATA to_plant        TYPE string.
    DATA to_location     TYPE string.
    DATA t_to_location   TYPE ty_t_key.

    " for whom
    DATA cost_center   TYPE string.
    DATA requester     TYPE string.
    DATA replenish     TYPE abap_bool VALUE abap_true.
    " yyyyMMdd - the format of the DatePicker
    DATA delivery_date TYPE string.

    " the stock of the giving plant
    DATA t_stock_row TYPE ty_t_stock_row.
    DATA stock_layout TYPE REF TO z2ui5_cl_utk_layo_manager.
    DATA stock_title TYPE string.

    " the documents posted last
    DATA has_document TYPE abap_bool.

    "! Checks a relocation before it is posted
    "! @parameter material  | the material as read - initial: it does not exist
    "! @parameter stock     | its unrestricted stock in the giving plant
    "! @parameter locations | the storage locations of both plants
    "! @parameter messages  | what is wrong - empty: it can be posted
    CLASS-METHODS request_check
      IMPORTING
        request       TYPE zcerp_if_im_reloc_source=>ty_s_request
        material      TYPE zcerp_if_im_reloc_source=>ty_s_material
        stock         TYPE zcerp_if_im_reloc_source=>ty_t_stock
        locations     TYPE zcerp_if_im_reloc_source=>ty_t_location
      RETURNING
        VALUE(result) TYPE string_table.

  PROTECTED SECTION.
    METHODS app_main REDEFINITION.
    DATA client      TYPE REF TO z2ui5_if_client.
    " the documents posted last
    DATA document    TYPE string.
    DATA year        TYPE string.
    DATA requisition TYPE string.
    DATA source      TYPE REF TO zcerp_if_im_reloc_source.
    DATA ms_material TYPE zcerp_if_im_reloc_source=>ty_s_material.
    DATA mt_stock    TYPE zcerp_if_im_reloc_source=>ty_t_stock.
    DATA mt_location TYPE zcerp_if_im_reloc_source=>ty_t_location.

    METHODS view_display.
    METHODS on_event.
    METHODS layouts_init.
    METHODS material_load.
    METHODS locations_load.
    METHODS request_get
      RETURNING
        VALUE(result) TYPE zcerp_if_im_reloc_source=>ty_s_request.
    METHODS post.
    METHODS source_get
      RETURNING
        VALUE(result) TYPE REF TO zcerp_if_im_reloc_source.

  PRIVATE SECTION.
ENDCLASS.


CLASS zcerp_cl_im_reloc_app IMPLEMENTATION.

  METHOD app_main.

    me->client = client.

    IF client->check_on_init( ).
      layouts_init( ).
      material   = to_upper( client->get_start_param( `material` ) ).
      from_plant = to_upper( client->get_start_param( `plant` ) ).
      delivery_date = CONV d( zabaputil_cl_util_util_context=>time_get_utc_now( )-date + c_lead_days ).
      IF from_plant IS INITIAL.
        from_plant = user_default( `WRK` ).
      ENDIF.
      " on the sample data a relocation that can be posted at once
      IF material IS INITIAL.
        material    = sample( `IM_MATERIAL` ).
        to_plant    = sample( `IM_TO_PLANT` ).
        quantity    = sample( `IM_QUANTITY` ).
        cost_center = sample( `IM_COST_CENTER` ).
        requester   = sample( `IM_REQUESTER` ).
      ENDIF.
      IF to_plant IS INITIAL.
        to_plant = from_plant.
      ENDIF.
      locations_load( ).
      material_load( ).
      IF strip->mv_visible = abap_false.
        strip->set( `Enter a material and a quantity, tap a storage location in the stock, post.` ).
      ENDIF.
      view_display( ).
    ELSEIF client->check_on_navigated( ).
      " back from a popup or the document - the layout popup of the stock
      " among them
      z2ui5_cl_utk_layo_pop=>take_over( client = client layout = stock_layout ).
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
        )->a( n = `xmlns:core` v = `sap.ui.core`
        )->a( n = `xmlns:f`    v = `sap.ui.layout.form` ).

    z2ui5_cl_cci=>xmlns( root ).

    DATA(page) = root->a( n = `displayBlock` v = `true`
        )->a( n = `height`       v = `100%`

        )->ele( `Page`
            )->a( n = `class` v = `erpPage erpWork` ).
    zcerp_cl_99_showcase=>toolbar( page = page title = `AI ERP Showcase` icon = `sap-icon://factory`
        back = COND #( WHEN client->check_app_prev_stack( ) = abap_true THEN client->_event_nav_app_leave( ) ) ).

    DATA(box) = zcerp_cl_99_showcase=>workspace( page = page app = `ZCERP_CL_IM_RELOC_APP`
        title = `Stock transfer with purchase requisition` ).

    strip->set_output( client = client
                       view   = box ).

    DATA(form) = box->ele( n = `SimpleForm` ns = `f`
        )->a( n = `editable`                v = `true`
        )->a( n = `layout`                  v = `ResponsiveGridLayout`
        )->a( n = `labelSpanL`              v = `4`
        )->a( n = `labelSpanM`              v = `4`
        )->a( n = `columnsL`                v = `2`
        )->a( n = `columnsM`                v = `2`
        )->ele( n = `content` ns = `f` ).

    form->tag( n = `Title` ns = `core`
        )->a( n = `text` v = `Material`
        )->tag( `Label`
            )->a( n = `text`     v = `Material`
            )->a( n = `required` v = `true`
        )->tag( `Input`
            )->a( n = `value`  v = client->_bind( material )
            )->a( n = `submit` v = client->_event( `MATERIAL` )
            )->a( n = `change` v = client->_event( `MATERIAL` )
        )->tag( `Label`
            )->a( n = `text` v = `Short text`
        )->tag( `Text`
            )->a( n = `text` v = client->_bind( description )
        )->tag( `Label`
            )->a( n = `text`     v = `Quantity`
            )->a( n = `required` v = `true`
        )->tag( `Input`
            )->a( n = `value`       v = client->_bind( quantity )
            )->a( n = `description` v = client->_bind( unit )
            )->a( n = `fieldWidth`  v = `70%`
        )->tag( `Label`
            )->a( n = `text` v = `Batch`
        )->tag( `Input`
            )->a( n = `value`   v = client->_bind( batch )
            )->a( n = `enabled` v = client->_bind( has_batches )
        )->tag( n = `Title` ns = `core`
            )->a( n = `text` v = `From - to`
        )->tag( `Label`
            )->a( n = `text`     v = `Issuing plant / storage location`
            )->a( n = `required` v = `true`
        )->tag( `Input`
            )->a( n = `value`  v = client->_bind( from_plant )
            )->a( n = `submit` v = client->_event( `PLANTS` )
            )->a( n = `change` v = client->_event( `PLANTS` )
        )->ele( `Select`
            )->a( n = `selectedKey` v = client->_bind( from_location )
            )->a( n = `items`       v = client->_bind( t_from_location )
            )->tag( n = `Item` ns = `core`
                )->a( n = `key`  v = `{KEY}`
                )->a( n = `text` v = `{TEXT}`
        )->end(
        )->tag( `Label`
            )->a( n = `text`     v = `Receiving plant / storage location`
            )->a( n = `required` v = `true`
        )->tag( `Input`
            )->a( n = `value`  v = client->_bind( to_plant )
            )->a( n = `submit` v = client->_event( `PLANTS` )
            )->a( n = `change` v = client->_event( `PLANTS` )
        )->ele( `Select`
            )->a( n = `selectedKey` v = client->_bind( to_location )
            )->a( n = `items`       v = client->_bind( t_to_location )
            )->tag( n = `Item` ns = `core`
                )->a( n = `key`  v = `{KEY}`
                )->a( n = `text` v = `{TEXT}`
        )->end(
        )->tag( n = `Title` ns = `core`
            )->a( n = `text` v = `Request`
        )->tag( `Label`
            )->a( n = `text`     v = `Cost center`
            )->a( n = `required` v = `true`
        )->tag( `Input`
            )->a( n = `value`     v = client->_bind( cost_center )
            )->a( n = `maxLength` v = `10`
        )->tag( `Label`
            )->a( n = `text`     v = `Requesting employee`
            )->a( n = `required` v = `true`
        )->tag( `Input`
            )->a( n = `value`     v = client->_bind( requester )
            )->a( n = `maxLength` v = `12`
        )->tag( `Label`
            )->a( n = `text` v = `Request replenishment`
        )->tag( `CheckBox`
            )->a( n = `selected` v = client->_bind( replenish )
            )->a( n = `text`     v = `Purchase requisition for the issuing storage location`
        )->tag( `Label`
            )->a( n = `text` v = `Replenishment by`
        )->tag( `DatePicker`
            )->a( n = `value`         v = client->_bind( delivery_date )
            )->a( n = `valueFormat`   v = `yyyyMMdd`
            )->a( n = `displayFormat` v = `dd.MM.yyyy`
            )->a( n = `enabled`       v = client->_bind( replenish ) ).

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
            )->a( n = `icon`  v = `sap-icon://shipping-status`
            )->a( n = `type`  v = `Emphasized`
            )->a( n = `press` v = client->_event( `POST` )
            )->a( n = `class` v = `sapUiTinyMarginEnd`
        )->tag( `Button`
            )->a( n = `text`    v = `Display document`
            )->a( n = `icon`    v = `sap-icon://documents`
            )->a( n = `visible` v = client->_bind( has_document )
            )->a( n = `press`   v = client->_event( `SHOW_DOCUMENT` ) ).

    " a press on a row takes its storage location and batch
    z2ui5_cl_utk_layo_builder=>xml_build_table(
        i_data          = REF #( t_stock_row )
        i_no_data_text  = `No unrestricted-use stock in the issuing plant`
        i_xml           = box->ele( `VBox` )
        i_client        = client
        i_layout        = stock_layout
        i_headertext    = client->_bind( stock_title )
        i_col_sort      = abap_true
        i_col_type      = `Navigation`
        i_col_bind_to   = `LOCATION`
        i_t_col_bind_to = VALUE #( ( `BATCH` ) ) ).

    client->view_display( view->stringify( ) ).

  ENDMETHOD.

  METHOD layouts_init.

    stock_layout = z2ui5_cl_utk_layo_manager=>factory(
        data     = REF #( t_stock_row )
        control  = z2ui5_cl_utk_layo_manager=>m_table
        handle01 = zabaputil_cl_util_util_context=>rtti_get_classname_by_ref( me )
        handle02 = `STOCK`
        t_column = VALUE #( ( fname = `LOCATION`     text = `Storage location` )
                            ( fname = `NAME`         text = `Name` )
                            ( fname = `BATCH`        text = `Batch` )
                            ( fname = `UNRESTRICTED` text = `Unrestricted-Use` halign = `End` ) ) ).

  ENDMETHOD.

  METHOD on_event.

    CASE client->get_event( ).
      WHEN `MATERIAL`.
        material_load( ).
        view_display( ).
      WHEN `PLANTS`.
        locations_load( ).
        material_load( ).
        view_display( ).
      WHEN `ROW_SELECT`.
        " a row of the stock: its storage location and batch
        from_location = client->get_event_arg( ).
        batch         = client->get_event_arg( 2 ).
        strip->set( |Issuing storage location { from_location }{ COND #( WHEN batch IS NOT INITIAL THEN |, batch { batch }| ) } applied.| ).
      WHEN `CHECK`.
        material_load( ).
        DATA(lt_message) = request_check( request   = request_get( )
                                          material  = ms_material
                                          stock     = mt_stock
                                          locations = mt_location ).
        IF lt_message IS INITIAL.
          strip->set( val  = `Everything is fine - ready to post.`
                      type = `Success` ).
        ELSE.
          strip->set_texts( val  = lt_message
                            type = `Error` ).
        ENDIF.
        view_display( ).
      WHEN `POST`.
        post( ).
        view_display( ).
      WHEN `SHOW_DOCUMENT`.
        client->nav_app_call( zcerp_cl_im_doc_app=>factory( document    = document
                                                            year        = year
                                                            source_kind = source_kind ) ).
      WHEN OTHERS.
        " the settings and the column sort of the stock
        z2ui5_cl_utk_layo_pop=>on_event_layout( client = client
                                                layout = stock_layout
                                                data   = REF #( t_stock_row ) ).
    ENDCASE.

  ENDMETHOD.

  METHOD material_load.

    CLEAR: ms_material, mt_stock, t_stock_row, description, stock_title.
    material   = to_upper( condense( material ) ).
    from_plant = to_upper( condense( from_plant ) ).
    IF material IS INITIAL.
      unit = ``.
      RETURN.
    ENDIF.

    TRY.
        source_get( )->material_read( EXPORTING material = material
                                      IMPORTING result   = ms_material
                                                messages = DATA(lt_message) ).
        IF lt_message IS INITIAL AND ms_material IS NOT INITIAL.
          source_get( )->stock_read( EXPORTING material = material
                                               plant    = from_plant
                                     IMPORTING stock    = mt_stock
                                               messages = lt_message ).
        ENDIF.
      CATCH cx_root INTO DATA(lx_error).
        lt_message = VALUE #( ( lx_error->get_text( ) ) ).
    ENDTRY.
    IF lt_message IS NOT INITIAL.
      strip->set_texts( val  = lt_message
                        type = `Error` ).
      RETURN.
    ENDIF.
    IF ms_material IS INITIAL.
      strip->set( val  = |Material { material } does not exist.|
                  type = `Error` ).
      RETURN.
    ENDIF.

    description = ms_material-description.
    unit        = ms_material-unit.
    has_batches = ms_material-batches.
    IF has_batches = abap_false.
      CLEAR batch.
    ENDIF.
    LOOP AT mt_stock INTO DATA(ls_stock).
      INSERT VALUE #( location     = ls_stock-location
                      name         = VALUE #( mt_location[ plant = ls_stock-plant location = ls_stock-location ]-name OPTIONAL )
                      batch        = ls_stock-batch
                      unrestricted = VALUE #( number = zabaputil_cl_util_util_context=>conv_number_to_string_short( ls_stock-unrestricted )
                                              unit   = ls_stock-unit ) ) INTO TABLE t_stock_row.
    ENDLOOP.
    stock_title = |Unrestricted-use stock of { material } in plant { from_plant }|.
    " the storage location with the stock, when none is chosen
    IF from_location IS INITIAL AND mt_stock IS NOT INITIAL.
      from_location = mt_stock[ 1 ]-location.
      IF has_batches = abap_true AND batch IS INITIAL.
        batch = mt_stock[ 1 ]-batch.
      ENDIF.
    ENDIF.

  ENDMETHOD.

  METHOD locations_load.

    from_plant = to_upper( condense( from_plant ) ).
    to_plant   = to_upper( condense( to_plant ) ).
    CLEAR: mt_location, t_from_location, t_to_location.
    TRY.
        source_get( )->locations_read( EXPORTING plants    = VALUE #( ( from_plant ) ( to_plant ) )
                                       IMPORTING locations = mt_location ).
      CATCH cx_root.
        CLEAR mt_location.
    ENDTRY.
    LOOP AT mt_location INTO DATA(ls_location).
      IF ls_location-plant = from_plant.
        INSERT VALUE #( key  = ls_location-location
                        text = |{ ls_location-location } { ls_location-name }| ) INTO TABLE t_from_location.
      ENDIF.
      IF ls_location-plant = to_plant.
        INSERT VALUE #( key  = ls_location-location
                        text = |{ ls_location-location } { ls_location-name }| ) INTO TABLE t_to_location.
      ENDIF.
    ENDLOOP.
    IF NOT line_exists( t_from_location[ key = from_location ] ).
      CLEAR from_location.
    ENDIF.
    IF NOT line_exists( t_to_location[ key = to_location ] ).
      to_location = VALUE #( t_to_location[ 1 ]-key OPTIONAL ).
      " within a plant, not where it comes from
      IF to_plant = from_plant AND to_location = from_location AND lines( t_to_location ) > 1.
        to_location = t_to_location[ 2 ]-key.
      ENDIF.
    ENDIF.

  ENDMETHOD.

  METHOD request_get.

    result = VALUE #( material      = material
                      batch         = to_upper( condense( batch ) )
                      quantity      = COND #( WHEN zabaputil_cl_util_util_context=>check_is_number_text( condense( quantity ) ) = abap_true
                                              THEN zabaputil_cl_util_util_context=>conv_string_to_number( condense( quantity ) ) )
                      unit          = unit
                      from_plant    = from_plant
                      from_location = from_location
                      to_plant      = to_upper( condense( to_plant ) )
                      to_location   = to_location
                      cost_center   = to_upper( condense( cost_center ) )
                      requester     = to_upper( condense( requester ) )
                      replenish     = replenish
                      delivery_date = delivery_date ).

  ENDMETHOD.

  METHOD post.

    DATA lv_error TYPE abap_bool.

    material_load( ).
    DATA(ls_request) = request_get( ).
    DATA(lt_message) = request_check( request   = ls_request
                                      material  = ms_material
                                      stock     = mt_stock
                                      locations = mt_location ).
    IF lt_message IS NOT INITIAL.
      strip->set_texts( val  = lt_message
                        type = `Error` ).
      RETURN.
    ENDIF.

    TRY.
        source_get( )->post( EXPORTING request     = ls_request
                             IMPORTING document    = DATA(lv_document)
                                       year        = DATA(lv_year)
                                       requisition = DATA(lv_requisition)
                                       is_error    = lv_error
                                       messages    = lt_message
                                       warnings    = DATA(lt_warning) ).
      CATCH cx_root INTO DATA(lx_error).
        lv_error = abap_true.
        lt_message = VALUE #( ( lx_error->get_text( ) ) ).
    ENDTRY.
    IF lv_error = abap_true.
      strip->set_texts( val  = lt_message
                        type = `Error` ).
      RETURN.
    ENDIF.

    document     = lv_document.
    year         = lv_year.
    requisition  = lv_requisition.
    has_document = abap_true.
    DATA(lv_text) = |Stock transfer posted: material document { document } / { year }.|.
    IF ls_request-replenish = abap_false.
      strip->set( val  = lv_text
                  type = `Success` ).
    ELSEIF requisition IS NOT INITIAL.
      strip->set( val  = |{ lv_text } Purchase requisition { requisition } for { from_plant }/{ from_location } created.|
                  type = `Success` ).
    ELSE.
      strip->set( val  = |{ lv_text } The purchase requisition is missing: { concat_lines_of( table = lt_warning
                                                                                       sep   = ` ` ) }|
                  type = `Warning` ).
    ENDIF.
    quantity = ``.
    material_load( ).

  ENDMETHOD.

  METHOD source_get.

    " one source: what it reads - a system or the sample data - is said by
    " zcerp_cl_99_app_source at the start of the roundtrip
    IF source IS NOT BOUND.
      source = NEW zcerp_cl_im_reloc_source_live( ).
    ENDIF.
    result = source.

  ENDMETHOD.

  METHOD request_check.

    DATA lv_available TYPE zcerp_if_im_reloc_source=>ty_quantity.

    IF request-material IS INITIAL.
      INSERT `Material missing.` INTO TABLE result.
    ELSEIF material IS INITIAL.
      INSERT |Material { request-material } does not exist.| INTO TABLE result.
    ENDIF.
    IF request-quantity <= 0.
      INSERT `The quantity must be greater than 0.` INTO TABLE result.
    ENDIF.
    IF material-batches = abap_true AND request-batch IS INITIAL.
      INSERT `Batch missing.` INTO TABLE result.
    ENDIF.

    IF request-from_plant IS INITIAL OR request-from_location IS INITIAL.
      INSERT `Issuing plant and storage location missing.` INTO TABLE result.
    ELSEIF NOT line_exists( locations[ plant = request-from_plant location = request-from_location ] ).
      INSERT |Storage location { request-from_plant }/{ request-from_location } does not exist.| INTO TABLE result.
    ENDIF.
    IF request-to_plant IS INITIAL OR request-to_location IS INITIAL.
      INSERT `Receiving plant and storage location missing.` INTO TABLE result.
    ELSEIF NOT line_exists( locations[ plant = request-to_plant location = request-to_location ] ).
      INSERT |Storage location { request-to_plant }/{ request-to_location } does not exist.| INTO TABLE result.
    ELSEIF request-to_plant = request-from_plant AND request-to_location = request-from_location.
      INSERT `Issuing and receiving storage location are the same.` INTO TABLE result.
    ENDIF.

    IF material IS NOT INITIAL AND request-quantity > 0 AND request-from_location IS NOT INITIAL.
      LOOP AT stock INTO DATA(ls_stock) WHERE location = request-from_location.
        IF ls_stock-batch = request-batch OR request-batch IS INITIAL.
          lv_available = lv_available + ls_stock-unrestricted.
        ENDIF.
      ENDLOOP.
      IF request-quantity > lv_available.
        INSERT |Storage location { request-from_location } has only { zabaputil_cl_util_util_context=>conv_number_to_string_short( lv_available ) } { material-unit } unrestricted.|
               INTO TABLE result.
      ENDIF.
    ENDIF.

    IF request-cost_center IS INITIAL.
      INSERT `Cost center missing.` INTO TABLE result.
    ENDIF.
    IF request-requester IS INITIAL.
      INSERT `Requesting employee missing.` INTO TABLE result.
    ENDIF.

  ENDMETHOD.

ENDCLASS.
