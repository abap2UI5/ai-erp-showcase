"! <p class="shorttext synchronized" lang="en">Quality notifications - the app</p>
"!
"! Start with: <em>?app_start=zcerp_cl_qm_notif_app</em>
"! (with <em>&source=demo</em> for the sample notifications, without a
"! system, and <em>&material=...</em> to narrow at once)
"!
"! The quality notifications as a board (z2ui5_cl_cci_kanban): a column per
"! status - open, in process, completed. Dragging a card to the next column
"! puts the notification in process or completes it; a step back is not
"! allowed and the card goes back. Beside it the defects of the
"! notifications as a Pareto chart (z2ui5_cl_cci_chartjs_cfg=>pareto) - the
"! few defect types that make most of them. A tap on a card shows the
"! notification with its defects, and further defects from the catalog are
"! added there; a new notification is created with its first defect from
"! the catalog (defect type and location). The screen and the code are
"! English.
"!
"! The notifications come from a <em>zcerp_if_qm_notif_source</em>:
"! zcerp_cl_qm_notif_source_live, which reads and posts through
"! business-api. With <em>source=demo</em> business-api answers with its
"! mock - twelve notifications of plant 1000 in every status.
CLASS zcerp_cl_qm_notif_app DEFINITION
  INHERITING FROM zcerp_cl_99_app
  PUBLIC
  FINAL
  CREATE PUBLIC.

  PUBLIC SECTION.

    " ONLY bound data here - PUBLIC attributes are serialized every roundtrip
    TYPES:
      BEGIN OF ty_s_key,
        key  TYPE string,
        text TYPE string,
      END OF ty_s_key,
      BEGIN OF ty_s_defect_row,
        item     TYPE string,
        code     TYPE string,
        location TYPE string,
        text     TYPE string,
      END OF ty_s_defect_row.
    TYPES ty_t_key TYPE STANDARD TABLE OF ty_s_key WITH EMPTY KEY.
    TYPES ty_t_defect_row TYPE STANDARD TABLE OF ty_s_defect_row WITH EMPTY KEY.

    " the filter: the material as select-options, the notification type
    DATA selection   TYPE REF TO z2ui5_cl_utk_var_filter.
    DATA type        TYPE string.
    DATA t_type      TYPE ty_t_key.

    " the board and the chart
    DATA t_column    TYPE z2ui5_cl_cci_kanban=>ty_t_column.
    DATA t_card      TYPE z2ui5_cl_cci_kanban=>ty_t_card.
    DATA s_pareto    TYPE z2ui5_cl_cci_chartjs=>ty_chart.

    " the notification tapped
    DATA has_detail   TYPE abap_bool.
    DATA detail_title TYPE string.
    DATA detail_text  TYPE string.
    DATA t_defect_row TYPE ty_t_defect_row.
    DATA can_add      TYPE abap_bool.

    " the catalogs
    DATA t_code       TYPE ty_t_key.
    DATA t_location   TYPE ty_t_key.
    DATA t_priority   TYPE ty_t_key.
    DATA t_new_type   TYPE ty_t_key.

    " a defect to add to the notification tapped
    DATA add_code     TYPE string.
    DATA add_location TYPE string.
    DATA add_text     TYPE string.

    " a new notification
    DATA create_open  TYPE abap_bool.
    DATA new_type     TYPE string VALUE `Q3`.
    DATA new_text     TYPE string.
    DATA new_priority TYPE string VALUE `3`.
    DATA new_material TYPE string.
    DATA new_batch    TYPE string.
    DATA new_lot      TYPE string.
    DATA new_quantity TYPE string.
    DATA new_unit     TYPE string VALUE `ST`.
    DATA new_code     TYPE string.
    DATA new_location TYPE string.

    "! The board: the three columns with their count, a card per notification
    "! - the overdue and the urgent ones in the colour of an error or a
    "! warning, the completed ones fixed
    "! @parameter today | what is overdue
    CLASS-METHODS board_build
      IMPORTING
        notifs  TYPE zcerp_if_qm_notif_source=>ty_t_notif
        defects TYPE zcerp_if_qm_notif_source=>ty_t_defect
        today   TYPE d
      EXPORTING
        columns TYPE z2ui5_cl_cci_kanban=>ty_t_column
        cards   TYPE z2ui5_cl_cci_kanban=>ty_t_card.

    "! The defects counted by defect type, for the Pareto chart
    CLASS-METHODS pareto_items
      IMPORTING
        defects       TYPE zcerp_if_qm_notif_source=>ty_t_defect
      RETURNING
        VALUE(result) TYPE z2ui5_cl_cci_chartjs_cfg=>ty_t_category.

    "! What a move of a card on the board asks for: the status to set -
    "! empty when the move is not allowed (backwards, or within a column)
    CLASS-METHODS move_status
      IMPORTING
        from          TYPE string
        to            TYPE string
      RETURNING
        VALUE(result) TYPE string.

  PROTECTED SECTION.
    METHODS app_main REDEFINITION.
    DATA client      TYPE REF TO z2ui5_if_client.
    DATA source      TYPE REF TO zcerp_if_qm_notif_source.
    DATA notif       TYPE string.
    DATA mt_notif    TYPE zcerp_if_qm_notif_source=>ty_t_notif.
    DATA mt_defect   TYPE zcerp_if_qm_notif_source=>ty_t_defect.

    METHODS view_display.
    METHODS on_event.
    METHODS notifs_load.
    METHODS codes_load.
    METHODS detail_show.
    METHODS card_move.
    METHODS defect_add.
    METHODS notif_create.
    METHODS source_get
      RETURNING
        VALUE(result) TYPE REF TO zcerp_if_qm_notif_source.
    "! A defect of the catalogs as the source takes it
    METHODS defect_of
      IMPORTING
        code          TYPE string
        location      TYPE string
        text          TYPE string
      RETURNING
        VALUE(result) TYPE zcerp_if_qm_notif_source=>ty_s_defect.

  PRIVATE SECTION.
ENDCLASS.


CLASS zcerp_cl_qm_notif_app IMPLEMENTATION.

  METHOD app_main.

    me->client = client.

    IF client->check_on_init( ).
      selection = z2ui5_cl_utk_var_filter=>factory_by_fields(
          fields = VALUE #( ( name = `MATERIAL` label = `Material` ) )
          langu  = `E`
          app    = zabaputil_cl_util_util_context=>rtti_get_classname_by_ref( me ) ).
      selection->set_value( name  = `MATERIAL`
                            val   = client->get_start_param( `material` )
                            upper = abap_true ).
      t_type = VALUE #( ( key = ``   text = `All` )
                        ( key = `Q1` text = `Q1 Customer complaint` )
                        ( key = `Q2` text = `Q2 Complaint against supplier` )
                        ( key = `Q3` text = `Q3 Internal notification` ) ).
      t_new_type = VALUE #( ( key = `Q1` text = `Q1 Customer complaint` )
                            ( key = `Q2` text = `Q2 Complaint against supplier` )
                            ( key = `Q3` text = `Q3 Internal notification` ) ).
      t_priority = VALUE #( ( key = `1` text = `1 Very high` )
                            ( key = `2` text = `2 High` )
                            ( key = `3` text = `3 Medium` )
                            ( key = `4` text = `4 Low` ) ).
      codes_load( ).
      notifs_load( ).
      view_display( ).
    ELSEIF client->check_on_navigated( ).
      " back from the dialog of a select-option
      selection->main( client ).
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

    DATA(box) = zcerp_cl_99_showcase=>workspace( page = page app = `ZCERP_CL_QM_NOTIF_APP`
        title = `Quality notifications` ).

    selection->set_output( client = client
                           view   = box ).

    box->ele( `HBox`
        )->a( n = `alignItems` v = `End`
        )->a( n = `wrap`       v = `Wrap`
        )->ele( `VBox`
            )->a( n = `class` v = `sapUiSmallMarginEnd`
            )->tag( `Label`
                )->a( n = `text`     v = `Notification type`
                )->a( n = `labelFor` v = `type`
            )->ele( `Select`
                )->a( n = `id`          v = `type`
                )->a( n = `selectedKey` v = client->_bind( type )
                )->a( n = `items`       v = client->_bind( t_type )
                )->a( n = `width`       v = `14rem`
                )->tag( n = `Item` ns = `core`
                    )->a( n = `key`  v = `{KEY}`
                    )->a( n = `text` v = `{TEXT}`
            )->end(
        )->end(
    )->end(
        )->tag( `Button`
            )->a( n = `text`  v = `Search`
            )->a( n = `icon`  v = `sap-icon://search`
            )->a( n = `type`  v = `Emphasized`
            )->a( n = `press` v = client->_event( `SEARCH` )
            )->a( n = `class` v = `sapUiSmallMarginEnd`
        )->tag( `Button`
            )->a( n = `text`  v = `New notification`
            )->a( n = `icon`  v = `sap-icon://add`
            )->a( n = `press` v = client->_event( `NEW` ) ).

    strip->set_output( client      = client
                       view        = box
                       style_class = `sapUiSmallMarginTop` ).

    DATA(new) = box->ele( `Panel`
        )->a( n = `headerText` v = `New quality notification`
        )->a( n = `visible`    v = client->_bind( create_open )
        )->a( n = `class`      v = `sapUiSmallMarginTop`
        )->ele( `HBox`
            )->a( n = `wrap` v = `Wrap` ).

    new->ele( `VBox`
        )->a( n = `class` v = `sapUiSmallMarginEnd`
        )->tag( `Label`
            )->a( n = `text`     v = `Notification type`
            )->a( n = `labelFor` v = `newType`
        )->ele( `Select`
            )->a( n = `id`          v = `newType`
            )->a( n = `selectedKey` v = client->_bind( new_type )
            )->a( n = `items`       v = client->_bind( t_new_type )
            )->tag( n = `Item` ns = `core`
                )->a( n = `key`  v = `{KEY}`
                )->a( n = `text` v = `{TEXT}`
        )->end(
    )->end(
        )->tag( `Label`
            )->a( n = `text`     v = `Priority`
            )->a( n = `labelFor` v = `newPriority`
        )->ele( `Select`
            )->a( n = `id`          v = `newPriority`
            )->a( n = `selectedKey` v = client->_bind( new_priority )
            )->a( n = `items`       v = client->_bind( t_priority )
            )->tag( n = `Item` ns = `core`
                )->a( n = `key`  v = `{KEY}`
                )->a( n = `text` v = `{TEXT}` ).

    new->ele( `VBox`
        )->a( n = `class` v = `sapUiSmallMarginEnd`
        )->a( n = `width` v = `20rem`
        )->tag( `Label`
            )->a( n = `text`     v = `Short text`
            )->a( n = `labelFor` v = `newText`
            )->a( n = `required` v = `true`
        )->tag( `Input`
            )->a( n = `id`    v = `newText`
            )->a( n = `value` v = client->_bind( new_text )
        )->tag( `Label`
            )->a( n = `text`     v = `Material`
            )->a( n = `labelFor` v = `newMaterial`
        )->tag( `Input`
            )->a( n = `id`    v = `newMaterial`
            )->a( n = `value` v = client->_bind( new_material )
        )->tag( `Label`
            )->a( n = `text`     v = `Batch / inspection lot`
            )->a( n = `labelFor` v = `newBatch`
        )->ele( `HBox`
            )->tag( `Input`
                )->a( n = `id`          v = `newBatch`
                )->a( n = `value`       v = client->_bind( new_batch )
                )->a( n = `placeholder` v = `Batch`
                )->a( n = `class`       v = `sapUiTinyMarginEnd`
            )->tag( `Input`
                )->a( n = `value`       v = client->_bind( new_lot )
                )->a( n = `placeholder` v = `Inspection lot` ).

    new->ele( `VBox`
        )->a( n = `class` v = `sapUiSmallMarginEnd`
        )->a( n = `width` v = `18rem`
        )->tag( `Label`
            )->a( n = `text`     v = `Complaint quantity`
            )->a( n = `labelFor` v = `newQuantity`
        )->ele( `HBox`
            )->tag( `Input`
                )->a( n = `id`    v = `newQuantity`
                )->a( n = `value` v = client->_bind( new_quantity )
                )->a( n = `class` v = `sapUiTinyMarginEnd`
            )->tag( `Input`
                )->a( n = `value` v = client->_bind( new_unit )
                )->a( n = `width` v = `5rem`
        )->end(
        )->tag( `Label`
            )->a( n = `text`     v = `Defect type`
            )->a( n = `labelFor` v = `newCode`
        )->ele( `Select`
            )->a( n = `id`          v = `newCode`
            )->a( n = `selectedKey` v = client->_bind( new_code )
            )->a( n = `items`       v = client->_bind( t_code )
            )->a( n = `width`       v = `100%`
            )->tag( n = `Item` ns = `core`
                )->a( n = `key`  v = `{KEY}`
                )->a( n = `text` v = `{TEXT}`
        )->end(
    )->end(
        )->tag( `Label`
            )->a( n = `text`     v = `Defect location`
            )->a( n = `labelFor` v = `newLocation`
        )->ele( `Select`
            )->a( n = `id`          v = `newLocation`
            )->a( n = `selectedKey` v = client->_bind( new_location )
            )->a( n = `items`       v = client->_bind( t_location )
            )->a( n = `width`       v = `100%`
            )->tag( n = `Item` ns = `core`
                )->a( n = `key`  v = `{KEY}`
                )->a( n = `text` v = `{TEXT}` ).

    new->ele( `VBox`
        )->a( n = `justifyContent` v = `End`
        )->tag( `Button`
            )->a( n = `text`  v = `Create`
            )->a( n = `icon`  v = `sap-icon://save`
            )->a( n = `type`  v = `Emphasized`
            )->a( n = `press` v = client->_event( `CREATE` )
            )->a( n = `class` v = `sapUiTinyMarginBottom`
        )->tag( `Button`
            )->a( n = `text`  v = `Cancel`
            )->a( n = `press` v = client->_event( `CREATE_CANCEL` ) ).

    z2ui5_cl_cci_kanban=>render(
        view        = box->ele( `VBox`
                          )->a( n = `class` v = `sapUiSmallMarginTop` )
        columns     = client->_bind( t_column )
        cards       = client->_bind( t_card )
        columnwidth = `22rem`
        cardmove    = client->_event( val   = `MOVE`
                                      t_arg = VALUE #( ( `${$parameters>/key}` )
                                                       ( `${$parameters>/from}` )
                                                       ( `${$parameters>/to}` ) ) )
        cardpress   = client->_event( val = `CARD`
                                      arg = `${$parameters>/key}` ) ).

    DATA(lower) = box->ele( `HBox`
        )->a( n = `wrap`  v = `Wrap`
        )->a( n = `class` v = `sapUiSmallMarginTop` ).

    z2ui5_cl_cci_chartjs=>render(
        view    = lower->ele( `VBox`
                      )->a( n = `class` v = `sapUiMediumMarginEnd`
                      )->tag( `Title`
                          )->a( n = `text`  v = `Defect types - Pareto`
                          )->a( n = `level` v = `H4` )
        config  = client->_bind( val          = s_pareto
                                 omit_initial = abap_true )
        plugins = z2ui5_cl_cci_chartjs=>cs_plugin-annotation
        width   = `560px`
        height  = `320px` ).

    DATA(detail) = lower->ele( `VBox`
        )->a( n = `visible` v = client->_bind( has_detail )
        )->a( n = `width`   v = `34rem` ).

    detail->tag( `Title`
        )->a( n = `text`  v = client->_bind( detail_title )
        )->a( n = `level` v = `H4` ).
    detail->tag( `Text`
        )->a( n = `text` v = client->_bind( detail_text ) ).

    detail->ele( `Table`
        )->a( n = `items` v = client->_bind( t_defect_row )
        )->a( n = `class` v = `sapUiTinyMarginTop`
        )->ele( `columns`
            )->ele( `Column`
                )->a( n = `width` v = `3rem`
                )->tag( `Text`
                    )->a( n = `text` v = `Item`
            )->end(
            )->ele( `Column`
                )->tag( `Text`
                    )->a( n = `text` v = `Defect type`
            )->end(
            )->ele( `Column`
                )->tag( `Text`
                    )->a( n = `text` v = `Defect location`
            )->end(
            )->ele( `Column`
                )->tag( `Text`
                    )->a( n = `text` v = `Text`
            )->end(
        )->end(
        )->ele( `items`
            )->ele( `ColumnListItem`
                )->ele( `cells`
                    )->tag( `Text`
                        )->a( n = `text` v = `{ITEM}`
                    )->tag( `Text`
                        )->a( n = `text` v = `{CODE}`
                    )->tag( `Text`
                        )->a( n = `text` v = `{LOCATION}`
                    )->tag( `Text`
                        )->a( n = `text` v = `{TEXT}` ).

    detail->ele( `HBox`
        )->a( n = `wrap`       v = `Wrap`
        )->a( n = `alignItems` v = `Center`
        )->a( n = `visible`    v = client->_bind( can_add )
        )->a( n = `class`      v = `sapUiTinyMarginTop`
        )->ele( `Select`
            )->a( n = `selectedKey` v = client->_bind( add_code )
            )->a( n = `items`       v = client->_bind( t_code )
            )->a( n = `width`       v = `11rem`
            )->a( n = `class`       v = `sapUiTinyMarginEnd`
            )->tag( n = `Item` ns = `core`
                )->a( n = `key`  v = `{KEY}`
                )->a( n = `text` v = `{TEXT}`
        )->end(
        )->ele( `Select`
            )->a( n = `selectedKey` v = client->_bind( add_location )
            )->a( n = `items`       v = client->_bind( t_location )
            )->a( n = `width`       v = `9rem`
            )->a( n = `class`       v = `sapUiTinyMarginEnd`
            )->tag( n = `Item` ns = `core`
                )->a( n = `key`  v = `{KEY}`
                )->a( n = `text` v = `{TEXT}`
        )->end(
    )->end(
        )->tag( `Input`
            )->a( n = `value`       v = client->_bind( add_text )
            )->a( n = `placeholder` v = `Text`
            )->a( n = `width`       v = `8rem`
            )->a( n = `class`       v = `sapUiTinyMarginEnd`
        )->tag( `Button`
            )->a( n = `text`  v = `Add defect`
            )->a( n = `icon`  v = `sap-icon://add`
            )->a( n = `press` v = client->_event( `ADD` ) ).

    client->view_display( view->stringify( ) ).

  ENDMETHOD.

  METHOD on_event.

    CASE client->get_event( ).
      WHEN `SEARCH`.
        notifs_load( ).
      WHEN `MOVE`.
        card_move( ).
      WHEN `CARD`.
        notif = client->get_event_arg( ).
        detail_show( ).
      WHEN `ADD`.
        defect_add( ).
      WHEN `NEW`.
        create_open = abap_true.
        " a single material of the selection is the one of the new notification
        DATA(lt_material) = selection->range( name  = `MATERIAL`
                                              upper = abap_true ).
        new_material = COND #( WHEN lines( lt_material ) = 1 AND lt_material[ 1 ]-sign = `I` AND lt_material[ 1 ]-option = `EQ`
                               THEN lt_material[ 1 ]-low ).
      WHEN `CREATE`.
        notif_create( ).
      WHEN `CREATE_CANCEL`.
        create_open = abap_false.
    ENDCASE.

  ENDMETHOD.

  METHOD source_get.

    IF source IS NOT BOUND.
      source = NEW zcerp_cl_qm_notif_source_live( ).
    ENDIF.
    result = source.

  ENDMETHOD.

  METHOD codes_load.

    TRY.
        source_get( )->codes_read( EXPORTING catalog  = zcerp_if_qm_notif_source=>c_catalog-defect
                                   IMPORTING codes    = DATA(lt_code)
                                             messages = DATA(lt_message) ).
        t_code = VALUE #( FOR ls_code IN lt_code ( key  = |{ ls_code-group }/{ ls_code-code }|
                                                   text = |{ ls_code-code } { ls_code-text }| ) ).
        source_get( )->codes_read( EXPORTING catalog  = zcerp_if_qm_notif_source=>c_catalog-location
                                   IMPORTING codes    = lt_code ).
        t_location = VALUE #( FOR ls_place IN lt_code ( key  = |{ ls_place-group }/{ ls_place-code }|
                                                        text = |{ ls_place-code } { ls_place-text }| ) ).
        INSERT VALUE #( key  = ``
                        text = `no location` ) INTO t_location INDEX 1.
        new_code = VALUE #( t_code[ 1 ]-key OPTIONAL ).
        add_code = new_code.
        IF lt_message IS NOT INITIAL.
          strip->set_texts( val  = lt_message
                            type = `Error` ).
        ENDIF.
      CATCH cx_root INTO DATA(lx_error).
        strip->set( val  = lx_error->get_text( )
                    type = `Error` ).
    ENDTRY.

  ENDMETHOD.

  METHOD notifs_load.

    CLEAR: mt_notif, mt_defect, t_card, s_pareto.
    has_detail = abap_false.

    TRY.
        source_get( )->notifs_read( EXPORTING filter   = VALUE #( type     = COND #( WHEN type IS NOT INITIAL
                                                                                     THEN VALUE #( ( sign = `I` option = `EQ` low = type ) ) )
                                                                  material = selection->range( name  = `MATERIAL`
                                                                                               upper = abap_true ) )
                                    IMPORTING notifs   = mt_notif
                                              defects  = mt_defect
                                              messages = DATA(lt_message) ).
        IF lt_message IS NOT INITIAL.
          strip->set_texts( val  = lt_message
                            type = `Error` ).
          RETURN.
        ENDIF.
        board_build( EXPORTING notifs  = mt_notif
                               defects = mt_defect
                               today   = zabaputil_cl_util_util_context=>time_get_utc_now( )-date
                     IMPORTING columns = t_column
                               cards   = t_card ).
        s_pareto = z2ui5_cl_cci_chartjs_cfg=>pareto( items = pareto_items( mt_defect )
                                                     label = `Defects` ).
        IF notif IS NOT INITIAL AND line_exists( mt_notif[ notif = notif ] ).
          detail_show( ).
        ENDIF.
        IF strip->mv_type <> `Success`.
          strip->set( |{ lines( mt_notif ) } notifications, { lines( mt_defect ) } defects. Drag a card into the next column to move it on.| ).
        ENDIF.
      CATCH cx_root INTO DATA(lx_error).
        strip->set( val  = lx_error->get_text( )
                    type = `Error` ).
    ENDTRY.

  ENDMETHOD.

  METHOD detail_show.

    CLEAR: t_defect_row, detail_title, detail_text, add_text.
    has_detail = abap_false.

    READ TABLE mt_notif INTO DATA(ls_notif) WITH KEY notif = notif.
    IF sy-subrc <> 0.
      RETURN.
    ENDIF.

    detail_title = |Notification { ls_notif-notif } - { ls_notif-text }|.
    detail_text  = |{ ls_notif-type }, priority { ls_notif-priority }, Material { ls_notif-material }| &&
                   COND #( WHEN ls_notif-batch IS NOT INITIAL THEN |, batch { ls_notif-batch }| ) &&
                   COND #( WHEN ls_notif-lot IS NOT INITIAL THEN |, inspection lot { ls_notif-lot }| ) &&
                   |, { zabaputil_cl_util_util_context=>conv_number_to_string_short( ls_notif-quantity ) } { ls_notif-unit } complained|.
    " no WHERE on a field named notif: the transpiler reads it as NOT
    LOOP AT mt_defect INTO DATA(ls_defect).
      IF ls_defect-notif = notif.
        INSERT VALUE #( item     = ls_defect-item
                        code     = |{ ls_defect-code } { ls_defect-code_text }|
                        location = ls_defect-location_text
                        text     = ls_defect-text ) INTO TABLE t_defect_row.
      ENDIF.
    ENDLOOP.
    can_add = xsdbool( ls_notif-status <> zcerp_if_qm_notif_source=>c_status-completed ).
    has_detail = abap_true.

  ENDMETHOD.

  METHOD card_move.

    DATA lt_message TYPE string_table.
    DATA lv_error   TYPE abap_bool.

    DATA(lv_notif) = client->get_event_arg( ).
    DATA(lv_status) = move_status( from = client->get_event_arg( 2 )
                                   to   = client->get_event_arg( 3 ) ).
    IF lv_status IS INITIAL.
      IF client->get_event_arg( 2 ) <> client->get_event_arg( 3 ).
        strip->set( val  = |Notification { lv_notif }: a step back is not possible.|
                    type = `Warning` ).
      ENDIF.
    ELSE.
      TRY.
          source_get( )->status_set( EXPORTING notif    = lv_notif
                                               status   = lv_status
                                     IMPORTING messages = lt_message
                                               is_error = lv_error ).
        CATCH cx_root INTO DATA(lx_error).
          lv_error = abap_true.
          lt_message = VALUE #( ( lx_error->get_text( ) ) ).
      ENDTRY.
      strip->set_texts( val  = lt_message
                        type = COND string( WHEN lv_error = abap_true THEN `Error` ELSE `Success` ) ).
    ENDIF.
    " the board as the system has it - a refused move goes back
    notif = lv_notif.
    notifs_load( ).

  ENDMETHOD.

  METHOD defect_of.

    SPLIT code AT `/` INTO result-code_group result-code.
    SPLIT location AT `/` INTO result-location_group result-location.
    result-text = text.

  ENDMETHOD.

  METHOD defect_add.

    DATA lt_message TYPE string_table.
    DATA lv_error   TYPE abap_bool.

    TRY.
        source_get( )->defects_add( EXPORTING notif    = notif
                                              defects  = VALUE #( ( defect_of( code     = add_code
                                                                               location = add_location
                                                                               text     = add_text ) ) )
                                    IMPORTING messages = lt_message
                                              is_error = lv_error ).
      CATCH cx_root INTO DATA(lx_error).
        lv_error = abap_true.
        lt_message = VALUE #( ( lx_error->get_text( ) ) ).
    ENDTRY.
    strip->set_texts( val  = lt_message
                      type = COND string( WHEN lv_error = abap_true THEN `Error` ELSE `Success` ) ).
    IF lv_error = abap_false.
      notifs_load( ).
    ENDIF.

  ENDMETHOD.

  METHOD notif_create.

    DATA lt_message TYPE string_table.
    DATA lv_error   TYPE abap_bool.
    DATA lv_quantity TYPE zcerp_if_qm_notif_source=>ty_quantity.

    IF new_text IS INITIAL.
      strip->set( val  = `Please enter a short text.`
                  type = `Error` ).
      RETURN.
    ENDIF.
    IF new_quantity IS NOT INITIAL.
      IF zabaputil_cl_util_util_context=>check_is_number_text( new_quantity ) = abap_false.
        strip->set( val  = |{ new_quantity } is not a quantity.|
                    type = `Error` ).
        RETURN.
      ENDIF.
      lv_quantity = zabaputil_cl_util_util_context=>conv_string_to_number( new_quantity ).
    ENDIF.

    TRY.
        source_get( )->create( EXPORTING header   = VALUE #( type     = new_type
                                                             text     = new_text
                                                             priority = new_priority
                                                             material = to_upper( condense( new_material ) )
                                                             batch    = to_upper( condense( new_batch ) )
                                                             lot      = condense( new_lot )
                                                             quantity = lv_quantity
                                                             unit     = to_upper( condense( new_unit ) ) )
                                         defects  = COND #( WHEN new_code IS NOT INITIAL
                                                            THEN VALUE #( ( defect_of( code     = new_code
                                                                                       location = new_location
                                                                                       text     = `` ) ) ) )
                               IMPORTING notif    = DATA(lv_notif)
                                         messages = lt_message
                                         is_error = lv_error ).
      CATCH cx_root INTO DATA(lx_error).
        lv_error = abap_true.
        lt_message = VALUE #( ( lx_error->get_text( ) ) ).
    ENDTRY.
    strip->set_texts( val  = lt_message
                      type = COND string( WHEN lv_error = abap_true THEN `Error` ELSE `Success` ) ).
    IF lv_error = abap_false.
      zcerp_cl_99_lab=>record( command = COND #( WHEN to_upper( condense( new_material ) ) = `P-100`
                                AND ( new_lot IS INITIAL OR new_lot = zcerp_cl_99_lab=>plant-lot ) THEN `HOLD` ELSE `DOCUMENT` ) document = |Quality notification { lv_notif }| ).
      create_open = abap_false.
      CLEAR: new_text, new_batch, new_lot, new_quantity.
      notif = lv_notif.
      notifs_load( ).
    ENDIF.

  ENDMETHOD.

  METHOD board_build.

    CLEAR: columns, cards.

    columns = VALUE #(
      ( key = zcerp_if_qm_notif_source=>c_status-open      title = `Open`
        state = z2ui5_cl_cci_kanban=>cs_state-information )
      ( key = zcerp_if_qm_notif_source=>c_status-progress  title = `In process`
        state = z2ui5_cl_cci_kanban=>cs_state-warning limit = 6 )
      ( key = zcerp_if_qm_notif_source=>c_status-completed title = `Closed`
        state = z2ui5_cl_cci_kanban=>cs_state-success ) ).

    LOOP AT notifs INTO DATA(ls_notif).
      DATA(lv_count) = 0.
      DATA(lv_tags) = ``.
      LOOP AT defects INTO DATA(ls_defect).
        IF ls_defect-notif <> ls_notif-notif.
          CONTINUE.
        ENDIF.
        lv_count = lv_count + 1.
        IF lv_tags NS ls_defect-code_text.
          lv_tags = COND #( WHEN lv_tags IS INITIAL THEN ls_defect-code_text ELSE |{ lv_tags }, { ls_defect-code_text }| ).
        ENDIF.
      ENDLOOP.
      DATA(lv_open) = xsdbool( ls_notif-status <> zcerp_if_qm_notif_source=>c_status-completed ).
      DATA(lv_overdue) = xsdbool( lv_open = abap_true AND ls_notif-due_date IS NOT INITIAL AND ls_notif-due_date < today ).
      INSERT VALUE #( key      = ls_notif-notif
                      column   = ls_notif-status
                      title    = |{ ls_notif-notif } { ls_notif-text }|
                      subtitle = |{ ls_notif-type } - { ls_notif-material }| &&
                                 COND #( WHEN ls_notif-batch IS NOT INITIAL THEN |, batch { ls_notif-batch }| )
                      text     = |{ lv_count } defects, { zabaputil_cl_util_util_context=>conv_number_to_string_short( ls_notif-quantity ) } { ls_notif-unit } complained|
                      info     = COND #( WHEN lv_open = abap_false THEN `completed`
                                         WHEN ls_notif-due_date IS INITIAL THEN ``
                                         WHEN lv_overdue = abap_true
                                         THEN |overdue since { zabaputil_cl_util_util_context=>conv_date_to_string( val    = ls_notif-due_date
                                                                                                                    format = `DD.MM.YYYY` ) }|
                                         ELSE |due { zabaputil_cl_util_util_context=>conv_date_to_string( val    = ls_notif-due_date
                                                                                                          format = `DD.MM.YYYY` ) }| )
                      state    = COND #( WHEN lv_open = abap_false THEN z2ui5_cl_cci_kanban=>cs_state-success
                                         WHEN lv_overdue = abap_true OR ls_notif-priority = `1` THEN z2ui5_cl_cci_kanban=>cs_state-error
                                         WHEN ls_notif-priority = `2` THEN z2ui5_cl_cci_kanban=>cs_state-warning
                                         ELSE z2ui5_cl_cci_kanban=>cs_state-none )
                      tags     = |P{ ls_notif-priority }| && COND #( WHEN lv_tags IS NOT INITIAL THEN |, { lv_tags }| )
                      disabled = xsdbool( lv_open = abap_false ) ) INTO TABLE cards.
    ENDLOOP.

    LOOP AT columns REFERENCE INTO DATA(lr_column).
      DATA(lv_cards) = REDUCE i( INIT n = 0 FOR ls_card IN cards WHERE ( column = lr_column->key ) NEXT n = n + 1 ).
      lr_column->info = |{ lv_cards } notifications|.
    ENDLOOP.

  ENDMETHOD.

  METHOD pareto_items.

    LOOP AT defects INTO DATA(ls_defect).
      DATA(lv_label) = COND string( WHEN ls_defect-code_text IS NOT INITIAL THEN ls_defect-code_text ELSE ls_defect-code ).
      READ TABLE result ASSIGNING FIELD-SYMBOL(<ls_item>) WITH KEY label = lv_label.
      IF sy-subrc <> 0.
        INSERT VALUE #( label = lv_label ) INTO TABLE result ASSIGNING <ls_item>.
      ENDIF.
      <ls_item>-value = <ls_item>-value + 1.
    ENDLOOP.

  ENDMETHOD.

  METHOD move_status.

    DATA(lv_from) = SWITCH i( from
                              WHEN zcerp_if_qm_notif_source=>c_status-open THEN 1
                              WHEN zcerp_if_qm_notif_source=>c_status-progress THEN 2
                              WHEN zcerp_if_qm_notif_source=>c_status-completed THEN 3 ).
    DATA(lv_to) = SWITCH i( to
                            WHEN zcerp_if_qm_notif_source=>c_status-open THEN 1
                            WHEN zcerp_if_qm_notif_source=>c_status-progress THEN 2
                            WHEN zcerp_if_qm_notif_source=>c_status-completed THEN 3 ).
    IF lv_from > 0 AND lv_to > lv_from.
      result = to.
    ENDIF.

  ENDMETHOD.

ENDCLASS.
