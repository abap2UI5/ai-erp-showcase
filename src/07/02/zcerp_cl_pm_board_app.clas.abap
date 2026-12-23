"! <p class="shorttext synchronized" lang="en">Notification board - the app</p>
"!
"! Start with: <em>?app_start=zcerp_cl_pm_board_app</em>
"! (with <em>&source=demo</em> for the sample plant 1000, without a system,
"! and <em>&plant=...</em> for another plant)
"!
"! The plant is a select-option (ui-toolkit, z2ui5_cl_utk_var_filter):
"! several plants, ranges and exclusions; the start parameter and the user
"! parameter IWK fill it. Empty: the notifications of every plant.
"!
"! The maintenance notifications of a plant as a Kanban board
"! (z2ui5_cl_cci_kanban): one card per notification in the column of its
"! state - open, order created, in process (order released), completed. A
"! card dragged into another column posts what the step means:
"! <ul>
"! <li>open to order created: a maintenance order for the notification</li>
"! <li>order created to in process: the release of the order (open to in
"! process: both)</li>
"! <li>into completed: the completion of the notification</li>
"! </ul>
"! A step backwards posts nothing - the board is read again and the card
"! is back where it was. The colour of a card is the priority, a tag says
"! whether the object broke down. The screen and the code are English.
"!
"! The notifications come from a <em>zcerp_if_pm_ntf_source</em>:
"! zcerp_cl_pm_ntf_source_live, which reads and posts through business-api.
"! With <em>source=demo</em> business-api answers with its mock
"! (zcerp_cl_99_app, the common entry, in every roundtrip).
CLASS zcerp_cl_pm_board_app DEFINITION
  INHERITING FROM zcerp_cl_99_app
  PUBLIC
  FINAL
  CREATE PUBLIC.

  PUBLIC SECTION.

    " The columns of the board
    CONSTANTS:
      BEGIN OF c_stage,
        open  TYPE string VALUE `OPEN`,
        order TYPE string VALUE `ORDER`,
        work  TYPE string VALUE `WORK`,
        done  TYPE string VALUE `DONE`,
      END OF c_stage.

    " What a move posts
    CONSTANTS:
      BEGIN OF c_action,
        create  TYPE string VALUE `CREATE`,
        release TYPE string VALUE `RELEASE`,
        close   TYPE string VALUE `CLOSE`,
      END OF c_action.

    " ONLY bound data here - PUBLIC attributes are serialized every roundtrip
    " the filter: the plant
    DATA selection TYPE REF TO z2ui5_cl_utk_var_filter.
    " yyyyMMdd, as the DatePicker hands it over
    DATA from      TYPE string.
    DATA t_column  TYPE z2ui5_cl_cci_kanban=>ty_t_column.
    DATA t_card    TYPE z2ui5_cl_cci_kanban=>ty_t_card.

    "! The column of a notification
    CLASS-METHODS stage_of
      IMPORTING
        notif         TYPE zcerp_if_pm_ntf_source=>ty_s_notif
      RETURNING
        VALUE(result) TYPE string.

    "! What a move from one column to another posts, in this order - empty:
    "! the move is not allowed
    CLASS-METHODS actions
      IMPORTING
        from          TYPE string
        to            TYPE string
      RETURNING
        VALUE(result) TYPE string_table.

    "! One card per notification, in the column of its state
    CLASS-METHODS cards_map
      IMPORTING
        notifs        TYPE zcerp_if_pm_ntf_source=>ty_t_notif
      RETURNING
        VALUE(result) TYPE z2ui5_cl_cci_kanban=>ty_t_card.

    "! The columns with the number of their breakdowns in the line below the title
    CLASS-METHODS columns_build
      IMPORTING
        notifs        TYPE zcerp_if_pm_ntf_source=>ty_t_notif
      RETURNING
        VALUE(result) TYPE z2ui5_cl_cci_kanban=>ty_t_column.

  PROTECTED SECTION.
    METHODS app_main REDEFINITION.
    DATA client      TYPE REF TO z2ui5_if_client.
    DATA source      TYPE REF TO zcerp_if_pm_ntf_source.
    " the notifications of the board, as read
    DATA t_notif     TYPE zcerp_if_pm_ntf_source=>ty_t_notif.

    METHODS view_display.
    METHODS on_event.
    METHODS board_load.
    METHODS move
      IMPORTING
        notif TYPE string
        from  TYPE string
        to    TYPE string.
    METHODS source_get
      RETURNING
        VALUE(result) TYPE REF TO zcerp_if_pm_ntf_source.

  PRIVATE SECTION.
ENDCLASS.


CLASS zcerp_cl_pm_board_app IMPLEMENTATION.

  METHOD app_main.

    me->client = client.

    IF client->check_on_init( ).
      DATA(lv_plant) = to_upper( client->get_start_param( `plant` ) ).
      from = CONV d( zabaputil_cl_util_util_context=>time_get_user_now( )-date - 90 ).
      IF lv_plant IS INITIAL.
        lv_plant = user_default( `IWK` ).
      ENDIF.
      selection = z2ui5_cl_utk_var_filter=>factory_by_fields(
          fields = VALUE #( ( name = `PLANT` label = `Plant` ) )
          langu  = `E`
          app    = zabaputil_cl_util_util_context=>rtti_get_classname_by_ref( me ) ).
      selection->set_value( name  = `PLANT`
                            val   = lv_plant
                            upper = abap_true ).
      " on the sample data: from the first day of the sample notifications
      DATA(lv_from) = sample( `PM_FROM` ).
      IF lv_from IS NOT INITIAL.
        from = lv_from.
      ENDIF.
      IF lv_plant IS NOT INITIAL.
        board_load( ).
      ELSE.
        strip->set( `Please enter a plant and read the notifications.` ).
      ENDIF.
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

    DATA(root) = view->ele( n  = `View`
                            ns = `mvc`
        )->a( n = `xmlns`
              v = `sap.m`
        )->a( n = `xmlns:core` v = `sap.ui.core`
        )->a( n = `xmlns:mvc`
          v = `sap.ui.core.mvc` ).

    z2ui5_cl_cci=>xmlns( root ).

    DATA(page) = root->a( n = `displayBlock`
                          v = `true`
        )->a( n = `height`
              v = `100%`

        )->ele( `Page`
            )->a( n = `class` v = `erpPage erpWork` ).
    zcerp_cl_99_showcase=>toolbar( page = page title = `AI ERP Showcase` icon = `sap-icon://factory`
        back = COND #( WHEN client->check_app_prev_stack( ) = abap_true THEN client->_event_nav_app_leave( ) ) ).

    DATA(box) = zcerp_cl_99_showcase=>workspace( page = page app = `ZCERP_CL_PM_BOARD_APP`
        title = `Notification board` ).

    selection->set_output( client = client
                           view   = box ).

    box->ele( `HBox`
        )->a( n = `alignItems`
              v = `End`
        )->a( n = `wrap`
              v = `Wrap`
        )->ele( `VBox`
            )->a( n = `class`
                  v = `sapUiSmallMarginEnd`
            )->tag( `Label`
                )->a( n = `text`
                      v = `Reported from`
                )->a( n = `labelFor`
                      v = `from`
            )->tag( `DatePicker`
                )->a( n = `id`
                      v = `from`
                )->a( n = `value`
                      v = client->_bind( from )
                )->a( n = `valueFormat`
                      v = `yyyyMMdd`
                )->a( n = `displayFormat`
                      v = `dd.MM.yyyy`
                )->a( n = `width`
                      v = `9rem`
        )->end(
        )->tag( `Button`
            )->a( n = `text`
                  v = `Read`
            )->a( n = `icon`
                  v = `sap-icon://refresh`
            )->a( n = `type`
                  v = `Emphasized`
            )->a( n = `press`
                  v = client->_event( `LOAD` ) ).

    box->tag( `Text`
        )->a( n = `text`
              v = `Drag a card into the next column: create order, release order, complete notification. Colour = priority.`
        )->a( n = `class`
              v = `sapUiSmallMarginTop` ).

    strip->set_output( client      = client
                       view        = box
                       style_class = `sapUiSmallMarginTop sapUiSmallMarginBottom` ).

    z2ui5_cl_cci_kanban=>render(
        view        = box
        columns     = client->_bind( t_column )
        cards       = client->_bind( t_card )
        columnwidth = `16rem`
        height      = `600px`
        cardmove    = client->_event( val   = `MOVE`
                                      t_arg = VALUE #( ( `${$parameters>/key}` )
                                                       ( `${$parameters>/from}` )
                                                       ( `${$parameters>/to}` ) ) )
        cardpress   = client->_event( val = `CARD`
                                      arg = `${$parameters>/key}` ) ).

    client->view_display( view->stringify( ) ).

  ENDMETHOD.

  METHOD on_event.

    CASE client->get_event( ).
      WHEN `LOAD`.
        strip->clear( ).
        board_load( ).
      WHEN `MOVE`.
        move( notif = client->get_event_arg( )
              from  = client->get_event_arg( 2 )
              to    = client->get_event_arg( 3 ) ).
      WHEN `CARD`.
        DATA(ls_notif) = VALUE #( t_notif[ notif = client->get_event_arg( ) ] OPTIONAL ).
        IF ls_notif IS INITIAL.
          RETURN.
        ENDIF.
        DATA(lv_text) = |Notification { ls_notif-notif }: { ls_notif-text } - { ls_notif-equipment_text }|.
        IF ls_notif-damage IS NOT INITIAL.
          lv_text = |{ lv_text }, { ls_notif-damage } at object part { ls_notif-part }|.
        ENDIF.
        lv_text = |{ lv_text }, reported on { zabaputil_cl_util_util_context=>conv_date_to_string( val    = ls_notif-date
                                                                                                   format = `DD.MM.YYYY` ) } by { ls_notif-reported_by }|.
        IF ls_notif-breakdown = abap_true.
          lv_text = |{ lv_text }, breakdown { zabaputil_cl_util_util_context=>conv_number_to_string( val         = ls_notif-downtime
                                                                                                     sep_decimal = ',' ) } h|.
        ENDIF.
        IF ls_notif-order IS NOT INITIAL.
          lv_text = |{ lv_text }, order { ls_notif-order }|.
        ENDIF.
        strip->set( |{ lv_text }.| ).
    ENDCASE.

  ENDMETHOD.

  METHOD move.

    DATA lt_message TYPE string_table.
    DATA lt_all     TYPE string_table.
    DATA lv_error   TYPE abap_bool.

    DATA(ls_notif) = VALUE #( t_notif[ notif = notif ] OPTIONAL ).
    DATA(lt_action) = actions( from = from
                               to   = to ).
    IF ls_notif IS INITIAL OR from = to.
      " a move inside a column changes nothing that is posted
      RETURN.
    ENDIF.
    IF lt_action IS INITIAL.
      board_load( ).
      strip->set( val  = |Notification { notif }: this step cannot go back - the card stays where it was.|
                  type = `Warning` ).
      RETURN.
    ENDIF.

    DATA(lv_order) = ls_notif-order.
    DATA(ls_now) = zabaputil_cl_util_util_context=>time_get_user_now( ).
    LOOP AT lt_action INTO DATA(lv_action).
      CLEAR lt_message.
      CASE lv_action.
        WHEN c_action-create.
          source_get( )->order_create( EXPORTING notif    = ls_notif-notif
                                                 start    = ls_now-date
                                       IMPORTING order    = lv_order
                                                 messages = lt_message
                                                 is_error = lv_error ).
        WHEN c_action-release.
          source_get( )->order_release( EXPORTING order    = lv_order
                                        IMPORTING messages = lt_message
                                                  is_error = lv_error ).
        WHEN c_action-close.
          source_get( )->notif_close( EXPORTING notif    = ls_notif-notif
                                                date     = ls_now-date
                                                time     = ls_now-time
                                      IMPORTING messages = lt_message
                                                is_error = lv_error ).
      ENDCASE.
      INSERT LINES OF lt_message INTO TABLE lt_all.
      IF lv_error = abap_true.
        EXIT.
      ENDIF.
    ENDLOOP.
    DATA(lv_text) = concat_lines_of( table = lt_all
                                     sep   = ` ` ).

    board_load( ).
    strip->set( val  = lv_text
                type = COND string( WHEN lv_error = abap_true THEN `Error` ELSE `Success` ) ).

  ENDMETHOD.

  METHOD board_load.

    CLEAR: t_notif, t_card.
    TRY.
        source_get( )->notifs_read( EXPORTING filter   = VALUE #( plant = selection->range( name  = `PLANT`
                                                                                                   upper = abap_true )
                                                                  from  = CONV d( from ) )
                                    IMPORTING notifs   = t_notif
                                              messages = DATA(lt_message) ).
        IF lt_message IS NOT INITIAL.
          strip->set_texts( val  = lt_message
                            type = `Error` ).
        ENDIF.
      CATCH cx_root INTO DATA(lx_error).
        strip->set( val  = lx_error->get_text( )
                    type = `Error` ).
    ENDTRY.

    " the folding of the columns stays as the user left it
    DATA(lt_column) = columns_build( t_notif ).
    LOOP AT lt_column ASSIGNING FIELD-SYMBOL(<ls_column>).
      READ TABLE t_column INTO DATA(ls_before) WITH KEY key = <ls_column>-key.
      IF sy-subrc = 0.
        <ls_column>-collapsed = ls_before-collapsed.
      ENDIF.
    ENDLOOP.
    t_column = lt_column.
    t_card   = cards_map( t_notif ).

  ENDMETHOD.

  METHOD source_get.

    IF source IS NOT BOUND.
      source = NEW zcerp_cl_pm_ntf_source_live( ).
    ENDIF.
    result = source.

  ENDMETHOD.

  METHOD stage_of.

    IF notif-completed = abap_true.
      result = c_stage-done.
    ELSEIF notif-order IS INITIAL.
      result = c_stage-open.
    ELSEIF notif-order_released = abap_true.
      result = c_stage-work.
    ELSE.
      result = c_stage-order.
    ENDIF.

  ENDMETHOD.

  METHOD actions.

    CASE |{ from }>{ to }|.
      WHEN |{ c_stage-open }>{ c_stage-order }|.
        result = VALUE #( ( c_action-create ) ).
      WHEN |{ c_stage-open }>{ c_stage-work }|.
        result = VALUE #( ( c_action-create ) ( c_action-release ) ).
      WHEN |{ c_stage-order }>{ c_stage-work }|.
        result = VALUE #( ( c_action-release ) ).
      WHEN |{ c_stage-open }>{ c_stage-done }| OR |{ c_stage-order }>{ c_stage-done }| OR |{ c_stage-work }>{ c_stage-done }|.
        result = VALUE #( ( c_action-close ) ).
    ENDCASE.

  ENDMETHOD.

  METHOD cards_map.

    LOOP AT notifs INTO DATA(ls_notif).
      DATA(lv_stage) = stage_of( ls_notif ).
      DATA(lt_tag) = VALUE string_table( ( |Prio { ls_notif-priority }| ) ).
      IF ls_notif-breakdown = abap_true.
        INSERT `Breakdown` INTO TABLE lt_tag.
      ENDIF.
      IF ls_notif-order IS NOT INITIAL.
        INSERT |Order { ls_notif-order }| INTO TABLE lt_tag.
      ENDIF.
      INSERT VALUE #( key      = ls_notif-notif
                      column   = lv_stage
                      title    = ls_notif-text
                      subtitle = COND #( WHEN ls_notif-equipment_text IS NOT INITIAL
                                         THEN ls_notif-equipment_text
                                         ELSE ls_notif-funct_loc )
                      text     = COND #( WHEN ls_notif-damage IS NOT INITIAL
                                         THEN |{ ls_notif-damage } - { ls_notif-part }| )
                      info     = |{ ls_notif-notif } of { zabaputil_cl_util_util_context=>conv_date_to_string( val    = ls_notif-date
                                                                                                               format = `DD.MM.YYYY` ) }|
                      state    = COND #( WHEN lv_stage = c_stage-done THEN z2ui5_cl_cci_kanban=>cs_state-success
                                         WHEN ls_notif-priority = `1` THEN z2ui5_cl_cci_kanban=>cs_state-error
                                         WHEN ls_notif-priority = `2` THEN z2ui5_cl_cci_kanban=>cs_state-warning
                                         ELSE z2ui5_cl_cci_kanban=>cs_state-none )
                      tags     = concat_lines_of( table = lt_tag
                                                  sep   = `, ` )
                      " what is completed stays completed
                      disabled = xsdbool( lv_stage = c_stage-done ) ) INTO TABLE result.
    ENDLOOP.

  ENDMETHOD.

  METHOD columns_build.

    result = VALUE #( ( key = c_stage-open  title = `Open`             state = z2ui5_cl_cci_kanban=>cs_state-information )
                      ( key = c_stage-order title = `Order created`    state = z2ui5_cl_cci_kanban=>cs_state-warning )
                      ( key = c_stage-work  title = `In process`       state = z2ui5_cl_cci_kanban=>cs_state-warning limit = 4 )
                      ( key = c_stage-done  title = `Closed`        state = z2ui5_cl_cci_kanban=>cs_state-success collapsed = abap_true ) ).

    LOOP AT result ASSIGNING FIELD-SYMBOL(<ls_column>).
      DATA(lv_breakdowns) = 0.
      LOOP AT notifs INTO DATA(ls_notif) WHERE breakdown = abap_true.
        IF stage_of( ls_notif ) = <ls_column>-key.
          lv_breakdowns = lv_breakdowns + 1.
        ENDIF.
      ENDLOOP.
      <ls_column>-info = COND #( WHEN lv_breakdowns = 1 THEN `1 with breakdown`
                                 WHEN lv_breakdowns > 1 THEN |{ lv_breakdowns } with breakdown|
                                 ELSE `no breakdown` ).
    ENDLOOP.

  ENDMETHOD.

ENDCLASS.
