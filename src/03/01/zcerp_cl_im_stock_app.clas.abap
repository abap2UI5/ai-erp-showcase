"! <p class="shorttext synchronized" lang="en">Stock overview - the app</p>
"!
"! Start with: <em>?app_start=zcerp_cl_im_stock_app</em>
"! (with <em>&source=demo</em> for the sample data, without a system, and
"! <em>&material=...&plant=...</em> to search at once)
"!
"! The stock of materials on one screen: per storage location, per batch
"! and the special stocks - sales order, project, consignment, at the
"! vendor, at the customer - each row with its unrestricted, quality
"! inspection and blocked quantity. A storage location that is managed in
"! EWM names its warehouse, and a tap on such a row shows where the
"! material lies there. A row of the plant's own stock posts from where it
"! is: "Transfer posting" opens the transfer posting (zcerp_cl_im_move_app) for its
"! material, plant, storage location and batch. The screen and the code are English.
"!
"! The stock comes from a <em>zcerp_if_im_stock_source</em>:
"! zcerp_cl_im_stock_source_live, which reads through business-api. With
"! <em>source=demo</em> business-api answers with its mock - the stock of
"! plant 1000 of the sample data, whose storage locations are managed in the
"! sample warehouse W100 (zcerp_cl_99_app, the common entry, in every roundtrip);
"! the search starts on that plant. The user sees the plants the material
"! master authorization allows (M_MATE_WRK, display, asked through
"! business-api - its mock allows the users of the sample data every plant).
CLASS zcerp_cl_im_stock_app DEFINITION
  INHERITING FROM zcerp_cl_99_app
  PUBLIC
  FINAL
  CREATE PUBLIC.

  PUBLIC SECTION.

    " ONLY bound data here - PUBLIC attributes are serialized every roundtrip
    TYPES:
      BEGIN OF ty_s_row,
        id           TYPE string,
        material     TYPE string,
        description  TYPE string,
        plant        TYPE string,
        location     TYPE string,
        batch        TYPE string,
        special_text TYPE string,
        owner        TYPE string,
        unrestricted TYPE string,
        inspection   TYPE string,
        blocked      TYPE string,
        unit         TYPE string,
        warehouse    TYPE string,
        " the transfer posting from the row - own stock only
        move         TYPE z2ui5_cl_utk_layo_builder=>ty_s_cell_link,
        " Navigation for a row with an EWM warehouse, Inactive otherwise
        row_type     TYPE string,
      END OF ty_s_row,
      BEGIN OF ty_s_quant,
        storage_type  TYPE string,
        bin           TYPE string,
        handling_unit TYPE string,
        batch         TYPE string,
        stock_type    TYPE string,
        quantity      TYPE string,
        unit          TYPE string,
      END OF ty_s_quant.
    TYPES ty_t_row TYPE STANDARD TABLE OF ty_s_row WITH EMPTY KEY.
    TYPES ty_t_quant TYPE STANDARD TABLE OF ty_s_quant WITH EMPTY KEY.

    " the filter: the select-options of material, plant, storage location
    " and batch (ui-toolkit), with the selection variants of the app
    DATA selection    TYPE REF TO z2ui5_cl_utk_var_filter.
    DATA with_special TYPE abap_bool VALUE abap_true.
    DATA with_zero    TYPE abap_bool.

    " the list and the EWM quants of the row tapped
    DATA t_row        TYPE ty_t_row.
    DATA t_quant      TYPE ty_t_quant.
    DATA list_title   TYPE string.
    DATA detail_title TYPE string.
    DATA has_detail   TYPE abap_bool.
    " the layouts of the two lists (ui-toolkit) - users arrange and save them
    DATA row_layout   TYPE REF TO z2ui5_cl_utk_layo_manager.
    DATA quant_layout TYPE REF TO z2ui5_cl_utk_layo_manager.

    "! The rows of the list: quantities as texts, the special stock and its
    "! owner in words
    CLASS-METHODS rows_map
      IMPORTING
        stock         TYPE zcerp_if_im_stock_source=>ty_t_stock
      RETURNING
        VALUE(result) TYPE ty_t_row.

    "! The special stock indicator in words - the indicator itself for one
    "! this app has no word for
    CLASS-METHODS special_text
      IMPORTING
        special       TYPE clike
      RETURNING
        VALUE(result) TYPE string.

  PROTECTED SECTION.
    METHODS app_main REDEFINITION.
    DATA client      TYPE REF TO z2ui5_if_client.

    METHODS view_display.
    METHODS layouts_init.
    METHODS on_event.
    METHODS stock_load.
    METHODS ewm_load
      IMPORTING
        id TYPE string.
    METHODS source_get
      RETURNING
        VALUE(result) TYPE REF TO zcerp_if_im_stock_source.
    METHODS plants_check
      CHANGING
        stock TYPE zcerp_if_im_stock_source=>ty_t_stock.

  PRIVATE SECTION.
ENDCLASS.


CLASS zcerp_cl_im_stock_app IMPLEMENTATION.

  METHOD app_main.

    me->client = client.

    IF client->check_on_init( ).
      selection = z2ui5_cl_utk_var_filter=>factory_by_fields(
          fields = VALUE #( ( name = `MATERIAL` label = `Material` )
                            ( name = `PLANT`    label = `Plant` )
                            ( name = `LOCATION` label = `Storage location` )
                            ( name = `BATCH`    label = `Batch`  ) )
          langu  = `E`
          app    = zabaputil_cl_util_util_context=>rtti_get_classname_by_ref( me ) ).
      selection->set_value( name  = `MATERIAL`
                            val   = client->get_start_param( `material` )
                            upper = abap_true ).
      selection->set_value( name  = `PLANT`
                            val   = client->get_start_param( `plant` )
                            upper = abap_true ).
      IF selection->is_empty( ) = abap_true.
        selection->set_value( name  = `PLANT`
                              val   = user_default( `WRK` )
                              upper = abap_true ).
      ENDIF.
      IF selection->is_empty( ) = abap_false.
        stock_load( ).
      ELSE.
        strip->set( `Enter a material or a plant and search.` ).
      ENDIF.
      layouts_init( ).
      view_display( ).
    ELSEIF client->check_on_navigated( ).
      " back from the transfer posting, from the dialog of a select-option,
      " or from the layout popup of one of the lists
      IF client->get_app_prev( ) IS INSTANCE OF zcerp_cl_im_move_app.
        " back from a posting: the stock as it is now
        stock_load( ).
      ELSEIF selection->main( client ) = abap_false.
        z2ui5_cl_utk_layo_pop=>take_over( client = client layout = row_layout ).
        z2ui5_cl_utk_layo_pop=>take_over( client = client layout = quant_layout ).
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

    DATA(page) = view->ele( n = `View` ns = `mvc`
        )->a( n = `xmlns`        v = `sap.m`
        )->a( n = `xmlns:core` v = `sap.ui.core`
        )->a( n = `xmlns:mvc`    v = `sap.ui.core.mvc`
        )->a( n = `displayBlock` v = `true`
        )->a( n = `height`       v = `100%`

        )->ele( `Page`
            )->a( n = `class` v = `erpPage erpWork` ).
    zcerp_cl_99_showcase=>toolbar( page = page title = `AI ERP Showcase` icon = `sap-icon://factory`
        back = COND #( WHEN client->check_app_prev_stack( ) = abap_true THEN client->_event_nav_app_leave( ) ) ).

    DATA(box) = zcerp_cl_99_showcase=>workspace( page = page app = `ZCERP_CL_IM_STOCK_APP`
        title = `Stock overview` ).

    selection->set_output( client = client
                           view   = box ).

    box->ele( `HBox`
        )->a( n = `alignItems` v = `Center`
        )->a( n = `wrap`       v = `Wrap`
        )->tag( `CheckBox`
            )->a( n = `text`     v = `Special stocks`
            )->a( n = `selected` v = client->_bind( with_special )
        )->tag( `CheckBox`
            )->a( n = `text`     v = `Zero stocks`
            )->a( n = `selected` v = client->_bind( with_zero )
            )->a( n = `class`    v = `sapUiSmallMarginEnd`
        )->tag( `Button`
            )->a( n = `text`  v = `Search`
            )->a( n = `icon`  v = `sap-icon://search`
            )->a( n = `type`  v = `Emphasized`
            )->a( n = `press` v = client->_event( `SEARCH` ) ).

    strip->set_output( client      = client
                       view        = box
                       style_class = `sapUiSmallMarginTop` ).

    " a row with an EWM warehouse navigates (ROW_TYPE), the others do not
    z2ui5_cl_utk_layo_builder=>xml_build_table(
        i_data         = REF #( t_row )
        i_no_data_text = `No stock`
        i_xml          = box->ele( `VBox`
                             )->a( n = `class` v = `sapUiSmallMarginTop` )
        i_client       = client
        i_layout       = row_layout
        i_headertext   = client->_bind( list_title )
        i_col_sort     = abap_true
        i_col_type     = `{ROW_TYPE}`
        i_col_bind_to  = `ID` ).

    z2ui5_cl_utk_layo_builder=>xml_build_table(
        i_data         = REF #( t_quant )
        i_no_data_text = `No stock in the warehouse`
        i_xml          = box->ele( `VBox`
                             )->a( n = `visible` v = client->_bind( has_detail )
                             )->a( n = `class`   v = `sapUiMediumMarginTop` )
        i_client       = client
        i_layout       = quant_layout
        i_headertext   = client->_bind( detail_title )
        i_col_sort     = abap_true ).

    client->view_display( view->stringify( ) ).

  ENDMETHOD.

  METHOD layouts_init.

    DATA(lv_app) = zabaputil_cl_util_util_context=>rtti_get_classname_by_ref( me ).

    row_layout = z2ui5_cl_utk_layo_manager=>factory(
        data     = REF #( t_row )
        control  = z2ui5_cl_utk_layo_manager=>m_table
        handle01 = lv_app
        handle02 = `STOCK`
        t_column = VALUE #( ( fname = `ID`           hidden = abap_true )
                            ( fname = `MATERIAL`     text = `Material` width = `8rem` )
                            ( fname = `DESCRIPTION`  text = `Description` )
                            ( fname = `PLANT`        text = `Plant` width = `5rem` )
                            ( fname = `LOCATION`     text = `Storage location` width = `6rem` )
                            ( fname = `BATCH`        text = `Batch`  width = `8rem` )
                            ( fname = `SPECIAL_TEXT` text = `Special stock` width = `10rem` )
                            ( fname = `OWNER`        text = `Owner` width = `12rem` )
                            ( fname = `UNRESTRICTED` text = `Unrestricted` width = `7rem` halign = `End` )
                            ( fname = `INSPECTION`   text = `Quality` width = `7rem` halign = `End` )
                            ( fname = `BLOCKED`      text = `Blocked` width = `7rem` halign = `End` )
                            ( fname = `UNIT`         text = `Unit` width = `5rem` )
                            ( fname = `WAREHOUSE`    text = `EWM` width = `5rem` )
                            ( fname = `MOVE`         text = `Post` width = `7rem` )
                            ( fname = `ROW_TYPE`     hidden = abap_true ) ) ).

    quant_layout = z2ui5_cl_utk_layo_manager=>factory(
        data     = REF #( t_quant )
        control  = z2ui5_cl_utk_layo_manager=>m_table
        handle01 = lv_app
        handle02 = `QUANTS`
        t_column = VALUE #( ( fname = `STORAGE_TYPE`  text = `Storage type` )
                            ( fname = `BIN`           text = `Storage bin` )
                            ( fname = `HANDLING_UNIT` text = `Handling unit` )
                            ( fname = `BATCH`         text = `Batch`  )
                            ( fname = `STOCK_TYPE`    text = `Stock type` )
                            ( fname = `QUANTITY`      text = `Quantity` width = `8rem` halign = `End` )
                            ( fname = `UNIT`          text = `Unit` width = `5rem` ) ) ).

  ENDMETHOD.

  METHOD on_event.

    CASE client->get_event( ).
      WHEN `SEARCH`.
        stock_load( ).
      WHEN `MOVE`.
        " the transfer posting for the row, back here with the arrow
        DATA(ls_row) = VALUE #( t_row[ id = client->get_event_arg( ) ] OPTIONAL ).
        IF ls_row-material IS NOT INITIAL.
          client->nav_app_call( zcerp_cl_im_move_app=>factory( source_kind = source_kind
                                                               material    = ls_row-material
                                                               plant       = ls_row-plant
                                                               location    = ls_row-location
                                                               batch       = ls_row-batch ) ).
        ENDIF.
      WHEN `ROW_SELECT`.
        " a row with an EWM warehouse - the event of ui-toolkit's list
        ewm_load( client->get_event_arg( ) ).
      WHEN OTHERS.
        " the settings and the column sort of the lists
        z2ui5_cl_utk_layo_pop=>on_event_layout( client = client
                                                layout = row_layout
                                                data   = REF #( t_row ) ).
        z2ui5_cl_utk_layo_pop=>on_event_layout( client = client
                                                layout = quant_layout
                                                data   = REF #( t_quant ) ).
    ENDCASE.

  ENDMETHOD.

  METHOD source_get.

    " one source: what it reads - a system or the sample data - is said by
    " zcerp_cl_99_app_source at the start of the roundtrip
    result = NEW zcerp_cl_im_stock_source_live( ).

  ENDMETHOD.

  METHOD stock_load.

    CLEAR: t_row, t_quant, list_title, detail_title.
    has_detail = abap_false.
    strip->clear( ).

    TRY.
        source_get( )->stock_read( EXPORTING filter   = VALUE #( material = selection->range( name  = `MATERIAL`
                                                                                              upper = abap_true )
                                                                 plant    = selection->range( name  = `PLANT`
                                                                                              upper = abap_true )
                                                                 location = selection->range( name  = `LOCATION`
                                                                                              upper = abap_true )
                                                                 batch    = selection->range( name  = `BATCH`
                                                                                              upper = abap_true )
                                                                 special  = with_special
                                                                 zero     = with_zero )
                                   IMPORTING stock    = DATA(lt_stock)
                                             messages = DATA(lt_message) ).
        IF lt_message IS NOT INITIAL.
          strip->set_texts( val  = lt_message
                            type = `Error` ).
          RETURN.
        ENDIF.

        plants_check( CHANGING stock = lt_stock ).

        t_row = rows_map( lt_stock ).
        list_title = |Stock ({ lines( t_row ) })|.

      CATCH cx_root INTO DATA(lx_error).
        strip->set( val  = lx_error->get_text( )
                    type = `Error` ).
    ENDTRY.

  ENDMETHOD.

  METHOD plants_check.

    TYPES:
      BEGIN OF ty_s_plant,
        plant   TYPE string,
        allowed TYPE abap_bool,
      END OF ty_s_plant.
    DATA lt_plant  TYPE HASHED TABLE OF ty_s_plant WITH UNIQUE KEY plant.
    DATA lt_result TYPE zcerp_if_im_stock_source=>ty_t_stock.
    DATA lv_hidden TYPE i.

    " the display authorization of the material master, once per plant
    LOOP AT stock INTO DATA(ls_stock).
      ASSIGN lt_plant[ plant = ls_stock-plant ] TO FIELD-SYMBOL(<ls_plant>).
      IF sy-subrc <> 0.
        " through business-api: its mock lets the users of the sample data see every plant
        zabaputil_cl_bus_factory=>ca_user( )->check_authority( EXPORTING iv_object   = `M_MATE_WRK`
                                                                         iv_field    = `WERKS`
                                                                         iv_value    = ls_stock-plant
                                                                         iv_activity = `03`
                                                               IMPORTING ev_allowed  = DATA(lv_allowed) ).
        INSERT VALUE #( plant   = ls_stock-plant
                        allowed = lv_allowed )
               INTO TABLE lt_plant ASSIGNING <ls_plant>.
      ENDIF.
      IF <ls_plant>-allowed = abap_true.
        INSERT ls_stock INTO TABLE lt_result.
      ELSE.
        lv_hidden = lv_hidden + 1.
      ENDIF.
    ENDLOOP.

    stock = lt_result.
    IF lv_hidden > 0.
      strip->set( val  = |{ lv_hidden } row(s) from plants without display authorization are hidden.|
                  type = `Warning` ).
    ENDIF.

  ENDMETHOD.

  METHOD ewm_load.

    CLEAR: t_quant, detail_title.
    has_detail = abap_false.

    LOOP AT t_row INTO DATA(ls_row) WHERE id = id.
      EXIT.
    ENDLOOP.
    IF sy-subrc <> 0 OR ls_row-warehouse IS INITIAL.
      RETURN.
    ENDIF.

    TRY.
        source_get( )->ewm_read( EXPORTING warehouse = ls_row-warehouse
                                           material  = ls_row-material
                                           batch     = ls_row-batch
                                 IMPORTING quants    = DATA(lt_quant)
                                           messages  = DATA(lt_message) ).
        IF lt_message IS NOT INITIAL.
          strip->set_texts( val  = lt_message
                            type = `Error` ).
          RETURN.
        ENDIF.

        LOOP AT lt_quant INTO DATA(ls_quant).
          INSERT VALUE #( storage_type  = ls_quant-storage_type
                          bin           = ls_quant-bin
                          handling_unit = ls_quant-handling_unit
                          batch         = ls_quant-batch
                          stock_type    = ls_quant-stock_type
                          quantity      = zabaputil_cl_util_util_context=>conv_number_to_string_short( val = ls_quant-quantity zero_as_blank = abap_false )
                          unit          = ls_quant-unit ) INTO TABLE t_quant.
        ENDLOOP.
        detail_title = |{ ls_row-material } in EWM warehouse { ls_row-warehouse } ({ lines( t_quant ) })|.
        has_detail = abap_true.

      CATCH cx_root INTO DATA(lx_error).
        strip->set( val  = lx_error->get_text( )
                    type = `Error` ).
    ENDTRY.

  ENDMETHOD.

  METHOD rows_map.

    LOOP AT stock INTO DATA(ls_stock).
      DATA(ls_row) = VALUE ty_s_row(
          id           = |{ sy-tabix }|
          material     = ls_stock-material
          description  = ls_stock-description
          plant        = ls_stock-plant
          location     = ls_stock-location
          batch        = ls_stock-batch
          special_text = special_text( ls_stock-special )
          unrestricted = zabaputil_cl_util_util_context=>conv_number_to_string_short( val = ls_stock-unrestricted zero_as_blank = abap_false )
          inspection   = zabaputil_cl_util_util_context=>conv_number_to_string_short( val = ls_stock-inspection zero_as_blank = abap_true )
          blocked      = zabaputil_cl_util_util_context=>conv_number_to_string_short( val = ls_stock-blocked zero_as_blank = abap_true )
          unit         = ls_stock-unit
          warehouse    = ls_stock-warehouse
          row_type     = COND #( WHEN ls_stock-warehouse IS NOT INITIAL THEN `Navigation` ELSE `Inactive` ) ).
      IF ls_stock-special IS INITIAL.
        ls_row-move = VALUE #( text        = `Transfer posting`
                               press       = `MOVE`
                               press_value = ls_row-id ).
      ENDIF.

      " whose special stock it is
      IF ls_stock-sales_order IS NOT INITIAL.
        ls_row-owner = |Sales order { ls_stock-sales_order } / { ls_stock-sales_item }|.
      ELSEIF ls_stock-wbs_element IS NOT INITIAL.
        ls_row-owner = |PSP-Element { ls_stock-wbs_element }|.
      ELSEIF ls_stock-vendor IS NOT INITIAL.
        ls_row-owner = |Supplier { ls_stock-vendor }|.
      ELSEIF ls_stock-customer IS NOT INITIAL.
        ls_row-owner = |Customer { ls_stock-customer }|.
      ENDIF.

      INSERT ls_row INTO TABLE result.
    ENDLOOP.

  ENDMETHOD.

  METHOD special_text.

    DATA(lv_special) = to_upper( condense( CONV string( special ) ) ).

    CASE lv_special.
      WHEN ``.
        result = ``.
      WHEN `E`.
        result = `Sales order stock`.
      WHEN `Q`.
        result = `Project stock`.
      WHEN `K`.
        result = `Supplier consignment`.
      WHEN `O`.
        result = `Stock provided to supplier`.
      WHEN `W`.
        result = `Customer consignment`.
      WHEN `V`.
        result = `Returnable packaging with customer`.
      WHEN OTHERS.
        result = |Special stock { lv_special }|.
    ENDCASE.

  ENDMETHOD.

ENDCLASS.
