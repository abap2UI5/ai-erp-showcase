"! <p class="shorttext synchronized" lang="en">Packing desk - the app</p>
"!
"! Start with: <em>?app_start=zcerp_cl_sd_pack_app</em>
"! (with <em>&source=demo</em> for the sample deliveries of business-api,
"! without a system, and <em>&delivery=...</em> to open one at once)
"!
"! Packing an outbound delivery at the desk: scan the delivery, and on the
"! left stands what is still to be packed, on the right its handling units
"! - a carton below the pallet it lies on. Create a handling unit from a
"! packaging material, scan a material to pack it into the handling unit
"! chosen, put a handling unit into another one, take something out again,
"! delete an empty handling unit. Every step is checked by
"! zcerp_cl_sd_pack_rules before it is posted. Delivery and material are
"! scanned into the scan field of the custom controls
"! (z2ui5_cl_cci_scan_input), which selects its content on focus so the
"! next scan replaces it. The screen and the code are English.
"!
"! Everything goes through a <em>zcerp_if_sd_pack_source</em>, always
"! zcerp_cl_sd_pack_source_live (through business-api). With
"! <em>source=demo</em> business-api answers with its mock - the sample
"! deliveries of plant 1000 and the packaging materials of the sample
"! warehouse - instead of the system (zcerp_cl_99_app_source, set in every
"! roundtrip); the mock keeps what was packed for the user.
CLASS zcerp_cl_sd_pack_app DEFINITION
  INHERITING FROM zcerp_cl_99_app
  PUBLIC
  FINAL
  CREATE PUBLIC.

  PUBLIC SECTION.

    " ONLY bound data here - PUBLIC attributes are serialized every roundtrip
    TYPES:
      BEGIN OF ty_s_item_row,
        item        TYPE string,
        material    TYPE string,
        description TYPE string,
        batch       TYPE string,
        quantity    TYPE string,
        packed      TYPE string,
        open        TYPE string,
        unit        TYPE string,
        " Success when everything is packed, Warning while something is open
        open_state  TYPE string,
        can_pack    TYPE abap_bool,
      END OF ty_s_item_row,
      BEGIN OF ty_s_hu_row,
        handling_unit TYPE string,
        " the number, indented by how deep the handling unit lies
        title         TYPE string,
        packaging     TYPE string,
        parent        TYPE string,
        content_text  TYPE string,
        " Information for the handling unit chosen, None for the others
        highlight     TYPE string,
      END OF ty_s_hu_row,
      " the button of a row - a button of ui-toolkit's layouts that can be
      " switched off (i_t_cell_control)
      BEGIN OF ty_s_row_button,
        text        TYPE string,
        icon        TYPE string,
        enabled     TYPE abap_bool,
        press       TYPE string,
        press_value TYPE string,
      END OF ty_s_row_button,
      BEGIN OF ty_s_content_row,
        " the index of the content, hidden - the argument of the unpacking
        id       TYPE string,
        kind     TYPE string,
        " the material or handling unit with its text
        object   TYPE z2ui5_cl_utk_layo_builder=>ty_s_cell_objident,
        batch    TYPE string,
        quantity TYPE z2ui5_cl_utk_layo_builder=>ty_s_cell_objnumber,
        unpack   TYPE ty_s_row_button,
      END OF ty_s_content_row,
      BEGIN OF ty_s_key,
        key  TYPE string,
        text TYPE string,
      END OF ty_s_key.
    TYPES ty_t_item_row TYPE STANDARD TABLE OF ty_s_item_row WITH EMPTY KEY.
    TYPES ty_t_hu_row TYPE STANDARD TABLE OF ty_s_hu_row WITH EMPTY KEY.
    TYPES ty_t_content_row TYPE STANDARD TABLE OF ty_s_content_row WITH EMPTY KEY.
    TYPES ty_t_key TYPE STANDARD TABLE OF ty_s_key WITH EMPTY KEY.

    " what the user types and picks
    DATA delivery      TYPE string.
    DATA scan          TYPE string.
    DATA scan_quantity TYPE string.
    DATA packaging     TYPE string.
    DATA target_hu     TYPE string.

    " the delivery
    DATA has_delivery TYPE abap_bool.
    DATA can_edit     TYPE abap_bool.
    DATA header_title TYPE string.
    DATA header_text  TYPE string.
    DATA progress     TYPE string.
    DATA t_item       TYPE ty_t_item_row.
    DATA t_hu         TYPE ty_t_hu_row.
    " the document flow of the delivery: what was packed leads to the goods issue
    DATA t_flow_node  TYPE z2ui5_cl_cci_doc_flow=>ty_t_node.
    DATA t_flow_edge  TYPE z2ui5_cl_cci_doc_flow=>ty_t_edge.
    DATA flow_key     TYPE string.
    DATA t_packaging  TYPE ty_t_key.
    DATA t_target     TYPE ty_t_key.

    " the handling unit chosen
    DATA has_current   TYPE abap_bool.
    DATA current_title TYPE string.
    DATA has_parent    TYPE abap_bool.
    DATA out_text      TYPE string.
    DATA t_content     TYPE ty_t_content_row.
    " the layout of the content list (ui-toolkit) - users arrange and save it
    DATA content_layout TYPE REF TO z2ui5_cl_utk_layo_manager.

    "! The rows of what is to be packed: quantity, packed and open per item
    CLASS-METHODS item_rows
      IMPORTING
        items         TYPE zcerp_if_sd_pack_source=>ty_t_item
        contents      TYPE zcerp_if_sd_pack_source=>ty_t_content
        can_edit      TYPE abap_bool DEFAULT abap_true
      RETURNING
        VALUE(result) TYPE ty_t_item_row.

    "! The rows of the handling units: each one below the one it lies in,
    "! with what it holds in words
    CLASS-METHODS hu_rows
      IMPORTING
        hus           TYPE zcerp_if_sd_pack_source=>ty_t_hu
        contents      TYPE zcerp_if_sd_pack_source=>ty_t_content
        current       TYPE string OPTIONAL
      RETURNING
        VALUE(result) TYPE ty_t_hu_row.

    "! The rows of what one handling unit holds
    CLASS-METHODS content_rows
      IMPORTING
        items         TYPE zcerp_if_sd_pack_source=>ty_t_item
        hus           TYPE zcerp_if_sd_pack_source=>ty_t_hu
        contents      TYPE zcerp_if_sd_pack_source=>ty_t_content
        handling_unit TYPE string
        can_edit      TYPE abap_bool DEFAULT abap_true
      RETURNING
        VALUE(result) TYPE ty_t_content_row.

    "! How far the delivery is packed, in words: 1 of 2 items packed
    CLASS-METHODS progress_text
      IMPORTING
        items         TYPE zcerp_if_sd_pack_source=>ty_t_item
        contents      TYPE zcerp_if_sd_pack_source=>ty_t_content
      RETURNING
        VALUE(result) TYPE string.

    "! A quantity as the user typed it: a decimal comma or point
    "! @parameter valid | abap_false: not a number - quantity is 0 then
    CLASS-METHODS quantity_of
      IMPORTING
        val      TYPE string
      EXPORTING
        quantity TYPE zcerp_if_sd_pack_source=>ty_quantity
        valid    TYPE abap_bool.

  PROTECTED SECTION.
    METHODS app_main REDEFINITION.

    DATA client      TYPE REF TO z2ui5_if_client.
    " demo: the sample data of business-api - anything else: the system
    DATA mo_source   TYPE REF TO zcerp_if_sd_pack_source.
    DATA ms_header   TYPE zcerp_if_sd_pack_source=>ty_s_delivery.
    DATA mt_items    TYPE zcerp_if_sd_pack_source=>ty_t_item.
    DATA mt_hus      TYPE zcerp_if_sd_pack_source=>ty_t_hu.
    DATA mt_contents TYPE zcerp_if_sd_pack_source=>ty_t_content.
    " the handling unit chosen, and every one of the delivery in tree order
    DATA current_hu  TYPE string.
    DATA t_current   TYPE ty_t_key.

    METHODS view_display.
    METHODS layouts_init.
    METHODS on_event.
    METHODS delivery_open.
    METHODS delivery_reload.
    METHODS current_set
      IMPORTING
        handling_unit TYPE string.
    METHODS packagings_load.
    METHODS hu_create.
    METHODS scan_pack.
    METHODS item_pack
      IMPORTING
        item     TYPE string
        quantity TYPE zcerp_if_sd_pack_source=>ty_quantity.
    METHODS content_unpack
      IMPORTING
        id TYPE string.
    METHODS hu_into.
    METHODS hu_out.
    "! Asks before the current handling unit is deleted - refused at once
    "! when the rules do not allow it
    METHODS hu_delete_ask.
    METHODS hu_delete.
    "! What a posting answered: the strip shows it, the delivery is read again
    METHODS posted
      IMPORTING
        messages TYPE zcerp_if_sd_pack_source=>ty_t_message
        error    TYPE abap_bool.

  PRIVATE SECTION.
ENDCLASS.


CLASS zcerp_cl_sd_pack_app IMPLEMENTATION.

  METHOD app_main.

    me->client = client.

    IF client->check_on_init( ).
      mo_source = NEW zcerp_cl_sd_pack_source_live( ).
      packagings_load( ).
      delivery = client->get_start_param( `delivery` ).
      IF delivery IS INITIAL AND from_shift = abap_true AND zcerp_cl_99_lab=>plant-configured = abap_true.
        delivery = zcerp_cl_99_lab=>plant-delivery.
      ENDIF.
      IF delivery IS NOT INITIAL.
        delivery_open( ).
      ELSE.
        " on the sample data the mock names deliveries to scan
        DATA(lv_hint) = sample( `SD_PACK_HINT` ).
        strip->set( COND #( WHEN lv_hint IS INITIAL THEN `Scan a delivery.` ELSE lv_hint ) ).
      ENDIF.
      layouts_init( ).
      view_display( ).
    ELSEIF client->check_on_event( z2ui5_cl_utk_pop_confirm=>cs_event-confirmed ).
      " yes to the question of hu_delete_ask( )
      hu_delete( ).
      view_display( ).
    ELSEIF client->check_on_navigated( ).
      " back from the layout popup of the content list
      z2ui5_cl_utk_layo_pop=>take_over( client = client layout = content_layout ).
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
        )->a( n = `xmlns:l`    v = `sap.ui.layout` ).

    z2ui5_cl_cci=>xmlns( root ).

    DATA(page) = root->a( n = `displayBlock` v = `true`
        )->a( n = `height`       v = `100%`

        )->ele( `Page`
            )->a( n = `class` v = `erpPage erpWork` ).
    zcerp_cl_99_showcase=>toolbar( page = page title = `AI ERP Showcase` icon = `sap-icon://factory`
        back = COND #( WHEN client->check_app_prev_stack( ) = abap_true THEN client->_event_nav_app_leave( ) ) ).

    DATA(box) = zcerp_cl_99_showcase=>workspace( page = page app = `ZCERP_CL_SD_PACK_APP`
        title = `Packing desk` ).

    DATA(delivery_row) = box->ele( `HBox`
        )->a( n = `alignItems` v = `End`
        )->a( n = `wrap`       v = `Wrap` ).

    DATA(delivery_box) = delivery_row->ele( `VBox`
        )->a( n = `class` v = `sapUiSmallMarginEnd`
        )->tag( `Label`
            )->a( n = `text` v = `Delivery` ).
    z2ui5_cl_cci_scan_input=>render(
        view          = delivery_box
        id            = `delivery`
        value         = client->_bind( delivery )
        placeholder   = `scan or enter`
        width         = `12rem`
        selectonfocus = `true`
        submit        = client->_event( `OPEN` ) ).

    delivery_row->tag( `Button`
        )->a( n = `text`  v = `Open`
        )->a( n = `icon`  v = `sap-icon://bar-code`
        )->a( n = `type`  v = `Emphasized`
        )->a( n = `press` v = client->_event( `OPEN` ) ).

    strip->set_output( client      = client
                       view        = box
                       style_class = `sapUiSmallMarginTop` ).

    DATA(detail) = box->ele( `VBox`
        )->a( n = `visible` v = client->_bind( has_delivery )
        )->a( n = `class`   v = `sapUiSmallMarginTop` ).

    detail->ele( `HBox`
        )->a( n = `alignItems` v = `Center`
        )->a( n = `wrap`       v = `Wrap`

        )->tag( `Title`
            )->a( n = `text`  v = client->_bind( header_title )
            )->a( n = `level` v = `H3`
            )->a( n = `class` v = `sapUiSmallMarginEnd`
        )->tag( `Text`
            )->a( n = `text`  v = client->_bind( header_text )
            )->a( n = `class` v = `sapUiSmallMarginEnd`
        )->tag( `ObjectStatus`
            )->a( n = `text`  v = client->_bind( progress )
            )->a( n = `state` v = `Information` ).

    DATA(grid) = detail->ele( n = `Grid` ns = `l`
        )->a( n = `defaultSpan` v = `L6 M12 S12`
        )->a( n = `class`       v = `sapUiSmallMarginTop` ).

    " left: what is still to be packed
    DATA(left) = grid->ele( `VBox` ).

    DATA(scan_row) = left->ele( `HBox`
        )->a( n = `alignItems` v = `End`
        )->a( n = `wrap`       v = `Wrap` ).

    DATA(scan_box) = scan_row->ele( `VBox`
        )->a( n = `class` v = `sapUiSmallMarginEnd`
        )->tag( `Label`
            )->a( n = `text` v = `Material` ).
    z2ui5_cl_cci_scan_input=>render(
        view          = scan_box
        id            = `scan`
        value         = client->_bind( scan )
        placeholder   = `scan`
        enabled       = client->_bind( can_edit )
        width         = `12rem`
        selectonfocus = `true`
        submit        = client->_event( `SCAN` ) ).

    scan_row->ele( `VBox`
        )->a( n = `class` v = `sapUiSmallMarginEnd`
        )->tag( `Label`
            )->a( n = `text`     v = `Quantity`
            )->a( n = `labelFor` v = `scan_quantity`
        )->tag( `Input`
            )->a( n = `id`          v = `scan_quantity`
            )->a( n = `value`       v = client->_bind( scan_quantity )
            )->a( n = `width`       v = `6rem`
            )->a( n = `placeholder` v = `all`
            )->a( n = `enabled`     v = client->_bind( can_edit )
            )->a( n = `submit`      v = client->_event( `SCAN` ) ).

    scan_row->tag( `Button`
        )->a( n = `text`    v = `Pack`
        )->a( n = `icon`    v = `sap-icon://inbox`
        )->a( n = `enabled` v = client->_bind( can_edit )
        )->a( n = `press`   v = client->_event( `SCAN` ) ).

    left->ele( `Table`
        )->a( n = `items`      v = client->_bind( t_item )
        )->a( n = `headerText` v = `To pack`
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
                )->a( n = `width`  v = `6rem`
                )->a( n = `hAlign` v = `End`

                )->tag( `Text`
                    )->a( n = `text` v = `Quantity`
            )->end(
            )->ele( `Column`
                )->a( n = `width`  v = `6rem`
                )->a( n = `hAlign` v = `End`

                )->tag( `Text`
                    )->a( n = `text` v = `Packed`
            )->end(
            )->ele( `Column`
                )->a( n = `width`  v = `7rem`
                )->a( n = `hAlign` v = `End`

                )->tag( `Text`
                    )->a( n = `text` v = `Open`
            )->end(
            )->ele( `Column`
                )->a( n = `width`  v = `6rem`
                )->a( n = `hAlign` v = `End`
            )->end(
        )->end(

        )->ele( `items`
            )->ele( `ColumnListItem`
                )->ele( `cells`
                    )->tag( `Text`
                        )->a( n = `text` v = `{ITEM}`
                    )->tag( `ObjectIdentifier`
                        )->a( n = `title` v = `{MATERIAL}`
                        )->a( n = `text`  v = `{DESCRIPTION}`
                    )->tag( `Text`
                        )->a( n = `text` v = `{QUANTITY} {UNIT}`
                    )->tag( `Text`
                        )->a( n = `text` v = `{PACKED}`
                    )->tag( `ObjectStatus`
                        )->a( n = `text`  v = `{OPEN}`
                        )->a( n = `state` v = `{OPEN_STATE}`
                    )->tag( `Button`
                        )->a( n = `text`    v = `Pack`
                        )->a( n = `enabled` v = `{CAN_PACK}`
                        )->a( n = `press`   v = client->_event( val = `PACK` arg = `${ITEM}` ) ).

    " right: the handling units
    DATA(right) = grid->ele( `VBox` ).

    right->ele( `HBox`
        )->a( n = `alignItems` v = `End`
        )->a( n = `wrap`       v = `Wrap`

        )->ele( `VBox`
            )->a( n = `class` v = `sapUiSmallMarginEnd`
            )->tag( `Label`
                )->a( n = `text`     v = `Packaging material`
                )->a( n = `labelFor` v = `packaging`
            )->ele( `Select`
                )->a( n = `id`          v = `packaging`
                )->a( n = `selectedKey` v = client->_bind( packaging )
                )->a( n = `items`       v = client->_bind( t_packaging )
                )->a( n = `width`       v = `14rem`
                )->a( n = `enabled`     v = client->_bind( can_edit )
                )->tag( n = `Item` ns = `core`
                    )->a( n = `key`  v = `{KEY}`
                    )->a( n = `text` v = `{TEXT}`
            )->end(
        )->end(

        )->tag( `Button`
            )->a( n = `text`    v = `Create HU`
            )->a( n = `icon`    v = `sap-icon://add`
            )->a( n = `enabled` v = client->_bind( can_edit )
            )->a( n = `press`   v = client->_event( `HU_CREATE` ) ).

    right->ele( `Table`
        )->a( n = `items`      v = client->_bind( t_hu )
        )->a( n = `headerText` v = `Handling units`
        )->a( n = `noDataText` v = `No handling unit yet`
        )->a( n = `class`      v = `sapUiSmallMarginTop`

        )->ele( `columns`
            )->ele( `Column`
                )->tag( `Text`
                    )->a( n = `text` v = `Handling unit`
            )->end(
            )->ele( `Column`
                )->tag( `Text`
                    )->a( n = `text` v = `Content`
            )->end(
        )->end(

        )->ele( `items`
            )->ele( `ColumnListItem`
                )->a( n = `type`      v = `Active`
                )->a( n = `highlight` v = `{HIGHLIGHT}`
                )->a( n = `press`     v = client->_event( val = `SELECT_HU` arg = `${HANDLING_UNIT}` )

                )->ele( `cells`
                    )->tag( `ObjectIdentifier`
                        )->a( n = `title` v = `{TITLE}`
                        )->a( n = `text`  v = `{PACKAGING}`
                    )->tag( `Text`
                        )->a( n = `text` v = `{CONTENT_TEXT}` ).

    DATA(current) = right->ele( `VBox`
        )->a( n = `visible` v = client->_bind( has_current )
        )->a( n = `class`   v = `sapUiSmallMarginTop` ).

    current->tag( `Title`
        )->a( n = `text`  v = client->_bind( current_title )
        )->a( n = `level` v = `H4` ).

    current->ele( `HBox`
        )->a( n = `alignItems` v = `End`
        )->a( n = `wrap`       v = `Wrap`

        )->ele( `VBox`
            )->a( n = `class` v = `sapUiSmallMarginEnd`
            )->tag( `Label`
                )->a( n = `text`     v = `Pack into`
                )->a( n = `labelFor` v = `target_hu`
            )->ele( `Select`
                )->a( n = `id`          v = `target_hu`
                )->a( n = `selectedKey` v = client->_bind( target_hu )
                )->a( n = `items`       v = client->_bind( t_target )
                )->a( n = `width`       v = `14rem`
                )->a( n = `enabled`     v = client->_bind( can_edit )
                )->tag( n = `Item` ns = `core`
                    )->a( n = `key`  v = `{KEY}`
                    )->a( n = `text` v = `{TEXT}`
            )->end(
        )->end(

        )->tag( `Button`
            )->a( n = `text`    v = `Pack in`
            )->a( n = `icon`    v = `sap-icon://inbox`
            )->a( n = `enabled` v = client->_bind( can_edit )
            )->a( n = `press`   v = client->_event( `HU_INTO` )
            )->a( n = `class`   v = `sapUiTinyMarginEnd`
        )->tag( `Button`
            )->a( n = `text`    v = client->_bind( out_text )
            )->a( n = `icon`    v = `sap-icon://outbox`
            )->a( n = `visible` v = client->_bind( has_parent )
            )->a( n = `enabled` v = client->_bind( can_edit )
            )->a( n = `press`   v = client->_event( `HU_OUT` )
            )->a( n = `class`   v = `sapUiTinyMarginEnd`
        )->tag( `Button`
            )->a( n = `text`    v = `Delete`
            )->a( n = `icon`    v = `sap-icon://delete`
            )->a( n = `type`    v = `Reject`
            )->a( n = `enabled` v = client->_bind( can_edit )
            )->a( n = `press`   v = client->_event( `HU_DELETE` ) ).

    z2ui5_cl_utk_layo_builder=>xml_build_table(
        i_data           = REF #( t_content )
        i_no_data_text   = `Empty`
        i_xml            = current->ele( `VBox`
                               )->a( n = `class` v = `sapUiTinyMarginTop` )
        i_client         = client
        i_layout         = content_layout
        i_headertext     = `Content`
        i_col_sort       = abap_true
        i_t_cell_control = VALUE #( ( rollname = `TY_S_ROW_BUTTON`
                                      control  = z2ui5_cl_utk_layo_builder=>cs_cell_control-button ) ) ).

    DATA(flow_panel) = detail->ele( `Panel`
        )->a( n = `headerText` v = `Document flow`
        )->a( n = `expandable` v = `true`
        )->a( n = `expanded`   v = `true`
        )->a( n = `class`      v = `sapUiSmallMarginTop` ).

    z2ui5_cl_cci_doc_flow=>render(
        view        = flow_panel
        nodes       = client->_bind( t_flow_node )
        edges       = client->_bind( t_flow_edge )
        selectedkey = client->_bind( flow_key )
        height      = `320px`
        nodepress   = client->_event( val = `FLOW_NODE`
                                      arg = `${$parameters>/key}` ) ).

    client->view_display( view->stringify( ) ).

  ENDMETHOD.

  METHOD layouts_init.

    content_layout = z2ui5_cl_utk_layo_manager=>factory(
        data     = REF #( t_content )
        control  = z2ui5_cl_utk_layo_manager=>m_table
        handle01 = zabaputil_cl_util_util_context=>rtti_get_classname_by_ref( me )
        handle02 = `CONTENT`
        t_column = VALUE #( ( fname = `ID`       hidden = abap_true )
                            ( fname = `KIND`     hidden = abap_true )
                            ( fname = `OBJECT`   text = `Content` )
                            ( fname = `BATCH`    text = `Batch`  width = `8rem` )
                            ( fname = `QUANTITY` text = `Quantity` width = `7rem` halign = `End` )
                            ( fname = `UNPACK`   text = `Action` width = `8rem` halign = `End` ) ) ).

  ENDMETHOD.

  METHOD on_event.

    CASE client->get_event( ).
      WHEN `FLOW_NODE`.
        DATA(ls_node) = VALUE #( t_flow_node[ key = client->get_event_arg( ) ] OPTIONAL ).
        client->message_toast_display( |{ ls_node-type } { ls_node-title } - { ls_node-subtitle }| ).
      WHEN `OPEN`.
        delivery_open( ).
      WHEN `HU_CREATE`.
        hu_create( ).
      WHEN `SCAN`.
        scan_pack( ).
      WHEN `PACK`.
        DATA(lv_item) = client->get_event_arg( ).
        item_pack( item     = lv_item
                   quantity = zcerp_cl_sd_pack_rules=>open_quantity( items    = mt_items
                                                                     contents = mt_contents
                                                                     item     = lv_item ) ).
      WHEN `SELECT_HU`.
        current_set( client->get_event_arg( ) ).
      WHEN `HU_INTO`.
        hu_into( ).
      WHEN `HU_OUT`.
        hu_out( ).
      WHEN `HU_DELETE`.
        hu_delete_ask( ).
      WHEN `UNPACK`.
        content_unpack( client->get_event_arg( ) ).
      WHEN OTHERS.
        " the settings and the column sort of the content list
        z2ui5_cl_utk_layo_pop=>on_event_layout( client = client
                                                layout = content_layout
                                                data   = REF #( t_content ) ).
    ENDCASE.

  ENDMETHOD.

  METHOD packagings_load.

    CLEAR t_packaging.
    TRY.
        mo_source->packagings_read( IMPORTING packagings = DATA(lt_packaging) ).
        LOOP AT lt_packaging INTO DATA(ls_packaging).
          INSERT VALUE #( key  = ls_packaging-material
                          text = COND #( WHEN ls_packaging-description IS INITIAL
                                         THEN ls_packaging-material
                                         ELSE |{ ls_packaging-description } ({ ls_packaging-material })| ) )
                 INTO TABLE t_packaging.
        ENDLOOP.
        IF packaging IS INITIAL AND t_packaging IS NOT INITIAL.
          packaging = t_packaging[ 1 ]-key.
        ENDIF.
      CATCH cx_root.
        " no list to pick from - the strip says so when a handling unit is created
        CLEAR t_packaging.
    ENDTRY.

  ENDMETHOD.

  METHOD delivery_open.

    CLEAR: current_hu, scan, scan_quantity.
    delivery = condense( delivery ).
    IF delivery IS INITIAL.
      strip->set( val  = `Scan a delivery.`
                  type = `Warning` ).
      has_delivery = abap_false.
      RETURN.
    ENDIF.
    strip->clear( ).
    delivery_reload( ).

  ENDMETHOD.

  METHOD delivery_reload.

    CLEAR: ms_header, mt_items, mt_hus, mt_contents, t_item, t_hu, t_current, t_flow_node, t_flow_edge, flow_key.
    has_delivery = abap_false.
    can_edit     = abap_false.

    TRY.
        mo_source->delivery_read( EXPORTING delivery = delivery
                                  IMPORTING header   = ms_header
                                            items    = mt_items
                                            hus      = mt_hus
                                            contents = mt_contents
                                            messages = DATA(lt_message) ).
      CATCH cx_root INTO DATA(lx_error).
        strip->set( val  = lx_error->get_text( )
                    type = `Error` ).
        RETURN.
    ENDTRY.
    IF lt_message IS NOT INITIAL.
      strip->set_texts( val  = lt_message
                        type = `Error` ).
      current_set( `` ).
      RETURN.
    ENDIF.

    delivery     = ms_header-delivery.
    has_delivery = abap_true.
    can_edit     = xsdbool( ms_header-gi_posted = abap_false ).
    header_title = |Delivery { ms_header-delivery }|.
    header_text  = |Ship-to party { ms_header-ship_to } { ms_header-ship_to_name }|.
    IF ms_header-gi_posted = abap_true.
      header_text = |{ header_text } - goods issue posted|.
      IF strip->mv_visible = abap_false.
        strip->set( val  = `The goods issue is posted - the delivery can only be viewed now.`
                    type = `Warning` ).
      ENDIF.
    ENDIF.
    progress = progress_text( items    = mt_items
                              contents = mt_contents ).

    " the flow after every posting: a new handling unit shows at once
    NEW zcerp_cl_sd_flow_source_live( )->zcerp_if_sd_flow_source~flow_read( EXPORTING document = ms_header-delivery
                                                                          IMPORTING links    = DATA(lt_link) ).
    zcerp_cl_sd_flow=>graph( EXPORTING links = lt_link
                             IMPORTING nodes = t_flow_node
                                       edges = t_flow_edge ).
    flow_key = zcerp_cl_sd_flow=>key_of( category = zcerp_if_sd_flow_source=>cs_category-delivery
                                         document = ms_header-delivery ).
    t_item = item_rows( items    = mt_items
                        contents = mt_contents
                        can_edit = can_edit ).

    LOOP AT zcerp_cl_sd_pack_rules=>tree( mt_hus ) INTO DATA(ls_node).
      READ TABLE mt_hus INTO DATA(ls_hu) WITH KEY handling_unit = ls_node-handling_unit.
      IF sy-subrc <> 0.
        CONTINUE.
      ENDIF.
      INSERT VALUE #( key  = ls_hu-handling_unit
                      text = |{ ls_hu-handling_unit } { ls_hu-packaging }| ) INTO TABLE t_current.
    ENDLOOP.

    " the handling unit chosen stays chosen; else the first one
    READ TABLE mt_hus TRANSPORTING NO FIELDS WITH KEY handling_unit = current_hu.
    IF sy-subrc <> 0.
      CLEAR current_hu.
      IF t_current IS NOT INITIAL.
        current_hu = t_current[ 1 ]-key.
      ENDIF.
    ENDIF.
    current_set( current_hu ).

  ENDMETHOD.

  METHOD current_set.

    current_hu = handling_unit.
    t_hu = hu_rows( hus      = mt_hus
                    contents = mt_contents
                    current  = current_hu ).
    CLEAR: t_content, t_target, current_title, out_text, target_hu.
    has_current = abap_false.
    has_parent  = abap_false.

    READ TABLE mt_hus INTO DATA(ls_current) WITH KEY handling_unit = current_hu.
    IF sy-subrc <> 0 OR current_hu IS INITIAL.
      RETURN.
    ENDIF.

    has_current   = abap_true.
    current_title = |Handling unit { ls_current-handling_unit } - { COND string( WHEN ls_current-description IS INITIAL
                                                                                 THEN ls_current-packaging
                                                                                 ELSE ls_current-description ) }|.
    IF ls_current-parent IS NOT INITIAL.
      has_parent = abap_true.
      out_text   = |Take out of { ls_current-parent }|.
    ENDIF.
    t_content = content_rows( items         = mt_items
                              hus           = mt_hus
                              contents      = mt_contents
                              handling_unit = current_hu
                              can_edit      = can_edit ).

    " where the handling unit could go: not into itself or what lies in it
    LOOP AT t_current INTO DATA(ls_key) WHERE key <> current_hu.
      IF zcerp_cl_sd_pack_rules=>is_inside( hus           = mt_hus
                                            handling_unit = ls_key-key
                                            ancestor      = current_hu ) = abap_true
          OR ls_key-key = ls_current-parent.
        CONTINUE.
      ENDIF.
      INSERT ls_key INTO TABLE t_target.
    ENDLOOP.
    IF t_target IS NOT INITIAL.
      target_hu = t_target[ 1 ]-key.
    ENDIF.

  ENDMETHOD.

  METHOD hu_create.

    IF packaging IS INITIAL.
      strip->set( val  = `Choose a packaging material.`
                  type = `Warning` ).
      RETURN.
    ENDIF.

    TRY.
        mo_source->hu_create( EXPORTING delivery      = ms_header-delivery
                                        packaging     = packaging
                              IMPORTING handling_unit = DATA(lv_hu)
                                        messages      = DATA(lt_message)
                                        error         = DATA(lv_error) ).
      CATCH cx_root INTO DATA(lx_error).
        strip->set( val  = lx_error->get_text( )
                    type = `Error` ).
        RETURN.
    ENDTRY.
    IF lv_error = abap_false AND lv_hu IS NOT INITIAL.
      current_hu = lv_hu.
    ENDIF.
    posted( messages = lt_message
            error    = lv_error ).

  ENDMETHOD.

  METHOD scan_pack.

    DATA lv_quantity TYPE zcerp_if_sd_pack_source=>ty_quantity.
    DATA lv_valid    TYPE abap_bool.

    IF condense( scan ) = ``.
      strip->set( val  = `Scan a material.`
                  type = `Warning` ).
      RETURN.
    ENDIF.

    DATA(lv_item) = zcerp_cl_sd_pack_rules=>item_of_scan( items    = mt_items
                                                          contents = mt_contents
                                                          scan     = scan ).
    IF lv_item IS INITIAL.
      strip->set( val  = |{ scan } is not in the delivery.|
                  type = `Error` ).
      RETURN.
    ENDIF.

    IF condense( scan_quantity ) = ``.
      lv_quantity = zcerp_cl_sd_pack_rules=>open_quantity( items    = mt_items
                                                           contents = mt_contents
                                                           item     = lv_item ).
    ELSE.
      quantity_of( EXPORTING val      = scan_quantity
                   IMPORTING quantity = lv_quantity
                             valid    = lv_valid ).
      IF lv_valid = abap_false.
        strip->set( val  = |{ scan_quantity } is not a quantity.|
                    type = `Error` ).
        RETURN.
      ENDIF.
    ENDIF.

    item_pack( item     = lv_item
               quantity = lv_quantity ).
    IF strip->mv_type <> `Error`.
      CLEAR: scan, scan_quantity.
    ENDIF.

  ENDMETHOD.

  METHOD item_pack.

    DATA(lv_refusal) = zcerp_cl_sd_pack_rules=>pack_check( header        = ms_header
                                                           items         = mt_items
                                                           hus           = mt_hus
                                                           contents      = mt_contents
                                                           handling_unit = current_hu
                                                           item          = item
                                                           quantity      = quantity ).
    IF lv_refusal IS NOT INITIAL.
      strip->set( val  = lv_refusal
                  type = `Error` ).
      RETURN.
    ENDIF.

    TRY.
        mo_source->material_pack( EXPORTING delivery      = ms_header-delivery
                                            handling_unit = current_hu
                                            item          = item
                                            quantity      = quantity
                                  IMPORTING messages      = DATA(lt_message)
                                            error         = DATA(lv_error) ).
      CATCH cx_root INTO DATA(lx_error).
        strip->set( val  = lx_error->get_text( )
                    type = `Error` ).
        RETURN.
    ENDTRY.
    IF lv_error = abap_false.
      zcerp_cl_99_lab=>record( command = `PACKED` document = |Delivery { ms_header-delivery } / HU { current_hu }| ).
    ENDIF.
    posted( messages = lt_message
            error    = lv_error ).

  ENDMETHOD.

  METHOD content_unpack.

    DATA lt_message TYPE zcerp_if_sd_pack_source=>ty_t_message.
    DATA lv_error   TYPE abap_bool.
    DATA lv_refusal TYPE string.

    LOOP AT mt_contents INTO DATA(ls_content) WHERE handling_unit = current_hu.
      IF |{ sy-tabix }| = id.
        EXIT.
      ENDIF.
      CLEAR ls_content.
    ENDLOOP.
    IF ls_content IS INITIAL.
      RETURN.
    ENDIF.

    TRY.
        IF ls_content-kind = zcerp_if_sd_pack_source=>cs_kind-hu.
          lv_refusal = zcerp_cl_sd_pack_rules=>hu_unpack_check( header        = ms_header
                                                                hus           = mt_hus
                                                                handling_unit = current_hu
                                                                sub_hu        = ls_content-sub_hu ).
          IF lv_refusal IS INITIAL.
            mo_source->hu_unpack( EXPORTING delivery      = ms_header-delivery
                                            handling_unit = current_hu
                                            sub_hu        = ls_content-sub_hu
                                  IMPORTING messages      = lt_message
                                            error         = lv_error ).
          ENDIF.
        ELSE.
          lv_refusal = zcerp_cl_sd_pack_rules=>unpack_check( header        = ms_header
                                                             contents      = mt_contents
                                                             handling_unit = current_hu
                                                             item          = ls_content-item
                                                             quantity      = ls_content-quantity ).
          IF lv_refusal IS INITIAL.
            mo_source->material_unpack( EXPORTING delivery      = ms_header-delivery
                                                  handling_unit = current_hu
                                                  item          = ls_content-item
                                                  quantity      = ls_content-quantity
                                        IMPORTING messages      = lt_message
                                                  error         = lv_error ).
          ENDIF.
        ENDIF.
      CATCH cx_root INTO DATA(lx_error).
        strip->set( val  = lx_error->get_text( )
                    type = `Error` ).
        RETURN.
    ENDTRY.
    IF lv_refusal IS NOT INITIAL.
      strip->set( val  = lv_refusal
                  type = `Error` ).
      RETURN.
    ENDIF.
    posted( messages = lt_message
            error    = lv_error ).

  ENDMETHOD.

  METHOD hu_into.

    DATA(lv_refusal) = zcerp_cl_sd_pack_rules=>hu_pack_check( header        = ms_header
                                                              hus           = mt_hus
                                                              handling_unit = target_hu
                                                              sub_hu        = current_hu ).
    IF lv_refusal IS NOT INITIAL.
      strip->set( val  = lv_refusal
                  type = `Error` ).
      RETURN.
    ENDIF.

    TRY.
        mo_source->hu_pack( EXPORTING delivery      = ms_header-delivery
                                      handling_unit = target_hu
                                      sub_hu        = current_hu
                            IMPORTING messages      = DATA(lt_message)
                                      error         = DATA(lv_error) ).
      CATCH cx_root INTO DATA(lx_error).
        strip->set( val  = lx_error->get_text( )
                    type = `Error` ).
        RETURN.
    ENDTRY.
    posted( messages = lt_message
            error    = lv_error ).

  ENDMETHOD.

  METHOD hu_out.

    READ TABLE mt_hus INTO DATA(ls_current) WITH KEY handling_unit = current_hu.
    IF sy-subrc <> 0.
      RETURN.
    ENDIF.
    DATA(lv_refusal) = zcerp_cl_sd_pack_rules=>hu_unpack_check( header        = ms_header
                                                                hus           = mt_hus
                                                                handling_unit = ls_current-parent
                                                                sub_hu        = current_hu ).
    IF lv_refusal IS NOT INITIAL.
      strip->set( val  = lv_refusal
                  type = `Error` ).
      RETURN.
    ENDIF.

    TRY.
        mo_source->hu_unpack( EXPORTING delivery      = ms_header-delivery
                                        handling_unit = ls_current-parent
                                        sub_hu        = current_hu
                              IMPORTING messages      = DATA(lt_message)
                                        error         = DATA(lv_error) ).
      CATCH cx_root INTO DATA(lx_error).
        strip->set( val  = lx_error->get_text( )
                    type = `Error` ).
        RETURN.
    ENDTRY.
    posted( messages = lt_message
            error    = lv_error ).

  ENDMETHOD.

  METHOD hu_delete_ask.

    DATA(lv_refusal) = zcerp_cl_sd_pack_rules=>delete_check( header        = ms_header
                                                             hus           = mt_hus
                                                             contents      = mt_contents
                                                             handling_unit = current_hu ).
    IF lv_refusal IS NOT INITIAL.
      strip->set( val  = lv_refusal
                  type = `Error` ).
      RETURN.
    ENDIF.
    client->nav_app_call( z2ui5_cl_utk_pop_confirm=>factory( i_question_text       = |Delete handling unit { current_hu }?|
                                                             i_title               = `Delete`
                                                             i_button_text_confirm = `Delete`
                                                             i_button_text_cancel  = `Cancel` ) ).

  ENDMETHOD.

  METHOD hu_delete.

    DATA(lv_refusal) = zcerp_cl_sd_pack_rules=>delete_check( header        = ms_header
                                                             hus           = mt_hus
                                                             contents      = mt_contents
                                                             handling_unit = current_hu ).
    IF lv_refusal IS NOT INITIAL.
      strip->set( val  = lv_refusal
                  type = `Error` ).
      RETURN.
    ENDIF.

    TRY.
        mo_source->hu_delete( EXPORTING delivery      = ms_header-delivery
                                        handling_unit = current_hu
                              IMPORTING messages      = DATA(lt_message)
                                        error         = DATA(lv_error) ).
      CATCH cx_root INTO DATA(lx_error).
        strip->set( val  = lx_error->get_text( )
                    type = `Error` ).
        RETURN.
    ENDTRY.
    IF lv_error = abap_false.
      CLEAR current_hu.
    ENDIF.
    posted( messages = lt_message
            error    = lv_error ).

  ENDMETHOD.

  METHOD posted.

    DATA lt_text TYPE string_table.

    LOOP AT messages INTO DATA(ls_message).
      INSERT ls_message-text INTO TABLE lt_text.
    ENDLOOP.
    DATA(lv_type) = COND string( WHEN error = abap_true                         THEN `Error`
                                 WHEN line_exists( messages[ type = `Error` ] )   THEN `Error`
                                 WHEN line_exists( messages[ type = `Warning` ] ) THEN `Warning`
                                 ELSE                                                  `Success` ).
    strip->set_texts( val  = lt_text
                      type = lv_type ).

    " the delivery as it is now - an error leaves it as it was, read it anyway
    delivery_reload( ).

  ENDMETHOD.

  METHOD item_rows.

    LOOP AT items INTO DATA(ls_item).
      DATA(lv_packed) = zcerp_cl_sd_pack_rules=>packed_quantity( contents = contents
                                                                 item     = ls_item-item ).
      DATA(lv_open) = zcerp_cl_sd_pack_rules=>open_quantity( items    = items
                                                             contents = contents
                                                             item     = ls_item-item ).
      INSERT VALUE #( item        = ls_item-item
                      material    = ls_item-material
                      description = COND #( WHEN ls_item-batch IS INITIAL
                                            THEN ls_item-description
                                            ELSE |{ ls_item-description }, batch { ls_item-batch }| )
                      batch       = ls_item-batch
                      quantity    = zabaputil_cl_util_util_context=>conv_number_to_string_short( ls_item-quantity )
                      packed      = zabaputil_cl_util_util_context=>conv_number_to_string_short( lv_packed )
                      open        = COND #( WHEN lv_open = 0
                                            THEN `packed`
                                            ELSE |{ zabaputil_cl_util_util_context=>conv_number_to_string_short( lv_open ) } { ls_item-unit }| )
                      unit        = ls_item-unit
                      open_state  = COND #( WHEN lv_open = 0 THEN `Success` ELSE `Warning` )
                      can_pack    = xsdbool( lv_open > 0 AND can_edit = abap_true ) ) INTO TABLE result.
    ENDLOOP.

  ENDMETHOD.

  METHOD hu_rows.

    LOOP AT zcerp_cl_sd_pack_rules=>tree( hus ) INTO DATA(ls_node).
      READ TABLE hus INTO DATA(ls_hu) WITH KEY handling_unit = ls_node-handling_unit.
      IF sy-subrc <> 0.
        CONTINUE.
      ENDIF.

      " what it holds, in words: 2 x P-109, HU 4711
      DATA(lt_part) = VALUE string_table( ).
      LOOP AT contents INTO DATA(ls_content) WHERE handling_unit = ls_hu-handling_unit.
        IF ls_content-kind = zcerp_if_sd_pack_source=>cs_kind-hu.
          INSERT |HU { ls_content-sub_hu }| INTO TABLE lt_part.
        ELSE.
          INSERT |{ zabaputil_cl_util_util_context=>conv_number_to_string_short( ls_content-quantity ) } { ls_content-unit } { ls_content-material }| INTO TABLE lt_part.
        ENDIF.
      ENDLOOP.

      INSERT VALUE #( handling_unit = ls_hu-handling_unit
                      title         = COND #( WHEN ls_node-level = 0
                                              THEN ls_hu-handling_unit
                                              ELSE |{ repeat( val = `› `
                                                              occ = ls_node-level ) }{ ls_hu-handling_unit }| )
                      packaging     = COND #( WHEN ls_hu-description IS INITIAL
                                              THEN ls_hu-packaging
                                              ELSE |{ ls_hu-description } ({ ls_hu-packaging })| )
                      parent        = ls_hu-parent
                      content_text  = COND #( WHEN lt_part IS INITIAL
                                              THEN `empty`
                                              ELSE concat_lines_of( table = lt_part
                                                                    sep   = `, ` ) )
                      highlight     = COND #( WHEN ls_hu-handling_unit = current AND current IS NOT INITIAL
                                              THEN `Information`
                                              ELSE `None` ) ) INTO TABLE result.
    ENDLOOP.

  ENDMETHOD.

  METHOD content_rows.

    LOOP AT contents INTO DATA(ls_content) WHERE handling_unit = handling_unit.
      DATA(ls_row) = VALUE ty_s_content_row( id       = |{ sy-tabix }|
                                             batch    = ls_content-batch
                                             quantity = VALUE #( number = zabaputil_cl_util_util_context=>conv_number_to_string_short( ls_content-quantity )
                                                                 unit   = ls_content-unit )
                                             unpack   = VALUE #( text        = `Unpack`
                                                                 enabled     = can_edit
                                                                 press       = `UNPACK`
                                                                 press_value = |{ sy-tabix }| ) ).
      IF ls_content-kind = zcerp_if_sd_pack_source=>cs_kind-hu.
        ls_row-kind   = `Handling unit`.
        ls_row-object-title = ls_content-sub_hu.
        READ TABLE hus INTO DATA(ls_hu) WITH KEY handling_unit = ls_content-sub_hu.
        IF sy-subrc = 0.
          ls_row-object-text = COND #( WHEN ls_hu-description IS INITIAL THEN ls_hu-packaging ELSE ls_hu-description ).
        ENDIF.
        CLEAR ls_row-quantity.
      ELSE.
        ls_row-kind   = `Material`.
        ls_row-object-title = ls_content-material.
        LOOP AT items INTO DATA(ls_item).
          IF zcerp_cl_sd_pack_rules=>key_of( ls_item-item ) = zcerp_cl_sd_pack_rules=>key_of( ls_content-item ).
            ls_row-object-text = |Item { ls_item-item } { ls_item-description }|.
            EXIT.
          ENDIF.
        ENDLOOP.
      ENDIF.
      INSERT ls_row INTO TABLE result.
    ENDLOOP.

  ENDMETHOD.

  METHOD progress_text.

    DATA lv_done TYPE i.

    LOOP AT items INTO DATA(ls_item).
      IF zcerp_cl_sd_pack_rules=>open_quantity( items    = items
                                                contents = contents
                                                item     = ls_item-item ) = 0.
        lv_done = lv_done + 1.
      ENDIF.
    ENDLOOP.
    result = |{ lv_done } of { lines( items ) } items packed|.

  ENDMETHOD.

  METHOD quantity_of.

    CLEAR: quantity, valid.

    " 2,5 or 2.5 or 1.000,5 - as technical-api reads a number typed by a user
    IF zabaputil_cl_util_util_context=>check_is_number_text( val ) = abap_false.
      RETURN.
    ENDIF.
    TRY.
        quantity = zabaputil_cl_util_util_context=>conv_string_to_number( val ).
      CATCH cx_sy_conversion_error cx_sy_arithmetic_error.
        CLEAR quantity.
        RETURN.
    ENDTRY.
    IF quantity < 0.
      CLEAR quantity.
      RETURN.
    ENDIF.
    valid = abap_true.

  ENDMETHOD.

ENDCLASS.
