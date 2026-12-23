"! <p class="shorttext synchronized" lang="en">Batch assignment - the app</p>
"!
"! Start with: <em>?app_start=zcerp_cl_pp_bat_app</em>
"! (with <em>&source=demo</em> for the sample orders, without a system, and
"! <em>&order=...</em> to open an order at once)
"!
"! The batches of the components of a production order, chosen before the
"! material is staged: the components with their requirement, and per
"! component the batches in its storage location with their stock - in a
"! grid like a spreadsheet (<em>z2ui5_cl_cci_data_grid</em>), grouped by
"! component, the assigned quantity summed up under every group. The
"! planner types or pastes the quantity per batch; the components above say
"! at once whether the batches cover the requirement. "Save" posts every
"! changed component whose batches add up to its requirement: the first
"! batch on the component, every further batch as a component of its own
"! (batch split). A component that is withdrawn in part keeps its batch.
"! The screen and the code are English.
"!
"! Reads and posts through a <em>zcerp_if_pp_bat_source</em>:
"! zcerp_cl_pp_bat_source_live, through business-api. With
"! <em>source=demo</em> business-api answers with its mock - the sample
"! orders of plant 1000 (zcerp_cl_99_app, the common entry, in every roundtrip).
CLASS zcerp_cl_pp_bat_app DEFINITION
  INHERITING FROM zcerp_cl_99_app
  PUBLIC
  FINAL
  CREATE PUBLIC.

  PUBLIC SECTION.

    TYPES ty_quantity TYPE zcerp_if_pp_bat_source=>ty_quantity.
    TYPES:
      " a line of the grid: a batch of a component
      BEGIN OF ty_s_cell,
        item             TYPE string,
        component        TYPE string,
        batch            TYPE string,
        storage_location TYPE string,
        unrestricted     TYPE ty_quantity,
        quality          TYPE ty_quantity,
        assigned         TYPE ty_quantity,
      END OF ty_s_cell.
    TYPES ty_t_cell TYPE STANDARD TABLE OF ty_s_cell WITH EMPTY KEY.
    TYPES:
      " a component as the table above the grid shows it
      BEGIN OF ty_s_row,
        item        TYPE string,
        material    TYPE string,
        description TYPE string,
        required    TYPE string,
        assigned    TYPE string,
        status      TYPE string,
        " Success, Warning, Error or None - never empty
        state       TYPE string,
      END OF ty_s_row.
    TYPES ty_t_row TYPE STANDARD TABLE OF ty_s_row WITH EMPTY KEY.

    " ONLY bound data here - PUBLIC attributes are serialized every roundtrip
    DATA scan        TYPE string.
    DATA has_order   TYPE abap_bool.
    DATA order_title TYPE string.
    DATA order_text  TYPE string.
    DATA t_row       TYPE ty_t_row.
    DATA t_column    TYPE z2ui5_cl_cci_data_grid=>ty_t_column.
    DATA t_cell      TYPE ty_t_cell.
    DATA t_change    TYPE z2ui5_cl_cci_data_grid=>ty_t_change.
    DATA has_grid    TYPE abap_bool.
    DATA grid_info   TYPE string.
    DATA can_save    TYPE abap_bool.

    "! The lines of the grid: per component the batches of its material in
    "! its storage location with free stock, and its own batch in any case;
    "! the quantity of its own batch is assigned
    CLASS-METHODS cells_build
      IMPORTING
        components    TYPE zcerp_if_pp_bat_source=>ty_t_component
        batches       TYPE zcerp_if_pp_bat_source=>ty_t_batch
      RETURNING
        VALUE(result) TYPE ty_t_cell.

    "! The batches assigned to a component in the grid
    CLASS-METHODS splits_get
      IMPORTING
        item          TYPE string
        cells         TYPE ty_t_cell
      RETURNING
        VALUE(result) TYPE zcerp_if_pp_bat_source=>ty_t_split.

    "! The components with what the grid assigns against their requirement
    CLASS-METHODS rows_map
      IMPORTING
        components    TYPE zcerp_if_pp_bat_source=>ty_t_component
        cells         TYPE ty_t_cell
      RETURNING
        VALUE(result) TYPE ty_t_row.

    "! The grid assigns something else to a component than the system has
    CLASS-METHODS is_changed
      IMPORTING
        component     TYPE zcerp_if_pp_bat_source=>ty_s_component
        cells         TYPE ty_t_cell
      RETURNING
        VALUE(result) TYPE abap_bool.

  PROTECTED SECTION.
    METHODS app_main REDEFINITION.
    DATA client      TYPE REF TO z2ui5_if_client.
    " the source, kept over the roundtrips
    DATA source      TYPE REF TO zcerp_if_pp_bat_source.
    " the order loaded and its components
    DATA order       TYPE string.
    DATA components  TYPE zcerp_if_pp_bat_source=>ty_t_component.

    METHODS view_display.
    METHODS on_event.
    METHODS order_load.
    METHODS assignment_save.
    METHODS columns_build.
    METHODS source_get
      RETURNING
        VALUE(result) TYPE REF TO zcerp_if_pp_bat_source.

  PRIVATE SECTION.
    "! A quantity with its unit, with a decimal comma
    CLASS-METHODS quan
      IMPORTING
        val           TYPE ty_quantity
        unit          TYPE string
      RETURNING
        VALUE(result) TYPE string.
ENDCLASS.


CLASS zcerp_cl_pp_bat_app IMPLEMENTATION.

  METHOD app_main.

    me->client = client.

    IF client->check_on_init( ).
      scan = client->get_start_param( `order` ).
      IF scan IS INITIAL.
        scan = sample( `PP_ORDER_COMPONENTS` ).
      ENDIF.
      columns_build( ).
      IF scan IS NOT INITIAL.
        order_load( ).
      ELSE.
        strip->set( `Please enter a production order.` ).
      ENDIF.
      view_display( ).
    ELSEIF client->check_on_navigated( ).
      " back from a popup or a restored state: the same screen again
      view_display( ).
    ELSEIF client->check_on_event( ).
      on_event( ).
    ENDIF.

  ENDMETHOD.

  METHOD columns_build.

    t_column = VALUE #(
      ( field = `BATCH`            title = `Batch`             width = `10rem` )
      ( field = `STORAGE_LOCATION` title = `Stor. loc.`           width = `6rem` )
      ( field = `UNRESTRICTED`     title = `Unrestricted`    width = `9rem`
        type = z2ui5_cl_cci_data_grid=>cs_type-number decimals = 3 )
      ( field = `QUALITY`          title = `In inspection`         width = `8rem`
        type = z2ui5_cl_cci_data_grid=>cs_type-number decimals = 3 )
      ( field = `ASSIGNED`         title = `Assigned`         width = `9rem`
        type = z2ui5_cl_cci_data_grid=>cs_type-number decimals = 3 editable = abap_true
        calc = z2ui5_cl_cci_data_grid=>cs_calc-sum ) ).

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

    DATA(box) = zcerp_cl_99_showcase=>workspace( page = page app = `ZCERP_CL_PP_BAT_APP`
        title = `Batch assignment` ).

    box->ele( `HBox`
        )->a( n = `alignItems` v = `End`
        )->a( n = `wrap`       v = `Wrap`

        )->ele( `VBox`
            )->a( n = `class` v = `sapUiSmallMarginEnd`
            )->tag( `Label`
                )->a( n = `text`     v = `Production order`
                )->a( n = `labelFor` v = `scan`
            )->tag( `Input`
                )->a( n = `id`          v = `scan`
                )->a( n = `value`       v = client->_bind( scan )
                )->a( n = `placeholder` v = `Order`
                )->a( n = `width`       v = `14rem`
                )->a( n = `submit`      v = client->_event( `ORDER` )
        )->end(

        )->tag( `Button`
            )->a( n = `text`  v = `Load`
            )->a( n = `icon`  v = `sap-icon://search`
            )->a( n = `press` v = client->_event( `ORDER` )
            )->a( n = `class` v = `sapUiSmallMarginEnd`
        )->tag( `Button`
            )->a( n = `text`    v = `Save`
            )->a( n = `icon`    v = `sap-icon://save`
            )->a( n = `type`    v = `Emphasized`
            )->a( n = `enabled` v = client->_bind( can_save )
            )->a( n = `press`   v = client->_event( `SAVE` ) ).

    strip->set_output( client      = client
                       view        = box
                       style_class = `sapUiSmallMarginTop` ).

    DATA(detail) = box->ele( `VBox`
        )->a( n = `visible` v = client->_bind( has_order )
        )->a( n = `class`   v = `sapUiSmallMarginTop` ).

    detail->tag( `Title`
        )->a( n = `text`  v = client->_bind( order_title )
        )->a( n = `level` v = `H3` ).
    detail->tag( `Text`
        )->a( n = `text` v = client->_bind( order_text ) ).

    detail->ele( `Table`
        )->a( n = `items` v = client->_bind( t_row )
        )->a( n = `class` v = `sapUiSmallMarginTop`
        )->ele( `columns`
            )->ele( `Column`
                )->tag( `Text`
                    )->a( n = `text` v = `Component`
            )->end(
            )->ele( `Column`
                )->tag( `Text`
                    )->a( n = `text` v = `Requirement`
            )->end(
            )->ele( `Column`
                )->tag( `Text`
                    )->a( n = `text` v = `Assigned`
            )->end(
            )->ele( `Column`
                )->tag( `Text`
                    )->a( n = `text` v = `Status`
            )->end(
        )->end(
        )->ele( `items`
            )->ele( `ColumnListItem`
                )->ele( `cells`
                    )->tag( `ObjectIdentifier`
                        )->a( n = `title` v = `{MATERIAL}`
                        )->a( n = `text`  v = `{DESCRIPTION}`
                    )->tag( `Text`
                        )->a( n = `text` v = `{REQUIRED}`
                    )->tag( `Text`
                        )->a( n = `text` v = `{ASSIGNED}`
                    )->tag( `ObjectStatus`
                        )->a( n = `text`  v = `{STATUS}`
                        )->a( n = `state` v = `{STATE}` ).

    DATA(grid) = detail->ele( `VBox`
        )->a( n = `visible` v = client->_bind( has_grid )
        )->a( n = `class`   v = `sapUiSmallMarginTop` ).

    grid->tag( `Text`
        )->a( n = `text`  v = client->_bind( grid_info )
        )->a( n = `class` v = `sapUiTinyMarginBottom` ).

    z2ui5_cl_cci_data_grid=>render(
        view     = grid
        columns  = client->_bind( t_column )
        rows     = client->_bind( t_cell )
        changes  = client->_bind( t_change )
        groupby  = `COMPONENT`
        language = `en`
        height   = `auto`
        change   = client->_event( `GRID_CHANGE` ) ).

    client->view_display( view->stringify( ) ).

  ENDMETHOD.

  METHOD on_event.

    CASE client->get_event( ).
      WHEN `ORDER`.
        order_load( ).
        view_display( ).
        RETURN.
      WHEN `GRID_CHANGE`.
        " t_cell holds the new quantities already
        t_row = rows_map( components = components
                          cells      = t_cell ).
        strip->set( `Not saved yet.` ).
      WHEN `SAVE`.
        assignment_save( ).
        RETURN.
    ENDCASE.

  ENDMETHOD.

  METHOD source_get.

    " one source: what it reads - a system or the sample data - is said by
    " zcerp_cl_99_app_source at the start of the roundtrip
    IF source IS NOT BOUND.
      source = NEW zcerp_cl_pp_bat_source_live( ).
    ENDIF.
    result = source.

  ENDMETHOD.

  METHOD order_load.

    DATA lt_material TYPE string_table.

    CLEAR: order, components, has_order, has_grid, can_save, order_title, order_text, t_row, t_cell, t_change, grid_info.
    strip->clear( ).

    TRY.
        source_get( )->order_read( EXPORTING order      = condense( scan )
                                   IMPORTING header     = DATA(ls_header)
                                             components = components
                                             messages   = DATA(lt_message) ).
        IF lt_message IS INITIAL.
          LOOP AT components INTO DATA(ls_component).
            IF NOT line_exists( lt_material[ table_line = ls_component-material ] ).
              INSERT ls_component-material INTO TABLE lt_material.
            ENDIF.
          ENDLOOP.
          source_get( )->batches_read( EXPORTING plant     = ls_header-plant
                                                 materials = lt_material
                                       IMPORTING batches   = DATA(lt_batch)
                                                 messages  = lt_message ).
        ENDIF.
      CATCH cx_root INTO DATA(lx_error).
        INSERT lx_error->get_text( ) INTO TABLE lt_message.
    ENDTRY.
    IF lt_message IS NOT INITIAL.
      CLEAR components.
      strip->set_texts( val  = lt_message
                        type = `Error` ).
      RETURN.
    ENDIF.

    order       = ls_header-order.
    scan        = order.
    has_order   = abap_true.
    order_title = |Order { ls_header-order }: { ls_header-material }|.
    order_text  = |Plant { ls_header-plant }, { quan( val  = ls_header-quantity
                                                     unit = ls_header-unit ) }, { lines( components ) } components|.
    t_cell   = cells_build( components = components
                            batches    = lt_batch ).
    t_row    = rows_map( components = components
                         cells      = t_cell ).
    has_grid = xsdbool( t_cell IS NOT INITIAL ).
    can_save = xsdbool( has_grid = abap_true AND ls_header-completed = abap_false ).
    grid_info = `Enter the quantity per batch or paste it from spreadsheet - the total per component is below its group.`.
    IF ls_header-completed = abap_true.
      strip->set( val  = `The order is technically completed - the batches no longer change.`
                  type = `Warning` ).
    ELSEIF has_grid = abap_false.
      strip->set( `No component of the order has batches in stock.` ).
    ENDIF.

  ENDMETHOD.

  METHOD assignment_save.

    DATA lt_text   TYPE string_table.
    DATA lv_posted TYPE i.
    DATA lv_error  TYPE abap_bool.

    LOOP AT components INTO DATA(ls_component).
      IF is_changed( component = ls_component
                     cells     = t_cell ) = abap_false.
        CONTINUE.
      ENDIF.
      IF ls_component-changeable = abap_false.
        lv_error = abap_true.
        INSERT |{ ls_component-material }: already withdrawn - the batch stays.| INTO TABLE lt_text.
        CONTINUE.
      ENDIF.
      DATA(lt_split) = splits_get( item  = ls_component-item
                                   cells = t_cell ).
      DATA(lv_sum) = CONV ty_quantity( 0 ).
      LOOP AT lt_split INTO DATA(ls_split).
        lv_sum = lv_sum + ls_split-quantity.
      ENDLOOP.
      IF lv_sum <> ls_component-quantity.
        lv_error = abap_true.
        INSERT |{ ls_component-material }: { quan( val  = lv_sum
                                                   unit = ls_component-unit ) } assigned, requirement { quan( val  = ls_component-quantity
                                                                                                          unit = ls_component-unit ) } - not saved.|
               INTO TABLE lt_text.
        CONTINUE.
      ENDIF.
      TRY.
          source_get( )->batches_assign( EXPORTING order     = order
                                                   component = ls_component
                                                   splits    = lt_split
                                         IMPORTING messages  = DATA(lt_message)
                                                   is_error  = DATA(lv_failed) ).
        CATCH cx_root INTO DATA(lx_error).
          lv_failed = abap_true.
          lt_message = VALUE #( ( lx_error->get_text( ) ) ).
      ENDTRY.
      IF lv_failed = abap_true.
        lv_error = abap_true.
        INSERT LINES OF lt_message INTO TABLE lt_text.
      ELSE.
        lv_posted = lv_posted + 1.
      ENDIF.
    ENDLOOP.

    " what the system has now
    scan = order.
    order_load( ).
    IF lv_posted = 0 AND lv_error = abap_false.
      strip->set( `Nothing changed.` ).
    ELSEIF lv_error = abap_true.
      INSERT |{ lv_posted } components saved.| INTO lt_text INDEX 1.
      strip->set_texts( val  = lt_text
                        type = `Error` ).
    ELSE.
      strip->set( val  = |Batches of { lv_posted } components saved.|
                  type = `Success` ).
    ENDIF.
    view_display( ).

  ENDMETHOD.

  METHOD quan.

    result = |{ zabaputil_cl_util_util_context=>conv_number_to_string_short( val ) } { unit }|.

  ENDMETHOD.

  METHOD cells_build.

    LOOP AT components INTO DATA(ls_component).
      DATA(lv_group) = |{ ls_component-position } { ls_component-material } { ls_component-description } - | &&
                       |Requirement { quan( val  = ls_component-quantity
                                       unit = ls_component-unit ) }|.
      IF ls_component-changeable = abap_false.
        lv_group = |{ lv_group } (withdrawn)|.
      ENDIF.
      DATA(lv_own) = abap_false.
      LOOP AT batches INTO DATA(ls_batch) WHERE material = ls_component-material
                                            AND storage_location = ls_component-storage_location.
        IF ls_batch-unrestricted <= 0 AND ls_batch-batch <> ls_component-batch.
          CONTINUE.
        ENDIF.
        INSERT VALUE #( item             = ls_component-item
                        component        = lv_group
                        batch            = ls_batch-batch
                        storage_location = ls_batch-storage_location
                        unrestricted     = ls_batch-unrestricted
                        quality          = ls_batch-quality
                        assigned         = COND #( WHEN ls_batch-batch = ls_component-batch THEN ls_component-quantity ) )
               INTO TABLE result.
        IF ls_batch-batch = ls_component-batch.
          lv_own = abap_true.
        ENDIF.
      ENDLOOP.
      " the batch of the component without stock left
      IF lv_own = abap_false AND ls_component-batch IS NOT INITIAL.
        INSERT VALUE #( item             = ls_component-item
                        component        = lv_group
                        batch            = ls_component-batch
                        storage_location = ls_component-storage_location
                        assigned         = ls_component-quantity ) INTO TABLE result.
      ENDIF.
    ENDLOOP.

  ENDMETHOD.

  METHOD splits_get.

    LOOP AT cells INTO DATA(ls_cell) WHERE item = item AND assigned > 0.
      INSERT VALUE #( batch    = ls_cell-batch
                      quantity = ls_cell-assigned ) INTO TABLE result.
    ENDLOOP.

  ENDMETHOD.

  METHOD is_changed.

    DATA(lt_split) = splits_get( item  = component-item
                                 cells = cells ).
    IF NOT line_exists( cells[ item = component-item ] ).
      RETURN.
    ENDIF.
    IF lt_split IS INITIAL.
      result = xsdbool( component-batch IS NOT INITIAL ).
      RETURN.
    ENDIF.
    result = xsdbool( NOT ( lines( lt_split ) = 1
                            AND VALUE #( lt_split[ 1 ]-batch OPTIONAL ) = component-batch
                            AND VALUE #( lt_split[ 1 ]-quantity OPTIONAL ) = component-quantity ) ).

  ENDMETHOD.

  METHOD rows_map.

    DATA lv_sum TYPE ty_quantity.

    LOOP AT components INTO DATA(ls_component).
      CLEAR lv_sum.
      DATA(lv_has_batches) = xsdbool( line_exists( cells[ item = ls_component-item ] ) ).
      LOOP AT cells INTO DATA(ls_cell) WHERE item = ls_component-item.
        lv_sum = lv_sum + ls_cell-assigned.
      ENDLOOP.
      DATA(ls_row) = VALUE ty_s_row( item        = ls_component-item
                                     material    = ls_component-material
                                     description = ls_component-description
                                     required    = quan( val  = ls_component-quantity
                                                        unit = ls_component-unit )
                                     assigned    = quan( val  = lv_sum
                                                        unit = ls_component-unit ) ).
      IF lv_has_batches = abap_false.
        ls_row-assigned = ``.
        ls_row-status   = `without batches`.
        ls_row-state    = `None`.
      ELSEIF ls_component-changeable = abap_false.
        ls_row-status = |withdrawn, batch { ls_component-batch }|.
        ls_row-state  = `None`.
      ELSEIF lv_sum = ls_component-quantity.
        ls_row-status = `fully assigned`.
        ls_row-state  = `Success`.
      ELSEIF lv_sum < ls_component-quantity.
        ls_row-status = |missing { quan( val  = ls_component-quantity - lv_sum
                                          unit = ls_component-unit ) }|.
        ls_row-state  = `Warning`.
      ELSE.
        ls_row-status = |{ quan( val  = lv_sum - ls_component-quantity
                                unit = ls_component-unit ) } too much|.
        ls_row-state  = `Error`.
      ENDIF.
      INSERT ls_row INTO TABLE result.
    ENDLOOP.

  ENDMETHOD.

ENDCLASS.
