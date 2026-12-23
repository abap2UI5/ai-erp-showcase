"! <p class="shorttext synchronized" lang="en">Transfer posting - the app</p>
"!
"! Start with: <em>?app_start=zcerp_cl_im_move_app</em>
"! (with <em>&source=demo</em> for the sample data, without a system, and
"! <em>&material=...&plant=...&location=...&batch=...</em> to come from a
"! row of the stock overview - they fill the select-options)
"!
"! One posting in a few taps: find the stock of a material - material,
"! plant, storage location and batch are select-options of ui-toolkit,
"! material and plant required -, tap the row to
"! post from, choose what to do - storage location to storage location,
"! plant to plant, change the stock type, goods issue to a cost center or
"! an order or a reservation - give the quantity and the target, check,
"! post. The material document is shown and the stock read again. The
"! screen and the code are English.
"!
"! Which movement type is posted for each kind is a setting
"! (zcerp_cl_im_move_settings). Serial numbers of
"! the quantity are typed or scanned in the popup of
"! zcerp_cl_99_serial_popup=>enter( ). The stock overview opens the app
"! for one of its rows with factory( ).
"!
"! Stock and postings come from a <em>zcerp_if_im_move_source</em>:
"! zcerp_cl_im_move_source_live, which reads and posts through business-api.
"! With <em>source=demo</em> business-api answers with its mock
"! (zcerp_cl_99_app, the common entry, in every roundtrip): the stock of plant 1000
"! of the sample data, P-100 in its storage locations 0001 and 0002 to begin
"! with; a posting is kept for the user until the app is started anew.
CLASS zcerp_cl_im_move_app DEFINITION
  INHERITING FROM zcerp_cl_99_app
  PUBLIC
  FINAL
  CREATE PUBLIC.

  PUBLIC SECTION.

    CONSTANTS:
      "! What the user wants to do - the keys of the choice on the screen
      BEGIN OF cs_kind,
        location   TYPE string VALUE `LOCATION`,
        plant      TYPE string VALUE `PLANT`,
        stock_type TYPE string VALUE `STOCK_TYPE`,
        issue      TYPE string VALUE `ISSUE`,
      END OF cs_kind.

    CONSTANTS:
      "! Who receives a goods issue
      BEGIN OF cs_receiver,
        cost_center TYPE string VALUE `COST_CENTER`,
        order       TYPE string VALUE `ORDER`,
        reservation TYPE string VALUE `RESERVATION`,
      END OF cs_receiver.

    " ONLY bound data here - PUBLIC attributes are serialized every roundtrip
    TYPES:
      BEGIN OF ty_s_row,
        id           TYPE string,
        material     TYPE string,
        description  TYPE string,
        plant        TYPE string,
        location     TYPE string,
        batch        TYPE string,
        unrestricted TYPE string,
        inspection   TYPE string,
        blocked      TYPE string,
        unit         TYPE string,
        " Active for the row to post from, Navigation for the others
        highlight    TYPE string,
      END OF ty_s_row,
      BEGIN OF ty_s_key,
        key  TYPE string,
        text TYPE string,
      END OF ty_s_key.
    TYPES ty_t_row TYPE STANDARD TABLE OF ty_s_row WITH EMPTY KEY.
    TYPES ty_t_key TYPE STANDARD TABLE OF ty_s_key WITH EMPTY KEY.

    " the search: select-options for material, plant, storage location
    " and batch (ui-toolkit), with the selection variants of the app
    DATA selection     TYPE REF TO z2ui5_cl_utk_var_filter.
    DATA t_row         TYPE ty_t_row.
    DATA list_title    TYPE string.

    " the row to post from
    DATA has_pick      TYPE abap_bool.
    DATA pick_title    TYPE string.
    DATA pick_text     TYPE string.

    " the posting
    DATA kind          TYPE string VALUE `LOCATION`.
    DATA is_plant      TYPE abap_bool.
    DATA is_stock_type TYPE abap_bool.
    DATA is_issue      TYPE abap_bool.
    DATA has_target    TYPE abap_bool VALUE abap_true.
    DATA quantity      TYPE string.
    DATA unit          TYPE string.
    DATA to_plant      TYPE string.
    DATA to_location   TYPE string.
    DATA t_location    TYPE ty_t_key.
    DATA stock_move    TYPE string VALUE `321`.
    DATA t_stock_move  TYPE ty_t_key.
    DATA receiver_kind TYPE string VALUE `COST_CENTER`.
    DATA receiver      TYPE string.
    DATA is_reservation TYPE abap_bool.
    DATA reservation_item TYPE string.
    " the serial numbers of the posting, in words
    DATA serial_text   TYPE string.

    "! The app for one row of stock - the stock overview opens it so
    "! @parameter source_kind | demo: the sample data of business-api - else the system
    CLASS-METHODS factory
      IMPORTING
        source_kind   TYPE string
        material      TYPE string
        plant         TYPE string
        location      TYPE string OPTIONAL
        batch         TYPE string OPTIONAL
      RETURNING
        VALUE(result) TYPE REF TO zcerp_cl_im_move_app.

    "! The movement type of what the user chose
    "! @parameter kind       | one of cs_kind
    "! @parameter stock_move | for cs_kind-stock_type: 321, 322, 343 or 344
    "! @parameter receiver   | for cs_kind-issue: one of cs_receiver
    CLASS-METHODS movement_of
      IMPORTING
        kind          TYPE string
        stock_move    TYPE string OPTIONAL
        receiver      TYPE string OPTIONAL
      RETURNING
        VALUE(result) TYPE string.

    "! What a movement type takes its quantity from: the quality inspection
    "! stock for 321, the blocked stock for 343, the unrestricted stock else
    CLASS-METHODS available_of
      IMPORTING
        stock         TYPE zcerp_if_im_move_source=>ty_s_stock
        movement_type TYPE string
      RETURNING
        VALUE(result) TYPE zcerp_if_im_move_source=>ty_quantity.

    "! A quantity the user typed - a decimal comma or point, no thousands
    "! separator; -1 for what is not a quantity
    CLASS-METHODS quantity_of
      IMPORTING
        val           TYPE clike
      RETURNING
        VALUE(result) TYPE zcerp_if_im_move_source=>ty_quantity.

    "! What is wrong with a posting before it is sent: no quantity, more
    "! than the stock has, no target or the target is the source
    "! @parameter stock | the row the posting takes from
    "! @parameter result | the messages - empty: the posting can go
    CLASS-METHODS posting_check
      IMPORTING
        posting       TYPE zcerp_if_im_move_source=>ty_s_posting
        stock         TYPE zcerp_if_im_move_source=>ty_s_stock
      RETURNING
        VALUE(result) TYPE string_table.

  PROTECTED SECTION.
    METHODS app_main REDEFINITION.
    "! Started on its own every session begins with the same stock - opened
    "! from the stock overview, it goes on with that one's, also on the
    "! system, where no source is handed over
    METHODS begins_anew REDEFINITION.
    DATA client      TYPE REF TO z2ui5_if_client.
    " demo: the sample data of business-api - anything else: the system
    " the source lives as long as the app
    DATA mo_source   TYPE REF TO zcerp_if_im_move_source.
    " storage location to storage location chosen
    DATA is_location TYPE abap_bool VALUE abap_true.
    DATA mt_stock    TYPE zcerp_if_im_move_source=>ty_t_stock.
    DATA ms_pick     TYPE zcerp_if_im_move_source=>ty_s_stock.
    DATA mt_movement TYPE zcerp_if_im_move_source=>ty_t_movement.
    " the movement type posted for each kind of posting
    DATA mt_movement_set TYPE zcerp_if_im_move_source=>ty_t_movement_set.
    " the serial numbers of the posting
    DATA mt_serial   TYPE string_table.
    " material, plant, storage location and batch came with factory( )
    DATA mv_preset   TYPE abap_bool.
    " what factory( ) or the start parameters hand over - the first values
    " of the selection
    DATA mv_material TYPE string.
    DATA mv_plant    TYPE string.
    DATA mv_location TYPE string.
    DATA mv_batch    TYPE string.

    METHODS serials_set
      IMPORTING
        serials TYPE string_table.

    METHODS view_display.
    METHODS on_event.
    METHODS stock_load.
    METHODS pick
      IMPORTING
        id TYPE string.
    METHODS kind_set.
    METHODS locations_load.
    METHODS movements_load.
    METHODS posting_get
      RETURNING
        VALUE(result) TYPE zcerp_if_im_move_source=>ty_s_posting.
    METHODS check
      RETURNING
        VALUE(result) TYPE abap_bool.
    METHODS post.
    METHODS movement_text
      IMPORTING
        movement_type TYPE string
      RETURNING
        VALUE(result) TYPE string.

  PRIVATE SECTION.
ENDCLASS.


CLASS zcerp_cl_im_move_app IMPLEMENTATION.

  METHOD begins_anew.

    result = xsdbool( on_its_own = abap_true AND mv_preset = abap_false ).

  ENDMETHOD.

  METHOD app_main.

    me->client = client.

    IF client->check_on_init( ).
      IF mv_preset = abap_false.
        mv_material = client->get_start_param( `material` ).
        mv_plant    = client->get_start_param( `plant` ).
        mv_location = client->get_start_param( `location` ).
        mv_batch    = client->get_start_param( `batch` ).
      ENDIF.
      IF mo_source IS NOT BOUND.
        mo_source = NEW zcerp_cl_im_move_source_live( ).
      ENDIF.
      movements_load( ).

      " coming from one row of the stock overview: that row is the source
      DATA(lv_from_row) = xsdbool( mv_material IS NOT INITIAL AND mv_plant IS NOT INITIAL ).
      IF lv_from_row = abap_false.
        IF mv_material IS INITIAL.
          mv_material = sample( `IM_MATERIAL` ).
        ENDIF.
        IF mv_plant IS INITIAL.
          mv_plant = user_default( `WRK` ).
        ENDIF.
      ENDIF.

      selection = z2ui5_cl_utk_var_filter=>factory_by_fields(
          fields = VALUE #( ( name = `MATERIAL` label = `Material` )
                            ( name = `PLANT`    label = `Plant` )
                            ( name = `LOCATION` label = `Storage location` )
                            ( name = `BATCH`    label = `Batch` ) )
          langu  = `E`
          app    = zabaputil_cl_util_util_context=>rtti_get_classname_by_ref( me ) ).
      selection->set_value( name  = `MATERIAL`
                            val   = mv_material
                            upper = abap_true ).
      selection->set_value( name  = `PLANT`
                            val   = mv_plant
                            upper = abap_true ).
      selection->set_value( name  = `LOCATION`
                            val   = mv_location
                            upper = abap_true ).
      selection->set_value( name  = `BATCH`
                            val   = mv_batch
                            upper = abap_true ).

      IF lv_from_row = abap_true.
        stock_load( ).
        IF lines( t_row ) = 1.
          pick( t_row[ 1 ]-id ).
        ENDIF.
      ELSEIF mv_material IS NOT INITIAL AND mv_plant IS NOT INITIAL.
        stock_load( ).
      ELSE.
        strip->set( `Enter a material and a plant and read the stock.` ).
      ENDIF.
      view_display( ).
    ELSEIF client->check_on_navigated( ).
      " back from the serial numbers, from the table maintenance or from
      " the dialog of a select-option
      DATA(lo_prev) = client->get_app_prev( ).
      IF lo_prev IS INSTANCE OF z2ui5_cl_utk_pop_textedit.
        zcerp_cl_99_serial_popup=>result( EXPORTING app       = lo_prev
                                          IMPORTING serials   = DATA(lt_serial)
                                                    confirmed = DATA(lv_confirmed) ).
        IF lv_confirmed = abap_true.
          serials_set( lt_serial ).
        ENDIF.
      ELSE.
        selection->main( client ).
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
        )->a( n = `xmlns:mvc`    v = `sap.ui.core.mvc`
        )->a( n = `xmlns:core`   v = `sap.ui.core`
        )->a( n = `displayBlock` v = `true`
        )->a( n = `height`       v = `100%`

        )->ele( `Page`
            )->a( n = `class` v = `erpPage erpWork` ).
    zcerp_cl_99_showcase=>toolbar( page = page title = `AI ERP Showcase` icon = `sap-icon://factory`
        back = COND #( WHEN client->check_app_prev_stack( ) = abap_true THEN client->_event_nav_app_leave( ) ) ).

    DATA(box) = zcerp_cl_99_showcase=>workspace( page = page app = `ZCERP_CL_IM_MOVE_APP`
        title = `Transfer posting` ).

    selection->set_output( client = client
                           view   = box ).

    box->ele( `HBox`
        )->a( n = `alignItems` v = `End`
        )->a( n = `wrap`       v = `Wrap`
        )->tag( `Button`
            )->a( n = `text`  v = `Read stock`
            )->a( n = `icon`  v = `sap-icon://search`
            )->a( n = `type`  v = `Emphasized`
            )->a( n = `press` v = client->_event( `SEARCH` ) ).

    strip->set_output( client      = client
                       view        = box
                       style_class = `sapUiSmallMarginTop` ).

    box->ele( `Table`
        )->a( n = `items`      v = client->_bind( t_row )
        )->a( n = `headerText` v = client->_bind( list_title )
        )->a( n = `noDataText` v = `No stock - enter a material and a plant`
        )->a( n = `class`      v = `sapUiSmallMarginTop`

        )->ele( `columns`
            )->ele( `Column`
                )->a( n = `width` v = `8rem`

                )->tag( `Text`
                    )->a( n = `text` v = `Material`
            )->end(
            )->ele( `Column`
                )->tag( `Text`
                    )->a( n = `text` v = `Description`
            )->end(
            )->ele( `Column`
                )->a( n = `width` v = `5rem`

                )->tag( `Text`
                    )->a( n = `text` v = `Plant`
            )->end(
            )->ele( `Column`
                )->a( n = `width` v = `6rem`

                )->tag( `Text`
                    )->a( n = `text` v = `Storage location`
            )->end(
            )->ele( `Column`
                )->a( n = `width` v = `8rem`

                )->tag( `Text`
                    )->a( n = `text` v = `Batch`
            )->end(
            )->ele( `Column`
                )->a( n = `width`  v = `7rem`
                )->a( n = `hAlign` v = `End`

                )->tag( `Text`
                    )->a( n = `text` v = `Unrestricted`
            )->end(
            )->ele( `Column`
                )->a( n = `width`  v = `7rem`
                )->a( n = `hAlign` v = `End`

                )->tag( `Text`
                    )->a( n = `text` v = `Quality`
            )->end(
            )->ele( `Column`
                )->a( n = `width`  v = `7rem`
                )->a( n = `hAlign` v = `End`

                )->tag( `Text`
                    )->a( n = `text` v = `Blocked`
            )->end(
            )->ele( `Column`
                )->a( n = `width` v = `5rem`

                )->tag( `Text`
                    )->a( n = `text` v = `Unit`
            )->end(
        )->end(

        )->ele( `items`
            )->ele( `ColumnListItem`
                )->a( n = `type`      v = `Navigation`
                )->a( n = `highlight` v = `{HIGHLIGHT}`
                )->a( n = `press`     v = client->_event( val = `PICK` arg = `${ID}` )

                )->ele( `cells`
                    )->tag( `Text`
                        )->a( n = `text` v = `{MATERIAL}`
                    )->tag( `Text`
                        )->a( n = `text` v = `{DESCRIPTION}`
                    )->tag( `Text`
                        )->a( n = `text` v = `{PLANT}`
                    )->tag( `Text`
                        )->a( n = `text` v = `{LOCATION}`
                    )->tag( `Text`
                        )->a( n = `text` v = `{BATCH}`
                    )->tag( `Text`
                        )->a( n = `text` v = `{UNRESTRICTED}`
                    )->tag( `Text`
                        )->a( n = `text` v = `{INSPECTION}`
                    )->tag( `Text`
                        )->a( n = `text` v = `{BLOCKED}`
                    )->tag( `Text`
                        )->a( n = `text` v = `{UNIT}` ).

    DATA(panel) = box->ele( `Panel`
        )->a( n = `headerText` v = client->_bind( pick_title )
        )->a( n = `visible`    v = client->_bind( has_pick )
        )->a( n = `class`      v = `sapUiMediumMarginTop` ).

    panel->tag( `Text`
        )->a( n = `text`  v = client->_bind( pick_text )
        )->a( n = `class` v = `sapUiSmallMarginBottom` ).

    panel->ele( `SegmentedButton`
        )->a( n = `selectedKey`     v = client->_bind( kind )
        )->a( n = `selectionChange` v = client->_event( `KIND` )
        )->a( n = `class`           v = `sapUiSmallMarginBottom`
        )->ele( `items`
            )->tag( `SegmentedButtonItem`
                )->a( n = `key`  v = cs_kind-location
                )->a( n = `text` v = `Storage location to storage location`
            )->tag( `SegmentedButtonItem`
                )->a( n = `key`  v = cs_kind-plant
                )->a( n = `text` v = `Plant to plant`
            )->tag( `SegmentedButtonItem`
                )->a( n = `key`  v = cs_kind-stock_type
                )->a( n = `text` v = `Change stock type`
            )->tag( `SegmentedButtonItem`
                )->a( n = `key`  v = cs_kind-issue
                )->a( n = `text` v = `Goods issue` ).

    DATA(target) = panel->ele( `HBox`
        )->a( n = `alignItems` v = `End`
        )->a( n = `wrap`       v = `Wrap` ).

    target->ele( `VBox`
        )->a( n = `class` v = `sapUiSmallMarginEnd`
        )->tag( `Label`
            )->a( n = `text`     v = `Quantity`
            )->a( n = `labelFor` v = `quantity`
            )->a( n = `required` v = `true`
        )->ele( `HBox`
            )->a( n = `alignItems` v = `Center`
            )->tag( `Input`
                )->a( n = `id`     v = `quantity`
                )->a( n = `value`  v = client->_bind( quantity )
                )->a( n = `width`  v = `8rem`
                )->a( n = `submit` v = client->_event( `CHECK` )
            )->tag( `Text`
                )->a( n = `text`  v = client->_bind( unit )
                )->a( n = `class` v = `sapUiTinyMarginBegin` ).

    target->ele( `VBox`
        )->a( n = `class`   v = `sapUiSmallMarginEnd`
        )->a( n = `visible` v = client->_bind( is_plant )
        )->tag( `Label`
            )->a( n = `text`     v = `Receiving plant`
            )->a( n = `labelFor` v = `to_plant`
            )->a( n = `required` v = `true`
        )->tag( `Input`
            )->a( n = `id`     v = `to_plant`
            )->a( n = `value`  v = client->_bind( to_plant )
            )->a( n = `width`  v = `6rem`
            )->a( n = `change` v = client->_event( `TO_PLANT` ) ).

    target->ele( `VBox`
        )->a( n = `class`   v = `sapUiSmallMarginEnd`
        )->a( n = `visible` v = client->_bind( has_target )
        )->tag( `Label`
            )->a( n = `text`     v = `Receiving storage location`
            )->a( n = `labelFor` v = `to_location`
            )->a( n = `required` v = `true`
        )->ele( `Select`
            )->a( n = `id`          v = `to_location`
            )->a( n = `selectedKey` v = client->_bind( to_location )
            )->a( n = `items`       v = client->_bind( t_location )
            )->a( n = `width`       v = `16rem`
            )->tag( n = `Item` ns = `core`
                )->a( n = `key`  v = `{KEY}`
                )->a( n = `text` v = `{TEXT}` ).

    target->ele( `VBox`
        )->a( n = `class`   v = `sapUiSmallMarginEnd`
        )->a( n = `visible` v = client->_bind( is_stock_type )
        )->tag( `Label`
            )->a( n = `text`     v = `From - to`
            )->a( n = `labelFor` v = `stock_move`
        )->ele( `Select`
            )->a( n = `id`          v = `stock_move`
            )->a( n = `selectedKey` v = client->_bind( stock_move )
            )->a( n = `items`       v = client->_bind( t_stock_move )
            )->a( n = `width`       v = `20rem`
            )->tag( n = `Item` ns = `core`
                )->a( n = `key`  v = `{KEY}`
                )->a( n = `text` v = `{TEXT}` ).

    target->ele( `VBox`
        )->a( n = `class`   v = `sapUiSmallMarginEnd`
        )->a( n = `visible` v = client->_bind( is_issue )
        )->tag( `Label`
            )->a( n = `text` v = `Recipient`
        )->ele( `SegmentedButton`
            )->a( n = `selectedKey`     v = client->_bind( receiver_kind )
            )->a( n = `selectionChange` v = client->_event( `RECEIVER` )
            )->a( n = `width`           v = `22rem`
            )->ele( `items`
                )->tag( `SegmentedButtonItem`
                    )->a( n = `key`  v = cs_receiver-cost_center
                    )->a( n = `text` v = `Cost center`
                )->tag( `SegmentedButtonItem`
                    )->a( n = `key`  v = cs_receiver-order
                    )->a( n = `text` v = `Order`
                )->tag( `SegmentedButtonItem`
                    )->a( n = `key`  v = cs_receiver-reservation
                    )->a( n = `text` v = `Reservation` ).

    target->ele( `VBox`
        )->a( n = `class`   v = `sapUiSmallMarginEnd`
        )->a( n = `visible` v = client->_bind( is_issue )
        )->tag( `Label`
            )->a( n = `text`     v = `Cost center, order or reservation`
            )->a( n = `labelFor` v = `receiver`
            )->a( n = `required` v = `true`
        )->tag( `Input`
            )->a( n = `id`     v = `receiver`
            )->a( n = `value`  v = client->_bind( receiver )
            )->a( n = `width`  v = `12rem`
            )->a( n = `submit` v = client->_event( `CHECK` ) ).

    target->ele( `VBox`
        )->a( n = `class`   v = `sapUiSmallMarginEnd`
        )->a( n = `visible` v = client->_bind( is_reservation )
        )->tag( `Label`
            )->a( n = `text`     v = `Position`
            )->a( n = `labelFor` v = `reservation_item`
            )->a( n = `required` v = `true`
        )->tag( `Input`
            )->a( n = `id`     v = `reservation_item`
            )->a( n = `value`  v = client->_bind( reservation_item )
            )->a( n = `width`  v = `5rem`
            )->a( n = `submit` v = client->_event( `CHECK` ) ).

    panel->ele( `HBox`
        )->a( n = `class`      v = `sapUiSmallMarginTop`
        )->a( n = `alignItems` v = `Center`
        )->tag( `Button`
            )->a( n = `text`  v = `Serial numbers`
            )->a( n = `icon`  v = `sap-icon://bar-code`
            )->a( n = `press` v = client->_event( `SERIALS` )
            )->a( n = `class` v = `sapUiSmallMarginEnd`
        )->tag( `Text`
            )->a( n = `text`  v = client->_bind( serial_text )
            )->a( n = `class` v = `sapUiSmallMarginEnd`
        )->tag( `Button`
            )->a( n = `text`  v = `Inspect`
            )->a( n = `icon`  v = `sap-icon://validate`
            )->a( n = `press` v = client->_event( `CHECK` )
            )->a( n = `class` v = `sapUiSmallMarginEnd`
        )->tag( `Button`
            )->a( n = `text`  v = `Post`
            )->a( n = `icon`  v = `sap-icon://accept`
            )->a( n = `type`  v = `Emphasized`
            )->a( n = `press` v = client->_event( `POST` ) ).

    client->view_display( view->stringify( ) ).

  ENDMETHOD.

  METHOD on_event.

    CASE client->get_event( ).
      WHEN `SEARCH`.
        stock_load( ).
      WHEN `PICK`.
        pick( client->get_event_arg( ) ).
      WHEN `KIND`.
        strip->clear( ).
        kind_set( ).
      WHEN `TO_PLANT`.
        locations_load( ).
      WHEN `RECEIVER`.
        is_reservation = xsdbool( receiver_kind = cs_receiver-reservation ).
      WHEN `SERIALS`.
        IF has_pick = abap_false.
          strip->set( val  = `First choose the row to post from.`
                      type = `Warning` ).
          RETURN.
        ENDIF.
        DATA(lv_quantity) = quantity_of( quantity ).
        client->nav_app_call( zcerp_cl_99_serial_popup=>enter(
            quantity = COND #( WHEN lv_quantity > 0 AND frac( lv_quantity ) = 0 THEN CONV i( lv_quantity ) )
            serials  = mt_serial ) ).
      WHEN `CHECK`.
        IF check( ) = abap_true.
          strip->set( val  = `The posting is complete and can be posted.`
                      type = `Success` ).
        ENDIF.
      WHEN `POST`.
        post( ).
    ENDCASE.

  ENDMETHOD.

  METHOD movements_load.

    TRY.
        mo_source->movement_sets_read( IMPORTING movement_sets = mt_movement_set ).
      CATCH cx_root.
        CLEAR mt_movement_set.
    ENDTRY.
    TRY.
        mo_source->movements_read( IMPORTING movements = mt_movement ).
      CATCH cx_root.
        CLEAR mt_movement.
    ENDTRY.

    DATA(ls_movement) = zcerp_if_im_move_source=>cs_movement.
    t_stock_move = VALUE #(
        ( key = ls_movement-from_inspection text = |Quality to unrestricted ({ zcerp_cl_im_move_settings=>posted_of(
                                                                          sets          = mt_movement_set
                                                                          movement_type = ls_movement-from_inspection ) })| )
        ( key = ls_movement-to_inspection   text = |Unrestricted to quality ({ zcerp_cl_im_move_settings=>posted_of(
                                                                          sets          = mt_movement_set
                                                                          movement_type = ls_movement-to_inspection ) })| )
        ( key = ls_movement-from_blocked    text = |Blocked to unrestricted ({ zcerp_cl_im_move_settings=>posted_of(
                                                                          sets          = mt_movement_set
                                                                          movement_type = ls_movement-from_blocked ) })| )
        ( key = ls_movement-to_blocked      text = |Unrestricted to blocked ({ zcerp_cl_im_move_settings=>posted_of(
                                                                          sets          = mt_movement_set
                                                                          movement_type = ls_movement-to_blocked ) })| ) ).

  ENDMETHOD.

  METHOD stock_load.

    CLEAR: t_row, mt_stock, ms_pick, list_title, pick_title, pick_text.
    has_pick = abap_false.
    strip->clear( ).

    DATA lt_material TYPE zabaputil_cl_util_util_context=>ty_t_range.
    DATA lt_plant    TYPE zabaputil_cl_util_util_context=>ty_t_range.
    DATA lt_location TYPE zabaputil_cl_util_util_context=>ty_t_range.
    DATA lt_batch    TYPE zabaputil_cl_util_util_context=>ty_t_range.

    lt_material = selection->range( name  = `MATERIAL`
                                    upper = abap_true ).
    lt_plant    = selection->range( name  = `PLANT`
                                    upper = abap_true ).
    lt_location = selection->range( name  = `LOCATION`
                                    upper = abap_true ).
    lt_batch    = selection->range( name  = `BATCH`
                                    upper = abap_true ).

    TRY.
        mo_source->stock_read( EXPORTING material = lt_material
                                         plant    = lt_plant
                                         location = lt_location
                                         batch    = lt_batch
                               IMPORTING stock    = mt_stock
                                         messages = DATA(lt_message) ).
        IF lt_message IS NOT INITIAL.
          strip->set_texts( val  = lt_message
                            type = `Error` ).
          RETURN.
        ENDIF.

        LOOP AT mt_stock INTO DATA(ls_stock).
          INSERT VALUE #( id           = |{ sy-tabix }|
                          material     = ls_stock-material
                          description  = ls_stock-description
                          plant        = ls_stock-plant
                          location     = ls_stock-location
                          batch        = ls_stock-batch
                          unrestricted = zabaputil_cl_util_util_context=>conv_number_to_string_short( val = ls_stock-unrestricted zero_as_blank = abap_false )
                          inspection   = zabaputil_cl_util_util_context=>conv_number_to_string_short( val = ls_stock-inspection zero_as_blank = abap_true )
                          blocked      = zabaputil_cl_util_util_context=>conv_number_to_string_short( val = ls_stock-blocked zero_as_blank = abap_true )
                          unit         = ls_stock-unit
                          highlight    = `None` ) INTO TABLE t_row.
        ENDLOOP.
        list_title = |Stock ({ lines( t_row ) }) - choose the row to post from|.
        IF t_row IS INITIAL.
          strip->set( `No stock for this selection.` ).
        ENDIF.

      CATCH cx_root INTO DATA(lx_error).
        strip->set( val  = lx_error->get_text( )
                    type = `Error` ).
    ENDTRY.

  ENDMETHOD.

  METHOD pick.

    DATA lv_index TYPE i.

    lv_index = id.
    IF lv_index < 1 OR lv_index > lines( mt_stock ).
      RETURN.
    ENDIF.

    ms_pick = mt_stock[ lv_index ].
    LOOP AT t_row ASSIGNING FIELD-SYMBOL(<ls_row>).
      <ls_row>-highlight = COND #( WHEN <ls_row>-id = id THEN `Information` ELSE `None` ).
    ENDLOOP.

    has_pick   = abap_true.
    unit       = ms_pick-unit.
    pick_title = |Transfer posting from { ms_pick-material } { ms_pick-description }|.
    pick_text  = |Plant { ms_pick-plant }, storage location { ms_pick-location }| &&
                 COND string( WHEN ms_pick-batch IS NOT INITIAL THEN |, batch { ms_pick-batch }| ) &&
                 | - unrestricted { zabaputil_cl_util_util_context=>conv_number_to_string_short( val = ms_pick-unrestricted zero_as_blank = abap_false ) }, | &&
                 |quality { zabaputil_cl_util_util_context=>conv_number_to_string_short( val = ms_pick-inspection zero_as_blank = abap_false ) }, | &&
                 |blocked { zabaputil_cl_util_util_context=>conv_number_to_string_short( val = ms_pick-blocked zero_as_blank = abap_false ) } { ms_pick-unit }|.
    CLEAR quantity.
    serials_set( VALUE #( ) ).
    strip->clear( ).
    kind_set( ).

  ENDMETHOD.

  METHOD kind_set.

    is_location   = xsdbool( kind = cs_kind-location ).
    is_plant      = xsdbool( kind = cs_kind-plant ).
    is_stock_type = xsdbool( kind = cs_kind-stock_type ).
    is_issue      = xsdbool( kind = cs_kind-issue ).
    has_target    = xsdbool( is_location = abap_true OR is_plant = abap_true ).
    IF is_plant = abap_false.
      to_plant = ms_pick-plant.
    ELSEIF to_plant = ms_pick-plant.
      CLEAR to_plant.
    ENDIF.
    locations_load( ).

  ENDMETHOD.

  METHOD locations_load.

    CLEAR t_location.
    to_plant = to_upper( condense( to_plant ) ).
    IF ( is_location = abap_false AND is_plant = abap_false ) OR to_plant IS INITIAL.
      CLEAR to_location.
      RETURN.
    ENDIF.

    TRY.
        mo_source->locations_read( EXPORTING plant     = to_plant
                                   IMPORTING locations = DATA(lt_location)
                                             messages  = DATA(lt_message) ).
        IF lt_message IS NOT INITIAL.
          strip->set_texts( val  = lt_message
                            type = `Error` ).
          RETURN.
        ENDIF.
      CATCH cx_root INTO DATA(lx_error).
        strip->set( val  = lx_error->get_text( )
                    type = `Error` ).
        RETURN.
    ENDTRY.

    LOOP AT lt_location INTO DATA(ls_location).
      " storage location to storage location: not into the one it comes from
      IF is_location = abap_true AND ls_location-location = ms_pick-location.
        CONTINUE.
      ENDIF.
      INSERT VALUE #( key  = ls_location-location
                      text = |{ ls_location-location } { ls_location-name }| ) INTO TABLE t_location.
    ENDLOOP.

    IF NOT line_exists( t_location[ key = to_location ] ).
      to_location = VALUE #( t_location[ 1 ]-key OPTIONAL ).
    ENDIF.
    IF t_location IS INITIAL.
      strip->set( val  = |Plant { to_plant } has no storage location to post to.|
                  type = `Warning` ).
    ENDIF.

  ENDMETHOD.

  METHOD posting_get.

    result = VALUE #( movement_type = movement_of( kind       = kind
                                                   stock_move = stock_move
                                                   receiver   = receiver_kind )
                      material      = ms_pick-material
                      plant         = ms_pick-plant
                      location      = ms_pick-location
                      batch         = ms_pick-batch
                      quantity      = quantity_of( quantity )
                      unit          = ms_pick-unit ).

    CASE result-movement_type.
      WHEN zcerp_if_im_move_source=>cs_movement-location.
        result-to_plant    = ms_pick-plant.
        result-to_location = to_location.
      WHEN zcerp_if_im_move_source=>cs_movement-plant.
        result-to_plant    = to_upper( condense( to_plant ) ).
        result-to_location = to_location.
      WHEN zcerp_if_im_move_source=>cs_movement-cost_center.
        result-cost_center = to_upper( condense( receiver ) ).
      WHEN zcerp_if_im_move_source=>cs_movement-order_issue.
        result-order_id = to_upper( condense( receiver ) ).
      WHEN zcerp_if_im_move_source=>cs_movement-reservation.
        result-reservation      = condense( receiver ).
        result-reservation_item = condense( reservation_item ).
    ENDCASE.

    IF result-movement_type <> zcerp_if_im_move_source=>cs_movement-reservation.
      result-posted_type = zcerp_cl_im_move_settings=>posted_of( sets          = mt_movement_set
                                                                 movement_type = result-movement_type ).
    ENDIF.
    result-serials = mt_serial.

  ENDMETHOD.

  METHOD check.

    IF has_pick = abap_false.
      strip->set( val  = `First choose the row to post from.`
                  type = `Warning` ).
      RETURN.
    ENDIF.

    DATA(lt_message) = posting_check( posting = posting_get( )
                                      stock   = ms_pick ).
    IF lt_message IS NOT INITIAL.
      strip->set_texts( val  = lt_message
                        type = `Error` ).
      RETURN.
    ENDIF.

    result = abap_true.

  ENDMETHOD.

  METHOD post.

    IF check( ) = abap_false.
      RETURN.
    ENDIF.

    DATA(ls_posting) = posting_get( ).
    DATA(ls_pick)    = ms_pick.

    TRY.
        mo_source->post( EXPORTING posting  = ls_posting
                         IMPORTING document = DATA(lv_document)
                                   year     = DATA(lv_year)
                                   is_error = DATA(lv_error)
                                   messages = DATA(lt_message) ).
      CATCH cx_root INTO DATA(lx_error).
        strip->set( val  = lx_error->get_text( )
                    type = `Error` ).
        RETURN.
    ENDTRY.

    IF lv_error = abap_true.
      strip->set( val  = |Not posted: { concat_lines_of( table = lt_message
                                                            sep   = ` ` ) }|
                  type = `Error` ).
      RETURN.
    ENDIF.

    " read the stock again and stay on the row posted from
    stock_load( ).
    LOOP AT mt_stock TRANSPORTING NO FIELDS
         WHERE location = ls_pick-location AND batch = ls_pick-batch.
      pick( |{ sy-tabix }| ).
      EXIT.
    ENDLOOP.

    serials_set( VALUE #( ) ).
    strip->set( val  = |Material document { lv_document }/{ lv_year } posted: { movement_text( COND #(
                         WHEN ls_posting-posted_type IS NOT INITIAL THEN ls_posting-posted_type
                         ELSE ls_posting-movement_type ) ) }, | &&
                       |{ zabaputil_cl_util_util_context=>conv_number_to_string_short( val = ls_posting-quantity zero_as_blank = abap_true ) } { ls_posting-unit } { ls_posting-material }.|
                type = `Success` ).

  ENDMETHOD.

  METHOD movement_text.

    IF movement_type = zcerp_if_im_move_source=>cs_movement-reservation.
      result = `Goods issue for reservation`.
      RETURN.
    ENDIF.
    result = VALUE #( mt_movement[ movement_type = movement_type ]-text OPTIONAL ).
    IF result IS INITIAL.
      result = |Movement type { movement_type }|.
    ELSE.
      result = |{ result } ({ movement_type })|.
    ENDIF.

  ENDMETHOD.

  METHOD serials_set.

    mt_serial = serials.
    serial_text = COND #( WHEN mt_serial IS INITIAL THEN `none entered`
                          WHEN lines( mt_serial ) = 1 THEN |1 entered: { mt_serial[ 1 ] }|
                          ELSE |{ lines( mt_serial ) } entered: { mt_serial[ 1 ] } … { mt_serial[ lines( mt_serial ) ] }| ).

  ENDMETHOD.

  METHOD factory.

    result = NEW #( ).
    result->mv_preset   = abap_true.
    result->source_kind = to_lower( source_kind ).
    result->mv_material = material.
    result->mv_plant    = plant.
    result->mv_location = location.
    result->mv_batch    = batch.

  ENDMETHOD.

  METHOD movement_of.

    CASE kind.
      WHEN cs_kind-location.
        result = zcerp_if_im_move_source=>cs_movement-location.
      WHEN cs_kind-plant.
        result = zcerp_if_im_move_source=>cs_movement-plant.
      WHEN cs_kind-stock_type.
        DATA(ls_movement) = zcerp_if_im_move_source=>cs_movement.
        IF stock_move = ls_movement-from_inspection OR stock_move = ls_movement-to_inspection
            OR stock_move = ls_movement-from_blocked OR stock_move = ls_movement-to_blocked.
          result = stock_move.
        ENDIF.
      WHEN cs_kind-issue.
        result = SWITCH #( receiver
                           WHEN cs_receiver-cost_center THEN zcerp_if_im_move_source=>cs_movement-cost_center
                           WHEN cs_receiver-order       THEN zcerp_if_im_move_source=>cs_movement-order_issue
                           WHEN cs_receiver-reservation THEN zcerp_if_im_move_source=>cs_movement-reservation ).
    ENDCASE.

  ENDMETHOD.

  METHOD available_of.

    result = SWITCH #( movement_type
                       WHEN zcerp_if_im_move_source=>cs_movement-from_inspection THEN stock-inspection
                       WHEN zcerp_if_im_move_source=>cs_movement-from_blocked    THEN stock-blocked
                       ELSE stock-unrestricted ).

  ENDMETHOD.

  METHOD quantity_of.

    " 12,5 or 12.5 or 1.000,5 - as technical-api reads a number typed by a user
    result = -1.
    IF zabaputil_cl_util_util_context=>check_is_number_text( val ) = abap_false.
      RETURN.
    ENDIF.
    TRY.
        result = zabaputil_cl_util_util_context=>conv_string_to_number( val ).
      CATCH cx_sy_conversion_error cx_sy_arithmetic_error.
        result = -1.
    ENDTRY.
    IF result < 0.
      result = -1.
    ENDIF.

  ENDMETHOD.

  METHOD posting_check.

    IF posting-movement_type IS INITIAL.
      INSERT `Choose what is posted.` INTO TABLE result.
      RETURN.
    ENDIF.

    IF posting-quantity <= 0.
      INSERT `Enter a quantity greater than 0.` INTO TABLE result.
    ELSE.
      DATA(lv_available) = available_of( stock         = stock
                                         movement_type = posting-movement_type ).
      IF posting-quantity > lv_available.
        INSERT |Only { zabaputil_cl_util_util_context=>conv_number_to_string_short( val = lv_available zero_as_blank = abap_false ) } { stock-unit } | &&
               |available.| INTO TABLE result.
      ENDIF.
    ENDIF.

    CASE posting-movement_type.
      WHEN zcerp_if_im_move_source=>cs_movement-location.
        IF posting-to_location IS INITIAL.
          INSERT `Choose the receiving storage location.` INTO TABLE result.
        ELSEIF posting-to_location = posting-location.
          INSERT `The receiving storage location is the one posted from.` INTO TABLE result.
        ENDIF.
      WHEN zcerp_if_im_move_source=>cs_movement-plant.
        IF posting-to_plant IS INITIAL.
          INSERT `Enter the receiving plant.` INTO TABLE result.
        ELSEIF posting-to_plant = posting-plant.
          INSERT `The receiving plant is the one posted from - choose "Storage location to storage location".` INTO TABLE result.
        ENDIF.
        IF posting-to_location IS INITIAL.
          INSERT `Choose the receiving storage location.` INTO TABLE result.
        ENDIF.
      WHEN zcerp_if_im_move_source=>cs_movement-cost_center.
        IF posting-cost_center IS INITIAL.
          INSERT `Enter the cost center.` INTO TABLE result.
        ENDIF.
      WHEN zcerp_if_im_move_source=>cs_movement-order_issue.
        IF posting-order_id IS INITIAL.
          INSERT `Enter the order.` INTO TABLE result.
        ENDIF.
      WHEN zcerp_if_im_move_source=>cs_movement-reservation.
        IF posting-reservation IS INITIAL OR posting-reservation_item IS INITIAL.
          INSERT `Enter the reservation and the item.` INTO TABLE result.
        ELSEIF posting-reservation CN `0123456789` OR posting-reservation_item CN `0123456789`.
          INSERT `Reservation and item are numbers.` INTO TABLE result.
        ENDIF.
    ENDCASE.

    " serial numbers: as many as pieces, none twice
    IF posting-serials IS NOT INITIAL AND posting-quantity > 0.
      IF frac( posting-quantity ) <> 0.
        INSERT `With serial numbers only a whole number of pieces is possible.` INTO TABLE result.
      ELSE.
        INSERT LINES OF zcerp_cl_99_serial_popup=>check( serials  = posting-serials
                                                         quantity = CONV i( posting-quantity ) ) INTO TABLE result.
      ENDIF.
    ENDIF.

  ENDMETHOD.

ENDCLASS.
