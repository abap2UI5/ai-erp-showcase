"! <p class="shorttext synchronized" lang="en">Packing station - the app</p>
"!
"! Start with: <em>?app_start=zcerp_cl_ewm_pack_app</em>
"! (with <em>&source=demo</em> for the sample warehouse, without a system,
"! and <em>&warehouse=...&workstation=...</em> to sign on at once)
"!
"! The packer signs on at a work center and scans what came to it: a
"! handling unit - a tote, a pick HU - or a delivery with all of its
"! handling units. On the left is what is still to be packed, on the right
"! the packages of this session. Scanning a product packs it into the open
"! package - a GS1 label with GTIN, batch and quantity included, read by the
"! scan engine of the mobile framework (z2ui5_cl_mob_scan,
"! z2ui5_cl_mob_scan_classify). Without an open package the first scan
"! creates one of the chosen packaging. The weight goes in, "Close"
"! closes the package and prints its label at the printer of the station.
"! Work and product are scanned into the scan field of the custom controls
"! (z2ui5_cl_cci_scan_input), which selects its content on focus so the
"! next scan replaces it.
"!
"! The station comes from a <em>zcerp_if_ewm_pack_source</em>, and that is
"! EWM through business-api (zcerp_cl_ewm_pack_source_live). With
"! <em>source=demo</em> the same source runs on the mock of business-api
"! (zcerp_cl_99_app_source): the work center PACK of the sample warehouse
"! W100, where a tote and a delivery wait. A posting changes the sample
"! data, and every start of the app brings them back to their initial state.
"! The app keeps its source and how it was started from one roundtrip to
"! the next.
CLASS zcerp_cl_ewm_pack_app DEFINITION
  INHERITING FROM zcerp_cl_99_app
  PUBLIC
  FINAL
  CREATE PUBLIC.

  PUBLIC SECTION.

    " what a product scan said
    TYPES:
      BEGIN OF ty_s_scan,
        product  TYPE string,
        batch    TYPE string,
        " from the label - 0: the quantity field counts
        quantity TYPE zcerp_if_ewm_pack_source=>ty_quantity,
        unit     TYPE string,
      END OF ty_s_scan.

    " what went into a package
    TYPES:
      BEGIN OF ty_s_packed,
        product  TYPE string,
        quantity TYPE zcerp_if_ewm_pack_source=>ty_quantity,
        unit     TYPE string,
      END OF ty_s_packed.
    TYPES ty_t_packed TYPE STANDARD TABLE OF ty_s_packed WITH EMPTY KEY.

    " ONLY bound data here - PUBLIC attributes are serialized every roundtrip
    TYPES:
      BEGIN OF ty_s_value,
        key  TYPE string,
        text TYPE string,
      END OF ty_s_value,
      BEGIN OF ty_s_row,
        source_hu   TYPE string,
        product     TYPE string,
        description TYPE string,
        batch       TYPE string,
        quantity    TYPE string,
        unit        TYPE string,
      END OF ty_s_row,
      BEGIN OF ty_s_package_row,
        hu        TYPE string,
        packaging TYPE string,
        content   TYPE string,
        status    TYPE string,
        " Success closed, Warning open and current, None open
        state     TYPE string,
      END OF ty_s_package_row.
    TYPES ty_t_value TYPE STANDARD TABLE OF ty_s_value WITH EMPTY KEY.
    TYPES ty_t_row TYPE STANDARD TABLE OF ty_s_row WITH EMPTY KEY.
    TYPES ty_t_package_row TYPE STANDARD TABLE OF ty_s_package_row WITH EMPTY KEY.

    " the station
    DATA warehouse     TYPE string.
    DATA workstation   TYPE string.
    DATA station_title TYPE string.
    DATA has_station   TYPE abap_bool.
    DATA t_packaging   TYPE ty_t_value.
    " the packaging chosen from the list - or typed, when the list has none
    DATA packaging_key TYPE string.
    DATA packaging     TYPE string.

    " what is to be packed
    DATA scan_work     TYPE string.
    DATA work_title    TYPE string.
    DATA t_row         TYPE ty_t_row.

    " the packages
    DATA t_package     TYPE ty_t_package_row.
    DATA package_title TYPE string.
    DATA scan_product  TYPE string.
    DATA quantity      TYPE string VALUE `1`.
    DATA weight        TYPE string.
    " an ObjectStatus or a value state takes no empty state
    DATA weight_state  TYPE string VALUE `None`.
    DATA can_close     TYPE abap_bool.

    "! What to pack, from the token candidates of a product scan: the
    "! product, the batch and the quantity of the same label
    CLASS-METHODS scan_of
      IMPORTING
        tokens        TYPE z2ui5_if_mob_types=>ty_t_token
      RETURNING
        VALUE(result) TYPE ty_s_scan.

    "! The item a scanned product is packed from: the first with that product
    "! (and batch, if the scan names one) that has the quantity left
    "! @parameter index   | its row in items - 0: none
    "! @parameter message | why none, in words
    CLASS-METHODS item_find
      IMPORTING
        items    TYPE zcerp_if_ewm_pack_source=>ty_t_item
        scan     TYPE ty_s_scan
        quantity TYPE zcerp_if_ewm_pack_source=>ty_quantity
      EXPORTING
        index    TYPE i
        message  TYPE string.

    "! A quantity or a weight as typed: 2, 2,5 or 2.5 - negative for
    "! anything that is not a number
    CLASS-METHODS number_of
      IMPORTING
        val           TYPE clike
      RETURNING
        VALUE(result) TYPE zcerp_if_ewm_pack_source=>ty_quantity.

    "! The packaging material to create a package of: the key chosen from
    "! the list, else what was typed - up to a " - " the list puts behind it
    CLASS-METHODS packaging_of
      IMPORTING
        key           TYPE clike
        text          TYPE clike
      RETURNING
        VALUE(result) TYPE string.

    "! What a package holds, in words: 4 ST P-100, 1 ST V-500
    CLASS-METHODS content_text
      IMPORTING
        packed        TYPE ty_t_packed
      RETURNING
        VALUE(result) TYPE string.

  PROTECTED SECTION.
    METHODS app_main REDEFINITION.
    DATA client  TYPE REF TO z2ui5_if_client.
    DATA source  TYPE REF TO zcerp_if_ewm_pack_source.
    DATA station TYPE zcerp_if_ewm_pack_source=>ty_s_station.
    " the open package scans go into - initial: none
    DATA package TYPE string.
    " what is still to be packed, as the source said it
    DATA mt_item TYPE zcerp_if_ewm_pack_source=>ty_t_item.
    " the scan the list was read for
    DATA mv_work TYPE string.

    TYPES:
      BEGIN OF ty_s_package,
        hu        TYPE string,
        packaging TYPE string,
        closed    TYPE abap_bool,
        weight    TYPE zcerp_if_ewm_pack_source=>ty_quantity,
        t_packed  TYPE ty_t_packed,
      END OF ty_s_package.
    DATA mt_package TYPE STANDARD TABLE OF ty_s_package WITH EMPTY KEY.

    METHODS view_display.
    METHODS on_event.
    METHODS station_sign_on.
    METHODS work_load
      IMPORTING
        value TYPE string.
    METHODS work_clear.
    METHODS package_new
      RETURNING
        VALUE(result) TYPE abap_bool.
    METHODS product_pack.
    METHODS package_close.
    METHODS package_select
      IMPORTING
        hu TYPE string.
    METHODS rows_set.

  PRIVATE SECTION.
ENDCLASS.


CLASS zcerp_cl_ewm_pack_app IMPLEMENTATION.

  METHOD app_main.

    me->client = client.

    IF client->check_on_init( ).
      warehouse   = to_upper( client->get_start_param( `warehouse` ) ).
      workstation = to_upper( client->get_start_param( `workstation` ) ).
      source = NEW zcerp_cl_ewm_pack_source_live( ).
      IF warehouse IS INITIAL AND workstation IS INITIAL.
        warehouse   = user_default( `/SCWM/LGN` ).
        workstation = sample( `EWM_PACK_WORKSTATION` ).
      ENDIF.
      IF warehouse IS NOT INITIAL AND workstation IS NOT INITIAL.
        station_sign_on( ).
      ELSE.
        strip->set( `Enter the warehouse number and the work center and sign on.` ).
      ENDIF.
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

    " the namespace of the custom controls - the scan fields
    z2ui5_cl_cci=>xmlns( root ).

    DATA(page) = root->a( n = `displayBlock` v = `true`
        )->a( n = `height`       v = `100%`

        )->ele( `Page`
            )->a( n = `class` v = `erpPage erpWork` ).
    zcerp_cl_99_showcase=>toolbar( page = page title = `AI ERP Showcase` icon = `sap-icon://factory`
        back = COND #( WHEN client->check_app_prev_stack( ) = abap_true THEN client->_event_nav_app_leave( ) ) ).

    DATA(box) = zcerp_cl_99_showcase=>workspace( page = page app = `ZCERP_CL_EWM_PACK_APP`
        title = `Packing station` ).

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
                )->a( n = `submit` v = client->_event( `STATION` )
        )->end(

        )->ele( `VBox`
            )->a( n = `class` v = `sapUiSmallMarginEnd`
            )->tag( `Label`
                )->a( n = `text`     v = `Work center`
                )->a( n = `labelFor` v = `workstation`
            )->tag( `Input`
                )->a( n = `id`     v = `workstation`
                )->a( n = `value`  v = client->_bind( workstation )
                )->a( n = `width`  v = `9rem`
                )->a( n = `submit` v = client->_event( `STATION` )
        )->end(

        )->tag( `Button`
            )->a( n = `text`  v = `Sign on`
            )->a( n = `icon`  v = `sap-icon://visits`
            )->a( n = `press` v = client->_event( `STATION` )
            )->a( n = `class` v = `sapUiSmallMarginEnd`
        )->tag( `Title`
            )->a( n = `text`    v = client->_bind( station_title )
            )->a( n = `visible` v = client->_bind( has_station ) ).

    strip->set_output( client      = client
                       view        = box
                       style_class = `sapUiSmallMarginTop` ).

    DATA(work) = box->ele( `VBox`
        )->a( n = `visible` v = client->_bind( has_station ) ).

    DATA(work_row) = work->ele( `HBox`
        )->a( n = `alignItems` v = `End`
        )->a( n = `wrap`       v = `Wrap`
        )->a( n = `class`      v = `sapUiSmallMarginTop` ).

    DATA(work_box) = work_row->ele( `VBox`
        )->a( n = `class` v = `sapUiSmallMarginEnd`
        )->tag( `Label`
            )->a( n = `text` v = `Handling unit or delivery` ).
    z2ui5_cl_cci_scan_input=>render(
        view          = work_box
        id            = `scan_work`
        value         = client->_bind( scan_work )
        placeholder   = `scan or enter`
        width         = `18rem`
        selectonfocus = `true`
        submit        = client->_event( `WORK` ) ).

    work_row->tag( `Button`
        )->a( n = `text`  v = `Read`
        )->a( n = `icon`  v = `sap-icon://bar-code`
        )->a( n = `type`  v = `Emphasized`
        )->a( n = `press` v = client->_event( `WORK` )
        )->a( n = `class` v = `sapUiSmallMarginEnd`
        )->tag( `Button`
            )->a( n = `text`  v = `Next`
            )->a( n = `icon`  v = `sap-icon://refresh`
            )->a( n = `press` v = client->_event( `NEXT` ) ).

    DATA(columns) = work->ele( `HBox`
        )->a( n = `wrap`  v = `Wrap`
        )->a( n = `class` v = `sapUiSmallMarginTop` ).

    columns->ele( `VBox`
        )->a( n = `width` v = `46rem`
        )->a( n = `class` v = `sapUiSmallMarginEnd`

        )->ele( `Table`
            )->a( n = `items`      v = client->_bind( t_row )
            )->a( n = `headerText` v = client->_bind( work_title )
            )->a( n = `noDataText` v = `Nothing to pack`

            )->ele( `columns`
                )->ele( `Column`
                    )->tag( `Text`
                        )->a( n = `text` v = `Product`
                )->end(
                )->ele( `Column`
                    )->a( n = `width` v = `8rem`

                    )->tag( `Text`
                        )->a( n = `text` v = `Batch`
                )->end(
                )->ele( `Column`
                    )->a( n = `width`  v = `6rem`
                    )->a( n = `hAlign` v = `End`

                    )->tag( `Text`
                        )->a( n = `text` v = `Open`
                )->end(
                )->ele( `Column`
                    )->a( n = `width` v = `4rem`

                    )->tag( `Text`
                        )->a( n = `text` v = `Unit`
                )->end(
                )->ele( `Column`
                    )->a( n = `width` v = `12rem`

                    )->tag( `Text`
                        )->a( n = `text` v = `Handling Unit`
                )->end(
            )->end(

            )->ele( `items`
                )->ele( `ColumnListItem`
                    )->ele( `cells`
                        )->tag( `ObjectIdentifier`
                            )->a( n = `title` v = `{PRODUCT}`
                            )->a( n = `text`  v = `{DESCRIPTION}`
                        )->tag( `Text`
                            )->a( n = `text` v = `{BATCH}`
                        )->tag( `Text`
                            )->a( n = `text` v = `{QUANTITY}`
                        )->tag( `Text`
                            )->a( n = `text` v = `{UNIT}`
                        )->tag( `Text`
                            )->a( n = `text` v = `{SOURCE_HU}` ).

    DATA(pack) = columns->ele( `VBox`
        )->a( n = `width` v = `30rem` ).

    pack->tag( `Title`
        )->a( n = `text` v = client->_bind( package_title ) ).

    pack->tag( `Label`
        )->a( n = `text`     v = `Packaging material for a new package`
        )->a( n = `labelFor` v = `packaging`
        )->a( n = `class`    v = `sapUiSmallMarginTop` ).
    pack->ele( `HBox`
        )->a( n = `alignItems` v = `Center`

        )->ele( `ComboBox`
            )->a( n = `id`    v = `packaging`
            )->a( n = `selectedKey` v = client->_bind( packaging_key )
            )->a( n = `value`       v = client->_bind( packaging )
            )->a( n = `items`       v = client->_bind( t_packaging )
            )->a( n = `width`       v = `18rem`
            )->a( n = `class`       v = `sapUiSmallMarginEnd`
            )->tag( n = `Item` ns = `core`
                )->a( n = `key`  v = `{KEY}`
                )->a( n = `text` v = `{TEXT}`
        )->end(
        )->tag( `Button`
            )->a( n = `text`  v = `New package`
            )->a( n = `icon`  v = `sap-icon://add-product`
            )->a( n = `press` v = client->_event( `PACKAGE_NEW` ) ).

    DATA(product_row) = pack->ele( `HBox`
        )->a( n = `alignItems` v = `End`
        )->a( n = `class`      v = `sapUiSmallMarginTop` ).

    DATA(product_box) = product_row->ele( `VBox`
        )->a( n = `class` v = `sapUiSmallMarginEnd`
        )->tag( `Label`
            )->a( n = `text` v = `Scan product` ).
    z2ui5_cl_cci_scan_input=>render(
        view          = product_box
        id            = `scan_product`
        value         = client->_bind( scan_product )
        placeholder   = `Product, GTIN or GS1 label`
        width         = `18rem`
        selectonfocus = `true`
        submit        = client->_event( `PRODUCT` ) ).

    product_row->ele( `VBox`
        )->tag( `Label`
            )->a( n = `text`     v = `Quantity`
            )->a( n = `labelFor` v = `quantity`
        )->tag( `Input`
            )->a( n = `id`     v = `quantity`
            )->a( n = `value`  v = client->_bind( quantity )
            )->a( n = `width`  v = `6rem`
            )->a( n = `submit` v = client->_event( `PRODUCT` ) ).

    pack->ele( `HBox`
        )->a( n = `alignItems` v = `End`
        )->a( n = `class`      v = `sapUiSmallMarginTop`

        )->ele( `VBox`
            )->a( n = `class` v = `sapUiSmallMarginEnd`
            )->tag( `Label`
                )->a( n = `text`     v = `Weight in kg`
                )->a( n = `labelFor` v = `weight`
            )->tag( `Input`
                )->a( n = `id`             v = `weight`
                )->a( n = `value`          v = client->_bind( weight )
                )->a( n = `valueState`     v = client->_bind( weight_state )
                )->a( n = `valueStateText` v = `A weight like 2,4`
                )->a( n = `width`          v = `8rem`
                )->a( n = `submit`         v = client->_event( `CLOSE` )
        )->end(

        )->tag( `Button`
            )->a( n = `text`    v = `Close and print label`
            )->a( n = `icon`    v = `sap-icon://print`
            )->a( n = `type`    v = `Emphasized`
            )->a( n = `enabled` v = client->_bind( can_close )
            )->a( n = `press`   v = client->_event( `CLOSE` ) ).

    pack->ele( `List`
        )->a( n = `headerText` v = `Packages`
        )->a( n = `items`      v = client->_bind( t_package )
        )->a( n = `noDataText` v = `None yet`
        )->a( n = `class`      v = `sapUiSmallMarginTop`

        )->tag( `StandardListItem`
            )->a( n = `title`       v = `{HU}`
            )->a( n = `description` v = `{PACKAGING}: {CONTENT}`
            )->a( n = `info`        v = `{STATUS}`
            )->a( n = `infoState`   v = `{STATE}`
            )->a( n = `icon`        v = `sap-icon://product`
            )->a( n = `type`        v = `Active`
            )->a( n = `press`       v = client->_event( val = `PACKAGE` arg = `${HU}` ) ).

    client->view_display( view->stringify( ) ).

  ENDMETHOD.

  METHOD on_event.

    TRY.
        CASE client->get_event( ).
          WHEN `STATION`.
            station_sign_on( ).
          WHEN `WORK`.
            work_load( condense( scan_work ) ).
          WHEN `NEXT`.
            work_clear( ).
            strip->set( `Scan the next handling unit or delivery.` ).
          WHEN `PACKAGE_NEW`.
            IF package_new( ) = abap_true.
              strip->set( val  = |Package { package } is created - now scan the products.|
                          type = `Success` ).
            ENDIF.
          WHEN `PRODUCT`.
            product_pack( ).
          WHEN `CLOSE`.
            " Enter in the weight field reaches the backend while the button is disabled
            IF can_close = abap_true.
              package_close( ).
            ELSE.
              strip->set( val  = `No package is open that holds anything.`
                          type = `Warning` ).
            ENDIF.
          WHEN `PACKAGE`.
            package_select( client->get_event_arg( ) ).
        ENDCASE.
      CATCH cx_root INTO DATA(lx_error).
        strip->set( val  = lx_error->get_text( )
                    type = `Error` ).
    ENDTRY.

  ENDMETHOD.

  METHOD station_sign_on.

    CLEAR: station, t_packaging, packaging, packaging_key, station_title, mt_package, t_package, package.
    has_station = abap_false.
    work_clear( ).
    strip->clear( ).

    source->station_read( EXPORTING warehouse   = to_upper( condense( warehouse ) )
                                    workstation = to_upper( condense( workstation ) )
                          IMPORTING station     = DATA(ls_station)
                                    packagings  = DATA(lt_packaging)
                                    messages    = DATA(lt_message) ).
    IF lt_message IS NOT INITIAL OR ls_station IS INITIAL.
      strip->set_texts( val  = lt_message
                        type = `Error` ).
      RETURN.
    ENDIF.

    station     = ls_station.
    warehouse   = station-warehouse.
    workstation = station-workstation.
    LOOP AT lt_packaging INTO DATA(ls_packaging).
      INSERT VALUE #( key  = ls_packaging-material
                      text = |{ ls_packaging-material } - { ls_packaging-description }| ) INTO TABLE t_packaging.
    ENDLOOP.
    IF t_packaging IS NOT INITIAL.
      packaging_key = t_packaging[ 1 ]-key.
      packaging     = t_packaging[ 1 ]-text.
    ENDIF.

    station_title = |Work center { station-workstation }, bin { station-bin }|.
    IF station-description IS NOT INITIAL.
      station_title = |{ station-description } - { station_title }|.
    ENDIF.
    has_station = abap_true.
    rows_set( ).
    strip->set( `Scan a handling unit or delivery that came to the packing desk.` ).

  ENDMETHOD.

  METHOD work_clear.

    CLEAR: scan_work, work_title, t_row, mt_item, mv_work, scan_product, weight.
    quantity     = `1`.
    weight_state = `None`.
    rows_set( ).

  ENDMETHOD.

  METHOD work_load.

    IF has_station = abap_false.
      strip->set( val  = `Sign on at the work center first.`
                  type = `Warning` ).
      RETURN.
    ENDIF.
    IF value IS INITIAL.
      strip->set( val  = `Scan a handling unit or a delivery.`
                  type = `Warning` ).
      RETURN.
    ENDIF.

    source->work_read( EXPORTING station   = station
                                 value     = value
                       IMPORTING kind      = DATA(lv_kind)
                                 reference = DATA(lv_reference)
                                 items     = DATA(lt_item)
                                 messages  = DATA(lt_message) ).
    IF lt_message IS NOT INITIAL.
      strip->set_texts( val  = lt_message
                        type = `Error` ).
      RETURN.
    ENDIF.

    mv_work = value.
    mt_item = lt_item.
    work_title = COND #( WHEN lv_kind = zcerp_if_ewm_pack_source=>c_work-delivery
                         THEN |Delivery { lv_reference }|
                         ELSE |Handling Unit { lv_reference }| ).
    rows_set( ).
    IF mt_item IS INITIAL.
      strip->set( val  = |{ work_title }: everything is packed.|
                  type = `Success` ).
    ELSE.
      strip->set( |{ work_title }: { lines( mt_item ) } items to pack - scan a product.| ).
    ENDIF.

  ENDMETHOD.

  METHOD package_new.

    DATA(lv_material) = packaging_of( key  = packaging_key
                                      text = packaging ).
    source->package_create( EXPORTING station       = station
                                      packaging     = lv_material
                            IMPORTING handling_unit = DATA(lv_hu)
                                      messages      = DATA(lt_message) ).
    IF lt_message IS NOT INITIAL OR lv_hu IS INITIAL.
      strip->set_texts( val  = lt_message
                        type = `Error` ).
      RETURN.
    ENDIF.

    INSERT VALUE #( hu        = lv_hu
                    packaging = lv_material ) INTO mt_package INDEX 1.
    package = lv_hu.
    CLEAR weight.
    weight_state = `None`.
    rows_set( ).
    result = abap_true.

  ENDMETHOD.

  METHOD product_pack.

    DATA ls_scan TYPE ty_s_scan.

    IF mt_item IS INITIAL.
      strip->set( val  = `First scan a handling unit or delivery that still holds something.`
                  type = `Warning` ).
      RETURN.
    ENDIF.
    DATA(lv_scan) = condense( scan_product ).
    IF lv_scan IS INITIAL.
      RETURN.
    ENDIF.

    TRY.
        DATA(ls_parsed) = NEW z2ui5_cl_mob_scan( )->parse( lv_scan ).
        DATA(lt_token) = NEW z2ui5_cl_mob_scan_classify( source->lookup( ) )->classify(
            iv_warehouse = station-warehouse
            is_scan      = ls_parsed
            it_kind      = VALUE #( ( z2ui5_if_mob_types=>c_kind-product )
                                    ( z2ui5_if_mob_types=>c_kind-batch ) ) ).
      CATCH z2ui5_cx_mob_error INTO DATA(lx_scan).
        strip->set( val  = lx_scan->get_text( )
                    type = `Error` ).
        RETURN.
    ENDTRY.
    ls_scan = scan_of( lt_token ).
    " what the warehouse does not know as a product is looked for as typed
    IF ls_scan-product IS INITIAL.
      ls_scan-product = to_upper( lv_scan ).
    ENDIF.

    DATA(lv_quantity) = ls_scan-quantity.
    IF lv_quantity <= 0.
      lv_quantity = number_of( quantity ).
    ENDIF.
    IF lv_quantity <= 0.
      strip->set( val  = |"{ quantity }" is not a quantity.|
                  type = `Error` ).
      RETURN.
    ENDIF.

    item_find( EXPORTING items    = mt_item
                         scan     = ls_scan
                         quantity = lv_quantity
               IMPORTING index    = DATA(lv_index)
                         message  = DATA(lv_message) ).
    IF lv_index = 0.
      strip->set( val  = lv_message
                  type = `Error` ).
      RETURN.
    ENDIF.
    DATA(ls_item) = mt_item[ lv_index ].

    " no open package: the first scan creates one
    IF package IS INITIAL.
      IF package_new( ) = abap_false.
        RETURN.
      ENDIF.
    ENDIF.

    source->item_pack( EXPORTING station  = station
                                 item     = ls_item
                                 quantity = lv_quantity
                                 package  = package
                       IMPORTING messages = DATA(lt_message) ).
    IF lt_message IS NOT INITIAL.
      strip->set_texts( val  = lt_message
                        type = `Error` ).
      RETURN.
    ENDIF.

    ASSIGN mt_package[ hu = package ] TO FIELD-SYMBOL(<ls_package>).
    IF sy-subrc = 0.
      ASSIGN <ls_package>-t_packed[ product = ls_item-product
                                    unit    = ls_item-unit ] TO FIELD-SYMBOL(<ls_packed>).
      IF sy-subrc = 0.
        <ls_packed>-quantity = <ls_packed>-quantity + lv_quantity.
      ELSE.
        INSERT VALUE #( product  = ls_item-product
                        quantity = lv_quantity
                        unit     = ls_item-unit ) INTO TABLE <ls_package>-t_packed.
      ENDIF.
    ENDIF.

    CLEAR scan_product.
    quantity = `1`.
    DATA(lv_done) = |{ zabaputil_cl_util_util_context=>conv_number_to_string_short( lv_quantity ) } { ls_item-unit } { ls_item-product } packed into { package }.|.

    " what is left, as the warehouse says it
    work_load( mv_work ).
    IF mt_item IS INITIAL.
      strip->set( val  = |{ lv_done } Everything is packed - enter the weight and close.|
                  type = `Success` ).
    ELSE.
      strip->set( val  = lv_done
                  type = `Success` ).
    ENDIF.
    rows_set( ).

  ENDMETHOD.

  METHOD package_close.

    DATA(lv_weight) = number_of( weight ).
    IF lv_weight <= 0.
      weight_state = `Error`.
      strip->set( val  = `Enter the weight in kg.`
                  type = `Error` ).
      RETURN.
    ENDIF.
    weight_state = `None`.

    source->package_close( EXPORTING station       = station
                                     handling_unit = package
                                     weight        = lv_weight
                                     weight_unit   = `KG`
                           IMPORTING warnings      = DATA(lt_warning)
                                     messages      = DATA(lt_message) ).
    IF lt_message IS NOT INITIAL.
      strip->set_texts( val  = lt_message
                        type = `Error` ).
      RETURN.
    ENDIF.

    ASSIGN mt_package[ hu = package ] TO FIELD-SYMBOL(<ls_package>).
    IF sy-subrc = 0.
      <ls_package>-closed = abap_true.
      <ls_package>-weight = lv_weight.
    ENDIF.

    DATA(lv_text) = |Package { package } is closed, { zabaputil_cl_util_util_context=>conv_number_to_string_short( lv_weight ) } kg.|.
    CLEAR: package, weight.
    rows_set( ).
    IF lt_warning IS NOT INITIAL.
      strip->set( val  = |{ lv_text } { concat_lines_of( table = lt_warning
                                                          sep   = ` ` ) }|
                  type = `Warning` ).
    ELSE.
      strip->set( val  = |{ lv_text } The label is at the printer.|
                  type = `Success` ).
    ENDIF.

  ENDMETHOD.

  METHOD package_select.

    ASSIGN mt_package[ hu = hu ] TO FIELD-SYMBOL(<ls_package>).
    IF sy-subrc <> 0.
      RETURN.
    ENDIF.
    IF <ls_package>-closed = abap_true.
      strip->set( val  = |Package { hu } is closed.|
                  type = `Warning` ).
      RETURN.
    ENDIF.

    package = hu.
    CLEAR weight.
    weight_state = `None`.
    rows_set( ).
    strip->set( |Package { hu } is open again - continue scanning.| ).

  ENDMETHOD.

  METHOD rows_set.

    CLEAR: t_row, t_package.

    LOOP AT mt_item INTO DATA(ls_item).
      INSERT VALUE #( source_hu   = ls_item-source_hu
                      product     = ls_item-product
                      description = ls_item-description
                      batch       = ls_item-batch
                      quantity    = zabaputil_cl_util_util_context=>conv_number_to_string_short( ls_item-quantity )
                      unit        = ls_item-unit ) INTO TABLE t_row.
    ENDLOOP.

    LOOP AT mt_package INTO DATA(ls_package).
      DATA(ls_row) = VALUE ty_s_package_row( hu        = ls_package-hu
                                             packaging = ls_package-packaging
                                             content   = content_text( ls_package-t_packed ) ).
      IF ls_package-closed = abap_true.
        ls_row-status = |closed, { zabaputil_cl_util_util_context=>conv_number_to_string_short( ls_package-weight ) } kg|.
        ls_row-state  = `Success`.
      ELSEIF ls_package-hu = package.
        ls_row-status = `open, current`.
        ls_row-state  = `Warning`.
      ELSE.
        ls_row-status = `open`.
        ls_row-state  = `None`.
      ENDIF.
      INSERT ls_row INTO TABLE t_package.
    ENDLOOP.

    IF package IS INITIAL.
      package_title = `No package open - the first scan creates one`.
      can_close = abap_false.
    ELSE.
      package_title = |Package { package }|.
      ASSIGN mt_package[ hu = package ] TO FIELD-SYMBOL(<ls_current>).
      can_close = xsdbool( sy-subrc = 0 AND <ls_current>-t_packed IS NOT INITIAL ).
    ENDIF.

  ENDMETHOD.

  METHOD scan_of.

    DATA lv_element TYPE i.

    " the product, and with it what the same label says
    LOOP AT tokens INTO DATA(ls_token) WHERE kind = z2ui5_if_mob_types=>c_kind-product.
      result-product = to_upper( ls_token-value ).
      result-unit    = ls_token-unit.
      lv_element     = ls_token-element.
      EXIT.
    ENDLOOP.

    " a batch is taken from a label only - a plain value the warehouse does
    " not know comes back as a batch, but it was meant as a product
    LOOP AT tokens INTO ls_token WHERE kind = z2ui5_if_mob_types=>c_kind-batch AND ai IS NOT INITIAL.
      result-batch = to_upper( ls_token-value ).
      EXIT.
    ENDLOOP.

    LOOP AT tokens INTO ls_token WHERE kind = z2ui5_if_mob_types=>c_kind-quantity.
      IF ls_token-element <> lv_element OR lv_element = 0.
        result-quantity = number_of( ls_token-value ).
        IF ls_token-unit IS NOT INITIAL.
          result-unit = ls_token-unit.
        ENDIF.
        EXIT.
      ENDIF.
    ENDLOOP.
    IF result-quantity < 0.
      result-quantity = 0.
    ENDIF.

  ENDMETHOD.

  METHOD item_find.

    DATA lv_left TYPE zcerp_if_ewm_pack_source=>ty_quantity.

    CLEAR: index, message.

    DATA(lv_product) = to_upper( condense( scan-product ) ).
    DATA(lv_batch)   = to_upper( condense( scan-batch ) ).

    LOOP AT items INTO DATA(ls_item).
      IF to_upper( ls_item-product ) <> lv_product.
        CONTINUE.
      ENDIF.
      IF lv_batch IS NOT INITIAL AND to_upper( ls_item-batch ) <> lv_batch.
        CONTINUE.
      ENDIF.
      lv_left = lv_left + ls_item-quantity.
      IF ls_item-quantity >= quantity.
        index = sy-tabix.
        RETURN.
      ENDIF.
    ENDLOOP.

    IF lv_left > 0.
      message = |{ lv_product }: only { zabaputil_cl_util_util_context=>conv_number_to_string_short( lv_left ) } open in one item - choose a smaller quantity.|.
    ELSEIF lv_batch IS NOT INITIAL.
      message = |{ lv_product } in batch { lv_batch } is not to be packed here.|.
    ELSE.
      message = |{ lv_product } is not to be packed here.|.
    ENDIF.

  ENDMETHOD.

  METHOD number_of.

    DATA(lv_text) = replace( val  = condense( CONV string( val ) )
                             sub  = `,`
                             with = `.` ).
    result = -1.
    IF lv_text IS INITIAL OR lv_text CN `0123456789.` OR count( val = lv_text
                                                               sub = `.` ) > 1
        OR strlen( lv_text ) > 12 OR lv_text = `.`.
      RETURN.
    ENDIF.
    result = lv_text.

  ENDMETHOD.

  METHOD packaging_of.

    result = to_upper( condense( CONV string( key ) ) ).
    IF result IS NOT INITIAL.
      RETURN.
    ENDIF.
    result = to_upper( condense( CONV string( text ) ) ).
    DATA(lv_at) = find( val = result
                        sub = ` - ` ).
    IF lv_at > 0.
      result = condense( substring( val = result
                                    len = lv_at ) ).
    ENDIF.

  ENDMETHOD.

  METHOD content_text.

    LOOP AT packed INTO DATA(ls_packed).
      DATA(lv_part) = |{ zabaputil_cl_util_util_context=>conv_number_to_string_short( ls_packed-quantity ) } { ls_packed-unit } { ls_packed-product }|.
      result = COND #( WHEN result IS INITIAL THEN lv_part ELSE |{ result }, { lv_part }| ).
    ENDLOOP.
    IF result IS INITIAL.
      result = `empty`.
    ENDIF.

  ENDMETHOD.

ENDCLASS.
