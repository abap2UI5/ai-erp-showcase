"! <p class="shorttext synchronized" lang="en">Material master - the app</p>
"!
"! Start with: <em>?app_start=zcerp_cl_mm_mat_app</em>
"! (with <em>&source=demo</em> for the materials of the mock, without a
"! system)
"!
"! Looking up a material without the classic GUI: search by number or text,
"! then the material in tabs - basic data, texts, units of measure, plants
"! (MRP), valuation, the bill of material as a tree
"! (z2ui5_cl_cci_org_chart, a click on a component opens it) and the
"! purchasing documents (z2ui5_cl_cci_data_grid, grouped by kind). Three
"! changes, each after a question: the weights, the MRP controller of a
"! plant and the deletion flag of the material.
"! The screen and the code are English.
"!
"! The data come from a <em>zcerp_if_mm_mat_source</em>:
"! zcerp_cl_mm_mat_source_live, which reads and changes through
"! business-api. With <em>source=demo</em> business-api answers with its
"! mock (zcerp_cl_99_app, the common entry, in every roundtrip).
CLASS zcerp_cl_mm_mat_app DEFINITION
  INHERITING FROM zcerp_cl_99_app
  PUBLIC
  FINAL
  CREATE PUBLIC.

  PUBLIC SECTION.

    " ONLY bound data here - PUBLIC attributes are serialized every roundtrip

    TYPES:
      "! One line of the basic data: a label and its value as text
      BEGIN OF ty_s_fact,
        label TYPE string,
        value TYPE string,
      END OF ty_s_fact.
    TYPES ty_t_fact TYPE STANDARD TABLE OF ty_s_fact WITH EMPTY KEY.

    TYPES:
      BEGIN OF ty_s_unit_row,
        unit       TYPE string,
        conversion TYPE string,
        ean        TYPE string,
        weight     TYPE string,
        dimensions TYPE string,
      END OF ty_s_unit_row.
    TYPES ty_t_unit_row TYPE STANDARD TABLE OF ty_s_unit_row WITH EMPTY KEY.

    TYPES:
      BEGIN OF ty_s_plant_row,
        plant          TYPE string,
        mrp_type       TYPE string,
        mrp_controller TYPE string,
        procurement    TYPE string,
        lead_time      TYPE string,
        safety_stock   TYPE string,
        reorder_point  TYPE string,
        purch_group    TYPE string,
        status         TYPE string,
        state          TYPE string,
      END OF ty_s_plant_row.
    TYPES ty_t_plant_row TYPE STANDARD TABLE OF ty_s_plant_row WITH EMPTY KEY.

    TYPES:
      BEGIN OF ty_s_valuation_row,
        area          TYPE string,
        price_control TYPE string,
        price         TYPE string,
        price_unit    TYPE string,
      END OF ty_s_valuation_row.
    TYPES ty_t_valuation_row TYPE STANDARD TABLE OF ty_s_valuation_row WITH EMPTY KEY.

    TYPES:
      BEGIN OF ty_s_component_row,
        item      TYPE string,
        component TYPE string,
        text      TYPE string,
        quantity  TYPE string,
      END OF ty_s_component_row.
    TYPES ty_t_component_row TYPE STANDARD TABLE OF ty_s_component_row WITH EMPTY KEY.

    TYPES:
      BEGIN OF ty_s_document_row,
        kind        TYPE string,
        order       TYPE string,
        item        TYPE string,
        order_date  TYPE d,
        vendor_name TYPE string,
        plant       TYPE string,
        quantity    TYPE zcerp_if_mm_mat_source=>ty_quantity,
        unit        TYPE string,
        value       TYPE zcerp_if_mm_mat_source=>ty_amount,
        currency    TYPE string,
        status      TYPE string,
      END OF ty_s_document_row.
    TYPES ty_t_document_row TYPE STANDARD TABLE OF ty_s_document_row WITH EMPTY KEY.

    " the search
    DATA search     TYPE string.
    DATA t_material TYPE zcerp_if_mm_mat_source=>ty_t_material.
    DATA found      TYPE string.

    " the material opened
    DATA has_material TYPE abap_bool.
    DATA material     TYPE string.
    DATA title        TYPE string.
    DATA subtitle     TYPE string.
    DATA is_deleted   TYPE abap_bool.
    DATA tab          TYPE string VALUE `BASIC`.
    DATA t_fact       TYPE ty_t_fact.
    DATA t_text       TYPE zcerp_if_mm_mat_source=>ty_t_text.
    DATA t_unit       TYPE ty_t_unit_row.
    DATA t_plant      TYPE ty_t_plant_row.
    DATA t_valuation  TYPE ty_t_valuation_row.
    DATA bom_text     TYPE string.
    DATA t_node       TYPE z2ui5_cl_cci_org_chart=>ty_t_node.
    DATA t_component  TYPE ty_t_component_row.
    DATA t_doc_column TYPE z2ui5_cl_cci_data_grid=>ty_t_column.
    DATA t_document   TYPE ty_t_document_row.

    " the changes
    DATA gross       TYPE string.
    DATA net         TYPE string.
    DATA weight_unit TYPE string.
    DATA plant       TYPE string.
    DATA controller  TYPE string.

    "! The basic data as lines of label and value
    CLASS-METHODS facts_of
      IMPORTING
        basic         TYPE zcerp_if_mm_mat_source=>ty_s_basic
      RETURNING
        VALUE(result) TYPE ty_t_fact.

    "! The rows of the plants - with the texts of MRP type and procurement
    CLASS-METHODS plants_of
      IMPORTING
        plants        TYPE zcerp_if_mm_mat_source=>ty_t_plant
      RETURNING
        VALUE(result) TYPE ty_t_plant_row.

    "! The rows of the valuation - the price that counts: the standard price
    "! for price control S, the moving average price for V
    CLASS-METHODS valuations_of
      IMPORTING
        valuations    TYPE zcerp_if_mm_mat_source=>ty_t_valuation
      RETURNING
        VALUE(result) TYPE ty_t_valuation_row.

    "! The tree of the bill of material: the material on top, the components
    "! below it - keyed by the component, so that a click opens it
    CLASS-METHODS nodes_of
      IMPORTING
        basic         TYPE zcerp_if_mm_mat_source=>ty_s_basic
        bom           TYPE zcerp_if_mm_mat_source=>ty_s_bom
        components    TYPE zcerp_if_mm_mat_source=>ty_t_component
      RETURNING
        VALUE(result) TYPE z2ui5_cl_cci_org_chart=>ty_t_node.

    "! The rows of the documents - kind order or scheduling agreement, status
    CLASS-METHODS documents_of
      IMPORTING
        documents     TYPE zcerp_if_mm_mat_source=>ty_t_document
      RETURNING
        VALUE(result) TYPE ty_t_document_row.

    "! The columns of the grid of the documents
    CLASS-METHODS doc_columns_of
      RETURNING
        VALUE(result) TYPE z2ui5_cl_cci_data_grid=>ty_t_column.

  PROTECTED SECTION.
    METHODS app_main REDEFINITION.
    DATA client      TYPE REF TO z2ui5_if_client.
    " the source, kept over the roundtrips
    DATA source      TYPE REF TO zcerp_if_mm_mat_source.
    " the change asked for: WEIGHT, MRP or DELETE - done when confirmed
    DATA mv_pending  TYPE string.

    METHODS view_display.
    METHODS on_event.
    METHODS materials_load.
    METHODS material_open
      IMPORTING
        material TYPE string.
    METHODS change_ask
      IMPORTING
        change TYPE string.
    METHODS change_post.

    METHODS source_get
      RETURNING
        VALUE(result) TYPE REF TO zcerp_if_mm_mat_source.

  PRIVATE SECTION.
ENDCLASS.


CLASS zcerp_cl_mm_mat_app IMPLEMENTATION.

  METHOD app_main.

    me->client = client.

    IF client->check_on_init( ).
      t_doc_column = doc_columns_of( ).
      materials_load( ).
      IF t_material IS NOT INITIAL.
        " the pump with a bill of material, when there is one
        material_open( COND #( WHEN line_exists( t_material[ material = `P-100` ] ) THEN `P-100`
                               ELSE t_material[ 1 ]-material ) ).
      ENDIF.
      view_display( ).

    ELSEIF client->check_on_event( z2ui5_cl_utk_pop_confirm=>cs_event-confirmed ).
      change_post( ).
      view_display( ).

    ELSEIF client->check_on_navigated( ).
      " the question was cancelled
      CLEAR mv_pending.
      view_display( ).

    ELSEIF client->check_on_event( ).
      on_event( ).
    ENDIF.

  ENDMETHOD.

  METHOD on_event.

    CASE client->get_event( ).
      WHEN `SEARCH`.
        materials_load( ).
      WHEN `OPEN`.
        material_open( client->get_event_arg( ) ).
      WHEN `NODE`.
        " a component of the bill of material - the top is the material itself
        DATA(lv_key) = client->get_event_arg( ).
        IF lv_key = material OR lv_key IS INITIAL.
          RETURN.
        ENDIF.
        material_open( lv_key ).
        tab = `BOM`.
      WHEN `PLANT`.
        plant      = client->get_event_arg( ).
        controller = VALUE #( t_plant[ plant = plant ]-mrp_controller OPTIONAL ).
      WHEN `WEIGHT` OR `MRP` OR `DELETE`.
        change_ask( client->get_event( ) ).
        RETURN.
      WHEN OTHERS.
        RETURN.
    ENDCASE.

    view_display( ).

  ENDMETHOD.

  METHOD materials_load.

    strip->clear( ).
    source_get( )->materials_find( EXPORTING search    = condense( search )
                                   IMPORTING materials = t_material
                                             messages  = DATA(lt_message) ).
    IF lt_message IS NOT INITIAL.
      strip->set_texts( val  = lt_message
                        type = `Error` ).
    ELSEIF t_material IS INITIAL.
      strip->set( `No material for this search.` ).
    ENDIF.
    found = |Materials ({ lines( t_material ) })|.

  ENDMETHOD.

  METHOD material_open.

    DATA(lo_source) = source_get( ).
    lo_source->material_read( EXPORTING material   = material
                              IMPORTING basic      = DATA(ls_basic)
                                        texts      = t_text
                                        units      = DATA(lt_unit)
                                        plants     = DATA(lt_plant)
                                        valuations = DATA(lt_valuation)
                                        messages   = DATA(lt_message) ).
    IF lt_message IS NOT INITIAL.
      strip->set_texts( val  = lt_message
                        type = `Error` ).
      RETURN.
    ENDIF.

    strip->clear( ).
    has_material = abap_true.
    me->material = ls_basic-material.
    title        = |{ ls_basic-material } - { ls_basic-text }|.
    subtitle     = |Material type { ls_basic-type }, material group { ls_basic-group }, base unit { ls_basic-unit }|.
    is_deleted   = ls_basic-deleted.
    t_fact       = facts_of( ls_basic ).
    t_plant      = plants_of( lt_plant ).
    t_valuation  = valuations_of( lt_valuation ).

    CLEAR t_unit.
    LOOP AT lt_unit INTO DATA(ls_unit).
      INSERT VALUE #( unit       = ls_unit-unit
                      conversion = |{ zabaputil_cl_util_util_context=>conv_number_to_string_short(
                                          val         = ls_unit-numerator
                                          sep_decimal = ',' ) } { ls_basic-unit } = {
                                      zabaputil_cl_util_util_context=>conv_number_to_string_short(
                                          val         = ls_unit-denominator
                                          sep_decimal = ',' ) } { ls_unit-unit }|
                      ean        = ls_unit-ean
                      weight     = COND #( WHEN ls_unit-gross IS NOT INITIAL
                                           THEN |{ zabaputil_cl_util_util_context=>conv_number_to_string_short(
                                                       val         = ls_unit-gross
                                                       sep_decimal = ',' ) } { ls_unit-weight_unit }| )
                      dimensions = ls_unit-dimensions ) INTO TABLE t_unit.
    ENDLOOP.

    " the changes start from the values as they are
    gross       = zabaputil_cl_util_util_context=>conv_number_to_string_short( val         = ls_basic-gross
                                                                               sep_decimal = ',' ).
    net         = zabaputil_cl_util_util_context=>conv_number_to_string_short( val         = ls_basic-net
                                                                               sep_decimal = ',' ).
    weight_unit = COND #( WHEN ls_basic-weight_unit IS NOT INITIAL THEN ls_basic-weight_unit ELSE `KG` ).
    plant       = VALUE #( t_plant[ 1 ]-plant OPTIONAL ).
    controller  = VALUE #( t_plant[ 1 ]-mrp_controller OPTIONAL ).

    " the bill of material of the first plant
    lo_source->bom_read( EXPORTING material   = ls_basic-material
                                   plant      = COND #( WHEN plant IS NOT INITIAL THEN plant ELSE `1000` )
                         IMPORTING bom        = DATA(ls_bom)
                                   components = DATA(lt_component)
                                   messages   = DATA(lt_bom_message) ).
    CLEAR: t_node, t_component.
    IF lt_component IS INITIAL.
      bom_text = COND #( WHEN lt_bom_message IS NOT INITIAL
                         THEN |No bill of materials: { concat_lines_of( table = lt_bom_message
                                                                     sep   = ` ` ) }|
                         ELSE `No bill of materials for this material.` ).
    ELSE.
      bom_text = |Bill of materials { ls_bom-number }, plant { ls_bom-plant }, usage 1 (production), valid from {
                 zabaputil_cl_util_util_context=>conv_date_to_string( val    = ls_bom-valid_from
                                                                      format = `DD.MM.YYYY` ) } - { ls_bom-text }. |
              && `Click a component to open it.`.
      t_node = nodes_of( basic      = ls_basic
                         bom        = ls_bom
                         components = lt_component ).
      LOOP AT lt_component INTO DATA(ls_component).
        INSERT VALUE #( item      = ls_component-item
                        component = ls_component-component
                        text      = ls_component-text
                        quantity  = |{ zabaputil_cl_util_util_context=>conv_number_to_string_short(
                                           val         = ls_component-quantity
                                           sep_decimal = ',' ) } { ls_component-unit }| ) INTO TABLE t_component.
      ENDLOOP.
    ENDIF.

    lo_source->documents_read( EXPORTING material  = ls_basic-material
                               IMPORTING documents = DATA(lt_document) ).
    t_document = documents_of( lt_document ).

  ENDMETHOD.

  METHOD change_ask.

    IF has_material = abap_false.
      RETURN.
    ENDIF.

    DATA(lv_question) = ``.
    weight_unit = to_upper( condense( weight_unit ) ).
    controller  = to_upper( condense( controller ) ).
    CASE change.
      WHEN `WEIGHT`.
        DATA(lv_gross) = zabaputil_cl_util_util_context=>conv_string_to_number( gross ).
        DATA(lv_net) = zabaputil_cl_util_util_context=>conv_string_to_number( net ).
        IF lv_gross <= 0 OR lv_net <= 0 OR lv_net > lv_gross OR weight_unit IS INITIAL.
          strip->set( val  = `Please enter a gross and net weight above zero, net at most gross, and a weight unit.`
                      type = `Warning` ).
          view_display( ).
          RETURN.
        ENDIF.
        lv_question = |Change the weight of { material }: gross { gross }, net { net } { weight_unit }?|.
      WHEN `MRP`.
        IF plant IS INITIAL OR controller IS INITIAL.
          strip->set( val  = `Please enter a plant and an MRP controller.`
                      type = `Warning` ).
          view_display( ).
          RETURN.
        ENDIF.
        lv_question = |Change the MRP controller of { material } in plant { plant } to { controller }?|.
      WHEN `DELETE`.
        lv_question = COND #( WHEN is_deleted = abap_true
                              THEN |Take back the deletion flag of { material }?|
                              ELSE |Flag { material } for deletion? The material can no longer be ordered afterwards.| ).
    ENDCASE.

    mv_pending = change.
    client->nav_app_call( z2ui5_cl_utk_pop_confirm=>factory(
                              i_question_text       = lv_question
                              i_title               = `Confirmation`
                              i_button_text_confirm = `Change`
                              i_button_text_cancel  = `Cancel` ) ).

  ENDMETHOD.

  METHOD change_post.

    DATA lt_message TYPE zcerp_if_mm_mat_source=>ty_t_message.
    DATA lv_error   TYPE abap_bool.

    DATA(lo_source) = source_get( ).
    DATA(lv_done) = ``.
    CASE mv_pending.
      WHEN `WEIGHT`.
        lo_source->weight_change( EXPORTING material    = material
                                            gross       = zabaputil_cl_util_util_context=>conv_string_to_number( gross )
                                            net         = zabaputil_cl_util_util_context=>conv_string_to_number( net )
                                            weight_unit = weight_unit
                                  IMPORTING messages    = lt_message
                                            is_error    = lv_error ).
        lv_done = `Weight changed.`.
      WHEN `MRP`.
        lo_source->mrp_controller_change( EXPORTING material   = material
                                                    plant      = plant
                                                    controller = controller
                                          IMPORTING messages   = lt_message
                                                    is_error   = lv_error ).
        lv_done = |MRP controller in plant { plant } changed.|.
      WHEN `DELETE`.
        lo_source->deletion_flag_set( EXPORTING material = material
                                                flag     = xsdbool( is_deleted = abap_false )
                                      IMPORTING messages = lt_message
                                                is_error = lv_error ).
        lv_done = COND #( WHEN is_deleted = abap_true THEN `Deletion flag taken back.`
                          ELSE `Material flagged for deletion.` ).
      WHEN OTHERS.
        RETURN.
    ENDCASE.
    CLEAR mv_pending.

    IF lv_error = abap_true.
      DATA(lt_text) = VALUE string_table( ).
      LOOP AT lt_message INTO DATA(ls_message) WHERE type = `Error`.
        INSERT ls_message-text INTO TABLE lt_text.
      ENDLOOP.
      strip->set_texts( val  = lt_text
                        type = `Error` ).
      RETURN.
    ENDIF.

    DATA(lv_tab) = tab.
    DATA(lv_plant) = plant.
    material_open( material ).
    tab   = lv_tab.
    plant = lv_plant.
    controller = VALUE #( t_plant[ plant = plant ]-mrp_controller OPTIONAL ).
    strip->set( val  = lv_done
                type = `Success` ).

  ENDMETHOD.

  METHOD facts_of.

    DATA(lv_weight) = COND string( WHEN basic-gross IS NOT INITIAL
                                   THEN |{ zabaputil_cl_util_util_context=>conv_number_to_string_short(
                                               val         = basic-gross
                                               sep_decimal = ',' ) } / {
                                           zabaputil_cl_util_util_context=>conv_number_to_string_short(
                                               val         = basic-net
                                               sep_decimal = ',' ) } { basic-weight_unit }| ).

    result = VALUE #(
      ( label = `Material`             value = basic-material )
      ( label = `Short text`             value = basic-text )
      ( label = `Material type`          value = basic-type )
      ( label = `Industry sector`              value = basic-industry )
      ( label = `Material group`          value = basic-group )
      ( label = `Base unit`   value = basic-unit )
      ( label = `Weight gross/net` value = lv_weight )
      ( label = `Size/dimensions`    value = basic-size )
      ( label = `Material`            value = basic-spec )
      ( label = `Batch management`       value = COND #( WHEN basic-batch = abap_true THEN `yes` ELSE `no` ) )
      ( label = `Created`             value = COND #( WHEN basic-created_on IS NOT INITIAL
                                                       THEN |{ zabaputil_cl_util_util_context=>conv_date_to_string(
                                                                   val    = basic-created_on
                                                                   format = `DD.MM.YYYY` ) } by { basic-created_by }| ) )
      ( label = `Changed`             value = COND #( WHEN basic-changed_on IS NOT INITIAL
                                                       THEN |{ zabaputil_cl_util_util_context=>conv_date_to_string(
                                                                   val    = basic-changed_on
                                                                   format = `DD.MM.YYYY` ) } by { basic-changed_by }| ) )
      ( label = `Deletion flag`      value = COND #( WHEN basic-deleted = abap_true THEN `yes` ELSE `no` ) ) ).

  ENDMETHOD.

  METHOD plants_of.

    LOOP AT plants INTO DATA(ls_plant).
      INSERT VALUE #( plant          = ls_plant-plant
                      mrp_type       = SWITCH #( ls_plant-mrp_type
                                                 WHEN `PD` THEN `PD - MRP`
                                                 WHEN `VB` THEN `VB - reorder point`
                                                 WHEN `ND` THEN `ND - no planning`
                                                 ELSE ls_plant-mrp_type )
                      mrp_controller = ls_plant-mrp_controller
                      procurement    = SWITCH #( ls_plant-procurement
                                                 WHEN `E` THEN `E - in-house production`
                                                 WHEN `F` THEN `F - external procurement`
                                                 WHEN `X` THEN `X - both`
                                                 ELSE ls_plant-procurement )
                      lead_time      = COND #( WHEN ls_plant-lead_time > 0 THEN |{ ls_plant-lead_time } days| )
                      safety_stock   = zabaputil_cl_util_util_context=>conv_number_to_string_short(
                                           val         = ls_plant-safety_stock
                                           sep_decimal = ',' )
                      reorder_point  = zabaputil_cl_util_util_context=>conv_number_to_string_short(
                                           val         = ls_plant-reorder_point
                                           sep_decimal = ',' )
                      purch_group    = ls_plant-purch_group
                      status         = COND #( WHEN ls_plant-deleted = abap_true THEN `flagged for deletion` ELSE `active` )
                      state          = COND #( WHEN ls_plant-deleted = abap_true THEN `Error` ELSE `Success` ) )
             INTO TABLE result.
    ENDLOOP.

  ENDMETHOD.

  METHOD valuations_of.

    LOOP AT valuations INTO DATA(ls_valuation).
      DATA(lv_price) = COND zcerp_if_mm_mat_source=>ty_amount( WHEN ls_valuation-price_control = `V`
                                                               THEN ls_valuation-moving_price
                                                               ELSE ls_valuation-standard_price ).
      INSERT VALUE #( area          = ls_valuation-area
                      price_control = COND #( WHEN ls_valuation-price_control = `V` THEN `V - moving average price`
                                              ELSE `S - standard price` )
                      price         = |{ zabaputil_cl_util_util_context=>conv_number_to_string( val           = lv_price
                                                                                                decimals      = 2
                                                                                                sep_thousands = '.'
                                                                                                sep_decimal   = ',' ) } {
                                        ls_valuation-currency }|
                      price_unit    = |{ ls_valuation-price_unit }| ) INTO TABLE result.
    ENDLOOP.

  ENDMETHOD.

  METHOD nodes_of.

    INSERT VALUE #( key      = basic-material
                    name     = basic-material
                    title    = basic-text
                    unit     = |Base quantity { zabaputil_cl_util_util_context=>conv_number_to_string_short(
                                                 val         = bom-base_qty
                                                 sep_decimal = ',' ) } { bom-base_unit }|
                    initials = `AS`
                    state    = z2ui5_cl_cci_org_chart=>cs_state-information ) INTO TABLE result.

    LOOP AT components INTO DATA(ls_component).
      " a component used twice is one node
      IF line_exists( result[ key = ls_component-component ] ) OR ls_component-component = basic-material.
        CONTINUE.
      ENDIF.
      INSERT VALUE #( key      = ls_component-component
                      parent   = basic-material
                      name     = ls_component-component
                      title    = ls_component-text
                      unit     = |Item { ls_component-item }: { zabaputil_cl_util_util_context=>conv_number_to_string_short(
                                                                    val         = ls_component-quantity
                                                                    sep_decimal = ',' ) } { ls_component-unit }|
                      initials = zabaputil_cl_util_util_context=>conv_alpha_out( ls_component-item )
                      state    = z2ui5_cl_cci_org_chart=>cs_state-success ) INTO TABLE result.
    ENDLOOP.

  ENDMETHOD.

  METHOD documents_of.

    LOOP AT documents INTO DATA(ls_document).
      INSERT VALUE #( kind        = COND #( WHEN ls_document-category = `L` THEN `Scheduling agreement` ELSE `Purchase order` )
                      order       = ls_document-order
                      item        = ls_document-item
                      order_date  = ls_document-order_date
                      vendor_name = COND #( WHEN ls_document-vendor_name IS NOT INITIAL THEN ls_document-vendor_name
                                            ELSE ls_document-vendor )
                      plant       = ls_document-plant
                      quantity    = ls_document-quantity
                      unit        = ls_document-unit
                      value       = ls_document-value
                      currency    = ls_document-currency
                      status      = COND #( WHEN ls_document-delivered = abap_true THEN `delivered` ELSE `open` ) )
             INTO TABLE result.
    ENDLOOP.

  ENDMETHOD.

  METHOD doc_columns_of.

    result = VALUE #(
      ( field = `ORDER`       title = `Document`     width = `100` frozen = abap_true header_filter = abap_true )
      ( field = `ITEM`        title = `Item`      width = `55` )
      ( field = `ORDER_DATE`  title = `Date`     width = `100` type = z2ui5_cl_cci_data_grid=>cs_type-date )
      ( field = `VENDOR_NAME` title = `Supplier` min_width = `170` header_filter = abap_true )
      ( field = `PLANT`       title = `Plant`      width = `60` )
      ( field = `QUANTITY`    title = `Quantity`     width = `80` type = z2ui5_cl_cci_data_grid=>cs_type-number decimals = 0
        calc = z2ui5_cl_cci_data_grid=>cs_calc-sum )
      ( field = `UNIT`        title = `Unit`      width = `45` )
      ( field = `VALUE`       title = `Value`      width = `110` type = z2ui5_cl_cci_data_grid=>cs_type-number decimals = 2
        calc = z2ui5_cl_cci_data_grid=>cs_calc-sum )
      ( field = `CURRENCY`    title = `Currency`   width = `70` )
      ( field = `STATUS`      title = `Status`    width = `90` header_filter = abap_true ) ).

  ENDMETHOD.

  METHOD source_get.

    IF source IS NOT BOUND.
      source = NEW zcerp_cl_mm_mat_source_live( ).
    ENDIF.
    result = source.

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

    DATA(box) = zcerp_cl_99_showcase=>workspace( page = page app = `ZCERP_CL_MM_MAT_APP`
        title = `Material master` ).

    box->ele( `HBox`
        )->a( n = `alignItems` v = `End`
        )->a( n = `wrap`       v = `Wrap`
        )->ele( `VBox`
            )->a( n = `class` v = `sapUiSmallMarginEnd`
            )->tag( `Label`
                )->a( n = `text`     v = `Number or text`
                )->a( n = `labelFor` v = `search`
            )->tag( `SearchField`
                )->a( n = `id`     v = `search`
                )->a( n = `value`  v = client->_bind( search )
                )->a( n = `search` v = client->_event( `SEARCH` )
                )->a( n = `width`  v = `16rem`
        )->end(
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
        )->a( n = `width` v = `22rem`
        )->a( n = `class` v = `sapUiSmallMarginEnd` ).
    left->tag( `Title`
        )->a( n = `text`  v = client->_bind( found )
        )->a( n = `level` v = `H4` ).
    left->ele( `ScrollContainer`
        )->a( n = `height`   v = `640px`
        )->a( n = `vertical` v = `true`
        )->ele( `List`
            )->a( n = `items`      v = client->_bind( t_material )
            )->a( n = `noDataText` v = `No material found`
            )->ele( `items`
                )->tag( `StandardListItem`
                    )->a( n = `title`       v = `{MATERIAL}`
                    )->a( n = `description` v = `{TEXT}`
                    )->a( n = `info`        v = `{TYPE}`
                    )->a( n = `type`        v = `Navigation`
                    )->a( n = `press`       v = client->_event( val   = `OPEN`
                                                                arg = `${MATERIAL}` ) ).

    DATA(detail) = split->ele( `VBox`
        )->a( n = `width`   v = `100%`
        )->a( n = `visible` v = client->_bind( has_material ) ).

    detail->ele( `HBox`
        )->a( n = `justifyContent` v = `SpaceBetween`
        )->a( n = `alignItems`     v = `Center`
        )->ele( `VBox`
            )->tag( `Title`
                )->a( n = `text`  v = client->_bind( title )
                )->a( n = `level` v = `H3`
            )->tag( `Text`
                )->a( n = `text` v = client->_bind( subtitle )
        )->end(
        )->ele( `HBox`
            )->a( n = `alignItems` v = `Center`
            )->tag( `ObjectStatus`
                )->a( n = `text`    v = `flagged for deletion`
                )->a( n = `state`   v = `Error`
                )->a( n = `icon`    v = `sap-icon://delete`
                )->a( n = `visible` v = client->_bind( is_deleted )
                )->a( n = `class`   v = `sapUiSmallMarginEnd`
            )->tag( `Button`
                )->a( n = `text`  v = COND #( WHEN is_deleted = abap_true THEN `Take back deletion flag`
                                              ELSE `Flag for deletion` )
                )->a( n = `icon`  v = COND #( WHEN is_deleted = abap_true THEN `sap-icon://undo` ELSE `sap-icon://delete` )
                )->a( n = `type`  v = COND #( WHEN is_deleted = abap_true THEN `Default` ELSE `Reject` )
                )->a( n = `press` v = client->_event( `DELETE` ) ).

    DATA(tabs) = detail->ele( `IconTabBar`
        )->a( n = `selectedKey` v = client->_bind( tab )
        )->a( n = `expandable`  v = `false`
        )->a( n = `class`       v = `sapUiNoContentPadding`
        )->ele( `items` ).

    " basic data and the weight
    DATA(basic_tab) = tabs->ele( `IconTabFilter`
        )->a( n = `text` v = `Basic data`
        )->a( n = `key`  v = `BASIC` ).
    basic_tab->ele( `Table`
        )->a( n = `items`      v = client->_bind( t_fact )
        )->a( n = `noDataText` v = `No data`
        )->a( n = `growing`    v = `true`
        )->ele( `columns`
            )->ele( `Column`
                )->tag( `Text`
                    )->a( n = `text` v = `Field`
            )->end(
            )->ele( `Column`
                )->tag( `Text`
                    )->a( n = `text` v = `Value`
            )->end(
        )->end(
        )->ele( `items`
            )->ele( `ColumnListItem`
                )->ele( `cells`
                    )->tag( `Text`
                        )->a( n = `text` v = `{LABEL}`
                    )->tag( `Text`
                        )->a( n = `text` v = `{VALUE}` ).
    basic_tab->ele( `HBox`
        )->a( n = `alignItems` v = `End`
        )->a( n = `wrap`       v = `Wrap`
        )->a( n = `class`      v = `sapUiSmallMarginTop`
        )->ele( `VBox`
            )->a( n = `class` v = `sapUiSmallMarginEnd`
            )->tag( `Label`
                )->a( n = `text`     v = `Gross weight`
                )->a( n = `labelFor` v = `gross`
            )->tag( `Input`
                )->a( n = `id`    v = `gross`
                )->a( n = `value` v = client->_bind( gross )
                )->a( n = `width` v = `8rem`
        )->end(
        )->ele( `VBox`
            )->a( n = `class` v = `sapUiSmallMarginEnd`
            )->tag( `Label`
                )->a( n = `text`     v = `Net weight`
                )->a( n = `labelFor` v = `net`
            )->tag( `Input`
                )->a( n = `id`    v = `net`
                )->a( n = `value` v = client->_bind( net )
                )->a( n = `width` v = `8rem`
        )->end(
        )->ele( `VBox`
            )->a( n = `class` v = `sapUiSmallMarginEnd`
            )->tag( `Label`
                )->a( n = `text`     v = `Unit`
                )->a( n = `labelFor` v = `weight_unit`
            )->tag( `Input`
                )->a( n = `id`    v = `weight_unit`
                )->a( n = `value` v = client->_bind( weight_unit )
                )->a( n = `width` v = `5rem`
        )->end(
        )->tag( `Button`
            )->a( n = `text`  v = `Change weight`
            )->a( n = `icon`  v = `sap-icon://edit`
            )->a( n = `press` v = client->_event( `WEIGHT` ) ).

    DATA(text_tab) = tabs->ele( `IconTabFilter`
        )->a( n = `text` v = `Texts`
        )->a( n = `key`  v = `TEXTS` ).
    text_tab->ele( `Table`
        )->a( n = `items`      v = client->_bind( t_text )
        )->a( n = `noDataText` v = `No short texts`
        )->a( n = `growing`    v = `true`
        )->ele( `columns`
            )->ele( `Column`
                )->tag( `Text`
                    )->a( n = `text` v = `Language`
            )->end(
            )->ele( `Column`
                )->tag( `Text`
                    )->a( n = `text` v = `Short text`
            )->end(
        )->end(
        )->ele( `items`
            )->ele( `ColumnListItem`
                )->ele( `cells`
                    )->tag( `Text`
                        )->a( n = `text` v = `{LANGUAGE}`
                    )->tag( `Text`
                        )->a( n = `text` v = `{TEXT}` ).

    DATA(unit_tab) = tabs->ele( `IconTabFilter`
        )->a( n = `text` v = `Units of measure`
        )->a( n = `key`  v = `UNITS` ).
    unit_tab->ele( `Table`
        )->a( n = `items`      v = client->_bind( t_unit )
        )->a( n = `noDataText` v = `No units of measure`
        )->a( n = `growing`    v = `true`
        )->ele( `columns`
            )->ele( `Column`
                )->tag( `Text`
                    )->a( n = `text` v = `Unit`
            )->end(
            )->ele( `Column`
                )->tag( `Text`
                    )->a( n = `text` v = `Conversion`
            )->end(
            )->ele( `Column`
                )->tag( `Text`
                    )->a( n = `text` v = `EAN`
            )->end(
            )->ele( `Column`
                )->tag( `Text`
                    )->a( n = `text` v = `Gross weight`
            )->end(
            )->ele( `Column`
                )->tag( `Text`
                    )->a( n = `text` v = `Dimensions`
            )->end(
        )->end(
        )->ele( `items`
            )->ele( `ColumnListItem`
                )->ele( `cells`
                    )->tag( `Text`
                        )->a( n = `text` v = `{UNIT}`
                    )->tag( `Text`
                        )->a( n = `text` v = `{CONVERSION}`
                    )->tag( `Text`
                        )->a( n = `text` v = `{EAN}`
                    )->tag( `Text`
                        )->a( n = `text` v = `{WEIGHT}`
                    )->tag( `Text`
                        )->a( n = `text` v = `{DIMENSIONS}` ).

    " plants and the MRP controller
    DATA(plant_tab) = tabs->ele( `IconTabFilter`
        )->a( n = `text` v = `Plants`
        )->a( n = `key`  v = `PLANTS` ).
    plant_tab->ele( `Table`
        )->a( n = `items`      v = client->_bind( t_plant )
        )->a( n = `noDataText` v = `No plant data`
        )->a( n = `growing`    v = `true`
        )->ele( `columns`
            )->ele( `Column`
                )->tag( `Text`
                    )->a( n = `text` v = `Plant`
            )->end(
            )->ele( `Column`
                )->tag( `Text`
                    )->a( n = `text` v = `MRP type`
            )->end(
            )->ele( `Column`
                )->tag( `Text`
                    )->a( n = `text` v = `MRP controller`
            )->end(
            )->ele( `Column`
                )->tag( `Text`
                    )->a( n = `text` v = `Procurement`
            )->end(
            )->ele( `Column`
                )->tag( `Text`
                    )->a( n = `text` v = `Delivery time`
            )->end(
            )->ele( `Column`
                )->tag( `Text`
                    )->a( n = `text` v = `Safety stock`
            )->end(
            )->ele( `Column`
                )->tag( `Text`
                    )->a( n = `text` v = `Reorder point`
            )->end(
            )->ele( `Column`
                )->tag( `Text`
                    )->a( n = `text` v = `Purchasing group`
            )->end(
            )->ele( `Column`
                )->tag( `Text`
                    )->a( n = `text` v = `Status`
            )->end(
        )->end(
        )->ele( `items`
            )->ele( `ColumnListItem`
                )->a( n = `type`  v = `Navigation`
                )->a( n = `press` v = client->_event( val = `PLANT`
                                                  arg = `${PLANT}` )
                )->ele( `cells`
                    )->tag( `Text`
                        )->a( n = `text` v = `{PLANT}`
                    )->tag( `Text`
                        )->a( n = `text` v = `{MRP_TYPE}`
                    )->tag( `Text`
                        )->a( n = `text` v = `{MRP_CONTROLLER}`
                    )->tag( `Text`
                        )->a( n = `text` v = `{PROCUREMENT}`
                    )->tag( `Text`
                        )->a( n = `text` v = `{LEAD_TIME}`
                    )->tag( `Text`
                        )->a( n = `text` v = `{SAFETY_STOCK}`
                    )->tag( `Text`
                        )->a( n = `text` v = `{REORDER_POINT}`
                    )->tag( `Text`
                        )->a( n = `text` v = `{PURCH_GROUP}`
                    )->tag( `Text`
                        )->a( n = `text` v = `{STATUS}` ).
    plant_tab->ele( `HBox`
        )->a( n = `alignItems` v = `End`
        )->a( n = `wrap`       v = `Wrap`
        )->a( n = `class`      v = `sapUiSmallMarginTop`
        )->ele( `VBox`
            )->a( n = `class` v = `sapUiSmallMarginEnd`
            )->tag( `Label`
                )->a( n = `text`     v = `Plant`
                )->a( n = `labelFor` v = `plant`
            )->ele( `Select`
                )->a( n = `id`          v = `plant`
                )->a( n = `selectedKey` v = client->_bind( plant )
                )->a( n = `items`       v = client->_bind( t_plant )
                )->a( n = `width`       v = `8rem`
                )->tag( n  = `Item`
                        ns = `core`
                    )->a( n = `key`  v = `{PLANT}`
                    )->a( n = `text` v = `{PLANT}`
            )->end(
        )->end(
        )->ele( `VBox`
            )->a( n = `class` v = `sapUiSmallMarginEnd`
            )->tag( `Label`
                )->a( n = `text`     v = `MRP controller`
                )->a( n = `labelFor` v = `controller`
            )->tag( `Input`
                )->a( n = `id`        v = `controller`
                )->a( n = `value`     v = client->_bind( controller )
                )->a( n = `maxLength` v = `3`
                )->a( n = `width`     v = `6rem`
        )->end(
        )->tag( `Button`
            )->a( n = `text`  v = `Change MRP controller`
            )->a( n = `icon`  v = `sap-icon://edit`
            )->a( n = `press` v = client->_event( `MRP` ) ).

    DATA(valuation_tab) = tabs->ele( `IconTabFilter`
        )->a( n = `text` v = `Valuation`
        )->a( n = `key`  v = `VALUATION` ).
    valuation_tab->ele( `Table`
        )->a( n = `items`      v = client->_bind( t_valuation )
        )->a( n = `noDataText` v = `No valuation`
        )->a( n = `growing`    v = `true`
        )->ele( `columns`
            )->ele( `Column`
                )->tag( `Text`
                    )->a( n = `text` v = `Valuation area`
            )->end(
            )->ele( `Column`
                )->tag( `Text`
                    )->a( n = `text` v = `Price control`
            )->end(
            )->ele( `Column`
                )->tag( `Text`
                    )->a( n = `text` v = `Price`
            )->end(
            )->ele( `Column`
                )->tag( `Text`
                    )->a( n = `text` v = `Price unit`
            )->end(
        )->end(
        )->ele( `items`
            )->ele( `ColumnListItem`
                )->ele( `cells`
                    )->tag( `Text`
                        )->a( n = `text` v = `{AREA}`
                    )->tag( `Text`
                        )->a( n = `text` v = `{PRICE_CONTROL}`
                    )->tag( `Text`
                        )->a( n = `text` v = `{PRICE}`
                    )->tag( `Text`
                        )->a( n = `text` v = `{PRICE_UNIT}` ).

    " the bill of material as a tree
    DATA(bom_tab) = tabs->ele( `IconTabFilter`
        )->a( n = `text` v = `Bill of materials`
        )->a( n = `key`  v = `BOM` ).
    bom_tab->tag( `Text`
        )->a( n = `text`  v = client->_bind( bom_text )
        )->a( n = `class` v = `sapUiTinyMarginBottom` ).
    IF t_node IS NOT INITIAL.
      z2ui5_cl_cci_org_chart=>render( view      = bom_tab
                                      nodes     = client->_bind( t_node )
                                      height    = `300px`
                                      nodepress = client->_event( val = `NODE`
                                                                  arg = `${$parameters>/key}` ) ).
      bom_tab->ele( `Table`
          )->a( n = `items`      v = client->_bind( t_component )
          )->a( n = `noDataText` v = `No components`
          )->a( n = `growing`    v = `true`
          )->ele( `columns`
              )->ele( `Column`
                  )->tag( `Text`
                      )->a( n = `text` v = `Position`
              )->end(
              )->ele( `Column`
                  )->tag( `Text`
                      )->a( n = `text` v = `Component`
              )->end(
              )->ele( `Column`
                  )->tag( `Text`
                      )->a( n = `text` v = `Text`
              )->end(
              )->ele( `Column`
                  )->tag( `Text`
                      )->a( n = `text` v = `Quantity`
              )->end(
          )->end(
          )->ele( `items`
              )->ele( `ColumnListItem`
                  )->a( n = `type`  v = `Navigation`
                  )->a( n = `press` v = client->_event( val = `NODE`
                                                    arg = `${COMPONENT}` )
                  )->ele( `cells`
                      )->tag( `Text`
                          )->a( n = `text` v = `{ITEM}`
                      )->tag( `Text`
                          )->a( n = `text` v = `{COMPONENT}`
                      )->tag( `Text`
                          )->a( n = `text` v = `{TEXT}`
                      )->tag( `Text`
                          )->a( n = `text` v = `{QUANTITY}` ).
    ENDIF.

    " the purchasing documents
    DATA(doc_tab) = tabs->ele( `IconTabFilter`
        )->a( n = `text` v = `Documents`
        )->a( n = `key`  v = `DOCUMENTS` ).
    z2ui5_cl_cci_data_grid=>render( view     = doc_tab
                                    columns  = client->_bind( t_doc_column )
                                    rows     = client->_bind( t_document )
                                    groupby  = `KIND`
                                    editable = `false`
                                    language = `en`
                                    height   = `360px` ).

    client->view_display( view->stringify( ) ).

  ENDMETHOD.

ENDCLASS.
