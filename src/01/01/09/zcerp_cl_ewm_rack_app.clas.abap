"! <p class="shorttext synchronized" lang="en">3D high-bay rack - the app</p>
"!
"! Start with: <em>?app_start=zcerp_cl_ewm_rack_app</em>
"! (with <em>&source=demo</em> for the sample warehouse, without a system;
"! <em>&warehouse=...</em> and <em>&storage_type=...</em> to load at once)
"!
"! A high-bay rack in 3D: the rack rows one behind the other, in each the
"! stacks (compartments) side by side and the levels one above the
"! other - every tray (shelf) a box in the colour of how full it is:
"! green empty or little, yellow half, red full, grey blocked; a legend
"! counts them. The user turns, zooms and pans the rack
"! (z2ui5_cl_cci_hall_3d) and shows one rack row alone.
"!
"! A click on a tray opens its inside: the tray from above with what
"! stands on its positions - a handling unit each, the loose stock - and
"! the free ones (z2ui5_cl_cci_floor_plan), and the table of its stock:
"! product, batch, handling unit, quantity, weight, volume and its share of
"! the tray (ui-toolkit, with layouts).
"!
"! The rack comes from a <em>zcerp_if_ewm_rack_source</em>:
"! zcerp_cl_ewm_rack_source_live, which reads through business-api. With
"! <em>source=demo</em> business-api answers with its mock - the high-bay rack
"! 0010 of the sample warehouse W100 (zcerp_cl_99_app_source, set in every
"! roundtrip). What is calculated is zcerp_cl_ewm_rack_model. The screen and
"! the code are English.
CLASS zcerp_cl_ewm_rack_app DEFINITION
  INHERITING FROM zcerp_cl_99_app
  PUBLIC
  FINAL
  CREATE PUBLIC.

  PUBLIC SECTION.

    TYPES:
      BEGIN OF ty_s_key,
        key  TYPE string,
        text TYPE string,
      END OF ty_s_key.
    TYPES ty_t_key TYPE STANDARD TABLE OF ty_s_key WITH EMPTY KEY.

    " ONLY bound data here - PUBLIC attributes are serialized every roundtrip
    DATA warehouse    TYPE string.
    DATA storage_type TYPE string.
    DATA rack_title   TYPE string.
    DATA has_rack     TYPE abap_bool.
    " the rack row shown - initial: all
    DATA aisle        TYPE string.
    DATA t_aisle      TYPE ty_t_key.
    DATA t_box        TYPE z2ui5_cl_cci_hall_3d=>ty_t_box.
    DATA t_legend     TYPE zcerp_cl_ewm_rack_model=>ty_t_legend.
    DATA kpi_trays    TYPE string.
    DATA kpi_used     TYPE string.
    DATA kpi_share    TYPE string.
    " the tray that is open
    DATA selected     TYPE string.
    DATA has_tray     TYPE abap_bool.
    DATA tray_title   TYPE string.
    DATA tray_text    TYPE string.
    DATA tray_share   TYPE string.
    DATA tray_state   TYPE string VALUE `Success`.
    DATA tray_weight  TYPE string.
    DATA tray_volume  TYPE string.
    DATA tray_units   TYPE string.
    DATA tray_block   TYPE string.
    DATA has_block    TYPE abap_bool.
    DATA t_item       TYPE z2ui5_cl_cci_floor_plan=>ty_t_item.
    DATA t_area       TYPE z2ui5_cl_cci_floor_plan=>ty_t_area.
    DATA t_row        TYPE zcerp_cl_ewm_rack_model=>ty_t_row.
    DATA row_title    TYPE string.
    " the layout of the table of a tray (ui-toolkit) - users arrange and save it
    DATA row_layout   TYPE REF TO z2ui5_cl_utk_layo_manager.

    "! The key figures of the trays shown: how many, how many hold
    "! something, how full they are on average
    CLASS-METHODS kpis
      IMPORTING
        trays TYPE zcerp_if_ewm_rack_source=>ty_t_tray
        aisle TYPE string OPTIONAL
      EXPORTING
        count TYPE string
        used  TYPE string
        share TYPE string.

  PROTECTED SECTION.
    METHODS app_main REDEFINITION.
    DATA client      TYPE REF TO z2ui5_if_client.
    DATA mo_source   TYPE REF TO zcerp_if_ewm_rack_source.
    " the rack as read
    DATA mt_tray     TYPE zcerp_if_ewm_rack_source=>ty_t_tray.
    DATA mt_content  TYPE zcerp_if_ewm_rack_source=>ty_t_content.

    METHODS view_display.
    METHODS layouts_init.
    METHODS on_event.
    METHODS rack_load.
    METHODS rack_show.
    METHODS tray_open
      IMPORTING
        bin TYPE string.
    METHODS tray_close.
    METHODS source_get
      RETURNING
        VALUE(result) TYPE REF TO zcerp_if_ewm_rack_source.

  PRIVATE SECTION.
ENDCLASS.


CLASS zcerp_cl_ewm_rack_app IMPLEMENTATION.

  METHOD app_main.

    me->client = client.

    IF client->check_on_init( ).
      warehouse    = to_upper( condense( client->get_start_param( `warehouse` ) ) ).
      storage_type = to_upper( condense( client->get_start_param( `storage_type` ) ) ).
      IF warehouse IS INITIAL.
        warehouse = user_default( `/SCWM/LGN` ).
      ENDIF.
      IF storage_type IS INITIAL.
        storage_type = sample( `EWM_RACK_STORAGE_TYPE` ).
      ENDIF.
      layouts_init( ).
      IF warehouse IS NOT INITIAL AND storage_type IS NOT INITIAL.
        rack_load( ).
      ELSE.
        strip->set( `Enter the warehouse number and storage type of the high-bay rack.` ).
      ENDIF.
      view_display( ).
    ELSEIF client->check_on_navigated( ).
      " back from the layout popup of the table
      z2ui5_cl_utk_layo_pop=>take_over( client = client layout = row_layout ).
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

    DATA(box) = zcerp_cl_99_showcase=>workspace( page = page app = `ZCERP_CL_EWM_RACK_APP`
        title = `3D high-bay rack` ).

    " what to show: warehouse, storage type, one rack row or all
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
                )->a( n = `width`  v = `6rem`
                )->a( n = `submit` v = client->_event( `LOAD` )
        )->end(

        )->ele( `VBox`
            )->a( n = `class` v = `sapUiSmallMarginEnd`
            )->tag( `Label`
                )->a( n = `text`     v = `Storage type`
                )->a( n = `labelFor` v = `storage_type`
            )->tag( `Input`
                )->a( n = `id`     v = `storage_type`
                )->a( n = `value`  v = client->_bind( storage_type )
                )->a( n = `width`  v = `6rem`
                )->a( n = `submit` v = client->_event( `LOAD` )
        )->end(

        )->tag( `Button`
            )->a( n = `text`  v = `Load`
            )->a( n = `icon`  v = `sap-icon://refresh`
            )->a( n = `type`  v = `Emphasized`
            )->a( n = `class` v = `sapUiSmallMarginEnd`
            )->a( n = `press` v = client->_event( `LOAD` )

        )->ele( `VBox`
            )->a( n = `visible` v = client->_bind( has_rack )
            )->tag( `Label`
                )->a( n = `text`     v = `Rack row`
                )->a( n = `labelFor` v = `aisle`
            )->ele( `Select`
                )->a( n = `id`          v = `aisle`
                )->a( n = `selectedKey` v = client->_bind( aisle )
                )->a( n = `items`       v = client->_bind( t_aisle )
                )->a( n = `change`      v = client->_event( `AISLE` )
                )->tag( `core:Item`
                    )->a( n = `key`  v = `{KEY}`
                    )->a( n = `text` v = `{TEXT}` ).

    strip->set_output( client      = client
                       view        = box
                       style_class = `sapUiSmallMarginTop` ).

    DATA(rack) = box->ele( `VBox`
        )->a( n = `visible` v = client->_bind( has_rack )
        )->a( n = `class`   v = `sapUiSmallMarginTop` ).

    " the key figures and the legend: a coloured dot and how many trays
    rack->ele( `HBox`
        )->a( n = `wrap`       v = `Wrap`
        )->a( n = `alignItems` v = `Center`
        )->tag( `Title`
            )->a( n = `text`  v = client->_bind( rack_title )
            )->a( n = `level` v = `H3`
            )->a( n = `class` v = `sapUiMediumMarginEnd`
        )->tag( `ObjectStatus`
            )->a( n = `title` v = `Shelves`
            )->a( n = `text`  v = client->_bind( kpi_trays )
            )->a( n = `class` v = `sapUiSmallMarginEnd`
        )->tag( `ObjectStatus`
            )->a( n = `title` v = `Occupied`
            )->a( n = `text`  v = client->_bind( kpi_used )
            )->a( n = `class` v = `sapUiSmallMarginEnd`
        )->tag( `ObjectStatus`
            )->a( n = `title` v = `Average fill level`
            )->a( n = `text`  v = client->_bind( kpi_share )
            )->a( n = `class` v = `sapUiSmallMarginEnd` ).

    rack->ele( `HBox`
        )->a( n = `wrap`  v = `Wrap`
        )->a( n = `items` v = client->_bind( t_legend )
        )->a( n = `class` v = `sapUiTinyMarginTopBottom`
        )->ele( `HBox`
            )->a( n = `alignItems` v = `Center`
            )->a( n = `class`      v = `sapUiSmallMarginEnd`
            )->tag( `core:Icon`
                )->a( n = `src`   v = `sap-icon://color-fill`
                )->a( n = `color` v = `{COLOR}`
                )->a( n = `class` v = `sapUiTinyMarginEnd`
            )->tag( `Text`
                )->a( n = `text` v = `{TEXT}: {COUNT}` ).

    z2ui5_cl_cci_hall_3d=>render(
        view        = rack
        boxes       = client->_bind( t_box )
        selectedkey = client->_bind( selected )
        height      = `34rem`
        boxpress    = client->_event( val = `TRAY`
                                      arg = `${$parameters>/key}` ) ).

    rack->tag( `Text`
        )->a( n = `text`  v = `Dragging turns the rack, the wheel zooms, the right mouse button pans. A click on a shelf shows what lies on it.`
        )->a( n = `class` v = `sapUiTinyMarginTop` ).

    " the inside of the tray that is open
    DATA(tray) = box->ele( `Panel`
        )->a( n = `visible` v = client->_bind( has_tray )
        )->a( n = `class`   v = `sapUiSmallMarginTop`
        )->ele( `headerToolbar`
            )->ele( `Toolbar`
                )->tag( `Title`
                    )->a( n = `text` v = client->_bind( tray_title )
                )->tag( `ToolbarSpacer`
                )->tag( `Button`
                    )->a( n = `text`  v = `Close`
                    )->a( n = `icon`  v = `sap-icon://decline`
                    )->a( n = `press` v = client->_event( `TRAY_CLOSE` )
            )->end(
        )->end( ).

    tray->ele( `HBox`
        )->a( n = `wrap`       v = `Wrap`
        )->a( n = `alignItems` v = `Center`
        )->tag( `Text`
            )->a( n = `text`  v = client->_bind( tray_text )
            )->a( n = `class` v = `sapUiMediumMarginEnd`
        )->tag( `ObjectStatus`
            )->a( n = `title` v = `Fill level`
            )->a( n = `text`  v = client->_bind( tray_share )
            )->a( n = `state` v = client->_bind( tray_state )
            )->a( n = `class` v = `sapUiSmallMarginEnd`
        )->tag( `ObjectStatus`
            )->a( n = `title` v = `Weight`
            )->a( n = `text`  v = client->_bind( tray_weight )
            )->a( n = `class` v = `sapUiSmallMarginEnd`
        )->tag( `ObjectStatus`
            )->a( n = `title` v = `Volume`
            )->a( n = `text`  v = client->_bind( tray_volume )
            )->a( n = `class` v = `sapUiSmallMarginEnd`
        )->tag( `ObjectStatus`
            )->a( n = `title` v = `Handling Units`
            )->a( n = `text`  v = client->_bind( tray_units )
            )->a( n = `class` v = `sapUiSmallMarginEnd`
        )->tag( `ObjectStatus`
            )->a( n = `text`    v = client->_bind( tray_block )
            )->a( n = `icon`    v = `sap-icon://locked`
            )->a( n = `state`   v = `Error`
            )->a( n = `visible` v = client->_bind( has_block ) ).

    z2ui5_cl_cci_floor_plan=>render(
        view          = tray->ele( `VBox` )->a( n = `class` v = `sapUiSmallMarginTop` )
        items         = client->_bind( t_item )
        areas         = client->_bind( t_area )
        selectionmode = z2ui5_cl_cci_floor_plan=>cs_selection_mode-none
        zoomable      = `false`
        height        = `14rem` ).

    z2ui5_cl_utk_layo_builder=>xml_build_table(
        i_data         = REF #( t_row )
        i_no_data_text = `The shelf is empty`
        i_xml          = tray->ele( `VBox` )->a( n = `class` v = `sapUiSmallMarginTop` )
        i_client       = client
        i_layout       = row_layout
        i_headertext   = client->_bind( row_title )
        i_col_sort     = abap_true ).

    client->view_display( view->stringify( ) ).

  ENDMETHOD.

  METHOD layouts_init.

    row_layout = z2ui5_cl_utk_layo_manager=>factory(
        data     = REF #( t_row )
        control  = z2ui5_cl_utk_layo_manager=>m_table
        handle01 = zabaputil_cl_util_util_context=>rtti_get_classname_by_ref( me )
        handle02 = `TRAY`
        t_column = VALUE #( ( fname = `POSITION`      text = `Position` width = `5rem` )
                            ( fname = `HANDLING_UNIT` text = `Handling Unit` width = `11rem` )
                            ( fname = `PRODUCT`       text = `Product` width = `8rem` )
                            ( fname = `DESCRIPTION`   text = `Description` )
                            ( fname = `BATCH`         text = `Batch` width = `7rem` )
                            ( fname = `STOCK_TYPE`    text = `Stock type` width = `10rem` )
                            ( fname = `QUANTITY`      text = `Quantity` width = `7rem` halign = `End` )
                            ( fname = `WEIGHT`        text = `Weight` width = `7rem` halign = `End` )
                            ( fname = `VOLUME`        text = `Volume` width = `7rem` halign = `End` )
                            ( fname = `SHARE`         text = `Share of shelf` width = `8rem` halign = `End` ) ) ).

  ENDMETHOD.

  METHOD on_event.

    CASE client->get_event( ).
      WHEN `LOAD`.
        warehouse    = to_upper( condense( warehouse ) ).
        storage_type = to_upper( condense( storage_type ) ).
        rack_load( ).
      WHEN `AISLE`.
        tray_close( ).
        rack_show( ).
      WHEN `TRAY`.
        tray_open( client->get_event_arg( ) ).
      WHEN `TRAY_CLOSE`.
        tray_close( ).
      WHEN OTHERS.
        " the settings and the column sort of the table
        z2ui5_cl_utk_layo_pop=>on_event_layout( client = client
                                                layout = row_layout
                                                data   = REF #( t_row ) ).
    ENDCASE.

  ENDMETHOD.

  METHOD rack_load.

    CLEAR: mt_tray, mt_content, aisle, t_aisle, rack_title, has_rack.
    tray_close( ).

    IF warehouse IS INITIAL OR storage_type IS INITIAL.
      strip->set( val  = `Enter the warehouse number and storage type.`
                  type = `Warning` ).
      rack_show( ).
      RETURN.
    ENDIF.

    source_get( )->rack_read( EXPORTING warehouse    = warehouse
                                        storage_type = storage_type
                              IMPORTING title        = DATA(lv_title)
                                        trays        = mt_tray
                                        contents     = mt_content
                                        messages     = DATA(lt_message) ).
    IF mt_tray IS INITIAL.
      strip->set( val  = COND string( WHEN lt_message IS INITIAL THEN |Storage type { storage_type } has no shelves.|
                                      ELSE concat_lines_of( table = lt_message sep = ` ` ) )
                  type = `Error` ).
      rack_show( ).
      RETURN.
    ENDIF.

    rack_title = condense( |Warehouse { warehouse }, storage type { storage_type } { lv_title }| ).
    has_rack   = abap_true.
    t_aisle = VALUE #( ( key = `` text = `All` ) ).
    LOOP AT zcerp_cl_ewm_rack_model=>aisles( mt_tray ) INTO DATA(lv_aisle).
      INSERT VALUE #( key  = lv_aisle
                      text = |Rack row { lv_aisle }| ) INTO TABLE t_aisle.
    ENDLOOP.
    strip->set( `A click on a shelf shows what lies on it.` ).
    rack_show( ).

  ENDMETHOD.

  METHOD rack_show.

    t_box    = zcerp_cl_ewm_rack_model=>boxes( trays = mt_tray
                                               aisle = aisle ).
    t_legend = zcerp_cl_ewm_rack_model=>legend( trays = mt_tray
                                                aisle = aisle ).
    kpis( EXPORTING trays = mt_tray
                    aisle = aisle
          IMPORTING count = kpi_trays
                    used  = kpi_used
                    share = kpi_share ).

  ENDMETHOD.

  METHOD kpis.

    DATA lv_count TYPE i.
    DATA lv_used  TYPE i.
    DATA lv_sum   TYPE zcerp_cl_ewm_rack_model=>ty_share.

    CLEAR: count, used, share.

    LOOP AT trays INTO DATA(ls_tray).
      IF aisle IS NOT INITIAL AND ls_tray-aisle <> aisle.
        CONTINUE.
      ENDIF.
      lv_count = lv_count + 1.
      IF ls_tray-units > 0 OR ls_tray-weight > 0 OR ls_tray-volume > 0.
        lv_used = lv_used + 1.
      ENDIF.
      lv_sum = lv_sum + zcerp_cl_ewm_rack_model=>share_of( ls_tray ).
    ENDLOOP.

    count = |{ lv_count }|.
    used  = |{ lv_used }|.
    IF lv_count > 0.
      share = zcerp_cl_ewm_rack_model=>percent_text( CONV #( lv_sum / lv_count ) ).
    ENDIF.

  ENDMETHOD.

  METHOD tray_open.

    READ TABLE mt_tray INTO DATA(ls_tray) WITH KEY bin = bin.
    IF sy-subrc <> 0.
      tray_close( ).
      RETURN.
    ENDIF.

    DATA(lt_carrier) = zcerp_cl_ewm_rack_model=>carriers( tray     = ls_tray
                                                          contents = mt_content ).
    DATA(lv_band)    = zcerp_cl_ewm_rack_model=>band_of( ls_tray ).
    DATA(lv_share)   = zcerp_cl_ewm_rack_model=>share_of( ls_tray ).

    selected    = ls_tray-bin.
    has_tray    = abap_true.
    tray_title  = |Shelf { ls_tray-bin }|.
    tray_text   = |Rack row { ls_tray-aisle }, compartment { ls_tray-stack }, level { ls_tray-level }|.
    tray_share  = zcerp_cl_ewm_rack_model=>percent_text( lv_share ).
    tray_state  = COND #( WHEN lv_band = zcerp_cl_ewm_rack_model=>cs_band-blocked THEN `None`
                          ELSE zcerp_cl_ewm_rack_model=>state_of_band( lv_band ) ).
    tray_weight = |{ zcerp_cl_ewm_rack_model=>amount_text( amount = ls_tray-weight
                                                         unit   = ls_tray-weight_unit ) } of {
                     zcerp_cl_ewm_rack_model=>amount_text( amount = ls_tray-max_weight
                                                         unit   = ls_tray-weight_unit ) }|.
    tray_volume = |{ zcerp_cl_ewm_rack_model=>amount_text( amount = ls_tray-volume
                                                         unit   = ls_tray-volume_unit ) } of {
                     zcerp_cl_ewm_rack_model=>amount_text( amount = ls_tray-max_volume
                                                         unit   = ls_tray-volume_unit ) }|.
    IF ls_tray-max_weight IS INITIAL.
      tray_weight = zcerp_cl_ewm_rack_model=>amount_text( amount = ls_tray-weight
                                                          unit   = ls_tray-weight_unit ).
    ENDIF.
    IF ls_tray-max_volume IS INITIAL.
      tray_volume = zcerp_cl_ewm_rack_model=>amount_text( amount = ls_tray-volume
                                                          unit   = ls_tray-volume_unit ).
    ENDIF.
    tray_units  = COND #( WHEN ls_tray-max_units > 0 THEN |{ ls_tray-units } of { ls_tray-max_units }|
                          ELSE |{ ls_tray-units }| ).
    tray_block  = zcerp_cl_ewm_rack_model=>block_text( ls_tray ).
    has_block   = xsdbool( tray_block IS NOT INITIAL ).

    t_item = zcerp_cl_ewm_rack_model=>plan_items( tray     = ls_tray
                                                  carriers = lt_carrier ).
    t_area = zcerp_cl_ewm_rack_model=>plan_areas( ls_tray ).
    t_row  = zcerp_cl_ewm_rack_model=>rows( tray     = ls_tray
                                            contents = mt_content
                                            carriers = lt_carrier ).
    row_title = |Stock on { ls_tray-bin } ({ lines( t_row ) })|.

  ENDMETHOD.

  METHOD tray_close.

    CLEAR: selected, has_tray, tray_title, tray_text, tray_share, tray_weight, tray_volume, tray_units,
           tray_block, has_block, t_item, t_area, t_row, row_title.
    " an ObjectStatus must never be bound to an empty state
    tray_state = `None`.

  ENDMETHOD.

  METHOD source_get.

    " one source: what it reads - a system or the sample data - is said by
    " zcerp_cl_99_app_source at the start of the roundtrip
    IF mo_source IS NOT BOUND.
      mo_source = NEW zcerp_cl_ewm_rack_source_live( ).
    ENDIF.
    result = mo_source.

  ENDMETHOD.

ENDCLASS.
