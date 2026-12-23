"! <p class="shorttext synchronized" lang="en">External warehouse - the app</p>
"!
"! Start with: <em>?app_start=zcerp_cl_ewm_ext_app</em>
"! (with <em>&source=demo</em> for the sample provider, without a system)
"!
"! The page of a warehouse service provider: the logged-on user sees only
"! the deliveries of the provider he works for, in two tabs - outbound and
"! inbound deliveries. A click on a delivery shows its items. On an
"! outbound delivery whose goods issue is open the provider confirms the
"! picked quantities and posts the goods issue, the goods issue after a
"! question. The screen is German, the code is English.
"!
"! The data come from a <em>zcerp_if_ewm_ext_source</em>:
"! zcerp_cl_ewm_ext_source_live, which reads the provider of the user from
"! zcerp_ewm_ext and the deliveries through business-api. With
"! <em>source=demo</em> business-api answers with its mock, which starts
"! with the user at the sample provider, shipping point 2000
"! (zcerp_cl_99_app, the common entry, in every roundtrip).
CLASS zcerp_cl_ewm_ext_app DEFINITION
  INHERITING FROM zcerp_cl_99_app
  PUBLIC
  FINAL
  CREATE PUBLIC.

  PUBLIC SECTION.

    " ONLY bound data here - PUBLIC attributes are serialized every roundtrip
    TYPES:
      BEGIN OF ty_s_row,
        delivery TYPE string,
        " the delivery as key, and its type
        document TYPE z2ui5_cl_utk_layo_builder=>ty_s_cell_objident,
        partner  TYPE string,
        date     TYPE string,
        status   TYPE z2ui5_cl_utk_layo_builder=>ty_s_cell_objstatus,
      END OF ty_s_row,
      BEGIN OF ty_s_item_row,
        item        TYPE string,
        material    TYPE string,
        description TYPE string,
        quantity    TYPE string,
        picked      TYPE string,
        unit        TYPE string,
        state       TYPE string,
        editable    TYPE abap_bool,
      END OF ty_s_item_row,
      BEGIN OF ty_s_pick,
        item   TYPE string,
        picked TYPE zcerp_if_ewm_ext_source=>ty_quantity,
        unit   TYPE string,
      END OF ty_s_pick.
    TYPES ty_t_row TYPE STANDARD TABLE OF ty_s_row WITH EMPTY KEY.
    TYPES ty_t_item_row TYPE STANDARD TABLE OF ty_s_item_row WITH EMPTY KEY.
    TYPES ty_t_pick TYPE STANDARD TABLE OF ty_s_pick WITH EMPTY KEY.

    DATA provider_text TYPE string.
    DATA tab           TYPE string VALUE `OUT`.
    DATA t_out         TYPE ty_t_row.
    DATA t_in          TYPE ty_t_row.
    DATA count_out     TYPE string.
    DATA count_in      TYPE string.
    DATA out_layout TYPE REF TO z2ui5_cl_utk_layo_manager.
    DATA in_layout TYPE REF TO z2ui5_cl_utk_layo_manager.
    DATA t_item        TYPE ty_t_item_row.
    DATA detail_title  TYPE string.
    DATA has_detail    TYPE abap_bool.
    " the goods issue of the shown delivery is open: quantities can be confirmed
    DATA can_post      TYPE abap_bool.

    "! The rows of one tab: the deliveries of one direction, by date
    CLASS-METHODS rows_of
      IMPORTING
        deliveries    TYPE zcerp_if_ewm_ext_source=>ty_t_delivery
        direction     TYPE string
      RETURNING
        VALUE(result) TYPE ty_t_row.

    "! The items as the table shows them; editable on an open outbound delivery
    CLASS-METHODS item_rows_of
      IMPORTING
        items         TYPE zcerp_if_ewm_ext_source=>ty_t_item
        editable      TYPE abap_bool
      RETURNING
        VALUE(result) TYPE ty_t_item_row.

    "! The picked quantities the user changed in the table
    "! @parameter invalid | the items whose entry is no quantity
    CLASS-METHODS picks_changed
      IMPORTING
        items   TYPE zcerp_if_ewm_ext_source=>ty_t_item
        rows    TYPE ty_t_item_row
      EXPORTING
        picks   TYPE ty_t_pick
        invalid TYPE string_table.

  PROTECTED SECTION.
    METHODS app_main REDEFINITION.
    DATA client      TYPE REF TO z2ui5_if_client.
    DATA source      TYPE REF TO zcerp_if_ewm_ext_source.
    " the sample data (demo) or the system - said anew in every roundtrip
    DATA ms_provider TYPE zcerp_if_ewm_ext_source=>ty_s_provider.
    DATA mt_delivery TYPE zcerp_if_ewm_ext_source=>ty_t_delivery.
    DATA mt_item     TYPE zcerp_if_ewm_ext_source=>ty_t_item.
    DATA mv_delivery TYPE string.

    METHODS view_display.
    METHODS layouts_init.
    METHODS on_event.
    METHODS data_load.
    METHODS detail_show
      IMPORTING
        delivery TYPE string.
    METHODS picks_confirm.
    METHODS goods_issue.

  PRIVATE SECTION.
ENDCLASS.


CLASS zcerp_cl_ewm_ext_app IMPLEMENTATION.

  METHOD app_main.

    me->client = client.

    IF client->check_on_init( ).
      layouts_init( ).
      source = NEW zcerp_cl_ewm_ext_source_live( ).
      data_load( ).
      view_display( ).
    ELSEIF client->check_on_event( z2ui5_cl_utk_pop_confirm=>cs_event-confirmed ).
      goods_issue( ).
      view_display( ).
    ELSEIF client->check_on_navigated( ).
      " back from a popup - the layout popups of the two tabs among them
      z2ui5_cl_utk_layo_pop=>take_over( client = client layout = out_layout ).
      z2ui5_cl_utk_layo_pop=>take_over( client = client layout = in_layout ).
      " back from the question
      view_display( ).
    ELSEIF client->check_on_event( ).
      on_event( ).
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
            )->a( n = `class` v = `erpWork`
            )->a( n = `title`          v = `AI ERP Showcase`
            )->a( n = `showNavButton`  b = client->check_app_prev_stack( )
            )->a( n = `navButtonPress` v = client->_event_nav_app_leave( )

            )->ele( `headerContent`
                )->tag( `Button`
                    )->a( n = `text`  v = `Refresh`
                    )->a( n = `icon`  v = `sap-icon://refresh`
                    )->a( n = `press` v = client->_event( `READ` )
            )->end( ).

    DATA(box) = zcerp_cl_99_showcase=>workspace( page = page app = `ZCERP_CL_EWM_EXT_APP`
        title = `External warehouse` ).

    box->tag( `ObjectHeader`
        )->a( n = `title`      v = client->_bind( provider_text )
        )->a( n = `icon`       v = `sap-icon://shipping-status`
        )->a( n = `responsive` v = `true` ).

    strip->set_output( client      = client
                       view        = box
                       style_class = `sapUiSmallMarginTop` ).

    DATA(tabs) = box->ele( `IconTabBar`
        )->a( n = `selectedKey` v = client->_bind( tab )
        )->a( n = `expandable`  v = `false`
        )->a( n = `class`       v = `sapUiSmallMarginTop`
        )->ele( `items` ).

    DATA(tab_out) = tabs->ele( `IconTabFilter`
        )->a( n = `text`   v = `Outbound deliveries`
        )->a( n = `design` v = `Horizontal`
        )->a( n = `key`    v = `OUT`
        )->a( n = `icon`   v = `sap-icon://outbox`
        )->a( n = `count`  v = client->_bind( count_out ) ).
    " a press on a row shows the items of the delivery
    z2ui5_cl_utk_layo_builder=>xml_build_table(
        i_data         = REF #( t_out )
        i_no_data_text = `No outbound deliveries`
        i_xml          = tab_out
        i_client       = client
        i_layout       = out_layout
        i_col_sort     = abap_true
        i_col_type     = `Navigation`
        i_col_bind_to  = `DELIVERY` ).

    DATA(tab_in) = tabs->ele( `IconTabFilter`
        )->a( n = `text`   v = `Inbound deliveries`
        )->a( n = `design` v = `Horizontal`
        )->a( n = `key`    v = `IN`
        )->a( n = `icon`   v = `sap-icon://inbox`
        )->a( n = `count`  v = client->_bind( count_in ) ).
    " a press on a row shows the items of the delivery
    z2ui5_cl_utk_layo_builder=>xml_build_table(
        i_data         = REF #( t_in )
        i_no_data_text = `No inbound deliveries`
        i_xml          = tab_in
        i_client       = client
        i_layout       = in_layout
        i_col_sort     = abap_true
        i_col_type     = `Navigation`
        i_col_bind_to  = `DELIVERY` ).

    box->ele( `Panel`
        )->a( n = `headerText` v = client->_bind( detail_title )
        )->a( n = `visible`    v = client->_bind( has_detail )
        )->a( n = `class`      v = `sapUiSmallMarginTop`

        )->ele( `Table`
            )->a( n = `items`      v = client->_bind( t_item )
            )->a( n = `noDataText` v = `No items`

            )->ele( `headerToolbar`
                )->ele( `OverflowToolbar`
                    )->tag( `Title`
                        )->a( n = `text` v = `Items`
                    )->tag( `ToolbarSpacer`
                    )->tag( `Button`
                        )->a( n = `text`    v = `Confirm quantities`
                        )->a( n = `icon`    v = `sap-icon://accept`
                        )->a( n = `enabled` v = client->_bind( can_post )
                        )->a( n = `press`   v = client->_event( `CONFIRM` )
                    )->tag( `Button`
                        )->a( n = `text`    v = `Post goods issue`
                        )->a( n = `icon`    v = `sap-icon://shipping-status`
                        )->a( n = `type`    v = `Emphasized`
                        )->a( n = `enabled` v = client->_bind( can_post )
                        )->a( n = `press`   v = client->_event( `GOODS_ISSUE` )
                )->end(
            )->end(

            )->ele( `columns`
                )->ele( `Column`
                    )->a( n = `width` v = `5rem`

                    )->tag( `Text`
                        )->a( n = `text` v = `Item`
                )->end(
                )->ele( `Column`
                    )->tag( `Text`
                        )->a( n = `text` v = `Material`
                )->end(
                )->ele( `Column`
                    )->a( n = `width`  v = `8rem`
                    )->a( n = `hAlign` v = `End`

                    )->tag( `Text`
                        )->a( n = `text` v = `Delivery quantity`
                )->end(
                )->ele( `Column`
                    )->a( n = `width`  v = `9rem`
                    )->a( n = `hAlign` v = `End`

                    )->tag( `Text`
                        )->a( n = `text` v = `Picked`
                )->end(
                )->ele( `Column`
                    )->a( n = `width` v = `5rem`

                    )->tag( `Text`
                        )->a( n = `text` v = `Unit`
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
                            )->a( n = `text` v = `{QUANTITY}`
                        )->tag( `Input`
                            )->a( n = `value`      v = `{PICKED}`
                            )->a( n = `editable`   v = `{EDITABLE}`
                            )->a( n = `valueState` v = `{STATE}`
                            )->a( n = `textAlign`  v = `End`
                        )->tag( `Text`
                            )->a( n = `text` v = `{UNIT}` ).

    client->view_display( view->stringify( ) ).

  ENDMETHOD.

  METHOD layouts_init.

    out_layout = z2ui5_cl_utk_layo_manager=>factory(
        data     = REF #( t_out )
        control  = z2ui5_cl_utk_layo_manager=>m_table
        handle01 = zabaputil_cl_util_util_context=>rtti_get_classname_by_ref( me )
        handle02 = `OUTBOUND`
        t_column = VALUE #( ( fname = `DELIVERY` hidden = abap_true )
                            ( fname = `DOCUMENT` text = `Delivery` width = `10rem` )
                            ( fname = `PARTNER`  text = `Ship-to party` )
                            ( fname = `DATE`     text = `Goods issue on` width = `9rem` )
                            ( fname = `STATUS`   text = `Status` width = `10rem` ) ) ).

    in_layout = z2ui5_cl_utk_layo_manager=>factory(
        data     = REF #( t_in )
        control  = z2ui5_cl_utk_layo_manager=>m_table
        handle01 = zabaputil_cl_util_util_context=>rtti_get_classname_by_ref( me )
        handle02 = `INBOUND`
        t_column = VALUE #( ( fname = `DELIVERY` hidden = abap_true )
                            ( fname = `DOCUMENT` text = `Delivery` width = `10rem` )
                            ( fname = `PARTNER`  text = `Supplier` )
                            ( fname = `DATE`     text = `Delivery date` width = `9rem` )
                            ( fname = `STATUS`   text = `Status` width = `10rem` ) ) ).

  ENDMETHOD.

  METHOD on_event.

    CASE client->get_event( ).
      WHEN `READ`.
        data_load( ).
        IF mv_delivery IS NOT INITIAL.
          detail_show( mv_delivery ).
        ENDIF.
        view_display( ).
      WHEN `ROW_SELECT`.
        " a delivery of either tab
        detail_show( client->get_event_arg( ) ).
        view_display( ).
      WHEN `CONFIRM`.
        picks_confirm( ).
        view_display( ).
      WHEN `GOODS_ISSUE`.
        client->nav_app_call( z2ui5_cl_utk_pop_confirm=>factory(
                                  i_question_text       = |Post goods issue for delivery { mv_delivery }? | &&
                                                          `After that, nothing in it can be changed.`
                                  i_title               = `Confirmation`
                                  i_button_text_confirm = `Post`
                                  i_button_text_cancel  = `Cancel` ) ).
      WHEN OTHERS.
        " the settings and the column sort of the two tabs
        z2ui5_cl_utk_layo_pop=>on_event_layout( client = client
                                                layout = out_layout
                                                data   = REF #( t_out ) ).
        z2ui5_cl_utk_layo_pop=>on_event_layout( client = client
                                                layout = in_layout
                                                data   = REF #( t_in ) ).
    ENDCASE.

  ENDMETHOD.

  METHOD data_load.

    DATA lt_all TYPE string_table.

    CLEAR: t_out, t_in, mt_delivery.
    strip->clear( ).
    TRY.
        source->provider_read( IMPORTING provider = ms_provider
                                         messages = DATA(lt_message) ).
        INSERT LINES OF lt_message INTO TABLE lt_all.
        IF ms_provider-shipping_point IS NOT INITIAL.
          source->deliveries_read( EXPORTING shipping_point = ms_provider-shipping_point
                                   IMPORTING deliveries     = mt_delivery
                                             messages       = lt_message ).
          INSERT LINES OF lt_message INTO TABLE lt_all.
        ENDIF.
      CATCH cx_root INTO DATA(lx_error).
        INSERT lx_error->get_text( ) INTO TABLE lt_all.
    ENDTRY.

    provider_text = COND #( WHEN ms_provider-shipping_point IS INITIAL
                            THEN `No logistics provider assigned`
                            ELSE |{ ms_provider-text } - shipping point { ms_provider-shipping_point }| ).
    t_out = rows_of( deliveries = mt_delivery
                     direction  = zcerp_if_ewm_ext_source=>cs_direction-outbound ).
    t_in  = rows_of( deliveries = mt_delivery
                     direction  = zcerp_if_ewm_ext_source=>cs_direction-inbound ).
    count_out = |{ lines( t_out ) }|.
    count_in  = |{ lines( t_in ) }|.
    IF lt_all IS NOT INITIAL.
      strip->set_texts( val  = lt_all
                        type = `Warning` ).
    ENDIF.

  ENDMETHOD.

  METHOD detail_show.

    DATA(ls_delivery) = VALUE #( mt_delivery[ delivery = delivery ] OPTIONAL ).
    IF ls_delivery IS INITIAL.
      " only the deliveries of the own provider
      has_detail = abap_false.
      CLEAR mv_delivery.
      RETURN.
    ENDIF.

    mv_delivery = delivery.
    TRY.
        source->items_read( EXPORTING delivery = delivery
                            IMPORTING items    = mt_item
                                      messages = DATA(lt_message) ).
      CATCH cx_root INTO DATA(lx_error).
        lt_message = VALUE #( ( lx_error->get_text( ) ) ).
    ENDTRY.
    IF lt_message IS NOT INITIAL.
      strip->set_texts( val  = lt_message
                        type = `Warning` ).
    ENDIF.

    can_post = xsdbool( ls_delivery-direction = zcerp_if_ewm_ext_source=>cs_direction-outbound
                        AND ls_delivery-gi_status <> zcerp_if_sd_dlv_source=>cs_gi_status-done ).
    t_item = item_rows_of( items    = mt_item
                           editable = can_post ).
    detail_title = |Delivery { delivery } - { ls_delivery-partner_name }|.
    has_detail = abap_true.

  ENDMETHOD.

  METHOD picks_confirm.

    DATA lt_all   TYPE string_table.
    DATA lv_error TYPE abap_bool.

    picks_changed( EXPORTING items   = mt_item
                             rows    = t_item
                   IMPORTING picks   = DATA(lt_pick)
                             invalid = DATA(lt_invalid) ).
    IF lt_invalid IS NOT INITIAL.
      strip->set( val  = |No quantity: item { concat_lines_of( table = lt_invalid
                                                                   sep   = `, ` ) }.|
                  type = `Error` ).
      RETURN.
    ENDIF.
    IF lt_pick IS INITIAL.
      strip->set( `No quantity changed.` ).
      RETURN.
    ENDIF.

    LOOP AT lt_pick INTO DATA(ls_pick).
      TRY.
          source->pick_confirm( EXPORTING delivery = mv_delivery
                                          item     = ls_pick-item
                                          picked   = ls_pick-picked
                                          unit     = ls_pick-unit
                                IMPORTING messages = DATA(lt_message)
                                          error    = DATA(lv_one_error) ).
        CATCH cx_root INTO DATA(lx_error).
          lv_one_error = abap_true.
          lt_message = VALUE #( ( type = `Error` text = lx_error->get_text( ) ) ).
      ENDTRY.
      LOOP AT lt_message INTO DATA(ls_message).
        INSERT |Item { ls_pick-item }: { ls_message-text }| INTO TABLE lt_all.
      ENDLOOP.
      IF lv_one_error = abap_true.
        lv_error = abap_true.
      ENDIF.
    ENDLOOP.
    IF lv_error = abap_false.
      INSERT |{ lines( lt_pick ) } quantity(ies) confirmed.| INTO TABLE lt_all.
    ENDIF.

    detail_show( mv_delivery ).
    strip->set_texts( val  = lt_all
                      type = COND string( WHEN lv_error = abap_true THEN `Error` ELSE `Success` ) ).

  ENDMETHOD.

  METHOD goods_issue.

    DATA lt_all TYPE string_table.

    TRY.
        source->goods_issue_post( EXPORTING delivery = mv_delivery
                                  IMPORTING messages = DATA(lt_message)
                                            error    = DATA(lv_error) ).
      CATCH cx_root INTO DATA(lx_error).
        lv_error = abap_true.
        lt_message = VALUE #( ( type = `Error` text = lx_error->get_text( ) ) ).
    ENDTRY.
    LOOP AT lt_message INTO DATA(ls_message).
      INSERT ls_message-text INTO TABLE lt_all.
    ENDLOOP.
    IF lv_error = abap_false.
      INSERT |Goods issue for delivery { mv_delivery } posted.| INTO TABLE lt_all.
    ENDIF.

    data_load( ).
    detail_show( mv_delivery ).
    strip->set_texts( val  = lt_all
                      type = COND string( WHEN lv_error = abap_true THEN `Error` ELSE `Success` ) ).

  ENDMETHOD.

  METHOD rows_of.

    LOOP AT deliveries INTO DATA(ls_delivery) WHERE direction = direction.
      DATA(lv_done) = xsdbool( ls_delivery-gi_status = zcerp_if_sd_dlv_source=>cs_gi_status-done ).
      INSERT VALUE #( delivery = ls_delivery-delivery
                      document = VALUE #( title = ls_delivery-delivery
                                          text  = |Delivery type { ls_delivery-delivery_type }| )
                      partner  = condense( |{ ls_delivery-partner_name } ({ ls_delivery-partner })| )
                      date     = COND #( WHEN ls_delivery-date IS NOT INITIAL
                                         THEN zabaputil_cl_util_util_context=>conv_date_to_string(
                                                  val    = ls_delivery-date
                                                  format = `DD.MM.YYYY` ) )
                      status   = VALUE #( text  = COND #( WHEN lv_done = abap_true
                                                          THEN COND #( WHEN direction = zcerp_if_ewm_ext_source=>cs_direction-inbound
                                                                       THEN `received`
                                                                       ELSE `Goods issue posted` )
                                                          ELSE `open` )
                                          state = COND #( WHEN lv_done = abap_true THEN `Success` ELSE `Warning` ) ) ) INTO TABLE result.
    ENDLOOP.

  ENDMETHOD.

  METHOD item_rows_of.

    LOOP AT items INTO DATA(ls_item).
      INSERT VALUE #( item        = ls_item-item
                      material    = ls_item-material
                      description = ls_item-description
                      quantity    = zabaputil_cl_util_util_context=>conv_number_to_string_short( ls_item-quantity )
                      picked      = zabaputil_cl_util_util_context=>conv_number_to_string_short( ls_item-picked )
                      unit        = ls_item-unit
                      state       = COND #( WHEN ls_item-picked < ls_item-quantity THEN `Warning` ELSE `None` )
                      editable    = editable ) INTO TABLE result.
    ENDLOOP.

  ENDMETHOD.

  METHOD picks_changed.

    DATA lv_picked TYPE zcerp_if_ewm_ext_source=>ty_quantity.

    CLEAR: picks, invalid.

    LOOP AT rows INTO DATA(ls_row).
      READ TABLE items INTO DATA(ls_item) WITH KEY item = ls_row-item.
      IF sy-subrc <> 0.
        CONTINUE.
      ENDIF.
      " a number as the user typed it, with comma or point
      DATA(lv_text) = condense( ls_row-picked ).
      IF lv_text IS INITIAL OR lv_text CN `0123456789.,`.
        INSERT ls_row-item INTO TABLE invalid.
        CONTINUE.
      ENDIF.
      lv_picked = zabaputil_cl_util_util_context=>conv_string_to_number( lv_text ).
      IF lv_picked <> ls_item-picked.
        INSERT VALUE #( item   = ls_item-item
                        picked = lv_picked
                        unit   = ls_item-unit ) INTO TABLE picks.
      ENDIF.
    ENDLOOP.

  ENDMETHOD.

ENDCLASS.
