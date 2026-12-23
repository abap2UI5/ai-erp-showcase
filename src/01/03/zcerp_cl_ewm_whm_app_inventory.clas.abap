"! <p class="shorttext synchronized" lang="en">Physical inventory - duplicate a document</p>
"!
"! Start with: <em>?app_start=zcerp_cl_ewm_whm_app_inventory</em>
"! (with <em>&source=demo</em> for the sample documents, without a system, and
"! with <em>&iblnr=...&gjahr=...</em> to open a document at once)
"!
"! Copies an IM physical inventory document (IKPF/ISEG) into a new one: the
"! same plant, storage location, special stock, posting block, freeze of the
"! book inventory, inventory number, reference and grouping, the same items
"! (material, batch, stock type, unit, sales order), planned and dated today.
"!
"! Document and copy come from a <em>zcerp_if_ewm_inv_source</em>:
"! zcerp_cl_ewm_inv_source_live, which reads and creates through
"! business-api. With <em>source=demo</em> business-api answers with its
"! mock - two sample documents, and a copy is kept for the session
"! (zcerp_cl_99_app, the common entry, in every roundtrip).
CLASS zcerp_cl_ewm_whm_app_inventory DEFINITION
  INHERITING FROM zcerp_cl_99_app
  PUBLIC
  FINAL
  CREATE PUBLIC .

  PUBLIC SECTION.


    " ONLY bound data here - PUBLIC attributes are serialized every roundtrip
    TYPES:
      BEGIN OF ty_s_fact,
        label TYPE string,
        value TYPE string,
      END OF ty_s_fact,
      BEGIN OF ty_s_item,
        item       TYPE string,
        material   TYPE string,
        batch      TYPE string,
        stock_type TYPE string,
        unit       TYPE string,
        sales_ord  TYPE string,
      END OF ty_s_item,
      BEGIN OF ty_s_msg,
        type    TYPE string,
        message TYPE string,
      END OF ty_s_msg.

    DATA iblnr     TYPE string.
    DATA gjahr     TYPE string.
    DATA loaded    TYPE abap_bool.
    DATA title     TYPE string.
    DATA t_fact    TYPE STANDARD TABLE OF ty_s_fact WITH EMPTY KEY.
    DATA t_item    TYPE STANDARD TABLE OF ty_s_item WITH EMPTY KEY.
    DATA t_msg     TYPE STANDARD TABLE OF ty_s_msg WITH EMPTY KEY.
    " the outcome of the last action, shown as a strip above the document
    DATA has_msg     TYPE abap_bool.

  PROTECTED SECTION.
    METHODS app_main REDEFINITION.
    DATA client TYPE REF TO z2ui5_if_client.
    " `demo` or empty - which source the app was started with
    DATA mo_source TYPE REF TO zcerp_if_ewm_inv_source.
    " the document as read, the one a copy is made of - not bound
    DATA ms_header TYPE zcerp_if_ewm_inv_source=>ty_s_header.

    METHODS view_display.
    METHODS on_event.
    METHODS document_read.
    METHODS document_copy.
    METHODS messages_set
      IMPORTING
        messages TYPE zcerp_if_ewm_inv_source=>ty_t_message.

  PRIVATE SECTION.
ENDCLASS.


CLASS zcerp_cl_ewm_whm_app_inventory IMPLEMENTATION.

  METHOD app_main.

    me->client = client.

    IF client->check_on_init( ).
      mo_source = NEW zcerp_cl_ewm_inv_source_live( ).
      iblnr = client->get_start_param( `iblnr` ).
      gjahr = client->get_start_param( `gjahr` ).
      IF iblnr IS INITIAL.
        iblnr = sample( `EWM_INVENTORY_DOCUMENT` ).
      ENDIF.
      IF gjahr IS INITIAL.
        DATA(lv_today) = zabaputil_cl_util_util_context=>time_get_user_now( )-date.
        gjahr = lv_today(4).
      ENDIF.
      IF iblnr IS NOT INITIAL.
        document_read( ).
        has_msg = xsdbool( t_msg IS NOT INITIAL ).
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

    DATA(box) = zcerp_cl_99_showcase=>workspace( page = page app = `ZCERP_CL_EWM_WHM_APP_INVENTORY`
        title = `Duplicate inventory document` ).

    box->ele( `HBox`
        )->a( n = `alignItems` v = `End`
        )->a( n = `wrap`       v = `Wrap`

        )->ele( `VBox`
            )->a( n = `class` v = `sapUiSmallMarginEnd`
            )->tag( `Label`
                )->a( n = `text`     v = `Inventory document`
                )->a( n = `labelFor` v = `iblnr`
            )->tag( `Input`
                )->a( n = `id`     v = `iblnr`
                )->a( n = `value`  v = client->_bind( iblnr )
                )->a( n = `width`  v = `12rem`
                )->a( n = `submit` v = client->_event( `READ` )
        )->end(

        )->ele( `VBox`
            )->a( n = `class` v = `sapUiSmallMarginEnd`
            )->tag( `Label`
                )->a( n = `text`     v = `Fiscal year`
                )->a( n = `labelFor` v = `gjahr`
            )->tag( `Input`
                )->a( n = `id`     v = `gjahr`
                )->a( n = `value`  v = client->_bind( gjahr )
                )->a( n = `width`  v = `6rem`
                )->a( n = `submit` v = client->_event( `READ` )
        )->end(

        )->tag( `Button`
            )->a( n = `text`  v = `Read`
            )->a( n = `icon`  v = `sap-icon://search`
            )->a( n = `class` v = `sapUiSmallMarginEnd`
            )->a( n = `press` v = client->_event( `READ` )
        )->tag( `Button`
            )->a( n = `text`    v = `Duplicate`
            )->a( n = `icon`    v = `sap-icon://copy`
            )->a( n = `type`    v = `Emphasized`
            )->a( n = `enabled` v = client->_bind( loaded )
            )->a( n = `press`   v = client->_event( `COPY` ) ).

    strip->set_output( client      = client
                       view        = box
                       style_class = `sapUiSmallMarginTop` ).

    box->ele( `List`
        )->a( n = `items`      v = client->_bind( t_msg )
        )->a( n = `visible`    v = client->_bind( has_msg )
        )->a( n = `headerText` v = `Messages`
        )->a( n = `class`      v = `sapUiSmallMarginTop`

        )->tag( `StandardListItem`
            )->a( n = `title`     v = `{MESSAGE}`
            )->a( n = `info`      v = `{TYPE}`
            )->a( n = `wrapping`  v = `true` ).

    box->tag( `Title`
        )->a( n = `text`       v = client->_bind( title )
        )->a( n = `titleStyle` v = `H3`
        )->a( n = `visible`    v = client->_bind( loaded )
        )->a( n = `class`      v = `sapUiMediumMarginTop` ).

    box->ele( `List`
        )->a( n = `items`   v = client->_bind( t_fact )
        )->a( n = `visible` v = client->_bind( loaded )

        )->tag( `DisplayListItem`
            )->a( n = `label` v = `{LABEL}`
            )->a( n = `value` v = `{VALUE}` ).

    box->ele( `Table`
        )->a( n = `items`      v = client->_bind( t_item )
        )->a( n = `visible`    v = client->_bind( loaded )
        )->a( n = `headerText` v = `Items`
        )->a( n = `noDataText` v = `No items`
        )->a( n = `class`      v = `sapUiSmallMarginTop`

        )->ele( `columns`
            )->ele( `Column`
                )->tag( `Text`
                    )->a( n = `text` v = `Item`
            )->end(
            )->ele( `Column`
                )->tag( `Text`
                    )->a( n = `text` v = `Material`
            )->end(
            )->ele( `Column`
                )->tag( `Text`
                    )->a( n = `text` v = `Batch`
            )->end(
            )->ele( `Column`
                )->tag( `Text`
                    )->a( n = `text` v = `Stock type`
            )->end(
            )->ele( `Column`
                )->tag( `Text`
                    )->a( n = `text` v = `Unit`
            )->end(
            )->ele( `Column`
                )->tag( `Text`
                    )->a( n = `text` v = `Sales order`
            )->end(
        )->end(

        )->ele( `items`
            )->ele( `ColumnListItem`
                )->ele( `cells`
                    )->tag( `Text`
                        )->a( n = `text` v = `{ITEM}`
                    )->tag( `Text`
                        )->a( n = `text` v = `{MATERIAL}`
                    )->tag( `Text`
                        )->a( n = `text` v = `{BATCH}`
                    )->tag( `Text`
                        )->a( n = `text` v = `{STOCK_TYPE}`
                    )->tag( `Text`
                        )->a( n = `text` v = `{UNIT}`
                    )->tag( `Text`
                        )->a( n = `text` v = `{SALES_ORD}` ).

    client->view_display( view->stringify( ) ).

  ENDMETHOD.

  METHOD on_event.

    CASE client->get_event( ).
      WHEN `READ`.
        document_read( ).
      WHEN `COPY`.
        document_copy( ).
    ENDCASE.

    has_msg = xsdbool( t_msg IS NOT INITIAL ).

  ENDMETHOD.

  METHOD document_read.

    CLEAR: loaded, title, t_fact, t_item, t_msg, ms_header.
    strip->clear( ).

    iblnr = condense( iblnr ).
    gjahr = condense( gjahr ).
    IF iblnr IS INITIAL OR gjahr IS INITIAL.
      strip->set( val  = `Please enter an inventory document and a fiscal year.`
                  type = `Warning` ).
      RETURN.
    ENDIF.

    mo_source->document_read( EXPORTING document = iblnr
                                        year     = gjahr
                              IMPORTING header   = ms_header
                                        items    = DATA(lt_items)
                                        failed   = DATA(lv_failed)
                                        messages = DATA(lt_messages) ).

    IF lv_failed = abap_true.
      strip->set( val  = |Inventory document { iblnr }/{ gjahr } could not be read.|
                  type = `Error` ).
      messages_set( lt_messages ).
      RETURN.
    ENDIF.

    loaded = abap_true.
    title  = |Inventory document { ms_header-document }/{ ms_header-year }|.

    t_fact = VALUE #(
      ( label = `Plant / storage location` value = |{ ms_header-plant } / { ms_header-location }| )
      ( label = `Special stock`           value = COND #( WHEN ms_header-special_stock IS INITIAL
                                                          THEN `-` ELSE ms_header-special_stock ) )
      ( label = `Posting block`          value = COND #( WHEN ms_header-posting_block = abap_true
                                                          THEN `yes` ELSE `no` ) )
      ( label = `Book inventory frozen`  value = COND #( WHEN ms_header-book_frozen = abap_true
                                                          THEN `yes` ELSE `no` ) )
      ( label = `Inventory number`          value = COND #( WHEN ms_header-inventory_number IS INITIAL
                                                          THEN `-` ELSE ms_header-inventory_number ) )
      ( label = `Reference`                value = COND #( WHEN ms_header-reference IS INITIAL
                                                          THEN `-` ELSE ms_header-reference ) )
      ( label = `Items`              value = |{ lines( lt_items ) }| ) ).

    LOOP AT lt_items INTO DATA(ls_item).
      INSERT VALUE #( item       = ls_item-item
                      material   = ls_item-material
                      batch      = ls_item-batch
                      stock_type = ls_item-stock_type
                      unit       = ls_item-unit
                      sales_ord  = COND #( WHEN ls_item-sales_order IS NOT INITIAL
                                           THEN |{ ls_item-sales_order }/{ ls_item-sales_item }| ) )
             INTO TABLE t_item.
    ENDLOOP.

  ENDMETHOD.

  METHOD document_copy.

    CLEAR t_msg.
    strip->clear( ).

    IF loaded = abap_false OR ms_header IS INITIAL.
      strip->set( val  = `Please read an inventory document first.`
                  type = `Warning` ).
      RETURN.
    ENDIF.

    mo_source->document_copy( EXPORTING document     = ms_header-document
                                        year         = ms_header-year
                              IMPORTING new_document = DATA(lv_document)
                                        new_year     = DATA(lv_year)
                                        failed       = DATA(lv_failed)
                                        messages     = DATA(lt_messages) ).

    messages_set( lt_messages ).

    IF lv_failed = abap_true.
      strip->set( val  = |Inventory document { ms_header-document }/{ ms_header-year } was not duplicated.|
                  type = `Error` ).
      RETURN.
    ENDIF.

    strip->set( val  = |New inventory document { lv_document }/{ lv_year } created | &&
                       |(copy of { ms_header-document }/{ ms_header-year }).|
                type = `Success` ).

  ENDMETHOD.

  METHOD messages_set.

    t_msg = VALUE #( FOR ls_ret IN messages
                     ( type    = SWITCH #( ls_ret-type
                                           WHEN `E` OR `A` OR `X` THEN `Error`
                                           WHEN `W`               THEN `Warning`
                                           WHEN `S`               THEN `Success`
                                           ELSE                        `Info` )
                       message = ls_ret-text ) ).

  ENDMETHOD.

ENDCLASS.
