"! <p class="shorttext synchronized" lang="en">Copy a scheduling agreement - the app</p>
"!
"! Start with: <em>?app_start=zcerp_cl_mm_sac_app</em>
"! (with <em>&source=demo</em> for the purchasing data of the mock, without a
"! system)
"!
"! A scheduling agreement as the template of a new one: the agreements are
"! listed, a click shows the copy - vendor and validity can be changed, the
"! items stand in a grid (z2ui5_cl_cci_data_grid) with target quantity and
"! price to type, the check boxes choose the items taken over. The schedule
"! lines are moved by the new start of the validity and drawn on a
"! timeline (z2ui5_cl_cci_scheduler), one line per item: a line is dragged
"! to another day; lines before today are left out. Create posts the
"! agreement, then its schedule lines, and shows its number; discarding
"! the copy asks first.
"! The screen and the code are English.
"!
"! The data come from a <em>zcerp_if_mm_sac_source</em>:
"! zcerp_cl_mm_sac_source_live, which reads and posts through business-api.
"! With <em>source=demo</em> business-api answers with its mock
"! (zcerp_cl_99_app, the common entry, in every roundtrip).
CLASS zcerp_cl_mm_sac_app DEFINITION
  INHERITING FROM zcerp_cl_99_app
  PUBLIC
  FINAL
  CREATE PUBLIC.

  PUBLIC SECTION.

    " ONLY bound data here - PUBLIC attributes are serialized every roundtrip
    TYPES:
      BEGIN OF ty_s_agreement,
        number      TYPE string,
        vendor      TYPE string,
        vendor_name TYPE string,
        validity    TYPE string,
        doc_type    TYPE string,
      END OF ty_s_agreement,
      BEGIN OF ty_s_row,
        selected   TYPE abap_bool,
        item       TYPE string,
        material   TYPE string,
        text       TYPE string,
        target_qty TYPE zcerp_if_mm_sac_source=>ty_quantity,
        unit       TYPE string,
        price      TYPE zcerp_if_mm_sac_source=>ty_amount,
        value      TYPE zcerp_if_mm_sac_source=>ty_amount,
        plant      TYPE string,
        stge_loc   TYPE string,
      END OF ty_s_row,
      BEGIN OF ty_s_line,
        " item/number - the key of the entry on the timeline
        key      TYPE string,
        item     TYPE string,
        delivery TYPE d,
        quantity TYPE zcerp_if_mm_sac_source=>ty_quantity,
      END OF ty_s_line,
      BEGIN OF ty_s_key,
        key  TYPE string,
        text TYPE string,
      END OF ty_s_key.
    TYPES ty_t_agreement TYPE STANDARD TABLE OF ty_s_agreement WITH EMPTY KEY.
    TYPES ty_t_row TYPE STANDARD TABLE OF ty_s_row WITH EMPTY KEY.
    TYPES ty_t_line TYPE STANDARD TABLE OF ty_s_line WITH EMPTY KEY.
    TYPES ty_t_key TYPE STANDARD TABLE OF ty_s_key WITH EMPTY KEY.

    " the filter
    DATA selection   TYPE REF TO z2ui5_cl_utk_var_filter.
    DATA t_agreement TYPE ty_t_agreement.
    DATA agreement_layout TYPE REF TO z2ui5_cl_utk_layo_manager.
    DATA list_title  TYPE string.

    " the copy
    DATA has_copy    TYPE abap_bool.
    DATA copy_title  TYPE string.
    DATA copy_vendor TYPE string.
    DATA valid_from  TYPE string.
    DATA valid_to    TYPE string.
    DATA t_vendor    TYPE ty_t_key.
    DATA t_row       TYPE ty_t_row.
    DATA t_column    TYPE z2ui5_cl_cci_data_grid=>ty_t_column.
    DATA t_change    TYPE z2ui5_cl_cci_data_grid=>ty_t_change.
    DATA lines_title TYPE string.

    " the timeline of the schedule lines
    DATA t_event    TYPE z2ui5_cl_cci_scheduler=>ty_t_event.
    DATA t_resource TYPE z2ui5_cl_cci_scheduler=>ty_t_resource.
    DATA view_name  TYPE string VALUE `resourceTimelineMonth`.
    DATA date       TYPE string.

    "! The schedule lines of the copy: each moved by the days from the old to
    "! the new start of the validity; a line before today is left out
    CLASS-METHODS lines_of
      IMPORTING
        schedules     TYPE zcerp_if_mm_sac_source=>ty_t_schedule
        old_from      TYPE d
        new_from      TYPE d
        today         TYPE d
      RETURNING
        VALUE(result) TYPE ty_t_line.

    "! The entries of the timeline: the schedule lines of the chosen rows
    CLASS-METHODS events_of
      IMPORTING
        lines         TYPE ty_t_line
        rows          TYPE ty_t_row
      RETURNING
        VALUE(result) TYPE z2ui5_cl_cci_scheduler=>ty_t_event.

    "! The items and schedule lines of the new agreement: the chosen rows with
    "! a target quantity - a row without one is left out with a message
    CLASS-METHODS items_of
      IMPORTING
        rows      TYPE ty_t_row
        lines     TYPE ty_t_line
      EXPORTING
        items     TYPE zcerp_if_mm_sac_source=>ty_t_item
        schedules TYPE zcerp_if_mm_sac_source=>ty_t_schedule
        messages  TYPE string_table.

    "! The columns of the grid
    CLASS-METHODS columns_of
      RETURNING
        VALUE(result) TYPE z2ui5_cl_cci_data_grid=>ty_t_column.

  PROTECTED SECTION.
    METHODS app_main REDEFINITION.
    DATA client      TYPE REF TO z2ui5_if_client.
    " the schedule lines of the copy, moved on the timeline
    DATA t_line      TYPE ty_t_line.
    " the source, kept over the roundtrips
    DATA source      TYPE REF TO zcerp_if_mm_sac_source.
    " the template
    DATA ms_header   TYPE zcerp_if_mm_sac_source=>ty_s_header.
    DATA mt_schedule TYPE zcerp_if_mm_sac_source=>ty_t_schedule.
    DATA mv_today    TYPE d.

    METHODS view_display.
    METHODS on_event.
    METHODS layouts_init.
    METHODS agreements_load.
    METHODS copy_open
      IMPORTING
        number TYPE string.
    METHODS lines_shift.
    METHODS timeline_set.
    METHODS copy_create.
    METHODS source_get
      RETURNING
        VALUE(result) TYPE REF TO zcerp_if_mm_sac_source.

  PRIVATE SECTION.
ENDCLASS.


CLASS zcerp_cl_mm_sac_app IMPLEMENTATION.

  METHOD app_main.

    me->client = client.
    IF client->check_on_init( ).
      selection = z2ui5_cl_utk_var_filter=>factory_by_fields(
          fields = VALUE #( ( name = `VENDOR` label = `Supplier` ) )
          langu  = `E`
          app    = zabaputil_cl_util_util_context=>rtti_get_classname_by_ref( me ) ).
      layouts_init( ).
      mv_today = zabaputil_cl_util_util_context=>time_get_date_by_stampl(
                     zabaputil_cl_util_util_context=>time_get_timestampl( ) ).
      date     = z2ui5_cl_cci_gantt=>date( mv_today ).
      t_column = columns_of( ).
      agreements_load( ).
      view_display( ).
    ELSEIF client->check_on_event( z2ui5_cl_utk_pop_confirm=>cs_event-confirmed ).
      " yes to the question before the copy is discarded
      CLEAR: has_copy, t_row, t_line, t_event, t_resource.
      strip->set( `Copy discarded.` ).
      view_display( ).
    ELSEIF client->check_on_navigated( ).
      " back from the dialog of a select-option or a popup - the layout
      " popup of the scheduling agreements among them
      IF selection->main( client ) = abap_false.
        z2ui5_cl_utk_layo_pop=>take_over( client = client layout = agreement_layout ).
      ENDIF.
      view_display( ).
    ELSEIF client->check_on_event( ).
      " the events of the select-options first
      IF selection->main( client ) = abap_false.
        on_event( ).
      ENDIF.
    ENDIF.

  ENDMETHOD.

  METHOD layouts_init.

    agreement_layout = z2ui5_cl_utk_layo_manager=>factory(
        data     = REF #( t_agreement )
        control  = z2ui5_cl_utk_layo_manager=>m_table
        handle01 = zabaputil_cl_util_util_context=>rtti_get_classname_by_ref( me )
        handle02 = `AGREEMENTS`
        t_column = VALUE #( ( fname = `NUMBER`      text = `Scheduling agreement` )
                            ( fname = `VENDOR`      text = `Supplier` )
                            ( fname = `VENDOR_NAME` text = `Name` )
                            ( fname = `VALIDITY`    text = `Validity` )
                            ( fname = `DOC_TYPE`    text = `Type` ) ) ).

  ENDMETHOD.

  METHOD on_event.

    CASE client->get_event( ).
      WHEN `SEARCH`.
        agreements_load( ).
      WHEN `ROW_SELECT`.
        " a scheduling agreement of the list
        copy_open( client->get_event_arg( ) ).
      WHEN `CHANGE`.
        LOOP AT t_row ASSIGNING FIELD-SYMBOL(<ls_row>).
          <ls_row>-value = <ls_row>-target_qty * <ls_row>-price.
        ENDLOOP.
        timeline_set( ).
      WHEN `SHIFT`.
        lines_shift( ).
      WHEN `MOVED`.
        " the table holds the new start already
        DATA(lv_key) = client->get_event_arg( ).
        DATA(ls_event) = VALUE #( t_event[ key = lv_key ] OPTIONAL ).
        READ TABLE t_line ASSIGNING FIELD-SYMBOL(<ls_line>) WITH KEY key = lv_key.
        IF sy-subrc = 0 AND ls_event IS NOT INITIAL.
          <ls_line>-delivery = z2ui5_cl_cci_gantt=>to_date( ls_event-start ).
          strip->set( |Schedule line { lv_key } moved to { zabaputil_cl_util_util_context=>conv_date_to_string(
                                                       val    = <ls_line>-delivery
                                                       format = `DD.MM.YYYY` ) }.| ).
        ENDIF.
        timeline_set( ).
      WHEN `CREATE`.
        copy_create( ).
      WHEN `DISCARD`.
        client->nav_app_call( z2ui5_cl_utk_pop_confirm=>factory(
                                  i_question_text       = `Discard the copy? The changes will be lost.`
                                  i_title               = `Confirmation`
                                  i_button_text_confirm = `Discard`
                                  i_button_text_cancel  = `Cancel` ) ).
        RETURN.
      WHEN OTHERS.
        " the settings and the column sort of the scheduling agreements
        z2ui5_cl_utk_layo_pop=>on_event_layout( client = client
                                                layout = agreement_layout
                                                data   = REF #( t_agreement ) ).
        RETURN.
    ENDCASE.
    view_display( ).

  ENDMETHOD.

  METHOD agreements_load.

    CLEAR t_agreement.
    strip->clear( ).
    source_get( )->agreements_read( EXPORTING vendor     = selection->range( name  = `VENDOR`
                                                                             upper = abap_true )
                                    IMPORTING agreements = DATA(lt_agreement)
                                              messages   = DATA(lt_message) ).
    IF lt_message IS NOT INITIAL.
      strip->set_texts( val  = lt_message
                        type = `Error` ).
      RETURN.
    ENDIF.
    LOOP AT lt_agreement INTO DATA(ls_agreement).
      INSERT VALUE #( number      = ls_agreement-number
                      vendor      = ls_agreement-vendor
                      vendor_name = ls_agreement-vendor_name
                      doc_type    = ls_agreement-doc_type
                      validity    = |{ zabaputil_cl_util_util_context=>conv_date_to_string(
                                           val    = ls_agreement-valid_from
                                           format = `DD.MM.YYYY` ) } - {
                                       zabaputil_cl_util_util_context=>conv_date_to_string(
                                           val    = ls_agreement-valid_to
                                           format = `DD.MM.YYYY` ) }| ) INTO TABLE t_agreement.
    ENDLOOP.
    list_title = |Scheduling agreements as template ({ lines( t_agreement ) })|.

  ENDMETHOD.

  METHOD copy_open.

    CLEAR: t_row, t_change, t_line.
    strip->clear( ).
    source_get( )->agreement_read( EXPORTING number    = number
                                   IMPORTING header    = ms_header
                                             items     = DATA(lt_item)
                                             schedules = mt_schedule
                                             messages  = DATA(lt_message) ).
    IF lt_message IS NOT INITIAL.
      has_copy = abap_false.
      strip->set_texts( val  = lt_message
                        type = `Error` ).
      RETURN.
    ENDIF.

    IF t_vendor IS INITIAL.
      source_get( )->vendors_read( IMPORTING vendors = DATA(lt_vendor) ).
      LOOP AT lt_vendor INTO DATA(ls_vendor).
        INSERT VALUE #( key  = ls_vendor-vendor
                        text = |{ ls_vendor-name }, { ls_vendor-city } ({ ls_vendor-vendor })| ) INTO TABLE t_vendor.
      ENDLOOP.
    ENDIF.

    has_copy    = abap_true.
    copy_vendor = ms_header-vendor.
    copy_title  = |Copy of scheduling agreement { ms_header-number }|.
    " the new validity starts today and lasts as long as the old one
    valid_from  = mv_today.
    valid_to    = COND d( WHEN ms_header-valid_to > ms_header-valid_from
                          THEN mv_today + ( ms_header-valid_to - ms_header-valid_from )
                          ELSE mv_today + 365 ).
    LOOP AT lt_item INTO DATA(ls_item).
      DATA(ls_row) = CORRESPONDING ty_s_row( ls_item ).
      ls_row-selected = abap_true.
      ls_row-value    = ls_item-target_qty * ls_item-price.
      INSERT ls_row INTO TABLE t_row.
    ENDLOOP.
    lines_shift( ).
    strip->set( `Check the supplier, validity, target quantities and prices; drag a schedule line on the timeline to another day.` ).

  ENDMETHOD.

  METHOD lines_shift.

    t_line = lines_of( schedules = mt_schedule
                       old_from  = ms_header-valid_from
                       new_from  = CONV d( valid_from )
                       today     = mv_today ).
    timeline_set( ).

  ENDMETHOD.

  METHOD timeline_set.

    t_event = events_of( lines = t_line
                         rows  = t_row ).
    t_resource = VALUE #( ).
    LOOP AT t_row INTO DATA(ls_row) WHERE selected = abap_true.
      INSERT VALUE #( key   = ls_row-item
                      title = |{ ls_row-item } { ls_row-material } ({ ls_row-unit })| ) INTO TABLE t_resource.
    ENDLOOP.
    IF t_line IS NOT INITIAL.
      date = z2ui5_cl_cci_gantt=>date( t_line[ 1 ]-delivery ).
    ENDIF.
    lines_title = |Schedule lines of the copy ({ lines( t_event ) })|.

  ENDMETHOD.

  METHOD copy_create.

    items_of( EXPORTING rows      = t_row
                        lines     = t_line
              IMPORTING items     = DATA(lt_item)
                        schedules = DATA(lt_schedule)
                        messages  = DATA(lt_text) ).
    IF lt_item IS INITIAL.
      INSERT `No item to create.` INTO lt_text INDEX 1.
      strip->set_texts( val  = lt_text
                        type = `Warning` ).
      RETURN.
    ENDIF.

    DATA(ls_header) = ms_header.
    ls_header-vendor     = condense( copy_vendor ).
    ls_header-valid_from = valid_from.
    ls_header-valid_to   = valid_to.
    source_get( )->agreement_create( EXPORTING header    = ls_header
                                               items     = lt_item
                                               schedules = lt_schedule
                                     IMPORTING number    = DATA(lv_number)
                                               messages  = DATA(lt_message)
                                               is_error  = DATA(lv_error) ).
    LOOP AT lt_message INTO DATA(ls_message) WHERE type = `Error` OR type = `Warning`.
      INSERT ls_message-text INTO TABLE lt_text.
    ENDLOOP.
    IF lv_error = abap_true.
      strip->set_texts( val  = lt_text
                        type = `Error` ).
      RETURN.
    ENDIF.

    CLEAR: has_copy, t_row, t_line, t_event, t_resource.
    agreements_load( ).
    INSERT |Scheduling agreement { lv_number } created ({ lines( lt_item ) } item(s), { lines( lt_schedule ) } schedule line(s)).|
           INTO lt_text INDEX 1.
    strip->set_texts( val  = lt_text
                      type = COND string( WHEN line_exists( lt_message[ type = `Warning` ] ) THEN `Warning` ELSE `Success` ) ).

  ENDMETHOD.

  METHOD lines_of.

    DATA(lv_shift) = COND i( WHEN old_from IS NOT INITIAL AND new_from IS NOT INITIAL THEN new_from - old_from ).
    LOOP AT schedules INTO DATA(ls_schedule).
      DATA(lv_date) = CONV d( ls_schedule-delivery + lv_shift ).
      IF lv_date < today.
        CONTINUE.
      ENDIF.
      INSERT VALUE #( key      = |{ ls_schedule-item }/{ ls_schedule-sched_line }|
                      item     = ls_schedule-item
                      delivery = lv_date
                      quantity = ls_schedule-quantity ) INTO TABLE result.
    ENDLOOP.
    SORT result BY delivery item.

  ENDMETHOD.

  METHOD events_of.

    LOOP AT lines INTO DATA(ls_line).
      DATA(ls_row) = VALUE #( rows[ item = ls_line-item ] OPTIONAL ).
      IF ls_row-selected = abap_false.
        CONTINUE.
      ENDIF.
      INSERT VALUE #( key      = ls_line-key
                      resource = ls_line-item
                      start    = z2ui5_cl_cci_gantt=>date( ls_line-delivery )
                      end      = z2ui5_cl_cci_gantt=>date( ls_line-delivery )
                      title    = |{ zabaputil_cl_util_util_context=>conv_number_to_string_short(
                                        val         = ls_line-quantity
                                        sep_decimal = ',' ) } { ls_row-unit }|
                      text     = ls_row-material
                      state    = z2ui5_cl_cci_scheduler=>cs_state-information
                      all_day  = abap_true ) INTO TABLE result.
    ENDLOOP.

  ENDMETHOD.

  METHOD items_of.

    CLEAR: items, schedules, messages.

    LOOP AT rows INTO DATA(ls_row) WHERE selected = abap_true.
      IF ls_row-target_qty <= 0.
        INSERT |Item { ls_row-item }: no target quantity.| INTO TABLE messages.
        CONTINUE.
      ENDIF.
      INSERT CORRESPONDING #( ls_row ) INTO TABLE items.
      LOOP AT lines INTO DATA(ls_line) WHERE item = ls_row-item.
        INSERT VALUE #( item     = ls_line-item
                        delivery = ls_line-delivery
                        quantity = ls_line-quantity ) INTO TABLE schedules.
      ENDLOOP.
    ENDLOOP.

  ENDMETHOD.

  METHOD columns_of.

    result = VALUE #(
      ( field = `ITEM`       title = `Item`       width = `60`  frozen = abap_true )
      ( field = `MATERIAL`   title = `Material`   width = `90` )
      ( field = `TEXT`       title = `Short text`   min_width = `200` )
      ( field = `TARGET_QTY` title = `Target qty`  width = `100` type = z2ui5_cl_cci_data_grid=>cs_type-number
        decimals = 0 editable = abap_true )
      ( field = `UNIT`       title = `Unit`       width = `50` )
      ( field = `PRICE`      title = `Price`      width = `100` type = z2ui5_cl_cci_data_grid=>cs_type-number
        decimals = 2 editable = abap_true )
      ( field = `VALUE`      title = `Target value`   width = `120` type = z2ui5_cl_cci_data_grid=>cs_type-number
        decimals = 2 calc = z2ui5_cl_cci_data_grid=>cs_calc-sum )
      ( field = `PLANT`      title = `Plant`       width = `60` )
      ( field = `STGE_LOC`   title = `Stor. loc.`   width = `80` ) ).

  ENDMETHOD.

  METHOD source_get.

    IF source IS NOT BOUND.
      source = NEW zcerp_cl_mm_sac_source_live( ).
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

    DATA(box) = zcerp_cl_99_showcase=>workspace( page = page app = `ZCERP_CL_MM_SAC_APP`
        title = `Copy scheduling agreement` ).

    selection->set_output( client = client
                           view   = box ).

    box->ele( `HBox`
        )->a( n = `alignItems` v = `End`
        )->a( n = `wrap`       v = `Wrap`
        )->tag( `Button`
            )->a( n = `text`  v = `Search`
            )->a( n = `icon`  v = `sap-icon://search`
            )->a( n = `type`  v = `Emphasized`
            )->a( n = `press` v = client->_event( `SEARCH` ) ).

    strip->set_output( client      = client
                       view        = box
                       style_class = `sapUiSmallMarginTop` ).

    " a press on a row opens the scheduling agreement
    z2ui5_cl_utk_layo_builder=>xml_build_table(
        i_data         = REF #( t_agreement )
        i_no_data_text = `No scheduling agreements for this selection`
        i_xml          = box->ele( `VBox`
                             )->a( n = `class` v = `sapUiSmallMarginTop` )
        i_client       = client
        i_layout       = agreement_layout
        i_headertext   = client->_bind( list_title )
        i_col_sort     = abap_true
        i_col_type     = `Navigation`
        i_col_bind_to  = `NUMBER` ).

    DATA(panel) = box->ele( `Panel`
        )->a( n = `headerText` v = client->_bind( copy_title )
        )->a( n = `visible`    v = client->_bind( has_copy )
        )->a( n = `class`      v = `sapUiSmallMarginTop` ).

    panel->ele( `HBox`
        )->a( n = `alignItems` v = `End`
        )->a( n = `wrap`       v = `Wrap`
        )->ele( `VBox`
            )->a( n = `class` v = `sapUiSmallMarginEnd`
            )->tag( `Label`
                )->a( n = `text`     v = `Supplier`
                )->a( n = `labelFor` v = `copy_vendor`
            )->ele( `Select`
                )->a( n = `id`          v = `copy_vendor`
                )->a( n = `selectedKey` v = client->_bind( copy_vendor )
                )->a( n = `items`       v = client->_bind( t_vendor )
                )->a( n = `width`       v = `20rem`
                )->tag( `core:Item`
                    )->a( n = `key`  v = `{KEY}`
                    )->a( n = `text` v = `{TEXT}`
            )->end(
        )->end(
        )->ele( `VBox`
            )->a( n = `class` v = `sapUiSmallMarginEnd`
            )->tag( `Label`
                )->a( n = `text`     v = `Valid from`
                )->a( n = `labelFor` v = `valid_from`
            )->tag( `DatePicker`
                )->a( n = `id`            v = `valid_from`
                )->a( n = `value`         v = client->_bind( valid_from )
                )->a( n = `valueFormat`   v = `yyyyMMdd`
                )->a( n = `displayFormat` v = `dd.MM.yyyy`
                )->a( n = `width`         v = `10rem`
        )->end(
        )->ele( `VBox`
            )->a( n = `class` v = `sapUiSmallMarginEnd`
            )->tag( `Label`
                )->a( n = `text`     v = `Valid to`
                )->a( n = `labelFor` v = `valid_to`
            )->tag( `DatePicker`
                )->a( n = `id`            v = `valid_to`
                )->a( n = `value`         v = client->_bind( valid_to )
                )->a( n = `valueFormat`   v = `yyyyMMdd`
                )->a( n = `displayFormat` v = `dd.MM.yyyy`
                )->a( n = `width`         v = `10rem`
        )->end(
        )->tag( `Button`
            )->a( n = `text`  v = `Move dates`
            )->a( n = `icon`  v = `sap-icon://appointment-2`
            )->a( n = `class` v = `sapUiSmallMarginEnd`
            )->a( n = `press` v = client->_event( `SHIFT` )
        )->tag( `Button`
            )->a( n = `text`  v = `Discard`
            )->a( n = `icon`  v = `sap-icon://decline`
            )->a( n = `class` v = `sapUiSmallMarginEnd`
            )->a( n = `press` v = client->_event( `DISCARD` )
        )->tag( `Button`
            )->a( n = `text`  v = `Create copy`
            )->a( n = `icon`  v = `sap-icon://copy`
            )->a( n = `type`  v = `Emphasized`
            )->a( n = `press` v = client->_event( `CREATE` ) ).

    DATA(grid) = panel->ele( `VBox`
        )->a( n = `class` v = `sapUiSmallMarginTop` ).

    z2ui5_cl_cci_data_grid=>render( view            = grid
                                    columns         = client->_bind( t_column )
                                    rows            = client->_bind( t_row )
                                    changes         = client->_bind( t_change )
                                    selectionmode   = z2ui5_cl_cci_data_grid=>cs_selection_mode-multi
                                    language        = `en`
                                    height          = `auto`
                                    change          = client->_event( `CHANGE` )
                                    selectionchange = client->_event( `CHANGE` ) ).

    panel->tag( `Title`
        )->a( n = `text`  v = client->_bind( lines_title )
        )->a( n = `level` v = `H5`
        )->a( n = `class` v = `sapUiSmallMarginTop sapUiTinyMarginBottom` ).

    z2ui5_cl_cci_scheduler=>render( view        = panel
                                    events      = client->_bind( t_event )
                                    resources   = client->_bind( t_resource )
                                    viewname    = client->_bind( view_name )
                                    date        = client->_bind( date )
                                    viewbuttons = |{ z2ui5_cl_cci_scheduler=>cs_view-resource_timeline_week },{
                                                    z2ui5_cl_cci_scheduler=>cs_view-resource_timeline_month }|
                                    firstday    = `1`
                                    locale      = `en`
                                    selectable  = `false`
                                    eventchange = client->_event( val = `MOVED`
                                                                  arg = `${$parameters>/key}` ) ).

    client->view_display( view->stringify( ) ).

  ENDMETHOD.

ENDCLASS.
